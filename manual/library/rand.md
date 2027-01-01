<!-- Made from include/std/rand.e by source/make_library.neu: change the comments there -->
# Random numbers

```euphoria
include std/rand.e
```

Its namespace is `random`.

```euphoria
? rand(6)                            -- such as 4
? rand_range(18, 24)                 -- such as 21
? sample({"Ann", "Bo", "Cy"}, 2)     -- such as {"Cy", "Ann"}
if chance(25) then
    puts(1, "It rains.\n")           -- such as once in four times
end if
```

They are different each time the program runs, unless it calls [`set_rand`].

For keys and passwords there are [other routines](#numbers-nobody-can-guess).

- [Numbers](#numbers): [`rand`](#rand), [`rand_range`](#rand_range), [`rnd`](#rnd), [`rnd_1`](#rnd_1), [`set_rand`](#set_rand), [`get_rand`](#get_rand)
- [Numbers nobody can guess](#numbers-nobody-can-guess): [`random_bytes`](#random_bytes), [`random_token`](#random_token)
- [Chances and choices](#chances-and-choices): [`chance`](#chance), [`roll`](#roll), [`sample`](#sample)

## Numbers

### rand

```euphoria
function rand(object maximum)
```

Gives a whole number from 1 to a maximum.

**Parameters:**

- `maximum`: the largest number that can come, at least 1. It can also be a sequence

**Returns:** The number. For a sequence, one for each element.

Nothing above 4_294_967_295 comes. For larger numbers use [`rand_range`].

**Example:**

```euphoria
? rand(6)                -- such as 4
? rand({10, 20, 30})     -- such as {5, 17, 23}
```

**See also:** [`rand_range`], [`rnd`], [`set_rand`]

### rand_range

```euphoria
function rand_range(atom lo, atom hi)
```

Gives a number between two others.

**Parameters:**

- `lo`, `hi`: the smallest and the largest number that can come

**Returns:** A whole number if both are whole, and otherwise a number with a fraction.

**Example:**

```euphoria
? rand_range(18, 24)       -- such as 21
? rand_range(-1.5, 1.5)    -- such as 0.3182061234
```

**See also:** [`rand`], [`rnd`]

### rnd

```euphoria
function rnd()
```

Gives a number with a fraction from 0 to 1. Both can come.

**Returns:** The number. All are equally likely.

**Example:**

```euphoria
? rnd()     -- such as 0.6277338201
```

**See also:** [`rnd_1`], [`rand_range`]

### rnd_1

```euphoria
function rnd_1()
```

Gives a number with a fraction from 0 to less than 1.

**Returns:** The number.

**Example:**

```euphoria
? floor(rnd_1() * 10)     -- such as 7, and never 10
```

**See also:** [`rnd`], [`rand`]

### set_rand

```euphoria
procedure set_rand(object seed)
```

Sets where the random numbers start, so that the same ones come again.

**Parameters:**

- `seed`: a number, a text, or what [`get_rand`] returned. With `""`, nobody knows what comes next

Use it to find a mistake in a program that works with random numbers, or to play the same game
again.

**Example:**

```euphoria
set_rand(12345)
sequence first = rand({10, 100, 1000})
set_rand(12345)
? equal(first, rand({10, 100, 1000}))     -- 1
set_rand("")
```

**See also:** [`get_rand`], [`rand`]

### get_rand

```euphoria
function get_rand()
```

Gives the place where the random numbers are now.

**Returns:** A sequence of two numbers, for [`set_rand`].

**Example:**

```euphoria
sequence place = get_rand()
integer a = rand(1000)
set_rand(place)
? rand(1000) = a     -- 1
```

**See also:** [`set_rand`]

## Numbers nobody can guess

[`rand`] and the routines made with it are for games and simulations. They are fast,
but someone who sees a few of the numbers can work out the next. For a secret, use
these: the numbers are the operating system's own, made for this purpose.

### random_bytes

```euphoria
function random_bytes(integer how_many)
```

Gives random bytes that nobody can guess.

**Parameters:**

- `how_many`: how many, from 0 to 268_435_456

**Returns:** A sequence of that many numbers from 0 to 255.

[`set_rand`] has no effect on them. If the system has none to give, which should not happen, the
program stops with an error.

**Example:**

```euphoria
sequence key = random_bytes(32)
```

**See also:** [`random_token`], [`rand`]

### random_token

```euphoria
function random_token(integer size = 43)
```

Gives a random text that nobody can guess: for a login cookie, a link to set a new password, or a
key for a program.

**Parameters:**

- `size`: how many letters, at least 22. The usual 43 have as many possibilities as 32 bytes

**Returns:** A text of letters, digits, `-` and `_`. It can go in an address, a cookie or a file name as it
is.

If you keep tokens in a database, keep their [`sha256`] there, and look for that. Then
someone who sees the database cannot log in with what is in it. For passwords that is
not enough: see [`hash_password`].

**Example:**

```euphoria
? random_token()     -- such as "q3Zr0aXx7-kV1mZC2oW9cBf_uT5yHdPj8nLsEiGvRQA"
```

**See also:** [`random_bytes`], [`hash_password`], [`sha256`]

## Chances and choices

### chance

```euphoria
function chance(atom my_limit, atom top_limit = 100)
```

Tells if something happens that has a given chance.

**Parameters:**

- `my_limit`: how likely it is
- `top_limit`: what `my_limit` is a part of. 100 is for percent

**Returns:** 1 if it happens, 0 if not.

**Example:**

```euphoria
if chance(65) then
    puts(1, "Today is sunny.\n")
elsif chance(1, 3) then
    puts(1, "Today it rains.\n")     -- on one of three days that are not sunny
end if
```

**See also:** [`roll`], [`rnd`]

### roll

```euphoria
function roll(object desired, integer sides = 6)
```

Throws a die, and tells if the result is one that you want.

**Parameters:**

- `desired`: the side that you want, or a sequence of them
- `sides`: how many sides the die has, at least 2

**Returns:** The side that came, if it is one of those, and 0 if not.

For a throw where every side counts, use `rand(6)`.

**Example:**

```euphoria
? roll({5, 6})                   -- such as 5, and 0 in four of six times
? roll(1, 2)                     -- such as 1: a coin
```

**See also:** [`chance`], [`rand`]

### sample

```euphoria
function sample(sequence population, integer sample_size, integer sampling_method = 0)
```

Takes some elements of a sequence, by chance.

**Parameters:**

- `population`: the sequence. It can be a text
- `sample_size`: how many elements to take
- `sampling_method`: 0 to take each only once, 1 to take each only once and return the others
  too, -1 to put each back, so that it can come again

**Returns:** The elements that were taken. With 1 it is `{taken, the others}`, and the others are in their old
order.

Without putting back, no more come than there are. So this mixes a sequence:
`sample(cards, length(cards))`.

**Example:**

```euphoria
? sample("abcdefgh", 3)          -- such as "fbh"
? sample("abcdefgh", 3, 1)       -- such as {"cae", "bdfgh"}
? sample("ab", 6, -1)            -- such as "babbab"
```

Each of four players gets five cards:

```euphoria
sequence deck = {}, hands = {}
for suit = 1 to 4 do
    for card = 1 to 13 do
        deck = append(deck, {suit, card})
    end for
end for
for player = 1 to 4 do
    sequence dealt = sample(deck, 5, 1)
    hands = append(hands, dealt[1])
    deck = dealt[2]
end for
? length(deck)     -- 32
```

**See also:** [`rand`], [`roll`]

[`chance`]: #chance
[`get_rand`]: #get_rand
[`hash_password`]: password.md#hash_password
[`rand_range`]: #rand_range
[`rand`]: #rand
[`random_bytes`]: #random_bytes
[`random_token`]: #random_token
[`rnd_1`]: #rnd_1
[`rnd`]: #rnd
[`roll`]: #roll
[`set_rand`]: #set_rand
[`sha256`]: hash.md#sha256
