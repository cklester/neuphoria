--****
-- # Values shared by reference
--
-- If you give a sequence to a routine, the routine can change only its own copy. With this file,
-- you keep the sequence in one place, and pass around its number. Everybody who has the number sees
-- the same sequence, and can change it. The maps and stacks of the library work this way.
--
-- ```
-- include std/eumem.e
--
-- procedure add_point(atom player)
--     ram_space[player][2] += 1
-- end procedure
--
-- atom ann = malloc({"Ann", 0})
-- add_point(ann)
-- add_point(ann)
-- ? ram_space[ann]     -- {"Ann",2}
-- ```
--
-- This is not the memory of `std/machine.e`, and C cannot use it. Both files have a `free`: write
-- `eumem:free` if your program includes both.

namespace eumem


--**
-- All the values that are shared. `ram_space[n]` is the one with the number `n`, to read and to
-- change.
export sequence ram_space = {}


procedure cleanup_ram_space( object rs )
	ram_space = {}
end procedure

integer ram_free_list = 0
integer free_rid

--**
-- Gets a place for a value.
--
-- Parameters:
-- - `mem_struct_p`: the value to put there, a sequence. With a number, it is a sequence of that
--   many zeros. The default is `{0}`.
-- - `cleanup_p`: 1, the default, to free the place when nothing uses its number any more. With 0,
--   call [`free`](#free).
--
-- Returns:
-- An **atom**, the number of the place in [`ram_space`].
--
-- Comments:
-- Keep the number in an `atom` or an `object`, not in an `integer`: that would never free the
-- place.

export function malloc(object mem_struct_p = 1, integer cleanup_p = 1)
	integer temp_

	if atom(mem_struct_p) then
		mem_struct_p = repeat(0, mem_struct_p)
	end if
	if ram_free_list = 0 then
		ram_space = append(ram_space, mem_struct_p)
		if cleanup_p then
			return delete_routine( length(ram_space), free_rid )
		else
			return length(ram_space)
		end if
	end if
	
	temp_ = ram_free_list
	ram_free_list = ram_space[temp_]
	ram_space[temp_] = mem_struct_p

	if cleanup_p then
		return delete_routine( temp_, free_rid )
	else
		return temp_
	end if
end function

--**
-- Frees a place from [`malloc`], so that it can be used for another value.
--
-- Parameters:
-- - `mem_p`: the number of the place
--
-- Comments:
-- Use this only if `cleanup_p` was 0. Otherwise use [`delete`], or let it happen by itself.

export procedure free(atom mem_p)
	if object( ram_space ) then
		if mem_p < 1 then return end if
		if mem_p > length(ram_space) then return end if

		mem_p = floor(mem_p)
		-- What was there goes away at the very end, as that may free other blocks,
		-- such as the maps in a map, and so change ram_free_list.
		object contents = ram_space[mem_p]
		ram_space[mem_p] = ram_free_list
		ram_free_list = mem_p
	end if
end procedure
free_rid = routine_id("free")

--**
-- Tells whether a number is that of a place with a sequence of the right length.
--
-- Parameters:
-- - `mem_p`: the number
-- - `mem_struct_p`: the length. With a sequence, only the number is checked, not what is there.
--
-- Returns:
-- An **integer**, 1 or 0.
--
-- Example:
-- ```
-- atom a = malloc({10, 20, 30})
-- ? valid(a, 3)       -- 1
-- ? valid(a, 4)       -- 0
-- ? valid(999, 3)     -- 0
-- ```

export function valid(object mem_p, object mem_struct_p = 1)
	if not integer(mem_p) then return 0 end if
	if mem_p < 1 then return 0 end if
	if mem_p > length(ram_space) then return 0 end if
	
	if sequence(mem_struct_p) then return 1 end if
	
	if atom(ram_space[mem_p]) then 
		if mem_struct_p >= 0 then
			return 0
		end if

		return 1
	end if

	if length(ram_space[mem_p]) != mem_struct_p then
		return 0
	end if

	return 1
end function
