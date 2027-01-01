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
[`?`]: ../library/io.md#the-question-mark
[`abort`]: ../library/error.md#abort
[`and_bits`]: ../library/math.md#and_bits
[`append`]: ../library/sequence.md#append
[`arctan`]: ../library/math.md#arctan
[`atom`]: types.md
[`c_func`]: ../library/dll.md#c_func
[`c_proc`]: ../library/dll.md#c_proc
[`call`]: ../library/machine.md#call
[`call_func`]: ../library/machine.md#call_func
[`call_proc`]: ../library/machine.md#call_proc
[`clear_screen`]: ../library/console.md#clear_screen
[`close`]: ../library/io.md#close
[`command_line`]: ../library/cmdline.md#command_line
[`compare`]: ../library/search.md#compare
[`cos`]: ../library/math.md#cos
[`date`]: ../library/datetime.md#date
[`delete`]: ../library/machine.md#delete
[`delete_routine`]: ../library/machine.md#delete_routine
[`equal`]: ../library/search.md#equal
[`find`]: ../library/search.md#find
[`floor`]: ../library/math.md#floor
[`get_key`]: ../library/console.md#get_key
[`getc`]: ../library/io.md#getc
[`getenv`]: ../library/os.md#getenv
[`gets`]: ../library/io.md#gets
[`hash`]: ../library/hash.md#hash
[`head`]: ../library/sequence.md#head
[`include_paths`]: ../library/euphoria-info.md#include_paths
[`insert`]: ../library/sequence.md#insert
[`integer`]: types.md
[`length`]: ../library/sequence.md#length
[`log`]: ../library/math.md#log
[`machine_func`]: ../library/machine.md#machine_func
[`machine_proc`]: ../library/machine.md#machine_proc
[`map`]: values.md#maps
[`match`]: ../library/search.md#match
[`mem_copy`]: ../library/machine.md#mem_copy
[`mem_set`]: ../library/machine.md#mem_set
[`not_bits`]: ../library/math.md#not_bits
[`object`]: types.md
[`open`]: ../library/io.md#open
[`option_switches`]: ../library/cmdline.md#option_switches
[`or_bits`]: ../library/math.md#or_bits
[`peek`]: ../library/machine.md#peek
[`peek2s`]: ../library/machine.md#peek2s
[`peek2u`]: ../library/machine.md#peek2u
[`peek4s`]: ../library/machine.md#peek4s
[`peek4u`]: ../library/machine.md#peek4u
[`peek8s`]: ../library/machine.md#peek8s
[`peek8u`]: ../library/machine.md#peek8u
[`peek_longs`]: ../library/machine.md#peek_longs
[`peek_longu`]: ../library/machine.md#peek_longu
[`peek_pointer`]: ../library/machine.md#peek_pointer
[`peek_string`]: ../library/machine.md#peek_string
[`peeks`]: ../library/machine.md#peeks
[`platform`]: ../library/os.md#platform
[`poke`]: ../library/machine.md#poke
[`poke2`]: ../library/machine.md#poke2
[`poke4`]: ../library/machine.md#poke4
[`poke8`]: ../library/machine.md#poke8
[`poke_long`]: ../library/machine.md#poke_long
[`poke_pointer`]: ../library/machine.md#poke_pointer
[`position`]: ../library/graphics.md#position
[`power`]: ../library/math.md#power
[`prepend`]: ../library/sequence.md#prepend
[`print`]: ../library/io.md#print
[`printf`]: ../library/io.md#printf
[`profile`]: ../guides/debugging.md#profiling
[`puts`]: ../library/io.md#puts
[`rand`]: ../library/rand.md#rand
[`remainder`]: ../library/math.md#remainder
[`remove`]: ../library/sequence.md#remove
[`repeat`]: ../library/sequence.md#repeat
[`replace`]: ../library/sequence.md#replace
[`routine`]: ../guides/functions-as-values.md
[`routine_id`]: ../library/machine.md#routine_id
[`sequence`]: types.md
[`sin`]: ../library/math.md#sin
[`sizeof`]: ../library/dll.md#sizeof
[`splice`]: ../library/sequence.md#splice
[`sprintf`]: ../library/text.md#sprintf
[`sqrt`]: ../library/math.md#sqrt
[`string`]: types.md#string
[`system`]: ../library/os.md#system
[`system_exec`]: ../library/os.md#system_exec
[`tail`]: ../library/sequence.md#tail
[`tan`]: ../library/math.md#tan
[`task_clock_start`]: ../library/task.md#task_clock_start
[`task_clock_stop`]: ../library/task.md#task_clock_stop
[`task_create`]: ../library/task.md#task_create
[`task_list`]: ../library/task.md#task_list
[`task_schedule`]: ../library/task.md#task_schedule
[`task_self`]: ../library/task.md#task_self
[`task_status`]: ../library/task.md#task_status
[`task_suspend`]: ../library/task.md#task_suspend
[`task_yield`]: ../library/task.md#task_yield
[`throw`]: errors.md#causing-one-throw
[`time`]: ../library/datetime.md#time
[`trace`]: ../guides/debugging.md#step-by-step-trace
[`warning`]: ../library/error.md#warning
[`xor_bits`]: ../library/math.md#xor_bits
