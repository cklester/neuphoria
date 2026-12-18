#ifndef OBJECT_H_
#define OBJECT_H_

#include <stdint.h>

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

/* Atoms are IEEE doubles. Build with -DEUDOUBLE_LONG to use long double on
   64-bit targets instead (the 4.x behavior): exact for integers up to 2^64,
   but slower, and soft-float on ARM64. Every object file and every
   translated program must agree on this setting. */
#if INTPTR_MAX != INT32_MAX && defined(EUDOUBLE_LONG)
typedef long double eudouble;
#define EUDOUBLE_IS_LONG 1
#define EUDOUBLE_FMT_L "L"
#else
typedef double eudouble;
#define EUDOUBLE_FMT_L ""
#endif

struct d {                         /* a double precision number */
	eudouble dbl;                    /* double precision value */
#if INTPTR_MAX == INT32_MAX
	int ref;                      /* reference count */
#else
	intptr_t ref;                      /* reference count */
#endif
	cleanup_ptr cleanup;           /* custom clean up when sequence is deallocated */
}; /* total 16 bytes */

#define D_SIZE (sizeof(struct d))

#include <stddef.h>
_Static_assert(offsetof(struct d, ref) == offsetof(struct s1, ref),
	"struct d and struct s1 must keep ref at the same offset");

typedef struct d  *d_ptr;
typedef struct s1 *s1_ptr;


#endif
