<!-- Made from include/std/utils.e by source/make_library.neu: change the comments there -->
# Choosing one of two values

```euphoria
include std/utils.e
```

Its namespace is `utils`.

## Routines

### iif

```euphoria
function iif(atom test, object ifTrue, object ifFalse)
```

Used to embed an 'if' test inside an expression. `iif` stands for inline if or
immediate if.

**Parameters:**

- `test`: an atom, the result of a boolean expression
- `ifTrue`: an object, returned if `test` is **non-zero**
- `ifFalse`: an object, returned if `test` is zero

**Returns:** An object. Either `ifTrue` or `ifFalse` is returned depending on
the value of `test`.

**Warning:** You must take care when using this function because just like all other
Neuphoria routines, this does not do any *lazy evaluation*.
All parameter expressions are evaluated **before**
the function is called, thus, it cannot be used when one of the
parameters could fail to evaluate correctly. For example, this is
an **improper** use of the `iif` statement:

```euphoria
first = iif(sequence(var), var[1], var)
```

The reason for this is that both `var[1]` and `var` will be evaluated.
Therefore if `var` happens to be an atom, the `var[1]` statement will fail.

In situations like this, it is better to use the *long* style.

```euphoria
if sequence(var) then
   first = var[1]
else
   first = var
end if
```

**Example:**

```euphoria
msg = sprintf("%s: %s", {
    iif(ErrType = 'E', "Fatal error", "Warning"),
    errortext
})
```

