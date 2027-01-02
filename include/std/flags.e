--****
-- # Flags
--
-- Names for the bits in a number. C libraries often put several yes-or-no settings into one number, such
-- as 1 for reading and 2 for writing, so that 3 is both. [`or_bits`] puts them together, and [`and_bits`]
-- looks for one of them.
--
-- ## Routines

namespace flags

include std/map.e

object one_bit_numbers = map:new()

map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0000_0000_0001, 1)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0000_0000_0010, 2)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0000_0000_0100, 3)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0000_0000_1000, 4)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0000_0001_0000, 5)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0000_0010_0000, 6)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0000_0100_0000, 7)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0000_1000_0000, 8)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0001_0000_0000, 9)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0010_0000_0000, 10)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_0100_0000_0000, 11)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0000_1000_0000_0000, 12)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0001_0000_0000_0000, 13)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0010_0000_0000_0000, 14)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_0100_0000_0000_0000, 15)
map:put(one_bit_numbers, 0b0000_0000_0000_0000_1000_0000_0000_0000, 16)
map:put(one_bit_numbers, 0b0000_0000_0000_0001_0000_0000_0000_0000, 17)
map:put(one_bit_numbers, 0b0000_0000_0000_0010_0000_0000_0000_0000, 18)
map:put(one_bit_numbers, 0b0000_0000_0000_0100_0000_0000_0000_0000, 19)
map:put(one_bit_numbers, 0b0000_0000_0000_1000_0000_0000_0000_0000, 20)
map:put(one_bit_numbers, 0b0000_0000_0001_0000_0000_0000_0000_0000, 21)
map:put(one_bit_numbers, 0b0000_0000_0010_0000_0000_0000_0000_0000, 22)
map:put(one_bit_numbers, 0b0000_0000_0100_0000_0000_0000_0000_0000, 23)
map:put(one_bit_numbers, 0b0000_0000_1000_0000_0000_0000_0000_0000, 24)
map:put(one_bit_numbers, 0b0000_0001_0000_0000_0000_0000_0000_0000, 25)
map:put(one_bit_numbers, 0b0000_0010_0000_0000_0000_0000_0000_0000, 26)
map:put(one_bit_numbers, 0b0000_0100_0000_0000_0000_0000_0000_0000, 27)
map:put(one_bit_numbers, 0b0000_1000_0000_0000_0000_0000_0000_0000, 28)
map:put(one_bit_numbers, 0b0001_0000_0000_0000_0000_0000_0000_0000, 29)
map:put(one_bit_numbers, 0b0010_0000_0000_0000_0000_0000_0000_0000, 30)
map:put(one_bit_numbers, 0b0100_0000_0000_0000_0000_0000_0000_0000, 31)
map:put(one_bit_numbers, 0b1000_0000_0000_0000_0000_0000_0000_0000, 32)

--****
-- ## Routines

--**
-- Tells which bit of a number is 1, if it is only one.
--
-- Parameters:
-- - `theValue`: any object
--
-- Returns:
-- The place of the bit, from 1 for the lowest to 32. Or 0 if there are none or several, or if it is not
-- such a number.
--
-- Example:
-- ```
-- ? which_bit(1)              -- 1
-- ? which_bit(4)              -- 3
-- ? which_bit(#80000000)      -- 32
-- ? which_bit(3)              -- 0
-- ? which_bit("one")          -- 0
-- ```

public function which_bit( object theValue )
	return map:get(one_bit_numbers, theValue, 0)
end function

--**
-- Gives the names of the flags in a number.
--
-- Parameters:
-- - `flag_bits`: the number, or a sequence of several
-- - `flag_names`: a sequence of `{number, name}`
-- - `expand_flags`: 0 to look for a name for the whole number, or 1 for a name for each of its bits
--
-- Returns:
-- A sequence of names. For a sequence of numbers, a sequence with the names of each.
--
-- Comments:
-- If there is no name at all, you get `{"?"}`. With `expand_flags`, bits without a name are left out if
-- others have one.
--
-- Example:
-- ```
-- constant RIGHTS = {{0, "none"}, {1, "read"}, {2, "write"}, {4, "run"}, {6, "change"}}
--
-- ? flags_to_string(6, RIGHTS)            -- {"change"}
-- ? flags_to_string(6, RIGHTS, 1)         -- {"write", "run"}
-- ? flags_to_string(3, RIGHTS)            -- {"?"}
-- ? flags_to_string({0, 1}, RIGHTS)       -- {{"none"}, {"read"}}
-- ```

public function flags_to_string(object flag_bits, sequence flag_names, integer expand_flags = 0 )
	-- s is a sequence of strings
    sequence s = {}
    if sequence(flag_bits) then
    	-- We have a list of flag values.
		for i = 1 to length(flag_bits) do
			-- N.B. Only one level of nesting is allowed.
			if not sequence(flag_bits[i]) then
				-- call recursively.
				flag_bits[i] = flags_to_string(flag_bits[i], flag_names, expand_flags)
			else
				-- By definition, this cannot be a flag value.
				flag_bits[i] = {"?"}
			end if
		end for
		s = flag_bits
	else
		integer has_one_bit
		
		-- See how many bits are set in this flag.
		has_one_bit = which_bit(flag_bits)
		for i = 1 to length(flag_names) do
			-- cache entry for performance.
			atom current_flag = flag_names[i][1]
			
			if flag_bits = 0 then
				-- Special case: no bits are set on therefore we must
				-- have an exact equality match.
				if current_flag = 0 then
					s = append(s,flag_names[i][2])
					exit
				end if
			elsif has_one_bit then
				-- Only one bit is set, so do a simple equality test.
				if current_flag = flag_bits then
					s = append(s,flag_names[i][2])
					exit
				end if
			elsif not expand_flags then
				-- We are not expanding the bits, so only need a simple equality test.
				if current_flag = flag_bits then
					s = append(s,flag_names[i][2])
					exit
				end if
			else
				-- Only look at entries that have a single bit set.
				if which_bit(current_flag) then
					-- Now see if the parameter has the same bit set.
					if and_bits( current_flag, flag_bits ) = current_flag then
						s = append(s,flag_names[i][2])
					end if
				end if
			end if
		end for
    end if
    
    -- If we didn't find anything, show that.
    if length(s) = 0 then
		s = append(s,"?")
    end if

    return s
end function
