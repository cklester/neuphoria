# Built-in routines

These are always there, without an `include`:

| For | Routines |
| --- | --- |
| Types | [`atom`], [`integer`], [`map`], [`object`], [`routine`], [`sequence`], [`string`] |
| Sequences | [`append`], [`head`], [`insert`], [`length`], [`prepend`], [`remove`], [`repeat`], [`replace`], [`splice`], [`tail`] |
| Comparing and finding | [`compare`], [`equal`], [`find`], [`hash`], [`match`] |
| Numbers | [`arctan`], [`cos`], [`floor`], [`log`], [`power`], [`rand`], [`remainder`], [`sin`], [`sqrt`], [`tan`] |
| Bits | [`and_bits`], [`not_bits`], [`or_bits`], [`xor_bits`] |
| Screen and files | [`?`], [`clear_screen`], [`close`], [`get_key`], [`getc`], [`gets`], [`open`], [`position`], [`print`], [`printf`], [`puts`], [`sprintf`] |
| The program and the system | [`abort`], [`command_line`], [`date`], [`getenv`], [`include_paths`], [`option_switches`], [`platform`], [`system`], [`system_exec`], [`time`] |
| Errors, and finding mistakes | [`profile`], [`throw`], [`trace`], [`warning`] |
| Routines as values | [`call_func`], [`call_proc`], [`routine_id`] |
| Tasks | [`task_clock_start`], [`task_clock_stop`], [`task_create`], [`task_list`], [`task_schedule`], [`task_self`], [`task_status`], [`task_suspend`], [`task_yield`] |
| Memory | [`mem_copy`], [`mem_set`], [`peek`], [`peek2s`], [`peek2u`], [`peek4s`], [`peek4u`], [`peek8s`], [`peek8u`], [`peek_longs`], [`peek_longu`], [`peek_pointer`], [`peek_string`], [`peeks`], [`poke`], [`poke2`], [`poke4`], [`poke8`], [`poke_long`], [`poke_pointer`], [`sizeof`] |
| C and the insides of Neuphoria | [`c_func`], [`c_proc`], [`call`], [`delete`], [`delete_routine`], [`machine_func`], [`machine_proc`] |

The library has many more, such as `std/math.e` and `std/text.e`. Those need an `include`.

`find_from` and `match_from` are older forms of `find` and `match`, which now take the place to start from as a third argument.

You can use one of these names for a routine or variable of your own, and still reach the built-in one as `neu:length(s)`: see [Built-in names].

[Built-in names]: scope.md#built-in-names
[`?`]: ../../include/std/io.e
[`abort`]: ../../include/std/error.e
[`and_bits`]: ../../include/std/math.e
[`append`]: ../../include/std/sequence.e
[`arctan`]: ../../include/std/math.e
[`atom`]: types.md
[`c_func`]: ../../include/std/dll.e
[`c_proc`]: ../../include/std/dll.e
[`call`]: ../../include/std/machine.e
[`call_func`]: ../../include/std/machine.e
[`call_proc`]: ../../include/std/machine.e
[`clear_screen`]: ../../include/std/console.e
[`close`]: ../../include/std/io.e
[`command_line`]: ../../include/std/cmdline.e
[`compare`]: ../../include/std/search.e
[`cos`]: ../../include/std/math.e
[`date`]: ../../include/std/datetime.e
[`delete`]: ../../include/std/machine.e
[`delete_routine`]: ../../include/std/machine.e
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
[`integer`]: types.md
[`length`]: ../../include/std/sequence.e
[`log`]: ../../include/std/math.e
[`machine_func`]: ../../include/std/machine.e
[`machine_proc`]: ../../include/std/machine.e
[`map`]: values.md#maps
[`match`]: ../../include/std/search.e
[`mem_copy`]: ../../include/std/machine.e
[`mem_set`]: ../../include/std/machine.e
[`not_bits`]: ../../include/std/math.e
[`object`]: types.md
[`open`]: ../../include/std/io.e
[`option_switches`]: ../../include/std/cmdline.e
[`or_bits`]: ../../include/std/math.e
[`peek`]: ../../include/std/machine.e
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
[`peeks`]: ../../include/std/machine.e
[`platform`]: ../../include/std/os.e
[`poke`]: ../../include/std/machine.e
[`poke2`]: ../../include/std/machine.e
[`poke4`]: ../../include/std/machine.e
[`poke8`]: ../../include/std/machine.e
[`poke_long`]: ../../include/std/machine.e
[`poke_pointer`]: ../../include/std/machine.e
[`position`]: ../../include/std/graphics.e
[`power`]: ../../include/std/math.e
[`prepend`]: ../../include/std/sequence.e
[`print`]: ../../include/std/io.e
[`printf`]: ../../include/std/io.e
[`profile`]: ../guides/debugging.md#profiling
[`puts`]: ../../include/std/io.e
[`rand`]: ../../include/std/rand.e
[`remainder`]: ../../include/std/math.e
[`remove`]: ../../include/std/sequence.e
[`repeat`]: ../../include/std/sequence.e
[`replace`]: ../../include/std/sequence.e
[`routine`]: ../guides/functions-as-values.md
[`routine_id`]: ../../include/std/machine.e
[`sequence`]: types.md
[`sin`]: ../../include/std/math.e
[`sizeof`]: ../../include/std/dll.e
[`splice`]: ../../include/std/sequence.e
[`sprintf`]: ../../include/std/text.e
[`sqrt`]: ../../include/std/math.e
[`string`]: types.md#string
[`system`]: ../../include/std/os.e
[`system_exec`]: ../../include/std/os.e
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
[`throw`]: errors.md#causing-one-throw
[`time`]: ../../include/std/datetime.e
[`trace`]: ../guides/debugging.md#trace-directives-with-without
[`warning`]: ../../include/std/error.e
[`xor_bits`]: ../../include/std/math.e
