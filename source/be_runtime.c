/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                            Run-time Routines                              */
/*                                                                           */
/*****************************************************************************/

/******************/
/* Included files */
/******************/
#define _SVID_SOURCE             /* See feature_test_macros(7) */
#define _LARGE_FILE_API
#define _LARGEFILE64_SOURCE
#include <stdint.h>
#if defined(_WIN32) && INTPTR_MAX == INT64_MAX
// MSVCRT doesn't handle long double output correctly
#define __USE_MINGW_ANSI_STDIO 1
#endif
#include <stdio.h>

#include <stdarg.h>
#include <stdlib.h>
#include <math.h>
#include <time.h>
#include <ctype.h>
#include <inttypes.h>

#ifdef __unix
#  include <unistd.h>
#  include <termios.h>
#  include <time.h>
#  include <sys/ioctl.h>
#  include <sys/select.h>
#  include <sys/types.h>
#  include <sys/wait.h>
#  include <dlfcn.h>
#else
#  include <io.h>
#  if !defined(EMINGW)
#    include <bios.h>
#  endif
#  if !defined(EMINGW)
#    include <graph.h>
#  endif
#  include <direct.h>
#  include <process.h>
#  include <conio.h>
#endif

#include <string.h>
#include <errno.h>
#ifdef _WIN32
	/* Ensure we set this to 0x400 whether or not it is set. */
	#include <windows.h>
	#ifndef _WIN32_IE
		#define _WIN32_IE WINVER
	#endif
	#include <commctrl.h>
#endif


#include "alldefs.h"
#include "be_alloc.h"
#include "be_runtime.h"
#include "be_places.h"
#include "be_machine.h"
#include "be_inline.h"
#include "be_w.h"
#include "be_callc.h"
#include "be_task.h"
#include "be_map.h"
#include "be_routine.h"
#include "be_try.h"
#include "be_unicode.h"

#ifndef ERUNTIME
#include "be_rterror.h"
#include "be_coverage.h"
#include "be_execute.h"
#include "be_symtab.h"
#endif



/******************/
/* Local defines  */
/******************/
#define IsDigit(x) ((x) >= '0' && (x) <= '9')

#define NUM_SIZE 30     /* enough space to print a number */
#define LOCAL_SPACE 100 /* some local space */

/* convert atom to char. *must avoid side effects in elem* */

#define CONTROL_Z 26
#define CR 13
#define LF 10
#define BS 8

/**********************/
/* Imported variables */
/**********************/
extern int Argc;
extern char **Argv;

/**********************/
/* Exported variables */
/**********************/
char *file_name_entered = "";
int warning_count = 0;
char **warning_list;
int crash_count = 0; /* number of crashes so far */
int clocks_per_sec;
int clk_tck;
int gameover = FALSE;           /* Are we shutting down? */
int insert_pos;
IFILE TempErrFile;
char *TempErrName; // "ex.err" - but must be on the heap
char *TempWarningName;
int display_warnings;
double eustart_time;

/**********************/
/* Declared Functions */
/**********************/

object add(object a, object b);

struct op_info optable[MAX_OPCODE+1] = {
{x, x}, /* no 0th element */
{less, Dless},
{greatereq, Dgreatereq},
{equals, Dequals},
{noteq, Dnoteq},
{lesseq, Dlesseq},
{greater, Dgreater},
{not, Dnot},
{and, Dand},
{or, Dor},
/* 10 */ {minus, Dminus},
{add, Dadd},
{uminus, Duminus},
{multiply, Dmultiply},
{divide, Ddivide},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 20 */ {x, x},
{x, x},
{x, x},
{x, x},
{or_bits, Dor_bits},
{x, x},
{xor_bits, Dxor_bits},
{x, x},
{x, x},
{x, x},
/* 30 */ {x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 40 */ {x, x},
{e_sqrt, De_sqrt},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 50 */ {x, x},
{not_bits, Dnot_bits},
{x, x},
{x, x},
{x, x},
{x, x},
{and_bits, Dand_bits},
{x, x},
{x, x},
{x, x},
/* 60 */ {x, x},
{x, x},
{Random, DRandom},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 70 */ {x, x},
{eremainder, Dremainder},
{power, Dpower},
{e_arctan, De_arctan},
{e_log, De_log},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 80 */ {e_sin, De_sin},
{e_cos, De_cos},
{e_tan, De_tan},
{e_floor, De_floor},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 90 */ {x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 100 */ {x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 110 */ {x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 120 */ {x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
  /* 130 */ {x, x},
			// two removed
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},/* 140 */ 
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},/* 150 */
{x, x},
{xor, Dxor},
{x, x},
{x, x}, 
{x, x},  // platform - never actually emitted
{x, x}, 
{x, x}, 
{x, x}, 
{x, x}, 
{x, x},/* 160 */
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},     // 166: SEQUENCE_COPY
{x, x},
{x, x},
{x, x},
{x, x}, /* 170 */
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 180 */{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/* 190 */{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
/*200*/{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},
{x, x},/*210*/
{x, x}
};

int TraceOn = FALSE;
object *rhs_slice_target;
s1_ptr *assign_slice_seq;
static struct file_info first_user_files[40];
struct file_info *user_file = first_user_files;
int max_user_file = 40;
int32_t seed1, seed2;  /* current value of first and second random generators */
int rand_was_set = FALSE;   /* TRUE if user has called set_rand() */
int con_was_opened = FALSE; /* TRUE if CON device was ever opened */
int current_screen = MAIN_SCREEN;

int EuConsole = 0; /* TRUE if EnvVar EUCONS=1. Forces use of alternate console support
                      for euid running on Windows systems that do not support
                      'full screen DOS' mode; eg. Vista.
                   */
char *last_traced_line = NULL;
struct routine_list *rt00;
struct ns_list *rt01;
char ** rt02;

/*******************/
/* Local variables */
/*******************/
static int user_abort = FALSE; /* TRUE if abort() was called by user program */

/**********************/
/* Declared functions */
/**********************/

/*********************/
/* Defined functions */
/*********************/
/* Copies character from one buffer (source) to another (target).
   It copies a maximum of the smaller of 'source_chars' and strlen(source) from source.
   It adds a null character at the end of the copied characters in target but only
   if it can fit it in.

   It returns the number of remaining characters positions in target. If this is
   less than 1 then the target buffer was not big enough to hold the source and
   the target buffer is not terminated with a null character.
*/
int charcopy(char *target, int target_len, char *source, int source_len)
{
	int source_remaining = source_len;
	int target_remaining = target_len;

	while ((source_remaining > 0) && (target_remaining > 0) && (*source != '\0'))
	{
		*target = *source;
		target++;
		source++;
		source_remaining--;
		target_remaining--;
	}

	if (target_remaining > 0)
		*target = '\0';

	return target_remaining;
}


/* essential primitive debug code - might as well leave it in */

IFILE debug_log = NULL;    /* DEBUG log messages */

void debug_msg(char *msg)
// send debug message to debug.log
{
	if (debug_log == NULL) {
		debug_log = iopen("debug.log", "w");
		if (debug_log == NULL) {
			iprintf(stderr, "Couldn't open debug.log\n");
			exit(1);
		}
	}
	iprintf(debug_log, "%s\n", msg);
	iflush(debug_log);
}

void debug_int(int num)
// send an integer to debug.log
{
#define dbg_int_len (40)
	char buff[dbg_int_len];
	snprintf(buff, dbg_int_len, "%d", num);
	buff[dbg_int_len - 1] = 0; // ensure NULL
	debug_msg(buff);
}

void debug_dbl(double num)
// send a double to debug.log
{
#define dbg_dbl_len (40)
	char buff[dbg_dbl_len];
	snprintf(buff, dbg_dbl_len, "%g", num);
	buff[dbg_dbl_len - 1] = 0; // ensure NULL
	debug_msg(buff);
}

#ifdef ERUNTIME
int color_trace = 1;
void MainScreen()
{
}

#endif

#if defined(DOMAIN) && defined(SING) && defined(OVERFLOW) && defined(UNDERFLOW) && defined(TLOSS) && defined(PLOSS)
#undef matherr
#ifdef __unix
int matherr(struct exception *err)
#else
int matherr(struct _exception *err)  // MinGW
#endif
{
	char *msg;

	switch(err->type) {
		case DOMAIN:
			msg = "domain";
			break;
		case SING:
			msg = "singularity";
			break;
		case OVERFLOW:
			msg = "overflow";
			break;
		case UNDERFLOW:
			msg = "underflow";
			break;
		case TLOSS:
		case PLOSS:
			msg = "loss of significance";
			break;
		default:
			msg = "internal";
			break;
	}
	RTFatal("math function %s error", msg);
	return 0;
}
#endif // defined(matherr)

int crash_call_back = FALSE;

void call_crash_routines()
/* call all the routines in the crash list */
{
	int i, r;
	object quit;
	if (crash_count > 0)
		return;
	crash_count++;

	if (TempErrName) EFree(TempErrName);
#define CCR_len (16)
	TempErrName = (char *)EMalloc(CCR_len);
	copy_string(TempErrName, "ex_crash.err", CCR_len);

#ifndef ERUNTIME
	// clear the interpreter call stack
	if ( expr_stack != NULL ) {
		expr_stack[1] = 0;
		expr_top = &expr_stack[2];
	}
	tpc = 0;
#endif

	for (i = crash_routines-1; i >= 0; i--) {
		r = crash_list[i];
		crash_call_back = TRUE;
		quit = (object)general_call_back(
#ifdef ERUNTIME
		   (int)r,
#else
		   (symtab_ptr)e_routine[r],
#endif
		   0, // first and only arg is 0
		   0,0,0,0,0,0,0,0 // other args ignored
		   );
		// keep going?
		if (IS_ATOM_INT(quit)) {
			if (quit != 0)
				break;
		}
		else if (IS_ATOM(quit)) {
			if (DBL_PTR(quit)->dbl != 0.0)
				break;
		}
		else {
			/* SEQUENCE returned */
			break;
		}
	}
}

#ifdef ERUNTIME
/* Where the program is, and the calls that led there, as text */
static char error_place[600];
static char error_calls[20000];

struct place_text {
	size_t used;
	int count;
	int same;         /* how often the last call was there */
	int skipped;
	char last[600];
};

static void add_call(struct place_text *text)
{
	size_t room = sizeof error_calls - text->used;
	char times[40] = "";
	int n;

	if (text->same == 0)
		return;
	if (text->same > 1)
		snprintf(times, sizeof times, " (%d times)", text->same);
	n = snprintf(error_calls + text->used, room, "... called from %s%s\n", text->last, times);
	if (n > 0 && (size_t)n < room)
		text->used += n;
	else {
		error_calls[text->used] = 0;
		text->skipped += text->same;
	}
}

static int describe_place(struct routine_line *place, void *param)
{
	struct place_text *text = (struct place_text *)param;
	char line[600], number[20] = "";

	if (in_crash && text->count == 0 && strcmp(place->routine, "crash") == 0) {
		in_crash = FALSE;
		return 1;
	}
	if (place->line > 0)
		snprintf(number, sizeof number, ":%d", place->line);
	if (place->kind[0] == 0)
		snprintf(line, sizeof line, "%s%s", place->file, number);
	else
		snprintf(line, sizeof line, "%s%s in %s %s()", place->file, number, place->kind, place->routine);
	if (text->count++ == 0)
		snprintf(error_place, sizeof error_place, "%s\n", line);
	else if (text->same > 0 && strcmp(line, text->last) == 0)
		text->same++;
	else {
		add_call(text);
		text->same = 1;
		strcpy(text->last, line);
	}
	return 1;
}

static void describe_places(void)
{
	static struct place_text text;

	/* (if it failed while it did this before, some of it can be there) */
	if (!no_places) {
		memset(&text, 0, sizeof text);
		error_place[0] = error_calls[0] = 0;
		each_place(describe_place, &text);
	}
	add_call(&text);
	if (text.skipped > 0)
		snprintf(error_calls + text.used, sizeof error_calls - text.used,
			"... (skipping %d levels)\n", text.skipped);
}
#endif

#if defined(__unix) || defined(EMINGW)
static void SimpleRTFatal(char *msg, va_list ap) __attribute__ ((noreturn));
#endif

static void SimpleRTFatal(char *msg, va_list ap)

/* Fatal errors for translated code */
{
	va_list aq;
	int quiet = TempErrName != NULL && TempErrName[0] == 0;  /* crash_file("") */
#	ifdef va_copy
		va_copy(aq, ap);
#	else
		/* Syntax error here is on purpose.  We need to handle the case here that
		 * va_copy() is missing differently for each compiler. */
		va_copy(aq, ap);

#	endif

#ifdef ERUNTIME
	if (!quiet)
		describe_places();
#else
	const char *error_place = "", *error_calls = "";
#endif

#ifdef __EMSCRIPTEN__
	if (!quiet) { /* the page shows what comes here: see web/shell.html */
		if (crash_msg == NULL || crash_count > 0) {
			fputs("Run-time error: ", stderr);
			vfprintf(stderr, msg, aq);
		}
		else
			fputs(crash_msg, stderr);
		fputs("\n", stderr);
	}
#else
	if (quiet) {
	}
	else if (crash_msg == NULL || crash_count > 0) {
		screen_output(stderr, "\nFatal run-time error:\n");
		screen_output(stderr, (char *)error_place);
		screen_output_va(stderr, msg, aq);
		screen_output(stderr, "\n");
		screen_output(stderr, (char *)error_calls);
		screen_output(stderr, "\n");
	}
	else {
		screen_output(stderr, crash_msg);
	}
#endif
	va_end(aq);
	if (TempErrFile == NULL && !quiet)
	{
		TempErrFile = iopen(TempErrName, "w");
	}
	if (TempErrFile != NULL) {
		iprintf(TempErrFile, "Fatal run-time error:\n%s", error_place);
		vfprintf(TempErrFile, msg, ap);
		iprintf(TempErrFile, "\n%s", error_calls);

		if (last_traced_line != NULL) {
			if (crash_msg == NULL || crash_count > 0)
				iprintf(stderr, "%s\n", last_traced_line);
			iprintf(TempErrFile, "%s\n", last_traced_line);
		}
		iclose(TempErrFile);
		TempErrFile = NULL;
	}


	call_crash_routines();
	gameover = TRUE;
	Cleanup(1);
}

void RTFatal_va(char *msg, va_list ap)
/* handle run time fatal errors */
{
#ifndef ERUNTIME
	if (Executing)
#endif
	{
		va_list copy;

		va_copy(copy, ap);
		catch_error_va(msg, copy); // goes to a catch, if there is one
		va_end(copy);
#ifndef ERUNTIME
		CleanUpError_va(msg, NULL, ap);
#endif
	}
#ifndef ERUNTIME
	else
#endif
		SimpleRTFatal(msg, ap);
}

void RTFatal(char *msg, ...)
{
	va_list ap;
	va_start(ap, msg);
	RTFatal_va(msg, ap);
	va_end(ap);
}

void InitFiles()
/* initialize user files before executing */
{
	int i;

	user_file[0].fptr = stdin;
	user_file[0].mode = EF_READ;
	user_file[1].fptr = stdout;
	user_file[1].mode = EF_WRITE;
	user_file[2].fptr = stderr;
	user_file[2].mode = EF_WRITE;
	for (i = 0; i < FIRST_USER_FILE; i++) {
		user_file[i].text = 1;
		drop_waiting(&user_file[i], TRUE);
	}
	for (i = FIRST_USER_FILE; i < max_user_file; i++)
		user_file[i].mode = EF_CLOSED;
}

int NumberOpen()
// return a count of the number of open user files
{
	int i, op;

	op = 0;
	for (i = FIRST_USER_FILE; i < max_user_file; i++) {
		if (user_file[i].mode != EF_CLOSED)
			op++;
	}
	return op;
}

#include "be_bytes.h"
#include "be_text.h"

/* packed sequences, handled as they are (defined further on) */
static int packed_append(object_ptr target, object a, object v);
static int packed_concat(object_ptr target, object a, object b);

void Prepend(object_ptr target, object s1, object a)
/* prepend object 'a' onto front of s1 sequence. Caller should
   increment ref count if necessary. */
{
	object_ptr p, q;
	s1_ptr t;
	s1_ptr s1p, new_seq;
	int len, new_len;
	object temp;

	if (!IS_SEQUENCE(s1) && !IS_ATOM(s1))
		RTFatal("a %s cannot be appended to, as if it were a sequence", kind_of(s1));
	if (is_text(s1) && text_prepend(target, s1, a))
		return;
	t = (s1_ptr)*target;
	s1p = SEQ_PTR_U(s1);
	len = s1p->length;
	if ((s1_ptr)s1 == t && s1p->ref == 1 && !IS_WIDENED(s1p)) {
		/* we can to prepend in-place */
		/* Check for room at beginning */
		if (s1p->base >= (object_ptr)(s1p+1)) {
			s1p->length++;
			*(s1p->base) = a;
			s1p->base--;
			return;
		}
		/* OPTIMIZE: check for postfill & copy down */
		/* OPTIMIZE: check for extra room in current allocation? */
		/* OPTIMIZE: Do an _expand() if possible */
	}
	/* make a new sequence */
	new_len = EXTRA_EXPAND(len);
	new_seq = NewS1(new_len);
	new_seq->length = len + 1;
	new_seq->base += new_len - new_seq->length; /* make room at beginning */
	p = new_seq->base+1;
	*p = a;
	q = s1p->base;
	while (TRUE) {  // NOVALUE will be copied
		temp = *(++q);
		*(++p) = temp;
		if (!IS_ATOM_INT(temp)) {
			if (temp == NOVALUE)
				break;
			RefDS(temp);
		}
	}
	ASSIGN_SEQ(target, new_seq);
}

void Append(object_ptr target, object s1, object a)
/* append object 'a' onto the end of s1 sequence. Caller should
   increment ref count if necessary. */
{
	object_ptr p, q;
	s1_ptr t;
	s1_ptr s1p, new_s1p, new_seq;
	long len, new_len;
	object_ptr base, last;
	object temp;

	if (!IS_SEQUENCE(s1) && !IS_ATOM(s1))
		RTFatal("a %s cannot be appended to, as if it were a sequence", kind_of(s1));
	s1p = SEQ_PTR(s1);
	if (IS_PACKED_S1(s1p)) {
		/* the usual case for a text: a character of one byte, and there is room */
		if (PACKED_KIND(s1p) == 1 && (uintptr_t)a < 0x100 && s1 == *target && s1p->ref == 1
			&& s1p->postfill > 0 && TEXT_LIST(s1p) == NULL
			&& (uint64_t)PACKED_LEN(s1p) < PACKED_LEN_MAX) {
			TEXT_DATA(s1p)[PACKED_LEN(s1p)] = (unsigned char)a;
			s1p->postfill--;
			s1p->cleanup = (cleanup_ptr)((uintptr_t)s1p->cleanup + 4); /* length + 1 */
			return;
		}
		if (packed_append(target, s1, a))
			return;
		s1p = SEQ_PTR_U(s1);
	}
	t = (s1_ptr)*target;
	len = s1p->length;

	if ((s1_ptr)s1 == t && s1p->ref == 1 && !(s1p->postfill == 0 && IS_WIDENED(s1p))) {
		/* we can append in-place */
		if (s1p->postfill == 0) {
			/* make some more postfill space */
			new_len = EXTRA_EXPAND(len);
			base = s1p->base;
			/* allow 1*4 for end marker */
			/* base + new_len + 2 could overflow 32-bits??? */
			new_s1p = (s1_ptr)ERealloc((char *)s1p,
							   (char *)(base + new_len + 2) - (char *)s1p);
			new_s1p->base = (object_ptr)new_s1p +
							 ((object_ptr)base - (object_ptr)s1p);
			s1p = new_s1p;
			s1p->postfill = new_len - len;

			*target = MAKE_SEQ(s1p);
		/* OPTIMIZE: we may have more space in the current allocation
		   than we think, due to power of 2 round up etc. Can
		   we find out what we have and increment postfill
		   accordingly? Then we can usually avoid memcopying too much
		   in Realloc. */
		}
		s1p->postfill--;
		s1p->length++;
		last = s1p->base + len + 1;
		*last = a;
		*(last+1) = NOVALUE;  // make a new end marker
		return;
	}
	/* make a new sequence */
	new_len = EXTRA_EXPAND(len);
	new_seq = NewS1(new_len);
	new_seq->length = len + 1;
	new_seq->postfill = new_len - new_seq->length;
	p = new_seq->base;
	q = s1p->base;
	while (TRUE) {  // NOVALUE will be copied
		temp = *(++q);
		*(++p) = temp;
		if (!IS_ATOM_INT(temp)) {
			if (temp == NOVALUE)
				break;
			RefDS(temp);
		}
	}
	*p++ = a;
	*p = NOVALUE; // end marker
	ASSIGN_SEQ(target, new_seq);
}

/* Values that only C code knows of while it works. An error that is caught
   leaves that code at once, and then lets go of them (see go_to_catch()). They
   are only kept while a try is active, and never while the program's own code
   runs, so an error can let go of them all. */
int catching = 0;     /* how many try blocks are active */
int held_count = 0;
static object_ptr held = NULL;
static int held_size = 0;

void Hold(object x)
{
	if (held_count == held_size) {
		int bigger = held_size == 0 ? 64 : 2 * held_size;

		held = held == NULL ? (object_ptr)EMalloc(bigger * sizeof(object))
		                    : (object_ptr)ERealloc((char *)held, bigger * sizeof(object));
		held_size = bigger;
	}
	held[held_count++] = x;
}

void DropHeld(void)
{
	while (held_count > 0) {
		object x = held[--held_count];

		DeRef(x);
	}
}

/* c is a new sequence of n elements, to be filled in by code that can fail */
#define HOLD_RESULT(c, n) do { if (catching) {                               \
	memset((c)->base + 1, 0, (n) * sizeof(object)); Hold(MAKE_SEQ(c)); } } while (0)

/**
 * Adds some room at at for len in seq.  If a has refcount > 1,
 * it makes a copy and derefs a.
 */
s1_ptr Add_internal_space(object a,int at,int len)
{

	s1_ptr new_seq;
	object temp;
	int i;
	int new_len;
	object_ptr p,q;
	s1_ptr seq = SEQ_PTR_U(a);
	int nseq = seq->length;
	if (seq->ref == 1 && !(len >= seq->postfill && IS_WIDENED(seq))) {
		if( len >= seq->postfill ){
			int base_offset;
			new_len = EXTRA_EXPAND(nseq + len);
			base_offset = (object_ptr)seq->base - (object_ptr)seq;
			/* a slice may have left unused places before element 1, so count from the base */
			new_seq = (s1_ptr)ERealloc((char *)seq, (base_offset + new_len + 1) * sizeof(object));
			new_seq->base = (object_ptr)(new_seq) + base_offset;
			seq = new_seq;
			seq->postfill = new_len - (len + nseq) - 1;

		}
		else{
			seq->postfill -= len;
		}
		seq->length += len;
		seq->base[seq->length+1] = NOVALUE;
		q = seq->base + nseq;
		p = seq->base + seq->length;

		new_len = seq->length+1;
		len = nseq+1;
		for( i = nseq - at; i > -1; i-- ){
			*(p--) = *(q--);
			len--;
			new_len--;
		}
		return seq;
	}

	new_seq = NewS1(nseq + len);
	p = new_seq->base;
	q = seq->base;
	for (i=1;i<at;i++) {
		temp = *(++q);
		*(++p) = temp;
		if (!IS_ATOM_INT(temp)) RefDS(temp);
	}
	p += len;
	while (TRUE) {  // NOVALUE will be copied

		temp = *(++q);
		*(++p) = temp;
		if (!IS_ATOM_INT(temp)) {
			if (temp == NOVALUE){
				break;
			}
			RefDS(temp);
		}
		i++;
	}
	DeRefDS( a );
	return new_seq;
}


/**
  * Insert b into, the sequence, a at position pos.  If a has a ref > 1, Insert makes a copy of 
  * a and inserts b into this copy and derefs a.  After that, this modified copy of a is returned. 
  */
object Insert(object a,object b,int pos)
{
	s1_ptr s1 = Add_internal_space(a,pos,1);
	s1->base[pos] = b;
	return MAKE_SEQ(s1);
}

/**
  * Assigns to *target a sequence object which is comprised of the first reqlen-1 elements of s1.
  * If s1->ref == 1 and *target == MAKESEQ(s1), the sequence will be processed in place.
  */
void Head(s1_ptr s1, intptr_t reqlen, object_ptr target)
{
	int i;
	object_ptr op, se;

	if (IS_TEXT_S1(s1)) {
		object part = text_part(s1, 0, reqlen - 1);
		DeRef(*target);
		*target = part;
		return;
	}
	if (s1->ref == 1 && *target == MAKE_SEQ(s1)) {
		// Target is same as source and source only has one reference,
		// so just use the existing allocation rather than create a new sequence.

		// First, dereference all existing elements after the new end position.
		for (op = (s1->base+reqlen), se = s1->base + s1->length + 1; op < se; op++)
			DeRef(*op);

		// Mark the 'end-of-sequence'
		*(s1->base+reqlen) = NOVALUE;

		// Update the post-fill count.
		s1->postfill += (s1->length - reqlen + 1);

		// Adjust the new length.
		s1->length = reqlen-1;
	}
	else {
		// Build a new sequence.
		s1_ptr s2 = NewS1(reqlen-1);
		object temp;

		for (i = 1; i < reqlen; i++) {
			temp = *(s1->base+i);
			*(s2->base+i) = temp;
		  	Ref(temp);
		}

		*(s2->base+reqlen) = NOVALUE;
		ASSIGN_SEQ(target, s2);
	}
}

void Tail(s1_ptr s1, intptr_t start, object_ptr target)
{

	int newlen;
	object_ptr op, se;

	if (IS_TEXT_S1(s1)) {
		object part = text_part(s1, start - 1, PACKED_LEN(s1) - start + 1);
		DeRef(*target);
		*target = part;
		return;
	}

	newlen = s1->length - start + 1;
	if (s1->ref == 1 && MAKE_SEQ(s1) == *target &&
			s1->base + s1->length - (object_ptr)s1 < 8 * ((intptr_t)newlen + 1)) {
		/* The only holder gets the result: as in RHS_Slice(), the sequence can start
		   further on where it is, if that wastes little. So a queue that loses its first
		   element each time is not moved each time. */
		op = s1->base + 1;
		s1->base += start - 1;
		s1->length = newlen;
		for (se = s1->base; op <= se; op++)
			DeRef(*op);
	}
    else {
		s1_ptr s2 = NewS1(newlen);
		object temp;
		object_ptr src = s1->base + start - 1, trg = s2->base;
		while (TRUE) {
			temp = *(++src);
			*(++trg) = temp;
     		if (temp == NOVALUE)
       			break;
			Ref(temp);
	 	}
	 	ASSIGN_SEQ(target, s2);
    }
}

/**
 * Caller must assign assign_slice_seq to be the address of
 * the s1_ptr from which to remove elements.
 * The caller must also check to see if the ultimate target
 * (i.e., where this will ultimately be assigned) is the
 * same as the sequence from which elements are being
 * removed, as well as if the reference count on the
 * target is 1:
 *
 *    in_place = (*obj_ptr) == target && SEQ_PTR(target)->ref == 1
 *
 * Returns the resulting object (no change if in_place == 1).
 */
object Remove_elements(int start, int stop, int in_place )
{
	int n = stop-start+1;
	s1_ptr s1 = *assign_slice_seq;

	if (IS_TEXT_S1(s1)) {
		object rest = text_without(s1, start - 1, stop);
		if (in_place)
			DeRefSP(s1);
		return rest;
	}
	if (in_place) {
		int i;
		object_ptr p = s1->base + start;
		object_ptr q = s1->base + stop + 1;

		for (i=start;i<=stop;i++)
			DeRef( s1->base[i] );

		for( ; i <= s1->length+1; i++ ){
			*(p++) = *(q++);
		}

		s1->postfill += n;
		s1->length -= n;
		return MAKE_SEQ( s1 );
	}
	else {
		s1_ptr s2 = NewS1(s1->length-n);
		int i;
		object temp, *src = s1->base, *trg = s2->base;
		for ( i = 1; i < start; i++) {
			temp = *(++src);
			*(++trg) = temp;
			Ref(temp);
		}
        src = s1->base+stop;
		while (TRUE) {
			temp = *(++src);
			*(++trg) = temp;
			if (!IS_ATOM_INT(temp)) {
		    	if (temp == NOVALUE)
		      		break;
				RefDS(temp);
			}
		}
		return MAKE_SEQ( s2 );
// 		ASSIGN_SEQ(target, s2);
	}
}

void AssignElement(object what, int place, object_ptr target)
{
	s1_ptr s1 = *assign_slice_seq;
	if (UNIQUE(s1) && *target == (object)(*assign_slice_seq))
		{DeRef(*(s1->base+place));}
	else {
		s1_ptr s2 = NewS1(s1->length);
		int i;
		object temp, *src = s1->base, *trg = s2->base;
		for (i=1;i<place;i++) {
			temp = *(++src);
			*(++trg) = temp;
			if (!IS_ATOM_INT(temp))
				RefDS(temp);
		}
		*(++trg) = what;
		src++;
		while (TRUE) {
			temp = *(++src);
			*(++trg) = temp;
			if (!IS_ATOM_INT(temp)) {
		    	if (temp == NOVALUE)
		      		break;
				RefDS(temp);
			}
		}
		ASSIGN_SEQ(target, s2);
	}
}

void Concat(object_ptr target, object a_obj, object b_obj)
/* concatenate a & b, put result in new object c */
/* new object created - no copy needed to avoid circularity */
/* only handles seq & seq and non-seq & non-seq */
/* seq & atom done by append, atom & seq done by prepend */
{
	object_ptr p, q;
	s1_ptr c, a, b;
	long na, nb;
	object temp;

	if (!IS_SEQUENCE(a_obj)) {
		c = NewS1(2);
		/* neither is a sequence */
		*(c->base+1) = a_obj;
		Ref(a_obj);
		*(c->base+2) = b_obj;
		Ref(b_obj);
	}
	else {
		/* both are sequences */
		a = SEQ_PTR(a_obj);
		b = SEQ_PTR(b_obj);
		if (IS_PACKED_S1(a) || IS_PACKED_S1(b)) {
			if (packed_concat(target, a_obj, b_obj))
				return;
			a = SEQ_PTR_U(a_obj);
			b = SEQ_PTR_U(b_obj);
		}
		na = a->length;
		nb = b->length;

		if (a_obj == *target &&
			a->ref == 1 &&
			(a_obj != b_obj || a->postfill >= nb) && /* s &= s: Append() may move what is read here */
			na > ((nb - a->postfill) << 3)) {
			/* try to update in-place */
			int insert;
			object temp;
			q = b->base+1;
			while (nb > 0) {
				insert = (nb <= a->postfill) ? nb : a->postfill;
				p = a->base + 1 + a->length;
				a->postfill -= insert;
				a->length += insert;
				nb -= insert;
				while (--insert >= 0) {
					temp = *q++;
					*p++ = temp;
					Ref(temp);
				}
				*p = NOVALUE; // end marker
				if (nb > 0) {
					Ref(*q);
					Append(target, a_obj, *q);
					a_obj = *target;
					a = SEQ_PTR_U(a_obj);
					nb--;
					q++;
				}
			}
			return;
		}
		c = NewS1(na + nb);
		p = c->base;
		q = a->base;
		while (TRUE) {  // NOVALUE will be copied
			temp = *(++q);
			*(++p) = temp;
			if (!IS_ATOM_INT(temp)) {
				if (temp == NOVALUE)
					break;
				RefDS(temp);
			}
		}
		q = b->base;
		while (TRUE) {  // NOVALUE will be copied
			temp = *(++q);
			*p++ = temp;
			if (!IS_ATOM_INT(temp)) {
				if (temp == NOVALUE)
					break;
				RefDS(temp);
			}
		}
	}

	ASSIGN_SEQ(target, c);
}

void Concat_N(object_ptr target, object_ptr  source, int n)
/* run-time library version for Translator
 * Concatenate n objects (n > 2). This is more efficient
 * than doing multiple calls to Concat() above, since we
 * can allocate space for the final result, and copy all
 * the data just one time.
 */
{
	s1_ptr result;
	object s_obj, temp;
	int i, size;
	object_ptr p, q;

	if (text_results) {
		object items[n];
		for (i = 0; i < n; i++)
			items[i] = source[n - 1 - i];
		if (text_concat_n(target, items, n, 0, 0))
			return;
	}

	/* Compute the total size of all the operands */
	size = 0;
	for (i = 1; i <= n; i++) {
		s_obj = *source++;
		if (!IS_SEQUENCE(s_obj))
			size += 1;
		else
			size += SEQ_PTR_U(s_obj)->length;
	}

	/* Allocate the result sequence */
	result = NewS1(size);

	/* Copy the operands into the result. */
	/* The operands are in reverse order. */
	p = result->base+1;
	for (i = 1; i <= n; i++) {
		s_obj = *(--source);
		if (!IS_SEQUENCE(s_obj)) {
			*p++ = s_obj;
			Ref(s_obj);
		}
		else {
			/* sequence */
			q = SEQ_PTR_U(s_obj)->base;
			while (TRUE) {  // NOVALUE will be copied
				temp = *(++q);
				*p++ = temp;
				if (!IS_ATOM_INT(temp)) {
					if (temp == NOVALUE)
						break;
					RefDS(temp);
				}
			}
			p--;
		}
	}
	ASSIGN_SEQ(target, result);
}

void Concat_Ni(object_ptr target, object_ptr *source, int n)
/* version used by interpreter
 * Concatenate n objects (n > 2). This is more efficient
 * than doing multiple calls to Concat() above, since we
 * can allocate space for the final result, and copy all
 * the data just one time.
 */
{
	s1_ptr result;
	object s_obj, temp;
	int i, size;
	object_ptr p, q;

	if (text_results) {
		object items[n];
		for (i = 0; i < n; i++)
			items[i] = *source[n - 1 - i];
		if (text_concat_n(target, items, n, 0, 0))
			return;
	}

	/* Compute the total size of all the operands */
	size = 0;
	for (i = 1; i <= n; i++) {
		s_obj = **source++;
		if (!IS_SEQUENCE(s_obj))
			size += 1;
		else
			size += SEQ_PTR_U(s_obj)->length;
	}

	/* Allocate the result sequence */
	result = NewS1(size);

	/* Copy the operands into the result. */
	/* The operands are in reverse order. */
	p = result->base+1;
	for (i = 1; i <= n; i++) {
		s_obj = **(--source);
		if (!IS_SEQUENCE(s_obj)) {
			*p++ = s_obj;
			Ref(s_obj);
		}
		else {
			/* sequence */
			q = SEQ_PTR_U(s_obj)->base;
			while (TRUE) {  // NOVALUE will be copied
				temp = *(++q);
				*p++ = temp;
				if (!IS_ATOM_INT(temp)) {
					if (temp == NOVALUE)
						break;
					RefDS(temp);
				}
			}
			p--;
		}
	}

	ASSIGN_SEQ(target, result);
}

/* g[n] = append(g[n], x), without a copy of g[n]

   g[n] is read into a temporary first, so when the list grows, it has two
   holders: the element, and that temporary. Append() would have to copy it, each
   time. But the very next thing that happens is that the result replaces the
   element, and the temporary is let go of. So if nobody else holds the list, it
   can grow where it is.

   OwnPlace() finds the place of the element: OwnPlace(&g, n, x), and for g[n][k],
   OwnPlace(OwnPlace(&g, n, x), k, x). It returns NULL if there must be a copy:
   when the list that the element is in has another holder, or is x itself. (x need
   not have a reference of its own. With g[n] &= g, the list would end up inside
   itself. If x only has one of these lists in it, that list has two holders.) */
object_ptr OwnPlace(object_ptr parent, object subs, object x)
{
	s1_ptr p;

	if (parent == NULL || *parent == x)
		return NULL;
	if (IS_MAP(*parent)) {
		if (MAP_PTR(*parent)->s.ref != 1 || subs == NOVALUE)
			return NULL;
		return neu_map_find(MAP_PTR(*parent), subs);
	}
	if (!IS_SEQUENCE(*parent))
		return NULL;
	p = SEQ_PTR(*parent);
	/* (a packed one has length 0 here) */
	if (!UNIQUE(p) || (uintptr_t)(subs - 1) >= (uintptr_t)p->length)
		return NULL;
	return p->base + subs;
}

/* list is the temporary, and element is what OwnPlace() found. May the list grow
   there? The temporary counts as a holder if owned (in a translated program it may
   only borrow). The answer only holds if the result goes to that element next, and
   the temporary is not used again. */
static int may_grow(object_ptr element, object list, int owned)
{
	s1_ptr s;

	if (element == NULL || *element != list || !IS_SEQUENCE(list))
		return 0;
	s = SEQ_PTR(list);
	/* a list with a delete routine is not changed: it is let go of */
	return s->ref == 1 + owned && (s->cleanup == NULL || IS_PACKED_S1(s) || IS_WIDENED(s));
}

/* While the list grows, the element is its only holder: if there is no memory for
   it, everything is as it was. */
#define GROW_ELEMENT(element, list, owned, target, grow) do {                 \
	object old_target;                                                        \
	if (owned) {                                                              \
		*(list) = ATOM_0;                                                     \
		SEQ_PTR(*(element))->ref--;                                           \
	}                                                                         \
	grow;                                                                     \
	*(list) = *(element);                                                     \
	SEQ_PTR(*(element))->ref += 1 + (owned);                                  \
	old_target = *(target);                                                   \
	*(target) = *(element);                                                   \
	DeRef(old_target); } while (0)

/* As Append(), Prepend() and Concat(), with *list as the sequence to add to */
void AppendElement(object_ptr target, object_ptr list, object a, object_ptr element, int owned)
{
	if (!may_grow(element, *list, owned))
		Append(target, *list, a);
	else
		GROW_ELEMENT(element, list, owned, target, Append(element, *element, a));
}

void PrependElement(object_ptr target, object_ptr list, object a, object_ptr element, int owned)
{
	if (!may_grow(element, *list, owned))
		Prepend(target, *list, a);
	else
		GROW_ELEMENT(element, list, owned, target, Prepend(element, *element, a));
}

void ConcatElement(object_ptr target, object_ptr list, object b, object_ptr element, int owned)
{
	/* (b may be the list: see OwnPlace() for the lists around it) */
	if (b == *list || !IS_SEQUENCE(b) || !may_grow(element, *list, owned))
		Concat(target, *list, b);
	else
		GROW_ELEMENT(element, list, owned, target, Concat(element, *element, b));
}

// used by translator
void RepeatElem(object *addr, object item, int repcount)
/* replicate an object in memory - used by RIGHT_BRACE op */
/* repcount will be at least 10 */
{
	if (IS_DBL_OR_SEQUENCE(item)) {
		(SEQ_PTR(item)->ref) += repcount;
	}
	while (repcount-- > 0) {
		*addr++ = item;
	}
}

object Repeat(object item, object repcount)
/* generate a sequence of <item> repeated <count> times */
{
	object_ptr obj_ptr;

	long count;
	s1_ptr s1;

	if (IS_ATOM_INT(repcount)) {
		count = repcount;
	}

	else if (IS_ATOM_DBL(repcount)) {
		count = (long)(DBL_PTR(repcount)->dbl);
	}

	else
		RTFatal("repetition count must be an atom");

	if (count < 0)
		RTFatal("repetition count must not be less than 0");
	if (count >= MAXINT_DBL_PLUS1)
		RTFatal("repetition count must not be more than %lld", (long long)MAXINT);


	s1 = NewS1(count);
	obj_ptr = s1->base+1;

	if (! IS_ATOM_INT(item)) {
		(SEQ_PTR(item)->ref) += count;
	}

	while (count >= 10) {
		*obj_ptr++   = item; // 1
		*obj_ptr++   = item; // 2
		*obj_ptr++   = item; // 3
		*obj_ptr++   = item; // 4
		*obj_ptr++   = item; // 5
		*obj_ptr++   = item; // 6
		*obj_ptr++   = item; // 7
		*obj_ptr++   = item; // 8
		*obj_ptr++   = item; // 9
		*obj_ptr++   = item; // 10
		count -= 10;
	};

	while (count > 0) {
		*obj_ptr++ = item;
		count--;
	};

	return MAKE_SEQ(s1);
}

/**
 * Calls the specified translated routine id for cleaning up the
 * UDT object.
 */
void udt_clean_rt( object o, int rid ){
	int pre_ref;
	ENTER_C_LEVEL();

	pre_ref = SEQ_PTR( o )->ref;
	if( pre_ref == 0 ){
		SEQ_PTR( o )->ref += 2;
	}
	else{
		RefDS( o );
	}
#ifdef _WIN32
	if( rt00[rid].convention ){
		// stdcall
		(*(void (__stdcall *)())rt00[rid].addr)( o );
	}
	else
#endif
	{ // cdecl
		(*(void ( *)())rt00[rid].addr)( o ); // WebAssembly wants the right type
	}

	LEAVE_C_LEVEL();

	/* The routine has let go of its parameter, which was one of the references. */
	if( pre_ref == 0 ){
		SEQ_PTR( o )->ref -= 1;
	}
}

#ifndef ERUNTIME
/**
 * Calls the specified routine id for cleaning up the UDT object.
 */
void udt_clean( object o, uintptr_t rid ){

	intptr_t *code;
	char seq[8+2*sizeof(object)+sizeof(struct s1)]; // seq struct on the stack
	s1_ptr s;
	object args;
	int pre_ref;
	intptr_t *save_tpc;

	// Need to make sure that s is 8-byte aligned
	s = (s1_ptr)( ((object)&seq[7])  & ~7 );
	s->base = (((object_ptr)(s+1))-1);
	s->ref = 2;
	s->length = 1;
	s->postfill = 0;
	s->cleanup = 0;
	s->base[1] = o;
	s->base[2] = NOVALUE;

	pre_ref = SEQ_PTR(o)->ref;

	if( pre_ref == 0 ){
		SEQ_PTR( o )->ref += 2;
	}
	else{
		RefDS( o );
	}

	args = MAKE_SEQ( s );
	code = (object *)EMalloc( 4 * sizeof(object*) );
	code[0] = (object)opcode(CALL_PROC);
	code[1] = (object)&rid;
	code[2] = (object)&args;
	code[3] = (object)opcode(CALL_BACK_RETURN);
	if (expr_top >= expr_limit) {
		expr_max = BiggerStack();
		expr_limit = expr_max - 3;
	}
	*expr_top++ = (object)tpc;    // needed for traceback
	*expr_top = *(expr_top-2);  // prevents restore_privates()
	++expr_top;

	save_tpc = tpc;
	run_exec(code);  // execute routine without setting up new stack
	EFree((char *)code);

	tpc = save_tpc;
	expr_top -= 2;
	if( pre_ref == 0 ){
		SEQ_PTR(o)->ref -= 2;
	}
	else{
		DeRefDS( o );
	}
}
#endif

/* Packed sequences (see IS_PACKED_S1 in execute.h). pack_test, set by the
   interpreter from NEU_PACK_TEST, packs every result that can be, so the tests
   reach code that does not handle packed sequences yet. */
int pack_test = 0;

/* Set while the interpreter runs a program: the results of arithmetic on whole
   sequences are then packed, when they are all doubles. Translated code, such
   as the interpreter's own front end, cannot use packed sequences. */
int pack_results = 0;
#if defined(NEU_PACK_TEST) && defined(ERUNTIME)
#	define PACK_MIN (pack_test ? 1 : 16)  /* reach more of the translated code */
#else
#	define PACK_MIN 16   /* shorter ones gain little */
#endif
static intptr_t packs_made, packs_undone;

void show_pack_counts(void)
{
	fprintf(stderr, "packed %" PRIdPTR ", unpacked %" PRIdPTR "\n", packs_made, packs_undone);
}

/* Whether a double has a whole value that an integer object can hold */
static inline int whole_int(double d)
{
	return d >= (double)MININT && d < 4611686018427387904.0   /* 2^62 */
	    && d == (double)(intptr_t)d && !(d == 0 && signbit(d));
}

/* An element of a packed sequence as an object (see PACKED_ALL_DBL) */
static inline object packed_box(double d, int all_dbl)
{
	if (!all_dbl && whole_int(d))
		return (object)(intptr_t)d;
	return NewDouble((eudouble)d);
}

/* For SEQ_PTR_U(): s, which is packed, for code that knows only ordinary sequences. A
   list of numbers is unpacked where it lies. A text stays one: the result is then a
   list of its characters, to be read only. */
s1_ptr plain_seq(s1_ptr s)
{
	if (IS_TEXT_S1(s))
		return text_as_list(s);
	unpack_seq(s);
	return s;
}

void unpack_seq(s1_ptr s)
{
	intptr_t i, n = PACKED_LEN(s);
	int all_dbl = PACKED_ALL_DBL(s) != 0;
	object_ptr p = s->base;

	if (IS_TEXT_S1(s)) {
		text_to_list(s);
		return;
	}

	/* element i moves down from base[i + 1] to base[i] */
	for (i = 1; i <= n; i++) {
		double d;
		memcpy(&d, p + i + 1, sizeof d);
		p[i] = packed_box(d, all_dbl);
	}
	p[n + 1] = NOVALUE;
	packs_undone++;
	s->length = n;
	s->cleanup = 0;
}

/* The C code of a translated program calls this as it starts, to say that it
   was made by a translator that knows about packed sequences. */
void eu_can_use_packed(void)
{
#ifdef ERUNTIME
	pack_results = CAN_PACK;
	text_init();
#ifdef NEU_PACK_TEST
	if (getenv("NEU_PACK_TEST") != NULL) {
		pack_test = atoi(getenv("NEU_PACK_TEST"));
		if (pack_test == 0)
			pack_results = 0;
		if (pack_test == 2)
			atexit(show_pack_counts);
	}
#endif
#endif
}

/* Pack x where it lies if every element is an atom and unpacking gives back
   just what was there: either every element is a double, or the integers are
   exact as doubles and no double has a whole value an integer could hold
   (see PACKED_ALL_DBL). x has one reference and no clean-up. Packing frees
   the doubles it held. */
object pack_seq(object x)
{
#if CAN_PACK
	s1_ptr s;
	object_ptr p;
	intptr_t i, n;
	int fraction = 0, integer = 0, whole_dbl = 0;

	if (!IS_SEQUENCE(x))
		return x;
	s = SEQ_PTR(x);
	n = s->length;
	if (n == 0 || (uint64_t)n > PACKED_LEN_MAX || s->ref != 1 || s->cleanup != 0)
		return x;
	p = s->base;
	/* a quick look first: a long run of integers, such as text, is common and
	   is never packed, and looking at all of it each time costs too much */
	if (IS_ATOM_INT(p[1]) && IS_ATOM_INT(p[n]))
		return x;
	for (i = 1; i <= n; i++) {
		object e = p[i];
		if (IS_ATOM_INT(e)) {
			if (e > ((intptr_t)1 << 53) || e < -((intptr_t)1 << 53))
				return x;
			integer = 1;
		}
		else if (IS_ATOM_DBL(e) && DBL_PTR(e)->cleanup == 0) {
			fraction = 1;
			whole_dbl |= whole_int((double)DBL_PTR(e)->dbl);
		}
		else
			return x;
		if (integer && whole_dbl)
			return x;
	}
	if (!fraction)
		return x;
	/* element i moves up from base[i] to base[i + 1]: last first */
	for (i = n; i >= 1; i--) {
		object e = p[i];
		double d;
		if (IS_ATOM_INT(e))
			d = (double)e;
		else {
			d = (double)DBL_PTR(e)->dbl;
			DeRefDS(e);
		}
		memcpy(p + i + 1, &d, sizeof d);
	}
	p[1] = NOVALUE;
	packs_made++;
	s->length = 0;
	s->cleanup = PACKED_MARK(n, !integer);
#endif
	return x;
}

/* Run x's clean-up routines, and forget them. x is not an integer. */
void cleanup_object( object x ){
	cleanup_ptr cp, next;

	/* every kind of object has cleanup at the same offset */
	cp = SEQ_PTR(x)->cleanup;
	if ((uintptr_t)cp & 5)
		return;   /* a packed sequence, or one that was: nothing to run */
	while( cp ){
		next = cp->next;
#ifndef ERUNTIME
		if( cp->type == CLEAN_UDT ){
			udt_clean( x, cp->func.rid );
			if( next ){
				EFree( (char *)cp );
			}
		}
		else
#endif
		if( cp->type == CLEAN_UDT_RT ){
			udt_clean_rt( x, cp->func.rid );
			if( next ){
				EFree( (char *)cp );
			}
		}
		else{
			(cp->func.builtin)( x );
			EFree( (char *)cp );
		}
		cp = next;
	}
	SEQ_PTR(x)->cleanup = 0;
}

void cleanup_sequence( s1_ptr seq ){
	cleanup_object( MAKE_SEQ(seq) );
}

void cleanup_double( d_ptr dbl ){
	cleanup_object( MAKE_DBL(dbl) );
}

/* non-recursive - no chance of stack overflow */
void de_reference(s1_ptr a)
/* frees an object whose reference count is 0 */
/* a must not be an ATOM_INT */
{
	object_ptr p;
	object t;
	intptr_t temp;

#ifdef EXTRA_CHECK
	s1_ptr a1;

	if ((object)a == NOVALUE || IS_ATOM_INT(a))
		RTInternal("bad object passed to de_reference");
	if (SEQ_PTR(a)->ref > 1000)
		RTInternal("more than 1000 refs");
#endif
	if (IS_ATOM_DBL(a)) {
#ifdef EXTRA_CHECK
		a1 = (s1_ptr)DBL_PTR(a);

		if (a1->ref < 0)
			RTInternal("f.p. reference count less than 0");
#endif
		a = (s1_ptr)DBL_PTR(a);
		if( ((d_ptr)a)->cleanup != 0 ){
			cleanup_double( (d_ptr)a );

			// user might have made a reference during cleanup;
			if( a->ref != 0 ){
				return;
			}
		}
		FreeD((unsigned char *)a);
	}

	else if (IS_MAP(a)) {
		neu_map_free((map_ptr)SEQ_PTR(a));
	}

	else if (IS_ROUTINE(a)) {
		neu_routine_free(ROUTINE_PTR(a));
	}

	else { /* SEQUENCE */
		/* sequence reference count has reached 0 */
		a = SEQ_PTR(a);
		if( a->cleanup != 0 ){
			cleanup_sequence( a );

			// user might have made a reference during cleanup
			if( a->ref != 0 ){
				return;
			}
		}
		p = a->base;
#ifdef EXTRA_CHECK
		if (a->ref < 0)
			RTInternal("sequence reference count less than 0");
		if (*(p+(a->length+1)) != NOVALUE)
			RTInternal("Sentinel missing!\n");
#endif
		while (TRUE) {
			p++;
			t = *p;
#ifdef EXTRA_CHECK
			if (t > MAXINT)
				RTInternal("de_reference: invalid object found!");
#endif
			if (!IS_ATOM_INT(t)) {

				if (t == NOVALUE) {
					// end of sequence: back up a level
					
					/* 32-bit elements are only 4 bytes apart; there is no compact text there */
					p = (object_ptr)((uintptr_t)a->cleanup & ~(uintptr_t)(CAN_PACK ? 7 : 3));
					temp = (intptr_t) &(a->ref);
					t = *(object_ptr)temp;
					if (IS_WIDENED(a))
						EFree((char *)TEXT_BUFFER(a));
					else if (IS_TEXT_S1(a) || ((uintptr_t)a->cleanup & 7) == 2)
						drop_list(a);
					EFree((char *)a);
					a = (s1_ptr)t;
					if ((((intptr_t) a) & ((intptr_t) 0xffffffff)) == 0)
						break;  // it's the top-level sequence - quit
				}
				else if (--(SEQ_PTR(t)->ref) == 0) {
					if (IS_ATOM_DBL(t)) {
						if( DBL_PTR(t)->cleanup != 0 ){
							cleanup_double( DBL_PTR(t) );
							// the user might have referenced this somewhere
							if( DBL_PTR(t)->ref != 0 ){
								continue;
							}
						}
						FreeD((unsigned char *)DBL_PTR(t));
					}
					else if (IS_MAP(t)) {
						neu_map_free((map_ptr)SEQ_PTR(t));
					}
					else if (IS_ROUTINE(t)) {
						neu_routine_free(ROUTINE_PTR(t));
					}
					else {
						// switch to subsequence
						// was: de_reference((s1_ptr)t);
						t = (object)SEQ_PTR(t);
						if( ((s1_ptr)t)->cleanup != 0 ){
							cleanup_sequence( (s1_ptr)t );
							// the user might have referenced this somewhere
							if( ((s1_ptr)t)->ref != 0 ){
								continue;
							}
						}
						temp  = (intptr_t) &((s1_ptr)t)->ref;
						*(intptr_t*)temp =  (intptr_t) a;
						
						temp  = (intptr_t) &((s1_ptr)t)->cleanup;
						/* what is to be freed with it stays known beside the pointer: 2 is for text */
						*(intptr_t*) temp = (intptr_t) p | (IS_WIDENED((s1_ptr)t) ? TEXT_WIDENED
							: IS_TEXT_S1((s1_ptr)t) ? 2 : 0);
						a = (s1_ptr)t;
						p = a->base;
					}
				}
			}
		}
	}
}

void DeRef1(object a)
/* Saves space. Use in top-level code (outside of loops) */
{
	DeRef(a);
}

void DeRef5(object a, object b, object c, object d, object e)
/* Saves space. Use instead of 5 in-line DeRef's */
{
	DeRef(a);
	DeRef(b);
	DeRef(c);
	DeRef(d);
	DeRef(e);
}

/* NEW - non-recursive - only integer elements */
void de_reference_i(s1_ptr a)
/* frees an object whose reference count is 0 */
/* We know that if there are any sequence elements,
   they will all be integers */
/* a must not be an ATOM_INT */
{


#ifdef EXTRA_CHECK
	s1_ptr a1;

	if ((object)a == NOVALUE || IS_ATOM_INT(a))
		RTInternal("bad object passed to de_reference");
	if (SEQ_PTR(a)->ref > 1000)
		RTInternal("more than 1000 refs");
#endif
	if (IS_ATOM_DBL(a)) {
#ifdef EXTRA_CHECK
		a1 = (s1_ptr)DBL_PTR(a);
		if (a1->ref < 0)
			RTInternal("f.p. reference count less than 0");
#endif
		a = (s1_ptr)DBL_PTR(a);
		if( ((d_ptr)a)->cleanup != 0 ){
			cleanup_double( (d_ptr)a );

			// user might have made a reference during cleanup
			if( a->ref != 0 ){
				return;
			}
		}
		FreeD((unsigned char *)a);
	}

	else if (IS_MAP(a)) {
		neu_map_free((map_ptr)SEQ_PTR(a));
	}

	else if (IS_ROUTINE(a)) {
		neu_routine_free(ROUTINE_PTR(a));
	}

	else { /* SEQUENCE */
		/* sequence reference count has reached 0 */
		a = SEQ_PTR(a);
		if( a->cleanup != 0 ){
			cleanup_sequence( a );

			// user might have made a reference during cleanup
			if( a->ref != 0 ){
				return;
			}
		}
#ifdef EXTRA_CHECK
		if (a->ref < 0)
			RTInternal("sequence reference count less than 0");
#endif
		if (IS_WIDENED(a))
			EFree((char *)TEXT_BUFFER(a));
		else if (IS_TEXT_S1(a))
			drop_list(a);
		EFree((char *)a);
	}
}

object DoubleToInt(object d)
/* try to convert a double to an integer, if possible */
{
	eudouble temp_dbl;
	temp_dbl = DBL_PTR(d)->dbl;
	if (EUFLOOR(temp_dbl) == temp_dbl &&
		temp_dbl < MAXINT_DBL_PLUS1 &&
		temp_dbl >= MININT_DBL) {
			/* return it in integer repn */
			return (object)temp_dbl;
	}
	else{
		return d; /* couldn't convert */
	}
}


/* --- Binary Ops --- */

object x()
/* error routine */
{
#ifdef EXTRA_CHECK
	RTInternal("bad fcode");
#endif
	return NOVALUE;
}


object add(object a, object b)
/* integer add */
{
	object c;

	c = a + b;
	/* in unsigned arithmetic: signed overflow lets the compiler drop the test */
	if ((intptr_t)((uintptr_t)c + (uintptr_t)HIGH_BITS) < 0)
		return MAKE_INT(c);
	else
		return (object)NewDouble((eudouble)c);
}

object minus(object a, object b)
/* integer subtract */
{
	object c;

	c = a - b;
	/* in unsigned arithmetic: signed overflow lets the compiler drop the test */
	if ((intptr_t)((uintptr_t)c + (uintptr_t)HIGH_BITS) < 0)
		return MAKE_INT(c);
	else
		return (object)NewDouble((eudouble)c);
}

object multiply(object a, object b)
/* integer multiply */
/* n.b. char type is signed */
{
	// TODO: this condition changes for 64-bits...
	if (a == (short)a) {
		if ((b <= INT15 && b >= -INT15) ||
		   (a == (char)a && b <= INT23 && b >= -INT23) ||
		   (b == (short)b && a <= INT15 && a >= -INT15))
			return MAKE_INT(a * b);
	}
	else if (b == (char)b && a <= INT23 && a >= -INT23)
		return MAKE_INT(a * b);

	return (object)NewDouble(a * (eudouble)b);
}

object divide(object a, object b)
/* compute a / b */
{
	if (b == 0)
		RTFatal("attempt to divide by 0");
	if (a % b != 0 || (b == -1 && a == MININT))
		return (object)NewDouble((eudouble)a / b);
	else
		return MAKE_INT(a / b);
}

object Ddivide(d_ptr a, d_ptr b)
/* double divide */
{
	if (b->dbl == 0.0)
		RTFatal("attempt to divide by 0");
	return (object)NewDouble(a->dbl / b->dbl);
}

object eremainder(object a, object b)  // avoid conflict with "remainder" math fn
/* integer remainder of a divided by b */
{
	if (b == 0)
		RTFatal("can't get remainder of a number divided by 0");
	return MAKE_INT(a % b);
}


object Dremainder(d_ptr a, d_ptr b)
/* double remainder of a divided by b */
{
	if (b->dbl == 0.0)
		RTFatal("can't get remainder of a number divided by 0");
	return (object)NewDouble(EUFMOD(a->dbl, b->dbl));
}

object and_bits(uintptr_t a, uintptr_t b)
/* integer a AND b */
{
	a = a & b;
	return MAKE_BITS(a);
}

object Dand_bits(d_ptr a, d_ptr b)
/* double a AND b */
{
	return and_bits(eu_dbl_to_uptr(a->dbl), eu_dbl_to_uptr(b->dbl));
}

object or_bits(uintptr_t a, uintptr_t b)
/* integer a OR b */
{
	a = a | b;
	return MAKE_BITS(a);
}


object Dor_bits(d_ptr a, d_ptr b)
/* double a OR b */
{
	return or_bits(eu_dbl_to_uptr(a->dbl), eu_dbl_to_uptr(b->dbl));
}

object xor_bits(uintptr_t a, uintptr_t b)
/* integer a XOR b */
{
	a = a ^ b;
	return MAKE_BITS(a);
}


object Dxor_bits(d_ptr a, d_ptr b)
/* double a XOR b */
{
	return xor_bits(eu_dbl_to_uptr(a->dbl), eu_dbl_to_uptr(b->dbl));
}

object not_bits(uintptr_t a)
/* integer bitwise NOT of a */
{
	a = ~a;
	return MAKE_BITS(a);
}


object Dnot_bits(d_ptr a)
/* double bitwise NOT of a */
{
	return not_bits(eu_dbl_to_uptr(a->dbl));
}

#if defined(__FreeBSD__) && INTPTR_MAX != INT32_MAX
long double powl( long double a, long double b ){
	return (long double) pow( (double) a, (double) b );
}
#endif

object power(object a, object b)
/* integer a to the power b */
{
	long i, p;

	if (a == 2 && b >= 0 && b <= 29) {
		/* positive power of 2 */
		return MAKE_INT(1 << b);
	}
	else if (a == 0 && b <= 0) {
		RTFatal("can't raise 0 to power <= 0");
	}
	else if (b == 0) {
		return ATOM_1;
	}
	else if (b >= 1 && b <= 4 && a >= -178 && a <= 178) {
		p = a;
		for (i = 2; i <= b; i++)
			p = p * a;
		return MAKE_INT(p);
	}
	else
		return (object)NewDouble(EUPOW((eudouble)a, (eudouble)b));
}

object Dpower(d_ptr a, d_ptr b)
/* double power */
{
	if (a->dbl == 0.0 && b->dbl <= 0.0)
		RTFatal("can't raise 0 to power <= 0");
	if (a->dbl < 0.0 && EUFLOOR(b->dbl) != b->dbl)
		RTFatal("can't raise negative number to non-integer power");
	return (object)NewDouble(EUPOW(a->dbl, b->dbl));
}

object equals(object a, object b)
/* integer a = b */
{
	if (a == b)
		return ATOM_1;
	else
		return ATOM_0;
}

object Dequals(d_ptr a, d_ptr b)
/* double a = b */
{
	if (a->dbl == b->dbl)
		return ATOM_1;
	else
		return ATOM_0;
}


object less(object a, object b)
/* integer a < b */
{
	if (a < b)
		return ATOM_1;
	else
		return ATOM_0;
}

object Dless(d_ptr a, d_ptr b)
/* double a < b */
{
	if (a->dbl < b->dbl)
		return ATOM_1;
	else
		return ATOM_0;
}


object greater(object a, object b)
/* integer a > b */
{
	if (a > b)
		return ATOM_1;
	else
		return ATOM_0;
}

object Dgreater(d_ptr a, d_ptr b)
/* double a > b */
{
	if (a->dbl > b->dbl) {
		return ATOM_1;
	}
	else {
		return ATOM_0;
	}
}


object noteq(object a, object b)
/* integer a != b */
{
	if (a != b)
		return ATOM_1;
	else
		return ATOM_0;
}

object Dnoteq(d_ptr a, d_ptr b)
/* double a != b */
{
	if (a->dbl != b->dbl)
		return ATOM_1;
	else
		return ATOM_0;
}


object lesseq(object a, object b)
/* integer a <= b */
{
	if (a <= b)
		return ATOM_1;
	else
		return ATOM_0;
}

object Dlesseq(d_ptr a, d_ptr b)
/* double a <= b */
{
	if (a->dbl <= b->dbl)
		return ATOM_1;
	else
		return ATOM_0;
}


object greatereq(object a, object b)
/* integer a >= b */
{
	if (a >= b)
		return ATOM_1;
	else
		return ATOM_0;
}

object Dgreatereq(d_ptr a, d_ptr b)
/* double a >= b */
{
	if (a->dbl >= b->dbl)
		return ATOM_1;
	else
		return ATOM_0;
}


object and(object a, object b)
/* integer a and b */
{
	if (a != 0 && b != 0)
		return ATOM_1;
	else
		return ATOM_0;
}

object Dand(d_ptr a, d_ptr b)
/* double a and b */
{
	if (a->dbl != 0.0 && b->dbl != 0.0)
		return ATOM_1;
	else
		return ATOM_0;
}


object or(object a, object b)
/* integer a or b */
{
	if (a != 0 || b != 0)
		return ATOM_1;
	else
		return ATOM_0;
}

object Dor(d_ptr a, d_ptr b)
/* double a or b */
{
	if (a->dbl != 0.0 || b->dbl != 0.0)
		 return ATOM_1;
	 else
		 return ATOM_0;
}

object xor(object a, object b)
/* integer a xor b */
{
	if ((a != 0) != (b != 0))
		return ATOM_1;
	else
		return ATOM_0;
}

object Dxor(d_ptr a, d_ptr b)
/* double a xor b */
{
	if ((a->dbl != 0.0) != (b->dbl != 0.0))
		 return ATOM_1;
	 else
		 return ATOM_0;
}

/* --- Unary Ops --- */

object uminus(object a)
/* integer -a */
{
	if (a == MININT)
		return (object)NewDouble((eudouble)-MININT);
	else
		return MAKE_INT(-a);
}

object Duminus(d_ptr a)
/* double -a */
{
	return (object)NewDouble(-a->dbl);
}


object not(object a)
/* compute c := not a */
{
	if (a == 0)
		return ATOM_1;
	else
		return ATOM_0;
}

object Dnot(d_ptr a)
/* double not a */
{
	if (a->dbl == 0.0)
		return ATOM_1;
	else
		return ATOM_0;
}


object e_sqrt(object a)
/* integer square_root(a) */
{
	if (a < 0)
		RTFatal("attempt to take square root of a negative number");
	return (object)NewDouble( sqrt((double)a) );
}

object De_sqrt(d_ptr a)
/* double square root(a) */
{
	if (a->dbl < 0)
		RTFatal("attempt to take square root of a negative number");
	return (object)NewDouble( sqrt(a->dbl) );
}


object e_sin(object a)
/* sin of an angle a (radians) */
{
	return (object)NewDouble( sin((double)a) );
}

object De_sin(d_ptr a)
/* double sin of a */
{
	return (object)NewDouble( sin(a->dbl) );
}

object e_cos(object a)
/* cos of an angle a (radians) */
{
	return (object)NewDouble( cos((double)a) );
}

object De_cos(d_ptr a)
/* double cos of a */
{
	return (object)NewDouble( cos(a->dbl) );
}

object e_tan(object a)
/* tan of an angle a (radians) */
{
	return (object)NewDouble( tan((double)a) );
}

object De_tan(d_ptr a)
/* double tan of a */
{
	return (object)NewDouble( tan(a->dbl) );
}

object e_arctan(object a)
/* arctan of an angle a (radians) */
{
	return (object)NewDouble( atan((double)a) );
}

object De_arctan(d_ptr a)
/* double arctan of a */
{
	return (object)NewDouble( atan(a->dbl) );
}

object e_log(object a)
/* natural log of a (integer) */
{
	if (a <= 0)
		RTFatal("may only take log of a positive number");
	return (object)NewDouble( log((double)a) );
}

object De_log(d_ptr a)
/* natural log of a (double) */
{
	if (a->dbl <= 0.0)
		RTFatal("may only take log of a positive number");
	return (object)NewDouble( log(a->dbl) );
}

/* The same for translated programs that keep a number out of memory */
eudouble U_sin(eudouble a)
{
	return sin(a);
}

eudouble U_cos(eudouble a)
{
	return cos(a);
}

eudouble U_tan(eudouble a)
{
	return tan(a);
}

eudouble U_arctan(eudouble a)
{
	return atan(a);
}

eudouble U_log(eudouble a)
{
	if (a <= 0)
		RTFatal("may only take log of a positive number");
	return log(a);
}

eudouble UnboxError()
/* an atom variable was given a sequence or a map */
{
	RTFatal("an atom was expected, not a sequence");
	return 0;
}

object e_floor(object a)  // not used anymore
/* floor of a number - no op since a is already known to be an int */
{
	return a;
}

object De_floor(d_ptr a)
/* floor of a number */
{
	eudouble temp;

	temp = EUFLOOR(a->dbl);
	if (fabs(temp) < MAXINT_DBL)
		return MAKE_INT((object)temp);
	else
		return (object)NewDouble(temp);
}

#define V(a,b) ((((a) << 1) | (a & 0x1)) ^ ((((b) >> 14) & 0x0000FFFF) | ((b) << 18)))

#define prim1 ((int32_t)2147483563)
#define prim2 ((int32_t)2147483399)

#define root1 ((int32_t)40014)
#define root2 ((int32_t)40692)

#define quo1 ((int32_t)53668)  /* prim1 / root1 */
#define quo2 ((int32_t)52774)  /* prim2 / root2 */

#define rem1 ((int32_t)12211)  /* prim1 % root1 */
#define rem2 ((int32_t)3791)   /* prim2 % root2 */

/* set random seed1 and seed2 - neither can be 0 */
void setran()
{
	time_t time_of_day;
	struct tm *local;
#ifdef _WIN32
	LARGE_INTEGER fine;
#elif defined(__EMSCRIPTEN__)
	uint32_t chance = 0;
#else
	object garbage;
#endif
	static int32_t src = prim1 ^ prim2;

	time_of_day = time(NULL);
	local = localtime(&time_of_day);
	seed2 = local->tm_yday * 86400 + local->tm_hour * 3600 +
			local->tm_min * 60 +     local->tm_sec;
#ifdef _WIN32
	// GetTickCount() changes only every 15 ms or so: programs that started together
	// got the same numbers. No two running programs have the same process id.
	QueryPerformanceCounter(&fine);
	seed1 = (int32_t)(GetTickCount() + (uint32_t)src +
			(uint32_t)fine.QuadPart * 31u + (uint32_t)GetCurrentProcessId() * 2654435761u);
#elif defined(__EMSCRIPTEN__)
	// every page has the same process id and addresses, so pages that started in the
	// same second got the same numbers
	getentropy(&chance, sizeof chance);
	seed1 = (int32_t)(chance + (uint32_t)src);
#else
	seed1 = (int32_t)((uint32_t)(uintptr_t)&garbage + (uint32_t)random() + (uint32_t)src +
			(uint32_t)getpid() * 2654435761u);
#endif
	src += 1;
	good_rand();  // skip first one, second will be more random-looking
}

static ldiv_t my_ldiv (int32_t numer, int32_t denom)
{
	ldiv_t result;

	result.quot = (int32_t) numer / denom;
	result.rem =  (int32_t) numer % denom;

	if (numer >= 0 && result.rem < 0)   {
		++result.quot;
		result.rem -= denom;
	}

	return result;
}

int32_t good_rand()
/* Public Domain random number generator from USENET posting */
{
	ldiv_t temp;
	int32_t remval, quotval;

	if (!rand_was_set && seed1 == 0 && seed2 == 0) {
		// First time thru.
		setran();
	}

	/* seed = seed * ROOT % PRIME */
	temp = my_ldiv(seed1, quo1);
	remval = root1 * (int32_t) temp.rem;
	quotval = rem1 * (int32_t) temp.quot;

	/* normalize */
	seed1 = remval - quotval;
	if (remval <= quotval)
		seed1 += prim1;

	temp = my_ldiv(seed2, quo2);
	remval = root2 * temp.rem;
	quotval = rem2 * temp.quot;

	seed2 = remval - quotval;
	if (remval <= quotval)
		seed2 += prim2;

	if (seed1 == 0) {
		seed1 = prim2;
	}
	if (seed2 == 0)
		seed2 = prim1;

	return V(seed1, seed2);
}

object Random(object a)
/* random number from 1 to a */
/* a is a legal integer value */
{
	if (a <= 0)
		RTFatal("argument to rand must be >= 1");
	return MAKE_INT((good_rand() % (uint32_t)a) + 1);
}


object DRandom(d_ptr a)
/* random number from 1 to a (a <= 1.07 billion) */
{
	unsigned long res;

	if (a->dbl < 1.0)
		RTFatal("argument to rand must be >= 1");
	if ((uint32_t)(a->dbl) <= 0)
		RTFatal("argument to rand is too large");
	res = (1 + good_rand() % (uint32_t)(a->dbl));
	return MAKE_UINT(res);
}


static int all_atoms(object_ptr p, intptr_t n);
/* ---- Working on packed sequences as they are ----

   Each function here gives the same result as unpacking first would, down to
   which numbers are integers. What it cannot do that way it refuses, and the
   caller unpacks. */

/* 1 if x or y is a packed sequence */
#define EITHER_PACKED(x, y) ((IS_SEQUENCE(x) && IS_PACKED_S1(SEQ_PTR(x))) \
                             || (IS_SEQUENCE(y) && IS_PACKED_S1(SEQ_PTR(y))))

/* A quick look at whether packed_op() may do anything for a and b, at least one
   of them a sequence */
static inline int worth_packing(s1_ptr s)
{
	return IS_PACKED_S1(s) || (pack_results && s->length >= PACK_MIN);
}
#define WORTH_PACKING(a, b) ((IS_SEQUENCE(a) && worth_packing(SEQ_PTR(a))) \
                             || (IS_SEQUENCE(b) && worth_packing(SEQ_PTR(b))))

#if INTPTR_MAX == INT32_MAX
#define PACK_INT_MAX MAXINT
#else
#define PACK_INT_MAX ((intptr_t)1 << 53)  /* integers to here are exact as doubles */
#endif
#define PACK_BLOCK 256

/* A new packed sequence of n elements, for the caller to fill in, with room
   for more after them. */
static s1_ptr new_packed(intptr_t n, intptr_t room, int all_dbl)
{
	s1_ptr s = NewS1(n + room);

	s->base[1] = NOVALUE;
	s->length = 0;
	s->postfill = room;
	s->cleanup = PACKED_MARK(n, all_dbl);
	return s;
}

/* A packed sequence for n doubles from C, for the caller to fill in, or NULL if
   they should go into an ordinary one */
s1_ptr new_packed_list(intptr_t n)
{
	if (!pack_results || n < PACK_MIN || (uint64_t)n > PACKED_LEN_MAX)
		return NULL;
	return new_packed(n, 0, 1);
}

/* Whether v can be an element of a packed sequence and come back the same;
   if so, *d is its value */
static inline int packable(object v, int all_dbl, double *d)
{
	if (IS_ATOM_INT(v)) {
		*d = (double)v;
		return !all_dbl && v <= PACK_INT_MAX && v >= -PACK_INT_MAX;
	}
	if (!IS_BOXED_DBL(v) || DBL_PTR(v)->cleanup != 0)
		return 0;
	*d = (double)DBL_PTR(v)->dbl;
	return all_dbl || !whole_int(*d);
}

/* The place, from 0, that a subscript means in a packed sequence, or -1 */
static inline intptr_t packed_place(s1_ptr s, object subscript)
{
	intptr_t i;

	if (IS_ATOM_INT(subscript))
		i = subscript;
	else if (IS_BOXED_DBL(subscript))
		i = (intptr_t)DBL_PTR(subscript)->dbl;
	else
		return -1;
	return (uintptr_t)(i - 1) < (uintptr_t)PACKED_LEN(s) ? i - 1 : -1;
}

/* Reading a packed sequence one element at a time is slower than reading an
   ordinary one. So the interpreter learns which statements make sequences that
   are then read that way, and does not begin packing in those again.
   made_by[] says which statement made a packed sequence, for some recent ones.
   Both tables only give hints: entries replace each other. */
#ifdef ERUNTIME
/* where in the program binary_op() or the like was called from */
static void *this_statement;
#	define THIS_STATEMENT this_statement
#	ifdef __EMSCRIPTEN__
/* a return address takes a whole JavaScript stack trace: do without the hint */
#		define SET_STATEMENT() ((void)0)
#	else
#		define SET_STATEMENT() (this_statement = __builtin_return_address(0))
#	endif
#else
#	define THIS_STATEMENT ((void *)tpc)
#endif
static struct { s1_ptr s; void *statement; } made_by[64];
static void *read_by_element[256];
#define MADE_BY(s) made_by[((uintptr_t)(s) >> 5) & 63]
#define READ_BY_ELEMENT(statement) read_by_element[((uintptr_t)(statement) >> 3) & 255]

/* unpack_seq(), to read or write single elements of s */
void unpack_to_index(s1_ptr s)
{
	if (MADE_BY(s).s == s)
		READ_BY_ELEMENT(MADE_BY(s).statement) = MADE_BY(s).statement;
	unpack_seq(s);
}

static inline s1_ptr note_maker(s1_ptr s)
{
	MADE_BY(s).s = s;
	MADE_BY(s).statement = THIS_STATEMENT;
	return s;
}

/* Whether a statement may turn ordinary sequences of n into a packed one */
static inline int may_pack(intptr_t n)
{
	void *statement = THIS_STATEMENT;
	return pack_results && n >= PACK_MIN && (uint64_t)n <= PACKED_LEN_MAX
		&& (READ_BY_ELEMENT(statement) != statement || PACK_MIN == 1);
}

/* *target = s[subscript]. Returns 0 if the subscript is wrong, or if s is
   better unpacked: each read has to make an object, so once there have been
   more reads than elements, that is less work. */
int packed_read(s1_ptr s, object subscript, object_ptr target)
{
	intptr_t i = packed_place(s, subscript);
	object old = *target;
	double d;

	if (i < 0)
		return 0;
	if (IS_TEXT_S1(s)) {
		if (!text_read(s, i, target))
			return 0;
		DeRef(old);
		return 1;
	}
	if (PACKED_READS(s) >= PACKED_LEN(s) - 1) {
		if (MADE_BY(s).s == s)
			READ_BY_ELEMENT(MADE_BY(s).statement) = MADE_BY(s).statement;
		if (PACKED_READS(s) > PACKED_LEN(s))
			return 0;
	}
	s->cleanup = (cleanup_ptr)((uintptr_t)s->cleanup + (uintptr_t)PACKED_ONE_READ);
	d = PACKED_DATA(s)[i];
	if (!PACKED_ALL_DBL(s) && whole_int(d))
		*target = (object)(intptr_t)d;
	else if (IS_BOXED_DBL(old) && DBL_PTR(old)->ref == 1 && DBL_PTR(old)->cleanup == 0) {
		DBL_PTR(old)->dbl = (eudouble)d;  /* nothing else uses the old fraction */
		return 1;
	}
	else
		*target = NewDouble((eudouble)d);
	DeRef(old);
	return 1;
}

/* *target = s[i] for a loop that goes through s once, or 0 if s has no such element.
   s stays packed: each element is read just once. */
int packed_next(s1_ptr s, intptr_t i, object_ptr target)
{
	object old = *target;
	double d;

	if (!IS_PACKED_S1(s) || i > PACKED_LEN(s))
		return 0;
	if (IS_TEXT_S1(s))
		*target = (object)text_at(s, i - 1);
	else {
		d = PACKED_DATA(s)[i - 1];
		if (!PACKED_ALL_DBL(s) && whole_int(d))
			*target = (object)(intptr_t)d;
		else if (IS_BOXED_DBL(old) && DBL_PTR(old)->ref == 1 && DBL_PTR(old)->cleanup == 0) {
			DBL_PTR(old)->dbl = (eudouble)d;  /* nothing else uses the old fraction */
			return 1;
		}
		else
			*target = NewDouble((eudouble)d);
	}
	DeRef(old);     /* last, as this can run a clean-up routine */
	return 1;
}

/* A loop over a list was given something else */
void NotAList(object x)
{
	if (IS_MAP(x))
		RTFatal("a for loop with in goes through a list, not a map: write key => value for a map");
	if (IS_ROUTINE(x))
		RTFatal("a for loop with in goes through a list, not a routine");
	RTFatal("a for loop with in goes through a list, not an atom");
}

/* s[subscript] = v, for a sequence with one reference. Returns 0, having changed
   nothing, if v does not fit in or the subscript is wrong. */
int packed_store(s1_ptr s, object subscript, object v)
{
	intptr_t i = packed_place(s, subscript);
	double d;

	if (IS_TEXT_S1(s))
		return i >= 0 && text_store(s, i, v);
	if (i < 0 || !packable(v, PACKED_ALL_DBL(s) != 0, &d))
		return 0;
	PACKED_DATA(s)[i] = d;
	return 1;
}

/* As SequenceCopy(), but the copy of a packed sequence is packed too */
s1_ptr CopyToChange(s1_ptr a)
{
	s1_ptr c;
	intptr_t n;

	if (!IS_PACKED_S1(a))
		return SequenceCopy(a);
	if (IS_TEXT_S1(a)) {
		c = text_copy(a);
		DeRefSP(a);
		return c;
	}
	n = PACKED_LEN(a);
	c = new_packed(n, 0, PACKED_ALL_DBL(a) != 0);
	memcpy(PACKED_DATA(c), PACKED_DATA(a), n * sizeof(double));
	DeRefSP(a);
	return c;
}

/* Both sides come from memory, even a single number. Told that a divisor
   stays the same, the compiler may multiply by 1/divisor under -ffast-math,
   which rounds differently. */
static __attribute__((noinline)) void packed_arith(int fn, double *c, const double *x,
                                                   const double *y, intptr_t n)
{
	intptr_t i;

	switch (fn) {
		case PLUS:     for (i = 0; i < n; i++) c[i] = x[i] + y[i]; break;
		case MINUS:    for (i = 0; i < n; i++) c[i] = x[i] - y[i]; break;
		case MULTIPLY: for (i = 0; i < n; i++) c[i] = x[i] * y[i]; break;
		default:       for (i = 0; i < n; i++) c[i] = x[i] / y[i]; break;
	}
}

static __attribute__((noinline)) void packed_test(int fn, object_ptr c, const double *x,
                                                  const double *y, intptr_t n)
{
	intptr_t i;

	switch (fn) {
		case LESS:      for (i = 0; i < n; i++) c[i] = x[i] <  y[i]; break;
		case GREATEREQ: for (i = 0; i < n; i++) c[i] = x[i] >= y[i]; break;
		case EQUALS:    for (i = 0; i < n; i++) c[i] = x[i] == y[i]; break;
		case NOTEQ:     for (i = 0; i < n; i++) c[i] = x[i] != y[i]; break;
		case LESSEQ:    for (i = 0; i < n; i++) c[i] = x[i] <= y[i]; break;
		default:        for (i = 0; i < n; i++) c[i] = x[i] >  y[i]; break;
	}
}

/* One side of an operation: where its numbers are */
struct packed_side {
	const double *data;     /* a packed sequence's own, or else NULL */
	object_ptr elems;       /* an ordinary sequence's, or NULL for one number */
	double block[PACK_BLOCK];
};

/* Fills in p. Returns 0 if x is not all numbers, or not n of them. */
static int packed_side(struct packed_side *p, object x, intptr_t n)
{
	int k;

	p->data = NULL;
	p->elems = NULL;
	if (IS_SEQUENCE(x)) {
		s1_ptr s = SEQ_PTR(x);
		if (IS_PACKED_S1(s)) {
			p->data = PACKED_DATA(s);
			return PACKED_LEN(s) == n;
		}
		p->elems = s->base + 1;
		return s->length == n && all_atoms(p->elems, n);
	}
	if (!IS_ATOM(x))
		return 0;
	p->block[0] = IS_ATOM_INT(x) ? (double)x : (double)DBL_PTR(x)->dbl;
	for (k = 1; k < PACK_BLOCK && k < n; k++)
		p->block[k] = p->block[0];
	return 1;
}

static inline const double *side_block(struct packed_side *p, intptr_t at, int count)
{
	int k;

	if (p->data)
		return p->data + at;
	if (p->elems) {
		for (k = 0; k < count; k++) {
			object x = p->elems[at + k];
			p->block[k] = IS_ATOM_INT(x) ? (double)x : (double)DBL_PTR(x)->dbl;
		}
	}
	return p->block;
}

/* Whether x, one side of an operation, is all doubles */
static int side_all_dbl(object x)
{
	if (IS_SEQUENCE(x)) {
		s1_ptr s = SEQ_PTR(x);
		intptr_t i;
		if (IS_PACKED_S1(s))
			return PACKED_ALL_DBL(s) != 0;
		for (i = 1; i <= s->length; i++)
			if (!IS_BOXED_DBL(s->base[i]))
				return 0;
		return 1;
	}
	return IS_BOXED_DBL(x);
}

/* fn of a and b, at least one a sequence, as doubles; or NOVALUE if that cannot
   be done, or if neither is packed and the result is better not packed either.
   Every pair must have a fraction in it: then each result is one that unpacked
   arithmetic would also do in doubles. The result is written over old when that is a or b and nothing else refers to it: it
   then has one more reference, as from binary_op_to(). */
static __attribute__((noinline)) object packed_do(int fn, int compares, object a, object b,
                                                  object old, intptr_t n);

static object packed_op(int fn, object a, object b, object old)
{
	intptr_t n;
	int compares;

	switch (fn) {
		case PLUS: case MINUS: case MULTIPLY: case DIVIDE:
			compares = 0;
			break;
		case LESS: case GREATEREQ: case EQUALS: case NOTEQ: case LESSEQ: case GREATER:
			compares = 1;
			break;
		default:
			return NOVALUE;
	}
	if (is_text(a))
		a = MAKE_SEQ(text_as_list(SEQ_PTR(a)));
	if (is_text(b))
		b = MAKE_SEQ(text_as_list(SEQ_PTR(b)));
	n = SEQ_LEN(IS_SEQUENCE(a) ? a : b);
	if (!EITHER_PACKED(a, b)) {
		if (compares || !may_pack(n))
			return NOVALUE;
	}
	if (!side_all_dbl(a) && !side_all_dbl(b))
		return NOVALUE;
	return packed_do(fn, compares, a, b, old, n);
}

static object packed_do(int fn, int compares, object a, object b, object old, intptr_t n)
{
	struct packed_side x, y;
	intptr_t i;
	s1_ptr r;

	if (!packed_side(&x, a, n) || !packed_side(&y, b, n))
		return NOVALUE;
	if (fn == DIVIDE) {
		for (i = 0; i < n; i += PACK_BLOCK) {
			int k, count = n - i < PACK_BLOCK ? (int)(n - i) : PACK_BLOCK, zero = 0;
			const double *yp = side_block(&y, i, count);
			for (k = 0; k < count; k++)
				zero |= yp[k] == 0.0;
			if (zero)
				return NOVALUE;  /* the ordinary way reports it */
		}
	}
	if (compares)
		r = NewS1(n);
	else if ((old == a || old == b) && IS_SEQUENCE(old) && IS_PACKED_S1(SEQ_PTR(old))
	         && SEQ_PTR(old)->ref == 1) {
		r = SEQ_PTR(old);
		r->ref = 2;
	}
	else
		r = new_packed(n, 0, 1);
	for (i = 0; i < n; i += PACK_BLOCK) {
		int count = n - i < PACK_BLOCK ? (int)(n - i) : PACK_BLOCK;
		const double *xp = side_block(&x, i, count), *yp = side_block(&y, i, count);
		if (compares)
			packed_test(fn, r->base + 1 + i, xp, yp, count);
		else
			packed_arith(fn, PACKED_DATA(r) + i, xp, yp, count);
	}
	if (!compares) {
		/* the reads so far still count */
		r->cleanup = (cleanup_ptr)((uintptr_t)r->cleanup | 2);
		note_maker(r);
	}
	return MAKE_SEQ(r);
}

/* fn of a sequence, as doubles, or NOVALUE as from packed_op() */
static __attribute__((noinline)) object packed_unary(int fn, object a)
{
	struct packed_side side;
	s1_ptr s = SEQ_PTR(a), r;
	intptr_t i, at, n = SEQ_LEN(a);
	double *c;

	if (fn == FLOOR && IS_PACKED_S1(s) && PACKED_ALL_DBL(s)) {
		const double *x = PACKED_DATA(s);
		r = NewS1(n);
		for (i = 0; i < n; i++) {
			struct d t;
			t.dbl = (eudouble)x[i];
			r->base[i + 1] = De_floor(&t);
		}
		return MAKE_SEQ(r);
	}
	if (!IS_PACKED_S1(s) && !may_pack(n))
		return NOVALUE;
	switch (fn) {
		case UMINUS:
			if (!side_all_dbl(a))  /* the others make a double of an integer */
				return NOVALUE;
			break;
		case SQRT: case SIN: case COS: case TAN: case ARCTAN:
			break;
		default:
			return NOVALUE;
	}
	if (!packed_side(&side, a, n))
		return NOVALUE;
	r = new_packed(n, 0, 1);
	c = PACKED_DATA(r);
	for (at = 0; at < n; at += PACK_BLOCK, c += PACK_BLOCK) {
		int count = n - at < PACK_BLOCK ? (int)(n - at) : PACK_BLOCK, bad = 0;
		const double *x = side_block(&side, at, count);
		switch (fn) {
			case UMINUS: for (i = 0; i < count; i++) c[i] = -x[i]; break;
			case SQRT:
				for (i = 0; i < count; i++) {
					bad |= x[i] < 0;
					c[i] = sqrt(x[i]);
				}
				if (bad) {  /* the ordinary way reports it */
					DeRefSP(r);
					return NOVALUE;
				}
				break;
			case SIN:    for (i = 0; i < count; i++) c[i] = sin(x[i]); break;
			case COS:    for (i = 0; i < count; i++) c[i] = cos(x[i]); break;
			case TAN:    for (i = 0; i < count; i++) c[i] = tan(x[i]); break;
			default:     for (i = 0; i < count; i++) c[i] = atan(x[i]); break;
		}
	}
	note_maker(r);
	return MAKE_SEQ(r);
}

/* *target = the elements of s from place start (from 0), n of them, with room
   for some more */
static void packed_part(object_ptr target, s1_ptr s, intptr_t start, intptr_t n, intptr_t room)
{
	s1_ptr r;

	if (n == 0)
		r = NewS1(0);
	else {
		r = new_packed(n, room, PACKED_ALL_DBL(s) != 0);
		memcpy(PACKED_DATA(r), PACKED_DATA(s) + start, n * sizeof(double));
	}
	ASSIGN_SEQ(target, r);
}

/* Makes *target the packed sequence a with more elements to come after it, and
   returns it for the caller to put them in: a itself if *target is the only
   reference to it, else a copy. */
static s1_ptr packed_grow(object_ptr target, object a, intptr_t more)
{
	s1_ptr s = SEQ_PTR(a);
	intptr_t n = PACKED_LEN(s), room = EXTRA_EXPAND(n + more) - n;
	int all_dbl = PACKED_ALL_DBL(s) != 0;

	if (a != *target || s->ref != 1) {
		packed_part(target, s, 0, n, room);
		s = SEQ_PTR(*target);
	}
	else if (s->postfill < more) {
		intptr_t before = s->base - (object_ptr)s;
		s = (s1_ptr)ERealloc((char *)s, (before + n + room + 2) * sizeof(object));
		s->base = (object_ptr)s + before;
		s->postfill = room;
		*target = MAKE_SEQ(s);
	}
	s->postfill -= more;
	s->cleanup = PACKED_MARK(n + more, all_dbl);
	return s;
}

/* Append() to a packed sequence; 0 if v does not fit in */
static int packed_append(object_ptr target, object a, object v)
{
	intptr_t n = PACKED_LEN(SEQ_PTR(a));
	double d;

	if (IS_TEXT_S1(SEQ_PTR(a)))
		return text_append(target, a, v);
	if ((uint64_t)n >= PACKED_LEN_MAX || !packable(v, PACKED_ALL_DBL(SEQ_PTR(a)) != 0, &d))
		return 0;
	PACKED_DATA(packed_grow(target, a, 1))[n] = d;
	DeRef(v);
	return 1;
}

/* Concat() of two sequences, at least one packed; 0 if it cannot be done */
static int packed_concat(object_ptr target, object a, object b)
{
	s1_ptr s = SEQ_PTR(a), t = SEQ_PTR(b);
	int packed_a = IS_PACKED_S1(s), packed_b = IS_PACKED_S1(t), all_dbl;
	intptr_t i, na, nb;
	double *p, d;

	if (IS_TEXT_S1(s) || IS_TEXT_S1(t))
		return text_concat(target, a, b);
	/* with nothing to add, the other one is the result */
	if ((!packed_a && s->length == 0) || (!packed_b && t->length == 0)) {
		object r = packed_a ? a : b;
		RefDS(r);
		DeRef(*target);
		*target = r;
		return 1;
	}
	if (!packed_a || a == b || (uint64_t)PACKED_LEN(s) + SEQ_LEN(b) > PACKED_LEN_MAX)
		return 0;
	na = PACKED_LEN(s);
	all_dbl = PACKED_ALL_DBL(s) != 0;
	if (packed_b) {
		if ((PACKED_ALL_DBL(t) != 0) != all_dbl)
			return 0;
		nb = PACKED_LEN(t);
		/* b may be *target, which packed_grow() lets go of */
		RefDS(b);
		p = PACKED_DATA(packed_grow(target, a, nb));
		memcpy(p + na, PACKED_DATA(t), nb * sizeof(double));
		DeRefDS(b);
		return 1;
	}
	nb = t->length;
	for (i = 1; i <= nb; i++)
		if (!packable(t->base[i], all_dbl, &d))
			return 0;
	RefDS(b);
	p = PACKED_DATA(packed_grow(target, a, nb)) + na - 1;
	for (i = 1; i <= nb; i++)
		packable(t->base[i], all_dbl, p + i);
	DeRefDS(b);
	return 1;
}

/* compare() of two packed sequences */
object packed_compare(s1_ptr a, s1_ptr b)
{
	intptr_t i, na = PACKED_LEN(a), nb = PACKED_LEN(b), n = na < nb ? na : nb;
	const double *x = PACKED_DATA(a), *y = PACKED_DATA(b);

	for (i = 0; i < n; i++)
		if (!(x[i] == y[i]))
			return x[i] < y[i] ? -1 : 1;
	return na < nb ? -1 : na == nb ? 0 : 1;
}

#ifdef ERUNTIME
static object unary_op_in(int fn, object a);
object unary_op(int fn, object a)
{
	SET_STATEMENT();
	return unary_op_in(fn, a);
}
static
#else
#	define unary_op_in unary_op
#endif
object unary_op_in(int fn, object a)
/* recursive evaluation of a unary op
   c may be the same as a. ATOM_INT case handled in-line by caller */
{
	int length;
	object_ptr ap, cp;
	object x;
	s1_ptr c;
	object (*int_fn)();
	int mark = held_count;

	if (IS_ATOM_DBL(a))
		return (*optable[fn].dblfn)(DBL_PTR(a));

	else {
		if (IS_MAP(a))
			MapInExpression();
		if (IS_ROUTINE(a))
			RoutineInExpression();
		/* a must be a SEQUENCE */
		if (is_text(a))
			a = MAKE_SEQ(text_as_list(SEQ_PTR(a)));
		if ((pack_results || IS_PACKED_S1(SEQ_PTR(a))) && (x = packed_unary(fn, a)) != NOVALUE)
			return x;
		a = (object)SEQ_PTR_U(a);
		length = ((s1_ptr)a)->length;
		c = NewS1(length);
		HOLD_RESULT(c, length);
		cp = c->base;
		ap = ((s1_ptr)a)->base;
		int_fn = optable[fn].intfn;
		while (TRUE) {
			x = *(++ap);
			if (IS_ATOM_INT(x)) {
				*(++cp) = (*int_fn)(INT_VAL(x));
			}
			else {
				if (x == NOVALUE)
					break;
				*(++cp) = unary_op_in(fn, x);
			}
		}
		held_count = mark;
		return MAKE_SEQ(c);
	}
}


object binary_op_a(int fn, object a, object b)
/* perform binary op on two atoms */
{
	struct d temp_d;

	if (IS_ATOM_INT(a)) {
		if (IS_ATOM_INT(b)){
			return (*optable[fn].intfn)(INT_VAL(a), INT_VAL(b));
		}
		else {
			temp_d.dbl = (eudouble)INT_VAL(a);
			return (*optable[fn].dblfn)(&temp_d, DBL_PTR(b));
		}
	}
	else {
		if (IS_ATOM_INT(b)) {
			temp_d.dbl = (eudouble)INT_VAL(b);
			return (*optable[fn].dblfn)(DBL_PTR(a), &temp_d);
		}
		else
			return (*optable[fn].dblfn)(DBL_PTR(a), DBL_PTR(b));
	}
}


/* Applies fn to two integers. The common operations are done here rather
   than through optable, so that the element loops in binary_op() have no
   indirect call; the switch is loop-invariant and the compiler can hoist it. */
static inline object int_op(int fn, object (*int_fn)(), object a, object b)
{
	object c;

	switch (fn) {
		case PLUS:      c = a + b; break;
		case MINUS:     c = a - b; break;
		case LESS:      return a <  b;
		case GREATEREQ: return a >= b;
		case EQUALS:    return a == b;
		case NOTEQ:     return a != b;
		case LESSEQ:    return a <= b;
		case GREATER:   return a >  b;
		default:        return (*int_fn)(a, b);
	}
	/* in unsigned arithmetic: signed overflow lets the compiler drop the test */
	if ((intptr_t)((uintptr_t)c + (uintptr_t)HIGH_BITS) < 0)
		return MAKE_INT(c);
	return (object)NewDouble((eudouble)c);
}

const char *comparison_hint(int fn)
/* The line after "sequence lengths are not the same", for those who meant to ask
   something about the lists as a whole */
{
	switch (fn) {
		case EQUALS:
			return "\n= compares element by element. To ask whether two values are the same, use ==";
		case NOTEQ:
			return "\n!= compares element by element. To ask whether two values differ, use not (a == b)";
		case LESS:
		case GREATER:
		case LESSEQ:
		case GREATEREQ:
			return "\nThis compares element by element. To ask which of two lists comes first, use compare(a, b)";
	}
	return "";
}

#ifdef ERUNTIME
static object binary_op_in(int fn, object a, object b);
object binary_op(int fn, object a, object b)
{
	SET_STATEMENT();
	return binary_op_in(fn, a, b);
}
static
#else
#	define binary_op_in binary_op
#endif
object binary_op_in(int fn, object a, object b)
/* Recursively calculates fn of a and b. */
/* Caller must handle INT:INT case */
{
	int length;
	object_ptr ap, bp, cp;
	struct d temp_d;
	s1_ptr c;
	object (*int_fn)();
	object x;
	int mark = held_count;

	/* handle all ATOM:ATOM cases except INT:INT - not allowed
	   n.b. IS_ATOM_DBL actually only distinguishes ATOMS from the rest */
	if (IS_ATOM_INT(a) && IS_ATOM_DBL(b)) {
		/* in test above b can't be an int if a is */
		temp_d.dbl = (eudouble)INT_VAL(a);
		return (*optable[fn].dblfn)(&temp_d, DBL_PTR(b));
	}
	else if (IS_ATOM_DBL(a)) {
		/* a could be an int, but then b must be a sequence */
		if (IS_ATOM_INT(b)) {
			temp_d.dbl = (eudouble)INT_VAL(b);
			return (*optable[fn].dblfn)(DBL_PTR(a), &temp_d);
		}
		else if (IS_ATOM_DBL(b))  {
			return (*optable[fn].dblfn)(DBL_PTR(a), DBL_PTR(b));
		}
	}

	if (IS_MAP(a) || IS_MAP(b))
		MapInExpression();
	if (IS_ROUTINE(a) || IS_ROUTINE(b))
		RoutineInExpression();

	if (WORTH_PACKING(a, b) && (x = packed_op(fn, a, b, NOVALUE)) != NOVALUE)
		return x;
	/* result is a sequence: quickly, when every element is a number */
	x = seq_op_new(fn, a, b);
	if (x != NOVALUE)
		return x;
	int_fn = optable[fn].intfn;
	if (IS_ATOM(a)) {
		/* b must be a sequence */
		b = (object)SEQ_PTR_U(b);
		length = ((s1_ptr)b)->length;
		c = NewS1(length);
		HOLD_RESULT(c, length);
		cp = c->base;
		bp = ((s1_ptr)b)->base;
		if (IS_ATOM_INT(a)) {
			while (TRUE) {
				x = *(++bp);
				if (IS_ATOM_INT(x)) {
					*(++cp) = int_op(fn, int_fn, INT_VAL(a), INT_VAL(x));
				}
				else {
					if (x == NOVALUE)
						break;
					*(++cp) = binary_op_in(fn, a, x);
				}
			}
		}
		else {
			// a is not an integer
			while (--length >= 0) {
				*(++cp) = binary_op_in(fn, a, *(++bp));
			}
		}
	}
	else if (IS_ATOM(b)) {
		/* a must be a sequence */
		a = (object)SEQ_PTR_U(a);
		length = ((s1_ptr)a)->length;
		c = NewS1(length);
		HOLD_RESULT(c, length);
		cp = c->base;
		ap = ((s1_ptr)a)->base;
		if (IS_ATOM_INT(b)) {
			while (TRUE) {
				x = *(++ap);
				if (IS_ATOM_INT(x)) {
					*(++cp) = int_op(fn, int_fn, INT_VAL(x), INT_VAL(b));
				}
				else {
					if (x == NOVALUE)
						break;
					*(++cp) = binary_op_in(fn, x, b);
				}
			}
		}
		else {
			// b is not an integer
			while (--length >= 0) {
				*(++cp) = binary_op_in(fn, *(++ap), b);
			}
		}
	}
	else {
		/* a and b must both be sequences */
		a = (object)SEQ_PTR_U(a);
		b = (object)SEQ_PTR_U(b);
		length = ((s1_ptr)a)->length;
		if (length != ((s1_ptr)b)->length) {
			RTFatal("sequence lengths are not the same (%ld != %ld)%s",
					length, ((s1_ptr)b)->length, comparison_hint(fn));
		}
		c = NewS1(length);
		HOLD_RESULT(c, length);
		cp = c->base;
		ap = ((s1_ptr)a)->base;
		bp = ((s1_ptr)b)->base+1;
		while (TRUE) {
			x = *(++ap);
			if (IS_ATOM_INT(x) && IS_ATOM_INT(*bp)) {
				*(++cp) = int_op(fn, int_fn, INT_VAL(x), INT_VAL(*bp++));
			}
			else {
				if (x == NOVALUE)
					break;
				*(++cp) = binary_op_in(fn, x, *bp++);
			}
		}
	}
	held_count = mark;
	return MAKE_SEQ(c);
}

/* Sequence arithmetic that writes the result over an operand.

   c = c + d makes a new sequence for the result and then lets go of the old c.
   When nothing else refers to the old c, binary_op_to() writes the result over
   it instead. It also changes a fraction where it is, when nothing else refers
   to it, rather than make a new one.

   This is done only for operations that cannot fail on numbers, and only when
   every element is a number. So if anything goes wrong, nothing has changed. */

/* op_over() and what it calls are built once for each operation, so that no
   loop has to look at which operation it does */
#if defined(__GNUC__) || defined(__clang__)
#	define ALWAYS_INLINE inline __attribute__((always_inline))
#else
#	define ALWAYS_INLINE inline
#endif

/* the top bit is set if x is not an integer: a pointer has 10 in its top two bits */
#define NOT_INT(x) ((uintptr_t)(x) & ~((uintptr_t)(x) << 1))
#define TOP_BIT ((uintptr_t)1 << (sizeof(uintptr_t) * 8 - 1))
#if INTPTR_MAX == INT32_MAX
#	define MUL_LIMIT ((uintptr_t)0x4000)      /* 2^14 * 2^14 is below 2^30 */
#else
#	define MUL_LIMIT ((uintptr_t)0x40000000)  /* 2^30 * 2^30 is below 2^62 */
#endif

static int reusable_op(int fn)
{
	switch (fn) {
		case PLUS: case MINUS: case MULTIPLY:
		case LESS: case GREATEREQ: case EQUALS: case NOTEQ: case LESSEQ: case GREATER:
			return 1;
	}
	return 0;
}

/* 1 if every element is an atom. A sequence or a map has 100 in its top three
   bits; the test is in bits only, so that the compiler can do several at once. */
static int all_atoms(object_ptr p, intptr_t n)
{
	uintptr_t found = 0;
	intptr_t i;

	for (i = 0; i < n; i++) {
		uintptr_t x = (uintptr_t)p[i];
		found |= x & ~(x << 1) & ~(x << 2);
	}
	return (intptr_t)found >= 0;
}

/* Does whole numbers 16 at a time. Returns how many elements it did; it stops
   at a group with something else in it, before it has changed anything there. */
#define GROUP_LOOP(Y, EXPR, CHECK)                                       \
	for (i = 0; i + 16 <= n; i += 16) {                                      \
		uintptr_t bad = 0, t[16];                                            \
		int k;                                                               \
		for (k = 0; k < 16; k++) {                                           \
			uintptr_t x = xp[i + k], y = Y, c = EXPR;                        \
			bad |= NOT_INT(x) | NOT_INT(y) | (CHECK);                        \
			t[k] = c;                                                        \
		}                                                                    \
		if ((intptr_t)bad < 0)                                               \
			break;                                                           \
		memcpy(cp + i, t, sizeof t);                                         \
	}
/* a loop for each kind of right side, so that the compiler can do several at once */
#define GROUPS(EXPR, CHECK)                                                  \
	if (yp) { GROUP_LOOP(yp[i + k], EXPR, CHECK) }                           \
	else    { GROUP_LOOP(yb, EXPR, CHECK) }

static ALWAYS_INLINE intptr_t int_groups(int fn, object_ptr cp, object_ptr xp, object_ptr yp,
                           object yb, intptr_t n)
{
	intptr_t i = 0;

	switch (fn) {
		/* c is out of range when its top two bits differ */
		case PLUS:      GROUPS(x + y, c ^ (c << 1)) break;
		case MINUS:     GROUPS(x - y, c ^ (c << 1)) break;
		/* the product is in range when both are within MUL_LIMIT of 0 */
		case MULTIPLY:  GROUPS(x * y, -(uintptr_t)(((x + MUL_LIMIT) | (y + MUL_LIMIT)) >= 2 * MUL_LIMIT) & TOP_BIT) break;
		case LESS:      GROUPS((intptr_t)x <  (intptr_t)y, 0) break;
		case GREATEREQ: GROUPS((intptr_t)x >= (intptr_t)y, 0) break;
		case EQUALS:    GROUPS(x == y, 0) break;
		case NOTEQ:     GROUPS(x != y, 0) break;
		case LESSEQ:    GROUPS((intptr_t)x <= (intptr_t)y, 0) break;
		case GREATER:   GROUPS((intptr_t)x >  (intptr_t)y, 0) break;
	}
	return i;
}
#undef GROUPS
#undef GROUP_LOOP
#undef MUL_LIMIT
#undef TOP_BIT

/* fn of two atoms, at least one not an integer. old is the element that the
   result replaces: it is reused if it is a fraction that nothing else uses. */
static ALWAYS_INLINE object atom_op_over(int fn, object x, object y, object old)
{
	eudouble a = IS_ATOM_INT(x) ? (eudouble)x : DBL_PTR(x)->dbl;
	eudouble b = IS_ATOM_INT(y) ? (eudouble)y : DBL_PTR(y)->dbl;
	eudouble r;
	object result;

	switch (fn) {
		case PLUS:      r = a + b; break;
		case MINUS:     r = a - b; break;
		case MULTIPLY:  r = a * b; break;
		case LESS:      result = a <  b; goto compared;
		case GREATEREQ: result = a >= b; goto compared;
		case EQUALS:    result = a == b; goto compared;
		case NOTEQ:     result = a != b; goto compared;
		case LESSEQ:    result = a <= b; goto compared;
		default:        result = a >  b; goto compared;
	}
	if (!IS_ATOM_INT(old) && DBL_PTR(old)->ref == 1 && DBL_PTR(old)->cleanup == 0) {
		DBL_PTR(old)->dbl = r;
		return old;
	}
	result = NewDouble(r);
	DeRef(old);
	return result;
compared:
	DeRef(old);
	return result;
}

/* cp[i] = xp[i] fn (yp ? yp[i] : yb). When fresh, cp is a new sequence to fill,
   and an element may be a sequence. Otherwise cp is xp or yp, its old values
   are replaced, and every element is an atom. */
static ALWAYS_INLINE void op_over(int fn, int fresh, object_ptr cp, object_ptr xp,
                    object_ptr yp, object yb, intptr_t n)
{
	object (*int_fn)() = optable[fn].intfn;
	intptr_t i = 0;

	while (i < n) {
		intptr_t stop;

		i += int_groups(fn, cp + i, xp + i, yp ? yp + i : NULL, yb, n - i);
		/* the group that held something else, or what is left */
		stop = i + 16 < n ? i + 16 : n;
		for (; i < stop; i++) {
			object x = xp[i], y = yp ? yp[i] : yb;
			if (IS_ATOM_INT(x) && IS_ATOM_INT(y))
				cp[i] = int_op(fn, int_fn, INT_VAL(x), INT_VAL(y));
			else if (fresh && !(IS_ATOM(x) && IS_ATOM(y)))
				cp[i] = binary_op(fn, x, y);  /* as it always was, in order */
			else
				cp[i] = atom_op_over(fn, x, y, fresh ? 0 : cp[i]);
		}
	}
}

/* As binary_op(). old is the value that the result will replace; the caller
   lets go of it afterwards. When old is a or b, and nothing else refers to it,
   the result is written over it, and returned with one more reference, which
   the caller then lets go of. */
#define OP_OVER(f, fresh, cp, xp, yp, yb, n) do { switch (f) {                 \
	case PLUS:      op_over(PLUS, fresh, cp, xp, yp, yb, n); break;              \
	case MINUS:     op_over(MINUS, fresh, cp, xp, yp, yb, n); break;             \
	case MULTIPLY:  op_over(MULTIPLY, fresh, cp, xp, yp, yb, n); break;          \
	case LESS:      op_over(LESS, fresh, cp, xp, yp, yb, n); break;              \
	case GREATEREQ: op_over(GREATEREQ, fresh, cp, xp, yp, yb, n); break;         \
	case EQUALS:    op_over(EQUALS, fresh, cp, xp, yp, yb, n); break;            \
	case NOTEQ:     op_over(NOTEQ, fresh, cp, xp, yp, yb, n); break;             \
	case LESSEQ:    op_over(LESSEQ, fresh, cp, xp, yp, yb, n); break;            \
	default:        op_over(GREATER, fresh, cp, xp, yp, yb, n); } } while (0)

/* the operation with its sides swapped (a < b is b > a), or -1 if there is none */
static int swapped_op(int fn)
{
	switch (fn) {
		case LESS:      return GREATER;
		case GREATER:   return LESS;
		case LESSEQ:    return GREATEREQ;
		case GREATEREQ: return LESSEQ;
		case MINUS:     return -1;
	}
	return fn;
}

/* binary_op() for a sequence and a sequence or an atom, into a new sequence.
   Returns NOVALUE when it cannot: for other operations, a - s, or sequences
   of different lengths, which binary_op() reports. */
object seq_op_new(int fn, object a, object b)
{
	object_ptr xp, yp = NULL;
	object yb = 0;
	intptr_t n;
	s1_ptr r;
	int can_fail;

	if (!reusable_op(fn))
		return NOVALUE;
	if (IS_SEQUENCE(a)) {
		n = SEQ_PTR_U(a)->length;
		xp = SEQ_PTR_U(a)->base + 1;
		if (IS_SEQUENCE(b)) {
			if (SEQ_PTR_U(b)->length != n)
				return NOVALUE;
			yp = SEQ_PTR_U(b)->base + 1;
		}
		else if (IS_ATOM(b))
			yb = b;
		else
			return NOVALUE;
	}
	else if (IS_ATOM(a) && IS_SEQUENCE(b)) {
		/* a fn b[i] is b[i] (swapped fn) a */
		fn = swapped_op(fn);
		if (fn < 0)
			return NOVALUE;
		n = SEQ_PTR_U(b)->length;
		xp = SEQ_PTR_U(b)->base + 1;
		yb = a;
	}
	else
		return NOVALUE;
	r = NewS1(n);
	/* it can only fail when an element is not a number */
	can_fail = catching && !(all_atoms(xp, n) && (yp == NULL || all_atoms(yp, n)));
	if (can_fail)
		HOLD_RESULT(r, n);
	OP_OVER(fn, 1, r->base + 1, xp, yp, yb, n);
	if (can_fail)
		held_count--;
	return MAKE_SEQ(r);
}

#ifdef ERUNTIME
static object binary_op_to_in(int fn, object a, object b, object old);
object binary_op_to(int fn, object a, object b, object old)
{
	SET_STATEMENT();
	return binary_op_to_in(fn, a, b, old);
}
static
#else
#	define binary_op_to_in binary_op_to
#endif
object binary_op_to_in(int fn, object a, object b, object old)
{
	s1_ptr s;
	intptr_t n;

	if ((old != a && old != b) || a == b || !IS_SEQUENCE(old) || !reusable_op(fn))
		return binary_op_in(fn, a, b);
	if (WORTH_PACKING(a, b)) {
		object x = (!IS_ATOM(a) && !IS_SEQUENCE(a)) || (!IS_ATOM(b) && !IS_SEQUENCE(b)) ? NOVALUE : packed_op(fn, a, b, old);
		if (x != NOVALUE)
			return x;
		if (EITHER_PACKED(a, b))
			return binary_op_in(fn, a, b);
	}
	s = SEQ_PTR_U(old);
	if (s->ref != 1 || s->cleanup != 0)
		return binary_op_in(fn, a, b);
	n = s->length;
	if (!all_atoms(s->base + 1, n))
		return binary_op_in(fn, a, b);
	if (old == a) {
		if (IS_SEQUENCE(b)) {
			if (SEQ_PTR_U(b)->length != n || !all_atoms(SEQ_PTR_U(b)->base + 1, n))
				return binary_op_in(fn, a, b);
			OP_OVER(fn, 0, s->base + 1, s->base + 1, SEQ_PTR_U(b)->base + 1, 0, n);
		}
		else if (IS_ATOM(b))
			OP_OVER(fn, 0, s->base + 1, s->base + 1, NULL, b, n);
		else
			return binary_op_in(fn, a, b);
	}
	else {
		if (IS_SEQUENCE(a)) {
			if (SEQ_PTR_U(a)->length != n || !all_atoms(SEQ_PTR_U(a)->base + 1, n))
				return binary_op_in(fn, a, b);
			OP_OVER(fn, 0, s->base + 1, SEQ_PTR_U(a)->base + 1, s->base + 1, 0, n);
		}
		else if (IS_ATOM(a) && swapped_op(fn) >= 0) {
			/* a fn c[i] is c[i] (swapped fn) a */
			int sw = swapped_op(fn);
			OP_OVER(sw, 0, s->base + 1, s->base + 1, NULL, a, n);
		}
		else if (IS_ATOM(a)) {
			/* a - c[i] */
			object_ptr p = s->base + 1;
			intptr_t i;
			for (i = 0; i < n; i++) {
				object y = p[i];
				if (IS_ATOM_INT(a) && IS_ATOM_INT(y))
					p[i] = int_op(fn, optable[fn].intfn, INT_VAL(a), INT_VAL(y));
				else
					p[i] = atom_op_over(fn, a, y, y);
			}
		}
		else
			return binary_op_in(fn, a, b);
	}
	s->ref = 2;
	return old;
}
#undef OP_OVER
#undef ALWAYS_INLINE

/* When hashing, we treat doubles differently from integers.  But if a 
 * double can be represented as an integer, we want to use that.
 * The range check comes first: a whole number outside MININT..MAXINT is not
 * a Euphoria integer, and casting a double beyond the range of object is
 * undefined behavior, which clang may fold into "is it a whole number".
 */
/* (A map counts as a number that is the same for equal maps, and a routine too.) */
#define IS_DOUBLE_AN_INTEGER( X ) \
if( IS_MAP( X ) ) X = (object)(neu_map_hash( MAP_PTR( X ) ) >> 2); else \
if( IS_ROUTINE( X ) ) X = (object)(neu_routine_hash( X ) >> 2); else \
if( !IS_ATOM_INT( X ) && IS_ATOM( X ) ){ \
	eudouble TMP_dbl = DBL_PTR( X )->dbl; \
	if( TMP_dbl >= MININT_DBL && TMP_dbl < MAXINT_DBL_PLUS1 && \
	    TMP_dbl == (eudouble)(object)TMP_dbl ){\
		X = (object)TMP_dbl;\
	}\
}\

unsigned int calc_adler32(object a)
{

	long lSLen;
	int tfi;
	union TF
	{
		double ieee_double;
		unsigned char tfc[8];
	} tf;
	unsigned int lA;
	unsigned int lB;
	unsigned int lC;

	object_ptr ap;
	object av;

	lA = 1;
	lB = 0;

	IS_DOUBLE_AN_INTEGER(a)
	if (IS_ATOM_INT(a)) {
		lA +=  a; if (lA >= 65521) lA %= 65521;
		lB +=  lA; if (lB >= 65521) lB %= 65521;
	}
	else if (IS_ATOM_DBL(a)) {
		tf.ieee_double = (DBL_PTR(a)->dbl);
		for(tfi = 0; tfi < 8; tfi++)
		{
			lA += tf.tfc[tfi]; if (lA >= 65521) lA %= 65521;
			lB += lA; if (lB >= 65521) lB %= 65521;
		}
	}
	else { /* input is a sequence */
		lSLen = SEQ_PTR_U(a)->length;

		ap = SEQ_PTR_U(a)->base;
		while (lSLen > 0) {
			av = *(++ap);
			if (av == NOVALUE) {
				break;  // we hit the end marker
			}

			IS_DOUBLE_AN_INTEGER(av)
			if (IS_ATOM_INT(av)) {
				lA += av; if (lA >= 65521) lA %= 65521;
				lB += lA; if (lB >= 65521) lB %= 65521;
			}
			else if (IS_ATOM_DBL(av)) {
				tf.ieee_double = (DBL_PTR(av)->dbl);
				for(tfi = 0; tfi < 8; tfi++)
				{
					lA += tf.tfc[tfi]; if (lA >= 65521) lA %= 65521;
					lB += lA; if (lB >= 65521) lB %= 65521;
				}
			}
			else {
				lC = calc_adler32(av);
				lA += lC & 0x0000FFFF; if (lA >= 65521) lA %= 65521;
				lB += (lC >> 16) & 0x0000FFFF; if (lB >= 65521) lB %= 65521;
			}
			lSLen--;
		}
	}

	return ((lB << 16) | lA);
}

// hsieh32 hash is Copyright 2004-2008 by Paul Hsieh , http://www.azillionmonkeys.com/qed/hash.html
// Used under his derivative license, which allows it in any program:
// http://www.azillionmonkeys.com/qed/license-derivative.html

#include "stdint.h"
#undef get16bits
#if defined(__X86__) || defined(__i386__)
#define get16bits(d) (*((const uint16_t *) (d)))
#endif

#if !defined (get16bits)
#define get16bits(d) ((((unsigned int)(((const uint8_t *)(d))[1])) << 8)\
                       +(unsigned int)(((const uint8_t *)(d))[0]) )
#endif


static unsigned int hsieh32(char *data, int len, unsigned int starthash)
{

 	int rem;
 	unsigned int tmp;
 	unsigned int hash;

    if (len <= 0 || data == NULL) return 0;
 	hash = starthash;
    rem = len & 3;
    len >>= 2;
    /* Main loop */
    for (;len > 0; len--) {
        hash  += get16bits (data);
        tmp    = (get16bits (data+2) << 11) ^ hash;
        hash   = (hash << 16) ^ tmp;
        data  += 4; // 2*sizeof (uint16_t);
        hash  += hash >> 11;
    }

    /* Handle end cases */
    switch (rem) {
        case 3: hash += get16bits (data);
                hash ^= hash << 16;
                hash ^= data[sizeof (uint16_t)] << 18;
                hash += hash >> 11;
                break;
        case 2: hash += get16bits (data);
                hash ^= hash << 11;
                hash += hash >> 17;
                break;
        case 1: hash += *data;
                hash ^= hash << 10;
                hash += hash >> 1;
    }

    /* Force "avalanching" of final 127 bits */
    hash ^= hash << 3;
    hash += hash >> 5;
    hash ^= hash << 4;
    hash += hash >> 17;
    hash ^= hash << 25;
    hash += hash >> 6;

    return hash;
}

char *hsieh_tempstr  = 0;
int   hsieh_tempsize = 0;
static uint32_t calc_hsieh32(object a)
{


	union TF
	{
		double ieee_double;
		int32_t    integer;
		char tfc[8];
	} tf;

	object_ptr ap;
	object av;
	char *sp;
	int slen;
 	uint32_t lHashVal;
	int has_string;

	sp = 0;
	IS_DOUBLE_AN_INTEGER(a)
	if (IS_ATOM_INT(a)) {
	 	tf.integer = a;
	 	lHashVal = hsieh32(tf.tfc, 4, a*2 - 1);
 	}
	else if (IS_ATOM_DBL(a)) {
 		tf.ieee_double = (DBL_PTR(a)->dbl);
 		lHashVal = hsieh32(tf.tfc, 8, 8);
	}
	else { /* input is a sequence */
		slen = SEQ_PTR_U(a)->length;
		if (slen == 0)
			return 0;

		lHashVal = slen;
		ap = SEQ_PTR_U(a)->base;
		// Check for a byte array first.
		has_string = 0;
		while (slen > 0) {
			av = *(++ap);
			slen--;
			if (av == NOVALUE) {
				break;  // we hit the end marker
			}

			IS_DOUBLE_AN_INTEGER(av)
			if (IS_ATOM_INT(av)) {
				if (av >= 0 && av <= 255) {
					if ( !has_string ){
						if(hsieh_tempstr == 0 || ( (SEQ_PTR_U(a)->length) > hsieh_tempsize) ) {
							hsieh_tempsize = SEQ_PTR_U(a)->length;
							if( hsieh_tempstr != 0 ){
								hsieh_tempstr = ERealloc( hsieh_tempstr, hsieh_tempsize );
							}
							else{
								hsieh_tempstr = EMalloc( hsieh_tempsize );
							}
						}
						sp = hsieh_tempstr;
						has_string = 1;
					}
					
					*sp = (char)av;
					sp++;
				}
				else {
					has_string = 0;
					break;
				}
			}
			else {
				has_string = 0;
				break;
			}
		}
		if (has_string != 0) {
			lHashVal = hsieh32( hsieh_tempstr, SEQ_PTR_U(a)->length, lHashVal);
		}
		else {
			slen = SEQ_PTR_U(a)->length;
			ap = SEQ_PTR_U(a)->base;
			while (slen > 0) {
				av = *(++ap);
				slen--;
				if (av == NOVALUE) {
					break;  // we hit the end marker
				}

				IS_DOUBLE_AN_INTEGER(av)
				if (IS_ATOM_INT(av)) {
				 	tf.integer = av;
				 	lHashVal = hsieh32(tf.tfc, 4, lHashVal);
				}
				else if (IS_ATOM_DBL(av)) {
					tf.ieee_double = (DBL_PTR(av)->dbl);
			 		lHashVal = hsieh32(tf.tfc, 8, lHashVal);
				}
				else {
					lHashVal ^= calc_hsieh32(av);
				}
			}
		}
	}


	return lHashVal;
}


static uint32_t calc_hsieh30(object a)
{

	uint32_t i32;
	
	i32 = calc_hsieh32(a);
	return (0x3FFFFFFF & (i32 + ((0xC0000000 & i32) >> 30)));
}

unsigned int calc_fletcher32(object a)
{

	long lSLen;
	int tfi;
	union TF
	{
		double ieee_double;
		unsigned short tfc[4];
	} tf;
	unsigned int lA;
	unsigned int lB;
	unsigned int lC;

	object_ptr ap;
	object av;

	lA = 1;
	lB = 0;

	IS_DOUBLE_AN_INTEGER(a)
	if (IS_ATOM_INT(a)) {
		lA +=  a;
		lB +=  lA;
	}
	else if (IS_ATOM_DBL(a)) {
		eudouble a_dbl = (DBL_PTR(a)->dbl);
		/* Only cast values that fit in an object: casting anything larger
		   is undefined behavior. */
		if( a_dbl >= -9223372036854775808.0 && a_dbl < 9223372036854775808.0 &&
		    a_dbl == (eudouble)(object)a_dbl ){
			a = (object) a_dbl;
			lA +=  a;
			lB +=  lA;
		}
		else{
			tf.ieee_double = a_dbl;
			for(tfi = 0; tfi < 4; tfi++)
			{
				lA += tf.tfc[tfi];
				lB += lA;
			}
		}
	}
	else { /* input is a sequence */
		int lChar;

		lSLen = SEQ_PTR_U(a)->length;
		lChar = -1;

		ap = SEQ_PTR_U(a)->base;
		while (lSLen > 0) {
			av = *(++ap);
			if (av == NOVALUE) {
				break;  // we hit the end marker
			}

			IS_DOUBLE_AN_INTEGER(av)
			
			if (IS_ATOM_INT(av)) {
				if (av < 256)
				{
					if (lChar == -1) {
						lChar = av;
					} else {
						lA += (av + lChar) << 8;
						lChar = -1;
						lB += lA;
					}
				}
				else
				{
					lA += av;
					lB += lA;
				}
			}
			else if (IS_ATOM_DBL(av)) {
				tf.ieee_double = (DBL_PTR(av)->dbl);
				for(tfi = 0; tfi < 4; tfi++)
				{
					lA += tf.tfc[tfi];
					lB += lA;
				}
			}
			else {
				lC = calc_fletcher32(av);
				lA += lC & 0x0000FFFF;
				lB += (lC >> 16) & 0x0000FFFF;
			}
			lSLen--;
		}
		if (lChar != -1) {
			lA += lChar << 8;
			lB += lA;
		}

	}

	return ((lB << 16) | lA);

}

#define rol(a,b) (((a) << b) | ((a) >> (32 - b)))
object calc_hash(object a, object b)
/* calculate the hash value of object a.
   b influences the style of hash calculated.
   b ==> -1 SHA256
   b ==> -3 Fletcher-32
   b ==> -4 Adler-32
   b ==> -5 Hsieh-32
   b ==> >=0 and  <1 69096 + b
   b ==> >=1 hash = (hash * b + x)

*/
{
	uint32_t lHashValue;
	int32_t lSLen;


	int32_t tfi;
	object lTemp;

	union TF
	{
		double ieee_double;
		struct dbllong
		{
			uint32_t a;
			uint32_t b;
		} ieee_uint;
		uint8_t ieee_char[8];
	} tf, seeder, prev;

	object_ptr ap, lp;
	object av, lv;

	IS_DOUBLE_AN_INTEGER(a)
	if (IS_MAP(b))
		b = (object)(neu_map_hash(MAP_PTR(b)) >> 2);
	else if (IS_ROUTINE(b))
		b = (object)(neu_routine_hash(b) >> 2);
	if (IS_ATOM_INT(b)) {
		if (b == -6)
			return calc_hsieh30(a);	// Will always return a Euphoria integer.

		if (b == -5)
			return make_atom32(calc_hsieh32(a));

		if (b == -4)
			return make_atom32(calc_adler32(a));

		if (b == -3)
			return make_atom32(calc_fletcher32(a));

		if (b == -1)
			return neu_sha256(a);

		if (b < 0)
			RTFatal("second argument of hash() must not be a negative integer.");
		
		if (b == 0)
		{
			if (IS_ATOM_INT(a)) {
				tf.ieee_double = 69096.0 + (double)a;
			}
			else if (IS_ATOM_DBL(a)) {
				tf.ieee_double = 3690961.0 + (DBL_PTR(a)->dbl);
			}
			else {
				tf.ieee_double = 196069.10 + (double)(SEQ_PTR_U(a)->length);
			}
			tf.ieee_uint.a &= MAXINT32;
			if (tf.ieee_uint.a == 0) {
				tf.ieee_uint.a = MAXINT32;
			}
			
			lTemp = calc_hash(a, (uint32_t)tf.ieee_uint.a);

			if (IS_ATOM_INT(lTemp)) {
				seeder.ieee_uint.a = lTemp;
				seeder.ieee_uint.b = rol(lTemp, 15);
			}
			else {
				seeder.ieee_double = (DBL_PTR(lTemp)->dbl);
			}
			DeRef(lTemp);
		}
		else {
			seeder.ieee_uint.a = b;
			seeder.ieee_uint.b = rol(b, 15);
		}
	}
	else if (IS_ATOM_DBL(b)) {
		seeder.ieee_double = (DBL_PTR(b)->dbl);
	}
	else {
		lTemp = calc_hash(b, 16063 + (uint32_t)(SEQ_PTR_U(b)->length));
		if (IS_ATOM_INT(lTemp)) {
			seeder.ieee_uint.a = lTemp;
			seeder.ieee_uint.b = rol(lTemp, 15);
		}
		else {
			seeder.ieee_double = (DBL_PTR(lTemp)->dbl);
		}
		DeRef(lTemp);
	}

	lHashValue = 0x193A74F1;

	for(tfi = 0; tfi < 8; tfi++)
	{
		if (seeder.ieee_char[tfi] == 0)
			seeder.ieee_char[tfi] = (uint8_t)(tfi * 171 + 1);
		seeder.ieee_char[tfi] += (tfi + 1) << 8;
		
		lHashValue = rol(lHashValue, 3) ^ seeder.ieee_char[tfi];
	}
	if (IS_ATOM_INT(a)) {
		tf.ieee_uint.a = a;
		tf.ieee_uint.b = rol(a, 15);
		for(tfi = 0; tfi < 8; tfi++)
		{
			if (tf.ieee_char[tfi] == 0)
				tf.ieee_char[tfi] = (uint8_t)(tfi * 171 + 1);
			lHashValue = rol(lHashValue, 3) ^ ((tf.ieee_char[tfi] + (tfi + 1)) << 8);
		}
	}
	else if (IS_ATOM_DBL(a)) {
		tf.ieee_double = ((DBL_PTR(a)->dbl));
		for(tfi = 0; tfi < 8; tfi++)
		{
			if (tf.ieee_char[tfi] == 0)
				tf.ieee_char[tfi] = (uint8_t)(tfi * 171 + 1);
			lHashValue = rol(lHashValue, 3) ^ ((tf.ieee_char[tfi] + (tfi + 1)) << 8);
		}
	}
	else { /* input is a sequence */
		lSLen = SEQ_PTR_U(a)->length;
		lHashValue += lSLen + 3;
		ap = SEQ_PTR_U(a)->base;
		lp = ap + lSLen + 1;
		while (lSLen > 0) {
			av = *(++ap);
			lv = *(--lp);
			if (av == NOVALUE) {
				break;  // we hit the end marker
			}

			for(tfi = 0; tfi < 8; tfi++)
			{
				lHashValue = rol(lHashValue, 3) ^ seeder.ieee_char[tfi];
			}

			IS_DOUBLE_AN_INTEGER( lv )
			if (IS_ATOM_INT(lv)) {
				prev.ieee_uint.a = lv;
				prev.ieee_uint.b = rol(lv, 15);
			}
			else if (IS_ATOM_DBL(lv)) {
				prev.ieee_double = (DBL_PTR(lv)->dbl);
			}
			else {
				lv = (uint32_t)(SEQ_PTR_U(lv)->length);
				prev.ieee_uint.a = lv;
				prev.ieee_uint.b = rol(lv, 15);
			}

			IS_DOUBLE_AN_INTEGER( av )
			if (IS_ATOM_INT(av)) {
				tf.ieee_uint.a = av;
				tf.ieee_uint.b = rol(av, 15);
			}
			else if (IS_ATOM_DBL(av)) {
				tf.ieee_double = DBL_PTR(av)->dbl;
			}
			else if (IS_SEQUENCE(av))
			{
				lTemp = calc_hash(av,b);
				if (IS_ATOM_INT(lTemp))
				{
					tf.ieee_uint.a = lTemp;
					tf.ieee_uint.b = rol(lTemp, 15);
				}
				else //	if (IS_ATOM_DBL(lTemp))
				{
					tf.ieee_double = (DBL_PTR(lTemp)->dbl);
				}
				DeRef(lTemp);
			}

			tf.ieee_uint.a += prev.ieee_uint.b;
			tf.ieee_uint.b += prev.ieee_uint.a;
			for(tfi = 0; tfi < 8; tfi++)
			{
				if (tf.ieee_char[tfi] == 0)
					tf.ieee_char[tfi] = (uint8_t)(tfi * 171 + 1);
				lHashValue = rol(lHashValue, 3) ^ ((tf.ieee_char[tfi] + (tfi + 1)) << 8);
			}
			lHashValue = rol(lHashValue,1);
			lSLen--;
		}
	}
	
	if (lHashValue  > MAXINT32 ) {
		return NewDouble((eudouble)lHashValue);
	}
	else {
		return (int32_t)MAKE_INT(lHashValue);
	}

}

object compare(object a, object b)
/* Compare general objects a and b. Return 0 if they are identical,
   1 if a > b, -1 if a < b. All atoms are less than all sequences, and
   those are less than all maps. The greatest are routines.
   The INT-INT case *must* be taken care of by the caller */
{
	object_ptr ap, bp;
	object av, bv;
	int length, lengtha, lengthb;
	eudouble da, db;
	int c;

	if (IS_ATOM(a)) {
		if (!IS_ATOM(b))
			return -1;
		if (IS_ATOM_INT(a)) {
			/* b *must* be a double */
			da = (eudouble)a;
			db = DBL_PTR(b)->dbl;
		}
		else {
			da = DBL_PTR(a)->dbl;
			if (IS_ATOM_INT(b))
				db = (eudouble)b;
			else
				db = DBL_PTR(b)->dbl;
		}
		return (da < db) ? -1: (da == db) ? 0: 1;
	}

	else if (IS_ROUTINE(a)) {
		return IS_ROUTINE(b) ? neu_routine_compare(a, b) : 1;
	}
	else if (!IS_SEQUENCE(a)) {
		return IS_ROUTINE(b) ? -1 : IS_MAP(b) ? neu_map_compare(MAP_PTR(a), MAP_PTR(b)) : 1;
	}
	else {
		/* a must be a SEQUENCE */
		if (!IS_SEQUENCE(b))
			return IS_ATOM(b) ? 1 : -1;
		if (is_text(a)) {
			if (is_text(b))
				return text_compare(SEQ_PTR(a), SEQ_PTR(b));
			return text_compare_list(SEQ_PTR(a), SEQ_PTR_U(b));
		}
		if (is_text(b))
			return -text_compare_list(SEQ_PTR(b), SEQ_PTR_U(a));
		if (IS_PACKED_S1(SEQ_PTR(a)) && IS_PACKED_S1(SEQ_PTR(b)))
			return packed_compare(SEQ_PTR(a), SEQ_PTR(b));
		a = (object)SEQ_PTR_U(a);
		b = (object)SEQ_PTR_U(b);
		ap = ((s1_ptr)a)->base;
		bp = ((s1_ptr)b)->base;
		lengtha = ((s1_ptr)a)->length;
		lengthb = ((s1_ptr)b)->length;
		if (lengtha < lengthb)
			length = lengtha;
		else
			length = lengthb;
		while (--length >= 0) {
			ap++;
			bp++;
			av = *ap;
			bv = *bp;
			if (av != bv) {
				if (IS_ATOM_INT(av) && IS_ATOM_INT(bv)) {
					if (av < bv)
						return -1;
					else
						return 1;
				}
				else {
					c = compare(av, bv);
					if (c != 0)
						return c;
				}
			}
		}
		return (lengtha < lengthb) ? -1: (lengtha == lengthb) ? 0: 1;
	}
}


object find(object a, s1_ptr b)
/* find object a as an element of sequence b */
{
	object_ptr bp;
	object bv;

	if (!IS_SEQUENCE(b))
		RTFatal("second argument of find() must be a sequence");
	if (is_text((object)b))
		return text_find(SEQ_PTR(b), 0, a) + 1;

	b = SEQ_PTR_U(b);
	bp = b->base;

	if (IS_ATOM_INT(a)) {
		eudouble da = (eudouble)0;
		int daok = 0;
		while (TRUE) {
			bv = *(++bp);
			if (IS_ATOM_INT(bv)) {
				if (a == bv)
					return bp - (object_ptr)b->base;
			}
			else if (!IS_ATOM(bv)) {
				continue;  // can't be equal so skip it.
			}
			else if (bv == NOVALUE) {
				break;  // we hit the end marker
			}
			else {  /* INT-DBL case */
				if (! daok) {
					da = (eudouble)a;
					daok = 1;
				}
				if (da == DBL_PTR(bv)->dbl)
					return bp - (object_ptr)b->base;
			}
		}
	}

	else if (IS_ATOM_DBL(a)) {
		eudouble da = DBL_PTR(a)->dbl;
		while (TRUE) {
			bv = *(++bp);
			if (IS_ATOM_INT(bv)) {
				if (da == (eudouble)bv) {  /* DBL-INT case */
					return bp - (object_ptr)b->base;
				}
			}
			else if (!IS_ATOM(bv)) {
				continue;  // can't be equal so skip it.
			}
			else if (bv == NOVALUE) {
				break;  // we hit the end marker
			}
			else {  /* DBL-DBL case */
				if (da == DBL_PTR(bv)->dbl)
					return bp - (object_ptr)b->base;
			}
		}
	}
	else { // a sequence, or a map or a routine (which have a length of 0 in their s1)

		int a_len;

		a_len = SEQ_LEN(a);
		while (TRUE) {
			bv = *(++bp);
			if (bv == NOVALUE) {
				break;  // we hit the end marker
			}

			if (!IS_ATOM(bv)) {
				if (a_len == SEQ_LEN(bv)) {
					/* a is SEQUENCE => not INT-INT case */
					if (equal_objects(a, bv))
						return bp - (object_ptr)b->base;
				}
			}
		}
	}

	return 0;
}


object e_match(s1_ptr a, s1_ptr b)
/* find sequence a as a slice within sequence b
   sequence a may not be empty */
{
	int ntries, len_remaining;
	object_ptr a1, b1, bp;
	object_ptr ai, bi;
	object av, bv;
	int lengtha, lengthb;

	if (!IS_SEQUENCE(a))
		RTFatal("first argument of match() must be a sequence");
	if (!IS_SEQUENCE(b))
		RTFatal("second argument of match() must be a sequence");
	if (is_text((object)a) && is_text((object)b))
		return text_match(SEQ_PTR(a), SEQ_PTR(b), 0) + 1;
	a = SEQ_PTR_U(a);
	b = SEQ_PTR_U(b);
	lengtha = a->length;
	if (lengtha == 0)
		RTFatal("first argument of match() must be a non-empty sequence");
	lengthb = b->length;
	b1 = b->base;
	bp = b1;
	a1 = a->base;
	ntries = lengthb - lengtha + 1;
	while (--ntries >= 0) {
		ai = a1;
		bi = bp;
		len_remaining = lengtha;
		do {
			ai++;
			bi++;
			av = *ai;
			bv = *bi;
			if (av != bv) {
				if (IS_ATOM_INT(av) && IS_ATOM_INT(bv)) {
					bp++;
					break;
				}
				else if (!equal_objects(av, bv)) {
					bp++;
					break;
				}
			}
			if (--len_remaining == 0)
				return bp - b1 + 1; /* perfect match */
		} while (TRUE);
	}
	return 0; /* couldn't match */
}

#ifdef ERUNTIME
/* a translated program that is made with checks sets it */
int run_time_checks = FALSE;
#define CHECK_SLICES run_time_checks
#else
#define CHECK_SLICES TRUE
#endif

static void CheckSlice(object a, int startval, int endval, int length)
/* check legality of a slice, return integer values of start, length */
/* startval and endval are deref'd */
{
	long n;
	s1_ptr s;

	if (IS_ATOM(a))
		RTFatal("attempt to slice an atom");

	if (startval < 1) {
		RTFatal("slice lower index is less than 1 (%d)", (int32_t) startval);
	}
	if (endval < 0) {
		RTFatal("slice upper index is less than 0 (%d)", (int32_t) endval);
	}

	if (length < 0 ) {
		RTFatal("slice length is less than 0 (%d)", (int32_t) length);
	}

	s = SEQ_PTR_U(a);
	n = s->length;
	if ((startval > n + 1 || length > 0) && startval > n) {
		RTFatal("slice starts past end of sequence (%ld > %ld)",
				startval, n);
	}
	if (endval > n) {
		RTFatal("slice ends past end of sequence (%ld > %ld)", endval, n);
	}
}

static int slice_index(eudouble d)
/* A slice index given as a double. One too big for an int becomes the most
   negative int, as x86 conversion does in hardware (ARM saturates instead),
   so it is caught as a bad index with the same message on every platform;
   the value in that message is not the one the program used. */
{
	if (!(d > (eudouble)INT32_MIN - 1 && d < (eudouble)INT32_MAX + 1))
		return INT32_MIN;
	return (int)d;
}

void RHS_Slice( object a, object start, object end)
/* Construct slice a[start..end] */
{
	int startval;
	int length;
	int endval;
	s1_ptr newa, olda;
	object temp;
	object_ptr p, q, sentinel;
	object save;

	if (!IS_SEQUENCE(a) && !IS_ATOM(a))
		RTFatal("attempt to slice a %s", kind_of(a));

	if (IS_ATOM_INT(start))
		startval = INT_VAL(start);
	else if (IS_ATOM_DBL(start)) {
		startval = slice_index(DBL_PTR(start)->dbl);
	}
	else
		RTFatal("slice lower index is not an atom");

	if (IS_ATOM_INT(end))
		endval = INT_VAL(end);
	else if (IS_ATOM_DBL(end)) {
		endval = slice_index(DBL_PTR(end)->dbl);
	}
	else
		RTFatal("slice upper index is not an atom");
	length = endval - startval + 1;
	olda = SEQ_PTR(a);
	if (IS_SEQUENCE(a) && IS_PACKED_S1(olda)) {
		if (startval >= 1 && length >= 0 && endval <= PACKED_LEN(olda)) {
			if (IS_TEXT_S1(olda)) {
				object part = text_part(olda, startval - 1, length);
				DeRef(*rhs_slice_target);
				*rhs_slice_target = part;
				return;
			}
			packed_part(rhs_slice_target, olda, startval - 1, length, 0);
			return;
		}
		olda = plain_seq(olda);
	}

	if (CHECK_SLICES)
		CheckSlice( a, startval, endval, length);


	if (*rhs_slice_target == a &&
		olda->ref == 1 &&
		(olda->base + olda->length - (object_ptr)olda) < 8 * (length+1)) {
								   // we must limit the wasted space
		/* do it in-place */       // or we could even run out of memory
		object_ptr p;

		/* update the sequence descriptor */
		p = olda->base+1;
		olda->base = olda->base + startval - 1;

		/* deref the lower excluded elements */
		for (; p <= olda->base; p++)
			DeRef(*p);

		/* deref the upper excluded elements */
		for (p = olda->base + 1 + length;
			 p <= olda->base + 1 + olda->length - startval;
			 p++)
			DeRef(*p);

		olda->postfill += olda->length - endval;
		olda->length = length;
		*(olda->base + length + 1) = NOVALUE; // new end marker
	}
	else {
		/* allocate a new sequence */
		newa = NewS1(length);
		p = newa->base;
		q = olda->base + startval;

		// plant a sentinel
		sentinel = q + length;
		save = *(sentinel);
		*(sentinel) = NOVALUE;

		while (TRUE) {
			temp = *q++;
			*(++p) = temp;
			if (!IS_ATOM_INT(temp)) {
				if (temp == NOVALUE)
					break;
				RefDS(temp);
			}
		}

		*(sentinel) = save;

		ASSIGN_SEQ(rhs_slice_target, newa);
	}
}


void AssignSlice(object start, object end, object val)
/* assign to a sliced variable */
{
	s1_ptr *seq_ptr, sp, val_seq;
	int startval, endval, length;
	object_ptr s_elem;
	object_ptr v_elem;

	seq_ptr = assign_slice_seq; /* "4th" arg */
	if (!IS_SEQUENCE(*seq_ptr) && !IS_ATOM(*seq_ptr))
		RTFatal("attempt to assign to a slice of a %s", kind_of((object)*seq_ptr));

	if (IS_ATOM_INT(start))
		startval = INT_VAL(start);
	else if (IS_ATOM_DBL(start)) {
		startval = slice_index(DBL_PTR(start)->dbl);
	}
	else
		RTFatal("slice lower index is not an atom");

	if (IS_ATOM_INT(end))
		endval = INT_VAL(end);
	else if (IS_ATOM_DBL(end)) {
		endval = slice_index(DBL_PTR(end)->dbl);
	}
	else
		RTFatal("slice upper index is not an atom");

	length = endval - startval + 1;

	if (CHECK_SLICES)
		CheckSlice((object)*seq_ptr, startval, endval, length);

	if (is_text((object)*seq_ptr)) {
		object list;
		if (length >= 0 && text_assign_slice((object_ptr)seq_ptr, startval - 1, length, val))
			return;
		if (IS_SEQUENCE(val) && SEQ_LEN(val) != length)
			RTFatal("lengths do not match on assignment to slice (%d != %d)",
					length, (int)SEQ_LEN(val));
		list = MAKE_SEQ(list_copy((object)*seq_ptr));
		DeRef((object)*seq_ptr);
		*seq_ptr = (s1_ptr)list;
	}
	sp = SEQ_PTR_U(*seq_ptr);
	if (!UNIQUE(sp)) {
		sp = (s1_ptr)SequenceCopy(sp);
		*seq_ptr = (s1_ptr)MAKE_SEQ(sp);
	}
	s_elem = sp->base + startval;
	if (!IS_SEQUENCE(val)) {
		if (!IS_ATOM_INT(val))
			(SEQ_PTR(val)->ref) += length;

		while (--length >= 0) {
			DeRef(*s_elem);
			*s_elem++ = (object)val;
		}
	}
	else {
		val_seq = SEQ_PTR_U(val);
		v_elem = val_seq->base+1;
		if (val_seq->length != length) {
			RTFatal("lengths do not match on assignment to slice (%d != %d)",
					length, val_seq->length);
		}
		while (TRUE) {
			if (!IS_ATOM_INT(*v_elem)) {
				if (*v_elem == NOVALUE)
					break;
				RefDS(*v_elem);
			}
			DeRef(*s_elem);
			*s_elem++ = *v_elem++;
		}
	}
}

object Date()
/* returns year, month, day, hour, minute, second */
{
	object_ptr obj_ptr;
	s1_ptr result;
	time_t time_of_day;
	struct tm *local;

	time_of_day = time(NULL);
	local = localtime(&time_of_day);
	result = NewS1(8);
	obj_ptr = result->base;
	obj_ptr[1] = MAKE_INT(local->tm_year);
	obj_ptr[2] = MAKE_INT(local->tm_mon+1);
	obj_ptr[3] = MAKE_INT(local->tm_mday);
	obj_ptr[4] = MAKE_INT(local->tm_hour);
	obj_ptr[5] = MAKE_INT(local->tm_min);
	obj_ptr[6] = MAKE_INT(local->tm_sec);
	obj_ptr[7] = MAKE_INT(local->tm_wday+1);
	obj_ptr[8] = MAKE_INT(local->tm_yday+1);
	return MAKE_SEQ(result);
}

static char *encode(char *s, object pobj, size_t slen)
/* see MakeCString(). Returns where the text ends. */
{
	object_ptr elem = &pobj;
	intptr_t left = 1;
	char *end = s + slen - 1;

	if (is_text(pobj)) {
		s1_ptr t = SEQ_PTR(pobj);
		intptr_t i, n = PACKED_LEN(t);
		for (i = 0; i < n && s < end; i++) {
			uint32_t c = text_at(t, i);
			unsigned char bytes[4];
			int count;
			if (c < 0x80) {
				*s++ = (char)c;
				continue;
			}
			count = neu_write_utf8(c, bytes);
			if (s + count > end)
				break;
			memcpy(s, bytes, count);
			s += count;
		}
		*s = '\0';
		return s;
	}
	if (!IS_ATOM(pobj)) {
		elem = SEQ_PTR_U(pobj)->base + 1;
		left = SEQ_PTR_U(pobj)->length;
	}
	for ( ; left > 0 && s < end; elem++, left--) {
		uint32_t c = IS_ATOM_INT(*elem) && (uintptr_t)*elem < 0x80 ? (uint32_t)*elem : neu_text_char(*elem);
		if (c < 0x80)
			*s++ = (char)c;
		else {
			unsigned char bytes[4];
			int n = neu_write_utf8(c, bytes);
			if (s + n > end)
				break;
			memcpy(s, bytes, n);
			s += n;
		}
	}
	*s = '\0';
	return s;
}

void MakeCString(char *s, object pobj, int slen)
/* Make an atom or a sequence into a C string of UTF-8. It is cut off, after a
   whole character, where it does not fit in the slen bytes at s. A character can
   take four bytes: NewCString() finds room for all of them. */
{
	encode(s, pobj, slen);
}

char *NewCText(object x, size_t *length)
/* An atom or a sequence as a C string of UTF-8, for the caller to EFree(), and how
   many bytes it has before the zero at its end: there can be others in it. */
{
	size_t size = 5;
	char *s;

	if (is_text(x)) {
		s1_ptr a = SEQ_PTR(x);
		intptr_t i, n = PACKED_LEN(a);
		size = n + 1;
		for (i = 0; i < n; i++)
			size += text_at(a, i) >= 0x80 ? 3 : 0;
	}
	else if (!IS_ATOM(x)) {
		s1_ptr a = SEQ_PTR_U(x);
		intptr_t i;
		size = a->length + 1;
		for (i = 1; i <= a->length; i++) {
			if (!IS_ATOM_INT(a->base[i]) || (uintptr_t)a->base[i] >= 0x80)
				size += 3;
		}
	}
	s = EMalloc(size);
	*length = encode(s, x, size) - s;
	return s;
}

char *NewCString(object x)
{
	size_t length;
	return NewCText(x, &length);
}

void MakeCBytes(char *s, object pobj, int slen)
/* The elements of a sequence as bytes, with a zero after them. s has room for
   slen bytes. */
{
	s1_ptr a = SEQ_PTR_U(pobj);
	int i;

	for (i = 1; i <= a->length && i < slen; i++)
		*s++ = (char)neu_data_byte(a->base[i]);
	*s = '\0';
}

int might_go_screen(object file_no)
// return TRUE if object file_no might be directed to the screen or keyboard
// N.B. file_no is an object (maybe atom or sequence)
{
	return (file_no < 3) || con_was_opened;
}

int CheckFileNumber(object a)
/* check for valid file number */
{
	long file_no;

	if (IS_ATOM_INT(a))
		file_no = a;
	else if (IS_ATOM_DBL(a))
		file_no = (long)DBL_PTR(a)->dbl;
	else
		RTFatal("file number must be an atom");
	if (file_no < 0 || file_no >= max_user_file) {
		RTFatal("bad file number (%ld)", file_no);
	}
	return (int)file_no;
}


IFILE which_file(object a, int mode)
/* return FILE pointer, given the file number */
{
	int file_no;

	file_no = CheckFileNumber(a);
	if (user_file[file_no].mode & mode)
		return user_file[file_no].fptr;
	else {
		if (user_file[file_no].mode == EF_CLOSED) {
			RTFatal("file number %d is not open", file_no);
		}
		else {
			RTFatal("wrong file mode for attempted operation");
		}
	}
}

struct file_info *file_for(object a, int mode)
/* return what is known about an open file, given its number */
{
	if (!IS_ATOM_INT(a) || (uintptr_t)a >= (uintptr_t)max_user_file ||
			!(user_file[a].mode & mode)) {
		which_file(a, mode); /* reports what is wrong, if anything is */
		a = CheckFileNumber(a);
	}
	return &user_file[a];
}

void drop_waiting(struct file_info *file, int at_start)
/* the next read is not where the last one ended */
{
	file->waiting = 0;
	file->fresh = at_start && file->text;
}

int strcmp_ins(char *s, char *t)
/* case-insensitive string compare */
{
	int low_s, low_t;

	while (TRUE) {
		low_s = tolower(*s);
		low_t = tolower(*t);
		if (low_s != low_t)
			return low_s - low_t;
		if (low_s == '\0')
			return 0;
		s++;
		t++;
	}
}

static void not_written(struct file_info *file)
/* report that data did not get to the disk: it is full, for example */
{
	file->failed = TRUE;
	if (!file->quiet)
		RTFatal("could not write to the file: %s", strerror(errno));
}

void before_write(struct file_info *file)
/* forget a failure to read, which after_write() would take for one to write */
{
	if ((file->mode & EF_READ) && ferror(file->fptr))
		clearerr(file->fptr);
}

void after_write(struct file_info *file)
/* Most data waits in memory, so a failure can show at a later write, or when the file is
   closed. The standard output is left alone: whoever reads it may stop when they like. */
{
	if (ferror(file->fptr) && file >= user_file + FIRST_USER_FILE)
		not_written(file);
}

static int close_file(object a)
/* close a file; the result is false if some of the data could not be written */
{
	int ok = TRUE;
	struct file_info *file = user_file + CheckFileNumber(a);

	if (file->mode != EF_CLOSED) {
		int writes = file->mode & EF_WRITE, reads = file->mode & EF_READ;
		int failed = !reads && ferror(file->fptr);

		if (iclose(file->fptr) != 0)
			failed = TRUE;
		ok = !writes || !failed || file->failed; /* it is reported once */
		file->mode = EF_CLOSED;
	}
	return ok;
}

void EClose(object a)
/* close a file */
{
	if (!close_file(a))
		not_written(user_file + CheckFileNumber(a));
}

static void close_dropped(object a)
/* Close a file that nothing refers to any more. That can happen in the middle of any
   operation, where an error cannot be reported. */
{
	close_file(a);
}

object EOpen(object filename, object mode_obj, object cleanup)
/* open a file */
{
	char cname[MAX_FILE_NAME+1];
#define EOpen_cmode_len (8)
	char cmode[EOpen_cmode_len];
	IFILE fp;
	long length;
	int i;
	int mode;
	cleanup_ptr cup;
	char *name;

	if (IS_ATOM(mode_obj))
		RTFatal("open mode must be a sequence");

	if (!IS_SEQUENCE(filename))
		RTFatal("device or file name must be a sequence");

	name = NewCString(filename);
	length = strlen(name);
	if (length < MAX_FILE_NAME)
		memcpy(cname, name, length + 1);
	EFree(name);
	if (length >= MAX_FILE_NAME)
		return ATOM_M1;

	if (SEQ_PTR_U(mode_obj)->length > 3)
		RTFatal("invalid open mode");
	MakeCString(cmode, mode_obj, EOpen_cmode_len );

	length = strlen(cmode);
	if (strcmp(cmode, "r") == 0) {
		mode = EF_READ;
	}

	else if (strcmp(cmode, "rb") == 0) {
		mode = EF_READ;
	}

	else if (strcmp(cmode, "w") == 0) {
		mode = EF_WRITE;
	}

	else if (strcmp(cmode, "wb") == 0) {
		mode = EF_WRITE;
	}

	else if (strcmp(cmode, "a") == 0) {
		mode = EF_WRITE | EF_APPEND;
	}

	else if (strcmp(cmode, "ab") == 0) {
		mode = EF_WRITE | EF_APPEND;
	}

	else if (strcmp(cmode, "ub") == 0) {
		mode = EF_READ | EF_WRITE;
		copy_string(cmode, "r+b", EOpen_cmode_len);
	}

	else if (strcmp(cmode, "u") == 0) {
		mode = EF_READ | EF_WRITE;
		copy_string(cmode, "r+", EOpen_cmode_len);
	}

	else
		RTFatal("invalid open mode");

	for (i = FIRST_USER_FILE; i < max_user_file; i++) {
		if (user_file[i].mode == EF_CLOSED)
			break;
	}
	if (i == max_user_file) {
		/* make room: only the system limits how many files can be open */
		int j, more = 2 * max_user_file;
		struct file_info *larger = (struct file_info *)EMalloc(more * sizeof(struct file_info));
		memcpy(larger, user_file, max_user_file * sizeof(struct file_info));
		for (j = max_user_file; j < more; j++)
			larger[j].mode = EF_CLOSED;
#ifdef _WIN32
		if (max_user_file == 40)
			_setmaxstdio(2048);  /* it is 512 */
#endif
		if (user_file != first_user_files)
			EFree((char *)user_file);
		user_file = larger;
		max_user_file = more;
	}
	{
		if (strcmp_ins("con", cname) == 0) {
			// opening console
#ifdef _WIN32
			show_console();
#endif
			con_was_opened = TRUE;
		}
		fp = long_iopen(cname, cmode);
		if (fp == NULL)
			return ATOM_M1;
		else {
			user_file[i].fptr = fp;
			user_file[i].mode = mode;
			user_file[i].failed = user_file[i].quiet = FALSE;
			user_file[i].text = strchr(cmode, 'b') == NULL;
			drop_waiting(&user_file[i], TRUE);
			if (mode & EF_APPEND) {
				// Ensure that 'append' mode is initially positioned at end of file.
				fseek(fp, 0, SEEK_END);
			}
			
			if( get_pos_int( "open", cleanup ) ){
				cup = (cleanup_ptr) EMalloc( sizeof( struct cleanup ) );
				cup->type = CLEAN_FILE;
				cup->func.builtin = &close_dropped;
				cup->next = 0;
				cleanup = NewDouble( (eudouble) i );
				DBL_PTR(cleanup)->cleanup = cup;
				return cleanup;
			}
			else{
				return MAKE_INT(i);
			}
		}
	}
}


#define BYTE_ORDER_MARK 0xFEFF  /* some programs start a UTF-8 file with one */

/* Read characters without locking the file for each one, which takes much longer
   than the reading. */
#ifdef _WIN32
#define lock_file(f)   _lock_file(f)
#define unlock_file(f) _unlock_file(f)
#define next_char(f)   _getc_nolock(f)
#else
#define lock_file(f)   flockfile(f)
#define unlock_file(f) funlockfile(f)
#define next_char(f)   getc_unlocked(f)
#endif

static int next_byte(struct file_info *file)
{
	if (file->waiting > 0) {
		int b = file->next[0];
		file->next[0] = file->next[1];
		file->next[1] = file->next[2];
		file->waiting--;
		return b;
	}
	return getc(file->fptr);
}

static int read_char(struct file_info *file)
/* The next character of a file, or -1 at its end. In a text file a byte that is
   not part of valid UTF-8 is the character with that number. */
{
	unsigned char bytes[4];
	uint32_t c;
	int b, n, length;

	b = next_byte(file);
	if (b < 0x80 || !file->text) {
		file->fresh = 0;
		return b;
	}
	bytes[0] = (unsigned char)b;
	n = 1;
	while ((length = neu_read_utf8(bytes, n, &c)) == -n && n < 4 && b >= 0xC2 && b <= 0xF4) {
		/* valid so far, but not complete */
		int more = next_byte(file);
		if (more == EOF)
			break;
		bytes[n++] = (unsigned char)more;
	}
	if (length < 0) {
		/* the others are read again, one by one */
		int i;
		for (i = file->waiting - 1; i >= 0; i--)
			file->next[i + n - 1] = file->next[i];
		memcpy(file->next, bytes + 1, n - 1);
		file->waiting += n - 1;
		c = bytes[0];
	}
	else if (c == BYTE_ORDER_MARK && file->fresh) {
		file->fresh = 0;
		return read_char(file);
	}
	file->fresh = 0;
	return (int)c;
}

object EGetc(object file_no)
/* read one character for the user (GETC) */
{
	struct file_info *file = file_for(file_no, EF_READ);

	if (file->fptr == stdin) {
#ifdef _WIN32
		show_console(); /* in_from_keyb is not set correctly before this */
#endif
		if (in_from_keyb)
			return getKBchar();
	}
	return read_char(file);
}

static object read_line(struct file_info *file)
/* EGets() for a file that is not the keyboard */
{
	static char *buffer = NULL;     /* kept for the next line */
	static size_t size = 0;
	size_t n = 0, start = 0;
	int c = 0;
	IFILE f = file->fptr;

	if (buffer == NULL) {
		size = 256;
		buffer = EMalloc(size);
	}
	while (file->waiting > 0 && (c = next_byte(file)) != '\n')
		buffer[n++] = (char)c;
	if (c != '\n') {
		lock_file(f);
		while ((c = next_char(f)) != EOF && c != '\n') {
			if (n + 1 >= size) {
				size = 2 * size;
				buffer = ERealloc(buffer, size);
			}
			buffer[n++] = (char)c;
		}
		unlock_file(f);
	}
	if (file->fresh) {
		file->fresh = 0;
		if (n >= 3 && memcmp(buffer, "\xEF\xBB\xBF", 3) == 0)
			start = 3;
	}
	if (c == EOF) {
		if (n == start)
			return (object)ATOM_M1;
		if (buffer[n - 1] == '\r')
			n--;    /* a CR at the end of the file */
	}
	buffer[n++] = '\n';     /* there is always room for this */
	if (file->text)
		return neu_utf8_to_sequence((unsigned char *)buffer + start, n - start, KEEP_BAD);
	return NewSequence(buffer, n);
}

object EGets(object file_no)
/* reads a line of text from a file for the user (GETS) */
{
	long i, c;
	long oldc;
	struct file_info *file;
	object_ptr line_ptr;
	s1_ptr line;
	object_ptr next_char_ptr;
	object_ptr last_char_ptr;
	int bufsize;
	
	bufsize = 134;	// Initial value. Assumes most line lengths are less than this.

	file = file_for(file_no, EF_READ);

	if (current_screen != MAIN_SCREEN && might_go_screen(file_no))
		MainScreen();

#ifdef _WIN32
	if (file->fptr == stdin)
		show_console(); /* in_from_keyb is not set correctly before this */
#endif
	if (!(file->fptr == stdin && in_from_keyb))
		return read_line(file);

	line = (s1_ptr)EMalloc(bufsize * sizeof(object) + sizeof( struct s1 ));
	line_ptr = (object_ptr)(line + 1);
	next_char_ptr = line_ptr - 1; // Point to the [-1] object.
	last_char_ptr = line_ptr + (bufsize - 2); // Leave room for final NL and NOVALUE
	i = 0;
	oldc = EOF;

	while (1)
	{
		// Move to next location to receive the next input character.
		next_char_ptr++;

		if (next_char_ptr == last_char_ptr) {
			// No room in current buffer, so expand it.
			bufsize = 64;	// Expansions use this value.
			i = last_char_ptr - line_ptr;
			line = (s1_ptr)ERealloc((char *)line, (i + bufsize + 2) * sizeof(object) + sizeof( struct s1) );
			line_ptr = (object_ptr)(line + 1);
			next_char_ptr = line_ptr + i;
			last_char_ptr = next_char_ptr + bufsize; // Leave room for final NL and NOVALUE
		}
		
		/* read a character */
		c = getKBchar();
		if (c == EOF) {
			break;
		}

		// Save the current character.
		oldc = c;
		
		if (c == '\n') {
			screen_col = 1;
			break;
		}
					
			
		*next_char_ptr = c;

	}	// end while
	
	
	if (oldc == EOF) {
		// No input characters where actually read.
		EFree( (char*)line );
		return (object)ATOM_M1;
	}

	if (oldc == '\r') {
		// Remove trailing CR.
		next_char_ptr--;
	}
		
	// Every line will end with a NL character.
	(*next_char_ptr) = (object)'\n';
	
	// Calc number of characters in buffer; includes NL and NOVALUE spots.
	i = (next_char_ptr - line_ptr) + 2;
		

	// Shrink buffer
	line = (s1_ptr)ERealloc((char *)line, i * sizeof(object) + sizeof( struct s1 ) );
	line_ptr = (object_ptr)(line + 1);

	// Create the new sequence.
	return NewPreallocSeq(i, line);

}

void set_text_color(int c)
/* set the foreground color for color displays
   or just set to white for mono displays */
{
	if (color_trace && COLOR_DISPLAY) {
		if (c == 0 && !TEXT_MODE)
			c = 8; /* graphics mode can't handle black (0) */
		SetTColor(MAKE_INT(c));
	}
	else {
		SetTColor(MAKE_INT(7));
	}
}

/* print variables */
int print_chars;  // value can be checked by caller
static int print_lines;
static int print_width;
static int print_start;
static int print_pretty;
static int print_level;
static IFILE print_file;
static int show_ascii;

int show_ascii_char(IFILE print_file, int iv)
/* display corresponding ascii char */
{
	char sbuff[4];

	if (print_file == NULL && color_trace && COLOR_DISPLAY) {
		/* show ascii char in different color on color trace screen */
		flush_screen();
		set_text_color(13);
		if (iv == ' ')
			iv = 254; /* half block character */
		sbuff[0] = iv;
		sbuff[1] = '\0';
		screen_output(print_file, sbuff);
		set_text_color(15);
		buffer_screen();
		return 1;
	}
	else {
		/* show ascii char with quotes on ex.err, error report on screen
		   or mono trace screen */
		sbuff[0] = '\'';
		sbuff[1] = iv;
		sbuff[2] = '\'';
		sbuff[3] = '\0';
		screen_output(print_file, sbuff);
		return 3;
	}
}

static void the_end()
/* we've reached the maximum number of lines, now what? */
{
	int i;
	int c;

	if (use_prompt() && print_file == NULL && print_pretty) {
		/* pretty printing to screen - prompt the user */
		screen_output(print_file, "\n");
		screen_output(print_file, "* Press Enter to continue, or q to quit\n");
		screen_output(print_file, "\n");

		c = get_key(TRUE);
		if (c != 'q' && c != 'Q') {
			ClearScreen();
			for (i = 1; i <= print_chars; i++)
				screen_output(print_file, " ");
			print_lines = line_max-5;
		}
		else {
			print_chars = -1; // stop
		}
	}
	else {
		screen_output(print_file, "...");
		print_chars = -1; // stop printing immediately
	}
}

static void cut_line(int n)
/* check for end of line */
{
	if (print_lines == 0)
		return;
	if (print_chars + n > print_width) {
		print_chars = 0;
		if (print_file == NULL && print_pretty) {
			screen_output(print_file, "\n");
			if (--print_lines == 0)
				the_end();
		}
		else {
			if (--print_lines == 0) {
				screen_output(print_file, "...");
				print_chars = -1; // stop printing immediately
			}
			else
				screen_output(print_file, "\n");
		}
	}
}

static void indent()
/* indent the display of a sequence */
{
	int i;

	if (print_chars > 0) {
		screen_output(print_file, "\n");
		print_chars = 0;
	}
	for (i = 1; i <= print_start + print_level*2; i++) {
		screen_output(print_file, " ");
		print_chars++;
	}
	if (--print_lines == 0) {
		the_end();
	}
}


static void rPrint(object a);

static int write_letter(uint32_t letter, int all, char *c)
/* A character as it is in a quoted string, with an escape if it is a control character
   or, if all, not ASCII. Gives how many columns it takes. */
{
	static const char plain[] = "\n\r\t\"\\", code[] = "nrt\"\\";
	const char *p = letter != 0 && letter < 0x80 ? strchr(plain, (int)letter) : NULL;
	int n;

	if (p != NULL) {
		c[0] = '\\';
		c[1] = code[p - plain];
		c[2] = 0;
		return 2;
	}
	if (letter >= ' ' && letter <= '~') {
		c[0] = (char)letter;
		c[1] = 0;
		return 1;
	}
	if (!all && letter > '~' && neu_is_kind(letter, KIND_SHOWN)) {
		n = neu_write_utf8(letter, (unsigned char *)c);
		c[n] = 0;
		return neu_char_width(letter);
	}
	if (letter < 0x100)
		return snprintf(c, 12, "\\x%02X", (unsigned)letter);
	if (letter < 0x10000)
		return snprintf(c, 12, "\\u%04X", (unsigned)letter);
	return snprintf(c, 12, "\\U%08X", (unsigned)letter);
}

object quoted_text(object a)
/* a string as it is written in a program, for sprint() */
{
	intptr_t i, n = PACKED_LEN(SEQ_PTR(a)), used = 1;
	char *buffer = EMalloc(n * 11 + 3);
	object result;

	buffer[0] = '"';
	for (i = 0; i < n; i++) {
		write_letter(text_at(SEQ_PTR(a), i), FALSE, buffer + used);
		used += strlen(buffer + used);
	}
	buffer[used++] = '"';
	buffer[used] = 0;
	result = NewString(buffer);
	EFree(buffer);
	return result;
}

static void print_text(object a)
/* print a string as it is written in a program */
{
	intptr_t i, n = PACKED_LEN(SEQ_PTR(a));
	/* print() to a file is read back by get(), in text mode or not */
	int all = print_file != NULL && print_file != stdout && print_file != stderr && !print_pretty;
	int cut = print_lines != MAX_LONG;
	char c[12];

	cut_line(n < 10 ? (int)n + 2 : 12);
	if (print_chars == -1)
		return;
	screen_output(print_file, "\"");
	print_chars += 2;
	for (i = 0; i < n; i++) {
		uint32_t letter = text_at(SEQ_PTR(a), i);
		if (cut) {
			cut_line(3);
			if (print_chars == -1)
				return;
		}
		print_chars += write_letter(letter, all, c);
		screen_output(print_file, c);
	}
	screen_output(print_file, "\"");
}

static void print_map(map_ptr m)
/* print {key=>value,...}, or {=>} if it is empty */
{
	uint32_t pos = 0;
	struct map_row row;
	int first = TRUE, multi_line = FALSE;

	cut_line(1);
	if (print_chars == -1)
		return;
	if (print_pretty) {
		/* put each entry on a line of its own if any holds a structure */
		while (neu_map_next(m, &pos, &row)) {
			object v = row.value;
			if (IS_MAP(v) || (IS_SEQUENCE(v) && SEQ_LEN(v) > 0 && !is_text(v))) {
				multi_line = TRUE;
				break;
			}
		}
		pos = 0;
	}
	screen_output(print_file, "{");
	print_chars++;
	print_level++;
	while (neu_map_next(m, &pos, &row)) {
		if (!first) {
			screen_output(print_file, ",");
			print_chars++;
			cut_line(6);
			if (print_chars == -1)
				return;
		}
		first = FALSE;
		if (multi_line)
			indent();
		rPrint(row.key);
		if (print_chars == -1)
			return;
		screen_output(print_file, "=>");
		print_chars += 2;
		rPrint(row.value);
		if (print_chars == -1)
			return;
	}
	print_level--;
	if (multi_line)
		indent();
	screen_output(print_file, first ? "=>}" : "}");
	print_chars += first ? 3 : 1;
}

static void rPrint(object a)
/* print any object in default numeric format */
{
	int length;
	int multi_line;
	object_ptr elem;
	char sbuff[NUM_SIZE];

	if (print_lines == 0)
		return;

	if (IS_ATOM(a)) {
		if (IS_ATOM_INT(a)) {
			snprintf(sbuff, NUM_SIZE, "%" PRIdPTR, a);
			sbuff[NUM_SIZE-1] = 0; // ensure NULL
			screen_output(print_file, sbuff);
			print_chars += strlen(sbuff);
			if (show_ascii && a >= ' ' &&
#ifdef __unix
				a <= 126)  // DEL is a problem with ANSI code display
#else
				a <= 127)
#endif
				print_chars += show_ascii_char(print_file, a);
		}
                else if (a == NOVALUE) {
                        screen_output(print_file, "NOVALUE" );
                        print_chars += strlen("NOVALUE");
                }
		else {
#if INTPTR_MAX == INT32_MAX
			snprintf(sbuff, NUM_SIZE, "%.10g", DBL_PTR(a)->dbl);
#else
			snprintf(sbuff, NUM_SIZE, "%.10" EUDOUBLE_FMT_L "g", DBL_PTR(a)->dbl);
#endif
			sbuff[NUM_SIZE-1] = 0; // ensure NULL
			screen_output(print_file, sbuff);
			print_chars += strlen(sbuff);
		}
	}
	else if (IS_MAP(a)) {
		print_map(MAP_PTR(a));
	}
	else if (IS_ROUTINE(a)) {
		screen_output(print_file, (char *)ROUTINE_PTR(a)->name);
		print_chars += strlen(ROUTINE_PTR(a)->name);
	}
	else if (is_text(a)) {
		print_text(a);
	}
	else {
		/* a is a SEQUENCE */
		a = (object)SEQ_PTR_U(a);
		cut_line(1);
		if (print_chars == -1)
			return;

		multi_line = FALSE;
		if (print_pretty) {
			/* check if all elements are either atoms or null-sequences */
			elem = ((s1_ptr)a)->base;
			length = ((s1_ptr)a)->length;
			while (length > 0) {
				elem++;
				if (IS_MAP(*elem) || (IS_SEQUENCE(*elem) && SEQ_LEN(*elem) > 0)) {
					multi_line = TRUE;
					break;
				}
				length--;
			}
		}

		screen_output(print_file, "{");
		print_chars++;

		elem = ((s1_ptr)a)->base+1;
		length = ((s1_ptr)a)->length;
		if (length > 0) {
			print_level++;
			while (--length > 0) {
				if (multi_line)
					indent();
				rPrint(*elem++);
				if (print_chars == -1)
					return;
				screen_output(print_file, ",");
				print_chars++;
				cut_line(6);
				if (print_chars == -1)
					return;
			}
			if (multi_line)
				indent();
			rPrint(*elem);
			if (print_chars == -1)
				return;
			print_level--;
		}
		if (multi_line)
			indent();
		if (print_chars == -1)
			return;
		screen_output(print_file, "}");
		print_chars++;
	}
}

void Print(IFILE f, object a, int lines, int width, int init_chars, int pretty)
/* print an object */
{
	print_lines = lines;
	print_width = width;
	print_file = f;
	print_chars = init_chars; /* first line may be shorter */
	print_start = print_chars+1;
	print_pretty = pretty;
	print_level = 0;
	if (f == stderr)
		show_ascii = FALSE; /* don't bother showing for type-check failure */
	else
		show_ascii = TRUE;
	buffer_screen();
	rPrint(a);
	flush_screen();
}

void StdPrint(object fn, object a, int new_lines)
/* standard Print - lets us have <= 3 args in do_exec() */
{
	if (new_lines) {
		print_pretty = TRUE;
		print_width = col_max - 8;
	}
	else {
		print_pretty = FALSE;
		print_width = MAX_LONG;
	}
	struct file_info *file = file_for(fn, EF_WRITE);

	before_write(file);
	print_file = file->fptr;

	print_lines = MAX_LONG;
	print_chars = 0;
	print_start = 0;
	print_level = 0;
	show_ascii = FALSE;
	buffer_screen();
	rPrint(a);
	flush_screen();
	if (new_lines)
		screen_output(print_file, "\n");
	after_write(file);
}

static void put_out(object file_no, struct file_info *file, object obj)
/* print out a string of characters */
{
	object_ptr elem;
	char *out, *end;
	intptr_t left;
	int to_screen;
	IFILE f = file->fptr;

	if (is_text(obj) && file->text) {
		size_t length;
		char *s = NewCText(obj, &length);
		if (f == stdout || f == stderr || f == NULL)
			screen_output(f, s);
		else {
			if (current_screen != MAIN_SCREEN && might_go_screen(file_no))
				MainScreen();
			iwrite(s, length, 1, f);
		}
		EFree(s);
		return;
	}
	if (IS_SEQUENCE(obj)) {
		elem = SEQ_PTR_U(obj)->base + 1;
		left = SEQ_PTR_U(obj)->length;
	}
	else {
		elem = &obj;
		left = 1;
	}
	to_screen = f == stdout || f == stderr || f == NULL;
	if (!to_screen && left > 0 && current_screen != MAIN_SCREEN && might_go_screen(file_no))
		MainScreen();

	while (left > 0) {
		out = TempBuff;
		end = TempBuff + TEMP_SIZE - 5; /* room for a character and a 0 */
		if (file->text) {
			for ( ; left > 0 && out < end; left--, elem++) {
				if (IS_ATOM_INT(*elem) && (uintptr_t)*elem < 0x80)
					*out++ = (char)*elem;
				else
					out += neu_write_utf8(neu_text_char(*elem), (unsigned char *)out);
			}
		}
		else {
			for ( ; left > 0 && out < end; left--, elem++)
				*out++ = (char)neu_data_byte(*elem);
		}
		if (to_screen) {
			*out = '\0';
			screen_output(f, TempBuff);
		}
		else
			iwrite(TempBuff, out - TempBuff, 1, f);  /* allow for 0's */
	}
}

void EPuts(object file_no, object obj)
{
	struct file_info *file = file_for(file_no, EF_WRITE);

	before_write(file);
	put_out(file_no, file, obj);
	after_write(file);
}



static object_ptr FormatItem(f, cstring, f_elem, f_last, v_elem)
/* print one format item from printf */
IFILE f;
char *cstring;
object_ptr f_elem;
object_ptr f_last;
object_ptr v_elem;
{
	int flen, sbuff_len=0;
	int c;
	intptr_t dval;
	uintptr_t uval;
	eudouble gval = (eudouble)0;
	char *sbuff;
	int free_sb;

	c = '%';
	flen = 0;
	do {
		cstring[flen++] = c;
		if (++f_elem > f_last) {
			cstring[flen] = '\0';
			RTFatal("format specifier is incomplete (%s)", cstring);
		}
		c = (int)neu_text_char(*f_elem);
	} while (IsDigit(c) || c == '.' || c == '-' || c == '+');

	free_sb = FALSE;
	if (c == 'v') {
		if (flen > 1) {
			strcpy(cstring + flen, "v");
			RTFatal("Unknown printf format (%s)", cstring);
		}
		if (is_text(*v_elem))
			c = 's';        /* a text as it is */
		else {
			/* anything else as print() writes it */
			print_pretty = FALSE;
			print_width = MAX_LONG;
			print_file = f;
			print_lines = MAX_LONG;
			print_chars = print_start = print_level = 0;
			show_ascii = FALSE;
			rPrint(*v_elem);
			return f_elem;
		}
	}
	if (!IS_SEQUENCE(*v_elem) && !IS_ATOM(*v_elem))
		RTFatal("a %s cannot be printed with printf() or sprintf(), but for %%v", kind_of(*v_elem));
	if (c == 's') {
		char *sval = NewCString(*v_elem);
		size_t bytes = strlen(sval);
		unsigned long width = 0;
		char *p = cstring + 1, *digits;

		/* Count characters, not bytes: cut the text off here and make the
		   width larger by the bytes that are not the first of a character. */
		cstring[flen] = '\0';
		while (*p == '-' || *p == '+' || *p == '0')
			p++;
		digits = p;
		width = strtoul(p, &p, 10);
		if (*p == '.') {
			unsigned long most = strtoul(p + 1, &p, 10);
			size_t i = 0;
			while (i < bytes && most > 0) {
				do
					i++;
				while ((sval[i] & 0xC0) == 0x80);
				most--;
			}
			sval[i] = '\0';
			bytes = i;
		}
		if (*p != '\0' || width > INT_MAX / 2) {
			cstring[flen++] = 's';
			cstring[flen] = '\0';
			RTFatal("Unknown printf format (%s)", cstring);
		}
		if (width > 0) {
			size_t i;
			for (i = 0; i < bytes; i++) {
				if ((sval[i] & 0xC0) == 0x80)
					width++;
			}
		}
		*digits = '\0';
		if (width <= bytes)
			screen_output(f, sval);
		else {
			char padded[LOCAL_SPACE];
			snprintf(padded, LOCAL_SPACE, "%s%lus", cstring, width);
			sbuff_len = width + 1;
			sbuff = EMalloc(sbuff_len);
			free_sb = TRUE;
			snprintf(sbuff, sbuff_len, padded, sval);
			screen_output(f, sbuff);
		}
		EFree(sval);
	}
	else if (c == 'd' || c == 'x' || c == 'o') {
#if defined( _WIN32 ) && INTPTR_MAX == INT64_MAX
		cstring[flen++] = 'l';
#endif
		cstring[flen++] = 'l';
		if (c == 'x')
			c = 'X';
		if (IS_ATOM_INT(*v_elem))
			dval = INT_VAL(*v_elem);
		else {
			gval = DBL_PTR(*v_elem)->dbl;
			/* (eudouble)INTPTR_MAX rounds up to 2^63, so test with >= */
			if (gval >= -(eudouble)INTPTR_MIN || gval < (eudouble)INTPTR_MIN) {
				/* can't convert to long integer */
				if (c == 'd') {
					/* use .0f instead: drop the l or ll length modifier */
					while (cstring[flen-1] == 'l')
						flen--;
					cstring[flen++] = '.';
					cstring[flen++] = '0';
#ifdef EUDOUBLE_IS_LONG
					cstring[flen++] = 'L';
#endif
					c = 'f';
				}
				else if (gval >= 0.0 &&
						 gval < -2.0 * (eudouble)INTPTR_MIN) { /* below 2^64 */
					/* need conversion to unsigned */
					uval = gval;
					dval = (object)uval;
				}
				else{
					RTFatal("number is too big for %%x or %%o format");
				}
			}
			else {
				/* convert to positive or negative long integer */
				dval = gval;
			}
		}
		if (NUM_SIZE + flen > TEMP_SIZE) {
			sbuff_len = NUM_SIZE + (long) flen;
			sbuff = EMalloc(sbuff_len);
			free_sb = TRUE;
		}
		else {
			sbuff = TempBuff;
			sbuff_len = TEMP_SIZE;
		}

		cstring[flen++] = c;
		cstring[flen] = '\0';
		if (c == 'f')
			snprintf(sbuff, sbuff_len, cstring, gval);
		else
			snprintf(sbuff, sbuff_len, cstring, dval);
		sbuff[sbuff_len-1] = 0; // ensure NULL
		screen_output(f, sbuff);
	}
	else if (c == 'e' || c == 'f' || c == 'g') {
#ifdef EUDOUBLE_IS_LONG
		cstring[flen++] = 'L';
#endif
		cstring[flen++] = c;
		cstring[flen] = '\0';
		if (IS_ATOM_INT(*v_elem))
			gval = (eudouble)INT_VAL(*v_elem);
		else
			gval = DBL_PTR(*v_elem)->dbl;
		if (NUM_SIZE + flen > TEMP_SIZE) {
			sbuff_len = NUM_SIZE + (long) flen;
			sbuff = EMalloc(sbuff_len);
			free_sb = TRUE;
		}
		else {
			sbuff = TempBuff;
			sbuff_len = TEMP_SIZE;
		}

		snprintf(sbuff, sbuff_len, cstring, gval);
		sbuff[sbuff_len-1] = 0; // ensure NULL
		screen_output(f, sbuff);
	}
	else {
		flen += neu_write_utf8(c, (unsigned char *)cstring + flen);
		cstring[flen] = '\0';
		RTFatal("Unknown printf format (%s)", cstring);
	}
	if (free_sb)
		EFree(sbuff);
	return(f_elem);
}


object EPrintf(object file_no, object format_obj, object values)
/* formatted print */
/* file_no could be DOING_SPRINTF (for sprintf) */
{
	object_ptr f_elem, f_last;
	uint32_t c;
	object_ptr v_elem, v_last = 0;
	char *cstring;
	char quick_alloc[LOCAL_SPACE]; // don't use TempBuff - FormatItem uses it
	int free_cs;
	char out_string[LOCAL_SPACE];
	int flen;
	int s;
	IFILE f;
	struct file_info *file = NULL;
	object result;
	s1_ptr format;

	if (file_no == DOING_SPRINTF) {
		f = (IFILE )DOING_SPRINTF;
	}
	else {
		file = file_for(file_no, EF_WRITE);
		if (!file->text) {
			/* only bytes can go there: EPuts() checks that */
			result = EPrintf(DOING_SPRINTF, format_obj, values);
			EPuts(file_no, result);
			DeRef(result);
			return ATOM_0;
		}
		before_write(file);
		f = file->fptr;
	}
	free_cs = FALSE;
	buffer_screen();
	if (!IS_SEQUENCE(format_obj)) {
		MakeCString(out_string, format_obj, LOCAL_SPACE);
		screen_output(f, out_string);
	}
	else {
		format = SEQ_PTR_U(format_obj);
		flen = format->length;
		if (flen == 0) {
			screen_output(f, "");
		}
		else {
			f_elem = format->base;
			f_last = f_elem + flen;
			f_elem++;
			if (flen > LOCAL_SPACE - 16) { /* FormatItem adds some */
				cstring = EMalloc(flen + 16);
				free_cs = TRUE;
			}
			else
				cstring = quick_alloc;
			if (!IS_SEQUENCE(values))
				v_elem = &values;
			else {
				v_elem = SEQ_PTR_U(values)->base;
				v_last = v_elem + SEQ_PTR_U(values)->length;
				v_elem++;
			}
			out_string[0] = '\0';
			s = 0;
			while (f_elem <= f_last) {
				c = neu_text_char(*f_elem);
				if (c == '%') {
					if (f_elem < f_last && *(f_elem + 1) == (object)'%') {
						/* %% */
						if (s >= LOCAL_SPACE-4) {
							out_string[s] = '\0';
							screen_output(f, out_string);
							s = 0;
						}
						out_string[s++] = '%';
						f_elem++;
					}
					else {
						if (IS_SEQUENCE(values) && v_elem > v_last) {
							if (file_no == DOING_SPRINTF)
								RTFatal("not enough values to print in sprintf()");
							else
								RTFatal("not enough values to print in printf()");
						}
						if (s != 0) {
							out_string[s] = '\0';
							screen_output(f, out_string);
							s = 0;
						}
						f_elem = FormatItem(f, cstring, f_elem, f_last, v_elem);
						if (IS_SEQUENCE(values))
							v_elem++;
					}
				}
				else {
					if (s >= LOCAL_SPACE-4) {
						out_string[s] = '\0';
						screen_output(f, out_string);
						s = 0;
					}
					if (c < 0x80)
						out_string[s++] = (char)c;
					else
						s += neu_write_utf8(c, (unsigned char *)out_string + s);
				}
				f_elem++;
			} /* end while */

			if (s != 0) {
				out_string[s] = '\0';
				screen_output(f, out_string);
			}
			if (free_cs)
				EFree(cstring);
		}
	}
	flush_screen();
	if (file_no == DOING_SPRINTF) {
		result = NewString(collect);
		EFree(collect);
		collect = NULL;
		return result;
	}
	after_write(file);
	return ATOM_0;
}

#ifdef __unix
int nodelaych(int wait)
// returns a character, or -1 if no character is there and wait is FALSE
{
	unsigned char ch;
	int error;
	extern struct termios newtty;

	noecho(wait);

	if (0 == (error = tcsetattr(STDIN_FILENO, TCSANOW, &newtty))) {
		/* get a single character from stdin */
		error  = read(STDIN_FILENO, &ch, 1 );
	}

	return (error == 1 ? (int) ch : -1 );
}
#endif

#ifdef __unix
/* What has been read of the terminal and not been used yet. A key can be several
   bytes: a character in UTF-8, or an escape sequence. */
static unsigned char typed[32];
static int typed_count = 0;

/* How long the rest of a key may take, in thousandths of a second. It decides
   between the Esc key and the start of a sequence. */
#define REST_OF_KEY 50

static int typed_byte(int i)
/* the byte after i others, or -1 if it does not come soon */
{
	while (typed_count <= i) {
		fd_set input;
		struct timeval patience = {0, REST_OF_KEY * 1000};
		int b;

		if (typed_count == sizeof(typed))
			return -1;
		FD_ZERO(&input);
		FD_SET(STDIN_FILENO, &input);
		if (select(STDIN_FILENO + 1, &input, NULL, NULL, &patience) <= 0)
			return -1;
		b = nodelaych(FALSE);
		if (b < 0)
			return -1;
		typed[typed_count++] = (unsigned char)b;
	}
	return typed[i];
}

static void use_typed(int n)
{
	typed_count -= n;
	memmove(typed, typed + n, typed_count);
}

static int escape_sequence(int *code)
/* The length of the sequence that starts with the Esc in typed, or 0 if it is only the
   key Esc. *code becomes the code of the key, or -1 if it is none that is known. These
   are the sequences of xterm, and of what differs: the Linux console, rxvt, screen, and
   the keypad in application mode. */
{
	/* for ESC [ number ~ */
	static const int numbered[] = {
		-1, CODE_HOME, CODE_INSERT, CODE_DELETE, CODE_END, CODE_PAGE_UP, CODE_PAGE_DOWN,
		CODE_HOME, CODE_END, -1, -1,
		CODE_F(1), CODE_F(2), CODE_F(3), CODE_F(4), CODE_F(5), -1,
		CODE_F(6), CODE_F(7), CODE_F(8), CODE_F(9), CODE_F(10), -1,
		CODE_F(11), CODE_F(12), CODE_F(13), CODE_F(14), -1,
		CODE_F(15), CODE_F(16), -1, CODE_F(17), CODE_F(18), CODE_F(19), CODE_F(20)
	};
	int parameter[2] = {0, 0}, count = 0, i = 2, with = 0;
	int kind = typed_byte(1), c;

	*code = -1;
	if (kind != '[' && kind != 'O')
		return 0;
	c = typed_byte(i++);
	if (c < 0)
		return 0;
	if (kind == '[' && c == '[') {      /* F1 to F5 of the Linux console */
		c = typed_byte(i++);
		if (c >= 'A' && c <= 'E')
			*code = CODE_F(c - 'A' + 1);
		return c < 0 ? 0 : i;
	}
	while ((c >= '0' && c <= '9') || c == ';') {
		if (c == ';')
			count++;
		else if (count < 2 && parameter[count] < 10000)
			parameter[count] = parameter[count] * 10 + c - '0';
		c = typed_byte(i++);
	}
	while (c >= ' ' && c <= '?')        /* no key has these */
		c = typed_byte(i++);
	if (c < 0)
		return 0;

	if (c == 'R' && kind == '[' && !(parameter[0] == 1 && parameter[1] >= 2 && parameter[1] <= 8)) {
		/* not F3, but the answer to ESC [ 6 n: where the cursor is */
		if (parameter[0] > 0 && parameter[1] > 0) {
			screen_line = parameter[0];
			screen_col = parameter[1];
		}
		return i;
	}

	if (parameter[1] >= 2 && parameter[1] <= 16) {
		with = parameter[1] - 1;
		with = (with & 1 ? CODE_WITH_SHIFT : 0) | (with & 2 ? CODE_WITH_ALT : 0) |
			(with & 4 ? CODE_WITH_CTRL : 0);
	}
	switch (c) {
		case 'A': *code = CODE_UP; break;
		case 'B': *code = CODE_DOWN; break;
		case 'C': *code = CODE_RIGHT; break;
		case 'D': *code = CODE_LEFT; break;
		case 'E': *code = CODE_CLEAR; break;
		case 'F': *code = CODE_END; break;
		case 'H': *code = CODE_HOME; break;
		case 'P': *code = CODE_F(1); break;
		case 'Q': *code = CODE_F(2); break;
		case 'R': *code = CODE_F(3); break;
		case 'S': *code = CODE_F(4); break;
		case 'Z': *code = CODE_TAB; with = CODE_WITH_SHIFT; break;
		case 'a': *code = CODE_UP; break;           /* these four are rxvt's */
		case 'b': *code = CODE_DOWN; break;
		case 'c': *code = CODE_RIGHT; break;
		case 'd': *code = CODE_LEFT; break;
		case '$': with = CODE_WITH_SHIFT; break;    /* and these */
		case '^': with = CODE_WITH_CTRL; break;
		case '@': with = CODE_WITH_CTRL | CODE_WITH_SHIFT; break;
		case 'M': case 'X': case 'j': case 'k': case 'l': case 'm': case 'n': case 'o':
		case 'p': case 'q': case 'r': case 's': case 't': case 'u': case 'v': case 'w':
		case 'x': case 'y':
			/* a character of the keypad */
			if (kind == 'O') {
				*code = c - 64;
				with = 0;
			}
			break;
	}
	if (c >= 'a' && c <= 'd')
		with = kind == 'O' ? CODE_WITH_CTRL : CODE_WITH_SHIFT;
	if ((c == '~' || c == '$' || c == '^' || c == '@') && kind == '[' &&
			parameter[0] < (int)(sizeof(numbered) / sizeof(numbered[0])))
		*code = numbered[parameter[0]];
	if (*code >= 0)
		*code |= with;
	return i;
}

static int terminal_key(int wait)
/* the next key or character of the terminal, or -1 if there is none */
{
	uint32_t c;
	int b, length, code;

	while (1) {
		if (typed_count == 0) {
			b = nodelaych(wait);
			if (b < 0)
				return b;
			typed[typed_count++] = (unsigned char)b;
		}
		if (typed[0] != 27)
			break;
		length = escape_sequence(&code);
		if (length == 0) {
			use_typed(1);
			return 27;
		}
		use_typed(length);
		if (code >= 0)
			return code;
	}

	c = typed[0];
	length = 1;
	if (c >= 0xC2 && c <= 0xF4) {
		int whole = c < 0xE0 ? 2 : c < 0xF0 ? 3 : 4;
		typed_byte(whole - 1);
		length = neu_read_utf8(typed, typed_count, &c);
		if (length < 0) {
			c = typed[0];
			length = 1;
		}
	}
	use_typed(length);
	/* the same as on Windows, for a terminal can have others */
	if (c == '\n')
		return 13;
	if (c == 127)
		return 8;
	if (c == 0)
		return CODE_SPACE | CODE_WITH_CTRL;
	return (int)c;
}
#endif


int get_key(int wait)
/* Get one key from keyboard, without echo. If wait is TRUE then wait until
   a key is typed, otherwise return -1 if no key is available. */
{
#ifdef _WIN32
	return getKBcode(wait);
#else
	return terminal_key(wait);
#endif
}


static int trace_line = 0;
static IFILE trace_file;
int trace_lines = 500;

static void one_trace_line(char *line)
/* write a line to the ctrace.out file */
{
#ifdef __unix
	iprintf(trace_file, "%-78.78s\n", line);
#else
	iprintf(trace_file, "%-77.77s\r\n", line);
#endif
}

void ctrace(char *line)
/* display source line */
{
	last_traced_line = line;

	if (TraceOn) {
		if (trace_file == NULL) {
			if (Argc == 0)
				trace_file = iopen("ctrace-d.out", "wb");
			else
				trace_file = iopen("ctrace.out", "wb");
		}
		if (trace_file != NULL) {
			trace_line++;
			if (trace_line >= trace_lines) {
				one_trace_line("");
				one_trace_line("               "); // erase THE END
				trace_line = 0;
				iflush(trace_file);
				iseek(trace_file, 0, SEEK_SET);
			}
			one_trace_line(line);
			one_trace_line("");
			one_trace_line("=== THE END ===");
			one_trace_line("");
			one_trace_line("");
			one_trace_line("");
			iflush(trace_file);
			iseek(trace_file, -79*5, SEEK_CUR);
		}
	}
}

#ifdef EXTRA_CHECK
static void RTInternal(char *msg, ...)
{
	va_list ap;
	va_start(ap, msg);
	vfprintf(stderr, msg, ap);
	va_end(ap);
	exit(1);
}
#endif


void *xstdin;

int CRoutineId(int seq_num, int current_file_no, object name)
/* Routine_id for compiled code.
   (Similar to RTLookup() for interpreter, but here we only find routines,
	not vars, and we don't have the normal symbol table available). */
{
	char *routine_string;
	s1_ptr routine_ptr;
	int i, f, ns_file, found;
	char *colon;
	char *simple_name;
	char *p;
	char *ns;
	int in_include_path;
	int out_of_path_found;
	int in_path_found;

	if (IS_ATOM(name))
		return ATOM_M1;

	routine_ptr = SEQ_PTR_U(name);

	if (routine_ptr->length >= TEMP_SIZE)
		return ATOM_M1;

	routine_string = (char *)&TempBuff;
	MakeCString(routine_string, name, TEMP_SIZE);

	colon = strchr(routine_string, ':');
	seq_num = 999999998; // look through the whole list
	if (colon != NULL) {
		/* look up "ns : name" */

		/* trim off any trailing whitespace from ns */
		p = colon-1;
		while ((*p == ' ' || *p == '\t') && p >= routine_string) {
			p--;
		}
		*(p+1) = 0;

		ns = routine_string;

		/* trim off any leading whitespace from ns */
		while (*ns == ' ' || *ns == '\t')
			ns++;

		if (*ns == 0) {
			return ATOM_M1;
		}

		/* step 1: look up NAMESPACE symbol */
		if( strcmp( ns, "eu") == 0 )
			// Predefined routines don't have routine_ids
			return ATOM_M1;
		i = 0;
		while (TRUE) {
			if (rt01[i].seq_num > seq_num){
				return ATOM_M1; // ignore symbols defined after this point
			}
			if (rt02[current_file_no][rt01[i].file_num] & DIRECT_OR_PUBLIC_INCLUDE &&
				strcmp(ns, rt01[i].name) == 0 &&
				rt01[i].ns_num != 0 /* not the one for what is built in */) {
				ns_file = rt01[i].ns_num;
				break;
			}
			i++;
		}

		/* step 2: look up global symbol in the chosen namespace */
		simple_name = colon + 1;

		/* trim off any leading whitespace from name */
		while (*simple_name == ' ' || *simple_name == '\t')
			simple_name++;

		i = 0;

		while (rt00[i].seq_num <= seq_num) {
			if( (( rt00[i].scope == S_PUBLIC
					&& ( (rt00[i].file_num == ns_file && rt02[current_file_no][ns_file] & DIRECT_OR_PUBLIC_INCLUDE ) ||
						(rt02[ns_file][rt00[i].file_num] & PUBLIC_INCLUDE &&
						 rt02[current_file_no][ns_file] & DIRECT_OR_PUBLIC_INCLUDE)))
				||
				( rt00[i].scope == S_EXPORT
					&& rt00[i].file_num == ns_file && rt02[current_file_no][ns_file] & DIRECT_INCLUDE)
				||
				( rt00[i].scope == S_GLOBAL
					&& ( (rt00[i].file_num == ns_file  && rt02[current_file_no][ns_file] ) ||
						(rt02[ns_file][rt00[i].file_num] && rt02[current_file_no][ns_file] & DIRECT_OR_PUBLIC_INCLUDE)) )
				||
				( rt00[i].scope == S_LOCAL && ns_file == current_file_no && ns_file == rt00[i].file_num))
				&& strcmp(simple_name, rt00[i].name) == 0) {
				return i;
			}
			i++;
		}
		return ATOM_M1;
	}

	else {
		/* look up simple unqualified name */

		/* first look for local or global symbol in the same file */
		i = 0;
		while (rt00[i].seq_num <= seq_num) {
			f = rt00[i].file_num;
			if ((current_file_no == f ||
				 current_file_no == -f) &&
				strcmp(routine_string, rt00[i].name) == 0) {
				return i;
			}
			i++;
		}

		/* then look for unique global, public or export symbol */
		i = 0;
		found = ATOM_M1;
		out_of_path_found = 0;
		in_path_found = 0;
		while (rt00[i].seq_num <= seq_num) {

			if (rt00[i].scope != S_LOCAL &&
				strcmp(routine_string, rt00[i].name) == 0) {



				if(rt00[i].scope == S_GLOBAL ){
					in_include_path = rt02[current_file_no][rt00[i].file_num] != NOT_INCLUDED;
					if (in_include_path) {
						found = i;
						in_path_found++;
					}
					else{
						out_of_path_found++;
						if(!in_path_found) found = i;
					}
				}
				else if( (rt00[i].scope == S_EXPORT && (rt02[current_file_no][rt00[i].file_num] & DIRECT_INCLUDE))
				|| (rt00[i].scope == S_PUBLIC && (rt02[current_file_no][rt00[i].file_num] & DIRECT_OR_PUBLIC_INCLUDE) ) ){

					found = i;
					in_path_found++;
				}
			}
			i++;
		}

		if( in_path_found != 1  && ((in_path_found + out_of_path_found) != 1) )
			return ATOM_M1;
		return found;

	}
}

#ifdef _WIN32
	typedef void WINAPI (*VfP_t)(void *);
	typedef void WINAPI (*Vf_t)(void);	
#endif
void eu_startup(struct routine_list *rl, struct ns_list *nl, unsigned char **ip,
				int cps, int clk)
/* Initialize run-time data structures for the compiled user program. */
{
	#ifdef _WIN32
		HMODULE Comctl32;
		VfP_t initCommonControlsPtr;
		Vf_t initCommonControls95Ptr;
	#endif
	rt00 = rl;
	rt01 = nl;
	rt02 = (char**)ip;
	clocks_per_sec = cps;
	clk_tck = clk;
	xstdin = (void *)stdin;
	eustart_time = current_time();
	JIT_WRITE_MODE(); // Euphoria code may poke MAP_JIT memory; call() switches
	InitInOut();
	InitGraphics();
	InitEMalloc();
	InitFiles();
#define TempErrName_len (16)
	TempErrName = (char *)EMalloc(TempErrName_len);
	copy_string(TempErrName, "ex.err", TempErrName_len);
	TempWarningName = NULL;
	display_warnings = 1;
#ifdef _WIN32
	{
		/* Make sure the common controls stuff is initialized.
		 * Since we use a manifest, we have to make sure that
		 * comdlg32.dll is loaded, or GUI stuff won't work.
		 */
		INITCOMMONCONTROLSEX initcc;
		Comctl32 = LoadLibrary("Comctl32.dll");
		if (Comctl32 == NULL) {
			RTFatal("Unable to initialize Common Windows Controls.");
		}
		if (!(0 == (initCommonControlsPtr = (VfP_t)GetProcAddress(Comctl32, "InitCommonControlsEx")))) {
			initcc.dwSize = sizeof( INITCOMMONCONTROLSEX );
			initcc.dwICC  = 0;
			(*initCommonControlsPtr)( (void*)&initcc );
		} else if (!(0 == (initCommonControls95Ptr = (Vf_t)GetProcAddress(Comctl32, "InitCommonControls")))) {
			(*initCommonControls95Ptr)();
		} else {
			RTFatal("Unable to initialize Common Windows Controls.");
	}
	}
#endif
	if (Argc)
		InitTask();  // i.e. don't do this in a Euphoria .dll/.so
}

void Position(object line, object col)
/* Set two-d cursor position on screen.
   The Euphoria program assumes origin (1, 1) */
{
	int line_val, col_val;

	if (IS_ATOM_INT(line))
		line_val = INT_VAL(line);
	else {
		line_val = (int)(DBL_PTR(line)->dbl);   /* need check here */
	}
	if (IS_ATOM_INT(col))
		col_val = INT_VAL(col);
	else {
		col_val = (int)(DBL_PTR(col)->dbl);     /* need better check here too */
	}
	if (line_val < 1 ||
#ifdef _WIN32
	line_val > line_max ||
#endif
		 col_val < 1 ||  col_val > col_max) {
		RTFatal("attempt to move cursor off the screen to line %d, column %d", line_val, col_val);
	}
	if (current_screen != MAIN_SCREEN)
		MainScreen();
	SetPosition(line_val, col_val);
}

#ifdef _WIN32

char *get_module_name(){
	int ns, bs;
	char *name;
	name = 0;
	bs = 32;
	ns = bs;
	/* If ns equals bs it means that we have not gotten
		the complete path string yet */
	while (ns == bs) {
		bs += 32;
		if (name != 0){
			EFree((void *)name);
		}

		name = (char *)EMalloc(bs + 2);
		ns = GetModuleFileName(NULL, (LPTSTR)name, bs);
	}
	if (ns == 0) {
		name = (char *)EMalloc(8); // strlen("neu.exe") + 1
		copy_string(name, "neu.exe", 8);
	}
	return name;
}
#endif

#ifdef _WIN32
char **make_arg_cv(char *cmdline, int *argc)
/* Convert the command line that WinMain() gets, which has no program name, to argc and argv.
   The rules are those of other C programs on Windows: quotes keep spaces in an argument, \" is
   a quote and so is "" between quotes, and backslashes are only special before a quote.
   The arguments replace cmdline, as they are never longer. */
{
	char *from = cmdline, *to = cmdline;
	char **argv;
	int n = 1;

	InitEMalloc();
	argv = (char **)EMalloc((strlen(cmdline)/2+3) * sizeof(char *));
	argv[0] = get_module_name();
	while (TRUE) {
		int quoted = FALSE, more;

		while (*from == ' ' || *from == '\t' || *from == '\n')
			from++;
		if (*from == '\0')
			break;
		argv[n++] = to;
		while (*from != '\0' && (quoted || (*from != ' ' && *from != '\t' && *from != '\n'))) {
			int slashes = 0;

			while (*from == '\\') {
				slashes++;
				from++;
			}
			if (*from == '\"') {
				/* two backslashes are one, and one that is left makes it an ordinary quote */
				int i;
				for (i = 0; i < slashes / 2; i++)
					*to++ = '\\';
				if (slashes % 2)
					*to++ = '\"';
				else if (quoted && from[1] == '\"') {
					*to++ = '\"';
					from++;
				}
				else
					quoted = !quoted;
				from++;
			}
			else if (slashes) {
				while (slashes--)
					*to++ = '\\';
			}
			else
				*to++ = *from++;
		}
		more = *from != '\0'; /* the end marker can replace it */
		*to++ = '\0';
		if (!more)
			break;
		from++;
	}
	*argc = n;
	argv[n] = NULL;
	return argv;
}
#endif


void system_call(object command, object wait)
/* Open a new shell. Run a command, then restore the graphics mode.
   Will wait for user to hit key if desired */
{
	char *string_ptr;
	int len, w;
	int len_used;


	if (!IS_SEQUENCE(command))
		RTFatal("first argument of system() must be a sequence");

	if (IS_ATOM_INT(wait))
		w = INT_VAL(wait);
	else if (IS_ATOM_DBL(wait))
		w = (long)DBL_PTR(wait)->dbl;
	else
		RTFatal("second argument of system() must be an atom");

	len = SEQ_PTR_U(command)->length + 1;
	if (len > TEMP_SIZE) {
		string_ptr = (char *)EMalloc(len);
		len_used = len;
	}
	else {
		string_ptr = TempBuff;
		len_used = TEMP_SIZE;
	}

	MakeCString(string_ptr, command, len_used);
#ifdef __unix
	original_tty();
#endif
	len_used = system(string_ptr);
	if (len > TEMP_SIZE)
		EFree(string_ptr);

	if (w == 1) {
		get_key(TRUE);
	}
	if (w != 2)
		RestoreConfig();
}

object system_exec_call(object command, object wait)
/* Run a .exe or .com file, then restore the graphics mode.
   Will wait for user to hit key if desired. */
{
#ifndef __unix
	const char *argv[3];
	char *name, *rest;
	char end;
#endif
	char *string_ptr;
	int len, w, exit_code;
	int len_used;


	if (!IS_SEQUENCE(command))
		RTFatal("first argument of system_exec() must be a sequence");

	if (IS_ATOM_INT(wait))
		w = INT_VAL(wait);
	else if (IS_ATOM_DBL(wait))
		w = (long)DBL_PTR(wait)->dbl;
	else
		RTFatal("second argument of system_exec() must be an atom");

	len = SEQ_PTR_U(command)->length + 1;
	if (len > TEMP_SIZE) {
		string_ptr = (char *)EMalloc(len);
		len_used = len;
	}
	else {
		string_ptr = TempBuff;
		len_used = TEMP_SIZE;
	}

	MakeCString(string_ptr, command, len_used);

	exit_code = 0;

#ifdef __unix
	// this runs the shell - not really supposed to, but it gets exit code
	// Assigning directly to WEXITSTATUS causes a compiler failure on BSD and OSX.
	// Fix by adding a separate assignment.
		original_tty();
		exit_code = system(string_ptr);
		exit_code = WEXITSTATUS( exit_code );
#else
	/* Only the program's name is needed by itself. _spawnvp() puts a space between the
	   arguments that it gets, so the rest goes to the program as it is. */
	name = string_ptr;
	while (*name == ' ' || *name == '\t' || *name == '\n')
		name++;
	end = ' ';
	if (*name == '\"') {
		end = '\"';
		name++;
	}
	rest = name;
	while (*rest != '\0' && *rest != end && (end == '\"' || (*rest != '\t' && *rest != '\n')))
		rest++;
	if (*rest != '\0')
		*rest++ = '\0';
	while (*rest == ' ' || *rest == '\t' || *rest == '\n')
		rest++;
	{
		char *quoted = (char *)EMalloc(strlen(name) + 3);
		quoted[0] = '\"';
		copy_string(quoted + 1, name, strlen(name) + 1);
		copy_string(quoted + 1 + strlen(name), "\"", 2);
		argv[0] = quoted;
		argv[1] = *rest ? rest : NULL;
		argv[2] = NULL;
		exit_code = _spawnvp(P_WAIT, name, argv);
		EFree(quoted);
	}
#endif
	if (len > TEMP_SIZE)
		EFree(string_ptr);

	if (w == 1) {
		get_key(TRUE);
	}
	if (w != 2)
		RestoreConfig();
	#if INTPTR_MAX == INT32_MAX
	if (exit_code >= MININT && exit_code <= MAXINT)
	#endif
		return (object)exit_code;
	#if INTPTR_MAX == INT32_MAX
	else
		return NewDouble((eudouble)exit_code);
	#endif
}

object EGetEnv(object name)
/* map an environment var to its value */
{
	char *string;
	char *result;
	int len;
	int len_used;

	if (!IS_SEQUENCE(name))
		RTFatal("argument to getenv must be a sequence");
	len = SEQ_PTR_U(name)->length+1;
	if (len > TEMP_SIZE) {
		string = (char *)EMalloc(len);
		len_used = len;
	}
	else {
		string = TempBuff;
		len_used = TEMP_SIZE;
	}
	MakeCString(string, (object)name, len_used);
	result = getenv(string);
	if (len > TEMP_SIZE)
		EFree(string);
	if (result == NULL)
		return ATOM_M1;
	else
		return NewString(result);
}

#ifndef ERUNTIME

static int total_samples = 0;
static int sample_overflow = FALSE;
int bad_samples;

void match_samples()
/* match time profile samples to source lines */
{
	int i, gline;
	symtab_ptr proc;
	int *iptr;

	bad_samples = 0;
	if (sample_next >= sample_size)
		sample_overflow = TRUE;
	total_samples += sample_next;  // volatile
	for (i = 0; i < sample_next; i++) {
		proc = Locate((intptr_t *)profile_sample[i]);
		if (proc == NULL) {
			bad_samples++;
		}
		else {
			gline = FindLine((intptr_t *)profile_sample[i], proc);

			if (gline == 0) {
				bad_samples++;
			}
			else if (slist[gline].options & OP_PROFILE_TIME) {
				iptr = (int *)slist[gline].src;
				(*iptr)++;
			}
		}
	}
	sample_next = 0;
	total_samples -= bad_samples;
}

static void show_prof_line(IFILE f, int i)
/* display one line of profile output */
{
	if (*(slist[i].src+4) == END_OF_FILE_CHAR) {
		screen_output(f, "       |\021\n");
		return;
	}
	else if (*(int *)slist[i].src == 0) {
		screen_output(f, "       |");
	}
	else {
#define SPL_len (20)
		char buff[SPL_len];
		if (slist[i].options & OP_PROFILE_TIME) {
			snprintf(buff, SPL_len, "%6.2f |",
					 (double)(*(int *)slist[i].src)*100.0 / (double)total_samples);
			buff[SPL_len - 1] = 0; // ensure NULL
		}
		else {
			snprintf(buff, SPL_len, "%6ld |", (long int)*(int *)slist[i].src);
			buff[SPL_len - 1] = 0; // ensure NULL
		}
		screen_output(f, buff);
	}
	screen_output(f, slist[i].src + 4);
	screen_output(f, "\n");
}


void ProfileCommand()
/* display the execution profile */
{
	long i;
	IFILE f;

	f = iopen("ex.pro", "w");
	if (f == NULL) {
		/* don't use RTFatal - will get recursive calls */
		screen_output(stderr, "can't open ex.pro\n");
		return;
	}
	screen_output(stderr, "\nWriting profile results to ex.pro ...\n");

	if (AnyTimeProfile) {
		match_samples();
		iprintf(f, "-- Time profile based on %d samples.\n", total_samples);
		if (sample_overflow)
			iprintf(f, "-- Sample buffer overflowed - increase size!\n");
		iprintf(f,
			   "-- Left margin shows the percentage of total execution time\n");
		iprintf(f, "-- consumed by the statement(s) on that line.\n\n");
	}
	else {
		iprintf(f, "-- Execution-count profile.\n");
		iprintf(f, "-- Left margin shows the exact number of times that\n");
		iprintf(f, "-- the statement(s) on that line were executed.\n\n");
	}
	for (i = 1; i < gline_number; i++) {
		if (slist[i].options & (OP_PROFILE_STATEMENT | OP_PROFILE_TIME)) {
			show_prof_line(f, i);
		}
	}
	screen_output(f, "\n");
	iclose(f);
}

#endif // ERUNTIME

object make_atom32(unsigned c32)
/* make a Euphoria atom from an unsigned C value */
{
	if (c32 <= (uintptr_t)MAXINT32)
		return c32;
	else
		return NewDouble((eudouble)c32);
}

object make_satom(intptr_t c)
{
	if (c <= MAXINT && c > MININT) {
		return c;
	} else {
		return NewDouble((eudouble)c);
	}
}

object make_atom(uintptr_t c)
/* make a Euphoria atom from an unsigned C value */
{
	return make_satom((intptr_t)c);
}

uintptr_t general_call_back(
#ifdef ERUNTIME
		  intptr_t cb_routine,
#else
		  symtab_ptr cb_routine,
#endif
						   uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
						   uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
						   uintptr_t arg7, uintptr_t arg8, uintptr_t arg9)
/* general call-back routine: 0 to 9 args */
{
	int num_args;
#ifdef ERUNTIME
	intptr_t (*addr)();
#else
	object *code[4+9]; // place to put IL: max 9 args
	object *save_tpc;
#endif
	struct symtab_entry call_back_sym;
	
	if (gameover)
		return (uintptr_t)0; // ignore messages after we decide to shutdown
	JIT_WRITE_MODE(); // back in Euphoria code until the call-back returns

#ifdef ERUNTIME
// translator call-back
	ENTER_C_LEVEL();
	num_args = rt00[cb_routine].num_args;
	addr = rt00[cb_routine].addr;
	if (num_args >= 1) {
	  call_back_arg1->obj = make_atom((uintptr_t)arg1);
	  if (num_args >= 2) {
		call_back_arg2->obj = make_atom((uintptr_t)arg2);
		if (num_args >= 3) {
		  call_back_arg3->obj = make_atom((uintptr_t)arg3);
		  if (num_args >= 4) {
			call_back_arg4->obj = make_atom((uintptr_t)arg4);
			if (num_args >= 5) {
			  call_back_arg5->obj = make_atom((uintptr_t)arg5);
			  if (num_args >= 6) {
				call_back_arg6->obj = make_atom((uintptr_t)arg6);
				if (num_args >= 7) {
				  call_back_arg7->obj = make_atom((uintptr_t)arg7);
				  if (num_args >= 8) {
					call_back_arg8->obj = make_atom((uintptr_t)arg8);
					if (num_args >= 9) {
					  call_back_arg9->obj = make_atom((uintptr_t)arg9);
					}
				  }
				}
			  }
			}
		  }
		}
	  }
	}
	switch (num_args) {
		case 0:
			call_back_sym.obj = (*addr)();
			break;
		case 1:
			call_back_sym.obj = (*addr)(call_back_arg1->obj);
			break;
		case 2:
			call_back_sym.obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj);
			break;
		case 3:
			call_back_sym.obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj);
			break;
		case 4:
			call_back_sym.obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj);
			break;
		case 5:
			call_back_sym.obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj,
											call_back_arg5->obj);
			break;
		case 6:
			call_back_sym.obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj,
											call_back_arg5->obj,
											call_back_arg6->obj);
			break;
		case 7:
			call_back_sym.obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj,
											call_back_arg5->obj,
											call_back_arg6->obj,
											call_back_arg7->obj);
			break;
		case 8:
			call_back_sym.obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj,
											call_back_arg5->obj,
											call_back_arg6->obj,
											call_back_arg7->obj,
											call_back_arg8->obj);
			break;
		case 9:
			call_back_sym.obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj,
											call_back_arg5->obj,
											call_back_arg6->obj,
											call_back_arg7->obj,
											call_back_arg8->obj,
											call_back_arg9->obj);
			break;
	}
	LEAVE_C_LEVEL();

#else
	call_back_sym.obj = NOVALUE;
	call_back_sym.next = 0;
	call_back_sym.next_in_block = 0;
	call_back_sym.mode = M_TEMP;
	
	/* Interpreter: set up a PROC opcode call */
	code[0] = (intptr_t *)opcode(PROC);
	code[1] = (intptr_t *)cb_routine;  // symtab_ptr of Euphoria routine
	num_args = cb_routine->u.subp.num_args;

	if (num_args >= 1) {
	  DeRef(call_back_arg1->obj);
	  call_back_arg1->obj = make_satom(arg1);
	  code[2] = (object *)call_back_arg1;
	  if (num_args >= 2) {
		DeRef(call_back_arg2->obj);
		call_back_arg2->obj = make_atom((uintptr_t)arg2);
		code[3] = (object *)call_back_arg2;
		if (num_args >= 3) {
		  DeRef(call_back_arg3->obj);
		  call_back_arg3->obj = make_atom((uintptr_t)arg3);
		  code[4] = (object *)call_back_arg3;
		  if (num_args >= 4) {
			DeRef(call_back_arg4->obj);
			call_back_arg4->obj = make_atom((uintptr_t)arg4);
			code[5] = (object *)call_back_arg4;
			if (num_args >= 5) {
			  DeRef(call_back_arg5->obj);
			  call_back_arg5->obj = make_atom((uintptr_t)arg5);
			  code[6] = (object *)call_back_arg5;
			  if (num_args >= 6) {
				DeRef(call_back_arg6->obj);
				call_back_arg6->obj = make_atom((uintptr_t)arg6);
				code[7] = (object *)call_back_arg6;
				if (num_args >= 7) {
				  DeRef(call_back_arg7->obj);
				  call_back_arg7->obj = make_atom((uintptr_t)arg7);
				  code[8] = (object *)call_back_arg7;
				  if (num_args >= 8) {
					DeRef(call_back_arg8->obj);
					call_back_arg8->obj = make_atom((uintptr_t)arg8);
					code[9] = (object *)call_back_arg8;
					if (num_args >= 9) {
					  DeRef(call_back_arg9->obj);
					  call_back_arg9->obj = make_atom((uintptr_t)arg9);
					  code[10] = (object *)call_back_arg9;
					}
				  }
				}
			  }
			}
		  }
		}
	  }
	}
	
	code[num_args+2] = (object *)&call_back_sym;
	code[num_args+3] = (object *)opcode(CALL_BACK_RETURN);

	*expr_top++ = (object)tpc;    // needed for traceback
	*expr_top++ = (object)NULL;   // prevents restore_privates()

	// Save the tpc value across do_exec. Sometimes Windows
	// makes two or more call-backs in a row without returning
	// at all to the main Euphoria code.
	save_tpc = tpc;

	run_exec((intptr_t *)code);  // execute routine without setting up new stack

	tpc = save_tpc;
	expr_top -= 2;
#endif
	// Don't do get_pos_int() for crash handler
	if (crash_call_back) {
		crash_call_back = FALSE;
		JIT_EXEC_MODE();
		return (object)(call_back_sym.obj);
	}
	else {
		uintptr_t result = (uintptr_t)get_pos_int("call-back", call_back_sym.obj);
		JIT_EXEC_MODE();
		return result;
	}
}

uintptr_t (*general_ptr)() = (void *)&general_call_back;

#if defined(EUFFI) && !defined(ERUNTIME)
/* The interpreter's half of be_ffi.c's call-backs: run Euphoria routine
   cb_routine (a symtab_ptr) with nargs arguments, any number of them, and
   return its result (owned by the caller), or 0 for a procedure. The
   arguments' references pass to the argument temps, as in
   general_call_back(). (Translated code has its own version in be_ffi.c.) */
object neu_invoke_routine(uintptr_t cb_routine, int nargs, object *args, int want_result)
{
	static symtab_ptr *arg_temps = NULL;
	static int arg_temps_size = 0;
	symtab_ptr routine = (symtab_ptr)cb_routine;
	struct symtab_entry call_back_sym;
	object *stackcode[4 + 16], **code;
	object *save_tpc;
	int i;

	if (gameover)
		return 0; // ignore call-backs after we decide to shut down
	JIT_WRITE_MODE(); // back in Euphoria code until the call-back returns

	if (arg_temps_size < nargs) {
		arg_temps = (symtab_ptr *)(arg_temps ? ERealloc((char *)arg_temps, nargs * sizeof(symtab_ptr))
		                                    : EMalloc(nargs * sizeof(symtab_ptr)));
		for (i = arg_temps_size; i < nargs; i++) {
			switch (i) {
				/* the first nine are general_call_back()'s */
				case 0: arg_temps[i] = call_back_arg1; break;
				case 1: arg_temps[i] = call_back_arg2; break;
				case 2: arg_temps[i] = call_back_arg3; break;
				case 3: arg_temps[i] = call_back_arg4; break;
				case 4: arg_temps[i] = call_back_arg5; break;
				case 5: arg_temps[i] = call_back_arg6; break;
				case 6: arg_temps[i] = call_back_arg7; break;
				case 7: arg_temps[i] = call_back_arg8; break;
				case 8: arg_temps[i] = call_back_arg9; break;
				default:
					arg_temps[i] = tmp_alloc();
					arg_temps[i]->mode = M_TEMP;
					arg_temps[i]->obj = NOVALUE;
			}
		}
		arg_temps_size = nargs;
	}

	call_back_sym.obj = NOVALUE;
	call_back_sym.next = 0;
	call_back_sym.next_in_block = 0;
	call_back_sym.mode = M_TEMP;

	code = nargs <= 16 ? stackcode : (object **)EMalloc((nargs + 4) * sizeof(object *));
	code[0] = (object *)opcode(PROC);
	code[1] = (object *)routine;
	for (i = 0; i < nargs; i++) {
		DeRef(arg_temps[i]->obj);
		arg_temps[i]->obj = args[i];
		code[i + 2] = (object *)arg_temps[i];
	}
	if (routine->token != PROC) {
		code[nargs + 2] = (object *)&call_back_sym;
		code[nargs + 3] = (object *)opcode(CALL_BACK_RETURN);
	}
	else
		code[nargs + 2] = (object *)opcode(CALL_BACK_RETURN);

	*expr_top++ = (object)tpc;    // needed for traceback
	*expr_top++ = (object)NULL;   // prevents restore_privates()
	save_tpc = tpc;               // a C library may call back twice in a row
	run_exec((intptr_t *)code);
	tpc = save_tpc;
	expr_top -= 2;

	if (code != stackcode)
		EFree((char *)code);
	JIT_EXEC_MODE();
	if (!want_result || routine->token == PROC) {
		if (call_back_sym.obj != NOVALUE)
			DeRef(call_back_sym.obj);
		return 0;
	}
	return call_back_sym.obj;
}
#endif

#ifdef EOSX
uintptr_t __cdecl osx_cdecl_call_back(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
						uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
						uintptr_t arg7, uintptr_t arg8, uintptr_t arg9)
{
	// a dummy where CallBack will later assign the value of general_ptr
	// this saves us the trouble of trying to calculate the offset of
	// the callback copy from general_ptr and stuffing that into a LEA
	// calculation
	uintptr_t (*f)(symtab_ptr, uintptr_t, uintptr_t, uintptr_t, uintptr_t,
	uintptr_t, uintptr_t, uintptr_t, uintptr_t, uintptr_t)
	= (uintptr_t (*)(symtab_ptr, uintptr_t, uintptr_t, uintptr_t, uintptr_t,
	uintptr_t, uintptr_t, uintptr_t, uintptr_t, uintptr_t)) (uintptr_t)general_ptr_magic;
	return (f)((symtab_ptr)CALLBACK_POINTER,
									 arg1, arg2, arg3, arg4, arg5,
									 arg6, arg7, arg8, arg9);
}
#endif

#if INTPTR_MAX == INT32_MAX
#define CALL_GENERAL_CALLBACK (*general_ptr)
#else

// Need to force the compiler to use an absolute address
typedef intptr_t (*cbfunc)();
#define CALL_GENERAL_CALLBACK ((cbfunc)general_ptr_magic)
#endif

/* Windows cdecl - Need only one template.
   It can handle a variable number of args.
   Not all args below will actually be provided on a given call. */

intptr_t __cdecl cdecl_call_back(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
						uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
						uintptr_t arg7, uintptr_t arg8, uintptr_t arg9)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr) ((uintptr_t) CALLBACK_POINTER ),
									 arg1, arg2, arg3, arg4, arg5,
									 arg6, arg7, arg8, arg9);
}

/* stdcall Call-back templates for 0-9 unsigned arguments.
 * 0x12345678 address will be overwritten by the symtab_ptr of the
 * Euphoria routine.
 */

intptr_t CALLBACK call_back0()
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER, // will be replaced
									 0, 0, 0, 0, 0,
									 0, 0, 0, 0);
}

intptr_t CALLBACK call_back1(uintptr_t arg1)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER,
									 arg1, 0, 0, 0, 0,
									 0, 0, 0, 0);
}

intptr_t CALLBACK call_back2(uintptr_t arg1, uintptr_t arg2)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER,
									 arg1, arg2, 0, 0, 0,
									 0, 0, 0, 0);
}

intptr_t CALLBACK call_back3(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER,
									 arg1, arg2, arg3, 0, 0,
									 0, 0, 0, 0);
}

intptr_t CALLBACK call_back4(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
							uintptr_t arg4)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER,
									 arg1, arg2, arg3, arg4, 0,
									 0, 0, 0, 0);
}

intptr_t CALLBACK call_back5(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
							uintptr_t arg4, uintptr_t arg5)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER,
									 arg1, arg2, arg3, arg4, arg5,
									 0, 0, 0, 0);
}

intptr_t CALLBACK call_back6(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
							uintptr_t arg4, uintptr_t arg5, uintptr_t arg6)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER,
									 arg1, arg2, arg3, arg4, arg5,
									 arg6, 0, 0, 0);
}

intptr_t CALLBACK call_back7(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
							uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
							uintptr_t arg7)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER,
									 arg1, arg2, arg3, arg4, arg5,
									 arg6, arg7, 0, 0);
}

intptr_t CALLBACK call_back8(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
							uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
							uintptr_t arg7, uintptr_t arg8)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER,
									 arg1, arg2, arg3, arg4, arg5,
									 arg6, arg7, arg8, 0);
}

intptr_t CALLBACK call_back9(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
							uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
							uintptr_t arg7, uintptr_t arg8, uintptr_t arg9)
{
	return (intptr_t) CALL_GENERAL_CALLBACK((symtab_ptr)CALLBACK_POINTER,
									 arg1, arg2, arg3, arg4, arg5,
									 arg6, arg7, arg8, arg9);
}


void shift_args(int argc, char *argv[])
/* insert argv[0] as argv[1] and
	move the other args down */
{
	int i;

	Argc = argc+1;
	Argv = (char **)EMalloc(Argc * sizeof(char *));
	Argv[0] = argv[0];
	Argv[1] = argv[0];
	for (i = 1; i < argc; i++) {
		Argv[i+1] = argv[i];
	}
}

object Command_Line()
{
	int i;
	object_ptr obj_ptr;
	char **argv;
	s1_ptr result;

#ifndef ERUNTIME
	if (Executing) {
		SEQ_PTR(fe.argv)->ref++;
		return fe.argv;
	}
	else {
#endif
		argv = Argv;
		result = NewS1((long)Argc);
		obj_ptr = result->base;
		for (i = 0; i < Argc; i++) {
			*(++obj_ptr) = NewString(*argv++);
		}
#ifdef __unix
		{
			// the first word is what the user typed, which can be just a name
			char *file = program_file();
			if( file != NULL ){
				DeRef( result->base[1] );
				result->base[1] = NewString( file );
			}
		}
#endif
		return MAKE_SEQ(result);
#ifndef ERUNTIME
	}
#endif
}

void Cleanup(int status)
/* clean things up before leaving 0 - ok, non 0 - error */
{
	int fh;
#ifdef __unix
	char *xterm;
#endif

#ifndef ERUNTIME
	int i;
	long c;
	FILE *wrnf = NULL;
#endif

	gameover = TRUE;
#ifndef ERUNTIME
	if( !WRITE_COVERAGE_DB() && in_backend ){
		// check to make sure we're in the backend, and not exiting
		// from the front end (e.g., when user passes -v flag
		screen_output(stderr, "\nUnable to open coverage database!\n");
	}
#endif
	/* Close all user-opened files */
	for (fh = FIRST_USER_FILE; fh < max_user_file; fh++) {
		EClose(fh);
	}

#ifndef ERUNTIME
	Executing = FALSE;
#endif

	if (current_screen != MAIN_SCREEN)
		MainScreen();

	/* conin might be closed here, if we were debugging */
#ifndef ERUNTIME
	if (warning_count && display_warnings) {
		if (TempWarningName) {
			wrnf = iopen(TempWarningName,"w");
			if (wrnf != NULL) {
				for (i = 0; i < warning_count; i++)
					iprintf(wrnf,"%s",warning_list[i]);
				iclose(wrnf);
			}
			else
				screen_output(stderr, "\nUnable to open warning file!\n");
			EFree(TempWarningName);
			TempWarningName = NULL;
		}
		else {
			screen_output(stderr, "\n");
			for (i = 0; i < warning_count; i++) {
				screen_output(stderr, warning_list[i]);
				if (((i+1) % 20) == 0 && use_prompt()) {
					screen_output(stderr, "\nPress Enter to continue, q to quit\n");
					c = getKBchar();
					if (c == 'q') {
						break;
					}
				}
			}
		}
	}
	if (AnyStatementProfile || AnyTimeProfile)
		ProfileCommand();
#endif // ERUNTIME

#ifdef __unix
	if (use_prompt() && have_console &&
		(config.numtextrows < 24 || config.numtextrows > 25 || config.numtextcols != 80 ||
			((xterm = getenv("TERM")) != NULL &&
		  		strcmp_ins(xterm, "xterm") == 0))) 
	{
		screen_output(stderr, "\n\nPress Enter...\n");
		getKBchar();
	}

#else // __unix

	if (use_prompt() && TempWarningName == NULL && display_warnings &&
		(warning_count || (status && !user_abort)))
	{
		DisableControlCHandling();
		// we will have a console if we showed an error trace back or
		// if this program was using a console when it called abort(>0)
		screen_output(stderr, "\n\nPress Enter...\n");
		getKBchar();
	}
#endif // __unix
	EndGraphics();

#ifndef ERUNTIME
#ifdef EXTRA_STATS
	Stats();
#endif


#ifdef _WIN32
	// Note: ExitProcess() - frees all the dlls but won't flush the regular files
	for (i = 0; i < open_dll_count; i++) {
		FreeLibrary(open_dll_list[i]);
	}
#else
	// exit() runs the exit code of the libraries, as in translated programs. On
	// macOS it can call into a library that is not there after dlclose().
#endif // _WIN32
#if 0
	{
		symtab_ptr sym;
		intptr_t len, i;
		sym = TopLevelSub;
		while( sym ){
			if( sym->mode = M_NORMAL ){
				object x = sym->obj;
				if( x >= NOVALUE ) /* do nothing */;
				else if ( IS_ATOM_DBL( x ) && DBL_PTR( x )->cleanup != 0){
					RefDS(x);
					cleanup_double( DBL_PTR( x ) );
				}
				else if (IS_SEQUENCE( x ) && SEQ_PTR_U( x )->cleanup != 0 ){
					RefDS(x);
					cleanup_sequence( SEQ_PTR_U( x ) );
				}
			}
			sym = sym->next;
		}

		sym = TopLevelSub;
		while( sym ){
			if( sym->mode == M_NORMAL ){
				DeRef( sym->obj );
				sym->obj = NOVALUE;
			}
			sym = sym->next;
		}

		sym = TopLevelSub;
		while( sym ){
			if( sym->mode == M_NORMAL &&
				(sym->token == PROC ||
				sym->token == FUNC ||
				sym->token == TYPE) ){

				EFree( sym->u.subp.code - 1 );
				EFree( sym->u.subp.linetab );
			}
			sym = sym->next;
		}

		// deal with M_CONSTANTs:
		sym = fe.st;
		if( sym ){
			len = sym->obj;
			++sym;
			for( i = 1; i <= len; ++i, ++sym ){
				if( sym->mode == M_CONSTANT ){
					DeRef( sym->obj );
					sym->obj = NOVALUE;
				}
			}
		}
	}
	if( fe.st ){
		EFree( fe.st[0].name );
		EFree( fe.st ); // = (symtab_ptr)     get_pos_int(w, *(x_ptr->base+1));
		EFree( fe.sl ); //= (struct sline *) get_pos_int(w, *(x_ptr->base+2));
		EFree( fe.misc ); // = (int *)        get_pos_int(w, *(x_ptr->base+3));
	}
#endif
#endif // ERUNTIME
	exit(status);
}

void UserCleanup(int status)
/* Euphoria abort() */
{
	user_abort = TRUE;
	Cleanup(status);
}

#ifdef __unix
int getKBchar()
{
	echo_wait();
	return read_char(&user_file[0]);
}
#endif

#ifdef _WIN32
static char one_line[1200]; /* UTF-8 */
static unsigned char *next_char_ptr = NULL;

int getKBchar()
// Windows - read next char from keyboard
{
	uint32_t c = 0;
	
	if (next_char_ptr == NULL) {
		key_gets(one_line, sizeof(one_line));
		next_char_ptr = (unsigned char *)one_line;
	}
	if (*next_char_ptr != 0)
		next_char_ptr += neu_read_utf8(next_char_ptr, strlen((char *)next_char_ptr), &c);
	if (c == 0) {
		// end of line
		next_char_ptr = NULL;
		c = '\n';
	} else {
		if (c == CONTROL_Z) {
			c = -1; // EOF
			next_char_ptr--; // Move pointer back to EOF char.
		}
	}

	return c;

}
#endif

void key_gets(char *input_string, int buffsize)
/* return input string from keyboard, in UTF-8 */
/* lets us use any color to echo user input in graphics modes */
{
	int line, len, init_column, column, c;
	struct eu_rccoord cursor;
	char one_char[5];
	int maxin;
	int maxcol;
	uint32_t typed[300];

#ifdef _WIN32
	show_console();
#endif	
	GetTextPositionP(&cursor);

	line = cursor.row;
	init_column = cursor.col;
	maxin = cursor.bufwidth - init_column + 1;
	if (maxin >= (int)(sizeof(typed) / sizeof(typed[0])))
		maxin = sizeof(typed) / sizeof(typed[0]) - 1;
	maxcol = init_column + maxin - 1;
	
	column = init_column;
	
	len = 0;
	
	while (TRUE) {
		c = get_key(TRUE);

		if (c == CR || c == LF)
			break;

		if (c == BS || c == CODE_LEFT) {
			if (len > 0) {
				int width = neu_char_width(typed[--len]);
				if (width > 0) {
					column -= width;
					SetPosition(line, column);
					screen_output(NULL, width == 2 ? "  " : " ");
					SetPosition(line, column);
				}
			}
			continue;
		}
		
		if ((c < ' ' || IS_SPECIAL_KEY(c)) && c != CONTROL_Z)
			continue;   // not a character
		if (len < (int)(sizeof(typed) / sizeof(typed[0])) - 1 && column + neu_char_width(c) - 1 <= maxcol) {
			typed[len++] = c;
			if (c == CONTROL_Z)
				break;
			// update screen display
			one_char[neu_write_utf8(c, (unsigned char *)one_char)] = '\0';
			screen_output(NULL, one_char);
			column += neu_char_width(c);
		}
	}

	{
		int i, n = 0;
		for (i = 0; i < len && n + 5 <= buffsize; i++)
			n += neu_write_utf8(typed[i], (unsigned char *)input_string + n);
		input_string[n] = '\0';
	}
}


object find_from(object a, object bobj, object c)
/* find object a as an element of sequence b starting from c*/
{
	int length;
	object_ptr bp;
	object bv;
	s1_ptr b;

	if (!IS_SEQUENCE(bobj))
		RTFatal("second argument of find/find_from() must be a sequence");

	b = SEQ_PTR(bobj);
	if (!IS_TEXT_S1(b))
		b = SEQ_PTR_U(bobj);
	length = SEQ_LEN(bobj);

	// same rules as the lower limit on a slice
	if (IS_ATOM_INT(c)) {
		;
	}
	else if (IS_ATOM_DBL(c)) {
		c = (object)(DBL_PTR(c)->dbl);
	}
	else
		RTFatal("third argument of find/find_from() must be an atom");

	// we allow c to be $+1, just as we allow the lower limit
	// of a slice to be $+1, i.e. the empty sequence
	if (c < 1 || c > length+1) {
		RTFatal("third argument of find/find_from() is out of bounds (%ld)", c);
	}

	if (is_text(bobj))
		return text_find(b, c - 1, a) + 1;
	bp = b->base;
	bp += c - 1;
	if (IS_ATOM_INT(a)) {
		eudouble da = (eudouble)0;
		int daok = 0;
		while (TRUE) {
			bv = *(++bp);
			if (IS_ATOM_INT(bv)) {
				if (a == bv) {
					return bp - (object_ptr)b->base;
				}
			}
			else if (!IS_ATOM(bv)) {
				continue;  // can't be equal so skip it.
			}
			else if (bv == NOVALUE) {
				break;  // we hit the end marker
			}
			else {  /* INT-DBL case */
				if (! daok) {
					da = (eudouble)a;
					daok = 1;
				}
				if (da == DBL_PTR(bv)->dbl)
					return bp - (object_ptr)b->base;
			}
		}
	}

	else if (IS_ATOM_DBL(a)) {
		eudouble da = DBL_PTR(a)->dbl;
		while (TRUE) {
			bv = *(++bp);
			if (IS_ATOM_INT(bv)) {
				if (da == (eudouble)bv) {  /* DBL-INT case */
					return bp - (object_ptr)b->base;
				}
			}
			else if (!IS_ATOM(bv)) {
				continue;  // can't be equal so skip it.
			}
			else if (bv == NOVALUE) {
				break;  // we hit the end marker
			}
			else {  /* DBL-DBL case */
				if (da == DBL_PTR(bv)->dbl)
					return bp - (object_ptr)b->base;
			}
		}
	}
	else { // a sequence, or a map or a routine (which have a length of 0 in their s1)
		int a_len;

		length -= c - 1;
		a_len = SEQ_LEN(a);
		while (TRUE) {
			bv = *(++bp);
			if (bv == NOVALUE) {
				break;  // we hit the end marker
			}

			if (!IS_ATOM(bv)) {
				if (a_len == SEQ_LEN(bv)) {
					/* a is SEQUENCE => not INT-INT case */
					if (equal_objects(a, bv))
						return bp - (object_ptr)b->base;
				}
			}
		}
	}

	return 0;
}

object e_match_from(object aobj, object bobj, object c)
/* find sequence a as a slice within sequence b
   sequence a may not be empty */
{
	int ntries, len_remaining;
	object_ptr a1, b1, bp;
	object_ptr ai, bi;
	object av, bv;
	int lengtha, lengthb;
	s1_ptr a, b;

	if (!IS_SEQUENCE(aobj))
		RTFatal("first argument of match/match_from() must be a sequence");

	if (!IS_SEQUENCE(bobj))
		RTFatal("second argument of match/match_from() must be a sequence");

	int texts = is_text(aobj) && is_text(bobj);
	a = texts ? SEQ_PTR(aobj) : SEQ_PTR_U(aobj);
	b = texts ? SEQ_PTR(bobj) : SEQ_PTR_U(bobj);

	lengtha = SEQ_LEN(aobj);
	if (lengtha == 0)
		RTFatal("first argument of match/match_from() must be a non-empty sequence");

	// same rules as the lower limit on a slice
	if (IS_ATOM_INT(c)) {
		;
	}
	else if (IS_ATOM_DBL(c)) {
		c = (object)(DBL_PTR(c)->dbl);
	}
	else
		RTFatal("third argument of match/match_from() must be an atom");

	lengthb = SEQ_LEN(bobj);

	// we allow c to be $+1, just as we allow the lower limit
	// of a slice to be $+1, i.e. the empty sequence
	if (c < 1 || c > lengthb+1) {
		RTFatal("third argument of match/match_from() is out of bounds (%ld)", c);
	}

	if (texts)
		return text_match(a, b, c - 1) + 1;
	b1 = b->base;
	bp = b1 + c - 1;
	a1 = a->base;
	ntries = lengthb - lengtha - c + 2; // will be max 0, when c is lengthb+1
	while (--ntries >= 0) {
		ai = a1;
		bi = bp;

		len_remaining = lengtha;
		do {
			ai++;
			bi++;
			av = *ai;
			bv = *bi;
			if (av != bv) {
				if (IS_ATOM_INT(av) && IS_ATOM_INT(bv)) {
					bp++;
					break;
				}
				else if (!equal_objects(av, bv)) {
					bp++;
					break;
				}
			}
			if (--len_remaining == 0)
				return(bp - b1 + 1); /* perfect match */
		} while (TRUE);
	}
	return 0; /* couldn't match */
}

static void join_objects( object_ptr target, object a, object b )
// a & b, where one of the two is a sequence
{
	if (IS_SEQUENCE(a) && IS_SEQUENCE(b))
		Concat(target, a, b);
	else if (IS_SEQUENCE(a)) {
		Ref(b);
		Append(target, a, b);
	}
	else {
		Ref(a);
		Prepend(target, b, a);
	}
}

void InsertAt( object_ptr target, object a, object b, intptr_t pos )
// target = insert(a, b, pos)
{
	object old = *target;

	if (is_text( a )) {
		intptr_t at = pos <= 0 ? 0 : pos > SEQ_LEN( a ) ? SEQ_LEN( a ) : pos - 1;
		if (IS_ATOM_INT( b ) && text_splice( target, a, at, at, b ))
			return;
	}
	Ref( b );
	if (pos <= 0)
		Prepend( target, a, b );
	else if (pos > SEQ_LEN( a ))
		Append( target, a, b );
	else if (old == a && SEQ_PTR( a )->ref == 1)
		*target = Insert( a, b, pos );
	else {
		RefDS( a ); // Insert() makes a copy, and lets go of this one
		*target = Insert( a, b, pos );
		DeRef( old );
	}
}

void Splice( object_ptr target, object a, object b, intptr_t pos )
// target = splice(a, b, pos)
{
	object old = *target;
	s1_ptr s1, s2;
	intptr_t i;
	int in_place;

	if (!IS_SEQUENCE( b ))
		InsertAt( target, a, b, pos );
	else if (pos <= 0)
		Concat( target, b, a );
	else if (pos > SEQ_LEN( a ))
		Concat( target, a, b );
	else if (is_text( a ) && text_splice( target, a, pos - 1, pos - 1, b ))
		return;
	else {
		RefDS( b ); // it may be a or the target
		in_place = old == a && SEQ_PTR( a )->ref == 1;
		if (!in_place)
			RefDS( a ); // for the copy, as above
		s2 = SEQ_PTR_U( b );
		s1 = Add_internal_space( a, pos, s2->length );
		for (i = 1; i <= s2->length; i++) {
			object x = s2->base[i];

			Ref( x );
			s1->base[pos + i - 1] = x;
		}
		*target = MAKE_SEQ( s1 );
		DeRefDS( b );
		if (!in_place)
			DeRef( old );
	}
}

void Replace( replace_ptr rb )
{
//  normalise arguments, dispatch special cases
	int start_pos, end_pos, seqlen, replace_len, replaced, i;
	object copy_from, copy_to, target;
	object_ptr from;
	s1_ptr s1, s2;

	start_pos = (IS_ATOM_INT(*rb->start)) ? *rb->start : (int)(DBL_PTR(*rb->start)->dbl);
	end_pos = (IS_ATOM_INT(*rb->stop)) ? *rb->stop : (int)(DBL_PTR(*rb->stop)->dbl);

	copy_to   = *rb->copy_to;
	copy_from = *rb->copy_from;

	seqlen = SEQ_LEN( copy_to );

	if (end_pos < 0 && start_pos <= seqlen) {  // return (replacement & target)
		join_objects( rb->target, copy_from, copy_to );
		return;
	}

	if (end_pos > seqlen)
		end_pos = seqlen;   // Can't be after last position.

	if (start_pos < 1){
		if (seqlen > 0){
			start_pos = 1;
		}
		else{
			start_pos = 0;
		}
	}

	if (start_pos > seqlen) {  // return (target & replacement)
		join_objects( rb->target, copy_to, copy_from );
		return;
	}

	target = *rb->target;
	if (start_pos < 2 ) { //replacing start or all
		if (end_pos == seqlen) { // all
			Ref(copy_from);
			if( IS_SEQUENCE( copy_from ) ){
				*rb->target = copy_from;
				DeRef(target);
			}
			else if (is_text( copy_to ) && text_splice( rb->target, copy_to, 0, seqlen, copy_from ))
				;
			else{
				s1 = NewS1( 1 );
				s1->base[1] = copy_from;
				*rb->target = MAKE_SEQ( s1 );
				DeRef( target );
			}
			return;
		}
		else if( end_pos < 1 ){
			join_objects( rb->target, copy_from, copy_to );
			return;
			}

	}
	if (start_pos > end_pos) {  // just splice
		Splice( rb->target, copy_to, copy_from, start_pos );
		return;
	}

	if (is_text( copy_to ) && text_splice( rb->target, copy_to, start_pos - 1, end_pos, copy_from ))
		return;

	// actual inner replacing
	Ref( copy_from ); // it may be the target, or part of it
	if (IS_SEQUENCE( copy_from )) {
		s2 = SEQ_PTR_U( copy_from );
		from = s2->base + 1;
		replace_len = s2->length;
	}
	else {
		from = &copy_from;
		replace_len = 1;
	}
	replaced = end_pos - start_pos + 1;
	for (i = 0; i < replace_len; i++)
		Ref( from[i] );
	if (target == copy_to && SEQ_PTR( target )->ref == 1 && !is_text( target )) {
		// in place
		s1 = SEQ_PTR_U( target );
		for (i = start_pos; i <= end_pos; i++) {
			object old = s1->base[i];

			s1->base[i] = ATOM_0;
			DeRef( old );
		}
		if (replace_len > replaced)
			s1 = Add_internal_space( target, end_pos + 1, replace_len - replaced );
		else if (replace_len < replaced) {
			assign_slice_seq = &s1;
			Remove_elements( start_pos + replace_len, end_pos, 1 );
		}
		memcpy( s1->base + start_pos, from, replace_len * sizeof(object) );
		*rb->target = MAKE_SEQ( s1 );
	}
	else {
		s1 = SEQ_PTR_U( copy_to );
		s2 = NewS1( seqlen - replaced + replace_len );
		memcpy( s2->base + 1, s1->base + 1, (start_pos - 1) * sizeof(object) );
		memcpy( s2->base + start_pos, from, replace_len * sizeof(object) );
		memcpy( s2->base + start_pos + replace_len, s1->base + end_pos + 1,
				(seqlen - end_pos) * sizeof(object) );
		for (i = 1; i < start_pos; i++)
			Ref( s1->base[i] );
		for (i = end_pos + 1; i <= seqlen; i++)
			Ref( s1->base[i] );
		*rb->target = MAKE_SEQ( s2 );
		DeRef( target );
	}
	DeRef( copy_from );
}

cleanup_ptr DeleteRoutine( int e_index ){
	cleanup_ptr cup;

#ifdef ERUNTIME
	cup = rt00[e_index].cleanup;
#else
	cup = e_cleanup[e_index];
#endif
	if( cup == 0 ){
		cup = (cleanup_ptr)EMalloc( sizeof(struct cleanup) );
#ifdef ERUNTIME
		rt00[e_index].cleanup = cup;
#else
		e_cleanup[e_index] = cup;
#endif
	}
	cup->type = CLEAN_UDT;
	cup->func.rid = e_index;
	cup->next = 0;
	return cup;
}

int memcopy( void *dest, size_t avail, void *src, size_t len)
{
	// Only copies memory if both dest and source are valid addresses, and
	// all of the source can be copied.

	if (dest == 0) return -1; // No destination supplied
	if (src == 0) return -2; // No source supplied
	if (len > avail) return -3; // Source is too large;
	if ((char *)dest + len <= (char *)dest) return -4; // Writing outside of RAM
	if ((char *)src + len <= (char *)src) return -5; // Reading outside of RAM
	memcpy(dest, src, len);
	return 0;
}

cleanup_ptr ChainDeleteRoutine( cleanup_ptr old, cleanup_ptr prev ){
	cleanup_ptr new_cup;
	int res;

	new_cup = (cleanup_ptr)EMalloc( sizeof(struct cleanup) );
	res = memcopy( new_cup, sizeof(struct cleanup), old, sizeof(struct cleanup) );
	if (res != 0) {
		RTFatal("Internal error: ChainDeleteRoutine memcopy failed (%d).", res);
	}

	new_cup->next = prev;

	return new_cup;
}

object AddCleanup( object x, cleanup_ptr cup, int from ){
/* What delete_routine( x, id ) returns: x with this clean-up routine, or a copy if something
   else holds x. The result has a reference of its own. */
	cleanup_ptr before;
	int copy;

	if( IS_ROUTINE( x ) )
		RTFatal("a routine cannot have a clean-up routine of its own");
	if( IS_ATOM_INT( x ) ){
		x = NewDouble( (eudouble)x );
		DBL_PTR( x )->cleanup = cup;
		return x;
	}
	if( from != CLEANUP_OF_TEMP ){
		RefDS( x ); /* the literal or the variable keeps the one that it has */
	}
	if( IS_ATOM_DBL( x ) ){
		before = DBL_PTR( x )->cleanup;
		copy = !before && DBL_PTR( x )->ref > (from == CLEANUP_OF_TEMP ? 1 : 2);
	}
	else if( is_text( x ) || (IS_SEQUENCE( x ) && IS_WIDENED( SEQ_PTR( x ) )) ){
		before = NULL; /* there is no room for one in a compact text */
		copy = 1;
	}
	else{
		before = SEQ_PTR_U( x )->cleanup;
		copy = !before && SEQ_PTR_U( x )->ref > (from == CLEANUP_OF_TEMP ? 1 : 2);
	}
	if( copy || from == CLEANUP_OF_LITERAL ){
		if( IS_ATOM_DBL( x ) ){
			object same = NewDouble( DBL_PTR( x )->dbl );
			DeRefDS( x );
			x = same;
		}
		else{
			x = CopyObject( x );
		}
	}
	else if( before ){
		cup = ChainDeleteRoutine( cup, before );
	}
	if( IS_ATOM_DBL( x ) ){
		DBL_PTR( x )->cleanup = cup;
	}
	else{
		SEQ_PTR_U( x )->cleanup = cup;
	}
	return x;
}

object eu_sizeof( object data_type ){
	long dt;
	if( IS_ATOM_INT( data_type ) ){
		dt = data_type;
	}
	else if( IS_ATOM( data_type ) ){
		dt = (long) DBL_PTR( data_type )->dbl;
	}
	else{
		RTFatal("Argument to sizeof must be an atom");
	}
	switch( dt ){
		case C_DOUBLE:
			return sizeof( double );
		case C_FLOAT:
			return sizeof( float );
		case C_CHAR:
		case C_UCHAR:
			return sizeof( char );
		case C_SHORT:
		case C_USHORT:
			return sizeof( short );
		case C_POINTER:
			return sizeof( void* );
		case C_INT:
		case C_UINT:
			return sizeof( int );
		case C_LONG:
		case C_ULONG:
			return sizeof( long );
		case C_LONGLONG:
			return sizeof( long long );
		case C_ULONGLONG:
			return sizeof( unsigned long long );
		default:
#ifdef EUFFI
			/* C_BOOL8, C_STRING and struct types */
			return neu_ffi_sizeof( (uintptr_t)dt );
#else
			return 0;
#endif
	}
}

