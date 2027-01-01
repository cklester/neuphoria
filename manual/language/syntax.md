# Formal syntax

This is the whole grammar in short form, for those who write tools or want to know exactly. To learn the language, start with [Values].

| Here | Means |
| --- | --- |
| `'if'` | this word or sign |
| `name` | see the rule with this name |
| `[ x ]` | `x` can be left out |
| `{ x }` | `x` any number of times, also none |
| `x \| y` | `x` or `y` |
| `list(x)` | one or more `x`, with commas between them |

Blanks and line ends separate words and have no other meaning, except that an `include` ends with its line, and the words of an `ifdef` are on one line with the `then`.

## A program

```
program     = [ 'namespace' NAME ] { top_level }
top_level   = include | option | declaration | statement

include     = [ 'public' ] 'include' FILE [ 'as' NAME ]

option      = ( 'with' | 'without' ) ( 'type_check' | 'trace' | 'profile'
                                     | 'profile_time' [ NUMBER ] | 'batch'
                                     | 'inline' [ NUMBER ] | 'define' NAME | warning )
warning     = 'warning' [ 'save' | 'restore'
                        | [ '=' | '+=' | '&=' ] '{' [ list(warning_name) ] '}' ]
```

`namespace` can only be the first statement of a file.

## Declarations

```
declaration = [ scope ] ( variables | constants | enum | record )
            | [ 'deprecate' ] [ scope ] routine
scope       = 'export' | 'public' | 'global' | 'override'

variables   = type list( NAME [ '=' expression ] ) [ ',' '$' ]
constants   = 'constant' list( NAME '=' expression ) [ ',' '$' ]

enum        = 'enum' [ step ] enum_names
            | 'enum' 'type' NAME [ step ] enum_names 'end' 'type'
step        = 'by' [ '+' | '-' | '*' | '/' ] NUMBER
enum_names  = list( NAME [ '=' expression ] ) [ ',' '$' ]

record      = 'record' NAME variables { variables } 'end' 'record'

routine     = 'procedure' NAME parameters { statement } 'end' 'procedure'
            | 'function'  NAME parameters { statement } 'end' 'function'
            | 'type'      NAME '(' type NAME ')' { statement } 'end' 'type'
parameters  = '(' [ list( type NAME [ '=' expression ] ) ] ')'

type        = NAME | 'sequence' 'of' NAME
```

- `override` and `deprecate` only have an effect on routines.
- A `type` is a built-in one, one of your own, or a record. Only a record can follow `of`.
- A function and a type must return a value, and a procedure cannot.

## Statements

```
statement   = variables | assignment | call | print | return
            | if | switch | for | while | loop | try | ifdef
            | leave | label | goto

assignment  = place ( '=' | '+=' | '-=' | '*=' | '/=' | '%=' | '&=' ) expression
            | '{' list( NAME | '?' ) '}' '=' expression
place       = NAME { '[' expression ']' | '.' NAME } [ slice ]

print       = '?' expression
return      = 'return' [ expression ]

if          = 'if' expression [ label ] 'then' { statement }
              { 'elsif' expression 'then' { statement } }
              [ 'else' { statement } ]
              'end' 'if'

switch      = 'switch' expression [ ( 'with' | 'without' ) 'fallthru' ] [ label ] 'do'
              { 'case' list( case_value ) 'then' { statement | 'fallthru' } }
              [ 'case' 'else' { statement } ]
              'end' 'switch'
case_value  = [ '-' | '+' ] NUMBER | CHARACTER | TEXT | NAME

for         = 'for' counting [ label ] 'do' { statement } 'end' 'for'
counting    = NAME '=' expression 'to' expression [ 'by' expression ]
            | NAME [ ( ',' | '=>' ) NAME ] 'in' expression

while       = 'while' expression [ 'with' 'entry' ] [ label ] 'do' body 'end' 'while'
loop        = 'loop' [ 'with' 'entry' ] [ label ] 'do' body 'until' expression 'end' 'loop'
body        = { statement } [ 'entry' { statement } ]

try         = 'try' { statement }
              [ 'catch' NAME { statement } ]
              [ 'finally' { statement } ]
              'end' 'try'

leave       = ( 'break' | 'exit' | 'continue' | 'retry' ) [ TEXT | NUMBER ]
label       = 'label' TEXT
goto        = 'goto' TEXT

ifdef       = 'ifdef' words 'then' { any }
              { 'elsifdef' words 'then' { any } }
              [ 'elsedef' { any } ]
              'end' 'ifdef'
words       = [ 'not' ] NAME { ( 'and' | 'or' ) [ 'not' ] NAME }
```

- `any` is whatever may stand in the place of the `ifdef`: in a routine a statement, and outside of routines also a declaration, an `include` or an option.
- A `switch` needs a `case` with a value before `case else`.
- A `try` has a `catch`, a `finally` or both.
- `entry` and `with entry` belong together.

## Expressions

The rules at the top are for the operators that go last:

```
expression  = comparison { ( 'and' | 'or' | 'xor' ) comparison }
comparison  = joined { ( '<' | '>' | '<=' | '>=' | '=' | '!=' | '==' ) joined }
joined      = sum { '&' sum }
sum         = product { ( '+' | '-' ) product }
product     = factor { ( '*' | '/' | '%' ) factor }
factor      = [ '-' | '+' | 'not' ] value

value       = simple { '[' expression ']' | '.' NAME | slice }
slice       = '[' [ expression ] '..' [ expression ] ']'
simple      = NUMBER | CHARACTER | TEXT | NAME | call | sequence | map | '$'
            | '(' expression ')'

sequence    = '{' [ list(expression) [ ',' '$' ] ] '}'
map         = '{' list( expression '=>' expression ) [ ',' '$' ] '}' | '{' '=>' '}'

call        = NAME '(' [ list(argument) ] ')'
argument    = expression | '?' | NAME '=>' expression
```

- `$` alone is the length of the sequence, and is only possible between `[` and `]`.
- Arguments with a name come after those without.
- `f(x)` calls a routine, or the routine that the variable `f` holds. What `f(x)` or `s[1]` gives cannot be called at once: put it in a variable first.

## Words and signs

```
NAME        = [ PLAIN ':' ] PLAIN            with a namespace only where a name is used
PLAIN       = ( LETTER | '_' ) { LETTER | DIGIT | '_' }

NUMBER      = digits [ '.' digits ] [ exponent ] | '.' digits [ exponent ]
            | '0b' digits | '0t' digits | '0d' digits | ( '0x' | '#' ) digits
exponent    = ( 'e' | 'E' ) [ '+' | '-' ] digits
CHARACTER   = "'" ( any character | escape ) "'"

TEXT        = '"' { any character | escape } '"'
            | '`' { any character } '`'
            | '"""' { any character } '"""'
            | '$"' { any character | escape | inserted } '"'
            | '$"""' { any character | inserted } '"""'
            | ( 'x"' | 'u"' | 'U"' | 'b"' ) { digit | '_' | blank } '"'
inserted    = '{' expression [ FORMAT ] '}'
escape      = '\' ( 'n' | 't' | 'r' | '\' | '"' | "'" | '0' | 'e' )
            | '\x' 2 digits | '\u' 4 digits | '\U' 8 digits | '\b' binary digits

FILE        = a path, in double quotes if there is a blank in it

comment     = '--' to the end of the line | '/*' { any character | comment } '*/'
```

- `LETTER` is `A` to `Z` and `a` to `z`. Names are different if one has a capital where the other has not.
- The digits are those of the base: for `#FF` also `A` to `F`, large or small. `_` can stand between digits.
- `FORMAT` starts with `%`, as in [printf].
- The [keywords] cannot be names.

[keywords]: keywords.md
[printf]: ../library/io.md#printf
[Values]: values.md
