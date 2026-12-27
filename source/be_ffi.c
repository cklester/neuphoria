/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                 CALLS TO C ROUTINES AND CALL-BACKS, BY LIBFFI             */
/*                                                                           */
/*****************************************************************************/
/*
 * Neuphoria's foreign function interface (EUFFI). It replaced the old
 * be_callc.c's hand-written calling conventions with libffi
 * (source/third_party/libffi), which knows every ABI Neuphoria builds for,
 * and adds what the old code could not do:
 *
 *   - structs passed and returned by value, as sequences of their members
 *   - call-backs with float, double and struct arguments and results, any
 *     number of arguments, and no writable-and-executable template copies
 *   - C_BOOL8 (C99 bool) and C_STRING (char * to and from a sequence)
 *   - whole lists as C arrays, for arguments ({type}) and in memory
 *   - C_LONG and C_ULONG the size of the platform's long (4 bytes on Windows)
 *
 * define_c_func() prepares a libffi call description once (neu_ffi_define);
 * c_func() and c_proc() only convert values and call (call_c).
 */

#include <stdint.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef _WIN32
#include <windows.h>
#else
#include <pthread.h>
#endif

#include <ffi.h>

#include "alldefs.h"
#include "be_runtime.h"
#include "be_machine.h"
#include "be_alloc.h"
#include "be_try.h"
#ifdef __EMSCRIPTEN__
#include "web/linked.h"
#endif

#ifndef EUFFI
#error "be_ffi.c needs EUFFI and libffi: the makefile defines it"
#endif

/*********************/
/* Struct type table */
/*********************/

typedef struct {
	ffi_type ffi;           /* FFI_TYPE_STRUCT, laid out by libffi */
	ffi_type **elements;    /* one per member, or per element of an array member */
	int members;
	uintptr_t *member_type; /* an array member's element type */
	int *member_count;      /* 0 for a plain member, n for an array of n */
	size_t *member_offset;
} neu_struct;

/* Each struct type is allocated on its own and never moves: libffi signatures
   and other structs point at its ffi_type. Only this table of pointers grows. */
static neu_struct **structs = NULL;
static int structs_used = 0;
static int structs_size = 0;

static int is_struct_type(uintptr_t t)
{
	return t >= C_STRUCT_BASE && t <= C_STRUCT_LIMIT
		&& (t - C_STRUCT_BASE) < (uintptr_t)structs_used;
}

static neu_struct *struct_of(uintptr_t t)
{
	return structs[t - C_STRUCT_BASE];
}

/* The libffi type for a Neuphoria type code, or NULL if the code is not one. */
static ffi_type *ffi_type_of(uintptr_t t)
{
	switch (t) {
		case C_CHAR:      return &ffi_type_sint8;
		case C_UCHAR:     return &ffi_type_uint8;
		case C_BOOL8:     return &ffi_type_uint8;
		case C_SHORT:     return &ffi_type_sint16;
		case C_USHORT:    return &ffi_type_uint16;
		case C_INT:       return &ffi_type_sint32;
		case C_UINT:      return &ffi_type_uint32;
		case C_LONG:      return sizeof(long) == 4 ? &ffi_type_sint32 : &ffi_type_sint64;
		case C_ULONG:     return sizeof(long) == 4 ? &ffi_type_uint32 : &ffi_type_uint64;
		case C_LONGLONG:  return &ffi_type_sint64;
		case C_ULONGLONG: return &ffi_type_uint64;
		case C_FLOAT:     return &ffi_type_float;
		case C_DOUBLE:    return &ffi_type_double;
		case C_POINTER:
		case C_STRING:    return &ffi_type_pointer;
	}
	if (is_struct_type(t))
		return &struct_of(t)->ffi;
	return NULL;
}

/* Added to a type code: an argument that is a list of that type */
#define LIST_OF ((uintptr_t)1 << 31)  /* above every type code, and fits in 32 bits */

static uintptr_t type_code(object x, char *what)
{
	if (IS_ATOM_INT(x))
		return (uintptr_t)x;
	if (IS_ATOM(x))
		return (uintptr_t)DBL_PTR(x)->dbl;
	RTFatal("%s may not be a sequence", what);
	return 0;
}

static int is_small_integral(uintptr_t t)
{
	ffi_type *ft = ffi_type_of(t);
	return ft != NULL && ft->type != FFI_TYPE_STRUCT && ft->type != FFI_TYPE_FLOAT
		&& ft->type != FFI_TYPE_DOUBLE && ft->size < sizeof(ffi_arg);
}

/*************************************/
/* Values: Euphoria object <-> C     */
/*************************************/

/* ERealloc() does not take NULL */
static char *grow(void *p, size_t size)
{
	return p ? ERealloc((char *)p, size) : EMalloc(size);
}

/* memory a call needs only while it runs: strings and arrays made from sequences */
typedef struct {
	void *p[8];
	void **more;
	int n, more_size;
} temp_list;

static void temp_add(temp_list *tl, void *p)
{
	if (tl->n < 8) {
		tl->p[tl->n++] = p;
		return;
	}
	if (tl->n - 8 >= tl->more_size) {
		tl->more_size = tl->more_size ? tl->more_size * 2 : 8;
		tl->more = (void **)grow(tl->more, tl->more_size * sizeof(void *));
	}
	tl->more[tl->n++ - 8] = p;
}

static void temps_free(temp_list *tl)
{
	int i;
	for (i = 0; i < tl->n; i++)
		EFree((char *)(i < 8 ? tl->p[i] : tl->more[i - 8]));
	if (tl->more)
		EFree((char *)tl->more);
	tl->n = 0;
	tl->more = NULL;
	tl->more_size = 0;
}

/* A number as a 64-bit integer: a fraction is dropped, and a value above
   the signed range keeps its unsigned bits. A double cannot hold UINT64_MAX:
   it becomes 2^64, one more, so 2^64 becomes UINT64_MAX here. That is how "all
   bits set", in a struct from C, gets back to C. */
static int64_t int_of_dbl(eudouble d)
{
	const eudouble two64 = (eudouble)18446744073709551616.0;
	if (d == two64)
		return (int64_t)UINT64_MAX;
	if (d >= (eudouble)INT64_MAX && d < two64)
		return (int64_t)(uint64_t)d;
	if (d >= (eudouble)INT64_MIN && d <= (eudouble)INT64_MAX)
		return (int64_t)d;
	RTFatal("argument out of range.");
	return 0;
}

static inline int64_t int_value(object x)
{
	if (IS_ATOM_INT(x))
		return (int64_t)x;
	if (!IS_ATOM(x))
		RTFatal("arguments to C routines must be atoms");
	return int_of_dbl(DBL_PTR(x)->dbl);
}

static inline double dbl_value(object x)
{
	if (IS_ATOM_INT(x))
		return (double)x;
	if (!IS_ATOM(x))
		RTFatal("arguments to C routines must be atoms");
	return (double)DBL_PTR(x)->dbl;
}

static object int64_object(int64_t v)
{
	if (v >= (int64_t)MININT && v <= (int64_t)MAXINT)
		return (object)v;
	return NewDouble((eudouble)v);
}

static object uint64_object(uint64_t v)
{
	if (v <= (uint64_t)MAXINT)
		return (object)v;
	return NewDouble((eudouble)v);
}

static void struct_to_c(neu_struct *st, object x, char *dst, temp_list *tl);

/* Store x as a value of type t at dst. tl takes strings made for C_STRING;
   with no tl (peek/poke, call-back results) a C_STRING must be an address. */
static void value_to_c(uintptr_t t, object x, void *dst, temp_list *tl)
{
	int64_t i;
	switch (t) {
		case C_CHAR: case C_UCHAR:
			*(uint8_t *)dst = (uint8_t)int_value(x);
			return;
		case C_BOOL8:
			*(uint8_t *)dst = int_value(x) != 0;
			return;
		case C_SHORT: case C_USHORT:
			*(uint16_t *)dst = (uint16_t)int_value(x);
			return;
		case C_INT: case C_UINT:
			*(uint32_t *)dst = (uint32_t)int_value(x);
			return;
		case C_LONG: case C_ULONG:
			if (sizeof(long) == 4)
				*(uint32_t *)dst = (uint32_t)int_value(x);
			else
				*(uint64_t *)dst = (uint64_t)int_value(x);
			return;
		case C_LONGLONG: case C_ULONGLONG:
			*(uint64_t *)dst = (uint64_t)int_value(x);
			return;
		case C_POINTER:
			*(uintptr_t *)dst = pointer_value("C_POINTER", x);
			return;
		case C_FLOAT:
			*(float *)dst = (float)dbl_value(x);
			return;
		case C_DOUBLE:
			*(double *)dst = dbl_value(x);
			return;
		case C_STRING:
			if (IS_SEQUENCE(x)) {
				char *s;
				if (tl == NULL)
					RTFatal("a C_STRING here must be an address, not a sequence");
				s = NewCString(x);
				temp_add(tl, s);
				*(char **)dst = s;
			}
			else
				*(uintptr_t *)dst = pointer_value("C_STRING", x);
			return;
	}
	if (is_struct_type(t)) {
		struct_to_c(struct_of(t), x, (char *)dst, tl);
		return;
	}
	i = (int64_t)t;
	RTFatal("unknown C type (%" PRId64 ")", i);
}

/* Store the elements of x, a sequence, one after the other at dst, each as a
   value of type t */
static void list_to_c(uintptr_t t, object x, void *dst, temp_list *tl)
{
	s1_ptr s = SEQ_PTR(x);
	intptr_t n = SEQ_LEN(x), i;
	size_t size;
	object_ptr e;

#define TO_C(type, value) { \
	type *p = (type *)dst; \
	for (i = 0; i < n; i++) p[i] = (type)(value); \
	return; }

	if (IS_PACKED_S1(s) && !IS_TEXT_S1(s)) {
		const double *d = PACKED_DATA(s);
		switch (t) {
			case C_DOUBLE:
				memcpy(dst, d, n * sizeof(double));
				return;
			case C_FLOAT:                TO_C(float, d[i])
			case C_CHAR: case C_UCHAR:   TO_C(uint8_t, int_of_dbl(d[i]))
			case C_SHORT: case C_USHORT: TO_C(uint16_t, int_of_dbl(d[i]))
			case C_INT: case C_UINT:     TO_C(uint32_t, int_of_dbl(d[i]))
			case C_LONGLONG: case C_ULONGLONG:
				TO_C(uint64_t, int_of_dbl(d[i]))
		}
	}
	e = SEQ_PTR_U(x)->base + 1;
	switch (t) {
		case C_DOUBLE:               TO_C(double, dbl_value(e[i]))
		case C_FLOAT:                TO_C(float, dbl_value(e[i]))
		case C_CHAR: case C_UCHAR:   TO_C(uint8_t, int_value(e[i]))
		case C_SHORT: case C_USHORT: TO_C(uint16_t, int_value(e[i]))
		case C_INT: case C_UINT:     TO_C(uint32_t, int_value(e[i]))
		case C_LONGLONG: case C_ULONGLONG:
			TO_C(uint64_t, int_value(e[i]))
		case C_POINTER:
			TO_C(uintptr_t, pointer_value("C_POINTER", e[i]))
	}
#undef TO_C
	size = ffi_type_of(t)->size;
	for (i = 0; i < n; i++)
		value_to_c(t, e[i], (char *)dst + i * size, tl);
}

static void struct_to_c(neu_struct *st, object x, char *dst, temp_list *tl)
{
	s1_ptr s;
	int m;
	if (!IS_SEQUENCE(x))
		RTFatal("a C struct value must be a sequence of its members");
	s = SEQ_PTR_U(x);
	if (s->length != st->members)
		RTFatal("a C struct value needs %d members, not %" PRIdPTR,
				st->members, s->length);
	memset(dst, 0, st->ffi.size);
	for (m = 0; m < st->members; m++) {
		object v = s->base[m + 1];
		uintptr_t t = st->member_type[m];
		char *at = dst + st->member_offset[m];
		int count = st->member_count[m];
		if (count == 0)
			value_to_c(t, v, at, tl);
		else {
			/* an array member: a sequence of up to count elements, the
			   rest zero (so a short string fills a char array) */
			if (!IS_SEQUENCE(v))
				RTFatal("an array member of a C struct needs a sequence");
			if (SEQ_LEN(v) > count)
				RTFatal("an array member of a C struct holds %d elements, not %" PRIdPTR,
						count, SEQ_LEN(v));
			list_to_c(t, v, at, tl);
		}
	}
}

static object value_from_c(uintptr_t t, const void *src);

/* The n values of type t from src on, as a sequence */
static object list_from_c(uintptr_t t, const void *src, intptr_t n)
{
	s1_ptr s;
	size_t size;
	intptr_t i;

	if ((t == C_DOUBLE || t == C_FLOAT) && (s = new_packed_list(n)) != NULL) {
		double *d = PACKED_DATA(s);
		if (t == C_DOUBLE)
			memcpy(d, src, n * sizeof(double));
		else
			for (i = 0; i < n; i++)
				d[i] = ((const float *)src)[i];
		return MAKE_SEQ(s);
	}
	size = ffi_type_of(t)->size;
	s = NewS1(n);
	for (i = 0; i < n; i++)
		s->base[i + 1] = value_from_c(t, (const char *)src + i * size);
	return MAKE_SEQ(s);
}

static object struct_from_c(neu_struct *st, const char *src)
{
	s1_ptr s = NewS1(st->members);
	int m;
	for (m = 0; m < st->members; m++) {
		uintptr_t t = st->member_type[m];
		const char *at = src + st->member_offset[m];
		int count = st->member_count[m];
		if (count == 0)
			s->base[m + 1] = value_from_c(t, at);
		else
			s->base[m + 1] = list_from_c(t, at, count);
	}
	return MAKE_SEQ(s);
}

/* The value of type t at src. A small integer type is read from its own
   bytes, which is also right for a libffi return slot on these
   little-endian targets. */
static object value_from_c(uintptr_t t, const void *src)
{
	switch (t) {
		case C_CHAR:      return (object)*(const int8_t *)src;
		case C_UCHAR:     return (object)*(const uint8_t *)src;
		case C_BOOL8:     return (object)(*(const uint8_t *)src != 0);
		case C_SHORT:     return (object)*(const int16_t *)src;
		case C_USHORT:    return (object)*(const uint16_t *)src;
		case C_INT:       return (object)*(const int32_t *)src;
		case C_UINT:      return (object)*(const uint32_t *)src;
		case C_LONG:
			if (sizeof(long) == 4)
				return (object)*(const int32_t *)src;
			return int64_object(*(const int64_t *)src);
		case C_ULONG:
			if (sizeof(long) == 4)
				return (object)*(const uint32_t *)src;
			return uint64_object(*(const uint64_t *)src);
		case C_LONGLONG:  return int64_object(*(const int64_t *)src);
		case C_ULONGLONG: return uint64_object(*(const uint64_t *)src);
		case C_POINTER:   return make_pointer(*(const uintptr_t *)src);
		case C_FLOAT:     return NewDouble((eudouble)*(const float *)src);
		case C_DOUBLE:    return NewDouble((eudouble)*(const double *)src);
		case C_STRING: {
			const char *p = *(const char * const *)src;
			return p ? NewString((char *)p) : 0;
		}
	}
	if (is_struct_type(t))
		return struct_from_c(struct_of(t), (const char *)src);
	RTFatal("unknown C type");
	return 0;
}

/****************************/
/* Prepared call signatures */
/****************************/

typedef struct {
	ffi_cif cif;
	int nargs;
	uintptr_t *types;    /* per argument, after variadic promotion; may have LIST_OF */
	ffi_type **atypes;
	size_t *offset;      /* where each argument goes in the value buffer */
	size_t argbytes;
	uintptr_t rtype;     /* 0 for void */
} neu_sig;

static size_t round_up(size_t n, size_t a)
{
	return (n + a - 1) / a * a;
}

/* Build a libffi call description. fixed_args is the count before
   C_VARARGS, or -1 if the routine is not variadic. lists says whether an
   argument type may be {type}, a list of that type. */
static neu_sig *make_sig(object arg_types, uintptr_t rtype, intptr_t fixed_args,
						 int lists, int *bad_arg)
{
	s1_ptr a = SEQ_PTR_U(arg_types);
	int n = (int)a->length, i;
	ffi_type *rt;
	ffi_status status;
	neu_sig *sig = (neu_sig *)EMalloc(sizeof(neu_sig));
	size_t at = 0;

	*bad_arg = 0;
	sig->nargs = n;
	sig->rtype = rtype;
	sig->types = (uintptr_t *)EMalloc((n + 1) * sizeof(uintptr_t));
	sig->atypes = (ffi_type **)EMalloc((n + 1) * sizeof(ffi_type *));
	sig->offset = (size_t *)EMalloc((n + 1) * sizeof(size_t));
	for (i = 0; i < n; i++) {
		object x = a->base[i + 1];
		uintptr_t t, list = 0;
		ffi_type *ft;
		if (lists && IS_SEQUENCE(x)) {
			if (SEQ_LEN(x) != 1)
				RTFatal("argument type %d: a list of a C type is {type}", i + 1);
			list = LIST_OF;
			x = SEQ_PTR_U(x)->base[1];
		}
		t = type_code(x, "argument type");
		if (!list && fixed_args >= 0 && i >= fixed_args) {
			/* C's default argument promotions for a variadic argument */
			if (t == C_FLOAT)
				t = C_DOUBLE;
			else if (t == C_CHAR || t == C_UCHAR || t == C_SHORT
					 || t == C_USHORT || t == C_BOOL8)
				t = C_INT;
		}
		ft = ffi_type_of(t);
		if (ft == NULL) {
			*bad_arg = i + 1;
			return NULL;
		}
		if (list)
			ft = &ffi_type_pointer;
		sig->types[i] = t | list;
		sig->atypes[i] = ft;
		at = round_up(at, ft->alignment ? ft->alignment : 1);
		sig->offset[i] = at;
		at += ft->size;
	}
	sig->argbytes = round_up(at ? at : 1, 16);

	if (rtype == 0)
		rt = &ffi_type_void;
	else {
		rt = ffi_type_of(rtype);
		if (rt == NULL) {
			*bad_arg = -1;
			return NULL;
		}
	}
	if (fixed_args >= 0)
		status = ffi_prep_cif_var(&sig->cif, FFI_DEFAULT_ABI, (unsigned)fixed_args,
								  (unsigned)n, rt, sig->atypes);
	else
		status = ffi_prep_cif(&sig->cif, FFI_DEFAULT_ABI, (unsigned)n, rt, sig->atypes);
	if (status != FFI_OK)
		RTFatal("libffi cannot prepare this C routine's call (status %d)", (int)status);
	return sig;
}

/* define_c_func/define_c_proc: arg_types is the sequence of argument types,
   rtype the return type (0 for a procedure). */
void *neu_ffi_define(object arg_types, uintptr_t rtype, intptr_t fixed_args)
{
	int bad;
	neu_sig *sig = make_sig(arg_types, rtype, fixed_args, 1, &bad);
	if (sig == NULL) {
		if (bad < 0)
			RTFatal("Invalid return type");
		RTFatal("Invalid argument type (argument %d)", bad);
	}
	return sig;
}

/*******************/
/* Calling C       */
/*******************/

/* An argument that is a list: C gets the address of an array, which it has for
   as long as the call lasts. It is a copy even of a packed sequence, whose
   numbers are already as C wants them: C may write to its array, and a call-back
   may unpack the sequence. A list in memory is passed by its address. */
static void list_arg_to_c(uintptr_t t, object x, void *dst, temp_list *tl)
{
	size_t bytes;
	void *p;

	if (!IS_SEQUENCE(x)) {
		*(uint64_t *)dst = (uint64_t)int_value(x);
		return;
	}
	bytes = SEQ_LEN(x) * ffi_type_of(t)->size;
	p = EMalloc(bytes ? bytes : 1);
	temp_add(tl, p);
	if (is_struct_type(t))
		memset(p, 0, bytes);
	list_to_c(t, x, p, tl);
	*(void **)dst = p;
}

object call_c(int func, object proc_ad, object arg_list)
/* Call a C function in a shared library, or machine code at an address. */
{
	uintptr_t proc_index;
	struct arg_info *r;
	neu_sig *sig;
	s1_ptr args;
	char name[100];
	/* 16-byte aligned room for the arguments and the result */
	union { long double align; char b[256]; } argstack;
	union { long double align; ffi_arg a; char b[64]; } retstack;
	void *avstack[16];
	char *argbuf, *retbuf;
	void **avalue;
	temp_list tl;
	object result;
	int i;

	proc_index = get_pos_int("c_proc/c_func", proc_ad);
	if (proc_index >= (uintptr_t)c_routine_next)
		RTFatal("c_proc/c_func: bad routine number (%" PRIdPTR ")", (intptr_t)proc_index);
	r = &c_routine[proc_index];
	sig = (neu_sig *)r->ffi_sig;

	if (IS_ATOM(arg_list))
		RTFatal("c_proc/c_func: argument list must be a sequence");
	args = SEQ_PTR_U(arg_list);

	if ((func && sig->rtype == 0) || (!func && sig->rtype != 0)) {
		if (r->name->length < 100)
			MakeCString(name, MAKE_SEQ(r->name), r->name->length + 1);
		else
			name[0] = '\0';
		RTFatal(func ? "%s does not return a value" : "%s returns a value", name);
	}
	if (args->length != sig->nargs) {
		if (r->name->length < 100)
			MakeCString(name, MAKE_SEQ(r->name), r->name->length + 1);
		else
			name[0] = '\0';
		RTFatal("C routine %s() needs %d argument%s, not %" PRIdPTR,
				name, sig->nargs, sig->nargs == 1 ? "" : "s", args->length);
	}

	argbuf = sig->argbytes <= sizeof(argstack) ? argstack.b : EMalloc(sig->argbytes);
	avalue = sig->nargs <= 16 ? avstack : (void **)EMalloc(sig->nargs * sizeof(void *));
	retbuf = retstack.b;
	if (sig->rtype != 0 && sig->cif.rtype->size > sizeof(retstack))
		retbuf = EMalloc(sig->cif.rtype->size);

	memset(&tl, 0, sizeof(tl));
	for (i = 0; i < sig->nargs; i++) {
		avalue[i] = argbuf + sig->offset[i];
		if (sig->types[i] & LIST_OF)
			list_arg_to_c(sig->types[i] & ~LIST_OF, args->base[i + 1], avalue[i], &tl);
		else
			value_to_c(sig->types[i], args->base[i + 1], avalue[i], &tl);
	}

	JIT_EXEC_MODE();
#ifdef __EMSCRIPTEN__
	neu_linked_call(&sig->cif, FFI_FN(r->address), retbuf, avalue);
#else
	ffi_call(&sig->cif, FFI_FN(r->address), retbuf, avalue);
#endif
	JIT_WRITE_MODE();

	temps_free(&tl);
	result = sig->rtype ? value_from_c(sig->rtype, retbuf) : 0;

	if (argbuf != argstack.b)
		EFree(argbuf);
	if (avalue != avstack)
		EFree((char *)avalue);
	if (retbuf != retstack.b)
		EFree(retbuf);
	return result;
}

/*******************/
/* Struct types    */
/*******************/

/* define_c_struct(members): each member is a type, or {type, count} for an
   array. Returns the new struct type. */
object neu_ffi_define_struct(object members)
{
	s1_ptr ms;
	neu_struct *st;
	int n, m, nelem = 0, e = 0;
	size_t *offsets;

	if (!IS_SEQUENCE(members))
		RTFatal("define_c_struct: the members must be a sequence of types");
	ms = SEQ_PTR_U(members);
	n = (int)ms->length;
	if (n == 0)
		RTFatal("define_c_struct: a struct needs at least one member");
	if (C_STRUCT_BASE + (uintptr_t)structs_used > C_STRUCT_LIMIT)
		RTFatal("define_c_struct: too many struct types");

	if (structs_used >= structs_size) {
		structs_size = structs_size ? structs_size * 2 : 16;
		structs = (neu_struct **)grow(structs, structs_size * sizeof(neu_struct *));
	}
	st = (neu_struct *)EMalloc(sizeof(neu_struct));
	memset(st, 0, sizeof(neu_struct));
	structs[structs_used] = st;
	st->members = n;
	st->member_type = (uintptr_t *)EMalloc(n * sizeof(uintptr_t));
	st->member_count = (int *)EMalloc(n * sizeof(int));
	st->member_offset = (size_t *)EMalloc(n * sizeof(size_t));

	for (m = 0; m < n; m++) {
		object x = ms->base[m + 1];
		uintptr_t t;
		int count = 0;
		if (IS_SEQUENCE(x)) {
			s1_ptr p = SEQ_PTR_U(x);
			if (p->length != 2 || !IS_ATOM(p->base[2]))
				RTFatal("define_c_struct: an array member is {type, count}");
			t = type_code(p->base[1], "a struct member's type");
			count = (int)get_pos_int("define_c_struct", p->base[2]);
			if (count < 1)
				RTFatal("define_c_struct: an array member needs a count of at least 1");
		}
		else
			t = type_code(x, "a struct member's type");
		if (ffi_type_of(t) == NULL || t == C_STRING)
			RTFatal("define_c_struct: member %d has a type a struct cannot hold", m + 1);
		st->member_type[m] = t;
		st->member_count[m] = count;
		nelem += count ? count : 1;
	}

	/* libffi has no array type: an array member's elements stand in the
	   struct one by one, which gives the same layout and classification */
	st->elements = (ffi_type **)EMalloc((nelem + 1) * sizeof(ffi_type *));
	for (m = 0; m < n; m++) {
		int k, count = st->member_count[m] ? st->member_count[m] : 1;
		for (k = 0; k < count; k++)
			st->elements[e++] = ffi_type_of(st->member_type[m]);
	}
	st->elements[e] = NULL;
	st->ffi.size = 0;
	st->ffi.alignment = 0;
	st->ffi.type = FFI_TYPE_STRUCT;
	st->ffi.elements = st->elements;

	offsets = (size_t *)EMalloc(nelem * sizeof(size_t));
	if (ffi_get_struct_offsets(FFI_DEFAULT_ABI, &st->ffi, offsets) != FFI_OK)
		RTFatal("define_c_struct: libffi cannot lay out this struct");
	for (m = 0, e = 0; m < n; m++) {
		st->member_offset[m] = offsets[e];
		e += st->member_count[m] ? st->member_count[m] : 1;
	}
	EFree((char *)offsets);

	return (object)(C_STRUCT_BASE + structs_used++);
}

/* c_type_info(type): {size, alignment, member offsets} ({} for a scalar) */
object neu_ffi_type_info(object x)
{
	uintptr_t t = type_code(x, "c_type_info: the type");
	ffi_type *ft = ffi_type_of(t);
	s1_ptr info, offs;
	if (ft == NULL)
		RTFatal("c_type_info: unknown C type");
	info = NewS1(3);
	info->base[1] = (object)ft->size;
	info->base[2] = (object)ft->alignment;
	if (is_struct_type(t)) {
		neu_struct *st = struct_of(t);
		int m;
		offs = NewS1(st->members);
		for (m = 0; m < st->members; m++)
			offs->base[m + 1] = (object)st->member_offset[m];
	}
	else
		offs = NewS1(0);
	info->base[3] = MAKE_SEQ(offs);
	return MAKE_SEQ(info);
}

/* sizeof() for the types eu_sizeof() does not know itself */
object neu_ffi_sizeof(uintptr_t t)
{
	ffi_type *ft = ffi_type_of(t);
	return ft ? (object)ft->size : 0;
}

/* The type a peek_c or poke_c is given. For {type, count} or (poke_c) {type} it
   is the type, and *count the count or -1; for a plain type *count is -2. */
static uintptr_t memory_type(object x, intptr_t *count, char *what)
{
	uintptr_t t;

	*count = -2;
	if (IS_SEQUENCE(x)) {
		s1_ptr p = SEQ_PTR_U(x);
		if (p->length != 1 && p->length != 2)
			RTFatal("%s: a list is {type, count}", what);
		*count = p->length == 2 ? (intptr_t)get_pos_int(what, p->base[2]) : -1;
		if (p->length == 2 && *count < 0)
			RTFatal("%s: the count of a list may not be negative", what);
		x = p->base[1];
	}
	t = type_code(x, "a type");
	if (ffi_type_of(t) == NULL)
		RTFatal("%s: unknown C type", what);
	return t;
}

/* peek_c({address, type}): the value of a C type in memory; {type, count} is a
   list of them */
object neu_ffi_peek(object x)
{
	s1_ptr p;
	uintptr_t addr, t;
	intptr_t count;
	if (!IS_SEQUENCE(x) || SEQ_PTR_U(x)->length != 2)
		RTFatal("peek_c: expected {address, type}");
	p = SEQ_PTR_U(x);
	addr = pointer_value("peek_c", p->base[1]);
	t = memory_type(p->base[2], &count, "peek_c");
	if (count == -1)
		RTFatal("peek_c: a list is {type, count}");
	if (count >= 0)
		return list_from_c(t, (const void *)addr, count);
	return value_from_c(t, (const void *)addr);
}

/* poke_c({address, type, value}): store a value of a C type in memory; for the
   type {type} or {type, most}, a list of them */
void neu_ffi_poke(object x)
{
	s1_ptr p;
	uintptr_t addr, t;
	intptr_t count;
	if (!IS_SEQUENCE(x) || SEQ_PTR_U(x)->length != 3)
		RTFatal("poke_c: expected {address, type, value}");
	p = SEQ_PTR_U(x);
	addr = pointer_value("poke_c", p->base[1]);
	t = memory_type(p->base[2], &count, "poke_c");
	if (count != -2) {
		if (!IS_SEQUENCE(p->base[3]))
			RTFatal("poke_c: a list of a C type needs a sequence");
		if (count >= 0 && SEQ_LEN(p->base[3]) > count)
			RTFatal("poke_c: there is room for %" PRIdPTR " elements, not %" PRIdPTR,
					count, SEQ_LEN(p->base[3]));
		list_to_c(t, p->base[3], (void *)addr, NULL);
		return;
	}
	value_to_c(t, p->base[3], (void *)addr, NULL);
}

/*******************/
/* Call-backs      */
/*******************/

typedef struct {
	neu_sig *sig;
	uintptr_t routine;   /* symtab_ptr, or routine id in translated code */
	int legacy;          /* call_back(id): pointer-size args and result */
	int is_proc;
	int numbered;        /* the routine is a handler: it gets number and a
							sequence of the arguments, and is a function */
	intptr_t number;
	void *code;          /* the address C calls */
} neu_callback;

static neu_callback **callbacks = NULL;
static int callbacks_used = 0, callbacks_size = 0;

#ifdef _WIN32
static DWORD main_thread;
#else
static pthread_t main_thread;
#endif
static int main_thread_known = 0;

static int on_main_thread(void)
{
#ifdef _WIN32
	return GetCurrentThreadId() == main_thread;
#else
	return pthread_equal(pthread_self(), main_thread);
#endif
}

/* a call-back result in libffi's return slot: a small integer is widened
   to a whole ffi_arg, as libffi requires */
static void result_to_c(uintptr_t t, object x, void *ret)
{
	if (is_small_integral(t)) {
		ffi_type *ft = ffi_type_of(t);
		int64_t v = (t == C_BOOL8) ? (int_value(x) != 0) : int_value(x);
		if (ft->type == FFI_TYPE_SINT8 || ft->type == FFI_TYPE_SINT16
			|| ft->type == FFI_TYPE_SINT32)
			*(ffi_sarg *)ret = (ffi_sarg)(ft->size == 1 ? (int8_t)v
								: ft->size == 2 ? (int16_t)v : (int32_t)v);
		else
			*(ffi_arg *)ret = (ffi_arg)(ft->size == 1 ? (uint8_t)v
								: ft->size == 2 ? (uint16_t)v : (uint32_t)v);
	}
	else
		value_to_c(t, x, ret, NULL);
}

static void callback_handler(ffi_cif *cif, void *ret, void **cargs, void *user)
{
	neu_callback *cb = (neu_callback *)user;
	neu_sig *sig = cb->sig;
	object stackargs[16], *args, result;
	int i;

	if (!on_main_thread()) {
		/* the interpreter runs on one thread; going on would corrupt it */
		fprintf(stderr, "Neuphoria: a C library called a Euphoria call-back "
						"from another thread, which is not supported.\n");
		fflush(stderr);
		abort();
	}

	args = sig->nargs <= 16 ? stackargs : (object *)EMalloc(sig->nargs * sizeof(object));
	for (i = 0; i < sig->nargs; i++) {
		/* not make_pointer(): an argument smaller than a pointer leaves
		   junk in the high bits, which must not be an error */
		if (cb->legacy)
			args[i] = int64_object(*(int64_t *)cargs[i]);
		else
			args[i] = value_from_c(sig->types[i], cargs[i]);
	}
	/* with a void return there is no result to take: translated code cannot
	   tell a procedure from a function, and a procedure leaves junk where a
	   function's result would be */
	if (cb->numbered) {
		s1_ptr list = NewS1(sig->nargs);
		object handler_args[2];
		for (i = 0; i < sig->nargs; i++)
			list->base[i + 1] = args[i];
		handler_args[0] = int64_object(cb->number);
		handler_args[1] = MAKE_SEQ(list);
		result = neu_invoke_routine(cb->routine, 2, handler_args, 1);
	}
	else
		result = neu_invoke_routine(cb->routine, sig->nargs, args,
									sig->rtype != 0 && !cb->is_proc);
	if (args != stackargs)
		EFree((char *)args);

	if (sig->rtype != 0) {
		if (cb->legacy)
			*(ffi_arg *)ret = (ffi_arg)pointer_value("call-back", result);
		else
			result_to_c(sig->rtype, result, ret);
	}
	DeRef(result);
}

/* call_back(): the address of a C function that calls a Euphoria routine.
   routine is its symtab_ptr (or routine id when translated). With
   arg_types 0 this is the classic call_back(id): num_args pointer-size
   arguments and a pointer-size result. Otherwise arg_types and rtype give
   the C signature, and rtype 0 means void. For a numbered call-back,
   num_args and is_proc are those of the routine that number stands for. */
static object make_call_back(uintptr_t routine, int num_args, int is_proc,
							 object arg_types, object rtype_x,
							 int numbered, intptr_t number)
{
	int legacy = (arg_types == 0), i, bad;
	uintptr_t rtype;
	neu_sig *sig;
	neu_callback *cb;
	ffi_closure *closure;
	void *code;

	if (!main_thread_known) {
#ifdef _WIN32
		main_thread = GetCurrentThreadId();
#else
		main_thread = pthread_self();
#endif
		main_thread_known = 1;
	}

	if (legacy) {
		s1_ptr types = NewS1(num_args);
		for (i = 0; i < num_args; i++)
			types->base[i + 1] = C_LONGLONG;
		arg_types = MAKE_SEQ(types);
		rtype = C_ULONGLONG;
	}
	else {
		if (!IS_SEQUENCE(arg_types))
			RTFatal("call_back: the argument types must be a sequence");
		if (SEQ_PTR_U(arg_types)->length != num_args)
			RTFatal("call_back: the routine takes %d argument%s, but %" PRIdPTR
					" type%s were given", num_args, num_args == 1 ? "" : "s",
					SEQ_PTR_U(arg_types)->length,
					SEQ_PTR_U(arg_types)->length == 1 ? "" : "s");
		rtype = type_code(rtype_x, "call_back: the return type");
		if (rtype != 0 && is_proc)
			RTFatal("call_back: a procedure can only be a call-back with return type 0 (void)");
		if (rtype == C_STRING)
			RTFatal("call_back: return C_POINTER, not C_STRING, from a call-back");
	}

	/* the same routine with the same signature gets the same address */
	for (i = 0; i < callbacks_used; i++) {
		neu_sig *s = callbacks[i]->sig;
		int k;
		if (callbacks[i]->routine != routine || callbacks[i]->legacy != legacy
			|| s->nargs != num_args || s->rtype != rtype
			|| callbacks[i]->numbered != numbered || callbacks[i]->number != number)
			continue;
		for (k = 0; k < num_args; k++)
			if (s->types[k] != type_code(SEQ_PTR_U(arg_types)->base[k + 1], "argument type"))
				break;
		if (k == num_args) {
			if (legacy)
				DeRefDS(arg_types);
			return make_pointer((uintptr_t)callbacks[i]->code);
		}
	}

	sig = make_sig(arg_types, rtype, -1, 0, &bad);
	if (legacy)
		DeRefDS(arg_types);
	if (sig == NULL) {
		if (bad < 0)
			RTFatal("call_back: invalid return type");
		RTFatal("call_back: invalid argument type (argument %d)", bad);
	}

	closure = (ffi_closure *)ffi_closure_alloc(sizeof(ffi_closure), &code);
	if (closure == NULL)
		RTFatal("call_back: out of memory for a call-back");
	cb = (neu_callback *)EMalloc(sizeof(neu_callback));
	cb->sig = sig;
	cb->routine = routine;
	cb->legacy = legacy;
	cb->is_proc = is_proc;
	cb->numbered = numbered;
	cb->number = number;
	cb->code = code;
	if (ffi_prep_closure_loc(closure, &sig->cif, callback_handler, cb, code) != FFI_OK)
		RTFatal("call_back: libffi cannot make this call-back");

	if (callbacks_used >= callbacks_size) {
		callbacks_size = callbacks_size ? callbacks_size * 2 : 16;
		callbacks = (neu_callback **)grow(callbacks,
											  callbacks_size * sizeof(neu_callback *));
	}
	callbacks[callbacks_used++] = cb;
	return make_pointer((uintptr_t)code);
}

object neu_ffi_call_back(uintptr_t routine, int num_args, int is_proc,
						 object arg_types, object rtype)
{
	return make_call_back(routine, num_args, is_proc, arg_types, rtype, 0, 0);
}

/* A call-back for an interpreter written in Euphoria (execute.e), whose
   program's routines this runtime does not know. C's call goes to handler, a
   function of the interpreter, as handler(number, {argument, ...}). */
object neu_ffi_numbered_call_back(uintptr_t handler, intptr_t number,
								  int num_args, int is_proc,
								  object arg_types, object rtype)
{
	return make_call_back(handler, num_args, is_proc, arg_types, rtype, 1, number);
}

#ifdef ERUNTIME
/* Translated code: call routine id r with nargs objects, through libffi so
   that any number of arguments works. The routine takes the arguments'
   references, as with general_call_back(). */
object neu_invoke_routine(uintptr_t r, int nargs, object *args, int want_result)
{
	ffi_cif cif;
	ffi_type *stacktypes[16], **types;
	void *stackvals[16], **vals;
	object result = 0;
	int i;

	if (gameover)
		return 0;
	JIT_WRITE_MODE();
	types = nargs <= 16 ? stacktypes : (ffi_type **)EMalloc(nargs * sizeof(ffi_type *));
	vals = nargs <= 16 ? stackvals : (void **)EMalloc(nargs * sizeof(void *));
	for (i = 0; i < nargs; i++) {
		types[i] = &ffi_type_sint64;
		vals[i] = &args[i];
	}
	if (ffi_prep_cif(&cif, FFI_DEFAULT_ABI, (unsigned)nargs, &ffi_type_sint64, types) != FFI_OK)
		RTFatal("call-back: libffi cannot call the routine");
	{
		ffi_arg rv = 0;
		ENTER_C_LEVEL();
		ffi_call(&cif, FFI_FN(rt00[r].addr), &rv, vals);
		LEAVE_C_LEVEL();
		result = want_result ? (object)rv : 0;
	}
	if (types != stacktypes)
		EFree((char *)types);
	if (vals != stackvals)
		EFree((char *)vals);
	JIT_EXEC_MODE();
	return result;
}
#endif
