#ifndef BE_VALUE_H_
#define BE_VALUE_H_

/* Looking at the values that a program hands to a C library: be_json.c and
   be_sqlite.c. */

#include <stddef.h>
#include <stdint.h>

#include "execute.h"

/* If x is an atom with an integer's value, store it in *result. Arithmetic
   can leave a small whole number in a double. */
static inline int int_value(object x, intptr_t *result)
{
	eudouble d;
	if (IS_ATOM_INT(x)) {
		*result = x;
		return 1;
	}
	if (!IS_ATOM(x))
		return 0;
	d = DBL_PTR(x)->dbl;
	/* (false for a NaN) */
	if (!(d >= MININT_DBL && d < MAXINT_DBL_PLUS1) || (eudouble)(intptr_t)d != d)
		return 0;
	*result = (intptr_t)d;
	return 1;
}

/* The length of the UTF-8 character that starts at p with n bytes left, or 0
   if it is not valid (as RFC 3629 has it: no surrogates, no long forms). */
static inline size_t utf8_length(const unsigned char *p, size_t n)
{
	unsigned c = p[0], low = 0x80, high = 0xBF;
	size_t i, len;
	if (c < 0x80)
		return 1;
	if (c >= 0xC2 && c <= 0xDF)
		len = 2;
	else if (c >= 0xE0 && c <= 0xEF) {
		len = 3;
		if (c == 0xE0)
			low = 0xA0;
		if (c == 0xED)
			high = 0x9F;
	}
	else if (c >= 0xF0 && c <= 0xF4) {
		len = 4;
		if (c == 0xF0)
			low = 0x90;
		if (c == 0xF4)
			high = 0x8F;
	}
	else
		return 0;
	if (len > n || p[1] < low || p[1] > high)
		return 0;
	for (i = 2; i < len; i++) {
		if ((p[i] & 0xC0) != 0x80)
			return 0;
	}
	return len;
}

#endif
