<!-- Made from include/std/unittest.e by source/make_library.neu: change the comments there -->
# Unit tests

```euphoria
include std/unittest.e
```

Its namespace is `unittest`.

Compares what your routines give with what they should give. Put the tests of a file in a small
program of its own:

```euphoria
include std/unittest.e

test_equal("two words", {"one", "two"}, split("one two"))
test_equal("an empty text", {}, split(""))
test_true("7 is odd", remainder(7, 2))

test_report()
```

Run it with `neu`, or run all your tests at once with [eutest](../tools/eutest.md). That page also
shows how to write good tests, and how to test that a program stops with an error.

A test that passes shows nothing. One that fails tells what was wrong, and the others still run:

```text
  failed: an empty text, expected: {} but got: {""}
  3 tests run, 2 passed, 1 failed, 67% success
```

If an error stops the program, that counts as a failed test too, and you get the summary.

These switches come after the name of the test file:

| Switch | The same as |
| --- | --- |
| `-all` | `set_test_verbosity(TEST_SHOW_ALL)` |
| `-failed` | `set_test_verbosity(TEST_SHOW_FAILED_ONLY)` |
| `-wait` | `set_wait_on_summary(1)` |
| `-accumulate` | `set_accumulate_summary(1)` |
| `-log` | writes each result to `unittest.log`, for `eutest` |

- [How much to show](#how-much-to-show)
- [Settings](#settings): [`set_test_verbosity`](#set_test_verbosity), [`set_wait_on_summary`](#set_wait_on_summary), [`set_accumulate_summary`](#set_accumulate_summary), [`set_test_abort`](#set_test_abort)
- [The end](#the-end): [`test_report`](#test_report)
- [Tests](#tests): [`test_equal`](#test_equal), [`test_not_equal`](#test_not_equal), [`test_true`](#test_true), [`assert`](#assert), [`test_false`](#test_false), [`test_fail`](#test_fail), [`test_pass`](#test_pass)

## How much to show

For [`set_test_verbosity`].

| Name | Meaning |
| --- | --- |
| `TEST_QUIET` | nothing but the summary, if a test has failed |
| `TEST_SHOW_FAILED_ONLY` | the tests that fail, as at the start |
| `TEST_SHOW_ALL` | all tests, and always the summary |

## Settings

### set_test_verbosity

```euphoria
procedure set_test_verbosity(atom verbosity)
```

Says how much the tests show.

**Parameters:**

- `verbosity`: `TEST_QUIET`, `TEST_SHOW_FAILED_ONLY` or `TEST_SHOW_ALL`

**See also:** [`test_report`]

### set_wait_on_summary

```euphoria
procedure set_wait_on_summary(integer to_wait)
```

Says whether [`test_report`] waits for a key before the program ends. That helps if the program has
a window of its own, which closes then.

**Parameters:**

- `to_wait`: 1 to wait, or 0, as at the start

**See also:** [`test_report`]

### set_accumulate_summary

```euphoria
procedure set_accumulate_summary(integer accumulate)
```

Says whether [`test_report`] adds a line to the file `unittest.dat`.

**Parameters:**

- `accumulate`: 1 to do that, or 0, as at the start

The line is `{tests, failed, "file"}`, such as `{12,0,"t_words.e"}`.

### set_test_abort

```euphoria
function set_test_abort(integer abort_test)
```

Says whether the program stops at the first test that fails.

**Parameters:**

- `abort_test`: 1 to stop, or 0, as at the start, to go on

**Returns:** What was set before.

Then the program ends with the exit code 2, and without a summary.

## The end

### test_report

```euphoria
procedure test_report()
```

Shows how many tests have passed and failed, and **ends the program**. Call it after the last test.

It only shows something if a test has failed, or with `TEST_SHOW_ALL`. The program ends with the
exit code 1 if a test has failed, and otherwise with 0.

Everything that the tests show goes to the error output, number 2.

**See also:** [`set_test_verbosity`]

## Tests

### test_equal

```euphoria
procedure test_equal(sequence name, object expected, object outcome)
```

Passes if two values are equal.

**Parameters:**

- `name`: the name of the test, which is shown if it fails
- `expected`: what it should be
- `outcome`: what it is, mostly a call of the routine that you test

Calculations with fractions are seldom exact: `0.1 + 0.2` is not quite `0.3`. So a difference below
0.000000001 does not count, and for large numbers neither does one after the twelfth digit. This
holds for numbers inside sequences and maps too. Two whole numbers have to be exactly equal.

**Example:**

```euphoria
test_equal("half of 7", 3.5, 7 / 2)
test_equal("sum", 0.3, 0.1 + 0.2)
```

**See also:** [`test_not_equal`], [`test_true`]

### test_not_equal

```euphoria
procedure test_not_equal(sequence name, object a, object b)
```

Passes if two values are not equal. A difference that [`test_equal`] would not count is not enough.

**Parameters:**

- `name`: the name of the test
- `a`: what it should not be
- `b`: what it is

**See also:** [`test_equal`]

### test_true

```euphoria
procedure test_true(sequence name, object outcome)
```

Passes if a value is not 0.

**Parameters:**

- `name`: the name of the test
- `outcome`: the value. A sequence is not 0, even an empty one.

**Example:**

```euphoria
test_true("there is a letter", find('b', "abc"))
```

**See also:** [`test_false`], [`assert`]

### assert

```euphoria
procedure assert(object name, object outcome)
```

Passes if a value is not 0, as [`test_true`]. If it is 0, the program stops here with an error.

**Parameters:**

- `name`: the name of the test, which is also the message of the error
- `outcome`: the value

Use it where the tests after it make no sense if this one fails. The two can also be the other way
round: `assert(x > 0, "x is positive")`.

**See also:** [`test_true`]

### test_false

```euphoria
procedure test_false(sequence name, object outcome)
```

Passes if a value is 0.

**Parameters:**

- `name`: the name of the test
- `outcome`: the value

**See also:** [`test_true`]

### test_fail

```euphoria
procedure test_fail(sequence name)
```

Always fails. Put it where the program should not come.

**Parameters:**

- `name`: the name of the test

**Example:**

```euphoria
try
    ? 1 / 0
    test_fail("dividing by 0 is an error")
catch e
    test_pass("dividing by 0 is an error")
end try
```

**See also:** [`test_pass`]

### test_pass

```euphoria
procedure test_pass(sequence name)
```

Always passes. Put it where the program should come.

**Parameters:**

- `name`: the name of the test

**See also:** [`test_fail`]

[`assert`]: #assert
[`set_test_verbosity`]: #set_test_verbosity
[`test_equal`]: #test_equal
[`test_fail`]: #test_fail
[`test_false`]: #test_false
[`test_not_equal`]: #test_not_equal
[`test_pass`]: #test_pass
[`test_report`]: #test_report
[`test_true`]: #test_true
