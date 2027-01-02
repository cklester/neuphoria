--****
-- # Stacks
--
-- A list that you put items on, and take them off again. There are two kinds:
--
-- | Kind | Like | The **top** is |
-- | --- | --- | --- |
-- | `FILO` | a stack of plates | the newest item |
-- | `FIFO` | people in a queue | the oldest item |
--
-- [`pop`] always takes the top. The other side is the **end**.
--
-- ```
-- include std/stack.e as stack
--
-- atom jobs = stack:new(FIFO)
-- push(jobs, "wash")
-- push(jobs, "dry")
--
-- while not is_empty(jobs) do
--     puts(1, pop(jobs) & "\n")         -- wash, then dry
-- end while
-- ```
--
-- All who have the stack see its changes, as it is not copied when you hand it to a routine. It is gone
-- when nobody has it any more. Keep it in an `atom` or `object`, not in an `integer`.
--
-- A sequence does for a short list: `&=`, [`append`] and [`remove`].

namespace stack

include std/error.e
include std/eumem.e

--****
-- ## Kinds


public constant
	--** FIFO: like people standing in line: first item in is first item out
	FIFO = 1,
	--** FILO: like for a stack of plates  : first item in is last item out
	FILO = 2

--****
-- ## The type

enum type_tag, stack_type, data
constant type_is_stack = "Eu:StdStack"

--**
-- A stack from [`new`].

public type stack(object obj_p)
	if not eumem:valid(obj_p, "") then return 0 end if

	object o = eumem:ram_space[obj_p]
	if not sequence(o) then return 0 end if
	if length(o) != data then return 0 end if
	if not equal(o[type_tag], type_is_stack) then return 0 end if
	if not find(o[stack_type], { FIFO, FILO }) then return 0 end if
	if not sequence(o[data]) then return 0 end if

	return 1
end type

--****
-- ## Routines

--**
-- Makes an empty stack.
--
-- Parameters:
-- - `typ`: `FILO` or `FIFO`
--
-- Returns:
-- An atom, the stack.
--
-- See Also:
-- [`push`], [`pop`]

public function new(integer typ = FILO)
	if not find(typ, {FIFO, FILO}) then
		error:crash("stack:new: the kind is %d, neither FIFO nor FILO", typ)
	end if
	atom new_stack = eumem:malloc()

	eumem:ram_space[new_stack] = { type_is_stack, typ, {} }

	return new_stack
end function


--**
-- Tells whether there is nothing on a stack.
--
-- Parameters:
-- - `sk`: the stack
--
-- Returns:
-- 1 if it is empty, or 0.
--
-- See Also:
-- [`size`]

public function is_empty(stack sk)
	return length(eumem:ram_space[sk][data]) = 0
end function

--**
-- Returns how many items a stack has.
--
-- Parameters:
-- - `sk`: the stack
--
-- See Also:
-- [`is_empty`]

public function size(stack sk)
	return length(eumem:ram_space[sk][data])
end function

--**
-- Gives an item, which stays on the stack.
--
-- Parameters:
-- - `sk`: the stack
-- - `idx`: which one: 1 is the top, 2 the one after it. 0 is the end, -1 the one before it.
--
-- Returns:
-- An object, the item.
--
-- Errors:
-- It is an error if there is no such item.
--
-- Example:
-- ```
-- atom sk = new(FILO)
-- push(sk, 5)
-- push(sk, "abc")
-- push(sk, 2.3)
--
-- ? at(sk, 1)       -- 2.3
-- ? at(sk, 2)       -- "abc"
-- ? at(sk, 0)       -- 5
-- ```
--
-- See Also:
-- [`set`], [`top`], [`last`]

public function at(stack sk, integer idx = 1)
	sequence o = eumem:ram_space[sk][data]
	integer oidx = idx

	if idx <= 0 then
		-- number from end
		idx = 1 - idx
	else
		idx = length(o) - idx + 1
	end if
	
	if idx < 1 or idx > length(o) then
		error:crash("stack index (%d) out of bounds for at()", oidx)
	end if

	return o[idx]
end function

-- The list has to be the only one there is while it is changed, or all of it is copied.
-- So these take it out of the stack, and put_items() puts it back.
function take_items(stack sk)
	sequence whole = eumem:ram_space[sk], items
	eumem:ram_space[sk] = 0
	items = whole[data]
	whole[data] = {}
	eumem:ram_space[sk] = whole
	return items
end function

procedure put_items(stack sk, sequence items)
	eumem:ram_space[sk][data] = items
end procedure

--**
-- Puts an item on a stack.
--
-- Parameters:
-- - `sk`: the stack
-- - `value`: the item, any object
--
-- Comments:
-- In a `FILO` stack it is the top, in a `FIFO` stack the end.
--
-- See Also:
-- [`pop`]

public procedure push(stack sk, object value)
	sequence items
	-- Type checking ensures type is either FIFO or FILO
	integer kind = eumem:ram_space[sk][stack_type]
	items = take_items(sk)
	if kind = FIFO then
		items = prepend(items, value)
	else
		items = append(items, value)
	end if
	put_items(sk, items)
end procedure

--**
-- Gives the top, which stays on the stack: what [`pop`] would take.
--
-- Parameters:
-- - `sk`: the stack
--
-- Returns:
-- An object, the item.
--
-- Errors:
-- It is an error if the stack is empty.
--
-- Example:
-- ```
-- atom plates = new(FILO), queue = new(FIFO)
-- for i = 1 to 3 do
--     push(plates, i)
--     push(queue, i)
-- end for
-- ? top(plates)      -- 3
-- ? top(queue)       -- 1
-- ```
--
-- See Also:
-- [`last`], [`at`], [`pop`]

public function top(stack sk)
	if length(eumem:ram_space[sk][data]) = 0 then
		error:crash("stack is empty so there is no top()", {})
	end if

	return eumem:ram_space[sk][data][$]
end function

--**
-- Gives the end, which stays on the stack.
--
-- Parameters:
-- - `sk`: the stack
--
-- Returns:
-- An object, the item.
--
-- Errors:
-- It is an error if the stack is empty.
--
-- See Also:
-- [`top`], [`at`]

public function last(stack sk)
	if length(eumem:ram_space[sk][data]) = 0 then
		error:crash("stack is empty so there is no last()", {})
	end if

	return eumem:ram_space[sk][data][1]
end function

--**
-- Takes an item off a stack.
--
-- Parameters:
-- - `sk`: the stack
-- - `idx`: which one: 1 is the top, 2 the one after it
--
-- Returns:
-- An object, the item.
--
-- Errors:
-- It is an error if there is no such item.
--
-- Example:
-- ```
-- atom sk = new(FILO)
-- for i = 1 to 4 do
--     push(sk, i)
-- end for
-- ? pop(sk)          -- 4
-- ? pop(sk, 2)       -- 2
-- ? size(sk)         -- 2
-- ```
--
-- See Also:
-- [`push`], [`top`], [`is_empty`]

public function pop(stack sk, integer idx = 1)
	sequence t
	
	t = eumem:ram_space[sk][data]
	if idx < 1 or idx > length(t) then
		if length(t) = 0 then
			error:crash("stack is empty, cannot pop")
		else
			error:crash("stack idx (%d) out of bounds in pop()", {idx})
		end if
	end if
	idx = length(t) - idx + 1

	object top_obj = t[idx]
	t = {}
	sequence items = take_items(sk)
	items = remove(items, idx)
	put_items(sk, items)
	return top_obj
end function

--**
-- Gives an item, counted from the top. It stays on the stack.
--
-- Parameters:
-- - `sk`: the stack
-- - `idx`: which one: 1 is the top, 2 the one after it
--
-- Returns:
-- An object, the item.
--
-- Errors:
-- It is an error if there is no such item.
--
-- See Also:
-- [`peek_end`], [`at`]

public function peek_top(stack sk, integer idx = 1)
	sequence t
	
	t = eumem:ram_space[sk][data]
	if idx < 1 or idx > length(t) then
		if length(t) = 0 then
			error:crash("stack is empty, cannot peek_top")
		else
			error:crash("stack idx (%d) out of bounds in peek_top()", {idx})
		end if
	end if
	idx = length(t) - idx + 1

	object top_obj = t[idx]
	return top_obj
end function

--**
-- Gives an item, counted from the end. It stays on the stack.
--
-- Parameters:
-- - `sk`: the stack
-- - `idx`: which one: 1 is the end, 2 the one before it
--
-- Returns:
-- An object, the item.
--
-- Errors:
-- It is an error if there is no such item.
--
-- See Also:
-- [`peek_top`], [`at`]

public function peek_end(stack sk, integer idx = 1)
	sequence t
	
	t = eumem:ram_space[sk][data]
	if idx < 1 or idx > length(t) then
		if length(t) = 0 then
			error:crash("stack is empty, cannot peek_end")
		else
			error:crash("stack idx (%d) out of bounds in peek_end()", {idx})
		end if
	end if

	object top_obj = t[idx]
	return top_obj
end function

--**
-- Swaps the top and the item after it.
--
-- Parameters:
-- - `sk`: the stack
--
-- Errors:
-- It is an error if the stack has fewer than two items.
--
-- See Also:
-- [`dup`]

public procedure swap(stack sk)
	sequence t
	
	t = eumem:ram_space[sk][data]
	if length(t) < 2 then
		error:crash("swap() needs at least 2 items in the stack", {})
	end if

	object tmp = t[$]
	t[$] = t[$-1]
	t[$-1] = tmp
	eumem:ram_space[sk][data] = t
end procedure

--**
-- Puts the top on the stack a second time, so that the first two are equal.
--
-- Parameters:
-- - `sk`: the stack
--
-- Errors:
-- It is an error if the stack is empty.
--
-- See Also:
-- [`swap`]

public procedure dup(stack sk)
	sequence t
	
	t = eumem:ram_space[sk][data]
	if length(t) = 0 then
		error:crash("dup() needs at least one item in the stack", {})
	end if

	eumem:ram_space[sk][data] = append(t, t[$])
end procedure

--**
-- Changes an item.
--
-- Parameters:
-- - `sk`: the stack
-- - `val`: the new item, any object
-- - `idx`: which one: 1 is the top, 2 the one after it. 0 is the end, -1 the one before it.
--
-- Errors:
-- It is an error if there is no such item.
--
-- See Also:
-- [`at`]

public procedure set(stack sk, object val, integer idx = 1)
	sequence o = eumem:ram_space[sk][data]
	integer oidx = idx

	if idx <= 0 then
		-- number from end
		idx = 1 - idx
	else
		idx = length(o) - idx + 1
	end if
	
	if idx < 1 or idx > length(o) then
		error:crash("stack index (%d) out of bounds for set()", oidx)
	end if
	
	eumem:ram_space[sk][data][idx] = val
end procedure

--**
-- Takes all items off a stack.
--
-- Parameters:
-- - `sk`: the stack
--
-- See Also:
-- [`is_empty`]

public procedure clear(stack sk)
	eumem:ram_space[sk][data] = {}
end procedure
