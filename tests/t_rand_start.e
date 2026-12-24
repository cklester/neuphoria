-- Programs that start at the same time get different random numbers. On Windows they
-- often got the same ones, as the numbers began with a clock of 15 milliseconds.
include std/cmdline.e
include std/pipeio.e as pipe
include std/unittest.e

sequence cmd = command_line()
if length(cmd) >= 3 and equal(cmd[3], "--numbers") then
	printf(1, "%d %d %d.", rand({1000000, 1000000, 1000000}))
	abort(0)
end if

ifdef FEW_ROUNDS then
	-- eu.ex measures its own coverage. Its command line still has its options, so this
	-- cannot start itself again: each child would wait for the name of a file.
	test_report()
	abort(0)
end ifdef

sequence start
ifdef EUC then
	start = {cmd[1]}
elsedef
	start = {cmd[1]} & option_switches() & {cmd[2]}
end ifdef
sequence children = {}, seen = {}
for i = 1 to 12 do
	children = append(children, pipe:exec(build_commandline(start & {"--numbers"}), pipe:create()))
end for
integer different = 1
for i = 1 to length(children) do
	sequence text = ""
	if sequence(children[i]) then
		while not find('.', text) do
			object more = pipe:read(children[i][pipe:STDOUT], 100)
			if atom(more) or length(more) = 0 then
				exit
			end if
			text &= more
		end while
		pipe:kill(children[i])
	end if
	if not find('.', text) or find(text, seen) then
		different = 0
	end if
	seen = append(seen, text)
end for
test_true("each program has numbers of its own", different)
if not different then
	? seen
end if
test_report()
