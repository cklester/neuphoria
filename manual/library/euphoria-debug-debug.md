<!-- Made from include/euphoria/debug/debug.e by source/make_library.neu: change the comments there -->
# Debugging tools

```euphoria
include euphoria/debug/debug.e
```

Its namespace is `debug`.

[`call_stack`] tells a program where it is. The rest is for writing a debugger that takes the place of the one
in Neuphoria. To look for a mistake in a program, see [Debugging](../guides/debugging.md).

- [What a level has](#what-a-level-has)
- [Where the program is](#where-the-program-is): [`call_stack`](#call_stack)
- [Writing a debugger](#writing-a-debugger): [`M_INIT_DEBUGGER`](#m_init_debugger), [`initialize_debugger`](#initialize_debugger), [`set_debug_rid`](#set_debug_rid)
- [Going on](#going-on): [`trace_off`](#trace_off), [`disable_trace`](#disable_trace), [`step_over`](#step_over), [`abort_program`](#abort_program), [`break_routine`](#break_routine)
- [Lines](#lines): [`get_current_line`](#get_current_line), [`get_source`](#get_source), [`get_file_line`](#get_file_line), [`get_file_no`](#get_file_no), [`get_file_name`](#get_file_name), [`debugger_call_stack`](#debugger_call_stack), [`get_pc`](#get_pc)
- [Names and values](#names-and-values): [`symbol_lookup`](#symbol_lookup), [`read_object`](#read_object), [`is_novalue`](#is_novalue), [`is_variable`](#is_variable), [`get_name`](#get_name), [`get_parameter_syms`](#get_parameter_syms), [`get_next`](#get_next), [`get_symbol_table`](#get_symbol_table)

## What a level has

The values for each routine that [`call_stack`] gives:

| Name | Meaning |
| --- | --- |
| `CS_ROUTINE_NAME` | the name of the routine |
| `CS_FILE_NAME` | the path of the file |
| `CS_LINE_NO` | the line in the file. It is -1 for C |
| `CS_ROUTINE_SYM` | the symbol of the routine. Only from [`debugger_call_stack`], like the next two |
| `CS_PC` | the place in the program, as an address |
| `CS_GLINE` | the line in the list of all lines |

## Where the program is

### call_stack

```euphoria
function call_stack()
```

Gives the routines that are running: this one, then the one that called it, and so on.

**Returns:** A sequence with `{routine, file, line}` for each. The first is `call_stack` itself, and the last is
`"<TopLevel>"`, the code outside of routines. In a program made with `neuc` it is empty.

**Example:**

```euphoria
include euphoria/debug/debug.e

procedure where()
    for level in call_stack() do
        printf(1, "%s, line %d\n", {level[CS_ROUTINE_NAME], level[CS_LINE_NO]})
    end for
end procedure
where()
```

## Writing a debugger

A debugger is a file with routines of yours, which Neuphoria calls while it traces a program. `demo/simple_debug.e`
is a small one. To use it, include it in a program that has `with trace` and `trace(1)`. Or make a library of it
with `neuc -dll`, and name that with `neu --debugger`.

It does these things:

1. It gives its routines to [`set_debug_rid`].
2. It calls [`initialize_debugger`].
3. It has `without trace` at its start, so that it does not trace itself.
4. When Neuphoria calls its `DEBUG_SCREEN` routine, it waits for the user. When that routine returns,
   the program goes on to the next line.

In the routines below, a symbol is the address of what Neuphoria knows about a name, and a line is the number of a
line in the list of all lines of the program, in all its files.

The routines that a debugger can have. They are all procedures.

| Name | Meaning |
| --- | --- |
| `SHOW_DEBUG` | gets a line: show it, the program is there now |
| `DISPLAY_VAR` | gets a symbol, and 1 if the user asked for it: show the variable |
| `UPDATE_GLOBALS` | gets nothing: show again the variables that are not private |
| `DEBUG_SCREEN` | gets nothing: wait for the user |
| `ERASE_PRIVATES` | gets the symbol of a routine that has ended: take its variables off the screen |
| `ERASE_SYMBOL` | gets a symbol: take it off the screen |

### M_INIT_DEBUGGER

```euphoria
constant M_INIT_DEBUGGER
```

What to give to [`machine_func`] for [`initialize_debugger`].

### initialize_debugger

```euphoria
procedure initialize_debugger(atom init_ptr)
```

Starts the debugger.

**Parameters:**

- `init_ptr`: what `machine_func(M_INIT_DEBUGGER, {})` gives.

In a library, give this procedure to Neuphoria instead of calling it: Neuphoria calls it with the right
address.

### set_debug_rid

```euphoria
procedure set_debug_rid(DEBUG_ROUTINE rtn, object rid)
```

Gives Neuphoria a routine of the debugger.

**Parameters:**

- `rtn`: which one, from the list above.
- `rid`: the routine, or its [`routine_id`].

## Going on

### trace_off

```euphoria
procedure trace_off()
```

Lets the program run until the next `trace(1)` or the next routine with a break point.

### disable_trace

```euphoria
procedure disable_trace()
```

Lets the program run, and ignores each later `trace(1)`.

### step_over

```euphoria
procedure step_over()
```

Lets the program run until it comes to the next line of this routine, and not into the routines that it
calls.

### abort_program

```euphoria
procedure abort_program()
```

Stops the program.

### break_routine

```euphoria
function break_routine(atom routine_sym, integer enable)
```

Puts a break point in a routine, or takes it away. The program stops there when the routine is called.

**Parameters:**

- `routine_sym`: the symbol of the routine.
- `enable`: 1 to put it, 0 to take it away.

## Lines

### get_current_line

```euphoria
function get_current_line()
```

Gives the line that the program is at.

### get_source

```euphoria
function get_source(integer line)
```

Gives the text of a line.

### get_file_line

```euphoria
function get_file_line(integer line)
```

Gives the number of a line in its own file.

### get_file_no

```euphoria
function get_file_no(integer line)
```

Gives the number of the file that a line is in.

### get_file_name

```euphoria
function get_file_name(integer file_no)
```

Gives the name of a file from its number.

### debugger_call_stack

```euphoria
function debugger_call_stack()
```

Gives the same as [`call_stack`], with all six values for each level, and without the routines of the debugger.

### get_pc

```euphoria
function get_pc()
```

Gives the place in the program, as an address. [`symbol_lookup`] needs it.

## Names and values

### symbol_lookup

```euphoria
function symbol_lookup(sequence name, integer line = get_current_line(), atom pc = get_pc())
```

Looks for a name, as the program sees it at some place.

**Parameters:**

- `name`: the name.
- `line`: the line. The default is where the program is.
- `pc`: the address of the place. The default is where the program is.

**Returns:** The symbol, or 0 if there is none.

### read_object

```euphoria
function read_object(atom sym)
```

Gives the value of a variable from its symbol.

**See also:** [`is_novalue`]

### is_novalue

```euphoria
function is_novalue(atom sym_ptr)
```

Tells if a variable has no value yet: 1 or 0. Check this before [`read_object`].

### is_variable

```euphoria
function is_variable(atom sym_ptr)
```

Tells if a symbol is that of a variable: 1 or 0.

### get_name

```euphoria
function get_name(atom sym)
```

Gives the name of a symbol.

### get_parameter_syms

```euphoria
function get_parameter_syms(atom rtn_sym)
```

Gives the symbols of the parameters of a routine.

### get_next

```euphoria
function get_next(atom sym)
```

Gives the symbol after this one in the list of all symbols, or 0 at the end.

### get_symbol_table

```euphoria
function get_symbol_table()
```

Gives the address of the list of all symbols.

[`call_stack`]: #call_stack
[`debugger_call_stack`]: #debugger_call_stack
[`initialize_debugger`]: #initialize_debugger
[`is_novalue`]: #is_novalue
[`machine_func`]: machine.md#machine_func
[`read_object`]: #read_object
[`routine_id`]: machine.md#routine_id
[`set_debug_rid`]: #set_debug_rid
[`symbol_lookup`]: #symbol_lookup
