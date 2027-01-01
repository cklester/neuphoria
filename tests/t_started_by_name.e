-- A program that is started by its name, and so found through PATH, or through a symbolic
-- link, still gets its own full path from command_line(). neu finds its eu.cfg with that.
-- macOS gave just the name.
include std/filesys.e
include std/io.e
include std/unittest.e

constant cmd = command_line(), FOLDER = "started_by_name", RESULT = "started_by_name.txt"

ifdef UNIX then
	if length(cmd) >= 3 and equal(cmd[3], "--path") then
		puts(1, cmd[1])
		abort(0)
	end if

	-- the path that the program in folder gives when it is started with name only
	function path_given(sequence folder, sequence name)
		sequence arguments = " --path"
		ifdef EUI then
			arguments = " -batch -i ../include t_started_by_name.e --path"
		end ifdef
		system("PATH='" & folder & "':$PATH '" & name & "'" & arguments & " > " & RESULT & " 2>&1", 2)
		object text = read_file(RESULT)
		delete_file(RESULT)
		return text
	end function

	test_equal("the path is a full one", '/', cmd[1][1])
	test_equal("found through PATH", cmd[1], path_given(dirname(cmd[1]), filename(cmd[1])))

	create_directory(FOLDER)
	system("ln -s '" & cmd[1] & "' " & FOLDER & "/linked-name", 2)
	test_equal("a symbolic link", cmd[1], path_given(current_dir() & SLASH & FOLDER, "linked-name"))
	remove_directory(FOLDER, 1)
end ifdef

test_report()
