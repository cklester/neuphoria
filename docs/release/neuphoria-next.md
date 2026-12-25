# Next release

## call_stack() in eu.ex

`call_stack()` in `eu.ex`, the interpreter written in Euphoria, gives the calls of the program that it runs. It gave those of the interpreter itself.

## Licences of what is built in

The packages now have the licences of libffi, PCRE, SQLite, yyjson and the Unicode tables, which are built into `neu`, in the folder `licenses`. The earlier packages lacked them. If you give someone a program made by `neuc`, include those of the parts it uses.

## Modern controls in Windows programs made by neuc

A program made by `neuc` now gets Windows' modern buttons, tables and other controls, as it does under `neu`. Before, it got the old ones, and in dark mode some of their text could not be read. If you give a program its own manifest with `-rc-file`, that one is used instead, as before.
