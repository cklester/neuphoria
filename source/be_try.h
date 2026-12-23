#ifndef H_BE_TRY
#define H_BE_TRY
#include <stdarg.h>

/* try and catch: see be_try.c */

int can_catch(void);
void go_to_catch(object error) __attribute__ ((noreturn));
object call_stack_maps(int skip_routines);

object call_map(object routine, object file, object line);
void raise_error(object message, object value, int skip_routines);
void catch_error_va(char *msg, va_list ap);
void throw_value(object value);

/* C code can call back into the program. An error does not go through the C
   code in between, which could be left in any state: a try only gets the errors
   of its own level. (The interpreter has struct run_level for that.) */
extern intptr_t c_level;

char *describe(object value, char *text, int size);

#ifdef ERUNTIME
struct try_hooks {
	int (*can_catch)(void);
	void (*go_to_catch)(object error);
	object (*call_stack_maps)(int skip_routines);
};
extern struct try_hooks *try_hooks;
extern int thrown_line;

intptr_t routine_count(void);
intptr_t enter_c_level(void);
#define ENTER_C_LEVEL() intptr_t outer_c_level = enter_c_level()
#define LEAVE_C_LEVEL() (c_level = outer_c_level)
#else
#define ENTER_C_LEVEL()
#define LEAVE_C_LEVEL()
#endif

#endif
