-- File names, arguments and environment variables in any language. On Windows
-- they are UTF-8 because of the program's manifest: see source/be_manifest.c.

include std/cmdline.e
include std/filesys.e
include std/io.e
include std/os.e
include std/pipeio.e as pipe
include std/text.e
include std/unittest.e

sequence cmd = command_line()
if length(cmd) > 3 and equal(cmd[$ - 1], "unicode-child") then
	object word = getenv("NEU_UNICODE_TEST")
	if atom(word) then
		word = "not set"
	end if
	puts(1, cmd[$] & "|" & word)
	abort(0)
end if

function many(sequence s, integer n)
	sequence result = ""
	for i = 1 to n do
		result &= s
	end for
	return result
end function

constant CHINESE = {#E4, #B8, #AD, #E6, #96, #87} -- the word for Chinese text

sequence names = {
	{"plain", "plain"},
	{"French", {'n', 'a', #C3, #AF, 'v', 'e', ' ', #E2, #82, #AC}},
	{"Chinese", CHINESE},
	{"Russian", {#D0, #BF, #D1, #80, #D0, #B8, #D0, #B2, #D0, #B5, #D1, #82}},
	{"emoji", {#F0, #9F, #98, #80, ' ', 'x'}}
}
ifdef WINDOWS then
	-- a name may have 255 characters there, and in Chinese that is 765 bytes
	names = append(names, {"long Chinese", many(CHINESE, 60)})
end ifdef

-- the command that starts this program again
sequence self = "\"" & cmd[1] & "\" "
ifdef EUI then
	self &= "-batch \"" & cmd[2] & "\" "
end ifdef

object ignored
sequence start = current_dir()

for i = 1 to length(names) do
	sequence what = names[i][1] & ": ", name = names[i][2], file = "uf " & name & ".txt",
		copy = "uf " & name & ".2", folder = "uf " & name & ".dir"
	test_equal(what & "write_file", 1, write_file(file, "hello"))
	test_equal(what & "read_file", "hello", read_file(file))
	test_equal(what & "open", 1, open(file, "r", 1) > 2)
	test_equal(what & "file_exists", 1, file_exists(file))
	test_equal(what & "file_length", 5, file_length(file))
	test_equal(what & "canonical_path", start & SLASH & file, canonical_path(file))

	integer seen = 0
	object entries = dir(".")
	for j = 1 to length(entries) do
		seen += equal(entries[j][D_NAME], file)
	end for
	test_equal(what & "dir of the folder", 1, seen)
	entries = dir(file)
	test_equal(what & "dir of the file", 1, sequence(entries))

	test_equal(what & "copy_file", 1, copy_file(file, copy, 1))
	test_equal(what & "delete_file", 1, delete_file(file))
	test_equal(what & "rename_file", 1, rename_file(copy, file))
	test_equal(what & "delete_file, renamed", 1, delete_file(file))
	test_equal(what & "gone", 0, file_exists(file))

	test_equal(what & "create_directory", 1, create_directory(folder))
	test_equal(what & "chdir", 1, chdir(folder))
	test_equal(what & "current_dir", start & SLASH & folder, current_dir())
	ignored = chdir(start)
	test_equal(what & "remove_directory", 1, remove_directory(folder))

	if length(name) < 100 then
		test_equal(what & "setenv", 1, setenv("NEU_UNICODE_TEST", name))
		test_equal(what & "getenv", name, getenv("NEU_UNICODE_TEST"))

		sequence command = self & "unicode-child \"" & name & "\""
		sequence line = command & " > uf.tmp"
		ifdef WINDOWS then
			line = "\"" & line & "\"" -- cmd.exe takes off one pair of quotes
		end ifdef
		system(line, 2)
		test_equal(what & "system", name & "|" & name, read_file("uf.tmp"))

		object process = pipe:exec(command, pipe:create())
		sequence said = ""
		if sequence(process) then
			object part = pipe:read(process[pipe:STDOUT], 256)
			while sequence(part) and length(part) do
				said &= part
				part = pipe:read(process[pipe:STDOUT], 256)
			end while
			pipe:kill(process)
		end if
		test_equal(what & "a pipe", name & "|" & name, said)
	end if
end for
ignored = delete_file("uf.tmp")

test_report()
