-- The pages in manual/library are made from the comments in include. This fails if a comment
-- was changed and the pages were not made again: run  neu source/make_library.neu

include std/filesys.e
include std/io.e
include std/unittest.e

constant MAKER = "../source/make_library.neu"
constant OUTPUT = "library_pages.txt"

-- a program made by neuc has no interpreter at hand, and a download has no source
ifdef EUC then
	test_pass("no interpreter here")
elsedef
	sequence cmd = command_line()
	if file_exists(MAKER) then
		integer code = system_exec(sprintf(`%s -batch -i ../include %s -check > %s`, {cmd[1], MAKER, OUTPUT}), 2)
		if code then
			puts(2, read_file(OUTPUT))
		end if
		test_equal("the pages of the library are up to date", 0, code)
		delete_file(OUTPUT)
	end if
end ifdef

test_report()
