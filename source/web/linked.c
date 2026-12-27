/* Finds C routines by name in a program for the browser: see linked.h. */
#include <fenv.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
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
static int set_flags(const fexcept_t *flags, int which) { return 0; }

static const struct neu_linked libc_routines[] = {
	{"access", (void *)access, 0},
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
/* There are two libraries, whatever their files are called: raylib, and C's own
   ("" is the program itself). */
{
	if (strstr(name, "raylib") != NULL)
		return (void *)neu_linked_routines;
	if (name[0] == 0 || strstr(name, "libc") != NULL || strstr(name, "libm") != NULL)
		return (void *)libc_routines;
	return NULL;
}

void *neu_linked_routine(void *library, const char *name)
{
	const struct neu_linked *r;

	missing = 0;
	if (library != NULL)
		for (r = library == (void *)neu_linked_routines ? neu_linked_routines : libc_routines; r->name != NULL; r++)
			if (strcmp(r->name, name) == 0)
				return r->address;
	missing = 1;
	return NULL;
}

const char *neu_linked_error(void)
{
	const char *error = missing ? "this routine is not linked into the program" : NULL;
	missing = 0;
	return error;
}

void neu_linked_call(ffi_cif *cif, void (*routine)(void), void *result, void **args)
/* A routine's address is a small number here: its place in a table. */
{
	static void (*calls[8192])(void *, void **);
	static int ready = 0;
	uintptr_t at = (uintptr_t)routine;
	const struct neu_linked *r;

	if (!ready) {
		for (r = neu_linked_routines; r->name != NULL; r++)
			if ((uintptr_t)r->address < 8192)
				calls[(uintptr_t)r->address] = r->call;
		ready = 1;
	}
	if (at < 8192 && calls[at] != NULL)
		calls[at](result, args);
	else
		ffi_call(cif, routine, result, args);
}
