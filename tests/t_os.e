include std/unittest.e
include std/os.e
include std/io.e
include std/filesys.e

test_equal("getenv() #1", -1, getenv("EUTEST_EXAMPLE"))
test_equal("setenv() new", 1, setenv("EUTEST_EXAMPLE", "1"))
test_equal("getenv() #2", "1", getenv("EUTEST_EXAMPLE"))
test_equal("setenv() overwrite", 1, setenv("EUTEST_EXAMPLE", "2"))
test_equal("getenv() #3", "2", getenv("EUTEST_EXAMPLE"))
test_equal("setenv() no overwrite", 1, setenv("EUTEST_EXAMPLE", "3", 0))
test_equal("getenv() #4", "2", getenv("EUTEST_EXAMPLE"))
test_equal("unsetenv()", 1, unsetenv("EUTEST_EXAMPLE"))
test_equal("getenv() #5", -1, getenv("EUTEST_EXAMPLE"))

test_true( "get_pid()", get_pid() > 0)

sequence host = uname()
ifdef WINDOWS then
	-- Windows' own command prompt knows which version it is
	system("cmd /c ver > t_os_ver.txt", 2)
	object ver = read_file("t_os_ver.txt")
	delete_file("t_os_ver.txt")
	test_equal("uname() on Windows has seven parts", 7, length(host))
	test_equal("uname() platform", "WinNT", host[1])
	test_true("uname() has the version that ver shows",
		sequence(ver) and match(sprintf("%d.%d.%d", {host[7], host[6], host[5]}), ver))
	test_equal("uname() Windows 11 starts at build 22000", host[5] >= 22000, equal(host[2], "Windows11"))
elsedef
	test_true("uname() on Unix has at least five parts", length(host) >= 5)
end ifdef

test_report()

