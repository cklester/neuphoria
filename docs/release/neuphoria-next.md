# Next release

## call_stack() in eu.ex

`call_stack()` in `eu.ex`, the interpreter written in Euphoria, gives the calls of the program that it runs. It gave those of the interpreter itself.

## Licences of what is built in

The packages now have the licences of libffi, PCRE, SQLite, yyjson and the Unicode tables, which are built into `neu`, in the folder `licenses`. The earlier packages lacked them. If you give someone a program made by `neuc`, include those of the parts it uses.

## Modern controls in Windows programs made by neuc

A program made by `neuc` now gets Windows' modern buttons, tables and other controls, as it does under `neu`. Before, it got the old ones, and in dark mode some of their text could not be read. If you give a program its own manifest with `-rc-file`, that one is used instead, as before.

## neuc -rc-file works without windres

`neuc -rc-file` now uses Zig's resource compiler. It needed `windres`, which does not come with Zig, so it failed on a computer that had only Zig. A resource file is now read as UTF-8; if yours is in another code page, save it as UTF-8 or begin it with, for example, `#pragma code_page(1252)`.
