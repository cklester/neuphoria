# Short-Circuit Evaluation

The right side of `and` or `or` is only worked out if the left side has not settled
the answer. For example,

```euphoria
if a < 0 and b > 0 then ...
```

If a < 0 is false, then Neuphoria will not bother to test if b is greater
than 0. It will know that the overall result is false regardless. Similarly,

```euphoria
if a < 0 or b > 0 then ...
```

if a < 0 is true, then Neuphoria will immediately decide that the result is true,
without testing the value of b, since the result of this test would be
irrelevant.

In general, whenever we have:

```euphoria
A and B
```

where A and B can be any two expressions, Euphoria will take a short-cut when A
is false and immediately make the overall result false, without even looking at
expression B.

Similarly, with:

```euphoria
A or B
```

when A is true, Euphoria will skip the evaluation of expression B, and declare
the result to be true.

If the expression B contains a call to a function, and that function has
possible **side-effects**, i.e. it might do more than just return a value,
you will get a compile-time warning. Older versions (pre-2.1) of Euphoria did
not use [short_circuit] evaluation, and it's possible that some old
code will no longer work correctly, although a search of the Euphoria
archives did not turn up any programs that depend on side-effects in
this way, but other Euphoria code might do so.

The expression, B, could contain something that would normally cause a run-time
error. If Euphoria skips the evaluation of B, the error will not be discovered.
For instance:

```euphoria
if x != 0 and 1/x > 10 then  -- divide by zero error avoided

while 1 or {1,2,3,4,5} do    -- illegal sequence result avoided
```

B could even contain uninitialized variables, out-of-bounds subscripts
etc.

This may look like sloppy coding, but in fact it often allows you to write
something in a simpler and more readable way. For instance:

```euphoria
if length(x) > 1 and x[2] = y then
```

Without short-circuiting, you would have a problem when x contains less than 2
items. With short-circuiting, the assignment to x[2] will only be done when x
has at least 2 items. Similarly:

```euphoria
-- find 'a' or 'A' in s
i = 1
while i <= length(s) and s[i] != 'a' and s[i] != 'A' do
     i += 1
end while
```

In this loop the variable i might eventually become greater than length(s).
Without short-circuit evaluation, a subscript out-of-bounds error will occur
when s[i] is evaluated on the final iteration. With short-circuiting, the loop
will terminate immediately when i <= length(s) becomes false. Euphoria will not
evaluate s[i] != 'a' and will not evaluate s[i] != 'A'. No subscript error will
occur.

This is so wherever `and` and `or` are used: in a condition, and also in an assignment,
an argument, a return statement and so on:

```euphoria
ok = length(x) > 1 and x[2] = y
return i > length(s) or s[i] = ' '
```

If the left side is a sequence it settles nothing, so the right side is worked out, and
the result is a sequence:

```euphoria
x = {0, 1} and 5     -- {0,1}
x = 1 and {0, 5}     -- {0,1}
x = 1 or {0, 5}      -- 1: the 1 has settled it
```

In Euphoria 4 both sides were always worked out outside of conditions. A program that
needs what a function on the right side does, and not only its value, must call that
function first. The warning `short_circuit` finds such places: see [with / without warning].

[short_circuit]: #short-circuit-evaluation
[with / without warning]: top-level.md#with--without-warning
