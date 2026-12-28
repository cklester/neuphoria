/* Finds C routines by name in a program for the browser: see linked.h. */
#include <fenv.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>
#include "linked.h"

/* Routines of the C library that std/ uses. WebAssembly checks the types of a
   call, so each must be what std/ declares it to be. A time is 64 bits long in
   C here; std/datetime.e takes it to be as long as a pointer. */
static uintptr_t time_32(uintptr_t *t)
{
	uintptr_t now = (uintptr_t)time(NULL);
	if (t != NULL)
		*t = now;
	return now;
}

static struct tm *gmtime_32(const uintptr_t *t)
{
	time_t when = *t;
	return gmtime(&when);
}

static unsigned page_size(void) { return (unsigned)getpagesize(); }
static int make_folder(const char *path, int mode) { return mkdir(path, (mode_t)mode); }
static int change_mode(const char *path, int mode) { return chmod(path, (mode_t)mode); }
static int set_flags(const fexcept_t *flags, int which) { return 0; }

/* std/filesys.e looks at places of the structure that Linux has */
static int stat_linux(int version, const char *path, uint64_t *found)
{
	struct stat s;

	if (stat(path, &s) != 0)
		return -1;
	found[0] = s.st_dev;
	found[7] = s.st_blksize;
	return 0;
}

static const struct neu_linked libc_routines[] = {
	{"__xstat", (void *)stat_linux, 0},
	{"access", (void *)access, 0},
	{"chmod", (void *)change_mode, 0},
	{"feclearexcept", (void *)feclearexcept, 0},
	{"feraiseexcept", (void *)feraiseexcept, 0},
	{"fesetexceptflag", (void *)set_flags, 0},   /* there are no such flags */
	{"fetestexcept", (void *)fetestexcept, 0},
	{"getpagesize", (void *)page_size, 0},
	{"gmtime", (void *)gmtime_32, 0},
	{"mkdir", (void *)make_folder, 0},
	{"rename", (void *)rename, 0},
	{"rmdir", (void *)rmdir, 0},
	{"time", (void *)time_32, 0},
	{"unlink", (void *)unlink, 0},
	{0, 0, 0}
};

static int missing;

void *neu_linked_library(const char *name)
/* There are two libraries, whatever their files are called: raylib with raygui,
   and C's own ("" is the program itself). */
{
	if (strstr(name, "raylib") != NULL || strstr(name, "raygui") != NULL)
		return (void *)neu_linked_routines;
	if (name[0] == 0 || strstr(name, "libc") != NULL || strstr(name, "libm") != NULL)
		return (void *)libc_routines;
	return NULL;
}

static int compare_names(const void *a, const void *b)
{
	const struct neu_linked *x = *(const struct neu_linked **)a, *y = *(const struct neu_linked **)b;

	return strcmp(x->name, y->name);
}

void *neu_linked_routine(void *library, const char *name)
{
	static const struct neu_linked **sorted = NULL;
	const struct neu_linked *r;
	int low = 0, high = neu_linked_count, middle, way;

	missing = 0;
	/* NULL is what open_dll("") gives; there, and with -1, it is wherever it is */
	if (library != (void *)neu_linked_routines) {
		for (r = libc_routines; r->name != NULL; r++)
			if (strcmp(r->name, name) == 0)
				return r->address;
	}
	else {
		if (sorted == NULL) { /* raylib.e asks for more than 600 */
			sorted = malloc((neu_linked_count + 1) * sizeof *sorted);
			memcpy(sorted, neu_linked_routines, neu_linked_count * sizeof *sorted);
			qsort(sorted, neu_linked_count, sizeof *sorted, compare_names);
		}
		while (low < high) {
			middle = (low + high) / 2;
			way = strcmp(sorted[middle]->name, name);
			if (way == 0)
				return sorted[middle]->address;
			if (way < 0)
				low = middle + 1;
			else
				high = middle;
		}
	}
	missing = 1;
	return NULL;
}

const char *neu_linked_error(void)
{
	const char *error = missing ? "this routine is not linked into the program" : NULL;
	missing = 0;
	return error;
}

__attribute__((used)) void neu_linked_call(ffi_cif *cif, void (*routine)(void), void *result, void **args)
/* A routine's address is a small number here: its place in a table. */
{
	enum { MOST = 8192 };
	static void (*calls[MOST])(void *, void **);
	static int ready = 0;
	uintptr_t at = (uintptr_t)routine;
	int i;

	if (!ready) {
		for (i = 0; i < neu_linked_count; i++)
			if ((uintptr_t)neu_linked_routines[i]->address < MOST)
				calls[(uintptr_t)neu_linked_routines[i]->address] = neu_linked_routines[i]->call;
		ready = 1;
	}
	if (at < MOST && calls[at] != NULL)
		calls[at](result, args);
	else
		ffi_call(cif, routine, result, args);
}

/* call_proc() and call_func() of a translated program. Asyncify cannot see where
   such a call leads. So all go through this one, and neuc names it: then the
   routines that use it can wait. */
typedef intptr_t object;

__attribute__((noinline, used)) object neu_web_call(object address, int is_func, int count, object *a)
{
	if (is_func)
		switch (count) {
		case 0: return ((object (*)(void))address)();
		case 1: return ((object (*)(object))address)(a[0]);
		case 2: return ((object (*)(object, object))address)(a[0], a[1]);
		case 3: return ((object (*)(object, object, object))address)(a[0], a[1], a[2]);
		case 4: return ((object (*)(object, object, object, object))address)(a[0], a[1], a[2], a[3]);
		case 5: return ((object (*)(object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4]);
		case 6: return ((object (*)(object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5]);
		case 7: return ((object (*)(object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6]);
		case 8: return ((object (*)(object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]);
		case 9: return ((object (*)(object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8]);
		case 10: return ((object (*)(object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9]);
		case 11: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10]);
		case 12: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11]);
		case 13: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12]);
		case 14: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13]);
		case 15: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14]);
		case 16: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15]);
		case 17: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16]);
		case 18: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17]);
		case 19: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18]);
		case 20: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19]);
		case 21: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20]);
		case 22: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21]);
		case 23: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22]);
		case 24: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23]);
		case 25: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24]);
		case 26: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25]);
		case 27: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26]);
		case 28: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27]);
		case 29: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28]);
		case 30: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29]);
		case 31: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30]);
		case 32: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31]);
		case 33: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32]);
		case 34: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33]);
		case 35: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34]);
		case 36: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35]);
		case 37: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35], a[36]);
		case 38: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35], a[36], a[37]);
		case 39: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35], a[36], a[37], a[38]);
		case 40: return ((object (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35], a[36], a[37], a[38], a[39]);
		}
	else
		switch (count) {
		case 0: ((void (*)(void))address)(); return 0;
		case 1: ((void (*)(object))address)(a[0]); return 0;
		case 2: ((void (*)(object, object))address)(a[0], a[1]); return 0;
		case 3: ((void (*)(object, object, object))address)(a[0], a[1], a[2]); return 0;
		case 4: ((void (*)(object, object, object, object))address)(a[0], a[1], a[2], a[3]); return 0;
		case 5: ((void (*)(object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4]); return 0;
		case 6: ((void (*)(object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5]); return 0;
		case 7: ((void (*)(object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6]); return 0;
		case 8: ((void (*)(object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7]); return 0;
		case 9: ((void (*)(object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8]); return 0;
		case 10: ((void (*)(object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9]); return 0;
		case 11: ((void (*)(object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10]); return 0;
		case 12: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11]); return 0;
		case 13: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12]); return 0;
		case 14: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13]); return 0;
		case 15: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14]); return 0;
		case 16: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15]); return 0;
		case 17: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16]); return 0;
		case 18: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17]); return 0;
		case 19: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18]); return 0;
		case 20: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19]); return 0;
		case 21: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20]); return 0;
		case 22: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21]); return 0;
		case 23: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22]); return 0;
		case 24: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23]); return 0;
		case 25: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24]); return 0;
		case 26: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25]); return 0;
		case 27: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26]); return 0;
		case 28: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27]); return 0;
		case 29: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28]); return 0;
		case 30: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29]); return 0;
		case 31: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30]); return 0;
		case 32: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31]); return 0;
		case 33: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32]); return 0;
		case 34: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33]); return 0;
		case 35: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34]); return 0;
		case 36: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35]); return 0;
		case 37: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35], a[36]); return 0;
		case 38: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35], a[36], a[37]); return 0;
		case 39: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35], a[36], a[37], a[38]); return 0;
		case 40: ((void (*)(object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object, object))address)(a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12], a[13], a[14], a[15], a[16], a[17], a[18], a[19], a[20], a[21], a[22], a[23], a[24], a[25], a[26], a[27], a[28], a[29], a[30], a[31], a[32], a[33], a[34], a[35], a[36], a[37], a[38], a[39]); return 0;
		}
	fprintf(stderr, "a routine with more than %d parameters cannot be called by its id in a browser\n", 40);
	abort();
}
