#ifndef EUPHORIA_H_
#define EUPHORIA_H_

#if defined(__WATCOMC__)
#define EWATCOM
#endif


#ifdef _WIN32
#include <windows.h>
#endif

/* Euphoria
   C include file for Euphoria programs 
   that have been translated to C */

#undef _segment
#undef _self
#undef _dos_ds
#include <stdint.h>
#include <stdio.h>
#include <math.h>

/***************************************************************************
*
*
 32 bit number range:
  0X8      0XA      0XC      0XE      0X0      0X2      0X4      0X6      0X8
-4*2^29  -3*2^29  -2*2^29-1  -2^29   0*2^29   1*2^29   2*2^29   3*2^29 4*2^29 
   *--------*--------*--------*--------*--------*--------*--------*--------o
                     o NOVALUE = -2*2^29-1
		     o<-----------ATOM_INT---------[-2*2^29..4*2^29)------>o
	    |<----------------ATOM_DBL-------[-3*2^29..4*2^29)------------>o
-->|        |<-- IS_SEQUENCE [-4*2^29..-3*2^29)
-->|                 o<--- IS_DBL_OR_SEQUENCE [-4*2^29..-2*2^29-1)
-->|sequence|<-------
----------->| double |<-----------------------------------------------------
                     |<--------     integer    --------->|
   |<--------------------- object ---------------------->|		     
*
****************************************************************************/

#undef MININT

#if INTPTR_MAX == INT32_MAX

#define DBL_MASK     (uintptr_t)0xA0000000L
#define SEQ_MASK     (uintptr_t)0x80000000L
#define DS_MASK      (uintptr_t)0xE0000000L
#define MININT       (intptr_t) 0xC0000000L
#define MAXINT       (intptr_t) 0x3FFFFFFFL
#define NOVALUE      (intptr_t)0xbfffffffL
#define TOO_BIG_INT  (intptr_t)0x40000000L
#define HIGH_BITS    (intptr_t)0xC0000000L

#define EUFLOOR floor

/* holds the product of any two integers */
typedef int64_t eu_product;

#else

typedef int int128_t __attribute__((mode(TI)));
/* holds the product of any two integers */
typedef int128_t eu_product;

#define DBL_MASK     (uintptr_t)INT64_C( 0xA000000000000000 )
#define SEQ_MASK     (uintptr_t)INT64_C( 0x8000000000000000 )
#define MAP_MASK     (uintptr_t)INT64_C( 0x9000000000000000 )
#define ROUTINE_MASK (uintptr_t)INT64_C( 0x9800000000000000 )
#define DS_MASK      (uintptr_t)INT64_C( 0xE000000000000000 )
#define MININT       (intptr_t) INT64_C( 0xC000000000000000 )
#define MAXINT       (intptr_t) INT64_C( 0x3FFFFFFFFFFFFFFF )
#define NOVALUE      (intptr_t) INT64_C( 0xbfffffffffffffff )
#define TOO_BIG_INT  (intptr_t) INT64_C( 0x4000000000000000 )
#define HIGH_BITS    (intptr_t) INT64_C( 0xC000000000000000 )

#ifdef EUDOUBLE_LONG
#define EUFLOOR floorl
#else
#define EUFLOOR floor
#endif

#endif

#define IS_ATOM_INT(ob)       (((intptr_t) (ob)) > NOVALUE)
#define IS_ATOM_INT_NV(ob)    ((intptr_t)(ob) >= NOVALUE)

/* p = a * b; false when that is not an integer, which is rare */
#define MUL_FITS(a, b, p) __builtin_expect(!__builtin_mul_overflow((intptr_t)(a), (intptr_t)(b), &(p)) \
			&& (intptr_t)((uintptr_t)(p) + (uintptr_t)HIGH_BITS) < 0, 1)
#define RARELY(test) __builtin_expect(!!(test), 0)

#ifdef __GNUC__
#define MAKE_UINT(x) ((object)( \
						{ uintptr_t _x = x; \
							_x < (uintptr_t)TOO_BIG_INT \
							? _x : NewDouble((eudouble)_x);}))
#else
/* Watch for side effects */
#define MAKE_UINT(x) ((object)((uintptr_t)x < (uintptr_t)TOO_BIG_INT \
                          ? (uintptr_t)x : \
                            NewDouble((eudouble)(uintptr_t)x)))
#endif

/* these are obsolete */
/*
#define INT_VAL(x)        ((intptr_t)(x))
#define MAKE_INT(x)       ((object)(x))
*/

#define DBL_TO_OBJ(d)	((object)(int64_t)(d))


/* N.B. the following distinguishes DBL's from SEQUENCES -
   must eliminate the INT case first */
#define IS_ATOM_DBL(ob)         (((object)(ob)) >= (object)DBL_MASK)

#define IS_ATOM(ob)             (((object)(ob)) >= (object)DBL_MASK)

/* A map is neither an atom nor a sequence. In a 64-bit object there is a tag bit
   to spare for them. In a 32-bit one there is not, so there a map has the tag
   of a sequence, and a mark in its header that no sequence has. */
#if INTPTR_MAX == INT32_MAX
#define MAP_MARK                -1      /* in postfill */
#define ROUTINE_MARK            -2
#define IS_MAP(ob)              (((object)(ob)) < (object)DBL_MASK && SEQ_PTR(ob)->postfill == MAP_MARK)
#define IS_ROUTINE(ob)          (((object)(ob)) < (object)DBL_MASK && SEQ_PTR(ob)->postfill == ROUTINE_MARK)
#define IS_SEQUENCE(ob)         (((object)(ob)) < (object)DBL_MASK && SEQ_PTR(ob)->postfill >= 0)
#else
#define IS_MAP(ob)              ((uintptr_t)(ob) - MAP_MASK < ROUTINE_MASK - MAP_MASK)
#define IS_ROUTINE(ob)          ((uintptr_t)(ob) - ROUTINE_MASK < DBL_MASK - ROUTINE_MASK)
#define IS_SEQUENCE(ob)         (((object)(ob))  < (object)MAP_MASK)
#endif

#define ASEQ(s) (((uintptr_t)(s) & (uintptr_t)DS_MASK) == (uintptr_t)SEQ_MASK && IS_SEQUENCE(s))

/* true for maps too: anything that has a reference count */
#define IS_DBL_OR_SEQUENCE(ob)  (((object)(ob)) < NOVALUE)


#define MININT_DBL ((eudouble)MININT)
#define MAXINT_DBL ((eudouble)MAXINT)
#define MAXINT_DBL_PLUS1 ((eudouble)MAXINT + (eudouble)1)
#define INT23      (object)0x003FFFFFL
#define INT16      (object)0x00007FFFL
#define INT15      (object)0x00003FFFL
#define INT31      (object)0x3FFFFFFFL
#define INT55      (intptr_t) INT64_C( 0x003fffffffffffff )
#define INT47      (intptr_t) INT64_C( 0x00003fffffffffff )
#define ATOM_M1    -1
#define ATOM_0     0
#define ATOM_1     1
#define ATOM_2     2

#undef MAKE_UINT
#define MAKE_UINT(x)	((object)((uintptr_t)x <= (uintptr_t)MAXINT  ? (uintptr_t)x : NewDouble((eudouble)(uintptr_t)x)))

/* Result of and_bits/or_bits/xor_bits/not_bits. On 64-bit the 64 result bits
   are read as a signed number, so not_bits(0) is -1 and stays an integer:
   read as unsigned, many results would need 64 bits of mantissa, which a
   double does not have. On 32-bit the unsigned value fits a double exactly. */
#if INTPTR_MAX == INT32_MAX
#define MAKE_BITS(x) MAKE_UINT(x)
#else
#define MAKE_BITS(x) ((object)(((intptr_t)(x) >= MININT && (intptr_t)(x) <= MAXINT) \
                          ? (intptr_t)(x) : \
                            (intptr_t)NewDouble((eudouble)(intptr_t)(x))))
#endif

#define LOW_MEMORY_MAX ((unsigned)0x0010FFEF)
/* must match the runtime library: see source/object.h */
#if INTPTR_MAX != INT32_MAX && defined(EUDOUBLE_LONG)
typedef long double eudouble;
#else
typedef double eudouble;
#endif

/* These are part of the statement that uses them: an error in one is at that
   line of the program (see source/places.e). */
#ifdef __clang__
#define HELPER static __attribute__((nodebug)) inline
#else
#define HELPER static inline
#endif

#include <math.h>
/* The low 64 bits of the integer part of d, in two's complement; must match
   source/execute.h. */
HELPER uint64_t eu_dbl_to_u64(eudouble d)
{
	const eudouble two64 = (eudouble)18446744073709551616.0;
	if (d < 0) {
		if (d >= (eudouble)-9223372036854775808.0)
			return (uint64_t)(int64_t)d;
		d = fmod(d, two64) + two64;
	}
	if (d >= two64)
		d = fmod(d, two64);
	return (uint64_t)d;
}
#define eu_dbl_to_uptr(d) ((uintptr_t)eu_dbl_to_u64(d))

typedef intptr_t object;
typedef object *object_ptr;

struct cleanup;
typedef struct cleanup *cleanup_ptr;
typedef void(*cleanup_func)(object);

struct cleanup {
	int type;
	union func_union{
		int rid;
		cleanup_func builtin;
	} func;
	cleanup_ptr next;
};

enum CLEANUP_TYPES {
	CLEAN_UDT,
	CLEAN_UDT_RT,
	CLEAN_PCRE,
	CLEAN_FILE
};

struct s1 {                        /* a sequence header block */
	object_ptr base;               /* pointer to (non-existent) 0th element */
#if INTPTR_MAX == INT32_MAX
	int length;                   /* number of elements */
	int ref;                      /* reference count */
	cleanup_ptr cleanup;           /* custom clean up when sequence is deallocated */
	int postfill;                 /* number of post-fill objects */
#else
#if defined(EUDOUBLE_LONG)
	cleanup_ptr cleanup;           /* custom clean up when sequence is deallocated */
	intptr_t ref;                      /* reference count */
#else
	/* ref must be at the same offset as in struct d, because RefDS() and
	   DeRefDS() work on either kind of object */
	intptr_t ref;                      /* reference count */
	cleanup_ptr cleanup;           /* custom clean up when sequence is deallocated */
#endif
	intptr_t length;                   /* number of elements */
	intptr_t postfill;                 /* number of post-fill objects */
#endif
	
}; /* total 20 bytes */

struct d {                         /* a double precision number */
	eudouble dbl;                    /* double precision value */
#if INTPTR_MAX == INT32_MAX
	int ref;                      /* reference count */
#else
	intptr_t ref;                      /* reference count */
#endif
	cleanup_ptr cleanup;           /* custom clean up when sequence is deallocated */
}; /* total 16 bytes */

struct routine_list {
	char *name;
	object (*addr)();
	int seq_num;
	int file_num;
	short int num_args;
	short int convention;
	char scope;
	char is_proc;  /* 1 for a procedure, 0 for a function or a type */
	cleanup_ptr cleanup;
};

struct ns_list {
	char *name;
	int ns_num;
	int seq_num;
	int file_num;
};

typedef struct d  *d_ptr;
typedef struct s1 *s1_ptr;

/* The tag is the top 3 bits of an object, or 5 if it is a map or a routine; addresses on
   64-bit systems never need those. DBL_PTR drops only 3, so it is just for
   doubles. SEQ_PTR is right for doubles, sequences and maps: where the
   reference count and the clean-up are is the same in all of them. */
#if INTPTR_MAX == INT32_MAX
#define OBJ_ADDRESS(ob) ( ((uintptr_t)(ob)) << 3 )
#else
#define OBJ_ADDRESS(ob) ( (((uintptr_t)(ob)) << 5) >> 2 )
#endif
#define MAKE_DBL(x) ( (object) (((uintptr_t)(x) >> 3) + DBL_MASK) )
#define DBL_PTR(ob) ( (d_ptr)  (((uintptr_t)(ob)) << 3) )
#define MAKE_SEQ(x) ( (object) (((uintptr_t)(x) >> 3) + SEQ_MASK) )
#define SEQ_PTR(ob) ( (s1_ptr) OBJ_ADDRESS(ob) )


/* A packed sequence holds its elements as plain doubles: element 1 is the
   double at base[2]. Its length is 0 and base[1] is NOVALUE; its real length is
   in cleanup, which is then odd. These must match source/execute.h, where there
   is more about them. Use SEQ_LEN() for the length of any sequence. Before
   anything else looks into one, SEQ_PTR_U() makes it an ordinary sequence;
   LIST_PTR() does too, for reading or writing one element. */
#define IS_PACKED_S1(s)  __builtin_expect(((uintptr_t)(s)->cleanup) & 1, 0)
#define PACKED_LEN(s)    ((intptr_t)(((uintptr_t)(s)->cleanup >> 2) & (uintptr_t)PACKED_LEN_MAX))
#define PACKED_LEN_MAX   (((uint64_t)1 << 32) - 1)
#define PACKED_ALL_DBL(s) (((uintptr_t)(s)->cleanup) & 2)
#define PACKED_DATA(s)   ((double *)((s)->base + 2))
/* Whether a double can be stored in s, packed, as it is */
#define TAKES_DBL(s)     (IS_PACKED_S1(s) && ((uint64_t)(uintptr_t)(s)->cleanup >> 34 & 3) == 0 && PACKED_ALL_DBL(s) && (s)->ref == 1)
void eu_can_use_packed(void);
void unpack_seq(s1_ptr);
s1_ptr plain_seq(s1_ptr s);
void unpack_to_index(s1_ptr);
object eu_letter(s1_ptr, intptr_t);
int is_a_string(object);
int make_string(object_ptr);
s1_ptr SequenceCopy(s1_ptr);
HELPER s1_ptr SEQ_PTR_U(object ob)
{
	s1_ptr s = SEQ_PTR(ob);
	if (IS_SEQUENCE(ob) && IS_PACKED_S1(s))
		s = plain_seq(s);
	return s;
}
HELPER intptr_t SEQ_LEN(object ob)
{
	s1_ptr s = SEQ_PTR(ob);
	return IS_PACKED_S1(s) ? PACKED_LEN(s) : s->length;
}
/* An atom as a number of elements or a place in a sequence: a fraction is cut
   off, and what is out of the range of an int becomes its lowest or highest. */
HELPER int AS_COUNT(object ob)
{
	if (IS_ATOM_INT(ob))
		return ob > 0x7FFFFFFF ? 0x7FFFFFFF : ob < -0x7FFFFFFF ? -0x7FFFFFFF : (int)ob;
	eudouble d = DBL_PTR(ob)->dbl;
	return d >= 2147483647.0 ? 0x7FFFFFFF : d > -2147483647.0 ? (int)d : -0x7FFFFFFF;
}
/* ob is a sequence */
HELPER s1_ptr LIST_PTR(object ob)
{
	s1_ptr s = SEQ_PTR(ob);
	if (IS_PACKED_S1(s))
		unpack_to_index(s);
	return s;
}
/* Element i of s, for a value that only lives in one routine and that is never
   stored: when s is packed, it refers to *box, on the stack. The reference count
   is so high that nothing frees or changes the box. */
HELPER object ELEMENT(s1_ptr s, intptr_t i, d_ptr box)
{
	if (IS_PACKED_S1(s)) {
		if (PACKED_ALL_DBL(s)) {
			box->dbl = (eudouble)PACKED_DATA(s)[i - 1];
			box->ref = 1 << 30;
			box->cleanup = 0;
			return MAKE_DBL(box);
		}
		if (((uint64_t)(uintptr_t)s->cleanup >> 34 & 3) != 0)
			return eu_letter(s, i);
		unpack_to_index(s);
	}
	return s->base[i];
}

/* Element i of s, which has one: a letter of a text, or as it is in an ordinary
   sequence. Anything else that is packed has no length either. */
HELPER object OTHER_ELEMENT(s1_ptr s, intptr_t i)
{
	if (IS_PACKED_S1(s)) {
		uint64_t kind = (uint64_t)(uintptr_t)s->cleanup >> 34 & 3;
		if (kind == 1)
			return ((unsigned char *)((object_ptr)(s + 1) + 2))[i - 1];
		if (kind != 0)
			return eu_letter(s, i);
		unpack_to_index(s);
	}
	return s->base[i];
}
#define PLAIN_PLACE(s, i) __builtin_expect((uintptr_t)(i) - 1 < (uintptr_t)(s)->length, 1)
HELPER object READ_AT(s1_ptr s, intptr_t i)
{
	return PLAIN_PLACE(s, i) ? s->base[i] : OTHER_ELEMENT(s, i);
}
/* Whether v was put into the text in *var. If it is a text that v cannot be put
   into, it is a list after this. */
int eu_put_letter(object_ptr var, object subscript, object v);
HELPER int PUT_LETTER(object_ptr var, object subscript, object v)
{
	return !PLAIN_PLACE(SEQ_PTR(*var), subscript) && IS_PACKED_S1(SEQ_PTR(*var))
		&& eu_put_letter(var, subscript, v);
}
/* The sequence in *var, as an ordinary one, whose elements are about to change */
HELPER s1_ptr LIST_TO_CHANGE(object_ptr var)
{
	s1_ptr s = SEQ_PTR(*var);
	if (IS_PACKED_S1(s)) {
		s = SequenceCopy(s);
		*var = MAKE_SEQ(s);
	}
	return s;
}
/* A value to poke, of size bytes, that is no integer. An error if it is too large */
uint64_t PokeValue(object x, int size);
/* The same, to go into one of its elements. A character has no elements: that is an
   error, and the text stays a text. */
void CheckWriting(object s, object i);
HELPER s1_ptr LIST_TO_ENTER(object_ptr var)
{
	s1_ptr s = SEQ_PTR(*var);
	if (IS_PACKED_S1(s) && ((uint64_t)(uintptr_t)s->cleanup >> 34 & 3) != 0)
		CheckWriting(0, 1);
	return LIST_TO_CHANGE(var);
}
/* A text as it is, or an ordinary sequence */
HELPER s1_ptr TEXT_OR_LIST(object ob)
{
	s1_ptr s = SEQ_PTR(ob);
	if (IS_PACKED_S1(s) && ((uint64_t)(uintptr_t)s->cleanup >> 34 & 3) == 0)
		unpack_seq(s);
	return s;
}
object EmptyLike(object);
object as_text(object);

#define RefDS(a) ++(SEQ_PTR(a)->ref)    
#define RefDSn(a,n) (SEQ_PTR(a)->ref += n)    
#define Ref(a) if (IS_DBL_OR_SEQUENCE(a)) { RefDS(a); }
#define Refn(a,n) if (IS_DBL_OR_SEQUENCE(a)) { RefDSn(a,n); }

#define DeRefDS(a) if (--(SEQ_PTR(a)->ref) == 0 ) { de_reference((s1_ptr)(a)); }
#define DeRefDSi(a) if (--(SEQ_PTR(a)->ref) == 0 ) { de_reference_i((s1_ptr)(a)); }

#define DeRef(a) if (IS_DBL_OR_SEQUENCE(a)) { DeRefDS(a); }
#define DeRefi(a) if (IS_DBL_OR_SEQUENCE(a)) { DeRefDSi(a); }

#define UNIQUE(seq) (((s1_ptr)(seq))->ref == 1)

#define EF_READ 1

#define LESS       1
#define GREATEREQ  2
#define EQUALS     3
#define NOTEQ      4
#define LESSEQ     5
#define GREATER    6
#define NOT        7
#define AND        8
#define OR         9
#define MINUS     10
#define PLUS      11
#define UMINUS    12
#define MULTIPLY  13
#define DIVIDE    14
#define OR_BITS   24  
#define XOR_BITS  26
#define SQRT      41
#define NOT_BITS  51
#define AND_BITS  56
#define RAND      62
#define FLOOR_DIV 63
#define REMAINDER 71
#define POWER     72
#define ARCTAN    73
#define LOG       74
#define SIN       80
#define COS       81
#define TAN       82
#define FLOOR     83
#define XOR      152

struct replace_block {
	object_ptr copy_to;
	object_ptr copy_from;
	object_ptr start;
	object_ptr stop;
	object_ptr target;
};

typedef struct replace_block *replace_ptr;

object call_c(int,object,object);
void call_machine_code(uintptr_t);
object Command_Line();
void show_console();
object Dpower();
object Dand_bits();
object Dand();
object Ddivide();
object Dremainder();
void Cleanup();
void init_literal();
char **make_arg_cv(char *cmdline, int *argc);
void neu_manifest();
void neu_signals(void);
object NewDouble(eudouble);
/* for atoms that are kept out of memory: see source/unbox.e */
eudouble UnboxError();
#define UNBOX(ob) (IS_ATOM(ob) ? DBL_PTR(ob)->dbl : UnboxError())
/* a number that is not an integer, and that nothing else refers to */
#define OWN_DBL(ob) ((object)(ob) < NOVALUE && IS_ATOM(ob) \
			&& DBL_PTR(ob)->ref == 1 && DBL_PTR(ob)->cleanup == 0)
void RTFatal(char *, ...);
/* floor(a / b) of two integers, exactly: a double has only 53 of the bits.
   b is not 0. (MININT / -1 is one more than an integer can be.) */
HELPER intptr_t FLOOR_QUOTIENT(intptr_t a, intptr_t b)
{
	intptr_t q = a / b;

	return q - (((a ^ b) < 0) & (q * b != a));
}
/* has the variable of a for loop gone past the limit, upward or downward? */
#define LOOP_ABOVE(v, limit) ((IS_ATOM_INT(v) && IS_ATOM_INT(limit)) \
			? (v) > (limit) : binary_op_a(GREATER, v, limit))
#define LOOP_BELOW(v, limit) ((IS_ATOM_INT(v) && IS_ATOM_INT(limit)) \
			? (v) < (limit) : binary_op_a(LESS, v, limit))
HELPER eudouble U_sqrt(eudouble a)
{
	if (__builtin_expect(a < 0, 0))
		RTFatal("attempt to take square root of a negative number");
	return sqrt(a);
}
HELPER eudouble U_divide(eudouble a, eudouble b)
{
	if (__builtin_expect(b == 0, 0))
		RTFatal("attempt to divide by 0");
	return a / b;
}
eudouble U_sin(eudouble);
eudouble U_cos(eudouble);
eudouble U_tan(eudouble);
eudouble U_arctan(eudouble);
eudouble U_log(eudouble);
void DeRef5(object, object, object, object, object);
void de_reference(s1_ptr);
void de_reference_i(s1_ptr);
double current_time(void);
double floor(double);
double fabs(double);
object binary_op_a(int, object, object);
object binary_op(int, object, object);
object binary_op_to(int, object, object, object);
void *which_file(object, int);
object unary_op(int, object);
object NewS1(intptr_t);
object compare(object, object);
int equal_objects(object, object);
void EFree(char *);
intptr_t get_pos_int(char *, intptr_t);
object make_pointer(uintptr_t);
uintptr_t pointer_value(char *, object);
object memory_set(object d, object v, object n);
object memory_copy(object d, object s, object n);
object EOpen(object, object, object);
void EClose(object);
object EPrintf(object, object, object);
void EPuts(object, object);
void Concat(object *, object, object);
void Concat_N(object *, object *, int);
void Append(object *, object, object);
void Prepend(object *, object, object);
object *OwnPlace(object *, object, object);
void AppendElement(object *, object *, object, object *, int);
void PrependElement(object *, object *, object, object *, int);
void ConcatElement(object *, object *, object, object *, int);
object EGetEnv(object name);
void RHS_Slice(object, object, object);
object find(object, object);
object e_match(object, object);
void ctrace(char *);
object e_floor(object);
object DoubleToInt(object);
object machine(object, object);
object neu_sqlite(object);
object neu_unicode(object);
object neu_argon2(object);
object Repeat(object, object);
void RepeatElem(object*, object, int);
object CopyObject(object);
void cleanup_object(object);

/* maps: see source/be_map.h */
object MapLiteral(object);
object MapRecord(object);
object MapGet(object, object);
struct map_shape;
struct map;
struct map_shape *MapShape(uint32_t, const object *);
struct map *NewRecord(struct map_shape *);
object MapGetAt(object, object, uint32_t *);
void MapSetAt(object_ptr, object, object, uint32_t *);
void MapSet(object_ptr, object, object);
object MapFind(object, object, object);
int MapHas(object, object);
int MapNext(object, object_ptr, object_ptr, object_ptr);
void NotAList(object);
object MapOwn(object);
object_ptr MapElement(object, object);
void MapRemove(object_ptr, object, object, object);
object MapLength(object);
object power(object, object);
object EGets(object);
void shift_args(int, char**);
object NewString(char *);
object e_log(object a);
object De_log(d_ptr a);
object e_sin(object a);
object De_sin(object a);
object e_cos(object a);
object De_cos(object a);
object e_tan(object a);
object De_tan(object a);
object e_arctan(object);
object De_arctan(object a);

int32_t good_rand();
#ifdef __GNUC__
#if !defined(EMINGW) && !defined(__MINGW32__) && !defined(__CYGWIN32__)
char *malloc(size_t);
#endif
#endif
void setran();
void eu_startup(struct routine_list *rl, struct ns_list *nl, char **ip,
				int cps, int clk);
void exit(int);
int CRoutineId(int, int, object);
object e_sqrt(object);
void AssignSlice(object, object, object);
void StdPrint(object, object, int);
void ClearScreen();
void Position(object, object);
object CommandLine(void);
void system_call(object, object);
void RTFatal(char *, ...);

// be_alloc:
char *TransAlloc(unsigned long);

// be_decompress:
object decompress(uintptr_t c);

// be_runtime:
extern void *xstdin;
extern object *rhs_slice_target;
extern s1_ptr *assign_slice_seq;
#define IFILE FILE*
object EGetc(object);
extern int insert_pos;
extern int trace_lines;

object find_from(object,object,object);
object e_match_from(object aobj, object bobj, object c);
void Tail(s1_ptr , object , object_ptr );
void Head(s1_ptr , object , object_ptr );
object Remove_elements(int start, int stop, int in_place );
s1_ptr Add_internal_space(object a,int at,int len);
object system_exec_call(object command, object wait);
void InsertAt(object_ptr target, object a, object b, intptr_t pos);
void Splice(object_ptr target, object a, object b, intptr_t pos);
object Insert(object a,object b,int pos);
object calc_hash(object a, object b);
object Dor_bits(d_ptr a, d_ptr b);
object Dxor_bits(d_ptr a, d_ptr b);
object not_bits(object a);
object Dxor(object a, object b);
object Dor(object a, object b);
object Xor(object a, object b);
object Date();
cleanup_ptr ChainDeleteRoutine( cleanup_ptr old, cleanup_ptr prev );
/* where the value of AddCleanup() comes from: a variable, a literal, or a temp, which gives
   its reference away */
enum { CLEANUP_OF_VARIABLE, CLEANUP_OF_LITERAL, CLEANUP_OF_TEMP };
object AddCleanup( object x, cleanup_ptr cup, int from );
cleanup_ptr DeleteRoutine( object e_index );
void DeRef1(object a);
void Replace(replace_ptr rb);
void UserCleanup(int);

// from be_task.h
extern int tcb_size;
extern int current_task;
extern double clock_period;
#ifdef _WIN32
#include <windows.h>

// Address to a fiber:
#define TASK_HANDLE LPVOID

#else

// Address of the task's context (struct task_context in be_task.c):
#define TASK_HANDLE void *

#endif

struct interpreted_task{
	intptr_t *pc;         // program counter for this task
	object_ptr expr_stack; // call stack for this task
	object_ptr expr_max;   // current top limit of stack
	object_ptr expr_limit; // don't start a new routine above this
	object_ptr expr_top;   // stack pointer
	int stack_size;        // current size of stack
};

struct translated_task{
	TASK_HANDLE task;
};

// Task Control Block - sync with euphoria\include\euphoria.h
struct tcb {
	int rid;         // routine id
	double tid;      // external task id
	int type;        // type of task: T_REAL_TIME or T_TIME_SHARED
	int status;      // status: ST_ACTIVE, ST_SUSPENDED, ST_DEAD
	double start;    // start time of current run
	double min_inc;  // time increment for min
	double max_inc;  // time increment for max 
	double min_time; // minimum activation time
					 // or number of executions remaining before sharing
	double max_time; // maximum activation time (determines task order)
	int runs_left;   // number of executions left in this burst
	int runs_max;    // maximum number of executions in one burst
	int next;        // index of next time-share task
	object args;     // args to call task procedure with at startup
	
	int mode;  // TRANSLATED_TASK or INTERPRETED_TASK
	union task_impl {
		struct interpreted_task interpreted;
		struct translated_task translated;
	} impl;

	// Where the task is in the scheduler's lists (see be_task.c)
	int prev;        // time-share task before this one
	int ready_next;  // the same two for the time-share tasks with runs left
	int ready_prev;
	int heap_at;     // place among the real-time tasks
	double order;    // greater for a real-time task that was added later
};

extern struct tcb *tcb;

// TASK API:
void task_yield();
void task_schedule(object task, object sparams);
void task_suspend(object a);
object task_list();
object task_status(object a);
void task_clock_stop();
void task_clock_start();
object ctask_create(object r_id, object args);
void InitTask();
void terminate_task(int task);
void scheduler(double now);
double Wait(double t);

// be_w:
extern int in_from_keyb;
extern int TraceOn;
void check_has_console();
void ThrowAt(object value, int line);

/* Maps: see source/be_map.h, which has the same. */
/* The keys of a map that was made with fixed names, such as a record: all maps made
   with the same names in the same order share them. A shape is never changed or let go. */
struct map_shape {
	struct map_shape *next;     /* the next one in shapes[] */
	uint64_t *index;            /* as in struct map */
	uint32_t mask;
	uint32_t count;             /* 0 in the shape of all other maps */
	object keys[];
};

struct map {
	struct s1 s;
	struct map_row *rows;
	intptr_t count;
	uint64_t *index;
	uint32_t mask;
	uint32_t used;
	uint32_t capacity;
	object end;
	struct map_shape *shape;
	object fields[];
};
#ifdef MAP_MARK
#define MAKE_MAP(x) MAKE_SEQ(x)
#else
#define MAKE_MAP(x) ( (object) (((uintptr_t)(x) >> 3) | MAP_MASK) )
#endif
#define MAP_PTR(ob) ( (struct map *) OBJ_ADDRESS(ob) )

/* m.name: *at is where the name was the last time, and nearly always is again. */
HELPER object MapField(object m, object key, uint32_t *at)
{
	struct map *p = MAP_PTR(m);
	uint32_t i = *at;

	if (__builtin_expect(i < p->shape->count && p->shape->keys[i] == key, 1))
		return p->fields[i];
	return MapGetAt(m, key, at);
}

/* m.name = value, which takes over a reference to value */
HELPER void MapSetField(object_ptr m, object key, object value, uint32_t *at)
{
	struct map *p = MAP_PTR(*m);
	uint32_t i = *at;

	if (__builtin_expect(i < p->shape->count && p->shape->keys[i] == key && p->s.ref == 1, 1)) {
		object old = p->fields[i];
		p->fields[i] = value;
		DeRef(old);         /* last: this can run a clean-up routine */
	}
	else
		MapSetAt(m, key, value, at);
}

/* Has s an element at place, and is it a map? (see source/be_map.h) */
HELPER int MapAt(object s, object place)
{
	s1_ptr list;
	intptr_t at;

	if (!IS_SEQUENCE(s))
		return 0;
	list = SEQ_PTR(s);
	if (IS_PACKED_S1(list))
		return 0;       /* it has only numbers */
	if (IS_ATOM_INT(place))
		at = place;
	else if (IS_ATOM_DBL(place)) {
		double d = DBL_PTR(place)->dbl;
		if (!(d >= 1.0 && d <= (double)list->length))
			return 0;
		at = (intptr_t)d;
	}
	else
		return 0;
	return at >= 1 && at <= list->length && IS_MAP(list->base[at]);
}

/* does s[i] exist? (for a sequence s and an integer i) A packed sequence says it
   has length 0. */
#define IN_RANGE(s, i) ((uintptr_t)(i) - 1 < (uintptr_t)SEQ_PTR(s)->length \
	|| (IS_PACKED_S1(SEQ_PTR(s)) && (uintptr_t)(i) - 1 < (uintptr_t)PACKED_LEN(SEQ_PTR(s))))
void CheckReading(object s, object i);
void CheckWriting(object s, object i);
/* ob[i] for an integer i, with an error if there is no such element. An element of an
   ordinary sequence, by far the most usual, takes a single test. */
HELPER object READ_OTHER(object ob, object i)
{
	if (!(IS_SEQUENCE(ob) && IN_RANGE(ob, i)))
		CheckReading(ob, i);
	return OTHER_ELEMENT(SEQ_PTR(ob), i);
}
#define READ_SEQ(ob, i) (PLAIN_PLACE(SEQ_PTR(ob), i) ? SEQ_PTR(ob)->base[i] : READ_OTHER(ob, i))
#define READ_ANY(ob, i) (IS_SEQUENCE(ob) && PLAIN_PLACE(SEQ_PTR(ob), i) ? SEQ_PTR(ob)->base[i] : READ_OTHER(ob, i))
/* As PUT_LETTER(), also with an error if there is no such element. *var is a sequence. */
HELPER int PUT_OTHER(object_ptr var, object i, object v)
{
	if (!IN_RANGE(*var, i))
		CheckWriting(*var, i);
	return PUT_LETTER(var, i, v);
}
#define PUT_CHECKED(var, i, v) (!PLAIN_PLACE(SEQ_PTR(*(var)), i) && PUT_OTHER(var, i, v))
/* a variable that holds its double directly, before it has a value: a NaN that
   no calculation gives */
#define NOT_SET __builtin_nan("0x5e7")
HELPER int IS_NOT_SET(double x)
{
	union { double d; uint64_t bits; } it, unset;

	it.d = x;
	unset.d = NOT_SET;
	return it.bits == unset.bits;
}
extern int run_time_checks;

/* a function as a value: see be_routine.c, whose be_routine.h has the same */
struct routine_value {
	struct s1 s;
	intptr_t rid;
	const char *name;
	void *routine;
	object end;
};
#define ROUTINE_PTR(ob) ( (struct routine_value *) OBJ_ADDRESS(ob) )
object MakeRoutine(int rid, const char *name);
int is_a_routine(object x);
struct routine_list *FindCallee(object x, int count, int is_func);

/* the place in _00[] for a routine or its id */
/* a number can be an integer that was computed as 2.0 */
#define ROUTINE_ID(ob) ( IS_ATOM_INT(ob) ? (intptr_t)(ob) : IS_ROUTINE(ob) ? ROUTINE_PTR(ob)->rid : (intptr_t)DBL_PTR(ob)->dbl )

/* how a routine that a DLL exports is called: only 32-bit Windows makes a difference */
#ifdef _WIN32
#define STDCALL_ROUTINE __stdcall
#else
#define STDCALL_ROUTINE
#endif

/* what a call of the routine in a variable calls */
HELPER struct routine_list *Callee(object x, int count, int is_func)
{
	if (IS_ROUTINE(x)) {
		struct routine_list *r = (struct routine_list *)ROUTINE_PTR(x)->routine;
		if (r->num_args == count && !(is_func && r->is_proc))
			return r;
	}
	return FindCallee(x, count, is_func);
}
void NotSet(char *name);
void WrongType(object_ptr var, int type, char *name);
void CheckInteger(object_ptr var, char *name);
void BadComparison(object a, object b);
void CheckCall(object id, object args, int is_proc);
void CheckPeek(object what);
void CheckPoke(object values);
void CheckDeleteRoutine(object id);
extern object eu_sizeof( object data_type );

#if _WIN32
#define __global_routine __stdcall
#define ONEFORWINDOWS 1
#else
#define __global_routine
#define ONEFORWINDOWS 0
#endif


#endif

#ifdef __EMSCRIPTEN__
object neu_web_call(object address, int is_func, int count, object *args);
#endif

int getKBchar();

#if defined(NEU_TRY) && !defined(NEU_TRY_H_)
#define NEU_TRY_H_
/* (main-.h includes this file again for it.)

   A program that has a try: see be_unwind.c. An error can leave a function at
   any call, and then lets go of what its variables have. So a variable forgets
   a value before it lets go of it, or hands it over. */
#include <setjmp.h>

/* the same as in be_unwind.c */
struct try_frame {
	jmp_buf jump;
	char *place;
	void *function;
	struct try_frame *outer;
	intptr_t level;
	int task;
	object error;
	void *unwinding;
#ifdef __EMSCRIPTEN__
	struct holder *holders;
#endif
};

struct routine_place {
	void *address;
	char *name;
	char *file;
};

void TryStart(struct routine_place *list);
void TryBegin(struct try_frame *frame, void *place, void *function);
void TryEnd(void);
object TryError(struct try_frame *frame);

/* (elsewhere setjmp() may save the signals too, which takes a system call) */
#if defined(_WIN32) || defined(__EMSCRIPTEN__)
#define TRY_SETJMP(j) setjmp(j)
#define TRY_FUNCTION(f) 0
#else
#define TRY_SETJMP(j) _setjmp(j)
#define TRY_FUNCTION(f) ((void *)(f))
#endif
#define TRY(t, f) (TryBegin(&(t), __builtin_frame_address(0), TRY_FUNCTION(f)), TRY_SETJMP((t).jump))

HELPER void let_go(object *x)
{
	object a = *x;

	if (IS_DBL_OR_SEQUENCE(a) && --(SEQ_PTR(a)->ref) == 0)
		de_reference((s1_ptr)a);
}
#define OWNED __attribute__((cleanup(let_go))) object

#ifdef __EMSCRIPTEN__
/* WebAssembly cannot unwind the stack of C. So the functions that run keep a
   list of their variables, and of their own names. An error goes through it. */
struct holder {
	object *variable;          /* or null: this is about the function */
	void *function;
	struct holder *outer;
};
extern struct holder *neu_holders;

HELPER void end_holding(struct holder *h)
{
	neu_holders = h->outer;
	if (h->variable != 0)
		let_go(h->variable);
}
#define HOLD(x) struct holder h##x __attribute__((cleanup(end_holding))) = {&(x), 0, neu_holders}; neu_holders = &h##x
#define IN_ROUTINE(f) struct holder h_routine __attribute__((cleanup(end_holding))) = {0, (void *)(f), neu_holders}; neu_holders = &h_routine
#endif

HELPER object take(object *x)
{
	object a = *x;

	*x = NOVALUE;
	return a;
}
#define TAKE(x) take(&(x))

/* The function has a try: x has to be in memory at every call, as it is there
   that the catch finds it. */
#define IN_MEMORY(x) __asm__ volatile ("" : : "r"(&(x)) : "memory")

#undef DeRef
#undef DeRefi
#undef DeRefDS
#undef DeRefDSi
#define DeRef(a) if (IS_DBL_OR_SEQUENCE(a)) { object a_ = (a); (a) = NOVALUE; \
	if (--(SEQ_PTR(a_)->ref) == 0) de_reference((s1_ptr)a_); }
#define DeRefi(a) if (IS_DBL_OR_SEQUENCE(a)) { object a_ = (a); (a) = NOVALUE; \
	if (--(SEQ_PTR(a_)->ref) == 0) de_reference_i((s1_ptr)a_); }
#define DeRefDS(a) DeRef(a)
#define DeRefDSi(a) DeRefi(a)
#define DeRef1(a) DeRef(a)
#endif
