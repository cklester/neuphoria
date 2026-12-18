-- Floating-point arithmetic: the classic n-body simulation of the Jovian planets.
-- Body fields are kept as parallel sequences (one per field), not one record per body.
include common.e
include std/math.e

constant SOLAR_MASS = 4 * PI * PI
constant DAYS_PER_YEAR = 365.24

sequence x  = {0, 4.84143144246472090e+00, 8.34336671824457987e+00, 1.28943695621391310e+01, 1.53796971148509165e+01}
sequence y  = {0, -1.16032004402742839e+00, 4.12479856412430479e+00, -1.51111514016986312e+01, -2.59193146099879641e+01}
sequence z  = {0, -1.03622044471123109e-01, -4.03523417114321381e-01, -2.23307578892655734e-01, 1.79258772950371181e-01}
sequence vx = {0, 1.66007664274403694e-03, -2.76742510726862411e-03, 2.96460137564761618e-03, 2.68067772490389322e-03}
sequence vy = {0, 7.69901118419740425e-03, 4.99852801234917238e-03, 2.37847173959480950e-03, 1.62824170038242295e-03}
sequence vz = {0, -6.90460016972063023e-05, 2.30417297573763929e-05, -2.96589568540237556e-05, -9.51592254519715870e-05}
sequence m  = {1, 9.54791938424326609e-04, 2.85885980666130812e-04, 4.36624404335156298e-05, 5.15138902046611451e-05}

constant N = length(x)

procedure init_bodies()
	vx *= DAYS_PER_YEAR
	vy *= DAYS_PER_YEAR
	vz *= DAYS_PER_YEAR
	m *= SOLAR_MASS
	atom px = 0, py = 0, pz = 0
	for i = 1 to N do
		px += vx[i] * m[i]
		py += vy[i] * m[i]
		pz += vz[i] * m[i]
	end for
	vx[1] = -px / SOLAR_MASS
	vy[1] = -py / SOLAR_MASS
	vz[1] = -pz / SOLAR_MASS
end procedure

procedure advance(atom dt)
	for i = 1 to N do
		for j = i + 1 to N do
			atom dx = x[i] - x[j]
			atom dy = y[i] - y[j]
			atom dz = z[i] - z[j]
			atom d2 = dx * dx + dy * dy + dz * dz
			atom mag = dt / (d2 * sqrt(d2))
			atom mi = m[i] * mag
			atom mj = m[j] * mag
			vx[i] -= dx * mj
			vy[i] -= dy * mj
			vz[i] -= dz * mj
			vx[j] += dx * mi
			vy[j] += dy * mi
			vz[j] += dz * mi
		end for
	end for
	for i = 1 to N do
		x[i] += dt * vx[i]
		y[i] += dt * vy[i]
		z[i] += dt * vz[i]
	end for
end procedure

function energy()
	atom e = 0
	for i = 1 to N do
		e += 0.5 * m[i] * (vx[i] * vx[i] + vy[i] * vy[i] + vz[i] * vz[i])
		for j = i + 1 to N do
			atom dx = x[i] - x[j]
			atom dy = y[i] - y[j]
			atom dz = z[i] - z[j]
			e -= (m[i] * m[j]) / sqrt(dx * dx + dy * dy + dz * dz)
		end for
	end for
	return e
end function

constant STEPS = 400000
init_bodies()
advance(0.01) -- warm-up (one step; the check value below accounts for it)

atom t0 = bench:now()
for s = 1 to STEPS do
	advance(0.01)
end for
bench:report("fp_nbody", STEPS, bench:now() - t0, energy())
