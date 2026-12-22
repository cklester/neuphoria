-- The ray tracer of demo/raylib/raytrace.neu, without the window: floating-point
-- arithmetic, small sequences and recursion.
include common.e
include ../demo/raylib/raytrace_world.neu

constant W = 320, H = 180
set_balls(SCENE)
look({3.2, 2.4, -6.5}, {0, 0.8, 0.4}, W, H)
sequence warm = row(90)

atom t0 = bench:now()
atom total = 0
for y = 0 to H - 1 do
	sequence line = row(y)
	for x = 1 to W do
		total += and_bits(line[x], #FF) + and_bits(floor(line[x] / #100), #FF)
	end for
end for
bench:report("raytrace", W * H, bench:now() - t0, total)
