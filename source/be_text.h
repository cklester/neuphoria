/* Compact text: see be_text.c */
#ifndef BE_TEXT_H
#define BE_TEXT_H
#include "be_alloc.h"

/* Set while the interpreter runs a program: text is then stored compactly. */
extern int text_results;
extern intptr_t texts_made, texts_widened;

/* An array of characters that are 1, 2 or 4 bytes wide */
#define TEXT_DATA(s)   ((unsigned char *)((object_ptr)((s) + 1) + 2))
/* Where the ordinary elements are, once it has become a list */
#define TEXT_BUFFER(s) (*(object_ptr *)((object_ptr)((s) + 1) + 1))
/* The same place in a text: a list of the same characters, for code that knows only
   ordinary sequences, or NULL. The text has two references to it, so that nothing
   changes it where it lies. */
#define TEXT_LIST(s)   (*(s1_ptr *)((object_ptr)((s) + 1) + 1))

static inline uint32_t text_get(const unsigned char *d, int width, intptr_t i)
{
	return width == 1 ? d[i] : width == 2 ? ((const uint16_t *)d)[i] : ((const uint32_t *)d)[i];
}
static inline void text_put(unsigned char *d, int width, intptr_t i, uint32_t c)
{
	if (width == 1)
		d[i] = (unsigned char)c;
	else if (width == 2)
		((uint16_t *)d)[i] = (uint16_t)c;
	else
		((uint32_t *)d)[i] = c;
}
static inline uint32_t text_at(s1_ptr s, intptr_t i)
{
	return text_get(TEXT_DATA(s), TEXT_WIDTH(s), i);
}
static inline int width_for(uint32_t c)
{
	return c < 0x100 ? 1 : c < 0x10000 ? 2 : 4;
}
static inline int is_text(object x)
{
	return IS_SEQUENCE(x) && IS_TEXT_S1(SEQ_PTR(x));
}

void text_init(void);
s1_ptr new_text(intptr_t n, intptr_t room, int width);
object text_from_bytes(const unsigned char *p, intptr_t n);
object text_from_numbers(const uint32_t *a, intptr_t n);
void text_to_list(s1_ptr s);
s1_ptr text_as_list(s1_ptr s);
s1_ptr list_copy(object x);
void drop_list(s1_ptr s);
object as_text(object x);
object with_texts(object list);
int is_a_string(object x);
int make_string(object_ptr var);
int all_characters(object x);
int text_splice(object_ptr target, object a, intptr_t start, intptr_t stop, object b);
int text_assign_slice(object_ptr place, intptr_t start, intptr_t n, object v);
s1_ptr text_copy(s1_ptr s);
object text_without(s1_ptr s, intptr_t start, intptr_t stop);
int text_read(s1_ptr s, intptr_t i, object_ptr target);
int text_store(s1_ptr s, intptr_t i, object v);
int text_append(object_ptr target, object a, object v);
int text_prepend(object_ptr target, object a, object v);
int text_concat(object_ptr target, object a, object b);
int text_concat_n(object_ptr target, const object *items, intptr_t n, object delimiter, int joining);
object text_part(s1_ptr s, intptr_t start, intptr_t n);
int text_equal(s1_ptr a, s1_ptr b);
object text_compare(s1_ptr a, s1_ptr b);
object text_compare_list(s1_ptr text, s1_ptr list);
intptr_t text_find(s1_ptr s, intptr_t from, object x);
intptr_t text_match(s1_ptr what, s1_ptr in, intptr_t from);
#endif
