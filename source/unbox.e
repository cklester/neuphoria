-- (c) Copyright - See License.txt
--
-- Unboxed atoms - for the Translator
--
-- An atom that is not an integer normally lives in a block of memory of its
-- own (a struct d), made by NewDouble() and counted by references. For a value
-- that stays inside one routine that is a lot of work around a single
-- addition. This file chooses the private variables and temps of a routine
-- that can do without: those are "unboxed".
--
-- An unboxed value x is two C variables. While it is an integer, _x holds it,
-- as always. Otherwise _x is NOVALUE and the number is in ud_x. NOVALUE is
-- neither an integer nor a pointer, so the tests in the C code that is made
-- for every other value, IS_ATOM_INT() and DeRef(), are right for this one too.
--
-- A number may have a delete routine, which must run only when nothing refers
-- to it any more: allocate(8, 1) makes one. An unboxed value that could be given
-- one is a "keeper": when it does get one, _x refers to it as always, and ud_x
-- has its value as well. For _x that is a third state, not an integer either.
--
-- "Loose" values are for s[i] += x, where s[i] may be a sequence: a temp made by
-- arithmetic on what may not be atoms, and then stored in a sequence. It is
-- unboxed when it turns out to be a number, and otherwise _x refers to it.
--
-- Each instruction that touches an unboxed value is one of two kinds:
--
--   * "fast": arithmetic, comparisons and assignments between atoms, which
--     unboxed_op() in compile.e writes;
--   * others that go straight on to the next instruction. boxed_op(), in
--     compile.e too, gives them a normal value and takes it back afterwards.
--
-- A value that any other instruction touches is never unboxed. Neither is one
-- that would be boxed as often as it is calculated.

ifdef ETYPE_CHECK then
	with type_check
elsedef
	without type_check
end ifdef

include std/map.e as map

include c_out.e
include global.e
include reswords.e as rw
include symtab.e
include shift.e

-- symbols that are unboxed in the current routine
map:map unboxed = map:new()

-- those of them that are keepers
map:map keepers = map:new()

-- the loose ones
map:map loose = map:new()

-- temps of the current routine that only ever hold atoms, by temp name
map:map atom_temps = map:new()

-- Borrowers: the variables and temps that can refer to a number on the stack, by
-- key_of(). An element of a packed sequence, where it has no object of its own,
-- is read that way. Only what no instruction stores or passes on is one.
map:map borrowers = map:new()

-- The unboxed values that boxed_op() gives memory for a while, by key_of()
map:map boxed_at_times = map:new()

-- where in the current routine's code the fast instructions are
map:map fast_ops = map:new()

-- is there anything to do in the current routine?
export integer any_unboxed = 0

constant BINARY_FAST = {PLUS, MINUS, rw:MULTIPLY, rw:DIVIDE,
	LESS, GREATER, EQUALS, NOTEQ, LESSEQ, GREATEREQ}
constant BINARY_ARITH = {PLUS, MINUS, rw:MULTIPLY, rw:DIVIDE}
export constant COMPARE_IFW = {LESS_IFW, GREATER_IFW, EQUALS_IFW, NOTEQ_IFW, LESSEQ_IFW, GREATEREQ_IFW}
constant UNARY_ARITH = {UMINUS, SQRT, SIN, COS, TAN, ARCTAN, LOG, PLUS1, DIV2}
constant FLOORS = {FLOOR, FLOOR_DIV, FLOOR_DIV2}

-- These need an atom, and jump. They get no unboxed value.
constant CONDITIONS = {IF, WHILE, NOT_IFW, SC1_AND, SC1_OR, SC1_AND_IF, SC1_OR_IF, SC2_AND, SC2_OR}

-- Instructions that go straight on to the next, which can get normal values:
-- each with the place of its target, or 0. A PROC has its own rule.
constant STRAIGHT = {RHS_SUBS, RHS_SUBS_CHECK, ASSIGN_SUBS, ASSIGN_SUBS_CHECK,
	PASSIGN_SUBS, RIGHT_BRACE_2, POWER, REMAINDER, rw:APPEND, PREPEND}
constant STRAIGHT_TARGET = {3, 3, 0, 0, 0, 3, 3, 3, 3, 3}

-- The third operand of these is stored in a sequence, often in the memory of
-- the number that it replaces.
export constant ELEMENT_STORES = {ASSIGN_SUBS, ASSIGN_SUBS_CHECK, PASSIGN_SUBS}

-- these name a variable but do nothing with it in translated code
constant NO_EFFECT = {STARTLINE, PRIVATE_INIT_CHECK, ATOM_CHECK, EXIT_BLOCK,
	NOP1, NOP2, NOPWHILE}

export function IsUnboxed(symtab_index s)
	return any_unboxed and map:has(unboxed, s)
end function

--**
-- Can the unboxed value s refer to a number that has a delete routine?
export function IsKeeper(symtab_index s)
	return any_unboxed and map:has(keepers, s)
end function

export function IsLoose(symtab_index s)
	return any_unboxed and map:has(loose, s)
end function

--**
-- Can s refer to a number on the stack? (An unboxed value can, until its number
-- is taken out: see boxed_op() in compile.e.)
export function IsBorrower(symtab_index s)
	return map:has(borrowers, key_of(s))
end function

--**
-- Is s never more than two C variables, with no memory of its own? Then an error
-- that leaves the routine has nothing to let go of.
export function OwnsNothing(symtab_index s)
	return IsUnboxed(s) and not IsKeeper(s) and not IsLoose(s)
		and not map:has(boxed_at_times, key_of(s))
end function

export function IsFastOp(integer pc)
	return any_unboxed and map:has(fast_ops, pc)
end function

--**
-- While an instruction gets normal values, its symbols are not unboxed.
export procedure SetBoxed(symtab_index s, integer boxed)
	if boxed then
		map:remove(unboxed, s)
	else
		map:put(unboxed, s, 1)
	end if
end procedure

export procedure NoUnboxing()
	any_unboxed = 0
	map:clear(borrowers)
end procedure

function real_temp(symtab_index s)
	return SymTab[s][S_MODE] = M_TEMP and equal(SymTab[s][S_OBJ], NOVALUE)
end function

-- a symbol's own number, or for a temp its name's: temps can share a C variable
function key_of(symtab_index s)
	if real_temp(s) then
		return -SymTab[s][S_TEMP_NAME]
	end if
	return s
end function

function atomish(symtab_index s)
	if real_temp(s) then
		return map:has(atom_temps, SymTab[s][S_TEMP_NAME])
	end if
	return find(SymTab[s][S_GTYPE], {TYPE_INTEGER, TYPE_ATOM, TYPE_DOUBLE}) != 0
end function

-- What makes an atom when it is given atoms, and a sequence otherwise
function arithmetic(integer op)
	return find(op, BINARY_FAST) or find(op, UNARY_ARITH) or find(op, FLOORS)
		or find(op, {ASSIGN, POWER, REMAINDER})
end function

--**
-- The symbols that an instruction works with, and the place of its target
-- (0: none), for the kinds above: {{places of what it reads}, target place}
export function Operands(integer pc, sequence code)
	integer op = code[pc]
	if find(op, BINARY_FAST) then
		return {{1, 2}, 3}
	elsif find(op, COMPARE_IFW) then
		return {{1, 2}, 0}
	elsif find(op, {PLUS1, DIV2, FLOOR_DIV2}) then
		return {{1}, 3}
	elsif op = FLOOR_DIV then
		return {{1, 2}, 3}
	elsif find(op, UNARY_ARITH) or op = ASSIGN or op = FLOOR then
		return {{1}, 2}
	elsif op = RETURNF then
		return {{3}, 0}
	elsif op = PROC then
		integer n = SymTab[code[pc+1]][S_NUM_ARGS]
		sequence reads = repeat(0, n)
		for i = 1 to n do
			reads[i] = i + 1
		end for
		return {reads, (n + 2) * (SymTab[code[pc+1]][S_TOKEN] != rw:PROC)}
	elsif op = RIGHT_BRACE_N then
		integer n = code[pc+1]
		sequence reads = repeat(0, n)
		for i = 1 to n do
			reads[i] = i + 1
		end for
		return {reads, n + 2}
	end if
	integer ix = find(op, STRAIGHT)
	if ix = 0 then
		return {}
	elsif STRAIGHT_TARGET[ix] then
		return {{1, 2}, 3}
	end if
	return {{1, 2, 3}, 0}
end function

--**
-- Chooses the unboxed values of a routine: call it before its C code is made.
export procedure FindUnboxed(symtab_index sub, integer has_delete)
	any_unboxed = 0
	map:clear(unboxed)
	map:clear(keepers)
	map:clear(loose)
	map:clear(atom_temps)
	map:clear(fast_ops)
	map:clear(borrowers)
	map:clear(boxed_at_times)
	sequence code = SymTab[sub][S_CODE]
	integer n = length(code)

	-- the variables that may be: private, and always an atom
	map:map candidate = map:new()
	object sp = SymTab[sub][S_NEXT]
	for i = 1 to SymTab[sub][S_NUM_ARGS] do
		sp = SymTab[sp][S_NEXT]
	end for
	while sp and find(SymTab[sp][S_SCOPE], {SC_PRIVATE, SC_LOOP_VAR, SC_UNDEFINED}) do
		if SymTab[sp][S_SCOPE] = SC_PRIVATE and SymTab[sp][S_MODE] = M_NORMAL
		and find(SymTab[sp][S_GTYPE], {TYPE_ATOM, TYPE_DOUBLE}) then
			map:put(candidate, sp, 1)
		end if
		sp = SymTab[sp][S_NEXT]
	end while

	-- the instructions, and the loops they are in
	sequence starts = {}, loops = {}
	integer pc = 1
	while pc <= n do
		starts &= pc
		integer op = code[pc]
		if atom(op_info[op]) then
			return -- an instruction whose size is not known
		end if
		sequence addresses = op_info[op][OP_ADDR]
		for i = 1 to length(addresses) do
			integer goes_to = code[pc + addresses[i]]
			if goes_to > 0 and goes_to < pc then
				loops = append(loops, {goes_to, pc})
			end if
		end for
		pc = advance(pc, code)
	end while

	-- What an instruction of no known kind touches is out, and could be anything.
	-- What a condition touches is out too, but it is an atom.
	map:map out = map:new(), not_atom = map:new()
	for i = 1 to length(starts) do
		pc = starts[i]
		integer op = code[pc]
		if length(Operands(pc, code)) = 0 and not find(op, NO_EFFECT) then
			for j = pc + 1 to advance(pc, code) - 1 do
				object s = code[j]
				if integer(s) and s > 0 and s <= length(SymTab) and sequence(SymTab[s])
				and length(SymTab[s]) >= S_TEMP_NAME and find(SymTab[s][S_MODE], {M_NORMAL, M_TEMP}) then
					map:put(out, key_of(s), 1)
					if not find(op, CONDITIONS) then
						map:put(not_atom, key_of(s), 1)
					end if
				end if
			end for
		end if
	end for

	-- Some temps must hold atoms, or the program is wrong: those that go nowhere
	-- but into a condition, a comparison, an atom variable or parameter, or
	-- arithmetic whose result must be an atom. (UNBOX() in the C code finds out
	-- when the program is wrong.)
	map:map may_not_be = map:new()
	sequence names = map:keys(not_atom)
	for i = 1 to length(names) do
		map:put(may_not_be, names[i], 1)
	end for
	integer changed = 1
	while changed do
		changed = 0
		for i = 1 to length(starts) do
			pc = starts[i]
			integer op = code[pc]
			sequence places = Operands(pc, code)
			if length(places) = 0 or find(op, COMPARE_IFW) then
				continue
			end if
			for j = 1 to length(places[1]) do
				symtab_index s = code[pc + places[1][j]]
				if real_temp(s) and not map:has(may_not_be, key_of(s)) then
					integer must_be = 0
					if arithmetic(op) then
						symtab_index t = code[pc + places[2]]
						if real_temp(t) then
							must_be = not map:has(may_not_be, key_of(t))
						else
							must_be = atomish(t)
						end if
					elsif op = PROC then
						symtab_index param = code[pc+1]
						for k = 1 to j do
							param = SymTab[param][S_NEXT]
						end for
						must_be = atomish(param)
					end if
					if not must_be then
						map:put(may_not_be, key_of(s), 1)
						changed = 1
					end if
				end if
			end for
		end for
	end while

	-- Which other temps hold only atoms? One is made before it is used, but another
	-- place may give the same C variable something else, so go round until no
	-- more fall out.
	changed = 1
	while changed do
		changed = 0
		map:clear(atom_temps)
		for i = 1 to length(starts) do
			pc = starts[i]
			integer op = code[pc]
			sequence places = Operands(pc, code)
			if length(places) and places[2] then
				symtab_index s = code[pc + places[2]]
				if real_temp(s) then
					integer name = SymTab[s][S_TEMP_NAME]
					integer is_atom = 0
					if not map:has(may_not_be, -name) then
						is_atom = 1
					elsif arithmetic(op) then
						is_atom = 1
						for j = 1 to length(places[1]) do
							is_atom = is_atom and atomish(code[pc + places[1][j]])
						end for
					elsif op = PROC then
						is_atom = find(SymTab[code[pc+1]][S_GTYPE],
							{TYPE_INTEGER, TYPE_ATOM, TYPE_DOUBLE}) != 0
					end if
					if map:has(not_atom, -name) then
						is_atom = 0
					end if
					if is_atom then
						map:put(atom_temps, name, 1)
					elsif not map:has(not_atom, -name) then
						map:put(not_atom, -name, 1)
						changed = 1
					end if
				end if
			end if
		end for
	end while

	-- Which temps are loose?
	map:map not_loose = map:new(), loose_keys = map:new()
	for pass = 1 to 2 do
		for i = 1 to length(starts) do
			pc = starts[i]
			integer op = code[pc]
			sequence places = Operands(pc, code)
			if length(places) = 0 then
				continue
			end if
			if pass = 1 then
				for j = 1 to length(places[1]) do
					if j != 3 or not find(op, ELEMENT_STORES) then
						map:put(not_loose, key_of(code[pc + places[1][j]]), 1)
					end if
				end for
			end if
			if places[2] then
				symtab_index t = code[pc + places[2]]
				integer k = key_of(t)
				if not find(op, BINARY_ARITH) or not real_temp(t) or atomish(t) then
					map:put(not_loose, k, 1)
				elsif pass = 2 and not map:has(not_loose, k) and not map:has(out, k) then
					map:put(loose_keys, k, 1)
				end if
			end if
		end for
	end for

	sequence gets = {} -- what is given a value that was not calculated here

	-- What does each value save when it is unboxed, and what does it cost?
	map:map saved = map:new(), cost = map:new(), found = map:new()
	for i = 1 to length(starts) do
		pc = starts[i]
		integer op = code[pc]
		sequence places = Operands(pc, code)
		if length(places) = 0 then
			continue
		end if

		integer fast = 0
		if op = ASSIGN then
			symtab_index src = code[pc+1], dst = code[pc+2]
			fast = 1
			if real_temp(src) and real_temp(dst) then
				-- (a temp of a default parameter: two owners)
				map:put(out, key_of(src), 1)
				map:put(out, key_of(dst), 1)
			end if
		elsif find(op, BINARY_FAST) or find(op, COMPARE_IFW) or op = FLOOR_DIV then
			-- (what it makes is an atom, whatever its target may hold)
			fast = atomish(code[pc+1]) and atomish(code[pc+2])
			if not fast and places[2] then
				fast = map:has(loose_keys, key_of(code[pc+3]))
			end if
		elsif find(op, UNARY_ARITH) or find(op, FLOORS) then
			fast = atomish(code[pc+1])
		end if
		if not fast and (find(op, BINARY_ARITH) or find(op, UNARY_ARITH)) then
			-- With a sequence it would make a sequence, and the program would be wrong:
			-- UNBOX() finds that out.
			fast = atomish(code[pc + places[2]])
		end if
		if fast then
			map:put(fast_ops, pc, 1)
		end if

		integer weight = 1
		for j = 1 to length(loops) do
			if pc >= loops[j][1] and pc <= loops[j][2] and weight < 4096 then
				weight *= 8
			end if
		end for

		sequence reads = places[1]
		if not fast then
			if find(op, COMPARE_IFW) then
				-- it goes elsewhere, before its values could be unboxed again
				map:put(out, key_of(code[pc+1]), 1)
				map:put(out, key_of(code[pc+2]), 1)
			end if
			for j = 1 to length(reads) do
				if j != 3 or not find(op, ELEMENT_STORES) then
					map:put(cost, key_of(code[pc + reads[j]]), weight, map:ADD)
				end if
			end for
		elsif op = ASSIGN and not map:has(candidate, code[pc+2]) then
			-- stored in a normal variable: boxed there
			map:put(cost, key_of(code[pc+1]), weight, map:ADD)
		end if
		for j = 1 to length(reads) do
			map:put(found, code[pc + reads[j]], 1)
		end for

		if places[2] then
			symtab_index t = code[pc + places[2]]
			map:put(found, t, 1)
			if fast and (find(op, BINARY_ARITH) or find(op, UNARY_ARITH)) then
				map:put(saved, key_of(t), weight, map:ADD)
			end if
			if has_delete and not (fast and op != ASSIGN) then
				gets = append(gets, {key_of(t), pc})
			end if
		end if
	end for

	sequence all = map:keys(found)
	for i = 1 to length(all) do
		symtab_index s = all[i]
		integer k = key_of(s)
		if (map:has(candidate, s) or (k < 0 and map:has(atom_temps, -k)) or map:has(loose_keys, k))
		and not map:has(out, k)
		and map:get(cost, k, 0) < map:get(saved, k, 0) then
			map:put(unboxed, s, 1)
			any_unboxed = 1
			if map:has(loose_keys, k) then
				map:put(loose, s, 1)
			end if
		end if
	end for

	-- Which are keepers? What is given a value from elsewhere, or by a keeper.
	map:map keeper_keys = map:new()
	changed = any_unboxed
	while changed do
		changed = 0
		for i = 1 to length(gets) do
			integer k = gets[i][1]
			pc = gets[i][2]
			if not map:has(keeper_keys, k) then
				if code[pc] = ASSIGN then
					symtab_index src = code[pc+1]
					if map:has(unboxed, src) then
						if not map:has(keeper_keys, key_of(src)) then
							continue
						end if
					elsif SymTab[src][S_MODE] = M_CONSTANT
					or (SymTab[src][S_MODE] = M_TEMP and not real_temp(src)) then
						continue
					end if
				end if
				map:put(keeper_keys, k, 1)
				changed = 1
			end if
		end for
	end while
	for i = 1 to length(all) do
		if map:has(unboxed, all[i]) and map:has(keeper_keys, key_of(all[i])) then
			map:put(keepers, all[i], 1)
		end if
	end for

	-- Which does boxed_op() have to box? (See stores_direct() in compile.e for the
	-- third operand of a store.)
	for i = 1 to length(starts) do
		pc = starts[i]
		sequence places = Operands(pc, code)
		if length(places) and not map:has(fast_ops, pc) then
			for j = 1 to length(places[1]) do
				if j != 3 or not find(code[pc], ELEMENT_STORES) or code[pc+3] = code[pc+2] then
					map:put(boxed_at_times, key_of(code[pc + places[1][j]]), 1)
				end if
			end for
			if places[2] then
				map:put(boxed_at_times, key_of(code[pc + places[2]]), 1)
			end if
		end if
	end for

	-- Which are borrowers? Every instruction that reads one must be done with
	-- the number when it ends.
	map:map keeps = map:new()
	for i = 1 to length(starts) do
		pc = starts[i]
		integer op = code[pc]
		sequence places = Operands(pc, code)
		if length(places) and not (arithmetic(op) or find(op, COMPARE_IFW))
		or (op = ASSIGN and not map:has(unboxed, code[pc+2])) then
			for j = 1 to length(places[1]) do
				map:put(keeps, key_of(code[pc + places[1][j]]), 1)
			end for
		end if
	end for
	for i = 1 to length(all) do
		symtab_index s = all[i]
		integer k = key_of(s)
		if map:has(unboxed, s) or ((k < 0 or map:has(candidate, s))
		and not map:has(out, k) and not map:has(keeps, k)) then
			map:put(borrowers, k, 1)
		end if
	end for

	any_unboxed = map:size(fast_ops) != 0
end procedure
