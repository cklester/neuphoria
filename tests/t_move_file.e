include std/filesys.e
include std/io.e
include std/machine.e
include std/sequence.e
include std/unittest.e
-- On Unix, move_file() read what stat() gives about a file that is not there, which was
-- whatever the memory had: now and then it stopped the program. So the memory is filled
-- first, and the name is as long as the memory for stat(), to take the block that has the
-- good values of the other file.
procedure dirty()
	sequence places = {}
	for size = 8 to 256 by 8 do
		for i = 1 to 8 do
			atom p = allocate(size)
			mem_set(p, #61, size)
			places = append(places, p)
		end for
	end for
	for i = 1 to length(places) do
		free(places[i])
	end for
end procedure

constant LONG = repeat_pattern("./", 63) & "t_move_file_b.txt"
integer moved = 0
for i = 1 to 50 do
	write_file("t_move_file_a.txt", "text")
	dirty()
	moved += move_file("t_move_file_a.txt", LONG)
	delete_file("t_move_file_b.txt")
end for
test_equal("to a file that is not there yet", 50, moved)
write_file("t_move_file_a.txt", "new")
write_file("t_move_file_b.txt", "old")
test_equal("not over another file", 0, move_file("t_move_file_a.txt", "t_move_file_b.txt"))
test_equal("over another file", 1, move_file("t_move_file_a.txt", "t_move_file_b.txt", 1))
test_equal("its text", {"new", 0}, {read_file("t_move_file_b.txt"), file_exists("t_move_file_a.txt")})
delete_file("t_move_file_b.txt")
test_report()
