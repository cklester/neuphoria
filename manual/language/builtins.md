# Built-in Routines

These **built-in** routines do not require an include file:

|   |   |   |   |
| --- | --- | --- | --- |
| [`?`] | [`abort`] | [`and_bits`] | [`append`] |
| [`arctan`] | [`atom`] | [`c_func`] | [`c_proc`] |
| [`call`] | [`call_func`] | [`call_proc`] | [`clear_screen`] |
| [`close`] | [`command_line`] | [`compare`] | [`cos`] |
| [`date`] | [`delete`] | [`delete_routine`] | [`equal`] |
| [`find`] | [`floor`] | [`get_key`] | [`getc`] |
| [`getenv`] | [`gets`] | [`hash`] | [`head`] |
| [`include_paths`] | [`insert`] | [`integer`] | [`length`] |
| [`log`] | [`machine_func`] | [`machine_proc`] | [`match`] |
| [`mem_copy`] | [`mem_set`] | [`not_bits`] | [`object`] |
| [`open`] | [`option_switches`] | [`or_bits`] | [`peek`] |
| [`peek2s`] | [`peek2u`] | [`peek4s`] | [`peek4u`] |
| [`peek8s`] | [`peek8u`] | [`peek_longs`] | [`peek_longu`] |
| [`peek_pointer`] | [`peeks`] | [`peek_string`] | `pixel` |
| [`platform`] | [`poke`] | [`poke2`] | [`poke4`] |
| [`poke8`] | [`poke_long`] | [`poke_pointer`] | [`position`] |
| [`power`] | [`prepend`] | [`print`] | [`printf`] |
| [`puts`] | [`rand`] | [`remainder`] | [`remove`] |
| [`repeat`] | [`replace`] | [`routine_id`] | [`sequence`] |
| [`sin`] | [`splice`] | [`sprintf`] | [`sqrt`] |
| [`system`] | [`system_exec`] | [`tail`] | [`tan`] |
| [`task_clock_start`] | [`task_clock_stop`] | [`task_create`] | [`task_list`] |
| [`task_schedule`] | [`task_self`] | [`task_status`] | [`task_suspend`] |
| [`task_yield`] | [`throw`] | [`time`] | [`trace`] |
| [`xor_bits`] |  |  |  |

A built-in routine has global scope and belongs to the `eu` namespace.

An identifier for a built-in is not reserved; it is possible to override a built-in
identifier with a new declaration.

[`?`]: ../../include/std/io.e
[`abort`]: ../../include/std/error.e
[`and_bits`]: ../../include/std/math.e
[`append`]: ../../include/std/sequence.e
[`arctan`]: ../../include/std/math.e
[`atom`]: declarations.md#atom
[`c_func`]: ../../include/std/dll.e
[`c_proc`]: ../../include/std/dll.e
[`call_func`]: ../../include/std/machine.e
[`call_proc`]: ../../include/std/machine.e
[`call`]: syntax.md#call-a-procedure-or-function
[`clear_screen`]: ../../include/std/console.e
[`close`]: ../../include/std/io.e
[`command_line`]: ../../include/std/cmdline.e
[`compare`]: ../../include/std/search.e
[`cos`]: ../../include/std/math.e
[`date`]: ../../include/std/datetime.e
[`delete_routine`]: ../../include/std/machine.e
[`delete`]: ../../include/std/machine.e
[`equal`]: ../../include/std/search.e
[`find`]: ../../include/std/search.e
[`floor`]: ../../include/std/math.e
[`get_key`]: ../../include/std/console.e
[`getc`]: ../../include/std/io.e
[`getenv`]: ../../include/std/os.e
[`gets`]: ../../include/std/io.e
[`hash`]: ../../include/std/hash.e
[`head`]: ../../include/std/sequence.e
[`include_paths`]: ../../include/euphoria/info.e
[`insert`]: ../../include/std/sequence.e
[`integer`]: declarations.md#integer
[`length`]: ../../include/std/sequence.e
[`log`]: ../../include/std/math.e
[`machine_func`]: ../../include/std/machine.e
[`machine_proc`]: ../../include/std/machine.e
[`match`]: ../../include/std/search.e
[`mem_copy`]: ../../include/std/machine.e
[`mem_set`]: ../../include/std/machine.e
[`not_bits`]: ../../include/std/math.e
[`object`]: declarations.md#object
[`open`]: ../../include/std/io.e
[`option_switches`]: ../../include/std/cmdline.e
[`or_bits`]: ../../include/std/math.e
[`peek2s`]: ../../include/std/machine.e
[`peek2u`]: ../../include/std/machine.e
[`peek4s`]: ../../include/std/machine.e
[`peek4u`]: ../../include/std/machine.e
[`peek8s`]: ../../include/std/machine.e
[`peek8u`]: ../../include/std/machine.e
[`peek_longs`]: ../../include/std/machine.e
[`peek_longu`]: ../../include/std/machine.e
[`peek_pointer`]: ../../include/std/machine.e
[`peek_string`]: ../../include/std/machine.e
[`peek`]: ../../include/std/machine.e
[`peeks`]: ../../include/std/machine.e
[`platform`]: ../../include/std/os.e
[`poke2`]: ../../include/std/machine.e
[`poke4`]: ../../include/std/machine.e
[`poke8`]: ../../include/std/machine.e
[`poke_long`]: ../../include/std/machine.e
[`poke_pointer`]: ../../include/std/machine.e
[`poke`]: ../../include/std/machine.e
[`position`]: ../../include/std/graphics.e
[`power`]: ../../include/std/math.e
[`prepend`]: ../../include/std/sequence.e
[`print`]: ../../include/std/io.e
[`printf`]: ../../include/std/io.e
[`puts`]: ../../include/std/io.e
[`rand`]: ../../include/std/rand.e
[`remainder`]: ../../include/std/math.e
[`remove`]: ../../include/std/sequence.e
[`repeat`]: ../../include/std/sequence.e
[`replace`]: ../../include/std/sequence.e
[`routine_id`]: ../../include/std/machine.e
[`sequence`]: declarations.md#sequence
[`sin`]: ../../include/std/math.e
[`splice`]: ../../include/std/sequence.e
[`sprintf`]: ../../include/std/text.e
[`sqrt`]: ../../include/std/math.e
[`system_exec`]: ../../include/std/os.e
[`system`]: ../../include/std/os.e
[`tail`]: ../../include/std/sequence.e
[`tan`]: ../../include/std/math.e
[`task_clock_start`]: ../../include/std/task.e
[`task_clock_stop`]: ../../include/std/task.e
[`task_create`]: ../../include/std/task.e
[`task_list`]: ../../include/std/task.e
[`task_schedule`]: ../../include/std/task.e
[`task_self`]: ../../include/std/task.e
[`task_status`]: ../../include/std/task.e
[`task_suspend`]: ../../include/std/task.e
[`task_yield`]: ../../include/std/task.e
[`throw`]: flow-control.md#throw
[`time`]: ../../include/std/datetime.e
[`trace`]: ../guides/debugging.md#trace-directives-with-without
[`xor_bits`]: ../../include/std/math.e
