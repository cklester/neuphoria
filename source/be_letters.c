/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                        LETTERS OF EVERY ALPHABET                          */
/*                                                                           */
/*****************************************************************************/
/*
 * What upper(), lower() and std/types.e need to know: which characters are
 * letters, and the capital and the small form of one, where that is one character
 * too. be_unicode.c has the full rules, which std/unicode.e uses, and its tables
 * are seven times as large; these are in every program. The tables,
 * be_letters_data.h, are made by source/unicode/mkunicode.ex.
 */

#include <stdint.h>

#include "alldefs.h"
#include "be_unicode.h"
#include "be_letters_data.h"

#define SIZE(table) ((int)(sizeof(table) / sizeof(table[0])))

/* The range in a table that has c, or NULL. A range is {2 * first, last}, or
   {2 * first + 1, last} if only every second character is in it, and may have a
   third number. Such ranges can overlap, but only with the next one. */
static const int32_t *find_range(const int32_t *table, int size, int width, uint32_t c)
{
	int low = 0, high = size / width - 1, tries;
	int32_t n = (int32_t)c;

	while (low <= high) {
		int middle = (low + high) / 2;
		if (table[middle * width] >> 1 <= n)
			low = middle + 1;
		else
			high = middle - 1;
	}
	for (tries = 0; high >= 0 && tries < 3; high--, tries++) {
		const int32_t *range = table + high * width;
		if (n <= range[1] && (!(range[0] & 1) || ((n - (range[0] >> 1)) & 1) == 0))
			return range;
	}
	return NULL;
}

uint32_t neu_simple_upper(uint32_t c)
{
	const int32_t *range;

	if (c < 0x80)
		return c >= 'a' && c <= 'z' ? c - 32 : c;
	range = find_range(to_upper, SIZE(to_upper), 3, c);
	return range == NULL ? c : c + range[2];
}

uint32_t neu_simple_lower(uint32_t c)
{
	const int32_t *range;

	if (c < 0x80)
		return c >= 'A' && c <= 'Z' ? c + 32 : c;
	range = find_range(to_lower, SIZE(to_lower), 3, c);
	return range == NULL ? c : c + range[2];
}

int neu_is_kind(uint32_t c, int kind)
{
	switch (kind) {
		case KIND_LETTER:
			return find_range(letters, SIZE(letters), 2, c) != NULL;
		case KIND_CAPITAL:
			return find_range(capitals, SIZE(capitals), 2, c) != NULL;
		case KIND_SMALL:
			return find_range(small_letters, SIZE(small_letters), 2, c) != NULL;
		case KIND_SHOWN:
			return find_range(shown, SIZE(shown), 2, c) != NULL;
	}
	return 0;
}
