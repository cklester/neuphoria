-- Passes sequences to and from the library made from lib.ex. Either side frees some
-- of what the other made. CI builds the library, and runs this with neu and with neuc.
include std/dll.e

constant LIBRARY = open_dll({"./lib.dll", "./lib.so", "./lib.dylib"}),
	TWICE = define_c_func(LIBRARY, "twice", {E_SEQUENCE}, E_SEQUENCE),
	KEEP = define_c_func(LIBRARY, "keep", {E_OBJECT}, E_OBJECT),
	GIVE_BACK = define_c_func(LIBRARY, "give_back", {}, E_OBJECT)

integer wrong = 0
for i = 1 to 20000 do
	object x = c_func(TWICE, {{i, "ab"}})
	if not equal(x, {{i, "ab"}, {i, "ab", '!'}}) then
		wrong += 1
	end if
	if c_func(KEEP, {{i, i + 0.5}}) != remainder(i - 1, 50) + 1 then
		wrong += 1
	end if
	if remainder(i, 50) = 0 then
		x = c_func(GIVE_BACK, {})
		if length(x) != 50 or not equal(x[50], {i, i + 0.5}) then
			wrong += 1
		end if
	end if
end for
if wrong then
	printf(1, "%d wrong\n", wrong)
	abort(1)
end if
puts(1, "library OK\n")
