-- Uses the library made from lib.ex: numbers, addresses of text, and lists of
-- numbers in memory. CI builds the library, and runs this with neu and with neuc.
include std/dll.e
include std/machine.e

constant LIBRARY = open_dll({"./lib.dll", "./lib.so", "./lib.dylib"}),
	ADD = define_c_func(LIBRARY, "add_up", {C_LONGLONG, C_LONGLONG}, C_LONGLONG),
	KEEP = define_c_func(LIBRARY, "keep", {C_STRING}, C_LONGLONG),
	GIVE_BACK = define_c_func(LIBRARY, "give_back", {C_POINTER}, C_LONGLONG),
	SCALE = define_c_func(LIBRARY, "scale", {C_POINTER, C_LONGLONG}, C_LONGLONG),
	N = 100

atom room = allocate(4096)
integer wrong = 0
sequence expected = ""
for i = 1 to 20000 do
	if c_func(ADD, {i, -1000000000000}) != i - 1000000000000 then
		wrong += 1
	end if
	sequence text = sprintf("<%d>", i)
	expected &= text
	if c_func(KEEP, {text}) != remainder(i - 1, 50) + 1 then
		wrong += 1
	end if
	if remainder(i, 50) = 0 then
		if c_func(GIVE_BACK, {room}) != length(expected)
		or not equal(peek_string(room), expected) then
			wrong += 1
		end if
		expected = ""
		-- this program's own lists of fractions go on as they were
		sequence mine = repeat(i + 0.5, N) * 2, numbers = repeat(0, N)
		atom total = 0
		for j = 1 to N do
			numbers[j] = i + j
		end for
		poke4(room, numbers)
		numbers = (numbers + 0.5) * 8 + 1
		for j = 1 to N do
			total += numbers[j]
		end for
		if c_func(SCALE, {room, N}) != total
		or not equal(peek4s({room, N}), numbers)
		or not equal(mine, repeat(2 * i + 1, N)) then
			wrong += 1
		end if
	end if
end for
if wrong then
	printf(1, "%d wrong\n", wrong)
	abort(1)
end if
puts(1, "library OK\n")
