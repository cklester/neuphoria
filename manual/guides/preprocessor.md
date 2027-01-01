# The preprocessor

A preprocessor is a program that changes your source files before Neuphoria reads them. With it you can add something to the language, or use files that are not Neuphoria at all, such as a web page with code in it.

You write it yourself, in Neuphoria or any other language. All it has to do is read one file and write another.

Most programs need none. To choose code for one system, or for testing, use [ifdef].

## An example

This one puts the date of today wherever `@DATE@` is in the source. Save it as `datesub.neu`:

```euphoria
include std/datetime.e
include std/io.e
include std/search.e

sequence words = command_line()
string source = words[find("-i", words) + 1]
string result = words[find("-o", words) + 1]

string text = read_file(source, TEXT_MODE)
text = match_replace("@DATE@", text, datetime:format(now(), "%Y-%m-%d"))
write_file(result, text, TEXT_MODE)
```

And this is a program that uses it, `hello.dat`:

```euphoria
puts(1, "Made on @DATE@\n")
```

Now run that, and name the preprocessor with `-p`:

```
neu -p dat:datesub.neu hello.dat
```

It shows, for example, `Made on 2026-12-31`.

## The switch -p

After `-p` come two or three parts, with a colon between them:

```
-p dat,data:datesub.neu:-f %Y
```

1. The endings of the files to change, here `.dat` and `.data`. Each included file with such an ending is changed too.
2. The preprocessor. A file that ends in `.neu` or `.ex` is run with `neu`, which must be in a folder of the `PATH`. Anything else is run as a program. Its path cannot have a colon in it, so do not write `C:/tools/datesub.neu`: give the path from the folder you are in.
3. More for its command line, if it wants something.

Use `-p` several times for several preprocessors. `neuc` takes it too.

Put it in quotes if there is a space in it. Or write it in a file `eu.cfg` next to your program, and then you need not type it at all. See [The configuration file][eu.cfg].

## What a preprocessor has to do

- Read the file whose name comes after `-i`.
- Write the result to the file whose name comes after `-o`.
- End normally if all went well. If not, show a message and call `abort(1)`. Then your program is not run.

Keep each line of the source on its own line in the result. Errors name the line in the result, and then it is the same one.

## The result is kept

The result goes into a file next to the source: for `hello.dat` that is `hello.pp.dat`. As long as `hello.dat` does not change, the preprocessor is not run again.

So if you change the *preprocessor*, nothing seems to happen. Run it once with `-pf`, which makes all results new:

```
neu -pf -p dat:datesub.neu hello.dat
```

The same is true of the example above: the date stays that of the first day.

## A faster preprocessor

With many files, make a program of it with `neuc`:

```
neuc datesub.neu
neu -p dat:datesub.exe hello.dat
```

## More examples

The folder `demo/preproc` has some more. Its `eu.cfg` names them, so in that folder you can run `neu hello.lex` at once.

| File | What it does |
| --- | --- |
| `datesub.ex` | The example above, with the form of the date as an option |
| `literate.ex` | Takes the code out of a text that explains it |
| `etml.ex` | Makes a function of a web page with code in it |
| `iif.ex` | Lets you write `iif(test, a, b)`, which gives one of two values |
| `make40.ex` | Changes programs for Euphoria 3 so that they run in Euphoria 4 |

[eu.cfg]: ../configuration.md
[ifdef]: ../language/ifdef.md
