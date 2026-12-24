/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                               COMPACT TEXT                                */
/*                                                                           */
/*****************************************************************************/
/*
 * A sequence of characters stored in 1, 2 or 4 bytes each, the same for all of
 * them. It is a kind of packed sequence (see execute.h): to code that does not
 * know about it, it looks empty, and SEQ_PTR_U() makes it ordinary.
 *
 * After the header come a word with NOVALUE, a word for the address of the
 * ordinary elements, and the characters. Those take less room than ordinary
 * elements, so when text is widened they go into memory of their own. Then
 * TEXT_WIDENED is set in cleanup until the sequence is freed.
 */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "alldefs.h"
#include "be_alloc.h"
#include "be_runtime.h"
#include "be_unicode.h"
#include "be_text.h"

int text_results = 0;
intptr_t texts_made, texts_widened;

static void show_counts(void)
{
	fprintf(stderr, "texts made %lld, widened %lld\n", (long long)texts_made, (long long)texts_widened);
}

/* NEU_TEXT=0 stores nothing compactly; 2 also shows counts at the end */
void text_init(void)
{
	static int asked = 0;
	const char *wish;

	if (asked)
		return;
	asked = 1;
	wish = getenv("NEU_TEXT");
	text_results = CAN_PACK && !(wish != NULL && wish[0] == '0');
	if (wish != NULL && wish[0] == '2')
		atexit(show_counts);
}

/* Every text has this many bytes after its last character and any room. So a few
   bytes, of a word perhaps, can be copied or compared as 16, without a branch for
   each length: processors guess those wrong when lengths vary. */
#define TEXT_PAD 16

/* n bytes from one text to another, which is being filled from left to right */
static inline void copy_bytes(unsigned char *to, const unsigned char *from, size_t n)
{
	if (n > TEXT_PAD)
		memcpy(to, from, n);
	else {
		uint64_t w[2];
		memcpy(w, from, TEXT_PAD);
		memcpy(to, w, TEXT_PAD);
	}
}

typedef uint8_t bytes8 __attribute__((vector_size(8), aligned(1), may_alias));
typedef uint16_t shorts8 __attribute__((vector_size(16), aligned(1), may_alias));

/* n characters, from one text to another that is being filled from left to right and
   has characters at least as wide */
static inline void copy_chars(unsigned char *to, int to_width, intptr_t at, const unsigned char *from,
	int width, intptr_t start, intptr_t n)
{
	intptr_t i;

	from += start * width;
	to += at * to_width;
	if (to_width == width)
		copy_bytes(to, from, n * width);
	else if (to_width == 2)
		/* 8 at a time: what goes past the end is less than TEXT_PAD */
		for (i = 0; i < n; i += 8)
			*(shorts8 *)(to + 2 * i) = __builtin_convertvector(*(const bytes8 *)(from + i), shorts8);
	else
		for (i = 0; i < n; i++)
			((uint32_t *)to)[i] = text_get(from, width, i);
}

/* n characters for the caller to fill in, with room for more after them */
s1_ptr new_text(intptr_t n, intptr_t room, int width)
{
	s1_ptr s = (s1_ptr)EMalloc(sizeof(struct s1) + 2 * sizeof(object) + (n + room) * width + TEXT_PAD);

	s->ref = 1;
	s->base = (object_ptr)(s + 1) - 1;
	s->base[1] = NOVALUE;
	TEXT_LIST(s) = NULL;
	s->length = 0;
	s->postfill = room;
	s->cleanup = TEXT_MARK(n, width);
	texts_made++;
	return s;
}

object text_from_bytes(const unsigned char *p, intptr_t n)
{
	s1_ptr s = new_text(n, 0, 1);
	memcpy(TEXT_DATA(s), p, n);
	return MAKE_SEQ(s);
}

object text_from_numbers(const uint32_t *a, intptr_t n)
{
	uint32_t all = 0;
	intptr_t i;
	int width;
	s1_ptr s;

	for (i = 0; i < n; i++)
		all |= a[i];
	width = width_for(all);
	s = new_text(n, 0, width);
	for (i = 0; i < n; i++)
		text_put(TEXT_DATA(s), width, i, a[i]);
	return MAKE_SEQ(s);
}

static void put_elements(object_ptr p, s1_ptr s)
{
	intptr_t i, n = PACKED_LEN(s);
	const unsigned char *d = TEXT_DATA(s);
	int width = TEXT_WIDTH(s);

	if (width == 1)
		for (i = 0; i < n; i++)
			p[i] = d[i];
	else
		for (i = 0; i < n; i++)
			p[i] = text_get(d, width, i);
	p[n] = NOVALUE;
}

/* Makes the text s an ordinary list where it lies, for something that is no character
   to be put in it. It has one reference. */
void text_to_list(s1_ptr s)
{
	intptr_t n = PACKED_LEN(s);
	object_ptr p = (object_ptr)EMalloc((n + 1) * sizeof(object));

	put_elements(p, s);
	drop_list(s);
	TEXT_BUFFER(s) = p;
	s->base = p - 1;
	s->length = n;
	s->postfill = 0;
	s->cleanup = (cleanup_ptr)TEXT_WIDENED;
	texts_widened++;
}

/* the characters of the text s as an ordinary sequence, to be read only: s itself stays
   as it is */
s1_ptr text_as_list(s1_ptr s)
{
	s1_ptr list = TEXT_LIST(s);

	if (list == NULL) {
		list = NewS1(PACKED_LEN(s));
		put_elements(list->base + 1, s);
		list->ref = 2;
		TEXT_LIST(s) = list;
		texts_widened++;
	}
	return list;
}

/* lets go of that sequence: s is about to change, or to be freed */
void drop_list(s1_ptr s)
{
	s1_ptr list = TEXT_LIST(s);

	if (list != NULL) {
		TEXT_LIST(s) = NULL;
		if ((list->ref -= 2) == 0)
			EFree((char *)list);
	}
}

/* a new ordinary sequence of what is in the sequence x */
s1_ptr list_copy(object x)
{
	s1_ptr c, s = SEQ_PTR(x);

	if (IS_TEXT_S1(s)) {
		c = NewS1(PACKED_LEN(s));
		put_elements(c->base + 1, s);
		return c;
	}
	RefDS(x);
	return SequenceCopy(SEQ_PTR_U(x));
}

/* whether x is a sequence in which every element is a character */
int all_characters(object x)
{
	s1_ptr s;
	intptr_t i;
	uintptr_t wrong = 0;

	if (!IS_SEQUENCE(x))
		return 0;
	if (is_text(x))
		return 1;
	s = SEQ_PTR_U(x);
	for (i = 1; i <= s->length; i++)
		wrong |= (uintptr_t)s->base[i] > MAX_CODE_POINT;
	return !wrong;
}

/* The list x as text, if every element is a character; else x. The result takes over
   the reference to x. */
object as_text(object x)
{
	s1_ptr s, t;
	intptr_t i, n;
	uint32_t all = 0;
	int width;

	if (!text_results || is_text(x) || !all_characters(x))
		return x;
	s = SEQ_PTR(x);
	n = s->length;
	for (i = 1; i <= n; i++)
		all |= (uint32_t)s->base[i];
	width = width_for(all);
	t = new_text(n, 0, width);
	for (i = 0; i < n; i++)
		text_put(TEXT_DATA(t), width, i, (uint32_t)s->base[i + 1]);
	DeRefDS(x);
	return MAKE_SEQ(t);
}


object text_part(s1_ptr s, intptr_t start, intptr_t n)
{
	int width = TEXT_WIDTH(s);
	s1_ptr r;

	r = new_text(n, 0, width);
	copy_bytes(TEXT_DATA(r), TEXT_DATA(s) + start * width, n * width);
	return MAKE_SEQ(r);
}

s1_ptr text_copy(s1_ptr s)
{
	return SEQ_PTR(text_part(s, 0, PACKED_LEN(s)));
}

/* Character i, from 0, or 0 if text is better widened: one that has been read
   more often than it has characters. */
/* A long text is widened once a small part of it has been read this way: that costs
   less than reading the rest would. A word is only when it is read again. */
int text_read(s1_ptr s, intptr_t i, object_ptr target)
{
	intptr_t n = PACKED_LEN(s), reads = PACKED_READS(s);

	if (reads > n || reads > (n >> 4) + 8)
		return 0;
	s->cleanup = (cleanup_ptr)((uintptr_t)s->cleanup + (uintptr_t)PACKED_ONE_READ);
	*target = (object)text_at(s, i);
	return 1;
}

int text_store(s1_ptr s, intptr_t i, object v)
{
	int width = TEXT_WIDTH(s);

	if ((uintptr_t)v > MAX_CODE_POINT || width_for((uint32_t)v) > width)
		return 0;
	drop_list(s);
	text_put(TEXT_DATA(s), width, i, (uint32_t)v);
	return 1;
}

/* Makes *target the text a with more characters to come after it, of at least this
   width, and returns it: a itself if *target is the only reference to it. */
static s1_ptr text_grow(object_ptr target, object a, intptr_t more, int width)
{
	s1_ptr s = SEQ_PTR(a), r;
	intptr_t n = PACKED_LEN(s), room = a == *target ? EXTRA_EXPAND(n + more) - n : more;
	int old = TEXT_WIDTH(s);

	if (width < old)
		width = old;
	if (a != *target || s->ref != 1 || width != old) {
		r = new_text(n, room, width);
		copy_chars(TEXT_DATA(r), width, 0, TEXT_DATA(s), old, 0, n);
		ASSIGN_SEQ(target, r);
		s = r;
	}
	else
		drop_list(s);
	if (s->postfill < more) {
		s = (s1_ptr)ERealloc((char *)s,
			sizeof(struct s1) + 2 * sizeof(object) + (n + room) * width + TEXT_PAD);
		s->base = (object_ptr)(s + 1) - 1;
		s->postfill = room;
		*target = MAKE_SEQ(s);
	}
	s->postfill -= more;
	s->cleanup = TEXT_MARK(n + more, width);
	return s;
}

int text_append(object_ptr target, object a, object v)
{
	intptr_t n = PACKED_LEN(SEQ_PTR(a));
	s1_ptr s;

	if ((uintptr_t)v > MAX_CODE_POINT || (uint64_t)n >= PACKED_LEN_MAX)
		return 0;
	s = text_grow(target, a, 1, width_for((uint32_t)v));
	text_put(TEXT_DATA(s), TEXT_WIDTH(s), n, (uint32_t)v);
	return 1;
}

int text_prepend(object_ptr target, object a, object v)
{
	s1_ptr s = SEQ_PTR(a), r;
	intptr_t n = PACKED_LEN(s);
	int width, old = TEXT_WIDTH(s);

	if ((uintptr_t)v > MAX_CODE_POINT || (uint64_t)n >= PACKED_LEN_MAX)
		return 0;
	width = width_for((uint32_t)v);
	if (width < old)
		width = old;
	r = new_text(n + 1, 0, width);
	text_put(TEXT_DATA(r), width, 0, (uint32_t)v);
	copy_chars(TEXT_DATA(r), width, 1, TEXT_DATA(s), old, 0, n);
	ASSIGN_SEQ(target, r);
	return 1;
}

/* Whether x can be part of text: text, a character, or an empty list. Adds its size
   to *n. */
static inline int fits(object x, intptr_t *n, int *width, int *texts)
{
	int w = 1;

	if (IS_ATOM_INT(x)) {
		if ((uintptr_t)x > MAX_CODE_POINT)
			return 0;
		w = width_for((uint32_t)x);
		++*n;
	}
	else if (is_text(x)) {
		w = TEXT_WIDTH(SEQ_PTR(x));
		*texts = 1;
		*n += PACKED_LEN(SEQ_PTR(x));
	}
	else if (!IS_SEQUENCE(x) || SEQ_LEN(x) != 0)
		return 0;
	if (w > *width)
		*width = w;
	return 1;
}

static intptr_t put_in(unsigned char *d, int width, intptr_t at, object x)
{
	intptr_t n;

	if (IS_ATOM_INT(x)) {
		text_put(d, width, at, (uint32_t)x);
		return at + 1;
	}
	if (!is_text(x))
		return at;    /* an empty list */
	n = PACKED_LEN(SEQ_PTR(x));
	copy_chars(d, width, at, TEXT_DATA(SEQ_PTR(x)), TEXT_WIDTH(SEQ_PTR(x)), 0, n);
	return at + n;
}

/* Concat() of two sequences, at least one of them text; 0 if the result is not */
int text_concat(object_ptr target, object a, object b)
{
	intptr_t na, n = 0;
	int width = 1, texts = 0;
	s1_ptr s;

	na = SEQ_LEN(a);
	if (na == 0 || SEQ_LEN(b) == 0) {
		/* nothing to add to the other one; of two that are empty, the text */
		object r = na == 0 && !(is_text(a) && SEQ_LEN(b) == 0) ? b : a;
		RefDS(r);
		DeRef(*target);
		*target = r;
		return 1;
	}
	if (!is_text(a) || !fits(b, &n, &width, &texts) || (uint64_t)(na + n) > PACKED_LEN_MAX)
		return 0;
	RefDS(b);   /* it may be *target, or a */
	s = text_grow(target, a, n, width);
	put_in(TEXT_DATA(s), TEXT_WIDTH(s), na, b);
	DeRefDS(b);
	return 1;
}

/* the items, and between them the delimiter, which has that many characters: all of
   them are texts or characters */
static inline __attribute__((always_inline)) void put_all(unsigned char *d, int width, const object *items,
	intptr_t n, object delimiter, intptr_t between)
{
	intptr_t i, at = 0;

	for (i = 0; i < n; i++) {
		object x = items[i];
		if (between > 0 && i > 0) {
			if (IS_ATOM_INT(delimiter))
				text_put(d, width, at, (uint32_t)delimiter);
			else
				copy_chars(d, width, at, TEXT_DATA(SEQ_PTR(delimiter)), TEXT_WIDTH(SEQ_PTR(delimiter)), 0, between);
			at += between;
		}
		if (IS_ATOM_INT(x))
			text_put(d, width, at++, (uint32_t)x);
		else {
			s1_ptr s = SEQ_PTR(x);
			intptr_t len = PACKED_LEN(s);
			copy_chars(d, width, at, TEXT_DATA(s), TEXT_WIDTH(s), 0, len);
			at += len;
		}
	}
}

/* All the items after each other, with the delimiter between them if joining. 0 if
   that is not text. */
int text_concat_n(object_ptr target, const object *items, intptr_t n, object delimiter, int joining)
{
	intptr_t i, size = 0, between = 0, at = 0;
	int width = 1, texts = 0;
	s1_ptr s;

	if (!text_results)
		return 0;
	if (!joining || is_text(delimiter) || (uintptr_t)delimiter <= MAX_CODE_POINT) {
		/* nearly always there are only texts and characters */
		uint32_t all = 0, kinds = 0;
		for (i = 0; i < n; i++) {
			object x = items[i];
			if (IS_ATOM_INT(x) && (uintptr_t)x <= MAX_CODE_POINT) {
				size++;
				all |= (uint32_t)x;
			}
			else if (is_text(x)) {
				size += PACKED_LEN(SEQ_PTR(x));
				kinds |= 1u << PACKED_KIND(SEQ_PTR(x));
			}
			else
				break;
		}
		if (i == n && kinds) {
			if (joining && IS_ATOM_INT(delimiter)) {
				between = 1;
				all |= (uint32_t)delimiter;
			}
			else if (joining) {
				between = PACKED_LEN(SEQ_PTR(delimiter));
				kinds |= 1u << PACKED_KIND(SEQ_PTR(delimiter));
			}
			size += between * (n - 1);
			if ((uint64_t)size > PACKED_LEN_MAX)
				return 0;
			width = width_for(all);
			if (kinds & 8)
				width = 4;
			else if ((kinds & 4) && width < 2)
				width = 2;
			s = new_text(size, 0, width);
			if (width == 1)
				put_all(TEXT_DATA(s), 1, items, n, delimiter, between);
			else if (width == 2)
				put_all(TEXT_DATA(s), 2, items, n, delimiter, between);
			else
				put_all(TEXT_DATA(s), 4, items, n, delimiter, between);
			ASSIGN_SEQ(target, s);
			return 1;
		}
		size = 0;
	}
	for (i = 0; i < n; i++)
		if (!fits(items[i], &size, &width, &texts))
			return 0;
	if (joining && !fits(delimiter, &between, &width, &texts))
		return 0;
	if (joining && n > 0)
		size += between * (n - 1);
	if ((!texts && !(joining && n == 0 && is_text(delimiter))) || (uint64_t)size > PACKED_LEN_MAX)
		return 0;
	s = new_text(size, 0, width);
	for (i = 0; i < n; i++) {
		if (joining && i > 0)
			at = put_in(TEXT_DATA(s), width, at, delimiter);
		at = put_in(TEXT_DATA(s), width, at, items[i]);
	}
	ASSIGN_SEQ(target, s);
	return 1;
}

/* Comparing */

typedef uint8_t block __attribute__((vector_size(32), aligned(1)));
typedef uint64_t word __attribute__((aligned(1), may_alias));

static inline int block_differs(const unsigned char *a, const unsigned char *b)
{
	block x = *(const block *)a ^ *(const block *)b;
	uint64_t w[4];
	memcpy(w, &x, sizeof w);
	return (w[0] | w[1] | w[2] | w[3]) != 0;
}

/* whether the n bytes of two texts are the same */
static inline int same_bytes(const unsigned char *a, const unsigned char *b, size_t n)
{
	size_t i;

	if (n <= TEXT_PAD) {
		uint64_t v[2], w[2], low = n >= 8 ? ~UINT64_C(0) : (UINT64_C(1) << (n * 8)) - 1;
		uint64_t high = n >= 16 ? ~UINT64_C(0) : n <= 8 ? 0 : (UINT64_C(1) << ((n - 8) * 8)) - 1;
		memcpy(v, a, TEXT_PAD);
		memcpy(w, b, TEXT_PAD);
		return (((v[0] ^ w[0]) & low) | ((v[1] ^ w[1]) & high)) == 0;
	}
	if (n >= 32) {
		for (i = 0; i + 32 <= n; i += 32)
			if (block_differs(a + i, b + i))
				return 0;
		return i == n || !block_differs(a + n - 32, b + n - 32);
	}
	for (i = 0; i + 8 < n; i += 8)
		if (*(const word *)(a + i) != *(const word *)(b + i))
			return 0;
	return *(const word *)(a + n - 8) == *(const word *)(b + n - 8);
}

int text_equal(s1_ptr a, s1_ptr b)
{
	intptr_t i, n = PACKED_LEN(a);
	int width = TEXT_WIDTH(a);

	if (n != PACKED_LEN(b))
		return 0;
	if (a == b)
		return 1;
	if (width == TEXT_WIDTH(b))
		return same_bytes(TEXT_DATA(a), TEXT_DATA(b), n * width);
	for (i = 0; i < n; i++)
		if (text_at(a, i) != text_at(b, i))
			return 0;
	return 1;
}

object text_compare(s1_ptr a, s1_ptr b)
{
	intptr_t i = 0, na = PACKED_LEN(a), nb = PACKED_LEN(b), n = na < nb ? na : nb;
	int width = TEXT_WIDTH(a);

	if (width == TEXT_WIDTH(b)) {
		const unsigned char *x = TEXT_DATA(a), *y = TEXT_DATA(b);
		int step = 8 / width;
		while (i + step <= n && *(const word *)(x + i * width) == *(const word *)(y + i * width))
			i += step;
	}
	for ( ; i < n; i++) {
		uint32_t x = text_at(a, i), y = text_at(b, i);
		if (x != y)
			return x < y ? -1 : 1;
	}
	return na < nb ? -1 : na > nb;
}

object text_compare_list(s1_ptr text, s1_ptr list)
{
	intptr_t i, na = PACKED_LEN(text), nb = list->length, n = na < nb ? na : nb;

	for (i = 0; i < n; i++) {
		object x = (object)text_at(text, i), y = list->base[i + 1], c;
		if (x == y)
			continue;
		if (IS_ATOM_INT(y))
			return x < y ? -1 : 1;
		c = compare(x, y);
		if (c != 0)
			return c;
	}
	return na < nb ? -1 : na > nb;
}

/* Searching: places count from 0, and -1 is not found */

intptr_t text_find(s1_ptr s, intptr_t from, object x)
{
	intptr_t i, n = PACKED_LEN(s);
	const unsigned char *d = TEXT_DATA(s), *p;
	int width = TEXT_WIDTH(s);

	if (!IS_ATOM_INT(x)) {
		uint32_t c;
		if (!IS_ATOM(x) || !neu_get_number(x, MAX_CODE_POINT, &c))
			return -1;
		x = (object)c;
	}
	if ((uintptr_t)x > MAX_CODE_POINT || width_for((uint32_t)x) > width || from >= n)
		return -1;
	if (width == 1) {
		p = memchr(d + from, (int)x, n - from);
		return p == NULL ? -1 : p - d;
	}
	for (i = from; i < n; i++)
		if (text_get(d, width, i) == (uint32_t)x)
			return i;
	return -1;
}

intptr_t text_match(s1_ptr what, s1_ptr in, intptr_t from)
{
	intptr_t m = PACKED_LEN(what), last = PACKED_LEN(in) - m, i, j;
	object first = (object)text_at(what, 0);
	int width = TEXT_WIDTH(in);

	while (from <= last) {
		i = text_find(in, from, first);
		if (i < 0 || i > last)
			return -1;
		if (width == TEXT_WIDTH(what)) {
			if (same_bytes(TEXT_DATA(in) + i * width, TEXT_DATA(what), m * width))
				return i;
		}
		else {
			for (j = 1; j < m && text_at(in, i + j) == text_at(what, j); j++)
				;
			if (j == m)
				return i;
		}
		from = i + 1;
	}
	return -1;
}

/* s without the characters from start to before stop */
object text_without(s1_ptr s, intptr_t start, intptr_t stop)
{
	intptr_t n = PACKED_LEN(s) - (stop - start);
	int width = TEXT_WIDTH(s);
	s1_ptr r;

	r = new_text(n, 0, width);
	copy_chars(TEXT_DATA(r), width, 0, TEXT_DATA(s), width, 0, start);
	copy_chars(TEXT_DATA(r), width, start, TEXT_DATA(s), width, stop, n - start);
	return MAKE_SEQ(r);
}

/* *target = the text a with its characters from start to before stop replaced by b; 0
   if that is not text */
int text_splice(object_ptr target, object a, intptr_t start, intptr_t stop, object b)
{
	s1_ptr s = SEQ_PTR(a), r;
	intptr_t n = PACKED_LEN(s), more = 0;
	int width = TEXT_WIDTH(s), old = width, texts = 0;

	if (!fits(b, &more, &width, &texts) || (uint64_t)(n + more) > PACKED_LEN_MAX)
		return 0;
	r = new_text(n - (stop - start) + more, 0, width);
	copy_chars(TEXT_DATA(r), width, 0, TEXT_DATA(s), old, 0, start);
	put_in(TEXT_DATA(r), width, start, b);
	copy_chars(TEXT_DATA(r), width, start + more, TEXT_DATA(s), old, stop, n - stop);
	ASSIGN_SEQ(target, r);
	return 1;
}

/* place[start + 1 .. start + n] = v, for text at place; 0 if that is not text, or if v
   is of another length */
int text_assign_slice(object_ptr place, intptr_t start, intptr_t n, object v)
{
	s1_ptr s = SEQ_PTR(*place), r;
	intptr_t i, more = 0;
	int width = TEXT_WIDTH(s), old = width, texts = 0;

	if (!fits(v, &more, &width, &texts) || (!IS_ATOM_INT(v) && more != n))
		return 0;
	if (s->ref != 1 || width != old || is_text(v)) {
		/* a new one: v may be the text itself */
		r = new_text(PACKED_LEN(s), 0, width);
		copy_chars(TEXT_DATA(r), width, 0, TEXT_DATA(s), old, 0, start);
		if (is_text(v))
			put_in(TEXT_DATA(r), width, start, v);
		copy_chars(TEXT_DATA(r), width, start + n, TEXT_DATA(s), old, start + n,
			PACKED_LEN(s) - start - n);
		ASSIGN_SEQ(place, r);
		s = r;
	}
	else
		drop_list(s);
	if (IS_ATOM_INT(v))
		for (i = 0; i < n; i++)
			text_put(TEXT_DATA(s), width, start + i, (uint32_t)v);
	return 1;
}

/* for translated programs */
object eu_letter(s1_ptr s, intptr_t i)
{
	return (object)text_at(s, i - 1);
}

/* for translated programs: see euphoria.h */
int eu_put_letter(object_ptr var, object subscript, object v)
{
	s1_ptr s = SEQ_PTR(*var);
	intptr_t i;

	if (!IS_TEXT_S1(s))
		return 0;
	i = IS_ATOM_INT(subscript) ? subscript : (intptr_t)DBL_PTR(subscript)->dbl;
	if (IS_ATOM_INT(v)) {
		if (s->ref == 1 && text_store(s, i - 1, v))
			return 1;
		if (text_assign_slice(var, i - 1, 1, v))
			return 1;
	}
	s = SequenceCopy(s);
	*var = MAKE_SEQ(s);
	return 0;
}

/* an empty sequence, which is a text if x is one */
object EmptyLike(object x)
{
	return is_text(x) ? text_part(SEQ_PTR(x), 0, 0) : MAKE_SEQ(NewS1(0));
}

/* whether x is a string */
int is_a_string(object x)
{
	return is_text(x);
}

/* For a variable of the type string: makes a list of characters in it a string. 0 if
   what is in it cannot be one. */
int make_string(object_ptr var)
{
	if (is_text(*var))
		return 1;
	if (!all_characters(*var))
		return 0;
	*var = as_text(*var);
	return 1;
}

/* a list of what is in the list x, with each list of characters as text */
object with_texts(object x)
{
	s1_ptr from, to;
	intptr_t i;

	if (!text_results || !IS_SEQUENCE(x) || is_text(x))
		return x;
	from = SEQ_PTR_U(x);
	to = NewS1(from->length);
	for (i = 1; i <= from->length; i++) {
		Ref(from->base[i]);
		to->base[i] = as_text(from->base[i]);
	}
	return MAKE_SEQ(to);
}
