-- The sums of demo/raylib/mandelbrot.neu, without the window or the colours:
-- a tight loop of floating-point arithmetic.
include common.e
include ../demo/raylib/mandelbrot_world.neu

constant W = 640, H = 360, MOST = 1000, SIZE = 2.6 / H
atom total = turns(-0.75, 0.01, MOST) * 0 -- warm-up

atom t0 = bench:now()
for j = 0 to H - 1 do
	atom y = (j - H / 2) * SIZE
	for i = 0 to W - 1 do
		total += turns(-0.7 + (i - W / 2) * SIZE, y, MOST)
	end for
end for
bench:report("mandelbrot", W * H, bench:now() - t0, total)
