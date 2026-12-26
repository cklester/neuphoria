/**
 * Trivial functions for testing how EUPHORIA's EUPHORIA to C bridge c_func and c_proc 
 * convert the values from EUPHORIA to C.
 * 
 * Note: Attemps to use bool and C_BOOL in any of these macros result in an error.  There is 
 * something special about one of these identifiers...  */ 

#include "euphoria.h"
/* smallest EUPHORIA integer */
#define EUPHORIA_MIN_INT MININT
#define EUPHORIA_MAX_INT MAXINT
#include <string.h>

#ifdef _WIN32
#define EXPORT __declspec(dllexport)
#else
#define EXPORT
#endif

#define C000_INT_VALUE 0xc0000000
#define C000_LONG_VALUE (0xC * (1L << (8*sizeof(long)-8)))
#define C000_SHORT_VALUE (0xC * (1 << (8*sizeof(short)-8)))
#define C000_LONGLONG_VALUE (0xC * (1LL << (8*sizeof(long long)-8)))
#define C000_ULONGLONG_VALUE (0xC * (1ULL << (8*sizeof(unsigned long long)-8)))
#define C000_FLOAT_VALUE (float)(0xC * (1 << (8*sizeof(float)-8)))
#define C000_DOUBLE_VALUE (double)(0xC * (1 << (8*sizeof(double)-8)))
typedef signed char Byte;
typedef unsigned char UByte;
typedef enum {false,true} Bool;

/* The expression falls within the signed int range but outside of that of EUPHORIA */
#define MAKE_BORDER_FUNCTIONS(ctype,etype) \
	EXPORT ctype etype ## _below_EUPHORIA_MIN_INT() \
	{\
		return EUPHORIA_MIN_INT - 20;\
	}\
	EXPORT ctype etype ## _above_EUPHORIA_MAX_INT() \
	{\
		return EUPHORIA_MAX_INT + 20;\
	}\
	EXPORT ctype etype ## _NOVALUE() \
	{\
		return NOVALUE; \
	}\
	EXPORT ctype etype ## _half_MIN() \
	{\
		return EUPHORIA_MIN_INT/2;\
	}\
	EXPORT ctype etype ## _half_MAX() \
	{\
		return EUPHORIA_MAX_INT/2; \
	}

#if INT32_MAX == INTPTR_MAX
MAKE_BORDER_FUNCTIONS(int,C_INT)
#endif

#if INT32_MAX == INTPTR_MAX || !defined(_WIN32)
MAKE_BORDER_FUNCTIONS(long,C_LONG)
#endif
MAKE_BORDER_FUNCTIONS(long long,C_LONGLONG)
MAKE_BORDER_FUNCTIONS(unsigned long long,C_ULONGLONG)
MAKE_BORDER_FUNCTIONS(float, C_FLOAT)
MAKE_BORDER_FUNCTIONS(double, C_DOUBLE)

#define MAKE_ID_FUNCTION(ctype,etype) \
	EXPORT ctype etype ## _id(ctype val) {\
		return val;\
	}
MAKE_ID_FUNCTION(Bool, C_BOOL)
MAKE_ID_FUNCTION(signed char, C_CHAR)
MAKE_ID_FUNCTION(Byte, C_BYTE)
MAKE_ID_FUNCTION(UByte, C_UBYTE)
MAKE_ID_FUNCTION(unsigned char, C_UCHAR)
MAKE_ID_FUNCTION(short, C_SHORT)
MAKE_ID_FUNCTION(unsigned short, C_USHORT)
MAKE_ID_FUNCTION(int, C_INT)
MAKE_ID_FUNCTION(unsigned int, C_UINT)
MAKE_ID_FUNCTION(void*, C_POINTER)
MAKE_ID_FUNCTION(long, C_LONG)
MAKE_ID_FUNCTION(unsigned long, C_ULONG)
MAKE_ID_FUNCTION(long long, C_LONGLONG)
MAKE_ID_FUNCTION(unsigned long long, C_ULONGLONG)

MAKE_ID_FUNCTION(float, C_FLOAT)
MAKE_ID_FUNCTION(double, C_DOUBLE)

	
#define MAKE_GET_VAL_FN(ctype,etype,prefix,testvalue) \
	EXPORT ctype etype ## prefix ## _value = testvalue; \
	EXPORT ctype etype ## prefix() { return etype ## prefix ## _value; }
	
MAKE_GET_VAL_FN(char,      C_CHAR,     _BFF_FD, 0xC0 - 20)
MAKE_GET_VAL_FN(short,     C_SHORT,    _BFF_FD, C000_SHORT_VALUE - 20)
MAKE_GET_VAL_FN(int,       C_INT,      _BFF_FD, C000_INT_VALUE - 20)
MAKE_GET_VAL_FN(long,      C_LONG,     _BFF_FD, C000_LONG_VALUE - 20)
MAKE_GET_VAL_FN(long long, C_LONGLONG, _BFF_FD, C000_LONGLONG_VALUE - 20)
MAKE_GET_VAL_FN(unsigned long long, C_ULONGLONG, _BFF_FD, C000_LONGLONG_VALUE - 20)

MAKE_GET_VAL_FN(char,      C_CHAR,     _M20, -20)
MAKE_GET_VAL_FN(short,     C_SHORT,    _M20, -20)
MAKE_GET_VAL_FN(int,       C_INT,      _M20, -20)
MAKE_GET_VAL_FN(long,      C_LONG,     _M20, -20)
MAKE_GET_VAL_FN(long long, C_LONGLONG, _M20, -20)
MAKE_GET_VAL_FN(unsigned long long, C_ULONGLONG, _M20, -20)

MAKE_GET_VAL_FN(char,      C_CHAR,     _M100, -100)
MAKE_GET_VAL_FN(short,     C_SHORT,    _M100, -10000)
MAKE_GET_VAL_FN(int,       C_INT,      _M100, -1000000000)
MAKE_GET_VAL_FN(long,      C_LONG,     _M100, ((sizeof(long) == sizeof(long long)) ? -1000000000000000000LL : -1000000000L) )
MAKE_GET_VAL_FN(long long, C_LONGLONG, _M100, -1000000000000000000LL)
MAKE_GET_VAL_FN(unsigned long long, C_ULONGLONG, _M100, -1000000000000000000LL)


EXPORT double sum_C_FLOAT_C_DOUBLE(float f1, double d1) {
	return f1 + d1;
}

EXPORT double sum_C_DOUBLE_C_FLOAT(double d1, float d2) {
	return d1+d2;
}

EXPORT double sum_C_FLOAT_C_FLOAT_C_DOUBLE(float f1, float f2, double f3) {
	return f1+f2+f3;
}

EXPORT double sum_C_FLOAT_C_DOUBLE_C_FLOAT_C_FLOAT_C_FLOAT_C_DOUBLE(float f1, double f2, float f3, float f4, float f5, double d6) {
	return f1+f2+f3+f4+f5+d6;
}

EXPORT double sum_C_FLOAT_C_FLOAT_C_FLOAT_C_FLOAT_C_FLOAT_C_FLOAT_C_FLOAT_C_FLOAT(float f1, float f2, float f3, float f4, float f5, float f6, float f7, float f8) {
	return f1+f2+f3+f4+f5+f6+f7+f8;	
}

EXPORT double sum_C_DOUBLE_C_DOUBLE_C_DOUBLE_C_DOUBLE_C_DOUBLE_C_DOUBLE_C_DOUBLE_C_DOUBLE(double f1, double f2, double f3, double f4, double f5, double f6, double f7, double f8) {
	return f1+f2+f3+f4+f5+f6+f7+f8;	
}

EXPORT unsigned long long bit_repeat(Bool bit, unsigned char count) {
	long long bit_vector = 0LL;
	// make sure bit is boolean.
	bit = (bit != false);
	while (count--) {
		bit_vector <<= 1;
		bit_vector |= bit;
	}
	return bit_vector;
}

double Dpow(double d, unsigned short n) {
	double base = 1.0;
	while (n--) base *= d;
	return base;
}


EXPORT double powsum(double d1, unsigned short n1, 
	double d2, unsigned short n2,
	double d3, unsigned short n3,
	double d4, unsigned short n4,
	double d5, unsigned short n5) {
	return Dpow(d1,n1)+Dpow(d2,n2)+Dpow(d3,n3)+Dpow(d4,n4)+Dpow(d5,n5);
}

EXPORT double sum_mul8df(double d1, double d2, double d3, double d4, double d5, double d6, double d7, double d8){
    return (d1+1)*(d2+2)*(d3+3)*(d4+4)*(d5+5)*(d6+6)*(d7+7)*(d8+8);
}

EXPORT double sum_mul8df2lli(double d1, double d2, double d3, double d4, double d5, double d6, double d7, double d8, long long l1, long long l2){
    return (d1+1)*(d2+2)*(d3+3)*(d4+4)*(d5+5)*(d6+6)*(d7+7)*(d8+8)*(l1+9)*(l2+10);
}

EXPORT double sum_8l6d(
	long i1, long i2, long i3, long i4, long i5, long i6, long i7, long i8,
	double d1, double d2, double d3, double d4, double d5, double d6 ){
	return ((double)(i1 + i2 + i3 + i4 + i5 + i6 + i7 + i8)) +
		(d1 + d2 + d3 + d4 + d5 + d6);
}

/* ---- Neuphoria's libffi FFI: structs by value, C99 bool, strings and
   typed call-backs (tests/t_ffi.e). The struct shapes are the ones raylib
   passes by value, since each ABI classifies them differently. ---- */
#include <stdbool.h>

typedef struct { float x, y; } Vec2;                 /* 8 bytes, two floats */
typedef struct { float x, y, z; } Vec3;              /* 12 bytes */
typedef struct { float x, y, w, h; } Rect;           /* 16 bytes, four floats */
typedef struct { unsigned char r, g, b, a; } Color4; /* 4 bytes */
typedef struct { int i; double d; } IntDouble;       /* mixed int and float */
typedef struct { Vec3 position, target, up; float fovy; int projection; } Cam3; /* 44 bytes */
typedef struct { float m[16]; } Mat4;                /* 64 bytes */
typedef struct { char name[8]; int id; } Named;      /* char array */
typedef struct { Vec2 pos; Color4 color; } Sprite;   /* nested */

EXPORT Vec2 vec2_add(Vec2 a, Vec2 b) { Vec2 r = { a.x + b.x, a.y + b.y }; return r; }
EXPORT Vec3 vec3_scale(Vec3 v, float s) { Vec3 r = { v.x * s, v.y * s, v.z * s }; return r; }
EXPORT float rect_area(Rect r) { return r.w * r.h; }
EXPORT Rect rect_grow(Rect r, float by) {
	Rect g = { r.x - by, r.y - by, r.w + 2 * by, r.h + 2 * by };
	return g;
}
EXPORT Color4 color_invert(Color4 c) {
	Color4 r = { 255 - c.r, 255 - c.g, 255 - c.b, c.a };
	return r;
}
EXPORT unsigned int color_pack(Color4 c) {
	return (unsigned)c.r << 24 | (unsigned)c.g << 16 | (unsigned)c.b << 8 | c.a;
}
EXPORT IntDouble intdouble_twice(IntDouble v) { IntDouble r = { v.i * 2, v.d * 2 }; return r; }
EXPORT Cam3 cam_move(Cam3 c, Vec3 by) {
	c.position.x += by.x; c.position.y += by.y; c.position.z += by.z;
	c.fovy += 1;
	c.projection += 1;
	return c;
}
EXPORT Mat4 mat4_identity_scaled(float s) {
	Mat4 m;
	int i;
	for (i = 0; i < 16; i++) m.m[i] = (i % 5 == 0) ? s : 0;
	return m;
}
EXPORT float mat4_trace(Mat4 m) { return m.m[0] + m.m[5] + m.m[10] + m.m[15]; }
EXPORT int named_len(Named n) { return (int)strlen(n.name) * 100 + n.id; }
EXPORT Sprite sprite_shift(Sprite s, float dx) { s.pos.x += dx; s.color.a = 7; return s; }
/* a struct after enough float arguments that it goes on the stack */
EXPORT float many_then_vec2(float a, float b, float c, float d, float e, float f,
							float g, float h, float i, Vec2 v) {
	return a + b + c + d + e + f + g + h + i + v.x * 10 + v.y * 100;
}

EXPORT bool bool_not(bool b) { return !b; }
EXPORT bool bool_is_positive(int i) { return i > 0; }
EXPORT long long_minus_one(void) { return -1; }

EXPORT int text_length(const char *s) { return s ? (int)strlen(s) : -1; }
EXPORT const char *text_greeting(int which) {
	return which == 0 ? "hello" : which == 1 ? "neuphoria" : NULL;
}

/* lists */
EXPORT double sum_doubles(const double *p, int n) {
	double t = 0;
	int i;
	for (i = 0; i < n; i++) t += p[i];
	return t;
}
EXPORT double sum_floats(const float *p, int n) {
	double t = 0;
	int i;
	for (i = 0; i < n; i++) t += p[i];
	return t;
}
EXPORT long long sum_list(const void *p, int size, int n) {
	/* signed integers of 1, 2, 4 or 8 bytes */
	long long t = 0;
	int i;
	for (i = 0; i < n; i++)
		t += size == 1 ? ((const signed char *)p)[i] : size == 2 ? ((const short *)p)[i]
			: size == 4 ? ((const int *)p)[i] : ((const long long *)p)[i];
	return t;
}
EXPORT Vec2 sum_vec2s(const Vec2 *p, int n) {
	Vec2 t = { 0, 0 };
	int i;
	for (i = 0; i < n; i++) { t.x += p[i].x; t.y += p[i].y; }
	return t;
}
EXPORT int total_length(const char **p, int n) {
	int t = 0, i;
	for (i = 0; i < n; i++) t += p[i] ? (int)strlen(p[i]) : 0;
	return t;
}
EXPORT int is_null(const double *p) { return p == NULL; }
EXPORT double double_in_place(double *p, int n) {
	int i;
	for (i = 0; i < n; i++) p[i] *= 2;
	return n ? p[n - 1] : 0;
}
EXPORT double sum_after(const double *p, int n, void (*f)(void)) {
	f();
	return sum_doubles(p, n);
}

/* typed call-backs */
EXPORT double call_dd_i(double (*f)(double, double, int), double a, double b, int i) {
	return f(a, b, i);
}
EXPORT Vec2 call_vec2(Vec2 (*f)(Vec2, float), Vec2 v, float s) { return f(v, s); }
EXPORT void call_void_float(void (*f)(float), float x) { f(x); }
EXPORT long long call_twelve(long long (*f)(int, int, int, int, int, int, int, int,
											int, int, int, int)) {
	return f(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12);
}
EXPORT int call_color(int (*f)(Color4)) {
	Color4 c = { 10, 20, 30, 40 };
	return f(c);
}
EXPORT bool call_bool(bool (*f)(int), int i) { return f(i); }

/* ---- for bindings made by bin/neubind.neu from tests/lib818.h: variadic
   functions, an exported variable and an array of structs ---- */
#include <stdarg.h>
#include <stdio.h>

typedef struct { Vec2 pts[3]; int n; } Poly;         /* array of structs */

EXPORT float poly_sum(Poly p) {
	float s = 0;
	int i;
	for (i = 0; i < p.n && i < 3; i++)
		s += p.pts[i].x + p.pts[i].y;
	return s;
}
EXPORT int sum_ints(int n, ...) {
	va_list ap;
	int s = 0;
	va_start(ap, n);
	while (n-- > 0)
		s += va_arg(ap, int);
	va_end(ap);
	return s;
}
EXPORT float poly_sum_at(const Poly *p) { return p ? poly_sum(*p) : -1; }
EXPORT int named_len_at(const Named *p) { return p ? named_len(*p) : -1; }
EXPORT unsigned long long same_bits(unsigned long long x) { return x; }
EXPORT int all_bits(unsigned long long x) { return x == ~0ULL; }

EXPORT const char *format_text(const char *fmt, ...) {
	static char buf[256];
	va_list ap;
	va_start(ap, fmt);
	vsnprintf(buf, sizeof buf, fmt, ap);
	va_end(ap);
	return buf;
}
EXPORT int counter818 = 42;
