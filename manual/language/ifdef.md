# Code for some cases only: ifdef

`ifdef` decides, before the program runs, whether some lines belong to it:

```euphoria
ifdef WINDOWS then
    constant FOLDER = getenv("APPDATA")
elsedef
    constant FOLDER = getenv("HOME")
end ifdef
```

It asks whether a word is **defined**. The lines that do not apply are skipped, as if they were not there: they cost nothing, and can use names that do not exist.

```euphoria
ifdef LINUX or OSX then
    ...
elsifdef WINDOWS and not DEBUG then
    ...
elsedef
    ...
end ifdef
```

Words can be combined with `and`, `or` and `not`. Nothing else can be tested: for values, use `if`. `elsedef` stands on a line of its own.

An `ifdef` can be anywhere, also in a routine or a loop.

## Your own words

Define a word when you start the program:

```
neu -d DEBUG game.neu
```

```euphoria
ifdef DEBUG then
    puts(1, $"x is {x}\n")
end ifdef
```

`neuc -d DEBUG game.neu` does the same for a translated program.

You can also do it in the program, with `with define DEBUG` on a line of its own. It holds from there to the end of the file, and in the files that are included after it.
`without define DEBUG` ends it. A file that is included cannot define a word for the one that includes it.

Words are made like other names, and usually written in capitals.

## Words that are there already

### System

| Word | Defined on |
| --- | --- |
| `WINDOWS` | Windows |
| `LINUX` | Linux |
| `OSX` | macOS |
| `FREEBSD`, `OPENBSD`, `NETBSD` | these systems |
| `BSD` | macOS and those three |
| `UNIX` | all of them, apart from Windows |
| `WEB` | a page for the browser, from `neuc -web`. `UNIX` and `LINUX` are defined too, so ask for `WEB` first |

### How the program runs

| Word | Defined if |
| --- | --- |
| `EUI` | `neu` or `neuw` runs it |
| `EUC` | `neuc` translated it |
| `EUC_DLL` | `neuc` made a library of it. `EUC` is defined too |
| `CONSOLE` | it has a console: `neu`, or `neuc -con` |
| `GUI` | it has none: `neuw`, or `neuc` without `-con`. Only on Windows |

### Processor

| Word | Defined if |
| --- | --- |
| `X86_64`, `ARM64`, `X86`, `ARM` | the processor is of this kind |
| `BITS64`, `BITS32` | addresses have this many bits |
| `LONG64`, `LONG32` | a `long` in C has this many bits. On Windows it is always 32 |

### Version

`EU4`, `EU4_2` and the like are for programs that also run in Euphoria 4.

### For the library

`SAFE` makes [std/machine.e] check each address that your program uses. Define it when you start the program, to look for mistakes with memory.

[std/machine.e]: ../../include/std/machine.e
