#ifndef H_BE_UNICODE
#define H_BE_UNICODE

#include <stddef.h>
#include <stdint.h>

#include "object.h"

/* be_utf8.c: UTF-8 and UTF-16, and what be_unicode.c shares with it */

#define MAX_CODE_POINT 0x10FFFF
#define REPLACEMENT 0xFFFD
#define IS_SURROGATE(c) (((c) & ~0x7FF) == 0xD800)

/* what becomes of bytes that are not valid UTF-8; std/unicode.e has the same */
#define REPLACE_BAD 0    /* one REPLACEMENT for each bad part */
#define KEEP_BAD    1    /* each byte is the character with that number */

int neu_read_utf8(const unsigned char *p, size_t n, uint32_t *c);
int neu_write_utf8(uint32_t c, unsigned char *p);
size_t neu_utf8_error(const unsigned char *p, size_t n);
size_t neu_ascii_length(const unsigned char *p, size_t n);
object neu_utf8_to_sequence(const unsigned char *p, size_t n, int bad);
unsigned char *neu_sequence_to_utf8(s1_ptr s, size_t *n, intptr_t *bad);

uint32_t neu_text_char(object x);
int neu_data_byte(object x);
int neu_char_width(uint32_t c);

/* be_letters.c. std/seqops.e has the same numbers. */
#define KIND_LETTER  1
#define KIND_CAPITAL 2
#define KIND_SMALL   3
#define KIND_SHOWN   4   /* something to see: not a control character */
uint32_t neu_simple_upper(uint32_t c);
uint32_t neu_simple_lower(uint32_t c);
int neu_is_kind(uint32_t c, int kind);

int neu_get_number(object x, uint32_t max, uint32_t *result);
uint32_t *neu_get_numbers(s1_ptr s, uint32_t max, intptr_t *bad);
object neu_same_sequence(s1_ptr s);
int neu_all_below(s1_ptr s, intptr_t limit);
object neu_numbers_to_sequence(const uint32_t *a, size_t n);

/* an array of numbers that grows */
typedef struct {
	uint32_t *data;
	size_t used, size;
} number_buffer;

void neu_buffer_start(number_buffer *b, size_t size);
void neu_buffer_add(number_buffer *b, uint32_t c);
object neu_buffer_finish(number_buffer *b, s1_ptr s);

object neu_utf(object x);

/* be_unicode.c: case, normal forms and characters. It says why the library for
   translated programs must not refer to it. */
object neu_unicode(object x);

#endif
