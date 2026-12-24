
#include <stdint.h>
#if defined(_WIN32) && INTPTR_MAX == INT64_MAX
// MSVCRT doesn't handle long double output correctly
#define __USE_MINGW_ANSI_STDIO 1
#endif
#include <stdio.h>
#include <stdlib.h>

#ifdef _WIN32
#  include <windows.h>
#endif
#if defined(_WIN32)
#  include "pcre/config.h" /* cannot make it link w/o it */
#endif
#ifdef EMINGW
#  include "pcre/pcre_internal.h"
#endif

#include <ctype.h>
#include <string.h>
#include <limits.h>
#include "alldefs.h"
#include "be_alloc.h"
#include "be_runtime.h"
#include "global.h"
#include "be_pcre.h"
#include "be_machine.h"
#include "be_rterror.h"
#include "be_unicode.h"

void pcre_deref(object re) {
	pcre_cleanup_ptr rcp;
	object errmsg;
	if (IS_ATOM_DBL(re)) {
		rcp = (pcre_cleanup_ptr)(DBL_PTR(re)->cleanup);
		if (rcp != 0) {
			if ( (errmsg = rcp->errmsg) ) {
				DeRefDS(errmsg);
				rcp->errmsg = 0;
			}
		}
	} else if (IS_SEQUENCE(re)) {
		rcp = (pcre_cleanup_ptr)(SEQ_PTR_U(re)->cleanup);
		if (rcp->re) {
			(*pcre_free)(rcp->re);
			rcp->re = 0;
		}
	} else {
		RTFatal("Object is being de-referenced as a regex variable but is not.");
	}
}


object compile(object pattern, object eflags) {
	pcre *re;
	const char *error;
	int erroffset;
	char* str;
	object ret;
	int pflags;
	
	if (IS_ATOM_INT(eflags)) {
		pflags = eflags;
	} else if (IS_ATOM(eflags)) {
		pflags = (int)(DBL_PTR(eflags)->dbl);
	} else {
		RTFatal("compile_pcre expected an atom as the second parameter, not a sequence");
	}
	
	str = NewCString(pattern);
	/* The text is UTF-8 here, and \w, \b and so on know every alphabet. */
	re = pcre_compile( str, pflags | PCRE_UTF8 | PCRE_UCP | PCRE_NO_UTF8_CHECK, &error, &erroffset, NULL );
	EFree( str );
	if( re == NULL ){
		// error, so pass the error string to caller
		return NewString( (char *)error );
	}
	
	
	if ((uintptr_t) re > (uintptr_t)MAXINT)
		ret = NewDouble((double)(uintptr_t)re);
	else
		ret = (uintptr_t)re;
	
	return ret;
}


/* Acceptable values for flags in compile_pcre() is a
   bitmask or of the following flags:
   DEFAULT				,
   AUTO_CALLOUT       ,
   ANCHORED           ,
   NEWLINE_CR         ,
   NEWLINE_LF         ,
   NEWLINE_CRLF       ,
   NEWLINE_ANY        ,
   NEWLINE_ANYCRLF    ,
   BSR_ANYCRLF        ,
   BSR_UNICODE		   ,
   CASELESS           ,
   MULTILINE          ,
   DOTALL             ,
   EXTENDED           ,
   UNGREEDY           ,
   EXTRA              ,
   UTF8
 */
object compile_pcre(object x, object flags) {
	
	pcre_cleanup_ptr rcp;
	object compiled_regex;
	s1_ptr regex;
	
	compiled_regex = compile(x, flags);
	
	// Check to see if a sequence was returned. If so, the compile failed and the return
	// value is actually an error message.
	if (IS_SEQUENCE(compiled_regex)) {
		x = NewDouble((double) 0);
		rcp = (pcre_cleanup_ptr)EMalloc(sizeof(struct pcre_cleanup));
		rcp->cleanup.func.builtin = &pcre_deref;
		rcp->cleanup.type = CLEAN_PCRE;
		rcp->cleanup.next = 0;
		rcp->errmsg = compiled_regex;
		rcp->re = 0;
		DBL_PTR(x)->cleanup = (cleanup_ptr) rcp;
	} else {
		RefDS( x );  // Sequence Copy will de-ref, which we don't want here
		regex = SequenceCopy( SEQ_PTR_U( x ) );
		
		rcp = (pcre_cleanup_ptr)EMalloc(sizeof(struct pcre_cleanup));
		rcp->cleanup.next = 0;
		
		rcp->cleanup.func.builtin = &pcre_deref;
		rcp->cleanup.type = CLEAN_PCRE;
		rcp->errmsg = 0;
		
		
		regex->cleanup = (cleanup_ptr) rcp;
		if( IS_ATOM_INT( compiled_regex ) ){
			rcp->re = (struct real_pcre *) compiled_regex;
		}
		else {
			rcp->re = (struct real_pcre *) (uintptr_t) DBL_PTR( compiled_regex )->dbl;
		}
		x = MAKE_SEQ( regex );
	}
	
	return x;
}

object pcre_error_message(object x)
{
	pcre_cleanup_ptr rcp;
	object x1 = SEQ_PTR_U(x)->base[1];
	
	if (!IS_ATOM_DBL(x1)) {
		return 0;
	}
	
	rcp = (pcre_cleanup_ptr)(DBL_PTR(x1)->cleanup);
	if (rcp->errmsg == 0) {
		return 0;
	}
	
	RefDS(rcp->errmsg);
	
	return rcp->errmsg;
}

pcre *get_re(object x) {
	// Makes sure that the regex has been compiled, and then returns
	// the compiled regex
	pcre_cleanup_ptr rcp = (pcre_cleanup_ptr)(SEQ_PTR_U(x)->cleanup);
	if (rcp == 0 || IS_WIDENED(SEQ_PTR(x))) {
		return 0;
	}
	
	return rcp->re;
}

object get_ovector_size(object x ){
	object pcre_ptr;
	pcre* re;
	int where, rc;
	
	pcre_ptr = SEQ_PTR_U(x)->base[1];
	re = get_re(pcre_ptr);
	
	rc = pcre_fullinfo(re, NULL, PCRE_INFO_CAPTURECOUNT, &where);
	if (rc == 0) return where;
	return rc;
}

/**************************/
/* Characters for PCRE */
/**************************/

/* PCRE works on UTF-8 and counts bytes; a program works on characters. These are
   the bytes of a text, and a place in it that is known in both. */
typedef struct {
	unsigned char *bytes;
	int size;
	int ascii;          /* then both are the same */
	int byte, character;
} subject;

static void make_subject(subject *t, object x)
{
	size_t size;

	t->bytes = (unsigned char *)NewCText(x, &size);
	if (size > INT_MAX)
		RTFatal("the text is too long for a regular expression");
	t->size = (int)size;
	t->ascii = (intptr_t)size == SEQ_PTR_U(x)->length;
	t->byte = t->character = 0;
}

#define INSIDE(b) (((b) & 0xC0) == 0x80)

/* the byte at which a character starts; one that is not there is after the end */
static int byte_of(subject *t, int character)
{
	if (t->ascii || character < 0)
		return character;
	while (t->character < character) {
		if (t->byte >= t->size)
			return t->size + 1;
		do
			t->byte++;
		while (INSIDE(t->bytes[t->byte]));
		t->character++;
	}
	while (t->character > character) {
		do
			t->byte--;
		while (INSIDE(t->bytes[t->byte]));
		t->character--;
	}
	return t->byte;
}

/* how many characters there are before a byte */
static int character_of(subject *t, int byte)
{
	if (t->ascii || byte < 0)
		return byte;
	while (t->byte < byte) {
		do
			t->byte++;
		while (INSIDE(t->bytes[t->byte]));
		t->character++;
	}
	while (t->byte > byte) {
		do
			t->byte--;
		while (INSIDE(t->bytes[t->byte]));
		t->character--;
	}
	return t->character;
}

/* {{first, last}, ...} of a match and its groups. *most is the largest number. */
static object match_places(subject *t, int *ovector, int count, int *most)
{
	s1_ptr s = NewS1(count), sub;
	int i, first, last;

	*most = 0;
	for (i = 0; i < count; i++) {
		first = character_of(t, ovector[2 * i]) + 1;
		last = ovector[2 * i + 1] > 0 ? character_of(t, ovector[2 * i + 1]) : 0;
		if (first > *most)
			*most = first;
		if (last > *most)
			*most = last;
		sub = NewS1(2);
		sub->base[1] = first;
		sub->base[2] = last;
		s->base[i + 1] = MAKE_SEQ(sub);
	}
	return MAKE_SEQ(s);
}

object exec_pcre(object x)
/* x is {regex, text, its length, options, first character, groups}, as in Euphoria
   4.1, which runs std/regex.e when the compiler is first built; and 1 to find all
   matches. Returns the places of a match, or of all in a sequence; or an error of
   PCRE. */
{
	object_ptr arg = SEQ_PTR_U(x)->base + 1;
	pcre *re = get_re(arg[0]);
	subject t;
	int options = get_int(arg[3]) | PCRE_NO_UTF8_CHECK;
	int from = get_int(arg[4]) - 1;
	int groups = get_int(arg[5]) + 1;
	int all = SEQ_PTR_U(x)->length > 6;
	int rc, most, *ovector;
	object result = 0;
	s1_ptr empty;

	make_subject(&t, arg[1]);
	ovector = (int *)EMalloc(sizeof(int) * groups * 3);
	if (all) {
		empty = NewS1(0);
		result = MAKE_SEQ(empty);
	}
	do {
		rc = pcre_exec(re, NULL, (char *)t.bytes, t.size, byte_of(&t, from), options,
			ovector, groups * 3);
		if (rc < 0) {
			if (!all)
				result = rc;
			break;
		}
		if (rc == 0)
			rc = groups;    /* there are more than were asked for */
		if (all) {
			Append(&result, result, match_places(&t, ovector, rc, &most));
			/* \K in a look-behind can give a match that ends where the search began */
			from = most > from ? most : from + 1;
		}
		else
			result = match_places(&t, ovector, rc, &most);
	} while (all && from < SEQ_PTR_U(arg[1])->length);

	EFree((char *)ovector);
	EFree((char *)t.bytes);
	return result;
}

/* Replacing */

#define FLAG_UP_CASE     1
#define FLAG_DOWN_CASE   2
#define FLAG_UP_NEXT     4
#define FLAG_DOWN_NEXT   8

static void add_character(number_buffer *out, uint32_t c, int *flag)
{
	if (*flag != 0) {
		if (*flag & FLAG_UP_CASE)
			c = neu_simple_upper(c);
		else if (*flag & FLAG_DOWN_CASE)
			c = neu_simple_lower(c);
		if (*flag & FLAG_UP_NEXT) {
			c = neu_simple_upper(c);
			*flag &= ~FLAG_UP_NEXT;
		}
		else if (*flag & FLAG_DOWN_NEXT) {
			c = neu_simple_lower(c);
			*flag &= ~FLAG_DOWN_NEXT;
		}
	}
	neu_buffer_add(out, c);
}

static void add_bytes(number_buffer *out, const unsigned char *p, int n, int *flag)
{
	uint32_t c;

	while (n > 0) {
		int length = 1;
		c = *p;
		if (c >= 0x80)
			length = neu_read_utf8(p, n, &c);
		p += length;
		n -= length;
		add_character(out, c, flag);
	}
}

/* The number of so many digits at p, or -1 if there are not that many */
static int digits(const uint32_t *p, const uint32_t *end, int count, int base)
{
	int value = 0;

	if (end - p < count)
		return -1;
	for ( ; count > 0; count--, p++) {
		int digit = *p >= '0' && *p <= '9' ? (int)*p - '0'
			: *p >= 'a' && *p <= 'f' ? (int)*p - 'a' + 10
			: *p >= 'A' && *p <= 'F' ? (int)*p - 'A' + 10 : 99;
		if (digit >= base)
			return -1;
		value = value * base + digit;
	}
	return value;
}

/* Add the replacement for one match. std/regex.e says what it can have in it. */
static void add_replacement(number_buffer *out, const uint32_t *rep, const uint32_t *end,
	const unsigned char *text, const int *ovector, int count)
{
	int flag = 0;

	while (rep < end) {
		uint32_t c = *rep++;
		int number, used = 0;

		if (c != '\\' || rep == end) {
			add_character(out, c, &flag);
			continue;
		}
		c = *rep++;
		if (c >= '0' && c <= '9') {
			int k = (int)c - '0';
			if (k < count && ovector[2 * k] >= 0)
				add_bytes(out, text + ovector[2 * k], ovector[2 * k + 1] - ovector[2 * k], &flag);
			continue;
		}
		switch (c) {
			case 'r': c = '\r'; break;
			case 'n': c = '\n'; break;
			case 'b': c = '\b'; break;
			case 'a': c = '\a'; break;
			case 't': c = '\t'; break;
			case 'U': flag |= FLAG_UP_CASE;   continue;
			case 'u': flag |= FLAG_UP_NEXT;   continue;
			case 'L': flag |= FLAG_DOWN_CASE; continue;
			case 'l': flag |= FLAG_DOWN_NEXT; continue;
			case 'E':
			case 'e':
				flag &= ~(FLAG_UP_CASE | FLAG_DOWN_CASE);
				continue;
			case 'x':
			case 'd':
			case 'o':
				used = c == 'x' ? 2 : 3;
				number = digits(rep, end, used, c == 'x' ? 16 : c == 'd' ? 10 : 8);
				if (number >= 0) {
					c = (uint32_t)number;
					rep += used;
				}
				break;
		}
		add_character(out, c, &flag);
	}
}

object find_replace_pcre(object x)
/* x is {regex, text, replacement, options, first character, most replacements or -1} */
{
	object_ptr arg = SEQ_PTR_U(x)->base + 1;
	pcre *re = get_re(arg[0]);
	subject t;
	int ovector[30];
	int options = get_int(arg[3]) | PCRE_NO_UTF8_CHECK;
	int start = get_int(arg[4]) - 1;
	int limit = get_int(arg[5]);
	int rc, none = 0, done = 0;    /* done: the bytes that have been copied */
	s1_ptr rep_s = SEQ_PTR_U(arg[2]);
	uint32_t *rep;
	intptr_t i;
	number_buffer out;
	object result;

	if (limit == 0) {
		Ref(arg[1]);
		return arg[1];
	}
	make_subject(&t, arg[1]);
	start = byte_of(&t, start);
	rep = (uint32_t *)EMalloc((rep_s->length + 1) * sizeof(uint32_t));
	for (i = 0; i < rep_s->length; i++)
		rep[i] = neu_text_char(rep_s->base[i + 1]);
	neu_buffer_start(&out, t.size);

	while (limit != 0 &&
			(rc = pcre_exec(re, NULL, (char *)t.bytes, t.size, start, options, ovector, 30)) >= 0) {
		if (rc == 0)
			rc = 10;
		if (ovector[0] < done)
			break;      /* \K can put the start of a match before the end of the last one */
		add_bytes(&out, t.bytes + done, ovector[0] - done, &none);
		add_replacement(&out, rep, rep + rep_s->length, t.bytes, ovector, rc);
		done = start = ovector[1];
		if (ovector[1] == ovector[0]) {
			/* an empty match: go on after the next character */
			if (start >= t.size)
				break;
			do
				start++;
			while (INSIDE(t.bytes[start]));
		}
		limit--;
	}
	add_bytes(&out, t.bytes + done, t.size - done, &none);

	result = neu_numbers_to_sequence(out.data, out.used);
	EFree((char *)out.data);
	EFree((char *)rep);
	EFree((char *)t.bytes);
	return result;
}
