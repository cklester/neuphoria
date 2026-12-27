#ifndef NEU_WEB_LINKED_H_
#define NEU_WEB_LINKED_H_

/* The C routines that are linked into a program for the browser. build.sh
   writes the table, for the routines that the program calls. */
struct neu_linked {
	const char *name;
	void *address;
	void (*call)(void *result, void **args); /* calls it; or null */
};
extern const struct neu_linked neu_linked_routines[]; /* ends with a null name */

/* In place of dlopen(), dlsym() and dlerror() */
void *neu_linked_library(const char *name);
void *neu_linked_routine(void *library, const char *name);
const char *neu_linked_error(void);

/* In place of ffi_call() */
#include <ffi.h>
void neu_linked_call(ffi_cif *cif, void (*routine)(void), void *result, void **args);

#endif
