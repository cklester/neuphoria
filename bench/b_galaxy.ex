-- The stars of demo/raylib/galaxy.neu, without the window: a tree built from
-- sequences, then walked with floating-point arithmetic.
include common.e
include ../demo/raylib/galaxy_world.neu

constant STARS = 2000, STEPS = 10
set_seed(1)
two_galaxies(STARS)
galaxy:step(1/60) -- warm-up

atom t0 = bench:now()
for i = 1 to STEPS do
	galaxy:step(1/60)
end for
atom seconds = bench:now() - t0
atom total = 0
for i = 1 to length(x) do
	total += x[i] * mass[i] + y[i] * vx[i]
end for
bench:report("galaxy", STEPS, seconds, floor(total))
