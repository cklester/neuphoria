# eutest: testing your code

A test is a small program that uses a part of yours, and compares what it gets with what it should get. `eutest` runs all your tests and tells which ones fail. So after each change you know at once whether something broke.

## Writing a test

Suppose that `words.e` has a function `first_word`. Then `t_words.e` can test it:

```euphoria
include std/unittest.e
include words.e

test_equal("the first of two", "hello", first_word("hello there"))
test_equal("only one", "hello", first_word("hello"))

test_report()
```

- The name of the file has to start with `t_` and end in `.e` or `.neu`.
- Each test has a name, which you see if it fails.
- `test_report()` comes last. It shows the result.

| Use | It passes if |
| --- | --- |
| `test_equal(name, expected, result)` | they are equal. For fractions, a tiny difference does not count |
| `test_not_equal(name, a, b)` | they differ |
| `test_true(name, result)` | the result is not 0 |
| `test_false(name, result)` | the result is 0 |
| `test_pass(name)`, `test_fail(name)` | always, never. For a place that the program should reach, or should not |

## Running the tests

`eutest` is in the `bin` folder of Neuphoria, or in `source` if you have the source code. Start it in the folder of your tests:

```
neu C:/neuphoria/bin/eutest.ex
```

It runs each test file, and ends with a summary:

```
interpreting t_words.e:
FAILURE: t_words.e program died with status 1

Test results summary:
    FAIL: t_words.e
Files (run: 1) (failed: 1) (0% success)
```

What went wrong is just above that:

```
  failed: only one, expected: "hello" but got: "hell"
  2 tests run, 1 passed, 1 failed, 50% success
```

For some of the tests only, name their files: `neu eutest.ex t_words.e`.

If all tests pass, `eutest` itself ends with 0, and otherwise with 1. So a script can go on or stop.

## Switches

They come after `eutest.ex`.

| Switch | What it does |
| --- | --- |
| `-all` | Shows the tests that pass too |
| `-trans` | Runs each test a second time, made into a program with `neuc` |
| `-i folder` | Adds a folder with include files |
| `-d word` | Defines a word for `ifdef` in the tests. Without it they have `UNITTEST`, and `EC` if they are made with `neuc` |
| `-eui path`, `-euc path` | Uses this `neu` or `neuc`. Without it, the one that runs `eutest` |
| `-log` | Writes the results to `unittest.log` too |
| `-process-log` | Runs nothing, but makes a report from that file. With `-html` it is a web page, and `-html-file name` says where it goes |
| `-retest` | After a run with `-log`: runs those again that failed |
| `-verbose` | Shows the commands that it uses |

`neu eutest.ex -h` lists all of them.

## Testing that a program stops

Sometimes the right thing is an error. Then name the file `t_c_something.e`. That test passes if the program stops with the right message.

To know the right message, `eutest` needs a copy of it. Look at the error once, and if it is as it should be, let `eutest` keep it:

```
neu -d REC eutest.ex t_c_wrong.e
```

`-d REC` has to come before `eutest.ex`. This run still counts as failed. It puts the message into `t_c_wrong.d/WINDOWS/control.err`, or `UNIX` instead of `WINDOWS`. From then on the test passes as long as the message stays the same.

If the message is the same on every system, move the file to `t_c_wrong.d/control.err`.

To test for an error in the middle of other tests, use [try][errors]:

```euphoria
integer stopped = 0
try
    first_word(5)
catch e
    stopped = 1
end try
test_true("a number is not a text", stopped)
```

## Which lines are tested

Neuphoria can count how often each line runs, and so show what your tests miss:

```
neu eutest.ex -coverage words.e -coverage-erase -coverage-pp "neu C:/neuphoria/bin/eucoverage.ex"
```

This makes a folder `eutest-cvg`. Open its `index.html` in a browser. It lists the files, those with the most untested lines first. In each file, green lines ran, and red ones never did.

| Switch | What it does |
| --- | --- |
| `-coverage path` | Counts the lines of this file, or of all in this folder. Can be used more than once |
| `-coverage-erase` | Starts again from 0. Without it, the numbers are added to those of the last time |
| `-coverage-db file` | Keeps the numbers in this file, not in `eutest-cvg.edb` |
| `-coverage-exclude pattern` | Leaves out files that fit this [regular expression][regex] |
| `-coverage-pp command` | Runs this at the end, to make the report |

You can also do it without `eutest`. `neu` has the same switches, but for the last one:

```
neu -coverage words.e -coverage-db count.edb my_program.neu
neu C:/neuphoria/bin/eucoverage.ex count.edb
```

`eucoverage.ex` takes several such files and adds them up. With `-o folder` the report goes elsewhere, and `-md file` also writes a short summary in Markdown.

[errors]: ../language/errors.md
[regex]: ../library/regex.md#regex
