-- What box3d.h has besides the library's functions, for box3d/box3d.e.
--
--   include box3d/helpers.e      -- includes box3d/box3d.e too
--
-- Box3D defines its small vector functions inside its headers, so they are not in
-- the library and neubind cannot bind them. Those that are worth having are here,
-- under their C names. A vector is {x, y, z}, so there is none for what Neuphoria
-- does itself: write a + b for b3Add(a, b), -a for b3Neg(a) and v * s for b3MulSV(s, v).
--
-- C calculates these with 32-bit floats and Neuphoria with 64-bit numbers, so the
-- last digits can differ from C's. Box3D's own results do not change by that.
--
-- After them come functions, with names of their own, that make boxes and give Box3D's
-- lists of events, shapes and joints as sequences.
namespace b3help

include std/machine.e
include std/math.e
public include box3d/box3d.e

-- Numbers and angles --------------------------------------------------------

-- an angle, in radians, brought between -pi and pi
public function b3UnwindAngle(atom radians)
	return radians - floor(radians / (2 * B3_PI) + 0.5) * 2 * B3_PI
end function

-- the new velocity of a spring with a damper that pulls to position 0
public function b3SpringDamper(atom hertz, atom damping_ratio, atom position_, atom velocity, atom time_step)
	atom omega = 2 * B3_PI * hertz, omega_h = omega * time_step
	return (velocity - omega * omega_h * position_) / (1 + 2 * damping_ratio * omega_h + omega_h * omega_h)
end function

-- Vectors -------------------------------------------------------------------

public function b3Dot(sequence a, sequence b)
	return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end function

public function b3Cross(sequence a, sequence b)
	return {a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1]}
end function

public function b3Lerp(sequence a, sequence b, atom t)
	return (1 - t) * a + t * b
end function

public function b3LengthSquared(sequence v)
	return v[1] * v[1] + v[2] * v[2] + v[3] * v[3]
end function

public function b3Length(sequence v)
	return sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
end function

public function b3DistanceSquared(sequence a, sequence b)
	return b3LengthSquared(b - a)
end function

public function b3Distance(sequence a, sequence b)
	return b3Length(b - a)
end function

-- v made 1 long, or {0, 0, 0} if it is too short to have a direction
public function b3Normalize(sequence v)
	atom squared = v[1] * v[1] + v[2] * v[2] + v[3] * v[3]
	if squared > 1.17549435e-35 then -- 1000 * FLT_MIN
		return v / sqrt(squared)
	end if
	return {0, 0, 0}
end function

-- a direction at right angles to v
public function b3Perp(sequence v)
	if v[1] < -0.5 or 0.5 < v[1] then
		return b3Normalize({v[2], -v[1], 0})
	end if
	return b3Normalize({0, v[3], -v[2]})
end function

-- Rotations: quaternions, {{x, y, z}, s} ------------------------------------
--
-- b3ComputeQuatBetweenUnitVectors() and b3MakeQuatFromMatrix() are in box3d.e.

-- A turn about an axis that is 1 long, with Box3D's own cosine and sine, which are the
-- same on every computer
public function b3MakeQuatFromAxisAngle(sequence axis, atom radians)
	sequence cs = b3ComputeCosSin(radians / 2)
	return {axis * cs[2], cs[1]}
end function

public function b3NormalizeQuat(sequence q)
	atom squared = b3LengthSquared(q[1]) + q[2] * q[2]
	if squared > 1.17549435e-35 then
		return q / sqrt(squared)
	end if
	return b3Quat_identity
end function

-- the turn that undoes q
public function b3Conjugate(sequence q)
	return {-q[1], q[2]}
end function

public function b3DotQuat(sequence a, sequence b)
	return b3Dot(a[1], b[1]) + a[2] * b[2]
end function

-- first b, then a
public function b3MulQuat(sequence a, sequence b)
	return {b3Cross(a[1], b[1]) + a[2] * b[1] + b[2] * a[1], a[2] * b[2] - b3Dot(a[1], b[1])}
end function

-- b as seen from a
public function b3InvMulQuat(sequence a, sequence b)
	return b3MulQuat(b3Conjugate(a), b)
end function

-- between two turns, by the shorter way
public function b3NLerp(sequence a, sequence b, atom t)
	if b3DotQuat(a, b) < 0 then
		a = -a
	end if
	return b3NormalizeQuat((1 - t) * a + t * b)
end function

public function b3RotateVector(sequence q, sequence v)
	return v + 2 * b3Cross(q[1], b3Cross(q[1], v) + q[2] * v)
end function

public function b3InvRotateVector(sequence q, sequence v)
	return v + 2 * b3Cross(q[1], b3Cross(q[1], v) - q[2] * v)
end function

-- how far q turns, in radians, and about which axis. C's b3GetAxisAngle() gives both.
public function b3GetQuatAngle(sequence q)
	return 2 * atan2(b3Length(q[1]), q[2])
end function

public function b3GetAxis(sequence q)
	return b3Normalize(q[1])
end function

-- the three columns of the matrix that turns as q does: where it takes the x, the y and
-- the z axis
public function b3MakeMatrixFromQuat(sequence q)
	atom x = q[1][1], y = q[1][2], z = q[1][3], s = q[2]
	atom xx = x * x, yy = y * y, zz = z * z, xy = x * y, xz = x * z, xw = x * s, yz = y * z, yw = y * s, zw = z * s
	return {{1 - 2 * (yy + zz), 2 * (xy + zw), 2 * (xz - yw)},
		{2 * (xy - zw), 1 - 2 * (xx + zz), 2 * (yz + xw)},
		{2 * (xz + yw), 2 * (yz - xw), 1 - 2 * (xx + yy)}}
end function

-- Transforms: {position, rotation} ------------------------------------------

-- a point on a body to where it is in the world, and back
public function b3TransformPoint(sequence t, sequence p)
	return b3RotateVector(t[2], p) + t[1]
end function

public function b3InvTransformPoint(sequence t, sequence p)
	return b3InvRotateVector(t[2], p - t[1])
end function

-- first b, then a
public function b3MulTransforms(sequence a, sequence b)
	return {b3RotateVector(a[2], b[1]) + a[1], b3MulQuat(a[2], b[2])}
end function

-- b as seen from a
public function b3InvMulTransforms(sequence a, sequence b)
	return {b3InvRotateVector(a[2], b[1] - a[1]), b3InvMulQuat(a[2], b[2])}
end function

-- Boxes along the axes: {lowest corner, highest corner} ---------------------

-- does a have all of b inside it?
public function b3AABB_Contains(sequence a, sequence b)
	for i = 1 to 3 do
		if a[1][i] > b[1][i] or b[2][i] > a[2][i] then
			return 0
		end if
	end for
	return 1
end function

public function b3AABB_Overlaps(sequence a, sequence b)
	for i = 1 to 3 do
		if a[2][i] < b[1][i] or a[1][i] > b[2][i] then
			return 0
		end if
	end for
	return 1
end function

public function b3AABB_Center(sequence a)
	return (a[1] + a[2]) / 2
end function

-- half the size along each axis
public function b3AABB_Extents(sequence a)
	return (a[2] - a[1]) / 2
end function

public function b3AABB_Union(sequence a, sequence b)
	for i = 1 to 3 do
		if b[1][i] < a[1][i] then
			a[1][i] = b[1][i]
		end if
		if b[2][i] > a[2][i] then
			a[2][i] = b[2][i]
		end if
	end for
	return a
end function

-- the box round a list of points, wider by radius on every side
public function b3MakeAABB(sequence points, atom radius)
	sequence box = {points[1], points[1]}
	for i = 2 to length(points) do
		box = b3AABB_Union(box, {points[i], points[i]})
	end for
	return {box[1] - radius, box[2] + radius}
end function

-- Ids -----------------------------------------------------------------------

-- Two ids are of the same thing if equal(a, b). An id that was never set has 0 as its
-- first member; b3Body_IsValid() and the like tell whether the thing still exists.
public function is_null_id(sequence id)
	return id[1] = 0
end function

-- Hulls: solid shapes with flat faces ---------------------------------------
--
-- A hull stays in memory, and you use its address. The binding leaves out
-- b3MakeBoxHull() and the four like it, which return a box as a struct: that struct
-- carries a 64-bit number that Box3D checks, and Neuphoria's numbers would round it.

-- The hull of a box, by half its size along each axis, or 0 if it is too thin. Give it to
-- b3CreateHullShape() for as many bodies as you like, then to b3DestroyHull(): a shape
-- keeps a copy.
public function create_box_hull(sequence half, sequence transform = b3Transform_identity)
	sequence corners = {}
	for x = -1 to 1 by 2 do
		for y = -1 to 1 by 2 do
			for z = -1 to 1 by 2 do
				corners = append(corners, b3TransformPoint(transform, half * {x, y, z}))
			end for
		end for
	end for
	return b3CreateHull(corners, 8, 8)
end function

-- the same, straight onto a body
public function create_box_shape(sequence body, sequence shape_def, sequence half,
		sequence transform = b3Transform_identity)
	atom hull = create_box_hull(half, transform)
	if hull = 0 then
		return b3_nullShapeId
	end if
	sequence shape = b3CreateHullShape(body, shape_def, hull)
	b3DestroyHull(hull)
	return shape
end function

-- Lists ---------------------------------------------------------------------
--
-- Box3D keeps the events of the last b3World_Step() until the next one. These read them
-- into sequences, which stay. A shape has contact, hit and sensor events only if
-- its b3ShapeDef asked for them.

-- the bodies that moved, as b3BodyMoveEvent: {user data, transform, body, fell asleep}.
-- To draw many bodies, use this and not b3Body_GetTransform() for each: it is one call.
public function body_move_events(sequence world)
	sequence e = b3World_GetBodyEvents(world)
	return peek_c(e[1], {b3BodyMoveEvent, e[2]})
end function

-- shapes that began to touch, as b3ContactBeginTouchEvent: {shape, shape, contact}
public function contact_begin_events(sequence world)
	sequence e = b3World_GetContactEvents(world)
	return peek_c(e[b3ContactEvents_beginEvents], {b3ContactBeginTouchEvent, e[b3ContactEvents_beginCount]})
end function

-- shapes that stopped touching, as b3ContactEndTouchEvent. A shape may be gone by now:
-- ask b3Shape_IsValid().
public function contact_end_events(sequence world)
	sequence e = b3World_GetContactEvents(world)
	return peek_c(e[b3ContactEvents_endEvents], {b3ContactEndTouchEvent, e[b3ContactEvents_endCount]})
end function

-- shapes that hit each other hard, as b3ContactHitEvent:
-- {shape, shape, contact, point, normal, speed, ...}
public function contact_hit_events(sequence world)
	sequence e = b3World_GetContactEvents(world)
	return peek_c(e[b3ContactEvents_hitEvents], {b3ContactHitEvent, e[b3ContactEvents_hitCount]})
end function

-- shapes that came into a sensor, and that left one: {sensor's shape, visitor's shape}
public function sensor_begin_events(sequence world)
	sequence e = b3World_GetSensorEvents(world)
	return peek_c(e[b3SensorEvents_beginEvents], {b3SensorBeginTouchEvent, e[b3SensorEvents_beginCount]})
end function

public function sensor_end_events(sequence world)
	sequence e = b3World_GetSensorEvents(world)
	return peek_c(e[b3SensorEvents_endEvents], {b3SensorEndTouchEvent, e[b3SensorEvents_endCount]})
end function

-- joints pulled harder than their b3JointDef's thresholds: {joint, user data}
public function joint_events(sequence world)
	sequence e = b3World_GetJointEvents(world)
	return peek_c(e[1], {b3JointEvent, e[2]})
end function

public function body_shapes(sequence body)
	integer count = b3Body_GetShapeCount(body)
	if count = 0 then
		return {}
	end if
	atom list = allocate(count * sizeof(b3ShapeId))
	count = b3Body_GetShapes(body, list, count)
	sequence shapes = peek_c(list, {b3ShapeId, count})
	free(list)
	return shapes
end function

public function body_joints(sequence body)
	integer count = b3Body_GetJointCount(body)
	if count = 0 then
		return {}
	end if
	atom list = allocate(count * sizeof(b3JointId))
	count = b3Body_GetJoints(body, list, count)
	sequence joints = peek_c(list, {b3JointId, count})
	free(list)
	return joints
end function
