/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                        JSON PARSING AND WRITING                           */
/*                                                                           */
/*****************************************************************************/
/*
 * The runtime's half of include/std/json.e. neu_json_parse() has yyjson
 * (source/third_party/yyjson) parse the text, then walks yyjson's values and
 * builds the Neuphoria object. neu_json_text() walks a Neuphoria object and
 * writes the text; yyjson formats the numbers.
 *
 * The form of each value (std/json.e documents it and must agree):
 *
 *   object              {JSON_OBJECT, keys, values}
 *   array               {JSON_ARRAY, items}
 *   string              a sequence of UTF-8 bytes
 *   number              an atom
 *   null, true, false   {JSON_NULL_TAG}, {JSON_TRUE_TAG}, {JSON_FALSE_TAG}
 *   error               {JSON_ERROR, position, message}
 *
 * Every tag is negative, so no tagged sequence can be a string.
 */

#include <stdint.h>
#include <inttypes.h>
#include <math.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>

#include <yyjson.h>

#include "alldefs.h"
#include "be_runtime.h"
#include "be_machine.h"
#include "be_alloc.h"
#include "be_map.h"

#define JSON_OBJECT    (-1)
#define JSON_ARRAY     (-2)
#define JSON_NULL_TAG  (-3)
#define JSON_TRUE_TAG  (-4)
#define JSON_FALSE_TAG (-5)
#define JSON_ERROR     (-6)

/* How deeply arrays and objects may nest, both ways: the walks below, and
   compare() and print() on the result, are recursive. The makefile gives
   yyjson its limit from the same number. */
#ifndef JSON_MAX_DEPTH
#error "the makefile defines JSON_MAX_DEPTH"
#endif

#define INDENT 4    /* spaces per level of pretty text */

static object json_error(intptr_t position, const char *message)
{
	s1_ptr s = NewS1(3);
	s->base[1] = JSON_ERROR;
	s->base[2] = MAKE_INT(position);
	s->base[3] = NewString((char *)message);
	return MAKE_SEQ(s);
}

/* If x is an atom with an integer's value, store it in *result. Arithmetic
   can leave a small whole number in a double. */
static int int_value(object x, intptr_t *result)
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

/***********/
/* Parsing */
/***********/

typedef struct {
	/* The last object met at each depth: its first key in yyjson's values and
	   its keys as a sequence. JSON tends to repeat one shape of object, as in
	   an array of records, and then the keys sequence is shared, not built
	   again. A sequence here is owned by the result being built. */
	struct {
		yyjson_val *first;
		size_t count;
		object keys;
	} seen[JSON_MAX_DEPTH + 1];
	/* {JSON_NULL_TAG} and so on, made once and shared */
	object null_value, true_value, false_value;
} parse_state;

static object shared_tag(object *cached, object tag)
{
	if (*cached == 0) {
		s1_ptr s = NewS1(1);
		s->base[1] = tag;
		*cached = MAKE_SEQ(s);  /* this reference is dropped at the end */
	}
	RefDS(*cached);
	return *cached;
}

static object string_object(yyjson_val *v)
{
	size_t i, n = unsafe_yyjson_get_len(v);
	const unsigned char *p = (const unsigned char *)unsafe_yyjson_get_str(v);
	s1_ptr s = NewS1((intptr_t)n);
	object_ptr to = s->base + 1;
	for (i = 0; i < n; i++)
		to[i] = p[i];
	return MAKE_SEQ(s);
}

static int same_keys(yyjson_val *a, yyjson_val *b, size_t count)
{
	size_t n;
	for ( ; count > 0; count--) {
		n = unsafe_yyjson_get_len(a);
		if (n != unsafe_yyjson_get_len(b)
			|| memcmp(unsafe_yyjson_get_str(a), unsafe_yyjson_get_str(b), n) != 0)
			return 0;
		a = unsafe_yyjson_get_next(a + 1);
		b = unsafe_yyjson_get_next(b + 1);
	}
	return 1;
}

static object keys_object(parse_state *st, yyjson_val *first, size_t count, int depth)
{
	size_t i;
	s1_ptr s;
	yyjson_val *k = first;
	if (st->seen[depth].first != NULL && st->seen[depth].count == count
		&& same_keys(st->seen[depth].first, first, count)) {
		RefDS(st->seen[depth].keys);
		return st->seen[depth].keys;
	}
	s = NewS1((intptr_t)count);
	for (i = 1; i <= count; i++) {
		s->base[i] = string_object(k);
		k = unsafe_yyjson_get_next(k + 1);
	}
	st->seen[depth].first = first;
	st->seen[depth].count = count;
	st->seen[depth].keys = MAKE_SEQ(s);
	return MAKE_SEQ(s);
}

static object value_object(parse_state *st, yyjson_val *v, int depth)
{
	switch (unsafe_yyjson_get_type(v)) {
		case YYJSON_TYPE_STR:
			return string_object(v);

		case YYJSON_TYPE_NUM:
			if (unsafe_yyjson_is_real(v)) {
				/* 5.0 and 5e0 are the integer 5, but -0.0 stays a double */
				double d = unsafe_yyjson_get_real(v);
				if (d >= (double)MININT && d < (double)MAXINT_DBL_PLUS1
					&& (double)(intptr_t)d == d && !(d == 0 && signbit(d)))
					return MAKE_INT((intptr_t)d);
				return NewDouble((eudouble)d);
			}
			else if (unsafe_yyjson_is_sint(v)) {
				int64_t n = unsafe_yyjson_get_sint(v);
				if (n >= (int64_t)MININT)
					return MAKE_INT((intptr_t)n);
				return NewDouble((eudouble)n);
			}
			else {
				uint64_t n = unsafe_yyjson_get_uint(v);
				if (n <= (uint64_t)MAXINT)
					return MAKE_INT((intptr_t)n);
				return NewDouble((eudouble)n);
			}

		case YYJSON_TYPE_BOOL:
			return unsafe_yyjson_is_true(v)
				? shared_tag(&st->true_value, JSON_TRUE_TAG)
				: shared_tag(&st->false_value, JSON_FALSE_TAG);

		case YYJSON_TYPE_ARR: {
			size_t i, n = unsafe_yyjson_get_len(v);
			s1_ptr items = NewS1((intptr_t)n);
			s1_ptr s = NewS1(2);
			yyjson_val *item = unsafe_yyjson_get_first(v);
			for (i = 1; i <= n; i++) {
				items->base[i] = value_object(st, item, depth + 1);
				item = unsafe_yyjson_get_next(item);
			}
			s->base[1] = JSON_ARRAY;
			s->base[2] = MAKE_SEQ(items);
			return MAKE_SEQ(s);
		}

		case YYJSON_TYPE_OBJ: {
			size_t i, n = unsafe_yyjson_get_len(v);
			s1_ptr values = NewS1((intptr_t)n);
			s1_ptr s = NewS1(3);
			yyjson_val *key = unsafe_yyjson_get_first(v);
			s->base[1] = JSON_OBJECT;
			s->base[2] = keys_object(st, key, n, depth);
			for (i = 1; i <= n; i++) {
				values->base[i] = value_object(st, key + 1, depth + 1);
				key = unsafe_yyjson_get_next(key + 1);
			}
			s->base[3] = MAKE_SEQ(values);
			return MAKE_SEQ(s);
		}

		default:
			return shared_tag(&st->null_value, JSON_NULL_TAG);
	}
}

/* An error at a 0-based offset into text, as {JSON_ERROR, position, message} */
static object parse_error(s1_ptr text, size_t offset, const char *message)
{
	char buf[300];
	size_t i, line = 1, column = 1;
	intptr_t c;
	for (i = 1; i <= offset && i <= (size_t)text->length; i++) {
		column++;
		if (int_value(text->base[i], &c) && c == '\n') {
			line++;
			column = 1;
		}
	}
	snprintf(buf, sizeof(buf), "%s (line %lu, column %lu)", message,
		(unsigned long)line, (unsigned long)column);
	return json_error((intptr_t)offset + 1, buf);
}

/* machine_func(M_JSON_PARSE, text) */
object neu_json_parse(object x)
{
	s1_ptr text;
	size_t i, n, bom = 0;
	char *buf;
	yyjson_doc *doc;
	yyjson_read_err err;
	parse_state *st;
	object result;

	if (!IS_SEQUENCE(x))
		return json_error(1, "the text is an atom, not a sequence of bytes");
	text = SEQ_PTR_U(x);
	n = (size_t)text->length;
	buf = EMalloc(n + YYJSON_PADDING_SIZE);
	for (i = 0; i < n; i++) {
		intptr_t c = text->base[i + 1];
		if ((uintptr_t)c > 255 && (!int_value(c, &c) || (uintptr_t)c > 255)) {
			EFree(buf);
			return parse_error(text, i, "this element of the text is not a byte (0 to 255)");
		}
		buf[i] = (char)c;
	}
	memset(buf + n, 0, YYJSON_PADDING_SIZE);

	/* a byte order mark is allowed, and ignored */
	if (n >= 3 && memcmp(buf, "\xEF\xBB\xBF", 3) == 0)
		bom = 3;

	/* in situ: strings are unescaped in buf, and doc's strings point there */
	doc = yyjson_read_opts(buf + bom, n - bom, YYJSON_READ_INSITU, NULL, &err);
	if (doc == NULL) {
		char message[80];
		EFree(buf);
		if (err.code == YYJSON_READ_ERROR_MEMORY_ALLOCATION)
			SpaceMessage();
		if (err.code == YYJSON_READ_ERROR_DEPTH) {
			snprintf(message, sizeof(message),
				"arrays and objects are nested more than %d deep", JSON_MAX_DEPTH);
			err.msg = message;
			err.pos--;     /* yyjson is already past the bracket */
		}
		if (err.code == YYJSON_READ_ERROR_EMPTY_CONTENT || n == bom) {
			err.msg = "the text is empty";
			err.pos = n - bom;
		}
		return parse_error(text, bom + err.pos, err.msg);
	}

	st = (parse_state *)EMalloc(sizeof(parse_state));
	memset(st, 0, sizeof(parse_state));
	result = value_object(st, yyjson_doc_get_root(doc), 0);
	if (st->null_value != 0)
		DeRefDS(st->null_value);
	if (st->true_value != 0)
		DeRefDS(st->true_value);
	if (st->false_value != 0)
		DeRefDS(st->false_value);
	EFree((char *)st);
	yyjson_doc_free(doc);
	EFree(buf);
	return result;
}

/***********/
/* Writing */
/***********/

/* where in the object the writer is, for error messages */
typedef struct place {
	struct place *up;
	object key;         /* in an object: the key, a sequence; 0 in an array */
	intptr_t index;
} place;

typedef struct {
	char *buf;
	size_t used, size;
	int pretty;
	char error[600];    /* empty until something cannot be written */
} write_state;

static void need(write_state *st, size_t more)
{
	if (st->size - st->used < more) {
		st->size = st->size * 2 + more;
		st->buf = ERealloc(st->buf, st->size);
	}
}

static void put_text(write_state *st, const char *s, size_t n)
{
	need(st, n);
	memcpy(st->buf + st->used, s, n);
	st->used += n;
}

static void put_char(write_state *st, char c)
{
	need(st, 1);
	st->buf[st->used++] = c;
}

static void new_line(write_state *st, int depth)
{
	size_t n = (size_t)depth * INDENT;
	need(st, n + 1);
	st->buf[st->used++] = '\n';
	memset(st->buf + st->used, ' ', n);
	st->used += n;
}

/* Add at's path, such as ["data"][3], to st->error, up to its size */
static void add_place(write_state *st, place *at)
{
	size_t used, i;
	if (at == NULL)
		return;
	add_place(st, at->up);
	used = strlen(st->error);
	if (used + 100 > sizeof(st->error))
		return;
	if (at->key != 0) {
		s1_ptr key = SEQ_PTR_U(at->key);
		used += (size_t)sprintf(st->error + used, "[\"");
		for (i = 1; i <= (size_t)key->length && i <= 60; i++)
			st->error[used++] = (char)key->base[i];
		strcpy(st->error + used, "\"]");
	}
	else
		sprintf(st->error + used, "[%" PRIdPTR "]", at->index);
}

/* Returns 0, for the writers to return: this value cannot be written. */
static int fail(write_state *st, place *at, const char *format, ...)
{
	va_list args;
	va_start(args, format);
	vsnprintf(st->error, 300, format, args);
	va_end(args);
	if (at != NULL) {
		strcat(st->error, ", at ");
		add_place(st, at);
	}
	return 0;
}

/* The length of the UTF-8 character that starts at p with n bytes left, or 0
   if it is not valid (as RFC 3629 has it: no surrogates, no long forms). */
static size_t utf8_length(const unsigned char *p, size_t n)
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

static int write_string(write_state *st, object x, place *at)
{
	static const char hex[] = "0123456789abcdef";
	s1_ptr s = SEQ_PTR_U(x);
	size_t i, n = (size_t)s->length;
	object_ptr from = s->base + 1;
	unsigned char *start, *to;
	int ascii = 1;

	need(st, n * 6 + 2);    /* every byte as \u00xx */
	st->buf[st->used++] = '"';
	start = to = (unsigned char *)st->buf + st->used;
	for (i = 0; i < n; i++) {
		intptr_t c = from[i];
		if ((uintptr_t)c > 255) {
			if (IS_SEQUENCE(from[i]))
				return fail(st, at, "element %" PRIdPTR " of a string is a sequence, not a byte"
					" (is json_array() or json_object() missing?)", (intptr_t)i + 1);
			if (!int_value(c, &c) || (uintptr_t)c > 255)
				return fail(st, at, "element %" PRIdPTR " of a string is not a byte (0 to 255)",
					(intptr_t)i + 1);
		}
		if (c >= ' ' && c != '"' && c != '\\') {
			*to++ = (unsigned char)c;
			if (c >= 0x80)
				ascii = 0;
			continue;
		}
		*to++ = '\\';
		switch (c) {
			case '"':  *to++ = '"';  break;
			case '\\': *to++ = '\\'; break;
			case '\b': *to++ = 'b';  break;
			case '\f': *to++ = 'f';  break;
			case '\n': *to++ = 'n';  break;
			case '\r': *to++ = 'r';  break;
			case '\t': *to++ = 't';  break;
			default:
				*to++ = 'u';
				*to++ = '0';
				*to++ = '0';
				*to++ = hex[c >> 4];
				*to++ = hex[c & 15];
		}
	}
	if (!ascii) {
		size_t len, left = (size_t)(to - start);
		while (left > 0) {
			len = utf8_length(start, left);
			if (len == 0)
				return fail(st, at, "a string is not valid UTF-8");
			start += len;
			left -= len;
		}
	}
	*to++ = '"';
	st->used = (size_t)((char *)to - st->buf);
	return 1;
}

static int write_number(write_state *st, object x, place *at)
{
	yyjson_val v;
	intptr_t n;
	eudouble d;
	char *end;
	/* 5.0 is written as 5, for the two are the same number to Neuphoria */
	if (int_value(x, &n) && !(n == 0 && !IS_ATOM_INT(x) && signbit(DBL_PTR(x)->dbl)))
		unsafe_yyjson_set_sint(&v, (int64_t)n);
	else {
		d = DBL_PTR(x)->dbl;
		if (!isfinite((double)d))
			return fail(st, at, "JSON has no infinity or NaN");
		unsafe_yyjson_set_real(&v, (double)d);
	}
	need(st, 40);
	end = yyjson_write_number(&v, st->buf + st->used);
	st->used = (size_t)(end - st->buf);
	return 1;
}

static int write_value(write_state *st, object x, place *up, int depth);

static int write_array(write_state *st, object x, place *up, int depth)
{
	s1_ptr items = SEQ_PTR_U(x);
	place at = {up, 0, 0};
	put_char(st, '[');
	for (at.index = 1; at.index <= items->length; at.index++) {
		if (at.index > 1)
			put_char(st, ',');
		if (st->pretty)
			new_line(st, depth + 1);
		if (!write_value(st, items->base[at.index], &at, depth + 1))
			return 0;
	}
	if (st->pretty && items->length > 0)
		new_line(st, depth);
	put_char(st, ']');
	return 1;
}

static int write_object(write_state *st, object k, object v, place *up, int depth)
{
	s1_ptr keys = SEQ_PTR_U(k), values = SEQ_PTR_U(v);
	place at = {up, 0, 0};
	intptr_t i;
	if (keys->length != values->length)
		return fail(st, up, "an object has %" PRIdPTR " keys but %" PRIdPTR " values",
			(intptr_t)keys->length, (intptr_t)values->length);
	put_char(st, '{');
	for (i = 1; i <= keys->length; i++) {
		if (i > 1)
			put_char(st, ',');
		if (st->pretty)
			new_line(st, depth + 1);
		if (!IS_SEQUENCE(keys->base[i]))
			return fail(st, up, "key %" PRIdPTR " of an object is not a string", i);
		if (!write_string(st, keys->base[i], up))
			return 0;
		put_char(st, ':');
		if (st->pretty)
			put_char(st, ' ');
		at.key = keys->base[i];
		if (!write_value(st, values->base[i], &at, depth + 1))
			return 0;
	}
	if (st->pretty && keys->length > 0)
		new_line(st, depth);
	put_char(st, '}');
	return 1;
}

#define TOO_DEEP "arrays and objects are nested more than %d deep"

/* write x; up is the place x is in. Returns 0 after fail(). */
static int write_value(write_state *st, object x, place *up, int depth)
{
	s1_ptr s;
	intptr_t tag;
	if (IS_MAP(x)) {
		object keys, values;
		int ok;
		if (depth >= JSON_MAX_DEPTH)
			return fail(st, NULL, TOO_DEEP, JSON_MAX_DEPTH);
		keys = neu_map_keys(MAP_PTR(x));
		values = neu_map_values(MAP_PTR(x));
		ok = write_object(st, keys, values, up, depth);
		DeRefDS(keys);
		DeRefDS(values);
		return ok;
	}
	if (!IS_SEQUENCE(x))
		return write_number(st, x, up);
	s = SEQ_PTR_U(x);
	if (s->length == 0 || !int_value(s->base[1], &tag) || tag >= 0)
		return write_string(st, x, up);

	switch (tag) {
		case JSON_OBJECT:
			if (s->length != 3 || !IS_SEQUENCE(s->base[2]) || !IS_SEQUENCE(s->base[3]))
				return fail(st, up, "an object is not {JSON_OBJECT, keys, values}");
			if (depth >= JSON_MAX_DEPTH)
				break;
			return write_object(st, s->base[2], s->base[3], up, depth);

		case JSON_ARRAY:
			if (s->length != 2 || !IS_SEQUENCE(s->base[2]))
				return fail(st, up, "an array is not {JSON_ARRAY, items}");
			if (depth >= JSON_MAX_DEPTH)
				break;
			return write_array(st, s->base[2], up, depth);

		case JSON_NULL_TAG:
		case JSON_TRUE_TAG:
		case JSON_FALSE_TAG:
			if (s->length != 1)
				return fail(st, up, "a sequence starts with %" PRIdPTR ", which is no JSON value", tag);
			if (tag == JSON_NULL_TAG)
				put_text(st, "null", 4);
			else if (tag == JSON_TRUE_TAG)
				put_text(st, "true", 4);
			else
				put_text(st, "false", 5);
			return 1;

		case JSON_ERROR:
			return fail(st, up, "this is an error from json_parse(), not a JSON value");

		default:
			return fail(st, up, "a sequence starts with %" PRIdPTR ", which is no JSON value", tag);
	}
	return fail(st, NULL, TOO_DEEP, JSON_MAX_DEPTH);
}

/* machine_func(M_JSON_TEXT, {value, pretty}): the text, or
   {JSON_ERROR, 0, message} */
object neu_json_text(object x)
{
	write_state st;
	object result;
	s1_ptr args, s;
	size_t i;
	object_ptr to;

	if (!IS_SEQUENCE(x) || SEQ_PTR_U(x)->length != 2)
		RTFatal("json_text: expected {value, pretty}");
	args = SEQ_PTR_U(x);
	st.size = 256;
	st.used = 0;
	st.buf = EMalloc(st.size);
	st.pretty = args->base[2] != ATOM_0;
	st.error[0] = '\0';
	if (write_value(&st, args->base[1], NULL, 0)) {
		s = NewS1((intptr_t)st.used);
		to = s->base + 1;
		for (i = 0; i < st.used; i++)
			to[i] = (unsigned char)st.buf[i];
		result = MAKE_SEQ(s);
	}
	else
		result = json_error(0, st.error);
	EFree(st.buf);
	return result;
}
