# Keywords

These words belong to the language. They cannot be the name of a variable, routine or type:

|   |   |   |   |
| --- | --- | --- | --- |
| [`and`] | [`break`] | [`by`] | [`case`] |
| [`constant`] | [`continue`] | [`deprecate`] | [`do`] |
| [`else`] | [`elsedef`] | [`elsif`] | [`elsifdef`] |
| [`end`] | [`entry`] | [`enum`] | [`exit`] |
| [`export`] | [`fallthru`] | [`for`] | [`function`] |
| [`global`] | [`goto`] | [`if`] | [`ifdef`] |
| [`include`] | [`label`] | [`loop`] | [`not`] |
| [`or`] | [`override`] | [`procedure`] | [`public`] |
| [`retry`] | [`return`] | [`switch`] | [`then`] |
| [`to`] | [`type`] | [`until`] | [`while`] |
| [`with`] | [`without`] | [`xor`] |  |

Some other words mean something only in one place, and can be names everywhere else:
[`as`](include.md), [`catch`](errors.md), [`finally`](errors.md), [`in`](loops.md#for), [`namespace`](scope.md#a-file-that-names-itself), [`of`](records.md#lists-of-records),
[`record`](records.md) and [`try`](errors.md).

The names of built-in types and routines, such as `string` and `length`, are not keywords either. See [Built-in routines].

[Built-in routines]: builtins.md
[`and`]: expressions.md#and-or-not
[`break`]: branching.md#break
[`by`]: loops.md#counting
[`case`]: branching.md#switch
[`constant`]: variables.md#constants
[`continue`]: loops.md#leaving-a-loop
[`deprecate`]: routines.md#routines-that-should-not-be-used-any-more
[`do`]: loops.md
[`else`]: branching.md#if
[`elsedef`]: ifdef.md
[`elsif`]: branching.md#if
[`elsifdef`]: ifdef.md
[`end`]: syntax.md#statements
[`entry`]: loops.md#starting-in-the-middle
[`enum`]: variables.md#numbered-names-enum
[`exit`]: loops.md#leaving-a-loop
[`export`]: scope.md#names-from-another-file
[`fallthru`]: branching.md#going-on-into-the-next-case
[`for`]: loops.md#for
[`function`]: routines.md
[`global`]: scope.md#names-from-another-file
[`goto`]: branching.md#goto
[`if`]: branching.md#if
[`ifdef`]: ifdef.md
[`include`]: include.md
[`label`]: branching.md#labels
[`loop`]: loops.md#loop-until
[`not`]: expressions.md#and-or-not
[`or`]: expressions.md#and-or-not
[`override`]: scope.md#built-in-names
[`procedure`]: routines.md
[`public`]: scope.md#names-from-another-file
[`retry`]: loops.md#leaving-a-loop
[`return`]: routines.md#returning-a-value
[`switch`]: branching.md#switch
[`then`]: branching.md#if
[`to`]: loops.md#counting
[`type`]: types.md#types-of-your-own
[`until`]: loops.md#loop-until
[`while`]: loops.md#while
[`with`]: with.md
[`without`]: with.md
[`xor`]: expressions.md#and-or-not
