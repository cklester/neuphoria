-- File I/O: writing and reading a text file line by line and whole.
include common.e
include std/io.e
include std/filesys.e

constant TMP = "bench_io.tmp"

function work(integer lines)
	integer fn = open(TMP, "w")
	for i = 1 to lines do
		printf(fn, "line %d of the benchmark file, padded to a typical length\n", i)
	end for
	close(fn)

	integer count = 0
	fn = open(TMP, "r")
	object line = gets(fn)
	while sequence(line) do
		count += length(line)
		line = gets(fn)
	end while
	close(fn)

	sequence all = read_lines(TMP)
	count += length(all)
	delete_file(TMP)
	return count
end function

constant ITERATIONS = 5
integer chk = work(100) -- warm-up

atom t0 = bench:now()
for r = 1 to ITERATIONS do
	chk = work(100000)
end for
bench:report("file_io", ITERATIONS, bench:now() - t0, sprintf("%d", chk))
