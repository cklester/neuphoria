-- What box2d.h has besides the library's functions, for box2d/box2d.e.
--
--   include box2d/helpers.e      -- includes box2d/box2d.e too
--
-- Box2D defines its small vector functions inside its headers, so they are not in
-- the library and neubind cannot bind them. Those that are worth having are here,
-- under their C names. A vector is {x, y}, so there is none for what Neuphoria does
-- itself: write a + b for b2Add(a, b), a - b for b2Sub(a, b), -a for b2Neg(a) and
-- v * s for b2MulSV(s, v).
--
-- C calculates these with 32-bit floats and Neuphoria with 64-bit numbers, so the
-- last digits can differ from C's. Box2D's own results do not change by that.
--
-- After them come functions, with names of their own, that give Box2D's lists of
-- events, shapes and joints as sequences.
namespace b2help

include std/machine.e
public include box2d/box2d.e

-- Numbers and angles --------------------------------------------------------

-- an angle, in radians, brought between -pi and pi
public function b2UnwindAngle(atom radians)
	return radians - floor(radians / (2 * B2_PI) + 0.5) * 2 * B2_PI
end function

-- the new velocity of a spring with a damper that pulls to position 0
public function b2SpringDamper(atom hertz, atom damping_ratio, atom position_, atom velocity, atom time_step)
	atom omega = 2 * B2_PI * hertz, omega_h = omega * time_step
	return (velocity - omega * omega_h * position_) / (1 + 2 * damping_ratio * omega_h + omega_h * omega_h)
end function

-- Vectors -------------------------------------------------------------------

public function b2Dot(sequence a, sequence b)
	return a[1] * b[1] + a[2] * b[2]
end function

public function b2Cross(sequence a, sequence b)
	return a[1] * b[2] - a[2] * b[1]
end function

public function b2CrossVS(sequence v, atom s)
	return {s * v[2], -s * v[1]}
end function

public function b2CrossSV(atom s, sequence v)
	return {-s * v[2], s * v[1]}
end function

-- v turned a quarter to the left, and to the right
public function b2LeftPerp(sequence v)
	return {-v[2], v[1]}
end function

public function b2RightPerp(sequence v)
	return {v[2], -v[1]}
end function

public function b2Lerp(sequence a, sequence b, atom t)
	return (1 - t) * a + t * b
end function

public function b2LengthSquared(sequence v)
	return v[1] * v[1] + v[2] * v[2]
end function

public function b2Length(sequence v)
	return sqrt(v[1] * v[1] + v[2] * v[2])
end function

public function b2DistanceSquared(sequence a, sequence b)
	return b2LengthSquared(b - a)
end function

public function b2Distance(sequence a, sequence b)
	return b2Length(b - a)
end function

-- v made 1 long, or {0, 0} if it is too short to have a direction
public function b2Normalize(sequence v)
	atom squared = v[1] * v[1] + v[2] * v[2]
	if squared > 1.17549435e-35 then -- 1000 * FLT_MIN
		return v / sqrt(squared)
	end if
	return {0, 0}
end function

-- Rotations: {cosine, sine} -------------------------------------------------

-- Box2D's own cosine and sine, which are the same on every computer
public function b2MakeRot(atom radians)
	return b2ComputeCosSin(radians)
end function

public function b2MakeRotFromUnitVector(sequence v)
	return v
end function

public function b2Rot_GetAngle(sequence q)
	return b2Atan2(q[2], q[1])
end function

public function b2Rot_GetXAxis(sequence q)
	return q
end function

public function b2Rot_GetYAxis(sequence q)
	return {-q[2], q[1]}
end function

public function b2InvertRot(sequence q)
	return {q[1], -q[2]}
end function

public function b2NormalizeRot(sequence q)
	atom size = sqrt(q[1] * q[1] + q[2] * q[2])
	if size > 0 then
		return q / size
	end if
	return {0, 0}
end function

public function b2NLerp(sequence q1, sequence q2, atom t)
	return b2NormalizeRot((1 - t) * q1 + t * q2)
end function

-- first r, then q
public function b2MulRot(sequence q, sequence r)
	return {q[1] * r[1] - q[2] * r[2], q[2] * r[1] + q[1] * r[2]}
end function

-- b as seen from a
public function b2InvMulRot(sequence a, sequence b)
	return {a[1] * b[1] + a[2] * b[2], a[1] * b[2] - a[2] * b[1]}
end function

-- the angle from a to b
public function b2RelativeAngle(sequence a, sequence b)
	return b2Rot_GetAngle(b2InvMulRot(a, b))
end function

public function b2RotateVector(sequence q, sequence v)
	return {q[1] * v[1] - q[2] * v[2], q[2] * v[1] + q[1] * v[2]}
end function

public function b2InvRotateVector(sequence q, sequence v)
	return {q[1] * v[1] + q[2] * v[2], q[1] * v[2] - q[2] * v[1]}
end function

-- Transforms: {position, rotation} ------------------------------------------

-- a point on a body to where it is in the world, and back
public function b2TransformPoint(sequence t, sequence p)
	return b2RotateVector(t[2], p) + t[1]
end function

public function b2InvTransformPoint(sequence t, sequence p)
	return b2InvRotateVector(t[2], p - t[1])
end function

-- first b, then a
public function b2MulTransforms(sequence a, sequence b)
	return {b2RotateVector(a[2], b[1]) + a[1], b2MulRot(a[2], b[2])}
end function

-- b as seen from a
public function b2InvMulTransforms(sequence a, sequence b)
	return {b2InvRotateVector(a[2], b[1] - a[1]), b2InvMulRot(a[2], b[2])}
end function

-- Boxes along the axes: {{left, bottom}, {right, top}} ----------------------

-- does a have all of b inside it?
public function b2AABB_Contains(sequence a, sequence b)
	return a[1][1] <= b[1][1] and a[1][2] <= b[1][2] and b[2][1] <= a[2][1] and b[2][2] <= a[2][2]
end function

public function b2AABB_Overlaps(sequence a, sequence b)
	return not (b[1][1] > a[2][1] or b[1][2] > a[2][2] or a[1][1] > b[2][1] or a[1][2] > b[2][2])
end function

public function b2AABB_Center(sequence a)
	return (a[1] + a[2]) / 2
end function

-- half the width and half the height
public function b2AABB_Extents(sequence a)
	return (a[2] - a[1]) / 2
end function

public function b2AABB_Union(sequence a, sequence b)
	for i = 1 to 2 do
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
public function b2MakeAABB(sequence points, atom radius)
	sequence box = {points[1], points[1]}
	for i = 2 to length(points) do
		box = b2AABB_Union(box, {points[i], points[i]})
	end for
	return {box[1] - radius, box[2] + radius}
end function

-- Ids -----------------------------------------------------------------------

-- Two ids are of the same thing if equal(a, b). An id that was never set has 0 as its
-- first member; b2Body_IsValid() and the like tell whether the thing still exists.
public function is_null_id(sequence id)
	return id[1] = 0
end function

-- Lists ---------------------------------------------------------------------
--
-- Box2D keeps the events of the last b2World_Step() until the next one. These read them
-- into sequences, which stay. A shape has contact, hit and sensor events only if
-- its b2ShapeDef asked for them.

-- the bodies that moved, as b2BodyMoveEvent: {user data, transform, body, fell asleep}.
-- To draw many bodies, use this and not b2Body_GetTransform() for each: it is one call.
public function body_move_events(sequence world)
	sequence e = b2World_GetBodyEvents(world)
	return peek_c(e[1], {b2BodyMoveEvent, e[2]})
end function

-- shapes that began to touch, as b2ContactBeginTouchEvent: {shape, shape, contact}
public function contact_begin_events(sequence world)
	sequence e = b2World_GetContactEvents(world)
	return peek_c(e[b2ContactEvents_beginEvents], {b2ContactBeginTouchEvent, e[b2ContactEvents_beginCount]})
end function

-- shapes that stopped touching, as b2ContactEndTouchEvent. A shape may be gone by now:
-- ask b2Shape_IsValid().
public function contact_end_events(sequence world)
	sequence e = b2World_GetContactEvents(world)
	return peek_c(e[b2ContactEvents_endEvents], {b2ContactEndTouchEvent, e[b2ContactEvents_endCount]})
end function

-- shapes that hit each other hard, as b2ContactHitEvent:
-- {shape, shape, contact, point, normal, speed}
public function contact_hit_events(sequence world)
	sequence e = b2World_GetContactEvents(world)
	return peek_c(e[b2ContactEvents_hitEvents], {b2ContactHitEvent, e[b2ContactEvents_hitCount]})
end function

-- shapes that came into a sensor, and that left one: {sensor's shape, visitor's shape}
public function sensor_begin_events(sequence world)
	sequence e = b2World_GetSensorEvents(world)
	return peek_c(e[b2SensorEvents_beginEvents], {b2SensorBeginTouchEvent, e[b2SensorEvents_beginCount]})
end function

public function sensor_end_events(sequence world)
	sequence e = b2World_GetSensorEvents(world)
	return peek_c(e[b2SensorEvents_endEvents], {b2SensorEndTouchEvent, e[b2SensorEvents_endCount]})
end function

-- joints pulled harder than their b2JointDef's thresholds: {joint, user data}
public function joint_events(sequence world)
	sequence e = b2World_GetJointEvents(world)
	return peek_c(e[1], {b2JointEvent, e[2]})
end function

public function body_shapes(sequence body)
	integer count = b2Body_GetShapeCount(body)
	if count = 0 then
		return {}
	end if
	atom list = allocate(count * sizeof(b2ShapeId))
	count = b2Body_GetShapes(body, list, count)
	sequence shapes = peek_c(list, {b2ShapeId, count})
	free(list)
	return shapes
end function

public function body_joints(sequence body)
	integer count = b2Body_GetJointCount(body)
	if count = 0 then
		return {}
	end if
	atom list = allocate(count * sizeof(b2JointId))
	count = b2Body_GetJoints(body, list, count)
	sequence joints = peek_c(list, {b2JointId, count})
	free(list)
	return joints
end function
