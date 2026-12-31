/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                     WHOLE-SEQUENCE LIBRARY OPERATIONS                     */
/*                                                                           */
/*****************************************************************************/
/*
 * The runtime's half of include/std/seqops.e: sorting, changing case, joining,
 * splitting, trimming, reading numbers and whole files, which take many times as long in Euphoria code.
 *
 * None of these runs any of the program's own code, so nothing can change a
 * sequence while one of them is going through it.
 */

#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "alldefs.h"
#include "be_alloc.h"
#include "be_rterror.h"
#include "be_runtime.h"
#include "be_seqops.h"
#include "be_unicode.h"
#include "be_text.h"
#include "be_map.h"
#include "be_routine.h"

/* be_json.c */
extern double neu_nearest_double(const char *text);

/***********/
/* Sorting */
/***********/

/* A merge sort. Each element has a number beside it, such that two elements are
   in the order of their numbers; only if those are the same is compare() needed.
   So integers are sorted without it, and most strings are, without going to look
   at the strings themselves. */
struct item {
	uint64_t rank;
	object value;
};

enum { SAME_IF_RANKS_ARE, ASK_COMPARE };

#define SHORT_RUN 12

static inline int in_order(const struct item *a, const struct item *b, int ties, int up)
{
	object c;

	if (a->rank != b->rank)
		return (a->rank < b->rank) == up;
	if (ties == SAME_IF_RANKS_ARE || a->value == b->value)
		return 1;
	if (IS_ATOM_INT(a->value) && IS_ATOM_INT(b->value))
		c = a->value < b->value ? -1 : 1;
	else
		c = compare(a->value, b->value);
	return up ? c <= 0 : c >= 0;
}

/* Rank a string by its first eight characters. Each counts as one more than it
   is, so that the end of a shorter string comes first. */
static int rank_string(object x, uint64_t *rank)
{
	s1_ptr s;
	uint64_t r = 0;
	intptr_t i;

	if (!IS_SEQUENCE(x))
		return 0;
	if (is_text(x)) {
		intptr_t n;
		s = SEQ_PTR(x);
		n = PACKED_LEN(s);
		for (i = 0; i < 8; i++) {
			r <<= 8;
			if (i < n) {
				uint32_t c = text_at(s, i);
				if (c >= 255)
					return 0;
				r |= c + 1;
			}
		}
		*rank = r;
		return 1;
	}
	s = SEQ_PTR_U(x);
	for (i = 1; i <= 8; i++) {
		r <<= 8;
		if (i <= s->length) {
			uintptr_t c = (uintptr_t)s->base[i];
			if (c >= 255)
				return 0;
			r |= c + 1;
		}
	}
	*rank = r;
	return 1;
}

static int rank_items(s1_ptr s, struct item *items)
{
	intptr_t n = s->length, i;
	object_ptr p = s->base + 1;

	for (i = 0; i < n && IS_ATOM_INT(p[i]); i++) {
		items[i].rank = (uint64_t)(int64_t)p[i] ^ (UINT64_C(1) << 63);
		items[i].value = p[i];
	}
	if (i == n)
		return SAME_IF_RANKS_ARE;

	for (i = 0; i < n && rank_string(p[i], &items[i].rank); i++)
		items[i].value = p[i];
	if (i < n) {
		for (i = 0; i < n; i++) {
			items[i].rank = 0;
			items[i].value = p[i];
		}
	}
	return ASK_COMPARE;
}

static object sort_sequence(s1_ptr s, int up)
{
	intptr_t n = s->length, width, i, j;
	struct item *items, *from, *to;
	s1_ptr result = NewS1(n);
	int ties;

	if (n == 0)
		return MAKE_SEQ(result);
	items = (struct item *)EMalloc(2 * (size_t)n * sizeof(struct item));
	from = items;
	to = items + n;
	ties = rank_items(s, from);

	for (i = 0; i < n; i++) {
		struct item it = from[i];
		intptr_t start = i - i % SHORT_RUN;
		for (j = i; j > start && !in_order(&from[j - 1], &it, ties, up); j--)
			from[j] = from[j - 1];
		from[j] = it;
	}

	for (width = SHORT_RUN; width < n; width *= 2) {
		struct item *swap;
		for (i = 0; i < n; i += 2 * width) {
			struct item *a = from + i, *out = to + i;
			intptr_t left = n - i < width ? n - i : width;
			intptr_t right = n - i - left < width ? n - i - left : width;
			struct item *b = a + left, *a_end = b, *b_end = b + right;

			if (right == 0 || in_order(b - 1, b, ties, up)) {
				memcpy(out, a, (size_t)(left + right) * sizeof(struct item));
				continue;
			}
			while (a < a_end && b < b_end)
				*out++ = in_order(a, b, ties, up) ? *a++ : *b++;
			memcpy(out, a, (size_t)(a_end - a) * sizeof(struct item));
			memcpy(out + (a_end - a), b, (size_t)(b_end - b) * sizeof(struct item));
		}
		swap = from;
		from = to;
		to = swap;
	}

	for (i = 0; i < n; i++) {
		result->base[i + 1] = from[i].value;
		Ref(from[i].value);
	}
	EFree((char *)items);
	return MAKE_SEQ(result);
}

/********/
/* Case */
/********/

static object text_case(s1_ptr s, uint32_t (*changed)(uint32_t))
{
	intptr_t n = PACKED_LEN(s), i;
	const unsigned char *d = TEXT_DATA(s);
	int width = TEXT_WIDTH(s);
	uint32_t *a;
	object result;

	if (width == 1) {
		unsigned char all = 0, first = changed == neu_simple_upper ? 'a' : 'A', *q;
		s1_ptr r;
		for (i = 0; i < n; i++)
			all |= d[i];
		if (all < 0x80) {
			r = new_text(n, 0, 1);
			q = TEXT_DATA(r);
			for (i = 0; i < n; i++)
				q[i] = d[i] ^ ((unsigned char)(d[i] - first) < 26 ? 32 : 0);
			return MAKE_SEQ(r);
		}
	}
	a = (uint32_t *)EMalloc((n + 1) * sizeof(uint32_t));
	for (i = 0; i < n; i++)
		a[i] = changed(text_get(d, width, i));
	result = text_from_numbers(a, n);
	EFree((char *)a);
	return result;
}

/* x, or anything within it, with each letter changed to its other form where that
   is one character too */
static object change_case(object x, uint32_t (*changed)(uint32_t))
{
	s1_ptr s, result;
	object_ptr p, q;
	intptr_t n, i;

	if (IS_ATOM_INT(x))
		return (uintptr_t)x <= MAX_CODE_POINT ? (object)changed((uint32_t)x) : x;
	if (IS_ATOM(x)) {
		/* 97.5 becomes 65.5, as it always has */
		eudouble d = DBL_PTR(x)->dbl;
		if (d >= 0 && d < MAX_CODE_POINT + 1) {
			uint32_t c = (uint32_t)d;
			/* only as far as both ends of the alphabet: 122.5 is above z */
			if (c != changed(c) && ((eudouble)c == d || (c != 'z' && c != 'Z')))
				return NewDouble(d + changed(c) - c);
		}
		Ref(x);
		return x;
	}
	if (!IS_SEQUENCE(x))
		RTFatal("a %s cannot be changed to upper or lower case", kind_of(x));

	if (is_text(x))
		return text_case(SEQ_PTR(x), changed);
	s = SEQ_PTR_U(x);
	n = s->length;
	p = s->base + 1;
	result = NewS1(n);
	q = result->base + 1;
	for (i = 0; i < n; i++) {
		object c = p[i];
		if ((uintptr_t)c < 0x80)
			q[i] = (object)changed((uint32_t)c);
		else
			q[i] = change_case(c, changed);
	}
	return MAKE_SEQ(result);
}

/* Whether x, or each element of x if it is a sequence, is a character above ASCII
   and of a kind, or in ASCII and in a table of 128 */
static int all_of_kind(object x, int kind, s1_ptr ascii)
{
	object_ptr elem = &x;
	intptr_t left = 1;

	if (is_text(x)) {
		s1_ptr s = SEQ_PTR(x);
		intptr_t i;
		if (PACKED_LEN(s) == 0)
			return 0;
		for (i = 0; i < PACKED_LEN(s); i++) {
			uint32_t c = text_at(s, i);
			if (c < 0x80 ? ascii->base[c + 1] == ATOM_0 : !neu_is_kind(c, kind))
				return 0;
		}
		return 1;
	}
	if (IS_SEQUENCE(x)) {
		elem = SEQ_PTR_U(x)->base + 1;
		left = SEQ_PTR_U(x)->length;
		if (left == 0)
			return 0;
	}
	for ( ; left > 0; elem++, left--) {
		uintptr_t c = (uintptr_t)*elem;
		if (c < 0x80 ? ascii->base[c + 1] == ATOM_0
				: c > MAX_CODE_POINT || !neu_is_kind((uint32_t)c, kind))
			return 0;
	}
	return 1;
}

/********/
/* Text */
/********/

/* the UTF-8 of a text; what is no character becomes U+FFFD */
static object to_bytes(object x)
{
	s1_ptr s = SEQ_PTR_U(x);
	unsigned char *buffer, *to;
	object result;
	intptr_t i;

	if (neu_all_below(s, 0x80))
		return neu_same_sequence(s);
	buffer = to = (unsigned char *)EMalloc(s->length * 4 + 1);
	for (i = 1; i <= s->length; i++)
		to += neu_write_utf8(neu_text_char(s->base[i]), to);
	result = NewSequence((char *)buffer, to - buffer);
	EFree((char *)buffer);
	return result;
}

/* the text in some bytes of UTF-8 */
static object to_text(object x)
{
	s1_ptr s;
	char *buffer;
	object result;
	intptr_t n = SEQ_LEN(x), i;

	if (is_text(x) && TEXT_WIDTH(SEQ_PTR(x)) == 1) {
		s = SEQ_PTR(x);
		if (neu_ascii_length(TEXT_DATA(s), n) == (size_t)n)
			return neu_same_sequence(s);
		return neu_utf8_to_sequence(TEXT_DATA(s), n, KEEP_BAD);
	}
	s = SEQ_PTR_U(x);

	if (neu_all_below(s, 0x80)) {
		s1_ptr t;
		if (!text_results)
			return neu_same_sequence(s);
		t = new_text(n, 0, 1);
		for (i = 0; i < n; i++)
			TEXT_DATA(t)[i] = (unsigned char)s->base[i + 1];
		return MAKE_SEQ(t);
	}
	buffer = EMalloc(n + 1);
	MakeCBytes(buffer, x, n + 1);
	result = neu_utf8_to_sequence((unsigned char *)buffer, n, KEEP_BAD);
	EFree(buffer);
	return result;
}

/***********/
/* Joining */
/***********/

static inline intptr_t size_in(object x)
{
	return IS_SEQUENCE(x) ? SEQ_PTR_U(x)->length : 1;
}

static inline object_ptr add(object_ptr out, object x)
{
	object_ptr p = &x;
	intptr_t n = 1;

	if (IS_SEQUENCE(x)) {
		p = SEQ_PTR_U(x)->base + 1;
		n = SEQ_PTR_U(x)->length;
	}
	for ( ; n > 0; n--, p++) {
		*out++ = *p;
		Ref(*p);
	}
	return out;
}

static object join(s1_ptr items, object delimiter)
{
	intptr_t n = items->length, size, i;
	object_ptr out;
	s1_ptr result;
	object text = ATOM_0;

	if (text_concat_n(&text, items->base + 1, n, delimiter, 1))
		return text;
	size = n > 0 ? (n - 1) * size_in(delimiter) : 0;
	for (i = 1; i <= n; i++)
		size += size_in(items->base[i]);
	result = NewS1(size);
	out = result->base + 1;
	for (i = 1; i <= n; i++) {
		if (i > 1)
			out = add(out, delimiter);
		out = add(out, items->base[i]);
	}
	return MAKE_SEQ(result);
}

/*************/
/* Splitting */
/*************/

/* the same to equal() and find() */
static inline int same(object a, object b)
{
	if (a == b)
		return 1;
	if (IS_ATOM_INT(a) && IS_ATOM_INT(b))
		return 0;
	return compare(a, b) == 0;
}

/* A set of objects to look for. Those that are integers from 0 to 255, which is
   nearly always all of them, are bits in small. */
struct set {
	uint64_t small[4];
	object_ptr items;
	intptr_t count;
	int others; /* it has something else in it, too */
};

static void make_set(struct set *set, object_ptr items, intptr_t count)
{
	intptr_t i;

	memset(set, 0, sizeof *set);
	set->items = items;
	set->count = count;
	for (i = 0; i < count; i++) {
		uintptr_t c = (uintptr_t)items[i];
		if (c < 256)
			set->small[c >> 6] |= UINT64_C(1) << (c & 63);
		else
			set->others = 1;
	}
}

static inline int in_set(const struct set *set, object x)
{
	intptr_t i;

	if ((uintptr_t)x < 256 && (set->small[x >> 6] >> (x & 63) & 1))
		return 1;
	if (IS_ATOM_INT(x) && !set->others)
		return 0;
	for (i = 0; i < set->count; i++)
		if (same(x, set->items[i]))
			return 1;
	return 0;
}

static object copy_of(object_ptr from, intptr_t n)
{
	s1_ptr s = NewS1(n);
	object_ptr to = s->base + 1;
	int counted = 0;
	intptr_t i;

	for (i = 0; i < n; i++) {
		to[i] = from[i];
		counted |= !IS_ATOM_INT(from[i]);
	}
	if (counted)
		for (i = 0; i < n; i++)
			Ref(from[i]);
	return MAKE_SEQ(s);
}

/* where the first element is that is the same as x, or end */
static object_ptr find_same(object_ptr p, object_ptr end, object x)
{
	if (IS_ATOM_INT(x)) {
		/* most elements are integers, and not this one: pass those eight at a time */
		while (end - p >= 8) {
			int stop = 0, i;
			for (i = 0; i < 8; i++)
				stop |= (p[i] == x) | !IS_ATOM_INT(p[i]);
			if (stop) {
				for (i = 0; i < 8; i++)
					if (same(p[i], x))
						return p + i;
			}
			p += 8;
		}
	}
	while (p < end && !same(*p, x))
		p++;
	return p;
}

/* The parts of a sequence, of which there can be any number. */
#define FEW_PARTS 64
struct parts {
	object *part;
	intptr_t count, room;
	int no_empty;
	object few[FEW_PARTS];
};

static inline void add_object(struct parts *all, object part)
{
	if (all->count == all->room) {
		size_t size = (size_t)all->room * sizeof(object);
		if (all->part == all->few) {
			all->part = (object *)EMalloc(2 * size);
			memcpy(all->part, all->few, size);
		}
		else
			all->part = (object *)ERealloc((char *)all->part, 2 * size);
		all->room *= 2;
	}
	all->part[all->count++] = part;
}

static inline void add_part(struct parts *all, object_ptr from, intptr_t n)
{
	if (n > 0 || !all->no_empty)
		add_object(all, copy_of(from, n));
}

static object finish_parts(struct parts *all)
{
	object result = MAKE_SEQ(NewS1(all->count));
	memcpy(SEQ_PTR(result)->base + 1, all->part, (size_t)all->count * sizeof(object));
	if (all->part != all->few)
		EFree((char *)all->part);
	return result;
}

/* split() of a text */
static object split_text(s1_ptr s, const struct set *set, object_ptr delimiter, intptr_t count,
	object limit, int no_empty)
{
	struct parts all;
	intptr_t p = 0, start = 0, end = PACKED_LEN(s), i;
	const unsigned char *d = TEXT_DATA(s);
	int width = TEXT_WIDTH(s);

	all.part = all.few;
	all.count = 0;
	all.room = FEW_PARTS;
	all.no_empty = no_empty;
	while (end - p >= count) {
		if (set != NULL) {
			if (width == 1 && !set->others)
				while (p < end && !(set->small[d[p] >> 6] >> (d[p] & 63) & 1))
					p++;
			else
				while (p < end && !in_set(set, (object)text_get(d, width, p)))
					p++;
			if (p == end)
				break;
		}
		else {
			p = text_find(s, p, delimiter[0]);
			if (p < 0 || end - p < count)
				break;
			for (i = 1; i < count && same((object)text_get(d, width, p + i), delimiter[i]); i++)
				;
			if (i < count) {
				p++;
				continue;
			}
		}
		if (p > start || !no_empty)
			add_object(&all, text_part(s, start, p - start));
		p += count;
		start = p;
		if (--limit == 0)
			break;
	}
	if (end > start || !no_empty)
		add_object(&all, text_part(s, start, end - start));
	return finish_parts(&all);
}

/* Split s at each delimiter, which is one element of the set if there is a set,
   else all of the count elements at delimiter. Only the first limit of them count,
   unless that is less than 1. */
static object split(s1_ptr s, const struct set *set, object_ptr delimiter, intptr_t count,
	object limit, int no_empty)
{
	struct parts all;
	object_ptr p = s->base + 1, end = p + s->length, start = p;
	object first = delimiter != NULL ? delimiter[0] : 0;

	all.part = all.few;
	all.count = 0;
	all.room = FEW_PARTS;
	all.no_empty = no_empty;

	while (end - p >= count) {
		intptr_t i = 1;

		if (set != NULL) {
			while (p < end && !in_set(set, *p))
				p++;
		}
		else {
			p = find_same(p, end, first);
			if (end - p < count)
				break;
			while (i < count && same(p[i], delimiter[i]))
				i++;
			if (i < count) {
				p++;
				continue;
			}
		}
		if (p == end)
			break;
		add_part(&all, start, p - start);
		p += count;
		start = p;
		if (--limit == 0)
			break;
	}
	add_part(&all, start, end - start);

	return finish_parts(&all);
}

static object split_any_kind(object x, const struct set *set, object_ptr delimiter, intptr_t count,
	object limit, int no_empty)
{
	if (is_text(x) && count > 0)
		return split_text(SEQ_PTR(x), set, delimiter, count, limit, no_empty);
	return split(SEQ_PTR_U(x), set, delimiter, count, limit, no_empty);
}

/************/
/* Trimming */
/************/

enum { AT_HEAD = 1, AT_TAIL = 2 };

/* s without what is in unwanted at its ends; or where what is left of it is */
static object trim(object s, object unwanted, object ends, int where)
{
	s1_ptr text = is_text(s) ? SEQ_PTR(s) : NULL;
	object_ptr p = text ? NULL : SEQ_PTR_U(s)->base;
	intptr_t length = SEQ_LEN(s), first = 1, last = length;
	struct set set;

#define AT(i) (text ? (object)text_at(text, (i) - 1) : p[i])

	if (IS_SEQUENCE(unwanted))
		make_set(&set, SEQ_PTR_U(unwanted)->base + 1, SEQ_PTR_U(unwanted)->length);
	else
		make_set(&set, &unwanted, 1);
	if (ends & AT_HEAD)
		while (first <= length && in_set(&set, AT(first)))
			first++;
	if (ends & AT_TAIL)
		while (last >= first && in_set(&set, AT(last)))
			last--;

	if (where) {
		s1_ptr result = NewS1(2);
		result->base[1] = first;
		result->base[2] = last;
		return MAKE_SEQ(result);
	}
	if (first == 1 && last == length) {
		RefDS(s);
		return s;
	}
	if (text)
		return text_part(text, first - 1, last - first + 1);
	return copy_of(p + first, last - first + 1);
}

/***********/
/* Numbers */
/***********/

/* So many digits always fit in a uint64_t. */
#define MAX_DIGITS 19

/* A number that is longer than this gets a buffer of its own. */
#define SHORT_NUMBER 64

/* The number in a text, if there is nothing but a sign, digits, a decimal mark and an
   exponent in it; else NOVALUE. It is the integer, or the double that is nearest to
   what the text says. The compiler reads the numbers in programs with this too. */
#define PLAIN_NUMBER_IN(NAME, ELEMENT) \
static object NAME(const ELEMENT *p, intptr_t n, object mark) \
{ \
	const ELEMENT *end = p + n; \
	char small[SHORT_NUMBER], *buffer = small, *out; \
	const ELEMENT *start; \
	uint64_t whole = 0; \
	intptr_t digits = 0, places = 0, zeros = 0; \
	int minus = 0; \
	double d; \
	if (p < end && (*p == '-' || *p == '+')) \
		minus = *p++ == '-'; \
	for ( ; p < end && *p == '0'; p++) \
		zeros++; \
	/* most numbers are short integers */ \
	start = p; \
	for ( ; p < end && (uintptr_t)((object)*p - '0') < 10; p++) { \
		if (++digits <= MAX_DIGITS) \
			whole = whole * 10 + (*p - '0'); \
	} \
	if (p == end && zeros + digits > 0 && digits <= MAX_DIGITS && whole <= (uint64_t)MAXINT) \
		return minus ? -(object)whole : (object)whole; \
	if (n > SHORT_NUMBER - 4) \
		buffer = EMalloc(n + 4); \
	out = buffer; \
	/* in the form of JSON, which has a digit before the point and after it */ \
	if (digits == 0) \
		*out++ = '0'; \
	while (start < p) \
		*out++ = (char)*start++; \
	if (p < end && (object)*p == mark) { \
		*out++ = '.'; \
		for (p++; p < end && (uintptr_t)((object)*p - '0') < 10; p++, places++) \
			*out++ = (char)*p; \
		if (places == 0) \
			*out++ = '0'; \
	} \
	digits += zeros + places; \
	if (p < end && digits > 0 && (*p == 'e' || *p == 'E')) { \
		*out++ = 'e'; \
		p++; \
		if (p < end && (*p == '-' || *p == '+')) \
			*out++ = (char)*p++; \
		if (p == end) \
			digits = 0;   /* no exponent after the e */ \
		for ( ; p < end && (uintptr_t)((object)*p - '0') < 10; p++) \
			*out++ = (char)*p; \
	} \
	*out = 0; \
	if (p < end || digits == 0) { \
		if (buffer != small) \
			EFree(buffer); \
		return NOVALUE; \
	} \
	d = neu_nearest_double(buffer); \
	if (buffer != small) \
		EFree(buffer); \
	if (d < MAXINT_DBL_PLUS1 && (double)(int64_t)d == d) \
		return (object)(minus ? -(int64_t)d : (int64_t)d); \
	return NewDouble((eudouble)(minus ? -d : d)); \
}

PLAIN_NUMBER_IN(plain_number, object)
PLAIN_NUMBER_IN(plain_number_in_text, unsigned char)

/***********/
/* Reading */
/***********/

/* Everything from where the file is to its end. */
static object read_rest(object file_no)
{
	struct file_info *file = file_for(file_no, EF_READ);
	IFILE f = file->fptr;
	size_t size = 1 << 16, used, got, start = 0;
	char *buffer = EMalloc(size);
	object result;

	used = file->waiting;
	memcpy(buffer, file->next, used);
	file->waiting = 0;

	while ((got = fread(buffer + used, 1, size - used, f)) > 0) {
		used += got;
		if (used == size) {
			size *= 2;
			buffer = ERealloc(buffer, size);
		}
	}
	if (file->text) {
		if (file->fresh && used >= 3 && memcmp(buffer, "\xEF\xBB\xBF", 3) == 0)
			start = 3;
		result = neu_utf8_to_sequence((unsigned char *)buffer + start, used - start, KEEP_BAD);
	}
	else
		result = NewSequence(buffer, used);
	file->fresh = 0;
	EFree(buffer);
	return result;
}

/* At most n bytes from where a binary file is, or 0 if the file must be read one
   character at a time: a text file, or the standard input, which can be the keyboard. */
static object read_some(object file_no, object n)
{
	struct file_info *file = file_for(file_no, EF_READ);
	size_t wanted, size, used = 0, got;
	char *buffer;
	object result;

	if (file->text || file->fptr == stdin || file->waiting > 0)
		return ATOM_0;
	wanted = n > 0 ? (size_t)n : 0;
	size = wanted < 1 << 16 ? wanted : 1 << 16;
	buffer = EMalloc(size + 1);
	while (used < wanted && (got = fread(buffer + used, 1, size - used, file->fptr)) > 0) {
		used += got;
		if (used == size && size < wanted) {
			/* not all at once: the file can be much shorter than n */
			size = wanted - size < size ? wanted : 2 * size;
			buffer = ERealloc(buffer, size + 1);
		}
	}
	file->fresh = 0;
	result = NewSequence(buffer, used);
	EFree(buffer);
	return result;
}

/*************/
/* Searching */
/*************/

/* For each element of items, the first place in set that has its equal, or 0. */
static object first_places(object items, object set)
{
	s1_ptr from = SEQ_PTR_U(items), in = SEQ_PTR_U(set), result = NewS1(from->length);
	map_ptr m = neu_map_new(in->length < 1 << 16 ? in->length : 1 << 16);
	object_ptr at;
	intptr_t i;

	for (i = 1; i <= in->length; i++) {
		if (neu_map_find(m, in->base[i]) == NULL)
			neu_map_put(&m, in->base[i], i);
	}
	for (i = 1; i <= from->length; i++) {
		at = neu_map_find(m, from->base[i]);
		result->base[i] = at ? *at : 0;
	}
	neu_map_free(m);
	return MAKE_SEQ(result);
}

/* std/seqops.e has checked the arguments. */
enum { SORT = 1, UPPER, LOWER, JOIN, READ_REST, SPLIT, SPLIT_ANY, TRIM, PLAIN_NUMBER,
	TO_BYTES, TO_TEXT, ALL_OF_KIND, IS_STRING, TO_STRING, QUOTED, READ_SOME, FIRST_PLACES };

object neu_seqops(object x)
{
	object_ptr arg = SEQ_PTR_U(x)->base + 1;
	object result;
	struct set set;

	switch (arg[0]) {
		case SORT:
			result = sort_sequence(SEQ_PTR_U(arg[1]), arg[2] >= 0);
			return is_text(arg[1]) ? as_text(result) : result;
		case UPPER:
			return change_case(arg[1], neu_simple_upper);
		case LOWER:
			return change_case(arg[1], neu_simple_lower);
		case TO_BYTES:
			return to_bytes(arg[1]);
		case TO_TEXT:
			return to_text(arg[1]);
		case ALL_OF_KIND:
			return all_of_kind(arg[1], (int)arg[2], SEQ_PTR_U(arg[3]));
		case IS_STRING:
			return is_text(arg[1]);
		case QUOTED:
			return quoted_text(arg[1]);
		case TO_STRING:
			/* x itself if it cannot be one */
			Ref(arg[1]);
			return as_text(arg[1]);
		case JOIN:
			return join(SEQ_PTR_U(arg[1]), arg[2]);
		case READ_REST:
			return read_rest(arg[1]);
		case READ_SOME:
			return read_some(arg[1], arg[2]);
		case SPLIT:
			if (IS_SEQUENCE(arg[2]))
				return split_any_kind(arg[1], NULL, SEQ_PTR_U(arg[2])->base + 1,
					SEQ_PTR_U(arg[2])->length, arg[3], arg[4] != 0);
			return split_any_kind(arg[1], NULL, &arg[2], 1, arg[3], arg[4] != 0);
		case SPLIT_ANY:
			if (IS_SEQUENCE(arg[2]))
				make_set(&set, SEQ_PTR_U(arg[2])->base + 1, SEQ_PTR_U(arg[2])->length);
			else
				make_set(&set, &arg[2], 1);
			return split_any_kind(arg[1], &set, NULL, 1, arg[3], arg[4] != 0);
		case TRIM:
			return trim(arg[1], arg[2], arg[3], arg[4] != 0);
		case PLAIN_NUMBER:
			if (is_text(arg[1]) && TEXT_WIDTH(SEQ_PTR(arg[1])) == 1)
				result = plain_number_in_text(TEXT_DATA(SEQ_PTR(arg[1])), PACKED_LEN(SEQ_PTR(arg[1])), arg[2]);
			else
				result = plain_number(SEQ_PTR_U(arg[1])->base + 1, SEQ_LEN(arg[1]), arg[2]);
			return result == NOVALUE ? MAKE_SEQ(NewS1(0)) : result;
		case FIRST_PLACES:
			return first_places(arg[1], arg[2]);
		default:
			RTFatal("machine_func: there is no such sequence operation");
			return ATOM_0;
	}
}
