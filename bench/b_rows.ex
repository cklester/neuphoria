-- The rows of demo/billion.neu: a file read line by line, a map, whole numbers.
include common.e
include std/filesys.e
include ../demo/rows.neu

constant TMP = "bench_rows.tmp", ROWS = 500000
if not make_rows(TMP, ROWS) then
	puts(1, "bench: cannot write " & TMP & "\n")
	abort(1)
end if
sequence found = add_up(TMP) -- warm-up
atom t0 = bench:now()
found = add_up(TMP)
atom seconds = bench:now() - t0
delete_file(TMP)

atom check = 0
for i = 1 to length(found) do
	check += i * (found[i][2] + average(found[i]) + found[i][4]) + found[i][5]
end for
bench:report("rows", ROWS, seconds, check)
