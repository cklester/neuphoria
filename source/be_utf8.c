/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                             UTF-8 AND UTF-16                              */
/*                                                                           */
/*****************************************************************************/
/*
 * Conversion between code points and UTF-8 or UTF-16, for std/unicode.e and for
 * any part of the runtime that reads or writes text (be_unicode.h lists what
 * this offers). It needs no tables: those are be_unicode.c's.
 */

#include <stdint.h>
#include <string.h>

#include "alldefs.h"
#include "be_runtime.h"
#include "be_machine.h"
#include "be_alloc.h"
#include "be_unicode.h"

/*************/
/* Sequences */
/*************/

/* If x is a whole number from 0 to max, store it in *result. */
int neu_get_number(object x, uint32_t max, uint32_t *result)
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
uint32_t *neu_get_numbers(s1_ptr s, uint32_t max, intptr_t *bad)
{
	intptr_t i;
	uint32_t *a = (uint32_t *)EMalloc((s->length + 1) * sizeof(uint32_t));
	for (i = 0; i < s->length; i++) {
		if (!neu_get_number(s->base[i + 1], max, &a[i])) {
			EFree((char *)a);
			*bad = i + 1;
			return NULL;
		}
	}
	return a;
}

object neu_same_sequence(s1_ptr s)
{
	s->ref++;
	return MAKE_SEQ(s);
}

/* Whether every element is an integer from 0 to max, so that an operation that
   leaves those alone can give back its argument. */
int neu_all_below(s1_ptr s, intptr_t limit)
{
	intptr_t i;
	for (i = 1; i <= s->length; i++) {
		if ((uintptr_t)s->base[i] >= (uintptr_t)limit)
			return 0;
	}
	return 1;
}

void neu_buffer_start(number_buffer *b, size_t size)
{
	b->size = size + 32;
	b->used = 0;
	b->data = (uint32_t *)EMalloc(b->size * sizeof(uint32_t));
}

void neu_buffer_add(number_buffer *b, uint32_t c)
{
	if (b->used == b->size) {
		b->size *= 2;
		b->data = (uint32_t *)ERealloc((char *)b->data, b->size * sizeof(uint32_t));
	}
	b->data[b->used++] = c;
}

object neu_numbers_to_sequence(const uint32_t *a, size_t n)
{
	size_t i;
	s1_ptr s = NewS1((intptr_t)n);
	object_ptr to = s->base + 1;
	for (i = 0; i < n; i++)
		to[i] = MAKE_INT(a[i]);
	return MAKE_SEQ(s);
}

/* the buffer as a sequence, or s itself if they are equal */
object neu_buffer_finish(number_buffer *b, s1_ptr s)
{
	size_t i;
	object result;
	if (b->used == (size_t)s->length) {
		for (i = 0; i < b->used && s->base[i + 1] == (object)b->data[i]; i++)
			;
		if (i == b->used) {
			EFree((char *)b->data);
			return neu_same_sequence(s);
		}
	}
	result = neu_numbers_to_sequence(b->data, b->used);
	EFree((char *)b->data);
	return result;
}

/*********/
/* UTF-8 */
/*********/

/* Reads the character at p, with n > 0 bytes left. Returns its length and stores
   it in *c. If what is there is not valid, stores REPLACEMENT and returns minus
   the length of the start of a character that is there, at least one byte: a
   "maximal subpart" in chapter 3 of the Unicode Standard, which recommends one
   U+FFFD for each, as web browsers do. */
int neu_read_utf8(const unsigned char *p, size_t n, uint32_t *c)
{
	uint32_t b = p[0], value;
	uint32_t low = 0x80, high = 0xBF;   /* the range of the second byte */
	int length, k;

	if (b < 0x80) {
		*c = b;
		return 1;
	}
	*c = REPLACEMENT;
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
		if ((size_t)k >= n || p[k] < low || p[k] > high)
			return -k;
		value = (value << 6) | (p[k] & 0x3F);
		low = 0x80;
		high = 0xBF;
	}
	*c = value;
	return length;
}

/* Writes c at p, which has room for 4 bytes, and returns its length. A surrogate
   becomes REPLACEMENT. */
int neu_write_utf8(uint32_t c, unsigned char *p)
{
	if (c < 0x80) {
		p[0] = (unsigned char)c;
		return 1;
	}
	if (c < 0x800) {
		p[0] = (unsigned char)(0xC0 | (c >> 6));
		p[1] = (unsigned char)(0x80 | (c & 0x3F));
		return 2;
	}
	if (c < 0x10000) {
		if (IS_SURROGATE(c))
			c = REPLACEMENT;
		p[0] = (unsigned char)(0xE0 | (c >> 12));
		p[1] = (unsigned char)(0x80 | ((c >> 6) & 0x3F));
		p[2] = (unsigned char)(0x80 | (c & 0x3F));
		return 3;
	}
	p[0] = (unsigned char)(0xF0 | (c >> 18));
	p[1] = (unsigned char)(0x80 | ((c >> 12) & 0x3F));
	p[2] = (unsigned char)(0x80 | ((c >> 6) & 0x3F));
	p[3] = (unsigned char)(0x80 | (c & 0x3F));
	return 4;
}

/* the first byte of the n at p that is not part of a valid character, or n */
size_t neu_utf8_error(const unsigned char *p, size_t n)
{
	size_t i = 0;
	uint32_t c;
	while (i < n) {
		int length = neu_read_utf8(p + i, n - i, &c);
		if (length < 0)
			break;
		i += length;
	}
	return i;
}

/* The n bytes at p as a sequence of code points. bad says what becomes of bytes
   that are not valid: REPLACE_BAD or KEEP_BAD. */
object neu_utf8_to_sequence(const unsigned char *p, size_t n, int bad)
{
	size_t i;
	intptr_t count = 0;
	uint32_t c;
	int length;
	s1_ptr result;
	object_ptr to;

	for (i = 0; i < n; ) {
		length = neu_read_utf8(p + i, n - i, &c);
		if (length < 0) {
			length = -length;
			if (bad == KEEP_BAD)
				count += length - 1;
		}
		i += length;
		count++;
	}
	result = NewS1(count);
	to = result->base + 1;
	for (i = 0; i < n; ) {
		length = neu_read_utf8(p + i, n - i, &c);
		if (length < 0) {
			length = -length;
			if (bad == KEEP_BAD) {
				while (length-- > 0)
					*to++ = MAKE_INT(p[i++]);
				continue;
			}
		}
		i += length;
		*to++ = MAKE_INT(c);
	}
	return MAKE_SEQ(result);
}

/* The code points of s as UTF-8, in memory for the caller to EFree(), with the
   length in *n. If an element is not a code point, returns NULL and stores its
   index in *bad. */
unsigned char *neu_sequence_to_utf8(s1_ptr s, size_t *n, intptr_t *bad)
{
	intptr_t i;
	size_t size = 0;
	uint32_t c;
	unsigned char *bytes, *to;

	for (i = 1; i <= s->length; i++) {
		if (!neu_get_number(s->base[i], MAX_CODE_POINT, &c)) {
			*bad = i;
			return NULL;
		}
		size += c < 0x80 ? 1 : c < 0x800 ? 2 : c < 0x10000 ? 3 : 4;
	}
	bytes = to = (unsigned char *)EMalloc(size + 1);
	for (i = 1; i <= s->length; i++) {
		neu_get_number(s->base[i], MAX_CODE_POINT, &c);
		to += neu_write_utf8(c, to);
	}
	*n = size;
	return bytes;
}

/* the elements of s as bytes, up to the first that is not one; *n is how many */
static unsigned char *get_bytes(s1_ptr s, intptr_t *n)
{
	intptr_t i;
	uint32_t b;
	unsigned char *bytes = (unsigned char *)EMalloc(s->length + 1);
	for (i = 0; i < s->length && neu_get_number(s->base[i + 1], 0xFF, &b); i++)
		bytes[i] = (unsigned char)b;
	*n = i;
	return bytes;
}

static object utf8_decode(s1_ptr s, int bad)
{
	intptr_t n;
	unsigned char *bytes;
	object result;

	if (neu_all_below(s, 0x80))
		return neu_same_sequence(s);
	bytes = get_bytes(s, &n);
	if (n < s->length)
		result = MAKE_INT(n + 1);
	else
		result = neu_utf8_to_sequence(bytes, n, bad);
	EFree((char *)bytes);
	return result;
}

static object utf8_encode(s1_ptr s)
{
	size_t i, n;
	intptr_t bad;
	unsigned char *bytes;
	s1_ptr result;

	if (neu_all_below(s, 0x80))
		return neu_same_sequence(s);
	bytes = neu_sequence_to_utf8(s, &n, &bad);
	if (bytes == NULL)
		return MAKE_INT(bad);
	result = NewS1((intptr_t)n);
	for (i = 0; i < n; i++)
		result->base[i + 1] = bytes[i];
	EFree((char *)bytes);
	return MAKE_SEQ(result);
}

/* the index of the first element that is not part of valid UTF-8, or 0 */
static object utf8_error(s1_ptr s)
{
	intptr_t n, at;
	unsigned char *bytes = get_bytes(s, &n);
	at = (intptr_t)neu_utf8_error(bytes, n);
	EFree((char *)bytes);
	return at == s->length ? ATOM_0 : MAKE_INT(at + 1);
}

/**********/
/* UTF-16 */
/**********/

static object utf16_decode(s1_ptr s)
{
	intptr_t i, n = s->length, bad;
	uint32_t *a, c;
	number_buffer out;

	if (neu_all_below(s, 0xD800))
		return neu_same_sequence(s);
	a = neu_get_numbers(s, 0xFFFF, &bad);
	if (a == NULL)
		return MAKE_INT(bad);
	neu_buffer_start(&out, n);
	for (i = 0; i < n; i++) {
		c = a[i];
		if (IS_SURROGATE(c)) {
			if (c < 0xDC00 && i + 1 < n && (a[i + 1] & ~0x3FF) == 0xDC00)
				c = 0x10000 + ((c & 0x3FF) << 10) + (a[++i] & 0x3FF);
			else
				c = REPLACEMENT;
		}
		neu_buffer_add(&out, c);
	}
	EFree((char *)a);
	return neu_buffer_finish(&out, s);
}

static object utf16_encode(s1_ptr s)
{
	intptr_t i, n = s->length, bad;
	uint32_t *a, c;
	number_buffer out;

	if (neu_all_below(s, 0xD800))
		return neu_same_sequence(s);
	a = neu_get_numbers(s, MAX_CODE_POINT, &bad);
	if (a == NULL)
		return MAKE_INT(bad);
	neu_buffer_start(&out, n);
	for (i = 0; i < n; i++) {
		c = a[i];
		if (c >= 0x10000) {
			neu_buffer_add(&out, 0xD800 + ((c - 0x10000) >> 10));
			c = 0xDC00 + (c & 0x3FF);
		}
		else if (IS_SURROGATE(c))
			c = REPLACEMENT;
		neu_buffer_add(&out, c);
	}
	EFree((char *)a);
	return neu_buffer_finish(&out, s);
}

/* std/unicode.e has the same numbers */
enum { UTF8_DECODE = 1, UTF8_ENCODE, UTF8_ERROR, UTF16_DECODE, UTF16_ENCODE };

/* machine_func(M_UTF, {operation, sequence, what to do with bad bytes}). An
   operation that meets an element that it cannot take gives the index of that
   element instead of a sequence; std/unicode.e then stops the program with a
   message. */
object neu_utf(object x)
{
	object_ptr arg = SEQ_PTR_U(x)->base + 1;
	s1_ptr s = SEQ_PTR_U(arg[1]);

	switch (arg[0]) {
		case UTF8_DECODE:
			return utf8_decode(s, (int)arg[2]);
		case UTF8_ENCODE:
			return utf8_encode(s);
		case UTF8_ERROR:
			return utf8_error(s);
		case UTF16_DECODE:
			return utf16_decode(s);
		case UTF16_ENCODE:
			return utf16_encode(s);
	}
	RTFatal("std/unicode.e asked for a conversion that this runtime does not have");
	return ATOM_0;
}
