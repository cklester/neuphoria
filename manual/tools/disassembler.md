# The disassembler

Before Neuphoria runs a program, it turns it into simple steps, the **intermediate language**, or IL. The disassembler shows these steps. You need it to work on Neuphoria itself, or if you are curious why some code is fast or slow.

It is part of the source code of Neuphoria, and not in the downloads:

```
neu source/dis.ex small.neu
```

Suppose that `small.neu` is this:

```euphoria
integer a = 2
? a * 3
```

Then `small.neu.dis` has, among the names of the files:

```
     1: 018 155 154                      # [LIT 2:155] => [a:154]
     4: 109 154                          # GLOBAL_INIT_CHECK: [a:154]
     6: 013 154 156 157                  # MULTIPLY: [a:154], [LIT 3:156] => [_temp_:157]
    10: 036 149 157                      # QPRINT: [_temp_:157]
    13: 208 157                          # DEREF_TEMP: [_temp_:157]
    15: 034                              # RETURNT:
```

On the left is the position of each step, and then its numbers: first what to do, and then with what. On the right is the same in words. `[a:154]` is the variable `a`, which has the number 154.

It also shows what Neuphoria has made simpler by itself. A small function, for example, is often put right where it is called.

## What it writes

The files go next to the program:

| Ending | What is in it |
| --- | --- |
| `.dis` | The steps of each routine, as above |
| `.sym` | All names, with their numbers |
| `.hash` | How the names are spread over the table in which they are looked up |
| `.line` | The lines of the source |
| `.fwd` | Names that were used before they were declared, and how often |

With an include file or two from the library, these files have several megabytes.

## A map of a program

With `--html` it makes web pages about the program instead, in the folder `eudox`. They tell what is in each file, which files it includes, and which routines call which. Open `index.html`.

The pictures in them need [Graphviz]. Without it you get only the text.

## Switches

`-i`, `-c` and `-d` are those of [neu]. These are its own:

| Switch | What it does |
| --- | --- |
| `-t` | Shows the steps as `neuc` gets them, not `neu` |
| `--file-list` | Begins the `.dis` file with a list of all files |
| `--html` | Makes the web pages |
| `--dir folder` | Puts them in this folder |
| `--std` | Has the standard library in them too |
| `-g` | No pictures of which routine calls which. They take long for a large program |
| `--no-dep` | No pictures at all |

[Graphviz]: https://graphviz.org
[neu]: ../using/command-line.md
