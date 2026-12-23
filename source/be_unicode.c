/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                                 UNICODE                                   */
/*                                                                           */
/*****************************************************************************/
/*
 * The part of std/unicode.e that needs tables: case, normal forms and
 * characters. be_utf8.c has the rest. The tables, be_unicode_data.h, are made by
 * source/unicode/mkunicode.ex.
 *
 * Text is a sequence of code points. An operation that meets an element that is
 * not one gives the index of that element, an integer, instead of a sequence;
 * std/unicode.e then stops the program with a message. If nothing has to change,
 * the result is the argument itself, not a copy.
 *
 * The tables are large, so a translated program has them only if it needs them:
 * for machine_func(M_UNICODE, x) neuc writes a call to neu_unicode() (see
 * opMACHINE_FUNC in compile.e), and nothing else in the library for translated
 * programs may refer to this file. Otherwise the linker would add it to them all.
 */

#include <stdint.h>
#include <string.h>

#include "alldefs.h"
#include "be_runtime.h"
#include "be_machine.h"
#include "be_alloc.h"
#include "be_unicode.h"
#include "be_unicode_data.h"

/* std/unicode.e has the same numbers */
enum { UPPER_CASE = 1, LOWER_CASE, FOLD_CASE, NORMALIZE, CHARACTERS, VERSION };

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
	number_buffer out;

	a = neu_get_numbers(s, MAX_CODE_POINT, &bad);
	if (a == NULL)
		return MAKE_INT(bad);
	neu_buffer_start(&out, n);
	for (i = 0; i < n; i++) {
		c = a[i];
		if (c < 0x80) {
			if (which == UPPER_CASE)
				neu_buffer_add(&out, c >= 'a' && c <= 'z' ? c - 32 : c);
			else
				neu_buffer_add(&out, c >= 'A' && c <= 'Z' ? c + 32 : c);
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
			neu_buffer_add(&out, after_cased && !cased_follows(a, i, n) ? SMALL_FINAL_SIGMA : SMALL_SIGMA);
			continue;
		}
		change = mappings[3 * LOOK_UP(mapping, MAPPING_SHIFT, c) + (which - UPPER_CASE)];
		if (change < SPECIAL_CASE)
			neu_buffer_add(&out, c + change);
		else {
			text = pool + (change - SPECIAL_CASE);
			end = text + 1 + *text;
			text++;
			while (text < end)
				neu_buffer_add(&out, next_utf16(&text));
		}
	}
	EFree((char *)a);
	return neu_buffer_finish(&out, s);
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

static void add_with_class(number_buffer *out, uint32_t c)
{
	uint32_t p = properties_of(c);
	neu_buffer_add(out, c | (COMBINING_CLASS(p) << 24) | (CAN_BE_SECOND(p) ? SECOND : 0));
}

static void decompose(number_buffer *out, uint32_t c, int compatible)
{
	const uint16_t *text, *end;
	int canonical_length, compatible_length;
	unsigned at;

	if (c < 0x80) {
		neu_buffer_add(out, c);
		return;
	}
	if (c >= S_FIRST && c < S_FIRST + S_COUNT) {
		uint32_t s = c - S_FIRST;
		neu_buffer_add(out, L_FIRST + s / (V_COUNT * T_COUNT));
		neu_buffer_add(out, (V_FIRST + s / T_COUNT % V_COUNT) | SECOND);
		if (s % T_COUNT)
			neu_buffer_add(out, (T_FIRST + s % T_COUNT) | SECOND);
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

static void compose(number_buffer *b)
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
	number_buffer b;

	if (neu_all_below(s, first_changed[form]))
		return neu_same_sequence(s);
	neu_buffer_start(&b, n + n / 2);
	for (i = 1; i <= (size_t)n; i++) {
		if (!neu_get_number(s->base[i], MAX_CODE_POINT, &c)) {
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
	return neu_buffer_finish(&b, s);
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
	uint32_t *a = neu_get_numbers(s, MAX_CODE_POINT, &bad);
	size_t k;
	break_state st = {B_CONTROL, 0, 0, 0, 0};    /* there is a break at the start */
	number_buffer ends;
	s1_ptr result;

	if (a == NULL)
		return MAKE_INT(bad);
	/* the length of each character */
	neu_buffer_start(&ends, n);
	for (i = 0; i < n; i++) {
		if (breaks_before(&st, properties_of(a[i])) && i > 0) {
			neu_buffer_add(&ends, (uint32_t)(i - from));
			from = i;
		}
	}
	if (n > 0)
		neu_buffer_add(&ends, (uint32_t)(n - from));

	result = NewS1((intptr_t)ends.used);
	/* NewS1 leaves the elements unset, and nothing below can stop halfway */
	for (k = 0, from = 0; k < ends.used; k++) {
		result->base[k + 1] = neu_numbers_to_sequence(a + from, ends.data[k]);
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
