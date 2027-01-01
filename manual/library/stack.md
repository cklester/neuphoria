<!-- Made from include/std/stack.e by source/make_library.neu: change the comments there -->
# Stacks

```euphoria
include std/stack.e
```

Its namespace is `stack`.

(c) Copyright - See License.txt

- [Constants](#constants)
- [Stack types](#stack-types)
- [Types](#types): [`stack`](#stack)
- [Routines](#routines): [`new`](#new), [`is_empty`](#is_empty), [`size`](#size), [`at`](#at), [`push`](#push), [`top`](#top), [`last`](#last), [`pop`](#pop), [`peek_top`](#peek_top), [`peek_end`](#peek_end), [`swap`](#swap), [`dup`](#dup), [`set`](#set), [`clear`](#clear)

## Constants

## Stack types

| Name | Meaning |
| --- | --- |
| `FIFO` | FIFO: like people standing in line: first item in is first item out |
| `FILO` | FILO: like for a stack of plates  : first item in is last item out |

## Types

### stack

```euphoria
type stack(object obj_p)
```

A stack is a sequence of objects with some internal data.

## Routines

### new

```euphoria
function new(integer typ = FILO)
```

Creates a new stack.

**Parameters:**

- `stack_type`: an integer, defining the semantics of the stack. The
  default is `FILO`.

**Returns:** An empty **stack**, note that the variable storing the stack must
not be an integer.  The resources allocated for the stack will
be automatically cleaned up if the reference count of the returned value drops
to zero, or if passed in a call to [`delete`].

There are two sorts of stacks, designated by the types `FIFO` and `FILO`:

- A `FIFO` stack is one where the first item to be pushed is popped first.
  People standing in queue form a `FIFO` stack.
- A `FILO` stack is one where the item pushed last is popped first.
  A column of coins is of the `FILO` kind.

**See also:** [`is_empty`]

### is_empty

```euphoria
function is_empty(stack sk)
```

Determines whether a stack is empty.

**Parameters:**

- `sk`: the stack being queried.

**Returns:** An integer, 1 if the stack is empty, else 0.

**See also:** [`size`]

### size

```euphoria
function size(stack sk)
```

Returns how many elements a stack has.

**Parameters:**

- `sk`: the stack being queried.

**Returns:** An integer, the number of elements in `sk`.

### at

```euphoria
function at(stack sk, integer idx = 1)
```

Fetches a value from the stack without removing it from the stack.

**Parameters:**

- `sk`: the stack being queried
- `idx`: an integer, the place to inspect. The default is 1 (top item).

**Returns:** An object, the `idx`-th item of the stack.

**Errors:** If the supplied value of `idx` does not correspond to an existing element,
an error occurs.

- For `FIFO` stacks (queues), the top item is the oldest item in the stack.
- For `FILO` stacks, the top item is the newest item in the stack.

`idx` can be less than 1, in which case it refers relative to the end item.
Thus, 0 stands for the end element.

**Example 1:**

```euphoria
stack sk = new(FILO)

push(sk, 5)
push(sk, "abc")
push(sk, 2.3)

at(sk, 0)  --> 5
at(sk, -1) --> "abc"
at(sk, 1)  --> 2.3
at(sk, 2)  --> "abc"
```

**Example 2:**

```euphoria
stack sk = new(FIFO)

push(sk, 5)
push(sk, "abc")
push(sk, 2.3)
at(sk, 0)  --> 2.3
at(sk, -1) --> "abc"
at(sk, 1)  --> 5
at(sk, 2)  --> "abc"
```

**See also:** [`size`], [`top`], [`peek_top`], [`peek_end`]

### push

```euphoria
procedure push(stack sk, object value)
```

Adds something to a stack.

**Parameters:**

- `sk`: the stack to augment
- `value`: an object, the value to push.

`value` appears at the end of `FIFO` stacks and the top of `FILO` stacks.
The size of the stack increases by one.

**Example 1:**

```euphoria
stack sk = new(FIFO)

push(sk,5)
push(sk,"abc")
push(sk, 2.3)
top(sk)  --> 5
last(sk) --> 2.3
```

**Example 2:**

```euphoria
stack sk = new(FILO)

push(sk,5)
push(sk,"abc")
push(sk, 2.3)
top(sk)  --> 2.3
last(sk) --> 5
```

**See also:** [`pop`], [`top`]

### top

```euphoria
function top(stack sk)
```

Retrieve the top element on a stack.

**Parameters:**

- `sk`: the stack to inspect.

**Returns:** An object, the top element on a stack.

This call is equivalent to `at(sk,1)`.

**Example 1:**

```euphoria
stack sk = new(FILO)

push(sk, 5)
push(sk, "abc")
push(sk, 2.3)

top(sk) --> 2.3
```

**Example 2:**

```euphoria
stack sk = new(FIFO)

push(sk, 5)
push(sk, "abc")
push(sk, 2.3)

top(sk) --> 5
```

**See also:** [`at`], [`pop`], [`peek_top`], [`last`]

### last

```euphoria
function last(stack sk)
```

Retrieves the end element on a stack.

**Parameters:**

- `sk`: the stack to inspect.

**Returns:** An object, the end element on a stack.

This call is equivalent to `at(sk,0)`.

**Example 1:**

```euphoria
stack sk = new(FILO)

push(sk,5)
push(sk,"abc")
push(sk, 2.3)

last(sk) --> 5
```

**Example 2:**

```euphoria
stack sk = new(FIFO)

push(sk,5)
push(sk,"abc")
push(sk, 2.3)

last(sk) --> 2.3
```

**See also:** [`at`], [`pop`], [`peek_end`], [`top`]

### pop

```euphoria
function pop(stack sk, integer idx = 1)
```

Removes an object from a stack.

**Parameters:**

- `sk`: the stack to pop
- `idx`: integer. The n-th item to pick from the stack. The default is 1.

**Returns:** An **item**, from the stack, which is also removed from the stack.

**Errors:**

- If the stack is empty, an error occurs.
- If the `idx` is greater than the number of items in the stack, an error occurs.

- For `FIFO` stacks (queues), the top item is the oldest item in the stack.
- For `FILO` stacks, the top item is the newest item in the stack.

When `idx` is omitted the 'top' of the stack is removed and returned.
When `idx` is supplied, it represents the n-th item from the top to be
removed and returned. Thus an `idx` of `2` returns the 2nd item from the
top, a value of `3` returns the 3rd item from the top, and so on.

**Example 1:**

```euphoria
stack sk = new(FIFO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
? size(sk) -- 3
? pop(sk) -- 1
? size(sk) -- 2
? pop(sk) -- 2
? size(sk) -- 1
? pop(sk) -- 3
? size(sk) -- 0
? pop(sk) -- *error*
```

**Example 2:**

```euphoria
stack sk = new(FILO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
? size(sk) -- 3
? pop(sk) -- 3
? size(sk) -- 2
? pop(sk) -- 2
? size(sk) -- 1
? pop(sk) -- 1
? size(sk) -- 0
? pop(sk) -- *error*
```

**Example 3:**

```euphoria
stack sk = new(FILO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
push(sk, 4)
-- stack contains {1,2,3,4} (oldest to newest)
? size(sk) -- 4
? pop(sk, 2) -- Pluck out the 2nd newest item .. 3
? size(sk) -- 3
-- stack now contains {1,2,4}
```

**Example 4:**

```euphoria
stack sk = new(FIFO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
push(sk, 4)
-- stack contains {1,2,3,4} (oldest to newest)
? size(sk) -- 4
? pop(sk, 2) -- Pluck out the 2nd oldest item .. 2
? size(sk) -- 3
-- stack now contains {1,3,4}
```

**See also:** [`push`], [`top`], [`is_empty`]

### peek_top

```euphoria
function peek_top(stack sk, integer idx = 1)
```

Gets an object, relative to the top, from a stack.

**Parameters:**

- `sk`: the stack to get from.
- `idx`: integer. The n-th item to get from the stack. The default is 1.

**Returns:** An **item**, from the stack, which is **not** removed from the stack.

**Errors:**

- If the stack is empty, an error occurs.
- If the `idx` is greater than the number of items in the stack, an error occurs.

This is identical to [`pop`] except that it does not remove the item.

- For `FIFO` stacks (queues), the top item is the oldest item in the stack.
- For `FILO` stacks, the top item is the newest item in the stack.

When `idx` is omitted the 'top' of the stack is returned.
When `idx` is supplied, it represents the n-th item from the top to be
returned. Thus an `idx` of `2` returns the 2nd item from the
top, a value of `3` returns the 3rd item from the top, and so on.

**Example 1:**

```euphoria
stack sk = new(FIFO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
? peek_top(sk) -- 1
? peek_top(sk,2) -- 2
? peek_top(sk,3) -- 3
? peek_top(sk,4) -- *error*
? peek_top(sk, size(sk)) -- 3 (end item)
```

**Example 2:**

```euphoria
stack sk = new(FILO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
? peek_top(sk) -- 3
? peek_top(sk,2) -- 2
? peek_top(sk,3) -- 1
? peek_top(sk,4) -- *error*
? peek_top(sk, size(sk)) -- 1 (end item)
```

**See also:** [`pop`], [`top`], [`is_empty`], [`size`], [`peek_end`]

### peek_end

```euphoria
function peek_end(stack sk, integer idx = 1)
```

Gets an object, relative to the end, from a stack.

**Parameters:**

- `sk`: the stack to get from.
- `idx`: integer. The n-th item from the end to get from the stack. The default is 1.

**Returns:** An **item**, from the stack, which is **not** removed from the stack.

**Errors:**

- If the stack is empty, an error occurs.
- If the `idx` is greater than the number of items in the stack, an error occurs.

- For `FIFO` stacks (queues), the end item is the newest item in the stack.
- For `FILO` stacks, the end item is the oldest item in the stack.

When `idx` is omitted the 'end' of the stack is returned.
When `idx` is supplied, it represents the n-th item from the end to be
returned. Thus an `idx` of `2` returns the 2nd item from the
end, a value of `3` returns the 3rd item from the end, and so on.

**Example 1:**

```euphoria
stack sk = new(FIFO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
? peek_end(sk) -- 3
? peek_end(sk,2) -- 2
? peek_end(sk,3) -- 1
? peek_end(sk,4) -- *error*
? peek_end(sk, size(sk)) -- 3 (top item)
```

**Example 2:**

```euphoria
stack sk = new(FILO)
push(sk, 1)
push(sk, 2)
push(sk, 3)
? peek_end(sk) -- 1
? peek_end(sk,2) -- 2
? peek_end(sk,3) -- 3
? peek_end(sk,4) -- *error*
? peek_end(sk, size(sk)) -- 3 (top item)
```

**See also:** [`pop`], [`top`], [`is_empty`], [`size`], [`peek_top`]

### swap

```euphoria
procedure swap(stack sk)
```

Swaps the top two elements of a stack.

**Parameters:**

- `sk`: the stack to swap.

**Returns:** A **copy**, of the original **stack**, with the top two elements swapped.

- For `FIFO` stacks (queues), the top item is the oldest item in the stack.
- For `FILO` stacks, the top item is the newest item in the stack.

**Errors:** If the stack has less than two elements, an error occurs.

**Example 1:**

```euphoria
stack sk = new(FILO)

push(sk, 5)
push(sk, "abc")
push(sk, 2.3)
push(sk, "")

? peek_top(sk, 1) --> ""
? peek_top(sk, 2) --> 2.3

swap(sk)

? peek_top(sk, 1) --> 2.3
? peek_top(sk, 2) --> ""
```

**Example 2:**

```euphoria
stack sk = new(FIFO)

push(sk, 5)
push(sk, "abc")
push(sk, 2.3)
push(sk, "")

peek_top(sk, 1) --> 5
peek_top(sk, 2) --> "abc"

swap(sk)

peek_top(sk, 1) --> "abc"
peek_top(sk, 2) --> 5
```

### dup

```euphoria
procedure dup(stack sk)
```

Repeats the top element of a stack.

**Parameters:**

- `sk`: the stack.

- For `FIFO` stacks (queues), the top item is the oldest item in the stack.
- For `FILO` stacks, the top item is the newest item in the stack.

Side Effect:
The value of `top` is pushed onto the stack, thus
the stack size grows by one.

**Errors:** If the stack has no elements, an error occurs.

**Example 1:**

```euphoria
stack sk = new(FILO)

push(sk,5)
push(sk,"abc")
push(sk, "")

dup(sk)

peek_top(sk,1) --> ""
peek_top(sk,2) --> "abc"
size(sk)       --> 3

dup(sk)

peek_top(sk,1) --> ""
peek_top(sk,2) --> ""
peek_top(sk,3) --> "abc"
size(sk)       --> 4
```

**Example 1:**

```euphoria
stack sk = new(FIFO)

push(sk, 5)
push(sk, "abc")
push(sk, "")

dup(sk)

peek_top(sk, 1) --> 5
peek_top(sk, 2) --> "abc"
size(sk)        --> 3

dup(sk)

peek_top(sk, 1) --> 5
peek_top(sk, 2) --> 5
peek_top(sk, 3) --> "abc"
size(sk)        --> 4
```

### set

```euphoria
procedure set(stack sk, object val, integer idx = 1)
```

Updates a value on the stack.

**Parameters:**

- `sk`: the stack being queried
- `val`: an object, the value to place on the stack
- `idx`: an integer, the place to inspect. The default is 1 (the top item)

**Errors:** If the supplied value of `idx` does not correspond to an existing element, an error occurs.

- For `FIFO` stacks (queues), the top item is the oldest item in the stack.
- For `FILO` stacks, the top item is the newest item in the stack.

`idx` can be less than one, in which case it refers to an element relative
to the end of the stack. Thus  `0` stands for the end element.

**See also:** [`size`], [`top`]

### clear

```euphoria
procedure clear(stack sk)
```

Wipes out a stack.

**Parameters:**

- `sk`: the stack to clear.

Side Effect:
The stack contents is emptied.

**See also:** [`new`], [`is_empty`]

[`at`]: #at
[`delete`]: machine.md#delete
[`is_empty`]: #is_empty
[`last`]: #last
[`new`]: #new
[`peek_end`]: #peek_end
[`peek_top`]: #peek_top
[`pop`]: #pop
[`push`]: #push
[`size`]: #size
[`top`]: #top
