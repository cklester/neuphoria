/*****************************************************************************/
/*      (c) Copyright - See License.txt       */
/*****************************************************************************/
/*                                                                           */
/*                        C INTERFACE / MACHINE FUNCTION                     */
/*                                                                           */
/*****************************************************************************/

/* It's ok to assume that a machine_func/machine_proc call
   is coming from a standard .e file, as far as arguments being sequences
   versus atoms, but don't assume integers will be in 31-bit
   machine integer format just because of the integer type
   check conversion. We must allow the user to call machine_func/
   machine_proc directly, even if he passes integers in f.p. format */

#define _LARGEFILE64_SOURCE
#include <stdlib.h>
#include <inttypes.h>
#include <stdint.h>
#if defined(_WIN32) && INTPTR_MAX == INT64_MAX
// MSVCRT doesn't handle long double output correctly
#define __USE_MINGW_ANSI_STDIO 1
#endif
#include <stdio.h>
#include <math.h>
#include <float.h>

#include <be_ver.h>

#include "global.h"
#include "alldefs.h"
#include "execute.h"
#include "version.h"
#include "be_runtime.h"
#include "be_rterror.h"
#include "be_main.h"
#include "be_w.h"
#include "be_runtime.h"
#include "be_symtab.h"
#include "be_machine.h"
#include "be_places.h"
#include "be_pcre.h"
#include "be_task.h"
#include "be_alloc.h"
#include "be_map.h"
#include "be_routine.h"
#include "be_try.h"
#include "be_seqops.h"
#include "be_unicode.h"
#include "be_execute.h"
#include "be_socket.h"
#include "be_coverage.h"
#include "be_syncolor.h"
#include "be_debug.h"
#include "be_bytes.h"
#include "be_secret.h"

#ifdef __APPLE__
#include <mach-o/dyld.h>
#endif

#ifdef __linux__
#include <malloc.h>
#endif

#ifdef __unix

#include <strings.h>
#define stricmp strcasecmp

#ifdef EBSD
#define NAME_MAX 255
#endif

// This is a workaround for ARM not recognizing INFINITY, which is included math.h
// but is not recognized. This seems to be a bug/issue with Scratchbox and Maemo SDK
#ifdef EARM
#ifndef INFINITY
#define INFINITY (1.0/0.0)
#endif 
#endif


#include <sys/mman.h>
#include <sys/ucontext.h>
#ifdef __APPLE__
#include <mach/thread_status.h>
#endif

#include <dirent.h>
#include <sys/stat.h>
#include <sys/file.h>
#include <dlfcn.h>
#include <sys/times.h>
#include <unistd.h>
#include <termios.h>
#include <sys/ioctl.h>
#include <sys/types.h>
#include <sys/utsname.h>

#ifndef MAP_ANONYMOUS
#define MAP_ANONYMOUS MAP_ANON
#endif

#ifdef __EMSCRIPTEN__
/* A browser has no shared libraries. The C libraries that a program uses are
   linked into it, and their routines are found in a table: web/linked.c. */
#include "web/linked.h"
#include <emscripten.h>
#define dlopen(name, mode) neu_linked_library(name)
#define dlsym(lib, name) neu_linked_routine(lib, name)
#define dlerror() neu_linked_error()
#endif

#ifndef LOCK_SH
#define LOCK_SH  1 /* shared lock */
#define LOCK_EX  2 /* exclusive lock */
#define LOCK_NB  4 /* don't block when locking */
#define LOCK_UN  8 /* unlock */
#endif

#else // __unix

#include <io.h>
#include <direct.h>


#include <direct.h>
#endif  // not __unix

#include <time.h>
#include <string.h>

#ifdef _WIN32
#include <windows.h>
#endif

#ifdef EMINGW
#include <sys/stat.h>
#include <dirent.h>
#endif

#include <signal.h>

extern eudouble eustart_time; /* from be_runtime.c */

/*****************/
/* Local defines */
/*****************/
/* 30-bit magic #s for old Complete & PD Edition binds */
#define COMPLETE_MAGIC ('1' + ('2'<< 8) + ('3' << 16) + ('O' << 24))
unsigned char * new_page();

/**********************/
/* Exported variables */
/**********************/
#ifdef _WIN32
HINSTANCE winInstance;
#endif

int is_batch = 0; /* batch mode? 1=no, 0=yes */
int is_test  = 0; /* test mode? 1=no, 0=yes */
char TempBuff[TEMP_SIZE]; /* buffer for error messages */

int c_routine_next = 0;       /* index of next available element */
int c_routine_size = 0;       /* number of c_routine structs allocated */
struct arg_info *c_routine = NULL; /* array of c_routine structs */

int allow_break = TRUE;       /* allow control-c/control-break to kill prog */
int control_c_count = 0;      /* number of control-c/control-break since
								 last call */
intptr_t *profile_sample = NULL;
volatile int sample_next = 0;

int line_max; /* current number of text lines on screen */
int col_max;  /* current number of text columns on screen */
#ifdef __unix
int consize_ioctl = 0;	/* 1 if line_max or col_max came from ioctl */
#endif

struct videoconfig config;
struct videoconfigEx configEx;

int screen_lin_addr; /* screen segment */
char *crash_msg = NULL;  /* user's crash message or NULL */
unsigned current_fg_color = 7;
unsigned current_bg_color = 0;

extern char **Argv;
extern int Argc;

/********************/
/* Local variables */
/*******************/

/* cdecl callback - one size fits all */
LRESULT __cdecl cdecl_call_back();

/* stdcall callbacks for each number of args */
LRESULT CALLBACK call_back0();
LRESULT CALLBACK call_back1(unsigned);
LRESULT CALLBACK call_back2(unsigned, unsigned);
LRESULT CALLBACK call_back3(unsigned, unsigned, unsigned);
LRESULT CALLBACK call_back4(unsigned, unsigned, unsigned, unsigned);
LRESULT CALLBACK call_back5(unsigned, unsigned, unsigned, unsigned, unsigned);
LRESULT CALLBACK call_back6(unsigned, unsigned, unsigned, unsigned, unsigned,
							unsigned);
LRESULT CALLBACK call_back7(unsigned, unsigned, unsigned, unsigned, unsigned,
							unsigned, unsigned);
LRESULT CALLBACK call_back8(unsigned, unsigned, unsigned, unsigned, unsigned,
							unsigned, unsigned, unsigned);
LRESULT CALLBACK call_back9(unsigned, unsigned, unsigned, unsigned, unsigned,
							unsigned, unsigned, unsigned, unsigned);

int is_debugging = 0;
int use_prompt() {
	return (is_batch == 0 && is_test == 0 && has_console() == 0) || TraceOn != 0;
}

#if defined(EMINGW)
#define setenv MySetEnv
static int MySetEnv(const char *name, const char *value, const int overwrite) {
	int len;
	char *str;

	if (!overwrite && (getenv(name) != NULL))
		return 0;

	len = strlen(name) + 1 + strlen(value);
	str = EMalloc(len + 1);
	if (! str)
		return 0;
	snprintf(str, len+1, "%s=%s", name, value);
	str[len] = '\0'; // ensure NULL
	len = putenv(str); // which makes a copy, on Windows
	EFree(str);
	return len;
}
#endif

/* Converts any atom to an integer object if the atom's value can be expressed as such, otherwise return unchanged. */
object ATOM_TO_ATOM_INT( object X ) {
	if ( IS_ATOM( X ) && !IS_ATOM_INT( X ) ) { 
		eudouble TMP_dbl = DBL_PTR( X )->dbl;
		if( TMP_dbl >= MININT_DBL && TMP_dbl < MAXINT_DBL_PLUS1 &&
		    TMP_dbl == (eudouble)(object)TMP_dbl ){
			X = MAKE_INT((object)TMP_dbl);
		}
	}
	return X;
}

uintptr_t get_pos_int(char *where, object x)
/* return a positive integer value if possible.  The value 
 * returned between -2^30 to 2^64-1. It will fail if x is
 * a sequence. */
{
	if (IS_ATOM_INT(x))
		return INT_VAL(x);
	else if (IS_ATOM(x)) {
		/* not unsigned long: it is 32 bits on 64-bit Windows and would
		   truncate addresses above 4 GB */
		eudouble d = DBL_PTR(x)->dbl;
		if (d < 0)
			return (uintptr_t)(intptr_t)d;
		return (uintptr_t)d;
	}
	else {
		RTFatal("%s: an integer was expected, not a %s", where, kind_of(x));
	}
}

/* Pointers. A pointer, or an address or handle that C keeps in one, is a signed
   number in Neuphoria on a 64-bit system. That is what the hardware and Windows
   do: the unused high bits repeat the highest used one, so INVALID_HANDLE_VALUE
   is -1. Read like this, every one of them fits an integer. Read as unsigned,
   those with the high bit set need more bits than a double has, and came back as
   a different pointer. One that does not fit is an error, never rounded.
   On a 32-bit system it is unsigned, and a double holds it exactly. */
object make_pointer(uintptr_t p)
{
#if INTPTR_MAX != INT32_MAX
	if ((intptr_t)p < MININT || (intptr_t)p > MAXINT)
		RTFatal("a pointer from C, #%" PRIXPTR ", does not fit an integer", p);
	return (object)p;
#else
	return MAKE_UINT(p);
#endif
}

uintptr_t pointer_value(char *where, object x)
/* the pointer in x, an atom; where names the operation for the error message */
{
	eudouble d;
	if (IS_ATOM_INT(x))
		return (uintptr_t)x;
	if (!IS_ATOM(x))
		RTFatal("%s: a pointer was expected, not a %s", where, kind_of(x));
	d = DBL_PTR(x)->dbl;
#if INTPTR_MAX != INT32_MAX
	/* written so that a NaN fails too */
	if (!(d >= MININT_DBL && d < MAXINT_DBL_PLUS1))
		RTFatal("%s: %.17g is not a pointer: a pointer is an integer, "
				"negative if its highest bit is set", where, (double)d);
	return (uintptr_t)(intptr_t)d;
#else
	return eu_dbl_to_uptr(d);
#endif
}

IFILE long_iopen(char *name, char *mode)
/* iopen a file. Has support for Windows 95 long filenames */
{
	IFILE f = iopen(name, mode);
	return f;
}

char *name_ext(char *s)
/* returns a pointer to the 8.3 file name & extension part of a path */
/* Note - forward slash is also legal on DOS/Windows - fix? */
{
	int i;

	i = strlen(s);
	while (i >= 0 && s[i] != '\\' && s[i] != '/') // check for ':' too? ok as used so far
		i--;
	if (i >= 0)
		return s + i + 1;
	else
		return s;
}

uint64_t get_uint64( object x ){
	if (IS_ATOM_INT(x)){
		return x;
	}

	if (IS_ATOM(x)){
		return eu_dbl_to_u64(DBL_PTR(x)->dbl);
	}
	RTFatal("an integer was expected, not a %s", kind_of(x));
}

object get_int(object x)
/* return an integer value if possible, truncated to the size of an object. */
{
	if (IS_ATOM_INT(x)){
		return x;
	}

	if (IS_ATOM(x)){
		if (DBL_PTR(x)->dbl <= 0.0){
			return (object)(DBL_PTR(x)->dbl);
		}
		else{
			return (object)(uintptr_t)(DBL_PTR(x)->dbl);
		}
	}
	RTFatal("an integer was expected, not a %s", kind_of(x));

}

/* Note: side effects could happen from double eval of x */
#define Get_Int(x) (IS_ATOM_INT(x) ? INT_VAL(x) : get_int(x))

#ifdef __unix
struct termios savetty; // initial tty state for STDIN
struct termios newtty;  // current tty state for STDIN
static int tty_known = FALSE;
static int tty_changed = FALSE; // TRUE if STDIN may not be as it was at the start

static void know_tty()
/* STDIN can become a terminal after the program started */
{
	if (!tty_known && tcgetattr(STDIN_FILENO, &savetty) == 0) {
		tty_known = TRUE;
		newtty = savetty;
		newtty.c_cc[VTIME] = 0;
	}
}

void echo_wait()
// sets tty to wait for input and echo keystrokes
{
	know_tty();
	newtty.c_lflag |= ICANON;
	newtty.c_lflag |= ECHO;   // turns on echo
	newtty.c_cc[VMIN] = 1;    // wait for input
	tty_changed = TRUE;
	tcsetattr(STDIN_FILENO, TCSANOW, &newtty);
}

void noecho(int wait)
// sets tty to not echo keystrokes, and either wait for input or not
{
	know_tty();
	newtty.c_lflag &= ~ICANON;
	newtty.c_lflag &= ~ECHO;   // turns off echo
	newtty.c_cc[VMIN] = wait;  // wait for input, if wait = 1
	tty_changed = TRUE;
	tcsetattr(STDIN_FILENO, TCSANOW, &newtty);
}

void original_tty()
/* The terminal as it was, for a program that this one starts: after get_key() and
   wait_key() it would not show what is typed. Only if there is a need, for this stops
   a program in the background. The next read of a key or a line sets it again. */
{
	if (tty_known && tty_changed) {
		tcsetattr(STDIN_FILENO, TCSANOW, &savetty);
		tty_changed = FALSE;
	}
}
#endif

void call_machine_code(uintptr_t addr)
/* call() from translated code: run machine code at addr, in execute mode
   for MAP_JIT memory on Apple Silicon */
{
	JIT_EXEC_MODE();
	(*(void(*)())addr)();
	JIT_WRITE_MODE();
}

void InitGraphics()
/* initialize for graphics */
{
#ifdef __unix
	know_tty();     // save the initial state
#endif

	NewConfig(FALSE);

}

void EndGraphics()
{
#ifdef _WIN32
	SetConsoleMode(console_output, orig_console_mode); // back to normal
#endif
#ifdef __unix
	if (tty_known)
		tcsetattr(STDIN_FILENO, TCSANOW, &savetty);
#endif
}

#define MODE_19_BASE ((unsigned)0xA0000)
#define MODE_19_WIDTH 320
#define MODE_19_HEIGHT 200


void RestoreConfig()
/* put graphics mode etc back the way it is supposed to be
   e.g. after system call */
{
}

void NewConfig(int raise_console)
/* note new video configuration - this doesn't work
   after a system call that changes modes - could be out of sync */
{
#ifdef _WIN32
	CONSOLE_SCREEN_BUFFER_INFO info;
	if (raise_console) {
		// properly initializes the console when running in neu mode
		show_console();

		GetConsoleScreenBufferInfo(console_output, &info);
 		configEx.screenrows = info.srWindow.Bottom - info.srWindow.Top + 1;
 		configEx.screencols = info.srWindow.Right - info.srWindow.Left + 1;
		line_max = info.dwSize.Y;
		col_max = info.dwSize.X;
	} else {
		// don't care on startup - this will be initialized later.
		line_max = 25;
		col_max = 80;
		configEx.screenrows = 25;
		configEx.screencols = 80;
	}

	config.numtextrows = line_max;
	config.numtextcols = col_max;

	config.mode = 3;
	config.monitor = _COLOR;
	config.numcolors = 32;
	config.numxpixels = 0;
	config.numypixels = 0;
	config.numvideopages = 1;
#endif

#ifdef __unix
	char *env_lines;
	char *env_cols;
	int x;
	struct winsize ws;
	UNUSED(raise_console);

	config.mode = 3;
	config.numxpixels = 0;
	config.numypixels = 0;
	config.numvideopages = 1;
	line_max = 0;
	col_max = 0;
	consize_ioctl = 0;

	env_lines = getenv("LINES");
	if (env_lines != NULL) {
		x = atoi(env_lines);
		if (x > 0 && x < 9999) {
			// value looks reasonable
			line_max = x;
		}
	}
	env_cols = getenv("COLUMNS");
	if (env_cols != NULL) {
		x = atoi(env_cols);
		if (x > 0 && x < 99999) {
			// value looks reasonable
			col_max = x;
		}
	}

	if ( ((col_max == 0) || (line_max == 0)) && !ioctl(STDIN_FILENO, TIOCGWINSZ, &ws))  {
		line_max = ws.ws_row;
		col_max = ws.ws_col;
		consize_ioctl = 1;
	}

	if (line_max < 5 || line_max > 9999 ||
		col_max < 10 || col_max > 99999) {
		// something is wrong - use default pessimistic values
		line_max = 24;  // default value
		col_max = 80;   // default value
		consize_ioctl = 0;
	}

	if (line_max > MAX_LINES)
		line_max = MAX_LINES;
	if (col_max > MAX_COLS)
		col_max = MAX_COLS;

	config.monitor = _COLOR;
	config.numcolors = 16;
	config.numtextrows = line_max;
	config.numtextcols = col_max;
	configEx.screenrows = line_max;
	configEx.screencols = col_max;
#endif

	screen_col = 1;
	if (config.monitor == _MONO ||
		config.monitor == _ANALOGMONO ||
		config.mode == 7)
		screen_lin_addr = (0xb000 << 4);
	else
		screen_lin_addr = (0xb800 << 4);
}

static object Graphics_Mode(object x)
/* x is the graphics mode */
{
	UNUSED(x);
#if defined(_WIN32)
	NewConfig(TRUE);
#endif
	return ATOM_0;
}

static object Video_config()
/* video_config built-in */
{
	object_ptr obj_ptr;
	s1_ptr result;
#if defined(_WIN32)
	NewConfig(TRUE); // Windows size might have changed since last call.
#endif
	result = NewS1((int)10);
	obj_ptr = result->base;

	obj_ptr[1] = (config.monitor != _MONO) &&
				 (config.monitor != _ANALOGMONO);
	obj_ptr[2] = config.mode;
	obj_ptr[3] = config.numtextrows;
	obj_ptr[4] = config.numtextcols;
	obj_ptr[5] = config.numxpixels;
	obj_ptr[6] = config.numypixels;
	obj_ptr[7] = config.numcolors;
	obj_ptr[8] = config.numvideopages;
	obj_ptr[9] = configEx.screenrows;
	obj_ptr[10] = configEx.screencols;
	return MAKE_SEQ(result);
}

static object Cursor(object x)
/* set style of cursor */
{
	
#ifdef _WIN32
	short style;
	CONSOLE_CURSOR_INFO c;
	style = get_int(x);
	c.dwSize = (style == 0x0607) ? 12 :
			   (style == 0x0507) ? 25 :
			   (style == 0x0407) ? 50 :
								  100;
	c.bVisible = (style != 0x02000);
	SetConsoleCursorInfo(console_output, &c);
	return ATOM_1;
#endif
#ifdef __unix
	// leaveok(stdscr, style != 0x02000); doesn't work very well
	x = 1;
	return x;
#endif
	
}

static object TextRows(object x)
/* text_rows built-in */
{

#ifdef _WIN32
	COORD newsize;
	int new_rows;

	new_rows = get_int(x);
	NewConfig(TRUE);
	newsize.X = config.numtextcols;
	newsize.Y = new_rows;
	SetConsoleScreenBufferSize(console_output, newsize);
	NewConfig(TRUE);
#else
	UNUSED(x);
#endif
	NewConfig(TRUE);
	return MAKE_INT(line_max);
}

object Wrap(object x)
/* set line wrap mode */
{
	wrap_around = get_int(x);
#if defined(_WIN32)
	show_console();
#endif
	return ATOM_1;
}

#ifdef __unix
static char *bl20 = "                    ";

void blank_lines(int line, int n)
// Write n blank lines at the specified line (origin 0).
// The cursor is moved.
{
	int b;
	int j;

	for (j = 1; j <= n; j++) {
		b = config.numtextcols;
		SetPosition(++line, 1);
		while (b >= 20) {
			iputs(bl20, stdout); // 20 blanks
			update_screen_string(bl20);
			screen_col += 20;
			b -= 20;
		}
		while (b >= 1) {
			iputs(" ", stdout); // 1 blank
			update_screen_string(" ");
			screen_col += 1;
			b -= 1;
		}
	}
	if (n)
	  iflush(stdout);
}
#endif

void do_scroll(int top, int bottom, int amount)
// scroll the screen from top line to bottom line by amount
// amount is positive => text moves up
{

#ifdef _WIN32
	SMALL_RECT src, clip;
	COORD dest;
	CHAR_INFO fill_char;
	CONSOLE_SCREEN_BUFFER_INFO info;

	show_console();
	GetConsoleScreenBufferInfo(console_output, &info);
	src.Left = 0;
	src.Right = info.dwSize.X - 1;
	src.Top = top - 1;
	src.Bottom = bottom - 1;
	clip = src;
	dest.X = 0;
	dest.Y = src.Top - amount;

	fill_char.Char.AsciiChar = ' ';
	fill_char.Attributes = info.wAttributes;
	if (abs(amount) > abs(bottom - top + 1)) {
		EClearLines(top, bottom, info.dwSize.X, fill_char.Attributes);
	}
	else {
		ScrollConsoleScreenBuffer(console_output,
							  &src,
							  &clip,
							  dest,
							  &fill_char);
	}
#endif

#ifdef __unix
	short c1;
	short r1;
	int t;
	int i;
	int j;
	int b;
	int prev_t;
	int prev_b;
	int fg;
	int newl;
	int bg;
	// save the current position
	r1 = screen_line;
	c1 = screen_col;
	fg = current_fg_color;
	bg = current_bg_color;
	prev_t = -1;
	prev_b = -1;
	if (abs(amount) > abs(bottom - top)) {
		// clear the window
		blank_lines(top-1, bottom-top+1);
	}
	else if (amount > 0) {
		// copy some lines up
		for (i = top; i <= bottom - amount; i++) {
			SetPosition(i, 1);
			newl = i - 1;
			for (j = 0; j < col_max; j++) {
				screen_image[newl][j] = screen_image[newl+amount][j];
				t = screen_image[newl][j].fg_color;
				b = screen_image[newl][j].bg_color;
				if (t != prev_t) {
					SetTColor(t);
					prev_t = t;
				}
				if (b != prev_b) {
					SetBColor(b);
					prev_b = b;
				}
				put_cell(screen_image[newl][j].ascii);
			}
			iflush(stdout);
		}
		// put blank lines at bottom
		SetBColor(bg);
		blank_lines(bottom-amount, amount);
		iflush(stdout);
	}
	else if (amount < 0) {
		// copy some lines down
		for (i = bottom; i >= top-amount; i--) {
			SetPosition(i, 1);
			newl = i - 1;
			for (j = 0; j < col_max; j++) {
				screen_image[newl][j] = screen_image[newl+amount][j];
				t = screen_image[newl][j].fg_color;
				b = screen_image[newl][j].bg_color;
				if (t != prev_t) {
					SetTColor(t);
					prev_t = t;
				}
				if (b != prev_b) {
					SetBColor(b);
					prev_b = b;
				}
				put_cell(screen_image[newl][j].ascii);
			}
			iflush(stdout);
		}
		// put blanks lines at top
		SetBColor(bg);
		blank_lines(top-1, -amount);
		iflush(stdout);
	}
	// restore the current position
	SetPosition(r1, c1);
	SetTColor(fg); // bg will be restored already
	current_fg_color = fg;
	current_bg_color = bg;
#endif

}

static object Scroll(object x)
{
	int amount, top, bottom;


	x = (object)SEQ_PTR_U(x);
	amount = get_int(*(((s1_ptr)x)->base+1));
	top =    get_int(*(((s1_ptr)x)->base+2));
	// top is higher on the screen, i.e. with a lower line number
	bottom = get_int(*(((s1_ptr)x)->base+3));
#ifdef __unix
	/* not outside screen_image */
	if (top < 1)
		top = 1;
	if (bottom > line_max)
		bottom = line_max;
	if (top > bottom)
		return ATOM_1;
#endif
	do_scroll(top, bottom, amount);
	return ATOM_1;
}

object SetTColor(object x)
/* SET TEXT COLOR */
{
	short c;
#if defined(__unix)
#define STC_buflen (20)
	char buff[STC_buflen];
	int bold;
#endif

#ifdef _WIN32
	WORD attribute;
	CONSOLE_SCREEN_BUFFER_INFO con_info;
#endif

	c = get_int(x);
#if defined(_WIN32)
	show_console();
	GetConsoleScreenBufferInfo(console_output, &con_info);
	attribute = (c & 0x0f) | (con_info.wAttributes & 0xf0);
	SetConsoleTextAttribute(console_output, attribute);
#endif

#ifdef __unix
	current_fg_color = c & 15;
	if (current_fg_color > 7) {
		bold = 1; // BOLD ON (BRIGHT)
		c = 30 + (current_fg_color & 7);
	}
	else {
		bold = 22; // BOLD OFF
		c = 30 + current_fg_color;
	}
	snprintf(buff, STC_buflen, "\E[%d;%dm", bold, c);
	iputs(buff, stdout);
	iflush(stdout);
#endif

	return ATOM_1;
}

object SetBColor(object x)
/* SET BACKGROUND COLOR */
{
	int c;
#if defined(__unix)
#define SBC_buflen (20)
	char buff[SBC_buflen];
#endif

#ifdef _WIN32
	WORD attribute;
	CONSOLE_SCREEN_BUFFER_INFO con_info;
#endif

	c = get_int(x);
#if defined(_WIN32)
	show_console();
	GetConsoleScreenBufferInfo(console_output, &con_info);
	attribute = ((c & 0x0f) << 4) | (con_info.wAttributes & 0x0f);
	SetConsoleTextAttribute(console_output, attribute);
#endif

#ifdef __unix
	current_bg_color = c & 15;
	if (current_bg_color > 7) {
		c = 100 + (current_bg_color & 7);
	}
	else {
		c = 40 + current_bg_color;
	}
	snprintf(buff, SBC_buflen, "\E[%dm", c);
	iputs(buff, stdout);
	iflush(stdout);
#endif

	return ATOM_1;
}


static object user_allocate(object x)
/* x is number of bytes to allocate */
{
	char *addr;

	/* not get_int(): more than 2 GB would become another, smaller number */
	addr = SysMalloc(get_pos_int("allocate", x));

	return make_pointer((uintptr_t)addr);
}

static object Where(object x)
/* x is the file number. return current byte position */
{
	int file_no;
	IOFF result;
	IFILE f;
	object pos;

	file_no = CheckFileNumber(x);
	if (user_file[file_no].mode == EF_CLOSED)
		RTFatal("file must be open for where()");
	f = user_file[file_no].fptr;
	result = (IOFF)itell(f);
	if (result == (IOFF)-1)
	{
		RTFatal("where() failed on this file");
	}
	result -= user_file[file_no].waiting;
	if (result > (IOFF)MAXINT || result < (IOFF)MININT)
		pos = NewDouble((eudouble)result);  // maximum 8 quintillion
	else
		pos = (object) result;
	
	return pos;
}

static object Seek(object x)
/* x is {file number, new position} */
{
	int file_no;
	IOFF pos;
	IOFF result;
	IFILE f;
	object x1;
	object x2;

	x = (object)SEQ_PTR_U(x);
	x1 = *(((s1_ptr)x)->base+1);
	x2 = *(((s1_ptr)x)->base+2);
	file_no = CheckFileNumber(x1);
	if (user_file[file_no].mode == EF_CLOSED) {
		return ATOM_1; // "file must be open for seek()"
	}
	
	f = user_file[file_no].fptr;
	if (user_file[file_no].mode & EF_WRITE)
		before_write(&user_file[file_no]);
	if (IS_ATOM_INT(x2)) {
		if ((long)x2 == -1)
		{
			result = iseek(f, 0, SEEK_END);
			if (user_file[file_no].mode & EF_WRITE)
				after_write(&user_file[file_no]);
			drop_waiting(&user_file[file_no], FALSE);
			return ((result == ((IOFF)-1)) ? ATOM_1 : ATOM_0);
		}
		
		if ( x2 < 0) {
			return ATOM_1; // -ve positions are not permitted.
		}
		
		pos = (IOFF)x2;
	}
	else if (IS_ATOM(x2)) {
		pos = (IOFF)(DBL_PTR(x2)->dbl);
		if ( pos < 0) {
			return ATOM_1; // -ve positions are not permitted.
		}
	}
	else
		return ATOM_1; // sequences are not permitted as position.
		
	result = iseek(f, pos, SEEK_SET);
	if (user_file[file_no].mode & EF_WRITE)
		after_write(&user_file[file_no]); /* what waited in memory is written now */
	drop_waiting(&user_file[file_no], pos == 0);
	return ((result == ((IOFF)-1)) ? ATOM_1 : ATOM_0);
}

// 2 implementations of dir()


#ifdef _WIN32
/* Dir() uses the wide functions. The others cannot give a name of more than 259
   bytes, which is only 86 Chinese characters in UTF-8. */
static object name_from_wide(const wchar_t *name)
{
	char bytes[4 * MAX_PATH]; /* 3 for each, 4 for two that are one character */

	if (WideCharToMultiByte(CP_ACP, 0, name, -1, bytes, sizeof(bytes), NULL, NULL) == 0)
		bytes[0] = '\0';
	return NewString(bytes);
}

static HANDLE find_first(const char *path, WIN32_FIND_DATAW *info)
{
	wchar_t wide[MAX_FILE_NAME + 1];

	if (MultiByteToWideChar(CP_ACP, 0, path, -1, wide, MAX_FILE_NAME + 1) == 0)
		return INVALID_HANDLE_VALUE;
	return FindFirstFileW(wide, info);
}

	// 1 of 2: Windows
static object Dir(object x)
/* x is the name of a directory or file */
{
	char path[MAX_FILE_NAME+1];
	s1_ptr result, row;
	object_ptr obj_ptr;
	char attrs[16];
	char *next_attr;
	char *fp_buf;
	WIN32_FIND_DATAW file_info;
	HANDLE next_file;
	SYSTEMTIME file_time;
	SYSTEMTIME local_time;
	int findres;
	int has_wildcards;
/*
typedef struct _WIN32_FIND_DATA {
  DWORD    dwFileAttributes;
  FILETIME ftCreationTime;
  FILETIME ftLastAccessTime;
  FILETIME ftLastWriteTime;
  DWORD    nFileSizeHigh;
  DWORD    nFileSizeLow;
  DWORD    dwReserved0;
  DWORD    dwReserved1;
  TCHAR    cFileName[MAX_PATH];
  TCHAR    cAlternateFileName[14];
} WIN32_FIND_DATA, *PWIN32_FIND_DATA, *LPWIN32_FIND_DATA;

typedef struct _BY_HANDLE_FILE_INFORMATION {
  DWORD    dwFileAttributes;
  FILETIME ftCreationTime;
  FILETIME ftLastAccessTime;
  FILETIME ftLastWriteTime;
  DWORD    dwVolumeSerialNumber;
  DWORD    nFileSizeHigh;
  DWORD    nFileSizeLow;
  DWORD    nNumberOfLinks;
  DWORD    nFileIndexHigh;
  DWORD    nFileIndexLow;
} BY_HANDLE_FILE_INFORMATION, *PBY_HANDLE_FILE_INFORMATION;

typedef struct _SYSTEMTIME {
  WORD wYear;
  WORD wMonth;
  WORD wDayOfWeek;
  WORD wDay;
  WORD wHour;
  WORD wMinute;
  WORD wSecond;
  WORD wMilliseconds;
} SYSTEMTIME, *PSYSTEMTIME;

*/
	/* x will be sequence if called via dir() */

	if (SEQ_PTR_U(x)->length > MAX_FILE_NAME)
		return ATOM_M1;  /* there is no such file */

	MakeCString(path, x, MAX_FILE_NAME + 8); // Add a little extra space too.

	// Convert any unix delims to Windows delim
	has_wildcards = 0;
	fp_buf = path;
	while (*fp_buf)
	{
		if (*fp_buf == '/')
		{
			*fp_buf = '\\';
		}
		else
		{
			if (*fp_buf == '*' || *fp_buf == '?')
			{
				has_wildcards = 1;
			}
		}
		fp_buf++;
	}

	// Trim off trailing whitespace
	if (fp_buf != path) 
	{
		// N.B. 'fp_buf' should now be pointing to the null terminator at this point.
		fp_buf--;
		while (fp_buf != path)
		{
			if (*fp_buf == ' ' || *fp_buf == '\t')
			{
				fp_buf--;
			}
			else
			{
				break;
			}
		}
		fp_buf++;
		*fp_buf = '\0'; // Mark end of C string
	}
	
	if (fp_buf == path)
	{
		// Empty path so assume current directory
		copy_string(path, ".\\*", MAX_FILE_NAME);
		has_wildcards = 1;
	}
	else
	{
		if (*(fp_buf-1) == '\\')
		{
			// Special case. If path has trailing slash, append an asterisk.
			*fp_buf = '*';
			has_wildcards = 1;
			fp_buf++;
			*fp_buf = '\0';
		}
	}

	fp_buf = NULL;
	next_file = find_first( path, &file_info);
	if ( (next_file == INVALID_HANDLE_VALUE) ||
		((file_info.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) &&
			(has_wildcards == 0)) )
	{
		// Inital path could be a 'share' folder or
		// a directory when no wildcards were used,
		// so assume the caller wants to see inside the directory.
		FindClose(next_file);
		append_string(path, "\\*", MAX_FILE_NAME);
		has_wildcards = 1;
		next_file = find_first( path, &file_info);
		if (next_file == INVALID_HANDLE_VALUE)
		{
			return ATOM_M1; /* couldn't open directory (or file) */
		}
	}


	/* start with empty sequence as result */
	result = (s1_ptr)NewString("");

	findres = ~0;
	while (findres != 0) {

		/* create a length-11 sequence */
		row = NewS1(11);
		obj_ptr = row->base;
		obj_ptr[1] = name_from_wide(file_info.cFileName);

		next_attr = &attrs[0];

		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_READONLY)
			*next_attr++ = 'r';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_HIDDEN)
			*next_attr++ = 'h';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_SYSTEM)
			*next_attr++ = 's';
// 		if (direntp->d_attr & _A_VOLID)
// 			*next_attr++ = 'v';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)
			*next_attr++ = 'd';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_ARCHIVE)
			*next_attr++ = 'a';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_COMPRESSED)
			*next_attr++ = 'c';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_ENCRYPTED)
			*next_attr++ = 'e';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_NOT_CONTENT_INDEXED)
			*next_attr++ = 'N';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_DEVICE)
			*next_attr++ = 'D';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_OFFLINE)
			*next_attr++ = 'O';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT)
			*next_attr++ = 'R';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_SPARSE_FILE)
			*next_attr++ = 'S';
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_TEMPORARY)
			*next_attr++ = 'T';
		#ifndef FILE_ATTRIBUTE_VIRTUAL
		    // This Windows constant is not defined in some older compilers.
            #define FILE_ATTRIBUTE_VIRTUAL  (0x00010000L)
		#endif
		if (file_info.dwFileAttributes & FILE_ATTRIBUTE_VIRTUAL)
				*next_attr++ = 'V';

		*next_attr = '\0';
		obj_ptr[2] = NewString(attrs);

		if (file_info.nFileSizeHigh == 0)
		{
			if (file_info.nFileSizeLow > MAXINT) {
				obj_ptr[3] = NewDouble((eudouble)file_info.nFileSizeLow);
			} else {
				obj_ptr[3] = MAKE_INT((object)file_info.nFileSizeLow);
			}
		}
		else
		{
			obj_ptr[3] = NewDouble((eudouble)file_info.nFileSizeHigh * ((eudouble)(MAXDWORD) + 1.0) +
			                       (eudouble)file_info.nFileSizeLow);
		}

		FileTimeToSystemTime( &file_info.ftLastWriteTime, &file_time);
		SystemTimeToTzSpecificLocalTime(NULL, &file_time, &local_time);

		obj_ptr[4] = local_time.wYear;
		obj_ptr[5] = local_time.wMonth;
		obj_ptr[6] = local_time.wDay;

		obj_ptr[7] = local_time.wHour;
		obj_ptr[8] = local_time.wMinute;
		obj_ptr[9] = local_time.wSecond;
		obj_ptr[10]= local_time.wMilliseconds;

 		if (file_info.cAlternateFileName[0] != 0)
 		{
			obj_ptr[11]= name_from_wide(file_info.cAlternateFileName);
 		}
 		else
 		{
			obj_ptr[11]= 0;
		}

		/* append row to overall result (ref count 1)*/
		Append((object_ptr)&result, (object)result, MAKE_SEQ(row));

		findres = FindNextFileW( next_file, &file_info);
	}
	FindClose(next_file);

	return (object)result;
}
#endif

#if defined(__unix)
	// 2 of 2: Unix style with stat()
static object Dir(object x)
/* x is the name of a directory or file */
{
	char path[MAX_FILE_NAME+1];
	s1_ptr result, row;
	struct dirent *direntp = 0;
	object_ptr obj_ptr, temp;

	DIR *dirp;
	int r = -1;
#ifdef __linux__
	struct stat64 stbuf;
#else
	struct stat stbuf;
#endif
	struct tm *date_time;
// TODO MinGW uses the Windows API version of Dir(), not the stat() version
// Two more for the slash character and null character.
#if defined(EMINGW)
#define full_name_size (MAX_FILE_NAME + 256 + 2)
#else
#define full_name_size (MAX_FILE_NAME + NAME_MAX + 2)
#endif

	char full_name[full_name_size+1];
	/* x will be sequence if called via dir() */

	if (SEQ_PTR_U(x)->length > MAX_FILE_NAME)
		return ATOM_M1;  /* there is no such file */

	MakeCString(path, x, MAX_FILE_NAME+1);

	dirp = opendir(path); // on Linux, path *must* be a directory

	if (dirp == NULL) {
#ifdef __linux__
		r = stat64(path, &stbuf);  // should be a file
#else
		r = stat(path, &stbuf);  // should be a file
#endif
		if (r == -1)
			return ATOM_M1;
	}

	/* start with empty sequence as result */
	result = (s1_ptr)NewString("");

	for (;;) {
		if (dirp != NULL) {
			direntp = readdir(dirp);
			if (direntp == NULL)
				break; /* end of list */
		}

		/* create a length-11 sequence */
		row = NewS1(11);
		obj_ptr = row->base;
		if (dirp == NULL)
			obj_ptr[1] = NewString(name_ext(path)); // just the name
		else
			obj_ptr[1] = NewString(direntp->d_name);
		obj_ptr[2] = NewString("");
		temp = &obj_ptr[2];

		// opendir/readdir with stat method
		if (dirp != NULL) {
			snprintf(full_name, full_name_size, "%s/%s", path, direntp->d_name);
			full_name[full_name_size] = 0; // ensure NULL
#ifdef __linux__
			r = stat64(full_name, &stbuf);
#else
			r = stat(full_name, &stbuf);
#endif
		}
		if (r == -1) {
			obj_ptr[3] = 0;
			obj_ptr[4] = 0;
			obj_ptr[5] = 0;
			obj_ptr[6] = 0;
			obj_ptr[7] = 0;
			obj_ptr[8] = 0;
			obj_ptr[9] = 0;
		}
		else {
			if ((stbuf.st_mode & S_IFMT) == S_IFDIR)
				Append(temp, *temp, MAKE_INT('d'));

			if( stbuf.st_size > MAXINT ){
				obj_ptr[3] = NewDouble( (eudouble) stbuf.st_size );
			}
			else{
				obj_ptr[3] = (object) stbuf.st_size;
			}

			date_time = localtime(&stbuf.st_mtime);
			obj_ptr[4] = date_time->tm_year+1900;
			obj_ptr[5] = date_time->tm_mon+1;
			obj_ptr[6] = date_time->tm_mday;
			obj_ptr[7] = date_time->tm_hour;
			obj_ptr[8] = date_time->tm_min;
			obj_ptr[9] = date_time->tm_sec;
			
		}
		obj_ptr[10]= 0; // Millisecs not implemented
		obj_ptr[11]= 0; // Alternate name not used.
		
		/* append row to overall result (ref count 1)*/
		Append((object_ptr)&result, (object)result, MAKE_SEQ(row));
		if (dirp == NULL)
			return (object)result;
	}
	closedir(dirp);

	return (object)result;
}
#endif

static object CurrentDir()
/* return name of current directory */
{
	char *cwd;
	object result;
	char *buff;

	buff = EMalloc(MAX_FILE_NAME+1);
	cwd = getcwd(buff, MAX_FILE_NAME+1);
	if (cwd == NULL)
		RTFatal("current directory not available");
	else {
		result = NewString(cwd);
		EFree(buff);
	}
	return result;
}

static object PutScreenChar(object x)
/* x is {line, col, {c1, a1, c2, a2, ...}} */
{
	unsigned attr, len;
	unsigned line, column;
	s1_ptr args;
	object_ptr p;
#ifdef __unix
	unsigned c;
	char s1[5];
	int save_line, save_col;
	unsigned int fg, bg;
#endif
#ifdef _WIN32
	COORD coords;
	DWORD temp;
	uint32_t c;
	int cells;
#endif

#if defined(_WIN32)
	show_console();
#endif

	args = SEQ_PTR_U(x);
	line =   get_int(*(args->base+1));
	column = get_int(*(args->base+2));
	x = *(args->base+3);
	args = SEQ_PTR_U(x);
	len = args->length;
	if (!IS_SEQUENCE(x) || (len & 1) != 0)
		RTFatal("third argument to put_screen_char() must be a sequence of even length");
	p = args->base+1;

#ifdef __unix
	save_line = screen_line;
	save_col = screen_col;
	fg = current_fg_color;
	bg = current_bg_color;
	SetPosition(line, column);
	while (len > 0) {
		c = get_pos_int("put_screen_char()", *p);
		attr = get_pos_int("put_screen_char()", *(p+1));
		SetTColor(attr & 15);
		SetBColor(attr >> 4);
		if (c > 0x10FFFF)
			c = 0xFFFD;
		s1[neu_write_utf8(c, (unsigned char *)s1)] = 0;
		iputs(s1, stdout);
		update_screen_string(s1);
		screen_col += neu_char_width(c);
		p += 2;
		len -= 2;
	}
	SetPosition(save_line, save_col); // restore cursor location
	
	// reset colors to what they were before this call:
	SetBColor( bg );
	current_bg_color = bg;
	
	SetTColor( fg );
	current_fg_color = fg;
	
	iflush(stdout);
#endif

#ifdef _WIN32
	while (len > 0) {
		c = get_pos_int("put_screen_char()", *p);
		attr  = get_pos_int("put_screen_char()", *(p+1));
		coords.X = column-1;
		coords.Y = line-1;
		cells = neu_char_width(c);
		if (cells > 0) {
			wchar_t wide[2];
			WORD colors[2];
			int n = 1;

			wide[0] = (wchar_t)c;
			if (c > 0xFFFF) {
				wide[0] = (wchar_t)(0xD800 + ((c - 0x10000) >> 10));
				wide[1] = (wchar_t)(0xDC00 + (c & 0x3FF));
				n = 2;
			}
			colors[0] = colors[1] = (WORD)attr;
			WriteConsoleOutputCharacterW(console_output, wide, n, coords, &temp);
			WriteConsoleOutputAttribute(console_output, colors, cells, coords, &temp);
			column += cells;
		}
		p += 2;
		len -= 2;
	}
#endif
	
	return ATOM_1;
}

static object GetScreenChar(object x)
/* return {character, attributes} at given (line, col) location */
{

	object_ptr obj_ptr;
	s1_ptr result, x1;
	unsigned line, column;

#ifdef _WIN32

	int temp, att;
	wchar_t ch[2] = {' ', 0};
	COORD coords;
#endif

	x1 = SEQ_PTR_U(x);
	line =   get_int(*(x1->base+1));
	column = get_int(*(x1->base+2));
	result = NewS1(2);
	obj_ptr = result->base;

#ifdef _WIN32
	show_console();

	coords.X = column-1;
	coords.Y = line-1;

	att = 0;
	ReadConsoleOutputCharacterW(console_output, ch, 1, coords, (LPDWORD)&temp);
	ReadConsoleOutputAttribute(console_output, (LPWORD)&att, 1, coords, (LPDWORD)&temp);

	obj_ptr[1] = ch[0];
	if ((unsigned)att <= (unsigned)MAXINT)
		obj_ptr[2] = att;
	else
		obj_ptr[2] = NewDouble((eudouble)(unsigned)att);

#endif

#ifdef __unix
	if (line >= 1 && line <= (unsigned)line_max &&
		column >= 1 && column <= (unsigned)col_max) {
		obj_ptr[1] = screen_image[line-1][column-1].ascii;
		if (obj_ptr[1] == (object)SECOND_CELL)
			obj_ptr[1] = ' ';
		obj_ptr[2] = (screen_image[line-1][column-1].fg_color & 15) |
					 (screen_image[line-1][column-1].bg_color << 4);
	}
	else {
		obj_ptr[1] = ' ';
		obj_ptr[2] = 0;
	}
#endif
	return MAKE_SEQ(result);
}


static object GetPosition()
/* return {line, column} for cursor */
{

	struct eu_rccoord pos;
	object_ptr obj_ptr;
	s1_ptr result;

	result = NewS1(2);
	obj_ptr = result->base;
#ifdef _WIN32
	show_console();
#endif

	GetTextPositionP(&pos);
	obj_ptr[1] = MAKE_INT(pos.row);
	obj_ptr[2] = MAKE_INT(pos.col);

	return MAKE_SEQ(result);
}

static object flush_file(object x)
/* flush an open user file */
{
	struct file_info *file = file_for(x, EF_WRITE);

	before_write(file);
	iflush(file->fptr);
	after_write(file);
	return ATOM_1;
}

static object written(object x)
/* see std/written.e */
{
	struct file_info *file = file_for(x, EF_WRITE);
	int reported = file->failed && !file->quiet;

	file->quiet = TRUE;
	before_write(file);
	iflush(file->fptr);
	after_write(file);
	return reported ? ATOM_M1 : file->failed ? ATOM_0 : ATOM_1;
}

static object lock_file(object x)
/* lock a file. x is {fn, t, {first-byte, last-byte}} */
{
	IFILE f;
	intptr_t fd;
	int r;
	int t;
#ifndef __unix
	uint64_t first, last, bytes;
	object s;
	OVERLAPPED overlapped;
#endif
	
	object fn;

	// get 1st element of x - file number - assume x is a sequence of length 3
	x = (object)SEQ_PTR_U(x);
	fn = *(((s1_ptr)x)->base+1);
	f = which_file(fn, EF_READ | EF_WRITE);
	fd = ifileno(f);

#ifndef __unix
	fd = _get_osfhandle( fd ); // need a HANDLE on Windows
#endif
	// get 2nd element of x - lock type
	t = get_int(*(((s1_ptr)x)->base+2));
#ifdef __unix
	if (t == 1)
		r = flock(fd, LOCK_SH | LOCK_NB);
	else
		r = flock(fd, LOCK_EX | LOCK_NB);
#else
	// get 3rd element of x - range - assume it's a sequence
	s = *(((s1_ptr)x)->base+3);
	s = (object)SEQ_PTR_U(s);
	if (((s1_ptr)s)->length == 0) {
		first = 0;
		last = 0xFFFFFFFFFFFFFFFE;
	}
	else if (((s1_ptr)s)->length == 2) {
		first = get_uint64(*(((s1_ptr)s)->base+1));
		last =  get_uint64(*(((s1_ptr)s)->base+2));
	}
	else {
		RTFatal("3rd argument to lock_file must be a sequence of length 0 or 2");
	}
	if (last < first)
		return ATOM_0;

	bytes = last - first + 1;
	overlapped.hEvent = 0;
	overlapped.Offset = (DWORD)(first & 0xffffffff);
	overlapped.OffsetHigh = (DWORD)( (first & 0xffffffff00000000) << 32 );
	r = LockFileEx(
						(HANDLE)fd,
						((t == 2) ? LOCKFILE_EXCLUSIVE_LOCK : 0) | LOCKFILE_FAIL_IMMEDIATELY,
						0,
						(DWORD)bytes & 0xffffffff,
						(DWORD) ((bytes & 0xffffffff00000000) << 32),
						&overlapped );

#endif
	
#ifdef __unix
	if (r == 0){
#else
	if (r != 0){
#endif
		return ATOM_1; // success
	}
	else{
		return ATOM_0; // fail
	}
}

static object unlock_file(object x)
/* unlock a file */
{
	IFILE f;
	intptr_t fd;
#ifdef _WIN32
	uint64_t first, last, bytes;
	object s;
#endif
	object fn;

	// get 1st element of x - can assume x is a sequence of length 2
	x = (object)SEQ_PTR_U(x);
	fn = *(((s1_ptr)x)->base+1);
	f = which_file(fn, EF_READ | EF_WRITE);
	fd = ifileno(f);
#ifdef __unix
	flock(fd, LOCK_UN);
#else // __unix
	fd = _get_osfhandle( fd );
	// get 2nd element of x - range - assume it's a sequence
	s = *(((s1_ptr)x)->base+2);
	s = (object)SEQ_PTR_U(s);
	if (((s1_ptr)s)->length == 0) {
		first = 0;
		last = 0xFFFFFFFFFFFFFFFE;
	}
	else if (((s1_ptr)s)->length == 2) {
		first = get_uint64(*(((s1_ptr)s)->base+1));
		last =  get_uint64(*(((s1_ptr)s)->base+2));
	}
	else {
		RTFatal("2nd argument to unlock_file must be a sequence of length 0 or 2");
	}

	bytes = last - first + 1;
	UnlockFile(
				(HANDLE)fd,
				(DWORD)(first & 0xffffffff),
				(DWORD)( (first & 0xffffffff00000000) << 32 ),
				(DWORD)bytes & 0xffffffff,
				(DWORD) ((bytes & 0xffffffff00000000) << 32));
#endif // __unix
	return ATOM_1; // ignored
}

static object get_rand()
/* Return the random generator's current seed values */
{
	s1_ptr result;

	result = NewS1(2);
	result->base[1] = seed1;
	result->base[2] = seed2;

	return MAKE_SEQ(result);
}

static object set_rand(object x)
/* set random number generator */
{
	intptr_t r;
	s1_ptr x_ptr;
	int slen;
	object_ptr obp;

	if (!ASEQ(x)) {
		// Simple case - just a single value supplied.
		r = get_int(x);

		seed1 = r+1;
		seed2 = ~(r) + 999;
	} else {
		// We got a sequence given to us.
		x_ptr = SEQ_PTR_U(x);
		slen = x_ptr->length;
		if (slen == 0) {
			// Empty sequence means randomize the generator.
			setran();
		} else {
			obp = x_ptr->base;
			// A sequence of two atoms explictly supplies seed1 and seed2 values.
			if ((slen == 2) && !ASEQ(obp[1]) && !ASEQ(obp[2])) {
				seed1 = get_int(obp[1]);
				seed2 = get_int(obp[2]);
			}
			else {
				// Complex case - an arbitary sequence supplied.
				seed1 = get_int(calc_hash(x, slen));
				seed2 = get_int(calc_hash(slen, make_atom32( seed1 ) ));
			}
		}
	}

	rand_was_set = TRUE;

	return ATOM_1;
}

static object crash_message(object x)
/* record user's message in case of a crash */
{
	if (crash_msg != NULL) {
		EFree(crash_msg);
	}

	if (!IS_SEQUENCE(x) || SEQ_PTR_U(x)->length == 0) {
		crash_msg = NULL;
	}
	else {
		crash_msg = NewCString(x);
	}
	return ATOM_1;
}

static object crash_file(object x)
/* record user's alternate path for ex.err */
/* assume x is a sequence */
{
	if (TempErrName) {
		EFree(TempErrName);
	}
	TempErrName = NewCString(x);
	return ATOM_1;
}

static object warning_file(object x)
/* record user's alternate path for a warning file log */
{
	if (TempWarningName != NULL) {
		EFree(TempWarningName);
	}
	if IS_ATOM(x) {
		TempWarningName = NULL;
		if (!IS_ATOM_INT(x)) x = (long)(DBL_PTR(x)->dbl);
		display_warnings = (INT_VAL(x) >= 0)?1:0;
	}
	else {
		TempWarningName = NewCString(x);
	}
	return ATOM_1;
}

int in_crash = FALSE; /* the error is where crash() was called, not in crash() itself */

static void do_crash(object x)
{
	char *message;

	if (can_catch()) {
		Ref(x);
		Ref(x);
		raise_error(x, x, 1); // the error is where crash() was called
	}
	message = NewCString(x);
	in_crash = TRUE;
	RTFatal("%s", message);
}

static object change_dir(object x)
/* change to a new current directory */
/* assume x is a sequence */
{
	char *new_dir;
	int r;

	new_dir = NewCString(x);
	r = chdir(new_dir);
	EFree(new_dir);
	if (r == 0)
		return ATOM_1;
	else
		return ATOM_0;
}

static object e_sleep(object x)
/* sleep for x seconds */
{
	eudouble t;

	if IS_ATOM(x) {
		if (IS_ATOM_INT(x)) {
			t = (eudouble)INT_VAL(x);
		} else {
			t = DBL_PTR(x)->dbl;
		}
	}
	else{
		t = (eudouble)0;
	}
	Wait((double)t);
	return ATOM_1;
}

double current_time()
/* return value for time() function: seconds since some moment. Setting the
   system's clock does not change it. */
{
#if defined(__EMSCRIPTEN__)
	return emscripten_get_now() / 1000; /* times() is always 0 there */
#elif defined(__unix)
	/* not times(), which counts in steps of 0.01: the scheduler would wait
	   for the next step before it sees that a task is due */
	struct timespec now;
	clock_gettime(CLOCK_MONOTONIC, &now);
	return now.tv_sec + now.tv_nsec / 1000000000.0;
#else
	return clock() / (double)clocks_per_sec;
#endif
}

#ifndef ERUNTIME
#ifdef _WIN32
DWORD WINAPI WinTimer(LPVOID lpParameter)
{
	LARGE_INTEGER freq,lcount,ncount;
	QueryPerformanceFrequency(&freq);
	QueryPerformanceCounter(&lcount);
	while(sample_next < sample_size){
		lcount.QuadPart=((double)lcount.QuadPart)+((double)freq.QuadPart)*0.001;
		QueryPerformanceCounter(&ncount);
		if(ncount.QuadPart<lcount.QuadPart){
			Sleep((((double)(lcount.QuadPart-ncount.QuadPart))/((double)freq.QuadPart))*1000.0);
		}
		if (Executing && ProfileOn) {
			profile_sample[sample_next++] = (intptr_t) tpc;
		}
	}
	return 0;
}
#endif
#endif


//void ESetTimer(void (__interrupt __far *handler)())
///* Do some initialization */
//{
//}

object tick_rate(object x)
/* Set new system clock tick (interrupt) rate.
   x may be int or double, >= 0. 0 means restore 18.2 rate. */
{
	UNUSED(x);
	return ATOM_1;
}


#if LDBL_MANT_DIG != 64
/* long double is not the x87 80-bit format here (ARM, ARM64, ...), so the
   10-byte little-endian extended format is converted by hand:
   bytes 0-7 the 64-bit significand with an explicit integer bit,
   bytes 8-9 the sign and a 15-bit exponent biased by 16383. */
static double float80_to_double(const unsigned char *a)
{
	uint64_t mant = 0;
	int i, exp, sign;
	double d;

	for (i = 7; i >= 0; i--)
		mant = (mant << 8) | a[i];
	exp  = a[8] | ((a[9] & 0x7f) << 8);
	sign = a[9] & 0x80;
	if (exp == 0x7fff)
		d = (mant << 1) == 0 ? INFINITY : NAN;
	else if (mant == 0)
		d = 0.0;
	else
		/* the int-to-double conversion rounds to nearest */
		d = ldexp((double)mant, exp - 16383 - 63);
	return sign ? -d : d;
}

static void double_to_float80(double d, unsigned char *a)
{
	uint64_t mant;
	int i, exp, e;
	int sign = signbit(d) != 0;

	if (isnan(d)) {
		exp = 0x7fff;
		mant = 0xC000000000000000ULL;
	}
	else if (isinf(d)) {
		exp = 0x7fff;
		mant = 0x8000000000000000ULL;
	}
	else if (d == 0.0) {
		exp = 0;
		mant = 0;
	}
	else {
		/* |d| = m * 2^e with 0.5 <= m < 1; every double, subnormals
		   included, is a normal number in the extended format */
		double m = frexp(fabs(d), &e);
		mant = (uint64_t)ldexp(m, 64);
		exp = e - 1 + 16383;
	}
	for (i = 0; i < 8; i++)
		a[i] = (unsigned char)(mant >> (8 * i));
	a[8] = (unsigned char)exp;
	a[9] = (unsigned char)((exp >> 8) | (sign ? 0x80 : 0));
}
#endif

static object float_to_atom(object x, int flen)
/* convert a sequence of 4, 8 or 10 bytes in IEEE format to an atom */
/* must avoid type casts from floating point values that may not be 8-byte aligned. */
{
	int len, i;
	object_ptr obj_ptr;
	union{
		char   fbuff[10];
		long double ldouble;
		double fdouble;
		float  ffloat;
	} convert;
	eudouble d;
	s1_ptr s;

	s = SEQ_PTR_U(x);
	len = s->length;
	if (len != flen)
		RTFatal("sequence has wrong length");
	obj_ptr = s->base+1;
	for (i = 0; i < len; i++) {
		convert.fbuff[i] = (char)obj_ptr[i];
	}
	if (flen == 4)
		d = (eudouble)convert.ffloat;
	else if (flen == 8 ){
		d = (eudouble)convert.fdouble;
	}
	else{
		#if LDBL_MANT_DIG != 64
			d = float80_to_double( (unsigned char*) convert.fbuff );
		#else
			d = (eudouble)convert.ldouble;
		#endif
	}
	return NewDouble(d);
}

static object fpsequence(unsigned char *fp, int len)
/* return a sequence of bytes for a floating-point number */
{
	s1_ptr result;
	object_ptr obj_ptr;
	int i;

	if (len == 0)
		RTFatal("in machine_func an atom was expected, not a sequence");
	result = NewS1(len);
	obj_ptr = result->base+1;

	for (i = 0; i < len; i++) {
		obj_ptr[i] = fp[i];
	}
	return MAKE_SEQ(result);
}

static object atom_to_float80(object x)
/* convert an atom to a sequence of 10 bytes IEEE format */
{
#if LDBL_MANT_DIG != 64
	unsigned char f80[10];
	if (IS_ATOM_INT(x))
		double_to_float80((double)INT_VAL(x), f80);
	else if (IS_ATOM(x))
		double_to_float80((double)DBL_PTR(x)->dbl, f80);
	else
		return fpsequence(f80, 0);
	return fpsequence(f80, 10);
#else
	long double d;
	int len;
	len = 10;

	if (IS_ATOM_INT(x)) {
		d = (long double)INT_VAL(x);
	}
	else if (IS_ATOM(x)) {
		d = (long double) DBL_PTR(x)->dbl;
	}
	else
		len = 0;
	return fpsequence((uchar *)&d, len);
#endif
}


static object atom_to_float64(object x)
/* convert an atom to a sequence of 8 bytes IEEE format */
{
	double d;
	int len;

	len = 8;
	if (IS_ATOM_INT(x)) {
		d = (double)INT_VAL(x);
	}
	else if (IS_ATOM(x)) {
		d = DBL_PTR(x)->dbl;
	}
	else
		len = 0;
	return fpsequence((uchar *)&d, len);
}

static object atom_to_float32(object x)
/* convert an atom to a sequence of 4 bytes in IEEE format */
{
	float f;
	int len;

	len = 4;
	if (IS_ATOM_INT(x)) {
		f = (float)INT_VAL(x);
	}
	else if (IS_ATOM(x)) {
		f = (float)(DBL_PTR(x)->dbl);
	}
	else
		len = 0;
	return fpsequence((uchar *)&f, len);
}

static uintptr_t byte_count(char *where, object n)
/* how many bytes a routine is to work on */
{
	uintptr_t nbytes = get_pos_int(where, n);
	if ((intptr_t)nbytes < 0)
		RTFatal("%s: the number of bytes cannot be negative", where);
	return nbytes;
}

object memory_copy(object d, object s, object n)
/* Fast memory to memory copy - called from x.c or machine.c */
{
	char *dest;
	char *src;
	uintptr_t nbytes;

	dest   = (char *)pointer_value("mem_copy", d);
	src    = (char *)pointer_value("mem_copy", s);
	nbytes = byte_count("mem_copy", n);

	memmove(dest, src, nbytes); /* overlapping regions handled correctly */
	return ATOM_1;
}

object memory_set(object d, object v, object n)
/* Fast memory set - called from x.c or machine.c */
{
	char *dest;
	int value;
	uintptr_t nbytes;

	dest   = (char *)pointer_value("mem_set", d);
	value  = (int)get_pos_int("mem_set", v);
	nbytes = byte_count("mem_set", n);
	memset(dest, value, nbytes);
	return ATOM_1;
}

DLL_PTR_TYPE *open_dll_list = NULL;
int open_dll_size = 0;
int open_dll_count = 0;

/* Where open_dll() looks before the system does: the libraries of the packages
   of the project that neu runs a program of (see pathopen.e), or NULL */
static char *library_folder = NULL;

/* machine_proc(M_LIBRARY_FOLDER, folder): the folder ends with a slash */
static void set_library_folder(object x)
{
	size_t size = (size_t)SEQ_LEN(x) * 4 + 1;
	if (library_folder != NULL)
		EFree(library_folder);
	library_folder = EMalloc(size);
	MakeCString(library_folder, x, size);
}

/* The program file's full path, whatever it was started as (a name that is found
   through PATH, a symbolic link), or NULL if the system does not say */
char *program_file(void)
{
	static char file[4096];
	static int asked = 0;
	if (!asked) {
		asked = 1;
#if defined(_WIN32)
		DWORD n = GetModuleFileNameA(NULL, file, sizeof(file));
		if (n == 0 || n >= sizeof(file))
			file[0] = 0;
#elif defined(__APPLE__)
		char given[4096];
		uint32_t n = sizeof(given);
		if (_NSGetExecutablePath(given, &n) != 0 || realpath(given, file) == NULL)
			file[0] = 0;
#else
		ssize_t n = readlink("/proc/self/exe", file, sizeof(file) - 1);
		file[n > 0 ? n : 0] = 0;
#endif
	}
	return file[0] ? file : NULL;
}

/* The folder of the program file, with a slash at its end, or NULL */
static char *program_folder(void)
{
	static char folder[4096];
	static int asked = 0;
	if (!asked) {
		char *end, *file = program_file();
		asked = 1;
		if (file != NULL)
			strcpy(folder, file);
		for (end = folder + strlen(folder); end > folder && end[-1] != '/' && end[-1] != '\\'; end--)
			;
		*end = 0;
	}
	return folder[0] ? folder : NULL;
}

/* Opens name in folder. On Windows, that is also where the library's own
   libraries are looked for. */
static DLL_PTR_TYPE open_in_folder(const char *folder, const char *name)
{
	DLL_PTR_TYPE lib;
	size_t size = strlen(folder) + strlen(name) + 1;
	char *path = EMalloc(size);
	snprintf(path, size, "%s%s", folder, name);
#ifdef _WIN32
	lib = LoadLibraryExA(path, NULL, LOAD_WITH_ALTERED_SEARCH_PATH);
#else
	lib = dlopen(path, RTLD_LAZY | RTLD_GLOBAL);
#endif
	EFree(path);
	return lib;
}

/* A name without a folder is looked for in the project's packages, next to the
   program, and then where the system has its libraries. */
static DLL_PTR_TYPE open_library(const char *name)
{
	DLL_PTR_TYPE lib = NULL;
	if (name[0] != 0 && strpbrk(name, "/\\:") == NULL) {
		char *folder = program_folder();
		if (library_folder != NULL)
			lib = open_in_folder(library_folder, name);
		if (lib == NULL && folder != NULL)
			lib = open_in_folder(folder, name);
	}
	if (lib != NULL)
		return lib;
#ifdef _WIN32
	return LoadLibraryA(name);
#else
	return dlopen(name, RTLD_LAZY | RTLD_GLOBAL);
#endif
}

object OpenDll(object x)
{

	s1_ptr dll_ptr;
	static char message[81];
	char *dll_string;
	int message_len;
	DLL_PTR_TYPE lib;

	/* x will be a sequence if called via open_dll() */

	dll_ptr = SEQ_PTR_U(x);
	dll_string = TempBuff;
	message_len = strlen("name for open_dll() is too long."
			"  The name started with \"\".")+1;
	MakeCString(dll_string, (object)x, TEMP_SIZE);
	if (dll_ptr->length >= TEMP_SIZE) {
		dll_string[80 - message_len]='\0';
		snprintf(message,80,"name for open_dll() is too long."
			"  The name started with \"%s\".", dll_string);
		RTFatal(message);
	}
	share_pool();
	lib = open_library(dll_string);
	// add to dll list so we can close it at end of execution
	if (lib != NULL) {
		if (open_dll_count >= open_dll_size) {
			size_t newsize;

			open_dll_size += 100;
			newsize = open_dll_size * sizeof(DLL_PTR_TYPE);
			if (open_dll_list == NULL) {
				open_dll_list = (DLL_PTR_TYPE *)EMalloc(newsize);
			}
			else {
				open_dll_list = (DLL_PTR_TYPE *)ERealloc((char *)open_dll_list, newsize);
			}
			if (open_dll_list == NULL) {
				RTFatal("Cannot allocate RAM (%d bytes) for dll list to add %s", newsize, dll_string);
			}
		}
		open_dll_list[open_dll_count++] = lib;
	}
	return make_pointer((uintptr_t)lib);
}

object DefineCVar(object x)
/* Get the address of a C variable, or return -1 */
{

	HINSTANCE lib;

	object variable_name;
	s1_ptr variable_ptr;
	char *variable_string;
	char *variable_address;

	uintptr_t addr;

	// x will be a sequence if called from define_c_func/define_c_proc
	x = (object)SEQ_PTR_U(x);

	lib = (HINSTANCE)*(((s1_ptr)x)->base+1);
	lib = (HINSTANCE)pointer_value("define_c_proc/func", (object)lib);

	variable_name =  *(((s1_ptr)x)->base+2);
	if (IS_ATOM(variable_name))
		RTFatal("variable name must be a sequence");

	variable_ptr = SEQ_PTR_U(variable_name);
	if (variable_ptr->length >= TEMP_SIZE)
		RTFatal("variable name is too long");
	variable_string = TempBuff;
	MakeCString(variable_string, variable_name, TEMP_SIZE);
#ifdef _WIN32
	//Ray Smith says this works.
	variable_address = (char *)(intptr_t (*)())GetProcAddress((void *)lib, variable_string);
	if (variable_address == NULL)
		return ATOM_M1;
#else
	// Linux
	variable_address = (char *)dlsym( lib, variable_string);
	if (dlerror() != NULL)
		return ATOM_M1;
#endif
	addr = (uintptr_t)variable_address;
	return make_pointer((uintptr_t)addr);
}


object DefineC(object x)
/* define a C routine: x is {lib, name, arg_sizes, return_type or 0}
   alternatively, x is {"", address or {'+', address}, arg_sizes, return_type or 0}
   Return -1 on failure. */
{
	HINSTANCE lib;
	object routine_name;
	s1_ptr routine_ptr;
	char *routine_string;
	intptr_t (*proc_address)();
	object arg_size, return_size;
	object_ptr arg;
	int convention, t, raw_addr;
	intptr_t fixed_args;

	// x will be a sequence if called from define_c_func/define_c_proc
	x = (object)SEQ_PTR_U(x);

	lib = (HINSTANCE)*(((s1_ptr)x)->base+1);
	raw_addr = FALSE;

	if (IS_SEQUENCE(lib)) {
		/* machine code: must be length-0, implies 2nd arg is
		   address or {'+', address} */
		if (SEQ_PTR_U(lib)->length != 0)
			RTFatal("first argument of define_c_proc/func must be an atom or an empty sequence");
		raw_addr = TRUE;
	}
	else {
		/* 32-bit address of lib was supplied */
		lib = (HINSTANCE)pointer_value("define_c_proc/func", (object)lib);
	}

	routine_name = *(((s1_ptr)x)->base+2);
#ifdef _WIN32
	/* On Windows we normally expect routines to restore the stack when they return. */
	convention = C_STDCALL;
#else
	/* On Unix like Operating Systems the caller must always restore the stack */
	convention = C_CDECL;
#endif

	if (raw_addr) {
		/* machine code routine */
		if (IS_ATOM(routine_name)) {
			/* addr */
			proc_address = (intptr_t (*)())pointer_value("define_c_proc/func",
										(object)routine_name);
		}
		else {
			/* {'+', addr} */
			if (SEQ_PTR_U(routine_name)->length != 2)
				RTFatal("expected {'+', address} as second argument of define_c_proc/func");

			proc_address = (intptr_t (*)())*(SEQ_PTR_U(routine_name)->base+2);
			if (!IS_ATOM((object)proc_address))
				RTFatal("expected {'+', address} as second argument of define_c_proc/func");
			proc_address = (intptr_t (*)())pointer_value("define_c_proc/func", (object)proc_address);

			t = (intptr_t)*(SEQ_PTR_U(routine_name)->base+1);
			t = ATOM_TO_ATOM_INT((object)t);
			if (t == '+')
				convention = C_CDECL; /* caller must restore stack */
			else
				RTFatal("unsupported calling convention - use '+' for CDECL");
		}
		/* assign a sequence value to routine_ptr */
		snprintf(TempBuff, TEMP_SIZE, "machine code routine at %p", proc_address);
		TempBuff[TEMP_SIZE-1] = 0; // ensure NULL
		routine_name = NewString(TempBuff);
		routine_ptr = SEQ_PTR_U(routine_name);
	}

	else {
		/* C .dll routine */
		if (IS_ATOM(routine_name))
			RTFatal("routine name must be a sequence");
		routine_ptr = SEQ_PTR_U(routine_name);
		Ref(routine_name);
		if (routine_ptr->length >= TEMP_SIZE)
			RTFatal("routine name is too long");
		routine_string = TempBuff;
		MakeCString(routine_string, routine_name, TEMP_SIZE);
		if (routine_string[0] == '+') {
			routine_string++;
			convention = C_CDECL;
		}
#ifdef _WIN32
		proc_address = (intptr_t (*)())GetProcAddress((void *)lib, routine_string);
		if (proc_address == NULL)
			return ATOM_M1;

#else
		proc_address = (intptr_t (*)())dlsym((void *)lib, routine_string);
		if (dlerror() != NULL)
			return ATOM_M1;
#endif
	}

	if (c_routine_next >= c_routine_size) {
		if (c_routine == NULL) {
			c_routine_size = 20;
			c_routine = (struct arg_info *)EMalloc(c_routine_size * sizeof(struct arg_info));
		}
		else {
			c_routine_size *= 2;
			c_routine = (struct arg_info *)ERealloc((char *)c_routine,
								 c_routine_size * sizeof(struct arg_info));
		}
	}

	arg_size = *(((s1_ptr)x)->base+3);
	if (IS_ATOM(arg_size))
		RTFatal("argument size list must be a sequence");

	RefDS(arg_size);

	/* A variadic routine: dll.e takes C_VARARGS out of the type list and
	   passes the number of fixed arguments before it as a fifth element. */
	fixed_args = -1;
	if (((s1_ptr)x)->length >= 5) {
		object fixed = *(((s1_ptr)x)->base+5);
		if (!IS_ATOM_INT(fixed) || fixed < 0 || fixed > SEQ_PTR_U(arg_size)->length)
			RTFatal("define_c_proc/func: bad count of fixed arguments");
		fixed_args = fixed;
	}

#ifndef EUFFI
	/* (with EUFFI, neu_ffi_define() checks every type below) */
	arg = SEQ_PTR_U(arg_size)->base+1;
	while (*arg != NOVALUE) {
		if (IS_ATOM_INT(*arg)) {
			t = *arg;
		}
		else if (IS_ATOM(*arg)) {
			t = (uintptr_t)DBL_PTR(*arg)->dbl;
		}
		else
			RTFatal("argument type may not be a sequence");

		if (t < C_CHAR || t > C_ULONGLONG)
			RTFatal("Invalid argument type");

		arg++;
	}
#endif

	return_size = *(((s1_ptr)x)->base+4);

	if (IS_ATOM_INT(return_size)) {
		t = return_size;
	}
	else if (IS_ATOM(return_size)) {
		t = (uintptr_t)DBL_PTR(return_size)->dbl;
	}
	else
		RTFatal("return type must be an atom");

#ifdef EUFFI
	c_routine[c_routine_next].ffi_sig = neu_ffi_define(arg_size, t, fixed_args);
#else
	if (t != 0 && (t < C_CHAR || t > C_ULONGLONG))
		RTFatal("Invalid return type");
	c_routine[c_routine_next].ffi_sig = NULL;
#endif

	c_routine[c_routine_next].address = proc_address;
	c_routine[c_routine_next].name = routine_ptr;
	c_routine[c_routine_next].arg_size = SEQ_PTR_U(arg_size);
	c_routine[c_routine_next].return_size = t;
	c_routine[c_routine_next].convention = convention;
	c_routine[c_routine_next].fixed_args = fixed_args;
	return c_routine_next++;
}

#ifdef EARM
        #define CALLBACK_SIZE (129)
#else

#if defined(__APPLE__) && defined(__MACH__)
	#define CALLBACK_SIZE (300)
#else
	#if __GNUC__ == 4
		#if INTPTR_MAX == INT32_MAX

		#define CALLBACK_SIZE (96)

		#elif INTPTR_MAX == INT64_MAX

		#define CALLBACK_SIZE (143)

		#endif
	#else
		#define CALLBACK_SIZE (100)
	#endif
#endif
#endif

#define EXECUTABLE_ALIGNMENT (4)

#ifdef _WIN32
typedef void * (__stdcall *VirtualAlloc_t)(void *, unsigned int size, unsigned int flags, unsigned int protection);
#endif

/* Return the smallest multiple of p_radix that is at least as big as p_v.

	Assumptions: p_radix must be a power of two.
				p_v and p_radix must be < power(2,31)
*/

#ifdef roundup  /* __OpenBSD__ defines it at least, others might */
#undef roundup
#endif /* roundup */

static signed int roundup(unsigned int p_v, unsigned int p_radix) {
	signed int radix = (signed int)p_radix;
	signed int v = (signed int)p_v;

	return - (-radix & -v);
}

typedef unsigned char * page_ptr;

/* return read, write, exeutable memory */
unsigned char * new_page() {
#ifdef _WIN32
	return VirtualAlloc( NULL, CALLBACK_SIZE, MEM_RESERVE | MEM_COMMIT, PAGE_EXECUTE_READWRITE );
#elif __unix
	return mmap(NULL, pagesize, PROT_EXEC|PROT_WRITE|PROT_READ, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0);
#endif
}

void set_page_to_read_execute_only(page_ptr page_addr) {
#ifdef _WIN32
	static unsigned long oldprot;
	static unsigned long * oldprotptr = &oldprot;
	VirtualProtect(page_addr, pagesize, PAGE_EXECUTE_READ, oldprotptr);
#elif __unix
	mprotect(page_addr, pagesize, PROT_EXEC|PROT_READ);
#endif
}

void set_page_to_read_write_execute(page_ptr page_addr) {
#ifdef _WIN32
	static unsigned long oldprot;
	static unsigned long * oldprotptr = &oldprot;
	VirtualProtect(page_addr, pagesize, PAGE_EXECUTE_READWRITE, oldprotptr);
#elif __unix
	mprotect(page_addr, pagesize, PROT_EXEC | PROT_READ | PROT_WRITE );
#endif
}
/* addressable version of CALLBACK_POINTER constant for use with memcmp */
const uintptr_t callback_pointer_magic = (uintptr_t) CALLBACK_POINTER;

#if defined(__aarch64__)
/* On ARM64 a call-back cannot be a patched copy of a compiled template: the
   code loads 64-bit constants piece by piece and calls PC-relative, and
   macOS refuses memory that is writable and executable at once. Instead
   each call-back gets one of a fixed set of compiled stubs, which passes
   its slot's routine on to general_call_back(). */
#define CALLBACK_STUBS 1000
#ifdef ERUNTIME
#define CB_ROUTINE(r) ((intptr_t)(r))
#else
#define CB_ROUTINE(r) ((symtab_ptr)(r))
#endif
static uintptr_t callback_stub_routine[CALLBACK_STUBS];
static int callback_stubs_used = 0;

/* Stub names run from 1000 to 1999 so that the digits are never read as
   octal; the slot is the name less 1000. */
#define CB_STUB(n) \
	static uintptr_t cb_stub_##n(uintptr_t a1, uintptr_t a2, uintptr_t a3, \
		uintptr_t a4, uintptr_t a5, uintptr_t a6, uintptr_t a7, uintptr_t a8, \
		uintptr_t a9) { \
		return general_call_back(CB_ROUTINE(callback_stub_routine[n - 1000]), \
			a1, a2, a3, a4, a5, a6, a7, a8, a9); \
	}
#define CB_ADDR(n) (void *)&cb_stub_##n,
#define CB_10(f, p) f(p##0) f(p##1) f(p##2) f(p##3) f(p##4) \
	f(p##5) f(p##6) f(p##7) f(p##8) f(p##9)
#define CB_100(f, p) CB_10(f, p##0) CB_10(f, p##1) CB_10(f, p##2) \
	CB_10(f, p##3) CB_10(f, p##4) CB_10(f, p##5) CB_10(f, p##6) \
	CB_10(f, p##7) CB_10(f, p##8) CB_10(f, p##9)
#define CB_1000(f) CB_100(f, 10) CB_100(f, 11) CB_100(f, 12) CB_100(f, 13) \
	CB_100(f, 14) CB_100(f, 15) CB_100(f, 16) CB_100(f, 17) CB_100(f, 18) \
	CB_100(f, 19)

CB_1000(CB_STUB)
static void *callback_stub[CALLBACK_STUBS] = { CB_1000(CB_ADDR) };

static object stub_call_back(uintptr_t routine)
/* the address of a stub that calls back the given routine (a symtab_ptr,
   or a routine id in translated code); one stub per routine */
{
	int i;
	uintptr_t addr;
	for (i = 0; i < callback_stubs_used; i++)
		if (callback_stub_routine[i] == routine)
			break;
	if (i == callback_stubs_used) {
		if (callback_stubs_used == CALLBACK_STUBS)
			RTFatal("too many call-backs (the limit is %d)", CALLBACK_STUBS);
		callback_stub_routine[callback_stubs_used++] = routine;
	}
	addr = (uintptr_t)callback_stub[i];
	return make_pointer(addr);
}
#endif
object CallBack(object x)
/* return either a call-back address for routine id x
   x can be the routine id for stdcall, or {'+', routine_id} for cdecl

   or return a three element sequence containing a Read-Only machine address, the replace value
   needed (sym tab pointer), and the call_back size respectively so the caller can make its *own*
   call-back address.  In this case x must be a sequence containing only a routine_id:
   {routine_id} or a sequence containing a two element sequence {{'+',routine_id}} for cdecl.   And
   the caller must search for the bytes {#78,#56,#34,#12}, allocate enough memory (call_back size)
   and to copy what is pointed to by the said address and then replace the searched for bytes with
   the replace value in the allocated memory.
   
   Assumption: pagesize is much bigger than CALLBACK_SIZE.
   
   */
{
	static unsigned char *page_addr = NULL;
	static long page_offset = 0;
	static long call_increment = 0;
	static long last_block_offset = 0;
	uintptr_t addr;
	intptr_t routine_id;
	int i, num_args;
	unsigned char *copy_addr;
#ifndef ERUNTIME
	symtab_ptr routine;
#endif
	int not_patched;
	s1_ptr x_ptr;
	int convention;
	int res;
	convention = C_CDECL;
	/* bit 0 set, iff the symtab_ptr has not been patched yet. */
	not_patched = 1;	
	
	/* Handle whether it is {'+', routine_id} or {routine_id}:
	 * Set flags and extract routine id value. */
	if (IS_SEQUENCE(x)) {
		x_ptr = SEQ_PTR_U(x);
		if (x_ptr->length != 2){
			RTFatal("call_back() argument must be routine_id, or {'+', routine_id}");
		}
		if (get_int( x_ptr->base[1] ) != '+')
			RTFatal("for cdecl, use call_back({'+', routine_id})");
		routine_id = routine_number("call_back", x_ptr->base[2]);
	}
	else {
		routine_id = routine_number("call_back", x);
#if defined(_WIN32)
		convention = C_STDCALL;
#endif
	}

#if INTPTR_MAX == INT64_MAX
	// For some reason the cdecl callback crashes on windows, but this always works.
	// We're not really using stdcall or cdecl anyways
	// It also seems to crash on 64-bit Linux/GNU in some cases.
	convention = C_STDCALL;
#endif
	/* Check routine_id value and get the number of arguments */
#ifdef ERUNTIME
	if (routine_id < 0 || routine_id >= routine_count())
		RTFatal("call_back: bad routine id\n");
	num_args = rt00[routine_id].num_args;
#else
	if (routine_id < 0 || routine_id >= e_routine_next)
		RTFatal("call_back: bad routine id\n");
	routine = e_routine[routine_id];

	if (routine->token == PROC)
		RTFatal("call-back routine must be a function or type");
	num_args = routine->u.subp.num_args;
#endif

#ifdef EUFFI
	/* a libffi closure: any number of pointer-size arguments, on every
	   target, with no patched copy of a template */
#ifdef ERUNTIME
	return neu_ffi_call_back((uintptr_t)routine_id, num_args, 0, 0, 0);
#else
	return neu_ffi_call_back((uintptr_t)routine, num_args, 0, 0, 0);
#endif
#endif

#if defined(__aarch64__)
	if (num_args > 9)
		RTFatal("routine has too many parameters for call-back");
#ifdef ERUNTIME
	return stub_call_back((uintptr_t)routine_id);
#else
	return stub_call_back((uintptr_t)routine);
#endif
#endif

	/* Get the address of the template to be modified. */
	if (convention == C_CDECL) {
		// cdecl allows var args - only one template needed
		addr = (uintptr_t)&cdecl_call_back;
	}
	else {
		switch (num_args) {
			case 0: addr = (uintptr_t)&call_back0;
					break;
			case 1: addr = (uintptr_t)&call_back1;
					break;
			case 2: addr = (uintptr_t)&call_back2;
					break;
			case 3: addr = (uintptr_t)&call_back3;
					break;
			case 4: addr = (uintptr_t)&call_back4;
					break;
			case 5: addr = (uintptr_t)&call_back5;
					break;
			case 6: addr = (uintptr_t)&call_back6;
					break;
			case 7: addr = (uintptr_t)&call_back7;
					break;
			case 8: addr = (uintptr_t)&call_back8;
					break;
			case 9: addr = (uintptr_t)&call_back9;
					break;
			default:
					RTFatal("routine has too many parameters for call-back");
		}
	}
#if (INTPTR_MAX == INT32_MAX) && defined(__APPLE__) && defined(__MACH__)
	// always use the custom call back handler for OSX
	// -- Use the normal cdecl on 64-bit, and the custom one on 32-bit.
	// Clean this up if it works.
	addr = (uintptr_t)&osx_cdecl_call_back;
#endif

	/* Now allocate memory that is executable or at least can be made to be ... */
	
	/*	Here allocate and manage memory for 4kB is a lot to use when you
		only use 92B.  Memory is allocated by /pagesize/ bytes at a time.
		So, we give pieces of this page on each call until there is not enough to complete
		up to /CALLBACK_SIZE/ bytes.
		*/
	if (page_addr != NULL) {
		if (page_offset < last_block_offset) {
			// Grab next sub-block from the current block.
			page_offset += call_increment;
		} else {
			// Allocate a new block
			page_addr = new_page();
			page_offset = 0;
		}
	} else {
		// Set up 'constants' and initial block allocation
		call_increment = roundup(CALLBACK_SIZE, EXECUTABLE_ALIGNMENT);
		last_block_offset = (pagesize - 2 * call_increment);

		page_addr = new_page(); //VirtualAlloc( NULL, CALLBACK_SIZE, MEM_RESERVE | MEM_COMMIT, PAGE_EXECUTE_READWRITE );
		page_offset = 0;
	}
	
	copy_addr = page_addr + page_offset;
#	ifdef _WIN32		   
	/* Assume we are running under some Windows that
	   supports VirtualAlloc() always returning 0. 
	   This has happened before in testing.  */
	if (copy_addr == NULL)
		copy_addr = (unsigned char *)EMalloc(CALLBACK_SIZE);	
#	endif /* def _WIN32 */


	/* Check if the memory allocation worked. */	
	if (copy_addr == NULL) {
		SpaceMessage();
	}

	/* Copy memory of the template to the newly allocated memory.
	 * First we have to make the memory writable.
	 */
	set_page_to_read_write_execute(page_addr);
    res = memcopy(copy_addr, CALLBACK_SIZE, (char *)addr, CALLBACK_SIZE);
	if (res != 0) {
		RTFatal("Internal error: CallBack memcopy failed (%d).", res);
	}
#if defined(__APPLE__) && defined(__MACH__) || (INTPTR_MAX == INT64_MAX)
	// For platforms that also have 'general_ptr' to patch, 'not_patched' should have another
	// bit set to be cleared when they patch this value.
	not_patched = 010 | not_patched;
#endif
	// Plug in the symtab pointer
	// Find the magic number, CALLBACK_POINTER (callback_pointer_magic)
	// in memory.
	for (i = 4; not_patched && (i < CALLBACK_SIZE-4); i++) { 
		
		/* ARM cannot do unaligned memory access.
		 * We cannot compare copy_addr[i..i+sizeof(intptr_t)] as an intptr_t here because this would be
		 * a misaligned memory access.  The following code however, compares the data byte by byte using
		 * callback_pointer_magic, which has the same value as CALLBACK_POINTER. */
		if ((copy_addr[i] == ((intptr_t)CALLBACK_POINTER & 0xff)) &&
			(memcmp(&copy_addr[i],&callback_pointer_magic,sizeof(intptr_t))==0)) {
			
			memcpy(&copy_addr[i],
#ifdef ERUNTIME
			&routine_id,
#else
			&e_routine[routine_id],
#endif
			sizeof(intptr_t));
			
			not_patched &= ~1;
						
		}
#if defined(EOSX) || (INTPTR_MAX == INT64_MAX)
/* If OS/X ever gets ported to ARM ... */
#ifdef EARM
#error "misaligned comparison code" 
#endif
		else if( *((uintptr_t*)(copy_addr + i)) == general_ptr_magic ){
			*((uintptr_t*)(copy_addr + i)) = (uintptr_t)general_ptr;
			not_patched &= ~010;
		}
#endif
	}
	/* We're done writing, so protect the memory again...*/
	set_page_to_read_execute_only(page_addr);
	
	if (not_patched) {
		RTFatal("Internal error: CallBack routine id patch failed: missing magic (%d).", not_patched);
	}
	
	addr = (uintptr_t)copy_addr;

	/* Return new address. */
	return make_pointer((uintptr_t)addr);
}

#ifdef EUFFI
object CallBackTyped(object x)
/* call_back(id, arg_types, return_type): x is {id, arg_types, return_type},
   where id is a routine id or {'+', routine id} (the '+' is accepted for
   compatibility; there is one convention on 64-bit targets). Return type 0
   means void, and then the routine may be a procedure. */
{
	s1_ptr x_ptr;
	object id;
	intptr_t routine_id;
	int num_args, is_proc;
#ifndef ERUNTIME
	symtab_ptr routine;
#endif

	if (!IS_SEQUENCE(x) || SEQ_PTR_U(x)->length != 3)
		RTFatal("call_back: expected {routine id, argument types, return type}");
	x_ptr = SEQ_PTR_U(x);
	id = x_ptr->base[1];
	if (IS_SEQUENCE(id)) {
		if (SEQ_PTR_U(id)->length != 2 || get_int(SEQ_PTR_U(id)->base[1]) != '+')
			RTFatal("call_back() argument must be routine_id, or {'+', routine_id}");
		id = SEQ_PTR_U(id)->base[2];
	}
	routine_id = routine_number("call_back", id);

#ifdef ERUNTIME
	if (routine_id < 0 || routine_id >= routine_count())
		RTFatal("call_back: bad routine id\n");
	num_args = rt00[routine_id].num_args;
	is_proc = 0; /* translated code does not record it; return type 0 covers a procedure */
	return neu_ffi_call_back((uintptr_t)routine_id, num_args, is_proc,
							 x_ptr->base[2], x_ptr->base[3]);
#else
	if (routine_id < 0 || routine_id >= e_routine_next)
		RTFatal("call_back: bad routine id\n");
	routine = e_routine[routine_id];
	num_args = routine->u.subp.num_args;
	is_proc = (routine->token == PROC);
	return neu_ffi_call_back((uintptr_t)routine, num_args, is_proc,
							 x_ptr->base[2], x_ptr->base[3]);
#endif
}

static object NumberedCallBack(object x)
/* For execute.e: x is {handler, number, number of arguments, is a procedure,
   arg_types, return_type}. handler is the routine id of a function of two
   arguments, which gets number and the sequence of C's arguments. The rest is
   as in call_back(), for the routine that number stands for. */
{
	s1_ptr x_ptr;
	intptr_t handler;

	if (!IS_SEQUENCE(x) || SEQ_PTR_U(x)->length != 6)
		RTFatal("a numbered call-back needs 6 values");
	x_ptr = SEQ_PTR_U(x);
	handler = get_int(x_ptr->base[1]);
#ifndef ERUNTIME
	if (handler < 0 || handler >= e_routine_next)
		RTFatal("a numbered call-back: bad routine id");
	handler = (intptr_t)e_routine[handler];
#endif
	return neu_ffi_numbered_call_back((uintptr_t)handler, get_int(x_ptr->base[2]),
									  (int)get_int(x_ptr->base[3]),
									  (int)get_int(x_ptr->base[4]),
									  x_ptr->base[5], x_ptr->base[6]);
}
#endif

object internal_general_call_back(
		  intptr_t cb_routine,
						   uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
						   uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
						   uintptr_t arg7, uintptr_t arg8, uintptr_t arg9)
/* general call-back routine: 0 to 9 args */
{
	extern int text_results;
	int num_args, packing = pack_results, texts = text_results;
	intptr_t (*addr)();

// translator call-back
#ifndef ERUNTIME
	text_results = 0;
	pack_results = 0;  /* the front end's code may not know about packed sequences */
#endif
	ENTER_C_LEVEL();
	num_args = rt00[cb_routine].num_args;
	addr = rt00[cb_routine].addr;
	if (num_args >= 1) {
	  call_back_arg1->obj = ((uintptr_t)arg1);
	  if (num_args >= 2) {
		call_back_arg2->obj = ((uintptr_t)arg2);
		if (num_args >= 3) {
		  call_back_arg3->obj = ((uintptr_t)arg3);
		  if (num_args >= 4) {
			call_back_arg4->obj = ((uintptr_t)arg4);
			if (num_args >= 5) {
			  call_back_arg5->obj = ((uintptr_t)arg5);
			  if (num_args >= 6) {
				call_back_arg6->obj = ((uintptr_t)arg6);
				if (num_args >= 7) {
				  call_back_arg7->obj = ((uintptr_t)arg7);
				  if (num_args >= 8) {
					call_back_arg8->obj = ((uintptr_t)arg8);
					if (num_args >= 9) {
					  call_back_arg9->obj = ((uintptr_t)arg9);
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
			call_back_result->obj = (*addr)();
			break;
		case 1:
			call_back_result->obj = (*addr)(call_back_arg1->obj);
			break;
		case 2:
			call_back_result->obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj);
			break;
		case 3:
			call_back_result->obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj);
			break;
		case 4:
			call_back_result->obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj);
			break;
		case 5:
			call_back_result->obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj,
											call_back_arg5->obj);
			break;
		case 6:
			call_back_result->obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj,
											call_back_arg5->obj,
											call_back_arg6->obj);
			break;
		case 7:
			call_back_result->obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj,
											call_back_arg5->obj,
											call_back_arg6->obj,
											call_back_arg7->obj);
			break;
		case 8:
			call_back_result->obj = (*addr)(call_back_arg1->obj,
											call_back_arg2->obj,
											call_back_arg3->obj,
											call_back_arg4->obj,
											call_back_arg5->obj,
											call_back_arg6->obj,
											call_back_arg7->obj,
											call_back_arg8->obj);
			break;
		case 9:
			call_back_result->obj = (*addr)(call_back_arg1->obj,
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

	/* The arguments were only lent: the caller still owns them and may free
	   them. Left here, the next call-back from C would let go of them again
	   (general_call_back and neu_invoke_routine DeRef what they find), and
	   free whatever had taken their place. */
	call_back_arg1->obj = call_back_arg2->obj = call_back_arg3->obj = NOVALUE;
	call_back_arg4->obj = call_back_arg5->obj = call_back_arg6->obj = NOVALUE;
	call_back_arg7->obj = call_back_arg8->obj = call_back_arg9->obj = NOVALUE;

	pack_results = packing;
	text_results = texts;
	return call_back_result->obj;
	// Don't do get_pos_int() for crash handler
// 	return (uintptr_t)get_pos_int("internal-call-back", call_back_result->obj);
}

int *crash_list = NULL;    // list of routines to call when there's a crash
int crash_routines = 0;    // number of routines
int crash_size = 0;        // space allocated for crash_list

static object routine_info(object x)
/* what a routine id stands for: {is it a procedure, number of parameters,
   name}, or 0 if it is not the id of a routine */
{
	s1_ptr s;
	object_ptr obj;
	intptr_t r = IS_SEQUENCE(x) || IS_MAP(x) ? -1 : routine_number("a routine id", x);
#ifdef ERUNTIME
	int i;
#endif

	if (r < 0)
		return ATOM_0;
#ifdef ERUNTIME
	/* the list ends with an entry that has no routine */
	for (i = 0; i <= r; i++) {
		if (rt00[i].addr == NULL)
			return ATOM_0;
	}
#else
	if (r >= e_routine_next)
		return ATOM_0;
#endif
	s = NewS1(3);
	obj = s->base;
#ifdef ERUNTIME
	obj[1] = rt00[r].is_proc;
	obj[2] = rt00[r].num_args;
	obj[3] = NewString(rt00[r].name);
#else
	obj[1] = e_routine[r]->token == PROC;
	obj[2] = e_routine[r]->u.subp.num_args;
	obj[3] = NewString(e_routine[r]->name);
#endif
	return MAKE_SEQ(s);
}

static object crash_routine(object x)
/* add a new routine id to the list to be called if there's a crash */
{
	int r;

	r = routine_number("crash_routine", x);
	if (r < 0 || r >=
#ifdef ERUNTIME
	1000000
#else
	e_routine_next
#endif
	   )
		RTFatal("invalid routine id passed to crash_routine()");

#ifndef ERUNTIME
	if (e_routine[r]->token == PROC)
	{
		RTFatal("procedure's routine id passed to crash_routine()");
	}
#endif

	if (crash_list == NULL) {
		crash_size = 5;
		crash_list = (int *)EMalloc(sizeof(int) * crash_size);
	}
	else if (crash_routines >= crash_size) {
		crash_size += 10;
		crash_list = (int *)ERealloc((char *)crash_list, sizeof(int) * crash_size);
	}
	crash_list[crash_routines++] = r;

	return ATOM_1;
}

object eu_info()
{
	s1_ptr s1;

	s1 = NewS1(8);
	s1->base[1] = MAJ_VER;
	s1->base[2] = MIN_VER;
	s1->base[3] = PAT_VER;
	s1->base[4] = NewString(REL_TYPE);
	s1->base[5] = NewString(SCM_NODE);
	s1->base[6] = SCM_REV;
	s1->base[7] = NewString(SCM_DATE);
	s1->base[8] = NewDouble(eustart_time);

	return MAKE_SEQ(s1);
}

object eu_uname()
{
#ifdef __unix
	int ret;
	struct utsname buf;
	s1_ptr s1;

	ret = uname(&buf);
	if (ret < 0)
		return ATOM_M1;

#ifdef _GNU_SOURCE
	s1 = NewS1(6);
#else
	s1 = NewS1(5);
#endif
	s1->base[1] = NewString(buf.sysname);
	s1->base[2] = NewString(buf.nodename);
	s1->base[3] = NewString(buf.release);
	s1->base[4] = NewString(buf.version);
	s1->base[5] = NewString(buf.machine);
#ifdef _GNU_SOURCE
	s1->base[6] = NewString(buf.domainname);
#endif
	return MAKE_SEQ(s1);
#else
	return ATOM_0;
#endif
}

#ifdef ERUNTIME
static void too_deep(void)
/* there is no room left on the stack */
{
	try_hooks = NULL; // the C compiler's own routines may have been in the middle of something
	RTFatal("too many calls are inside each other. A routine may be calling itself without end");
}

#ifdef _WIN32
void neu_signals(void)
/* A program calls this when it starts. */
{
	ULONG room = 65536; // for the message, when the stack is full

	SetThreadStackGuarantee(&room);
	SetUnhandledExceptionFilter(Win_Machine_Handler);
}
#elif defined(__EMSCRIPTEN__)
void neu_signals(void)
{
}
#else
static char *stack_start;

static void on_signal(int sig_no, siginfo_t *info, void *context)
{
	static int count = 0;
	char *where = (char *)info->si_addr, *top = NULL; // of the stack
	ucontext_t *program = (ucontext_t *)context;

	count++;
	if (count == 2)
		no_places = TRUE; // the first one failed while it looked for the places
	else if (count > 2)
		_exit(1);
	/* The unwinder takes a return address, which is after the call. So this has to
	   be after the start of the instruction too. The program does not go on. */
#ifdef __APPLE__
	exception_context = program;
#ifdef __aarch64__
	top = (char *)arm_thread_state64_get_sp(program->uc_mcontext->__ss);
#else
	top = (char *)program->uc_mcontext->__ss.__rsp;
#endif
#elif defined(__linux__) && defined(__x86_64__)
	program->uc_mcontext.gregs[16]++; // REG_RIP
	top = (char *)program->uc_mcontext.gregs[15]; // REG_RSP
#elif defined(__linux__) && defined(__aarch64__)
	program->uc_mcontext.pc++;
	top = (char *)program->uc_mcontext.sp;
#endif
	/* is it at the top of a stack that has grown a lot? */
	if (sig_no != SIGILL && top != NULL && where < stack_start - 100000
			&& where < top + 65536 && where > top - 1048576)
		too_deep();
	Machine_Handler(sig_no);
}

void neu_signals(void)
/* A program calls this when it starts. */
{
	static char room[262144]; // for the message, when the stack is full
	stack_t stack;
	struct sigaction action;

	stack_start = (char *)__builtin_frame_address(0);
	memset(&stack, 0, sizeof stack);
	stack.ss_sp = room;
	stack.ss_size = sizeof room;
	sigaltstack(&stack, NULL);
	memset(&action, 0, sizeof action);
	action.sa_sigaction = on_signal;
	action.sa_flags = SA_SIGINFO | SA_ONSTACK | SA_NODEFER;
	sigaction(SIGILL, &action, NULL);
	sigaction(SIGSEGV, &action, NULL);
	sigaction(SIGBUS, &action, NULL);
}
#endif
#else
void neu_signals(void)
/* neu and neuc call this when they start. be_execute.c does the rest. */
{
#ifdef _WIN32
	SetUnhandledExceptionFilter(Win_Machine_Handler);
#endif
}
#endif

#ifdef _WIN32
long __stdcall Win_Machine_Handler(LPEXCEPTION_POINTERS p) {
#ifdef ERUNTIME
	exception_context = p->ContextRecord;
	if (p->ExceptionRecord->ExceptionCode == EXCEPTION_STACK_OVERFLOW)
		too_deep();
	Machine_Handler(p->ExceptionRecord->ExceptionCode == EXCEPTION_ILLEGAL_INSTRUCTION ? SIGILL : SIGSEGV);
#endif
	return EXCEPTION_EXECUTE_HANDLER;
}
#endif

void Machine_Handler(int sig_no)
/* illegal instruction, segmentation violation */
{
#ifdef _WIN32
	is_batch = console_application();
#endif
#ifdef ERUNTIME
	try_hooks = NULL; // memory may be damaged, so this is not for a catch
	RTFatal("A machine-level exception occurred during execution of your program (signal %d)", sig_no);
#else
	forget_tries(); // memory may be damaged, so this is not for a catch
	RTFatal("A machine-level exception occurred during execution of this statement (signal %d)", sig_no);
#endif
}


#ifndef ERUNTIME
extern struct IL fe;
int in_backend = 0;
object start_backend(object x)
/* called by Euphoria-written front-end to run the back-end
 *
 * x is {symtab, topcode, subcode, names, line_table, miscellaneous }
 */
{
	int switch_len, i;
	s1_ptr x_ptr;
	char *w;

	w = "backend";

	x_ptr = SEQ_PTR_U(x);

	if (IS_ATOM(x) || x_ptr->length != 18)
		RTFatal("BACKEND requires a sequence of length 18");


	fe.st = (symtab_ptr)     get_pos_int(w, *(x_ptr->base+1));
	fe.sl = (struct sline *) get_pos_int(w, *(x_ptr->base+2));
	fe.misc = (intptr_t *)   get_pos_int(w, *(x_ptr->base+3));
	fe.lit = (char *)        get_pos_int(w, *(x_ptr->base+4));
	fe.includes = (unsigned char **) get_pos_int(w, *(x_ptr->base+5));
	fe.switches = x_ptr->base[6];
	fe.argv = x_ptr->base[7];
	
	// Front End CallBacks:
	cover_line        = get_pos_int(w, *(x_ptr->base+8));
	cover_routine     = get_pos_int(w, *(x_ptr->base+9));
	write_coverage_db = get_pos_int(w, *(x_ptr->base+10));
	syncolor          = get_pos_int(w, *(x_ptr->base+11));
	
	set_debugger( (char*) get_pos_int(w, *(x_ptr->base+12)) );

	map_new = get_pos_int(w, *(x_ptr->base+13));
	map_put = get_pos_int(w, *(x_ptr->base+14));
	map_get = get_pos_int(w, *(x_ptr->base+15));
	
	trace_lines = get_pos_int(w, *(x_ptr->base+16));
	inlined_routines = (int32_t *) get_pos_int(w, *(x_ptr->base+17));
	routine_values = (int32_t *) get_pos_int(w, *(x_ptr->base+18));
	// This is checked when we try to write coverage to make sure
	// we need to output an error message.
	in_backend = 1;

#if defined(__unix) || defined(EMINGW)
	do_exec(NULL);  // init jumptable
#endif

	fe_set_pointers(); /* change some fe indexes into pointers */

	/* Look at the switches for any information pertinent to the backend */
	switch_len = SEQ_PTR_U(fe.switches)->length;

	for (i=1; i <= switch_len; i++) {
		x_ptr = (s1_ptr)(SEQ_PTR_U(fe.switches)->base[i]);
		w = NewCString((object) x_ptr);

		if (stricmp(w, "-batch") == 0) {
			is_batch = 1;
		} else if (stricmp(w, "-test") == 0) {
			is_test = 1;
		}
		EFree(w);
	}

	be_init(); //earlier for DJGPP

	Execute(TopLevelSub->u.subp.code);

	return ATOM_1;
}
#endif

object machine(object opcode, object x)
/* Machine-specific function "machine". It is passed an opcode and
   a general Euphoria object as its parameters and it returns a
   Euphoria object as a result. */
{
	char *addr;
	char *dest;
	char *src;
	eudouble d;
	int temp;

	while (TRUE) {
		switch(opcode) {  /* tricky - could be atom or sequence */
			case M_COMPLETE:
				return MAKE_INT(COMPLETE_MAGIC);
				break;
				
			case M_SET_T_COLOR:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return SetTColor(x);
				break;
				
			case M_SET_B_COLOR:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return SetBColor(x);
				break;
				
			case M_GRAPHICS_MODE:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return Graphics_Mode(x);
				break;
				
			case M_VIDEO_CONFIG:
				return Video_config(); /* 0 args */
				break;
				
			case M_CURSOR:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return Cursor(x);
				break;
				
			case M_TEXTROWS:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return TextRows(x);
				break;
				
			case M_WRAP:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return Wrap(x);
				break;
				
			case M_SCROLL:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return Scroll(x);
				break;
				
			case M_WAIT_KEY:
#if defined(_WIN32)
				show_console();
#endif
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return ATOM_0 + get_key(TRUE);
				break;
				
			case M_ALLOC:
				return user_allocate(x);
				break;
				
			case M_FREE:
				addr = (char *)pointer_value("free", x);
				if (addr != NULL) {
					EFree(addr);
				}
				return ATOM_0;
				break;
				
			case M_SEEK:
				return Seek(x);
				break;
				
			case M_WHERE:
				return Where(x);
				break;
				
			case M_DIR:
				return Dir(x);
				break;
				
			case M_CURRENT_DIR:
				return CurrentDir();
				break;
				
			case M_GET_POSITION:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return GetPosition();
				break;
				
			case M_GET_SCREEN_CHAR:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return GetScreenChar(x);
				break;
				
			case M_PUT_SCREEN_CHAR:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				return PutScreenChar(x);
				break;
				
			case M_SET_RAND:
				return set_rand(x);
				break;
				
			case M_GET_RAND:
				return get_rand();
				break;
				
			case M_CRASH_MESSAGE:
				return crash_message(x);
				break;
				
			case M_TICK_RATE:
				return tick_rate(x);
				break;
				
			case M_ALLOW_BREAK:
				allow_break = get_int(x);
				return ATOM_1;
				break;
				
			case M_CHECK_BREAK:
				temp = control_c_count;
				control_c_count = 0;
				return MAKE_INT(temp);
				break;
				
			case M_MEM_COPY:
				/* obsolete, but keep it */
				x = (object)SEQ_PTR_U(x);
				return memory_copy(*(((s1_ptr)x)->base+1),
						*(((s1_ptr)x)->base+2),
						*(((s1_ptr)x)->base+3));
				break;
				
			case M_MEM_SET:
				/* obsolete, but keep it */
				x = (object)SEQ_PTR_U(x);
				return memory_set(*(((s1_ptr)x)->base+1),
						*(((s1_ptr)x)->base+2),
						*(((s1_ptr)x)->base+3));
				break;
				
			case M_A_TO_F64:
				return atom_to_float64(x);
				break;
				
			case M_A_TO_F32:
				return atom_to_float32(x);
				break;

			case M_F64_TO_A:
				return float_to_atom(x, 8);
				break;
				
			case M_F32_TO_A:
				return float_to_atom(x, 4);
				break;

			case M_OPEN_DLL:
				return OpenDll(x);
				break;

			case M_LIBRARY_FOLDER:
				set_library_folder(x);
				return ATOM_1;

			case M_DEFINE_C:
				return DefineC(x);
				break;

			case M_CALLBACK:
				return CallBack(x);
				break;

#ifdef EUFFI
			case M_CALL_BACK_TYPED:
				return CallBackTyped(x);

			case M_NUMBERED_CALL_BACK:
				return NumberedCallBack(x);

			case M_DEFINE_C_STRUCT:
				return neu_ffi_define_struct(x);

			case M_C_TYPE_INFO:
				return neu_ffi_type_info(x);

			case M_PEEK_C:
				return neu_ffi_peek(x);

			case M_POKE_C:
				neu_ffi_poke(x);
				return ATOM_0;
#endif

			case M_SEQOPS:
				return neu_seqops(x);
			case M_MAP:
				return neu_map_machine(x);
			case M_UTF:
				return neu_utf(x);
			case M_UNICODE:
#ifdef ERUNTIME
				/* neuc calls neu_unicode() itself: see be_unicode.c */
				RTFatal("this program was translated without std/unicode.e");
				return ATOM_0;
#else
				return neu_unicode(x);
#endif
			case M_JSON_PARSE:
				return neu_json_parse(x);

			case M_INFLATE:
				return neu_inflate(x);

			case M_CRC32:
				return neu_crc32(x);

			case M_RANDOM_BYTES:
				return neu_random_bytes(x);

			case M_ARGON2:
#ifdef ERUNTIME
				/* neuc calls neu_argon2() itself: see be_argon2.c */
				RTFatal("this program was translated without std/password.e");
				return ATOM_0;
#else
				return neu_argon2(x);
#endif

			case M_JSON_TEXT:
				return neu_json_text(x);

#ifdef EUSQLITE
			/* only in neu: a translated program calls neu_sqlite() itself */
			case M_SQLITE:
				return neu_sqlite(x);
#endif

			case M_ROUTINE_INFO:
				return routine_info(x);

			case M_ROUTINE_VALUE:
				return neu_routine_machine(x);

			case M_PLATFORM:
				/* obsolete, but keep it */
#ifdef __NetBSD__
				return 7;
#else
#ifdef __OpenBSD__
				return 6;
#else
#ifdef __APPLE__
				return 4;
#else
#ifdef __FreeBSD__
				return 8;
#else
#ifdef __linux__
				return 3;  // (UNIX, called Linux for backwards compatibility)
#else
#ifdef _WIN32
				return 2;  // WIN32
#else
				return 1; // Unknown platform
#endif // _WIN32
#endif // __linux__
#endif // __FreeBSD__
#endif // __APPLE__
#endif // __OpenBSD__
#endif // __NetBSD__

				break;

			case M_INSTANCE:
			{
				uintptr_t inst = 0;
#ifdef __unix
				inst = (uintptr_t)getpid();
#endif
#ifdef _WIN32
				inst = (uintptr_t)winInstance;
#endif

				if (inst <= (uintptr_t)MAXINT)
					return inst;
				else
					return NewDouble((eudouble)inst);
				break;
			}

			case M_FREE_CONSOLE:
				if (current_screen != MAIN_SCREEN)
					MainScreen();
				if (have_console) {
#ifndef __unix
					FreeConsole();
#endif
					have_console = FALSE;
				}
				// no-op in DOS
				return ATOM_1;
				break;

			case M_DEFINE_VAR:
				return DefineCVar(x);
				break;

			case M_CRASH_FILE:
				return crash_file(x);
				break;

			case M_WARNING_FILE:
				return warning_file(x);
				break;

			case M_FLUSH:
				return flush_file(x);
				break;

			case M_WRITTEN:
				return written(x);

			case M_LOCK_FILE:
				return lock_file(x);
				break;

			case M_UNLOCK_FILE:
				return unlock_file(x);
				break;

			case M_CRASH:
				do_crash(x);
				return ATOM_M1;
				break;

			case 201:
				return SetTColor(x);
				break;
			case 200:
				addr = NewCString(x);
				screen_output(NULL, (char*)addr);
				SetTColor(0);
				return ATOM_1;
				break;

			case M_CHDIR:
				return change_dir(x);
				break;

			case M_SLEEP:
				return e_sleep(x);
				break;

#ifndef ERUNTIME
			case M_BACKEND:
				return start_backend(x);
				break;
#endif
			case M_CRASH_ROUTINE:
				return crash_routine(x);
				break;

			case M_SET_ENV:
				x = (object)SEQ_PTR_U(x);
				src = NewCString(((s1_ptr)x)->base[1]);
				dest = NewCString(((s1_ptr)x)->base[2]);
				temp = setenv(src, dest, *(((s1_ptr)x)->base+3));
				EFree(dest);
				EFree(src);
				return !temp;
				break;

			case M_UNSET_ENV:
				x = (object) SEQ_PTR_U(x);
				src = NewCString((object) *(((s1_ptr)x)->base+1));
			
#ifdef EMINGW
				{
					int slen = strlen(src);
					dest = EMalloc(slen + 3);
					copy_string(dest, src, slen + 2);
					append_string(dest, "=", slen + 2);
					/* on MinGW, putenv("var=") will unset the
					 * variable. On any other system, use unsetenv()
					 * as putenv("var=") will create an empty
					 * environment variable.MinGW() lacks unsetenv()
					 */
					temp = putenv(dest);
					EFree(dest);
				}
#else
#ifdef __unix
#ifdef __linux__
				temp = unsetenv(src);
#else
				unsetenv(src);
				temp = 0;
#endif /* __linux__ */
#endif /* __unix */
#endif /* EMINGW */

				EFree(src);
				return !temp;
				break;

			case M_PCRE_COMPILE:
				x = (object)SEQ_PTR_U(x);
				return compile_pcre(*(((s1_ptr)x)->base+1),
							 *(((s1_ptr)x)->base+2));
				break;

			case M_PCRE_EXEC:
				return exec_pcre(x);
				break;

			case M_PCRE_REPLACE:
				return find_replace_pcre(x);

			case M_PCRE_ERROR_MESSAGE:
				return pcre_error_message(x);

			case M_PCRE_GET_OVECTOR_SIZE:
				return get_ovector_size(x);
				break;

			case M_EU_INFO:
				return eu_info();

			case M_UNAME:
				return eu_uname();

			case M_SOCK_INFO:
				return eusock_info(x);

			case M_SOCK_GETSERVBYNAME:
				return eusock_getservbyname(x);

			case M_SOCK_GETSERVBYPORT:
				return eusock_getservbyport(x);

			case M_SOCK_GETHOSTBYNAME:
				return eusock_gethostbyname(x);

			case M_SOCK_GETHOSTBYADDR:
				return eusock_gethostbyaddr(x);

			case M_SOCK_ERROR_CODE:
				return eusock_error_code();

			case M_SOCK_SOCKET:
				return eusock_socket(x);

			case M_SOCK_CLOSE:
				return eusock_close(x);

			case M_SOCK_SHUTDOWN:
				return eusock_shutdown(x);

			case M_SOCK_CONNECT:
				return eusock_connect(x);

			case M_SOCK_SEND:
				return eusock_send(x);

			case M_SOCK_RECV:
				return eusock_recv(x);

			case M_SOCK_BIND:
				return eusock_bind(x);

			case M_SOCK_LISTEN:
				return eusock_listen(x);

			case M_SOCK_ACCEPT:
				return eusock_accept(x);

			case M_SOCK_GETSOCKOPT:
				return eusock_getsockopt(x);

			case M_SOCK_SETSOCKOPT:
				return eusock_setsockopt(x);

			case M_SOCK_SELECT:
				return eusock_select(x);

			case M_SOCK_BLOCKING:
				return eusock_blocking(x);

			case M_SOCK_POLL:
				return eusock_poll(x);

			case M_SOCK_LOCAL_ADDRESS:
				return eusock_local_address(x);

			case M_SOCK_MULTICAST:
				return eusock_multicast(x);

            case M_SOCK_SENDTO:
                return eusock_sendto(x);

            case M_SOCK_RECVFROM:
                return eusock_recvfrom(x);
	
			case M_HAS_CONSOLE:
				return has_console();
			
			case M_A_TO_F80:
				return atom_to_float80( x );
				
			case M_F80_TO_A:
				return float_to_atom( x, 10 );
			
			case M_INFINITY: 
				return NewDouble( (eudouble) INFINITY );
				
			case M_CALL_STACK:
#ifndef ERUNTIME
				return eu_call_stack( 0, INT_MAX );
#else
				// translated code returns empty call stack
				return MAKE_SEQ( NewS1( 0 ) );
#endif
			case M_OBJECT_AT:
				/* for a debugger: the object at an address (also in a debugger that is
				   a shared library, so in translated code too) */
				x = *(object_ptr)get_pos_int("object at an address", x);
				if (x == NOVALUE)
					return 0;
				Ref(x);
				return x;
			case M_INIT_DEBUGGER:
#ifndef ERUNTIME
				{
					return init_debug_addr();
				}
#else
				// translated code doesn't do anything
				return 0;
#endif

            case M_MACHINE_INFO:
                {
                    s1_ptr s = NewS1(2);
                #if (__ia64__) || (_IA64) || (__IA64__) || (__amd64__)
                    s->base[1] = NewString("X86_64");
                #elif __aarch64__
                    s->base[1] = NewString("ARM64");
                #elif __i386__
                    s->base[1] = NewString("X86");
                #elif __arm__
                    s->base[1] = NewString("ARM");
                #else
                    s->base[1] = NewString("?");
                #endif
                    s->base[2] = 0;
                    return MAKE_SEQ(s);
                }
			/* remember to check for MAIN_SCREEN wherever appropriate ! */
			default:
				/* could be out-of-range int, or double, or sequence */
				if (IS_ATOM_INT(opcode)) {
					RTFatal("machine_proc/func(%d,...) not supported", opcode);
				}
				else if (IS_ATOM(opcode)) {
					d = DBL_PTR(opcode)->dbl;
					if (d < 0.0 || d >= MAXINT_DBL)
						RTFatal("the first argument of machine_proc/func must be a small positive integer");
					opcode = (object)d;
				}
				else {
					RTFatal("the first argument of machine_proc/func must be an integer");
				}
				/* try again at top of while loop */				
		}
	}
}
