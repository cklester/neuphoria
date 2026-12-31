#ifndef BE_ROUTINE_H_
#define BE_ROUTINE_H_

#include "execute.h"

/* Functions as values: see be_routine.c. (include/euphoria.h has the same struct.) */

struct routine_value {
	/* Like a map, it starts as an empty sequence does, so ref and cleanup are where
	   they are in every other object, and code that takes it for a sequence finds
	   no elements in it. */
	struct s1 s;
	intptr_t rid;               /* the routine id */
	const char *name;
	void *routine;              /* its struct routine_list or symtab_entry, or NULL */
	object end;                 /* NOVALUE, the end marker of the empty sequence */
};

#ifdef ROUTINE_MARK
#define MAKE_ROUTINE(x) MAKE_SEQ(x)
#else
#define MAKE_ROUTINE(x) ( (object) (((uintptr_t)(x) >> 3) | ROUTINE_MASK) )
#endif
#define ROUTINE_PTR(ob) ( (struct routine_value *) OBJ_ADDRESS(ob) )

/* Fill in the value of the routine with this id, with one reference. It keeps name. */
object StartRoutine(struct routine_value *r, intptr_t rid, const char *name);

/* The routine to call for x, a function or its id, with count arguments. Reports an error if
   there is none, or if it takes another number of them, or if is_func and it is a procedure. */
#ifdef ERUNTIME
struct routine_list *FindCallee(object x, int count, int is_func);
#else
symtab_ptr find_callee(object x, int count, int is_func);
#endif

/* A new one, with a copy of the name. */
object NewRoutine(intptr_t rid, const char *name);

/* Free one that has no references left. */
void neu_routine_free(struct routine_value *r);

/* The routine id in x, which is a function or a number. It may be one that does not
   exist. where names the operation for the error message. */
intptr_t routine_number(char *where, object x);

/* Is x something that the type routine takes: a function, or the id of a routine? */
int is_a_routine(object x);

/* For two functions: 0 if they are the same one, else -1 or 1, by name. */
int neu_routine_compare(object a, object b);

/* A number for hash(). It is the same in every run. */
uint64_t neu_routine_hash(object x);

/* "map", "routine", "sequence" or "atom", for error messages */
const char *kind_of(object x);

/* Report the use of a function in arithmetic and the like. */
void RoutineInExpression();

/* M_ROUTINE_VALUE: what execute.e makes of its routines, which this interpreter does
   not know. {id, name} gives a value, and a value gives its id, or -1 if it is none. */
object neu_routine_machine(object x);

#endif
