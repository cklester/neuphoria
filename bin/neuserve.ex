-- neuserve.ex: shows the files in a folder to a web browser, for a web site that
-- is being made or to fetch files from another computer.
--
--   neu neuserve.ex [folder] [port] [-all]
--
-- The folder is the current one if none is given, and the port 8080. With -all,
-- other computers on the network can open it too, not only this one.
--
-- Files and folders whose names start with a dot are not shown.
include std/filesys.e
include std/get.e
include std/net/server.e

procedure usage(sequence problem)
	if length(problem) then
		printf(2, "%s\n\n", {problem})
	end if
	puts(2, "Usage: neu neuserve.ex [folder] [port] [-all]\n\n" &
		"  folder  what to show; the current folder if there is none\n" &
		"  port    a number, 8080 if there is none\n" &
		"  -all    let other computers on the network open it too\n")
	abort(length(problem) != 0)
end procedure

sequence cmd = command_line(), folder = "."
map options = {=>}
integer port = 8080

for i = 3 to length(cmd) do
	sequence arg = cmd[i], number = value(arg)
	if find(arg, {"-h", "-help", "--help", "-?"}) then
		usage("")
	elsif find(arg, {"-all", "--all"}) then
		options["address"] = "0.0.0.0"
	elsif length(arg) and arg[1] = '-' then
		usage("There is no option " & arg & ".")
	elsif file_type(arg) = FILETYPE_DIRECTORY then
		folder = arg
	elsif number[1] = GET_SUCCESS and integer(number[2]) and number[2] > 0 and number[2] < 65536 then
		port = number[2]
	else
		usage("There is no folder " & arg & ".")
	end if
end for

static_files("/", folder, {"list" => 1})
if start_server(port, options) = 0 then
	printf(2, "Port %d is in use. Give another number after the folder, such as %d.\n", {port, port + 1})
	abort(1)
end if
printf(1, "Showing %s at http://127.0.0.1:%d (Ctrl+C stops it)\n", {canonical_path(folder), port})
wait_for_server()
