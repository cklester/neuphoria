
#include <stdint.h>
#if defined(_WIN32) && INTPTR_MAX == INT64_MAX
// MSVCRT doesn't handle long double output correctly
#define __USE_MINGW_ANSI_STDIO 1
#endif
#include <stdio.h>
#include <stdlib.h>

#ifdef _WIN32

#else

#include <dlfcn.h>

#endif

#include "execute.h"
#include "global.h"
#include "object.h"
#include "redef.h"
#include "reswords.h"

#include "be_alloc.h"
#include "be_debug.h"
#include "be_execute.h"
#include "be_machine.h"
#include "be_rterror.h"
#include "be_runtime.h"
#include "be_symtab.h"

int external_debugger = 0;
int current_stack_depth = 0;

char *external_debugger_name = 0;

object_ptr external_buffer = 0;

uintptr_t UserShowDebug;
uintptr_t UserDisplayVar;
uintptr_t UserUpdateGlobals;
uintptr_t UserDebugScreen;
uintptr_t UserEraseSymbol;
uintptr_t UserErasePrivates;

object box_ptr( uintptr_t ptr ){
	if( ptr > (uintptr_t) MAXINT ){
		return NewDouble( (eudouble) ptr );
	}
	else{
		return (object) ptr;
	}
}

// functions to call the external debugger
void ExternalShowDebug(){
	*external_buffer = (object) start_line;
	((void (*)())UserShowDebug)();
}

void ExternalDisplayVar( symtab_ptr s_ptr, int user_requested ){
	external_buffer[0] = (object) s_ptr;
	external_buffer[1] = (object) user_requested;
	((void (*)())UserDisplayVar)();
}

void ExternalUpdateGlobals(){
	((void (*)())UserUpdateGlobals)();
}

void ExternalDebugScreen(){
	current_stack_depth = expr_top - expr_stack;
	((void (*)())UserDebugScreen)();
}

void ExternalEraseSymbol( symtab_ptr sym ){
	((void (*)())UserEraseSymbol)( box_ptr( (uintptr_t)sym ) );
}

void ExternalErasePrivates( symtab_ptr proc_sym ){
	((void (*)())UserErasePrivates)( box_ptr( (uintptr_t)proc_sym ) );
}

// debugger interface

/* The debugger may be a shared library with a run-time library of its own, so
   only addresses and numbers go to and fro. It gets the object at an address
   with machine_func(M_OBJECT_AT). */
static object last_call_stack = 0;

object_ptr debugger_call_stack( int debugger ){
	object old = last_call_stack;
	last_call_stack = eu_call_stack( debugger, INT_MAX );
	DeRef( old );
	return &last_call_stack;
}

void trace_off(){
	TraceOn = FALSE;
}

void disable_trace(){
	trace_off();
	trace_enabled = FALSE;
}

void step_over(){
	TraceOn = FALSE;
	TraceBeyond = start_line;
	TraceStack = current_stack_depth;
}

int is_novalue( object_ptr obj ){
	return *obj == NOVALUE;
}

void abort_program(){
	forget_tries();
	RTFatal("program aborted");
}

object get_pc(){
	return box_ptr( (uintptr_t) tpc );
}

int break_at_routine( symtab_ptr proc, int enable ){
	intptr_t *pc;
	intptr_t len;
	intptr_t i;
	pc = proc->u.subp.code;
	len = *pc++;
	for( i = 1; i <= len; ++pc, ++i ){
		if( *pc == (intptr_t)opcode( L_STARTLINE ) || *pc == (intptr_t) opcode( L_STARTLINE_BREAK ) ) {
			if( enable ){
				*pc = (intptr_t) opcode( L_STARTLINE_BREAK );
			}
			else{
				*pc = (intptr_t) opcode( L_STARTLINE );
			}
			return 1;
		}
	}
	return 0;
}

// Used in the second block passed to init_debug()
enum INIT_ACCESSORS {
	IA_SYMTAB = 0,
	IA_SLIST,
	IA_OPS,
	IA_FILE_NAME,
	IA_TRACE_OFF,
	IA_DISABLE_TRACE,
	IA_STEP_OVER,
	IA_ABORT_PROGRAM,
	IA_RTLOOKUP,
	IA_GET_PC,
	IA_IS_NOVALUE,
	IA_CALL_STACK,
	IA_BREAK_ROUTINE
};

// Used in the first block passed to init_debug()
enum INIT_PARAMS {
	IP_BUFFER = 0,
	IP_SHOW_DEBUG,
	IP_DISPLAY_VAR,
	IP_UPDATE_GLOBALS,
	IP_DEBUG_SCREEN,
	IP_ERASE_PRIVATE_NAMES,
	IP_ERASE_SYMBOL
};

// an external debugger calls this to let us know how to call it (params), and to
// get the data (ptrs). Both are blocks of pointers in memory.
void init_debug( uintptr_t *params, uintptr_t *ptrs ){
	external_debugger = 1;
	
	external_buffer   = (object_ptr) params[IP_BUFFER];
	UserShowDebug     = params[IP_SHOW_DEBUG];
	UserDisplayVar    = params[IP_DISPLAY_VAR];
	UserUpdateGlobals = params[IP_UPDATE_GLOBALS];
	UserDebugScreen   = params[IP_DEBUG_SCREEN];
	UserErasePrivates = params[IP_ERASE_PRIVATE_NAMES];
	UserEraseSymbol   = params[IP_ERASE_SYMBOL];
	
	ptrs[IA_SYMTAB]        = (uintptr_t) fe.st;
	ptrs[IA_SLIST]         = (uintptr_t) fe.sl;
	ptrs[IA_OPS]           = (uintptr_t) jumptab;
	ptrs[IA_FILE_NAME]     = (uintptr_t) file_name;
	ptrs[IA_TRACE_OFF]     = (uintptr_t) &trace_off;
	ptrs[IA_DISABLE_TRACE] = (uintptr_t) &disable_trace;
	ptrs[IA_STEP_OVER]     = (uintptr_t) &step_over;
	ptrs[IA_ABORT_PROGRAM] = (uintptr_t) &abort_program;
	ptrs[IA_RTLOOKUP]      = (uintptr_t) &RTLookup;
	ptrs[IA_GET_PC]        = (uintptr_t) &get_pc;
	ptrs[IA_IS_NOVALUE]    = (uintptr_t) &is_novalue;
	ptrs[IA_CALL_STACK]    = (uintptr_t) &debugger_call_stack;
	ptrs[IA_BREAK_ROUTINE] = (uintptr_t) &break_at_routine;
}


object init_debug_addr(){
	return box_ptr( (uintptr_t) &init_debug );
}

void set_debugger( char *debugger_name ){
	if( debugger_name ){
		external_debugger = 2;
		external_debugger_name = debugger_name;
	}
}

int load_debugger(){
#ifdef _WIN32
	HANDLE lib;
	FARPROC sym;
#else
	void *lib;
	void *sym;
#endif

	external_debugger = 0;
#ifdef _WIN32
	lib = LoadLibrary( external_debugger_name );
#else
	lib = dlopen( external_debugger_name, RTLD_LAZY );
#endif
	
	if( !lib ){
		return 0;
	}
	
#ifdef _WIN32
	sym = GetProcAddress( lib, "initialize_debugger" );
#else
	sym = dlsym( lib, "initialize_debugger" );
#endif
	
	if( !sym ){
		return 0;
	}
	
	((void(*)(object)) sym)( box_ptr( (uintptr_t) &init_debug ) );
	external_debugger = 1;
	return 1;
}

static void add_place( object_ptr stack_seq_ptr, intptr_t *pc, symtab_ptr current_proc, long gline, int debugger ){
	s1_ptr cs;
	
	if( debugger ){
		cs = NewS1( 6 );
		cs->base[4] = box_ptr( (uintptr_t) current_proc );
		cs->base[5] = box_ptr( (uintptr_t) pc );
		cs->base[6] = gline;
	}
	else{
		cs = NewS1( 3 );
	}
	cs->base[1] = NewString( current_proc->name );
	
	
	if (gline == 0) {
		cs->base[2] = MAKE_SEQ( NewS1( 0 ) );
		cs->base[3] = -1;
	}
	else{
		cs->base[2] = NewString( file_name[ slist[gline].file_no ] );
		cs->base[3] = slist[gline].line;
		
	}
	
	Append( stack_seq_ptr, *stack_seq_ptr, MAKE_SEQ( cs ) );
}

int add_to_call_stack( object_ptr stack_seq_ptr, intptr_t *pc, int debugger ){
	struct place place[MOST_PLACES];
	symtab_ptr current_proc;
	int i, places;
	
	current_proc = Locate( pc );
	if( current_proc == NULL ){
		return 0;
	}
	if( debugger ){
		// it wants the routine that has the variables
		add_place( stack_seq_ptr, pc, current_proc, FindLine( pc, current_proc ), debugger );
		return 1;
	}
	places = FindPlaces( pc, current_proc, place );
	for( i = 0; i < places; i++ ){
		add_place( stack_seq_ptr, pc, place[i].routine, place[i].gline, debugger );
	}
	return 1;
}


// Return the current call stack
object eu_call_stack( int debugger, int most ){
	object_ptr stack_top;
	intptr_t *new_pc;
	s1_ptr stack_s1;
	object stack_seq;
	
	stack_seq = MAKE_SEQ( NewS1(0) );
	
	if( 0 == add_to_call_stack( &stack_seq, tpc, debugger ) ){
		return stack_seq;
	}
	
	// Each call has two entries: its return address and its routine. There is
	// nothing to return to at the bottom of the stack: see TraceBack().
	stack_top = expr_top;
	while (stack_top > expr_stack + 3 && --most > 0) {
		// unwind the stack for this task
		stack_top -= 2;
		new_pc = (intptr_t *)*stack_top;
		
		if (*new_pc == (intptr_t)opcode(CALL_BACK_RETURN)) {
			// we're in a callback routine
			
#ifdef _WIN32         
			copy_string(TempBuff, "\n^^^ call-back from Windows\n", TEMP_SIZE);
#else           
			copy_string(TempBuff, "\n^^^ call-back from external source\n", TEMP_SIZE);
#endif          
			stack_s1 = NewS1( debugger ? 6 : 3 );
			stack_s1->base[1] = NewString( TempBuff );
			stack_s1->base[2] = MAKE_SEQ( NewS1( 0 ) );
			stack_s1->base[3] = -1;
			if( debugger ){
				stack_s1->base[4] = 0;
				stack_s1->base[5] = 0;
				stack_s1->base[6] = 0;
			}
			
			Append( &stack_seq, stack_seq, MAKE_SEQ( stack_s1 ) );
			
		}
		// the call itself is just before the return address
		else if( 0 == add_to_call_stack( &stack_seq, new_pc - 1, debugger ) ){
			return stack_seq;
		}
		
	} // end while
	
	return stack_seq;
}
