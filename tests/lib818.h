/* The libffi part of source/test818.c (lib818.dll), declared for
   bin/neubind.neu. lib818_bind.e is made from this header by:
     neu bin/neubind.neu -lib ./lib818.dll -o tests/lib818_bind.e tests/lib818.h
   t_bindgen.e tests the result, and checks that it is up to date. */
#ifndef LIB818_H
#define LIB818_H

#include <stdbool.h>

#define LIB818_VERSION 3
#define LIB818_SCALE 2.5
#define LIB818_NAME "lib818"
#define LIB818_FLAG_A 0x01
#define LIB818_FLAG_B (LIB818_FLAG_A << 4)
#define LIB818_MASK (LIB818_FLAG_A | LIB818_FLAG_B | 0x100)
#define LIB818_KEY 's'
#define LIB818_BACKSPACE '\b'
#define LIB818_CTRL(key) ((key) | 0x20000000)
#define LIB818_ALT(key) ((key) | 0x40000000)
#define LIB818_BLEND(LIB818_KEY, by) (LIB818_KEY * 10 + by)
#define LIB818_CTRL_KEY LIB818_CTRL(LIB818_KEY)
#define LIB818_CTRL_ALT_KEY LIB818_CTRL(LIB818_ALT(LIB818_KEY))
#define LIB818_BLENDED LIB818_BLEND(2, LIB818_VERSION)

typedef struct { float x, y; } Vec2;
typedef struct { float x, y, z; } Vec3;
typedef struct { float x, y, w, h; } Rect;
typedef struct { unsigned char r, g, b, a; } Color4;
typedef struct { int i; double d; } IntDouble;
typedef struct { Vec3 position, target, up; float fovy; int projection; } Cam3;
typedef struct { float m[16]; } Mat4;
typedef struct { char name[8]; int id; } Named;
typedef struct { Vec2 pos; Color4 color; } Sprite;
typedef struct { Vec2 pts[3]; int n; } Poly;

#define LIB818_RED (Color4){ 230, 41, 55, 255 }
#define LIB818_ORIGIN (Vec2){ 0.0f, 0.0f }

typedef enum { SHAPE_NONE = 0, SHAPE_CIRCLE = 10, SHAPE_SQUARE, SHAPE_LAST = SHAPE_SQUARE + 5 } Shape;

typedef double (*DDIFunc)(double a, double b, int i);
typedef Vec2 (*Vec2Func)(Vec2 v, float s);
typedef void (*FloatProc)(float x);
typedef int (*ColorFunc)(Color4 c);
typedef bool (*BoolFunc)(int i);

Vec2 vec2_add(Vec2 a, Vec2 b);
Vec3 vec3_scale(Vec3 v, float s);
float rect_area(Rect r);
Rect rect_grow(Rect r, float by);
Color4 color_invert(Color4 c);
unsigned int color_pack(Color4 c);
IntDouble intdouble_twice(IntDouble v);
Cam3 cam_move(Cam3 c, Vec3 by);
Mat4 mat4_identity_scaled(float s);
float mat4_trace(Mat4 m);
int named_len(Named n);
Sprite sprite_shift(Sprite s, float dx);
float many_then_vec2(float a, float b, float c, float d, float e, float f,
                     float g, float h, float i, Vec2 v);
float poly_sum(Poly p);
float poly_sum_at(const Poly *p);
Vec2 sum_vec2s(const Vec2 *p, int n);
int named_len_at(const Named *p);
static const Vec2 vec2_ones = { 1.0f, 1.0f };
static const Sprite sprite_red = { { 3.0f, 4.0f }, { 230, 41, 55, 255 } };

bool bool_not(bool b);
bool bool_is_positive(int i);
long long_minus_one(void);
int text_length(const char *s);
const char *text_greeting(int which);

double call_dd_i(DDIFunc f, double a, double b, int i);
Vec2 call_vec2(Vec2Func f, Vec2 v, float s);
void call_void_float(FloatProc f, float x);
int call_color(ColorFunc f);
bool call_bool(BoolFunc f, int i);

int sum_ints(int n, ...);
const char *format_text(const char *fmt, ...);

extern int counter818;

#endif
