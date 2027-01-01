<!-- Made from include/std/rand.e by source/make_library.neu: change the comments there -->
# Random numbers

```euphoria
include std/rand.e
```

Its namespace is `random`.

## rand

```euphoria
function rand(object maximum)
```

Returns a random integral value.

**Parameters:**

- `maximum`: an atom, a cap on the value to return.

**Returns:** An atom, from 1 to `maximum`.

- The minimum value of `maximum` is 1.
- The maximum value that can possibly be returned is `#FFFFFFFF` (`4_294_967_295`)
- This function may be applied to an atom or to all elements of a sequence.
- In order to get reproducible results from this function, you should call
  [`set_rand`] with a reproducible value prior.

**Example:**

```euphoria
s = rand({10, 20, 30})
-- s might be: {5, 17, 23} or {9, 3, 12} etc.
```

**See also:** [`set_rand`], [`ceil`]

## rand_range

```euphoria
function rand_range(atom lo, atom hi)
```

Returns a random integer from a specified inclusive integer range.

**Parameters:**

- `lo`: an atom, the lower bound of the range
- `hi`: an atom, the upper bound of the range.

**Returns:** An atom, randomly drawn between `lo` and `hi` inclusive. It is an integer
if both of them are.

This function may be applied to an atom or to all elements of a sequence.
In order to get reproducible results from this function, you should
call `set_rand` with a reproducible value prior.

**Example:**

```euphoria
s = rand_range(18, 24)
-- s could be any of: 18, 19, 20, 21, 22, 23 or 24
```

**See also:** [`rand`], [`set_rand`], [`rnd`]

## rnd

```euphoria
function rnd()
```

Returns a random floating point number in the range 0 to 1.

**Parameters:** None.

**Returns:** An atom, randomly drawn between 0.0 and 1.0 inclusive.

In order to get reproducible results from this function, you should
call `set_rand` with a reproducible value prior to calling this.

**Example:**

```euphoria
set_rand(1001)
s = rnd()
  -- s is 0.6277338201
```

**See also:** [`rand`], [`set_rand`], [`rand_range`]

## rnd_1

```euphoria
function rnd_1()
```

Returns a random floating point number in the range 0 to less than 1.

**Parameters:** None.

**Returns:** An atom, randomly drawn between 0.0 and a number less than 1.0

In order to get reproducible results from this function, you should
call `set_rand` with a reproducible value prior to calling this.

**Example:**

```euphoria
set_rand(1001)
s = rnd_1()
  -- s is 0.6277338201
```

**See also:** [`rand`], [`set_rand`], [`rand_range`]

## set_rand

```euphoria
procedure set_rand(object seed)
```

Resets the random number generator.

**Parameters:**

- `seed`: an object. The generator uses this initialize itself for the next
  random number generated. This can be a single integer or atom,
  or a sequence of two integers, or an empty sequence or any
  other sort of sequence.

- Starting from a `seed`, the values returned by `rand` are
  reproducible. This is useful for demos and stress tests based on random
  data. Normally the numbers returned by the `rand` function are totally
  unpredictable, and will be different each time you run your program.
  Sometimes however you may wish to repeat the same series of numbers,
  perhaps because you are trying to debug your program, or maybe you want
  the ability to generate the same output (for example random picture) for your
  user upon request.
- Internally there are actually two seed values.
  - When `set_rand` is called with a single integer or atom, the two
    internal seeds are derived from the parameter.
  - When `set_rand` is called with a sequence of exactly two integers or atoms
    the internal seeds are set to the parameter values.
  - When `set_rand` is called with an empty sequence, the internal seeds are
    set to random values and are unpredictable. This is how to reset the generator.
  - When `set_rand` is called with any other sequence, the internal seeds are
    set based on the length of the sequence and the hashed value of the sequence.
- Aside from an empty `seed` parameter, this sets the generator to a known state
  and the random numbers generated after come in a predicable order, though they still
  appear to be random.

**Example:**

```euphoria
 sequence s, t
s = repeat(0, 3)
t = s

set_rand(12345)
s[1] = rand(10)
s[2] = rand(100)
s[3] = rand(1000)

set_rand(12345)  -- same value for set_rand()
t[1] = rand(10)  -- same arguments to rand() as before
t[2] = rand(100)
t[3] = rand(1000)
-- at this point s and t will be identical
set_rand("") -- Reset the generator to an unknown seed.
t[1] = rand(10)  -- Could be anything now, no way to predict it.
```

**See also:** [`rand`]

## get_rand

```euphoria
function get_rand()
```

Retrieves the current values of the random generator's seeds.

**Returns:** a sequence. A 2-element sequence containing the values of the two internal seeds.

You can use this to save the current seed values so that you can later reset them
back to a known state.

**Example:**

```euphoria
 sequence seeds
 seeds = get_rand()
 some_func() -- Which might set the seeds to anything.
- set_rand(seeds) -- reset them back to whatever they were
                 -- before calling 'some_func()'.
```

**See also:** [`set_rand`]

- [Numbers nobody can guess](#numbers-nobody-can-guess): [`random_bytes`](#random_bytes), [`random_token`](#random_token)
- [Chances and choices](#chances-and-choices): [`chance`](#chance), [`roll`](#roll), [`sample`](#sample)

## Numbers nobody can guess

[`rand`] and the routines made with it are for games and simulations. They are fast,
but someone who sees a few of the numbers can work out the next. For a secret, use
these: the numbers are the operating system's own, made for this purpose.

### random_bytes

```euphoria
function random_bytes(integer how_many)
```

Returns random bytes that nobody can guess.

**Parameters:**

- `how_many`: an integer, how many bytes, from 0 to 268_435_456

**Returns:** A sequence of that many numbers from 0 to 255

[`set_rand`] has no effect on them, so they are never the same again. If the system
has none to give, which should not happen, the program stops with an error.

**Example:**

```euphoria
sequence key = random_bytes(32)
```

**See also:** [`random_token`], [`rand`]

### random_token

```euphoria
function random_token(integer size = 43)
```

Returns a random text that nobody can guess, for a login cookie, a link to set a new
password, or a key for a program.

**Parameters:**

- `size`: an integer, how many letters, at least 22. The default, 43, has as many
  possibilities as 32 bytes.

**Returns:** A sequence of letters, digits, `-` and `_`, which can go in an address, a
cookie or a file name as they are

If you keep tokens in a database, keep their [`sha256`] there, and look for that. Then
someone who sees the database cannot log in with what is in it. For passwords that is
not enough: see [`hash_password`].

**Example:**

```euphoria
sequence token = random_token()
-- such as "q3Zr0aXx7-kV1mZC2oW9cBf_uT5yHdPj8nLsEiGvRQA"
```

**See also:** [`random_bytes`], [`hash_password`], [`sha256`]

## Chances and choices

### chance

```euphoria
function chance(atom my_limit, atom top_limit = 100)
```

Simulates the probability of a desired outcome.

**Parameters:**

- `my_limit`: an atom. The desired chance of something happening.
- `top_limit`: an atom. The maximum chance of something happening. The
  default is 100.

**Returns:** an integer. 1 if the desired chance happened otherwise 0.

This simulates the chance of something happening. For example, if you
wnat something to happen with a probablity of 25 times out of 100 times then you code `chance(25)`
and if you want something to (most likely) occur 345 times out of 999 times, you code
`chance(345, 999)`.

**Example:**

```euphoria
-- 65% of the days are sunny, so ...
if chance(65) then
    puts(1, "Today will be a sunny day")
elsif chance(40) then
    -- And 40% of non-sunny days it will rain.
    puts(1, "It will rain today")
else
    puts(1, "Today will be a overcast day")
end if
```

**See also:** [`rnd`], [`roll`]

### roll

```euphoria
function roll(object desired, integer sides = 6)
```

Simulates the probability of a dice throw.

**Parameters:**

- `desired`: an object. One or more desired outcomes.
- `sides`: an integer. The number of sides on the dice. Default is 6.

**Returns:** an integer. 0 if none of the desired outcomes occured, otherwise
the face number that was rolled.

The minimum number of sides is two and there is no maximum.

**Example:**

```euphoria
res = roll(1, 2)
      --> Simulate a coin toss.
res = roll({1,6})
      --> Try for a 1 or a 6 from a standard die toss.
res = roll({1,2,3,4}, 20)
      --> Looking for any number under 5 from a 20-sided die.
```

**See also:** [`rnd`], [`chance`]

### sample

```euphoria
function sample(sequence population, integer sample_size, integer sampling_method = 0)
```

Selects a set of random samples from a population set.

**Parameters:**

- `population`: a sequence. The set of items from which to take a sample.
- `sample_size`: an integer. The number of samples to take.
- `sampling_method`: an integer.
  - When < 0, "with-replacement" method used.
  - When = 0, "without-replacement" method used and a single set of samples returned.
  - When > 0, "without-replacement" method used and a sequence containing the
    set of samples (chosen items) and the set unchosen items, is returned.

**Returns:** A sequence. When `sampling_method` less than or equal to 0 then this is
the set of samples, otherwise it returns a two-element sequence; the first
is the samples, and the second is the remainder of the population
(in the original order).

Selects a set of random samples from a population set. This can be done with either
the "with-replacement" or "without-replacement" methods. When using the "with-replacement"
method, after each sample is taken it is returned to the population set so that it
could possible be taken again. The "without-replacement" method does not return the sample so
these items can only ever be chosen once.

- If `sample_size` is less than `1` , an empty set is returned.
- When using "without-replacement" method, if `sample_size` is greater than
  or equal to the population count, the entire population set is returned,
  but in a random order.
- When using "with-replacement" method, if `sample_size` can be any positive
  integer, thus it is possible to return more samples than there are items in
  the population set as items can be chosen more than once.

**Example 1:**

```euphoria
-- without replacement

set_rand("example")
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 1)})
     --> "t"
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 5)})
     --> "flukq"
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", -1)})
     --> ""
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 26)})
     --> "kghrsxmjoeubaywlzftcpivqnd"
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 25)})
    --> "omntrqsbjguaikzywvxflpedc"
```

**Example 2:**

```euphoria
-- with replacement

set_rand("example")
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 1, -1)})
     --> "t"
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 5, -1)})
     --> "fzycn"
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", -1, -1)})
     --> ""
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 26, -1)})
     --> "keeamenuvvfyelqapucerghgfa"
printf(1, "%s\n", { sample("abcdefghijklmnopqrstuvwxyz", 45, -1)})
    --> "orwpsaxuwuyrbstqqwfkykujukuzkkuxvzvzniinnpnxm"
```

**Example 3:**

```euphoria
-- Deal 4 hands of 5 cards from a standard deck of cards.
sequence theDeck
sequence hands = {}
sequence rt
function new_deck(integer suits = 4, integer cards_per_suit = 13, integer wilds = 0)
    sequence nd = {}
    for i = 1 to suits do
        for j = 1 to cards_per_suit do
            nd = append(nd, {i,j})
        end for
    end for
 for i = 1 to wilds do
     nd = append(nd, {suits+1 , i})
 end for
    return nd
end function

theDeck = new_deck(4, 13, 2) -- Build the initial deck of cards
for i = 1 to 4 do
 -- Pick out 5 cards and also return the remaining cards.
    rt = sample(theDeck, 5, 1)
    theDeck = rt[2] -- replace the 'deck' with the remaining cards.
    hands = append(hands, rt[1])
end for
```

[`ceil`]: math.md#ceil
[`chance`]: #chance
[`hash_password`]: password.md#hash_password
[`rand_range`]: #rand_range
[`rand`]: #rand
[`random_bytes`]: #random_bytes
[`random_token`]: #random_token
[`rnd`]: #rnd
[`roll`]: #roll
[`set_rand`]: #set_rand
[`sha256`]: hash.md#sha256
