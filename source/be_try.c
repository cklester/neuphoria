/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                       ERRORS THAT A CATCH CAN GET                         */
/*                                                                           */
/*****************************************************************************/
/*
 * What the interpreter and translated programs have in common: making the map
 * that a catch gets, from throw() or from a run-time error.
 *
 * How an error gets to its catch is in be_execute.c for the interpreter and in
 * be_unwind.c for translated programs. Each has can_catch(), go_to_catch() and
 * call_stack_maps().
 */

#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "alldefs.h"
#include "be_alloc.h"
#include "be_machine.h"
#include "be_map.h"
#include "be_routine.h"
#include "be_runtime.h"
#include "be_try.h"
#include "be_unicode.h"

static object key(int which)
/* a name in the map of an error. They are made once: that is faster. */
{
	static const char *names[] = {"routine", "file", "line", "message", "value", "stack"};
	static object keys[6] = {NOVALUE, NOVALUE, NOVALUE, NOVALUE, NOVALUE, NOVALUE};

	if (keys[which] == NOVALUE)
		keys[which] = NewString((char *)names[which]);
	RefDS(keys[which]);
	return keys[which];
}

object call_map(object routine, object file, object line)
/* One entry of the "stack" of an error. Takes over the references. */
{
	s1_ptr pair = NewS1(6);
	object pairs, entry;

	pair->base[1] = key(0);
	pair->base[2] = routine;
	pair->base[3] = key(1);
	pair->base[4] = file;
	pair->base[5] = key(2);
	pair->base[6] = line;
	pairs = MAKE_SEQ(pair);
	entry = MapLiteral(pairs);
	DeRef(pairs);
	return entry;
}

static object error_map(object message, object value, int skip_routines)
{
	object stack = call_stack_maps(skip_routines), pairs, error;
	s1_ptr pair = NewS1(12);
	int i;

	pair->base[1] = key(3);
	pair->base[2] = message;
	pair->base[3] = key(4);
	pair->base[4] = value;
	for (i = 0; i < 3; i++) {
		object name = key(i);

		pair->base[5 + 2 * i] = name;
		if (SEQ_PTR_U(stack)->length > 0)
			pair->base[6 + 2 * i] = MapFind(SEQ_PTR_U(stack)->base[1], name, ATOM_0);
		else
			pair->base[6 + 2 * i] = ATOM_0;
	}
	pair->base[11] = key(5);
	pair->base[12] = stack;
	pairs = MAKE_SEQ(pair);
	error = MapLiteral(pairs);
	DeRef(pairs);
	return error;
}

void raise_error(object message, object value, int skip_routines)
/* Only if can_catch(). Takes over the references, and does not return. */
{
	go_to_catch(error_map(message, value, skip_routines));
}

void catch_error_va(char *msg, va_list ap)
/* Returns if there is nothing to catch the error */
{
	char buff[1000];
	object message;

	if (!can_catch())
		return;
	vsnprintf(buff, sizeof buff, msg, ap);
	message = NewString(buff);
	Ref(message);
	raise_error(message, message, 0);
}

static int is_text(object x)
{
	intptr_t i;

	if (!IS_SEQUENCE(x) || SEQ_PTR_U(x)->length == 0)
		return FALSE;
	for (i = 1; i <= SEQ_PTR_U(x)->length; i++) {
		object c = SEQ_PTR_U(x)->base[i];
		if (!IS_ATOM_INT(c) || c < 9 || c > 0x10FFFF)
			return FALSE;
	}
	return TRUE;
}

char *describe(object value, char *text, int size)
/* what a value is, in a few words */
{
	intptr_t i, len;

	if (value == NOVALUE)
		snprintf(text, size, "without a value");
	else if (IS_ATOM_INT(value))
		snprintf(text, size, "%lld", (long long)value);
	else if (IS_ATOM_DBL(value))
		snprintf(text, size, "%.10g", (double)DBL_PTR(value)->dbl);
	else if (IS_MAP(value))
		snprintf(text, size, "a map");
	else if (IS_ROUTINE(value))
		snprintf(text, size, "the routine %s", ROUTINE_PTR(value)->name);
	else {
		len = SEQ_LEN(value);
		for (i = 1; i <= len && i <= 60 && i < size - 2; i++) {
			object c = SEQ_PTR_U(value)->base[i];
			if (!IS_ATOM_INT(c) || c < ' ' || c > 255 || c == 127)
				break;
			text[i] = (char)c;
		}
		if (len > 0 && i > len) {
			text[0] = '"';
			text[i] = '"';
			text[i + 1] = 0;
		}
		else
			snprintf(text, size, "a sequence of length %lld", (long long)len);
	}
	return text;
}

const char *why_not_string(object value)
/* which element of a list keeps it from being a string */
{
	static char msg[160];
	char what[60];
	s1_ptr s;
	intptr_t i;

	if (!IS_SEQUENCE(value))
		return "";
	s = SEQ_PTR_U(value);
	for (i = 1; i <= s->length && (uintptr_t)s->base[i] <= MAX_CODE_POINT; i++)
		;
	if (i > s->length)
		return "";
	describe(s->base[i], what, sizeof what);
	snprintf(msg, sizeof msg, "a string holds only characters, and element %lld is %s",
		(long long)i, what);
	return msg;
}

static object map_field(object map, char *name)
/* the value, or NOVALUE */
{
	object key = NewString(name), value = MapFind(map, key, NOVALUE);

	DeRef(key);
	return value;
}

static void add_places(char *text, int size, object stack)
/* where an error that was caught before happened, after its message */
{
	intptr_t i, len;
	int used = strlen(text);

	if (!IS_SEQUENCE(stack) || (len = SEQ_LEN(stack)) == 0)
		return;
	used += snprintf(text + used, size - used, "\nIt happened at:");
	for (i = 1; i <= len && i <= 10 && used < size - 1; i++) {
		object call = SEQ_PTR_U(stack)->base[i], file, line, routine;
		char name[300], in[100], number[30] = "", *base, *p;

		if (!IS_MAP(call))
			break;
		file = map_field(call, "file");
		line = map_field(call, "line");
		routine = map_field(call, "routine");
		if (is_text(file) && is_text(routine)) {
			MakeCString(name, file, sizeof name);
			for (base = p = name; *p; p++)
				if (*p == '/' || *p == '\\')
					base = p + 1;
			MakeCString(in, routine, sizeof in);
			if (IS_ATOM_INT(line) && line > 0) /* (a translated program does not always know it) */
				snprintf(number, sizeof number, ":%lld", (long long)line);
			used += snprintf(text + used, size - used, "\n    %s%s in %s%s", base, number, in,
				in[0] == '<' ? "" : "()");
		}
		DeRef(file);
		DeRef(line);
		DeRef(routine);
	}
}

void throw_value(object value)
/* throw(value) */
{
	object message = NOVALUE, places = NOVALUE, field;
	char buff[3000];

	if (IS_MAP(value)) {
		message = map_field(value, "message");
		field = map_field(value, "stack");
		if (field != NOVALUE && message != NOVALUE && can_catch()) {
			/* an error that was caught before: it stays as it is */
			DeRef(field);
			DeRef(message);
			Ref(value);
			go_to_catch(value);
		}
		places = field;
		if (!is_text(message)) {
			DeRef(message);
			message = NOVALUE;
		}
	}
	else if (is_text(value)) {
		message = value;
		Ref(message);
	}
	if (message == NOVALUE) {
		if (IS_ATOM_INT(value))
			snprintf(buff, sizeof buff, "throw(%lld)", (long long)value);
		else if (IS_ATOM_DBL(value))
			snprintf(buff, sizeof buff, "throw(%.10g)", (double)DBL_PTR(value)->dbl);
		else
			snprintf(buff, sizeof buff, "throw() of a %s without a message", kind_of(value));
		message = NewString(buff);
	}
	if (can_catch()) {
		Ref(value);
		raise_error(message, value, 0);
	}
	MakeCString(buff, message, 1000);
	if (places != NOVALUE)
		add_places(buff, sizeof buff, places);
	RTFatal("%s", buff);
}

intptr_t c_level = 0;

#ifdef ERUNTIME

/* A program without a try has no hooks, and be_unwind.c is not linked in. */
struct try_hooks *try_hooks = NULL;
static intptr_t c_levels = 0;
int thrown_line = 0;

intptr_t enter_c_level(void)
/* C code calls the program: returns the level to go back to after that */
{
	intptr_t outer = c_level;

	c_level = ++c_levels;
	return outer;
}

int can_catch(void)
/* Would a catch get an error that happens now? */
{
	return try_hooks != NULL && !gameover && try_hooks->can_catch();
}

void go_to_catch(object error)
{
	try_hooks->go_to_catch(error);
}

object call_stack_maps(int skip_routines)
{
	return try_hooks->call_stack_maps(skip_routines);
}

/* The rest is what the C code of a program that is translated with checks calls
   when something is wrong, or may be. */

void NotSet(char *name)
{
	RTFatal("variable %s has not been assigned a value", name);
}

void WrongType(object_ptr var, int type, char *name)
/* The value that the variable had before is gone, so it gets a plain one of its
   type: what follows the catch may count on the type. */
{
	object value = *var;
	char what[100], message[460];

	describe(value, what, sizeof what);
	{
		const char *why = type == 't' ? why_not_string(value) : "";
		snprintf(message, sizeof message, "%s%stype_check failure, %s is %s", why,
			*why ? "\n" : "", name, what);
	}
	if (type == 's')
		*var = MAKE_SEQ(NewS1(0));
	else if (type == 't')
		*var = NewString("");
	else if (type == 'm') {
		object pairs = MAKE_SEQ(NewS1(0));
		*var = MapLiteral(pairs);
		DeRef(pairs);
	}
	else
		*var = ATOM_0; /* (there is no plain routine) */
	DeRef(value);
	RTFatal("%s", message);
}

void CheckInteger(object_ptr var, char *name)
/* It is not an integer, but it can be a double with the value of one. */
{
	if (IS_ATOM_DBL(*var)) {
		d_ptr number = DBL_PTR(*var);
		eudouble value = number->dbl;

		if (value == EUFLOOR(value) && value < MAXINT_DBL_PLUS1 && value >= (eudouble)MININT) {
			if (number->cleanup == 0) {
				DeRef(*var);
				*var = MAKE_INT((object)value);
			}
			return;
		}
	}
	WrongType(var, 'i', name);
}

void BadComparison(object a, object b)
/* a comparison of which the result is not a number */
{
	if (IS_SEQUENCE(a) && IS_SEQUENCE(b) && SEQ_LEN(a) != SEQ_LEN(b))
		RTFatal("sequence lengths are not the same (%ld != %ld)\n"
			"This compares element by element. To ask whether two values are the same, use ==, "
			"and to ask which comes first, compare(a, b)",
			(long)SEQ_LEN(a), (long)SEQ_LEN(b));
	RTFatal("a condition must be a number, not a list, a map or a routine. To ask whether two values are the same, use ==");
}

intptr_t routine_count(void)
/* how many routines the program has */
{
	static intptr_t count = -1;

	if (count < 0)
		for (count = 0; rt00[count].seq_num != 999999999; count++)
			;
	return count;
}

void CheckPoke(object values)
/* before a poke() of a sequence */
{
	s1_ptr s;
	intptr_t i;

	if (IS_ATOM(values))
		return;
	if (!IS_SEQUENCE(values))
		RTFatal("sequence to be poked must only contain atoms");
	s = SEQ_PTR_U(values);
	for (i = 1; i <= s->length; i++)
		if (!IS_ATOM(s->base[i]))
			RTFatal("sequence to be poked must only contain atoms");
}

void CheckDeleteRoutine(object id)
/* before delete_routine() */
{
	intptr_t r = routine_number("delete_routine", id);

	if (r < 0 || r >= routine_count())
		RTFatal("invalid routine id");
	if (!rt00[r].is_proc)
		RTFatal("Expected a routine_id of a procedure.  Not that of a function (%s).", rt00[r].name);
	if (rt00[r].num_args != 1)
		RTFatal("Expected a routine_id of a procedure which takes only one argument, not %s which takes %d.",
			rt00[r].name, (int)rt00[r].num_args);
}

void CheckPeek(object what)
/* before a peek() of a sequence: {address, count} */
{
	if (IS_ATOM(what))
		return;
	if (!IS_SEQUENCE(what) || SEQ_PTR_U(what)->length != 2)
		RTFatal("argument to peek() must be an atom or a 2-element sequence");
	if ((intptr_t)get_pos_int("peek", SEQ_PTR_U(what)->base[2]) < 0)
		RTFatal("number of bytes to peek is less than 0");
}

void CheckCall(object id, object args, int is_proc)
/* before call_proc() or call_func() */
{
	intptr_t r;

	r = routine_number("call_proc/call_func", id);
	if (r < 0 || r >= routine_count())
		RTFatal("invalid routine id");
	if (rt00[r].is_proc && !is_proc)
		RTFatal("%s() does not return a value", rt00[r].name);
	if (!rt00[r].is_proc && is_proc)
		RTFatal("the value returned by %s() must be assigned or used", rt00[r].name);
	if (!IS_SEQUENCE(args))
		RTFatal("argument list must be a sequence");
	if (SEQ_LEN(args) != rt00[r].num_args)
		RTFatal("call to %s() via routine-id should pass %d argument%s, not %d", rt00[r].name,
			(int)rt00[r].num_args, rt00[r].num_args == 1 ? "" : "s", (int)SEQ_LEN(args));
}

static void check_subscript(object s, object i, int writing)
/* A translated program is about to use s[i]. Returns if that is all right. */
{
	intptr_t at, length;

	if (IS_MAP(s))
		return;
	if (!IS_SEQUENCE(s))
		RTFatal("attempt to subscript %s\n(%s it)", IS_ROUTINE(s) ? "a routine" : "an atom",
			writing ? "assigning to" : "reading from");
	if (!IS_ATOM(i))
		RTFatal(writing ? "subscript must be an atom\n(assigning to subscript of a sequence)"
		                : "subscript must be an atom\n(reading an element of a sequence: only a map or a record has fields)");
	length = SEQ_LEN(s);
	at = IS_ATOM_INT(i) ? i : (intptr_t)DBL_PTR(i)->dbl;
	if (at >= 1 && at <= length)
		return;
	if (IS_ATOM_INT(i))
		RTFatal("subscript value %lld is out of bounds, %s a sequence of length %lld", (long long)i,
			writing ? "assigning to" : "reading from", (long long)length);
	RTFatal("subscript value %.10g is out of bounds, %s a sequence of length %lld", (double)DBL_PTR(i)->dbl,
		writing ? "assigning to" : "reading from", (long long)length);
}

void CheckReading(object s, object i)
{
	check_subscript(s, i, FALSE);
}

void CheckWriting(object s, object i)
{
	check_subscript(s, i, TRUE);
}

uint64_t PokeValue(object x, int size)
{
	eudouble d;

	if (!IS_ATOM(x))
		RTFatal("sequence to be poked must only contain atoms");
	d = DBL_PTR(x)->dbl;
	if (size > 1 && (d < MIN_LONGLONG_DBL || d > MAX_LONGLONG_DBL))
		RTFatal("poke%d is limited to 64-bit numbers", size);
	return eu_dbl_to_u64(d);
}

void ThrowAt(object value, int line)
{
	thrown_line = line;
	throw_value(value);
}

#endif
