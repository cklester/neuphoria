/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                                 UNICODE                                   */
/*                                                                           */
/*****************************************************************************/
/*
 * The runtime's half of include/std/unicode.e, which describes what each
 * operation does. The tables, be_unicode_data.h, are made by
 * source/unicode/mkunicode.ex.
 *
 * Text is a sequence of code points, except for the bytes and UTF-16 units that
 * the four conversions read or write. An operation that meets an element it
 * cannot take gives the index of that element, an integer, instead of a
 * sequence; std/unicode.e then stops the program with a message. If nothing
 * has to change, the result is the argument itself, not a copy.
 */

#include <stdint.h>
#include <string.h>

#include "alldefs.h"
#include "be_runtime.h"
#include "be_machine.h"
#include "be_alloc.h"
#include "be_unicode_data.h"

#define MAX_CODE_POINT 0x10FFFF
#define REPLACEMENT 0xFFFD
#define IS_SURROGATE(c) (((c) & ~0x7FF) == 0xD800)

/* std/unicode.e has the same numbers */
enum {
	UTF8_DECODE = 1, UTF8_ENCODE, UTF8_ERROR, UTF16_DECODE, UTF16_ENCODE,
	UPPER_CASE, LOWER_CASE, FOLD_CASE, NORMALIZE, CHARACTERS, VERSION
};

/* normal forms: add these up */
#define COMPOSED 1
#define COMPATIBLE 2

/**********/
/* Tables */
/**********/

#define LOOK_UP(name, shift, c) \
	name##_value[((size_t)name##_block[(c) >> (shift)] << (shift)) + ((c) & ((1 << (shift)) - 1))]

/* the fields of a character's properties, as mkunicode.ex packs them */
#define COMBINING_CLASS(p) ((p) & 0xFF)
#define BREAK_CLASS(p)     (((p) >> 8) & 0xF)
#define CONJUNCT_CLASS(p)  (((p) >> 12) & 3)
#define IS_CASED(p)        ((p) & 0x4000)
#define IS_IGNORABLE(p)    ((p) & 0x8000)
#define CAN_BE_SECOND(p)   ((p) & 0x10000)

static uint32_t properties_of(uint32_t c)
{
	return properties[LOOK_UP(property, PROPERTY_SHIFT, c)];
}

/* the code point at *p in UTF-16 text from the tables, which is always valid */
static uint32_t next_utf16(const uint16_t **p)
{
	uint32_t c = *(*p)++;
	if (IS_SURROGATE(c))
		c = 0x10000 + ((c & 0x3FF) << 10) + (*(*p)++ & 0x3FF);
	return c;
}

/*************/
/* Sequences */
/*************/

/* If x is a whole number from 0 to max, store it in *result. */
static int get_number(object x, uint32_t max, uint32_t *result)
{
	eudouble d;
	if (IS_ATOM_INT(x)) {
		if (x < 0 || x > (object)max)
			return 0;
		*result = (uint32_t)x;
		return 1;
	}
	if (!IS_ATOM(x))
		return 0;
	d = DBL_PTR(x)->dbl;
	if (!(d >= 0 && d <= max) || (eudouble)(uint32_t)d != d)
		return 0;
	*result = (uint32_t)d;
	return 1;
}

/* the elements of s in an array, or NULL and the index of the first that is
   not a whole number from 0 to max */
static uint32_t *get_numbers(s1_ptr s, uint32_t max, intptr_t *bad)
{
	intptr_t i;
	uint32_t *a = (uint32_t *)EMalloc((s->length + 1) * sizeof(uint32_t));
	for (i = 0; i < s->length; i++) {
		if (!get_number(s->base[i + 1], max, &a[i])) {
			EFree((char *)a);
			*bad = i + 1;
			return NULL;
		}
	}
	return a;
}

static object same(s1_ptr s)
{
	s->ref++;
	return MAKE_SEQ(s);
}

/* Whether every element is an integer from 0 to max, so that an operation that
   leaves those alone can give back its argument. */
static int all_below(s1_ptr s, intptr_t limit)
{
	intptr_t i;
	for (i = 1; i <= s->length; i++) {
		if ((uintptr_t)s->base[i] >= (uintptr_t)limit)
			return 0;
	}
	return 1;
}

/* an array that grows */
typedef struct {
	uint32_t *data;
	size_t used, size;
} buffer;

static void start(buffer *b, size_t size)
{
	b->size = size + 32;
	b->used = 0;
	b->data = (uint32_t *)EMalloc(b->size * sizeof(uint32_t));
}

static void add(buffer *b, uint32_t c)
{
	if (b->used == b->size) {
		b->size *= 2;
		b->data = (uint32_t *)ERealloc((char *)b->data, b->size * sizeof(uint32_t));
	}
	b->data[b->used++] = c;
}

static object to_sequence(const uint32_t *a, size_t n)
{
	size_t i;
	s1_ptr s = NewS1((intptr_t)n);
	object_ptr to = s->base + 1;
	for (i = 0; i < n; i++)
		to[i] = MAKE_INT(a[i]);
	return MAKE_SEQ(s);
}

/* the buffer as a sequence, or s itself if they are equal */
static object finish(buffer *b, s1_ptr s)
{
	size_t i;
	object result;
	if (b->used == (size_t)s->length) {
		for (i = 0; i < b->used && s->base[i + 1] == (object)b->data[i]; i++)
			;
		if (i == b->used) {
			EFree((char *)b->data);
			return same(s);
		}
	}
	result = to_sequence(b->data, b->used);
	EFree((char *)b->data);
	return result;
}

/********************/
/* UTF-8 and UTF-16 */
/********************/

/* Reads one character of UTF-8 at from[i]. Returns its length and stores it in
   *c. If what is there is not valid, stores REPLACEMENT and returns minus the
   length of the start of a character that is there, at least one byte: "maximal
   subpart" in chapter 3 of the Unicode Standard, which recommends one U+FFFD
   for each, as web browsers do. An element that is no byte ends a character. */
static int read_utf8(const object_ptr from, intptr_t i, intptr_t n, uint32_t *c)
{
	uint32_t b, value;
	uint32_t low = 0x80, high = 0xBF;   /* the range of the second byte */
	int length, k;

	*c = REPLACEMENT;
	if (!get_number(from[i], 0xFF, &b))
		return -1;
	if (b < 0x80) {
		*c = b;
		return 1;
	}
	if (b >= 0xC2 && b <= 0xDF) {
		length = 2;
		value = b & 0x1F;
	}
	else if (b >= 0xE0 && b <= 0xEF) {
		length = 3;
		value = b & 0x0F;
		if (b == 0xE0)
			low = 0xA0;     /* less has a shorter form */
		else if (b == 0xED)
			high = 0x9F;    /* more is a surrogate */
	}
	else if (b >= 0xF0 && b <= 0xF4) {
		length = 4;
		value = b & 0x07;
		if (b == 0xF0)
			low = 0x90;
		else if (b == 0xF4)
			high = 0x8F;    /* more is above U+10FFFF */
	}
	else
		return -1;
	for (k = 1; k < length; k++) {
		if (i + k >= n || !get_number(from[i + k], 0xFF, &b) || b < low || b > high)
			return -k;
		value = (value << 6) | (b & 0x3F);
		low = 0x80;
		high = 0xBF;
	}
	*c = value;
	return length;
}

static object utf8_decode(s1_ptr s)
{
	intptr_t i, n = s->length, count = 0;
	object_ptr from = s->base + 1, to;
	uint32_t c;
	int length;
	s1_ptr result;

	if (all_below(s, 0x80))
		return same(s);
	for (i = 0; i < n; count++) {
		if (!get_number(from[i], 0xFF, &c))
			return MAKE_INT(i + 1);
		length = read_utf8(from, i, n, &c);
		i += length < 0 ? -length : length;
	}
	result = NewS1(count);
	to = result->base + 1;
	for (i = 0; i < n; ) {
		length = read_utf8(from, i, n, &c);
		i += length < 0 ? -length : length;
		*to++ = MAKE_INT(c);
	}
	return MAKE_SEQ(result);
}

/* the index of the first byte that is not part of a valid character, or 0 */
static object utf8_error(s1_ptr s)
{
	intptr_t i = 0, n = s->length;
	uint32_t c;
	int length;
	while (i < n) {
		length = read_utf8(s->base + 1, i, n, &c);
		if (length < 0)
			return MAKE_INT(i + 1);
		i += length;
	}
	return ATOM_0;
}

static object utf8_encode(s1_ptr s)
{
	intptr_t i, n = s->length, size = 0;
	object_ptr from = s->base + 1, to;
	uint32_t c;
	s1_ptr result;

	if (all_below(s, 0x80))
		return same(s);
	for (i = 0; i < n; i++) {
		if (!get_number(from[i], MAX_CODE_POINT, &c))
			return MAKE_INT(i + 1);
		size += c < 0x80 ? 1 : c < 0x800 ? 2 : c < 0x10000 ? 3 : 4;
	}
	result = NewS1(size);
	to = result->base + 1;
	for (i = 0; i < n; i++) {
		get_number(from[i], MAX_CODE_POINT, &c);
		if (IS_SURROGATE(c))
			c = REPLACEMENT;    /* it has 3 bytes too */
		if (c < 0x80)
			*to++ = c;
		else {
			if (c < 0x800)
				*to++ = 0xC0 | (c >> 6);
			else {
				if (c < 0x10000)
					*to++ = 0xE0 | (c >> 12);
				else {
					*to++ = 0xF0 | (c >> 18);
					*to++ = 0x80 | ((c >> 12) & 0x3F);
				}
				*to++ = 0x80 | ((c >> 6) & 0x3F);
			}
			*to++ = 0x80 | (c & 0x3F);
		}
	}
	return MAKE_SEQ(result);
}

static object utf16_decode(s1_ptr s)
{
	intptr_t i, n = s->length, bad;
	uint32_t *a, c;
	buffer out;

	if (all_below(s, 0xD800))
		return same(s);
	a = get_numbers(s, 0xFFFF, &bad);
	if (a == NULL)
		return MAKE_INT(bad);
	start(&out, n);
	for (i = 0; i < n; i++) {
		c = a[i];
		if (IS_SURROGATE(c)) {
			if (c < 0xDC00 && i + 1 < n && (a[i + 1] & ~0x3FF) == 0xDC00)
				c = 0x10000 + ((c & 0x3FF) << 10) + (a[++i] & 0x3FF);
			else
				c = REPLACEMENT;
		}
		add(&out, c);
	}
	EFree((char *)a);
	return finish(&out, s);
}

static object utf16_encode(s1_ptr s)
{
	intptr_t i, n = s->length, bad;
	uint32_t *a, c;
	buffer out;

	if (all_below(s, 0xD800))
		return same(s);
	a = get_numbers(s, MAX_CODE_POINT, &bad);
	if (a == NULL)
		return MAKE_INT(bad);
	start(&out, n);
	for (i = 0; i < n; i++) {
		c = a[i];
		if (c >= 0x10000) {
			add(&out, 0xD800 + ((c - 0x10000) >> 10));
			c = 0xDC00 + (c & 0x3FF);
		}
		else if (IS_SURROGATE(c))
			c = REPLACEMENT;
		add(&out, c);
	}
	EFree((char *)a);
	return finish(&out, s);
}

/********/
/* Case */
/********/

#define SIGMA 0x3A3
#define SMALL_SIGMA 0x3C3
#define SMALL_FINAL_SIGMA 0x3C2

/* whether a cased letter follows a[i], after any case-ignorable characters */
static int cased_follows(const uint32_t *a, intptr_t i, intptr_t n)
{
	while (++i < n) {
		uint32_t p = properties_of(a[i]);
		if (IS_CASED(p))
			return 1;
		if (!IS_IGNORABLE(p))
			return 0;
	}
	return 0;
}

/* which is UPPER_CASE, LOWER_CASE or FOLD_CASE */
static object change_case(s1_ptr s, int which)
{
	intptr_t i, n = s->length, bad;
	int after_cased = 0;    /* a cased letter came before, as in cased_follows() */
	uint32_t *a, c, p;
	int32_t change;
	const uint16_t *text, *end;
	buffer out;

	a = get_numbers(s, MAX_CODE_POINT, &bad);
	if (a == NULL)
		return MAKE_INT(bad);
	start(&out, n);
	for (i = 0; i < n; i++) {
		c = a[i];
		if (c < 0x80) {
			if (which == UPPER_CASE)
				add(&out, c >= 'a' && c <= 'z' ? c - 32 : c);
			else
				add(&out, c >= 'A' && c <= 'Z' ? c + 32 : c);
			continue;
		}
		if (which == LOWER_CASE && c == SIGMA) {
			/* the one letter whose small form depends on where it is */
			intptr_t k;
			after_cased = 0;
			for (k = i - 1; k >= 0; k--) {
				p = properties_of(a[k]);
				if (IS_CASED(p)) {
					after_cased = 1;
					break;
				}
				if (!IS_IGNORABLE(p))
					break;
			}
			add(&out, after_cased && !cased_follows(a, i, n) ? SMALL_FINAL_SIGMA : SMALL_SIGMA);
			continue;
		}
		change = mappings[3 * LOOK_UP(mapping, MAPPING_SHIFT, c) + (which - UPPER_CASE)];
		if (change < SPECIAL_CASE)
			add(&out, c + change);
		else {
			text = pool + (change - SPECIAL_CASE);
			end = text + 1 + *text;
			text++;
			while (text < end)
				add(&out, next_utf16(&text));
		}
	}
	EFree((char *)a);
	return finish(&out, s);
}

/*****************/
/* Normalization */
/*****************/

/* While text is normalized, each element is a code point with its combining
   class in the top 8 bits, and SECOND if it can be the second of a pair. */
#define SECOND 0x200000
#define CODE_POINT(x) ((x) & 0x1FFFFF)
#define CLASS(x) ((x) >> 24)

/* Hangul syllables are composed from two or three letters by a rule */
#define L_FIRST 0x1100
#define V_FIRST 0x1161
#define T_FIRST 0x11A7    /* one before the first: 0 is no final consonant */
#define S_FIRST 0xAC00
#define L_COUNT 19
#define V_COUNT 21
#define T_COUNT 28
#define S_COUNT (L_COUNT * V_COUNT * T_COUNT)

static void add_with_class(buffer *out, uint32_t c)
{
	uint32_t p = properties_of(c);
	add(out, c | (COMBINING_CLASS(p) << 24) | (CAN_BE_SECOND(p) ? SECOND : 0));
}

static void decompose(buffer *out, uint32_t c, int compatible)
{
	const uint16_t *text, *end;
	int canonical_length, compatible_length;
	unsigned at;

	if (c < 0x80) {
		add(out, c);
		return;
	}
	if (c >= S_FIRST && c < S_FIRST + S_COUNT) {
		uint32_t s = c - S_FIRST;
		add(out, L_FIRST + s / (V_COUNT * T_COUNT));
		add(out, (V_FIRST + s / T_COUNT % V_COUNT) | SECOND);
		if (s % T_COUNT)
			add(out, (T_FIRST + s % T_COUNT) | SECOND);
		return;
	}
	at = LOOK_UP(decomposition, DECOMPOSITION_SHIFT, c);
	if (at) {
		canonical_length = pool[at] & 0xFF;
		compatible_length = pool[at] >> 8;
		text = pool + at + 1;
		end = text + canonical_length;
		if (compatible && compatible_length) {
			text = end;
			end = text + compatible_length;
		}
		if (text < end) {
			while (text < end)
				add_with_class(out, next_utf16(&text));
			return;
		}
	}
	add_with_class(out, c);
}

/* Sorts n characters, none of class 0, by class, and leaves those of the same
   class in order. Real text has two or three; the counting sort is there so
   that a long run made to waste time cannot. */
static void sort_marks(uint32_t *a, size_t n)
{
	size_t i, k;
	if (n <= 32) {
		for (i = 1; i < n; i++) {
			uint32_t x = a[i];
			for (k = i; k > 0 && CLASS(a[k - 1]) > CLASS(x); k--)
				a[k] = a[k - 1];
			a[k] = x;
		}
	}
	else {
		size_t place[257] = {0};
		uint32_t *copy = (uint32_t *)EMalloc(n * sizeof(uint32_t));
		memcpy(copy, a, n * sizeof(uint32_t));
		for (i = 0; i < n; i++)
			place[CLASS(a[i]) + 1]++;
		for (i = 1; i < 257; i++)
			place[i] += place[i - 1];
		for (i = 0; i < n; i++)
			a[place[CLASS(copy[i])]++] = copy[i];
		EFree((char *)copy);
	}
}

/* what first and second compose to, or 0 */
static uint32_t compose_pair(uint32_t first, uint32_t second)
{
	int low = 0, high = PAIRS - 1;
	if (first >= L_FIRST && first < L_FIRST + L_COUNT) {
		if (second >= V_FIRST && second < V_FIRST + V_COUNT)
			return S_FIRST + ((first - L_FIRST) * V_COUNT + second - V_FIRST) * T_COUNT;
		return 0;
	}
	if (first >= S_FIRST && first < S_FIRST + S_COUNT) {
		if ((first - S_FIRST) % T_COUNT == 0 && second > T_FIRST && second < T_FIRST + T_COUNT)
			return first + second - T_FIRST;
		return 0;
	}
	while (low <= high) {
		int middle = (low + high) / 2;
		const uint32_t *pair = pairs + 3 * middle;
		if (pair[0] == first && pair[1] == second)
			return pair[2];
		if (pair[0] < first || (pair[0] == first && pair[1] < second))
			low = middle + 1;
		else
			high = middle - 1;
	}
	return 0;
}

static void compose(buffer *b)
{
	uint32_t *a = b->data;
	size_t i, used = 0, starter = 0;
	int have_starter = 0;
	uint32_t last_class = 0;    /* of what follows the starter; 0 if nothing does */

	for (i = 0; i < b->used; i++) {
		uint32_t x = a[i];
		if ((x & SECOND) && have_starter && (last_class == 0 || last_class < CLASS(x))) {
			uint32_t c = compose_pair(CODE_POINT(a[starter]), CODE_POINT(x));
			if (c) {
				a[starter] = c;
				continue;
			}
		}
		if (CLASS(x) == 0) {
			starter = used;
			have_starter = 1;
		}
		last_class = CLASS(x);
		a[used++] = x;
	}
	b->used = used;
}

static object normalize(s1_ptr s, int form)
{
	/* the first code point that the form changes, or that can combine */
	static const intptr_t first_changed[] = {0xC0, 0x300, 0xA0, 0xA0};
	intptr_t n = s->length;
	size_t i, k;
	uint32_t c;
	buffer b;

	if (all_below(s, first_changed[form]))
		return same(s);
	start(&b, n + n / 2);
	for (i = 1; i <= (size_t)n; i++) {
		if (!get_number(s->base[i], MAX_CODE_POINT, &c)) {
			EFree((char *)b.data);
			return MAKE_INT(i);
		}
		decompose(&b, c, form & COMPATIBLE);
	}
	for (i = 0; i < b.used; i = k + 1) {
		for (k = i; k < b.used && CLASS(b.data[k]) != 0; k++)
			;
		if (k - i > 1)
			sort_marks(b.data + i, k - i);
	}
	if (form & COMPOSED)
		compose(&b);
	for (i = 0; i < b.used; i++)
		b.data[i] = CODE_POINT(b.data[i]);
	return finish(&b, s);
}

/**************/
/* Characters */
/**************/

/* mkunicode.ex has the same classes in the same order */
enum {
	B_OTHER, B_CR, B_LF, B_CONTROL, B_EXTEND, B_ZWJ, B_REGIONAL, B_PREPEND, B_SPACING_MARK,
	B_L, B_V, B_T, B_LV, B_LVT, B_PICTOGRAPH
};
enum { NO_CONJUNCT, LINKER, CONSONANT, CONJUNCT_EXTEND };

/* what the rules need to know of the characters so far */
typedef struct {
	int previous;       /* the class of the last one */
	int regional;       /* an odd number of regional indicators came last */
	int pictograph;     /* a pictograph and any number of EXTENDs came last */
	int joiner;         /* a B_ZWJ came right after that */
	int linker;         /* a LINKER and any number of CONJUNCT_EXTENDs came last */
} break_state;

/* Whether a new character starts before one with the properties p: the rules
   GB3 to GB999 of UAX #29, for extended grapheme clusters. */
static int breaks_before(break_state *st, uint32_t p)
{
	int a = st->previous, b = BREAK_CLASS(p), conjunct = CONJUNCT_CLASS(p);
	int joined;

	if (a == B_CR && b == B_LF)
		joined = 1;
	else if ((a >= B_CR && a <= B_CONTROL) || (b >= B_CR && b <= B_CONTROL))
		joined = 0;
	else
		joined = b == B_EXTEND || b == B_ZWJ || b == B_SPACING_MARK || a == B_PREPEND
			|| (a == B_L && (b == B_L || b == B_V || b == B_LV || b == B_LVT))
			|| ((a == B_LV || a == B_V) && (b == B_V || b == B_T))
			|| ((a == B_LVT || a == B_T) && b == B_T)
			|| (st->linker && conjunct == CONSONANT)
			|| (st->joiner && b == B_PICTOGRAPH)
			|| (st->regional && b == B_REGIONAL);

	st->joiner = st->pictograph && b == B_ZWJ;
	st->pictograph = b == B_PICTOGRAPH || (st->pictograph && b == B_EXTEND);
	st->regional = b == B_REGIONAL && !st->regional;
	st->linker = conjunct == LINKER || (st->linker && conjunct == CONJUNCT_EXTEND);
	st->previous = b;
	return !joined;
}

static object characters(s1_ptr s)
{
	intptr_t i, n = s->length, bad, from = 0;
	uint32_t *a = get_numbers(s, MAX_CODE_POINT, &bad);
	size_t k;
	break_state st = {B_CONTROL, 0, 0, 0, 0};    /* there is a break at the start */
	buffer ends;
	s1_ptr result;

	if (a == NULL)
		return MAKE_INT(bad);
	/* the length of each character */
	start(&ends, n);
	for (i = 0; i < n; i++) {
		if (breaks_before(&st, properties_of(a[i])) && i > 0) {
			add(&ends, (uint32_t)(i - from));
			from = i;
		}
	}
	if (n > 0)
		add(&ends, (uint32_t)(n - from));

	result = NewS1((intptr_t)ends.used);
	/* NewS1 leaves the elements unset, and nothing below can stop halfway */
	for (k = 0, from = 0; k < ends.used; k++) {
		result->base[k + 1] = to_sequence(a + from, ends.data[k]);
		from += ends.data[k];
	}
	EFree((char *)ends.data);
	EFree((char *)a);
	return MAKE_SEQ(result);
}

/* machine_func(M_UNICODE, {operation, text, form}); std/unicode.e has checked
   the types */
object neu_unicode(object x)
{
	object_ptr arg = SEQ_PTR_U(x)->base + 1;
	s1_ptr s = SEQ_PTR_U(arg[1]);

	switch (arg[0]) {
		case UTF8_DECODE:
			return utf8_decode(s);
		case UTF8_ENCODE:
			return utf8_encode(s);
		case UTF8_ERROR:
			return utf8_error(s);
		case UTF16_DECODE:
			return utf16_decode(s);
		case UTF16_ENCODE:
			return utf16_encode(s);
		case UPPER_CASE:
		case LOWER_CASE:
		case FOLD_CASE:
			return change_case(s, (int)arg[0]);
		case NORMALIZE:
			return normalize(s, (int)arg[2]);
		case CHARACTERS:
			return characters(s);
		case VERSION:
			return NewString(UNICODE_VERSION_TEXT);
	}
	RTFatal("std/unicode.e asked for an operation that this runtime does not have");
	return ATOM_0;
}
