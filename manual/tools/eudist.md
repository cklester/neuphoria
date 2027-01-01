# eudist: gathering the files of a program

A program often includes files from several places. `eudist` finds them all, and copies them into one folder together with the program. Then you can send somebody the source code, and it runs with any Neuphoria. It is also handy for a bug report.

To give a program to people who do *not* have Neuphoria, use [neuc] instead.

`eudist` is in the `bin` folder of Neuphoria, or in `source` if you have the source code:

```
neu C:/neuphoria/bin/eudist.ex -d gathered my_program.neu
```

The folder `gathered` now has `my_program.neu` and every file that it includes, also those of the standard library.

It copies only source files. Pictures, sounds and C libraries you have to add yourself.

## Switches

| Switch | What it does |
| --- | --- |
| `-d folder` | The folder for the copies. Without it, that is `eudist` |
| `--clear` | Deletes everything in that folder first |
| `-e file` | Leaves out this file |
| `-ed folder` | Leaves out the files of this folder |
| `-edr folder` | The same, and those of all folders in it |
| `-i folder` | Looks for include files in this folder too |
| `-c file` | Takes the include folders from this [eu.cfg] too |
| `-v` | Shows each file |

The library of Neuphoria is there wherever Neuphoria is, so mostly you can leave it out:

```
neu C:/neuphoria/bin/eudist.ex -d gathered -edr C:/neuphoria/include my_program.neu
```

[eu.cfg]: ../configuration.md
[neuc]: ../guides/translator.md
