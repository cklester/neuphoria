#ifndef BE_MACHINE_H_
#define BE_MACHINE_H_

#include "global.h"
#include "execute.h"
#include "symtab.h"
#include <stdint.h>

#if defined(__APPLE__) && defined(__aarch64__)
#include <pthread.h>
/* On Apple Silicon, MAP_JIT memory (what allocate_protect() gives for
   PAGE_READ_WRITE_EXECUTE) is either writable or executable for a thread,
   never both. Euphoria code runs in write mode, so that it can poke such
   memory; calls into machine code run in execute mode. */
#define JIT_EXEC_MODE()  pthread_jit_write_protect_np(1)
#define JIT_WRITE_MODE() pthread_jit_write_protect_np(0)
#else
#define JIT_EXEC_MODE()
#define JIT_WRITE_MODE()
#endif

void call_machine_code(uintptr_t addr);

#ifndef ERUNTIME
object start_backend(object x);
extern int in_backend;
#endif

#ifdef EWINDOWS
#define DLL_PTR_TYPE HINSTANCE
#else
#define DLL_PTR_TYPE void*
#endif

extern DLL_PTR_TYPE *open_dll_list;
extern int open_dll_size;
extern int open_dll_count;

#ifdef EWINDOWS
extern HINSTANCE *open_dll_list;
extern int open_dll_size;
extern int open_dll_count;
#endif

extern int c_routine_next;         /* index of next available element */
extern int c_routine_size;         /* number of c_routine structs allocated */
extern struct arg_info *c_routine; /* array of c_routine structs */

extern char TempBuff[TEMP_SIZE]; /* buffer for error messages */

extern struct videoconfig config;
extern struct videoconfigEx configEx;

extern int allow_break;
extern int control_c_count;

extern unsigned current_fg_color;
extern unsigned current_bg_color;

extern char *crash_msg;
extern int *crash_list;       // list of routines to call when there's a crash
extern int crash_routines;    // number of routines
extern int crash_size;        // space allocated for crash_list

extern intptr_t *profile_sample;
extern volatile int sample_next;

extern int first_mouse;

extern int line_max; /* current number of text lines on screen */
extern int col_max;  /* current number of text columns on screen */

#ifdef __unix
extern int consize_ioctl;	/* 1 if line_max or col_max came from ioctl */
#endif

int use_prompt( void );
void EndGraphics( void );
void InitGraphics( void );
object SetTColor(object x);
object SetBColor(object x);

object machine(object opcode, object x);
void noecho(int wait);
void blank_lines(int line, int n);
void RestoreConfig();
char *name_ext(char *s);
char *program_file(void);
void echo_wait();
void original_tty();
object memory_copy(object d, object s, object n);
object memory_set(object d, object v, object n);
uintptr_t get_pos_int(char *where, object x);
object make_pointer(uintptr_t p);
uintptr_t pointer_value(char *where, object x);
object ATOM_TO_ATOM_INT( object X );
object get_int(object x);

void NewConfig(int raise_console);
double current_time( void );
#ifdef _WIN32
long __stdcall Win_Machine_Handler(LPEXCEPTION_POINTERS p);
#endif
void Machine_Handler(int sig_no);
extern int in_crash;

object Wrap(object x);

IFILE long_iopen(char *name, char *mode);

object internal_general_call_back(
		  intptr_t cb_routine,
						   uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
						   uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
						   uintptr_t arg7, uintptr_t arg8, uintptr_t arg9);

#ifdef EUFFI
/* be_ffi.c: Neuphoria's libffi FFI */
void *neu_ffi_define(object arg_types, uintptr_t rtype, intptr_t fixed_args);
object neu_ffi_call_back(uintptr_t routine, int num_args, int is_proc,
						 object arg_types, object rtype);
object neu_ffi_numbered_call_back(uintptr_t handler, intptr_t number,
								  int num_args, int is_proc,
								  object arg_types, object rtype);
object neu_ffi_define_struct(object members);
object neu_ffi_type_info(object type);
object neu_ffi_peek(object x);
void neu_ffi_poke(object x);

/* be_json.c: std/json.e */
object neu_json_parse(object text);
object neu_json_text(object x);

/* be_sqlite.c: std/sqlite.e */
object neu_sqlite(object x);
#endif
#endif
