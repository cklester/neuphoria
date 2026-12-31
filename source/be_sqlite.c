/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                                  SQLITE                                   */
/*                                                                           */
/*****************************************************************************/
/*
 * The runtime's half of include/std/sqlite.e, over the copy of SQLite in
 * source/third_party/sqlite.
 *
 * Everything goes through neu_sqlite(), which is machine_func(M_SQLITE, {what,
 * arguments}). The interpreter calls it from machine(). In a translated program
 * machine() does not know it: neuc writes a call of neu_sqlite() where the
 * program has machine_func(M_SQLITE, ...). So the linker takes this file and
 * SQLite out of eu.a only for a program that uses them.
 *
 * Programs refer to a database or a statement by a number, not an address. A
 * number is never used again, so one that was closed is always noticed.
 *
 * The form of each value (std/sqlite.e documents it and must agree):
 *
 *   INTEGER, REAL       an atom
 *   TEXT                a sequence of UTF-8 bytes
 *   BLOB                {SQL_BLOB, bytes}
 *   NULL                {SQL_NULL_TAG}
 *   error               {SQL_ERROR, code, message}
 *
 * A mistake in the program, such as using a database that was closed, is a
 * run-time error: see RTFatal() here. It comes before anything is allocated,
 * because a program can catch it.
 */

#include <math.h>
#include <stdarg.h>
#include <stdint.h>
#include <string.h>

#include <sqlite3.h>

#include "alldefs.h"
#include "be_alloc.h"
#include "be_machine.h"
#include "be_map.h"
#include "be_routine.h"
#include "be_runtime.h"
#include "be_unicode.h"
#include "be_value.h"

/* the same numbers as JSON's null and error (be_json.c) */
#define SQL_NULL_TAG   (-3)
#define SQL_ERROR      (-6)
#define SQL_BLOB       (-7)

/* what to do: std/sqlite.e has the same list */
enum {
	DO_OPEN = 1, DO_CLOSE, DO_EXEC, DO_QUERY, DO_PREPARE, DO_FINALIZE, DO_BIND,
	DO_NEXT, DO_RUN, DO_ALL, DO_COLUMNS, DO_LAST_ID, DO_CHANGES,
	DO_IN_TRANSACTION, DO_TIMEOUT, DO_VERSION
};

/* the last argument of DO_QUERY and DO_ALL */
#define NO_LIMIT 0

/******************/
/* Bytes and text */
/******************/

/* The bytes of x, with a zero after them, or NULL if an element is not a byte;
   then *length is its index. Free the result with sqlite3_free(). */
static char *get_bytes(object x, sqlite3_int64 *length)
{
	s1_ptr s = SEQ_PTR_U(x);
	intptr_t i, c, n = s->length;
	char *buf = sqlite3_malloc64((sqlite3_uint64)n + 1);
	if (buf == NULL)
		SpaceMessage();
	for (i = 0; i < n; i++) {
		c = s->base[i + 1];
		if ((uintptr_t)c > 255 && (!int_value(c, &c) || (uintptr_t)c > 255)) {
			sqlite3_free(buf);
			*length = i + 1;
			return NULL;
		}
		buf[i] = (char)c;
	}
	buf[n] = '\0';
	*length = n;
	return buf;
}

static object bytes_object(const unsigned char *p, int n)
{
	int i;
	s1_ptr s = NewS1(n);
	object_ptr to = s->base + 1;
	for (i = 0; i < n; i++)
		to[i] = p[i];
	return MAKE_SEQ(s);
}

/* All text goes through the next two, and blobs do not. To a program text is
   characters, and to SQLite it is UTF-8. */

/* The UTF-8 of x, with a zero after it, or NULL if an element is not a character;
   then *length is its index. Free the result with sqlite3_free(). */
static char *get_text(object x, sqlite3_int64 *length)
{
	s1_ptr s = SEQ_PTR_U(x);
	intptr_t i, c, n = s->length;
	size_t size = 1;
	unsigned char *buf, *to;
	for (i = 1; i <= n; i++) {
		c = s->base[i];
		if ((uintptr_t)c >= 0x80 && ((!IS_ATOM_INT(c) && !int_value(c, &c))
				|| (uintptr_t)c > MAX_CODE_POINT || (c >= 0xD800 && c <= 0xDFFF))) {
			*length = i;
			return NULL;
		}
		size += c < 0x80 ? 1 : c < 0x800 ? 2 : c < 0x10000 ? 3 : 4;
	}
	buf = to = sqlite3_malloc64((sqlite3_uint64)size);
	if (buf == NULL)
		SpaceMessage();
	for (i = 1; i <= n; i++) {
		c = s->base[i];
		if (!IS_ATOM_INT(c))
			int_value(c, &c);
		if (c < 0x80)
			*to++ = (unsigned char)c;
		else
			to += neu_write_utf8((uint32_t)c, to);
	}
	*to = '\0';
	*length = to - buf;
	return (char *)buf;
}

/* Another program can have stored bytes that are not valid as text: those become
   the characters with their numbers. */
static object text_object(const char *p, size_t n)
{
	return neu_utf8_to_sequence((const unsigned char *)p, n, KEEP_BAD);
}

/* The same, for text that ends with a zero */
static object string_object(const char *p)
{
	return text_object(p, strlen(p));
}

/**********************/
/* Numbers for things */
/**********************/

typedef struct {
	intptr_t number;        /* what the program has; 0 if this place is free */
	sqlite3 *db;
	sqlite3_stmt *stmt;     /* NULL for a database */
	int done;               /* a statement that has no more rows */
	object names;           /* the names of its columns, or 0 */
} item;

/* A number is serial * MAX_ITEMS + place in items */
#define MAX_ITEMS 0x100000

static item *items;
static int items_size;
static intptr_t next_serial = 1;

/* The number of a new item */
static intptr_t add_item(sqlite3 *db, sqlite3_stmt *stmt)
{
	int i;
	for (i = 0; i < items_size && items[i].number != 0; i++)
		;
	if (i == items_size) {
		int size = items_size == 0 ? 8 : items_size * 2;
		if (size > MAX_ITEMS)
			return 0;
		items = (item *)(items == NULL ? EMalloc(size * sizeof(item))
			: ERealloc((char *)items, size * sizeof(item)));
		memset(items + items_size, 0, (size - items_size) * sizeof(item));
		items_size = size;
	}
	items[i].number = next_serial++ * MAX_ITEMS + i;
	items[i].db = db;
	items[i].stmt = stmt;
	items[i].done = 0;
	items[i].names = 0;
	return items[i].number;
}

static void forget_names(item *it)
{
	if (it->names != 0) {
		DeRefDS(it->names);
		it->names = 0;
	}
}

static void drop_statement(item *it)
{
	forget_names(it);
	sqlite3_finalize(it->stmt);
	it->number = 0;
}

/* Is x {SQL_ERROR, code, message}? */
static int is_error(object x)
{
	s1_ptr s;
	if (!IS_SEQUENCE(x))
		return 0;
	s = SEQ_PTR_U(x);
	return s->length == 3 && s->base[1] == SQL_ERROR && IS_SEQUENCE(s->base[3]);
}

/* The item with number x. If there is none the program stops. */
static item *find_item(const char *who, object x, int statement)
{
	const char *what = statement ? "statement" : "database";
	intptr_t n;
	item *it;
	if (is_error(x)) {
		char message[300];
		sqlite3_int64 n_bytes;
		char *text = get_text(SEQ_PTR_U(x)->base[3], &n_bytes);
		sqlite3_snprintf(sizeof(message), message, "%s", text != NULL ? text : "");
		sqlite3_free(text);
		RTFatal("%s: this is an error, not a %s: %s", who, what, message);
	}
	if (!int_value(x, &n) || n <= 0)
		RTFatal("%s: the first argument is not a %s", who, what);
	it = n % MAX_ITEMS < items_size ? &items[n % MAX_ITEMS] : NULL;
	if (it == NULL || it->number != n)
		RTFatal("%s: this %s is not open (any more)", who, what);
	if (statement && it->stmt == NULL)
		RTFatal("%s: this is a database, not a statement", who);
	if (!statement && it->stmt != NULL)
		RTFatal("%s: this is a statement, not a database", who);
	return it;
}

/**********/
/* Errors */
/**********/

/* {SQL_ERROR, code, message}. Frees message, which is from sqlite3_mprintf(). */
static object new_error(int code, char *message)
{
	s1_ptr s = NewS1(3);
	s->base[1] = SQL_ERROR;
	s->base[2] = MAKE_INT(code);
	s->base[3] = string_object(message != NULL ? message : "out of memory");
	sqlite3_free(message);
	return MAKE_SEQ(s);
}

static object db_error(sqlite3 *db)
{
	return new_error(sqlite3_extended_errcode(db), sqlite3_mprintf("%s", sqlite3_errmsg(db)));
}

/* The error of preparing the part of sql that starts at part: with its place */
static object sql_error(sqlite3 *db, const char *sql, const char *part)
{
	int offset = sqlite3_error_offset(db), line = 1, column = 1;
	const char *p;
	if (offset < 0)
		return db_error(db);
	for (p = sql; p < part + offset; p++) {
		if ((*p & 0xC0) != 0x80)    /* one for each character */
			column++;
		if (*p == '\n') {
			line++;
			column = 1;
		}
	}
	return new_error(sqlite3_extended_errcode(db),
		sqlite3_mprintf("%s (line %d, column %d)", sqlite3_errmsg(db), line, column));
}

/********************/
/* Values to SQLite */
/********************/

/* SQL or a file name: text without a zero in it. If it is not, *error is set. */
static char *get_string(object x, const char *what, object *error)
{
	sqlite3_int64 n;
	char *buf;
	if (!IS_SEQUENCE(x)) {
		*error = new_error(SQLITE_MISMATCH, sqlite3_mprintf("%s is not a string", what));
		return NULL;
	}
	buf = get_text(x, &n);
	if (buf == NULL) {
		*error = new_error(SQLITE_MISMATCH,
			sqlite3_mprintf("element %lld of %s is not a character", n, what));
		return NULL;
	}
	if (strlen(buf) != (size_t)n) {
		sqlite3_free(buf);
		*error = new_error(SQLITE_MISMATCH, sqlite3_mprintf("%s has a zero byte in it", what));
		return NULL;
	}
	return buf;
}

/* The name of parameter i for a message. Free it with sqlite3_free(). */
static char *parameter_name(sqlite3_stmt *stmt, int i)
{
	const char *name = sqlite3_bind_parameter_name(stmt, i);
	return name != NULL ? sqlite3_mprintf("parameter %d (%s)", i, name)
		: sqlite3_mprintf("parameter %d", i);
}

/* Returns 0, or an error */
static object bad_parameter(sqlite3_stmt *stmt, int i, const char *problem)
{
	char *name = parameter_name(stmt, i);
	object error = new_error(SQLITE_MISMATCH, sqlite3_mprintf("%s %s", name, problem));
	sqlite3_free(name);
	return error;
}

/* Give parameter i the value x. Returns 0, or an error. */
static object bind_value(sqlite3_stmt *stmt, int i, object x)
{
	intptr_t n;
	int status;

	if (IS_MAP(x))
		return bad_parameter(stmt, i, "is a map: store its text, from json_text()");
	if (IS_ROUTINE(x))
		return bad_parameter(stmt, i, "is a routine: store a name for it");

	if (!IS_SEQUENCE(x)) {
		/* 5.0 is stored as the integer 5, but -0.0 stays as it is */
		if (int_value(x, &n) && !(n == 0 && !IS_ATOM_INT(x) && signbit(DBL_PTR(x)->dbl)))
			status = sqlite3_bind_int64(stmt, i, (sqlite3_int64)n);
		else {
			double d = (double)DBL_PTR(x)->dbl;
			uint64_t bits;
			/* by its bits: -ffast-math lets a compiler assume there are none */
			memcpy(&bits, &d, sizeof bits);
			if ((bits << 1) > UINT64_C(0xffe0000000000000))
				return bad_parameter(stmt, i, "is NaN, which SQLite cannot store");
			status = sqlite3_bind_double(stmt, i, d);
		}
	}
	else {
		s1_ptr s = SEQ_PTR_U(x);
		sqlite3_int64 length;
		char *bytes;
		if (s->length > 0 && int_value(s->base[1], &n) && n < 0) {
			if (n == SQL_NULL_TAG && s->length == 1)
				status = sqlite3_bind_null(stmt, i);
			else if (n == SQL_BLOB && s->length == 2 && IS_SEQUENCE(s->base[2])) {
				bytes = get_bytes(s->base[2], &length);
				if (bytes == NULL)
					return bad_parameter(stmt, i, "is a blob with an element that is not a byte (0 to 255)");
				status = sqlite3_bind_blob64(stmt, i, bytes, (sqlite3_uint64)length, sqlite3_free);
			}
			else if (is_error(x))
				return bad_parameter(stmt, i, "is an error value");
			else
				return bad_parameter(stmt, i, "is a sequence that starts with a negative number, but not SQL_NULL or a blob");
		}
		else {
			bytes = get_text(x, &length);
			if (bytes == NULL)
				return bad_parameter(stmt, i, "is a sequence with an element that is not a character");
			status = sqlite3_bind_text64(stmt, i, bytes, (sqlite3_uint64)length, sqlite3_free, SQLITE_UTF8);
		}
	}
	return status == SQLITE_OK ? 0 : db_error(sqlite3_db_handle(stmt));
}

/* Give all parameters their values, from a sequence of them or a map of names.
   Returns 0, or an error. */
static object bind_all(sqlite3_stmt *stmt, object params)
{
	int i, count = sqlite3_bind_parameter_count(stmt);
	object error;

	sqlite3_clear_bindings(stmt);
	if (IS_MAP(params)) {
		for (i = 1; i <= count; i++) {
			const char *name = sqlite3_bind_parameter_name(stmt, i);
			object key;
			object_ptr value;
			if (name == NULL)
				return bad_parameter(stmt, i, "is a ? without a name, but the values are in a map");
			key = string_object(name + 1);
			value = neu_map_find(MAP_PTR(params), key);
			DeRefDS(key);
			if (value == NULL) {
				key = string_object(name);
				value = neu_map_find(MAP_PTR(params), key);
				DeRefDS(key);
			}
			if (value == NULL)
				return bad_parameter(stmt, i, "is not in the map of values");
			error = bind_value(stmt, i, *value);
			if (error != 0)
				return error;
		}
	}
	else {
		s1_ptr values;
		if (!IS_SEQUENCE(params))
			return new_error(SQLITE_MISMATCH,
				sqlite3_mprintf("the parameters are a number, not a sequence or a map"));
		values = SEQ_PTR_U(params);
		if (values->length != count)
			return new_error(SQLITE_RANGE,
				sqlite3_mprintf("the SQL has %d parameter%s, but %lld value%s given",
					count, count == 1 ? "" : "s", (sqlite3_int64)values->length,
					values->length == 1 ? " was" : "s were"));
		for (i = 1; i <= count; i++) {
			error = bind_value(stmt, i, values->base[i]);
			if (error != 0)
				return error;
		}
	}
	return 0;
}

/**********************/
/* Values from SQLite */
/**********************/

static object column_value(sqlite3_stmt *stmt, int i)
{
	switch (sqlite3_column_type(stmt, i)) {
		case SQLITE_INTEGER: {
			sqlite3_int64 n = sqlite3_column_int64(stmt, i);
			if (n >= (sqlite3_int64)MININT && n <= (sqlite3_int64)MAXINT)
				return MAKE_INT((intptr_t)n);
			return NewDouble((eudouble)n);
		}
		case SQLITE_FLOAT: {
			/* 5.0 is the integer 5 to Neuphoria, but -0.0 stays a double */
			double d = sqlite3_column_double(stmt, i);
			if (d >= (double)MININT && d < (double)MAXINT_DBL_PLUS1
				&& (double)(intptr_t)d == d && !(d == 0 && signbit(d)))
				return MAKE_INT((intptr_t)d);
			return NewDouble((eudouble)d);
		}
		case SQLITE_TEXT: {
			const char *p = (const char *)sqlite3_column_text(stmt, i);
			return text_object(p, (size_t)sqlite3_column_bytes(stmt, i));
		}
		case SQLITE_BLOB: {
			const unsigned char *p = sqlite3_column_blob(stmt, i);
			object bytes = bytes_object(p, sqlite3_column_bytes(stmt, i));
			s1_ptr s = NewS1(2);
			s->base[1] = SQL_BLOB;
			s->base[2] = bytes;
			return MAKE_SEQ(s);
		}
		default: {
			s1_ptr s = NewS1(1);
			s->base[1] = SQL_NULL_TAG;
			return MAKE_SEQ(s);
		}
	}
}

static object column_names(sqlite3_stmt *stmt)
{
	int i, n = sqlite3_column_count(stmt);
	s1_ptr s = NewS1(n);
	for (i = 1; i <= n; i++) {
		const char *name = sqlite3_column_name(stmt, i - 1);
		if (name == NULL)
			SpaceMessage();
		s->base[i] = string_object(name);
	}
	return MAKE_SEQ(s);
}

/* The row that stmt is at: a sequence, or a map of the columns' names. *names
   is 0 at first, and then shared by the rows; the caller lets go of it. */
static object row_object(sqlite3_stmt *stmt, int as_map, object *names)
{
	int i, n = sqlite3_data_count(stmt);
	if (as_map) {
		map_ptr m = neu_map_new(n);
		if (*names == 0)
			*names = column_names(stmt);
		for (i = 1; i <= n; i++)
			neu_map_put(&m, SEQ_PTR(*names)->base[i], column_value(stmt, i - 1));
		return MAKE_MAP(m);
	}
	else {
		s1_ptr s = NewS1(n);
		for (i = 1; i <= n; i++)
			s->base[i] = column_value(stmt, i - 1);
		return MAKE_SEQ(s);
	}
}

/**************/
/* Statements */
/**************/

/* How many rows were changed since the count was before. A statement that
   changes no rows leaves sqlite3_changes() as it was. */
static sqlite3_int64 rows_changed(sqlite3 *db, sqlite3_int64 before)
{
	return sqlite3_total_changes64(db) == before ? 0 : sqlite3_changes64(db);
}

/* Run stmt to its end, passing over any rows, and add the rows it changed to
   *changed. Returns 0, or an error. */
static object run(sqlite3_stmt *stmt, sqlite3_int64 *changed)
{
	sqlite3 *db = sqlite3_db_handle(stmt);
	sqlite3_int64 before = sqlite3_total_changes64(db);
	object error = 0;
	int status;
	while ((status = sqlite3_step(stmt)) == SQLITE_ROW)
		;
	if (status != SQLITE_DONE)
		error = db_error(db);
	else
		*changed += rows_changed(db, before);
	sqlite3_reset(stmt);
	return error;
}

/* The rows of stmt, up to limit unless that is NO_LIMIT; or an error */
static object all_rows(sqlite3_stmt *stmt, int as_map, intptr_t limit)
{
	object *rows = NULL, names = 0, result;
	size_t i, count = 0, size = 0;
	int status = SQLITE_DONE;

	while ((limit == NO_LIMIT || count < (size_t)limit)
			&& (status = sqlite3_step(stmt)) == SQLITE_ROW) {
		if (count == size) {
			size = size == 0 ? 16 : size * 2;
			rows = (object *)(rows == NULL ? EMalloc(size * sizeof(object))
				: ERealloc((char *)rows, size * sizeof(object)));
		}
		rows[count++] = row_object(stmt, as_map, &names);
	}
	if (status != SQLITE_DONE && status != SQLITE_ROW) {
		result = db_error(sqlite3_db_handle(stmt));
		for (i = 0; i < count; i++)
			DeRef(rows[i]);
	}
	else {
		s1_ptr s = NewS1((intptr_t)count);
		if (count > 0)
			memcpy(s->base + 1, rows, count * sizeof(object));
		result = MAKE_SEQ(s);
	}
	if (names != 0)
		DeRefDS(names);
	if (rows != NULL)
		EFree((char *)rows);
	sqlite3_reset(stmt);
	return result;
}

/* Prepare the only statement in sql. On an error returns NULL and sets *error. */
static sqlite3_stmt *prepare_one(sqlite3 *db, const char *sql, unsigned flags, object *error)
{
	sqlite3_stmt *stmt = NULL, *more = NULL;
	const char *rest = sql;
	/* a comment or a semicolon alone is no statement */
	while (stmt == NULL && *rest != '\0') {
		const char *part = rest;
		if (sqlite3_prepare_v3(db, part, -1, flags, &stmt, &rest) != SQLITE_OK) {
			*error = sql_error(db, sql, part);
			return NULL;
		}
	}
	if (stmt == NULL) {
		*error = new_error(SQLITE_MISUSE, sqlite3_mprintf("there is no statement in the SQL"));
		return NULL;
	}
	while (more == NULL && *rest != '\0') {
		if (sqlite3_prepare_v3(db, rest, -1, 0, &more, &rest) != SQLITE_OK || more != NULL) {
			sqlite3_finalize(more);
			sqlite3_finalize(stmt);
			*error = new_error(SQLITE_MISUSE, sqlite3_mprintf("the SQL has more than one statement"));
			return NULL;
		}
	}
	return stmt;
}

static object do_open(object name, object mode)
{
	static const int flags[] = {
		SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, SQLITE_OPEN_READWRITE, SQLITE_OPEN_READONLY
	};
	object error = 0;
	sqlite3 *db = NULL;
	char *file;
	intptr_t m, number;
	int status;

	if (!int_value(mode, &m) || m < 1 || m > 3)
		RTFatal("sqlite_open: the mode is not SQL_CREATE, SQL_EXISTING or SQL_READ_ONLY");
	file = get_string(name, "the file name", &error);
	if (file == NULL)
		return error;
	/* SQLite would make a temporary database, and the data would be gone */
	if (file[0] == '\0') {
		sqlite3_free(file);
		return new_error(SQLITE_CANTOPEN, sqlite3_mprintf("the file name is empty"));
	}
	status = sqlite3_open_v2(file, &db, flags[m - 1] | SQLITE_OPEN_EXRESCODE, NULL);
	if (status == SQLITE_OK) {
		sqlite3_busy_timeout(db, 5000);
		/* SQLite reads the file only when it has to: find out now if it is no
		   database */
		status = sqlite3_exec(db, "pragma schema_version", NULL, NULL, NULL);
	}
	if (status != SQLITE_OK) {
		error = new_error(status, sqlite3_mprintf("cannot open %s: %s", file,
			db != NULL ? sqlite3_errmsg(db) : sqlite3_errstr(status)));
		sqlite3_close(db);
		sqlite3_free(file);
		return error;
	}
	sqlite3_free(file);
	number = add_item(db, NULL);
	if (number == 0) {
		sqlite3_close(db);
		return new_error(SQLITE_NOMEM, sqlite3_mprintf("too many databases and statements are open"));
	}
	return MAKE_INT(number);
}

static void do_close(item *it)
{
	int i;
	sqlite3 *db = it->db;
	for (i = 0; i < items_size; i++) {
		if (items[i].number != 0 && items[i].db == db && items[i].stmt != NULL)
			drop_statement(&items[i]);
	}
	it->number = 0;
	sqlite3_close(db);
}

/* Any number of statements; with parameters, only one */
static object do_exec(sqlite3 *db, object sql, object params)
{
	object error = 0;
	sqlite3_int64 changed = 0;
	sqlite3_stmt *stmt;
	char *text = get_string(sql, "the SQL", &error);
	const char *rest = text;

	if (text == NULL)
		return error;
	if (IS_MAP(params) || !IS_SEQUENCE(params) || SEQ_PTR_U(params)->length > 0) {
		stmt = prepare_one(db, text, 0, &error);
		if (stmt != NULL) {
			error = bind_all(stmt, params);
			if (error == 0)
				error = run(stmt, &changed);
			sqlite3_finalize(stmt);
		}
	}
	else {
		while (error == 0 && *rest != '\0') {
			const char *part = rest;
			if (sqlite3_prepare_v2(db, part, -1, &stmt, &rest) != SQLITE_OK)
				error = sql_error(db, text, part);
			else if (stmt != NULL) {
				error = bind_all(stmt, params);
				if (error == 0)
					error = run(stmt, &changed);
				sqlite3_finalize(stmt);
			}
		}
	}
	sqlite3_free(text);
	return error != 0 ? error : MAKE_INT((intptr_t)changed);
}

static object do_query(sqlite3 *db, object sql, object params, int as_map, intptr_t limit)
{
	object result = 0;
	sqlite3_stmt *stmt;
	char *text = get_string(sql, "the SQL", &result);

	if (text == NULL)
		return result;
	stmt = prepare_one(db, text, 0, &result);
	if (stmt != NULL) {
		result = bind_all(stmt, params);
		if (result == 0)
			result = all_rows(stmt, as_map, limit);
		sqlite3_finalize(stmt);
	}
	sqlite3_free(text);
	return result;
}

static object do_prepare(sqlite3 *db, object sql)
{
	object error = 0;
	intptr_t number;
	sqlite3_stmt *stmt;
	char *text = get_string(sql, "the SQL", &error);

	if (text == NULL)
		return error;
	stmt = prepare_one(db, text, SQLITE_PREPARE_PERSISTENT, &error);
	sqlite3_free(text);
	if (stmt == NULL)
		return error;
	number = add_item(db, stmt);
	if (number == 0) {
		sqlite3_finalize(stmt);
		return new_error(SQLITE_NOMEM, sqlite3_mprintf("too many databases and statements are open"));
	}
	return MAKE_INT(number);
}

/* Start again, with these values. Returns 0, or an error. */
static object restart(item *it, object params)
{
	sqlite3_reset(it->stmt);
	it->done = 0;
	forget_names(it);
	return bind_all(it->stmt, params);
}

/* The next row, 0 after the last one, or an error */
static object do_next(item *it, int as_map)
{
	int status;
	object error;
	if (it->done)
		return ATOM_0;
	status = sqlite3_step(it->stmt);
	if (status == SQLITE_ROW)
		return row_object(it->stmt, as_map, &it->names);
	/* SQLite would start again at the next step */
	it->done = 1;
	error = status == SQLITE_DONE ? ATOM_0 : db_error(it->db);
	/* this lets go of the locks on the file */
	sqlite3_reset(it->stmt);
	return error;
}

/* machine_func(M_SQLITE, {what, arguments}) */
object neu_sqlite(object x)
{
	static const int arguments[] = {0, 2, 1, 3, 5, 2, 1, 2, 2, 2, 4, 1, 1, 1, 1, 2, 0};
	object_ptr a;
	object error;
	item *it;
	intptr_t what, limit;

	if (!IS_SEQUENCE(x) || SEQ_PTR_U(x)->length < 1
			|| !int_value(SEQ_PTR_U(x)->base[1], &what)
			|| what < DO_OPEN || what > DO_VERSION
			|| SEQ_PTR_U(x)->length != arguments[what] + 1)
		RTFatal("sqlite: unknown request");
	a = SEQ_PTR_U(x)->base + 1;     /* a[1] is the first argument */

	switch (what) {
		case DO_OPEN:
			return do_open(a[1], a[2]);

		case DO_CLOSE:
			do_close(find_item("sqlite_close", a[1], 0));
			return ATOM_0;

		case DO_EXEC:
			return do_exec(find_item("sqlite_exec", a[1], 0)->db, a[2], a[3]);

		case DO_QUERY:
			it = find_item("sqlite_query", a[1], 0);
			if (!int_value(a[5], &limit) || limit < 0)
				limit = NO_LIMIT;
			return do_query(it->db, a[2], a[3], a[4] != ATOM_0, limit);

		case DO_PREPARE:
			return do_prepare(find_item("sqlite_prepare", a[1], 0)->db, a[2]);

		case DO_FINALIZE:
			drop_statement(find_item("sqlite_finalize", a[1], 1));
			return ATOM_0;

		case DO_BIND:
			error = restart(find_item("sqlite_bind", a[1], 1), a[2]);
			return error;       /* 0 if there is none */

		case DO_NEXT:
			return do_next(find_item("sqlite_next", a[1], 1), a[2] != ATOM_0);

		case DO_RUN: {
			sqlite3_int64 changed = 0;
			it = find_item("sqlite_run", a[1], 1);
			error = restart(it, a[2]);
			if (error == 0)
				error = run(it->stmt, &changed);
			it->done = 1;
			return error != 0 ? error : MAKE_INT((intptr_t)changed);
		}

		case DO_ALL:
			it = find_item("sqlite_all", a[1], 1);
			if (!int_value(a[4], &limit) || limit < 0)
				limit = NO_LIMIT;
			error = restart(it, a[2]);
			if (error == 0)
				error = all_rows(it->stmt, a[3] != ATOM_0, limit);
			it->done = 1;
			return error;       /* or the rows */

		case DO_COLUMNS:
			return column_names(find_item("sqlite_columns", a[1], 1)->stmt);

		case DO_LAST_ID: {
			sqlite3_int64 id = sqlite3_last_insert_rowid(find_item("sqlite_last_id", a[1], 0)->db);
			if (id >= (sqlite3_int64)MININT && id <= (sqlite3_int64)MAXINT)
				return MAKE_INT((intptr_t)id);
			return NewDouble((eudouble)id);
		}

		case DO_CHANGES:
			return MAKE_INT((intptr_t)sqlite3_changes64(find_item("sqlite_changes", a[1], 0)->db));

		case DO_IN_TRANSACTION:
			return MAKE_INT(!sqlite3_get_autocommit(find_item("sqlite_in_transaction", a[1], 0)->db));

		case DO_TIMEOUT: {
			intptr_t ms;
			it = find_item("sqlite_timeout", a[1], 0);
			if (!int_value(a[2], &ms) || ms < 0 || ms > INT32_MAX)
				RTFatal("sqlite_timeout: the time is negative or too long");
			sqlite3_busy_timeout(it->db, (int)ms);
			return ATOM_0;
		}

		default:
			return string_object(sqlite3_libversion());
	}
}
