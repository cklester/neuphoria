#ifndef BE_RUNTIME_H
#define BE_RUNTIME_H

#include "global.h"
#include "execute.h"
#include "reswords.h"

void de_reference(s1_ptr a);


#define FIRST_USER_FILE 3
extern struct file_info *user_file;  /* it grows as files are opened */
extern int max_user_file;

extern struct routine_list *rt00;

extern int EuConsole;

extern unsigned char *string_ptr;
extern char *file_name_entered;
extern int warning_count;
extern char **warning_list;
extern int crash_count;
extern int clocks_per_sec;
extern int clk_tck;
extern int gameover;
extern int insert_pos;

extern int TraceOn;
extern object *rhs_slice_target;
extern s1_ptr *assign_slice_seq;

extern int current_screen;

extern IFILE TempErrFile;
extern char *TempErrName; // "ex.err" - but must be on the heap
extern char *TempWarningName;
extern int display_warnings;

extern int32_t seed1, seed2;  /* current value of first and second random generators */
extern int rand_was_set;
extern int con_was_opened; /* TRUE if CON device was ever opened */
extern int current_screen;

extern int print_chars;  // value can be checked by caller

extern struct op_info optable[MAX_OPCODE+1];

extern int trace_lines;

void debug_msg(char *msg);

void UserCleanup(int status)
__attribute__ ((noreturn))
;

void RTFatal(char *, ...)
__attribute__ ((noreturn))
;
void RTInternal(char *msg, ...)
__attribute__ ((noreturn))
;
void RTFatal_va(char *msg, va_list ap)
__attribute__ ((noreturn))
;
void Cleanup(int status)
__attribute__ ((noreturn))
;


#ifdef __unix
extern char key_buff[KEYBUFF_SIZE];
extern int key_write;       // place where next key will be stored
#endif

void system_call(object command, object wait);
object system_exec_call(object command, object wait);

int might_go_screen(object file_no);
void set_text_color(int c);

void Append(object_ptr target, object s1, object a);
void Prepend(object_ptr target, object s1, object a);
void Replace( replace_ptr rb );
void Concat(object_ptr target, object a_obj, object b_obj);
object_ptr OwnPlace(object_ptr parent, object subs, object x);
void AppendElement(object_ptr target, object_ptr list, object a, object_ptr element, int owned);
void PrependElement(object_ptr target, object_ptr list, object a, object_ptr element, int owned);
void ConcatElement(object_ptr target, object_ptr list, object b, object_ptr element, int owned);
s1_ptr Add_internal_space(object a,int at,int len);
void Concat_Ni(object_ptr target, object_ptr *source, int n);
void Concat_N(object_ptr target, object_ptr  source, int n);

object EGetEnv(object name);

object EPrintf(object file_no, object format_obj, object values);
void StdPrint(object fn, object a, int new_lines);
void EPuts(object file_no, object obj);
void Print(IFILE f, object a, int lines, int width, int init_chars, int pretty);
int show_ascii_char(IFILE print_file, int iv);

int get_key(int wait);
object EGets(object file_no);
void EClose(object a);
int CheckFileNumber(object a);
int NumberOpen();
void key_gets(char *input_string, int buffsize);

IFILE which_file(object a, int mode);
void MakeCString(char *s, object pobj, int slen);
char *NewCString(object x);
char *NewCText(object x, size_t *length);

void MakeCBytes(char *s, object pobj, int slen);
object EGetc(object file_no);
struct file_info *file_for(object file_no, int mode);
void drop_waiting(struct file_info *file, int at_start);
void before_write(struct file_info *file);
void after_write(struct file_info *file);

void setran();
void call_crash_routines();

object compare(object a, object b);
object calc_hash(object a, object b);
void ctrace(char *line);
void Position(object line, object col);
extern int charcopy(char *, int, char *, int);
void InsertAt(object_ptr target, object a, object b, intptr_t pos);
void Splice(object_ptr target, object a, object b, intptr_t pos);
extern int catching;
extern int held_count;
void Hold(object x);
void DropHeld(void);
cleanup_ptr ChainDeleteRoutine( cleanup_ptr old, cleanup_ptr prev );
/* where the value of AddCleanup() comes from: a variable, a literal, or a temp, which gives
   its reference away */
enum { CLEANUP_OF_VARIABLE, CLEANUP_OF_LITERAL, CLEANUP_OF_TEMP };
object AddCleanup( object x, cleanup_ptr cup, int from );
cleanup_ptr DeleteRoutine( int e_index );
void AssignSlice(object start, object end, object val);
void cleanup_object( object x );
void cleanup_double( d_ptr dbl );
void cleanup_sequence( s1_ptr seq );
void Tail(s1_ptr s1, intptr_t start, object_ptr target);
void Head(s1_ptr s1, intptr_t reqlen, object_ptr target);
object Remove_elements(int start, int stop, int in_place );
object find_from(object a, object bobj, object c);
object e_match_from(object aobj, object bobj, object c);
object e_match(s1_ptr a, s1_ptr b);
object find(object a, s1_ptr b);
void RHS_Slice( object a, object start, object end);
object Repeat(object item, object repcount);
object Insert(object a,object b,int pos);
int32_t good_rand();
object Date();
object EOpen(object filename, object mode_obj, object cleanup);
object Command_Line();

object make_atom32(unsigned c32);
object DoubleToInt(object d);

object unary_op(int fn, object a);

// Binary Ops
object binary_op_a(int fn, object a, object b);
object binary_op(int fn, object a, object b);
object binary_op_to(int fn, object a, object b, object old);
extern int pack_test, pack_results;
object pack_seq(object x);
int packed_read(s1_ptr s, object subscript, object_ptr target);
int packed_next(s1_ptr s, intptr_t i, object_ptr target);
void NotAList(object x);
int packed_store(s1_ptr s, object subscript, object v);
s1_ptr CopyToChange(s1_ptr a);
s1_ptr new_packed_list(intptr_t n);
object packed_compare(s1_ptr a, s1_ptr b);
void show_pack_counts(void);
object seq_op_new(int fn, object a, object b);
object x();
object minus(object a, object b);
object multiply(object a, object b);
object divide(object a, object b);
object Ddivide(d_ptr a, d_ptr b);
object eremainder(object a, object b);
object Dremainder(d_ptr a, d_ptr b);
object and_bits(uintptr_t a, uintptr_t b);
object Dand_bits(d_ptr a, d_ptr b);
object or_bits(uintptr_t a, uintptr_t b);
object Dor_bits(d_ptr a, d_ptr b);
object xor_bits(uintptr_t a, uintptr_t b);
object Dxor_bits(d_ptr a, d_ptr b);
object not_bits(uintptr_t a);
object Dnot_bits(d_ptr a);
object power(object a, object b);
object Dpower(d_ptr a, d_ptr b);
object equals(object a, object b);
object Dequals(d_ptr a, d_ptr b);
object less(object a, object b);
object Dless(d_ptr a, d_ptr b);
object greater(object a, object b);
object Dgreater(d_ptr a, d_ptr b);
object noteq(object a, object b);
object Dnoteq(d_ptr a, d_ptr b);
object lesseq(object a, object b);
object Dlesseq(d_ptr a, d_ptr b);
object greatereq(object a, object b);
object Dgreatereq(d_ptr a, d_ptr b);
object and(object a, object b);
object Dand(d_ptr a, d_ptr b);
object or(object a, object b);
object Dor(d_ptr a, d_ptr b);
object xor(object a, object b);
object Dxor(d_ptr a, d_ptr b);
object uminus(object a);
object Duminus(d_ptr a);
object not(object a);
object Dnot(d_ptr a);
object e_sqrt(object a);
object De_sqrt(d_ptr a);
object e_sin(object a);
object De_sin(d_ptr a);
object e_cos(object a);
object De_cos(d_ptr a);
object e_tan(object a);
object De_tan(d_ptr a);
object e_arctan(object a);
object De_arctan(d_ptr a);
object e_log(object a);
object De_log(d_ptr a);
eudouble U_sin(eudouble a);
eudouble U_cos(eudouble a);
eudouble U_tan(eudouble a);
eudouble U_arctan(eudouble a);
eudouble U_log(eudouble a);
eudouble UnboxError();
object De_floor(d_ptr a);
object Random(object a);
object DRandom(d_ptr a);

object e_floor(object a);  // not used anymore

int memcopy( void *dest, size_t avail, void *src, size_t len);

object eu_sizeof( object data_type );
int getKBchar();

#if INTPTR_MAX == INT32_MAX
#define CALLBACK_POINTER 0x12345678L
#define general_ptr_magic 0xF001F001L

#elif INTPTR_MAX == INT64_MAX
#define general_ptr_magic 0xabcdefabcdefabcdLL
#ifdef ERUNTIME
#define CALLBACK_POINTER ((uintptr_t)0x1234567812345678LL)
#else
#define CALLBACK_POINTER ((symtab_ptr)0x1234567812345678LL)
#endif
#endif

#ifdef EOSX
uintptr_t __cdecl osx_cdecl_call_back(uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
						uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
                        uintptr_t arg7, uintptr_t arg8, uintptr_t arg9);
#endif // EOSX
extern uintptr_t (*general_ptr)();


uintptr_t general_call_back(
#ifdef ERUNTIME
		  intptr_t cb_routine,
#else
		  symtab_ptr cb_routine,
#endif
						   uintptr_t arg1, uintptr_t arg2, uintptr_t arg3,
						   uintptr_t arg4, uintptr_t arg5, uintptr_t arg6,
						   uintptr_t arg7, uintptr_t arg8, uintptr_t arg9);

#ifdef EUFFI
/* be_ffi.c's call-backs run a Euphoria routine through this (be_runtime.c
   for the interpreter, be_ffi.c for translated code) */
object neu_invoke_routine(uintptr_t routine, int nargs, object *args, int want_result);
object neu_ffi_sizeof(uintptr_t t);
#endif

object quoted_text(object a);

#endif /* BE_RUNTIME_H */

