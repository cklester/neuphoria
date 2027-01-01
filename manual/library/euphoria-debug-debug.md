<!-- Made from include/euphoria/debug/debug.e by source/make_library.neu: change the comments there -->
# Debugging tools

```euphoria
include euphoria/debug/debug.e
```

Its namespace is `debug`.

## Call Stack Constants

| Name | Meaning |
| --- | --- |
| `CS_ROUTINE_NAME` | Index of the routine name in the sequence returned by [`call_stack`] |
| `CS_FILE_NAME` | Index of the file name in the sequence returned by [`call_stack`] |
| `CS_LINE_NO` | Index of the line number in the sequence returned by [`call_stack`] |
| `CS_ROUTINE_SYM` | CS_ROUTINE_SYM: (debugger only) Pointer to the routine symbol |
| `CS_PC` | CS_PC: (debugger only) The program counter pointer for this routine |
| `CS_GLINE` | CS_GLINE: (debugger only) The index into the global line array |

## DEBUG_ROUTINE Enum Type

These constants are used to register euphoria routines that handle various debugger
tasks, displaying information or waiting for user input.

| Name | Meaning |
| --- | --- |
| `SHOW_DEBUG` | A procedure that takes an integer parameter that represents the current line in the global line table |
| `DISPLAY_VAR` | A procedure that takes a pointer to the variable in the symbol table, and a flag to indicate whether the user requested this variable or not.  Neuphoria generally calls this when a variable is assigned to. |
| `UPDATE_GLOBALS` | A procedure called when the debug screen should update the display of any non-private variables |
| `DEBUG_SCREEN` | Called when the debugger should finish displaying and wait for user input before continuing |
| `ERASE_PRIVATES` | A procedure that takes a pointer to the routine  that has gone out of scope, and whose symbols should be removed from the display. |
| `ERASE_SYMBOL` | A procedure that takes a pointer to the symbol that should be removed from the display |

## Debugging Routines

### call_stack

```euphoria
function call_stack()
```

Returns information about the call stack of the code currently running.

**Returns:** A sequence where each element represents one level in the call stack.  See the
[Call Stack Constants] for constants that can be used to access the call stack
information.

- routine name
- file name
- line number

`M_INIT_DEBUGGER`

### initialize_debugger

```euphoria
procedure initialize_debugger(atom init_ptr)
```

Initializes an external debugger.  It can also be called
from a debugger compiled into a DLL / SO.

**Parameters:**

- `init_ptr`: The result of [`machine_func`]`( M_INIT_DEBUGGER, {} )`.

### set_debug_rid

```euphoria
procedure set_debug_rid(DEBUG_ROUTINE rtn, object rid)
```

Used to initialize the external debuggers handlers.

**Parameters:**

- `rtn`: A DEBUG_ROUTINE Enum Type enum that signifies which routine
- `rid`: The routine that will be called when a specified debugging routine is called

[Call Stack Constants]: #call-stack-constants
[`call_stack`]: #call_stack
[`machine_func`]: machine.md#machine_func
