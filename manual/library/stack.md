<!-- Made from include/std/stack.e by source/make_library.neu: change the comments there -->
# Stacks

```euphoria
include std/stack.e
```

Its namespace is `stack`.

A list that you put items on, and take them off again. There are two kinds:

| Kind | Like | The **top** is |
| --- | --- | --- |
| `FILO` | a stack of plates | the newest item |
| `FIFO` | people in a queue | the oldest item |

[`pop`] always takes the top. The other side is the **end**.

```euphoria
include std/stack.e as stack

atom jobs = stack:new(FIFO)
push(jobs, "wash")
push(jobs, "dry")

while not is_empty(jobs) do
    puts(1, pop(jobs) & "\n")         -- wash, then dry
end while
```

All who have the stack see its changes, as it is not copied when you hand it to a routine. It is gone
when nobody has it any more. Keep it in an `atom` or `object`, not in an `integer`.

A sequence does for a short list: `&=`, [`append`] and [`remove`].

- [Kinds](#kinds)
- [The type](#the-type): [`stack`](#stack)
- [Routines](#routines): [`new`](#new), [`is_empty`](#is_empty), [`size`](#size), [`at`](#at), [`push`](#push), [`top`](#top), [`last`](#last), [`pop`](#pop), [`peek_top`](#peek_top), [`peek_end`](#peek_end), [`swap`](#swap), [`dup`](#dup), [`set`](#set), [`clear`](#clear)

## Kinds

| Name | Meaning |
| --- | --- |
| `FIFO` | FIFO: like people standing in line: first item in is first item out |
| `FILO` | FILO: like for a stack of plates  : first item in is last item out |

## The type

### stack

```euphoria
type stack(object obj_p)
```

A stack from [`new`].

## Routines

### new

```euphoria
function new(integer typ = FILO)
```

Makes an empty stack.

**Parameters:**

- `typ`: `FILO` or `FIFO`

**Returns:** An atom, the stack.

**See also:** [`push`], [`pop`]

### is_empty

```euphoria
function is_empty(stack sk)
```

Tells whether there is nothing on a stack.

**Parameters:**

- `sk`: the stack

**Returns:** 1 if it is empty, or 0.

**See also:** [`size`]

### size

```euphoria
function size(stack sk)
```

Returns how many items a stack has.

**Parameters:**

- `sk`: the stack

**See also:** [`is_empty`]

### at

```euphoria
function at(stack sk, integer idx = 1)
```

Gives an item, which stays on the stack.

**Parameters:**

- `sk`: the stack
- `idx`: which one: 1 is the top, 2 the one after it. 0 is the end, -1 the one before it.

**Returns:** An object, the item.

**Errors:** It is an error if there is no such item.

**Example:**

```euphoria
atom sk = new(FILO)
push(sk, 5)
push(sk, "abc")
push(sk, 2.3)

? at(sk, 1)       -- 2.3
? at(sk, 2)       -- "abc"
? at(sk, 0)       -- 5
```

**See also:** [`set`], [`top`], [`last`]

### push

```euphoria
procedure push(stack sk, object value)
```

Puts an item on a stack.

**Parameters:**

- `sk`: the stack
- `value`: the item, any object

In a `FILO` stack it is the top, in a `FIFO` stack the end.

**See also:** [`pop`]

### top

```euphoria
function top(stack sk)
```

Gives the top, which stays on the stack: what [`pop`] would take.

**Parameters:**

- `sk`: the stack

**Returns:** An object, the item.

**Errors:** It is an error if the stack is empty.

**Example:**

```euphoria
atom plates = new(FILO), queue = new(FIFO)
for i = 1 to 3 do
    push(plates, i)
    push(queue, i)
end for
? top(plates)      -- 3
? top(queue)       -- 1
```

**See also:** [`last`], [`at`], [`pop`]

### last

```euphoria
function last(stack sk)
```

Gives the end, which stays on the stack.

**Parameters:**

- `sk`: the stack

**Returns:** An object, the item.

**Errors:** It is an error if the stack is empty.

**See also:** [`top`], [`at`]

### pop

```euphoria
function pop(stack sk, integer idx = 1)
```

Takes an item off a stack.

**Parameters:**

- `sk`: the stack
- `idx`: which one: 1 is the top, 2 the one after it

**Returns:** An object, the item.

**Errors:** It is an error if there is no such item.

**Example:**

```euphoria
atom sk = new(FILO)
for i = 1 to 4 do
    push(sk, i)
end for
? pop(sk)          -- 4
? pop(sk, 2)       -- 2
? size(sk)         -- 2
```

**See also:** [`push`], [`top`], [`is_empty`]

### peek_top

```euphoria
function peek_top(stack sk, integer idx = 1)
```

Gives an item, counted from the top. It stays on the stack.

**Parameters:**

- `sk`: the stack
- `idx`: which one: 1 is the top, 2 the one after it

**Returns:** An object, the item.

**Errors:** It is an error if there is no such item.

**See also:** [`peek_end`], [`at`]

### peek_end

```euphoria
function peek_end(stack sk, integer idx = 1)
```

Gives an item, counted from the end. It stays on the stack.

**Parameters:**

- `sk`: the stack
- `idx`: which one: 1 is the end, 2 the one before it

**Returns:** An object, the item.

**Errors:** It is an error if there is no such item.

**See also:** [`peek_top`], [`at`]

### swap

```euphoria
procedure swap(stack sk)
```

Swaps the top and the item after it.

**Parameters:**

- `sk`: the stack

**Errors:** It is an error if the stack has fewer than two items.

**See also:** [`dup`]

### dup

```euphoria
procedure dup(stack sk)
```

Puts the top on the stack a second time, so that the first two are equal.

**Parameters:**

- `sk`: the stack

**Errors:** It is an error if the stack is empty.

**See also:** [`swap`]

### set

```euphoria
procedure set(stack sk, object val, integer idx = 1)
```

Changes an item.

**Parameters:**

- `sk`: the stack
- `val`: the new item, any object
- `idx`: which one: 1 is the top, 2 the one after it. 0 is the end, -1 the one before it.

**Errors:** It is an error if there is no such item.

**See also:** [`at`]

### clear

```euphoria
procedure clear(stack sk)
```

Takes all items off a stack.

**Parameters:**

- `sk`: the stack

**See also:** [`is_empty`]

[`append`]: sequence.md#append
[`at`]: #at
[`dup`]: #dup
[`is_empty`]: #is_empty
[`last`]: #last
[`new`]: #new
[`peek_end`]: #peek_end
[`peek_top`]: #peek_top
[`pop`]: #pop
[`push`]: #push
[`remove`]: sequence.md#remove
[`set`]: #set
[`size`]: #size
[`swap`]: #swap
[`top`]: #top
