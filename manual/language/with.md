# Options in a program: with and without

`with` switches an option on, and `without` switches it off:

```euphoria
with trace
without type_check
```

They stand outside of routines, and hold from there to the next one. A file that is included starts with the options of the place where it is included. What it changes ends with that file.

| Option | At the start | What it does |
| --- | --- | --- |
| `type_check` | on | [Types of your own][types] are checked. `without` makes a program faster |
| `warning` | some are on | See [Warnings](#warnings) |
| `define` | | Defines a word for [ifdef] |
| `trace` | off | `trace(1)` shows the program step by step: see [Debugging] |
| `profile`, `profile_time` | off | Show where the time goes: see [Debugging]. `profile_time` is for Windows only |
| `inline` | on | See [Inlining](#inlining) |
| `batch` | off | See [Batch](#batch) |

## Warnings

A warning points to something that may be a mistake. The program runs all the same, and the warnings are shown when it ends.

```euphoria
with warning                            -- all of them
without warning                         -- none
with warning += {not_used, no_value}    -- these too
without warning += {resolution}         -- not these, and the others as before
with warning = {not_used}               -- only these
without warning = {not_used}            -- all but these
```

To switch them off for a part of a file, keep the state and go back to it:

```euphoria
with warning save
without warning
...
with warning restore
```

There is only one such state: a second `save` takes the place of the first.

| Name | Warns about | On at the start |
| --- | --- | --- |
| `builtin_chosen` | a call that means a [built-in routine][builtin names], though an included file has one of that name too | yes |
| `custom` | what the program or a library says with `warning("...")` | yes |
| `default_case` | a `switch` without `case else` | |
| `deprecated` | a routine that is marked with [deprecate] | |
| `empty_case` | a `case` with nothing in it | |
| `mixed_profile` | `profile` and `profile_time` in one program. Only the first one works | yes |
| `no_value` | a variable that is read, but never gets a value | |
| `not_reached` | a statement that can never run, such as one after `return` | yes |
| `not_used` | a variable, constant or parameter that is never used | |
| `override` | a built-in routine that is replaced with `override` | yes |
| `resolution` | a `global` name from a file that you did not include yourself | yes |
| `short_circuit` | a call after `and` or `or` that [may not happen][short circuit] | |

`all` and `none` can be used in a list too.

The switches `-w` and `-x` of [the command line] do the same from outside. With `-strict` you get all warnings, whatever the program says.

## Inlining

A call of a very short routine is replaced by what the routine does, because that is faster. You will normally not notice it.
`without inline` prevents it, for the routines that are declared after it. `with inline 50` allows longer ones: 30 is normal, in steps of Neuphoria's own code, and not in lines.

## Batch

When a program stops with an error, a console window on Windows may wait for a key, so that you can read the message. `with batch` prevents that, for programs that run without anyone there.
It is the same as the switch `-batch`.

## Old options

Programs for Euphoria may have these. They are allowed, and do nothing: `indirect_includes`, `warning strict`, and a number, as in `with 12345`.
Nothing gives the warnings `cmdline`, `translator` and `default_arg_type` any more.

[builtin names]: scope.md#built-in-names
[Debugging]: ../guides/debugging.md
[deprecate]: routines.md#routines-that-should-not-be-used-any-more
[ifdef]: ifdef.md#your-own-words
[short circuit]: expressions.md#the-right-side-may-not-be-needed
[the command line]: ../using/command-line.md
[types]: types.md#turning-the-checks-off
