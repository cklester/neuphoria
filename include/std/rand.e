--****
-- # Random numbers
--
-- ```
-- ? rand(6)                            -- such as 4
-- ? rand_range(18, 24)                 -- such as 21
-- ? sample({"Ann", "Bo", "Cy"}, 2)     -- such as {"Cy", "Ann"}
-- if chance(25) then
--     puts(1, "It rains.\n")           -- such as once in four times
-- end if
-- ```
--
-- They are different each time the program runs, unless it calls [`set_rand`].
--
-- For keys and passwords there are [other routines](#numbers-nobody-can-guess).
--
-- ## Numbers
namespace random
include std/seqops.e

include std/error.e
include std/types.e

--****
-- Built-in: function rand(object maximum)
--
-- Gives a whole number from 1 to a maximum.
--
-- Parameters:
-- - `maximum`: the largest number that can come, at least 1. It can also be a sequence
--
-- Returns:
-- The number. For a sequence, one for each element.
--
-- Nothing above 4_294_967_295 comes. For larger numbers use [`rand_range`].
--
-- Example:
-- ```
-- ? rand(6)                -- such as 4
-- ? rand({10, 20, 30})     -- such as {5, 17, 23}
-- ```
--
-- See Also:
-- [`rand_range`], [`rnd`], [`set_rand`]

constant M_RANDOM_BYTES = 129

-- the range of two calls to rand(#40000000)
constant WIDE_RANGE = #40000000 * #40000000

--**
-- Gives a number between two others.
--
-- Parameters:
-- - `lo`, `hi`: the smallest and the largest number that can come
--
-- Returns:
-- A whole number if both are whole, and otherwise a number with a fraction.
--
-- Example:
-- ```
-- ? rand_range(18, 24)       -- such as 21
-- ? rand_range(-1.5, 1.5)    -- such as 0.3182061234
-- ```
--
-- See Also:
-- [`rand`], [`rnd`]

public function rand_range(atom lo, atom hi)
	atom size, whole, number

	if lo > hi then
		atom temp = hi
		hi = lo
		lo = temp
	end if

	if lo != floor(lo) or hi != floor(hi) then
		return lo + rnd() * (hi - lo)
	end if

	size = hi - lo + 1
	if size <= #40000000 then
		return lo - 1 + rand(size)
	elsif size > WIDE_RANGE then
		return lo + floor(rnd() * (size - 1))
	end if

	-- More than rand() can do at once. What is left over after the last whole
	-- multiple of the size is not used: it would make some numbers more likely.
	whole = WIDE_RANGE - remainder(WIDE_RANGE, size)
	number = whole
	while number >= whole do
		number = (rand(#40000000) - 1) * #40000000 + rand(#40000000) - 1
	end while
	return lo + remainder(number, size)
end function

constant M_SET_RAND = 35,
         M_GET_RAND = 98

--**
-- Gives a number with a fraction from 0 to 1. Both can come.
--
-- Returns:
-- The number. All are equally likely.
--
-- Example:
-- ```
-- ? rnd()     -- such as 0.6277338201
-- ```
--
-- See Also:
-- [`rnd_1`], [`rand_range`]

public function rnd()
	atom a,b,r

	 a = rand(#FFFFFFFF)
	 if a = 1 then return 0 end if
	 b = rand(#FFFFFFFF)
	 if b = 1 then return 0 end if

	 if a > b then
	 	r = b / a
	 else
	 	r = a / b
	 end if
	 
	 return r
end function

--**
-- Gives a number with a fraction from 0 to less than 1.
--
-- Returns:
-- The number.
--
-- Example:
-- ```
-- ? floor(rnd_1() * 10)     -- such as 7, and never 10
-- ```
--
-- See Also:
-- [`rnd`], [`rand`]

public function rnd_1()
	atom r
	
	while r >= 1.0 with entry do
	entry
		r = rnd()
	end while	 
	return r
end function

--**
-- Sets where the random numbers start, so that the same ones come again.
--
-- Parameters:
-- - `seed`: a number, a text, or what [`get_rand`] returned. With `""`, nobody knows what comes next
--
-- Use it to find a mistake in a program that works with random numbers, or to play the same game
-- again.
--
-- Example:
-- ```
-- set_rand(12345)
-- sequence first = rand({10, 100, 1000})
-- set_rand(12345)
-- ? equal(first, rand({10, 100, 1000}))     -- 1
-- set_rand("")
-- ```
--
-- See Also:
-- [`get_rand`], [`rand`]

public procedure set_rand(object seed)
-- A given value of seed will cause the same series of
-- random numbers to be generated from the rand() function
	machine_proc(M_SET_RAND, seed)
end procedure

--**
-- Gives the place where the random numbers are now.
--
-- Returns:
-- A sequence of two numbers, for [`set_rand`].
--
-- Example:
-- ```
-- sequence place = get_rand()
-- integer a = rand(1000)
-- set_rand(place)
-- ? rand(1000) = a     -- 1
-- ```
--
-- See Also:
-- [`set_rand`]

public function get_rand()
-- Get the generator's current seed values.
	return machine_func(M_GET_RAND, {})
end function

--****
-- ## Numbers nobody can guess
--
-- [`rand`] and the routines made with it are for games and simulations. They are fast,
-- but someone who sees a few of the numbers can work out the next. For a secret, use
-- these: the numbers are the operating system's own, made for this purpose.

--**
-- Gives random bytes that nobody can guess.
--
-- Parameters:
-- - `how_many`: how many, from 0 to 268_435_456
--
-- Returns:
-- A sequence of that many numbers from 0 to 255.
--
-- [`set_rand`] has no effect on them. If the system has none to give, which should not happen, the
-- program stops with an error.
--
-- Example:
-- ```
-- sequence key = random_bytes(32)
-- ```
--
-- See Also:
-- [`random_token`], [`rand`]

public function random_bytes(integer how_many)
	return machine_func(M_RANDOM_BYTES, how_many)
end function

constant TOKEN_LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

--**
-- Gives a random text that nobody can guess: for a login cookie, a link to set a new password, or a
-- key for a program.
--
-- Parameters:
-- - `size`: how many letters, at least 22. The usual 43 have as many possibilities as 32 bytes
--
-- Returns:
-- A text of letters, digits, `-` and `_`. It can go in an address, a cookie or a file name as it
-- is.
--
-- If you keep tokens in a database, keep their [`sha256`] there, and look for that. Then
-- someone who sees the database cannot log in with what is in it. For passwords that is
-- not enough: see [`hash_password`].
--
-- Example:
-- ```
-- ? random_token()     -- such as "q3Zr0aXx7-kV1mZC2oW9cBf_uT5yHdPj8nLsEiGvRQA"
-- ```
--
-- See Also:
-- [`random_bytes`], [`hash_password`], [`sha256`]

public function random_token(integer size = 43)
	if size < 22 then
		crash("random_token: %d letters are too few to be safe. Use at least 22.", {size})
	end if
	sequence token = random_bytes(size)
	for i = 1 to size do
		-- 64 letters, so each of them is as likely as the others
		token[i] = TOKEN_LETTERS[and_bits(token[i], 63) + 1]
	end for
	return token
end function

--****
-- ## Chances and choices

--**
-- Tells if something happens that has a given chance.
--
-- Parameters:
-- - `my_limit`: how likely it is
-- - `top_limit`: what `my_limit` is a part of. 100 is for percent
--
-- Returns:
-- 1 if it happens, 0 if not.
--
-- Example:
-- ```
-- if chance(65) then
--     puts(1, "Today is sunny.\n")
-- elsif chance(1, 3) then
--     puts(1, "Today it rains.\n")     -- on one of three days that are not sunny
-- end if
-- ```
--
-- See Also:
-- [`roll`], [`rnd`]
public function chance(atom my_limit, atom top_limit = 100)
	return (rnd_1() * top_limit) <= my_limit
end function


--**
-- Throws a die, and tells if the result is one that you want.
--
-- Parameters:
-- - `desired`: the side that you want, or a sequence of them
-- - `sides`: how many sides the die has, at least 2
--
-- Returns:
-- The side that came, if it is one of those, and 0 if not.
--
-- For a throw where every side counts, use `rand(6)`.
--
-- Example:
-- ```
-- ? roll({5, 6})                   -- such as 5, and 0 in four of six times
-- ? roll(1, 2)                     -- such as 1: a coin
-- ```
--
-- See Also:
-- [`chance`], [`rand`]
public function roll(object desired, integer sides = 6)
	integer rolled
	
	if sides < 2 then
		return 0
	end if
	if atom(desired) then
		desired = {desired}
	end if
	
	rolled =  rand(sides)
	if find(rolled, desired) then
		return rolled
	else
		return 0
	end if
end function

--**
-- Takes some elements of a sequence, by chance.
--
-- Parameters:
-- - `population`: the sequence. It can be a text
-- - `sample_size`: how many elements to take
-- - `sampling_method`: 0 to take each only once, 1 to take each only once and return the others
--   too, -1 to put each back, so that it can come again
--
-- Returns:
-- The elements that were taken. With 1 it is `{taken, the others}`, and the others are in their old
-- order.
--
-- Without putting back, no more come than there are. So this mixes a sequence:
-- `sample(cards, length(cards))`.
--
-- Example:
-- ```
-- ? sample("abcdefgh", 3)          -- such as "fbh"
-- ? sample("abcdefgh", 3, 1)       -- such as {"cae", "bdfgh"}
-- ? sample("ab", 6, -1)            -- such as "babbab"
-- ```
--
-- Each of four players gets five cards:
--
-- ```
-- sequence deck = {}, hands = {}
-- for suit = 1 to 4 do
--     for card = 1 to 13 do
--         deck = append(deck, {suit, card})
--     end for
-- end for
-- for player = 1 to 4 do
--     sequence dealt = sample(deck, 5, 1)
--     hands = append(hands, dealt[1])
--     deck = dealt[2]
-- end for
-- ? length(deck)     -- 32
-- ```
--
-- See Also:
-- [`rand`], [`roll`]
public function sample(sequence population, integer sample_size, integer sampling_method = 0)
	sequence lResult
	integer choice, left = length(population)

	if sample_size < 1 then
		-- An empty sample requested.
		if sampling_method > 0 then
			return {{}, population}
		else
			return {}
		end if
	end if

	if left = 0 or (sampling_method >= 0 and sample_size >= left) then
		sample_size = left
	end if

	lResult = repeat(0, sample_size)
	if sampling_method > 0 then
		-- choose places, so that the ones not chosen can be returned in order
		sequence places = repeat(0, left)
		for i = 1 to left do
			places[i] = i
		end for
		for i = 1 to sample_size do
			choice = rand(left)
			lResult[i] = population[places[choice]]
			places[choice] = places[left]
			left -= 1
		end for
		places = seqops:sort_elements(places[1 .. left], 1)
		for i = 1 to left do
			-- (a place is never before i)
			population[i] = population[places[i]]
		end for
		return {seqops:like(lResult, population), population[1 .. left]}
	end if

	for i = 1 to sample_size do
		choice = rand(left)
		lResult[i] = population[choice]
		if sampling_method = 0 then
			-- not to be chosen again
			population[choice] = population[left]
			left -= 1
		end if
	end for
	return seqops:like(lResult, population)
end function
