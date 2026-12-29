-- std/savedata.e. The data goes to a folder of the test, not to the user's.
include std/filesys.e
include std/io.e
include std/os.e
include std/savedata.e
include std/unittest.e

constant PLACE = current_dir() & SLASH & "savedata-test"
remove_directory(PLACE, 1)
setenv("APPDATA", PLACE)
setenv("HOME", PLACE)
setenv("XDG_DATA_HOME", PLACE)

test_equal("nothing saved", "none", load_data("Neu Test", "best", "none"))
test_equal("nothing saved, 0", 0, load_data("Neu Test", "best"))
test_false("looking makes no folder", file_exists(PLACE))

sequence folder = data_folder("Neu Test")
test_true("the folder is there", file_type(folder) = FILETYPE_DIRECTORY)
test_equal("its name", "Neu Test", filename(folder))
test_equal("it is in the right place", 1, match(PLACE, folder))
test_equal("again the same", folder, data_folder("Neu Test"))

sequence values = {0, -1, 1.5, 1e300, 4611686018427387903, "", "abc", {1, {2.25, "x"}, {}}, "h" & 233 & 8364, repeat(7, 100000)}
for i = 1 to length(values) do
	test_true(sprintf("save %d", i), save_data("Neu Test", "value", values[i]))
	test_equal(sprintf("load %d", i), values[i], load_data("Neu Test", "value", "none"))
end for
-- the bytes of some look like text in UTF-8
integer lost = 0
for i = 0 to 500 do
	lost += not save_data("Neu Test", "value", i) or not equal(load_data("Neu Test", "value"), i)
end for
test_equal("save and load many numbers", 0, lost)
test_true("save a map", save_data("Neu Test", "a map", {"a" => 1, "b" => {2, 3}}))
map m = load_data("Neu Test", "a map")
test_equal("load a map", {2, 3}, m["b"])
test_equal("no file is left over", {"a map.data", "value.data"}, names_in(folder))

function names_in(sequence where)
	object files = dir(where)
	sequence names = {}
	for i = 1 to length(files) do
		if not find(files[i][D_NAME], {".", ".."}) then
			names = append(names, files[i][D_NAME])
		end if
	end for
	if length(names) = 2 and compare(names[1], names[2]) > 0 then
		return {names[2], names[1]}
	end if
	return names
end function

-- damaged files
constant FILE = folder & SLASH & "value.data"
save_data("Neu Test", "value", {"some", "words", 12345678})
object whole = read_file(FILE, BINARY_MODE)
integer wrong = 0
for i = 1 to length(whole) do
	sequence other = whole
	other[i] = xor_bits(other[i], 5)
	write_file(FILE, other, BINARY_MODE)
	wrong += not equal(load_data("Neu Test", "value", "none"), "none")
	write_file(FILE, whole[1 .. i - 1], BINARY_MODE)
	wrong += not equal(load_data("Neu Test", "value", "none"), "none")
end for
test_equal("a damaged file counts as none", 0, wrong)
test_true("save over a damaged file", save_data("Neu Test", "value", 5))
test_equal("load that", 5, load_data("Neu Test", "value"))

-- names
sequence bad = {"", ".", "..", "a/b", `a\b`, "a:b", "what?", " a", "a ", "a.", ".a", "a\nb", "con", "Com1", "NUL.txt", repeat('a', 101)}
for i = 1 to length(bad) do
	integer refused = 0
	try
		save_data("Neu Test", bad[i], 1)
	catch e
		refused = 1
	end try
	test_true("a bad name: " & bad[i], refused)
	refused = 0
	try
		data_folder(bad[i])
	catch e
		refused = 1
	end try
	test_true("a bad program: " & bad[i], refused)
end for
test_true("other names are fine", save_data("Neu Test", "Level 1.b - com10", 1))

-- where nothing can be saved
write_file(dirname(folder) & SLASH & "in the way", "x") -- on a Mac not in PLACE itself
test_equal("a file in the way", "", data_folder("in the way"))
test_false("saving fails", save_data("in the way", "best", 1))
test_equal("loading gives the other", 9, load_data("in the way", "best", 9))

remove_directory(PLACE, 1)
test_report()
