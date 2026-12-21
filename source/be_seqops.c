/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                     WHOLE-SEQUENCE LIBRARY OPERATIONS                     */
/*                                                                           */
/*****************************************************************************/
/*
 * The runtime's half of include/std/seqops.e: sorting, changing case, joining
 * and reading a whole file, which take many times as long in Euphoria code.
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
	s = SEQ_PTR(x);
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

/* What a program expects of other characters depends on the system: see upper()
   and lower() in std/text.e. */
#ifdef _WIN32
#define CASE_LIMIT 128
#else
#define CASE_LIMIT ((uintptr_t)MAXINT + 1)
#endif

/* x with its letters from first to first + 25 changed by delta, or NOVALUE if it
   has something in it that this is not enough for. */
static object change_case(s1_ptr s, object first, object delta)
{
	intptr_t n = s->length, i;
	object_ptr p = s->base + 1, q;
	s1_ptr result = NewS1(n);

	q = result->base + 1;
	for (i = 0; i < n; i++) {
		object c = p[i];
		if ((uintptr_t)c < CASE_LIMIT) {
			q[i] = c + ((uintptr_t)(c - first) < 26 ? delta : 0);
			continue;
		}
		c = IS_SEQUENCE(c) ? change_case(SEQ_PTR(c), first, delta) : NOVALUE;
		if (c == NOVALUE) {
			/* drop what there is so far */
			result->length = i;
			q[i] = NOVALUE;
			DeRefDS(MAKE_SEQ(result));
			return NOVALUE;
		}
		q[i] = c;
	}
	return MAKE_SEQ(result);
}

/***********/
/* Joining */
/***********/

static inline intptr_t size_in(object x)
{
	return IS_SEQUENCE(x) ? SEQ_PTR(x)->length : 1;
}

static inline object_ptr add(object_ptr out, object x)
{
	object_ptr p = &x;
	intptr_t n = 1;

	if (IS_SEQUENCE(x)) {
		p = SEQ_PTR(x)->base + 1;
		n = SEQ_PTR(x)->length;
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

/***********/
/* Reading */
/***********/

/* Everything from where the file is to its end. */
static object read_rest(object file_no)
{
	IFILE f = which_file(file_no, EF_READ);
	size_t size = 1 << 16, used = 0, got;
	char *buffer = EMalloc(size);
	s1_ptr result;
	size_t i;

	while ((got = fread(buffer + used, 1, size - used, f)) > 0) {
		used += got;
		if (used == size) {
			size *= 2;
			buffer = ERealloc(buffer, size);
		}
	}
	result = NewS1((intptr_t)used);
	for (i = 0; i < used; i++)
		result->base[i + 1] = (unsigned char)buffer[i];
	EFree(buffer);
	return MAKE_SEQ(result);
}

/* std/seqops.e has checked the arguments. */
enum { SORT = 1, UPPER, LOWER, JOIN, READ_REST };

object neu_seqops(object x)
{
	object_ptr arg = SEQ_PTR(x)->base + 1;
	object result;

	switch (arg[0]) {
		case SORT:
			return sort_sequence(SEQ_PTR(arg[1]), arg[2] >= 0);
		case UPPER:
			result = change_case(SEQ_PTR(arg[1]), 'a', 'A' - 'a');
			return result == NOVALUE ? ATOM_0 : result;
		case LOWER:
			result = change_case(SEQ_PTR(arg[1]), 'A', 'a' - 'A');
			return result == NOVALUE ? ATOM_0 : result;
		case JOIN:
			return join(SEQ_PTR(arg[1]), arg[2]);
		case READ_REST:
			return read_rest(arg[1]);
		default:
			RTFatal("machine_func: there is no such sequence operation");
			return ATOM_0;
	}
}
