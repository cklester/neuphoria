/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*             WHERE AN ERROR IS IN A TRANSLATED PROGRAM                     */
/*                                                                           */
/*****************************************************************************/
/*
 * A translated program does not know at which line it is: keeping that up to
 * date would make it slower. This works it out when there is an error. The
 * return addresses on the stack tell which calls led to it, and a table at the
 * end of the program's file tells which statement each address is from.
 * places.e makes that table after neuc has linked the program. A program has
 * none if it was linked in another way, such as with -makefile. Then nothing
 * here finds a place.
 *
 * The file ends with the size of the table, 4 bytes, and "NEUPLACE". Numbers
 * in the table have 7 bits in each byte, the lowest first, and all bytes but
 * the last have 128 added. It has:
 *
 *   the number of files, and the name of each, with a 0 after it
 *   the number of routines, and for each one:
 *     a byte: 0 is the code outside routines, 1 a procedure, 2 a function, 3 a type
 *     the number of its file
 *     its name, with a 0 after it
 *   the number of nodes, and for each one:
 *     0, or the node of the call, if this is in a routine that is inlined there
 *     the number of the routine
 *     the line in its file, or 0 if that is not known
 *   a byte: whether the first address is before the function neu_main
 *   how far the first address is from there
 *   the number of rows, and for each one:
 *     how far its address is from that of the row before
 *     its node: what to add to the node of the row before. 0, 2, 4... stand for
 *     1, 2, 3... and 1, 3, 5... for 0, -1, -2...
 *
 * An address belongs to the last row that does not come after it. Node 0 is C
 * code that is not from the program.
 */

#ifdef ERUNTIME

#define _GNU_SOURCE /* for dladdr() */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef _WIN32
#include <windows.h>
#elif !defined(__EMSCRIPTEN__)
#include <dlfcn.h>
#include <unwind.h>
#endif
#ifdef __APPLE__
#include <mach-o/dyld.h>
#include <mach/mach.h>
#include <sys/ucontext.h>
#endif
#include "be_places.h"

int no_places = 0;

#if defined(__EMSCRIPTEN__) || INTPTR_MAX != INT64_MAX

int each_place(place_user use, void *param)
{
	return 0;
}

#else

extern void *neu_main;   /* in the C code that neuc makes */

struct routine {
	int kind;
	const char *file;
	const char *name;
};

struct node {
	uint32_t caller;
	uint32_t routine;
	uint32_t line;
};

struct row {
	uint32_t address;    /* from the first one */
	uint32_t node;
};

static struct routine *routines;
static struct node *nodes;
static struct row *rows;
static uint32_t row_count = 0;
static uintptr_t first_address;

static uint64_t number(const unsigned char **at)
{
	uint64_t n = 0;
	int shift = 0;

	do {
		n |= (uint64_t)(**at & 127) << shift;
		shift += 7;
	} while (*(*at)++ >= 128);
	return n;
}

static const char *text(const unsigned char **at)
{
	const char *s = (const char *)*at;

	*at += strlen(s) + 1;
	return s;
}

static FILE *own_file(void)
/* the file that the program, or this library, is in */
{
#ifdef _WIN32
	HMODULE module = NULL;
	wchar_t name[2048];

	GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
		(LPCWSTR)neu_main, &module);
	if (GetModuleFileNameW(module, name, 2048) == 0)
		return NULL;
	return _wfopen(name, L"rb");
#else
	Dl_info info;

#ifdef __APPLE__
	char name[4096];
	uint32_t size = sizeof name;

	if (dladdr(neu_main, &info) != 0 && info.dli_fname != NULL
			&& strstr(info.dli_fname, ".dylib") != NULL)
		return fopen(info.dli_fname, "rb");
	return _NSGetExecutablePath(name, &size) == 0 ? fopen(name, "rb") : NULL;
#else
	/* (for the program itself, dli_fname is what it was started with) */
	if (dladdr(neu_main, &info) != 0 && info.dli_fname != NULL
			&& strstr(info.dli_fname, ".so") != NULL)
		return fopen(info.dli_fname, "rb");
	return fopen("/proc/self/exe", "rb");
#endif
#endif
}

static long table_end(FILE *f, unsigned char *tail)
/* where the 12 bytes after the table are, or -1. They are read into tail. */
{
	long end;

	if (fseek(f, 0, SEEK_END) != 0 || (end = ftell(f)) < 12)
		return -1;
	if (fseek(f, end - 12, SEEK_SET) == 0 && fread(tail, 1, 12, f) == 12
			&& memcmp(tail + 4, "NEUPLACE", 8) == 0)
		return end - 12;
#ifdef _WIN32
	/* A signed program has its signature after the table, at a multiple of 8 bytes. */
	{
		unsigned char head[1024];
		uint32_t header, at;
		int i;

		if (fseek(f, 0, SEEK_SET) != 0 || fread(head, 1, sizeof head, f) != sizeof head)
			return -1;
		memcpy(&header, head + 60, 4);
		if (header > sizeof head - 200)
			return -1;
		memcpy(&at, head + header + 24 + 144, 4);
		for (i = 0; at > 20 && i < 8; i++)
			if (fseek(f, at - i - 12, SEEK_SET) == 0 && fread(tail, 1, 12, f) == 12
					&& memcmp(tail + 4, "NEUPLACE", 8) == 0)
				return at - i - 12;
	}
#endif
	return -1;
}

static void read_table(void)
{
	static int tried = 0;
	FILE *f;
	unsigned char tail[12], *table;
	const unsigned char *at;
	const char **files;
	uint32_t i, n, size, address = 0, node = 0;
	long end;
	int before;

	if (tried)
		return;
	tried = 1;
	f = own_file();
	if (f == NULL)
		return;
	end = table_end(f, tail);
	if (end >= 0) {
		size = tail[0] | tail[1] << 8 | tail[2] << 16 | (uint32_t)tail[3] << 24;
		/* it stays in memory: the names are used from there */
		table = size <= (uint32_t)end ? (unsigned char *)malloc(size + 1) : NULL;
		if (table != NULL && fseek(f, end - (long)size, SEEK_SET) == 0
				&& fread(table, 1, size, f) == size) {
			at = table;
			n = number(&at);
			files = (const char **)malloc((n + 1) * sizeof *files);
			for (i = 1; files != NULL && i <= n; i++)
				files[i] = text(&at);
			n = number(&at);
			routines = (struct routine *)malloc((n + 1) * sizeof *routines);
			for (i = 1; files != NULL && routines != NULL && i <= n; i++) {
				routines[i].kind = *at++;
				routines[i].file = files[number(&at)];
				routines[i].name = text(&at);
			}
			n = number(&at);
			nodes = (struct node *)malloc((n + 1) * sizeof *nodes);
			for (i = 1; routines != NULL && nodes != NULL && i <= n; i++) {
				nodes[i].caller = number(&at);
				nodes[i].routine = number(&at);
				nodes[i].line = number(&at);
			}
			before = *at++;
			first_address = number(&at);
			first_address = before ? (uintptr_t)neu_main - first_address
				: (uintptr_t)neu_main + first_address;
			n = number(&at);
			rows = (struct row *)malloc((n + 1) * sizeof *rows);
			if (files != NULL && routines != NULL && nodes != NULL && rows != NULL) {
				for (i = 0; i < n; i++) {
					uint32_t step;

					address += number(&at);
					step = number(&at);
					node += step & 1 ? -(step >> 1) : (step >> 1) + 1;
					rows[i].address = address;
					rows[i].node = node;
				}
				row_count = n;
			}
			free(files);
		}
	}
	fclose(f);
}

#ifdef _WIN32
void *exception_context = NULL; /* the CONTEXT where a machine-level exception came */
#elif defined(__APPLE__)
void *exception_context = NULL; /* the ucontext_t, for a signal */
#endif

struct walk {
	place_user use;
	void *param;
	uintptr_t called;    /* where the function starts that the last one was in, or 0 */
};

static uint32_t row_of(uintptr_t address)
/* the number of the row that address belongs to, from 1, or 0 */
{
	uint32_t low = 0, high = row_count;

	if (address < first_address || address - first_address > UINT32_MAX)
		return 0;
	address -= first_address;
	while (low < high) {
		uint32_t middle = (low + high) / 2;

		if (rows[middle].address <= address)
			low = middle + 1;
		else
			high = middle;
	}
	return low;
}

static uint32_t owner_of(uint32_t row)
/* the routine that a C function was made for: others can be inlined in it */
{
	uint32_t node = row == 0 ? 0 : rows[row - 1].node;

	while (node != 0 && nodes[node].caller != 0)
		node = nodes[node].caller;
	return node == 0 ? 0 : nodes[node].routine;
}

static uint32_t end_of(uint32_t row, uint32_t owner, int step)
/* the first or the last row, by step, of the C function that has row */
{
	uint32_t n = row, found;

	/* (the C compiler does not know the line of every instruction) */
	while ((n += step) >= 1 && n <= row_count && ((found = owner_of(n)) == owner || found == 0))
		if (found != 0)
			row = n;
	return row;
}

static uintptr_t start_of(uintptr_t address)
/* where the routine that has this address starts, or 0 */
{
	uint32_t row = row_of(address), owner = owner_of(row);

	if (owner == 0)
		return 0;
	return first_address + rows[end_of(row, owner, -1) - 1].address;
}

static int use_node(struct walk *walk, uint32_t node, int know_line)
/* returns whether to go on */
{
	static const char *kinds[] = {"", "procedure", "function", "type"};

	for (; node != 0; node = nodes[node].caller) {
		struct routine *routine = &routines[nodes[node].routine];
		struct routine_line place;

		if (!know_line && nodes[node].caller != 0)
			continue;
		place.routine = routine->name;
		place.kind = kinds[routine->kind & 3];
		place.file = routine->file;
		place.line = know_line ? nodes[node].line : 0;
		if (!walk->use(&place, walk->param))
			return 0;
	}
	return 1;
}

/* When a call is the last thing that a routine does, the C compiler can make a
   jump of it. Then the routine is not on the stack any more. But the call
   before it tells where it went first, and the jump can be found there. */

static uintptr_t called_from(uintptr_t return_address)
/* where the call went that returns there, or 0 if that is not in the code */
{
#ifdef __x86_64__
	const unsigned char *p = (const unsigned char *)return_address;
	int32_t distance;

	if (p[-5] != 0xE8)
		return 0;
	memcpy(&distance, p - 4, 4);
	return return_address + distance;
#elif defined(__aarch64__)
	uint32_t code = ((const uint32_t *)return_address)[-1];

	if (code >> 26 != 0x25)
		return 0;
	return return_address - 4 + (intptr_t)((int32_t)(code << 6) >> 4);
#else
	return 0;
#endif
}

static uintptr_t next_jump(uintptr_t *at, uintptr_t end)
/* where the next jump from *at on goes. *at becomes the address after it.
   Returns 0 if there is none. */
{
#ifdef __x86_64__
	/* (this can also find what is no jump, but that hardly ever goes to
	   the start of a function) */
	while (*at + 5 <= end) {
		const unsigned char *p = (const unsigned char *)*at;
		int32_t distance;

		(*at)++;
		if (*p == 0xE9) {
			memcpy(&distance, p + 1, 4);
			return (uintptr_t)p + 5 + distance;
		}
	}
#elif defined(__aarch64__)
	while (*at + 4 <= end) {
		uintptr_t here = *at;
		uint32_t code = *(const uint32_t *)here;

		*at += 4;
		if (code >> 26 == 5)
			return here + (intptr_t)((int32_t)(code << 6) >> 4);
	}
#endif
	return 0;
}

static int use_jumps(struct walk *walk, uintptr_t function, uintptr_t target, int depth, int *found)
/* The routine at function went to target by jumps. If they are found, uses the
   places of these, the last one first. Returns whether to go on. */
{
	uint32_t row = row_of(function), last = end_of(row, owner_of(row), 1), n;
	uintptr_t end, at = function, to, jump = 0, through = 0;
	int count = 0;

	if (last >= row_count)
		return 1;
	end = first_address + rows[last].address;
	while ((to = next_jump(&at, end)) != 0)
		if (to == target) {
			jump = at - 1;
			count++;
		}
	if (count == 0 && depth < 4) {
		/* by way of another routine? */
		for (at = function; (to = next_jump(&at, end)) != 0; ) {
			if ((to < function || to >= end) && (n = row_of(to)) != 0
					&& first_address + rows[n - 1].address == to && start_of(to) == to) {
				through = at - 1;
				if (!use_jumps(walk, to, target, depth + 1, found))
					return 0;
				if (*found)
					return use_node(walk, rows[row_of(through) - 1].node, 1);
			}
		}
	}
	if (count > 0) {
		*found = 1;
		/* if there are more, it is not known which it was */
		return use_node(walk, rows[row_of(jump) - 1].node, count == 1);
	}
	return 1;
}

static int use_address(struct walk *walk, uintptr_t address, int is_call, uintptr_t function)
/* The program is at address, or, if is_call, just before it. function is where the C
   function starts that has it. Returns whether to go on. */
{
	uint32_t row = row_of(address - is_call), n;
	uint32_t node = row == 0 ? 0 : rows[row - 1].node;

	if (node != 0) {
		uintptr_t to = is_call ? called_from(address) : 0;

		if (to != 0 && walk->called != 0 && to != walk->called
				&& (n = row_of(to)) != 0 && start_of(to) == to) {
			int found = 0;

			if (!use_jumps(walk, to, walk->called, 0, &found))
				return 0;
			if (!found && !use_node(walk, rows[n - 1].node, 0))
				return 0;
		}
		if (!use_node(walk, node, 1))
			return 0;
		walk->called = start_of(address - is_call);
	}
	else
		walk->called = function;
	return 1;
}

#ifndef _WIN32
static _Unwind_Reason_Code use_function(struct _Unwind_Context *context, void *param)
{
	int is_signal = 0;
	uintptr_t address = (uintptr_t)_Unwind_GetIPInfo(context, &is_signal);

	/* (where a signal came, on_signal() in be_machine.c added 1) */
	return use_address((struct walk *)param, address - is_signal, !is_signal, (uintptr_t)_Unwind_GetRegionStart(context))
		? _URC_NO_REASON : _URC_END_OF_STACK;
}
#endif

#ifdef __APPLE__
/* <libunwind.h> */
extern int unw_getcontext(void *context);
extern int unw_init_local(void *cursor, void *context);
extern int unw_set_reg(void *cursor, int number, uint64_t value);
extern int unw_step(void *cursor);

#ifdef __x86_64__
static uintptr_t pushed_by(uintptr_t address)
/* The unwinder of macOS only knows a function after its first instructions, which put
   registers on the stack. A stack is often full at one of these. If the program is at
   one, this returns how many bytes those before it have put there, or else -1. */
{
	const unsigned char *at = (const unsigned char *)start_of(address), *end = (const unsigned char *)address;
	uintptr_t size = 0;

	if (at == NULL)
		return -1;
	while (at < end) {
		if (*at == 0x41) /* one of the registers 8 to 15 */
			at++;
		if (*at < 0x50 || *at > 0x57)
			return -1;
		at++;
		size += 8;
	}
	if (at != end || (*at & 0xF8) != 0x50 && (at[0] != 0x41 || (at[1] & 0xF8) != 0x50)
			&& (at[0] != 0x48 || at[1] != 0x83 && at[1] != 0x81 || at[2] != 0xEC)
			&& *at != 0xE8)
		return -1;
	return size;
}
#endif

static void use_exception(struct walk *walk)
/* The unwinder of macOS cannot go from the handler of a signal to where that came. So
   this starts there. */
{
	static uint64_t context[512], cursor[2048]; /* more than enough room */
	struct _Unwind_Context *here = (struct _Unwind_Context *)cursor;
	uint64_t pc, at_start = 0;
	int i;

	unw_getcontext(context);
	unw_init_local(cursor, context);
	{
#ifdef __aarch64__
		_STRUCT_ARM_THREAD_STATE64 *state = &((ucontext_t *)exception_context)->uc_mcontext->__ss;

		pc = arm_thread_state64_get_pc(*state);
		for (i = 19; i <= 28; i++)
			unw_set_reg(cursor, i, state->__x[i]);
		unw_set_reg(cursor, 29, arm_thread_state64_get_fp(*state));
		unw_set_reg(cursor, 30, arm_thread_state64_get_lr(*state));
		unw_set_reg(cursor, 31, arm_thread_state64_get_sp(*state));
#else
		_STRUCT_X86_THREAD_STATE64 *state = &((ucontext_t *)exception_context)->uc_mcontext->__ss;

		uint64_t top = state->__rsp;

		pc = state->__rip;
		if (pushed_by(pc) != (uintptr_t)-1) {
			at_start = pc;
			top += pushed_by(pc);
			pc = *(uint64_t *)top; /* where this function was called */
			top += 8;
		}
		unw_set_reg(cursor, 3, state->__rbx);
		unw_set_reg(cursor, 6, state->__rbp);
		unw_set_reg(cursor, 7, top);
		unw_set_reg(cursor, 12, state->__r12);
		unw_set_reg(cursor, 13, state->__r13);
		unw_set_reg(cursor, 14, state->__r14);
		unw_set_reg(cursor, 15, state->__r15);
		(void)i;
#endif
	}
	/* last: it looks the function up. See on_signal() */
	unw_set_reg(cursor, -1, at_start != 0 ? pc : pc + 1);
	if ((at_start == 0 || use_address(walk, at_start, 0, start_of(at_start)))
			&& use_address(walk, pc, at_start != 0, (uintptr_t)_Unwind_GetRegionStart(here)))
		while (unw_step(cursor) > 0)
			if (!use_address(walk, (uintptr_t)_Unwind_GetIP(here), 1, (uintptr_t)_Unwind_GetRegionStart(here)))
				break;
}
#endif

int each_place(place_user use, void *param)
/* Calls use() for where the program is, then for the call that led there, and so on, as
   long as it returns TRUE. Returns FALSE if the program does not know its places. */
{
	struct walk walk = {use, param, 0};

	if (!no_places)
		read_table();
	if (no_places || row_count == 0)
		return 0;
#ifdef _WIN32
	{
		CONTEXT context;
		DWORD64 base, frame;
		void *data;
		int is_call = 1;

		if (exception_context != NULL) {
			context = *(CONTEXT *)exception_context;
			is_call = 0;
		}
		else
			RtlCaptureContext(&context);
		while (context.Rip != 0) {
			PRUNTIME_FUNCTION function = RtlLookupFunctionEntry(context.Rip - is_call, &base, NULL);

			if (!use_address(&walk, context.Rip, is_call, function == NULL ? 0 : base + function->BeginAddress))
				break;
			if (function != NULL) {
				RtlVirtualUnwind(UNW_FLAG_NHANDLER, base, context.Rip, function, &context, &data, &frame, NULL);
			}
			else {
				/* a function that does not use the stack */
				context.Rip = *(DWORD64 *)context.Rsp;
				context.Rsp += 8;
			}
			is_call = 1;
		}
	}
#else
#ifdef __APPLE__
	if (exception_context != NULL)
		use_exception(&walk);
	else
#endif
	_Unwind_Backtrace(use_function, &walk);
#endif
	return 1;
}

#endif
#endif
