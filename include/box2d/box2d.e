-- Bindings for box2d.h, made by bin/neubind.neu. Do not edit: run neubind
-- again instead.

namespace box2d

public include std/dll.e
include std/error.e

ifdef WINDOWS then
	constant lib_ = open_dll({"box2d.dll"})
elsifdef OSX then
	constant lib_ = open_dll({"libbox2d.dylib", "/opt/homebrew/lib/libbox2d.dylib", "/usr/local/lib/libbox2d.dylib"})
elsedef
	constant lib_ = open_dll({"libbox2d.so"})
end ifdef
if lib_ = 0 then
	error:crash("cannot open the library for box2d.h")
end if

public constant
	b2Vec2_zero = {0, 0},
	b2Rot_identity = {1, 0},
	b2Transform_identity = {{0, 0}, {1, 0}},
	b2Mat22_zero = {{0, 0}, {0, 0}},
	b2Pos_zero = {0, 0},
	b2WorldTransform_identity = {{0, 0}, {1, 0}},
	b2_toiStateUnknown = 0,
	b2_toiStateFailed = 1,
	b2_toiStateOverlapped = 2,
	b2_toiStateHit = 3,
	b2_toiStateSeparated = 4,
	b2_nullWorldId = {0, 0},
	b2_nullBodyId = {0, 0, 0},
	b2_nullShapeId = {0, 0, 0},
	b2_nullChainId = {0, 0, 0},
	b2_nullJointId = {0, 0, 0},
	b2_nullContactId = {0, 0, 0, 0},
	b2_staticBody = 0,
	b2_kinematicBody = 1,
	b2_dynamicBody = 2,
	b2_bodyTypeCount = 3,
	b2_circleShape = 0,
	b2_capsuleShape = 1,
	b2_segmentShape = 2,
	b2_polygonShape = 3,
	b2_chainSegmentShape = 4,
	b2_shapeTypeCount = 5,
	b2_distanceJoint = 0,
	b2_filterJoint = 1,
	b2_motorJoint = 2,
	b2_moverJoint = 3,
	b2_pogoJoint = 4,
	b2_prismaticJoint = 5,
	b2_revoluteJoint = 6,
	b2_weldJoint = 7,
	b2_wheelJoint = 8,
	b2_colorAliceBlue = 15792383,
	b2_colorAntiqueWhite = 16444375,
	b2_colorAqua = 65535,
	b2_colorAquamarine = 8388564,
	b2_colorAzure = 15794175,
	b2_colorBeige = 16119260,
	b2_colorBisque = 16770244,
	b2_colorBlack = 0,
	b2_colorBlanchedAlmond = 16772045,
	b2_colorBlue = 255,
	b2_colorBlueViolet = 9055202,
	b2_colorBrown = 10824234,
	b2_colorBurlywood = 14596231,
	b2_colorCadetBlue = 6266528,
	b2_colorChartreuse = 8388352,
	b2_colorChocolate = 13789470,
	b2_colorCoral = 16744272,
	b2_colorCornflowerBlue = 6591981,
	b2_colorCornsilk = 16775388,
	b2_colorCrimson = 14423100,
	b2_colorCyan = 65535,
	b2_colorDarkBlue = 139,
	b2_colorDarkCyan = 35723,
	b2_colorDarkGoldenRod = 12092939,
	b2_colorDarkGray = 11119017,
	b2_colorDarkGreen = 25600,
	b2_colorDarkKhaki = 12433259,
	b2_colorDarkMagenta = 9109643,
	b2_colorDarkOliveGreen = 5597999,
	b2_colorDarkOrange = 16747520,
	b2_colorDarkOrchid = 10040012,
	b2_colorDarkRed = 9109504,
	b2_colorDarkSalmon = 15308410,
	b2_colorDarkSeaGreen = 9419919,
	b2_colorDarkSlateBlue = 4734347,
	b2_colorDarkSlateGray = 3100495,
	b2_colorDarkTurquoise = 52945,
	b2_colorDarkViolet = 9699539,
	b2_colorDeepPink = 16716947,
	b2_colorDeepSkyBlue = 49151,
	b2_colorDimGray = 6908265,
	b2_colorDodgerBlue = 2003199,
	b2_colorFireBrick = 11674146,
	b2_colorFloralWhite = 16775920,
	b2_colorForestGreen = 2263842,
	b2_colorFuchsia = 16711935,
	b2_colorGainsboro = 14474460,
	b2_colorGhostWhite = 16316671,
	b2_colorGold = 16766720,
	b2_colorGoldenRod = 14329120,
	b2_colorGray = 8421504,
	b2_colorGreen = 32768,
	b2_colorGreenYellow = 11403055,
	b2_colorHoneyDew = 15794160,
	b2_colorHotPink = 16738740,
	b2_colorIndianRed = 13458524,
	b2_colorIndigo = 4915330,
	b2_colorIvory = 16777200,
	b2_colorKhaki = 15787660,
	b2_colorLavender = 15132410,
	b2_colorLavenderBlush = 16773365,
	b2_colorLawnGreen = 8190976,
	b2_colorLemonChiffon = 16775885,
	b2_colorLightBlue = 11393254,
	b2_colorLightCoral = 15761536,
	b2_colorLightCyan = 14745599,
	b2_colorLightGoldenRodYellow = 16448210,
	b2_colorLightGray = 13882323,
	b2_colorLightGreen = 9498256,
	b2_colorLightPink = 16758465,
	b2_colorLightSalmon = 16752762,
	b2_colorLightSeaGreen = 2142890,
	b2_colorLightSkyBlue = 8900346,
	b2_colorLightSlateGray = 7833753,
	b2_colorLightSteelBlue = 11584734,
	b2_colorLightYellow = 16777184,
	b2_colorLime = 65280,
	b2_colorLimeGreen = 3329330,
	b2_colorLinen = 16445670,
	b2_colorMagenta = 16711935,
	b2_colorMaroon = 8388608,
	b2_colorMediumAquaMarine = 6737322,
	b2_colorMediumBlue = 205,
	b2_colorMediumOrchid = 12211667,
	b2_colorMediumPurple = 9662683,
	b2_colorMediumSeaGreen = 3978097,
	b2_colorMediumSlateBlue = 8087790,
	b2_colorMediumSpringGreen = 64154,
	b2_colorMediumTurquoise = 4772300,
	b2_colorMediumVioletRed = 13047173,
	b2_colorMidnightBlue = 1644912,
	b2_colorMintCream = 16121850,
	b2_colorMistyRose = 16770273,
	b2_colorMoccasin = 16770229,
	b2_colorNavajoWhite = 16768685,
	b2_colorNavy = 128,
	b2_colorOldLace = 16643558,
	b2_colorOlive = 8421376,
	b2_colorOliveDrab = 7048739,
	b2_colorOrange = 16753920,
	b2_colorOrangeRed = 16729344,
	b2_colorOrchid = 14315734,
	b2_colorPaleGoldenRod = 15657130,
	b2_colorPaleGreen = 10025880,
	b2_colorPaleTurquoise = 11529966,
	b2_colorPaleVioletRed = 14381203,
	b2_colorPapayaWhip = 16773077,
	b2_colorPeachPuff = 16767673,
	b2_colorPeru = 13468991,
	b2_colorPink = 16761035,
	b2_colorPlum = 14524637,
	b2_colorPowderBlue = 11591910,
	b2_colorPurple = 8388736,
	b2_colorRebeccaPurple = 6697881,
	b2_colorRed = 16711680,
	b2_colorRosyBrown = 12357519,
	b2_colorRoyalBlue = 4286945,
	b2_colorSaddleBrown = 9127187,
	b2_colorSalmon = 16416882,
	b2_colorSandyBrown = 16032864,
	b2_colorSeaGreen = 3050327,
	b2_colorSeaShell = 16774638,
	b2_colorSienna = 10506797,
	b2_colorSilver = 12632256,
	b2_colorSkyBlue = 8900331,
	b2_colorSlateBlue = 6970061,
	b2_colorSlateGray = 7372944,
	b2_colorSnow = 16775930,
	b2_colorSpringGreen = 65407,
	b2_colorSteelBlue = 4620980,
	b2_colorTan = 13808780,
	b2_colorTeal = 32896,
	b2_colorThistle = 14204888,
	b2_colorTomato = 16737095,
	b2_colorTurquoise = 4251856,
	b2_colorViolet = 15631086,
	b2_colorWheat = 16113331,
	b2_colorWhite = 16777215,
	b2_colorWhiteSmoke = 16119285,
	b2_colorYellow = 16776960,
	b2_colorYellowGreen = 10145074,
	b2_colorBox2DRed = 14430514,
	b2_colorBox2DBlue = 3190463,
	b2_colorBox2DGreen = 9226532,
	b2_colorBox2DYellow = 16772748,
	b2_replayQueryOverlapAABB = 0,
	b2_replayQueryOverlapShape = 1,
	b2_replayQueryCastRay = 2,
	b2_replayQueryCastShape = 3,
	b2_replayQueryCollideMover = 4,
	b2_replayQueryCastRayClosest = 5,
	b2_replayQueryCastMover = 6,
	B2_NULL_INDEX = -1,
	B2_ENABLE_VALIDATION = 0,
	B2_VERSION_MAJOR = 3,
	B2_VERSION_MINOR = 2,
	B2_VERSION_REVISION = 0,
	B2_HASH_INIT = 5381,
	B2_PI = 3.14159265359,
	B2_MAX_POLYGON_VERTICES = 8,
	B2_MAX_WORKERS = 32,
	B2_MAX_TASKS = 256,
	B2_GRAPH_COLOR_COUNT = 24,
	B2_MAX_WORLDS = 128,
	B2_NAME_LENGTH = 10,
	B2_MAX_ROTATION = 0.78539816339750002,
	B2_CONTACT_RECYCLE_COS_ANGLE = 0.98,
	B2_AABB_MARGIN_FRACTION = 0.125,
	B2_TIME_TO_SLEEP = 0.5,
	B2_MAX_RESTITUTION_ITERATIONS = 63,
	B2_DEFAULT_CATEGORY_BITS = 1,
	B2_DEFAULT_MASK_BITS = 1.8446744073709552e+19

-- struct types; their values are sequences of their members
public constant
	b2Version = define_c_struct({{"major", C_INT}, {"minor", C_INT}, {"revision", C_INT}}),
	b2Vec2 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}}),
	b2CosSin = define_c_struct({{"cosine", C_FLOAT}, {"sine", C_FLOAT}}),
	b2Rot = define_c_struct({{"c", C_FLOAT}, {"s", C_FLOAT}}),
	b2Transform = define_c_struct({{"p", b2Vec2}, {"q", b2Rot}}),
	b2Mat22 = define_c_struct({{"cx", b2Vec2}, {"cy", b2Vec2}}),
	b2AABB = define_c_struct({{"lowerBound", b2Vec2}, {"upperBound", b2Vec2}}),
	b2Plane = define_c_struct({{"normal", b2Vec2}, {"offset", C_FLOAT}}),
	b2SimplexCache = define_c_struct({{"count", C_USHORT}, {"indexA", C_UCHAR, 3}, {"indexB", C_UCHAR, 3}}),
	b2Hull = define_c_struct({{"points", b2Vec2, 8}, {"count", C_INT}}),
	b2RayCastInput = define_c_struct({{"origin", b2Vec2}, {"translation", b2Vec2}, {"maxFraction", C_FLOAT}}),
	b2ShapeProxy = define_c_struct({{"points", b2Vec2, 8}, {"count", C_INT}, {"radius", C_FLOAT}}),
	b2ShapeCastInput = define_c_struct({{"proxy", b2ShapeProxy}, {"translation", b2Vec2}, {"maxFraction", C_FLOAT}, {"canEncroach", C_BOOL8}}),
	b2CastOutput = define_c_struct({{"normal", b2Vec2}, {"point", b2Vec2}, {"fraction", C_FLOAT}, {"iterations", C_INT}, {"hit", C_BOOL8}}),
	b2MassData = define_c_struct({{"mass", C_FLOAT}, {"center", b2Vec2}, {"rotationalInertia", C_FLOAT}}),
	b2Circle = define_c_struct({{"center", b2Vec2}, {"radius", C_FLOAT}}),
	b2Capsule = define_c_struct({{"center1", b2Vec2}, {"center2", b2Vec2}, {"radius", C_FLOAT}}),
	b2Polygon = define_c_struct({{"vertices", b2Vec2, 8}, {"normals", b2Vec2, 8}, {"centroid", b2Vec2}, {"radius", C_FLOAT}, {"count", C_INT}}),
	b2Segment = define_c_struct({{"point1", b2Vec2}, {"point2", b2Vec2}}),
	b2ChainSegment = define_c_struct({{"ghost1", b2Vec2}, {"segment", b2Segment}, {"ghost2", b2Vec2}, {"chainId", C_INT}}),
	b2SegmentDistanceResult = define_c_struct({{"closest1", b2Vec2}, {"closest2", b2Vec2}, {"fraction1", C_FLOAT}, {"fraction2", C_FLOAT}, {"distanceSquared", C_FLOAT}}),
	b2DistanceInput = define_c_struct({{"proxyA", b2ShapeProxy}, {"proxyB", b2ShapeProxy}, {"transform", b2Transform}, {"useRadii", C_BOOL8}}),
	b2DistanceOutput = define_c_struct({{"pointA", b2Vec2}, {"pointB", b2Vec2}, {"normal", b2Vec2}, {"distance", C_FLOAT}, {"iterations", C_INT}, {"simplexCount", C_INT}}),
	b2SimplexVertex = define_c_struct({{"wA", b2Vec2}, {"wB", b2Vec2}, {"w", b2Vec2}, {"a", C_FLOAT}, {"indexA", C_INT}, {"indexB", C_INT}}),
	b2Simplex = define_c_struct({{"v1", b2SimplexVertex}, {"v2", b2SimplexVertex}, {"v3", b2SimplexVertex}, {"count", C_INT}}),
	b2ShapeCastPairInput = define_c_struct({{"proxyA", b2ShapeProxy}, {"proxyB", b2ShapeProxy}, {"transform", b2Transform}, {"translationB", b2Vec2}, {"maxFraction", C_FLOAT}, {"canEncroach", C_BOOL8}}),
	b2Sweep = define_c_struct({{"localCenter", b2Vec2}, {"c1", b2Vec2}, {"c2", b2Vec2}, {"q1", b2Rot}, {"q2", b2Rot}}),
	b2TOIInput = define_c_struct({{"proxyA", b2ShapeProxy}, {"proxyB", b2ShapeProxy}, {"sweepA", b2Sweep}, {"sweepB", b2Sweep}, {"maxFraction", C_FLOAT}}),
	b2TOIOutput = define_c_struct({{"state", C_UINT}, {"point", b2Vec2}, {"normal", b2Vec2}, {"fraction", C_FLOAT}}),
	b2ManifoldPoint = define_c_struct({{"anchorA", b2Vec2}, {"anchorB", b2Vec2}, {"separation", C_FLOAT}, {"normalImpulse", C_FLOAT}, {"tangentImpulse", C_FLOAT}, {"totalNormalImpulse", C_FLOAT}, {"normalVelocity", C_FLOAT}, {"baseSeparation", C_FLOAT}, {"id", C_USHORT}, {"persisted", C_BOOL8}}),
	b2Manifold = define_c_struct({{"normal", b2Vec2}, {"rollingImpulse", C_FLOAT}, {"points", b2ManifoldPoint, 2}, {"pointCount", C_INT}}),
	b2LocalManifoldPoint = define_c_struct({{"point", b2Vec2}, {"separation", C_FLOAT}, {"id", C_USHORT}}),
	b2LocalManifold = define_c_struct({{"normal", b2Vec2}, {"points", b2LocalManifoldPoint, 2}, {"pointCount", C_INT}}),
	b2TreeStats = define_c_struct({{"nodeVisits", C_INT}, {"leafVisits", C_INT}}),
	b2BoxCastInput = define_c_struct({{"box", b2AABB}, {"translation", b2Vec2}, {"maxFraction", C_FLOAT}}),
	b2PlaneResult = define_c_struct({{"plane", b2Plane}, {"point", b2Vec2}, {"hit", C_BOOL8}}),
	b2CollisionPlane = define_c_struct({{"plane", b2Plane}, {"pushLimit", C_FLOAT}, {"push", C_FLOAT}, {"clipVelocity", C_BOOL8}}),
	b2PlaneSolverResult = define_c_struct({{"delta", b2Vec2}, {"iterationCount", C_INT}}),
	b2WorldId = define_c_struct({{"index1", C_USHORT}, {"generation", C_USHORT}}),
	b2BodyId = define_c_struct({{"index1", C_INT}, {"world0", C_USHORT}, {"generation", C_USHORT}}),
	b2ShapeId = define_c_struct({{"index1", C_INT}, {"world0", C_USHORT}, {"generation", C_USHORT}}),
	b2ChainId = define_c_struct({{"index1", C_INT}, {"world0", C_USHORT}, {"generation", C_USHORT}}),
	b2JointId = define_c_struct({{"index1", C_INT}, {"world0", C_USHORT}, {"generation", C_USHORT}}),
	b2ContactId = define_c_struct({{"index1", C_INT}, {"world0", C_USHORT}, {"padding", C_SHORT}, {"generation", C_UINT}}),
	b2RayResult = define_c_struct({{"shapeId", b2ShapeId}, {"point", b2Vec2}, {"normal", b2Vec2}, {"fraction", C_FLOAT}, {"nodeVisits", C_INT}, {"leafVisits", C_INT}, {"hit", C_BOOL8}}),
	b2Capacity = define_c_struct({{"staticShapeCount", C_INT}, {"dynamicShapeCount", C_INT}, {"staticBodyCount", C_INT}, {"dynamicBodyCount", C_INT}, {"contactCount", C_INT}, {"arenaByteCount", C_INT}}),
	b2WorldDef = define_c_struct({{"gravity", b2Vec2}, {"restitutionThreshold", C_FLOAT}, {"restitutionIterations", C_INT}, {"enableRestitutionPropagation", C_BOOL8}, {"hitEventThreshold", C_FLOAT}, {"contactHertz", C_FLOAT}, {"contactDampingRatio", C_FLOAT}, {"contactSpeed", C_FLOAT}, {"maximumLinearSpeed", C_FLOAT}, {"frictionCallback", C_POINTER}, {"restitutionCallback", C_POINTER}, {"enableSleep", C_BOOL8}, {"enableContinuous", C_BOOL8}, {"workerCount", C_INT}, {"enqueueTask", C_POINTER}, {"finishTask", C_POINTER}, {"userTaskContext", C_POINTER}, {"userData", C_POINTER}, {"capacity", b2Capacity}, {"internalValue", C_INT}}),
	b2MotionLocks = define_c_struct({{"linearX", C_BOOL8}, {"linearY", C_BOOL8}, {"angularZ", C_BOOL8}}),
	b2BodyDef = define_c_struct({{"type", C_UINT}, {"position", b2Vec2}, {"rotation", b2Rot}, {"linearVelocity", b2Vec2}, {"angularVelocity", C_FLOAT}, {"linearDamping", C_FLOAT}, {"angularDamping", C_FLOAT}, {"gravityScale", C_FLOAT}, {"sleepThreshold", C_FLOAT}, {"safetyFactor", C_FLOAT}, {"name", C_POINTER}, {"userData", C_POINTER}, {"motionLocks", b2MotionLocks}, {"enableSleep", C_BOOL8}, {"isAwake", C_BOOL8}, {"isBullet", C_BOOL8}, {"isEnabled", C_BOOL8}, {"allowFastRotation", C_BOOL8}, {"enableContactRecycling", C_BOOL8}, {"internalValue", C_INT}}),
	b2Filter = define_c_struct({{"categoryBits", C_UINT64}, {"maskBits", C_UINT64}, {"groupIndex", C_INT}}),
	b2QueryFilter = define_c_struct({{"categoryBits", C_UINT64}, {"maskBits", C_UINT64}}),
	b2SurfaceMaterial = define_c_struct({{"friction", C_FLOAT}, {"restitution", C_FLOAT}, {"rollingResistance", C_FLOAT}, {"tangentSpeed", C_FLOAT}, {"userMaterialId", C_UINT64}, {"customColor", C_UINT}}),
	b2ShapeDef = define_c_struct({{"userData", C_POINTER}, {"material", b2SurfaceMaterial}, {"density", C_FLOAT}, {"filter", b2Filter}, {"enableCustomFiltering", C_BOOL8}, {"isSensor", C_BOOL8}, {"enableSensorEvents", C_BOOL8}, {"enableContactEvents", C_BOOL8}, {"enableHitEvents", C_BOOL8}, {"enablePreSolveEvents", C_BOOL8}, {"invokeContactCreation", C_BOOL8}, {"updateBodyMass", C_BOOL8}, {"internalValue", C_INT}}),
	b2ChainDef = define_c_struct({{"userData", C_POINTER}, {"points", C_POINTER}, {"pointCount", C_INT}, {"ghost1", b2Vec2}, {"ghost2", b2Vec2}, {"materials", C_POINTER}, {"materialCount", C_INT}, {"filter", b2Filter}, {"isLoop", C_BOOL8}, {"enableSensorEvents", C_BOOL8}, {"internalValue", C_INT}}),
	b2Profile = define_c_struct({{"step", C_FLOAT}, {"pairs", C_FLOAT}, {"collide", C_FLOAT}, {"solve", C_FLOAT}, {"solverSetup", C_FLOAT}, {"constraints", C_FLOAT}, {"prepareConstraints", C_FLOAT}, {"integrateVelocities", C_FLOAT}, {"warmStart", C_FLOAT}, {"solveImpulses", C_FLOAT}, {"integratePositions", C_FLOAT}, {"relaxImpulses", C_FLOAT}, {"restitution", C_FLOAT}, {"storeImpulses", C_FLOAT}, {"splitIslands", C_FLOAT}, {"transforms", C_FLOAT}, {"sensorHits", C_FLOAT}, {"jointEvents", C_FLOAT}, {"hitEvents", C_FLOAT}, {"refit", C_FLOAT}, {"bullets", C_FLOAT}, {"sleepIslands", C_FLOAT}, {"sensors", C_FLOAT}}),
	b2Counters = define_c_struct({{"byteCount", C_SIZE_T}, {"bodyCount", C_INT}, {"shapeCount", C_INT}, {"contactCount", C_INT}, {"jointCount", C_INT}, {"islandCount", C_INT}, {"stackUsed", C_INT}, {"staticTreeHeight", C_INT}, {"treeHeight", C_INT}, {"taskCount", C_INT}, {"colorCounts", C_INT, 24}, {"awakeContactCount", C_INT}, {"recycledContactCount", C_INT}}),
	b2JointDef = define_c_struct({{"userData", C_POINTER}, {"bodyIdA", b2BodyId}, {"bodyIdB", b2BodyId}, {"localFrameA", b2Transform}, {"localFrameB", b2Transform}, {"forceThreshold", C_FLOAT}, {"torqueThreshold", C_FLOAT}, {"constraintHertz", C_FLOAT}, {"constraintDampingRatio", C_FLOAT}, {"drawScale", C_FLOAT}, {"collideConnected", C_BOOL8}}),
	b2DistanceJointDef = define_c_struct({{"base", b2JointDef}, {"length", C_FLOAT}, {"enableSpring", C_BOOL8}, {"lowerSpringForce", C_FLOAT}, {"upperSpringForce", C_FLOAT}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"enableLimit", C_BOOL8}, {"minLength", C_FLOAT}, {"maxLength", C_FLOAT}, {"enableMotor", C_BOOL8}, {"maxMotorForce", C_FLOAT}, {"motorSpeed", C_FLOAT}, {"internalValue", C_INT}}),
	b2FilterJointDef = define_c_struct({{"base", b2JointDef}, {"internalValue", C_INT}}),
	b2MotorJointDef = define_c_struct({{"base", b2JointDef}, {"linearVelocity", b2Vec2}, {"maxVelocityForce", C_FLOAT}, {"angularVelocity", C_FLOAT}, {"maxVelocityTorque", C_FLOAT}, {"linearHertz", C_FLOAT}, {"linearDampingRatio", C_FLOAT}, {"maxSpringForce", C_FLOAT}, {"angularHertz", C_FLOAT}, {"angularDampingRatio", C_FLOAT}, {"maxSpringTorque", C_FLOAT}, {"internalValue", C_INT}}),
	b2MoverJointDef = define_c_struct({{"base", b2JointDef}, {"linearVelocity", b2Vec2}, {"maxVelocityForce", b2Vec2}, {"internalValue", C_INT}}),
	b2PogoJointDef = define_c_struct({{"base", b2JointDef}, {"normal", b2Vec2}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"restLength", C_FLOAT}, {"maxTensionForce", C_FLOAT}, {"maxCompressionForce", C_FLOAT}, {"impulse", C_FLOAT}, {"velocity", C_FLOAT}, {"internalValue", C_INT}}),
	b2PrismaticJointDef = define_c_struct({{"base", b2JointDef}, {"enableSpring", C_BOOL8}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"targetTranslation", C_FLOAT}, {"enableLimit", C_BOOL8}, {"lowerTranslation", C_FLOAT}, {"upperTranslation", C_FLOAT}, {"enableMotor", C_BOOL8}, {"maxMotorForce", C_FLOAT}, {"motorSpeed", C_FLOAT}, {"internalValue", C_INT}}),
	b2RevoluteJointDef = define_c_struct({{"base", b2JointDef}, {"targetAngle", C_FLOAT}, {"enableSpring", C_BOOL8}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"enableLimit", C_BOOL8}, {"lowerAngle", C_FLOAT}, {"upperAngle", C_FLOAT}, {"enableMotor", C_BOOL8}, {"maxMotorTorque", C_FLOAT}, {"motorSpeed", C_FLOAT}, {"internalValue", C_INT}}),
	b2WeldJointDef = define_c_struct({{"base", b2JointDef}, {"linearHertz", C_FLOAT}, {"angularHertz", C_FLOAT}, {"linearDampingRatio", C_FLOAT}, {"angularDampingRatio", C_FLOAT}, {"internalValue", C_INT}}),
	b2WheelJointDef = define_c_struct({{"base", b2JointDef}, {"enableSpring", C_BOOL8}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"enableLimit", C_BOOL8}, {"lowerTranslation", C_FLOAT}, {"upperTranslation", C_FLOAT}, {"enableMotor", C_BOOL8}, {"maxMotorTorque", C_FLOAT}, {"motorSpeed", C_FLOAT}, {"internalValue", C_INT}}),
	b2ExplosionDef = define_c_struct({{"maskBits", C_UINT64}, {"position", b2Vec2}, {"radius", C_FLOAT}, {"falloff", C_FLOAT}, {"impulsePerLength", C_FLOAT}}),
	b2SensorBeginTouchEvent = define_c_struct({{"sensorShapeId", b2ShapeId}, {"visitorShapeId", b2ShapeId}}),
	b2SensorEndTouchEvent = define_c_struct({{"sensorShapeId", b2ShapeId}, {"visitorShapeId", b2ShapeId}}),
	b2SensorEvents = define_c_struct({{"beginEvents", C_POINTER}, {"endEvents", C_POINTER}, {"beginCount", C_INT}, {"endCount", C_INT}}),
	b2ContactBeginTouchEvent = define_c_struct({{"shapeIdA", b2ShapeId}, {"shapeIdB", b2ShapeId}, {"contactId", b2ContactId}}),
	b2ContactEndTouchEvent = define_c_struct({{"shapeIdA", b2ShapeId}, {"shapeIdB", b2ShapeId}, {"contactId", b2ContactId}}),
	b2ContactHitEvent = define_c_struct({{"shapeIdA", b2ShapeId}, {"shapeIdB", b2ShapeId}, {"contactId", b2ContactId}, {"point", b2Vec2}, {"normal", b2Vec2}, {"approachSpeed", C_FLOAT}}),
	b2ContactEvents = define_c_struct({{"beginEvents", C_POINTER}, {"endEvents", C_POINTER}, {"hitEvents", C_POINTER}, {"beginCount", C_INT}, {"endCount", C_INT}, {"hitCount", C_INT}}),
	b2BodyMoveEvent = define_c_struct({{"userData", C_POINTER}, {"transform", b2Transform}, {"bodyId", b2BodyId}, {"fellAsleep", C_BOOL8}}),
	b2BodyEvents = define_c_struct({{"moveEvents", C_POINTER}, {"moveCount", C_INT}}),
	b2JointEvent = define_c_struct({{"jointId", b2JointId}, {"userData", C_POINTER}}),
	b2JointEvents = define_c_struct({{"jointEvents", C_POINTER}, {"count", C_INT}}),
	b2ContactData = define_c_struct({{"contactId", b2ContactId}, {"shapeIdA", b2ShapeId}, {"shapeIdB", b2ShapeId}, {"manifold", b2Manifold}}),
	b2DebugDraw = define_c_struct({{"DrawPolygonFcn", C_POINTER}, {"DrawSolidPolygonFcn", C_POINTER}, {"DrawCircleFcn", C_POINTER}, {"DrawSolidCircleFcn", C_POINTER}, {"DrawSolidCapsuleFcn", C_POINTER}, {"DrawLineFcn", C_POINTER}, {"DrawTransformFcn", C_POINTER}, {"DrawPointFcn", C_POINTER}, {"DrawStringFcn", C_POINTER}, {"DrawBoundsFcn", C_POINTER}, {"drawingBounds", b2AABB}, {"forceScale", C_FLOAT}, {"jointScale", C_FLOAT}, {"drawContacts", C_BOOL8}, {"drawAnchorA", C_BOOL8}, {"drawShapes", C_BOOL8}, {"drawChainNormals", C_BOOL8}, {"drawJoints", C_BOOL8}, {"drawJointExtras", C_BOOL8}, {"drawBounds", C_BOOL8}, {"drawMass", C_BOOL8}, {"drawBodyNames", C_BOOL8}, {"drawGraphColors", C_BOOL8}, {"drawContactFeatures", C_BOOL8}, {"drawContactNormals", C_BOOL8}, {"drawContactForces", C_BOOL8}, {"drawFrictionForces", C_BOOL8}, {"drawIslands", C_BOOL8}, {"context", C_POINTER}}),
	b2ReplayInfo = define_c_struct({{"frameCount", C_INT}, {"workerCount", C_INT}, {"timeStep", C_FLOAT}, {"subStepCount", C_INT}, {"lengthScale", C_FLOAT}, {"bounds", b2AABB}}),
	b2ReplayQueryInfo = define_c_struct({{"type", C_UINT}, {"filter", b2QueryFilter}, {"aabb", b2AABB}, {"origin", b2Vec2}, {"translation", b2Vec2}, {"hitCount", C_INT}}),
	b2ReplayQueryHit = define_c_struct({{"shapeId", b2ShapeId}, {"point", b2Vec2}, {"normal", b2Vec2}, {"fraction", C_FLOAT}}),
	b2Pos = b2Vec2,
	b2WorldTransform = b2Transform,
	b2WorldCastOutput = b2CastOutput

-- the number of each struct's members, to get or set one in a sequence
public constant
	b2Version_major = 1,
	b2Version_minor = 2,
	b2Version_revision = 3,
	b2Vec2_x = 1,
	b2Vec2_y = 2,
	b2CosSin_cosine = 1,
	b2CosSin_sine = 2,
	b2Rot_c = 1,
	b2Rot_s = 2,
	b2Transform_p = 1,
	b2Transform_q = 2,
	b2Mat22_cx = 1,
	b2Mat22_cy = 2,
	b2AABB_lowerBound = 1,
	b2AABB_upperBound = 2,
	b2Plane_normal = 1,
	b2Plane_offset = 2,
	b2SimplexCache_count = 1,
	b2SimplexCache_indexA = 2,
	b2SimplexCache_indexB = 3,
	b2Hull_points = 1,
	b2Hull_count = 2,
	b2RayCastInput_origin = 1,
	b2RayCastInput_translation = 2,
	b2RayCastInput_maxFraction = 3,
	b2ShapeProxy_points = 1,
	b2ShapeProxy_count = 2,
	b2ShapeProxy_radius = 3,
	b2ShapeCastInput_proxy = 1,
	b2ShapeCastInput_translation = 2,
	b2ShapeCastInput_maxFraction = 3,
	b2ShapeCastInput_canEncroach = 4,
	b2CastOutput_normal = 1,
	b2CastOutput_point = 2,
	b2CastOutput_fraction = 3,
	b2CastOutput_iterations = 4,
	b2CastOutput_hit = 5,
	b2MassData_mass = 1,
	b2MassData_center = 2,
	b2MassData_rotationalInertia = 3,
	b2Circle_center = 1,
	b2Circle_radius = 2,
	b2Capsule_center1 = 1,
	b2Capsule_center2 = 2,
	b2Capsule_radius = 3,
	b2Polygon_vertices = 1,
	b2Polygon_normals = 2,
	b2Polygon_centroid = 3,
	b2Polygon_radius = 4,
	b2Polygon_count = 5,
	b2Segment_point1 = 1,
	b2Segment_point2 = 2,
	b2ChainSegment_ghost1 = 1,
	b2ChainSegment_segment = 2,
	b2ChainSegment_ghost2 = 3,
	b2ChainSegment_chainId = 4,
	b2SegmentDistanceResult_closest1 = 1,
	b2SegmentDistanceResult_closest2 = 2,
	b2SegmentDistanceResult_fraction1 = 3,
	b2SegmentDistanceResult_fraction2 = 4,
	b2SegmentDistanceResult_distanceSquared = 5,
	b2DistanceInput_proxyA = 1,
	b2DistanceInput_proxyB = 2,
	b2DistanceInput_transform = 3,
	b2DistanceInput_useRadii = 4,
	b2DistanceOutput_pointA = 1,
	b2DistanceOutput_pointB = 2,
	b2DistanceOutput_normal = 3,
	b2DistanceOutput_distance = 4,
	b2DistanceOutput_iterations = 5,
	b2DistanceOutput_simplexCount = 6,
	b2SimplexVertex_wA = 1,
	b2SimplexVertex_wB = 2,
	b2SimplexVertex_w = 3,
	b2SimplexVertex_a = 4,
	b2SimplexVertex_indexA = 5,
	b2SimplexVertex_indexB = 6,
	b2Simplex_v1 = 1,
	b2Simplex_v2 = 2,
	b2Simplex_v3 = 3,
	b2Simplex_count = 4,
	b2ShapeCastPairInput_proxyA = 1,
	b2ShapeCastPairInput_proxyB = 2,
	b2ShapeCastPairInput_transform = 3,
	b2ShapeCastPairInput_translationB = 4,
	b2ShapeCastPairInput_maxFraction = 5,
	b2ShapeCastPairInput_canEncroach = 6,
	b2Sweep_localCenter = 1,
	b2Sweep_c1 = 2,
	b2Sweep_c2 = 3,
	b2Sweep_q1 = 4,
	b2Sweep_q2 = 5,
	b2TOIInput_proxyA = 1,
	b2TOIInput_proxyB = 2,
	b2TOIInput_sweepA = 3,
	b2TOIInput_sweepB = 4,
	b2TOIInput_maxFraction = 5,
	b2TOIOutput_state = 1,
	b2TOIOutput_point = 2,
	b2TOIOutput_normal = 3,
	b2TOIOutput_fraction = 4,
	b2ManifoldPoint_anchorA = 1,
	b2ManifoldPoint_anchorB = 2,
	b2ManifoldPoint_separation = 3,
	b2ManifoldPoint_normalImpulse = 4,
	b2ManifoldPoint_tangentImpulse = 5,
	b2ManifoldPoint_totalNormalImpulse = 6,
	b2ManifoldPoint_normalVelocity = 7,
	b2ManifoldPoint_baseSeparation = 8,
	b2ManifoldPoint_id = 9,
	b2ManifoldPoint_persisted = 10,
	b2Manifold_normal = 1,
	b2Manifold_rollingImpulse = 2,
	b2Manifold_points = 3,
	b2Manifold_pointCount = 4,
	b2LocalManifoldPoint_point = 1,
	b2LocalManifoldPoint_separation = 2,
	b2LocalManifoldPoint_id = 3,
	b2LocalManifold_normal = 1,
	b2LocalManifold_points = 2,
	b2LocalManifold_pointCount = 3,
	b2TreeStats_nodeVisits = 1,
	b2TreeStats_leafVisits = 2,
	b2BoxCastInput_box = 1,
	b2BoxCastInput_translation = 2,
	b2BoxCastInput_maxFraction = 3,
	b2PlaneResult_plane = 1,
	b2PlaneResult_point = 2,
	b2PlaneResult_hit = 3,
	b2CollisionPlane_plane = 1,
	b2CollisionPlane_pushLimit = 2,
	b2CollisionPlane_push = 3,
	b2CollisionPlane_clipVelocity = 4,
	b2PlaneSolverResult_delta = 1,
	b2PlaneSolverResult_iterationCount = 2,
	b2WorldId_index1 = 1,
	b2WorldId_generation = 2,
	b2BodyId_index1 = 1,
	b2BodyId_world0 = 2,
	b2BodyId_generation = 3,
	b2ShapeId_index1 = 1,
	b2ShapeId_world0 = 2,
	b2ShapeId_generation = 3,
	b2ChainId_index1 = 1,
	b2ChainId_world0 = 2,
	b2ChainId_generation = 3,
	b2JointId_index1 = 1,
	b2JointId_world0 = 2,
	b2JointId_generation = 3,
	b2ContactId_index1 = 1,
	b2ContactId_world0 = 2,
	b2ContactId_padding = 3,
	b2ContactId_generation = 4,
	b2RayResult_shapeId = 1,
	b2RayResult_point = 2,
	b2RayResult_normal = 3,
	b2RayResult_fraction = 4,
	b2RayResult_nodeVisits = 5,
	b2RayResult_leafVisits = 6,
	b2RayResult_hit = 7,
	b2Capacity_staticShapeCount = 1,
	b2Capacity_dynamicShapeCount = 2,
	b2Capacity_staticBodyCount = 3,
	b2Capacity_dynamicBodyCount = 4,
	b2Capacity_contactCount = 5,
	b2Capacity_arenaByteCount = 6,
	b2WorldDef_gravity = 1,
	b2WorldDef_restitutionThreshold = 2,
	b2WorldDef_restitutionIterations = 3,
	b2WorldDef_enableRestitutionPropagation = 4,
	b2WorldDef_hitEventThreshold = 5,
	b2WorldDef_contactHertz = 6,
	b2WorldDef_contactDampingRatio = 7,
	b2WorldDef_contactSpeed = 8,
	b2WorldDef_maximumLinearSpeed = 9,
	b2WorldDef_frictionCallback = 10,
	b2WorldDef_restitutionCallback = 11,
	b2WorldDef_enableSleep = 12,
	b2WorldDef_enableContinuous = 13,
	b2WorldDef_workerCount = 14,
	b2WorldDef_enqueueTask = 15,
	b2WorldDef_finishTask = 16,
	b2WorldDef_userTaskContext = 17,
	b2WorldDef_userData = 18,
	b2WorldDef_capacity = 19,
	b2WorldDef_internalValue = 20,
	b2MotionLocks_linearX = 1,
	b2MotionLocks_linearY = 2,
	b2MotionLocks_angularZ = 3,
	b2BodyDef_type = 1,
	b2BodyDef_position = 2,
	b2BodyDef_rotation = 3,
	b2BodyDef_linearVelocity = 4,
	b2BodyDef_angularVelocity = 5,
	b2BodyDef_linearDamping = 6,
	b2BodyDef_angularDamping = 7,
	b2BodyDef_gravityScale = 8,
	b2BodyDef_sleepThreshold = 9,
	b2BodyDef_safetyFactor = 10,
	b2BodyDef_name = 11,
	b2BodyDef_userData = 12,
	b2BodyDef_motionLocks = 13,
	b2BodyDef_enableSleep = 14,
	b2BodyDef_isAwake = 15,
	b2BodyDef_isBullet = 16,
	b2BodyDef_isEnabled = 17,
	b2BodyDef_allowFastRotation = 18,
	b2BodyDef_enableContactRecycling = 19,
	b2BodyDef_internalValue = 20,
	b2Filter_categoryBits = 1,
	b2Filter_maskBits = 2,
	b2Filter_groupIndex = 3,
	b2QueryFilter_categoryBits = 1,
	b2QueryFilter_maskBits = 2,
	b2SurfaceMaterial_friction = 1,
	b2SurfaceMaterial_restitution = 2,
	b2SurfaceMaterial_rollingResistance = 3,
	b2SurfaceMaterial_tangentSpeed = 4,
	b2SurfaceMaterial_userMaterialId = 5,
	b2SurfaceMaterial_customColor = 6,
	b2ShapeDef_userData = 1,
	b2ShapeDef_material = 2,
	b2ShapeDef_density = 3,
	b2ShapeDef_filter = 4,
	b2ShapeDef_enableCustomFiltering = 5,
	b2ShapeDef_isSensor = 6,
	b2ShapeDef_enableSensorEvents = 7,
	b2ShapeDef_enableContactEvents = 8,
	b2ShapeDef_enableHitEvents = 9,
	b2ShapeDef_enablePreSolveEvents = 10,
	b2ShapeDef_invokeContactCreation = 11,
	b2ShapeDef_updateBodyMass = 12,
	b2ShapeDef_internalValue = 13,
	b2ChainDef_userData = 1,
	b2ChainDef_points = 2,
	b2ChainDef_pointCount = 3,
	b2ChainDef_ghost1 = 4,
	b2ChainDef_ghost2 = 5,
	b2ChainDef_materials = 6,
	b2ChainDef_materialCount = 7,
	b2ChainDef_filter = 8,
	b2ChainDef_isLoop = 9,
	b2ChainDef_enableSensorEvents = 10,
	b2ChainDef_internalValue = 11,
	b2Profile_step = 1,
	b2Profile_pairs = 2,
	b2Profile_collide = 3,
	b2Profile_solve = 4,
	b2Profile_solverSetup = 5,
	b2Profile_constraints = 6,
	b2Profile_prepareConstraints = 7,
	b2Profile_integrateVelocities = 8,
	b2Profile_warmStart = 9,
	b2Profile_solveImpulses = 10,
	b2Profile_integratePositions = 11,
	b2Profile_relaxImpulses = 12,
	b2Profile_restitution = 13,
	b2Profile_storeImpulses = 14,
	b2Profile_splitIslands = 15,
	b2Profile_transforms = 16,
	b2Profile_sensorHits = 17,
	b2Profile_jointEvents = 18,
	b2Profile_hitEvents = 19,
	b2Profile_refit = 20,
	b2Profile_bullets = 21,
	b2Profile_sleepIslands = 22,
	b2Profile_sensors = 23,
	b2Counters_byteCount = 1,
	b2Counters_bodyCount = 2,
	b2Counters_shapeCount = 3,
	b2Counters_contactCount = 4,
	b2Counters_jointCount = 5,
	b2Counters_islandCount = 6,
	b2Counters_stackUsed = 7,
	b2Counters_staticTreeHeight = 8,
	b2Counters_treeHeight = 9,
	b2Counters_taskCount = 10,
	b2Counters_colorCounts = 11,
	b2Counters_awakeContactCount = 12,
	b2Counters_recycledContactCount = 13,
	b2JointDef_userData = 1,
	b2JointDef_bodyIdA = 2,
	b2JointDef_bodyIdB = 3,
	b2JointDef_localFrameA = 4,
	b2JointDef_localFrameB = 5,
	b2JointDef_forceThreshold = 6,
	b2JointDef_torqueThreshold = 7,
	b2JointDef_constraintHertz = 8,
	b2JointDef_constraintDampingRatio = 9,
	b2JointDef_drawScale = 10,
	b2JointDef_collideConnected = 11,
	b2DistanceJointDef_base = 1,
	b2DistanceJointDef_length = 2,
	b2DistanceJointDef_enableSpring = 3,
	b2DistanceJointDef_lowerSpringForce = 4,
	b2DistanceJointDef_upperSpringForce = 5,
	b2DistanceJointDef_hertz = 6,
	b2DistanceJointDef_dampingRatio = 7,
	b2DistanceJointDef_enableLimit = 8,
	b2DistanceJointDef_minLength = 9,
	b2DistanceJointDef_maxLength = 10,
	b2DistanceJointDef_enableMotor = 11,
	b2DistanceJointDef_maxMotorForce = 12,
	b2DistanceJointDef_motorSpeed = 13,
	b2DistanceJointDef_internalValue = 14,
	b2FilterJointDef_base = 1,
	b2FilterJointDef_internalValue = 2,
	b2MotorJointDef_base = 1,
	b2MotorJointDef_linearVelocity = 2,
	b2MotorJointDef_maxVelocityForce = 3,
	b2MotorJointDef_angularVelocity = 4,
	b2MotorJointDef_maxVelocityTorque = 5,
	b2MotorJointDef_linearHertz = 6,
	b2MotorJointDef_linearDampingRatio = 7,
	b2MotorJointDef_maxSpringForce = 8,
	b2MotorJointDef_angularHertz = 9,
	b2MotorJointDef_angularDampingRatio = 10,
	b2MotorJointDef_maxSpringTorque = 11,
	b2MotorJointDef_internalValue = 12,
	b2MoverJointDef_base = 1,
	b2MoverJointDef_linearVelocity = 2,
	b2MoverJointDef_maxVelocityForce = 3,
	b2MoverJointDef_internalValue = 4,
	b2PogoJointDef_base = 1,
	b2PogoJointDef_normal = 2,
	b2PogoJointDef_hertz = 3,
	b2PogoJointDef_dampingRatio = 4,
	b2PogoJointDef_restLength = 5,
	b2PogoJointDef_maxTensionForce = 6,
	b2PogoJointDef_maxCompressionForce = 7,
	b2PogoJointDef_impulse = 8,
	b2PogoJointDef_velocity = 9,
	b2PogoJointDef_internalValue = 10,
	b2PrismaticJointDef_base = 1,
	b2PrismaticJointDef_enableSpring = 2,
	b2PrismaticJointDef_hertz = 3,
	b2PrismaticJointDef_dampingRatio = 4,
	b2PrismaticJointDef_targetTranslation = 5,
	b2PrismaticJointDef_enableLimit = 6,
	b2PrismaticJointDef_lowerTranslation = 7,
	b2PrismaticJointDef_upperTranslation = 8,
	b2PrismaticJointDef_enableMotor = 9,
	b2PrismaticJointDef_maxMotorForce = 10,
	b2PrismaticJointDef_motorSpeed = 11,
	b2PrismaticJointDef_internalValue = 12,
	b2RevoluteJointDef_base = 1,
	b2RevoluteJointDef_targetAngle = 2,
	b2RevoluteJointDef_enableSpring = 3,
	b2RevoluteJointDef_hertz = 4,
	b2RevoluteJointDef_dampingRatio = 5,
	b2RevoluteJointDef_enableLimit = 6,
	b2RevoluteJointDef_lowerAngle = 7,
	b2RevoluteJointDef_upperAngle = 8,
	b2RevoluteJointDef_enableMotor = 9,
	b2RevoluteJointDef_maxMotorTorque = 10,
	b2RevoluteJointDef_motorSpeed = 11,
	b2RevoluteJointDef_internalValue = 12,
	b2WeldJointDef_base = 1,
	b2WeldJointDef_linearHertz = 2,
	b2WeldJointDef_angularHertz = 3,
	b2WeldJointDef_linearDampingRatio = 4,
	b2WeldJointDef_angularDampingRatio = 5,
	b2WeldJointDef_internalValue = 6,
	b2WheelJointDef_base = 1,
	b2WheelJointDef_enableSpring = 2,
	b2WheelJointDef_hertz = 3,
	b2WheelJointDef_dampingRatio = 4,
	b2WheelJointDef_enableLimit = 5,
	b2WheelJointDef_lowerTranslation = 6,
	b2WheelJointDef_upperTranslation = 7,
	b2WheelJointDef_enableMotor = 8,
	b2WheelJointDef_maxMotorTorque = 9,
	b2WheelJointDef_motorSpeed = 10,
	b2WheelJointDef_internalValue = 11,
	b2ExplosionDef_maskBits = 1,
	b2ExplosionDef_position = 2,
	b2ExplosionDef_radius = 3,
	b2ExplosionDef_falloff = 4,
	b2ExplosionDef_impulsePerLength = 5,
	b2SensorBeginTouchEvent_sensorShapeId = 1,
	b2SensorBeginTouchEvent_visitorShapeId = 2,
	b2SensorEndTouchEvent_sensorShapeId = 1,
	b2SensorEndTouchEvent_visitorShapeId = 2,
	b2SensorEvents_beginEvents = 1,
	b2SensorEvents_endEvents = 2,
	b2SensorEvents_beginCount = 3,
	b2SensorEvents_endCount = 4,
	b2ContactBeginTouchEvent_shapeIdA = 1,
	b2ContactBeginTouchEvent_shapeIdB = 2,
	b2ContactBeginTouchEvent_contactId = 3,
	b2ContactEndTouchEvent_shapeIdA = 1,
	b2ContactEndTouchEvent_shapeIdB = 2,
	b2ContactEndTouchEvent_contactId = 3,
	b2ContactHitEvent_shapeIdA = 1,
	b2ContactHitEvent_shapeIdB = 2,
	b2ContactHitEvent_contactId = 3,
	b2ContactHitEvent_point = 4,
	b2ContactHitEvent_normal = 5,
	b2ContactHitEvent_approachSpeed = 6,
	b2ContactEvents_beginEvents = 1,
	b2ContactEvents_endEvents = 2,
	b2ContactEvents_hitEvents = 3,
	b2ContactEvents_beginCount = 4,
	b2ContactEvents_endCount = 5,
	b2ContactEvents_hitCount = 6,
	b2BodyMoveEvent_userData = 1,
	b2BodyMoveEvent_transform = 2,
	b2BodyMoveEvent_bodyId = 3,
	b2BodyMoveEvent_fellAsleep = 4,
	b2BodyEvents_moveEvents = 1,
	b2BodyEvents_moveCount = 2,
	b2JointEvent_jointId = 1,
	b2JointEvent_userData = 2,
	b2JointEvents_jointEvents = 1,
	b2JointEvents_count = 2,
	b2ContactData_contactId = 1,
	b2ContactData_shapeIdA = 2,
	b2ContactData_shapeIdB = 3,
	b2ContactData_manifold = 4,
	b2DebugDraw_DrawPolygonFcn = 1,
	b2DebugDraw_DrawSolidPolygonFcn = 2,
	b2DebugDraw_DrawCircleFcn = 3,
	b2DebugDraw_DrawSolidCircleFcn = 4,
	b2DebugDraw_DrawSolidCapsuleFcn = 5,
	b2DebugDraw_DrawLineFcn = 6,
	b2DebugDraw_DrawTransformFcn = 7,
	b2DebugDraw_DrawPointFcn = 8,
	b2DebugDraw_DrawStringFcn = 9,
	b2DebugDraw_DrawBoundsFcn = 10,
	b2DebugDraw_drawingBounds = 11,
	b2DebugDraw_forceScale = 12,
	b2DebugDraw_jointScale = 13,
	b2DebugDraw_drawContacts = 14,
	b2DebugDraw_drawAnchorA = 15,
	b2DebugDraw_drawShapes = 16,
	b2DebugDraw_drawChainNormals = 17,
	b2DebugDraw_drawJoints = 18,
	b2DebugDraw_drawJointExtras = 19,
	b2DebugDraw_drawBounds = 20,
	b2DebugDraw_drawMass = 21,
	b2DebugDraw_drawBodyNames = 22,
	b2DebugDraw_drawGraphColors = 23,
	b2DebugDraw_drawContactFeatures = 24,
	b2DebugDraw_drawContactNormals = 25,
	b2DebugDraw_drawContactForces = 26,
	b2DebugDraw_drawFrictionForces = 27,
	b2DebugDraw_drawIslands = 28,
	b2DebugDraw_context = 29,
	b2ReplayInfo_frameCount = 1,
	b2ReplayInfo_workerCount = 2,
	b2ReplayInfo_timeStep = 3,
	b2ReplayInfo_subStepCount = 4,
	b2ReplayInfo_lengthScale = 5,
	b2ReplayInfo_bounds = 6,
	b2ReplayQueryInfo_type = 1,
	b2ReplayQueryInfo_filter = 2,
	b2ReplayQueryInfo_aabb = 3,
	b2ReplayQueryInfo_origin = 4,
	b2ReplayQueryInfo_translation = 5,
	b2ReplayQueryInfo_hitCount = 6,
	b2ReplayQueryHit_shapeId = 1,
	b2ReplayQueryHit_point = 2,
	b2ReplayQueryHit_normal = 3,
	b2ReplayQueryHit_fraction = 4

-- a b2AllocCallbackFcn call-back that calls the routine rid
public function b2AllocCallbackFcn(integer rid)
	return call_back(rid, {C_SIZE_T, C_INT}, C_POINTER)
end function

-- a b2FreeCallbackFcn call-back that calls the routine rid
public function b2FreeCallbackFcn(integer rid)
	return call_back(rid, {C_POINTER, C_SIZE_T}, 0)
end function

-- a b2AssertCallbackFcn call-back that calls the routine rid
public function b2AssertCallbackFcn(integer rid)
	return call_back(rid, {C_STRING, C_STRING, C_INT}, C_INT)
end function

-- a b2LogCallbackFcn call-back that calls the routine rid
public function b2LogCallbackFcn(integer rid)
	return call_back(rid, {C_STRING}, 0)
end function

-- a b2TreeQueryCallbackFcn call-back that calls the routine rid
public function b2TreeQueryCallbackFcn(integer rid)
	return call_back(rid, {C_INT, C_UINT64, C_POINTER}, C_BOOL8)
end function

-- a b2TreeRayCastCallbackFcn call-back that calls the routine rid
public function b2TreeRayCastCallbackFcn(integer rid)
	return call_back(rid, {C_POINTER, C_INT, C_UINT64, C_POINTER}, C_FLOAT)
end function

-- a b2TreeBoxCastCallbackFcn call-back that calls the routine rid
public function b2TreeBoxCastCallbackFcn(integer rid)
	return call_back(rid, {C_POINTER, C_INT, C_UINT64, C_POINTER}, C_FLOAT)
end function

-- a b2TaskCallbackFcn call-back that calls the routine rid
public function b2TaskCallbackFcn(integer rid)
	return call_back(rid, {C_POINTER}, 0)
end function

-- a b2EnqueueTaskCallbackFcn call-back that calls the routine rid
public function b2EnqueueTaskCallbackFcn(integer rid)
	return call_back(rid, {C_POINTER, C_POINTER, C_POINTER}, C_POINTER)
end function

-- a b2FinishTaskCallbackFcn call-back that calls the routine rid
public function b2FinishTaskCallbackFcn(integer rid)
	return call_back(rid, {C_POINTER, C_POINTER}, 0)
end function

-- a b2FrictionCallbackFcn call-back that calls the routine rid
public function b2FrictionCallbackFcn(integer rid)
	return call_back(rid, {C_FLOAT, C_UINT64, C_FLOAT, C_UINT64}, C_FLOAT)
end function

-- a b2RestitutionCallbackFcn call-back that calls the routine rid
public function b2RestitutionCallbackFcn(integer rid)
	return call_back(rid, {C_FLOAT, C_UINT64, C_FLOAT, C_UINT64}, C_FLOAT)
end function

-- a b2CustomFilterCallbackFcn call-back that calls the routine rid
public function b2CustomFilterCallbackFcn(integer rid)
	return call_back(rid, {b2ShapeId, b2ShapeId, C_POINTER}, C_BOOL8)
end function

-- a b2PreSolveCallbackFcn call-back that calls the routine rid
public function b2PreSolveCallbackFcn(integer rid)
	return call_back(rid, {b2ShapeId, b2ShapeId, C_POINTER, C_POINTER}, 0)
end function

-- a b2PreContinuousCallbackFcn call-back that calls the routine rid
public function b2PreContinuousCallbackFcn(integer rid)
	return call_back(rid, {b2ShapeId, b2ShapeId, b2Vec2, b2Vec2, C_POINTER}, C_BOOL8)
end function

-- a b2OverlapResultCallbackFcn call-back that calls the routine rid
public function b2OverlapResultCallbackFcn(integer rid)
	return call_back(rid, {b2ShapeId, C_POINTER}, C_BOOL8)
end function

-- a b2CastResultCallbackFcn call-back that calls the routine rid
public function b2CastResultCallbackFcn(integer rid)
	return call_back(rid, {b2ShapeId, b2Vec2, b2Vec2, C_FLOAT, C_POINTER}, C_FLOAT)
end function

-- a b2PlaneResultCallbackFcn call-back that calls the routine rid
public function b2PlaneResultCallbackFcn(integer rid)
	return call_back(rid, {b2ShapeId, C_POINTER, C_POINTER}, C_BOOL8)
end function

-- For a struct that C reads through a pointer: x is a struct, a list of them, or
-- an address. Going into the first element depth times ends at a number for a
-- struct, and one level above it for a list.
function structs_(object x, integer depth)
	if atom(x) or length(x) = 0 then
		return x
	end if
	object first = x
	for i = 1 to depth do
		if atom(first) or length(first) = 0 then
			return {x}
		end if
		first = first[1]
	end for
	if atom(first) then
		return {x}
	end if
	return x
end function

constant b2SetAllocator_ = define_c_proc(lib_, "b2SetAllocator", {C_POINTER, C_POINTER})
public procedure b2SetAllocator(atom allocFcn, atom freeFcn)
	c_proc(b2SetAllocator_, {allocFcn, freeFcn})
end procedure

constant b2GetByteCount_ = define_c_func(lib_, "b2GetByteCount", {}, C_SIZE_T)
public function b2GetByteCount()
	return c_func(b2GetByteCount_, {})
end function

constant b2SetAssertCallback_ = define_c_proc(lib_, "b2SetAssertCallback", {C_POINTER})
public procedure b2SetAssertCallback(atom assertFcn)
	c_proc(b2SetAssertCallback_, {assertFcn})
end procedure

constant b2SetLogCallback_ = define_c_proc(lib_, "b2SetLogCallback", {C_POINTER})
public procedure b2SetLogCallback(atom logFcn)
	c_proc(b2SetLogCallback_, {logFcn})
end procedure

constant b2GetVersion_ = define_c_func(lib_, "b2GetVersion", {}, b2Version)
public function b2GetVersion()
	return c_func(b2GetVersion_, {})
end function

constant b2IsDoublePrecision_ = define_c_func(lib_, "b2IsDoublePrecision", {}, C_BOOL8)
public function b2IsDoublePrecision()
	return c_func(b2IsDoublePrecision_, {})
end function

constant b2IsAVX2Available_ = define_c_func(lib_, "b2IsAVX2Available", {}, C_BOOL8)
public function b2IsAVX2Available()
	return c_func(b2IsAVX2Available_, {})
end function

constant b2InternalAssert_ = define_c_func(lib_, "b2InternalAssert", {C_STRING, C_STRING, C_INT}, C_INT)
public function b2InternalAssert(object condition, object fileName, atom lineNumber)
	return c_func(b2InternalAssert_, {condition, fileName, lineNumber})
end function

constant b2GetTicks_ = define_c_func(lib_, "b2GetTicks", {}, C_UINT64)
public function b2GetTicks()
	return c_func(b2GetTicks_, {})
end function

constant b2GetMilliseconds_ = define_c_func(lib_, "b2GetMilliseconds", {C_UINT64}, C_FLOAT)
public function b2GetMilliseconds(atom ticks)
	return c_func(b2GetMilliseconds_, {ticks})
end function

constant b2GetMillisecondsAndReset_ = define_c_func(lib_, "b2GetMillisecondsAndReset", {C_POINTER}, C_FLOAT)
public function b2GetMillisecondsAndReset(atom ticks)
	return c_func(b2GetMillisecondsAndReset_, {ticks})
end function

constant b2Yield_ = define_c_proc(lib_, "b2Yield", {})
public procedure b2Yield()
	c_proc(b2Yield_, {})
end procedure

constant b2Hash_ = define_c_func(lib_, "b2Hash", {C_UINT, C_STRING, C_INT}, C_UINT)
public function b2Hash(atom hash_, object data, atom count)
	return c_func(b2Hash_, {hash_, data, count})
end function

constant b2IsValidRay_ = define_c_func(lib_, "b2IsValidRay", {{b2RayCastInput}}, C_BOOL8)
public function b2IsValidRay(object input)
	return c_func(b2IsValidRay_, {structs_(input, 2)})
end function

constant b2MakePolygon_ = define_c_func(lib_, "b2MakePolygon", {{b2Hull}, C_FLOAT}, b2Polygon)
public function b2MakePolygon(object hull, atom radius)
	return c_func(b2MakePolygon_, {structs_(hull, 3), radius})
end function

constant b2MakeOffsetPolygon_ = define_c_func(lib_, "b2MakeOffsetPolygon", {{b2Hull}, b2Vec2, b2Rot}, b2Polygon)
public function b2MakeOffsetPolygon(object hull, sequence position_, sequence rotation)
	return c_func(b2MakeOffsetPolygon_, {structs_(hull, 3), position_, rotation})
end function

constant b2MakeOffsetRoundedPolygon_ = define_c_func(lib_, "b2MakeOffsetRoundedPolygon", {{b2Hull}, b2Vec2, b2Rot, C_FLOAT}, b2Polygon)
public function b2MakeOffsetRoundedPolygon(object hull, sequence position_, sequence rotation, atom radius)
	return c_func(b2MakeOffsetRoundedPolygon_, {structs_(hull, 3), position_, rotation, radius})
end function

constant b2MakeSquare_ = define_c_func(lib_, "b2MakeSquare", {C_FLOAT}, b2Polygon)
public function b2MakeSquare(atom halfWidth)
	return c_func(b2MakeSquare_, {halfWidth})
end function

constant b2MakeBox_ = define_c_func(lib_, "b2MakeBox", {C_FLOAT, C_FLOAT}, b2Polygon)
public function b2MakeBox(atom halfWidth, atom halfHeight)
	return c_func(b2MakeBox_, {halfWidth, halfHeight})
end function

constant b2MakeRoundedBox_ = define_c_func(lib_, "b2MakeRoundedBox", {C_FLOAT, C_FLOAT, C_FLOAT}, b2Polygon)
public function b2MakeRoundedBox(atom halfWidth, atom halfHeight, atom radius)
	return c_func(b2MakeRoundedBox_, {halfWidth, halfHeight, radius})
end function

constant b2MakeOffsetBox_ = define_c_func(lib_, "b2MakeOffsetBox", {C_FLOAT, C_FLOAT, b2Vec2, b2Rot}, b2Polygon)
public function b2MakeOffsetBox(atom halfWidth, atom halfHeight, sequence center, sequence rotation)
	return c_func(b2MakeOffsetBox_, {halfWidth, halfHeight, center, rotation})
end function

constant b2MakeOffsetRoundedBox_ = define_c_func(lib_, "b2MakeOffsetRoundedBox", {C_FLOAT, C_FLOAT, b2Vec2, b2Rot, C_FLOAT}, b2Polygon)
public function b2MakeOffsetRoundedBox(atom halfWidth, atom halfHeight, sequence center, sequence rotation, atom radius)
	return c_func(b2MakeOffsetRoundedBox_, {halfWidth, halfHeight, center, rotation, radius})
end function

constant b2TransformPolygon_ = define_c_func(lib_, "b2TransformPolygon", {b2Transform, {b2Polygon}}, b2Polygon)
public function b2TransformPolygon(sequence transform, object polygon)
	return c_func(b2TransformPolygon_, {transform, structs_(polygon, 3)})
end function

constant b2ComputeCircleMass_ = define_c_func(lib_, "b2ComputeCircleMass", {{b2Circle}, C_FLOAT}, b2MassData)
public function b2ComputeCircleMass(object shape, atom density)
	return c_func(b2ComputeCircleMass_, {structs_(shape, 2), density})
end function

constant b2ComputeCapsuleMass_ = define_c_func(lib_, "b2ComputeCapsuleMass", {{b2Capsule}, C_FLOAT}, b2MassData)
public function b2ComputeCapsuleMass(object shape, atom density)
	return c_func(b2ComputeCapsuleMass_, {structs_(shape, 2), density})
end function

constant b2ComputePolygonMass_ = define_c_func(lib_, "b2ComputePolygonMass", {{b2Polygon}, C_FLOAT}, b2MassData)
public function b2ComputePolygonMass(object shape, atom density)
	return c_func(b2ComputePolygonMass_, {structs_(shape, 3), density})
end function

constant b2ComputeCircleBounds_ = define_c_func(lib_, "b2ComputeCircleBounds", {{b2Circle}, b2Transform}, b2AABB)
public function b2ComputeCircleBounds(object shape, sequence transform)
	return c_func(b2ComputeCircleBounds_, {structs_(shape, 2), transform})
end function

constant b2ComputeCapsuleBounds_ = define_c_func(lib_, "b2ComputeCapsuleBounds", {{b2Capsule}, b2Transform}, b2AABB)
public function b2ComputeCapsuleBounds(object shape, sequence transform)
	return c_func(b2ComputeCapsuleBounds_, {structs_(shape, 2), transform})
end function

constant b2ComputePolygonBounds_ = define_c_func(lib_, "b2ComputePolygonBounds", {{b2Polygon}, b2Transform}, b2AABB)
public function b2ComputePolygonBounds(object shape, sequence transform)
	return c_func(b2ComputePolygonBounds_, {structs_(shape, 3), transform})
end function

constant b2ComputeSegmentBounds_ = define_c_func(lib_, "b2ComputeSegmentBounds", {{b2Segment}, b2Transform}, b2AABB)
public function b2ComputeSegmentBounds(object shape, sequence transform)
	return c_func(b2ComputeSegmentBounds_, {structs_(shape, 2), transform})
end function

constant b2PointInCircle_ = define_c_func(lib_, "b2PointInCircle", {{b2Circle}, b2Vec2}, C_BOOL8)
public function b2PointInCircle(object shape, sequence point)
	return c_func(b2PointInCircle_, {structs_(shape, 2), point})
end function

constant b2PointInCapsule_ = define_c_func(lib_, "b2PointInCapsule", {{b2Capsule}, b2Vec2}, C_BOOL8)
public function b2PointInCapsule(object shape, sequence point)
	return c_func(b2PointInCapsule_, {structs_(shape, 2), point})
end function

constant b2PointInPolygon_ = define_c_func(lib_, "b2PointInPolygon", {{b2Polygon}, b2Vec2}, C_BOOL8)
public function b2PointInPolygon(object shape, sequence point)
	return c_func(b2PointInPolygon_, {structs_(shape, 3), point})
end function

constant b2CastRayCircle_ = define_c_func(lib_, "b2CastRayCircle", {{b2Circle}, {b2RayCastInput}}, b2CastOutput)
public function b2CastRayCircle(object shape, object input)
	return c_func(b2CastRayCircle_, {structs_(shape, 2), structs_(input, 2)})
end function

constant b2CastRayCapsule_ = define_c_func(lib_, "b2CastRayCapsule", {{b2Capsule}, {b2RayCastInput}}, b2CastOutput)
public function b2CastRayCapsule(object shape, object input)
	return c_func(b2CastRayCapsule_, {structs_(shape, 2), structs_(input, 2)})
end function

constant b2CastRaySegment_ = define_c_func(lib_, "b2CastRaySegment", {{b2Segment}, {b2RayCastInput}, C_BOOL8}, b2CastOutput)
public function b2CastRaySegment(object shape, object input, atom oneSided)
	return c_func(b2CastRaySegment_, {structs_(shape, 2), structs_(input, 2), oneSided})
end function

constant b2CastRayPolygon_ = define_c_func(lib_, "b2CastRayPolygon", {{b2Polygon}, {b2RayCastInput}}, b2CastOutput)
public function b2CastRayPolygon(object shape, object input)
	return c_func(b2CastRayPolygon_, {structs_(shape, 3), structs_(input, 2)})
end function

constant b2CastShapeCircle_ = define_c_func(lib_, "b2CastShapeCircle", {{b2Circle}, {b2ShapeCastInput}}, b2CastOutput)
public function b2CastShapeCircle(object shape, object input)
	return c_func(b2CastShapeCircle_, {structs_(shape, 2), structs_(input, 4)})
end function

constant b2CastShapeCapsule_ = define_c_func(lib_, "b2CastShapeCapsule", {{b2Capsule}, {b2ShapeCastInput}}, b2CastOutput)
public function b2CastShapeCapsule(object shape, object input)
	return c_func(b2CastShapeCapsule_, {structs_(shape, 2), structs_(input, 4)})
end function

constant b2CastShapeSegment_ = define_c_func(lib_, "b2CastShapeSegment", {{b2Segment}, {b2ShapeCastInput}}, b2CastOutput)
public function b2CastShapeSegment(object shape, object input)
	return c_func(b2CastShapeSegment_, {structs_(shape, 2), structs_(input, 4)})
end function

constant b2CastShapePolygon_ = define_c_func(lib_, "b2CastShapePolygon", {{b2Polygon}, {b2ShapeCastInput}}, b2CastOutput)
public function b2CastShapePolygon(object shape, object input)
	return c_func(b2CastShapePolygon_, {structs_(shape, 3), structs_(input, 4)})
end function

constant b2ComputeHull_ = define_c_func(lib_, "b2ComputeHull", {{b2Vec2}, C_INT}, b2Hull)
public function b2ComputeHull(object points, atom count)
	return c_func(b2ComputeHull_, {structs_(points, 1), count})
end function

constant b2ValidateHull_ = define_c_func(lib_, "b2ValidateHull", {{b2Hull}}, C_BOOL8)
public function b2ValidateHull(object hull)
	return c_func(b2ValidateHull_, {structs_(hull, 3)})
end function

constant b2ComputeSegmentDistance_ = define_c_func(lib_, "b2ComputeSegmentDistance", {b2Vec2, b2Vec2, b2Vec2, b2Vec2}, b2SegmentDistanceResult)
public function b2ComputeSegmentDistance(sequence p1, sequence q1, sequence p2, sequence q2)
	return c_func(b2ComputeSegmentDistance_, {p1, q1, p2, q2})
end function

constant b2ComputeShapeDistance_ = define_c_func(lib_, "b2ComputeShapeDistance", {{b2DistanceInput}, C_POINTER, C_POINTER, C_INT}, b2DistanceOutput)
public function b2ComputeShapeDistance(object input, atom cache, atom simplexes, atom simplexCapacity)
	return c_func(b2ComputeShapeDistance_, {structs_(input, 4), cache, simplexes, simplexCapacity})
end function

constant b2CastShape_ = define_c_func(lib_, "b2CastShape", {{b2ShapeCastPairInput}}, b2CastOutput)
public function b2CastShape(object input)
	return c_func(b2CastShape_, {structs_(input, 4)})
end function

constant b2MakeProxy_ = define_c_func(lib_, "b2MakeProxy", {{b2Vec2}, C_INT, C_FLOAT}, b2ShapeProxy)
public function b2MakeProxy(object points, atom count, atom radius)
	return c_func(b2MakeProxy_, {structs_(points, 1), count, radius})
end function

constant b2MakeOffsetProxy_ = define_c_func(lib_, "b2MakeOffsetProxy", {{b2Vec2}, C_INT, C_FLOAT, b2Vec2, b2Rot}, b2ShapeProxy)
public function b2MakeOffsetProxy(object points, atom count, atom radius, sequence position_, sequence rotation)
	return c_func(b2MakeOffsetProxy_, {structs_(points, 1), count, radius, position_, rotation})
end function

constant b2GetSweepTransform_ = define_c_func(lib_, "b2GetSweepTransform", {{b2Sweep}, C_FLOAT}, b2Transform)
public function b2GetSweepTransform(object sweep, atom time_)
	return c_func(b2GetSweepTransform_, {structs_(sweep, 2), time_})
end function

constant b2ComputeTimeOfImpact_ = define_c_func(lib_, "b2ComputeTimeOfImpact", {{b2TOIInput}}, b2TOIOutput)
public function b2ComputeTimeOfImpact(object input)
	return c_func(b2ComputeTimeOfImpact_, {structs_(input, 4)})
end function

constant b2CollideCircles_ = define_c_func(lib_, "b2CollideCircles", {{b2Circle}, {b2Circle}, b2Transform}, b2LocalManifold)
public function b2CollideCircles(object circleA, object circleB, sequence xf)
	return c_func(b2CollideCircles_, {structs_(circleA, 2), structs_(circleB, 2), xf})
end function

constant b2CollideCapsuleAndCircle_ = define_c_func(lib_, "b2CollideCapsuleAndCircle", {{b2Capsule}, {b2Circle}, b2Transform}, b2LocalManifold)
public function b2CollideCapsuleAndCircle(object capsuleA, object circleB, sequence xf)
	return c_func(b2CollideCapsuleAndCircle_, {structs_(capsuleA, 2), structs_(circleB, 2), xf})
end function

constant b2CollideSegmentAndCircle_ = define_c_func(lib_, "b2CollideSegmentAndCircle", {{b2Segment}, {b2Circle}, b2Transform}, b2LocalManifold)
public function b2CollideSegmentAndCircle(object segmentA, object circleB, sequence xf)
	return c_func(b2CollideSegmentAndCircle_, {structs_(segmentA, 2), structs_(circleB, 2), xf})
end function

constant b2CollidePolygonAndCircle_ = define_c_func(lib_, "b2CollidePolygonAndCircle", {{b2Polygon}, {b2Circle}, b2Transform}, b2LocalManifold)
public function b2CollidePolygonAndCircle(object polygonA, object circleB, sequence xf)
	return c_func(b2CollidePolygonAndCircle_, {structs_(polygonA, 3), structs_(circleB, 2), xf})
end function

constant b2CollideCapsules_ = define_c_func(lib_, "b2CollideCapsules", {{b2Capsule}, {b2Capsule}, b2Transform}, b2LocalManifold)
public function b2CollideCapsules(object capsuleA, object capsuleB, sequence xf)
	return c_func(b2CollideCapsules_, {structs_(capsuleA, 2), structs_(capsuleB, 2), xf})
end function

constant b2CollideSegmentAndCapsule_ = define_c_func(lib_, "b2CollideSegmentAndCapsule", {{b2Segment}, {b2Capsule}, b2Transform}, b2LocalManifold)
public function b2CollideSegmentAndCapsule(object segmentA, object capsuleB, sequence xf)
	return c_func(b2CollideSegmentAndCapsule_, {structs_(segmentA, 2), structs_(capsuleB, 2), xf})
end function

constant b2CollidePolygonAndCapsule_ = define_c_func(lib_, "b2CollidePolygonAndCapsule", {{b2Polygon}, {b2Capsule}, b2Transform}, b2LocalManifold)
public function b2CollidePolygonAndCapsule(object polygonA, object capsuleB, sequence xf)
	return c_func(b2CollidePolygonAndCapsule_, {structs_(polygonA, 3), structs_(capsuleB, 2), xf})
end function

constant b2CollidePolygons_ = define_c_func(lib_, "b2CollidePolygons", {{b2Polygon}, {b2Polygon}, b2Transform}, b2LocalManifold)
public function b2CollidePolygons(object polygonA, object polygonB, sequence xf)
	return c_func(b2CollidePolygons_, {structs_(polygonA, 3), structs_(polygonB, 3), xf})
end function

constant b2CollideSegmentAndPolygon_ = define_c_func(lib_, "b2CollideSegmentAndPolygon", {{b2Segment}, {b2Polygon}, b2Transform}, b2LocalManifold)
public function b2CollideSegmentAndPolygon(object segmentA, object polygonB, sequence xf)
	return c_func(b2CollideSegmentAndPolygon_, {structs_(segmentA, 2), structs_(polygonB, 3), xf})
end function

constant b2CollideChainSegmentAndCircle_ = define_c_func(lib_, "b2CollideChainSegmentAndCircle", {{b2ChainSegment}, {b2Circle}, b2Transform}, b2LocalManifold)
public function b2CollideChainSegmentAndCircle(object segmentA, object circleB, sequence xf)
	return c_func(b2CollideChainSegmentAndCircle_, {structs_(segmentA, 2), structs_(circleB, 2), xf})
end function

constant b2CollideChainSegmentAndCapsule_ = define_c_func(lib_, "b2CollideChainSegmentAndCapsule", {{b2ChainSegment}, {b2Capsule}, b2Transform, C_POINTER}, b2LocalManifold)
public function b2CollideChainSegmentAndCapsule(object segmentA, object capsuleB, sequence xf, atom cache)
	return c_func(b2CollideChainSegmentAndCapsule_, {structs_(segmentA, 2), structs_(capsuleB, 2), xf, cache})
end function

constant b2CollideChainSegmentAndPolygon_ = define_c_func(lib_, "b2CollideChainSegmentAndPolygon", {{b2ChainSegment}, {b2Polygon}, b2Transform, C_POINTER}, b2LocalManifold)
public function b2CollideChainSegmentAndPolygon(object segmentA, object polygonB, sequence xf, atom cache)
	return c_func(b2CollideChainSegmentAndPolygon_, {structs_(segmentA, 2), structs_(polygonB, 3), xf, cache})
end function

constant b2CreateDynamicTree_ = define_c_func(lib_, "b2CreateDynamicTree", {C_INT}, C_POINTER)
public function b2CreateDynamicTree(atom proxyCapacity)
	return c_func(b2CreateDynamicTree_, {proxyCapacity})
end function

constant b2DestroyDynamicTree_ = define_c_proc(lib_, "b2DestroyDynamicTree", {C_POINTER})
public procedure b2DestroyDynamicTree(atom tree)
	c_proc(b2DestroyDynamicTree_, {tree})
end procedure

constant b2CreateTreeProxy_ = define_c_func(lib_, "b2CreateTreeProxy", {C_POINTER, b2AABB, C_UINT64, C_UINT64}, C_INT)
public function b2CreateTreeProxy(atom tree, sequence aabb, atom categoryBits, atom userData)
	return c_func(b2CreateTreeProxy_, {tree, aabb, categoryBits, userData})
end function

constant b2DestroyTreeProxy_ = define_c_proc(lib_, "b2DestroyTreeProxy", {C_POINTER, C_INT})
public procedure b2DestroyTreeProxy(atom tree, atom proxyId)
	c_proc(b2DestroyTreeProxy_, {tree, proxyId})
end procedure

constant b2DynamicTree_MoveProxy_ = define_c_proc(lib_, "b2DynamicTree_MoveProxy", {C_POINTER, C_INT, b2AABB})
public procedure b2DynamicTree_MoveProxy(atom tree, atom proxyId, sequence aabb)
	c_proc(b2DynamicTree_MoveProxy_, {tree, proxyId, aabb})
end procedure

constant b2DynamicTree_SetCategoryBits_ = define_c_proc(lib_, "b2DynamicTree_SetCategoryBits", {C_POINTER, C_INT, C_UINT64})
public procedure b2DynamicTree_SetCategoryBits(atom tree, atom proxyId, atom categoryBits)
	c_proc(b2DynamicTree_SetCategoryBits_, {tree, proxyId, categoryBits})
end procedure

constant b2DynamicTree_GetCategoryBits_ = define_c_func(lib_, "b2DynamicTree_GetCategoryBits", {C_POINTER, C_INT}, C_UINT64)
public function b2DynamicTree_GetCategoryBits(atom tree, atom proxyId)
	return c_func(b2DynamicTree_GetCategoryBits_, {tree, proxyId})
end function

constant b2DynamicTree_OverlapAABB_ = define_c_func(lib_, "b2DynamicTree_OverlapAABB", {C_POINTER, b2AABB, C_UINT64, C_POINTER, C_POINTER}, b2TreeStats)
public function b2DynamicTree_OverlapAABB(atom tree, sequence aabb, atom maskBits, atom callback, atom context)
	return c_func(b2DynamicTree_OverlapAABB_, {tree, aabb, maskBits, callback, context})
end function

constant b2DynamicTree_OverlapAABBAll_ = define_c_func(lib_, "b2DynamicTree_OverlapAABBAll", {C_POINTER, b2AABB, C_POINTER, C_POINTER}, b2TreeStats)
public function b2DynamicTree_OverlapAABBAll(atom tree, sequence aabb, atom callback, atom context)
	return c_func(b2DynamicTree_OverlapAABBAll_, {tree, aabb, callback, context})
end function

constant b2DynamicTree_CastRay_ = define_c_func(lib_, "b2DynamicTree_CastRay", {C_POINTER, {b2RayCastInput}, C_UINT64, C_POINTER, C_POINTER}, b2TreeStats)
public function b2DynamicTree_CastRay(atom tree, object input, atom maskBits, atom callback, atom context)
	return c_func(b2DynamicTree_CastRay_, {tree, structs_(input, 2), maskBits, callback, context})
end function

constant b2DynamicTree_CastBox_ = define_c_func(lib_, "b2DynamicTree_CastBox", {C_POINTER, {b2BoxCastInput}, C_UINT64, C_POINTER, C_POINTER}, b2TreeStats)
public function b2DynamicTree_CastBox(atom tree, object input, atom maskBits, atom callback, atom context)
	return c_func(b2DynamicTree_CastBox_, {tree, structs_(input, 3), maskBits, callback, context})
end function

constant b2DynamicTree_GetHeight_ = define_c_func(lib_, "b2DynamicTree_GetHeight", {C_POINTER}, C_INT)
public function b2DynamicTree_GetHeight(atom tree)
	return c_func(b2DynamicTree_GetHeight_, {tree})
end function

constant b2DynamicTree_GetAreaRatio_ = define_c_func(lib_, "b2DynamicTree_GetAreaRatio", {C_POINTER}, C_FLOAT)
public function b2DynamicTree_GetAreaRatio(atom tree)
	return c_func(b2DynamicTree_GetAreaRatio_, {tree})
end function

constant b2DynamicTree_GetRootBounds_ = define_c_func(lib_, "b2DynamicTree_GetRootBounds", {C_POINTER}, b2AABB)
public function b2DynamicTree_GetRootBounds(atom tree)
	return c_func(b2DynamicTree_GetRootBounds_, {tree})
end function

constant b2DynamicTree_GetProxyCount_ = define_c_func(lib_, "b2DynamicTree_GetProxyCount", {C_POINTER}, C_INT)
public function b2DynamicTree_GetProxyCount(atom tree)
	return c_func(b2DynamicTree_GetProxyCount_, {tree})
end function

constant b2DynamicTree_GetByteCount_ = define_c_func(lib_, "b2DynamicTree_GetByteCount", {C_POINTER}, C_SIZE_T)
public function b2DynamicTree_GetByteCount(atom tree)
	return c_func(b2DynamicTree_GetByteCount_, {tree})
end function

constant b2DynamicTree_GetUserData_ = define_c_func(lib_, "b2DynamicTree_GetUserData", {C_POINTER, C_INT}, C_UINT64)
public function b2DynamicTree_GetUserData(atom tree, atom proxyId)
	return c_func(b2DynamicTree_GetUserData_, {tree, proxyId})
end function

constant b2DynamicTree_GetProxyBounds_ = define_c_func(lib_, "b2DynamicTree_GetProxyBounds", {C_POINTER, C_INT}, b2AABB)
public function b2DynamicTree_GetProxyBounds(atom tree, atom proxyId)
	return c_func(b2DynamicTree_GetProxyBounds_, {tree, proxyId})
end function

constant b2DynamicTree_Validate_ = define_c_proc(lib_, "b2DynamicTree_Validate", {C_POINTER})
public procedure b2DynamicTree_Validate(atom tree)
	c_proc(b2DynamicTree_Validate_, {tree})
end procedure

constant b2SolvePlanes_ = define_c_func(lib_, "b2SolvePlanes", {b2Vec2, C_POINTER, C_INT}, b2PlaneSolverResult)
public function b2SolvePlanes(sequence targetDelta, atom planes, atom count)
	return c_func(b2SolvePlanes_, {targetDelta, planes, count})
end function

constant b2ClipVector_ = define_c_func(lib_, "b2ClipVector", {b2Vec2, {b2CollisionPlane}, C_INT}, b2Vec2)
public function b2ClipVector(sequence vector, object planes, atom count)
	return c_func(b2ClipVector_, {vector, structs_(planes, 3), count})
end function

constant b2IsValidFloat_ = define_c_func(lib_, "b2IsValidFloat", {C_FLOAT}, C_BOOL8)
public function b2IsValidFloat(atom a)
	return c_func(b2IsValidFloat_, {a})
end function

constant b2IsValidVec2_ = define_c_func(lib_, "b2IsValidVec2", {b2Vec2}, C_BOOL8)
public function b2IsValidVec2(sequence v)
	return c_func(b2IsValidVec2_, {v})
end function

constant b2IsValidRot_ = define_c_func(lib_, "b2IsValidRot", {b2Rot}, C_BOOL8)
public function b2IsValidRot(sequence q)
	return c_func(b2IsValidRot_, {q})
end function

constant b2IsValidTransform_ = define_c_func(lib_, "b2IsValidTransform", {b2Transform}, C_BOOL8)
public function b2IsValidTransform(sequence t)
	return c_func(b2IsValidTransform_, {t})
end function

constant b2IsValidAABB_ = define_c_func(lib_, "b2IsValidAABB", {b2AABB}, C_BOOL8)
public function b2IsValidAABB(sequence aabb)
	return c_func(b2IsValidAABB_, {aabb})
end function

constant b2IsValidPlane_ = define_c_func(lib_, "b2IsValidPlane", {b2Plane}, C_BOOL8)
public function b2IsValidPlane(sequence a)
	return c_func(b2IsValidPlane_, {a})
end function

constant b2IsValidPos_ = define_c_func(lib_, "b2IsValidPos", {b2Vec2}, C_BOOL8)
public function b2IsValidPos(sequence p)
	return c_func(b2IsValidPos_, {p})
end function

constant b2IsValidWorldTransform_ = define_c_func(lib_, "b2IsValidWorldTransform", {b2Transform}, C_BOOL8)
public function b2IsValidWorldTransform(sequence t)
	return c_func(b2IsValidWorldTransform_, {t})
end function

constant b2Atan2_ = define_c_func(lib_, "b2Atan2", {C_FLOAT, C_FLOAT}, C_FLOAT)
public function b2Atan2(atom y, atom x)
	return c_func(b2Atan2_, {y, x})
end function

constant b2ComputeCosSin_ = define_c_func(lib_, "b2ComputeCosSin", {C_FLOAT}, b2CosSin)
public function b2ComputeCosSin(atom radians)
	return c_func(b2ComputeCosSin_, {radians})
end function

constant b2ComputeRotationBetweenUnitVectors_ = define_c_func(lib_, "b2ComputeRotationBetweenUnitVectors", {b2Vec2, b2Vec2}, b2Rot)
public function b2ComputeRotationBetweenUnitVectors(sequence v1, sequence v2)
	return c_func(b2ComputeRotationBetweenUnitVectors_, {v1, v2})
end function

constant b2SetLengthUnitsPerMeter_ = define_c_proc(lib_, "b2SetLengthUnitsPerMeter", {C_FLOAT})
public procedure b2SetLengthUnitsPerMeter(atom lengthUnits)
	c_proc(b2SetLengthUnitsPerMeter_, {lengthUnits})
end procedure

constant b2GetLengthUnitsPerMeter_ = define_c_func(lib_, "b2GetLengthUnitsPerMeter", {}, C_FLOAT)
public function b2GetLengthUnitsPerMeter()
	return c_func(b2GetLengthUnitsPerMeter_, {})
end function

constant b2DefaultWorldDef_ = define_c_func(lib_, "b2DefaultWorldDef", {}, b2WorldDef)
public function b2DefaultWorldDef()
	return c_func(b2DefaultWorldDef_, {})
end function

constant b2DefaultBodyDef_ = define_c_func(lib_, "b2DefaultBodyDef", {}, b2BodyDef)
public function b2DefaultBodyDef()
	return c_func(b2DefaultBodyDef_, {})
end function

constant b2DefaultFilter_ = define_c_func(lib_, "b2DefaultFilter", {}, b2Filter)
public function b2DefaultFilter()
	return c_func(b2DefaultFilter_, {})
end function

constant b2DefaultQueryFilter_ = define_c_func(lib_, "b2DefaultQueryFilter", {}, b2QueryFilter)
public function b2DefaultQueryFilter()
	return c_func(b2DefaultQueryFilter_, {})
end function

constant b2DefaultSurfaceMaterial_ = define_c_func(lib_, "b2DefaultSurfaceMaterial", {}, b2SurfaceMaterial)
public function b2DefaultSurfaceMaterial()
	return c_func(b2DefaultSurfaceMaterial_, {})
end function

constant b2DefaultShapeDef_ = define_c_func(lib_, "b2DefaultShapeDef", {}, b2ShapeDef)
public function b2DefaultShapeDef()
	return c_func(b2DefaultShapeDef_, {})
end function

constant b2DefaultChainDef_ = define_c_func(lib_, "b2DefaultChainDef", {}, b2ChainDef)
public function b2DefaultChainDef()
	return c_func(b2DefaultChainDef_, {})
end function

constant b2DefaultDistanceJointDef_ = define_c_func(lib_, "b2DefaultDistanceJointDef", {}, b2DistanceJointDef)
public function b2DefaultDistanceJointDef()
	return c_func(b2DefaultDistanceJointDef_, {})
end function

constant b2DefaultFilterJointDef_ = define_c_func(lib_, "b2DefaultFilterJointDef", {}, b2FilterJointDef)
public function b2DefaultFilterJointDef()
	return c_func(b2DefaultFilterJointDef_, {})
end function

constant b2DefaultMotorJointDef_ = define_c_func(lib_, "b2DefaultMotorJointDef", {}, b2MotorJointDef)
public function b2DefaultMotorJointDef()
	return c_func(b2DefaultMotorJointDef_, {})
end function

constant b2DefaultMoverJointDef_ = define_c_func(lib_, "b2DefaultMoverJointDef", {}, b2MoverJointDef)
public function b2DefaultMoverJointDef()
	return c_func(b2DefaultMoverJointDef_, {})
end function

constant b2DefaultPogoJointDef_ = define_c_func(lib_, "b2DefaultPogoJointDef", {}, b2PogoJointDef)
public function b2DefaultPogoJointDef()
	return c_func(b2DefaultPogoJointDef_, {})
end function

constant b2DefaultPrismaticJointDef_ = define_c_func(lib_, "b2DefaultPrismaticJointDef", {}, b2PrismaticJointDef)
public function b2DefaultPrismaticJointDef()
	return c_func(b2DefaultPrismaticJointDef_, {})
end function

constant b2DefaultRevoluteJointDef_ = define_c_func(lib_, "b2DefaultRevoluteJointDef", {}, b2RevoluteJointDef)
public function b2DefaultRevoluteJointDef()
	return c_func(b2DefaultRevoluteJointDef_, {})
end function

constant b2DefaultWeldJointDef_ = define_c_func(lib_, "b2DefaultWeldJointDef", {}, b2WeldJointDef)
public function b2DefaultWeldJointDef()
	return c_func(b2DefaultWeldJointDef_, {})
end function

constant b2DefaultWheelJointDef_ = define_c_func(lib_, "b2DefaultWheelJointDef", {}, b2WheelJointDef)
public function b2DefaultWheelJointDef()
	return c_func(b2DefaultWheelJointDef_, {})
end function

constant b2DefaultExplosionDef_ = define_c_func(lib_, "b2DefaultExplosionDef", {}, b2ExplosionDef)
public function b2DefaultExplosionDef()
	return c_func(b2DefaultExplosionDef_, {})
end function

constant b2GetGraphColor_ = define_c_func(lib_, "b2GetGraphColor", {C_INT}, C_UINT)
public function b2GetGraphColor(atom index)
	return c_func(b2GetGraphColor_, {index})
end function

constant b2DefaultDebugDraw_ = define_c_func(lib_, "b2DefaultDebugDraw", {}, b2DebugDraw)
public function b2DefaultDebugDraw()
	return c_func(b2DefaultDebugDraw_, {})
end function

constant b2CreateWorld_ = define_c_func(lib_, "b2CreateWorld", {{b2WorldDef}}, b2WorldId)
public function b2CreateWorld(object def)
	return c_func(b2CreateWorld_, {structs_(def, 2)})
end function

constant b2DestroyWorld_ = define_c_proc(lib_, "b2DestroyWorld", {b2WorldId})
public procedure b2DestroyWorld(sequence worldId)
	c_proc(b2DestroyWorld_, {worldId})
end procedure

constant b2World_IsValid_ = define_c_func(lib_, "b2World_IsValid", {b2WorldId}, C_BOOL8)
public function b2World_IsValid(sequence id)
	return c_func(b2World_IsValid_, {id})
end function

constant b2World_Step_ = define_c_proc(lib_, "b2World_Step", {b2WorldId, C_FLOAT, C_INT})
public procedure b2World_Step(sequence worldId, atom timeStep, atom subStepCount)
	c_proc(b2World_Step_, {worldId, timeStep, subStepCount})
end procedure

constant b2World_Draw_ = define_c_proc(lib_, "b2World_Draw", {b2WorldId, C_POINTER})
public procedure b2World_Draw(sequence worldId, atom draw)
	c_proc(b2World_Draw_, {worldId, draw})
end procedure

constant b2World_GetBounds_ = define_c_func(lib_, "b2World_GetBounds", {b2WorldId}, b2AABB)
public function b2World_GetBounds(sequence worldId)
	return c_func(b2World_GetBounds_, {worldId})
end function

constant b2World_GetBodyEvents_ = define_c_func(lib_, "b2World_GetBodyEvents", {b2WorldId}, b2BodyEvents)
public function b2World_GetBodyEvents(sequence worldId)
	return c_func(b2World_GetBodyEvents_, {worldId})
end function

constant b2World_GetSensorEvents_ = define_c_func(lib_, "b2World_GetSensorEvents", {b2WorldId}, b2SensorEvents)
public function b2World_GetSensorEvents(sequence worldId)
	return c_func(b2World_GetSensorEvents_, {worldId})
end function

constant b2World_GetContactEvents_ = define_c_func(lib_, "b2World_GetContactEvents", {b2WorldId}, b2ContactEvents)
public function b2World_GetContactEvents(sequence worldId)
	return c_func(b2World_GetContactEvents_, {worldId})
end function

constant b2World_GetJointEvents_ = define_c_func(lib_, "b2World_GetJointEvents", {b2WorldId}, b2JointEvents)
public function b2World_GetJointEvents(sequence worldId)
	return c_func(b2World_GetJointEvents_, {worldId})
end function

constant b2World_OverlapAABB_ = define_c_func(lib_, "b2World_OverlapAABB", {b2WorldId, b2Vec2, b2AABB, b2QueryFilter, C_POINTER, C_POINTER}, b2TreeStats)
public function b2World_OverlapAABB(sequence worldId, sequence origin, sequence aabb, sequence filter, atom fcn, atom context)
	return c_func(b2World_OverlapAABB_, {worldId, origin, aabb, filter, fcn, context})
end function

constant b2World_OverlapShape_ = define_c_func(lib_, "b2World_OverlapShape", {b2WorldId, b2Vec2, {b2ShapeProxy}, b2QueryFilter, C_POINTER, C_POINTER}, b2TreeStats)
public function b2World_OverlapShape(sequence worldId, sequence origin, object proxy, sequence filter, atom fcn, atom context)
	return c_func(b2World_OverlapShape_, {worldId, origin, structs_(proxy, 3), filter, fcn, context})
end function

constant b2World_CastRay_ = define_c_func(lib_, "b2World_CastRay", {b2WorldId, b2Vec2, b2Vec2, b2QueryFilter, C_POINTER, C_POINTER}, b2TreeStats)
public function b2World_CastRay(sequence worldId, sequence origin, sequence translation, sequence filter, atom fcn, atom context)
	return c_func(b2World_CastRay_, {worldId, origin, translation, filter, fcn, context})
end function

constant b2World_CastRayClosest_ = define_c_func(lib_, "b2World_CastRayClosest", {b2WorldId, b2Vec2, b2Vec2, b2QueryFilter}, b2RayResult)
public function b2World_CastRayClosest(sequence worldId, sequence origin, sequence translation, sequence filter)
	return c_func(b2World_CastRayClosest_, {worldId, origin, translation, filter})
end function

constant b2World_CastShape_ = define_c_func(lib_, "b2World_CastShape", {b2WorldId, b2Vec2, {b2ShapeProxy}, b2Vec2, b2QueryFilter, C_POINTER, C_POINTER}, b2TreeStats)
public function b2World_CastShape(sequence worldId, sequence origin, object proxy, sequence translation, sequence filter, atom fcn, atom context)
	return c_func(b2World_CastShape_, {worldId, origin, structs_(proxy, 3), translation, filter, fcn, context})
end function

constant b2World_CastMover_ = define_c_func(lib_, "b2World_CastMover", {b2WorldId, b2Vec2, {b2Capsule}, b2Vec2, b2QueryFilter}, C_FLOAT)
public function b2World_CastMover(sequence worldId, sequence origin, object mover, sequence translation, sequence filter)
	return c_func(b2World_CastMover_, {worldId, origin, structs_(mover, 2), translation, filter})
end function

constant b2World_CollideMover_ = define_c_proc(lib_, "b2World_CollideMover", {b2WorldId, b2Vec2, {b2Capsule}, b2QueryFilter, C_POINTER, C_POINTER})
public procedure b2World_CollideMover(sequence worldId, sequence origin, object mover, sequence filter, atom fcn, atom context)
	c_proc(b2World_CollideMover_, {worldId, origin, structs_(mover, 2), filter, fcn, context})
end procedure

constant b2World_EnableSleeping_ = define_c_proc(lib_, "b2World_EnableSleeping", {b2WorldId, C_BOOL8})
public procedure b2World_EnableSleeping(sequence worldId, atom flag)
	c_proc(b2World_EnableSleeping_, {worldId, flag})
end procedure

constant b2World_IsSleepingEnabled_ = define_c_func(lib_, "b2World_IsSleepingEnabled", {b2WorldId}, C_BOOL8)
public function b2World_IsSleepingEnabled(sequence worldId)
	return c_func(b2World_IsSleepingEnabled_, {worldId})
end function

constant b2World_EnableContinuous_ = define_c_proc(lib_, "b2World_EnableContinuous", {b2WorldId, C_BOOL8})
public procedure b2World_EnableContinuous(sequence worldId, atom flag)
	c_proc(b2World_EnableContinuous_, {worldId, flag})
end procedure

constant b2World_IsContinuousEnabled_ = define_c_func(lib_, "b2World_IsContinuousEnabled", {b2WorldId}, C_BOOL8)
public function b2World_IsContinuousEnabled(sequence worldId)
	return c_func(b2World_IsContinuousEnabled_, {worldId})
end function

constant b2World_SetRestitutionThreshold_ = define_c_proc(lib_, "b2World_SetRestitutionThreshold", {b2WorldId, C_FLOAT})
public procedure b2World_SetRestitutionThreshold(sequence worldId, atom value)
	c_proc(b2World_SetRestitutionThreshold_, {worldId, value})
end procedure

constant b2World_GetRestitutionThreshold_ = define_c_func(lib_, "b2World_GetRestitutionThreshold", {b2WorldId}, C_FLOAT)
public function b2World_GetRestitutionThreshold(sequence worldId)
	return c_func(b2World_GetRestitutionThreshold_, {worldId})
end function

constant b2World_SetRestitutionIterations_ = define_c_proc(lib_, "b2World_SetRestitutionIterations", {b2WorldId, C_INT})
public procedure b2World_SetRestitutionIterations(sequence worldId, atom iterations)
	c_proc(b2World_SetRestitutionIterations_, {worldId, iterations})
end procedure

constant b2World_GetRestitutionIterations_ = define_c_func(lib_, "b2World_GetRestitutionIterations", {b2WorldId}, C_INT)
public function b2World_GetRestitutionIterations(sequence worldId)
	return c_func(b2World_GetRestitutionIterations_, {worldId})
end function

constant b2World_EnableRestitutionPropagation_ = define_c_proc(lib_, "b2World_EnableRestitutionPropagation", {b2WorldId, C_BOOL8})
public procedure b2World_EnableRestitutionPropagation(sequence worldId, atom flag)
	c_proc(b2World_EnableRestitutionPropagation_, {worldId, flag})
end procedure

constant b2World_IsRestitutionPropagationEnabled_ = define_c_func(lib_, "b2World_IsRestitutionPropagationEnabled", {b2WorldId}, C_BOOL8)
public function b2World_IsRestitutionPropagationEnabled(sequence worldId)
	return c_func(b2World_IsRestitutionPropagationEnabled_, {worldId})
end function

constant b2World_SetHitEventThreshold_ = define_c_proc(lib_, "b2World_SetHitEventThreshold", {b2WorldId, C_FLOAT})
public procedure b2World_SetHitEventThreshold(sequence worldId, atom value)
	c_proc(b2World_SetHitEventThreshold_, {worldId, value})
end procedure

constant b2World_GetHitEventThreshold_ = define_c_func(lib_, "b2World_GetHitEventThreshold", {b2WorldId}, C_FLOAT)
public function b2World_GetHitEventThreshold(sequence worldId)
	return c_func(b2World_GetHitEventThreshold_, {worldId})
end function

constant b2World_SetCustomFilterCallback_ = define_c_proc(lib_, "b2World_SetCustomFilterCallback", {b2WorldId, C_POINTER, C_POINTER})
public procedure b2World_SetCustomFilterCallback(sequence worldId, atom fcn, atom context)
	c_proc(b2World_SetCustomFilterCallback_, {worldId, fcn, context})
end procedure

constant b2World_SetPreSolveCallback_ = define_c_proc(lib_, "b2World_SetPreSolveCallback", {b2WorldId, C_POINTER, C_POINTER, C_POINTER})
public procedure b2World_SetPreSolveCallback(sequence worldId, atom preSolveFcn, atom preContinuousFcn, atom context)
	c_proc(b2World_SetPreSolveCallback_, {worldId, preSolveFcn, preContinuousFcn, context})
end procedure

constant b2World_SetGravity_ = define_c_proc(lib_, "b2World_SetGravity", {b2WorldId, b2Vec2})
public procedure b2World_SetGravity(sequence worldId, sequence gravity)
	c_proc(b2World_SetGravity_, {worldId, gravity})
end procedure

constant b2World_GetGravity_ = define_c_func(lib_, "b2World_GetGravity", {b2WorldId}, b2Vec2)
public function b2World_GetGravity(sequence worldId)
	return c_func(b2World_GetGravity_, {worldId})
end function

constant b2World_Explode_ = define_c_proc(lib_, "b2World_Explode", {b2WorldId, {b2ExplosionDef}})
public procedure b2World_Explode(sequence worldId, object explosionDef)
	c_proc(b2World_Explode_, {worldId, structs_(explosionDef, 1)})
end procedure

constant b2World_SetContactTuning_ = define_c_proc(lib_, "b2World_SetContactTuning", {b2WorldId, C_FLOAT, C_FLOAT, C_FLOAT})
public procedure b2World_SetContactTuning(sequence worldId, atom hertz, atom dampingRatio, atom pushSpeed)
	c_proc(b2World_SetContactTuning_, {worldId, hertz, dampingRatio, pushSpeed})
end procedure

constant b2World_GetContactTuning_ = define_c_proc(lib_, "b2World_GetContactTuning", {b2WorldId, C_POINTER, C_POINTER, C_POINTER})
public procedure b2World_GetContactTuning(sequence worldId, atom hertz, atom dampingRatio, atom pushSpeed)
	c_proc(b2World_GetContactTuning_, {worldId, hertz, dampingRatio, pushSpeed})
end procedure

constant b2World_SetContactRecycleDistance_ = define_c_proc(lib_, "b2World_SetContactRecycleDistance", {b2WorldId, C_FLOAT})
public procedure b2World_SetContactRecycleDistance(sequence worldId, atom recycleDistance)
	c_proc(b2World_SetContactRecycleDistance_, {worldId, recycleDistance})
end procedure

constant b2World_GetContactRecycleDistance_ = define_c_func(lib_, "b2World_GetContactRecycleDistance", {b2WorldId}, C_FLOAT)
public function b2World_GetContactRecycleDistance(sequence worldId)
	return c_func(b2World_GetContactRecycleDistance_, {worldId})
end function

constant b2World_SetMaxLinearSpeed_ = define_c_proc(lib_, "b2World_SetMaxLinearSpeed", {b2WorldId, C_FLOAT})
public procedure b2World_SetMaxLinearSpeed(sequence worldId, atom maximumLinearSpeed)
	c_proc(b2World_SetMaxLinearSpeed_, {worldId, maximumLinearSpeed})
end procedure

constant b2World_GetMaxLinearSpeed_ = define_c_func(lib_, "b2World_GetMaxLinearSpeed", {b2WorldId}, C_FLOAT)
public function b2World_GetMaxLinearSpeed(sequence worldId)
	return c_func(b2World_GetMaxLinearSpeed_, {worldId})
end function

constant b2World_EnableWarmStarting_ = define_c_proc(lib_, "b2World_EnableWarmStarting", {b2WorldId, C_BOOL8})
public procedure b2World_EnableWarmStarting(sequence worldId, atom flag)
	c_proc(b2World_EnableWarmStarting_, {worldId, flag})
end procedure

constant b2World_IsWarmStartingEnabled_ = define_c_func(lib_, "b2World_IsWarmStartingEnabled", {b2WorldId}, C_BOOL8)
public function b2World_IsWarmStartingEnabled(sequence worldId)
	return c_func(b2World_IsWarmStartingEnabled_, {worldId})
end function

constant b2World_EnableSSE2Fallback_ = define_c_proc(lib_, "b2World_EnableSSE2Fallback", {b2WorldId, C_BOOL8})
public procedure b2World_EnableSSE2Fallback(sequence worldId, atom flag)
	c_proc(b2World_EnableSSE2Fallback_, {worldId, flag})
end procedure

constant b2World_GetAwakeBodyCount_ = define_c_func(lib_, "b2World_GetAwakeBodyCount", {b2WorldId}, C_INT)
public function b2World_GetAwakeBodyCount(sequence worldId)
	return c_func(b2World_GetAwakeBodyCount_, {worldId})
end function

constant b2World_GetProfile_ = define_c_func(lib_, "b2World_GetProfile", {b2WorldId}, b2Profile)
public function b2World_GetProfile(sequence worldId)
	return c_func(b2World_GetProfile_, {worldId})
end function

constant b2World_GetCounters_ = define_c_func(lib_, "b2World_GetCounters", {b2WorldId}, b2Counters)
public function b2World_GetCounters(sequence worldId)
	return c_func(b2World_GetCounters_, {worldId})
end function

constant b2World_GetMaxCapacity_ = define_c_func(lib_, "b2World_GetMaxCapacity", {b2WorldId}, b2Capacity)
public function b2World_GetMaxCapacity(sequence worldId)
	return c_func(b2World_GetMaxCapacity_, {worldId})
end function

constant b2World_SetUserData_ = define_c_proc(lib_, "b2World_SetUserData", {b2WorldId, C_POINTER})
public procedure b2World_SetUserData(sequence worldId, atom userData)
	c_proc(b2World_SetUserData_, {worldId, userData})
end procedure

constant b2World_GetUserData_ = define_c_func(lib_, "b2World_GetUserData", {b2WorldId}, C_POINTER)
public function b2World_GetUserData(sequence worldId)
	return c_func(b2World_GetUserData_, {worldId})
end function

constant b2World_SetFrictionCallback_ = define_c_proc(lib_, "b2World_SetFrictionCallback", {b2WorldId, C_POINTER})
public procedure b2World_SetFrictionCallback(sequence worldId, atom callback)
	c_proc(b2World_SetFrictionCallback_, {worldId, callback})
end procedure

constant b2World_SetRestitutionCallback_ = define_c_proc(lib_, "b2World_SetRestitutionCallback", {b2WorldId, C_POINTER})
public procedure b2World_SetRestitutionCallback(sequence worldId, atom callback)
	c_proc(b2World_SetRestitutionCallback_, {worldId, callback})
end procedure

constant b2World_SetWorkerCount_ = define_c_proc(lib_, "b2World_SetWorkerCount", {b2WorldId, C_INT})
public procedure b2World_SetWorkerCount(sequence worldId, atom count)
	c_proc(b2World_SetWorkerCount_, {worldId, count})
end procedure

constant b2World_GetWorkerCount_ = define_c_func(lib_, "b2World_GetWorkerCount", {b2WorldId}, C_INT)
public function b2World_GetWorkerCount(sequence worldId)
	return c_func(b2World_GetWorkerCount_, {worldId})
end function

constant b2World_DumpMemoryStats_ = define_c_proc(lib_, "b2World_DumpMemoryStats", {b2WorldId})
public procedure b2World_DumpMemoryStats(sequence worldId)
	c_proc(b2World_DumpMemoryStats_, {worldId})
end procedure

constant b2World_RebuildStaticTree_ = define_c_proc(lib_, "b2World_RebuildStaticTree", {b2WorldId})
public procedure b2World_RebuildStaticTree(sequence worldId)
	c_proc(b2World_RebuildStaticTree_, {worldId})
end procedure

constant b2World_GetStateHash_ = define_c_func(lib_, "b2World_GetStateHash", {b2WorldId}, C_UINT64)
public function b2World_GetStateHash(sequence worldId)
	return c_func(b2World_GetStateHash_, {worldId})
end function

constant b2CreateRecording_ = define_c_func(lib_, "b2CreateRecording", {C_INT}, C_POINTER)
public function b2CreateRecording(atom byteCapacity)
	return c_func(b2CreateRecording_, {byteCapacity})
end function

constant b2DestroyRecording_ = define_c_proc(lib_, "b2DestroyRecording", {C_POINTER})
public procedure b2DestroyRecording(atom recording)
	c_proc(b2DestroyRecording_, {recording})
end procedure

constant b2Recording_GetData_ = define_c_func(lib_, "b2Recording_GetData", {C_POINTER}, C_STRING)
public function b2Recording_GetData(atom recording)
	return c_func(b2Recording_GetData_, {recording})
end function

constant b2Recording_GetSize_ = define_c_func(lib_, "b2Recording_GetSize", {C_POINTER}, C_INT)
public function b2Recording_GetSize(atom recording)
	return c_func(b2Recording_GetSize_, {recording})
end function

constant b2World_StartRecording_ = define_c_proc(lib_, "b2World_StartRecording", {b2WorldId, C_POINTER})
public procedure b2World_StartRecording(sequence worldId, atom recording)
	c_proc(b2World_StartRecording_, {worldId, recording})
end procedure

constant b2World_StopRecording_ = define_c_proc(lib_, "b2World_StopRecording", {b2WorldId})
public procedure b2World_StopRecording(sequence worldId)
	c_proc(b2World_StopRecording_, {worldId})
end procedure

constant b2Recording_SaveToFile_ = define_c_func(lib_, "b2Recording_SaveToFile", {C_POINTER, C_STRING}, C_BOOL8)
public function b2Recording_SaveToFile(atom recording, object path)
	return c_func(b2Recording_SaveToFile_, {recording, path})
end function

constant b2CreateRecordingFromFile_ = define_c_func(lib_, "b2CreateRecordingFromFile", {C_STRING}, C_POINTER)
public function b2CreateRecordingFromFile(object path)
	return c_func(b2CreateRecordingFromFile_, {path})
end function

constant b2World_GetSnapshot_ = define_c_func(lib_, "b2World_GetSnapshot", {b2WorldId, C_POINTER, C_INT}, C_INT)
public function b2World_GetSnapshot(sequence worldId, atom image, atom capacity)
	return c_func(b2World_GetSnapshot_, {worldId, image, capacity})
end function

constant b2World_RestoreFromSnapshot_ = define_c_func(lib_, "b2World_RestoreFromSnapshot", {b2WorldId, C_STRING, C_INT}, C_BOOL8)
public function b2World_RestoreFromSnapshot(sequence worldId, object image, atom size)
	return c_func(b2World_RestoreFromSnapshot_, {worldId, image, size})
end function

constant b2CreateWorldFromSnapshot_ = define_c_func(lib_, "b2CreateWorldFromSnapshot", {C_STRING, C_INT, C_INT}, b2WorldId)
public function b2CreateWorldFromSnapshot(object image, atom size, atom workerCount)
	return c_func(b2CreateWorldFromSnapshot_, {image, size, workerCount})
end function

constant b2CreateBody_ = define_c_func(lib_, "b2CreateBody", {b2WorldId, {b2BodyDef}}, b2BodyId)
public function b2CreateBody(sequence worldId, object def)
	return c_func(b2CreateBody_, {worldId, structs_(def, 1)})
end function

constant b2DestroyBody_ = define_c_proc(lib_, "b2DestroyBody", {b2BodyId})
public procedure b2DestroyBody(sequence bodyId)
	c_proc(b2DestroyBody_, {bodyId})
end procedure

constant b2Body_IsValid_ = define_c_func(lib_, "b2Body_IsValid", {b2BodyId}, C_BOOL8)
public function b2Body_IsValid(sequence id)
	return c_func(b2Body_IsValid_, {id})
end function

constant b2Body_GetType_ = define_c_func(lib_, "b2Body_GetType", {b2BodyId}, C_UINT)
public function b2Body_GetType(sequence bodyId)
	return c_func(b2Body_GetType_, {bodyId})
end function

constant b2Body_SetType_ = define_c_proc(lib_, "b2Body_SetType", {b2BodyId, C_UINT})
public procedure b2Body_SetType(sequence bodyId, atom type_)
	c_proc(b2Body_SetType_, {bodyId, type_})
end procedure

constant b2Body_SetName_ = define_c_proc(lib_, "b2Body_SetName", {b2BodyId, C_STRING})
public procedure b2Body_SetName(sequence bodyId, object name)
	c_proc(b2Body_SetName_, {bodyId, name})
end procedure

constant b2Body_GetName_ = define_c_func(lib_, "b2Body_GetName", {b2BodyId}, C_STRING)
public function b2Body_GetName(sequence bodyId)
	return c_func(b2Body_GetName_, {bodyId})
end function

constant b2Body_SetUserData_ = define_c_proc(lib_, "b2Body_SetUserData", {b2BodyId, C_POINTER})
public procedure b2Body_SetUserData(sequence bodyId, atom userData)
	c_proc(b2Body_SetUserData_, {bodyId, userData})
end procedure

constant b2Body_GetUserData_ = define_c_func(lib_, "b2Body_GetUserData", {b2BodyId}, C_POINTER)
public function b2Body_GetUserData(sequence bodyId)
	return c_func(b2Body_GetUserData_, {bodyId})
end function

constant b2Body_GetPosition_ = define_c_func(lib_, "b2Body_GetPosition", {b2BodyId}, b2Vec2)
public function b2Body_GetPosition(sequence bodyId)
	return c_func(b2Body_GetPosition_, {bodyId})
end function

constant b2Body_GetRotation_ = define_c_func(lib_, "b2Body_GetRotation", {b2BodyId}, b2Rot)
public function b2Body_GetRotation(sequence bodyId)
	return c_func(b2Body_GetRotation_, {bodyId})
end function

constant b2Body_GetTransform_ = define_c_func(lib_, "b2Body_GetTransform", {b2BodyId}, b2Transform)
public function b2Body_GetTransform(sequence bodyId)
	return c_func(b2Body_GetTransform_, {bodyId})
end function

constant b2Body_SetTransform_ = define_c_proc(lib_, "b2Body_SetTransform", {b2BodyId, b2Vec2, b2Rot})
public procedure b2Body_SetTransform(sequence bodyId, sequence position_, sequence rotation)
	c_proc(b2Body_SetTransform_, {bodyId, position_, rotation})
end procedure

constant b2Body_GetLocalPoint_ = define_c_func(lib_, "b2Body_GetLocalPoint", {b2BodyId, b2Vec2}, b2Vec2)
public function b2Body_GetLocalPoint(sequence bodyId, sequence worldPoint)
	return c_func(b2Body_GetLocalPoint_, {bodyId, worldPoint})
end function

constant b2Body_GetWorldPoint_ = define_c_func(lib_, "b2Body_GetWorldPoint", {b2BodyId, b2Vec2}, b2Vec2)
public function b2Body_GetWorldPoint(sequence bodyId, sequence localPoint)
	return c_func(b2Body_GetWorldPoint_, {bodyId, localPoint})
end function

constant b2Body_GetLocalVector_ = define_c_func(lib_, "b2Body_GetLocalVector", {b2BodyId, b2Vec2}, b2Vec2)
public function b2Body_GetLocalVector(sequence bodyId, sequence worldVector)
	return c_func(b2Body_GetLocalVector_, {bodyId, worldVector})
end function

constant b2Body_GetWorldVector_ = define_c_func(lib_, "b2Body_GetWorldVector", {b2BodyId, b2Vec2}, b2Vec2)
public function b2Body_GetWorldVector(sequence bodyId, sequence localVector)
	return c_func(b2Body_GetWorldVector_, {bodyId, localVector})
end function

constant b2Body_GetLinearVelocity_ = define_c_func(lib_, "b2Body_GetLinearVelocity", {b2BodyId}, b2Vec2)
public function b2Body_GetLinearVelocity(sequence bodyId)
	return c_func(b2Body_GetLinearVelocity_, {bodyId})
end function

constant b2Body_GetAngularVelocity_ = define_c_func(lib_, "b2Body_GetAngularVelocity", {b2BodyId}, C_FLOAT)
public function b2Body_GetAngularVelocity(sequence bodyId)
	return c_func(b2Body_GetAngularVelocity_, {bodyId})
end function

constant b2Body_SetLinearVelocity_ = define_c_proc(lib_, "b2Body_SetLinearVelocity", {b2BodyId, b2Vec2})
public procedure b2Body_SetLinearVelocity(sequence bodyId, sequence linearVelocity)
	c_proc(b2Body_SetLinearVelocity_, {bodyId, linearVelocity})
end procedure

constant b2Body_SetAngularVelocity_ = define_c_proc(lib_, "b2Body_SetAngularVelocity", {b2BodyId, C_FLOAT})
public procedure b2Body_SetAngularVelocity(sequence bodyId, atom angularVelocity)
	c_proc(b2Body_SetAngularVelocity_, {bodyId, angularVelocity})
end procedure

constant b2Body_SetTargetTransform_ = define_c_proc(lib_, "b2Body_SetTargetTransform", {b2BodyId, b2Transform, C_FLOAT, C_BOOL8})
public procedure b2Body_SetTargetTransform(sequence bodyId, sequence target, atom timeStep, atom wake)
	c_proc(b2Body_SetTargetTransform_, {bodyId, target, timeStep, wake})
end procedure

constant b2Body_GetLocalPointVelocity_ = define_c_func(lib_, "b2Body_GetLocalPointVelocity", {b2BodyId, b2Vec2}, b2Vec2)
public function b2Body_GetLocalPointVelocity(sequence bodyId, sequence localPoint)
	return c_func(b2Body_GetLocalPointVelocity_, {bodyId, localPoint})
end function

constant b2Body_GetWorldPointVelocity_ = define_c_func(lib_, "b2Body_GetWorldPointVelocity", {b2BodyId, b2Vec2}, b2Vec2)
public function b2Body_GetWorldPointVelocity(sequence bodyId, sequence worldPoint)
	return c_func(b2Body_GetWorldPointVelocity_, {bodyId, worldPoint})
end function

constant b2Body_ApplyForce_ = define_c_proc(lib_, "b2Body_ApplyForce", {b2BodyId, b2Vec2, b2Vec2, C_BOOL8})
public procedure b2Body_ApplyForce(sequence bodyId, sequence force, sequence point, atom wake)
	c_proc(b2Body_ApplyForce_, {bodyId, force, point, wake})
end procedure

constant b2Body_ApplyForceToCenter_ = define_c_proc(lib_, "b2Body_ApplyForceToCenter", {b2BodyId, b2Vec2, C_BOOL8})
public procedure b2Body_ApplyForceToCenter(sequence bodyId, sequence force, atom wake)
	c_proc(b2Body_ApplyForceToCenter_, {bodyId, force, wake})
end procedure

constant b2Body_ApplyTorque_ = define_c_proc(lib_, "b2Body_ApplyTorque", {b2BodyId, C_FLOAT, C_BOOL8})
public procedure b2Body_ApplyTorque(sequence bodyId, atom torque, atom wake)
	c_proc(b2Body_ApplyTorque_, {bodyId, torque, wake})
end procedure

constant b2Body_ClearForces_ = define_c_proc(lib_, "b2Body_ClearForces", {b2BodyId})
public procedure b2Body_ClearForces(sequence bodyId)
	c_proc(b2Body_ClearForces_, {bodyId})
end procedure

constant b2Body_ApplyLinearImpulse_ = define_c_proc(lib_, "b2Body_ApplyLinearImpulse", {b2BodyId, b2Vec2, b2Vec2, C_BOOL8})
public procedure b2Body_ApplyLinearImpulse(sequence bodyId, sequence impulse, sequence point, atom wake)
	c_proc(b2Body_ApplyLinearImpulse_, {bodyId, impulse, point, wake})
end procedure

constant b2Body_ApplyLinearImpulseToCenter_ = define_c_proc(lib_, "b2Body_ApplyLinearImpulseToCenter", {b2BodyId, b2Vec2, C_BOOL8})
public procedure b2Body_ApplyLinearImpulseToCenter(sequence bodyId, sequence impulse, atom wake)
	c_proc(b2Body_ApplyLinearImpulseToCenter_, {bodyId, impulse, wake})
end procedure

constant b2Body_ApplyAngularImpulse_ = define_c_proc(lib_, "b2Body_ApplyAngularImpulse", {b2BodyId, C_FLOAT, C_BOOL8})
public procedure b2Body_ApplyAngularImpulse(sequence bodyId, atom impulse, atom wake)
	c_proc(b2Body_ApplyAngularImpulse_, {bodyId, impulse, wake})
end procedure

constant b2Body_GetMass_ = define_c_func(lib_, "b2Body_GetMass", {b2BodyId}, C_FLOAT)
public function b2Body_GetMass(sequence bodyId)
	return c_func(b2Body_GetMass_, {bodyId})
end function

constant b2Body_GetRotationalInertia_ = define_c_func(lib_, "b2Body_GetRotationalInertia", {b2BodyId}, C_FLOAT)
public function b2Body_GetRotationalInertia(sequence bodyId)
	return c_func(b2Body_GetRotationalInertia_, {bodyId})
end function

constant b2Body_GetLocalCenter_ = define_c_func(lib_, "b2Body_GetLocalCenter", {b2BodyId}, b2Vec2)
public function b2Body_GetLocalCenter(sequence bodyId)
	return c_func(b2Body_GetLocalCenter_, {bodyId})
end function

constant b2Body_GetWorldCenter_ = define_c_func(lib_, "b2Body_GetWorldCenter", {b2BodyId}, b2Vec2)
public function b2Body_GetWorldCenter(sequence bodyId)
	return c_func(b2Body_GetWorldCenter_, {bodyId})
end function

constant b2Body_SetMassData_ = define_c_proc(lib_, "b2Body_SetMassData", {b2BodyId, b2MassData})
public procedure b2Body_SetMassData(sequence bodyId, sequence massData)
	c_proc(b2Body_SetMassData_, {bodyId, massData})
end procedure

constant b2Body_GetMassData_ = define_c_func(lib_, "b2Body_GetMassData", {b2BodyId}, b2MassData)
public function b2Body_GetMassData(sequence bodyId)
	return c_func(b2Body_GetMassData_, {bodyId})
end function

constant b2Body_UpdateMassFromShapes_ = define_c_proc(lib_, "b2Body_UpdateMassFromShapes", {b2BodyId})
public procedure b2Body_UpdateMassFromShapes(sequence bodyId)
	c_proc(b2Body_UpdateMassFromShapes_, {bodyId})
end procedure

constant b2Body_SetLinearDamping_ = define_c_proc(lib_, "b2Body_SetLinearDamping", {b2BodyId, C_FLOAT})
public procedure b2Body_SetLinearDamping(sequence bodyId, atom linearDamping)
	c_proc(b2Body_SetLinearDamping_, {bodyId, linearDamping})
end procedure

constant b2Body_GetLinearDamping_ = define_c_func(lib_, "b2Body_GetLinearDamping", {b2BodyId}, C_FLOAT)
public function b2Body_GetLinearDamping(sequence bodyId)
	return c_func(b2Body_GetLinearDamping_, {bodyId})
end function

constant b2Body_SetAngularDamping_ = define_c_proc(lib_, "b2Body_SetAngularDamping", {b2BodyId, C_FLOAT})
public procedure b2Body_SetAngularDamping(sequence bodyId, atom angularDamping)
	c_proc(b2Body_SetAngularDamping_, {bodyId, angularDamping})
end procedure

constant b2Body_GetAngularDamping_ = define_c_func(lib_, "b2Body_GetAngularDamping", {b2BodyId}, C_FLOAT)
public function b2Body_GetAngularDamping(sequence bodyId)
	return c_func(b2Body_GetAngularDamping_, {bodyId})
end function

constant b2Body_SetGravityScale_ = define_c_proc(lib_, "b2Body_SetGravityScale", {b2BodyId, C_FLOAT})
public procedure b2Body_SetGravityScale(sequence bodyId, atom gravityScale)
	c_proc(b2Body_SetGravityScale_, {bodyId, gravityScale})
end procedure

constant b2Body_GetGravityScale_ = define_c_func(lib_, "b2Body_GetGravityScale", {b2BodyId}, C_FLOAT)
public function b2Body_GetGravityScale(sequence bodyId)
	return c_func(b2Body_GetGravityScale_, {bodyId})
end function

constant b2Body_IsAwake_ = define_c_func(lib_, "b2Body_IsAwake", {b2BodyId}, C_BOOL8)
public function b2Body_IsAwake(sequence bodyId)
	return c_func(b2Body_IsAwake_, {bodyId})
end function

constant b2Body_SetAwake_ = define_c_proc(lib_, "b2Body_SetAwake", {b2BodyId, C_BOOL8})
public procedure b2Body_SetAwake(sequence bodyId, atom awake)
	c_proc(b2Body_SetAwake_, {bodyId, awake})
end procedure

constant b2Body_WakeTouching_ = define_c_proc(lib_, "b2Body_WakeTouching", {b2BodyId})
public procedure b2Body_WakeTouching(sequence bodyId)
	c_proc(b2Body_WakeTouching_, {bodyId})
end procedure

constant b2Body_EnableSleeping_ = define_c_proc(lib_, "b2Body_EnableSleeping", {b2BodyId, C_BOOL8})
public procedure b2Body_EnableSleeping(sequence bodyId, atom enableSleep)
	c_proc(b2Body_EnableSleeping_, {bodyId, enableSleep})
end procedure

constant b2Body_IsSleepingEnabled_ = define_c_func(lib_, "b2Body_IsSleepingEnabled", {b2BodyId}, C_BOOL8)
public function b2Body_IsSleepingEnabled(sequence bodyId)
	return c_func(b2Body_IsSleepingEnabled_, {bodyId})
end function

constant b2Body_SetSleepThreshold_ = define_c_proc(lib_, "b2Body_SetSleepThreshold", {b2BodyId, C_FLOAT})
public procedure b2Body_SetSleepThreshold(sequence bodyId, atom sleepThreshold)
	c_proc(b2Body_SetSleepThreshold_, {bodyId, sleepThreshold})
end procedure

constant b2Body_GetSleepThreshold_ = define_c_func(lib_, "b2Body_GetSleepThreshold", {b2BodyId}, C_FLOAT)
public function b2Body_GetSleepThreshold(sequence bodyId)
	return c_func(b2Body_GetSleepThreshold_, {bodyId})
end function

constant b2Body_SetSafetyFactor_ = define_c_proc(lib_, "b2Body_SetSafetyFactor", {b2BodyId, C_FLOAT})
public procedure b2Body_SetSafetyFactor(sequence bodyId, atom safetyFactor)
	c_proc(b2Body_SetSafetyFactor_, {bodyId, safetyFactor})
end procedure

constant b2Body_GetSafetyFactor_ = define_c_func(lib_, "b2Body_GetSafetyFactor", {b2BodyId}, C_FLOAT)
public function b2Body_GetSafetyFactor(sequence bodyId)
	return c_func(b2Body_GetSafetyFactor_, {bodyId})
end function

constant b2Body_IsEnabled_ = define_c_func(lib_, "b2Body_IsEnabled", {b2BodyId}, C_BOOL8)
public function b2Body_IsEnabled(sequence bodyId)
	return c_func(b2Body_IsEnabled_, {bodyId})
end function

constant b2Body_Disable_ = define_c_proc(lib_, "b2Body_Disable", {b2BodyId})
public procedure b2Body_Disable(sequence bodyId)
	c_proc(b2Body_Disable_, {bodyId})
end procedure

constant b2Body_Enable_ = define_c_proc(lib_, "b2Body_Enable", {b2BodyId})
public procedure b2Body_Enable(sequence bodyId)
	c_proc(b2Body_Enable_, {bodyId})
end procedure

constant b2Body_SetMotionLocks_ = define_c_proc(lib_, "b2Body_SetMotionLocks", {b2BodyId, b2MotionLocks})
public procedure b2Body_SetMotionLocks(sequence bodyId, sequence locks)
	c_proc(b2Body_SetMotionLocks_, {bodyId, locks})
end procedure

constant b2Body_GetMotionLocks_ = define_c_func(lib_, "b2Body_GetMotionLocks", {b2BodyId}, b2MotionLocks)
public function b2Body_GetMotionLocks(sequence bodyId)
	return c_func(b2Body_GetMotionLocks_, {bodyId})
end function

constant b2Body_SetBullet_ = define_c_proc(lib_, "b2Body_SetBullet", {b2BodyId, C_BOOL8})
public procedure b2Body_SetBullet(sequence bodyId, atom flag)
	c_proc(b2Body_SetBullet_, {bodyId, flag})
end procedure

constant b2Body_IsBullet_ = define_c_func(lib_, "b2Body_IsBullet", {b2BodyId}, C_BOOL8)
public function b2Body_IsBullet(sequence bodyId)
	return c_func(b2Body_IsBullet_, {bodyId})
end function

constant b2Body_EnableContactRecycling_ = define_c_proc(lib_, "b2Body_EnableContactRecycling", {b2BodyId, C_BOOL8})
public procedure b2Body_EnableContactRecycling(sequence bodyId, atom flag)
	c_proc(b2Body_EnableContactRecycling_, {bodyId, flag})
end procedure

constant b2Body_IsContactRecyclingEnabled_ = define_c_func(lib_, "b2Body_IsContactRecyclingEnabled", {b2BodyId}, C_BOOL8)
public function b2Body_IsContactRecyclingEnabled(sequence bodyId)
	return c_func(b2Body_IsContactRecyclingEnabled_, {bodyId})
end function

constant b2Body_EnableContactEvents_ = define_c_proc(lib_, "b2Body_EnableContactEvents", {b2BodyId, C_BOOL8})
public procedure b2Body_EnableContactEvents(sequence bodyId, atom flag)
	c_proc(b2Body_EnableContactEvents_, {bodyId, flag})
end procedure

constant b2Body_EnableHitEvents_ = define_c_proc(lib_, "b2Body_EnableHitEvents", {b2BodyId, C_BOOL8})
public procedure b2Body_EnableHitEvents(sequence bodyId, atom flag)
	c_proc(b2Body_EnableHitEvents_, {bodyId, flag})
end procedure

constant b2Body_GetWorld_ = define_c_func(lib_, "b2Body_GetWorld", {b2BodyId}, b2WorldId)
public function b2Body_GetWorld(sequence bodyId)
	return c_func(b2Body_GetWorld_, {bodyId})
end function

constant b2Body_GetShapeCount_ = define_c_func(lib_, "b2Body_GetShapeCount", {b2BodyId}, C_INT)
public function b2Body_GetShapeCount(sequence bodyId)
	return c_func(b2Body_GetShapeCount_, {bodyId})
end function

constant b2Body_GetShapes_ = define_c_func(lib_, "b2Body_GetShapes", {b2BodyId, C_POINTER, C_INT}, C_INT)
public function b2Body_GetShapes(sequence bodyId, atom shapeArray, atom capacity)
	return c_func(b2Body_GetShapes_, {bodyId, shapeArray, capacity})
end function

constant b2Body_GetJointCount_ = define_c_func(lib_, "b2Body_GetJointCount", {b2BodyId}, C_INT)
public function b2Body_GetJointCount(sequence bodyId)
	return c_func(b2Body_GetJointCount_, {bodyId})
end function

constant b2Body_GetJoints_ = define_c_func(lib_, "b2Body_GetJoints", {b2BodyId, C_POINTER, C_INT}, C_INT)
public function b2Body_GetJoints(sequence bodyId, atom jointArray, atom capacity)
	return c_func(b2Body_GetJoints_, {bodyId, jointArray, capacity})
end function

constant b2Body_GetContactCapacity_ = define_c_func(lib_, "b2Body_GetContactCapacity", {b2BodyId}, C_INT)
public function b2Body_GetContactCapacity(sequence bodyId)
	return c_func(b2Body_GetContactCapacity_, {bodyId})
end function

constant b2Body_GetContactData_ = define_c_func(lib_, "b2Body_GetContactData", {b2BodyId, C_POINTER, C_INT}, C_INT)
public function b2Body_GetContactData(sequence bodyId, atom contactData, atom capacity)
	return c_func(b2Body_GetContactData_, {bodyId, contactData, capacity})
end function

constant b2Body_ComputeBounds_ = define_c_func(lib_, "b2Body_ComputeBounds", {b2BodyId}, b2AABB)
public function b2Body_ComputeBounds(sequence bodyId)
	return c_func(b2Body_ComputeBounds_, {bodyId})
end function

constant b2Body_GetMinExtent_ = define_c_func(lib_, "b2Body_GetMinExtent", {b2BodyId}, C_FLOAT)
public function b2Body_GetMinExtent(sequence bodyId)
	return c_func(b2Body_GetMinExtent_, {bodyId})
end function

constant b2Body_GetMaxExtent_ = define_c_func(lib_, "b2Body_GetMaxExtent", {b2BodyId}, C_FLOAT)
public function b2Body_GetMaxExtent(sequence bodyId)
	return c_func(b2Body_GetMaxExtent_, {bodyId})
end function

constant b2Body_GetMaxExtentFromOrigin_ = define_c_func(lib_, "b2Body_GetMaxExtentFromOrigin", {b2BodyId}, C_FLOAT)
public function b2Body_GetMaxExtentFromOrigin(sequence bodyId)
	return c_func(b2Body_GetMaxExtentFromOrigin_, {bodyId})
end function

constant b2CreateCircleShape_ = define_c_func(lib_, "b2CreateCircleShape", {b2BodyId, {b2ShapeDef}, {b2Circle}}, b2ShapeId)
public function b2CreateCircleShape(sequence bodyId, object def, object circle)
	return c_func(b2CreateCircleShape_, {bodyId, structs_(def, 1), structs_(circle, 2)})
end function

constant b2CreateSegmentShape_ = define_c_func(lib_, "b2CreateSegmentShape", {b2BodyId, {b2ShapeDef}, {b2Segment}}, b2ShapeId)
public function b2CreateSegmentShape(sequence bodyId, object def, object segment)
	return c_func(b2CreateSegmentShape_, {bodyId, structs_(def, 1), structs_(segment, 2)})
end function

constant b2CreateChainSegmentShape_ = define_c_func(lib_, "b2CreateChainSegmentShape", {b2BodyId, {b2ShapeDef}, {b2ChainSegment}}, b2ShapeId)
public function b2CreateChainSegmentShape(sequence bodyId, object def, object chainSegment)
	return c_func(b2CreateChainSegmentShape_, {bodyId, structs_(def, 1), structs_(chainSegment, 2)})
end function

constant b2CreateCapsuleShape_ = define_c_func(lib_, "b2CreateCapsuleShape", {b2BodyId, {b2ShapeDef}, {b2Capsule}}, b2ShapeId)
public function b2CreateCapsuleShape(sequence bodyId, object def, object capsule)
	return c_func(b2CreateCapsuleShape_, {bodyId, structs_(def, 1), structs_(capsule, 2)})
end function

constant b2CreatePolygonShape_ = define_c_func(lib_, "b2CreatePolygonShape", {b2BodyId, {b2ShapeDef}, {b2Polygon}}, b2ShapeId)
public function b2CreatePolygonShape(sequence bodyId, object def, object polygon)
	return c_func(b2CreatePolygonShape_, {bodyId, structs_(def, 1), structs_(polygon, 3)})
end function

constant b2DestroyShape_ = define_c_proc(lib_, "b2DestroyShape", {b2ShapeId, C_BOOL8})
public procedure b2DestroyShape(sequence shapeId, atom updateBodyMass)
	c_proc(b2DestroyShape_, {shapeId, updateBodyMass})
end procedure

constant b2Shape_IsValid_ = define_c_func(lib_, "b2Shape_IsValid", {b2ShapeId}, C_BOOL8)
public function b2Shape_IsValid(sequence id)
	return c_func(b2Shape_IsValid_, {id})
end function

constant b2Shape_GetType_ = define_c_func(lib_, "b2Shape_GetType", {b2ShapeId}, C_UINT)
public function b2Shape_GetType(sequence shapeId)
	return c_func(b2Shape_GetType_, {shapeId})
end function

constant b2Shape_GetBody_ = define_c_func(lib_, "b2Shape_GetBody", {b2ShapeId}, b2BodyId)
public function b2Shape_GetBody(sequence shapeId)
	return c_func(b2Shape_GetBody_, {shapeId})
end function

constant b2Shape_GetWorld_ = define_c_func(lib_, "b2Shape_GetWorld", {b2ShapeId}, b2WorldId)
public function b2Shape_GetWorld(sequence shapeId)
	return c_func(b2Shape_GetWorld_, {shapeId})
end function

constant b2Shape_IsSensor_ = define_c_func(lib_, "b2Shape_IsSensor", {b2ShapeId}, C_BOOL8)
public function b2Shape_IsSensor(sequence shapeId)
	return c_func(b2Shape_IsSensor_, {shapeId})
end function

constant b2Shape_SetUserData_ = define_c_proc(lib_, "b2Shape_SetUserData", {b2ShapeId, C_POINTER})
public procedure b2Shape_SetUserData(sequence shapeId, atom userData)
	c_proc(b2Shape_SetUserData_, {shapeId, userData})
end procedure

constant b2Shape_GetUserData_ = define_c_func(lib_, "b2Shape_GetUserData", {b2ShapeId}, C_POINTER)
public function b2Shape_GetUserData(sequence shapeId)
	return c_func(b2Shape_GetUserData_, {shapeId})
end function

constant b2Shape_SetDensity_ = define_c_proc(lib_, "b2Shape_SetDensity", {b2ShapeId, C_FLOAT, C_BOOL8})
public procedure b2Shape_SetDensity(sequence shapeId, atom density, atom updateBodyMass)
	c_proc(b2Shape_SetDensity_, {shapeId, density, updateBodyMass})
end procedure

constant b2Shape_GetDensity_ = define_c_func(lib_, "b2Shape_GetDensity", {b2ShapeId}, C_FLOAT)
public function b2Shape_GetDensity(sequence shapeId)
	return c_func(b2Shape_GetDensity_, {shapeId})
end function

constant b2Shape_SetFriction_ = define_c_proc(lib_, "b2Shape_SetFriction", {b2ShapeId, C_FLOAT})
public procedure b2Shape_SetFriction(sequence shapeId, atom friction)
	c_proc(b2Shape_SetFriction_, {shapeId, friction})
end procedure

constant b2Shape_GetFriction_ = define_c_func(lib_, "b2Shape_GetFriction", {b2ShapeId}, C_FLOAT)
public function b2Shape_GetFriction(sequence shapeId)
	return c_func(b2Shape_GetFriction_, {shapeId})
end function

constant b2Shape_SetRestitution_ = define_c_proc(lib_, "b2Shape_SetRestitution", {b2ShapeId, C_FLOAT})
public procedure b2Shape_SetRestitution(sequence shapeId, atom restitution)
	c_proc(b2Shape_SetRestitution_, {shapeId, restitution})
end procedure

constant b2Shape_GetRestitution_ = define_c_func(lib_, "b2Shape_GetRestitution", {b2ShapeId}, C_FLOAT)
public function b2Shape_GetRestitution(sequence shapeId)
	return c_func(b2Shape_GetRestitution_, {shapeId})
end function

constant b2Shape_SetUserMaterial_ = define_c_proc(lib_, "b2Shape_SetUserMaterial", {b2ShapeId, C_UINT64})
public procedure b2Shape_SetUserMaterial(sequence shapeId, atom material)
	c_proc(b2Shape_SetUserMaterial_, {shapeId, material})
end procedure

constant b2Shape_GetUserMaterial_ = define_c_func(lib_, "b2Shape_GetUserMaterial", {b2ShapeId}, C_UINT64)
public function b2Shape_GetUserMaterial(sequence shapeId)
	return c_func(b2Shape_GetUserMaterial_, {shapeId})
end function

constant b2Shape_SetSurfaceMaterial_ = define_c_proc(lib_, "b2Shape_SetSurfaceMaterial", {b2ShapeId, {b2SurfaceMaterial}})
public procedure b2Shape_SetSurfaceMaterial(sequence shapeId, object surfaceMaterial)
	c_proc(b2Shape_SetSurfaceMaterial_, {shapeId, structs_(surfaceMaterial, 1)})
end procedure

constant b2Shape_GetSurfaceMaterial_ = define_c_func(lib_, "b2Shape_GetSurfaceMaterial", {b2ShapeId}, b2SurfaceMaterial)
public function b2Shape_GetSurfaceMaterial(sequence shapeId)
	return c_func(b2Shape_GetSurfaceMaterial_, {shapeId})
end function

constant b2Shape_GetFilter_ = define_c_func(lib_, "b2Shape_GetFilter", {b2ShapeId}, b2Filter)
public function b2Shape_GetFilter(sequence shapeId)
	return c_func(b2Shape_GetFilter_, {shapeId})
end function

constant b2Shape_SetFilter_ = define_c_proc(lib_, "b2Shape_SetFilter", {b2ShapeId, b2Filter})
public procedure b2Shape_SetFilter(sequence shapeId, sequence filter)
	c_proc(b2Shape_SetFilter_, {shapeId, filter})
end procedure

constant b2Shape_EnableSensorEvents_ = define_c_proc(lib_, "b2Shape_EnableSensorEvents", {b2ShapeId, C_BOOL8})
public procedure b2Shape_EnableSensorEvents(sequence shapeId, atom flag)
	c_proc(b2Shape_EnableSensorEvents_, {shapeId, flag})
end procedure

constant b2Shape_AreSensorEventsEnabled_ = define_c_func(lib_, "b2Shape_AreSensorEventsEnabled", {b2ShapeId}, C_BOOL8)
public function b2Shape_AreSensorEventsEnabled(sequence shapeId)
	return c_func(b2Shape_AreSensorEventsEnabled_, {shapeId})
end function

constant b2Shape_EnableContactEvents_ = define_c_proc(lib_, "b2Shape_EnableContactEvents", {b2ShapeId, C_BOOL8})
public procedure b2Shape_EnableContactEvents(sequence shapeId, atom flag)
	c_proc(b2Shape_EnableContactEvents_, {shapeId, flag})
end procedure

constant b2Shape_AreContactEventsEnabled_ = define_c_func(lib_, "b2Shape_AreContactEventsEnabled", {b2ShapeId}, C_BOOL8)
public function b2Shape_AreContactEventsEnabled(sequence shapeId)
	return c_func(b2Shape_AreContactEventsEnabled_, {shapeId})
end function

constant b2Shape_EnablePreSolveEvents_ = define_c_proc(lib_, "b2Shape_EnablePreSolveEvents", {b2ShapeId, C_BOOL8})
public procedure b2Shape_EnablePreSolveEvents(sequence shapeId, atom flag)
	c_proc(b2Shape_EnablePreSolveEvents_, {shapeId, flag})
end procedure

constant b2Shape_ArePreSolveEventsEnabled_ = define_c_func(lib_, "b2Shape_ArePreSolveEventsEnabled", {b2ShapeId}, C_BOOL8)
public function b2Shape_ArePreSolveEventsEnabled(sequence shapeId)
	return c_func(b2Shape_ArePreSolveEventsEnabled_, {shapeId})
end function

constant b2Shape_EnableHitEvents_ = define_c_proc(lib_, "b2Shape_EnableHitEvents", {b2ShapeId, C_BOOL8})
public procedure b2Shape_EnableHitEvents(sequence shapeId, atom flag)
	c_proc(b2Shape_EnableHitEvents_, {shapeId, flag})
end procedure

constant b2Shape_AreHitEventsEnabled_ = define_c_func(lib_, "b2Shape_AreHitEventsEnabled", {b2ShapeId}, C_BOOL8)
public function b2Shape_AreHitEventsEnabled(sequence shapeId)
	return c_func(b2Shape_AreHitEventsEnabled_, {shapeId})
end function

constant b2Shape_TestPoint_ = define_c_func(lib_, "b2Shape_TestPoint", {b2ShapeId, b2Vec2}, C_BOOL8)
public function b2Shape_TestPoint(sequence shapeId, sequence point)
	return c_func(b2Shape_TestPoint_, {shapeId, point})
end function

constant b2Shape_CastRay_ = define_c_func(lib_, "b2Shape_CastRay", {b2ShapeId, b2Vec2, b2Vec2}, b2CastOutput)
public function b2Shape_CastRay(sequence shapeId, sequence origin, sequence translation)
	return c_func(b2Shape_CastRay_, {shapeId, origin, translation})
end function

constant b2Shape_GetCircle_ = define_c_func(lib_, "b2Shape_GetCircle", {b2ShapeId}, b2Circle)
public function b2Shape_GetCircle(sequence shapeId)
	return c_func(b2Shape_GetCircle_, {shapeId})
end function

constant b2Shape_GetSegment_ = define_c_func(lib_, "b2Shape_GetSegment", {b2ShapeId}, b2Segment)
public function b2Shape_GetSegment(sequence shapeId)
	return c_func(b2Shape_GetSegment_, {shapeId})
end function

constant b2Shape_GetChainSegment_ = define_c_func(lib_, "b2Shape_GetChainSegment", {b2ShapeId}, b2ChainSegment)
public function b2Shape_GetChainSegment(sequence shapeId)
	return c_func(b2Shape_GetChainSegment_, {shapeId})
end function

constant b2Shape_GetCapsule_ = define_c_func(lib_, "b2Shape_GetCapsule", {b2ShapeId}, b2Capsule)
public function b2Shape_GetCapsule(sequence shapeId)
	return c_func(b2Shape_GetCapsule_, {shapeId})
end function

constant b2Shape_GetPolygon_ = define_c_func(lib_, "b2Shape_GetPolygon", {b2ShapeId}, b2Polygon)
public function b2Shape_GetPolygon(sequence shapeId)
	return c_func(b2Shape_GetPolygon_, {shapeId})
end function

constant b2Shape_SetCircle_ = define_c_proc(lib_, "b2Shape_SetCircle", {b2ShapeId, {b2Circle}})
public procedure b2Shape_SetCircle(sequence shapeId, object circle)
	c_proc(b2Shape_SetCircle_, {shapeId, structs_(circle, 2)})
end procedure

constant b2Shape_SetCapsule_ = define_c_proc(lib_, "b2Shape_SetCapsule", {b2ShapeId, {b2Capsule}})
public procedure b2Shape_SetCapsule(sequence shapeId, object capsule)
	c_proc(b2Shape_SetCapsule_, {shapeId, structs_(capsule, 2)})
end procedure

constant b2Shape_SetSegment_ = define_c_proc(lib_, "b2Shape_SetSegment", {b2ShapeId, {b2Segment}})
public procedure b2Shape_SetSegment(sequence shapeId, object segment)
	c_proc(b2Shape_SetSegment_, {shapeId, structs_(segment, 2)})
end procedure

constant b2Shape_SetPolygon_ = define_c_proc(lib_, "b2Shape_SetPolygon", {b2ShapeId, {b2Polygon}})
public procedure b2Shape_SetPolygon(sequence shapeId, object polygon)
	c_proc(b2Shape_SetPolygon_, {shapeId, structs_(polygon, 3)})
end procedure

constant b2Shape_SetChainSegment_ = define_c_proc(lib_, "b2Shape_SetChainSegment", {b2ShapeId, {b2ChainSegment}})
public procedure b2Shape_SetChainSegment(sequence shapeId, object chainSegment)
	c_proc(b2Shape_SetChainSegment_, {shapeId, structs_(chainSegment, 2)})
end procedure

constant b2Shape_GetParentChain_ = define_c_func(lib_, "b2Shape_GetParentChain", {b2ShapeId}, b2ChainId)
public function b2Shape_GetParentChain(sequence shapeId)
	return c_func(b2Shape_GetParentChain_, {shapeId})
end function

constant b2Shape_GetContactCapacity_ = define_c_func(lib_, "b2Shape_GetContactCapacity", {b2ShapeId}, C_INT)
public function b2Shape_GetContactCapacity(sequence shapeId)
	return c_func(b2Shape_GetContactCapacity_, {shapeId})
end function

constant b2Shape_GetContactData_ = define_c_func(lib_, "b2Shape_GetContactData", {b2ShapeId, C_POINTER, C_INT}, C_INT)
public function b2Shape_GetContactData(sequence shapeId, atom contactData, atom capacity)
	return c_func(b2Shape_GetContactData_, {shapeId, contactData, capacity})
end function

constant b2Shape_GetSensorCapacity_ = define_c_func(lib_, "b2Shape_GetSensorCapacity", {b2ShapeId}, C_INT)
public function b2Shape_GetSensorCapacity(sequence shapeId)
	return c_func(b2Shape_GetSensorCapacity_, {shapeId})
end function

constant b2Shape_GetSensorData_ = define_c_func(lib_, "b2Shape_GetSensorData", {b2ShapeId, C_POINTER, C_INT}, C_INT)
public function b2Shape_GetSensorData(sequence shapeId, atom visitorIds, atom capacity)
	return c_func(b2Shape_GetSensorData_, {shapeId, visitorIds, capacity})
end function

constant b2Shape_GetBounds_ = define_c_func(lib_, "b2Shape_GetBounds", {b2ShapeId}, b2AABB)
public function b2Shape_GetBounds(sequence shapeId)
	return c_func(b2Shape_GetBounds_, {shapeId})
end function

constant b2Shape_ComputeMassData_ = define_c_func(lib_, "b2Shape_ComputeMassData", {b2ShapeId}, b2MassData)
public function b2Shape_ComputeMassData(sequence shapeId)
	return c_func(b2Shape_ComputeMassData_, {shapeId})
end function

constant b2Shape_GetClosestPoint_ = define_c_func(lib_, "b2Shape_GetClosestPoint", {b2ShapeId, b2Vec2}, b2Vec2)
public function b2Shape_GetClosestPoint(sequence shapeId, sequence target)
	return c_func(b2Shape_GetClosestPoint_, {shapeId, target})
end function

constant b2Shape_ApplyWind_ = define_c_proc(lib_, "b2Shape_ApplyWind", {b2ShapeId, b2Vec2, C_FLOAT, C_FLOAT, C_BOOL8})
public procedure b2Shape_ApplyWind(sequence shapeId, sequence wind, atom drag, atom lift, atom wake)
	c_proc(b2Shape_ApplyWind_, {shapeId, wind, drag, lift, wake})
end procedure

constant b2CreateChain_ = define_c_func(lib_, "b2CreateChain", {b2BodyId, {b2ChainDef}}, b2ChainId)
public function b2CreateChain(sequence bodyId, object def)
	return c_func(b2CreateChain_, {bodyId, structs_(def, 1)})
end function

constant b2DestroyChain_ = define_c_proc(lib_, "b2DestroyChain", {b2ChainId})
public procedure b2DestroyChain(sequence chainId)
	c_proc(b2DestroyChain_, {chainId})
end procedure

constant b2Chain_GetWorld_ = define_c_func(lib_, "b2Chain_GetWorld", {b2ChainId}, b2WorldId)
public function b2Chain_GetWorld(sequence chainId)
	return c_func(b2Chain_GetWorld_, {chainId})
end function

constant b2Chain_GetSegmentCount_ = define_c_func(lib_, "b2Chain_GetSegmentCount", {b2ChainId}, C_INT)
public function b2Chain_GetSegmentCount(sequence chainId)
	return c_func(b2Chain_GetSegmentCount_, {chainId})
end function

constant b2Chain_GetSegments_ = define_c_func(lib_, "b2Chain_GetSegments", {b2ChainId, C_POINTER, C_INT}, C_INT)
public function b2Chain_GetSegments(sequence chainId, atom segmentArray, atom capacity)
	return c_func(b2Chain_GetSegments_, {chainId, segmentArray, capacity})
end function

constant b2Chain_SetAllSurfaceMaterials_ = define_c_proc(lib_, "b2Chain_SetAllSurfaceMaterials", {b2ChainId, {b2SurfaceMaterial}})
public procedure b2Chain_SetAllSurfaceMaterials(sequence chainId, object material)
	c_proc(b2Chain_SetAllSurfaceMaterials_, {chainId, structs_(material, 1)})
end procedure

constant b2Chain_SetSurfaceMaterial_ = define_c_proc(lib_, "b2Chain_SetSurfaceMaterial", {b2ChainId, {b2SurfaceMaterial}, C_INT})
public procedure b2Chain_SetSurfaceMaterial(sequence chainId, object material, atom segmentIndex)
	c_proc(b2Chain_SetSurfaceMaterial_, {chainId, structs_(material, 1), segmentIndex})
end procedure

constant b2Chain_GetSurfaceMaterial_ = define_c_func(lib_, "b2Chain_GetSurfaceMaterial", {b2ChainId, C_INT}, b2SurfaceMaterial)
public function b2Chain_GetSurfaceMaterial(sequence chainId, atom segmentIndex)
	return c_func(b2Chain_GetSurfaceMaterial_, {chainId, segmentIndex})
end function

constant b2Chain_IsValid_ = define_c_func(lib_, "b2Chain_IsValid", {b2ChainId}, C_BOOL8)
public function b2Chain_IsValid(sequence id)
	return c_func(b2Chain_IsValid_, {id})
end function

constant b2DestroyJoint_ = define_c_proc(lib_, "b2DestroyJoint", {b2JointId})
public procedure b2DestroyJoint(sequence jointId)
	c_proc(b2DestroyJoint_, {jointId})
end procedure

constant b2Joint_IsValid_ = define_c_func(lib_, "b2Joint_IsValid", {b2JointId}, C_BOOL8)
public function b2Joint_IsValid(sequence id)
	return c_func(b2Joint_IsValid_, {id})
end function

constant b2Joint_GetType_ = define_c_func(lib_, "b2Joint_GetType", {b2JointId}, C_UINT)
public function b2Joint_GetType(sequence jointId)
	return c_func(b2Joint_GetType_, {jointId})
end function

constant b2Joint_GetBodyA_ = define_c_func(lib_, "b2Joint_GetBodyA", {b2JointId}, b2BodyId)
public function b2Joint_GetBodyA(sequence jointId)
	return c_func(b2Joint_GetBodyA_, {jointId})
end function

constant b2Joint_GetBodyB_ = define_c_func(lib_, "b2Joint_GetBodyB", {b2JointId}, b2BodyId)
public function b2Joint_GetBodyB(sequence jointId)
	return c_func(b2Joint_GetBodyB_, {jointId})
end function

constant b2Joint_GetWorld_ = define_c_func(lib_, "b2Joint_GetWorld", {b2JointId}, b2WorldId)
public function b2Joint_GetWorld(sequence jointId)
	return c_func(b2Joint_GetWorld_, {jointId})
end function

constant b2Joint_SetLocalFrameA_ = define_c_proc(lib_, "b2Joint_SetLocalFrameA", {b2JointId, b2Transform})
public procedure b2Joint_SetLocalFrameA(sequence jointId, sequence localFrame)
	c_proc(b2Joint_SetLocalFrameA_, {jointId, localFrame})
end procedure

constant b2Joint_GetLocalFrameA_ = define_c_func(lib_, "b2Joint_GetLocalFrameA", {b2JointId}, b2Transform)
public function b2Joint_GetLocalFrameA(sequence jointId)
	return c_func(b2Joint_GetLocalFrameA_, {jointId})
end function

constant b2Joint_SetLocalFrameB_ = define_c_proc(lib_, "b2Joint_SetLocalFrameB", {b2JointId, b2Transform})
public procedure b2Joint_SetLocalFrameB(sequence jointId, sequence localFrame)
	c_proc(b2Joint_SetLocalFrameB_, {jointId, localFrame})
end procedure

constant b2Joint_GetLocalFrameB_ = define_c_func(lib_, "b2Joint_GetLocalFrameB", {b2JointId}, b2Transform)
public function b2Joint_GetLocalFrameB(sequence jointId)
	return c_func(b2Joint_GetLocalFrameB_, {jointId})
end function

constant b2Joint_SetCollideConnected_ = define_c_proc(lib_, "b2Joint_SetCollideConnected", {b2JointId, C_BOOL8})
public procedure b2Joint_SetCollideConnected(sequence jointId, atom shouldCollide)
	c_proc(b2Joint_SetCollideConnected_, {jointId, shouldCollide})
end procedure

constant b2Joint_GetCollideConnected_ = define_c_func(lib_, "b2Joint_GetCollideConnected", {b2JointId}, C_BOOL8)
public function b2Joint_GetCollideConnected(sequence jointId)
	return c_func(b2Joint_GetCollideConnected_, {jointId})
end function

constant b2Joint_SetUserData_ = define_c_proc(lib_, "b2Joint_SetUserData", {b2JointId, C_POINTER})
public procedure b2Joint_SetUserData(sequence jointId, atom userData)
	c_proc(b2Joint_SetUserData_, {jointId, userData})
end procedure

constant b2Joint_GetUserData_ = define_c_func(lib_, "b2Joint_GetUserData", {b2JointId}, C_POINTER)
public function b2Joint_GetUserData(sequence jointId)
	return c_func(b2Joint_GetUserData_, {jointId})
end function

constant b2Joint_WakeBodies_ = define_c_proc(lib_, "b2Joint_WakeBodies", {b2JointId})
public procedure b2Joint_WakeBodies(sequence jointId)
	c_proc(b2Joint_WakeBodies_, {jointId})
end procedure

constant b2Joint_GetConstraintForce_ = define_c_func(lib_, "b2Joint_GetConstraintForce", {b2JointId}, b2Vec2)
public function b2Joint_GetConstraintForce(sequence jointId)
	return c_func(b2Joint_GetConstraintForce_, {jointId})
end function

constant b2Joint_GetConstraintTorque_ = define_c_func(lib_, "b2Joint_GetConstraintTorque", {b2JointId}, C_FLOAT)
public function b2Joint_GetConstraintTorque(sequence jointId)
	return c_func(b2Joint_GetConstraintTorque_, {jointId})
end function

constant b2Joint_GetLinearSeparation_ = define_c_func(lib_, "b2Joint_GetLinearSeparation", {b2JointId}, C_FLOAT)
public function b2Joint_GetLinearSeparation(sequence jointId)
	return c_func(b2Joint_GetLinearSeparation_, {jointId})
end function

constant b2Joint_GetAngularSeparation_ = define_c_func(lib_, "b2Joint_GetAngularSeparation", {b2JointId}, C_FLOAT)
public function b2Joint_GetAngularSeparation(sequence jointId)
	return c_func(b2Joint_GetAngularSeparation_, {jointId})
end function

constant b2Joint_SetConstraintTuning_ = define_c_proc(lib_, "b2Joint_SetConstraintTuning", {b2JointId, C_FLOAT, C_FLOAT})
public procedure b2Joint_SetConstraintTuning(sequence jointId, atom hertz, atom dampingRatio)
	c_proc(b2Joint_SetConstraintTuning_, {jointId, hertz, dampingRatio})
end procedure

constant b2Joint_GetConstraintTuning_ = define_c_proc(lib_, "b2Joint_GetConstraintTuning", {b2JointId, C_POINTER, C_POINTER})
public procedure b2Joint_GetConstraintTuning(sequence jointId, atom hertz, atom dampingRatio)
	c_proc(b2Joint_GetConstraintTuning_, {jointId, hertz, dampingRatio})
end procedure

constant b2Joint_SetForceThreshold_ = define_c_proc(lib_, "b2Joint_SetForceThreshold", {b2JointId, C_FLOAT})
public procedure b2Joint_SetForceThreshold(sequence jointId, atom threshold)
	c_proc(b2Joint_SetForceThreshold_, {jointId, threshold})
end procedure

constant b2Joint_GetForceThreshold_ = define_c_func(lib_, "b2Joint_GetForceThreshold", {b2JointId}, C_FLOAT)
public function b2Joint_GetForceThreshold(sequence jointId)
	return c_func(b2Joint_GetForceThreshold_, {jointId})
end function

constant b2Joint_SetTorqueThreshold_ = define_c_proc(lib_, "b2Joint_SetTorqueThreshold", {b2JointId, C_FLOAT})
public procedure b2Joint_SetTorqueThreshold(sequence jointId, atom threshold)
	c_proc(b2Joint_SetTorqueThreshold_, {jointId, threshold})
end procedure

constant b2Joint_GetTorqueThreshold_ = define_c_func(lib_, "b2Joint_GetTorqueThreshold", {b2JointId}, C_FLOAT)
public function b2Joint_GetTorqueThreshold(sequence jointId)
	return c_func(b2Joint_GetTorqueThreshold_, {jointId})
end function

constant b2CreateDistanceJoint_ = define_c_func(lib_, "b2CreateDistanceJoint", {b2WorldId, {b2DistanceJointDef}}, b2JointId)
public function b2CreateDistanceJoint(sequence worldId, object def)
	return c_func(b2CreateDistanceJoint_, {worldId, structs_(def, 2)})
end function

constant b2DistanceJoint_SetRestLength_ = define_c_proc(lib_, "b2DistanceJoint_SetRestLength", {b2JointId, C_FLOAT})
public procedure b2DistanceJoint_SetRestLength(sequence jointId, atom length_)
	c_proc(b2DistanceJoint_SetRestLength_, {jointId, length_})
end procedure

constant b2DistanceJoint_GetRestLength_ = define_c_func(lib_, "b2DistanceJoint_GetRestLength", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetRestLength(sequence jointId)
	return c_func(b2DistanceJoint_GetRestLength_, {jointId})
end function

constant b2DistanceJoint_EnableSpring_ = define_c_proc(lib_, "b2DistanceJoint_EnableSpring", {b2JointId, C_BOOL8})
public procedure b2DistanceJoint_EnableSpring(sequence jointId, atom enableSpring)
	c_proc(b2DistanceJoint_EnableSpring_, {jointId, enableSpring})
end procedure

constant b2DistanceJoint_IsSpringEnabled_ = define_c_func(lib_, "b2DistanceJoint_IsSpringEnabled", {b2JointId}, C_BOOL8)
public function b2DistanceJoint_IsSpringEnabled(sequence jointId)
	return c_func(b2DistanceJoint_IsSpringEnabled_, {jointId})
end function

constant b2DistanceJoint_SetSpringForceRange_ = define_c_proc(lib_, "b2DistanceJoint_SetSpringForceRange", {b2JointId, C_FLOAT, C_FLOAT})
public procedure b2DistanceJoint_SetSpringForceRange(sequence jointId, atom lowerForce, atom upperForce)
	c_proc(b2DistanceJoint_SetSpringForceRange_, {jointId, lowerForce, upperForce})
end procedure

constant b2DistanceJoint_GetSpringForceRange_ = define_c_proc(lib_, "b2DistanceJoint_GetSpringForceRange", {b2JointId, C_POINTER, C_POINTER})
public procedure b2DistanceJoint_GetSpringForceRange(sequence jointId, atom lowerForce, atom upperForce)
	c_proc(b2DistanceJoint_GetSpringForceRange_, {jointId, lowerForce, upperForce})
end procedure

constant b2DistanceJoint_SetSpringHertz_ = define_c_proc(lib_, "b2DistanceJoint_SetSpringHertz", {b2JointId, C_FLOAT})
public procedure b2DistanceJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b2DistanceJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b2DistanceJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b2DistanceJoint_SetSpringDampingRatio", {b2JointId, C_FLOAT})
public procedure b2DistanceJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b2DistanceJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b2DistanceJoint_GetSpringHertz_ = define_c_func(lib_, "b2DistanceJoint_GetSpringHertz", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetSpringHertz(sequence jointId)
	return c_func(b2DistanceJoint_GetSpringHertz_, {jointId})
end function

constant b2DistanceJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b2DistanceJoint_GetSpringDampingRatio", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b2DistanceJoint_GetSpringDampingRatio_, {jointId})
end function

constant b2DistanceJoint_GetSpringForce_ = define_c_func(lib_, "b2DistanceJoint_GetSpringForce", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetSpringForce(sequence jointId)
	return c_func(b2DistanceJoint_GetSpringForce_, {jointId})
end function

constant b2DistanceJoint_EnableLimit_ = define_c_proc(lib_, "b2DistanceJoint_EnableLimit", {b2JointId, C_BOOL8})
public procedure b2DistanceJoint_EnableLimit(sequence jointId, atom enableLimit)
	c_proc(b2DistanceJoint_EnableLimit_, {jointId, enableLimit})
end procedure

constant b2DistanceJoint_IsLimitEnabled_ = define_c_func(lib_, "b2DistanceJoint_IsLimitEnabled", {b2JointId}, C_BOOL8)
public function b2DistanceJoint_IsLimitEnabled(sequence jointId)
	return c_func(b2DistanceJoint_IsLimitEnabled_, {jointId})
end function

constant b2DistanceJoint_SetLimits_ = define_c_proc(lib_, "b2DistanceJoint_SetLimits", {b2JointId, C_FLOAT, C_FLOAT})
public procedure b2DistanceJoint_SetLimits(sequence jointId, atom minLength, atom maxLength)
	c_proc(b2DistanceJoint_SetLimits_, {jointId, minLength, maxLength})
end procedure

constant b2DistanceJoint_GetLowerLimit_ = define_c_func(lib_, "b2DistanceJoint_GetLowerLimit", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetLowerLimit(sequence jointId)
	return c_func(b2DistanceJoint_GetLowerLimit_, {jointId})
end function

constant b2DistanceJoint_GetUpperLimit_ = define_c_func(lib_, "b2DistanceJoint_GetUpperLimit", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetUpperLimit(sequence jointId)
	return c_func(b2DistanceJoint_GetUpperLimit_, {jointId})
end function

constant b2DistanceJoint_GetCurrentLength_ = define_c_func(lib_, "b2DistanceJoint_GetCurrentLength", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetCurrentLength(sequence jointId)
	return c_func(b2DistanceJoint_GetCurrentLength_, {jointId})
end function

constant b2DistanceJoint_EnableMotor_ = define_c_proc(lib_, "b2DistanceJoint_EnableMotor", {b2JointId, C_BOOL8})
public procedure b2DistanceJoint_EnableMotor(sequence jointId, atom enableMotor)
	c_proc(b2DistanceJoint_EnableMotor_, {jointId, enableMotor})
end procedure

constant b2DistanceJoint_IsMotorEnabled_ = define_c_func(lib_, "b2DistanceJoint_IsMotorEnabled", {b2JointId}, C_BOOL8)
public function b2DistanceJoint_IsMotorEnabled(sequence jointId)
	return c_func(b2DistanceJoint_IsMotorEnabled_, {jointId})
end function

constant b2DistanceJoint_SetTargetMotorSpeed_ = define_c_proc(lib_, "b2DistanceJoint_SetTargetMotorSpeed", {b2JointId, C_FLOAT})
public procedure b2DistanceJoint_SetTargetMotorSpeed(sequence jointId, atom motorSpeed)
	c_proc(b2DistanceJoint_SetTargetMotorSpeed_, {jointId, motorSpeed})
end procedure

constant b2DistanceJoint_GetTargetMotorSpeed_ = define_c_func(lib_, "b2DistanceJoint_GetTargetMotorSpeed", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetTargetMotorSpeed(sequence jointId)
	return c_func(b2DistanceJoint_GetTargetMotorSpeed_, {jointId})
end function

constant b2DistanceJoint_SetMaxMotorForce_ = define_c_proc(lib_, "b2DistanceJoint_SetMaxMotorForce", {b2JointId, C_FLOAT})
public procedure b2DistanceJoint_SetMaxMotorForce(sequence jointId, atom force)
	c_proc(b2DistanceJoint_SetMaxMotorForce_, {jointId, force})
end procedure

constant b2DistanceJoint_GetMaxMotorForce_ = define_c_func(lib_, "b2DistanceJoint_GetMaxMotorForce", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetMaxMotorForce(sequence jointId)
	return c_func(b2DistanceJoint_GetMaxMotorForce_, {jointId})
end function

constant b2DistanceJoint_GetCurrentMotorForce_ = define_c_func(lib_, "b2DistanceJoint_GetCurrentMotorForce", {b2JointId}, C_FLOAT)
public function b2DistanceJoint_GetCurrentMotorForce(sequence jointId)
	return c_func(b2DistanceJoint_GetCurrentMotorForce_, {jointId})
end function

constant b2CreateFilterJoint_ = define_c_func(lib_, "b2CreateFilterJoint", {b2WorldId, {b2FilterJointDef}}, b2JointId)
public function b2CreateFilterJoint(sequence worldId, object def)
	return c_func(b2CreateFilterJoint_, {worldId, structs_(def, 2)})
end function

constant b2CreateMotorJoint_ = define_c_func(lib_, "b2CreateMotorJoint", {b2WorldId, {b2MotorJointDef}}, b2JointId)
public function b2CreateMotorJoint(sequence worldId, object def)
	return c_func(b2CreateMotorJoint_, {worldId, structs_(def, 2)})
end function

constant b2MotorJoint_SetLinearVelocity_ = define_c_proc(lib_, "b2MotorJoint_SetLinearVelocity", {b2JointId, b2Vec2})
public procedure b2MotorJoint_SetLinearVelocity(sequence jointId, sequence velocity)
	c_proc(b2MotorJoint_SetLinearVelocity_, {jointId, velocity})
end procedure

constant b2MotorJoint_GetLinearVelocity_ = define_c_func(lib_, "b2MotorJoint_GetLinearVelocity", {b2JointId}, b2Vec2)
public function b2MotorJoint_GetLinearVelocity(sequence jointId)
	return c_func(b2MotorJoint_GetLinearVelocity_, {jointId})
end function

constant b2MotorJoint_SetAngularVelocity_ = define_c_proc(lib_, "b2MotorJoint_SetAngularVelocity", {b2JointId, C_FLOAT})
public procedure b2MotorJoint_SetAngularVelocity(sequence jointId, atom velocity)
	c_proc(b2MotorJoint_SetAngularVelocity_, {jointId, velocity})
end procedure

constant b2MotorJoint_GetAngularVelocity_ = define_c_func(lib_, "b2MotorJoint_GetAngularVelocity", {b2JointId}, C_FLOAT)
public function b2MotorJoint_GetAngularVelocity(sequence jointId)
	return c_func(b2MotorJoint_GetAngularVelocity_, {jointId})
end function

constant b2MotorJoint_SetMaxVelocityForce_ = define_c_proc(lib_, "b2MotorJoint_SetMaxVelocityForce", {b2JointId, C_FLOAT})
public procedure b2MotorJoint_SetMaxVelocityForce(sequence jointId, atom maxForce)
	c_proc(b2MotorJoint_SetMaxVelocityForce_, {jointId, maxForce})
end procedure

constant b2MotorJoint_GetMaxVelocityForce_ = define_c_func(lib_, "b2MotorJoint_GetMaxVelocityForce", {b2JointId}, C_FLOAT)
public function b2MotorJoint_GetMaxVelocityForce(sequence jointId)
	return c_func(b2MotorJoint_GetMaxVelocityForce_, {jointId})
end function

constant b2MotorJoint_SetMaxVelocityTorque_ = define_c_proc(lib_, "b2MotorJoint_SetMaxVelocityTorque", {b2JointId, C_FLOAT})
public procedure b2MotorJoint_SetMaxVelocityTorque(sequence jointId, atom maxTorque)
	c_proc(b2MotorJoint_SetMaxVelocityTorque_, {jointId, maxTorque})
end procedure

constant b2MotorJoint_GetMaxVelocityTorque_ = define_c_func(lib_, "b2MotorJoint_GetMaxVelocityTorque", {b2JointId}, C_FLOAT)
public function b2MotorJoint_GetMaxVelocityTorque(sequence jointId)
	return c_func(b2MotorJoint_GetMaxVelocityTorque_, {jointId})
end function

constant b2MotorJoint_SetLinearHertz_ = define_c_proc(lib_, "b2MotorJoint_SetLinearHertz", {b2JointId, C_FLOAT})
public procedure b2MotorJoint_SetLinearHertz(sequence jointId, atom hertz)
	c_proc(b2MotorJoint_SetLinearHertz_, {jointId, hertz})
end procedure

constant b2MotorJoint_GetLinearHertz_ = define_c_func(lib_, "b2MotorJoint_GetLinearHertz", {b2JointId}, C_FLOAT)
public function b2MotorJoint_GetLinearHertz(sequence jointId)
	return c_func(b2MotorJoint_GetLinearHertz_, {jointId})
end function

constant b2MotorJoint_SetLinearDampingRatio_ = define_c_proc(lib_, "b2MotorJoint_SetLinearDampingRatio", {b2JointId, C_FLOAT})
public procedure b2MotorJoint_SetLinearDampingRatio(sequence jointId, atom damping)
	c_proc(b2MotorJoint_SetLinearDampingRatio_, {jointId, damping})
end procedure

constant b2MotorJoint_GetLinearDampingRatio_ = define_c_func(lib_, "b2MotorJoint_GetLinearDampingRatio", {b2JointId}, C_FLOAT)
public function b2MotorJoint_GetLinearDampingRatio(sequence jointId)
	return c_func(b2MotorJoint_GetLinearDampingRatio_, {jointId})
end function

constant b2MotorJoint_SetAngularHertz_ = define_c_proc(lib_, "b2MotorJoint_SetAngularHertz", {b2JointId, C_FLOAT})
public procedure b2MotorJoint_SetAngularHertz(sequence jointId, atom hertz)
	c_proc(b2MotorJoint_SetAngularHertz_, {jointId, hertz})
end procedure

constant b2MotorJoint_GetAngularHertz_ = define_c_func(lib_, "b2MotorJoint_GetAngularHertz", {b2JointId}, C_FLOAT)
public function b2MotorJoint_GetAngularHertz(sequence jointId)
	return c_func(b2MotorJoint_GetAngularHertz_, {jointId})
end function

constant b2MotorJoint_SetAngularDampingRatio_ = define_c_proc(lib_, "b2MotorJoint_SetAngularDampingRatio", {b2JointId, C_FLOAT})
public procedure b2MotorJoint_SetAngularDampingRatio(sequence jointId, atom damping)
	c_proc(b2MotorJoint_SetAngularDampingRatio_, {jointId, damping})
end procedure

constant b2MotorJoint_GetAngularDampingRatio_ = define_c_func(lib_, "b2MotorJoint_GetAngularDampingRatio", {b2JointId}, C_FLOAT)
public function b2MotorJoint_GetAngularDampingRatio(sequence jointId)
	return c_func(b2MotorJoint_GetAngularDampingRatio_, {jointId})
end function

constant b2MotorJoint_SetMaxSpringForce_ = define_c_proc(lib_, "b2MotorJoint_SetMaxSpringForce", {b2JointId, C_FLOAT})
public procedure b2MotorJoint_SetMaxSpringForce(sequence jointId, atom maxForce)
	c_proc(b2MotorJoint_SetMaxSpringForce_, {jointId, maxForce})
end procedure

constant b2MotorJoint_GetMaxSpringForce_ = define_c_func(lib_, "b2MotorJoint_GetMaxSpringForce", {b2JointId}, C_FLOAT)
public function b2MotorJoint_GetMaxSpringForce(sequence jointId)
	return c_func(b2MotorJoint_GetMaxSpringForce_, {jointId})
end function

constant b2MotorJoint_SetMaxSpringTorque_ = define_c_proc(lib_, "b2MotorJoint_SetMaxSpringTorque", {b2JointId, C_FLOAT})
public procedure b2MotorJoint_SetMaxSpringTorque(sequence jointId, atom maxTorque)
	c_proc(b2MotorJoint_SetMaxSpringTorque_, {jointId, maxTorque})
end procedure

constant b2MotorJoint_GetMaxSpringTorque_ = define_c_func(lib_, "b2MotorJoint_GetMaxSpringTorque", {b2JointId}, C_FLOAT)
public function b2MotorJoint_GetMaxSpringTorque(sequence jointId)
	return c_func(b2MotorJoint_GetMaxSpringTorque_, {jointId})
end function

constant b2CreateMoverJoint_ = define_c_func(lib_, "b2CreateMoverJoint", {b2WorldId, {b2MoverJointDef}}, b2JointId)
public function b2CreateMoverJoint(sequence worldId, object def)
	return c_func(b2CreateMoverJoint_, {worldId, structs_(def, 2)})
end function

constant b2MoverJoint_SetLinearVelocity_ = define_c_proc(lib_, "b2MoverJoint_SetLinearVelocity", {b2JointId, b2Vec2})
public procedure b2MoverJoint_SetLinearVelocity(sequence jointId, sequence velocity)
	c_proc(b2MoverJoint_SetLinearVelocity_, {jointId, velocity})
end procedure

constant b2MoverJoint_GetLinearVelocity_ = define_c_func(lib_, "b2MoverJoint_GetLinearVelocity", {b2JointId}, b2Vec2)
public function b2MoverJoint_GetLinearVelocity(sequence jointId)
	return c_func(b2MoverJoint_GetLinearVelocity_, {jointId})
end function

constant b2MoverJoint_SetMaxVelocityForce_ = define_c_proc(lib_, "b2MoverJoint_SetMaxVelocityForce", {b2JointId, b2Vec2})
public procedure b2MoverJoint_SetMaxVelocityForce(sequence jointId, sequence maxForce)
	c_proc(b2MoverJoint_SetMaxVelocityForce_, {jointId, maxForce})
end procedure

constant b2MoverJoint_GetMaxVelocityForce_ = define_c_func(lib_, "b2MoverJoint_GetMaxVelocityForce", {b2JointId}, b2Vec2)
public function b2MoverJoint_GetMaxVelocityForce(sequence jointId)
	return c_func(b2MoverJoint_GetMaxVelocityForce_, {jointId})
end function

constant b2CreatePogoJoint_ = define_c_func(lib_, "b2CreatePogoJoint", {b2WorldId, {b2PogoJointDef}}, b2JointId)
public function b2CreatePogoJoint(sequence worldId, object def)
	return c_func(b2CreatePogoJoint_, {worldId, structs_(def, 2)})
end function

constant b2PogoJoint_SetRestLength_ = define_c_proc(lib_, "b2PogoJoint_SetRestLength", {b2JointId, C_FLOAT})
public procedure b2PogoJoint_SetRestLength(sequence jointId, atom length_)
	c_proc(b2PogoJoint_SetRestLength_, {jointId, length_})
end procedure

constant b2PogoJoint_GetRestLength_ = define_c_func(lib_, "b2PogoJoint_GetRestLength", {b2JointId}, C_FLOAT)
public function b2PogoJoint_GetRestLength(sequence jointId)
	return c_func(b2PogoJoint_GetRestLength_, {jointId})
end function

constant b2PogoJoint_SetSpringHertz_ = define_c_proc(lib_, "b2PogoJoint_SetSpringHertz", {b2JointId, C_FLOAT})
public procedure b2PogoJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b2PogoJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b2PogoJoint_GetSpringHertz_ = define_c_func(lib_, "b2PogoJoint_GetSpringHertz", {b2JointId}, C_FLOAT)
public function b2PogoJoint_GetSpringHertz(sequence jointId)
	return c_func(b2PogoJoint_GetSpringHertz_, {jointId})
end function

constant b2PogoJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b2PogoJoint_SetSpringDampingRatio", {b2JointId, C_FLOAT})
public procedure b2PogoJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b2PogoJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b2PogoJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b2PogoJoint_GetSpringDampingRatio", {b2JointId}, C_FLOAT)
public function b2PogoJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b2PogoJoint_GetSpringDampingRatio_, {jointId})
end function

constant b2PogoJoint_GetCurrentLength_ = define_c_func(lib_, "b2PogoJoint_GetCurrentLength", {b2JointId}, C_FLOAT)
public function b2PogoJoint_GetCurrentLength(sequence jointId)
	return c_func(b2PogoJoint_GetCurrentLength_, {jointId})
end function

constant b2PogoJoint_GetCurrentSpeed_ = define_c_func(lib_, "b2PogoJoint_GetCurrentSpeed", {b2JointId}, C_FLOAT)
public function b2PogoJoint_GetCurrentSpeed(sequence jointId)
	return c_func(b2PogoJoint_GetCurrentSpeed_, {jointId})
end function

constant b2PogoJoint_GetImpulse_ = define_c_func(lib_, "b2PogoJoint_GetImpulse", {b2JointId}, C_FLOAT)
public function b2PogoJoint_GetImpulse(sequence jointId)
	return c_func(b2PogoJoint_GetImpulse_, {jointId})
end function

constant b2CreatePrismaticJoint_ = define_c_func(lib_, "b2CreatePrismaticJoint", {b2WorldId, {b2PrismaticJointDef}}, b2JointId)
public function b2CreatePrismaticJoint(sequence worldId, object def)
	return c_func(b2CreatePrismaticJoint_, {worldId, structs_(def, 2)})
end function

constant b2PrismaticJoint_EnableSpring_ = define_c_proc(lib_, "b2PrismaticJoint_EnableSpring", {b2JointId, C_BOOL8})
public procedure b2PrismaticJoint_EnableSpring(sequence jointId, atom enableSpring)
	c_proc(b2PrismaticJoint_EnableSpring_, {jointId, enableSpring})
end procedure

constant b2PrismaticJoint_IsSpringEnabled_ = define_c_func(lib_, "b2PrismaticJoint_IsSpringEnabled", {b2JointId}, C_BOOL8)
public function b2PrismaticJoint_IsSpringEnabled(sequence jointId)
	return c_func(b2PrismaticJoint_IsSpringEnabled_, {jointId})
end function

constant b2PrismaticJoint_SetSpringHertz_ = define_c_proc(lib_, "b2PrismaticJoint_SetSpringHertz", {b2JointId, C_FLOAT})
public procedure b2PrismaticJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b2PrismaticJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b2PrismaticJoint_GetSpringHertz_ = define_c_func(lib_, "b2PrismaticJoint_GetSpringHertz", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetSpringHertz(sequence jointId)
	return c_func(b2PrismaticJoint_GetSpringHertz_, {jointId})
end function

constant b2PrismaticJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b2PrismaticJoint_SetSpringDampingRatio", {b2JointId, C_FLOAT})
public procedure b2PrismaticJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b2PrismaticJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b2PrismaticJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b2PrismaticJoint_GetSpringDampingRatio", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b2PrismaticJoint_GetSpringDampingRatio_, {jointId})
end function

constant b2PrismaticJoint_SetTargetTranslation_ = define_c_proc(lib_, "b2PrismaticJoint_SetTargetTranslation", {b2JointId, C_FLOAT})
public procedure b2PrismaticJoint_SetTargetTranslation(sequence jointId, atom translation)
	c_proc(b2PrismaticJoint_SetTargetTranslation_, {jointId, translation})
end procedure

constant b2PrismaticJoint_GetTargetTranslation_ = define_c_func(lib_, "b2PrismaticJoint_GetTargetTranslation", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetTargetTranslation(sequence jointId)
	return c_func(b2PrismaticJoint_GetTargetTranslation_, {jointId})
end function

constant b2PrismaticJoint_EnableLimit_ = define_c_proc(lib_, "b2PrismaticJoint_EnableLimit", {b2JointId, C_BOOL8})
public procedure b2PrismaticJoint_EnableLimit(sequence jointId, atom enableLimit)
	c_proc(b2PrismaticJoint_EnableLimit_, {jointId, enableLimit})
end procedure

constant b2PrismaticJoint_IsLimitEnabled_ = define_c_func(lib_, "b2PrismaticJoint_IsLimitEnabled", {b2JointId}, C_BOOL8)
public function b2PrismaticJoint_IsLimitEnabled(sequence jointId)
	return c_func(b2PrismaticJoint_IsLimitEnabled_, {jointId})
end function

constant b2PrismaticJoint_GetLowerLimit_ = define_c_func(lib_, "b2PrismaticJoint_GetLowerLimit", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetLowerLimit(sequence jointId)
	return c_func(b2PrismaticJoint_GetLowerLimit_, {jointId})
end function

constant b2PrismaticJoint_GetUpperLimit_ = define_c_func(lib_, "b2PrismaticJoint_GetUpperLimit", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetUpperLimit(sequence jointId)
	return c_func(b2PrismaticJoint_GetUpperLimit_, {jointId})
end function

constant b2PrismaticJoint_SetLimits_ = define_c_proc(lib_, "b2PrismaticJoint_SetLimits", {b2JointId, C_FLOAT, C_FLOAT})
public procedure b2PrismaticJoint_SetLimits(sequence jointId, atom lower, atom upper)
	c_proc(b2PrismaticJoint_SetLimits_, {jointId, lower, upper})
end procedure

constant b2PrismaticJoint_EnableMotor_ = define_c_proc(lib_, "b2PrismaticJoint_EnableMotor", {b2JointId, C_BOOL8})
public procedure b2PrismaticJoint_EnableMotor(sequence jointId, atom enableMotor)
	c_proc(b2PrismaticJoint_EnableMotor_, {jointId, enableMotor})
end procedure

constant b2PrismaticJoint_IsMotorEnabled_ = define_c_func(lib_, "b2PrismaticJoint_IsMotorEnabled", {b2JointId}, C_BOOL8)
public function b2PrismaticJoint_IsMotorEnabled(sequence jointId)
	return c_func(b2PrismaticJoint_IsMotorEnabled_, {jointId})
end function

constant b2PrismaticJoint_SetTargetMotorSpeed_ = define_c_proc(lib_, "b2PrismaticJoint_SetTargetMotorSpeed", {b2JointId, C_FLOAT})
public procedure b2PrismaticJoint_SetTargetMotorSpeed(sequence jointId, atom motorSpeed)
	c_proc(b2PrismaticJoint_SetTargetMotorSpeed_, {jointId, motorSpeed})
end procedure

constant b2PrismaticJoint_GetTargetMotorSpeed_ = define_c_func(lib_, "b2PrismaticJoint_GetTargetMotorSpeed", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetTargetMotorSpeed(sequence jointId)
	return c_func(b2PrismaticJoint_GetTargetMotorSpeed_, {jointId})
end function

constant b2PrismaticJoint_SetMaxMotorForce_ = define_c_proc(lib_, "b2PrismaticJoint_SetMaxMotorForce", {b2JointId, C_FLOAT})
public procedure b2PrismaticJoint_SetMaxMotorForce(sequence jointId, atom force)
	c_proc(b2PrismaticJoint_SetMaxMotorForce_, {jointId, force})
end procedure

constant b2PrismaticJoint_GetMaxMotorForce_ = define_c_func(lib_, "b2PrismaticJoint_GetMaxMotorForce", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetMaxMotorForce(sequence jointId)
	return c_func(b2PrismaticJoint_GetMaxMotorForce_, {jointId})
end function

constant b2PrismaticJoint_GetCurrentTranslation_ = define_c_func(lib_, "b2PrismaticJoint_GetCurrentTranslation", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetCurrentTranslation(sequence jointId)
	return c_func(b2PrismaticJoint_GetCurrentTranslation_, {jointId})
end function

constant b2PrismaticJoint_GetCurrentSpeed_ = define_c_func(lib_, "b2PrismaticJoint_GetCurrentSpeed", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetCurrentSpeed(sequence jointId)
	return c_func(b2PrismaticJoint_GetCurrentSpeed_, {jointId})
end function

constant b2PrismaticJoint_GetCurrentMotorForce_ = define_c_func(lib_, "b2PrismaticJoint_GetCurrentMotorForce", {b2JointId}, C_FLOAT)
public function b2PrismaticJoint_GetCurrentMotorForce(sequence jointId)
	return c_func(b2PrismaticJoint_GetCurrentMotorForce_, {jointId})
end function

constant b2CreateRevoluteJoint_ = define_c_func(lib_, "b2CreateRevoluteJoint", {b2WorldId, {b2RevoluteJointDef}}, b2JointId)
public function b2CreateRevoluteJoint(sequence worldId, object def)
	return c_func(b2CreateRevoluteJoint_, {worldId, structs_(def, 2)})
end function

constant b2RevoluteJoint_EnableSpring_ = define_c_proc(lib_, "b2RevoluteJoint_EnableSpring", {b2JointId, C_BOOL8})
public procedure b2RevoluteJoint_EnableSpring(sequence jointId, atom enableSpring)
	c_proc(b2RevoluteJoint_EnableSpring_, {jointId, enableSpring})
end procedure

constant b2RevoluteJoint_IsSpringEnabled_ = define_c_func(lib_, "b2RevoluteJoint_IsSpringEnabled", {b2JointId}, C_BOOL8)
public function b2RevoluteJoint_IsSpringEnabled(sequence jointId)
	return c_func(b2RevoluteJoint_IsSpringEnabled_, {jointId})
end function

constant b2RevoluteJoint_SetSpringHertz_ = define_c_proc(lib_, "b2RevoluteJoint_SetSpringHertz", {b2JointId, C_FLOAT})
public procedure b2RevoluteJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b2RevoluteJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b2RevoluteJoint_GetSpringHertz_ = define_c_func(lib_, "b2RevoluteJoint_GetSpringHertz", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetSpringHertz(sequence jointId)
	return c_func(b2RevoluteJoint_GetSpringHertz_, {jointId})
end function

constant b2RevoluteJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b2RevoluteJoint_SetSpringDampingRatio", {b2JointId, C_FLOAT})
public procedure b2RevoluteJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b2RevoluteJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b2RevoluteJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b2RevoluteJoint_GetSpringDampingRatio", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b2RevoluteJoint_GetSpringDampingRatio_, {jointId})
end function

constant b2RevoluteJoint_SetTargetAngle_ = define_c_proc(lib_, "b2RevoluteJoint_SetTargetAngle", {b2JointId, C_FLOAT})
public procedure b2RevoluteJoint_SetTargetAngle(sequence jointId, atom angle)
	c_proc(b2RevoluteJoint_SetTargetAngle_, {jointId, angle})
end procedure

constant b2RevoluteJoint_GetTargetAngle_ = define_c_func(lib_, "b2RevoluteJoint_GetTargetAngle", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetTargetAngle(sequence jointId)
	return c_func(b2RevoluteJoint_GetTargetAngle_, {jointId})
end function

constant b2RevoluteJoint_EnableLimit_ = define_c_proc(lib_, "b2RevoluteJoint_EnableLimit", {b2JointId, C_BOOL8})
public procedure b2RevoluteJoint_EnableLimit(sequence jointId, atom enableLimit)
	c_proc(b2RevoluteJoint_EnableLimit_, {jointId, enableLimit})
end procedure

constant b2RevoluteJoint_IsLimitEnabled_ = define_c_func(lib_, "b2RevoluteJoint_IsLimitEnabled", {b2JointId}, C_BOOL8)
public function b2RevoluteJoint_IsLimitEnabled(sequence jointId)
	return c_func(b2RevoluteJoint_IsLimitEnabled_, {jointId})
end function

constant b2RevoluteJoint_GetLowerLimit_ = define_c_func(lib_, "b2RevoluteJoint_GetLowerLimit", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetLowerLimit(sequence jointId)
	return c_func(b2RevoluteJoint_GetLowerLimit_, {jointId})
end function

constant b2RevoluteJoint_GetUpperLimit_ = define_c_func(lib_, "b2RevoluteJoint_GetUpperLimit", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetUpperLimit(sequence jointId)
	return c_func(b2RevoluteJoint_GetUpperLimit_, {jointId})
end function

constant b2RevoluteJoint_SetLimits_ = define_c_proc(lib_, "b2RevoluteJoint_SetLimits", {b2JointId, C_FLOAT, C_FLOAT})
public procedure b2RevoluteJoint_SetLimits(sequence jointId, atom lower, atom upper)
	c_proc(b2RevoluteJoint_SetLimits_, {jointId, lower, upper})
end procedure

constant b2RevoluteJoint_EnableMotor_ = define_c_proc(lib_, "b2RevoluteJoint_EnableMotor", {b2JointId, C_BOOL8})
public procedure b2RevoluteJoint_EnableMotor(sequence jointId, atom enableMotor)
	c_proc(b2RevoluteJoint_EnableMotor_, {jointId, enableMotor})
end procedure

constant b2RevoluteJoint_IsMotorEnabled_ = define_c_func(lib_, "b2RevoluteJoint_IsMotorEnabled", {b2JointId}, C_BOOL8)
public function b2RevoluteJoint_IsMotorEnabled(sequence jointId)
	return c_func(b2RevoluteJoint_IsMotorEnabled_, {jointId})
end function

constant b2RevoluteJoint_SetTargetMotorSpeed_ = define_c_proc(lib_, "b2RevoluteJoint_SetTargetMotorSpeed", {b2JointId, C_FLOAT})
public procedure b2RevoluteJoint_SetTargetMotorSpeed(sequence jointId, atom motorSpeed)
	c_proc(b2RevoluteJoint_SetTargetMotorSpeed_, {jointId, motorSpeed})
end procedure

constant b2RevoluteJoint_GetTargetMotorSpeed_ = define_c_func(lib_, "b2RevoluteJoint_GetTargetMotorSpeed", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetTargetMotorSpeed(sequence jointId)
	return c_func(b2RevoluteJoint_GetTargetMotorSpeed_, {jointId})
end function

constant b2RevoluteJoint_SetMaxMotorTorque_ = define_c_proc(lib_, "b2RevoluteJoint_SetMaxMotorTorque", {b2JointId, C_FLOAT})
public procedure b2RevoluteJoint_SetMaxMotorTorque(sequence jointId, atom torque)
	c_proc(b2RevoluteJoint_SetMaxMotorTorque_, {jointId, torque})
end procedure

constant b2RevoluteJoint_GetMaxMotorTorque_ = define_c_func(lib_, "b2RevoluteJoint_GetMaxMotorTorque", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetMaxMotorTorque(sequence jointId)
	return c_func(b2RevoluteJoint_GetMaxMotorTorque_, {jointId})
end function

constant b2RevoluteJoint_GetCurrentAngle_ = define_c_func(lib_, "b2RevoluteJoint_GetCurrentAngle", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetCurrentAngle(sequence jointId)
	return c_func(b2RevoluteJoint_GetCurrentAngle_, {jointId})
end function

constant b2RevoluteJoint_GetCurrentSpeed_ = define_c_func(lib_, "b2RevoluteJoint_GetCurrentSpeed", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetCurrentSpeed(sequence jointId)
	return c_func(b2RevoluteJoint_GetCurrentSpeed_, {jointId})
end function

constant b2RevoluteJoint_GetCurrentMotorTorque_ = define_c_func(lib_, "b2RevoluteJoint_GetCurrentMotorTorque", {b2JointId}, C_FLOAT)
public function b2RevoluteJoint_GetCurrentMotorTorque(sequence jointId)
	return c_func(b2RevoluteJoint_GetCurrentMotorTorque_, {jointId})
end function

constant b2CreateWeldJoint_ = define_c_func(lib_, "b2CreateWeldJoint", {b2WorldId, {b2WeldJointDef}}, b2JointId)
public function b2CreateWeldJoint(sequence worldId, object def)
	return c_func(b2CreateWeldJoint_, {worldId, structs_(def, 2)})
end function

constant b2WeldJoint_SetLinearHertz_ = define_c_proc(lib_, "b2WeldJoint_SetLinearHertz", {b2JointId, C_FLOAT})
public procedure b2WeldJoint_SetLinearHertz(sequence jointId, atom hertz)
	c_proc(b2WeldJoint_SetLinearHertz_, {jointId, hertz})
end procedure

constant b2WeldJoint_GetLinearHertz_ = define_c_func(lib_, "b2WeldJoint_GetLinearHertz", {b2JointId}, C_FLOAT)
public function b2WeldJoint_GetLinearHertz(sequence jointId)
	return c_func(b2WeldJoint_GetLinearHertz_, {jointId})
end function

constant b2WeldJoint_SetLinearDampingRatio_ = define_c_proc(lib_, "b2WeldJoint_SetLinearDampingRatio", {b2JointId, C_FLOAT})
public procedure b2WeldJoint_SetLinearDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b2WeldJoint_SetLinearDampingRatio_, {jointId, dampingRatio})
end procedure

constant b2WeldJoint_GetLinearDampingRatio_ = define_c_func(lib_, "b2WeldJoint_GetLinearDampingRatio", {b2JointId}, C_FLOAT)
public function b2WeldJoint_GetLinearDampingRatio(sequence jointId)
	return c_func(b2WeldJoint_GetLinearDampingRatio_, {jointId})
end function

constant b2WeldJoint_SetAngularHertz_ = define_c_proc(lib_, "b2WeldJoint_SetAngularHertz", {b2JointId, C_FLOAT})
public procedure b2WeldJoint_SetAngularHertz(sequence jointId, atom hertz)
	c_proc(b2WeldJoint_SetAngularHertz_, {jointId, hertz})
end procedure

constant b2WeldJoint_GetAngularHertz_ = define_c_func(lib_, "b2WeldJoint_GetAngularHertz", {b2JointId}, C_FLOAT)
public function b2WeldJoint_GetAngularHertz(sequence jointId)
	return c_func(b2WeldJoint_GetAngularHertz_, {jointId})
end function

constant b2WeldJoint_SetAngularDampingRatio_ = define_c_proc(lib_, "b2WeldJoint_SetAngularDampingRatio", {b2JointId, C_FLOAT})
public procedure b2WeldJoint_SetAngularDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b2WeldJoint_SetAngularDampingRatio_, {jointId, dampingRatio})
end procedure

constant b2WeldJoint_GetAngularDampingRatio_ = define_c_func(lib_, "b2WeldJoint_GetAngularDampingRatio", {b2JointId}, C_FLOAT)
public function b2WeldJoint_GetAngularDampingRatio(sequence jointId)
	return c_func(b2WeldJoint_GetAngularDampingRatio_, {jointId})
end function

constant b2CreateWheelJoint_ = define_c_func(lib_, "b2CreateWheelJoint", {b2WorldId, {b2WheelJointDef}}, b2JointId)
public function b2CreateWheelJoint(sequence worldId, object def)
	return c_func(b2CreateWheelJoint_, {worldId, structs_(def, 2)})
end function

constant b2WheelJoint_EnableSpring_ = define_c_proc(lib_, "b2WheelJoint_EnableSpring", {b2JointId, C_BOOL8})
public procedure b2WheelJoint_EnableSpring(sequence jointId, atom enableSpring)
	c_proc(b2WheelJoint_EnableSpring_, {jointId, enableSpring})
end procedure

constant b2WheelJoint_IsSpringEnabled_ = define_c_func(lib_, "b2WheelJoint_IsSpringEnabled", {b2JointId}, C_BOOL8)
public function b2WheelJoint_IsSpringEnabled(sequence jointId)
	return c_func(b2WheelJoint_IsSpringEnabled_, {jointId})
end function

constant b2WheelJoint_SetSpringHertz_ = define_c_proc(lib_, "b2WheelJoint_SetSpringHertz", {b2JointId, C_FLOAT})
public procedure b2WheelJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b2WheelJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b2WheelJoint_GetSpringHertz_ = define_c_func(lib_, "b2WheelJoint_GetSpringHertz", {b2JointId}, C_FLOAT)
public function b2WheelJoint_GetSpringHertz(sequence jointId)
	return c_func(b2WheelJoint_GetSpringHertz_, {jointId})
end function

constant b2WheelJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b2WheelJoint_SetSpringDampingRatio", {b2JointId, C_FLOAT})
public procedure b2WheelJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b2WheelJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b2WheelJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b2WheelJoint_GetSpringDampingRatio", {b2JointId}, C_FLOAT)
public function b2WheelJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b2WheelJoint_GetSpringDampingRatio_, {jointId})
end function

constant b2WheelJoint_EnableLimit_ = define_c_proc(lib_, "b2WheelJoint_EnableLimit", {b2JointId, C_BOOL8})
public procedure b2WheelJoint_EnableLimit(sequence jointId, atom enableLimit)
	c_proc(b2WheelJoint_EnableLimit_, {jointId, enableLimit})
end procedure

constant b2WheelJoint_IsLimitEnabled_ = define_c_func(lib_, "b2WheelJoint_IsLimitEnabled", {b2JointId}, C_BOOL8)
public function b2WheelJoint_IsLimitEnabled(sequence jointId)
	return c_func(b2WheelJoint_IsLimitEnabled_, {jointId})
end function

constant b2WheelJoint_GetLowerLimit_ = define_c_func(lib_, "b2WheelJoint_GetLowerLimit", {b2JointId}, C_FLOAT)
public function b2WheelJoint_GetLowerLimit(sequence jointId)
	return c_func(b2WheelJoint_GetLowerLimit_, {jointId})
end function

constant b2WheelJoint_GetUpperLimit_ = define_c_func(lib_, "b2WheelJoint_GetUpperLimit", {b2JointId}, C_FLOAT)
public function b2WheelJoint_GetUpperLimit(sequence jointId)
	return c_func(b2WheelJoint_GetUpperLimit_, {jointId})
end function

constant b2WheelJoint_SetLimits_ = define_c_proc(lib_, "b2WheelJoint_SetLimits", {b2JointId, C_FLOAT, C_FLOAT})
public procedure b2WheelJoint_SetLimits(sequence jointId, atom lower, atom upper)
	c_proc(b2WheelJoint_SetLimits_, {jointId, lower, upper})
end procedure

constant b2WheelJoint_EnableMotor_ = define_c_proc(lib_, "b2WheelJoint_EnableMotor", {b2JointId, C_BOOL8})
public procedure b2WheelJoint_EnableMotor(sequence jointId, atom enableMotor)
	c_proc(b2WheelJoint_EnableMotor_, {jointId, enableMotor})
end procedure

constant b2WheelJoint_IsMotorEnabled_ = define_c_func(lib_, "b2WheelJoint_IsMotorEnabled", {b2JointId}, C_BOOL8)
public function b2WheelJoint_IsMotorEnabled(sequence jointId)
	return c_func(b2WheelJoint_IsMotorEnabled_, {jointId})
end function

constant b2WheelJoint_SetTargetMotorSpeed_ = define_c_proc(lib_, "b2WheelJoint_SetTargetMotorSpeed", {b2JointId, C_FLOAT})
public procedure b2WheelJoint_SetTargetMotorSpeed(sequence jointId, atom motorSpeed)
	c_proc(b2WheelJoint_SetTargetMotorSpeed_, {jointId, motorSpeed})
end procedure

constant b2WheelJoint_GetTargetMotorSpeed_ = define_c_func(lib_, "b2WheelJoint_GetTargetMotorSpeed", {b2JointId}, C_FLOAT)
public function b2WheelJoint_GetTargetMotorSpeed(sequence jointId)
	return c_func(b2WheelJoint_GetTargetMotorSpeed_, {jointId})
end function

constant b2WheelJoint_SetMaxMotorTorque_ = define_c_proc(lib_, "b2WheelJoint_SetMaxMotorTorque", {b2JointId, C_FLOAT})
public procedure b2WheelJoint_SetMaxMotorTorque(sequence jointId, atom torque)
	c_proc(b2WheelJoint_SetMaxMotorTorque_, {jointId, torque})
end procedure

constant b2WheelJoint_GetMaxMotorTorque_ = define_c_func(lib_, "b2WheelJoint_GetMaxMotorTorque", {b2JointId}, C_FLOAT)
public function b2WheelJoint_GetMaxMotorTorque(sequence jointId)
	return c_func(b2WheelJoint_GetMaxMotorTorque_, {jointId})
end function

constant b2WheelJoint_GetCurrentMotorTorque_ = define_c_func(lib_, "b2WheelJoint_GetCurrentMotorTorque", {b2JointId}, C_FLOAT)
public function b2WheelJoint_GetCurrentMotorTorque(sequence jointId)
	return c_func(b2WheelJoint_GetCurrentMotorTorque_, {jointId})
end function

constant b2Contact_IsValid_ = define_c_func(lib_, "b2Contact_IsValid", {b2ContactId}, C_BOOL8)
public function b2Contact_IsValid(sequence id)
	return c_func(b2Contact_IsValid_, {id})
end function

constant b2Contact_GetData_ = define_c_func(lib_, "b2Contact_GetData", {b2ContactId}, b2ContactData)
public function b2Contact_GetData(sequence contactId)
	return c_func(b2Contact_GetData_, {contactId})
end function

constant b2ValidateRecording_ = define_c_func(lib_, "b2ValidateRecording", {C_POINTER, C_INT, C_INT}, C_BOOL8)
public function b2ValidateRecording(atom data, atom size, atom workerCount)
	return c_func(b2ValidateRecording_, {data, size, workerCount})
end function

constant b2CreateReplay_ = define_c_func(lib_, "b2CreateReplay", {C_POINTER, C_INT, C_INT}, C_POINTER)
public function b2CreateReplay(atom data, atom size, atom workerCount)
	return c_func(b2CreateReplay_, {data, size, workerCount})
end function

constant b2DestroyReplay_ = define_c_proc(lib_, "b2DestroyReplay", {C_POINTER})
public procedure b2DestroyReplay(atom player)
	c_proc(b2DestroyReplay_, {player})
end procedure

constant b2Replay_StepFrame_ = define_c_func(lib_, "b2Replay_StepFrame", {C_POINTER}, C_BOOL8)
public function b2Replay_StepFrame(atom player)
	return c_func(b2Replay_StepFrame_, {player})
end function

constant b2Replay_GetWorldId_ = define_c_func(lib_, "b2Replay_GetWorldId", {C_POINTER}, b2WorldId)
public function b2Replay_GetWorldId(atom player)
	return c_func(b2Replay_GetWorldId_, {player})
end function

constant b2Replay_Restart_ = define_c_proc(lib_, "b2Replay_Restart", {C_POINTER})
public procedure b2Replay_Restart(atom player)
	c_proc(b2Replay_Restart_, {player})
end procedure

constant b2Replay_SeekFrame_ = define_c_proc(lib_, "b2Replay_SeekFrame", {C_POINTER, C_INT})
public procedure b2Replay_SeekFrame(atom player, atom targetFrame)
	c_proc(b2Replay_SeekFrame_, {player, targetFrame})
end procedure

constant b2Replay_GetFrame_ = define_c_func(lib_, "b2Replay_GetFrame", {C_POINTER}, C_INT)
public function b2Replay_GetFrame(atom player)
	return c_func(b2Replay_GetFrame_, {player})
end function

constant b2Replay_GetInfo_ = define_c_func(lib_, "b2Replay_GetInfo", {C_POINTER}, b2ReplayInfo)
public function b2Replay_GetInfo(atom player)
	return c_func(b2Replay_GetInfo_, {player})
end function

constant b2Replay_IsAtEnd_ = define_c_func(lib_, "b2Replay_IsAtEnd", {C_POINTER}, C_BOOL8)
public function b2Replay_IsAtEnd(atom player)
	return c_func(b2Replay_IsAtEnd_, {player})
end function

constant b2Replay_HasDiverged_ = define_c_func(lib_, "b2Replay_HasDiverged", {C_POINTER}, C_BOOL8)
public function b2Replay_HasDiverged(atom player)
	return c_func(b2Replay_HasDiverged_, {player})
end function

constant b2Replay_GetDivergeFrame_ = define_c_func(lib_, "b2Replay_GetDivergeFrame", {C_POINTER}, C_INT)
public function b2Replay_GetDivergeFrame(atom player)
	return c_func(b2Replay_GetDivergeFrame_, {player})
end function

constant b2Replay_SetKeyframePolicy_ = define_c_proc(lib_, "b2Replay_SetKeyframePolicy", {C_POINTER, C_SIZE_T, C_INT})
public procedure b2Replay_SetKeyframePolicy(atom player, atom budgetBytes, atom minIntervalFrames)
	c_proc(b2Replay_SetKeyframePolicy_, {player, budgetBytes, minIntervalFrames})
end procedure

constant b2Replay_GetKeyframeBudget_ = define_c_func(lib_, "b2Replay_GetKeyframeBudget", {C_POINTER}, C_SIZE_T)
public function b2Replay_GetKeyframeBudget(atom player)
	return c_func(b2Replay_GetKeyframeBudget_, {player})
end function

constant b2Replay_GetKeyframeMinInterval_ = define_c_func(lib_, "b2Replay_GetKeyframeMinInterval", {C_POINTER}, C_INT)
public function b2Replay_GetKeyframeMinInterval(atom player)
	return c_func(b2Replay_GetKeyframeMinInterval_, {player})
end function

constant b2Replay_GetKeyframeInterval_ = define_c_func(lib_, "b2Replay_GetKeyframeInterval", {C_POINTER}, C_INT)
public function b2Replay_GetKeyframeInterval(atom player)
	return c_func(b2Replay_GetKeyframeInterval_, {player})
end function

constant b2Replay_GetKeyframeBytes_ = define_c_func(lib_, "b2Replay_GetKeyframeBytes", {C_POINTER}, C_SIZE_T)
public function b2Replay_GetKeyframeBytes(atom player)
	return c_func(b2Replay_GetKeyframeBytes_, {player})
end function

constant b2Replay_DrawFrameQueries_ = define_c_proc(lib_, "b2Replay_DrawFrameQueries", {C_POINTER, C_POINTER, C_INT})
public procedure b2Replay_DrawFrameQueries(atom player, atom draw, atom queryIndex)
	c_proc(b2Replay_DrawFrameQueries_, {player, draw, queryIndex})
end procedure

constant b2Replay_GetFrameQueryCount_ = define_c_func(lib_, "b2Replay_GetFrameQueryCount", {C_POINTER}, C_INT)
public function b2Replay_GetFrameQueryCount(atom player)
	return c_func(b2Replay_GetFrameQueryCount_, {player})
end function

constant b2Replay_GetFrameQuery_ = define_c_func(lib_, "b2Replay_GetFrameQuery", {C_POINTER, C_INT}, b2ReplayQueryInfo)
public function b2Replay_GetFrameQuery(atom player, atom index)
	return c_func(b2Replay_GetFrameQuery_, {player, index})
end function

constant b2Replay_GetFrameQueryHit_ = define_c_func(lib_, "b2Replay_GetFrameQueryHit", {C_POINTER, C_INT, C_INT}, b2ReplayQueryHit)
public function b2Replay_GetFrameQueryHit(atom player, atom queryIndex, atom hitIndex)
	return c_func(b2Replay_GetFrameQueryHit_, {player, queryIndex, hitIndex})
end function

constant b2Replay_GetBodyCount_ = define_c_func(lib_, "b2Replay_GetBodyCount", {C_POINTER}, C_INT)
public function b2Replay_GetBodyCount(atom player)
	return c_func(b2Replay_GetBodyCount_, {player})
end function

constant b2Replay_GetBodyId_ = define_c_func(lib_, "b2Replay_GetBodyId", {C_POINTER, C_INT}, b2BodyId)
public function b2Replay_GetBodyId(atom player, atom index)
	return c_func(b2Replay_GetBodyId_, {player, index})
end function

-- the addresses of the library's variables: read them with peek_c()
public constant
	b2_lengthUnitsPerMeter = define_c_var(lib_, "b2_lengthUnitsPerMeter")

-- Not bound:
--   b2_emptySimplexCache: not a constant expression: b2SimplexCache{ .count = 0, .indexA = @import("std").mem.zeroes([3]u8), .indexB = @import("std").mem.zeroes([3]u8), }
--   B2_SPECULATIVE_DISTANCE: not a constant expression: @as(f32, 4.0) * B2_LINEAR_SLOP
--   B2_CONTACT_RECYCLE_DISTANCE: not a constant expression: @as(f32, 10.0) * B2_LINEAR_SLOP
