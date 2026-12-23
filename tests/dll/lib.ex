-- Routines for a DLL or shared library, which use.ex calls. Whole numbers and
-- addresses go to and fro; text and lists are in memory that both can read.
include std/machine.e

sequence kept = {}
export function add_up(integer a, integer b)
	return a + b
end function
export function keep(atom text)
	kept = append(kept, peek_string(text))
	return length(kept)
end function
export function give_back(atom room)
	-- writes what was kept, joined, and forgets it
	sequence all = ""
	for i = 1 to length(kept) do
		all &= kept[i]
	end for
	kept = {}
	poke(room, all & 0)
	return length(all)
end function
export function scale(atom numbers, integer n)
	-- arithmetic on whole sequences of fractions, which are stored compactly
	sequence s = repeat(0, n)
	for i = 1 to n do
		s[i] = peek4s(numbers + 4 * (i - 1)) + 0.5
	end for
	s = s * 2 + 0.25
	s = s * 4
	poke4(numbers, s)
	integer total = 0  -- (an atom may hold a whole number as a fraction, which cannot be passed)
	for i = 1 to n do
		total += s[i]
	end for
	return total
end function
