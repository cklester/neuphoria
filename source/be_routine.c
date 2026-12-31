/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                         FUNCTIONS AS VALUES                               */
/*                                                                           */
/*****************************************************************************/
/*
 * The name of a function or procedure, without parentheses, is a value: neither an
 * atom, nor a sequence, nor a map. Each routine has just one, made when the program
 * starts, so two are the same function if they are the same object. (Those of
 * execute.e are made when it asks for them.)
 */

#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "alldefs.h"
#include "be_alloc.h"
#include "be_machine.h"
#include "be_routine.h"
#include "be_runtime.h"
#include "be_symtab.h"
#include "be_try.h"

object StartRoutine(struct routine_value *r, intptr_t rid, const char *name)
{
	r->rid = rid;
	r->name = name;
	r->routine = NULL;
	r->end = NOVALUE;
	r->s.base = &r->end - 1;
	r->s.length = 0;
#ifdef ROUTINE_MARK
	r->s.postfill = ROUTINE_MARK;
#else
	r->s.postfill = 0;
#endif
	r->s.cleanup = 0;
	r->s.ref = 1;
	return MAKE_ROUTINE(r);
}

object NewRoutine(intptr_t rid, const char *name)
{
	size_t size = strlen(name) + 1;
	struct routine_value *r = (struct routine_value *)EMalloc(sizeof *r + size);

	memcpy(r + 1, name, size);
	return StartRoutine(r, rid, (char *)(r + 1));
}

#ifdef ERUNTIME
object MakeRoutine(int rid, const char *name)
/* for the constants of a translated program that are routines as values */
{
	object value = NewRoutine(rid, name);

	ROUTINE_PTR(value)->routine = &rt00[rid];
	return value;
}
#endif

void neu_routine_free(struct routine_value *r)
{
	EFree((char *)r);
}

intptr_t routine_number(char *where, object x)
{
	if (IS_ATOM_INT(x))
		return x;
	if (IS_ROUTINE(x))
		return ROUTINE_PTR(x)->rid;
	if (!IS_ATOM(x))
		RTFatal("%s: a function or its routine id was expected, not a %s", where, kind_of(x));
	return (intptr_t)get_pos_int(where, x);
}

static object whole(object x)
/* an integer that was computed as 2.0, as an integer; anything else as it is */
{
	eudouble d;

	if (!IS_ATOM_INT(x) && x != NOVALUE && IS_ATOM(x)) {
		d = DBL_PTR(x)->dbl;
		if (d >= 0 && d < 0x40000000 && d == (int)d)
			return MAKE_INT((int)d);
	}
	return x;
}

int is_a_routine(object x)
{
	x = whole(x);
	if (IS_ROUTINE(x))
		return 1;
#ifdef ERUNTIME
	return IS_ATOM_INT(x) && x >= 0 && x < routine_count();
#else
	return IS_ATOM_INT(x) && x >= 0 && x < e_routine_next;
#endif
}

#ifdef ERUNTIME
struct routine_list *FindCallee(object x, int count, int is_func)
#else
symtab_ptr find_callee(object x, int count, int is_func)
#endif
{
	intptr_t id;
	const char *name;
	int params, is_proc;

	x = whole(x);
	if (!is_a_routine(x)) {
		char what[100];

		if (x == NOVALUE)
			RTFatal("the variable that is called here has not been assigned a value");
		RTFatal("only a routine can be called, and this is %s", describe(x, what, sizeof what));
	}
	id = IS_ROUTINE(x) ? ROUTINE_PTR(x)->rid : x;
#ifdef ERUNTIME
	name = rt00[id].name;
	params = rt00[id].num_args;
	is_proc = rt00[id].is_proc;
#else
	name = e_routine[id]->name;
	params = e_routine[id]->u.subp.num_args;
	is_proc = e_routine[id]->token == PROC;
#endif
	if (is_func && is_proc)
		RTFatal("%s() does not return a value", name);
	if (params != count)
		RTFatal("%s() takes %d argument%s, not %d", name, params, params == 1 ? "" : "s", count);
#ifdef ERUNTIME
	return &rt00[id];
#else
	return e_routine[id];
#endif
}

int neu_routine_compare(object a, object b)
{
	struct routine_value *p = ROUTINE_PTR(a), *q = ROUTINE_PTR(b);
	int order;

	if (p == q)
		return 0;
	order = strcmp(p->name, q->name);
	if (order != 0)
		return order < 0 ? -1 : 1;
	return p->rid < q->rid ? -1 : p->rid > q->rid;
}

uint64_t neu_routine_hash(object x)
{
	const char *p;
	uint64_t h = UINT64_C(0xcbf29ce484222325);

	for (p = ROUTINE_PTR(x)->name; *p; p++)
		h = (h ^ (unsigned char)*p) * UINT64_C(0x100000001b3);
	return h ^ (h >> 29);
}

const char *kind_of(object x)
{
	return IS_ATOM(x) ? "atom" : IS_MAP(x) ? "map" : IS_ROUTINE(x) ? "routine" : "sequence";
}

void RoutineInExpression()
{
	RTFatal("a routine cannot be used in arithmetic, or with = < > and the like\n"
		"(to call it, write () after its name; to compare routines, use == or equal())");
}

object neu_routine_machine(object x)
{
	object value;
	char *name;

	if (IS_ROUTINE(x))
		return ROUTINE_PTR(x)->rid;
	if (!IS_SEQUENCE(x) || SEQ_LEN(x) != 2)
		return ATOM_M1;
	name = NewCString(SEQ_PTR_U(x)->base[2]);
	value = NewRoutine(get_int(SEQ_PTR_U(x)->base[1]), name);
	EFree(name);
	return value;
}
