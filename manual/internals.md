# How Neuphoria works inside

This page is for those who want to change Neuphoria itself. You need nothing of it to write programs.

It is a map, not a full description: it says where things are. The details are in the comments of each file. To build Neuphoria, see the [README][building].

## From source to a running program

```
your program → scanner → parser → steps (IL) → neu:  runs them
                                             → neuc: writes C → the C compiler → a program
```

`neu` and `neuc` share the first half, the **front end**. It reads your source and turns it into simple steps, the **intermediate language** or IL. It is written in Neuphoria.

Then they part:

- In `neu`, the **back end** runs the steps. It is written in C.
- In `neuc`, the **translator** writes C code from the steps. It is written in Neuphoria. The finished program is linked with the **runtime library** `eu.a`, which has most of the same C code as the back end.

Since the front end is written in Neuphoria, you need a Neuphoria to build a new one: its `neuc` translates the source of `neu` and `neuc` to C.

There is also `source/eu.ex`, a `neu` whose back end is in Neuphoria too. It is slow, but good for trying out an idea without compiling any C.

## Where things are

All of these are in `source`.

| The front end | |
| --- | --- |
| `scanner.e` | Reads the source, and cuts it into words, numbers and signs: the **tokens** |
| `parser.e` | Understands the statements, and reports errors in them |
| `keylist.e` | All keywords and built-in routines |
| `symtab.e` | The **symbol table**: every variable, constant and routine, with its type and where it can be seen |
| `emit.e` | Writes the steps, and joins some into faster ones |
| `fwdref.e` | Fills in names that are used before they are declared |
| `inline.e` | Puts small routines where they are called |
| `reswords.e` | The numbers of all steps and tokens |
| `msgtext.e` | The texts of most errors |

| The back end and the library | |
| --- | --- |
| `be_execute.c` | Runs the steps |
| `be_runtime.c` | The built-in routines |
| `be_machine.c` | What the library in `include/std` asks for with `machine_func` |
| `be_alloc.c`, `be_pool.h` | Memory |
| `be_text.c`, `be_map.c`, `be_routine.c` | Text, maps, and functions as values |
| `be_task.c`, `be_try.c` | Tasks, and errors that can be caught |
| `be_ffi.c` | Calls to C libraries |
| `be_rterror.c` | Messages of run-time errors, and the trace screen |
| `execute.h` | How values are kept. `include/euphoria.h` has the same for programs made by `neuc` |

| The translator | |
| --- | --- |
| `compile.e` | Writes the C code for each step |
| `c_decl.e` | Finds out what each variable can hold, and declares it in C |
| `unbox.e` | Keeps fractions in plain C variables where it can |
| `places.e` | Lets a finished program say in which line an error is |
| `buildsys.e` | Calls the C compiler |

The tests are in `tests`, and the benchmarks in `bench`.

## The steps

This program:

```euphoria
integer a = 7
if a > 5 then
    a += 1
end if
```

becomes these steps, as [the disassembler] shows them:

```
     1: 018 155 154           # [LIT 7:155] => [a:154]
     4: 109 154               # GLOBAL_INIT_CHECK: [a:154]
     6: 107 154 157 18        # GREATER_IFW [a:154] > [LIT 5:157] goto 0010 else goto 0018
    10: 109 154               # GLOBAL_INIT_CHECK: [a:154]
    12: 117 154 0 154         # PLUS1: [a:154] + 1 => [a:154]
    16: 023 20                # ELSE goto 0020
    18: 208 158               # DEREF_TEMP: [_temp_:158]
    20: 034                   # RETURNT:
```

The steps of a routine are one long list of numbers. The first number of each step says what to do. After it come the things to do it with: numbers of symbols, or places in the list to go on at. There is no stack for calculations. A result in between goes into a **temp**, a variable without a name.

`neuc` gets somewhat other steps: with `dis.ex -t` you see them.

### The passes of the translator

`neuc` goes through all steps several times before it writes C. Each pass finds out more about what each variable can hold, and the next one uses that. When nothing new turns up, one more pass writes the C code.

A pass may know more than the one before it, but never less. A branch that is known to be never taken is skipped, and a routine that nothing else calls is then deleted for good. If a later pass forgot why, it would call a routine that is not there. So where nothing is known yet, assume the worst: that a value may have a delete routine, for example.

### Adding a step

A new step has to be known in all these places. If you forget one, mostly only some programs fail, so search for a step that is like yours, and follow it everywhere:

1. its number, in `reswords.e` and `reswords.h`, and `MAX_OPCODE` with it
2. its name, in `opnames.e`, `opnames.h` and `redef.h`
3. its length, in `shift.e`
4. where it is made, in `parser.e` and `emit.e`
5. what it does: in C in `be_execute.c`, in Neuphoria in `execute.e`, and as C code in `compile.e`
6. how it is shown, in `dis.e`

Often you need no new step. A routine for the library can be written in Neuphoria, or call C through `machine_func`. For that, add a number that starts with `M_` to `execute.h`, and the code to `be_machine.c`.

## How values are kept

In C, each value is an `object`: one number of 64 bits. Its highest bits tell what it is.

| The `object` starts with | It is |
| --- | --- |
| `000`, `001`, `110`, `111` | an integer, just as it is |
| `101` | the address of a fraction, or of a number too large for an integer |
| `10000` | the address of a sequence |
| `10010` | the address of a map |
| `10011` | the address of a function or procedure |

So an integer takes no memory of its own. It can be from -2<sup>62</sup> to 2<sup>62</sup>-1, which is `MININT` to `MAXINT`.

Addresses can be divided by 8, so their last three bits are always 0. They are shifted out, to make room for the tag.

One `object` is special: `NOVALUE`. A variable has it before it gets a value, and it marks the end of a sequence. No program ever sees it.

### Asking what a value is

The order matters, because each question takes for granted that the ones before it were answered with no:

```c
if (IS_ATOM_INT(x)) {
    /* x itself is the number */
}
else if (IS_ATOM_DBL(x)) {
    /* DBL_PTR(x)->dbl is the number */
}
else if (IS_SEQUENCE(x)) {
    s1_ptr s = SEQ_PTR_U(x);
    /* s->length elements, from s->base[1] on */
}
else {
    /* IS_MAP(x) or IS_ROUTINE(x) */
}
```

For `NOVALUE`, `IS_ATOM_DBL` says yes. So make sure first that there is a value.

| To make | Use |
| --- | --- |
| a number that may be too large for an integer | `MAKE_UINT(x)` if it is never negative |
| a fraction | `NewDouble(x)` |
| a sequence of n elements, to be filled in | `MAKE_SEQ(NewS1(n))` |
| a text | `NewString(text)` |

A sum of two integers may not fit any more. `(uintptr_t)sum + (uintptr_t)HIGH_BITS`, read as a signed number, is negative if it fits.

### Sequences

A sequence has a header, `struct s1`, and its elements after it. Each element is an `object`.

| In the header | |
| --- | --- |
| `base` | The address just before the first element, so that `base[1]` is the first |
| `ref` | How many variables and sequences use it |
| `cleanup` | What to call when it is freed, or 0. Its lowest bit has another meaning: see below |
| `length` | How many elements it has |
| `postfill` | How many more fit after the last one |

After the last element comes `NOVALUE`. Because of `postfill`, adding at the end is mostly quick. To remove the first element, `base` just moves on.

**Two kinds are kept in less room.** A list of numbers with fractions can be kept as plain `double`s, and a text with 1, 2 or 4 bytes for each character. For code that does not know about them, such a sequence has the length 0. `SEQ_PTR_U(x)` makes it an ordinary one, and `SEQ_LEN(x)` gives its real length. To forget this is an easy mistake.

### Who uses a value

A value is not copied when it is assigned. Instead, its `ref` goes up by 1. When `ref` comes down to 0, the value is freed.

- `Ref(x)` adds 1, and `DeRef(x)` takes 1 away. Both do nothing for an integer.
- `RefDS(x)` and `DeRefDS(x)` are for when you know that it is not an integer.

Before C code changes a sequence, it has to look whether `ref` is 1. If not, somebody else uses it too, and it must be copied first.

### An integer that is not one

A variable declared `integer` can hold a number with a delete routine, such as what `allocate(8, 1)` returns. There is no room for the routine in a plain integer, so such a number is kept like a fraction.

Therefore `emit.e` has two functions. `IsDeclaredInteger` tells what a variable takes. `IsInteger` tells that a value is surely kept as a plain integer. A step that does not look at the tag needs the second.

## Before you send a change

- Run the tests with `neu`, and those for your change with `neuc` too. [eutest] tells how.
- Add a test that fails without your change.
- If you changed a comment in `include` that starts with `--**`, run `neu source/make_library.neu`. It makes the pages of [the library] again.
- If you changed the manual, run `neu source/make_site.neu`. It makes the website of the manual in `build/site`, and says which links lead nowhere. GitHub puts the site online by itself after each change on `main`.
- On a computer with 32 bits, values are kept in another way. It is described at the top of `execute.h`.

[building]: ../README.md#building
[eutest]: tools/eutest.md
[the disassembler]: tools/disassembler.md
[the library]: library/README.md#how-these-pages-are-made
