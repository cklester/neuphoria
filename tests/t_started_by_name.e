-- neu that is started by its name, and so found through PATH, or through a symbolic link,
-- finds the eu.cfg next to itself. command_line() then gives its full path to the program
-- that it runs, and a translated program gets its own.
include std/filesys.e
include std/io.e
include std/unittest.e

constant cmd = command_line(), FOLDER = "started_by_name", RESULT = "started_by_name.txt"

ifdef UNIX then
	if length(cmd) >= 3 and equal(cmd[3], "--path") then
		puts(1, cmd[1])
		abort(0)
	end if

	-- what the program in folder writes when it is started with name only
	function answer(sequence folder, sequence name, sequence arguments)
		system("PATH='" & current_dir() & SLASH & folder & "':$PATH " & name & arguments & " > " & RESULT & " 2>&1", 2)
		object text = read_file(RESULT)
		delete_file(RESULT)
		return text
	end function

	remove_directory(FOLDER, 1)
	create_directory(FOLDER & "/bin")
	create_directory(FOLDER & "/links")
	create_directory(FOLDER & "/library")
	system("cp '" & cmd[1] & "' " & FOLDER & "/bin/real-name", 2)
	system("ln -s ../bin/real-name " & FOLDER & "/links/linked-name", 2)

	ifdef EUI then
		-- the program's include is found only through that eu.cfg
		write_file(FOLDER & "/bin/eu.cfg", "[all]\n-i $CFGDIR/../library\n")
		write_file(FOLDER & "/library/beside_neu.e", "puts(1, command_line()[1])\n")
		write_file(FOLDER & "/program.ex", "include beside_neu.e\n")
		constant ARGUMENTS = " -batch " & FOLDER & "/program.ex"
	elsedef
		constant ARGUMENTS = " --path"
	end ifdef
	constant WANTED = canonical_path(FOLDER & "/bin/real-name")

	test_equal("found through PATH", WANTED, answer(FOLDER & "/bin", "real-name", ARGUMENTS))
	test_equal("a symbolic link", WANTED, answer(FOLDER & "/links", "linked-name", ARGUMENTS))
	remove_directory(FOLDER, 1)
end ifdef

test_report()
