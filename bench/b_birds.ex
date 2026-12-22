-- The flock of demo/raylib/birds.neu, without the window: integer subscripts
-- into a grid, and floating-point arithmetic.
include common.e
include ../demo/raylib/birds_world.neu

constant BIRDS = 2000, STEPS = 60
new_birds(BIRDS, 1280, 720)
birds:step() -- warm-up

atom t0 = bench:now()
for i = 1 to STEPS do
	birds:step()
end for
atom seconds = bench:now() - t0
atom total = 0
for i = 1 to length(x) do
	total += x[i] * vx[i] + y[i] * vy[i]
end for
bench:report("birds", STEPS, seconds, floor(total))
