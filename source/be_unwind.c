/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                    TRY AND CATCH IN TRANSLATED PROGRAMS                   */
/*                                                                           */
/*****************************************************************************/
/*
 * The C code of a try fills in a struct try_frame, which is a local variable of
 * the C function, and calls setjmp(). An error looks for the newest try of the
 * current task and unwinds the C stack up to its function. The variables of the
 * functions in between are declared with a cleanup function (OWNED in
 * euphoria.h), which lets go of their values on the way. Then it calls
 * longjmp(), and the program goes on at the catch.
 *
 * So functions pay nothing for errors that do not happen, apart from having to
 * keep their variables in order: at every call, a variable either has a
 * reference of its own to its value or has none at all.
 *
 * Only a program that has a try is linked with this file.
 */

#ifdef ERUNTIME

#include <setjmp.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifndef __EMSCRIPTEN__
#include <unwind.h>
#endif
#ifdef __APPLE__
#include <dlfcn.h>
#endif
#include "alldefs.h"
#include "be_alloc.h"
#include "be_machine.h"
#include "be_places.h"
#include "be_runtime.h"
#include "be_try.h"

/* these two are the same in include/euphoria.h */
struct try_frame {
	jmp_buf jump;
	char *place;               /* the frame of the function with the try */
	void *function;            /* that function, or 0 */
	struct try_frame *outer;
	intptr_t level;
	int task;
	object error;
	void *unwinding;
#ifdef __EMSCRIPTEN__
	struct holder *holders;
#endif
};

struct routine_place {         /* where the C function of a routine is */
	void *address;
	char *name;
	char *file;
};

#ifdef __EMSCRIPTEN__
struct holder {                /* a variable of a function that runs, or the function */
	object *variable;
	void *function;
	struct holder *outer;
};
struct holder *neu_holders = NULL;  /* those of the current task */
#endif

extern int current_task;
extern char *collect;

static struct try_frame *tries = NULL;
static struct routine_place *places = NULL;
static int place_count = 0;

static struct try_frame **current_try(void)
/* the link to the newest try of this task */
{
	struct try_frame **link = &tries;

	while (*link != NULL && (*link)->task != current_task)
		link = &(*link)->outer;
	return link;
}

static int can(void)
{
	struct try_frame *frame = *current_try();

	return frame != NULL && frame->level == c_level;
}

#ifndef __EMSCRIPTEN__
static uintptr_t function_start(struct _Unwind_Context *context, uintptr_t *here)
/* where the function starts that context is about, and a place in it */
{
	uintptr_t start = (uintptr_t)_Unwind_GetRegionStart(context);

	/* (the return address can be after the end, when the call never returns) */
	*here = (uintptr_t)_Unwind_GetIP(context) - 1;
#ifdef __APPLE__
	/* The linker for macOS makes one entry for functions next to each other that
	   save the same registers. Then start is where the first of them starts. */
	{
		Dl_info symbol;
		int low = 0, high = place_count;

		if (dladdr((void *)*here, &symbol) != 0 && (uintptr_t)symbol.dli_saddr > start
				&& (uintptr_t)symbol.dli_saddr <= *here)
			start = (uintptr_t)symbol.dli_saddr;
		/* without a symbol table, the list of routines knows most of them */
		while (low < high) {
			int middle = (low + high) / 2;

			if ((uintptr_t)places[middle].address <= *here)
				low = middle + 1;
			else
				high = middle;
		}
		if (low > 0 && (uintptr_t)places[low - 1].address > start)
			start = (uintptr_t)places[low - 1].address;
	}
#endif
	return start;
}

#if !defined(_WIN32) && (defined(__x86_64__) || defined(__aarch64__))
#ifdef __x86_64__
#define FRAME_REGISTER 6
#else
#define FRAME_REGISTER 29
#endif

static int gives_top = -1;

static _Unwind_Reason_Code see_first(struct _Unwind_Context *context, void *param)
{
	if (_Unwind_GetRegionStart(context) != (uintptr_t)*(void **)param)
		return _URC_NO_REASON;
	*(void **)param = (void *)_Unwind_GetCFA(context);
	return _URC_END_OF_STACK;
}

static __attribute__((noinline)) void find_out(void)
/* _Unwind_GetCFA() gives the top of a function's frame in the library of GCC.
   In that of LLVM it is the stack pointer, the bottom. */
{
	void *found = (void *)find_out;
	char *here = (char *)__builtin_frame_address(0);

	_Unwind_Backtrace(see_first, &found);
	gives_top = (char *)found > here && found != (void *)find_out;
}

static int has_the_try(struct _Unwind_Context *context, struct try_frame *frame)
/* Is it the turn of the function with the try? */
{
	uintptr_t function = (uintptr_t)frame->function, start, here;

	if (gives_top || frame->function == NULL)
		return (char *)_Unwind_GetCFA(context) >= frame->place;
	/* A function that it called can still have its frame register, and one
	   that is the same function, called by itself, has another. */
	if ((char *)_Unwind_GetGR(context, FRAME_REGISTER) != frame->place)
		return 0;
	start = function_start(context, &here);
	return start == function || (start < function && function <= here);
}
#else
static void find_out(void)
{
}

static int has_the_try(struct _Unwind_Context *context, struct try_frame *frame)
{
	return (char *)_Unwind_GetCFA(context) >= frame->place;
}
#endif

static _Unwind_Reason_Code look(int version, _Unwind_Action actions, _Unwind_Exception_Class kind,
	struct _Unwind_Exception *unwinding, struct _Unwind_Context *context, void *param)
/* called for each C function that the error leaves */
{
	struct try_frame *frame = (struct try_frame *)param;

	if (has_the_try(context, frame) || (actions & _UA_END_OF_STACK))
		longjmp(frame->jump, 1);
	return _URC_NO_REASON;
}

#else /* __EMSCRIPTEN__ */
static void find_out(void)
{
}
#endif

static void go(object error)
{
	struct try_frame **link = current_try(), *frame = *link;
#ifdef __EMSCRIPTEN__
	struct holder *h;
#else
	struct _Unwind_Exception *unwinding;
#endif

	JIT_WRITE_MODE(); /* the error may be from a call to C */
	if (collect != NULL) {
		/* what sprintf() had so far */
		EFree(collect);
		collect = NULL;
	}
	DropHeld();
	*link = frame->outer;
	catching--;
	frame->error = error;

#ifdef __EMSCRIPTEN__
	frame->unwinding = NULL;
	while ((h = neu_holders) != frame->holders) {
		neu_holders = h->outer;
		if (h->variable != NULL) {
			object value = *h->variable;

			*h->variable = NOVALUE;
			DeRef(value);
		}
	}
#else
	/* (not on the stack: the cleanup functions overwrite that) */
	unwinding = (struct _Unwind_Exception *)calloc(1, sizeof(struct _Unwind_Exception));
	frame->unwinding = unwinding;
	if (unwinding != NULL)
		_Unwind_ForcedUnwind(unwinding, look, frame);
#endif
	/* A function without unwind tables is in the way. What the others had is lost. */
	longjmp(frame->jump, 1);
}

static int compare_places(const void *a, const void *b)
{
	uintptr_t x = (uintptr_t)((struct routine_place *)a)->address;
	uintptr_t y = (uintptr_t)((struct routine_place *)b)->address;

	return x < y ? -1 : x > y;
}

struct trace {
	s1_ptr list;
	int skip;
	int most;
};

static void add_place(struct trace *trace, struct routine_place *place)
{
	object line = 0; /* not known, except for throw() */

	if (trace->skip > 0) {
		trace->skip--;
		return;
	}
	if (trace->list->length == 0)
		line = thrown_line;
	trace->list->length++;
	trace->list->base[trace->list->length] = call_map(NewString(place->name), NewString(place->file), line);
}

#ifndef __EMSCRIPTEN__
static _Unwind_Reason_Code trace_function(struct _Unwind_Context *context, void *param)
{
	struct trace *trace = (struct trace *)param;
	struct routine_place key, *place;
	uintptr_t here;

	key.address = (void *)function_start(context, &here);
	place = (struct routine_place *)bsearch(&key, places, place_count, sizeof key, compare_places);
	if (place == NULL)
		return _URC_NO_REASON;
	add_place(trace, place);
	return trace->list->length == trace->most ? _URC_END_OF_STACK : _URC_NO_REASON;
}

#endif

static int add_line(struct routine_line *place, void *param)
/* used by each_place() */
{
	struct trace *trace = (struct trace *)param;

	if (trace->skip > 0) {
		trace->skip--;
		return 1;
	}
	trace->list->length++;
	trace->list->base[trace->list->length] = call_map(NewString(place->routine), NewString(place->file), place->line);
	return trace->list->length < trace->most;
}

static object stack_maps(int skip_routines)
/* The routines that the error is in. A small one may be missing: the C compiler
   can make it part of the routine that calls it. */
{
	enum { MOST = 100 };
	struct trace trace;

	trace.list = NewS1(MOST);
	trace.list->length = 0;
	trace.skip = skip_routines;
	trace.most = MOST;
	if (each_place(add_line, &trace))
		goto done;
#ifdef __EMSCRIPTEN__
	{
		struct holder *h;
		int i;

		for (h = neu_holders; h != NULL && trace.list->length < MOST; h = h->outer)
			for (i = 0; h->variable == NULL && i < place_count; i++)
				if (places[i].address == h->function) {
					add_place(&trace, &places[i]);
					break;
				}
	}
#else
	_Unwind_Backtrace(trace_function, &trace);
#endif
	if (current_task == 0 && trace.list->length < MOST)
		add_place(&trace, &places[place_count]);
done:
	trace.list->base[trace.list->length + 1] = NOVALUE;
	trace.list->postfill = MOST - trace.list->length;
	thrown_line = 0;
	return MAKE_SEQ(trace.list);
}

static struct try_hooks hooks = {can, go, stack_maps};

void TryStart(struct routine_place *list)
/* when the program starts */
{
	places = list;
	while (list[place_count].address != NULL)
		place_count++;
	qsort(places, place_count, sizeof *places, compare_places);
	find_out();
	try_hooks = &hooks;
}

void TryBegin(struct try_frame *frame, void *place, void *function)
{
	frame->place = (char *)place;
	frame->function = function;
	frame->level = c_level;
	frame->task = current_task;
	frame->outer = tries;
#ifdef __EMSCRIPTEN__
	frame->holders = neu_holders;
#endif
	tries = frame;
	catching++;
}

void TryEnd(void)
{
	struct try_frame **link = current_try();

	*link = (*link)->outer;
	catching--;
}

object TryError(struct try_frame *frame)
/* what the catch gets */
{
	free(frame->unwinding);
	return frame->error;
}

#endif
