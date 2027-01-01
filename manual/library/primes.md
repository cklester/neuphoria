<!-- Made from include/std/primes.e by source/make_library.neu: change the comments there -->
# Prime numbers

```euphoria
include std/primes.e
```

Its namespace is `primes`.

```euphoria
? prime_list(20)       -- {2, 3, 5, 7, 11, 13, 17, 19}
? next_prime(1000)     -- 1009
```

The primes that [`prime_list`] and [`next_prime`] found are kept, so a second call is fast.

## Routines

### calc_primes

```euphoria
function calc_primes(integer approx_limit, atom time_limit_p = 10)
```

Gives the prime numbers up to a number, and one more, within a given time.

**Parameters:**

- `approx_limit`: the last prime is this number, or the first prime after it
- `time_limit_p`: how many seconds it may take. With -1 it can take as long as it needs

**Returns:** The primes, smallest first. If the time was over, the last one is less than `approx_limit`.

Other tasks get their turn while it works.

**Example:**

```euphoria
? calc_primes(30)     -- {2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31}
```

**See also:** [`prime_list`], [`next_prime`]

### next_prime

```euphoria
function next_prime(integer n, object fail_signal_p = -1, atom time_out_p = 1)
```

Gives a number if it is prime, and otherwise the first prime after it.

**Parameters:**

- `n`: the number
- `fail_signal_p`: what to return if `n` is less than 0, or if the time is over
- `time_out_p`: how many seconds it may take

**Returns:** The prime, or `fail_signal_p`.

**Example:**

```euphoria
? next_prime(997)            -- 997
? next_prime(998)            -- 1009
? next_prime(100_000_000)    -- 100000007
? next_prime(-5)             -- -1
```

To find out if a number is prime:

```euphoria
integer n = 91
? next_prime(n) = n          -- 0
```

**See also:** [`prime_list`]

### prime_list

```euphoria
function prime_list(integer top_prime_p = 0)
```

Gives the prime numbers up to a number.

**Parameters:**

- `top_prime_p`: the number. With 0, the result is all the primes that were found so far

**Returns:** The primes, smallest first. They end with `top_prime_p` itself if that is prime.

It takes as long as it needs: for ten million, about a second. [`calc_primes`] can stop after a
given time.

**Example:**

```euphoria
? prime_list(30)     -- {2, 3, 5, 7, 11, 13, 17, 19, 23, 29}
```

**See also:** [`next_prime`], [`calc_primes`]

[`calc_primes`]: #calc_primes
[`next_prime`]: #next_prime
[`prime_list`]: #prime_list
