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
		RTFatal("a map cannot be changed to upper or lower case");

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
	s1_ptr s = SEQ_PTR_U(x);
	char *buffer;
	object result;
	intptr_t n = s->length;

	if (neu_all_below(s, 0x80))
		return neu_same_sequence(s);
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

static inline void add_part(struct parts *all, object_ptr from, intptr_t n)
{
	if (n == 0 && all->no_empty)
		return;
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
	all->part[all->count++] = copy_of(from, n);
}

/* Split s at each delimiter, which is one element of the set if there is a set,
   else all of the count elements at delimiter. Only the first limit of them count,
   unless that is less than 1. */
static object split(s1_ptr s, const struct set *set, object_ptr delimiter, intptr_t count,
	object limit, int no_empty)
{
	struct parts all;
	object_ptr p = s->base + 1, end = p + s->length, start = p;
	object first = delimiter != NULL ? delimiter[0] : 0, result;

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

	result = MAKE_SEQ(NewS1(all.count));
	memcpy(SEQ_PTR_U(result)->base + 1, all.part, (size_t)all.count * sizeof(object));
	if (all.part != all.few)
		EFree((char *)all.part);
	return result;
}

/************/
/* Trimming */
/************/

enum { AT_HEAD = 1, AT_TAIL = 2 };

/* s without what is in unwanted at its ends; or where what is left of it is */
static object trim(object s, object unwanted, object ends, int where)
{
	object_ptr p = SEQ_PTR_U(s)->base;
	intptr_t length = SEQ_PTR_U(s)->length, first = 1, last = length;
	struct set set;

	if (IS_SEQUENCE(unwanted))
		make_set(&set, SEQ_PTR_U(unwanted)->base + 1, SEQ_PTR_U(unwanted)->length);
	else
		make_set(&set, &unwanted, 1);
	if (ends & AT_HEAD)
		while (first <= length && in_set(&set, p[first]))
			first++;
	if (ends & AT_TAIL)
		while (last >= first && in_set(&set, p[last]))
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
	return copy_of(p + first, last - first + 1);
}

/***********/
/* Numbers */
/***********/

/* So many digits are an integer that can be worked with exactly. */
#if INTPTR_MAX == INT64_MAX
#define MAX_DIGITS 18
#else
#define MAX_DIGITS 15
#endif

/* The number in a text, if there is nothing but a sign, digits and a decimal mark
   in it; else NOVALUE. The arithmetic is that of to_number() in std/convert.e. */
static object plain_number(s1_ptr s, object mark)
{
	object_ptr p = s->base + 1, end = p + s->length;
	int64_t whole = 0, part = 0, size = 1;
	int digits = 0, minus = 0;
	eudouble d;

	if (p < end && (*p == '-' || *p == '+'))
		minus = *p++ == '-';
	for ( ; p < end && (uintptr_t)(*p - '0') < 10; p++) {
		if (++digits > MAX_DIGITS)
			return NOVALUE;
		whole = whole * 10 + (*p - '0');
	}
	if (p < end && *p == mark) {
		for (p++; p < end && (uintptr_t)(*p - '0') < 10; p++) {
			if (++digits > MAX_DIGITS)
				return NOVALUE;
			part = part * 10 + (*p - '0');
			size *= 10;
		}
	}
	if (p < end || digits == 0)
		return NOVALUE;

	if (part == 0 && whole <= MAXINT)
		return (object)(minus ? -whole : whole);
	d = (eudouble)whole;
	if (part != 0)
		d += (eudouble)part / (eudouble)size;
	return NewDouble(minus ? -d : d);
}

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

/* std/seqops.e has checked the arguments. */
enum { SORT = 1, UPPER, LOWER, JOIN, READ_REST, SPLIT, SPLIT_ANY, TRIM, PLAIN_NUMBER,
	TO_BYTES, TO_TEXT, ALL_OF_KIND };

object neu_seqops(object x)
{
	object_ptr arg = SEQ_PTR_U(x)->base + 1;
	object result;
	struct set set;

	switch (arg[0]) {
		case SORT:
			return sort_sequence(SEQ_PTR_U(arg[1]), arg[2] >= 0);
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
		case JOIN:
			return join(SEQ_PTR_U(arg[1]), arg[2]);
		case READ_REST:
			return read_rest(arg[1]);
		case SPLIT:
			if (IS_SEQUENCE(arg[2]))
				return split(SEQ_PTR_U(arg[1]), NULL, SEQ_PTR_U(arg[2])->base + 1,
					SEQ_PTR_U(arg[2])->length, arg[3], arg[4] != 0);
			return split(SEQ_PTR_U(arg[1]), NULL, &arg[2], 1, arg[3], arg[4] != 0);
		case SPLIT_ANY:
			if (IS_SEQUENCE(arg[2]))
				make_set(&set, SEQ_PTR_U(arg[2])->base + 1, SEQ_PTR_U(arg[2])->length);
			else
				make_set(&set, &arg[2], 1);
			return split(SEQ_PTR_U(arg[1]), &set, NULL, 1, arg[3], arg[4] != 0);
		case TRIM:
			return trim(arg[1], arg[2], arg[3], arg[4] != 0);
		case PLAIN_NUMBER:
			result = plain_number(SEQ_PTR_U(arg[1]), arg[2]);
			return result == NOVALUE ? MAKE_SEQ(NewS1(0)) : result;
		default:
			RTFatal("machine_func: there is no such sequence operation");
			return ATOM_0;
	}
}
