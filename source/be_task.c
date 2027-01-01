/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                            Multitasking                                   */
/*                                                                           */
/*****************************************************************************/

/******************/
/* Included files */
/******************/
#if defined(__APPLE__) && !defined(_XOPEN_SOURCE)
// macOS declares the (deprecated) ucontext routines only under _XOPEN_SOURCE;
// _DARWIN_C_SOURCE keeps everything else visible. This must come before any
// system header.
#define _XOPEN_SOURCE 600
#define _DARWIN_C_SOURCE
#endif
#include <stdint.h>
#if defined(_WIN32) && INTPTR_MAX == INT64_MAX
// MSVCRT doesn't handle long double output correctly
#define __USE_MINGW_ANSI_STDIO 1
#endif
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <time.h>

#ifdef _WIN32
#include <windows.h> /* for Sleep(), Fibers */
#else
#ifdef __EMSCRIPTEN__
#include <emscripten.h>
#include <emscripten/fiber.h>
#endif
#include <ucontext.h> /* translated tasks switch stacks in-process */
#include <sys/mman.h>
#ifdef __EMSCRIPTEN__
#include <malloc.h>
#endif
#include <unistd.h>
#ifdef __APPLE__
#include <errno.h>
#include <fcntl.h>
#include <sys/event.h>
#endif
#endif

#include "global.h"
#include "execute.h"
#include "symtab.h"
#include "reswords.h"
#include "be_runtime.h"
#include "be_routine.h"
#include "be_try.h"
#include "be_task.h"
#include "be_alloc.h"
#include "be_machine.h"

#ifndef ERUNTIME
#include "be_execute.h"
#include "be_symtab.h"
#endif
/*********************/
/* Local definitions */
/*********************/
#ifndef _WIN32
/*
 * Translated tasks on Unix: each task runs on its own stack in this one
 * thread, and a task switch is a swapcontext(), much like the fibers used on
 * Windows. tcb[].impl.translated.task points to the task's task_context.
 */
#if defined(__clang__) || defined(__GNUC__)
// macOS marks the ucontext routines deprecated, but they still work.
#pragma GCC diagnostic ignored "-Wdeprecated-declarations"
#endif

// Usable stack for each task, not counting the guard page below it. The
// memory is mapped lazily, so only the pages a task touches cost anything.
#if INTPTR_MAX == INT64_MAX
#define TASK_STACK_SIZE (1024 * 1024)
#else
#define TASK_STACK_SIZE (256 * 1024)
#endif

// Contexts (with their stacks) of recycled tasks, kept for new tasks.
#define TASK_SPARE_MAX 16

#if !defined(MAP_ANONYMOUS) && defined(MAP_ANON)
#define MAP_ANONYMOUS MAP_ANON
#endif

#ifdef __EMSCRIPTEN__
// A browser has Emscripten's fibers for this. Each needs a second stack, where
// Asyncify keeps what the C functions of a task that waits were doing.
#define ASYNC_STACK_SIZE (64 * 1024)
object neu_web_call(object address, int is_func, int count, object *args);
struct holder;
extern struct holder *neu_holders __attribute__((weak)); // be_unwind.c: not linked without a try
#endif

struct task_context {
#ifdef __EMSCRIPTEN__
	emscripten_fiber_t fiber;
	struct holder *holders;
#else
	ucontext_t uc;
#endif
	char *map;          // guard page, then the stack; NULL for task 0
	size_t map_size;
	size_t guard_size;
	int tx;             // tcb entry this context was started for
};

// The context executing right now. Normally that is tcb[current_task]'s, but
// a running task whose own tcb entry has been recycled keeps running on its
// old context until it switches away.
static struct task_context *running_ctx;
// A context released while it was still running, freed once it is not.
static struct task_context *zombie_ctx;
static struct task_context *spare_ctx[TASK_SPARE_MAX];
static int spare_count;

static struct task_context *new_task_context( void ){
	struct task_context *ctx;
	size_t page;

	if( spare_count > 0 ){
		return spare_ctx[--spare_count];
	}
	ctx = (struct task_context *)malloc( sizeof(struct task_context) );
	if( ctx == NULL ){
		RTFatal("Couldn't allocate a task");
	}
#ifdef __EMSCRIPTEN__
	ctx->guard_size = ASYNC_STACK_SIZE;
	ctx->map_size = ASYNC_STACK_SIZE + TASK_STACK_SIZE;
	ctx->map = (char *)memalign( 16, ctx->map_size );
	if( ctx->map == NULL ){
		free( ctx );
		RTFatal("Couldn't allocate a stack for a task");
	}
	return ctx;
#else
	page = (size_t)sysconf( _SC_PAGESIZE );
	ctx->guard_size = page;
	ctx->map_size = page + ((TASK_STACK_SIZE + page - 1) / page) * page;
	ctx->map = (char *)mmap( NULL, ctx->map_size, PROT_READ | PROT_WRITE,
				MAP_PRIVATE | MAP_ANONYMOUS, -1, 0 );
	if( ctx->map == (char *)MAP_FAILED ){
		free( ctx );
		RTFatal("Couldn't allocate a stack for a task");
	}
	// The stack grows down: a task that overflows it hits this page and
	// faults, instead of overwriting other memory.
	mprotect( ctx->map, page, PROT_NONE );
	return ctx;
#endif
}

static void free_task_context( struct task_context *ctx ){
	if( ctx->map != NULL && spare_count < TASK_SPARE_MAX ){
		spare_ctx[spare_count++] = ctx;
		return;
	}
	if( ctx->map != NULL ){
#ifdef __EMSCRIPTEN__
		free( ctx->map );
#else
		munmap( ctx->map, ctx->map_size );
#endif
	}
	free( ctx );
}

// Frees a context released while it was running, once something else runs.
static void reap_zombie( void ){
	if( zombie_ctx != NULL && zombie_ctx != running_ctx ){
		free_task_context( zombie_ctx );
		zombie_ctx = NULL;
	}
}
#endif

/**********************/
/* Exported variables */
/**********************/
struct tcb *tcb;
int tcb_size;
int current_task;
// Windows/Linux/FreeBSD
double clock_period = 0.001;  // the steps of time() on Windows; elsewhere they are smaller

/*******************/
/* Local variables */
/*******************/
/*
 * The active tasks. They used to be in two plain lists that the scheduler
 * walked at every switch, so a switch took longer the more tasks there were.
 *
 * Time-share tasks are in a list, the newest first. Those that have runs left
 * are in a second list too, in the same order: the first of these is the next
 * to run.
 *
 * Real-time tasks are in a heap: rt_heap[0] is the one with the earliest
 * max_time and, among equals, the newest.
 *
 * All of these hold indexes into tcb[], which moves when it grows.
 */
#define NO_TASK (-1)
#define NOT_LISTED (-2)
static int ts_first, ts_last;
static int ready_first, ready_last;
static int *rt_heap = NULL;
static int rt_count = 0, rt_room = 0;
static double next_order = 0.0;

// Where to look first for a task id: task_slot[id % its size] is an index into tcb[].
static int *task_slot = NULL;
static int task_slot_size = 0;      // a power of two

static int clock_stopped = FALSE;
static int id_wrap = FALSE; // have task id's wrapped around? (very rare)
static double next_task_id = 1.0;


/*********************/
/* Declared functions */
/*********************/

#include "alldefs.h"
static void init_task( intptr_t tx );
static void run_current_task( int task );

/*********************/
/* Defined functions */
/*********************/

static void unlist_task(int task)
// a new task is in none of the lists
{
	tcb[task].next = tcb[task].prev = NOT_LISTED;
	tcb[task].ready_next = tcb[task].ready_prev = NOT_LISTED;
	tcb[task].heap_at = NOT_LISTED;
	tcb[task].order = 0.0;
}

static void ready_append(int task)
{
	tcb[task].ready_next = NO_TASK;
	tcb[task].ready_prev = ready_last;
	if (ready_last == NO_TASK)
		ready_first = task;
	else
		tcb[ready_last].ready_next = task;
	ready_last = task;
}

static void ready_delete(int task)
// Take a task out of the list of those with runs left (if it's there).
{
	int next = tcb[task].ready_next, prev = tcb[task].ready_prev;

	if (next == NOT_LISTED)
		return;
	if (prev == NO_TASK)
		ready_first = next;
	else
		tcb[prev].ready_next = next;
	if (next == NO_TASK)
		ready_last = prev;
	else
		tcb[next].ready_prev = prev;
	tcb[task].ready_next = tcb[task].ready_prev = NOT_LISTED;
}

static void ts_insert(int task)
// Add a task to the time-share tasks, before all the others.
{
	tcb[task].prev = NO_TASK;
	tcb[task].next = ts_first;
	if (ts_first == NO_TASK)
		ts_last = task;
	else
		tcb[ts_first].prev = task;
	ts_first = task;

	if (tcb[task].runs_left > 0) {
		tcb[task].ready_prev = NO_TASK;
		tcb[task].ready_next = ready_first;
		if (ready_first == NO_TASK)
			ready_last = task;
		else
			tcb[ready_first].ready_prev = task;
		ready_first = task;
	}
}

static void ts_delete(int task)
// Take a task out of the time-share tasks (if it's there).
{
	int next = tcb[task].next, prev = tcb[task].prev;

	if (next == NOT_LISTED)
		return;
	ready_delete(task);
	if (prev == NO_TASK)
		ts_first = next;
	else
		tcb[prev].next = next;
	if (next == NO_TASK)
		ts_last = prev;
	else
		tcb[next].prev = prev;
	tcb[task].next = tcb[task].prev = NOT_LISTED;
}

static int rt_before(int a, int b)
// Does real-time task a go before b?
{
	if (tcb[a].max_time != tcb[b].max_time)
		return tcb[a].max_time < tcb[b].max_time;
	return tcb[a].order > tcb[b].order;
}

static void rt_place(int at, int task)
{
	rt_heap[at] = task;
	tcb[task].heap_at = at;
}

static void rt_moved(int task)
// Put a real-time task (if it's active) in its place after its max_time changed.
{
	int at = tcb[task].heap_at, up, down;

	if (at == NOT_LISTED)
		return;
	while (at > 0 && rt_before(task, rt_heap[up = (at - 1) / 2])) {
		rt_place(at, rt_heap[up]);
		at = up;
	}
	while ((down = 2 * at + 1) < rt_count) {
		if (down + 1 < rt_count && rt_before(rt_heap[down + 1], rt_heap[down]))
			down++;
		if (!rt_before(rt_heap[down], task))
			break;
		rt_place(at, rt_heap[down]);
		at = down;
	}
	rt_place(at, task);
}

static void rt_insert(int task)
// Add a task to the real-time tasks. Its max_time must be set.
{
	if (rt_count == rt_room) {
		rt_room = rt_room ? 2 * rt_room : 16;
		if (rt_heap == NULL)
			rt_heap = (int *)EMalloc(rt_room * sizeof(int));
		else
			rt_heap = (int *)ERealloc((char *)rt_heap, rt_room * sizeof(int));
	}
	tcb[task].order = next_order;
	next_order += 1.0;
	rt_place(rt_count++, task);
	rt_moved(task);
}

static void rt_delete(int task)
// Take a task out of the real-time tasks (if it's there).
{
	int at = tcb[task].heap_at, last;

	if (at == NOT_LISTED)
		return;
	tcb[task].heap_at = NOT_LISTED;
	last = rt_heap[--rt_count];
	if (last != task) {
		rt_place(at, last);
		rt_moved(last);
	}
}

static void remember_slot(int task)
// Note where a task is, for find_task().
{
	int i;

	if (task_slot_size < 2 * tcb_size) {
		if (task_slot != NULL)
			EFree((char *)task_slot);
		task_slot_size = task_slot_size ? 2 * task_slot_size : 16;
		task_slot = (int *)EMalloc(task_slot_size * sizeof(int));
		for (i = 0; i < task_slot_size; i++)
			task_slot[i] = 0;
		for (i = 0; i < tcb_size; i++)
			task_slot[(int64_t)tcb[i].tid & (task_slot_size - 1)] = i;
	}
	task_slot[(int64_t)tcb[task].tid & (task_slot_size - 1)] = task;
}

static int find_task(double tid)
// Find internal task number, given external task id. -1 if there is none.
{
	int i;

	if (tid >= 0.0 && tid <= TASK_ID_MAX) {
		i = task_slot[(int64_t)tid & (task_slot_size - 1)];
		if (tcb[i].tid == tid)
			return i;
		// two ids can share a place there
		for (i = 0; i < tcb_size; i++) {
			if (tcb[i].tid == tid)
				return i;
		}
	}
	return -1;
}

void InitTask()
// initialize the first (top-level) task - task id 0
{   
	
	
	tcb = (struct tcb *)EMalloc(sizeof(struct tcb)); // allocate one entry
	tcb[0].rid = -1;
	tcb[0].tid = 0.0;
	tcb[0].type = T_TIME_SHARE;
	tcb[0].status = ST_ACTIVE;
	tcb[0].start = 0.0;
	tcb[0].min_inc = 0.0;
	tcb[0].max_inc = 0.0;
	tcb[0].min_time = 1.0;
	tcb[0].max_time = 1.0;
	tcb[0].runs_left = 1;
	tcb[0].runs_max = 1;
	tcb[0].args = 0;
	unlist_task(0);
	
#ifdef ERUNTIME 
	tcb[0].mode = TRANSLATED_TASK;
#ifdef _WIN32
	tcb[0].impl.translated.task = ConvertThreadToFiber( 0 );
#else
	// Task 0 runs on the program's own stack; swapcontext() fills in its
	// context when it first switches to another task.
	running_ctx = (struct task_context *)malloc( sizeof(struct task_context) );
	if( running_ctx == NULL ){
		RTFatal("Couldn't allocate a task");
	}
	running_ctx->map = NULL;
	running_ctx->map_size = 0;
	running_ctx->guard_size = 0;
#ifdef __EMSCRIPTEN__
	{
		static char async_stack[ASYNC_STACK_SIZE] __attribute__((aligned(16)));

		running_ctx->holders = NULL;
		emscripten_fiber_init_from_current_context( &running_ctx->fiber, async_stack, sizeof async_stack );
	}
#endif
	running_ctx->tx = 0;
	tcb[0].impl.translated.task = running_ctx;
#endif
#else
	// I don't think this is correct (unless we're assuming this for the front end to use).
	// I'm trying to leave this prospect open, but not worrying too much about it right now.
	//tcb[0].impl.translated.task = pthread_self();
	//pthread_mutex_init(&global_mutex, NULL); // TODO error handling
	//pthread_mutex_lock(&global_mutex);

	tcb[0].mode = INTERPRETED_TASK;
	// these things will be set when task 0 yields for the first time
	tcb[0].impl.interpreted.pc = (intptr_t *)1; 
	tcb[0].impl.interpreted.expr_max = NULL;
	tcb[0].impl.interpreted.expr_limit = NULL;
	tcb[0].impl.interpreted.expr_top = NULL;
	tcb[0].impl.interpreted.expr_stack = NULL;
	tcb[0].impl.interpreted.stack_size = 0; 
#endif  



	tcb_size = 1;
	
	ts_first = ts_last = ready_first = ready_last = NO_TASK;
	rt_count = 0;
	ts_insert(0);    // this ts task only
	remember_slot(0);
	
	current_task = 0;
}

void terminate_task(int task)
// mark a task for deletion (task is the internal task number)
{
	if (tcb[task].type == T_REAL_TIME) {
		rt_delete(task);
	}
	else {    
		ts_delete(task);
	}
	tcb[task].status = ST_DEAD; // its tcb entry will be recycled later
	// A dead translated task keeps its fiber or context, on whose stack this
	// may be running, so that recycling its tcb entry frees the stack.
}

#ifdef _WIN32
#ifndef CREATE_WAITABLE_TIMER_HIGH_RESOLUTION
#define CREATE_WAITABLE_TIMER_HIGH_RESOLUTION 2
#endif

static void wait_windows(double t)
// Sleep() lasts until a tick of Windows' clock, and these are about 16 ms
// apart. This timer does not wait for them.
{
	static HANDLE timer = NULL;
	static int tried = 0;
	LARGE_INTEGER due;

	if (!(t > 0.0)) {
		Sleep(0);
		return;
	}
	if (!tried) {
		tried = 1;
		timer = CreateWaitableTimerExW(NULL, NULL, 
			CREATE_WAITABLE_TIMER_HIGH_RESOLUTION, TIMER_ALL_ACCESS);
		// NULL before Windows 10 version 1803
	}
	if (t > 1e11) {
		t = 1e11; // more would not fit
	}
	due.QuadPart = -(LONGLONG)ceil(10000000.0 * t); // negative: from now on
	if (timer == NULL || !SetWaitableTimer(timer, &due, 0, NULL, NULL, FALSE) ||
		WaitForSingleObject(timer, INFINITE) != WAIT_OBJECT_0) {
		Sleep(t < 4000000.0 ? (DWORD)floor(1000.0 * t) : 4000000000u);
	}
}
#endif

#ifdef __APPLE__
static int wait_exactly(const struct timespec *how_long)
// macOS lets nanosleep() and select() last far longer than asked, to save power:
// 20 ms became 60. It does not do that to kevent(). Returns 0 if it cannot wait.
{
	static int queue = -1;
	struct kevent none;

	if (queue == -1) {
		queue = kqueue();
		if (queue == -1)
			return 0;
		fcntl(queue, F_SETFD, FD_CLOEXEC);
	}
	if (kevent(queue, NULL, 0, &none, 1, how_long) == -1 && errno != EINTR) {
		if (errno == EBADF)
			queue = -1; // a process made by fork() does not have it
		return 0;
	}
	return 1;
}
#endif

double Wait(double t)
// Wait for a while 
{   
#ifdef _WIN32

	wait_windows(t);
	
#elif defined(__EMSCRIPTEN__)

	emscripten_sleep((unsigned)floor(1000.0 * t)); // nanosleep() would freeze the page

#else // _WIN32
	
	double t_int, t_frac;
	int it;
	long itsme;
	struct timespec req;

	t_int  = floor(t);
	it     = (int) t_int;
	t_frac = t - t_int;
	itsme  = (long) floor(1000000000.0 * t_frac);

	req.tv_sec  = it;
	req.tv_nsec = itsme;
#ifdef __APPLE__
	if (!wait_exactly(&req))
#endif
	nanosleep(&req, NULL);
	
#endif // __unix
	return current_time();
}

// Created by the translator:
extern struct routine_list _00[];
static void call_task(int rid, object args) 
/* translated code: call a task for the first time, passing its arguments */
{
	s1_ptr args_ptr;
	object_ptr base_ptr;
	int *proc_addr;
	int num_args, i;
	
	// call_proc(p, args) 
	args_ptr = SEQ_PTR_U(args);
	base_ptr = args_ptr->base;
	proc_addr = (int *)_00[rid].addr;
	num_args = args_ptr->length;
	
	for (i = 1; i <= num_args; i++) {
		// Ref each argument
		Ref(*(base_ptr+i));
	}
	
#ifdef __EMSCRIPTEN__
	neu_web_call((object)proc_addr, 0, num_args, base_ptr + 1);
#else
	switch(num_args) {
		case 0:
			(*(void (*)())proc_addr)(
							);
			break;
		
		case 1:
			(*(void (*)())proc_addr)(
							*(base_ptr+1)
							);
			break;
		
		case 2:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2)
							);
			break;
		
		case 3:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3)
							);
			break;
	
		case 4:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3), 
							*(base_ptr+4)
							);
			break;
	
		case 5:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3), 
							*(base_ptr+4), 
							*(base_ptr+5)
							);
			break;
	
		case 6:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3), 
							*(base_ptr+4), 
							*(base_ptr+5), 
							*(base_ptr+6)
							);
			break;
	
		case 7:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3), 
							*(base_ptr+4), 
							*(base_ptr+5), 
							*(base_ptr+6), 
							*(base_ptr+7)
							);
			break;
	
		case 8:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3), 
							*(base_ptr+4), 
							*(base_ptr+5), 
							*(base_ptr+6), 
							*(base_ptr+7), 
							*(base_ptr+8)
							);
			break;
	
		case 9:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3), 
							*(base_ptr+4), 
							*(base_ptr+5), 
							*(base_ptr+6), 
							*(base_ptr+7), 
							*(base_ptr+8), 
							*(base_ptr+9)
							);
			break;
		
		case 10:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3), 
							*(base_ptr+4), 
							*(base_ptr+5), 
							*(base_ptr+6), 
							*(base_ptr+7), 
							*(base_ptr+8), 
							*(base_ptr+9), 
							*(base_ptr+10)
							);
			break;
	
		case 11:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3), 
							*(base_ptr+4), 
							*(base_ptr+5), 
							*(base_ptr+6), 
							*(base_ptr+7), 
							*(base_ptr+8), 
							*(base_ptr+9), 
							*(base_ptr+10),
							*(base_ptr+11)
							);
			break;
	
		case 12:
			(*(void (*)())proc_addr)(
							*(base_ptr+1), 
							*(base_ptr+2), 
							*(base_ptr+3), 
							*(base_ptr+4), 
							*(base_ptr+5), 
							*(base_ptr+6), 
							*(base_ptr+7), 
							*(base_ptr+8), 
							*(base_ptr+9), 
							*(base_ptr+10),
							*(base_ptr+11),
							*(base_ptr+12)
							);
			break;
	
		
		default:
			RTFatal("the Translator supports a maximum of 12 arguments for tasks"); 
	}
#endif
	
	// task returns (i.e. it's finished and should now be terminated)
	terminate_task(current_task);
	
	scheduler(current_time()); // this call stack is going to die soon
}

void task_yield()
// temporarily stop running this task, and give the scheduler a chance
// to pick a new task
{   
	double now;
	
	now = current_time();
	if (tcb[current_task].status == ST_ACTIVE) {
		if (tcb[current_task].runs_left > 0) {
			tcb[current_task].runs_left -= 1;
			if (tcb[current_task].runs_left == 0)
				ready_delete(current_task);
		}
		
		if (tcb[current_task].type == T_REAL_TIME) {
			if (tcb[current_task].runs_max > 1 && 
				fabs(tcb[current_task].start - now) < 1e-6) {
				// Quick run of rapid-cycling task - clock hasn't even ticked.
				// N.B. due to f.p. fuzz, "equal" numbers might differ
				// in the 15th or so decimal digit.
				
				if (tcb[current_task].runs_left == 0) {
					// avoid excessive number of runs per clock period
					
					tcb[current_task].runs_left = tcb[current_task].runs_max;
					
					tcb[current_task].min_time = now + 
												 tcb[current_task].min_inc;
					tcb[current_task].max_time = now + 
												 tcb[current_task].max_inc;
				}
				else {
					// let it run multiple times per tick
				}
			}
			else {
				tcb[current_task].min_time = now + 
											 tcb[current_task].min_inc;
				tcb[current_task].max_time = now + 
											 tcb[current_task].max_inc;
			}
			rt_moved(current_task);
		}
	}
	scheduler(now);
}

static int which_task(double tid)
// find internal task number, given external task id
{   
	int i = find_task(tid);

	if (i < 0)
		RTFatal("Invalid task id: %10.3g", tid);
	return i;
}


void task_schedule(object task, object sparams)
// schedule a task by linking it into the real-time tcb queue,
// or the time sharing tcb queue
{
	
	double now, d;
	int repeats;
	object min, max;
	double min_dbl, max_dbl, dtask;
	
	if (IS_ATOM_INT(task))
		dtask = (double)task;
	else if (IS_ATOM_DBL(task))
		dtask = DBL_PTR(task)->dbl;
	else
		RTFatal("task id must not be a sequence");
	
	task = (object)which_task(dtask);
	
	if IS_ATOM(sparams) {
		// time-sharing
		if (IS_ATOM_INT(sparams)) {
			repeats = sparams;
		}
		else {
			d = DBL_PTR(sparams)->dbl;
			if (d <= 0.0 || d >= MAXINT_DBL_PLUS1) {
				repeats = -1;
			}
			else {
				repeats = (int)d;
			}
		}
		if (repeats <= 0) {
			RTFatal("number of executions must be an integer value greater than 0");
		}
			
		//tcb[task].runs_left = repeats;  // current execution count
		tcb[task].runs_max = repeats;   // max execution count
		if (tcb[task].type == T_REAL_TIME) {
			rt_delete(task);
			// It may have up to 1000000000 left from a very short min time.
			if (tcb[task].runs_left > repeats)
				tcb[task].runs_left = repeats;
		}
		if (tcb[task].type == T_REAL_TIME ||
			tcb[task].status == ST_SUSPENDED) {
			ts_insert(task);
		}
		tcb[task].type = T_TIME_SHARE;
	}
	else {
		// real-time
		sparams = (object)SEQ_PTR_U(sparams);
			
		if (((s1_ptr)sparams)->length != 2) {
			RTFatal("second argument must be {min-time, max-time}");
		}
		min = *(((s1_ptr)sparams)->base+1);
		max = *(((s1_ptr)sparams)->base+2);
		if (!IS_ATOM(min) || !IS_ATOM(max)) {
			RTFatal("min and max times must be atoms");
		}
		if (IS_ATOM_INT(min))
			min_dbl = (double)min;
		else
			min_dbl = DBL_PTR(min)->dbl;
		if (IS_ATOM_INT(max))
			max_dbl = (double)max;
		else
			max_dbl = DBL_PTR(max)->dbl;
		if (min_dbl < 0.0 || max_dbl < 0.0) {
			RTFatal("min and max times must be greater than or equal to 0");
		}
		if (min_dbl > max_dbl) {
			RTFatal("task min time must be <= task max time");
		}
		tcb[task].min_inc = min_dbl;
		
		if (min_dbl < clock_period / 2.0) {
			// allow multiple runs per clock period
			if (min_dbl > 1.0e-9) {
				tcb[task].runs_max =  EUFLOOR(clock_period / min_dbl);
			}
			else {
				// avoid divide by zero or almost zero
				tcb[task].runs_max = 1000000000;  // arbitrary, large
			}
		}
		else {
			tcb[task].runs_max = 1;
		}
		tcb[task].max_inc = max_dbl;
			
		now = current_time();
		tcb[task].min_time = now + min_dbl;
		tcb[task].max_time = now + max_dbl;
		tcb[task].start = now; // not exact
			
		if (tcb[task].type == T_TIME_SHARE) {
			ts_delete(task);
		}
		if (tcb[task].type == T_TIME_SHARE ||
			   tcb[task].status == ST_SUSPENDED) {
			rt_insert(task);
		}
		else {
			rt_moved(task);
		}
		tcb[task].type = T_REAL_TIME;
	}
	tcb[task].status = ST_ACTIVE;
}

void task_suspend(object a)
// suspend a task
{
	double tid; // external task id
	int task;   // internal task number
	
	if (IS_ATOM_INT(a)) {
		tid = (double)a;
	}
	else if (IS_ATOM(a)) {
		tid = DBL_PTR(a)->dbl;
	}
	else {
		RTFatal("a task id must be an atom");
	}

	task = which_task(tid);
	
	tcb[task].status = ST_SUSPENDED;
	tcb[task].max_time = TASK_NEVER;
	
	if (tcb[task].type == T_REAL_TIME) {
		rt_delete(task);
	}    
	else {  
		ts_delete(task);
	}
}

object task_list()
// Make a sequence of the tid's of all non-dead tasks.
// Translator assumes they are all doubles.
{
	s1_ptr s;
	object ss;
	int i;
	
	s = (s1_ptr)NewS1(0);  // start with empty sequence
	ss = MAKE_SEQ(s);
	
	for (i = 0; i < tcb_size; i++) {
		if (tcb[i].status != ST_DEAD) {
			Append((object_ptr)&ss, ss, NewDouble(tcb[i].tid));
		}
	}
	
	return ss;
}

object task_status(object a)
{
	int r, t;
	double tid;
	
	if (IS_ATOM_INT(a)) {
		tid = (double)a;
	}
	else if (IS_ATOM(a)) {
		tid = DBL_PTR(a)->dbl;
	}
	else {
		RTFatal("a task id must be an atom");
	}
	r = -1;
	
	t = find_task(tid);
	if (t >= 0) {
		if (tcb[t].status == ST_ACTIVE) {
			r = 1;
		}
		else if (tcb[t].status == ST_SUSPENDED) {
			r = 0;
		}
	}
	
	return r;
}

static double save_clock = -1.0;

void task_clock_stop()
// stop the scheduler clock 
{
	if (!clock_stopped) {
		save_clock = current_time();
		clock_stopped = TRUE;
	}
}

void task_clock_start()
// resume the scheduler clock   
{
	int i;
	double shift;
	
	if (clock_stopped) {
		if (save_clock >= 0 && save_clock < current_time()) {
			shift = current_time() - save_clock;
			for (i = 0; i < tcb_size; i++) {
				tcb[i].min_time += shift;
				tcb[i].max_time += shift;
			}
		}
		clock_stopped = FALSE;
	}
}

#ifndef ERUNTIME
object task_create(object r_id, object args)
// Create a new task for the interpreter - return a double task id - assumed by Translator
{
	symtab_ptr sub;
	struct tcb *new_entry;
	int recycle, recycle_size, i, j, proc_args;
	double id, t;
	
	
	
	r_id = (object)routine_number("task_create", r_id);

  
	if ( r_id < 0 || r_id >= e_routine_next)
		RTFatal("invalid routine id");
	sub = e_routine[r_id];
	
	if (sub->token != PROC) {
		RTFatal("specify the routine id of a procedure, not a function or type");
	} 
	
	if (!IS_SEQUENCE(args))
		RTFatal("Argument list must be a sequence");

	proc_args = sub->u.subp.num_args; 
	
	if (SEQ_PTR_U(args)->length != proc_args) {
		RTFatal("Incorrect number of arguments (passing %d where %d are expected)",
				SEQ_PTR_U(args)->length, proc_args);
	}
	
	recycle = -1;
	recycle_size = -1;
 
	for (i = 0; i < tcb_size; i++) {  
		if (tcb[i].status == ST_DEAD) {
			// this task is dead, can recycle its entry 
			// (but not its external task id)
			// try to pick ST_DEAD task with biggest stack space
			// (this mainly helps translated code, but also helps interpeter)
			if (tcb[i].impl.interpreted.stack_size > recycle_size) {
				recycle_size = tcb[i].impl.interpreted.stack_size;
				recycle = i;
			}
		}
	}
	
	if (recycle == -1) {
		// nothing is ST_DEAD, must expand the tcb
		tcb_size++;
		// n.b. tcb could get moved because of this:
		tcb = (struct tcb *)ERealloc((char *)tcb, sizeof(struct tcb) * tcb_size);
		new_entry = &tcb[tcb_size-1];
	}
	else {
		// found a ST_DEAD task
		// release the call stack 
		if (tcb[recycle].impl.interpreted.expr_stack != NULL) {
			EFree((char *)tcb[recycle].impl.interpreted.expr_stack);
		}
		DeRef(tcb[recycle].args);
		new_entry = &tcb[recycle];
	}
	
	// initially it's suspended
	new_entry->rid = r_id;  // always an integer - no Ref()
	
	new_entry->tid = next_task_id;
	new_entry->type = T_REAL_TIME;
	new_entry->status = ST_SUSPENDED;
	new_entry->start = 0.0;
	new_entry->min_inc = 0.0;
	new_entry->max_inc = 0.0;
	new_entry->min_time = 0.0;
	new_entry->max_time = TASK_NEVER;
	new_entry->runs_left = 1;
	new_entry->runs_max = 1;
	unlist_task(new_entry - tcb);
	remember_slot(new_entry - tcb);
	new_entry->mode = INTERPRETED_TASK;
	
	new_entry->args = args;
	Ref(args);
	
	// interpreter sets these things when the task executes for the first time
	new_entry->impl.interpreted.pc = NULL;


	new_entry->impl.interpreted.expr_max = NULL;
	new_entry->impl.interpreted.expr_limit = NULL;
	new_entry->impl.interpreted.expr_top = NULL;
	new_entry->impl.interpreted.expr_stack = NULL;
	new_entry->impl.interpreted.stack_size = 0;
	
	id = next_task_id;
	
	// choose task id for next time
	if (!id_wrap && next_task_id < TASK_ID_MAX) {
		next_task_id += 1.0;
	}
	else {
		// extremely rare
		id_wrap = TRUE;  // id's have wrapped
		for (t = 1.0; t <= TASK_ID_MAX; t += 1.0) { 
			next_task_id = t;
			for (j = 0; j < tcb_size; j++) {
				if (next_task_id == tcb[j].tid) {
					next_task_id = 0.0;
					break;  // this id is still in use
				}
			}
			if (next_task_id > 0) {
				break;   // found unused id for next time
			}
		}
		// must have found one - couldn't have trillions of non-dead tasks!
	}
	
	return NewDouble(id);
}
#endif

TASK_HANDLE stale_task = 0;

void release_task( TASK_HANDLE task ){
	#ifdef _WIN32
	DeleteFiber( task );
	#else
	free_task_context( (struct task_context *)task );
	#endif
}

void release_task_later( TASK_HANDLE task ){
	#ifdef _WIN32
	if( stale_task != 0 ){
		release_task( stale_task );
	}
	stale_task = task;
	#else
	// task is running right now; it keeps its stack until it switches away.
	reap_zombie();
	zombie_ctx = (struct task_context *)task;
	#endif
}

object ctask_create(object r_id, object args)
// Create a new task for translated code - return a double task id - assumed by Translator
{
	
	
	struct tcb *new_entry;
	int recycle, i, j, proc_args;
	double id, t;
	
	
	r_id = (object)routine_number("task_create", r_id);

	if ((unsigned)(r_id) >= 0xFFFFFF00) // small negatives will be caught
		RTFatal("invalid routine id");

	if (!IS_SEQUENCE(args))
		RTFatal("Argument list must be a sequence");

#ifdef ERUNTIME
	if (r_id < 0 || r_id >= routine_count())
		RTFatal("invalid routine id");
	if (!_00[r_id].is_proc)
		RTFatal("specify the routine id of a procedure, not a function or type");
#endif
	proc_args = _00[r_id].num_args;

	
	if (SEQ_PTR_U(args)->length != proc_args) {
		RTFatal("Incorrect number of arguments (passing %d where %d are expected)",
				SEQ_PTR_U(args)->length, proc_args);
	}
	
	recycle = -1;

	for (i = 0; i < tcb_size; i++) { 
    
		if (tcb[i].status == ST_DEAD) {
			// this task is dead, can recycle its entry 
			// (but not its external task id)
			recycle = i;
			break;
		}
	}
	
	if (recycle == -1) {
		// nothing is ST_DEAD, must expand the tcb
		tcb_size++;
		// n.b. tcb could get moved because of this:
		tcb = (struct tcb *)ERealloc((char *)tcb, sizeof(struct tcb) * tcb_size);
		new_entry = &tcb[tcb_size-1];
		recycle = tcb_size-1;
	}
	else {
		// found a ST_DEAD task
		DeRef(tcb[recycle].args);
		new_entry = &tcb[recycle];
		if( new_entry->mode == TRANSLATED_TASK && new_entry->impl.translated.task != 0 ){
			if( recycle == current_task ){
				// we can't release it from itself, or the entire proces would die
				release_task_later( new_entry->impl.translated.task );
			}
			else{
				release_task( new_entry->impl.translated.task );
			}
		}
	}
	
	// initially it's suspended
	new_entry->rid = r_id;  // always an integer - no Ref()
	
	new_entry->tid = next_task_id;
	new_entry->type = T_REAL_TIME;
	new_entry->status = ST_SUSPENDED;
	new_entry->start = 0.0;
	new_entry->min_inc = 0.0;
	new_entry->max_inc = 0.0;
	new_entry->min_time = 0.0;
	new_entry->max_time = TASK_NEVER;
	new_entry->runs_left = 1;
	new_entry->runs_max = 1;
	unlist_task(new_entry - tcb);
	remember_slot(new_entry - tcb);
	new_entry->mode = TRANSLATED_TASK;
	
	new_entry->args = args;
	Ref(args);
	
	// interpreter sets these things when the task executes for the first time
	new_entry->impl.translated.task = (TASK_HANDLE) NULL;

	id = next_task_id;
	
	// choose task id for next time
	if (!id_wrap && next_task_id < TASK_ID_MAX) {
		next_task_id += 1.0;
	}
	else {
		// extremely rare
		id_wrap = TRUE;  // id's have wrapped
		for (t = 1.0; t <= TASK_ID_MAX; t += 1.0) { 
			next_task_id = t;
			for (j = 0; j < tcb_size; j++) {
				if (next_task_id == tcb[j].tid) {
					next_task_id = 0.0;
					break;  // this id is still in use
				}
			}
			if (next_task_id > 0) {
				break;   // found unused id for next time
			}
		}
		// must have found one - couldn't have trillions of non-dead tasks!
	}
	init_task( recycle );
	return NewDouble(id);
}

// put these scheduler vars here for translated code, to avoid register 
// and/or stack corruption complications
static int earliest_task; 

void run_task( int tx ){
#ifndef ERUNTIME
	static intptr_t **code[3];
	if( tcb[tx].mode == INTERPRETED_TASK ){
		struct tcb *tp;
		
		// save current stack info
		tp = &tcb[current_task];
		tp->impl.interpreted.pc = tpc; 
		tp->impl.interpreted.expr_stack = expr_stack;
		tp->impl.interpreted.expr_max   = expr_max; 
		tp->impl.interpreted.expr_limit = expr_limit;
		tp->impl.interpreted.expr_top   = expr_top;   
		tp->impl.interpreted.stack_size = stack_size;
		
		// load new task 
		
		current_task = earliest_task;
	
		if (tcb[current_task].impl.interpreted.pc == NULL) {
			// first time we are running this task - no stack to restore
			// call its procedure, passing the args from task_create

			InitStack(EXPR_SIZE, 0); // create its call stack
			
			// re-entrant? - ok, we use code right away
			// infinite calls to scheduler?
			code[0] = (intptr_t **)opcode(CALL_PROC);
			code[1] = (intptr_t **)&tcb[current_task].rid;
			code[2] = (intptr_t **)&tcb[current_task].args;
			tpc = (intptr_t *)&code;
		}
		else {
			// Resuming an already-started task after a task_yield().
			// Must restore its stack.
			// set up stack
			tp = &tcb[earliest_task];
			tpc = tp->impl.interpreted.pc;
			expr_stack = tp->impl.interpreted.expr_stack;
			expr_max = tp->impl.interpreted.expr_max;
			expr_limit = tp->impl.interpreted.expr_limit;
			expr_top = tp->impl.interpreted.expr_top;
			stack_size = tp->impl.interpreted.stack_size;
			restore_privates((symtab_ptr)expr_top[-1]);
			tpc += 1;    
		}
	}
	else
#endif // !ERUNTIME 
	{ // TRANSLATED_TASK
		
		if ( (tcb[earliest_task].impl.translated.task == (TASK_HANDLE)NULL) ){
			// first time we are running this task
			init_task( earliest_task );
			
		}
		
		run_current_task( earliest_task );
	}
}



#ifdef _WIN32

static void run_current_task( int task ){
	intptr_t level = c_level;

	current_task = task;
	SwitchToFiber( tcb[current_task].impl.translated.task );
	c_level = level;
}

void WINAPI exec_task( void *task ){
	struct tcb *t = &tcb[(intptr_t)task];

	call_task( t->rid, t->args );
}

static void init_task( intptr_t tx ){
	// fibers...
	tcb[tx].impl.translated.task = (TASK_HANDLE) CreateFiber( 0, exec_task, (void *)tx );
}

#else

/**
 * Where a new task's context starts: runs the task's procedure. call_task()
 * ends by switching to another task for good, so this never returns.
 */
#ifdef __EMSCRIPTEN__
static void exec_task( void *unused ){
#else
static void exec_task( void ){
#endif
	int tx = running_ctx->tx;

	reap_zombie();
	call_task( tcb[tx].rid, tcb[tx].args );
	RTFatal("A finished task was resumed");
}

/**
 * Gives task @tx a fresh context on its own stack.
 */
static void init_task( intptr_t tx ){
	struct task_context *ctx = new_task_context();

	ctx->tx = (int)tx;
#ifdef __EMSCRIPTEN__
	ctx->holders = NULL;
	emscripten_fiber_init( &ctx->fiber, exec_task, NULL, ctx->map + ctx->guard_size, ctx->map_size - ctx->guard_size,
		ctx->map, ctx->guard_size );
#else
	if( getcontext( &ctx->uc ) != 0 ){
		RTFatal("Couldn't create task %d", (int)tx);
	}
	ctx->uc.uc_stack.ss_sp = ctx->map + ctx->guard_size;
	ctx->uc.uc_stack.ss_size = ctx->map_size - ctx->guard_size;
	ctx->uc.uc_stack.ss_flags = 0;
	ctx->uc.uc_link = NULL;
	makecontext( &ctx->uc, exec_task, 0 );
#endif
	tcb[tx].impl.translated.task = ctx;
}

/**
 * Makes @task the current task and switches to its stack. Returns when some
 * task switches back to this one.
 */
static void run_current_task( int task ){
	intptr_t level = c_level;
	struct task_context *from = running_ctx;
	struct task_context *to = (struct task_context *)tcb[task].impl.translated.task;

	current_task = task;
	running_ctx = to;
#ifdef __EMSCRIPTEN__
	if( &neu_holders != NULL ){
		from->holders = neu_holders;
		neu_holders = to->holders;
	}
	emscripten_fiber_swap( &from->fiber, &to->fiber );
	if( &neu_holders != NULL ){
		neu_holders = from->holders;
	}
#else
	if( swapcontext( &from->uc, &to->uc ) != 0 ){
		RTFatal("Couldn't switch to task %d", task);
	}
#endif
	c_level = level;
	reap_zombie();
}
#endif

void scheduler(double now)
// pick the next task to run
{
	double start_time;
	int p;

	
	// find the task with the earliest MAX_TIME
	earliest_task = rt_count > 0 ? rt_heap[0] : NO_TASK;
	
	if (clock_stopped || earliest_task == -1) {
		// no real-time tasks are active
		start_time = 1.0;
		now = -1.0;
	}
	else {
		// choose a real-time task
		// when can we start? how many runs?
		start_time = tcb[earliest_task].min_time;
		
		if (earliest_task == current_task && 
			tcb[current_task].runs_left > 0) {
			// runs left - continue with the current task
		}
		else {
			if (tcb[current_task].type == T_REAL_TIME) {
				tcb[current_task].runs_left = 0;
			}
			tcb[earliest_task].runs_left = tcb[earliest_task].runs_max;
		}
	}

	if (start_time > now) {
		// No real-time task is ready to run.
		// Look for a time-share task.
		
		if (ready_first == NO_TASK) {
			// all time-share tasks are at zero, recharge them all,
			// and run the last of them
			for (p = ts_first; p != NO_TASK; p = tcb[p].next) {
				tcb[p].runs_left = tcb[p].runs_max;
				ready_append(p);
				earliest_task = p;
			}
		}
		else {
			earliest_task = ready_first;
		}

		if (earliest_task == -1) {
			// no tasks are active - no task will ever run again
			// RTFatal("no task to run") ??
			Cleanup(0);
		}
			
		if (tcb[earliest_task].type == T_REAL_TIME) {
			// no time-sharing tasks, Wait and run this real-time task
			now = Wait(start_time - now);
		}
	}

	/* we've chosen the task - now switch to it */

	tcb[earliest_task].start = now; //current_time(); 
	
	if (earliest_task == current_task) {
#ifndef ERUNTIME         
		 tpc += 1;  // continue with current task
#endif  
	}
	else {
		run_task( earliest_task );
	}
}
