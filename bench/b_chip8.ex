-- The machine of demo/raylib/chip8.neu, without its window: it plays Bricks by itself.
-- Integers, subscripts and a routine call for each instruction. The game is kept here as
-- bytes (chip8_bricks.txt, made from demo/raylib/chip8/bricks.asm by its assembler), so
-- that the Python version can play it too.
include common.e
include std/convert.e
include std/io.e
include std/text.e
include ../demo/raylib/chip8_world.neu

constant TICKS = 120000, STEPS = 50
sequence bytes = {}, text = trim(read_file("chip8_bricks.txt"))
for i = 1 to length(text) - 1 by 2 do
	bytes &= to_number('#' & text[i .. i + 1])
end for

atom t0 = bench:now()
integer sum = 0, ok = start(bytes, 1)
for i = 1 to TICKS do
	tick()
	for k = 1 to STEPS do
		step()
	end for
	sum = remainder(sum * 31 + pc + v[4] + v[9], 1000003)
end for
bench:report("chip8", TICKS * STEPS, bench:now() - t0, sum)
