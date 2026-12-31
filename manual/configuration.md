# Configuration

The file `eu.cfg` has options for `neu` and `neuc`, so that you do not have to type them each time.
Neuphoria comes with one, in its `bin` folder, that tells it where its own files are. You need another
one only for settings of your own, such as a folder with include files.

This `eu.cfg`, in the folder where you run your programs, adds a folder and turns on all warnings:

```
-- My own include files
C:/code/include
-strict
```

## What can be in it

Each line is one of these:

- **An option**, as you would type it after `neu` or `neuc`: `-d DEBUG`.
  [Command line switches](using/command-line.md) has them all.
- **A folder** to search for include files. `C:/code/include` is short for `-i C:/code/include`.
- **A section**, in square brackets. The lines after it count only in the case that it names.
- **A comment**, which starts with `--`.

### Sections

| Section | When its lines count |
| --- | --- |
| `[all]` | always. Lines before the first section are of this kind too |
| `[windows]` | on Windows |
| `[unix]` | on Linux, macOS and other Unix systems |
| `[interpret]` | for `neu` and `neuw` |
| `[translate]` | for `neuc` |
| `[interpret:windows]`, `[interpret:unix]` | for `neu`, on that system |
| `[translate:windows]`, `[translate:unix]` | for `neuc`, on that system |

A section with another name is skipped.

### Paths

A path that starts with `$CFGDIR` begins at the folder of the configuration file itself. Others
begin at the folder you are in. This is how the `eu.cfg` of a download works from any folder:

```
[all]
-eudir $CFGDIR/..
-i $CFGDIR/../include
[translate]
-lib $CFGDIR/eu.a
```

## Where it looks

Neuphoria reads every configuration file that it finds, in this order. Where the table has a folder,
it is the `eu.cfg` in that folder:

| | Windows | Linux and macOS |
| --- | --- | --- |
| 1 | the files given with `-c` | the files given with `-c` |
| 2 | the folder you are in | the folder you are in |
| 3 | the folder of `neu.exe` | the folder of `neu` |
| 4 | `%ALLUSERSPROFILE%\euphoria` | `/etc/euphoria` |
| 5 | `%APPDATA%\euphoria` | the file `~/.eu.cfg` |
| 6 | your own folder, `%HOMEDRIVE%%HOMEPATH%` | the folder in the variable `EUDIR` |
| 7 | the folder in the variable `EUDIR` | |

**The first one wins**, and what you type yourself comes before all of them:

- If an option can be given only once, such as `-wf`, the first value counts.
- If it can be given more than once, such as `-i` and `-d`, all of them count. Include files are
  searched for in the order of the table.

## Using another file

`-c` names a configuration file, or a folder with an `eu.cfg` in it:

```sh
neu -c testing.cfg my_program.neu
```

A configuration file can have a `-c` line too, to read another one at that point. Each file is read
only once.
