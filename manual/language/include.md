# Programs in several files: include

`include` brings another file into the program:

```euphoria
include std/math.e              -- a file of the library
include shapes.e                -- one of your own, in the same folder
include "my files/shapes.e"     -- quotes are needed if there is a blank in the name
```

It stands on a line of its own, outside of routines, and can have a comment after it. Write folders with `/`, on Windows too.

After that, you can use the names that the file gives away, such as its `public` routines. [Scope] tells which those are, and what to do when two files have the same name.

Files that are meant to be included mostly end in `.e`, or in `.neu` if they need Neuphoria. The name always has to be written in full.

## The four forms

| Form | What it does |
| --- | --- |
| `include shapes.e` | brings in the names of the file |
| `include shapes.e as sh` | the same, and you can write `sh:area(3, 4)` |
| `public include shapes.e` | the same, and passes the `public` names on to those who include your file |
| `public include shapes.e as sh` | both |

## What happens

The statements of a file that are outside of its routines run at the place of the `include`. So a file can prepare what it needs:

```euphoria
-- log.e
integer fn = open("log.txt", "a")

public procedure log_line(string text)
    puts(fn, text & "\n")
end procedure
```

**A file is only read once**, no matter how many files include it. So include what you need in each file, and do not think about whether another one did it already. Two files can include each other.

Files can include others up to 30 deep.

## Where a file is looked for

First in the folder of the file with the `include`, then in the folder of the main program, in the [packages] of the project, and at last in the library.
You can add folders of your own: see [Where included files are found].

If the file is in none of them, the message lists the folders.

[packages]: ../using/packages.md
[Scope]: scope.md#names-from-another-file
[Where included files are found]: ../using/command-line.md#where-included-files-are-found
