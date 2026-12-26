-- Bindings for box3d.h, made by bin/neubind.neu. Do not edit: run neubind
-- again instead.

namespace box3d

public include std/dll.e
include std/error.e

ifdef WINDOWS then
	constant lib_ = open_dll({"box3d.dll"})
elsifdef OSX then
	constant lib_ = open_dll({"libbox3d.dylib", "/opt/homebrew/lib/libbox3d.dylib", "/usr/local/lib/libbox3d.dylib"})
elsedef
	constant lib_ = open_dll({"libbox3d.so"})
end ifdef
if lib_ = 0 then
	error:crash("cannot open the library for box3d.h")
end if

public constant
	b3Vec3_zero = {0, 0, 0},
	b3Vec3_one = {1, 1, 1},
	b3Vec3_axisX = {1, 0, 0},
	b3Vec3_axisY = {0, 1, 0},
	b3Vec3_axisZ = {0, 0, 1},
	b3Quat_identity = {{0, 0, 0}, 1},
	b3Transform_identity = {{0, 0, 0}, {{0, 0, 0}, 1}},
	b3Mat3_zero = {{0, 0, 0}, {0, 0, 0}, {0, 0, 0}},
	b3Mat3_identity = {{1, 0, 0}, {0, 1, 0}, {0, 0, 1}},
	b3Pos_zero = {0, 0, 0},
	b3WorldTransform_identity = {{0, 0, 0}, {{0, 0, 0}, 1}},
	b3_nullWorldId = {0, 0},
	b3_nullBodyId = {0, 0, 0},
	b3_nullShapeId = {0, 0, 0},
	b3_nullJointId = {0, 0, 0},
	b3_nullContactId = {0, 0, 0, 0},
	b3_taskPairs = 0,
	b3_taskCollide = 1,
	b3_taskTreeRebuild = 2,
	b3_taskIslandSplit = 3,
	b3_taskSolver = 4,
	b3_taskFinalize = 5,
	b3_taskContinuous = 6,
	b3_taskSensors = 7,
	b3_taskTypeCount = 8,
	b3_capsuleShape = 0,
	b3_compoundShape = 1,
	b3_heightShape = 2,
	b3_hullShape = 3,
	b3_meshShape = 4,
	b3_sphereShape = 5,
	b3_shapeTypeCount = 6,
	b3_staticBody = 0,
	b3_kinematicBody = 1,
	b3_dynamicBody = 2,
	b3_bodyTypeCount = 3,
	b3_parallelJoint = 0,
	b3_distanceJoint = 1,
	b3_filterJoint = 2,
	b3_motorJoint = 3,
	b3_prismaticJoint = 4,
	b3_revoluteJoint = 5,
	b3_sphericalJoint = 6,
	b3_weldJoint = 7,
	b3_wheelJoint = 8,
	b3_moverJoint = 9,
	b3_pogoJoint = 10,
	b3_motionLockJoint = 11,
	b3_tireJoint = 12,
	b3_toiStateUnknown = 0,
	b3_toiStateFailed = 1,
	b3_toiStateOverlapped = 2,
	b3_toiStateHit = 3,
	b3_toiStateSeparated = 4,
	b3_concaveEdge1 = 1,
	b3_concaveEdge2 = 2,
	b3_concaveEdge3 = 4,
	b3_inverseConcaveEdge1 = 16,
	b3_inverseConcaveEdge2 = 32,
	b3_inverseConcaveEdge3 = 64,
	b3_allConcaveEdges = 7,
	b3_flatEdge1 = 17,
	b3_flatEdge2 = 34,
	b3_flatEdge3 = 68,
	b3_allFlatEdges = 119,
	b3_flatVertex = 1,
	b3_concaveVertex = 2,
	b3_invalidAxis = 0,
	b3_backsideAxis = 1,
	b3_faceAxisA = 2,
	b3_faceAxisB = 3,
	b3_edgePairAxis = 4,
	b3_closestPointsAxis = 5,
	b3_manualFaceAxisA = 6,
	b3_manualFaceAxisB = 7,
	b3_manualEdgePairAxis = 8,
	b3_featureNone = 0,
	b3_featureTriangleFace = 1,
	b3_featureHullFace = 2,
	b3_featureEdge1 = 3,
	b3_featureEdge2 = 4,
	b3_featureEdge3 = 5,
	b3_featureVertex1 = 6,
	b3_featureVertex2 = 7,
	b3_featureVertex3 = 8,
	b3_meshContactHullFace = 1,
	b3_meshContactSnapped = 2,
	b3_meshContactDeep = 4,
	b3_colorAliceBlue = 15792383,
	b3_colorAntiqueWhite = 16444375,
	b3_colorAqua = 65535,
	b3_colorAquamarine = 8388564,
	b3_colorAzure = 15794175,
	b3_colorBeige = 16119260,
	b3_colorBisque = 16770244,
	b3_colorBlack = 0,
	b3_colorBlanchedAlmond = 16772045,
	b3_colorBlue = 255,
	b3_colorBlueViolet = 9055202,
	b3_colorBrown = 10824234,
	b3_colorBurlywood = 14596231,
	b3_colorCadetBlue = 6266528,
	b3_colorChartreuse = 8388352,
	b3_colorChocolate = 13789470,
	b3_colorCoral = 16744272,
	b3_colorCornflowerBlue = 6591981,
	b3_colorCornsilk = 16775388,
	b3_colorCrimson = 14423100,
	b3_colorCyan = 65535,
	b3_colorDarkBlue = 139,
	b3_colorDarkCyan = 35723,
	b3_colorDarkGoldenRod = 12092939,
	b3_colorDarkGray = 11119017,
	b3_colorDarkGreen = 25600,
	b3_colorDarkKhaki = 12433259,
	b3_colorDarkMagenta = 9109643,
	b3_colorDarkOliveGreen = 5597999,
	b3_colorDarkOrange = 16747520,
	b3_colorDarkOrchid = 10040012,
	b3_colorDarkRed = 9109504,
	b3_colorDarkSalmon = 15308410,
	b3_colorDarkSeaGreen = 9419919,
	b3_colorDarkSlateBlue = 4734347,
	b3_colorDarkSlateGray = 3100495,
	b3_colorDarkTurquoise = 52945,
	b3_colorDarkViolet = 9699539,
	b3_colorDeepPink = 16716947,
	b3_colorDeepSkyBlue = 49151,
	b3_colorDimGray = 6908265,
	b3_colorDodgerBlue = 2003199,
	b3_colorFireBrick = 11674146,
	b3_colorFloralWhite = 16775920,
	b3_colorForestGreen = 2263842,
	b3_colorFuchsia = 16711935,
	b3_colorGainsboro = 14474460,
	b3_colorGhostWhite = 16316671,
	b3_colorGold = 16766720,
	b3_colorGoldenRod = 14329120,
	b3_colorGray = 8421504,
	b3_colorGreen = 32768,
	b3_colorGreenYellow = 11403055,
	b3_colorHoneyDew = 15794160,
	b3_colorHotPink = 16738740,
	b3_colorIndianRed = 13458524,
	b3_colorIndigo = 4915330,
	b3_colorIvory = 16777200,
	b3_colorKhaki = 15787660,
	b3_colorLavender = 15132410,
	b3_colorLavenderBlush = 16773365,
	b3_colorLawnGreen = 8190976,
	b3_colorLemonChiffon = 16775885,
	b3_colorLightBlue = 11393254,
	b3_colorLightCoral = 15761536,
	b3_colorLightCyan = 14745599,
	b3_colorLightGoldenRodYellow = 16448210,
	b3_colorLightGray = 13882323,
	b3_colorLightGreen = 9498256,
	b3_colorLightPink = 16758465,
	b3_colorLightSalmon = 16752762,
	b3_colorLightSeaGreen = 2142890,
	b3_colorLightSkyBlue = 8900346,
	b3_colorLightSlateGray = 7833753,
	b3_colorLightSteelBlue = 11584734,
	b3_colorLightYellow = 16777184,
	b3_colorLime = 65280,
	b3_colorLimeGreen = 3329330,
	b3_colorLinen = 16445670,
	b3_colorMagenta = 16711935,
	b3_colorMaroon = 8388608,
	b3_colorMediumAquaMarine = 6737322,
	b3_colorMediumBlue = 205,
	b3_colorMediumOrchid = 12211667,
	b3_colorMediumPurple = 9662683,
	b3_colorMediumSeaGreen = 3978097,
	b3_colorMediumSlateBlue = 8087790,
	b3_colorMediumSpringGreen = 64154,
	b3_colorMediumTurquoise = 4772300,
	b3_colorMediumVioletRed = 13047173,
	b3_colorMidnightBlue = 1644912,
	b3_colorMintCream = 16121850,
	b3_colorMistyRose = 16770273,
	b3_colorMoccasin = 16770229,
	b3_colorNavajoWhite = 16768685,
	b3_colorNavy = 128,
	b3_colorOldLace = 16643558,
	b3_colorOlive = 8421376,
	b3_colorOliveDrab = 7048739,
	b3_colorOrange = 16753920,
	b3_colorOrangeRed = 16729344,
	b3_colorOrchid = 14315734,
	b3_colorPaleGoldenRod = 15657130,
	b3_colorPaleGreen = 10025880,
	b3_colorPaleTurquoise = 11529966,
	b3_colorPaleVioletRed = 14381203,
	b3_colorPapayaWhip = 16773077,
	b3_colorPeachPuff = 16767673,
	b3_colorPeru = 13468991,
	b3_colorPink = 16761035,
	b3_colorPlum = 14524637,
	b3_colorPowderBlue = 11591910,
	b3_colorPurple = 8388736,
	b3_colorRebeccaPurple = 6697881,
	b3_colorRed = 16711680,
	b3_colorRosyBrown = 12357519,
	b3_colorRoyalBlue = 4286945,
	b3_colorSaddleBrown = 9127187,
	b3_colorSalmon = 16416882,
	b3_colorSandyBrown = 16032864,
	b3_colorSeaGreen = 3050327,
	b3_colorSeaShell = 16774638,
	b3_colorSienna = 10506797,
	b3_colorSilver = 12632256,
	b3_colorSkyBlue = 8900331,
	b3_colorSlateBlue = 6970061,
	b3_colorSlateGray = 7372944,
	b3_colorSnow = 16775930,
	b3_colorSpringGreen = 65407,
	b3_colorSteelBlue = 4620980,
	b3_colorTan = 13808780,
	b3_colorTeal = 32896,
	b3_colorThistle = 14204888,
	b3_colorTomato = 16737095,
	b3_colorTurquoise = 4251856,
	b3_colorViolet = 15631086,
	b3_colorWheat = 16113331,
	b3_colorWhite = 16777215,
	b3_colorWhiteSmoke = 16119285,
	b3_colorYellow = 16776960,
	b3_colorYellowGreen = 10145074,
	b3_colorBox2DRed = 14430514,
	b3_colorBox2DBlue = 3190463,
	b3_colorBox2DGreen = 9226532,
	b3_colorBox2DYellow = 16772748,
	b3_debugMaterialDefault = 0,
	b3_debugMaterialMatte = 1,
	b3_debugMaterialSoft = 2,
	b3_debugMaterialDead = 3,
	b3_debugMaterialGlossy = 4,
	b3_debugMaterialMetallic = 5,
	b3_hull2DKeepCollinear = 1,
	b3_hull2DExactMerge = 2,
	b3_hull2DIndexOrder = 4,
	b3_recQueryOverlapAABB = 0,
	b3_recQueryOverlapShape = 1,
	b3_recQueryCastRay = 2,
	b3_recQueryCastShape = 3,
	b3_recQueryCastRayClosest = 4,
	b3_recQueryCastMover = 5,
	b3_recQueryCollideMover = 6,
	B3_ENABLE_VALIDATION = 0,
	B3_NULL_INDEX = -1,
	B3_HASH_INIT = 5381,
	B3_PI = 3.14159265359,
	B3_DEG_TO_RAD = 0.01745329251,
	B3_RAD_TO_DEG = 57.2957795131,
	B3_MIN_SCALE = 0.01,
	B3_MAX_WORKERS = 32,
	B3_MAX_TASKS = 256,
	B3_GRAPH_COLOR_COUNT = 24,
	B3_MIN_FRICTION_WEIGHT = 1e-10,
	B3_MAX_WORLDS = 128,
	B3_MAX_ROTATION = 0.78539816339750002,
	B3_CONTACT_RECYCLE_ANGULAR_DISTANCE = 0.99240388,
	B3_AABB_MARGIN_FRACTION = 0.125,
	B3_TIME_TO_SLEEP = 0.5,
	B3_MAX_RESTITUTION_ITERATIONS = 63,
	B3_MAX_MANIFOLDS = 8,
	B3_MAX_MANIFOLD_POINTS = 4,
	B3_GYROSCOPIC_ITERATIONS = 1,
	B3_MAX_HULL_VERTICES = 128,
	B3_MAX_HULL_FACES = 128,
	B3_MAX_HULL_EDGES = 128,
	B3_PARALLEL_EDGE_TOL = 0.005,
	B3_MAX_SHAPE_CAST_POINTS = 128,
	B3_SHAPE_POWER = 22,
	B3_CHILD_POWER = 20,
	B3_MAX_SHAPES = 4194304,
	B3_MAX_CHILD_SHAPES = 1048576,
	B3_DEFAULT_CATEGORY_BITS = 1.8446744073709552e+19,
	B3_DEFAULT_MASK_BITS = 1.8446744073709552e+19,
	B3_DYNAMIC_TREE_VERSION = #1D6F4C2A73B80E91,
	B3_HULL_VERSION = 7.7186703968821668e+18,
	B3_MESH_VERSION = #24AA0BF74682501D,
	B3_BOUNDARY_EDGE_ANGLE = -128,
	B3_HEIGHT_FIELD_HOLE = #FF,
	B3_HEIGHT_FIELD_VERSION = 6.5149171090103255e+18,
	B3_COMPOUND_VERSION = -3314889086713324544

-- struct types; their values are sequences of their members
public constant
	b3Version = define_c_struct({{"major", C_INT}, {"minor", C_INT}, {"revision", C_INT}}),
	b3Vec2 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}}),
	b3Vec3 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}, {"z", C_FLOAT}}),
	b3CosSin = define_c_struct({{"cosine", C_FLOAT}, {"sine", C_FLOAT}}),
	b3Quat = define_c_struct({{"v", b3Vec3}, {"s", C_FLOAT}}),
	b3Transform = define_c_struct({{"p", b3Vec3}, {"q", b3Quat}}),
	b3Matrix3 = define_c_struct({{"cx", b3Vec3}, {"cy", b3Vec3}, {"cz", b3Vec3}}),
	b3AABB = define_c_struct({{"lowerBound", b3Vec3}, {"upperBound", b3Vec3}}),
	b3Plane = define_c_struct({{"normal", b3Vec3}, {"offset", C_FLOAT}}),
	b3SegmentDistanceResult = define_c_struct({{"point1", b3Vec3}, {"fraction1", C_FLOAT}, {"point2", b3Vec3}, {"fraction2", C_FLOAT}}),
	b3WorldId = define_c_struct({{"index1", C_USHORT}, {"generation", C_USHORT}}),
	b3BodyId = define_c_struct({{"index1", C_INT}, {"world0", C_USHORT}, {"generation", C_USHORT}}),
	b3ShapeId = define_c_struct({{"index1", C_INT}, {"world0", C_USHORT}, {"generation", C_USHORT}}),
	b3JointId = define_c_struct({{"index1", C_INT}, {"world0", C_USHORT}, {"generation", C_USHORT}}),
	b3ContactId = define_c_struct({{"index1", C_INT}, {"world0", C_USHORT}, {"padding", C_SHORT}, {"generation", C_UINT}}),
	b3Task = define_c_struct({{"fcn", C_POINTER}, {"context", C_POINTER}, {"type", C_UINT}, {"deferred", C_BOOL8}}),
	b3TaskBatch = define_c_struct({{"tasks", C_POINTER}, {"count", C_INT}, {"joinTasks", C_POINTER}, {"joinCount", C_INT}}),
	b3Capsule = define_c_struct({{"center1", b3Vec3}, {"center2", b3Vec3}, {"radius", C_FLOAT}}),
	b3CompoundData = define_c_struct({{"version", C_UINT64}, {"byteCount", C_INT}, {"bounds", b3AABB}, {"treeHeight", C_INT}, {"nodeOffset", C_INT}, {"nodeCount", C_INT}, {"materialOffset", C_INT}, {"materialCount", C_INT}, {"capsuleOffset", C_INT}, {"capsuleCount", C_INT}, {"hullOffset", C_INT}, {"hullCount", C_INT}, {"sharedHullCount", C_INT}, {"meshOffset", C_INT}, {"meshCount", C_INT}, {"sharedMeshCount", C_INT}, {"sphereOffset", C_INT}, {"sphereCount", C_INT}}),
	b3HeightFieldData = define_c_struct({{"version", C_UINT64}, {"hash", C_UINT64}, {"byteCount", C_INT}, {"aabb", b3AABB}, {"minHeight", C_FLOAT}, {"maxHeight", C_FLOAT}, {"heightScale", C_FLOAT}, {"scale", b3Vec3}, {"columnCount", C_INT}, {"rowCount", C_INT}, {"heightsOffset", C_INT}, {"materialOffset", C_INT}, {"flagsOffset", C_INT}, {"vertexFlagOffset", C_INT}, {"clockwise", C_UCHAR}, {"padding", C_UCHAR, 3}}),
	b3HullData = define_c_struct({{"version", C_UINT64}, {"hash", C_UINT64}, {"aabb", b3AABB}, {"surfaceArea", C_FLOAT}, {"volume", C_FLOAT}, {"innerRadius", C_FLOAT}, {"center", b3Vec3}, {"centralInertia", b3Matrix3}, {"vertexCount", C_INT}, {"vertexOffset", C_INT}, {"pointOffset", C_INT}, {"edgeCount", C_INT}, {"edgeOffset", C_INT}, {"faceCount", C_INT}, {"planeOffset", C_INT}, {"faceOffset", C_INT}, {"soaVertexOffset", C_INT}, {"soaNormalOffset", C_INT}, {"edgeCosineOffset", C_INT}, {"byteCount", C_INT}, {"padding", C_INT}}),
	b3MeshData = define_c_struct({{"version", C_UINT64}, {"hash", C_UINT64}, {"byteCount", C_INT}, {"bounds", b3AABB}, {"surfaceArea", C_FLOAT}, {"treeHeight", C_INT}, {"degenerateCount", C_INT}, {"nodeOffset", C_INT}, {"nodeCount", C_INT}, {"vertexOffset", C_INT}, {"vertexCount", C_INT}, {"triangleOffset", C_INT}, {"triangleCount", C_INT}, {"materialOffset", C_INT}, {"materialCount", C_INT}, {"flagsOffset", C_INT}, {"edgeAngleOffset", C_INT}, {"vertexFlagOffset", C_INT}, {"vertexRingOffset", C_INT}}),
	b3Mesh = define_c_struct({{"data", C_POINTER}, {"scale", b3Vec3}}),
	b3Sphere = define_c_struct({{"center", b3Vec3}, {"radius", C_FLOAT}}),
	b3Capacity = define_c_struct({{"staticShapeCount", C_INT}, {"dynamicShapeCount", C_INT}, {"staticBodyCount", C_INT}, {"dynamicBodyCount", C_INT}, {"contactCount", C_INT}}),
	b3WorldDef = define_c_struct({{"gravity", b3Vec3}, {"restitutionThreshold", C_FLOAT}, {"restitutionIterations", C_INT}, {"enableRestitutionPropagation", C_BOOL8}, {"hitEventThreshold", C_FLOAT}, {"contactHertz", C_FLOAT}, {"contactDampingRatio", C_FLOAT}, {"contactSpeed", C_FLOAT}, {"maximumLinearSpeed", C_FLOAT}, {"isotropicInertiaTolerance", C_FLOAT}, {"frictionCallback", C_POINTER}, {"restitutionCallback", C_POINTER}, {"enableSleep", C_BOOL8}, {"enableContinuous", C_BOOL8}, {"workerCount", C_UINT}, {"enqueueTask", C_POINTER}, {"finishTask", C_POINTER}, {"userTaskContext", C_POINTER}, {"userData", C_POINTER}, {"createDebugShape", C_POINTER}, {"destroyDebugShape", C_POINTER}, {"userDebugShapeContext", C_POINTER}, {"capacity", b3Capacity}, {"internalValue", C_INT}}),
	b3BodyDef = define_c_struct({{"type", C_UINT}, {"position", b3Vec3}, {"rotation", b3Quat}, {"linearVelocity", b3Vec3}, {"angularVelocity", b3Vec3}, {"linearDamping", C_FLOAT}, {"angularDamping", C_FLOAT}, {"gravityScale", C_FLOAT}, {"sleepThreshold", C_FLOAT}, {"safetyFactor", C_FLOAT}, {"name", C_POINTER}, {"userData", C_POINTER}, {"fixedRotation", C_BOOL8}, {"enableSleep", C_BOOL8}, {"isAwake", C_BOOL8}, {"isBullet", C_BOOL8}, {"isEnabled", C_BOOL8}, {"allowFastRotation", C_BOOL8}, {"enableContactRecycling", C_BOOL8}, {"internalValue", C_INT}}),
	b3Filter = define_c_struct({{"categoryBits", C_UINT64}, {"maskBits", C_UINT64}, {"groupIndex", C_INT}}),
	b3SurfaceMaterial = define_c_struct({{"friction", C_FLOAT}, {"restitution", C_FLOAT}, {"rollingResistance", C_FLOAT}, {"tangentVelocity", b3Vec3}, {"userMaterialId", C_UINT64}, {"customColor", C_UINT}, {"padding", C_UINT}}),
	b3ShapeDef = define_c_struct({{"name", C_POINTER}, {"userData", C_POINTER}, {"materials", C_POINTER}, {"materialCount", C_INT}, {"baseMaterial", b3SurfaceMaterial}, {"density", C_FLOAT}, {"explosionScale", C_FLOAT}, {"filter", b3Filter}, {"enableCustomFiltering", C_BOOL8}, {"isSensor", C_BOOL8}, {"enableSensorEvents", C_BOOL8}, {"enableContactEvents", C_BOOL8}, {"enableHitEvents", C_BOOL8}, {"enablePreSolveEvents", C_BOOL8}, {"invokeContactCreation", C_BOOL8}, {"updateBodyMass", C_BOOL8}, {"enableSpeculativeContact", C_BOOL8}, {"internalValue", C_INT}}),
	b3Profile = define_c_struct({{"step", C_FLOAT}, {"pairs", C_FLOAT}, {"collide", C_FLOAT}, {"solve", C_FLOAT}, {"solverSetup", C_FLOAT}, {"constraints", C_FLOAT}, {"prepareConstraints", C_FLOAT}, {"integrateVelocities", C_FLOAT}, {"warmStart", C_FLOAT}, {"solveImpulses", C_FLOAT}, {"integratePositions", C_FLOAT}, {"relaxImpulses", C_FLOAT}, {"restitution", C_FLOAT}, {"storeImpulses", C_FLOAT}, {"splitIslands", C_FLOAT}, {"transforms", C_FLOAT}, {"sensorHits", C_FLOAT}, {"jointEvents", C_FLOAT}, {"hitEvents", C_FLOAT}, {"refit", C_FLOAT}, {"bullets", C_FLOAT}, {"sleepIslands", C_FLOAT}, {"sensors", C_FLOAT}}),
	b3Counters = define_c_struct({{"byteCount", C_INT64}, {"bodyCount", C_INT}, {"shapeCount", C_INT}, {"contactCount", C_INT}, {"jointCount", C_INT}, {"islandCount", C_INT}, {"stackUsed", C_INT}, {"arenaCapacity", C_INT}, {"staticTreeHeight", C_INT}, {"treeHeight", C_INT}, {"satCallCount", C_INT}, {"satCacheHitCount", C_INT}, {"taskCount", C_INT}, {"enqueueCount", C_INT}, {"colorCounts", C_INT, 24}, {"manifoldCounts", C_INT, 8}, {"awakeContactCount", C_INT}, {"recycledContactCount", C_INT}, {"distanceIterations", C_INT}, {"pushBackIterations", C_INT}, {"rootIterations", C_INT}}),
	b3JointDef = define_c_struct({{"userData", C_POINTER}, {"bodyIdA", b3BodyId}, {"bodyIdB", b3BodyId}, {"localFrameA", b3Transform}, {"localFrameB", b3Transform}, {"forceThreshold", C_FLOAT}, {"torqueThreshold", C_FLOAT}, {"constraintHertz", C_FLOAT}, {"constraintDampingRatio", C_FLOAT}, {"drawScale", C_FLOAT}, {"collideConnected", C_BOOL8}, {"internalValue", C_INT}}),
	b3DistanceJointDef = define_c_struct({{"base", b3JointDef}, {"length", C_FLOAT}, {"enableSpring", C_BOOL8}, {"lowerSpringForce", C_FLOAT}, {"upperSpringForce", C_FLOAT}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"enableLimit", C_BOOL8}, {"minLength", C_FLOAT}, {"maxLength", C_FLOAT}, {"enableMotor", C_BOOL8}, {"maxMotorForce", C_FLOAT}, {"motorSpeed", C_FLOAT}}),
	b3MotorJointDef = define_c_struct({{"base", b3JointDef}, {"linearVelocity", b3Vec3}, {"maxVelocityForce", C_FLOAT}, {"angularVelocity", b3Vec3}, {"maxVelocityTorque", C_FLOAT}, {"linearHertz", C_FLOAT}, {"linearDampingRatio", C_FLOAT}, {"maxSpringForce", C_FLOAT}, {"angularHertz", C_FLOAT}, {"angularDampingRatio", C_FLOAT}, {"maxSpringTorque", C_FLOAT}}),
	b3MoverJointDef = define_c_struct({{"base", b3JointDef}, {"linearVelocity", b3Vec3}, {"maxForce", C_FLOAT}}),
	b3PogoJointDef = define_c_struct({{"base", b3JointDef}, {"normal", b3Vec3}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"restLength", C_FLOAT}, {"maxTensionForce", C_FLOAT}, {"maxCompressionForce", C_FLOAT}, {"impulse", C_FLOAT}, {"velocity", C_FLOAT}}),
	b3FilterJointDef = define_c_struct({{"base", b3JointDef}}),
	b3ParallelJointDef = define_c_struct({{"base", b3JointDef}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"maxTorque", C_FLOAT}}),
	b3MotionLockJointDef = define_c_struct({{"base", b3JointDef}, {"lockLinearX", C_BOOL8}, {"lockLinearY", C_BOOL8}, {"lockLinearZ", C_BOOL8}, {"lockAngularXY", C_BOOL8}}),
	b3PrismaticJointDef = define_c_struct({{"base", b3JointDef}, {"enableSpring", C_BOOL8}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"targetTranslation", C_FLOAT}, {"enableLimit", C_BOOL8}, {"lowerTranslation", C_FLOAT}, {"upperTranslation", C_FLOAT}, {"enableMotor", C_BOOL8}, {"maxMotorForce", C_FLOAT}, {"motorSpeed", C_FLOAT}}),
	b3RevoluteJointDef = define_c_struct({{"base", b3JointDef}, {"targetAngle", C_FLOAT}, {"enableSpring", C_BOOL8}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"maxSpringTorque", C_FLOAT}, {"enableLimit", C_BOOL8}, {"lowerAngle", C_FLOAT}, {"upperAngle", C_FLOAT}, {"enableMotor", C_BOOL8}, {"maxMotorTorque", C_FLOAT}, {"motorSpeed", C_FLOAT}}),
	b3SphericalJointDef = define_c_struct({{"base", b3JointDef}, {"enableSpring", C_BOOL8}, {"hertz", C_FLOAT}, {"dampingRatio", C_FLOAT}, {"targetRotation", b3Quat}, {"enableConeLimit", C_BOOL8}, {"coneAngle", C_FLOAT}, {"enableTwistLimit", C_BOOL8}, {"lowerTwistAngle", C_FLOAT}, {"upperTwistAngle", C_FLOAT}, {"enableMotor", C_BOOL8}, {"maxMotorTorque", C_FLOAT}, {"motorVelocity", b3Vec3}}),
	b3TireJointDef = define_c_struct({{"base", b3JointDef}, {"normal", b3Vec3}, {"radius", C_FLOAT}, {"halfWidth", C_FLOAT}, {"maxSuspensionLength", C_FLOAT}, {"restLength", C_FLOAT}, {"suspensionHertz", C_FLOAT}, {"suspensionDampingRatio", C_FLOAT}, {"bumpDampingRatio", C_FLOAT}, {"maxSuspensionForce", C_FLOAT}, {"bumpStopHertz", C_FLOAT}, {"bumpStopDampingRatio", C_FLOAT}, {"lateralFriction", C_FLOAT}, {"rollingFriction", C_FLOAT}, {"rollingResistance", C_FLOAT}, {"brakeForce", C_FLOAT}, {"tireForceHeight", C_FLOAT}, {"suspensionImpulse", C_FLOAT}, {"stopImpulse", C_FLOAT}, {"lateralImpulse", C_FLOAT}, {"rollingImpulse", C_FLOAT}}),
	b3WeldJointDef = define_c_struct({{"base", b3JointDef}, {"linearHertz", C_FLOAT}, {"angularHertz", C_FLOAT}, {"linearDampingRatio", C_FLOAT}, {"angularDampingRatio", C_FLOAT}}),
	b3WheelJointDef = define_c_struct({{"base", b3JointDef}, {"enableSuspensionSpring", C_BOOL8}, {"suspensionHertz", C_FLOAT}, {"suspensionDampingRatio", C_FLOAT}, {"enableSuspensionLimit", C_BOOL8}, {"lowerSuspensionLimit", C_FLOAT}, {"upperSuspensionLimit", C_FLOAT}, {"enableSpinMotor", C_BOOL8}, {"maxSpinTorque", C_FLOAT}, {"spinSpeed", C_FLOAT}, {"enableSteering", C_BOOL8}, {"steeringHertz", C_FLOAT}, {"steeringDampingRatio", C_FLOAT}, {"targetSteeringAngle", C_FLOAT}, {"maxSteeringTorque", C_FLOAT}, {"enableSteeringLimit", C_BOOL8}, {"lowerSteeringLimit", C_FLOAT}, {"upperSteeringLimit", C_FLOAT}}),
	b3ExplosionDef = define_c_struct({{"maskBits", C_UINT64}, {"position", b3Vec3}, {"radius", C_FLOAT}, {"falloff", C_FLOAT}, {"impulsePerArea", C_FLOAT}}),
	b3SensorBeginTouchEvent = define_c_struct({{"sensorShapeId", b3ShapeId}, {"visitorShapeId", b3ShapeId}}),
	b3SensorEndTouchEvent = define_c_struct({{"sensorShapeId", b3ShapeId}, {"visitorShapeId", b3ShapeId}}),
	b3SensorEvents = define_c_struct({{"beginEvents", C_POINTER}, {"endEvents", C_POINTER}, {"beginCount", C_INT}, {"endCount", C_INT}}),
	b3ContactBeginTouchEvent = define_c_struct({{"shapeIdA", b3ShapeId}, {"shapeIdB", b3ShapeId}, {"contactId", b3ContactId}}),
	b3ContactEndTouchEvent = define_c_struct({{"shapeIdA", b3ShapeId}, {"shapeIdB", b3ShapeId}, {"contactId", b3ContactId}}),
	b3ContactHitEvent = define_c_struct({{"shapeIdA", b3ShapeId}, {"shapeIdB", b3ShapeId}, {"contactId", b3ContactId}, {"point", b3Vec3}, {"normal", b3Vec3}, {"approachSpeed", C_FLOAT}, {"linearVelocityA", b3Vec3}, {"angularVelocityA", b3Vec3}, {"linearVelocityB", b3Vec3}, {"angularVelocityB", b3Vec3}, {"userMaterialIdA", C_UINT64}, {"userMaterialIdB", C_UINT64}}),
	b3ContactEvents = define_c_struct({{"beginEvents", C_POINTER}, {"endEvents", C_POINTER}, {"hitEvents", C_POINTER}, {"beginCount", C_INT}, {"endCount", C_INT}, {"hitCount", C_INT}}),
	b3BodyMoveEvent = define_c_struct({{"userData", C_POINTER}, {"transform", b3Transform}, {"bodyId", b3BodyId}, {"fellAsleep", C_BOOL8}}),
	b3BodyEvents = define_c_struct({{"moveEvents", C_POINTER}, {"moveCount", C_INT}}),
	b3JointEvent = define_c_struct({{"jointId", b3JointId}, {"userData", C_POINTER}}),
	b3JointEvents = define_c_struct({{"jointEvents", C_POINTER}, {"count", C_INT}}),
	b3ManifoldPoint = define_c_struct({{"anchorA", b3Vec3}, {"anchorB", b3Vec3}, {"separation", C_FLOAT}, {"normalImpulse", C_FLOAT}, {"totalNormalImpulse", C_FLOAT}, {"normalVelocity", C_FLOAT}, {"baseSeparation", C_FLOAT}, {"featureId", C_UINT}, {"triangleIndex", C_INT}, {"persisted", C_BOOL8}, {"triangleFeature", C_UCHAR}, {"meshFlags", C_UCHAR}}),
	b3Manifold = define_c_struct({{"points", b3ManifoldPoint, 4}, {"normal", b3Vec3}, {"twistImpulse", C_FLOAT}, {"frictionImpulse", b3Vec3}, {"rollingImpulse", b3Vec3}, {"pointCount", C_INT}}),
	b3ContactData = define_c_struct({{"contactId", b3ContactId}, {"shapeIdA", b3ShapeId}, {"shapeIdB", b3ShapeId}, {"manifolds", C_POINTER}, {"manifoldCount", C_INT}}),
	b3QueryFilter = define_c_struct({{"categoryBits", C_UINT64}, {"maskBits", C_UINT64}, {"id", C_UINT64}, {"name", C_POINTER}}),
	b3RayCastInput = define_c_struct({{"origin", b3Vec3}, {"translation", b3Vec3}, {"maxFraction", C_FLOAT}}),
	b3RayResult = define_c_struct({{"shapeId", b3ShapeId}, {"point", b3Vec3}, {"normal", b3Vec3}, {"userMaterialId", C_UINT64}, {"fraction", C_FLOAT}, {"triangleIndex", C_INT}, {"childIndex", C_INT}, {"nodeVisits", C_INT}, {"leafVisits", C_INT}, {"hit", C_BOOL8}}),
	b3ShapeProxy = define_c_struct({{"points", C_POINTER}, {"count", C_INT}, {"radius", C_FLOAT}}),
	b3ShapeCastInput = define_c_struct({{"proxy", b3ShapeProxy}, {"translation", b3Vec3}, {"maxFraction", C_FLOAT}, {"canEncroach", C_BOOL8}}),
	b3BoxCastInput = define_c_struct({{"box", b3AABB}, {"translation", b3Vec3}, {"maxFraction", C_FLOAT}}),
	b3CastOutput = define_c_struct({{"normal", b3Vec3}, {"point", b3Vec3}, {"fraction", C_FLOAT}, {"iterations", C_INT}, {"triangleIndex", C_INT}, {"childIndex", C_INT}, {"materialIndex", C_INT}, {"hit", C_BOOL8}}),
	b3BodyCastResult = define_c_struct({{"shapeId", b3ShapeId}, {"point", b3Vec3}, {"normal", b3Vec3}, {"fraction", C_FLOAT}, {"triangleIndex", C_INT}, {"userMaterialId", C_UINT64}, {"iterations", C_INT}, {"hit", C_BOOL8}}),
	b3SimplexCache = define_c_struct({{"metric", C_FLOAT}, {"count", C_USHORT}, {"indexA", C_UCHAR, 4}, {"indexB", C_UCHAR, 4}}),
	b3ShapeCastPairInput = define_c_struct({{"proxyA", b3ShapeProxy}, {"proxyB", b3ShapeProxy}, {"transform", b3Transform}, {"translationB", b3Vec3}, {"maxFraction", C_FLOAT}, {"canEncroach", C_BOOL8}}),
	b3DistanceInput = define_c_struct({{"proxyA", b3ShapeProxy}, {"proxyB", b3ShapeProxy}, {"transform", b3Transform}, {"useRadii", C_BOOL8}}),
	b3DistanceOutput = define_c_struct({{"pointA", b3Vec3}, {"pointB", b3Vec3}, {"normal", b3Vec3}, {"distance", C_FLOAT}, {"iterations", C_INT}, {"simplexCount", C_INT}}),
	b3SimplexVertex = define_c_struct({{"wA", b3Vec3}, {"wB", b3Vec3}, {"w", b3Vec3}, {"a", C_FLOAT}, {"indexA", C_INT}, {"indexB", C_INT}}),
	b3Simplex = define_c_struct({{"vertices", b3SimplexVertex, 4}, {"count", C_INT}}),
	b3Sweep = define_c_struct({{"localCenter", b3Vec3}, {"c1", b3Vec3}, {"c2", b3Vec3}, {"q1", b3Quat}, {"q2", b3Quat}}),
	b3TOIInput = define_c_struct({{"proxyA", b3ShapeProxy}, {"proxyB", b3ShapeProxy}, {"sweepA", b3Sweep}, {"sweepB", b3Sweep}, {"maxFraction", C_FLOAT}}),
	b3TOIOutput = define_c_struct({{"state", C_UINT}, {"point", b3Vec3}, {"normal", b3Vec3}, {"fraction", C_FLOAT}, {"distance", C_FLOAT}, {"distanceIterations", C_INT}, {"pushBackIterations", C_INT}, {"rootIterations", C_INT}, {"usedFallback", C_BOOL8}}),
	b3TreeProxy = define_c_struct({{"userData", C_UINT64}, {"categoryBits", C_UINT64}, {"node", C_INT}, {"next", C_INT}}),
	b3DynamicTree = define_c_struct({{"version", C_UINT64}, {"nodes", C_POINTER}, {"parents", C_POINTER}, {"proxies", C_POINTER}, {"nodeEnd", C_INT}, {"nodeCapacity", C_INT}, {"pairFreeList", C_INT}, {"proxyCount", C_INT}, {"proxyCapacity", C_INT}, {"proxyFreeList", C_INT}, {"swapNodes", C_POINTER}, {"leafIndices", C_POINTER}, {"leafNodes", C_POINTER}, {"leafBoxes", C_POINTER}, {"leafCenters", C_POINTER}, {"binIndices", C_POINTER}, {"rebuildCapacity", C_INT}, {"dfsOrdered", C_BOOL8}}),
	b3TreeStats = define_c_struct({{"nodeVisits", C_INT}, {"leafVisits", C_INT}}),
	b3PlaneResult = define_c_struct({{"plane", b3Plane}, {"point", b3Vec3}, {"triangleIndex", C_INT}, {"childIndex", C_INT}, {"materialIndex", C_INT}}),
	b3CollisionPlane = define_c_struct({{"plane", b3Plane}, {"pushLimit", C_FLOAT}, {"push", C_FLOAT}, {"clipVelocity", C_BOOL8}}),
	b3PlaneSolverResult = define_c_struct({{"delta", b3Vec3}, {"iterationCount", C_INT}}),
	b3BodyPlaneResult = define_c_struct({{"shapeId", b3ShapeId}, {"result", b3PlaneResult}}),
	b3BodyTOIResult = define_c_struct({{"point", b3Vec3}, {"normal", b3Vec3}, {"fraction", C_FLOAT}, {"shapeId", b3ShapeId}}),
	b3MassData = define_c_struct({{"mass", C_FLOAT}, {"center", b3Vec3}, {"inertia", b3Matrix3}}),
	b3HullVertex = define_c_struct({{"edge", C_UCHAR}}),
	b3HullHalfEdge = define_c_struct({{"next", C_UCHAR}, {"twin", C_UCHAR}, {"origin", C_UCHAR}, {"face", C_UCHAR}}),
	b3HullFace = define_c_struct({{"edge", C_UCHAR}}),
	b3BoxHull = define_c_struct({{"base", b3HullData}, {"boxVertices", b3HullVertex, 8}, {"boxPoints", b3Vec3, 8}, {"boxEdges", b3HullHalfEdge, 24}, {"boxPlanes", b3Plane, 6}, {"boxFaces", b3HullFace, 6}, {"padding", C_UCHAR, 2}, {"vx", C_FLOAT, 8}, {"vy", C_FLOAT, 8}, {"vz", C_FLOAT, 8}, {"nx", C_FLOAT, 8}, {"ny", C_FLOAT, 8}, {"nz", C_FLOAT, 8}, {"edgeCosines", C_FLOAT, 12}}),
	b3MeshDef = define_c_struct({{"vertices", C_POINTER}, {"stride", C_SIZE_T}, {"indices", C_POINTER}, {"materialIndices", C_POINTER}, {"weldTolerance", C_FLOAT}, {"vertexCount", C_INT}, {"triangleCount", C_INT}, {"weldVertices", C_BOOL8}, {"useMedianSplit", C_BOOL8}, {"identifyEdges", C_BOOL8}, {"clockWiseWinding", C_BOOL8}}),
	b3MeshTriangle = define_c_struct({{"index1", C_INT}, {"index2", C_INT}, {"index3", C_INT}}),
	b3HeightFieldDef = define_c_struct({{"heights", C_POINTER}, {"materialIndices", C_POINTER}, {"scale", b3Vec3}, {"countX", C_INT}, {"countZ", C_INT}, {"globalMinimumHeight", C_FLOAT}, {"globalMaximumHeight", C_FLOAT}, {"clockwiseWinding", C_BOOL8}}),
	b3CompoundCapsuleDef = define_c_struct({{"capsule", b3Capsule}, {"material", b3SurfaceMaterial}}),
	b3CompoundHullDef = define_c_struct({{"hull", C_POINTER}, {"transform", b3Transform}, {"material", b3SurfaceMaterial}}),
	b3CompoundMeshDef = define_c_struct({{"meshData", C_POINTER}, {"transform", b3Transform}, {"scale", b3Vec3}, {"materials", C_POINTER}, {"materialCount", C_INT}}),
	b3CompoundSphereDef = define_c_struct({{"sphere", b3Sphere}, {"material", b3SurfaceMaterial}}),
	b3CompoundDef = define_c_struct({{"capsules", C_POINTER}, {"capsuleCount", C_INT}, {"hulls", C_POINTER}, {"hullCount", C_INT}, {"meshes", C_POINTER}, {"meshCount", C_INT}, {"spheres", C_POINTER}, {"sphereCount", C_INT}}),
	b3CompoundCapsule = define_c_struct({{"capsule", b3Capsule}, {"materialIndex", C_USHORT}, {"padding", C_USHORT}}),
	b3CompoundHull = define_c_struct({{"hull", C_POINTER}, {"transform", b3Transform}, {"materialIndex", C_USHORT}, {"padding", C_USHORT}}),
	b3CompoundMesh = define_c_struct({{"meshData", C_POINTER}, {"transform", b3Transform}, {"scale", b3Vec3}, {"materialIndices", C_POINTER}, {"materialCount", C_INT}}),
	b3CompoundSphere = define_c_struct({{"sphere", b3Sphere}, {"materialIndex", C_USHORT}, {"padding", C_USHORT}}),
	b3SATCache = define_c_struct({{"separation", C_FLOAT}, {"type", C_UCHAR}, {"indexA", C_UCHAR}, {"indexB", C_UCHAR}, {"hit", C_UCHAR}}),
	b3FeaturePair = define_c_struct({{"owner1", C_UCHAR}, {"index1", C_UCHAR}, {"owner2", C_UCHAR}, {"index2", C_UCHAR}}),
	b3LocalManifoldPoint = define_c_struct({{"point", b3Vec3}, {"separation", C_FLOAT}, {"pair", b3FeaturePair}, {"triangleIndex", C_INT}, {"triangleFeature", C_UCHAR}, {"meshFlags", C_UCHAR}}),
	b3LocalManifold = define_c_struct({{"normal", b3Vec3}, {"triangleNormal", b3Vec3}, {"points", C_POINTER}, {"pointCount", C_INT}, {"triangleIndex", C_INT}, {"feature", C_UINT}}),
	b3DebugDraw = define_c_struct({{"DrawShapeFcn", C_POINTER}, {"DrawSegmentFcn", C_POINTER}, {"DrawTransformFcn", C_POINTER}, {"DrawPointFcn", C_POINTER}, {"DrawSphereFcn", C_POINTER}, {"DrawCapsuleFcn", C_POINTER}, {"DrawBoundsFcn", C_POINTER}, {"DrawBoxFcn", C_POINTER}, {"DrawStringFcn", C_POINTER}, {"drawingBounds", b3AABB}, {"forceScale", C_FLOAT}, {"jointScale", C_FLOAT}, {"drawShapes", C_BOOL8}, {"drawJoints", C_BOOL8}, {"drawJointExtras", C_BOOL8}, {"drawBounds", C_BOOL8}, {"drawMass", C_BOOL8}, {"drawSleep", C_BOOL8}, {"drawBodyNames", C_BOOL8}, {"drawContacts", C_BOOL8}, {"drawAnchorA", C_BOOL8}, {"drawGraphColors", C_BOOL8}, {"drawContactFeatures", C_BOOL8}, {"drawContactNormals", C_BOOL8}, {"drawContactForces", C_BOOL8}, {"drawIslands", C_BOOL8}, {"context", C_POINTER}}),
	b3Point2D = define_c_struct({{"p", b3Vec2}, {"separation", C_FLOAT}, {"originalIndex", C_INT}}),
	b3RecPlayerInfo = define_c_struct({{"frameCount", C_INT}, {"workerCount", C_INT}, {"timeStep", C_FLOAT}, {"subStepCount", C_INT}, {"lengthScale", C_FLOAT}, {"bounds", b3AABB}}),
	b3RecQueryInfo = define_c_struct({{"type", C_UINT}, {"filter", b3QueryFilter}, {"aabb", b3AABB}, {"origin", b3Vec3}, {"translation", b3Vec3}, {"hitCount", C_INT}, {"key", C_UINT64}, {"id", C_UINT64}, {"name", C_POINTER}}),
	b3RecQueryHit = define_c_struct({{"shape", b3ShapeId}, {"point", b3Vec3}, {"normal", b3Vec3}, {"fraction", C_FLOAT}}),
	b3Pos = b3Vec3,
	b3WorldTransform = b3Transform,
	b3WorldCastOutput = b3CastOutput

-- the number of each struct's members, to get or set one in a sequence
public constant
	b3Version_major = 1,
	b3Version_minor = 2,
	b3Version_revision = 3,
	b3Vec2_x = 1,
	b3Vec2_y = 2,
	b3Vec3_x = 1,
	b3Vec3_y = 2,
	b3Vec3_z = 3,
	b3CosSin_cosine = 1,
	b3CosSin_sine = 2,
	b3Quat_v = 1,
	b3Quat_s = 2,
	b3Transform_p = 1,
	b3Transform_q = 2,
	b3Matrix3_cx = 1,
	b3Matrix3_cy = 2,
	b3Matrix3_cz = 3,
	b3AABB_lowerBound = 1,
	b3AABB_upperBound = 2,
	b3Plane_normal = 1,
	b3Plane_offset = 2,
	b3SegmentDistanceResult_point1 = 1,
	b3SegmentDistanceResult_fraction1 = 2,
	b3SegmentDistanceResult_point2 = 3,
	b3SegmentDistanceResult_fraction2 = 4,
	b3WorldId_index1 = 1,
	b3WorldId_generation = 2,
	b3BodyId_index1 = 1,
	b3BodyId_world0 = 2,
	b3BodyId_generation = 3,
	b3ShapeId_index1 = 1,
	b3ShapeId_world0 = 2,
	b3ShapeId_generation = 3,
	b3JointId_index1 = 1,
	b3JointId_world0 = 2,
	b3JointId_generation = 3,
	b3ContactId_index1 = 1,
	b3ContactId_world0 = 2,
	b3ContactId_padding = 3,
	b3ContactId_generation = 4,
	b3Task_fcn = 1,
	b3Task_context = 2,
	b3Task_type = 3,
	b3Task_deferred = 4,
	b3TaskBatch_tasks = 1,
	b3TaskBatch_count = 2,
	b3TaskBatch_joinTasks = 3,
	b3TaskBatch_joinCount = 4,
	b3Capsule_center1 = 1,
	b3Capsule_center2 = 2,
	b3Capsule_radius = 3,
	b3CompoundData_version = 1,
	b3CompoundData_byteCount = 2,
	b3CompoundData_bounds = 3,
	b3CompoundData_treeHeight = 4,
	b3CompoundData_nodeOffset = 5,
	b3CompoundData_nodeCount = 6,
	b3CompoundData_materialOffset = 7,
	b3CompoundData_materialCount = 8,
	b3CompoundData_capsuleOffset = 9,
	b3CompoundData_capsuleCount = 10,
	b3CompoundData_hullOffset = 11,
	b3CompoundData_hullCount = 12,
	b3CompoundData_sharedHullCount = 13,
	b3CompoundData_meshOffset = 14,
	b3CompoundData_meshCount = 15,
	b3CompoundData_sharedMeshCount = 16,
	b3CompoundData_sphereOffset = 17,
	b3CompoundData_sphereCount = 18,
	b3HeightFieldData_version = 1,
	b3HeightFieldData_hash = 2,
	b3HeightFieldData_byteCount = 3,
	b3HeightFieldData_aabb = 4,
	b3HeightFieldData_minHeight = 5,
	b3HeightFieldData_maxHeight = 6,
	b3HeightFieldData_heightScale = 7,
	b3HeightFieldData_scale = 8,
	b3HeightFieldData_columnCount = 9,
	b3HeightFieldData_rowCount = 10,
	b3HeightFieldData_heightsOffset = 11,
	b3HeightFieldData_materialOffset = 12,
	b3HeightFieldData_flagsOffset = 13,
	b3HeightFieldData_vertexFlagOffset = 14,
	b3HeightFieldData_clockwise = 15,
	b3HeightFieldData_padding = 16,
	b3HullData_version = 1,
	b3HullData_hash = 2,
	b3HullData_aabb = 3,
	b3HullData_surfaceArea = 4,
	b3HullData_volume = 5,
	b3HullData_innerRadius = 6,
	b3HullData_center = 7,
	b3HullData_centralInertia = 8,
	b3HullData_vertexCount = 9,
	b3HullData_vertexOffset = 10,
	b3HullData_pointOffset = 11,
	b3HullData_edgeCount = 12,
	b3HullData_edgeOffset = 13,
	b3HullData_faceCount = 14,
	b3HullData_planeOffset = 15,
	b3HullData_faceOffset = 16,
	b3HullData_soaVertexOffset = 17,
	b3HullData_soaNormalOffset = 18,
	b3HullData_edgeCosineOffset = 19,
	b3HullData_byteCount = 20,
	b3HullData_padding = 21,
	b3MeshData_version = 1,
	b3MeshData_hash = 2,
	b3MeshData_byteCount = 3,
	b3MeshData_bounds = 4,
	b3MeshData_surfaceArea = 5,
	b3MeshData_treeHeight = 6,
	b3MeshData_degenerateCount = 7,
	b3MeshData_nodeOffset = 8,
	b3MeshData_nodeCount = 9,
	b3MeshData_vertexOffset = 10,
	b3MeshData_vertexCount = 11,
	b3MeshData_triangleOffset = 12,
	b3MeshData_triangleCount = 13,
	b3MeshData_materialOffset = 14,
	b3MeshData_materialCount = 15,
	b3MeshData_flagsOffset = 16,
	b3MeshData_edgeAngleOffset = 17,
	b3MeshData_vertexFlagOffset = 18,
	b3MeshData_vertexRingOffset = 19,
	b3Mesh_data = 1,
	b3Mesh_scale = 2,
	b3Sphere_center = 1,
	b3Sphere_radius = 2,
	b3Capacity_staticShapeCount = 1,
	b3Capacity_dynamicShapeCount = 2,
	b3Capacity_staticBodyCount = 3,
	b3Capacity_dynamicBodyCount = 4,
	b3Capacity_contactCount = 5,
	b3WorldDef_gravity = 1,
	b3WorldDef_restitutionThreshold = 2,
	b3WorldDef_restitutionIterations = 3,
	b3WorldDef_enableRestitutionPropagation = 4,
	b3WorldDef_hitEventThreshold = 5,
	b3WorldDef_contactHertz = 6,
	b3WorldDef_contactDampingRatio = 7,
	b3WorldDef_contactSpeed = 8,
	b3WorldDef_maximumLinearSpeed = 9,
	b3WorldDef_isotropicInertiaTolerance = 10,
	b3WorldDef_frictionCallback = 11,
	b3WorldDef_restitutionCallback = 12,
	b3WorldDef_enableSleep = 13,
	b3WorldDef_enableContinuous = 14,
	b3WorldDef_workerCount = 15,
	b3WorldDef_enqueueTask = 16,
	b3WorldDef_finishTask = 17,
	b3WorldDef_userTaskContext = 18,
	b3WorldDef_userData = 19,
	b3WorldDef_createDebugShape = 20,
	b3WorldDef_destroyDebugShape = 21,
	b3WorldDef_userDebugShapeContext = 22,
	b3WorldDef_capacity = 23,
	b3WorldDef_internalValue = 24,
	b3BodyDef_type = 1,
	b3BodyDef_position = 2,
	b3BodyDef_rotation = 3,
	b3BodyDef_linearVelocity = 4,
	b3BodyDef_angularVelocity = 5,
	b3BodyDef_linearDamping = 6,
	b3BodyDef_angularDamping = 7,
	b3BodyDef_gravityScale = 8,
	b3BodyDef_sleepThreshold = 9,
	b3BodyDef_safetyFactor = 10,
	b3BodyDef_name = 11,
	b3BodyDef_userData = 12,
	b3BodyDef_fixedRotation = 13,
	b3BodyDef_enableSleep = 14,
	b3BodyDef_isAwake = 15,
	b3BodyDef_isBullet = 16,
	b3BodyDef_isEnabled = 17,
	b3BodyDef_allowFastRotation = 18,
	b3BodyDef_enableContactRecycling = 19,
	b3BodyDef_internalValue = 20,
	b3Filter_categoryBits = 1,
	b3Filter_maskBits = 2,
	b3Filter_groupIndex = 3,
	b3SurfaceMaterial_friction = 1,
	b3SurfaceMaterial_restitution = 2,
	b3SurfaceMaterial_rollingResistance = 3,
	b3SurfaceMaterial_tangentVelocity = 4,
	b3SurfaceMaterial_userMaterialId = 5,
	b3SurfaceMaterial_customColor = 6,
	b3SurfaceMaterial_padding = 7,
	b3ShapeDef_name = 1,
	b3ShapeDef_userData = 2,
	b3ShapeDef_materials = 3,
	b3ShapeDef_materialCount = 4,
	b3ShapeDef_baseMaterial = 5,
	b3ShapeDef_density = 6,
	b3ShapeDef_explosionScale = 7,
	b3ShapeDef_filter = 8,
	b3ShapeDef_enableCustomFiltering = 9,
	b3ShapeDef_isSensor = 10,
	b3ShapeDef_enableSensorEvents = 11,
	b3ShapeDef_enableContactEvents = 12,
	b3ShapeDef_enableHitEvents = 13,
	b3ShapeDef_enablePreSolveEvents = 14,
	b3ShapeDef_invokeContactCreation = 15,
	b3ShapeDef_updateBodyMass = 16,
	b3ShapeDef_enableSpeculativeContact = 17,
	b3ShapeDef_internalValue = 18,
	b3Profile_step = 1,
	b3Profile_pairs = 2,
	b3Profile_collide = 3,
	b3Profile_solve = 4,
	b3Profile_solverSetup = 5,
	b3Profile_constraints = 6,
	b3Profile_prepareConstraints = 7,
	b3Profile_integrateVelocities = 8,
	b3Profile_warmStart = 9,
	b3Profile_solveImpulses = 10,
	b3Profile_integratePositions = 11,
	b3Profile_relaxImpulses = 12,
	b3Profile_restitution = 13,
	b3Profile_storeImpulses = 14,
	b3Profile_splitIslands = 15,
	b3Profile_transforms = 16,
	b3Profile_sensorHits = 17,
	b3Profile_jointEvents = 18,
	b3Profile_hitEvents = 19,
	b3Profile_refit = 20,
	b3Profile_bullets = 21,
	b3Profile_sleepIslands = 22,
	b3Profile_sensors = 23,
	b3Counters_byteCount = 1,
	b3Counters_bodyCount = 2,
	b3Counters_shapeCount = 3,
	b3Counters_contactCount = 4,
	b3Counters_jointCount = 5,
	b3Counters_islandCount = 6,
	b3Counters_stackUsed = 7,
	b3Counters_arenaCapacity = 8,
	b3Counters_staticTreeHeight = 9,
	b3Counters_treeHeight = 10,
	b3Counters_satCallCount = 11,
	b3Counters_satCacheHitCount = 12,
	b3Counters_taskCount = 13,
	b3Counters_enqueueCount = 14,
	b3Counters_colorCounts = 15,
	b3Counters_manifoldCounts = 16,
	b3Counters_awakeContactCount = 17,
	b3Counters_recycledContactCount = 18,
	b3Counters_distanceIterations = 19,
	b3Counters_pushBackIterations = 20,
	b3Counters_rootIterations = 21,
	b3JointDef_userData = 1,
	b3JointDef_bodyIdA = 2,
	b3JointDef_bodyIdB = 3,
	b3JointDef_localFrameA = 4,
	b3JointDef_localFrameB = 5,
	b3JointDef_forceThreshold = 6,
	b3JointDef_torqueThreshold = 7,
	b3JointDef_constraintHertz = 8,
	b3JointDef_constraintDampingRatio = 9,
	b3JointDef_drawScale = 10,
	b3JointDef_collideConnected = 11,
	b3JointDef_internalValue = 12,
	b3DistanceJointDef_base = 1,
	b3DistanceJointDef_length = 2,
	b3DistanceJointDef_enableSpring = 3,
	b3DistanceJointDef_lowerSpringForce = 4,
	b3DistanceJointDef_upperSpringForce = 5,
	b3DistanceJointDef_hertz = 6,
	b3DistanceJointDef_dampingRatio = 7,
	b3DistanceJointDef_enableLimit = 8,
	b3DistanceJointDef_minLength = 9,
	b3DistanceJointDef_maxLength = 10,
	b3DistanceJointDef_enableMotor = 11,
	b3DistanceJointDef_maxMotorForce = 12,
	b3DistanceJointDef_motorSpeed = 13,
	b3MotorJointDef_base = 1,
	b3MotorJointDef_linearVelocity = 2,
	b3MotorJointDef_maxVelocityForce = 3,
	b3MotorJointDef_angularVelocity = 4,
	b3MotorJointDef_maxVelocityTorque = 5,
	b3MotorJointDef_linearHertz = 6,
	b3MotorJointDef_linearDampingRatio = 7,
	b3MotorJointDef_maxSpringForce = 8,
	b3MotorJointDef_angularHertz = 9,
	b3MotorJointDef_angularDampingRatio = 10,
	b3MotorJointDef_maxSpringTorque = 11,
	b3MoverJointDef_base = 1,
	b3MoverJointDef_linearVelocity = 2,
	b3MoverJointDef_maxForce = 3,
	b3PogoJointDef_base = 1,
	b3PogoJointDef_normal = 2,
	b3PogoJointDef_hertz = 3,
	b3PogoJointDef_dampingRatio = 4,
	b3PogoJointDef_restLength = 5,
	b3PogoJointDef_maxTensionForce = 6,
	b3PogoJointDef_maxCompressionForce = 7,
	b3PogoJointDef_impulse = 8,
	b3PogoJointDef_velocity = 9,
	b3FilterJointDef_base = 1,
	b3ParallelJointDef_base = 1,
	b3ParallelJointDef_hertz = 2,
	b3ParallelJointDef_dampingRatio = 3,
	b3ParallelJointDef_maxTorque = 4,
	b3MotionLockJointDef_base = 1,
	b3MotionLockJointDef_lockLinearX = 2,
	b3MotionLockJointDef_lockLinearY = 3,
	b3MotionLockJointDef_lockLinearZ = 4,
	b3MotionLockJointDef_lockAngularXY = 5,
	b3PrismaticJointDef_base = 1,
	b3PrismaticJointDef_enableSpring = 2,
	b3PrismaticJointDef_hertz = 3,
	b3PrismaticJointDef_dampingRatio = 4,
	b3PrismaticJointDef_targetTranslation = 5,
	b3PrismaticJointDef_enableLimit = 6,
	b3PrismaticJointDef_lowerTranslation = 7,
	b3PrismaticJointDef_upperTranslation = 8,
	b3PrismaticJointDef_enableMotor = 9,
	b3PrismaticJointDef_maxMotorForce = 10,
	b3PrismaticJointDef_motorSpeed = 11,
	b3RevoluteJointDef_base = 1,
	b3RevoluteJointDef_targetAngle = 2,
	b3RevoluteJointDef_enableSpring = 3,
	b3RevoluteJointDef_hertz = 4,
	b3RevoluteJointDef_dampingRatio = 5,
	b3RevoluteJointDef_maxSpringTorque = 6,
	b3RevoluteJointDef_enableLimit = 7,
	b3RevoluteJointDef_lowerAngle = 8,
	b3RevoluteJointDef_upperAngle = 9,
	b3RevoluteJointDef_enableMotor = 10,
	b3RevoluteJointDef_maxMotorTorque = 11,
	b3RevoluteJointDef_motorSpeed = 12,
	b3SphericalJointDef_base = 1,
	b3SphericalJointDef_enableSpring = 2,
	b3SphericalJointDef_hertz = 3,
	b3SphericalJointDef_dampingRatio = 4,
	b3SphericalJointDef_targetRotation = 5,
	b3SphericalJointDef_enableConeLimit = 6,
	b3SphericalJointDef_coneAngle = 7,
	b3SphericalJointDef_enableTwistLimit = 8,
	b3SphericalJointDef_lowerTwistAngle = 9,
	b3SphericalJointDef_upperTwistAngle = 10,
	b3SphericalJointDef_enableMotor = 11,
	b3SphericalJointDef_maxMotorTorque = 12,
	b3SphericalJointDef_motorVelocity = 13,
	b3TireJointDef_base = 1,
	b3TireJointDef_normal = 2,
	b3TireJointDef_radius = 3,
	b3TireJointDef_halfWidth = 4,
	b3TireJointDef_maxSuspensionLength = 5,
	b3TireJointDef_restLength = 6,
	b3TireJointDef_suspensionHertz = 7,
	b3TireJointDef_suspensionDampingRatio = 8,
	b3TireJointDef_bumpDampingRatio = 9,
	b3TireJointDef_maxSuspensionForce = 10,
	b3TireJointDef_bumpStopHertz = 11,
	b3TireJointDef_bumpStopDampingRatio = 12,
	b3TireJointDef_lateralFriction = 13,
	b3TireJointDef_rollingFriction = 14,
	b3TireJointDef_rollingResistance = 15,
	b3TireJointDef_brakeForce = 16,
	b3TireJointDef_tireForceHeight = 17,
	b3TireJointDef_suspensionImpulse = 18,
	b3TireJointDef_stopImpulse = 19,
	b3TireJointDef_lateralImpulse = 20,
	b3TireJointDef_rollingImpulse = 21,
	b3WeldJointDef_base = 1,
	b3WeldJointDef_linearHertz = 2,
	b3WeldJointDef_angularHertz = 3,
	b3WeldJointDef_linearDampingRatio = 4,
	b3WeldJointDef_angularDampingRatio = 5,
	b3WheelJointDef_base = 1,
	b3WheelJointDef_enableSuspensionSpring = 2,
	b3WheelJointDef_suspensionHertz = 3,
	b3WheelJointDef_suspensionDampingRatio = 4,
	b3WheelJointDef_enableSuspensionLimit = 5,
	b3WheelJointDef_lowerSuspensionLimit = 6,
	b3WheelJointDef_upperSuspensionLimit = 7,
	b3WheelJointDef_enableSpinMotor = 8,
	b3WheelJointDef_maxSpinTorque = 9,
	b3WheelJointDef_spinSpeed = 10,
	b3WheelJointDef_enableSteering = 11,
	b3WheelJointDef_steeringHertz = 12,
	b3WheelJointDef_steeringDampingRatio = 13,
	b3WheelJointDef_targetSteeringAngle = 14,
	b3WheelJointDef_maxSteeringTorque = 15,
	b3WheelJointDef_enableSteeringLimit = 16,
	b3WheelJointDef_lowerSteeringLimit = 17,
	b3WheelJointDef_upperSteeringLimit = 18,
	b3ExplosionDef_maskBits = 1,
	b3ExplosionDef_position = 2,
	b3ExplosionDef_radius = 3,
	b3ExplosionDef_falloff = 4,
	b3ExplosionDef_impulsePerArea = 5,
	b3SensorBeginTouchEvent_sensorShapeId = 1,
	b3SensorBeginTouchEvent_visitorShapeId = 2,
	b3SensorEndTouchEvent_sensorShapeId = 1,
	b3SensorEndTouchEvent_visitorShapeId = 2,
	b3SensorEvents_beginEvents = 1,
	b3SensorEvents_endEvents = 2,
	b3SensorEvents_beginCount = 3,
	b3SensorEvents_endCount = 4,
	b3ContactBeginTouchEvent_shapeIdA = 1,
	b3ContactBeginTouchEvent_shapeIdB = 2,
	b3ContactBeginTouchEvent_contactId = 3,
	b3ContactEndTouchEvent_shapeIdA = 1,
	b3ContactEndTouchEvent_shapeIdB = 2,
	b3ContactEndTouchEvent_contactId = 3,
	b3ContactHitEvent_shapeIdA = 1,
	b3ContactHitEvent_shapeIdB = 2,
	b3ContactHitEvent_contactId = 3,
	b3ContactHitEvent_point = 4,
	b3ContactHitEvent_normal = 5,
	b3ContactHitEvent_approachSpeed = 6,
	b3ContactHitEvent_linearVelocityA = 7,
	b3ContactHitEvent_angularVelocityA = 8,
	b3ContactHitEvent_linearVelocityB = 9,
	b3ContactHitEvent_angularVelocityB = 10,
	b3ContactHitEvent_userMaterialIdA = 11,
	b3ContactHitEvent_userMaterialIdB = 12,
	b3ContactEvents_beginEvents = 1,
	b3ContactEvents_endEvents = 2,
	b3ContactEvents_hitEvents = 3,
	b3ContactEvents_beginCount = 4,
	b3ContactEvents_endCount = 5,
	b3ContactEvents_hitCount = 6,
	b3BodyMoveEvent_userData = 1,
	b3BodyMoveEvent_transform = 2,
	b3BodyMoveEvent_bodyId = 3,
	b3BodyMoveEvent_fellAsleep = 4,
	b3BodyEvents_moveEvents = 1,
	b3BodyEvents_moveCount = 2,
	b3JointEvent_jointId = 1,
	b3JointEvent_userData = 2,
	b3JointEvents_jointEvents = 1,
	b3JointEvents_count = 2,
	b3ManifoldPoint_anchorA = 1,
	b3ManifoldPoint_anchorB = 2,
	b3ManifoldPoint_separation = 3,
	b3ManifoldPoint_normalImpulse = 4,
	b3ManifoldPoint_totalNormalImpulse = 5,
	b3ManifoldPoint_normalVelocity = 6,
	b3ManifoldPoint_baseSeparation = 7,
	b3ManifoldPoint_featureId = 8,
	b3ManifoldPoint_triangleIndex = 9,
	b3ManifoldPoint_persisted = 10,
	b3ManifoldPoint_triangleFeature = 11,
	b3ManifoldPoint_meshFlags = 12,
	b3Manifold_points = 1,
	b3Manifold_normal = 2,
	b3Manifold_twistImpulse = 3,
	b3Manifold_frictionImpulse = 4,
	b3Manifold_rollingImpulse = 5,
	b3Manifold_pointCount = 6,
	b3ContactData_contactId = 1,
	b3ContactData_shapeIdA = 2,
	b3ContactData_shapeIdB = 3,
	b3ContactData_manifolds = 4,
	b3ContactData_manifoldCount = 5,
	b3QueryFilter_categoryBits = 1,
	b3QueryFilter_maskBits = 2,
	b3QueryFilter_id = 3,
	b3QueryFilter_name = 4,
	b3RayCastInput_origin = 1,
	b3RayCastInput_translation = 2,
	b3RayCastInput_maxFraction = 3,
	b3RayResult_shapeId = 1,
	b3RayResult_point = 2,
	b3RayResult_normal = 3,
	b3RayResult_userMaterialId = 4,
	b3RayResult_fraction = 5,
	b3RayResult_triangleIndex = 6,
	b3RayResult_childIndex = 7,
	b3RayResult_nodeVisits = 8,
	b3RayResult_leafVisits = 9,
	b3RayResult_hit = 10,
	b3ShapeProxy_points = 1,
	b3ShapeProxy_count = 2,
	b3ShapeProxy_radius = 3,
	b3ShapeCastInput_proxy = 1,
	b3ShapeCastInput_translation = 2,
	b3ShapeCastInput_maxFraction = 3,
	b3ShapeCastInput_canEncroach = 4,
	b3BoxCastInput_box = 1,
	b3BoxCastInput_translation = 2,
	b3BoxCastInput_maxFraction = 3,
	b3CastOutput_normal = 1,
	b3CastOutput_point = 2,
	b3CastOutput_fraction = 3,
	b3CastOutput_iterations = 4,
	b3CastOutput_triangleIndex = 5,
	b3CastOutput_childIndex = 6,
	b3CastOutput_materialIndex = 7,
	b3CastOutput_hit = 8,
	b3BodyCastResult_shapeId = 1,
	b3BodyCastResult_point = 2,
	b3BodyCastResult_normal = 3,
	b3BodyCastResult_fraction = 4,
	b3BodyCastResult_triangleIndex = 5,
	b3BodyCastResult_userMaterialId = 6,
	b3BodyCastResult_iterations = 7,
	b3BodyCastResult_hit = 8,
	b3SimplexCache_metric = 1,
	b3SimplexCache_count = 2,
	b3SimplexCache_indexA = 3,
	b3SimplexCache_indexB = 4,
	b3ShapeCastPairInput_proxyA = 1,
	b3ShapeCastPairInput_proxyB = 2,
	b3ShapeCastPairInput_transform = 3,
	b3ShapeCastPairInput_translationB = 4,
	b3ShapeCastPairInput_maxFraction = 5,
	b3ShapeCastPairInput_canEncroach = 6,
	b3DistanceInput_proxyA = 1,
	b3DistanceInput_proxyB = 2,
	b3DistanceInput_transform = 3,
	b3DistanceInput_useRadii = 4,
	b3DistanceOutput_pointA = 1,
	b3DistanceOutput_pointB = 2,
	b3DistanceOutput_normal = 3,
	b3DistanceOutput_distance = 4,
	b3DistanceOutput_iterations = 5,
	b3DistanceOutput_simplexCount = 6,
	b3SimplexVertex_wA = 1,
	b3SimplexVertex_wB = 2,
	b3SimplexVertex_w = 3,
	b3SimplexVertex_a = 4,
	b3SimplexVertex_indexA = 5,
	b3SimplexVertex_indexB = 6,
	b3Simplex_vertices = 1,
	b3Simplex_count = 2,
	b3Sweep_localCenter = 1,
	b3Sweep_c1 = 2,
	b3Sweep_c2 = 3,
	b3Sweep_q1 = 4,
	b3Sweep_q2 = 5,
	b3TOIInput_proxyA = 1,
	b3TOIInput_proxyB = 2,
	b3TOIInput_sweepA = 3,
	b3TOIInput_sweepB = 4,
	b3TOIInput_maxFraction = 5,
	b3TOIOutput_state = 1,
	b3TOIOutput_point = 2,
	b3TOIOutput_normal = 3,
	b3TOIOutput_fraction = 4,
	b3TOIOutput_distance = 5,
	b3TOIOutput_distanceIterations = 6,
	b3TOIOutput_pushBackIterations = 7,
	b3TOIOutput_rootIterations = 8,
	b3TOIOutput_usedFallback = 9,
	b3TreeProxy_userData = 1,
	b3TreeProxy_categoryBits = 2,
	b3TreeProxy_node = 3,
	b3TreeProxy_next = 4,
	b3DynamicTree_version = 1,
	b3DynamicTree_nodes = 2,
	b3DynamicTree_parents = 3,
	b3DynamicTree_proxies = 4,
	b3DynamicTree_nodeEnd = 5,
	b3DynamicTree_nodeCapacity = 6,
	b3DynamicTree_pairFreeList = 7,
	b3DynamicTree_proxyCount = 8,
	b3DynamicTree_proxyCapacity = 9,
	b3DynamicTree_proxyFreeList = 10,
	b3DynamicTree_swapNodes = 11,
	b3DynamicTree_leafIndices = 12,
	b3DynamicTree_leafNodes = 13,
	b3DynamicTree_leafBoxes = 14,
	b3DynamicTree_leafCenters = 15,
	b3DynamicTree_binIndices = 16,
	b3DynamicTree_rebuildCapacity = 17,
	b3DynamicTree_dfsOrdered = 18,
	b3TreeStats_nodeVisits = 1,
	b3TreeStats_leafVisits = 2,
	b3PlaneResult_plane = 1,
	b3PlaneResult_point = 2,
	b3PlaneResult_triangleIndex = 3,
	b3PlaneResult_childIndex = 4,
	b3PlaneResult_materialIndex = 5,
	b3CollisionPlane_plane = 1,
	b3CollisionPlane_pushLimit = 2,
	b3CollisionPlane_push = 3,
	b3CollisionPlane_clipVelocity = 4,
	b3PlaneSolverResult_delta = 1,
	b3PlaneSolverResult_iterationCount = 2,
	b3BodyPlaneResult_shapeId = 1,
	b3BodyPlaneResult_result = 2,
	b3BodyTOIResult_point = 1,
	b3BodyTOIResult_normal = 2,
	b3BodyTOIResult_fraction = 3,
	b3BodyTOIResult_shapeId = 4,
	b3MassData_mass = 1,
	b3MassData_center = 2,
	b3MassData_inertia = 3,
	b3HullVertex_edge = 1,
	b3HullHalfEdge_next = 1,
	b3HullHalfEdge_twin = 2,
	b3HullHalfEdge_origin = 3,
	b3HullHalfEdge_face = 4,
	b3HullFace_edge = 1,
	b3BoxHull_base = 1,
	b3BoxHull_boxVertices = 2,
	b3BoxHull_boxPoints = 3,
	b3BoxHull_boxEdges = 4,
	b3BoxHull_boxPlanes = 5,
	b3BoxHull_boxFaces = 6,
	b3BoxHull_padding = 7,
	b3BoxHull_vx = 8,
	b3BoxHull_vy = 9,
	b3BoxHull_vz = 10,
	b3BoxHull_nx = 11,
	b3BoxHull_ny = 12,
	b3BoxHull_nz = 13,
	b3BoxHull_edgeCosines = 14,
	b3MeshDef_vertices = 1,
	b3MeshDef_stride = 2,
	b3MeshDef_indices = 3,
	b3MeshDef_materialIndices = 4,
	b3MeshDef_weldTolerance = 5,
	b3MeshDef_vertexCount = 6,
	b3MeshDef_triangleCount = 7,
	b3MeshDef_weldVertices = 8,
	b3MeshDef_useMedianSplit = 9,
	b3MeshDef_identifyEdges = 10,
	b3MeshDef_clockWiseWinding = 11,
	b3MeshTriangle_index1 = 1,
	b3MeshTriangle_index2 = 2,
	b3MeshTriangle_index3 = 3,
	b3HeightFieldDef_heights = 1,
	b3HeightFieldDef_materialIndices = 2,
	b3HeightFieldDef_scale = 3,
	b3HeightFieldDef_countX = 4,
	b3HeightFieldDef_countZ = 5,
	b3HeightFieldDef_globalMinimumHeight = 6,
	b3HeightFieldDef_globalMaximumHeight = 7,
	b3HeightFieldDef_clockwiseWinding = 8,
	b3CompoundCapsuleDef_capsule = 1,
	b3CompoundCapsuleDef_material = 2,
	b3CompoundHullDef_hull = 1,
	b3CompoundHullDef_transform = 2,
	b3CompoundHullDef_material = 3,
	b3CompoundMeshDef_meshData = 1,
	b3CompoundMeshDef_transform = 2,
	b3CompoundMeshDef_scale = 3,
	b3CompoundMeshDef_materials = 4,
	b3CompoundMeshDef_materialCount = 5,
	b3CompoundSphereDef_sphere = 1,
	b3CompoundSphereDef_material = 2,
	b3CompoundDef_capsules = 1,
	b3CompoundDef_capsuleCount = 2,
	b3CompoundDef_hulls = 3,
	b3CompoundDef_hullCount = 4,
	b3CompoundDef_meshes = 5,
	b3CompoundDef_meshCount = 6,
	b3CompoundDef_spheres = 7,
	b3CompoundDef_sphereCount = 8,
	b3CompoundCapsule_capsule = 1,
	b3CompoundCapsule_materialIndex = 2,
	b3CompoundCapsule_padding = 3,
	b3CompoundHull_hull = 1,
	b3CompoundHull_transform = 2,
	b3CompoundHull_materialIndex = 3,
	b3CompoundHull_padding = 4,
	b3CompoundMesh_meshData = 1,
	b3CompoundMesh_transform = 2,
	b3CompoundMesh_scale = 3,
	b3CompoundMesh_materialIndices = 4,
	b3CompoundMesh_materialCount = 5,
	b3CompoundSphere_sphere = 1,
	b3CompoundSphere_materialIndex = 2,
	b3CompoundSphere_padding = 3,
	b3SATCache_separation = 1,
	b3SATCache_type = 2,
	b3SATCache_indexA = 3,
	b3SATCache_indexB = 4,
	b3SATCache_hit = 5,
	b3FeaturePair_owner1 = 1,
	b3FeaturePair_index1 = 2,
	b3FeaturePair_owner2 = 3,
	b3FeaturePair_index2 = 4,
	b3LocalManifoldPoint_point = 1,
	b3LocalManifoldPoint_separation = 2,
	b3LocalManifoldPoint_pair = 3,
	b3LocalManifoldPoint_triangleIndex = 4,
	b3LocalManifoldPoint_triangleFeature = 5,
	b3LocalManifoldPoint_meshFlags = 6,
	b3LocalManifold_normal = 1,
	b3LocalManifold_triangleNormal = 2,
	b3LocalManifold_points = 3,
	b3LocalManifold_pointCount = 4,
	b3LocalManifold_triangleIndex = 5,
	b3LocalManifold_feature = 6,
	b3DebugDraw_DrawShapeFcn = 1,
	b3DebugDraw_DrawSegmentFcn = 2,
	b3DebugDraw_DrawTransformFcn = 3,
	b3DebugDraw_DrawPointFcn = 4,
	b3DebugDraw_DrawSphereFcn = 5,
	b3DebugDraw_DrawCapsuleFcn = 6,
	b3DebugDraw_DrawBoundsFcn = 7,
	b3DebugDraw_DrawBoxFcn = 8,
	b3DebugDraw_DrawStringFcn = 9,
	b3DebugDraw_drawingBounds = 10,
	b3DebugDraw_forceScale = 11,
	b3DebugDraw_jointScale = 12,
	b3DebugDraw_drawShapes = 13,
	b3DebugDraw_drawJoints = 14,
	b3DebugDraw_drawJointExtras = 15,
	b3DebugDraw_drawBounds = 16,
	b3DebugDraw_drawMass = 17,
	b3DebugDraw_drawSleep = 18,
	b3DebugDraw_drawBodyNames = 19,
	b3DebugDraw_drawContacts = 20,
	b3DebugDraw_drawAnchorA = 21,
	b3DebugDraw_drawGraphColors = 22,
	b3DebugDraw_drawContactFeatures = 23,
	b3DebugDraw_drawContactNormals = 24,
	b3DebugDraw_drawContactForces = 25,
	b3DebugDraw_drawIslands = 26,
	b3DebugDraw_context = 27,
	b3Point2D_p = 1,
	b3Point2D_separation = 2,
	b3Point2D_originalIndex = 3,
	b3RecPlayerInfo_frameCount = 1,
	b3RecPlayerInfo_workerCount = 2,
	b3RecPlayerInfo_timeStep = 3,
	b3RecPlayerInfo_subStepCount = 4,
	b3RecPlayerInfo_lengthScale = 5,
	b3RecPlayerInfo_bounds = 6,
	b3RecQueryInfo_type = 1,
	b3RecQueryInfo_filter = 2,
	b3RecQueryInfo_aabb = 3,
	b3RecQueryInfo_origin = 4,
	b3RecQueryInfo_translation = 5,
	b3RecQueryInfo_hitCount = 6,
	b3RecQueryInfo_key = 7,
	b3RecQueryInfo_id = 8,
	b3RecQueryInfo_name = 9,
	b3RecQueryHit_shape = 1,
	b3RecQueryHit_point = 2,
	b3RecQueryHit_normal = 3,
	b3RecQueryHit_fraction = 4

-- a b3AllocFcn call-back that calls the routine rid
public function b3AllocFcn(integer rid)
	return call_back(rid, {C_SIZE_T, C_INT}, C_POINTER)
end function

-- a b3FreeFcn call-back that calls the routine rid
public function b3FreeFcn(integer rid)
	return call_back(rid, {C_POINTER, C_SIZE_T}, 0)
end function

-- a b3AssertFcn call-back that calls the routine rid
public function b3AssertFcn(integer rid)
	return call_back(rid, {C_STRING, C_STRING, C_INT}, C_INT)
end function

-- a b3LogFcn call-back that calls the routine rid
public function b3LogFcn(integer rid)
	return call_back(rid, {C_STRING}, 0)
end function

-- a b3TaskCallback call-back that calls the routine rid
public function b3TaskCallback(integer rid)
	return call_back(rid, {C_POINTER}, 0)
end function

-- a b3EnqueueTaskCallback call-back that calls the routine rid
public function b3EnqueueTaskCallback(integer rid)
	return call_back(rid, {C_POINTER, C_POINTER, C_POINTER, C_UINT}, C_POINTER)
end function

-- a b3FinishTaskCallback call-back that calls the routine rid
public function b3FinishTaskCallback(integer rid)
	return call_back(rid, {C_POINTER, C_POINTER}, 0)
end function

-- a b3CreateDebugShapeCallback call-back that calls the routine rid
public function b3CreateDebugShapeCallback(integer rid)
	return call_back(rid, {C_POINTER, C_POINTER}, C_POINTER)
end function

-- a b3DestroyDebugShapeCallback call-back that calls the routine rid
public function b3DestroyDebugShapeCallback(integer rid)
	return call_back(rid, {C_POINTER, C_POINTER}, 0)
end function

-- a b3FrictionCallback call-back that calls the routine rid
public function b3FrictionCallback(integer rid)
	return call_back(rid, {C_FLOAT, C_UINT64, C_FLOAT, C_UINT64}, C_FLOAT)
end function

-- a b3RestitutionCallback call-back that calls the routine rid
public function b3RestitutionCallback(integer rid)
	return call_back(rid, {C_FLOAT, C_UINT64, C_FLOAT, C_UINT64}, C_FLOAT)
end function

-- a b3CustomFilterFcn call-back that calls the routine rid
public function b3CustomFilterFcn(integer rid)
	return call_back(rid, {b3ShapeId, b3ShapeId, C_POINTER}, C_BOOL8)
end function

-- a b3PreSolveFcn call-back that calls the routine rid
public function b3PreSolveFcn(integer rid)
	return call_back(rid, {b3ShapeId, b3ShapeId, b3Vec3, b3Vec3, C_POINTER}, C_BOOL8)
end function

-- a b3OverlapResultFcn call-back that calls the routine rid
public function b3OverlapResultFcn(integer rid)
	return call_back(rid, {b3ShapeId, C_POINTER}, C_BOOL8)
end function

-- a b3CastResultFcn call-back that calls the routine rid
public function b3CastResultFcn(integer rid)
	return call_back(rid, {b3ShapeId, b3Vec3, b3Vec3, C_FLOAT, C_UINT64, C_INT, C_INT, C_POINTER}, C_FLOAT)
end function

-- a b3TreeQueryCallbackFcn call-back that calls the routine rid
public function b3TreeQueryCallbackFcn(integer rid)
	return call_back(rid, {C_INT, C_UINT64, C_POINTER}, C_BOOL8)
end function

-- a b3TreeQueryClosestCallbackFcn call-back that calls the routine rid
public function b3TreeQueryClosestCallbackFcn(integer rid)
	return call_back(rid, {C_FLOAT, C_INT, C_UINT64, C_POINTER}, C_FLOAT)
end function

-- a b3TreeBoxCastCallbackFcn call-back that calls the routine rid
public function b3TreeBoxCastCallbackFcn(integer rid)
	return call_back(rid, {C_POINTER, C_INT, C_UINT64, C_POINTER}, C_FLOAT)
end function

-- a b3TreeRayCastCallbackFcn call-back that calls the routine rid
public function b3TreeRayCastCallbackFcn(integer rid)
	return call_back(rid, {C_POINTER, C_INT, C_UINT64, C_POINTER}, C_FLOAT)
end function

-- a b3PlaneResultFcn call-back that calls the routine rid
public function b3PlaneResultFcn(integer rid)
	return call_back(rid, {b3ShapeId, C_POINTER, C_INT, C_POINTER}, C_BOOL8)
end function

-- a b3MoverFilterFcn call-back that calls the routine rid
public function b3MoverFilterFcn(integer rid)
	return call_back(rid, {b3ShapeId, C_POINTER}, C_BOOL8)
end function

-- a b3CompoundQueryFcn call-back that calls the routine rid
public function b3CompoundQueryFcn(integer rid)
	return call_back(rid, {C_POINTER, C_INT, C_POINTER}, C_BOOL8)
end function

-- a b3MeshQueryFcn call-back that calls the routine rid
public function b3MeshQueryFcn(integer rid)
	return call_back(rid, {b3Vec3, b3Vec3, b3Vec3, C_INT, C_POINTER}, C_BOOL8)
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

constant b3SetAllocator_ = define_c_proc(lib_, "b3SetAllocator", {C_POINTER, C_POINTER})
public procedure b3SetAllocator(atom allocFcn, atom freeFcn)
	c_proc(b3SetAllocator_, {allocFcn, freeFcn})
end procedure

constant b3GetByteCount_ = define_c_func(lib_, "b3GetByteCount", {}, C_INT64)
public function b3GetByteCount()
	return c_func(b3GetByteCount_, {})
end function

constant b3SetAssertFcn_ = define_c_proc(lib_, "b3SetAssertFcn", {C_POINTER})
public procedure b3SetAssertFcn(atom assertFcn)
	c_proc(b3SetAssertFcn_, {assertFcn})
end procedure

constant b3InternalAssert_ = define_c_func(lib_, "b3InternalAssert", {C_STRING, C_STRING, C_INT}, C_INT)
public function b3InternalAssert(object condition, object fileName, atom lineNumber)
	return c_func(b3InternalAssert_, {condition, fileName, lineNumber})
end function

constant b3SetLogFcn_ = define_c_proc(lib_, "b3SetLogFcn", {C_POINTER})
public procedure b3SetLogFcn(atom logFcn)
	c_proc(b3SetLogFcn_, {logFcn})
end procedure

constant b3GetVersion_ = define_c_func(lib_, "b3GetVersion", {}, b3Version)
public function b3GetVersion()
	return c_func(b3GetVersion_, {})
end function

constant b3IsDoublePrecision_ = define_c_func(lib_, "b3IsDoublePrecision", {}, C_BOOL8)
public function b3IsDoublePrecision()
	return c_func(b3IsDoublePrecision_, {})
end function

constant b3GetMaxManifoldPoints_ = define_c_func(lib_, "b3GetMaxManifoldPoints", {}, C_INT)
public function b3GetMaxManifoldPoints()
	return c_func(b3GetMaxManifoldPoints_, {})
end function

constant b3IsAVX2Available_ = define_c_func(lib_, "b3IsAVX2Available", {}, C_BOOL8)
public function b3IsAVX2Available()
	return c_func(b3IsAVX2Available_, {})
end function

constant b3GetTicks_ = define_c_func(lib_, "b3GetTicks", {}, C_UINT64)
public function b3GetTicks()
	return c_func(b3GetTicks_, {})
end function

constant b3GetMilliseconds_ = define_c_func(lib_, "b3GetMilliseconds", {C_UINT64}, C_FLOAT)
public function b3GetMilliseconds(atom ticks)
	return c_func(b3GetMilliseconds_, {ticks})
end function

constant b3GetMillisecondsAndReset_ = define_c_func(lib_, "b3GetMillisecondsAndReset", {C_POINTER}, C_FLOAT)
public function b3GetMillisecondsAndReset(atom ticks)
	return c_func(b3GetMillisecondsAndReset_, {ticks})
end function

constant b3Yield_ = define_c_proc(lib_, "b3Yield", {})
public procedure b3Yield()
	c_proc(b3Yield_, {})
end procedure

constant b3Sleep_ = define_c_proc(lib_, "b3Sleep", {C_INT})
public procedure b3Sleep(atom milliseconds)
	c_proc(b3Sleep_, {milliseconds})
end procedure

constant b3Hash_ = define_c_func(lib_, "b3Hash", {C_UINT, C_STRING, C_INT}, C_UINT)
public function b3Hash(atom hash_, object data, atom count)
	return c_func(b3Hash_, {hash_, data, count})
end function

constant b3ComputeCosSin_ = define_c_func(lib_, "b3ComputeCosSin", {C_FLOAT}, b3CosSin)
public function b3ComputeCosSin(atom radians)
	return c_func(b3ComputeCosSin_, {radians})
end function

constant b3MakeQuatFromMatrix_ = define_c_func(lib_, "b3MakeQuatFromMatrix", {{b3Matrix3}}, b3Quat)
public function b3MakeQuatFromMatrix(object m)
	return c_func(b3MakeQuatFromMatrix_, {structs_(m, 2)})
end function

constant b3ComputeQuatBetweenUnitVectors_ = define_c_func(lib_, "b3ComputeQuatBetweenUnitVectors", {b3Vec3, b3Vec3}, b3Quat)
public function b3ComputeQuatBetweenUnitVectors(sequence v1, sequence v2)
	return c_func(b3ComputeQuatBetweenUnitVectors_, {v1, v2})
end function

constant b3Steiner_ = define_c_func(lib_, "b3Steiner", {C_FLOAT, b3Vec3}, b3Matrix3)
public function b3Steiner(atom mass, sequence origin)
	return c_func(b3Steiner_, {mass, origin})
end function

constant b3PointToSegmentDistance_ = define_c_func(lib_, "b3PointToSegmentDistance", {b3Vec3, b3Vec3, b3Vec3}, b3Vec3)
public function b3PointToSegmentDistance(sequence a, sequence b, sequence q)
	return c_func(b3PointToSegmentDistance_, {a, b, q})
end function

constant b3LineDistance_ = define_c_func(lib_, "b3LineDistance", {b3Vec3, b3Vec3, b3Vec3, b3Vec3}, b3SegmentDistanceResult)
public function b3LineDistance(sequence p1, sequence d1, sequence p2, sequence d2)
	return c_func(b3LineDistance_, {p1, d1, p2, d2})
end function

constant b3SegmentDistance_ = define_c_func(lib_, "b3SegmentDistance", {b3Vec3, b3Vec3, b3Vec3, b3Vec3}, b3SegmentDistanceResult)
public function b3SegmentDistance(sequence p1, sequence q1, sequence p2, sequence q2)
	return c_func(b3SegmentDistance_, {p1, q1, p2, q2})
end function

constant b3IsValidFloat_ = define_c_func(lib_, "b3IsValidFloat", {C_FLOAT}, C_BOOL8)
public function b3IsValidFloat(atom a)
	return c_func(b3IsValidFloat_, {a})
end function

constant b3IsValidVec3_ = define_c_func(lib_, "b3IsValidVec3", {b3Vec3}, C_BOOL8)
public function b3IsValidVec3(sequence a)
	return c_func(b3IsValidVec3_, {a})
end function

constant b3IsValidQuat_ = define_c_func(lib_, "b3IsValidQuat", {b3Quat}, C_BOOL8)
public function b3IsValidQuat(sequence q)
	return c_func(b3IsValidQuat_, {q})
end function

constant b3IsValidTransform_ = define_c_func(lib_, "b3IsValidTransform", {b3Transform}, C_BOOL8)
public function b3IsValidTransform(sequence a)
	return c_func(b3IsValidTransform_, {a})
end function

constant b3IsValidMatrix3_ = define_c_func(lib_, "b3IsValidMatrix3", {b3Matrix3}, C_BOOL8)
public function b3IsValidMatrix3(sequence a)
	return c_func(b3IsValidMatrix3_, {a})
end function

constant b3IsValidAABB_ = define_c_func(lib_, "b3IsValidAABB", {b3AABB}, C_BOOL8)
public function b3IsValidAABB(sequence a)
	return c_func(b3IsValidAABB_, {a})
end function

constant b3IsBoundedAABB_ = define_c_func(lib_, "b3IsBoundedAABB", {b3AABB}, C_BOOL8)
public function b3IsBoundedAABB(sequence a)
	return c_func(b3IsBoundedAABB_, {a})
end function

constant b3IsSaneAABB_ = define_c_func(lib_, "b3IsSaneAABB", {b3AABB}, C_BOOL8)
public function b3IsSaneAABB(sequence a)
	return c_func(b3IsSaneAABB_, {a})
end function

constant b3IsValidPlane_ = define_c_func(lib_, "b3IsValidPlane", {b3Plane}, C_BOOL8)
public function b3IsValidPlane(sequence a)
	return c_func(b3IsValidPlane_, {a})
end function

constant b3IsValidPosition_ = define_c_func(lib_, "b3IsValidPosition", {b3Vec3}, C_BOOL8)
public function b3IsValidPosition(sequence p)
	return c_func(b3IsValidPosition_, {p})
end function

constant b3IsValidWorldTransform_ = define_c_func(lib_, "b3IsValidWorldTransform", {b3Transform}, C_BOOL8)
public function b3IsValidWorldTransform(sequence t)
	return c_func(b3IsValidWorldTransform_, {t})
end function

constant b3SetLengthUnitsPerMeter_ = define_c_proc(lib_, "b3SetLengthUnitsPerMeter", {C_FLOAT})
public procedure b3SetLengthUnitsPerMeter(atom lengthUnits)
	c_proc(b3SetLengthUnitsPerMeter_, {lengthUnits})
end procedure

constant b3GetLengthUnitsPerMeter_ = define_c_func(lib_, "b3GetLengthUnitsPerMeter", {}, C_FLOAT)
public function b3GetLengthUnitsPerMeter()
	return c_func(b3GetLengthUnitsPerMeter_, {})
end function

constant b3GetTaskTypeName_ = define_c_func(lib_, "b3GetTaskTypeName", {C_UINT}, C_STRING)
public function b3GetTaskTypeName(atom type_)
	return c_func(b3GetTaskTypeName_, {type_})
end function

constant b3DefaultWorldDef_ = define_c_func(lib_, "b3DefaultWorldDef", {}, b3WorldDef)
public function b3DefaultWorldDef()
	return c_func(b3DefaultWorldDef_, {})
end function

constant b3DefaultBodyDef_ = define_c_func(lib_, "b3DefaultBodyDef", {}, b3BodyDef)
public function b3DefaultBodyDef()
	return c_func(b3DefaultBodyDef_, {})
end function

constant b3DefaultFilter_ = define_c_func(lib_, "b3DefaultFilter", {}, b3Filter)
public function b3DefaultFilter()
	return c_func(b3DefaultFilter_, {})
end function

constant b3DefaultSurfaceMaterial_ = define_c_func(lib_, "b3DefaultSurfaceMaterial", {}, b3SurfaceMaterial)
public function b3DefaultSurfaceMaterial()
	return c_func(b3DefaultSurfaceMaterial_, {})
end function

constant b3DefaultShapeDef_ = define_c_func(lib_, "b3DefaultShapeDef", {}, b3ShapeDef)
public function b3DefaultShapeDef()
	return c_func(b3DefaultShapeDef_, {})
end function

constant b3DefaultDistanceJointDef_ = define_c_func(lib_, "b3DefaultDistanceJointDef", {}, b3DistanceJointDef)
public function b3DefaultDistanceJointDef()
	return c_func(b3DefaultDistanceJointDef_, {})
end function

constant b3DefaultMotorJointDef_ = define_c_func(lib_, "b3DefaultMotorJointDef", {}, b3MotorJointDef)
public function b3DefaultMotorJointDef()
	return c_func(b3DefaultMotorJointDef_, {})
end function

constant b3DefaultMoverJointDef_ = define_c_func(lib_, "b3DefaultMoverJointDef", {}, b3MoverJointDef)
public function b3DefaultMoverJointDef()
	return c_func(b3DefaultMoverJointDef_, {})
end function

constant b3DefaultPogoJointDef_ = define_c_func(lib_, "b3DefaultPogoJointDef", {}, b3PogoJointDef)
public function b3DefaultPogoJointDef()
	return c_func(b3DefaultPogoJointDef_, {})
end function

constant b3DefaultFilterJointDef_ = define_c_func(lib_, "b3DefaultFilterJointDef", {}, b3FilterJointDef)
public function b3DefaultFilterJointDef()
	return c_func(b3DefaultFilterJointDef_, {})
end function

constant b3DefaultParallelJointDef_ = define_c_func(lib_, "b3DefaultParallelJointDef", {}, b3ParallelJointDef)
public function b3DefaultParallelJointDef()
	return c_func(b3DefaultParallelJointDef_, {})
end function

constant b3DefaultMotionLockJointDef_ = define_c_func(lib_, "b3DefaultMotionLockJointDef", {}, b3MotionLockJointDef)
public function b3DefaultMotionLockJointDef()
	return c_func(b3DefaultMotionLockJointDef_, {})
end function

constant b3DefaultPrismaticJointDef_ = define_c_func(lib_, "b3DefaultPrismaticJointDef", {}, b3PrismaticJointDef)
public function b3DefaultPrismaticJointDef()
	return c_func(b3DefaultPrismaticJointDef_, {})
end function

constant b3DefaultRevoluteJointDef_ = define_c_func(lib_, "b3DefaultRevoluteJointDef", {}, b3RevoluteJointDef)
public function b3DefaultRevoluteJointDef()
	return c_func(b3DefaultRevoluteJointDef_, {})
end function

constant b3DefaultSphericalJointDef_ = define_c_func(lib_, "b3DefaultSphericalJointDef", {}, b3SphericalJointDef)
public function b3DefaultSphericalJointDef()
	return c_func(b3DefaultSphericalJointDef_, {})
end function

constant b3DefaultTireJointDef_ = define_c_func(lib_, "b3DefaultTireJointDef", {}, b3TireJointDef)
public function b3DefaultTireJointDef()
	return c_func(b3DefaultTireJointDef_, {})
end function

constant b3DefaultWeldJointDef_ = define_c_func(lib_, "b3DefaultWeldJointDef", {}, b3WeldJointDef)
public function b3DefaultWeldJointDef()
	return c_func(b3DefaultWeldJointDef_, {})
end function

constant b3DefaultWheelJointDef_ = define_c_func(lib_, "b3DefaultWheelJointDef", {}, b3WheelJointDef)
public function b3DefaultWheelJointDef()
	return c_func(b3DefaultWheelJointDef_, {})
end function

constant b3DefaultExplosionDef_ = define_c_func(lib_, "b3DefaultExplosionDef", {}, b3ExplosionDef)
public function b3DefaultExplosionDef()
	return c_func(b3DefaultExplosionDef_, {})
end function

constant b3DefaultQueryFilter_ = define_c_func(lib_, "b3DefaultQueryFilter", {}, b3QueryFilter)
public function b3DefaultQueryFilter()
	return c_func(b3DefaultQueryFilter_, {})
end function

constant b3GetGraphColor_ = define_c_func(lib_, "b3GetGraphColor", {C_INT}, C_UINT)
public function b3GetGraphColor(atom index)
	return c_func(b3GetGraphColor_, {index})
end function

constant b3DefaultDebugDraw_ = define_c_func(lib_, "b3DefaultDebugDraw", {}, b3DebugDraw)
public function b3DefaultDebugDraw()
	return c_func(b3DefaultDebugDraw_, {})
end function

constant b3DynamicTree_Create_ = define_c_func(lib_, "b3DynamicTree_Create", {C_INT}, b3DynamicTree)
public function b3DynamicTree_Create(atom proxyCapacity)
	return c_func(b3DynamicTree_Create_, {proxyCapacity})
end function

constant b3DynamicTree_Destroy_ = define_c_proc(lib_, "b3DynamicTree_Destroy", {C_POINTER})
public procedure b3DynamicTree_Destroy(atom tree)
	c_proc(b3DynamicTree_Destroy_, {tree})
end procedure

constant b3DynamicTree_CreateProxy_ = define_c_func(lib_, "b3DynamicTree_CreateProxy", {C_POINTER, b3AABB, C_UINT64, C_UINT64}, C_INT)
public function b3DynamicTree_CreateProxy(atom tree, sequence aabb, atom categoryBits, atom userData)
	return c_func(b3DynamicTree_CreateProxy_, {tree, aabb, categoryBits, userData})
end function

constant b3DynamicTree_DestroyProxy_ = define_c_proc(lib_, "b3DynamicTree_DestroyProxy", {C_POINTER, C_INT})
public procedure b3DynamicTree_DestroyProxy(atom tree, atom proxyId)
	c_proc(b3DynamicTree_DestroyProxy_, {tree, proxyId})
end procedure

constant b3DynamicTree_MoveProxy_ = define_c_proc(lib_, "b3DynamicTree_MoveProxy", {C_POINTER, C_INT, b3AABB})
public procedure b3DynamicTree_MoveProxy(atom tree, atom proxyId, sequence aabb)
	c_proc(b3DynamicTree_MoveProxy_, {tree, proxyId, aabb})
end procedure

constant b3DynamicTree_EnlargeProxy_ = define_c_proc(lib_, "b3DynamicTree_EnlargeProxy", {C_POINTER, C_INT, b3AABB})
public procedure b3DynamicTree_EnlargeProxy(atom tree, atom proxyId, sequence aabb)
	c_proc(b3DynamicTree_EnlargeProxy_, {tree, proxyId, aabb})
end procedure

constant b3DynamicTree_SetCategoryBits_ = define_c_proc(lib_, "b3DynamicTree_SetCategoryBits", {C_POINTER, C_INT, C_UINT64})
public procedure b3DynamicTree_SetCategoryBits(atom tree, atom proxyId, atom categoryBits)
	c_proc(b3DynamicTree_SetCategoryBits_, {tree, proxyId, categoryBits})
end procedure

constant b3DynamicTree_GetCategoryBits_ = define_c_func(lib_, "b3DynamicTree_GetCategoryBits", {C_POINTER, C_INT}, C_UINT64)
public function b3DynamicTree_GetCategoryBits(atom tree, atom proxyId)
	return c_func(b3DynamicTree_GetCategoryBits_, {tree, proxyId})
end function

constant b3DynamicTree_Query_ = define_c_func(lib_, "b3DynamicTree_Query", {{b3DynamicTree}, b3AABB, C_UINT64, C_BOOL8, C_POINTER, C_POINTER}, b3TreeStats)
public function b3DynamicTree_Query(object tree, sequence aabb, atom maskBits, atom requireAllBits, atom callback, atom context)
	return c_func(b3DynamicTree_Query_, {structs_(tree, 1), aabb, maskBits, requireAllBits, callback, context})
end function

constant b3DynamicTree_QueryClosest_ = define_c_func(lib_, "b3DynamicTree_QueryClosest", {{b3DynamicTree}, b3Vec3, C_UINT64, C_BOOL8, C_POINTER, C_POINTER, C_POINTER}, b3TreeStats)
public function b3DynamicTree_QueryClosest(object tree, sequence point, atom maskBits, atom requireAllBits, atom callback, atom context, atom minDistanceSqr)
	return c_func(b3DynamicTree_QueryClosest_, {structs_(tree, 1), point, maskBits, requireAllBits, callback, context, minDistanceSqr})
end function

constant b3DynamicTree_RayCast_ = define_c_func(lib_, "b3DynamicTree_RayCast", {{b3DynamicTree}, {b3RayCastInput}, C_UINT64, C_BOOL8, C_POINTER, C_POINTER}, b3TreeStats)
public function b3DynamicTree_RayCast(object tree, object input, atom maskBits, atom requireAllBits, atom callback, atom context)
	return c_func(b3DynamicTree_RayCast_, {structs_(tree, 1), structs_(input, 2), maskBits, requireAllBits, callback, context})
end function

constant b3DynamicTree_BoxCast_ = define_c_func(lib_, "b3DynamicTree_BoxCast", {{b3DynamicTree}, {b3BoxCastInput}, C_UINT64, C_BOOL8, C_POINTER, C_POINTER}, b3TreeStats)
public function b3DynamicTree_BoxCast(object tree, object input, atom maskBits, atom requireAllBits, atom callback, atom context)
	return c_func(b3DynamicTree_BoxCast_, {structs_(tree, 1), structs_(input, 3), maskBits, requireAllBits, callback, context})
end function

constant b3DynamicTree_GetHeight_ = define_c_func(lib_, "b3DynamicTree_GetHeight", {{b3DynamicTree}}, C_INT)
public function b3DynamicTree_GetHeight(object tree)
	return c_func(b3DynamicTree_GetHeight_, {structs_(tree, 1)})
end function

constant b3DynamicTree_GetAreaRatio_ = define_c_func(lib_, "b3DynamicTree_GetAreaRatio", {{b3DynamicTree}}, C_FLOAT)
public function b3DynamicTree_GetAreaRatio(object tree)
	return c_func(b3DynamicTree_GetAreaRatio_, {structs_(tree, 1)})
end function

constant b3DynamicTree_GetRootBounds_ = define_c_func(lib_, "b3DynamicTree_GetRootBounds", {{b3DynamicTree}}, b3AABB)
public function b3DynamicTree_GetRootBounds(object tree)
	return c_func(b3DynamicTree_GetRootBounds_, {structs_(tree, 1)})
end function

constant b3DynamicTree_GetProxyCount_ = define_c_func(lib_, "b3DynamicTree_GetProxyCount", {{b3DynamicTree}}, C_INT)
public function b3DynamicTree_GetProxyCount(object tree)
	return c_func(b3DynamicTree_GetProxyCount_, {structs_(tree, 1)})
end function

constant b3DynamicTree_Rebuild_ = define_c_func(lib_, "b3DynamicTree_Rebuild", {C_POINTER, C_BOOL8}, C_INT)
public function b3DynamicTree_Rebuild(atom tree, atom fullBuild)
	return c_func(b3DynamicTree_Rebuild_, {tree, fullBuild})
end function

constant b3DynamicTree_GetByteCount_ = define_c_func(lib_, "b3DynamicTree_GetByteCount", {{b3DynamicTree}}, C_INT)
public function b3DynamicTree_GetByteCount(object tree)
	return c_func(b3DynamicTree_GetByteCount_, {structs_(tree, 1)})
end function

constant b3DynamicTree_Validate_ = define_c_proc(lib_, "b3DynamicTree_Validate", {{b3DynamicTree}})
public procedure b3DynamicTree_Validate(object tree)
	c_proc(b3DynamicTree_Validate_, {structs_(tree, 1)})
end procedure

constant b3DynamicTree_ValidateNoMoved_ = define_c_proc(lib_, "b3DynamicTree_ValidateNoMoved", {{b3DynamicTree}})
public procedure b3DynamicTree_ValidateNoMoved(object tree)
	c_proc(b3DynamicTree_ValidateNoMoved_, {structs_(tree, 1)})
end procedure

constant b3DynamicTree_Save_ = define_c_proc(lib_, "b3DynamicTree_Save", {{b3DynamicTree}, C_STRING})
public procedure b3DynamicTree_Save(object tree, object fileName)
	c_proc(b3DynamicTree_Save_, {structs_(tree, 1), fileName})
end procedure

constant b3DynamicTree_Load_ = define_c_func(lib_, "b3DynamicTree_Load", {C_STRING, C_FLOAT}, b3DynamicTree)
public function b3DynamicTree_Load(object fileName, atom scale)
	return c_func(b3DynamicTree_Load_, {fileName, scale})
end function

constant b3CreateCylinder_ = define_c_func(lib_, "b3CreateCylinder", {C_FLOAT, C_FLOAT, C_FLOAT, C_INT}, C_POINTER)
public function b3CreateCylinder(atom height, atom radius, atom yOffset, atom sides)
	return c_func(b3CreateCylinder_, {height, radius, yOffset, sides})
end function

constant b3CreateCone_ = define_c_func(lib_, "b3CreateCone", {C_FLOAT, C_FLOAT, C_FLOAT, C_INT}, C_POINTER)
public function b3CreateCone(atom height, atom radius1, atom radius2, atom slices)
	return c_func(b3CreateCone_, {height, radius1, radius2, slices})
end function

constant b3CreateRock_ = define_c_func(lib_, "b3CreateRock", {C_FLOAT}, C_POINTER)
public function b3CreateRock(atom radius)
	return c_func(b3CreateRock_, {radius})
end function

constant b3CreateComplexHull_ = define_c_func(lib_, "b3CreateComplexHull", {C_FLOAT}, C_POINTER)
public function b3CreateComplexHull(atom radius)
	return c_func(b3CreateComplexHull_, {radius})
end function

constant b3CreateHull_ = define_c_func(lib_, "b3CreateHull", {{b3Vec3}, C_INT, C_INT}, C_POINTER)
public function b3CreateHull(object points, atom pointCount, atom maxVertexCount)
	return c_func(b3CreateHull_, {structs_(points, 1), pointCount, maxVertexCount})
end function

constant b3CloneHull_ = define_c_func(lib_, "b3CloneHull", {C_POINTER}, C_POINTER)
public function b3CloneHull(atom hull)
	return c_func(b3CloneHull_, {hull})
end function

constant b3CloneAndTransformHull_ = define_c_func(lib_, "b3CloneAndTransformHull", {C_POINTER, b3Transform, b3Vec3}, C_POINTER)
public function b3CloneAndTransformHull(atom original, sequence transform, sequence scale)
	return c_func(b3CloneAndTransformHull_, {original, transform, scale})
end function

constant b3DestroyHull_ = define_c_proc(lib_, "b3DestroyHull", {C_POINTER})
public procedure b3DestroyHull(atom hull)
	c_proc(b3DestroyHull_, {hull})
end procedure

constant b3ScaleBox_ = define_c_proc(lib_, "b3ScaleBox", {C_POINTER, C_POINTER, b3Vec3, C_FLOAT})
public procedure b3ScaleBox(atom halfWidths, atom transform, sequence postScale, atom minHalfWidth)
	c_proc(b3ScaleBox_, {halfWidths, transform, postScale, minHalfWidth})
end procedure

constant b3CreateGridMesh_ = define_c_func(lib_, "b3CreateGridMesh", {C_INT, C_INT, C_FLOAT, C_INT, C_BOOL8}, C_POINTER)
public function b3CreateGridMesh(atom xCount, atom zCount, atom cellWidth, atom materialCount, atom identifyEdges)
	return c_func(b3CreateGridMesh_, {xCount, zCount, cellWidth, materialCount, identifyEdges})
end function

constant b3CreateWaveMesh_ = define_c_func(lib_, "b3CreateWaveMesh", {C_INT, C_INT, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT}, C_POINTER)
public function b3CreateWaveMesh(atom xCount, atom zCount, atom cellWidth, atom amplitude, atom rowFrequency, atom columnFrequency)
	return c_func(b3CreateWaveMesh_, {xCount, zCount, cellWidth, amplitude, rowFrequency, columnFrequency})
end function

constant b3CreateTorusMesh_ = define_c_func(lib_, "b3CreateTorusMesh", {C_INT, C_INT, C_FLOAT, C_FLOAT}, C_POINTER)
public function b3CreateTorusMesh(atom radialResolution, atom tubularResolution, atom radius, atom thickness)
	return c_func(b3CreateTorusMesh_, {radialResolution, tubularResolution, radius, thickness})
end function

constant b3CreateBoxMesh_ = define_c_func(lib_, "b3CreateBoxMesh", {b3Vec3, b3Vec3, C_BOOL8}, C_POINTER)
public function b3CreateBoxMesh(sequence center, sequence extent, atom identifyEdges)
	return c_func(b3CreateBoxMesh_, {center, extent, identifyEdges})
end function

constant b3CreateHollowBoxMesh_ = define_c_func(lib_, "b3CreateHollowBoxMesh", {b3Vec3, b3Vec3}, C_POINTER)
public function b3CreateHollowBoxMesh(sequence center, sequence extent)
	return c_func(b3CreateHollowBoxMesh_, {center, extent})
end function

constant b3CreatePlatformMesh_ = define_c_func(lib_, "b3CreatePlatformMesh", {b3Vec3, C_FLOAT, C_FLOAT, C_FLOAT}, C_POINTER)
public function b3CreatePlatformMesh(sequence center, atom height, atom topWidth, atom bottomWidth)
	return c_func(b3CreatePlatformMesh_, {center, height, topWidth, bottomWidth})
end function

constant b3CreateMesh_ = define_c_func(lib_, "b3CreateMesh", {{b3MeshDef}, C_POINTER, C_INT}, C_POINTER)
public function b3CreateMesh(object def, atom degenerateTriangleIndices, atom degenerateCapacity)
	return c_func(b3CreateMesh_, {structs_(def, 1), degenerateTriangleIndices, degenerateCapacity})
end function

constant b3DestroyMesh_ = define_c_proc(lib_, "b3DestroyMesh", {C_POINTER})
public procedure b3DestroyMesh(atom mesh)
	c_proc(b3DestroyMesh_, {mesh})
end procedure

constant b3GetHeight_ = define_c_func(lib_, "b3GetHeight", {C_POINTER}, C_INT)
public function b3GetHeight(atom mesh)
	return c_func(b3GetHeight_, {mesh})
end function

constant b3CreateHeightField_ = define_c_func(lib_, "b3CreateHeightField", {{b3HeightFieldDef}}, C_POINTER)
public function b3CreateHeightField(object data)
	return c_func(b3CreateHeightField_, {structs_(data, 1)})
end function

constant b3CreateGrid_ = define_c_func(lib_, "b3CreateGrid", {C_INT, C_INT, b3Vec3, C_BOOL8}, C_POINTER)
public function b3CreateGrid(atom rowCount, atom columnCount, sequence scale, atom makeHoles)
	return c_func(b3CreateGrid_, {rowCount, columnCount, scale, makeHoles})
end function

constant b3CreateWave_ = define_c_func(lib_, "b3CreateWave", {C_INT, C_INT, b3Vec3, C_FLOAT, C_FLOAT, C_BOOL8}, C_POINTER)
public function b3CreateWave(atom rowCount, atom columnCount, sequence scale, atom rowFrequency, atom columnFrequency, atom makeHoles)
	return c_func(b3CreateWave_, {rowCount, columnCount, scale, rowFrequency, columnFrequency, makeHoles})
end function

constant b3DestroyHeightField_ = define_c_proc(lib_, "b3DestroyHeightField", {C_POINTER})
public procedure b3DestroyHeightField(atom heightField)
	c_proc(b3DestroyHeightField_, {heightField})
end procedure

constant b3DumpHeightData_ = define_c_proc(lib_, "b3DumpHeightData", {{b3HeightFieldDef}, C_STRING})
public procedure b3DumpHeightData(object data, object fileName)
	c_proc(b3DumpHeightData_, {structs_(data, 1), fileName})
end procedure

constant b3LoadHeightField_ = define_c_func(lib_, "b3LoadHeightField", {C_STRING}, C_POINTER)
public function b3LoadHeightField(object fileName)
	return c_func(b3LoadHeightField_, {fileName})
end function

constant b3QueryCompound_ = define_c_proc(lib_, "b3QueryCompound", {C_POINTER, b3AABB, C_POINTER, C_POINTER})
public procedure b3QueryCompound(atom compound, sequence aabb, atom fcn, atom context)
	c_proc(b3QueryCompound_, {compound, aabb, fcn, context})
end procedure

constant b3GetCompoundCapsule_ = define_c_func(lib_, "b3GetCompoundCapsule", {C_POINTER, C_INT}, b3CompoundCapsule)
public function b3GetCompoundCapsule(atom compound, atom index)
	return c_func(b3GetCompoundCapsule_, {compound, index})
end function

constant b3GetCompoundHull_ = define_c_func(lib_, "b3GetCompoundHull", {C_POINTER, C_INT}, b3CompoundHull)
public function b3GetCompoundHull(atom compound, atom index)
	return c_func(b3GetCompoundHull_, {compound, index})
end function

constant b3GetCompoundMesh_ = define_c_func(lib_, "b3GetCompoundMesh", {C_POINTER, C_INT}, b3CompoundMesh)
public function b3GetCompoundMesh(atom compound, atom index)
	return c_func(b3GetCompoundMesh_, {compound, index})
end function

constant b3GetCompoundSphere_ = define_c_func(lib_, "b3GetCompoundSphere", {C_POINTER, C_INT}, b3CompoundSphere)
public function b3GetCompoundSphere(atom compound, atom index)
	return c_func(b3GetCompoundSphere_, {compound, index})
end function

constant b3GetCompoundMaterials_ = define_c_func(lib_, "b3GetCompoundMaterials", {C_POINTER}, C_POINTER)
public function b3GetCompoundMaterials(atom compound)
	return c_func(b3GetCompoundMaterials_, {compound})
end function

constant b3CreateCompound_ = define_c_func(lib_, "b3CreateCompound", {{b3CompoundDef}}, C_POINTER)
public function b3CreateCompound(object def)
	return c_func(b3CreateCompound_, {structs_(def, 1)})
end function

constant b3DestroyCompound_ = define_c_proc(lib_, "b3DestroyCompound", {C_POINTER})
public procedure b3DestroyCompound(atom compound)
	c_proc(b3DestroyCompound_, {compound})
end procedure

constant b3ValidateCompound_ = define_c_func(lib_, "b3ValidateCompound", {C_STRING, C_INT}, C_POINTER)
public function b3ValidateCompound(object bytes, atom byteCount)
	return c_func(b3ValidateCompound_, {bytes, byteCount})
end function

constant b3ComputeSphereMass_ = define_c_func(lib_, "b3ComputeSphereMass", {{b3Sphere}, C_FLOAT}, b3MassData)
public function b3ComputeSphereMass(object shape, atom density)
	return c_func(b3ComputeSphereMass_, {structs_(shape, 2), density})
end function

constant b3ComputeCapsuleMass_ = define_c_func(lib_, "b3ComputeCapsuleMass", {{b3Capsule}, C_FLOAT}, b3MassData)
public function b3ComputeCapsuleMass(object shape, atom density)
	return c_func(b3ComputeCapsuleMass_, {structs_(shape, 2), density})
end function

constant b3ComputeHullMass_ = define_c_func(lib_, "b3ComputeHullMass", {C_POINTER, C_FLOAT}, b3MassData)
public function b3ComputeHullMass(atom shape, atom density)
	return c_func(b3ComputeHullMass_, {shape, density})
end function

constant b3ComputeSphereAABB_ = define_c_func(lib_, "b3ComputeSphereAABB", {{b3Sphere}, b3Transform}, b3AABB)
public function b3ComputeSphereAABB(object shape, sequence transform)
	return c_func(b3ComputeSphereAABB_, {structs_(shape, 2), transform})
end function

constant b3ComputeCapsuleAABB_ = define_c_func(lib_, "b3ComputeCapsuleAABB", {{b3Capsule}, b3Transform}, b3AABB)
public function b3ComputeCapsuleAABB(object shape, sequence transform)
	return c_func(b3ComputeCapsuleAABB_, {structs_(shape, 2), transform})
end function

constant b3ComputeHullAABB_ = define_c_func(lib_, "b3ComputeHullAABB", {C_POINTER, b3Transform}, b3AABB)
public function b3ComputeHullAABB(atom shape, sequence transform)
	return c_func(b3ComputeHullAABB_, {shape, transform})
end function

constant b3ComputeMeshAABB_ = define_c_func(lib_, "b3ComputeMeshAABB", {C_POINTER, b3Transform, b3Vec3}, b3AABB)
public function b3ComputeMeshAABB(atom shape, sequence transform, sequence scale)
	return c_func(b3ComputeMeshAABB_, {shape, transform, scale})
end function

constant b3ComputeHeightFieldAABB_ = define_c_func(lib_, "b3ComputeHeightFieldAABB", {C_POINTER, b3Transform}, b3AABB)
public function b3ComputeHeightFieldAABB(atom shape, sequence transform)
	return c_func(b3ComputeHeightFieldAABB_, {shape, transform})
end function

constant b3ComputeCompoundAABB_ = define_c_func(lib_, "b3ComputeCompoundAABB", {C_POINTER, b3Transform}, b3AABB)
public function b3ComputeCompoundAABB(atom shape, sequence transform)
	return c_func(b3ComputeCompoundAABB_, {shape, transform})
end function

constant b3IsValidRay_ = define_c_func(lib_, "b3IsValidRay", {{b3RayCastInput}}, C_BOOL8)
public function b3IsValidRay(object input)
	return c_func(b3IsValidRay_, {structs_(input, 2)})
end function

constant b3OverlapCapsule_ = define_c_func(lib_, "b3OverlapCapsule", {{b3Capsule}, b3Transform, {b3ShapeProxy}}, C_BOOL8)
public function b3OverlapCapsule(object shape, sequence shapeTransform, object proxy)
	return c_func(b3OverlapCapsule_, {structs_(shape, 2), shapeTransform, structs_(proxy, 1)})
end function

constant b3OverlapCompound_ = define_c_func(lib_, "b3OverlapCompound", {C_POINTER, b3Transform, {b3ShapeProxy}}, C_BOOL8)
public function b3OverlapCompound(atom shape, sequence shapeTransform, object proxy)
	return c_func(b3OverlapCompound_, {shape, shapeTransform, structs_(proxy, 1)})
end function

constant b3OverlapHeightField_ = define_c_func(lib_, "b3OverlapHeightField", {C_POINTER, b3Transform, {b3ShapeProxy}}, C_BOOL8)
public function b3OverlapHeightField(atom shape, sequence shapeTransform, object proxy)
	return c_func(b3OverlapHeightField_, {shape, shapeTransform, structs_(proxy, 1)})
end function

constant b3OverlapHull_ = define_c_func(lib_, "b3OverlapHull", {C_POINTER, b3Transform, {b3ShapeProxy}}, C_BOOL8)
public function b3OverlapHull(atom shape, sequence shapeTransform, object proxy)
	return c_func(b3OverlapHull_, {shape, shapeTransform, structs_(proxy, 1)})
end function

constant b3OverlapMesh_ = define_c_func(lib_, "b3OverlapMesh", {{b3Mesh}, b3Transform, {b3ShapeProxy}}, C_BOOL8)
public function b3OverlapMesh(object shape, sequence shapeTransform, object proxy)
	return c_func(b3OverlapMesh_, {structs_(shape, 1), shapeTransform, structs_(proxy, 1)})
end function

constant b3OverlapSphere_ = define_c_func(lib_, "b3OverlapSphere", {{b3Sphere}, b3Transform, {b3ShapeProxy}}, C_BOOL8)
public function b3OverlapSphere(object shape, sequence shapeTransform, object proxy)
	return c_func(b3OverlapSphere_, {structs_(shape, 2), shapeTransform, structs_(proxy, 1)})
end function

constant b3RayCastSphere_ = define_c_func(lib_, "b3RayCastSphere", {{b3Sphere}, {b3RayCastInput}}, b3CastOutput)
public function b3RayCastSphere(object shape, object input)
	return c_func(b3RayCastSphere_, {structs_(shape, 2), structs_(input, 2)})
end function

constant b3RayCastHollowSphere_ = define_c_func(lib_, "b3RayCastHollowSphere", {{b3Sphere}, {b3RayCastInput}}, b3CastOutput)
public function b3RayCastHollowSphere(object shape, object input)
	return c_func(b3RayCastHollowSphere_, {structs_(shape, 2), structs_(input, 2)})
end function

constant b3RayCastCapsule_ = define_c_func(lib_, "b3RayCastCapsule", {{b3Capsule}, {b3RayCastInput}}, b3CastOutput)
public function b3RayCastCapsule(object shape, object input)
	return c_func(b3RayCastCapsule_, {structs_(shape, 2), structs_(input, 2)})
end function

constant b3RayCastCompound_ = define_c_func(lib_, "b3RayCastCompound", {C_POINTER, {b3RayCastInput}}, b3CastOutput)
public function b3RayCastCompound(atom shape, object input)
	return c_func(b3RayCastCompound_, {shape, structs_(input, 2)})
end function

constant b3RayCastHull_ = define_c_func(lib_, "b3RayCastHull", {C_POINTER, {b3RayCastInput}}, b3CastOutput)
public function b3RayCastHull(atom shape, object input)
	return c_func(b3RayCastHull_, {shape, structs_(input, 2)})
end function

constant b3RayCastMesh_ = define_c_func(lib_, "b3RayCastMesh", {{b3Mesh}, {b3RayCastInput}}, b3CastOutput)
public function b3RayCastMesh(object shape, object input)
	return c_func(b3RayCastMesh_, {structs_(shape, 1), structs_(input, 2)})
end function

constant b3RayCastHeightField_ = define_c_func(lib_, "b3RayCastHeightField", {C_POINTER, {b3RayCastInput}}, b3CastOutput)
public function b3RayCastHeightField(atom shape, object input)
	return c_func(b3RayCastHeightField_, {shape, structs_(input, 2)})
end function

constant b3ShapeCastSphere_ = define_c_func(lib_, "b3ShapeCastSphere", {{b3Sphere}, {b3ShapeCastInput}}, b3CastOutput)
public function b3ShapeCastSphere(object shape, object input)
	return c_func(b3ShapeCastSphere_, {structs_(shape, 2), structs_(input, 2)})
end function

constant b3ShapeCastCapsule_ = define_c_func(lib_, "b3ShapeCastCapsule", {{b3Capsule}, {b3ShapeCastInput}}, b3CastOutput)
public function b3ShapeCastCapsule(object shape, object input)
	return c_func(b3ShapeCastCapsule_, {structs_(shape, 2), structs_(input, 2)})
end function

constant b3ShapeCastCompound_ = define_c_func(lib_, "b3ShapeCastCompound", {C_POINTER, {b3ShapeCastInput}}, b3CastOutput)
public function b3ShapeCastCompound(atom shape, object input)
	return c_func(b3ShapeCastCompound_, {shape, structs_(input, 2)})
end function

constant b3ShapeCastHull_ = define_c_func(lib_, "b3ShapeCastHull", {C_POINTER, {b3ShapeCastInput}}, b3CastOutput)
public function b3ShapeCastHull(atom shape, object input)
	return c_func(b3ShapeCastHull_, {shape, structs_(input, 2)})
end function

constant b3ShapeCastMesh_ = define_c_func(lib_, "b3ShapeCastMesh", {{b3Mesh}, {b3ShapeCastInput}}, b3CastOutput)
public function b3ShapeCastMesh(object shape, object input)
	return c_func(b3ShapeCastMesh_, {structs_(shape, 1), structs_(input, 2)})
end function

constant b3ShapeCastHeightField_ = define_c_func(lib_, "b3ShapeCastHeightField", {C_POINTER, {b3ShapeCastInput}}, b3CastOutput)
public function b3ShapeCastHeightField(atom shape, object input)
	return c_func(b3ShapeCastHeightField_, {shape, structs_(input, 2)})
end function

constant b3QueryMesh_ = define_c_proc(lib_, "b3QueryMesh", {{b3Mesh}, b3AABB, C_POINTER, C_POINTER})
public procedure b3QueryMesh(object mesh, sequence bounds, atom fcn, atom context)
	c_proc(b3QueryMesh_, {structs_(mesh, 1), bounds, fcn, context})
end procedure

constant b3QueryHeightField_ = define_c_proc(lib_, "b3QueryHeightField", {C_POINTER, b3AABB, C_POINTER, C_POINTER})
public procedure b3QueryHeightField(atom heightField, sequence bounds, atom fcn, atom context)
	c_proc(b3QueryHeightField_, {heightField, bounds, fcn, context})
end procedure

constant b3ShapeDistance_ = define_c_func(lib_, "b3ShapeDistance", {{b3DistanceInput}, C_POINTER, C_POINTER, C_INT}, b3DistanceOutput)
public function b3ShapeDistance(object input, atom cache, atom simplexes, atom simplexCapacity)
	return c_func(b3ShapeDistance_, {structs_(input, 2), cache, simplexes, simplexCapacity})
end function

constant b3ShapeCast_ = define_c_func(lib_, "b3ShapeCast", {{b3ShapeCastPairInput}}, b3CastOutput)
public function b3ShapeCast(object input)
	return c_func(b3ShapeCast_, {structs_(input, 2)})
end function

constant b3GetSweepTransform_ = define_c_func(lib_, "b3GetSweepTransform", {{b3Sweep}, C_FLOAT}, b3Transform)
public function b3GetSweepTransform(object sweep, atom time_)
	return c_func(b3GetSweepTransform_, {structs_(sweep, 2), time_})
end function

constant b3TimeOfImpact_ = define_c_func(lib_, "b3TimeOfImpact", {{b3TOIInput}}, b3TOIOutput)
public function b3TimeOfImpact(object input)
	return c_func(b3TimeOfImpact_, {structs_(input, 2)})
end function

constant b3CollideSpheres_ = define_c_proc(lib_, "b3CollideSpheres", {C_POINTER, C_INT, {b3Sphere}, {b3Sphere}, b3Transform})
public procedure b3CollideSpheres(atom manifold, atom capacity, object sphereA, object sphereB, sequence transformBtoA)
	c_proc(b3CollideSpheres_, {manifold, capacity, structs_(sphereA, 2), structs_(sphereB, 2), transformBtoA})
end procedure

constant b3CollideCapsuleAndSphere_ = define_c_proc(lib_, "b3CollideCapsuleAndSphere", {C_POINTER, C_INT, {b3Capsule}, {b3Sphere}, b3Transform})
public procedure b3CollideCapsuleAndSphere(atom manifold, atom capacity, object capsuleA, object sphereB, sequence transformBtoA)
	c_proc(b3CollideCapsuleAndSphere_, {manifold, capacity, structs_(capsuleA, 2), structs_(sphereB, 2), transformBtoA})
end procedure

constant b3CollideHullAndSphere_ = define_c_proc(lib_, "b3CollideHullAndSphere", {C_POINTER, C_INT, C_POINTER, {b3Sphere}, b3Transform, C_POINTER})
public procedure b3CollideHullAndSphere(atom manifold, atom capacity, atom hullA, object sphereB, sequence transformBtoA, atom cache)
	c_proc(b3CollideHullAndSphere_, {manifold, capacity, hullA, structs_(sphereB, 2), transformBtoA, cache})
end procedure

constant b3CollideCapsules_ = define_c_proc(lib_, "b3CollideCapsules", {C_POINTER, C_INT, {b3Capsule}, {b3Capsule}, b3Transform})
public procedure b3CollideCapsules(atom manifold, atom capacity, object capsuleA, object capsuleB, sequence transformBtoA)
	c_proc(b3CollideCapsules_, {manifold, capacity, structs_(capsuleA, 2), structs_(capsuleB, 2), transformBtoA})
end procedure

constant b3CollideHullAndCapsule_ = define_c_proc(lib_, "b3CollideHullAndCapsule", {C_POINTER, C_INT, C_POINTER, {b3Capsule}, b3Transform, C_POINTER})
public procedure b3CollideHullAndCapsule(atom manifold, atom capacity, atom hullA, object capsuleB, sequence transformBtoA, atom cache)
	c_proc(b3CollideHullAndCapsule_, {manifold, capacity, hullA, structs_(capsuleB, 2), transformBtoA, cache})
end procedure

constant b3CollideHulls_ = define_c_proc(lib_, "b3CollideHulls", {C_POINTER, C_INT, C_POINTER, C_POINTER, b3Transform, C_POINTER})
public procedure b3CollideHulls(atom manifold, atom capacity, atom hullA, atom hullB, sequence transformBtoA, atom cache)
	c_proc(b3CollideHulls_, {manifold, capacity, hullA, hullB, transformBtoA, cache})
end procedure

constant b3CollideTriangleAndCapsule_ = define_c_proc(lib_, "b3CollideTriangleAndCapsule", {C_POINTER, C_INT, {b3Vec3}, {b3Capsule}, C_POINTER})
public procedure b3CollideTriangleAndCapsule(atom manifold, atom capacity, object triangleA, object capsuleB, atom cache)
	c_proc(b3CollideTriangleAndCapsule_, {manifold, capacity, structs_(triangleA, 1), structs_(capsuleB, 2), cache})
end procedure

constant b3CollideTriangleAndHull_ = define_c_proc(lib_, "b3CollideTriangleAndHull", {C_POINTER, C_INT, b3Vec3, b3Vec3, b3Vec3, C_POINTER, C_POINTER, C_BOOL8})
public procedure b3CollideTriangleAndHull(atom manifold, atom capacity, sequence v1, sequence v2, sequence v3, atom hullB, atom cache, atom enableSpeculative)
	c_proc(b3CollideTriangleAndHull_, {manifold, capacity, v1, v2, v3, hullB, cache, enableSpeculative})
end procedure

constant b3CollideTriangleAndSphere_ = define_c_proc(lib_, "b3CollideTriangleAndSphere", {C_POINTER, C_INT, {b3Vec3}, {b3Sphere}})
public procedure b3CollideTriangleAndSphere(atom manifold, atom capacity, object triangleA, object sphereB)
	c_proc(b3CollideTriangleAndSphere_, {manifold, capacity, structs_(triangleA, 1), structs_(sphereB, 2)})
end procedure

constant b3CollideMeshAndHull_ = define_c_func(lib_, "b3CollideMeshAndHull", {C_POINTER, C_INT, {b3Mesh}, C_POINTER, b3Transform, C_BOOL8, C_BOOL8}, C_INT)
public function b3CollideMeshAndHull(atom manifolds, atom capacity, object mesh, atom hull, sequence transformBtoA, atom enableSpeculative, atom handleGhosts)
	return c_func(b3CollideMeshAndHull_, {manifolds, capacity, structs_(mesh, 1), hull, transformBtoA, enableSpeculative, handleGhosts})
end function

constant b3CollideMeshAndSphere_ = define_c_func(lib_, "b3CollideMeshAndSphere", {C_POINTER, C_INT, {b3Mesh}, {b3Sphere}, b3Transform, C_BOOL8, C_BOOL8}, C_INT)
public function b3CollideMeshAndSphere(atom manifolds, atom capacity, object mesh, object sphere, sequence transformBtoA, atom enableSpeculative, atom handleGhosts)
	return c_func(b3CollideMeshAndSphere_, {manifolds, capacity, structs_(mesh, 1), structs_(sphere, 2), transformBtoA, enableSpeculative, handleGhosts})
end function

constant b3Hull2D_ = define_c_func(lib_, "b3Hull2D", {C_POINTER, C_INT, C_POINTER, C_INT}, C_INT)
public function b3Hull2D(atom pts, atom count, atom hull, atom flags)
	return c_func(b3Hull2D_, {pts, count, hull, flags})
end function

constant b3SimplifyHull2D_ = define_c_func(lib_, "b3SimplifyHull2D", {C_POINTER, C_INT, C_INT}, C_INT)
public function b3SimplifyHull2D(atom hull, atom count, atom target)
	return c_func(b3SimplifyHull2D_, {hull, count, target})
end function

constant b3SolvePlanes_ = define_c_func(lib_, "b3SolvePlanes", {b3Vec3, C_POINTER, C_INT}, b3PlaneSolverResult)
public function b3SolvePlanes(sequence targetDelta, atom planes, atom count)
	return c_func(b3SolvePlanes_, {targetDelta, planes, count})
end function

constant b3ClipVector_ = define_c_func(lib_, "b3ClipVector", {b3Vec3, {b3CollisionPlane}, C_INT}, b3Vec3)
public function b3ClipVector(sequence vector, object planes, atom count)
	return c_func(b3ClipVector_, {vector, structs_(planes, 3), count})
end function

constant b3CreateWorld_ = define_c_func(lib_, "b3CreateWorld", {{b3WorldDef}}, b3WorldId)
public function b3CreateWorld(object def)
	return c_func(b3CreateWorld_, {structs_(def, 2)})
end function

constant b3DestroyWorld_ = define_c_proc(lib_, "b3DestroyWorld", {b3WorldId})
public procedure b3DestroyWorld(sequence worldId)
	c_proc(b3DestroyWorld_, {worldId})
end procedure

constant b3GetWorldCount_ = define_c_func(lib_, "b3GetWorldCount", {}, C_INT)
public function b3GetWorldCount()
	return c_func(b3GetWorldCount_, {})
end function

constant b3GetMaxWorldCount_ = define_c_func(lib_, "b3GetMaxWorldCount", {}, C_INT)
public function b3GetMaxWorldCount()
	return c_func(b3GetMaxWorldCount_, {})
end function

constant b3World_IsValid_ = define_c_func(lib_, "b3World_IsValid", {b3WorldId}, C_BOOL8)
public function b3World_IsValid(sequence id)
	return c_func(b3World_IsValid_, {id})
end function

constant b3World_Step_ = define_c_proc(lib_, "b3World_Step", {b3WorldId, C_FLOAT, C_INT})
public procedure b3World_Step(sequence worldId, atom timeStep, atom subStepCount)
	c_proc(b3World_Step_, {worldId, timeStep, subStepCount})
end procedure

constant b3World_BeginStep_ = define_c_func(lib_, "b3World_BeginStep", {b3WorldId, C_FLOAT, C_INT}, b3TaskBatch)
public function b3World_BeginStep(sequence worldId, atom timeStep, atom subStepCount)
	return c_func(b3World_BeginStep_, {worldId, timeStep, subStepCount})
end function

constant b3World_ContinueStep_ = define_c_func(lib_, "b3World_ContinueStep", {b3WorldId}, b3TaskBatch)
public function b3World_ContinueStep(sequence worldId)
	return c_func(b3World_ContinueStep_, {worldId})
end function

constant b3World_Draw_ = define_c_proc(lib_, "b3World_Draw", {b3WorldId, C_POINTER, C_UINT64})
public procedure b3World_Draw(sequence worldId, atom draw, atom maskBits)
	c_proc(b3World_Draw_, {worldId, draw, maskBits})
end procedure

constant b3World_GetBounds_ = define_c_func(lib_, "b3World_GetBounds", {b3WorldId}, b3AABB)
public function b3World_GetBounds(sequence worldId)
	return c_func(b3World_GetBounds_, {worldId})
end function

constant b3World_GetBodyEvents_ = define_c_func(lib_, "b3World_GetBodyEvents", {b3WorldId}, b3BodyEvents)
public function b3World_GetBodyEvents(sequence worldId)
	return c_func(b3World_GetBodyEvents_, {worldId})
end function

constant b3World_GetSensorEvents_ = define_c_func(lib_, "b3World_GetSensorEvents", {b3WorldId}, b3SensorEvents)
public function b3World_GetSensorEvents(sequence worldId)
	return c_func(b3World_GetSensorEvents_, {worldId})
end function

constant b3World_GetContactEvents_ = define_c_func(lib_, "b3World_GetContactEvents", {b3WorldId}, b3ContactEvents)
public function b3World_GetContactEvents(sequence worldId)
	return c_func(b3World_GetContactEvents_, {worldId})
end function

constant b3World_GetJointEvents_ = define_c_func(lib_, "b3World_GetJointEvents", {b3WorldId}, b3JointEvents)
public function b3World_GetJointEvents(sequence worldId)
	return c_func(b3World_GetJointEvents_, {worldId})
end function

constant b3World_OverlapAABB_ = define_c_func(lib_, "b3World_OverlapAABB", {b3WorldId, b3AABB, b3QueryFilter, C_POINTER, C_POINTER}, b3TreeStats)
public function b3World_OverlapAABB(sequence worldId, sequence aabb, sequence filter, atom fcn, atom context)
	return c_func(b3World_OverlapAABB_, {worldId, aabb, filter, fcn, context})
end function

constant b3World_OverlapShape_ = define_c_func(lib_, "b3World_OverlapShape", {b3WorldId, b3Vec3, {b3ShapeProxy}, b3QueryFilter, C_POINTER, C_POINTER}, b3TreeStats)
public function b3World_OverlapShape(sequence worldId, sequence origin, object proxy, sequence filter, atom fcn, atom context)
	return c_func(b3World_OverlapShape_, {worldId, origin, structs_(proxy, 1), filter, fcn, context})
end function

constant b3World_CastRay_ = define_c_func(lib_, "b3World_CastRay", {b3WorldId, b3Vec3, b3Vec3, b3QueryFilter, C_POINTER, C_POINTER}, b3TreeStats)
public function b3World_CastRay(sequence worldId, sequence origin, sequence translation, sequence filter, atom fcn, atom context)
	return c_func(b3World_CastRay_, {worldId, origin, translation, filter, fcn, context})
end function

constant b3World_CastRayClosest_ = define_c_func(lib_, "b3World_CastRayClosest", {b3WorldId, b3Vec3, b3Vec3, b3QueryFilter}, b3RayResult)
public function b3World_CastRayClosest(sequence worldId, sequence origin, sequence translation, sequence filter)
	return c_func(b3World_CastRayClosest_, {worldId, origin, translation, filter})
end function

constant b3World_CastShape_ = define_c_func(lib_, "b3World_CastShape", {b3WorldId, b3Vec3, {b3ShapeProxy}, b3Vec3, b3QueryFilter, C_POINTER, C_POINTER}, b3TreeStats)
public function b3World_CastShape(sequence worldId, sequence origin, object proxy, sequence translation, sequence filter, atom fcn, atom context)
	return c_func(b3World_CastShape_, {worldId, origin, structs_(proxy, 1), translation, filter, fcn, context})
end function

constant b3World_OverlapAABB_Static_ = define_c_func(lib_, "b3World_OverlapAABB_Static", {b3WorldId, b3AABB, b3QueryFilter, C_POINTER, C_POINTER}, b3TreeStats)
public function b3World_OverlapAABB_Static(sequence worldId, sequence aabb, sequence filter, atom fcn, atom context)
	return c_func(b3World_OverlapAABB_Static_, {worldId, aabb, filter, fcn, context})
end function

constant b3World_OverlapShape_Static_ = define_c_func(lib_, "b3World_OverlapShape_Static", {b3WorldId, b3Vec3, {b3ShapeProxy}, b3QueryFilter, C_POINTER, C_POINTER}, b3TreeStats)
public function b3World_OverlapShape_Static(sequence worldId, sequence origin, object proxy, sequence filter, atom fcn, atom context)
	return c_func(b3World_OverlapShape_Static_, {worldId, origin, structs_(proxy, 1), filter, fcn, context})
end function

constant b3World_CastRay_Static_ = define_c_func(lib_, "b3World_CastRay_Static", {b3WorldId, b3Vec3, b3Vec3, b3QueryFilter, C_POINTER, C_POINTER}, b3TreeStats)
public function b3World_CastRay_Static(sequence worldId, sequence origin, sequence translation, sequence filter, atom fcn, atom context)
	return c_func(b3World_CastRay_Static_, {worldId, origin, translation, filter, fcn, context})
end function

constant b3World_CastShape_Static_ = define_c_func(lib_, "b3World_CastShape_Static", {b3WorldId, b3Vec3, {b3ShapeProxy}, b3Vec3, b3QueryFilter, C_POINTER, C_POINTER}, b3TreeStats)
public function b3World_CastShape_Static(sequence worldId, sequence origin, object proxy, sequence translation, sequence filter, atom fcn, atom context)
	return c_func(b3World_CastShape_Static_, {worldId, origin, structs_(proxy, 1), translation, filter, fcn, context})
end function

constant b3World_CastMover_ = define_c_func(lib_, "b3World_CastMover", {b3WorldId, b3Vec3, {b3Capsule}, b3Vec3, b3QueryFilter, C_POINTER, C_POINTER}, C_FLOAT)
public function b3World_CastMover(sequence worldId, sequence origin, object mover, sequence translation, sequence filter, atom fcn, atom context)
	return c_func(b3World_CastMover_, {worldId, origin, structs_(mover, 2), translation, filter, fcn, context})
end function

constant b3World_CollideMover_ = define_c_proc(lib_, "b3World_CollideMover", {b3WorldId, b3Vec3, {b3Capsule}, b3QueryFilter, C_POINTER, C_POINTER})
public procedure b3World_CollideMover(sequence worldId, sequence origin, object mover, sequence filter, atom fcn, atom context)
	c_proc(b3World_CollideMover_, {worldId, origin, structs_(mover, 2), filter, fcn, context})
end procedure

constant b3World_EnableSleeping_ = define_c_proc(lib_, "b3World_EnableSleeping", {b3WorldId, C_BOOL8})
public procedure b3World_EnableSleeping(sequence worldId, atom flag)
	c_proc(b3World_EnableSleeping_, {worldId, flag})
end procedure

constant b3World_IsSleepingEnabled_ = define_c_func(lib_, "b3World_IsSleepingEnabled", {b3WorldId}, C_BOOL8)
public function b3World_IsSleepingEnabled(sequence worldId)
	return c_func(b3World_IsSleepingEnabled_, {worldId})
end function

constant b3World_EnableContinuous_ = define_c_proc(lib_, "b3World_EnableContinuous", {b3WorldId, C_BOOL8})
public procedure b3World_EnableContinuous(sequence worldId, atom flag)
	c_proc(b3World_EnableContinuous_, {worldId, flag})
end procedure

constant b3World_IsContinuousEnabled_ = define_c_func(lib_, "b3World_IsContinuousEnabled", {b3WorldId}, C_BOOL8)
public function b3World_IsContinuousEnabled(sequence worldId)
	return c_func(b3World_IsContinuousEnabled_, {worldId})
end function

constant b3World_SetRestitutionThreshold_ = define_c_proc(lib_, "b3World_SetRestitutionThreshold", {b3WorldId, C_FLOAT})
public procedure b3World_SetRestitutionThreshold(sequence worldId, atom value)
	c_proc(b3World_SetRestitutionThreshold_, {worldId, value})
end procedure

constant b3World_GetRestitutionThreshold_ = define_c_func(lib_, "b3World_GetRestitutionThreshold", {b3WorldId}, C_FLOAT)
public function b3World_GetRestitutionThreshold(sequence worldId)
	return c_func(b3World_GetRestitutionThreshold_, {worldId})
end function

constant b3World_SetRestitutionIterations_ = define_c_proc(lib_, "b3World_SetRestitutionIterations", {b3WorldId, C_INT})
public procedure b3World_SetRestitutionIterations(sequence worldId, atom iterations)
	c_proc(b3World_SetRestitutionIterations_, {worldId, iterations})
end procedure

constant b3World_GetRestitutionIterations_ = define_c_func(lib_, "b3World_GetRestitutionIterations", {b3WorldId}, C_INT)
public function b3World_GetRestitutionIterations(sequence worldId)
	return c_func(b3World_GetRestitutionIterations_, {worldId})
end function

constant b3World_EnableRestitutionPropagation_ = define_c_proc(lib_, "b3World_EnableRestitutionPropagation", {b3WorldId, C_BOOL8})
public procedure b3World_EnableRestitutionPropagation(sequence worldId, atom flag)
	c_proc(b3World_EnableRestitutionPropagation_, {worldId, flag})
end procedure

constant b3World_IsRestitutionPropagationEnabled_ = define_c_func(lib_, "b3World_IsRestitutionPropagationEnabled", {b3WorldId}, C_BOOL8)
public function b3World_IsRestitutionPropagationEnabled(sequence worldId)
	return c_func(b3World_IsRestitutionPropagationEnabled_, {worldId})
end function

constant b3World_SetHitEventThreshold_ = define_c_proc(lib_, "b3World_SetHitEventThreshold", {b3WorldId, C_FLOAT})
public procedure b3World_SetHitEventThreshold(sequence worldId, atom value)
	c_proc(b3World_SetHitEventThreshold_, {worldId, value})
end procedure

constant b3World_GetHitEventThreshold_ = define_c_func(lib_, "b3World_GetHitEventThreshold", {b3WorldId}, C_FLOAT)
public function b3World_GetHitEventThreshold(sequence worldId)
	return c_func(b3World_GetHitEventThreshold_, {worldId})
end function

constant b3World_SetCustomFilterCallback_ = define_c_proc(lib_, "b3World_SetCustomFilterCallback", {b3WorldId, C_POINTER, C_POINTER})
public procedure b3World_SetCustomFilterCallback(sequence worldId, atom fcn, atom context)
	c_proc(b3World_SetCustomFilterCallback_, {worldId, fcn, context})
end procedure

constant b3World_SetPreSolveCallback_ = define_c_proc(lib_, "b3World_SetPreSolveCallback", {b3WorldId, C_POINTER, C_POINTER})
public procedure b3World_SetPreSolveCallback(sequence worldId, atom fcn, atom context)
	c_proc(b3World_SetPreSolveCallback_, {worldId, fcn, context})
end procedure

constant b3World_SetGravity_ = define_c_proc(lib_, "b3World_SetGravity", {b3WorldId, b3Vec3})
public procedure b3World_SetGravity(sequence worldId, sequence gravity)
	c_proc(b3World_SetGravity_, {worldId, gravity})
end procedure

constant b3World_GetGravity_ = define_c_func(lib_, "b3World_GetGravity", {b3WorldId}, b3Vec3)
public function b3World_GetGravity(sequence worldId)
	return c_func(b3World_GetGravity_, {worldId})
end function

constant b3World_Explode_ = define_c_proc(lib_, "b3World_Explode", {b3WorldId, {b3ExplosionDef}})
public procedure b3World_Explode(sequence worldId, object explosionDef)
	c_proc(b3World_Explode_, {worldId, structs_(explosionDef, 1)})
end procedure

constant b3World_SetContactTuning_ = define_c_proc(lib_, "b3World_SetContactTuning", {b3WorldId, C_FLOAT, C_FLOAT, C_FLOAT})
public procedure b3World_SetContactTuning(sequence worldId, atom hertz, atom dampingRatio, atom contactSpeed)
	c_proc(b3World_SetContactTuning_, {worldId, hertz, dampingRatio, contactSpeed})
end procedure

constant b3World_SetContactRecycleDistance_ = define_c_proc(lib_, "b3World_SetContactRecycleDistance", {b3WorldId, C_FLOAT})
public procedure b3World_SetContactRecycleDistance(sequence worldId, atom recycleDistance)
	c_proc(b3World_SetContactRecycleDistance_, {worldId, recycleDistance})
end procedure

constant b3World_GetContactRecycleDistance_ = define_c_func(lib_, "b3World_GetContactRecycleDistance", {b3WorldId}, C_FLOAT)
public function b3World_GetContactRecycleDistance(sequence worldId)
	return c_func(b3World_GetContactRecycleDistance_, {worldId})
end function

constant b3World_SetMaximumLinearSpeed_ = define_c_proc(lib_, "b3World_SetMaximumLinearSpeed", {b3WorldId, C_FLOAT})
public procedure b3World_SetMaximumLinearSpeed(sequence worldId, atom maximumLinearSpeed)
	c_proc(b3World_SetMaximumLinearSpeed_, {worldId, maximumLinearSpeed})
end procedure

constant b3World_GetMaximumLinearSpeed_ = define_c_func(lib_, "b3World_GetMaximumLinearSpeed", {b3WorldId}, C_FLOAT)
public function b3World_GetMaximumLinearSpeed(sequence worldId)
	return c_func(b3World_GetMaximumLinearSpeed_, {worldId})
end function

constant b3World_SetIsotropicInertiaTolerance_ = define_c_proc(lib_, "b3World_SetIsotropicInertiaTolerance", {b3WorldId, C_FLOAT})
public procedure b3World_SetIsotropicInertiaTolerance(sequence worldId, atom tolerance)
	c_proc(b3World_SetIsotropicInertiaTolerance_, {worldId, tolerance})
end procedure

constant b3World_GetIsotropicInertiaTolerance_ = define_c_func(lib_, "b3World_GetIsotropicInertiaTolerance", {b3WorldId}, C_FLOAT)
public function b3World_GetIsotropicInertiaTolerance(sequence worldId)
	return c_func(b3World_GetIsotropicInertiaTolerance_, {worldId})
end function

constant b3World_EnableWarmStarting_ = define_c_proc(lib_, "b3World_EnableWarmStarting", {b3WorldId, C_BOOL8})
public procedure b3World_EnableWarmStarting(sequence worldId, atom flag)
	c_proc(b3World_EnableWarmStarting_, {worldId, flag})
end procedure

constant b3World_IsWarmStartingEnabled_ = define_c_func(lib_, "b3World_IsWarmStartingEnabled", {b3WorldId}, C_BOOL8)
public function b3World_IsWarmStartingEnabled(sequence worldId)
	return c_func(b3World_IsWarmStartingEnabled_, {worldId})
end function

constant b3World_EnableSSE2Fallback_ = define_c_proc(lib_, "b3World_EnableSSE2Fallback", {b3WorldId, C_BOOL8})
public procedure b3World_EnableSSE2Fallback(sequence worldId, atom flag)
	c_proc(b3World_EnableSSE2Fallback_, {worldId, flag})
end procedure

constant b3World_GetAwakeBodyCount_ = define_c_func(lib_, "b3World_GetAwakeBodyCount", {b3WorldId}, C_INT)
public function b3World_GetAwakeBodyCount(sequence worldId)
	return c_func(b3World_GetAwakeBodyCount_, {worldId})
end function

constant b3World_GetProfile_ = define_c_func(lib_, "b3World_GetProfile", {b3WorldId}, b3Profile)
public function b3World_GetProfile(sequence worldId)
	return c_func(b3World_GetProfile_, {worldId})
end function

constant b3World_GetCounters_ = define_c_func(lib_, "b3World_GetCounters", {b3WorldId}, b3Counters)
public function b3World_GetCounters(sequence worldId)
	return c_func(b3World_GetCounters_, {worldId})
end function

constant b3World_GetMaxCapacity_ = define_c_func(lib_, "b3World_GetMaxCapacity", {b3WorldId}, b3Capacity)
public function b3World_GetMaxCapacity(sequence worldId)
	return c_func(b3World_GetMaxCapacity_, {worldId})
end function

constant b3World_SetUserData_ = define_c_proc(lib_, "b3World_SetUserData", {b3WorldId, C_POINTER})
public procedure b3World_SetUserData(sequence worldId, atom userData)
	c_proc(b3World_SetUserData_, {worldId, userData})
end procedure

constant b3World_GetUserData_ = define_c_func(lib_, "b3World_GetUserData", {b3WorldId}, C_POINTER)
public function b3World_GetUserData(sequence worldId)
	return c_func(b3World_GetUserData_, {worldId})
end function

constant b3World_SetFrictionCallback_ = define_c_proc(lib_, "b3World_SetFrictionCallback", {b3WorldId, C_POINTER})
public procedure b3World_SetFrictionCallback(sequence worldId, atom callback)
	c_proc(b3World_SetFrictionCallback_, {worldId, callback})
end procedure

constant b3World_SetRestitutionCallback_ = define_c_proc(lib_, "b3World_SetRestitutionCallback", {b3WorldId, C_POINTER})
public procedure b3World_SetRestitutionCallback(sequence worldId, atom callback)
	c_proc(b3World_SetRestitutionCallback_, {worldId, callback})
end procedure

constant b3World_SetWorkerCount_ = define_c_proc(lib_, "b3World_SetWorkerCount", {b3WorldId, C_INT})
public procedure b3World_SetWorkerCount(sequence worldId, atom count)
	c_proc(b3World_SetWorkerCount_, {worldId, count})
end procedure

constant b3World_GetWorkerCount_ = define_c_func(lib_, "b3World_GetWorkerCount", {b3WorldId}, C_INT)
public function b3World_GetWorkerCount(sequence worldId)
	return c_func(b3World_GetWorkerCount_, {worldId})
end function

constant b3World_DumpMemoryStats_ = define_c_proc(lib_, "b3World_DumpMemoryStats", {b3WorldId})
public procedure b3World_DumpMemoryStats(sequence worldId)
	c_proc(b3World_DumpMemoryStats_, {worldId})
end procedure

constant b3World_DumpShapeBounds_ = define_c_proc(lib_, "b3World_DumpShapeBounds", {b3WorldId, C_UINT})
public procedure b3World_DumpShapeBounds(sequence worldId, atom type_)
	c_proc(b3World_DumpShapeBounds_, {worldId, type_})
end procedure

constant b3World_EnableSpeculative_ = define_c_proc(lib_, "b3World_EnableSpeculative", {b3WorldId, C_BOOL8})
public procedure b3World_EnableSpeculative(sequence worldId, atom flag)
	c_proc(b3World_EnableSpeculative_, {worldId, flag})
end procedure

constant b3CreateRecording_ = define_c_func(lib_, "b3CreateRecording", {C_INT}, C_POINTER)
public function b3CreateRecording(atom byteCapacity)
	return c_func(b3CreateRecording_, {byteCapacity})
end function

constant b3DestroyRecording_ = define_c_proc(lib_, "b3DestroyRecording", {C_POINTER})
public procedure b3DestroyRecording(atom recording)
	c_proc(b3DestroyRecording_, {recording})
end procedure

constant b3Recording_GetData_ = define_c_func(lib_, "b3Recording_GetData", {C_POINTER}, C_STRING)
public function b3Recording_GetData(atom recording)
	return c_func(b3Recording_GetData_, {recording})
end function

constant b3Recording_GetSize_ = define_c_func(lib_, "b3Recording_GetSize", {C_POINTER}, C_INT)
public function b3Recording_GetSize(atom recording)
	return c_func(b3Recording_GetSize_, {recording})
end function

constant b3World_StartRecording_ = define_c_proc(lib_, "b3World_StartRecording", {b3WorldId, C_POINTER})
public procedure b3World_StartRecording(sequence worldId, atom recording)
	c_proc(b3World_StartRecording_, {worldId, recording})
end procedure

constant b3World_StopRecording_ = define_c_proc(lib_, "b3World_StopRecording", {b3WorldId})
public procedure b3World_StopRecording(sequence worldId)
	c_proc(b3World_StopRecording_, {worldId})
end procedure

constant b3SaveRecordingToFile_ = define_c_func(lib_, "b3SaveRecordingToFile", {C_POINTER, C_STRING}, C_BOOL8)
public function b3SaveRecordingToFile(atom recording, object path)
	return c_func(b3SaveRecordingToFile_, {recording, path})
end function

constant b3LoadRecordingFromFile_ = define_c_func(lib_, "b3LoadRecordingFromFile", {C_STRING}, C_POINTER)
public function b3LoadRecordingFromFile(object path)
	return c_func(b3LoadRecordingFromFile_, {path})
end function

constant b3ValidateReplay_ = define_c_func(lib_, "b3ValidateReplay", {C_POINTER, C_INT, C_INT}, C_BOOL8)
public function b3ValidateReplay(atom data, atom size, atom workerCount)
	return c_func(b3ValidateReplay_, {data, size, workerCount})
end function

constant b3CreatePlayer_ = define_c_func(lib_, "b3CreatePlayer", {C_POINTER, C_INT, C_INT}, C_POINTER)
public function b3CreatePlayer(atom data, atom size, atom workerCount)
	return c_func(b3CreatePlayer_, {data, size, workerCount})
end function

constant b3DestroyPlayer_ = define_c_proc(lib_, "b3DestroyPlayer", {C_POINTER})
public procedure b3DestroyPlayer(atom player)
	c_proc(b3DestroyPlayer_, {player})
end procedure

constant b3RecPlayer_StepFrame_ = define_c_func(lib_, "b3RecPlayer_StepFrame", {C_POINTER}, C_BOOL8)
public function b3RecPlayer_StepFrame(atom player)
	return c_func(b3RecPlayer_StepFrame_, {player})
end function

constant b3RecPlayer_SubStepFrame_ = define_c_proc(lib_, "b3RecPlayer_SubStepFrame", {C_POINTER})
public procedure b3RecPlayer_SubStepFrame(atom player)
	c_proc(b3RecPlayer_SubStepFrame_, {player})
end procedure

constant b3RecPlayer_Restart_ = define_c_proc(lib_, "b3RecPlayer_Restart", {C_POINTER})
public procedure b3RecPlayer_Restart(atom player)
	c_proc(b3RecPlayer_Restart_, {player})
end procedure

constant b3RecPlayer_SeekFrame_ = define_c_proc(lib_, "b3RecPlayer_SeekFrame", {C_POINTER, C_INT})
public procedure b3RecPlayer_SeekFrame(atom player, atom targetFrame)
	c_proc(b3RecPlayer_SeekFrame_, {player, targetFrame})
end procedure

constant b3RecPlayer_GetWorldId_ = define_c_func(lib_, "b3RecPlayer_GetWorldId", {C_POINTER}, b3WorldId)
public function b3RecPlayer_GetWorldId(atom player)
	return c_func(b3RecPlayer_GetWorldId_, {player})
end function

constant b3RecPlayer_GetFrame_ = define_c_func(lib_, "b3RecPlayer_GetFrame", {C_POINTER}, C_INT)
public function b3RecPlayer_GetFrame(atom player)
	return c_func(b3RecPlayer_GetFrame_, {player})
end function

constant b3RecPlayer_GetFrameCount_ = define_c_func(lib_, "b3RecPlayer_GetFrameCount", {C_POINTER}, C_INT)
public function b3RecPlayer_GetFrameCount(atom player)
	return c_func(b3RecPlayer_GetFrameCount_, {player})
end function

constant b3RecPlayer_IsAtEnd_ = define_c_func(lib_, "b3RecPlayer_IsAtEnd", {C_POINTER}, C_BOOL8)
public function b3RecPlayer_IsAtEnd(atom player)
	return c_func(b3RecPlayer_IsAtEnd_, {player})
end function

constant b3RecPlayer_IsAtPreStep_ = define_c_func(lib_, "b3RecPlayer_IsAtPreStep", {C_POINTER}, C_BOOL8)
public function b3RecPlayer_IsAtPreStep(atom player)
	return c_func(b3RecPlayer_IsAtPreStep_, {player})
end function

constant b3RecPlayer_HasDiverged_ = define_c_func(lib_, "b3RecPlayer_HasDiverged", {C_POINTER}, C_BOOL8)
public function b3RecPlayer_HasDiverged(atom player)
	return c_func(b3RecPlayer_HasDiverged_, {player})
end function

constant b3RecPlayer_GetInfo_ = define_c_func(lib_, "b3RecPlayer_GetInfo", {C_POINTER}, b3RecPlayerInfo)
public function b3RecPlayer_GetInfo(atom player)
	return c_func(b3RecPlayer_GetInfo_, {player})
end function

constant b3RecPlayer_GetDivergeFrame_ = define_c_func(lib_, "b3RecPlayer_GetDivergeFrame", {C_POINTER}, C_INT)
public function b3RecPlayer_GetDivergeFrame(atom player)
	return c_func(b3RecPlayer_GetDivergeFrame_, {player})
end function

constant b3RecPlayer_SetWorkerCount_ = define_c_proc(lib_, "b3RecPlayer_SetWorkerCount", {C_POINTER, C_INT})
public procedure b3RecPlayer_SetWorkerCount(atom player, atom count)
	c_proc(b3RecPlayer_SetWorkerCount_, {player, count})
end procedure

constant b3RecPlayer_SetKeyframePolicy_ = define_c_proc(lib_, "b3RecPlayer_SetKeyframePolicy", {C_POINTER, C_SIZE_T, C_INT})
public procedure b3RecPlayer_SetKeyframePolicy(atom player, atom budgetBytes, atom minIntervalFrames)
	c_proc(b3RecPlayer_SetKeyframePolicy_, {player, budgetBytes, minIntervalFrames})
end procedure

constant b3RecPlayer_GetKeyframeBudget_ = define_c_func(lib_, "b3RecPlayer_GetKeyframeBudget", {C_POINTER}, C_SIZE_T)
public function b3RecPlayer_GetKeyframeBudget(atom player)
	return c_func(b3RecPlayer_GetKeyframeBudget_, {player})
end function

constant b3RecPlayer_GetKeyframeMinInterval_ = define_c_func(lib_, "b3RecPlayer_GetKeyframeMinInterval", {C_POINTER}, C_INT)
public function b3RecPlayer_GetKeyframeMinInterval(atom player)
	return c_func(b3RecPlayer_GetKeyframeMinInterval_, {player})
end function

constant b3RecPlayer_GetKeyframeInterval_ = define_c_func(lib_, "b3RecPlayer_GetKeyframeInterval", {C_POINTER}, C_INT)
public function b3RecPlayer_GetKeyframeInterval(atom player)
	return c_func(b3RecPlayer_GetKeyframeInterval_, {player})
end function

constant b3RecPlayer_GetKeyframeBytes_ = define_c_func(lib_, "b3RecPlayer_GetKeyframeBytes", {C_POINTER}, C_SIZE_T)
public function b3RecPlayer_GetKeyframeBytes(atom player)
	return c_func(b3RecPlayer_GetKeyframeBytes_, {player})
end function

constant b3RecPlayer_GetBodyCount_ = define_c_func(lib_, "b3RecPlayer_GetBodyCount", {C_POINTER}, C_INT)
public function b3RecPlayer_GetBodyCount(atom player)
	return c_func(b3RecPlayer_GetBodyCount_, {player})
end function

constant b3RecPlayer_GetBodyId_ = define_c_func(lib_, "b3RecPlayer_GetBodyId", {C_POINTER, C_INT}, b3BodyId)
public function b3RecPlayer_GetBodyId(atom player, atom index)
	return c_func(b3RecPlayer_GetBodyId_, {player, index})
end function

constant b3RecPlayer_SetDebugShapeCallbacks_ = define_c_proc(lib_, "b3RecPlayer_SetDebugShapeCallbacks", {C_POINTER, C_POINTER, C_POINTER, C_POINTER})
public procedure b3RecPlayer_SetDebugShapeCallbacks(atom player, atom createDebugShape, atom destroyDebugShape, atom context)
	c_proc(b3RecPlayer_SetDebugShapeCallbacks_, {player, createDebugShape, destroyDebugShape, context})
end procedure

constant b3RecPlayer_DrawFrameQueries_ = define_c_proc(lib_, "b3RecPlayer_DrawFrameQueries", {C_POINTER, C_POINTER, C_INT, C_INT})
public procedure b3RecPlayer_DrawFrameQueries(atom player, atom draw, atom queryIndex, atom selectedIndex)
	c_proc(b3RecPlayer_DrawFrameQueries_, {player, draw, queryIndex, selectedIndex})
end procedure

constant b3RecPlayer_GetFrameQueryCount_ = define_c_func(lib_, "b3RecPlayer_GetFrameQueryCount", {C_POINTER}, C_INT)
public function b3RecPlayer_GetFrameQueryCount(atom player)
	return c_func(b3RecPlayer_GetFrameQueryCount_, {player})
end function

constant b3RecPlayer_GetFrameQuery_ = define_c_func(lib_, "b3RecPlayer_GetFrameQuery", {C_POINTER, C_INT}, b3RecQueryInfo)
public function b3RecPlayer_GetFrameQuery(atom player, atom index)
	return c_func(b3RecPlayer_GetFrameQuery_, {player, index})
end function

constant b3RecPlayer_GetFrameQueryHit_ = define_c_func(lib_, "b3RecPlayer_GetFrameQueryHit", {C_POINTER, C_INT, C_INT}, b3RecQueryHit)
public function b3RecPlayer_GetFrameQueryHit(atom player, atom queryIndex, atom hitIndex)
	return c_func(b3RecPlayer_GetFrameQueryHit_, {player, queryIndex, hitIndex})
end function

constant b3CreateBody_ = define_c_func(lib_, "b3CreateBody", {b3WorldId, {b3BodyDef}}, b3BodyId)
public function b3CreateBody(sequence worldId, object def)
	return c_func(b3CreateBody_, {worldId, structs_(def, 1)})
end function

constant b3DestroyBody_ = define_c_proc(lib_, "b3DestroyBody", {b3BodyId})
public procedure b3DestroyBody(sequence bodyId)
	c_proc(b3DestroyBody_, {bodyId})
end procedure

constant b3Body_IsValid_ = define_c_func(lib_, "b3Body_IsValid", {b3BodyId}, C_BOOL8)
public function b3Body_IsValid(sequence id)
	return c_func(b3Body_IsValid_, {id})
end function

constant b3Body_GetType_ = define_c_func(lib_, "b3Body_GetType", {b3BodyId}, C_UINT)
public function b3Body_GetType(sequence bodyId)
	return c_func(b3Body_GetType_, {bodyId})
end function

constant b3Body_SetType_ = define_c_proc(lib_, "b3Body_SetType", {b3BodyId, C_UINT})
public procedure b3Body_SetType(sequence bodyId, atom type_)
	c_proc(b3Body_SetType_, {bodyId, type_})
end procedure

constant b3Body_SetName_ = define_c_proc(lib_, "b3Body_SetName", {b3BodyId, C_STRING})
public procedure b3Body_SetName(sequence bodyId, object name)
	c_proc(b3Body_SetName_, {bodyId, name})
end procedure

constant b3Body_GetName_ = define_c_func(lib_, "b3Body_GetName", {b3BodyId}, C_STRING)
public function b3Body_GetName(sequence bodyId)
	return c_func(b3Body_GetName_, {bodyId})
end function

constant b3Body_SetUserData_ = define_c_proc(lib_, "b3Body_SetUserData", {b3BodyId, C_POINTER})
public procedure b3Body_SetUserData(sequence bodyId, atom userData)
	c_proc(b3Body_SetUserData_, {bodyId, userData})
end procedure

constant b3Body_GetUserData_ = define_c_func(lib_, "b3Body_GetUserData", {b3BodyId}, C_POINTER)
public function b3Body_GetUserData(sequence bodyId)
	return c_func(b3Body_GetUserData_, {bodyId})
end function

constant b3Body_GetPosition_ = define_c_func(lib_, "b3Body_GetPosition", {b3BodyId}, b3Vec3)
public function b3Body_GetPosition(sequence bodyId)
	return c_func(b3Body_GetPosition_, {bodyId})
end function

constant b3Body_GetRotation_ = define_c_func(lib_, "b3Body_GetRotation", {b3BodyId}, b3Quat)
public function b3Body_GetRotation(sequence bodyId)
	return c_func(b3Body_GetRotation_, {bodyId})
end function

constant b3Body_GetTransform_ = define_c_func(lib_, "b3Body_GetTransform", {b3BodyId}, b3Transform)
public function b3Body_GetTransform(sequence bodyId)
	return c_func(b3Body_GetTransform_, {bodyId})
end function

constant b3Body_SetTransform_ = define_c_proc(lib_, "b3Body_SetTransform", {b3BodyId, b3Vec3, b3Quat})
public procedure b3Body_SetTransform(sequence bodyId, sequence position_, sequence rotation)
	c_proc(b3Body_SetTransform_, {bodyId, position_, rotation})
end procedure

constant b3Body_GetLocalPoint_ = define_c_func(lib_, "b3Body_GetLocalPoint", {b3BodyId, b3Vec3}, b3Vec3)
public function b3Body_GetLocalPoint(sequence bodyId, sequence worldPoint)
	return c_func(b3Body_GetLocalPoint_, {bodyId, worldPoint})
end function

constant b3Body_GetWorldPoint_ = define_c_func(lib_, "b3Body_GetWorldPoint", {b3BodyId, b3Vec3}, b3Vec3)
public function b3Body_GetWorldPoint(sequence bodyId, sequence localPoint)
	return c_func(b3Body_GetWorldPoint_, {bodyId, localPoint})
end function

constant b3Body_GetLocalVector_ = define_c_func(lib_, "b3Body_GetLocalVector", {b3BodyId, b3Vec3}, b3Vec3)
public function b3Body_GetLocalVector(sequence bodyId, sequence worldVector)
	return c_func(b3Body_GetLocalVector_, {bodyId, worldVector})
end function

constant b3Body_GetWorldVector_ = define_c_func(lib_, "b3Body_GetWorldVector", {b3BodyId, b3Vec3}, b3Vec3)
public function b3Body_GetWorldVector(sequence bodyId, sequence localVector)
	return c_func(b3Body_GetWorldVector_, {bodyId, localVector})
end function

constant b3Body_GetLinearVelocity_ = define_c_func(lib_, "b3Body_GetLinearVelocity", {b3BodyId}, b3Vec3)
public function b3Body_GetLinearVelocity(sequence bodyId)
	return c_func(b3Body_GetLinearVelocity_, {bodyId})
end function

constant b3Body_GetAngularVelocity_ = define_c_func(lib_, "b3Body_GetAngularVelocity", {b3BodyId}, b3Vec3)
public function b3Body_GetAngularVelocity(sequence bodyId)
	return c_func(b3Body_GetAngularVelocity_, {bodyId})
end function

constant b3Body_SetLinearVelocity_ = define_c_proc(lib_, "b3Body_SetLinearVelocity", {b3BodyId, b3Vec3})
public procedure b3Body_SetLinearVelocity(sequence bodyId, sequence linearVelocity)
	c_proc(b3Body_SetLinearVelocity_, {bodyId, linearVelocity})
end procedure

constant b3Body_SetAngularVelocity_ = define_c_proc(lib_, "b3Body_SetAngularVelocity", {b3BodyId, b3Vec3})
public procedure b3Body_SetAngularVelocity(sequence bodyId, sequence angularVelocity)
	c_proc(b3Body_SetAngularVelocity_, {bodyId, angularVelocity})
end procedure

constant b3Body_SetTargetTransform_ = define_c_proc(lib_, "b3Body_SetTargetTransform", {b3BodyId, b3Transform, C_FLOAT, C_BOOL8})
public procedure b3Body_SetTargetTransform(sequence bodyId, sequence target, atom timeStep, atom wake)
	c_proc(b3Body_SetTargetTransform_, {bodyId, target, timeStep, wake})
end procedure

constant b3Body_GetLocalPointVelocity_ = define_c_func(lib_, "b3Body_GetLocalPointVelocity", {b3BodyId, b3Vec3}, b3Vec3)
public function b3Body_GetLocalPointVelocity(sequence bodyId, sequence localPoint)
	return c_func(b3Body_GetLocalPointVelocity_, {bodyId, localPoint})
end function

constant b3Body_GetWorldPointVelocity_ = define_c_func(lib_, "b3Body_GetWorldPointVelocity", {b3BodyId, b3Vec3}, b3Vec3)
public function b3Body_GetWorldPointVelocity(sequence bodyId, sequence worldPoint)
	return c_func(b3Body_GetWorldPointVelocity_, {bodyId, worldPoint})
end function

constant b3Body_ApplyForce_ = define_c_proc(lib_, "b3Body_ApplyForce", {b3BodyId, b3Vec3, b3Vec3, C_BOOL8})
public procedure b3Body_ApplyForce(sequence bodyId, sequence force, sequence point, atom wake)
	c_proc(b3Body_ApplyForce_, {bodyId, force, point, wake})
end procedure

constant b3Body_ApplyForceToCenter_ = define_c_proc(lib_, "b3Body_ApplyForceToCenter", {b3BodyId, b3Vec3, C_BOOL8})
public procedure b3Body_ApplyForceToCenter(sequence bodyId, sequence force, atom wake)
	c_proc(b3Body_ApplyForceToCenter_, {bodyId, force, wake})
end procedure

constant b3Body_ApplyTorque_ = define_c_proc(lib_, "b3Body_ApplyTorque", {b3BodyId, b3Vec3, C_BOOL8})
public procedure b3Body_ApplyTorque(sequence bodyId, sequence torque, atom wake)
	c_proc(b3Body_ApplyTorque_, {bodyId, torque, wake})
end procedure

constant b3Body_ApplyLinearImpulse_ = define_c_proc(lib_, "b3Body_ApplyLinearImpulse", {b3BodyId, b3Vec3, b3Vec3, C_BOOL8})
public procedure b3Body_ApplyLinearImpulse(sequence bodyId, sequence impulse, sequence point, atom wake)
	c_proc(b3Body_ApplyLinearImpulse_, {bodyId, impulse, point, wake})
end procedure

constant b3Body_ApplyLinearImpulseToCenter_ = define_c_proc(lib_, "b3Body_ApplyLinearImpulseToCenter", {b3BodyId, b3Vec3, C_BOOL8})
public procedure b3Body_ApplyLinearImpulseToCenter(sequence bodyId, sequence impulse, atom wake)
	c_proc(b3Body_ApplyLinearImpulseToCenter_, {bodyId, impulse, wake})
end procedure

constant b3Body_ApplyAngularImpulse_ = define_c_proc(lib_, "b3Body_ApplyAngularImpulse", {b3BodyId, b3Vec3, C_BOOL8})
public procedure b3Body_ApplyAngularImpulse(sequence bodyId, sequence impulse, atom wake)
	c_proc(b3Body_ApplyAngularImpulse_, {bodyId, impulse, wake})
end procedure

constant b3Body_GetMass_ = define_c_func(lib_, "b3Body_GetMass", {b3BodyId}, C_FLOAT)
public function b3Body_GetMass(sequence bodyId)
	return c_func(b3Body_GetMass_, {bodyId})
end function

constant b3Body_GetLocalRotationalInertia_ = define_c_func(lib_, "b3Body_GetLocalRotationalInertia", {b3BodyId}, b3Matrix3)
public function b3Body_GetLocalRotationalInertia(sequence bodyId)
	return c_func(b3Body_GetLocalRotationalInertia_, {bodyId})
end function

constant b3Body_GetInverseMass_ = define_c_func(lib_, "b3Body_GetInverseMass", {b3BodyId}, C_FLOAT)
public function b3Body_GetInverseMass(sequence bodyId)
	return c_func(b3Body_GetInverseMass_, {bodyId})
end function

constant b3Body_GetWorldInverseRotationalInertia_ = define_c_func(lib_, "b3Body_GetWorldInverseRotationalInertia", {b3BodyId}, b3Matrix3)
public function b3Body_GetWorldInverseRotationalInertia(sequence bodyId)
	return c_func(b3Body_GetWorldInverseRotationalInertia_, {bodyId})
end function

constant b3Body_GetLocalCenter_ = define_c_func(lib_, "b3Body_GetLocalCenter", {b3BodyId}, b3Vec3)
public function b3Body_GetLocalCenter(sequence bodyId)
	return c_func(b3Body_GetLocalCenter_, {bodyId})
end function

constant b3Body_GetWorldCenter_ = define_c_func(lib_, "b3Body_GetWorldCenter", {b3BodyId}, b3Vec3)
public function b3Body_GetWorldCenter(sequence bodyId)
	return c_func(b3Body_GetWorldCenter_, {bodyId})
end function

constant b3Body_SetMassData_ = define_c_proc(lib_, "b3Body_SetMassData", {b3BodyId, b3MassData})
public procedure b3Body_SetMassData(sequence bodyId, sequence massData)
	c_proc(b3Body_SetMassData_, {bodyId, massData})
end procedure

constant b3Body_GetMassData_ = define_c_func(lib_, "b3Body_GetMassData", {b3BodyId}, b3MassData)
public function b3Body_GetMassData(sequence bodyId)
	return c_func(b3Body_GetMassData_, {bodyId})
end function

constant b3Body_ApplyMassFromShapes_ = define_c_proc(lib_, "b3Body_ApplyMassFromShapes", {b3BodyId})
public procedure b3Body_ApplyMassFromShapes(sequence bodyId)
	c_proc(b3Body_ApplyMassFromShapes_, {bodyId})
end procedure

constant b3Body_SetLinearDamping_ = define_c_proc(lib_, "b3Body_SetLinearDamping", {b3BodyId, C_FLOAT})
public procedure b3Body_SetLinearDamping(sequence bodyId, atom linearDamping)
	c_proc(b3Body_SetLinearDamping_, {bodyId, linearDamping})
end procedure

constant b3Body_GetLinearDamping_ = define_c_func(lib_, "b3Body_GetLinearDamping", {b3BodyId}, C_FLOAT)
public function b3Body_GetLinearDamping(sequence bodyId)
	return c_func(b3Body_GetLinearDamping_, {bodyId})
end function

constant b3Body_SetAngularDamping_ = define_c_proc(lib_, "b3Body_SetAngularDamping", {b3BodyId, C_FLOAT})
public procedure b3Body_SetAngularDamping(sequence bodyId, atom angularDamping)
	c_proc(b3Body_SetAngularDamping_, {bodyId, angularDamping})
end procedure

constant b3Body_GetAngularDamping_ = define_c_func(lib_, "b3Body_GetAngularDamping", {b3BodyId}, C_FLOAT)
public function b3Body_GetAngularDamping(sequence bodyId)
	return c_func(b3Body_GetAngularDamping_, {bodyId})
end function

constant b3Body_SetGravityScale_ = define_c_proc(lib_, "b3Body_SetGravityScale", {b3BodyId, C_FLOAT})
public procedure b3Body_SetGravityScale(sequence bodyId, atom gravityScale)
	c_proc(b3Body_SetGravityScale_, {bodyId, gravityScale})
end procedure

constant b3Body_GetGravityScale_ = define_c_func(lib_, "b3Body_GetGravityScale", {b3BodyId}, C_FLOAT)
public function b3Body_GetGravityScale(sequence bodyId)
	return c_func(b3Body_GetGravityScale_, {bodyId})
end function

constant b3Body_IsAwake_ = define_c_func(lib_, "b3Body_IsAwake", {b3BodyId}, C_BOOL8)
public function b3Body_IsAwake(sequence bodyId)
	return c_func(b3Body_IsAwake_, {bodyId})
end function

constant b3Body_SetAwake_ = define_c_proc(lib_, "b3Body_SetAwake", {b3BodyId, C_BOOL8})
public procedure b3Body_SetAwake(sequence bodyId, atom awake)
	c_proc(b3Body_SetAwake_, {bodyId, awake})
end procedure

constant b3Body_EnableSleep_ = define_c_proc(lib_, "b3Body_EnableSleep", {b3BodyId, C_BOOL8})
public procedure b3Body_EnableSleep(sequence bodyId, atom enableSleep)
	c_proc(b3Body_EnableSleep_, {bodyId, enableSleep})
end procedure

constant b3Body_IsSleepEnabled_ = define_c_func(lib_, "b3Body_IsSleepEnabled", {b3BodyId}, C_BOOL8)
public function b3Body_IsSleepEnabled(sequence bodyId)
	return c_func(b3Body_IsSleepEnabled_, {bodyId})
end function

constant b3Body_SetSleepThreshold_ = define_c_proc(lib_, "b3Body_SetSleepThreshold", {b3BodyId, C_FLOAT})
public procedure b3Body_SetSleepThreshold(sequence bodyId, atom sleepThreshold)
	c_proc(b3Body_SetSleepThreshold_, {bodyId, sleepThreshold})
end procedure

constant b3Body_GetSleepThreshold_ = define_c_func(lib_, "b3Body_GetSleepThreshold", {b3BodyId}, C_FLOAT)
public function b3Body_GetSleepThreshold(sequence bodyId)
	return c_func(b3Body_GetSleepThreshold_, {bodyId})
end function

constant b3Body_SetSafetyFactor_ = define_c_proc(lib_, "b3Body_SetSafetyFactor", {b3BodyId, C_FLOAT})
public procedure b3Body_SetSafetyFactor(sequence bodyId, atom safetyFactor)
	c_proc(b3Body_SetSafetyFactor_, {bodyId, safetyFactor})
end procedure

constant b3Body_GetSafetyFactor_ = define_c_func(lib_, "b3Body_GetSafetyFactor", {b3BodyId}, C_FLOAT)
public function b3Body_GetSafetyFactor(sequence bodyId)
	return c_func(b3Body_GetSafetyFactor_, {bodyId})
end function

constant b3Body_IsEnabled_ = define_c_func(lib_, "b3Body_IsEnabled", {b3BodyId}, C_BOOL8)
public function b3Body_IsEnabled(sequence bodyId)
	return c_func(b3Body_IsEnabled_, {bodyId})
end function

constant b3Body_Disable_ = define_c_proc(lib_, "b3Body_Disable", {b3BodyId})
public procedure b3Body_Disable(sequence bodyId)
	c_proc(b3Body_Disable_, {bodyId})
end procedure

constant b3Body_Enable_ = define_c_proc(lib_, "b3Body_Enable", {b3BodyId})
public procedure b3Body_Enable(sequence bodyId)
	c_proc(b3Body_Enable_, {bodyId})
end procedure

constant b3Body_SetFixedRotation_ = define_c_proc(lib_, "b3Body_SetFixedRotation", {b3BodyId, C_BOOL8})
public procedure b3Body_SetFixedRotation(sequence bodyId, atom flag)
	c_proc(b3Body_SetFixedRotation_, {bodyId, flag})
end procedure

constant b3Body_IsFixedRotation_ = define_c_func(lib_, "b3Body_IsFixedRotation", {b3BodyId}, C_BOOL8)
public function b3Body_IsFixedRotation(sequence bodyId)
	return c_func(b3Body_IsFixedRotation_, {bodyId})
end function

constant b3Body_SetBullet_ = define_c_proc(lib_, "b3Body_SetBullet", {b3BodyId, C_BOOL8})
public procedure b3Body_SetBullet(sequence bodyId, atom flag)
	c_proc(b3Body_SetBullet_, {bodyId, flag})
end procedure

constant b3Body_IsBullet_ = define_c_func(lib_, "b3Body_IsBullet", {b3BodyId}, C_BOOL8)
public function b3Body_IsBullet(sequence bodyId)
	return c_func(b3Body_IsBullet_, {bodyId})
end function

constant b3Body_AllowFastRotation_ = define_c_proc(lib_, "b3Body_AllowFastRotation", {b3BodyId, C_BOOL8})
public procedure b3Body_AllowFastRotation(sequence bodyId, atom flag)
	c_proc(b3Body_AllowFastRotation_, {bodyId, flag})
end procedure

constant b3Body_IsFastRotationAllowed_ = define_c_func(lib_, "b3Body_IsFastRotationAllowed", {b3BodyId}, C_BOOL8)
public function b3Body_IsFastRotationAllowed(sequence bodyId)
	return c_func(b3Body_IsFastRotationAllowed_, {bodyId})
end function

constant b3Body_EnableContactRecycling_ = define_c_proc(lib_, "b3Body_EnableContactRecycling", {b3BodyId, C_BOOL8})
public procedure b3Body_EnableContactRecycling(sequence bodyId, atom flag)
	c_proc(b3Body_EnableContactRecycling_, {bodyId, flag})
end procedure

constant b3Body_IsContactRecyclingEnabled_ = define_c_func(lib_, "b3Body_IsContactRecyclingEnabled", {b3BodyId}, C_BOOL8)
public function b3Body_IsContactRecyclingEnabled(sequence bodyId)
	return c_func(b3Body_IsContactRecyclingEnabled_, {bodyId})
end function

constant b3Body_EnableHitEvents_ = define_c_proc(lib_, "b3Body_EnableHitEvents", {b3BodyId, C_BOOL8})
public procedure b3Body_EnableHitEvents(sequence bodyId, atom flag)
	c_proc(b3Body_EnableHitEvents_, {bodyId, flag})
end procedure

constant b3Body_GetWorld_ = define_c_func(lib_, "b3Body_GetWorld", {b3BodyId}, b3WorldId)
public function b3Body_GetWorld(sequence bodyId)
	return c_func(b3Body_GetWorld_, {bodyId})
end function

constant b3Body_GetShapeCount_ = define_c_func(lib_, "b3Body_GetShapeCount", {b3BodyId}, C_INT)
public function b3Body_GetShapeCount(sequence bodyId)
	return c_func(b3Body_GetShapeCount_, {bodyId})
end function

constant b3Body_GetShapes_ = define_c_func(lib_, "b3Body_GetShapes", {b3BodyId, C_POINTER, C_INT}, C_INT)
public function b3Body_GetShapes(sequence bodyId, atom shapeArray, atom capacity)
	return c_func(b3Body_GetShapes_, {bodyId, shapeArray, capacity})
end function

constant b3Body_GetJointCount_ = define_c_func(lib_, "b3Body_GetJointCount", {b3BodyId}, C_INT)
public function b3Body_GetJointCount(sequence bodyId)
	return c_func(b3Body_GetJointCount_, {bodyId})
end function

constant b3Body_GetJoints_ = define_c_func(lib_, "b3Body_GetJoints", {b3BodyId, C_POINTER, C_INT}, C_INT)
public function b3Body_GetJoints(sequence bodyId, atom jointArray, atom capacity)
	return c_func(b3Body_GetJoints_, {bodyId, jointArray, capacity})
end function

constant b3Body_GetContactCapacity_ = define_c_func(lib_, "b3Body_GetContactCapacity", {b3BodyId}, C_INT)
public function b3Body_GetContactCapacity(sequence bodyId)
	return c_func(b3Body_GetContactCapacity_, {bodyId})
end function

constant b3Body_GetContactData_ = define_c_func(lib_, "b3Body_GetContactData", {b3BodyId, C_POINTER, C_INT}, C_INT)
public function b3Body_GetContactData(sequence bodyId, atom contactData, atom capacity)
	return c_func(b3Body_GetContactData_, {bodyId, contactData, capacity})
end function

constant b3Body_ComputeAABB_ = define_c_func(lib_, "b3Body_ComputeAABB", {b3BodyId}, b3AABB)
public function b3Body_ComputeAABB(sequence bodyId)
	return c_func(b3Body_ComputeAABB_, {bodyId})
end function

constant b3Body_GetMinExtent_ = define_c_func(lib_, "b3Body_GetMinExtent", {b3BodyId}, C_FLOAT)
public function b3Body_GetMinExtent(sequence bodyId)
	return c_func(b3Body_GetMinExtent_, {bodyId})
end function

constant b3Body_GetMaxExtent_ = define_c_func(lib_, "b3Body_GetMaxExtent", {b3BodyId}, b3Vec3)
public function b3Body_GetMaxExtent(sequence bodyId)
	return c_func(b3Body_GetMaxExtent_, {bodyId})
end function

constant b3Body_GetMaxExtentOrigin_ = define_c_func(lib_, "b3Body_GetMaxExtentOrigin", {b3BodyId}, b3Vec3)
public function b3Body_GetMaxExtentOrigin(sequence bodyId)
	return c_func(b3Body_GetMaxExtentOrigin_, {bodyId})
end function

constant b3Body_GetClosestPoint_ = define_c_func(lib_, "b3Body_GetClosestPoint", {b3BodyId, C_POINTER, b3Vec3}, C_FLOAT)
public function b3Body_GetClosestPoint(sequence bodyId, atom result, sequence target)
	return c_func(b3Body_GetClosestPoint_, {bodyId, result, target})
end function

constant b3Body_CastRay_ = define_c_func(lib_, "b3Body_CastRay", {b3BodyId, b3Vec3, b3Vec3, b3QueryFilter, C_FLOAT, b3Transform}, b3BodyCastResult)
public function b3Body_CastRay(sequence bodyId, sequence origin, sequence translation, sequence filter, atom maxFraction, sequence bodyTransform)
	return c_func(b3Body_CastRay_, {bodyId, origin, translation, filter, maxFraction, bodyTransform})
end function

constant b3Body_CastShape_ = define_c_func(lib_, "b3Body_CastShape", {b3BodyId, b3Vec3, {b3ShapeProxy}, b3Vec3, b3QueryFilter, C_FLOAT, C_BOOL8, b3Transform}, b3BodyCastResult)
public function b3Body_CastShape(sequence bodyId, sequence origin, object proxy, sequence translation, sequence filter, atom maxFraction, atom canEncroach, sequence bodyTransform)
	return c_func(b3Body_CastShape_, {bodyId, origin, structs_(proxy, 1), translation, filter, maxFraction, canEncroach, bodyTransform})
end function

constant b3Body_OverlapShape_ = define_c_func(lib_, "b3Body_OverlapShape", {b3BodyId, b3Vec3, {b3ShapeProxy}, b3QueryFilter, b3Transform}, C_BOOL8)
public function b3Body_OverlapShape(sequence bodyId, sequence origin, object proxy, sequence filter, sequence bodyTransform)
	return c_func(b3Body_OverlapShape_, {bodyId, origin, structs_(proxy, 1), filter, bodyTransform})
end function

constant b3Body_CollideMover_ = define_c_func(lib_, "b3Body_CollideMover", {b3BodyId, C_POINTER, C_INT, b3Vec3, {b3Capsule}, b3QueryFilter, b3Transform}, C_INT)
public function b3Body_CollideMover(sequence bodyId, atom bodyPlanes, atom planeCapacity, sequence origin, object mover, sequence filter, sequence bodyTransform)
	return c_func(b3Body_CollideMover_, {bodyId, bodyPlanes, planeCapacity, origin, structs_(mover, 2), filter, bodyTransform})
end function

constant b3Body_TimeOfImpactMover_ = define_c_func(lib_, "b3Body_TimeOfImpactMover", {b3BodyId, b3Vec3, {b3Capsule}, b3Vec3, b3QueryFilter, b3Transform, b3Transform}, b3BodyTOIResult)
public function b3Body_TimeOfImpactMover(sequence bodyId, sequence origin, object mover, sequence moverTranslation, sequence filter, sequence bodyTransform1, sequence bodyTransform2)
	return c_func(b3Body_TimeOfImpactMover_, {bodyId, origin, structs_(mover, 2), moverTranslation, filter, bodyTransform1, bodyTransform2})
end function

constant b3CreateSphereShape_ = define_c_func(lib_, "b3CreateSphereShape", {b3BodyId, {b3ShapeDef}, {b3Sphere}}, b3ShapeId)
public function b3CreateSphereShape(sequence bodyId, object def, object sphere)
	return c_func(b3CreateSphereShape_, {bodyId, structs_(def, 1), structs_(sphere, 2)})
end function

constant b3CreateCapsuleShape_ = define_c_func(lib_, "b3CreateCapsuleShape", {b3BodyId, {b3ShapeDef}, {b3Capsule}}, b3ShapeId)
public function b3CreateCapsuleShape(sequence bodyId, object def, object capsule)
	return c_func(b3CreateCapsuleShape_, {bodyId, structs_(def, 1), structs_(capsule, 2)})
end function

constant b3CreateHullShape_ = define_c_func(lib_, "b3CreateHullShape", {b3BodyId, {b3ShapeDef}, C_POINTER}, b3ShapeId)
public function b3CreateHullShape(sequence bodyId, object def, atom hull)
	return c_func(b3CreateHullShape_, {bodyId, structs_(def, 1), hull})
end function

constant b3CreateTransformedHullShape_ = define_c_func(lib_, "b3CreateTransformedHullShape", {b3BodyId, {b3ShapeDef}, C_POINTER, b3Transform, b3Vec3}, b3ShapeId)
public function b3CreateTransformedHullShape(sequence bodyId, object def, atom hull, sequence transform, sequence scale)
	return c_func(b3CreateTransformedHullShape_, {bodyId, structs_(def, 1), hull, transform, scale})
end function

constant b3CreateMeshShape_ = define_c_func(lib_, "b3CreateMeshShape", {b3BodyId, {b3ShapeDef}, C_POINTER, b3Vec3}, b3ShapeId)
public function b3CreateMeshShape(sequence bodyId, object def, atom mesh, sequence scale)
	return c_func(b3CreateMeshShape_, {bodyId, structs_(def, 1), mesh, scale})
end function

constant b3CreateHeightFieldShape_ = define_c_func(lib_, "b3CreateHeightFieldShape", {b3BodyId, {b3ShapeDef}, C_POINTER}, b3ShapeId)
public function b3CreateHeightFieldShape(sequence bodyId, object def, atom heightField)
	return c_func(b3CreateHeightFieldShape_, {bodyId, structs_(def, 1), heightField})
end function

constant b3CreateBakedCompoundShape_ = define_c_func(lib_, "b3CreateBakedCompoundShape", {b3BodyId, C_POINTER, C_POINTER}, b3ShapeId)
public function b3CreateBakedCompoundShape(sequence bodyId, atom def, atom compound)
	return c_func(b3CreateBakedCompoundShape_, {bodyId, def, compound})
end function

constant b3DestroyShape_ = define_c_proc(lib_, "b3DestroyShape", {b3ShapeId, C_BOOL8})
public procedure b3DestroyShape(sequence shapeId, atom updateBodyMass)
	c_proc(b3DestroyShape_, {shapeId, updateBodyMass})
end procedure

constant b3Shape_IsValid_ = define_c_func(lib_, "b3Shape_IsValid", {b3ShapeId}, C_BOOL8)
public function b3Shape_IsValid(sequence id)
	return c_func(b3Shape_IsValid_, {id})
end function

constant b3Shape_GetType_ = define_c_func(lib_, "b3Shape_GetType", {b3ShapeId}, C_UINT)
public function b3Shape_GetType(sequence shapeId)
	return c_func(b3Shape_GetType_, {shapeId})
end function

constant b3Shape_GetBody_ = define_c_func(lib_, "b3Shape_GetBody", {b3ShapeId}, b3BodyId)
public function b3Shape_GetBody(sequence shapeId)
	return c_func(b3Shape_GetBody_, {shapeId})
end function

constant b3Shape_GetWorld_ = define_c_func(lib_, "b3Shape_GetWorld", {b3ShapeId}, b3WorldId)
public function b3Shape_GetWorld(sequence shapeId)
	return c_func(b3Shape_GetWorld_, {shapeId})
end function

constant b3Shape_IsSensor_ = define_c_func(lib_, "b3Shape_IsSensor", {b3ShapeId}, C_BOOL8)
public function b3Shape_IsSensor(sequence shapeId)
	return c_func(b3Shape_IsSensor_, {shapeId})
end function

constant b3Shape_SetName_ = define_c_proc(lib_, "b3Shape_SetName", {b3ShapeId, C_STRING})
public procedure b3Shape_SetName(sequence shapeId, object name)
	c_proc(b3Shape_SetName_, {shapeId, name})
end procedure

constant b3Shape_GetName_ = define_c_func(lib_, "b3Shape_GetName", {b3ShapeId}, C_STRING)
public function b3Shape_GetName(sequence shapeId)
	return c_func(b3Shape_GetName_, {shapeId})
end function

constant b3Shape_SetUserData_ = define_c_proc(lib_, "b3Shape_SetUserData", {b3ShapeId, C_POINTER})
public procedure b3Shape_SetUserData(sequence shapeId, atom userData)
	c_proc(b3Shape_SetUserData_, {shapeId, userData})
end procedure

constant b3Shape_GetUserData_ = define_c_func(lib_, "b3Shape_GetUserData", {b3ShapeId}, C_POINTER)
public function b3Shape_GetUserData(sequence shapeId)
	return c_func(b3Shape_GetUserData_, {shapeId})
end function

constant b3Shape_SetDensity_ = define_c_proc(lib_, "b3Shape_SetDensity", {b3ShapeId, C_FLOAT, C_BOOL8})
public procedure b3Shape_SetDensity(sequence shapeId, atom density, atom updateBodyMass)
	c_proc(b3Shape_SetDensity_, {shapeId, density, updateBodyMass})
end procedure

constant b3Shape_GetDensity_ = define_c_func(lib_, "b3Shape_GetDensity", {b3ShapeId}, C_FLOAT)
public function b3Shape_GetDensity(sequence shapeId)
	return c_func(b3Shape_GetDensity_, {shapeId})
end function

constant b3Shape_SetFriction_ = define_c_proc(lib_, "b3Shape_SetFriction", {b3ShapeId, C_FLOAT})
public procedure b3Shape_SetFriction(sequence shapeId, atom friction)
	c_proc(b3Shape_SetFriction_, {shapeId, friction})
end procedure

constant b3Shape_GetFriction_ = define_c_func(lib_, "b3Shape_GetFriction", {b3ShapeId}, C_FLOAT)
public function b3Shape_GetFriction(sequence shapeId)
	return c_func(b3Shape_GetFriction_, {shapeId})
end function

constant b3Shape_SetRestitution_ = define_c_proc(lib_, "b3Shape_SetRestitution", {b3ShapeId, C_FLOAT})
public procedure b3Shape_SetRestitution(sequence shapeId, atom restitution)
	c_proc(b3Shape_SetRestitution_, {shapeId, restitution})
end procedure

constant b3Shape_GetRestitution_ = define_c_func(lib_, "b3Shape_GetRestitution", {b3ShapeId}, C_FLOAT)
public function b3Shape_GetRestitution(sequence shapeId)
	return c_func(b3Shape_GetRestitution_, {shapeId})
end function

constant b3Shape_SetSurfaceMaterial_ = define_c_proc(lib_, "b3Shape_SetSurfaceMaterial", {b3ShapeId, b3SurfaceMaterial})
public procedure b3Shape_SetSurfaceMaterial(sequence shapeId, sequence surfaceMaterial)
	c_proc(b3Shape_SetSurfaceMaterial_, {shapeId, surfaceMaterial})
end procedure

constant b3Shape_GetSurfaceMaterial_ = define_c_func(lib_, "b3Shape_GetSurfaceMaterial", {b3ShapeId}, b3SurfaceMaterial)
public function b3Shape_GetSurfaceMaterial(sequence shapeId)
	return c_func(b3Shape_GetSurfaceMaterial_, {shapeId})
end function

constant b3Shape_GetMeshMaterialCount_ = define_c_func(lib_, "b3Shape_GetMeshMaterialCount", {b3ShapeId}, C_INT)
public function b3Shape_GetMeshMaterialCount(sequence shapeId)
	return c_func(b3Shape_GetMeshMaterialCount_, {shapeId})
end function

constant b3Shape_SetMeshMaterial_ = define_c_proc(lib_, "b3Shape_SetMeshMaterial", {b3ShapeId, b3SurfaceMaterial, C_INT})
public procedure b3Shape_SetMeshMaterial(sequence shapeId, sequence surfaceMaterial, atom index)
	c_proc(b3Shape_SetMeshMaterial_, {shapeId, surfaceMaterial, index})
end procedure

constant b3Shape_GetMeshSurfaceMaterial_ = define_c_func(lib_, "b3Shape_GetMeshSurfaceMaterial", {b3ShapeId, C_INT}, b3SurfaceMaterial)
public function b3Shape_GetMeshSurfaceMaterial(sequence shapeId, atom index)
	return c_func(b3Shape_GetMeshSurfaceMaterial_, {shapeId, index})
end function

constant b3Shape_GetFilter_ = define_c_func(lib_, "b3Shape_GetFilter", {b3ShapeId}, b3Filter)
public function b3Shape_GetFilter(sequence shapeId)
	return c_func(b3Shape_GetFilter_, {shapeId})
end function

constant b3Shape_SetFilter_ = define_c_proc(lib_, "b3Shape_SetFilter", {b3ShapeId, b3Filter, C_BOOL8})
public procedure b3Shape_SetFilter(sequence shapeId, sequence filter, atom invokeContacts)
	c_proc(b3Shape_SetFilter_, {shapeId, filter, invokeContacts})
end procedure

constant b3Shape_EnableSensorEvents_ = define_c_proc(lib_, "b3Shape_EnableSensorEvents", {b3ShapeId, C_BOOL8})
public procedure b3Shape_EnableSensorEvents(sequence shapeId, atom flag)
	c_proc(b3Shape_EnableSensorEvents_, {shapeId, flag})
end procedure

constant b3Shape_AreSensorEventsEnabled_ = define_c_func(lib_, "b3Shape_AreSensorEventsEnabled", {b3ShapeId}, C_BOOL8)
public function b3Shape_AreSensorEventsEnabled(sequence shapeId)
	return c_func(b3Shape_AreSensorEventsEnabled_, {shapeId})
end function

constant b3Shape_EnableContactEvents_ = define_c_proc(lib_, "b3Shape_EnableContactEvents", {b3ShapeId, C_BOOL8})
public procedure b3Shape_EnableContactEvents(sequence shapeId, atom flag)
	c_proc(b3Shape_EnableContactEvents_, {shapeId, flag})
end procedure

constant b3Shape_AreContactEventsEnabled_ = define_c_func(lib_, "b3Shape_AreContactEventsEnabled", {b3ShapeId}, C_BOOL8)
public function b3Shape_AreContactEventsEnabled(sequence shapeId)
	return c_func(b3Shape_AreContactEventsEnabled_, {shapeId})
end function

constant b3Shape_EnablePreSolveEvents_ = define_c_proc(lib_, "b3Shape_EnablePreSolveEvents", {b3ShapeId, C_BOOL8})
public procedure b3Shape_EnablePreSolveEvents(sequence shapeId, atom flag)
	c_proc(b3Shape_EnablePreSolveEvents_, {shapeId, flag})
end procedure

constant b3Shape_ArePreSolveEventsEnabled_ = define_c_func(lib_, "b3Shape_ArePreSolveEventsEnabled", {b3ShapeId}, C_BOOL8)
public function b3Shape_ArePreSolveEventsEnabled(sequence shapeId)
	return c_func(b3Shape_ArePreSolveEventsEnabled_, {shapeId})
end function

constant b3Shape_EnableHitEvents_ = define_c_proc(lib_, "b3Shape_EnableHitEvents", {b3ShapeId, C_BOOL8})
public procedure b3Shape_EnableHitEvents(sequence shapeId, atom flag)
	c_proc(b3Shape_EnableHitEvents_, {shapeId, flag})
end procedure

constant b3Shape_AreHitEventsEnabled_ = define_c_func(lib_, "b3Shape_AreHitEventsEnabled", {b3ShapeId}, C_BOOL8)
public function b3Shape_AreHitEventsEnabled(sequence shapeId)
	return c_func(b3Shape_AreHitEventsEnabled_, {shapeId})
end function

constant b3Shape_RayCast_ = define_c_func(lib_, "b3Shape_RayCast", {b3ShapeId, b3Vec3, b3Vec3}, b3CastOutput)
public function b3Shape_RayCast(sequence shapeId, sequence origin, sequence translation)
	return c_func(b3Shape_RayCast_, {shapeId, origin, translation})
end function

constant b3Shape_GetSphere_ = define_c_func(lib_, "b3Shape_GetSphere", {b3ShapeId}, b3Sphere)
public function b3Shape_GetSphere(sequence shapeId)
	return c_func(b3Shape_GetSphere_, {shapeId})
end function

constant b3Shape_GetCapsule_ = define_c_func(lib_, "b3Shape_GetCapsule", {b3ShapeId}, b3Capsule)
public function b3Shape_GetCapsule(sequence shapeId)
	return c_func(b3Shape_GetCapsule_, {shapeId})
end function

constant b3Shape_GetHull_ = define_c_func(lib_, "b3Shape_GetHull", {b3ShapeId}, C_POINTER)
public function b3Shape_GetHull(sequence shapeId)
	return c_func(b3Shape_GetHull_, {shapeId})
end function

constant b3Shape_GetMesh_ = define_c_func(lib_, "b3Shape_GetMesh", {b3ShapeId}, b3Mesh)
public function b3Shape_GetMesh(sequence shapeId)
	return c_func(b3Shape_GetMesh_, {shapeId})
end function

constant b3Shape_GetHeightField_ = define_c_func(lib_, "b3Shape_GetHeightField", {b3ShapeId}, C_POINTER)
public function b3Shape_GetHeightField(sequence shapeId)
	return c_func(b3Shape_GetHeightField_, {shapeId})
end function

constant b3Shape_GetCompound_ = define_c_func(lib_, "b3Shape_GetCompound", {b3ShapeId}, C_POINTER)
public function b3Shape_GetCompound(sequence shapeId)
	return c_func(b3Shape_GetCompound_, {shapeId})
end function

constant b3Shape_SetSphere_ = define_c_proc(lib_, "b3Shape_SetSphere", {b3ShapeId, {b3Sphere}})
public procedure b3Shape_SetSphere(sequence shapeId, object sphere)
	c_proc(b3Shape_SetSphere_, {shapeId, structs_(sphere, 2)})
end procedure

constant b3Shape_SetCapsule_ = define_c_proc(lib_, "b3Shape_SetCapsule", {b3ShapeId, {b3Capsule}})
public procedure b3Shape_SetCapsule(sequence shapeId, object capsule)
	c_proc(b3Shape_SetCapsule_, {shapeId, structs_(capsule, 2)})
end procedure

constant b3Shape_SetHull_ = define_c_proc(lib_, "b3Shape_SetHull", {b3ShapeId, C_POINTER})
public procedure b3Shape_SetHull(sequence shapeId, atom hull)
	c_proc(b3Shape_SetHull_, {shapeId, hull})
end procedure

constant b3Shape_SetMesh_ = define_c_proc(lib_, "b3Shape_SetMesh", {b3ShapeId, C_POINTER, b3Vec3})
public procedure b3Shape_SetMesh(sequence shapeId, atom meshData, sequence scale)
	c_proc(b3Shape_SetMesh_, {shapeId, meshData, scale})
end procedure

constant b3Shape_GetContactCapacity_ = define_c_func(lib_, "b3Shape_GetContactCapacity", {b3ShapeId}, C_INT)
public function b3Shape_GetContactCapacity(sequence shapeId)
	return c_func(b3Shape_GetContactCapacity_, {shapeId})
end function

constant b3Shape_GetContactData_ = define_c_func(lib_, "b3Shape_GetContactData", {b3ShapeId, C_POINTER, C_INT}, C_INT)
public function b3Shape_GetContactData(sequence shapeId, atom contactData, atom capacity)
	return c_func(b3Shape_GetContactData_, {shapeId, contactData, capacity})
end function

constant b3Shape_GetSensorCapacity_ = define_c_func(lib_, "b3Shape_GetSensorCapacity", {b3ShapeId}, C_INT)
public function b3Shape_GetSensorCapacity(sequence shapeId)
	return c_func(b3Shape_GetSensorCapacity_, {shapeId})
end function

constant b3Shape_GetSensorData_ = define_c_func(lib_, "b3Shape_GetSensorData", {b3ShapeId, C_POINTER, C_INT}, C_INT)
public function b3Shape_GetSensorData(sequence shapeId, atom visitorIds, atom capacity)
	return c_func(b3Shape_GetSensorData_, {shapeId, visitorIds, capacity})
end function

constant b3Shape_GetAABB_ = define_c_func(lib_, "b3Shape_GetAABB", {b3ShapeId}, b3AABB)
public function b3Shape_GetAABB(sequence shapeId)
	return c_func(b3Shape_GetAABB_, {shapeId})
end function

constant b3Shape_ComputeMassData_ = define_c_func(lib_, "b3Shape_ComputeMassData", {b3ShapeId}, b3MassData)
public function b3Shape_ComputeMassData(sequence shapeId)
	return c_func(b3Shape_ComputeMassData_, {shapeId})
end function

constant b3Shape_GetClosestPoint_ = define_c_func(lib_, "b3Shape_GetClosestPoint", {b3ShapeId, b3Vec3}, b3Vec3)
public function b3Shape_GetClosestPoint(sequence shapeId, sequence target)
	return c_func(b3Shape_GetClosestPoint_, {shapeId, target})
end function

constant b3Shape_ApplyWind_ = define_c_proc(lib_, "b3Shape_ApplyWind", {b3ShapeId, b3Vec3, C_FLOAT, C_FLOAT, C_BOOL8})
public procedure b3Shape_ApplyWind(sequence shapeId, sequence wind, atom drag, atom lift, atom wake)
	c_proc(b3Shape_ApplyWind_, {shapeId, wind, drag, lift, wake})
end procedure

constant b3Shape_ApplyBuoyancy_ = define_c_proc(lib_, "b3Shape_ApplyBuoyancy", {b3ShapeId, b3Vec3, b3Vec3, C_FLOAT, b3Vec3, C_FLOAT, C_FLOAT, C_BOOL8})
public procedure b3Shape_ApplyBuoyancy(sequence shapeId, sequence waterNormal, sequence waterPosition, atom density, sequence waterVelocity, atom linearDrag, atom angularDrag, atom wake)
	c_proc(b3Shape_ApplyBuoyancy_, {shapeId, waterNormal, waterPosition, density, waterVelocity, linearDrag, angularDrag, wake})
end procedure

constant b3DestroyJoint_ = define_c_proc(lib_, "b3DestroyJoint", {b3JointId, C_BOOL8})
public procedure b3DestroyJoint(sequence jointId, atom wakeAttached)
	c_proc(b3DestroyJoint_, {jointId, wakeAttached})
end procedure

constant b3Joint_IsValid_ = define_c_func(lib_, "b3Joint_IsValid", {b3JointId}, C_BOOL8)
public function b3Joint_IsValid(sequence id)
	return c_func(b3Joint_IsValid_, {id})
end function

constant b3Joint_GetType_ = define_c_func(lib_, "b3Joint_GetType", {b3JointId}, C_UINT)
public function b3Joint_GetType(sequence jointId)
	return c_func(b3Joint_GetType_, {jointId})
end function

constant b3Joint_GetBodyA_ = define_c_func(lib_, "b3Joint_GetBodyA", {b3JointId}, b3BodyId)
public function b3Joint_GetBodyA(sequence jointId)
	return c_func(b3Joint_GetBodyA_, {jointId})
end function

constant b3Joint_GetBodyB_ = define_c_func(lib_, "b3Joint_GetBodyB", {b3JointId}, b3BodyId)
public function b3Joint_GetBodyB(sequence jointId)
	return c_func(b3Joint_GetBodyB_, {jointId})
end function

constant b3Joint_GetWorld_ = define_c_func(lib_, "b3Joint_GetWorld", {b3JointId}, b3WorldId)
public function b3Joint_GetWorld(sequence jointId)
	return c_func(b3Joint_GetWorld_, {jointId})
end function

constant b3Joint_SetLocalFrameA_ = define_c_proc(lib_, "b3Joint_SetLocalFrameA", {b3JointId, b3Transform})
public procedure b3Joint_SetLocalFrameA(sequence jointId, sequence localFrame)
	c_proc(b3Joint_SetLocalFrameA_, {jointId, localFrame})
end procedure

constant b3Joint_GetLocalFrameA_ = define_c_func(lib_, "b3Joint_GetLocalFrameA", {b3JointId}, b3Transform)
public function b3Joint_GetLocalFrameA(sequence jointId)
	return c_func(b3Joint_GetLocalFrameA_, {jointId})
end function

constant b3Joint_SetLocalFrameB_ = define_c_proc(lib_, "b3Joint_SetLocalFrameB", {b3JointId, b3Transform})
public procedure b3Joint_SetLocalFrameB(sequence jointId, sequence localFrame)
	c_proc(b3Joint_SetLocalFrameB_, {jointId, localFrame})
end procedure

constant b3Joint_GetLocalFrameB_ = define_c_func(lib_, "b3Joint_GetLocalFrameB", {b3JointId}, b3Transform)
public function b3Joint_GetLocalFrameB(sequence jointId)
	return c_func(b3Joint_GetLocalFrameB_, {jointId})
end function

constant b3Joint_SetCollideConnected_ = define_c_proc(lib_, "b3Joint_SetCollideConnected", {b3JointId, C_BOOL8})
public procedure b3Joint_SetCollideConnected(sequence jointId, atom shouldCollide)
	c_proc(b3Joint_SetCollideConnected_, {jointId, shouldCollide})
end procedure

constant b3Joint_GetCollideConnected_ = define_c_func(lib_, "b3Joint_GetCollideConnected", {b3JointId}, C_BOOL8)
public function b3Joint_GetCollideConnected(sequence jointId)
	return c_func(b3Joint_GetCollideConnected_, {jointId})
end function

constant b3Joint_SetUserData_ = define_c_proc(lib_, "b3Joint_SetUserData", {b3JointId, C_POINTER})
public procedure b3Joint_SetUserData(sequence jointId, atom userData)
	c_proc(b3Joint_SetUserData_, {jointId, userData})
end procedure

constant b3Joint_GetUserData_ = define_c_func(lib_, "b3Joint_GetUserData", {b3JointId}, C_POINTER)
public function b3Joint_GetUserData(sequence jointId)
	return c_func(b3Joint_GetUserData_, {jointId})
end function

constant b3Joint_WakeBodies_ = define_c_proc(lib_, "b3Joint_WakeBodies", {b3JointId})
public procedure b3Joint_WakeBodies(sequence jointId)
	c_proc(b3Joint_WakeBodies_, {jointId})
end procedure

constant b3Joint_IsAwake_ = define_c_func(lib_, "b3Joint_IsAwake", {b3JointId}, C_BOOL8)
public function b3Joint_IsAwake(sequence jointId)
	return c_func(b3Joint_IsAwake_, {jointId})
end function

constant b3Joint_GetConstraintForce_ = define_c_func(lib_, "b3Joint_GetConstraintForce", {b3JointId}, b3Vec3)
public function b3Joint_GetConstraintForce(sequence jointId)
	return c_func(b3Joint_GetConstraintForce_, {jointId})
end function

constant b3Joint_GetConstraintTorque_ = define_c_func(lib_, "b3Joint_GetConstraintTorque", {b3JointId}, b3Vec3)
public function b3Joint_GetConstraintTorque(sequence jointId)
	return c_func(b3Joint_GetConstraintTorque_, {jointId})
end function

constant b3Joint_GetLinearSeparation_ = define_c_func(lib_, "b3Joint_GetLinearSeparation", {b3JointId}, C_FLOAT)
public function b3Joint_GetLinearSeparation(sequence jointId)
	return c_func(b3Joint_GetLinearSeparation_, {jointId})
end function

constant b3Joint_GetAngularSeparation_ = define_c_func(lib_, "b3Joint_GetAngularSeparation", {b3JointId}, C_FLOAT)
public function b3Joint_GetAngularSeparation(sequence jointId)
	return c_func(b3Joint_GetAngularSeparation_, {jointId})
end function

constant b3Joint_SetConstraintTuning_ = define_c_proc(lib_, "b3Joint_SetConstraintTuning", {b3JointId, C_FLOAT, C_FLOAT})
public procedure b3Joint_SetConstraintTuning(sequence jointId, atom hertz, atom dampingRatio)
	c_proc(b3Joint_SetConstraintTuning_, {jointId, hertz, dampingRatio})
end procedure

constant b3Joint_GetConstraintTuning_ = define_c_proc(lib_, "b3Joint_GetConstraintTuning", {b3JointId, C_POINTER, C_POINTER})
public procedure b3Joint_GetConstraintTuning(sequence jointId, atom hertz, atom dampingRatio)
	c_proc(b3Joint_GetConstraintTuning_, {jointId, hertz, dampingRatio})
end procedure

constant b3Joint_SetForceThreshold_ = define_c_proc(lib_, "b3Joint_SetForceThreshold", {b3JointId, C_FLOAT})
public procedure b3Joint_SetForceThreshold(sequence jointId, atom threshold)
	c_proc(b3Joint_SetForceThreshold_, {jointId, threshold})
end procedure

constant b3Joint_GetForceThreshold_ = define_c_func(lib_, "b3Joint_GetForceThreshold", {b3JointId}, C_FLOAT)
public function b3Joint_GetForceThreshold(sequence jointId)
	return c_func(b3Joint_GetForceThreshold_, {jointId})
end function

constant b3Joint_SetTorqueThreshold_ = define_c_proc(lib_, "b3Joint_SetTorqueThreshold", {b3JointId, C_FLOAT})
public procedure b3Joint_SetTorqueThreshold(sequence jointId, atom threshold)
	c_proc(b3Joint_SetTorqueThreshold_, {jointId, threshold})
end procedure

constant b3Joint_GetTorqueThreshold_ = define_c_func(lib_, "b3Joint_GetTorqueThreshold", {b3JointId}, C_FLOAT)
public function b3Joint_GetTorqueThreshold(sequence jointId)
	return c_func(b3Joint_GetTorqueThreshold_, {jointId})
end function

constant b3CreateParallelJoint_ = define_c_func(lib_, "b3CreateParallelJoint", {b3WorldId, {b3ParallelJointDef}}, b3JointId)
public function b3CreateParallelJoint(sequence worldId, object def)
	return c_func(b3CreateParallelJoint_, {worldId, structs_(def, 2)})
end function

constant b3ParallelJoint_SetSpringHertz_ = define_c_proc(lib_, "b3ParallelJoint_SetSpringHertz", {b3JointId, C_FLOAT})
public procedure b3ParallelJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b3ParallelJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b3ParallelJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b3ParallelJoint_SetSpringDampingRatio", {b3JointId, C_FLOAT})
public procedure b3ParallelJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3ParallelJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3ParallelJoint_GetSpringHertz_ = define_c_func(lib_, "b3ParallelJoint_GetSpringHertz", {b3JointId}, C_FLOAT)
public function b3ParallelJoint_GetSpringHertz(sequence jointId)
	return c_func(b3ParallelJoint_GetSpringHertz_, {jointId})
end function

constant b3ParallelJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b3ParallelJoint_GetSpringDampingRatio", {b3JointId}, C_FLOAT)
public function b3ParallelJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b3ParallelJoint_GetSpringDampingRatio_, {jointId})
end function

constant b3ParallelJoint_SetMaxTorque_ = define_c_proc(lib_, "b3ParallelJoint_SetMaxTorque", {b3JointId, C_FLOAT})
public procedure b3ParallelJoint_SetMaxTorque(sequence jointId, atom force)
	c_proc(b3ParallelJoint_SetMaxTorque_, {jointId, force})
end procedure

constant b3ParallelJoint_GetMaxTorque_ = define_c_func(lib_, "b3ParallelJoint_GetMaxTorque", {b3JointId}, C_FLOAT)
public function b3ParallelJoint_GetMaxTorque(sequence jointId)
	return c_func(b3ParallelJoint_GetMaxTorque_, {jointId})
end function

constant b3CreateMotionLockJoint_ = define_c_func(lib_, "b3CreateMotionLockJoint", {b3WorldId, {b3MotionLockJointDef}}, b3JointId)
public function b3CreateMotionLockJoint(sequence worldId, object def)
	return c_func(b3CreateMotionLockJoint_, {worldId, structs_(def, 2)})
end function

constant b3MotionLockJoint_EnableLinearLock_ = define_c_proc(lib_, "b3MotionLockJoint_EnableLinearLock", {b3JointId, C_INT, C_BOOL8})
public procedure b3MotionLockJoint_EnableLinearLock(sequence jointId, atom axis, atom flag)
	c_proc(b3MotionLockJoint_EnableLinearLock_, {jointId, axis, flag})
end procedure

constant b3MotionLockJoint_IsLinearLockEnabled_ = define_c_func(lib_, "b3MotionLockJoint_IsLinearLockEnabled", {b3JointId, C_INT}, C_BOOL8)
public function b3MotionLockJoint_IsLinearLockEnabled(sequence jointId, atom axis)
	return c_func(b3MotionLockJoint_IsLinearLockEnabled_, {jointId, axis})
end function

constant b3MotionLockJoint_EnableAngularLock_ = define_c_proc(lib_, "b3MotionLockJoint_EnableAngularLock", {b3JointId, C_BOOL8})
public procedure b3MotionLockJoint_EnableAngularLock(sequence jointId, atom flag)
	c_proc(b3MotionLockJoint_EnableAngularLock_, {jointId, flag})
end procedure

constant b3MotionLockJoint_IsAngularLockEnabled_ = define_c_func(lib_, "b3MotionLockJoint_IsAngularLockEnabled", {b3JointId}, C_BOOL8)
public function b3MotionLockJoint_IsAngularLockEnabled(sequence jointId)
	return c_func(b3MotionLockJoint_IsAngularLockEnabled_, {jointId})
end function

constant b3CreateDistanceJoint_ = define_c_func(lib_, "b3CreateDistanceJoint", {b3WorldId, {b3DistanceJointDef}}, b3JointId)
public function b3CreateDistanceJoint(sequence worldId, object def)
	return c_func(b3CreateDistanceJoint_, {worldId, structs_(def, 2)})
end function

constant b3DistanceJoint_SetLength_ = define_c_proc(lib_, "b3DistanceJoint_SetLength", {b3JointId, C_FLOAT})
public procedure b3DistanceJoint_SetLength(sequence jointId, atom length_)
	c_proc(b3DistanceJoint_SetLength_, {jointId, length_})
end procedure

constant b3DistanceJoint_GetLength_ = define_c_func(lib_, "b3DistanceJoint_GetLength", {b3JointId}, C_FLOAT)
public function b3DistanceJoint_GetLength(sequence jointId)
	return c_func(b3DistanceJoint_GetLength_, {jointId})
end function

constant b3DistanceJoint_EnableSpring_ = define_c_proc(lib_, "b3DistanceJoint_EnableSpring", {b3JointId, C_BOOL8})
public procedure b3DistanceJoint_EnableSpring(sequence jointId, atom enableSpring)
	c_proc(b3DistanceJoint_EnableSpring_, {jointId, enableSpring})
end procedure

constant b3DistanceJoint_IsSpringEnabled_ = define_c_func(lib_, "b3DistanceJoint_IsSpringEnabled", {b3JointId}, C_BOOL8)
public function b3DistanceJoint_IsSpringEnabled(sequence jointId)
	return c_func(b3DistanceJoint_IsSpringEnabled_, {jointId})
end function

constant b3DistanceJoint_SetSpringForceRange_ = define_c_proc(lib_, "b3DistanceJoint_SetSpringForceRange", {b3JointId, C_FLOAT, C_FLOAT})
public procedure b3DistanceJoint_SetSpringForceRange(sequence jointId, atom lowerForce, atom upperForce)
	c_proc(b3DistanceJoint_SetSpringForceRange_, {jointId, lowerForce, upperForce})
end procedure

constant b3DistanceJoint_GetSpringForceRange_ = define_c_proc(lib_, "b3DistanceJoint_GetSpringForceRange", {b3JointId, C_POINTER, C_POINTER})
public procedure b3DistanceJoint_GetSpringForceRange(sequence jointId, atom lowerForce, atom upperForce)
	c_proc(b3DistanceJoint_GetSpringForceRange_, {jointId, lowerForce, upperForce})
end procedure

constant b3DistanceJoint_SetSpringHertz_ = define_c_proc(lib_, "b3DistanceJoint_SetSpringHertz", {b3JointId, C_FLOAT})
public procedure b3DistanceJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b3DistanceJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b3DistanceJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b3DistanceJoint_SetSpringDampingRatio", {b3JointId, C_FLOAT})
public procedure b3DistanceJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3DistanceJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3DistanceJoint_GetSpringHertz_ = define_c_func(lib_, "b3DistanceJoint_GetSpringHertz", {b3JointId}, C_FLOAT)
public function b3DistanceJoint_GetSpringHertz(sequence jointId)
	return c_func(b3DistanceJoint_GetSpringHertz_, {jointId})
end function

constant b3DistanceJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b3DistanceJoint_GetSpringDampingRatio", {b3JointId}, C_FLOAT)
public function b3DistanceJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b3DistanceJoint_GetSpringDampingRatio_, {jointId})
end function

constant b3DistanceJoint_EnableLimit_ = define_c_proc(lib_, "b3DistanceJoint_EnableLimit", {b3JointId, C_BOOL8})
public procedure b3DistanceJoint_EnableLimit(sequence jointId, atom enableLimit)
	c_proc(b3DistanceJoint_EnableLimit_, {jointId, enableLimit})
end procedure

constant b3DistanceJoint_IsLimitEnabled_ = define_c_func(lib_, "b3DistanceJoint_IsLimitEnabled", {b3JointId}, C_BOOL8)
public function b3DistanceJoint_IsLimitEnabled(sequence jointId)
	return c_func(b3DistanceJoint_IsLimitEnabled_, {jointId})
end function

constant b3DistanceJoint_SetLengthRange_ = define_c_proc(lib_, "b3DistanceJoint_SetLengthRange", {b3JointId, C_FLOAT, C_FLOAT})
public procedure b3DistanceJoint_SetLengthRange(sequence jointId, atom minLength, atom maxLength)
	c_proc(b3DistanceJoint_SetLengthRange_, {jointId, minLength, maxLength})
end procedure

constant b3DistanceJoint_GetMinLength_ = define_c_func(lib_, "b3DistanceJoint_GetMinLength", {b3JointId}, C_FLOAT)
public function b3DistanceJoint_GetMinLength(sequence jointId)
	return c_func(b3DistanceJoint_GetMinLength_, {jointId})
end function

constant b3DistanceJoint_GetMaxLength_ = define_c_func(lib_, "b3DistanceJoint_GetMaxLength", {b3JointId}, C_FLOAT)
public function b3DistanceJoint_GetMaxLength(sequence jointId)
	return c_func(b3DistanceJoint_GetMaxLength_, {jointId})
end function

constant b3DistanceJoint_GetCurrentLength_ = define_c_func(lib_, "b3DistanceJoint_GetCurrentLength", {b3JointId}, C_FLOAT)
public function b3DistanceJoint_GetCurrentLength(sequence jointId)
	return c_func(b3DistanceJoint_GetCurrentLength_, {jointId})
end function

constant b3DistanceJoint_EnableMotor_ = define_c_proc(lib_, "b3DistanceJoint_EnableMotor", {b3JointId, C_BOOL8})
public procedure b3DistanceJoint_EnableMotor(sequence jointId, atom enableMotor)
	c_proc(b3DistanceJoint_EnableMotor_, {jointId, enableMotor})
end procedure

constant b3DistanceJoint_IsMotorEnabled_ = define_c_func(lib_, "b3DistanceJoint_IsMotorEnabled", {b3JointId}, C_BOOL8)
public function b3DistanceJoint_IsMotorEnabled(sequence jointId)
	return c_func(b3DistanceJoint_IsMotorEnabled_, {jointId})
end function

constant b3DistanceJoint_SetMotorSpeed_ = define_c_proc(lib_, "b3DistanceJoint_SetMotorSpeed", {b3JointId, C_FLOAT})
public procedure b3DistanceJoint_SetMotorSpeed(sequence jointId, atom motorSpeed)
	c_proc(b3DistanceJoint_SetMotorSpeed_, {jointId, motorSpeed})
end procedure

constant b3DistanceJoint_GetMotorSpeed_ = define_c_func(lib_, "b3DistanceJoint_GetMotorSpeed", {b3JointId}, C_FLOAT)
public function b3DistanceJoint_GetMotorSpeed(sequence jointId)
	return c_func(b3DistanceJoint_GetMotorSpeed_, {jointId})
end function

constant b3DistanceJoint_SetMaxMotorForce_ = define_c_proc(lib_, "b3DistanceJoint_SetMaxMotorForce", {b3JointId, C_FLOAT})
public procedure b3DistanceJoint_SetMaxMotorForce(sequence jointId, atom force)
	c_proc(b3DistanceJoint_SetMaxMotorForce_, {jointId, force})
end procedure

constant b3DistanceJoint_GetMaxMotorForce_ = define_c_func(lib_, "b3DistanceJoint_GetMaxMotorForce", {b3JointId}, C_FLOAT)
public function b3DistanceJoint_GetMaxMotorForce(sequence jointId)
	return c_func(b3DistanceJoint_GetMaxMotorForce_, {jointId})
end function

constant b3DistanceJoint_GetMotorForce_ = define_c_func(lib_, "b3DistanceJoint_GetMotorForce", {b3JointId}, C_FLOAT)
public function b3DistanceJoint_GetMotorForce(sequence jointId)
	return c_func(b3DistanceJoint_GetMotorForce_, {jointId})
end function

constant b3CreateMotorJoint_ = define_c_func(lib_, "b3CreateMotorJoint", {b3WorldId, {b3MotorJointDef}}, b3JointId)
public function b3CreateMotorJoint(sequence worldId, object def)
	return c_func(b3CreateMotorJoint_, {worldId, structs_(def, 2)})
end function

constant b3MotorJoint_SetLinearVelocity_ = define_c_proc(lib_, "b3MotorJoint_SetLinearVelocity", {b3JointId, b3Vec3})
public procedure b3MotorJoint_SetLinearVelocity(sequence jointId, sequence velocity)
	c_proc(b3MotorJoint_SetLinearVelocity_, {jointId, velocity})
end procedure

constant b3MotorJoint_GetLinearVelocity_ = define_c_func(lib_, "b3MotorJoint_GetLinearVelocity", {b3JointId}, b3Vec3)
public function b3MotorJoint_GetLinearVelocity(sequence jointId)
	return c_func(b3MotorJoint_GetLinearVelocity_, {jointId})
end function

constant b3MotorJoint_SetAngularVelocity_ = define_c_proc(lib_, "b3MotorJoint_SetAngularVelocity", {b3JointId, b3Vec3})
public procedure b3MotorJoint_SetAngularVelocity(sequence jointId, sequence velocity)
	c_proc(b3MotorJoint_SetAngularVelocity_, {jointId, velocity})
end procedure

constant b3MotorJoint_GetAngularVelocity_ = define_c_func(lib_, "b3MotorJoint_GetAngularVelocity", {b3JointId}, b3Vec3)
public function b3MotorJoint_GetAngularVelocity(sequence jointId)
	return c_func(b3MotorJoint_GetAngularVelocity_, {jointId})
end function

constant b3MotorJoint_SetMaxVelocityForce_ = define_c_proc(lib_, "b3MotorJoint_SetMaxVelocityForce", {b3JointId, C_FLOAT})
public procedure b3MotorJoint_SetMaxVelocityForce(sequence jointId, atom maxForce)
	c_proc(b3MotorJoint_SetMaxVelocityForce_, {jointId, maxForce})
end procedure

constant b3MotorJoint_GetMaxVelocityForce_ = define_c_func(lib_, "b3MotorJoint_GetMaxVelocityForce", {b3JointId}, C_FLOAT)
public function b3MotorJoint_GetMaxVelocityForce(sequence jointId)
	return c_func(b3MotorJoint_GetMaxVelocityForce_, {jointId})
end function

constant b3MotorJoint_SetMaxVelocityTorque_ = define_c_proc(lib_, "b3MotorJoint_SetMaxVelocityTorque", {b3JointId, C_FLOAT})
public procedure b3MotorJoint_SetMaxVelocityTorque(sequence jointId, atom maxTorque)
	c_proc(b3MotorJoint_SetMaxVelocityTorque_, {jointId, maxTorque})
end procedure

constant b3MotorJoint_GetMaxVelocityTorque_ = define_c_func(lib_, "b3MotorJoint_GetMaxVelocityTorque", {b3JointId}, C_FLOAT)
public function b3MotorJoint_GetMaxVelocityTorque(sequence jointId)
	return c_func(b3MotorJoint_GetMaxVelocityTorque_, {jointId})
end function

constant b3MotorJoint_SetLinearHertz_ = define_c_proc(lib_, "b3MotorJoint_SetLinearHertz", {b3JointId, C_FLOAT})
public procedure b3MotorJoint_SetLinearHertz(sequence jointId, atom hertz)
	c_proc(b3MotorJoint_SetLinearHertz_, {jointId, hertz})
end procedure

constant b3MotorJoint_GetLinearHertz_ = define_c_func(lib_, "b3MotorJoint_GetLinearHertz", {b3JointId}, C_FLOAT)
public function b3MotorJoint_GetLinearHertz(sequence jointId)
	return c_func(b3MotorJoint_GetLinearHertz_, {jointId})
end function

constant b3MotorJoint_SetLinearDampingRatio_ = define_c_proc(lib_, "b3MotorJoint_SetLinearDampingRatio", {b3JointId, C_FLOAT})
public procedure b3MotorJoint_SetLinearDampingRatio(sequence jointId, atom damping)
	c_proc(b3MotorJoint_SetLinearDampingRatio_, {jointId, damping})
end procedure

constant b3MotorJoint_GetLinearDampingRatio_ = define_c_func(lib_, "b3MotorJoint_GetLinearDampingRatio", {b3JointId}, C_FLOAT)
public function b3MotorJoint_GetLinearDampingRatio(sequence jointId)
	return c_func(b3MotorJoint_GetLinearDampingRatio_, {jointId})
end function

constant b3MotorJoint_SetAngularHertz_ = define_c_proc(lib_, "b3MotorJoint_SetAngularHertz", {b3JointId, C_FLOAT})
public procedure b3MotorJoint_SetAngularHertz(sequence jointId, atom hertz)
	c_proc(b3MotorJoint_SetAngularHertz_, {jointId, hertz})
end procedure

constant b3MotorJoint_GetAngularHertz_ = define_c_func(lib_, "b3MotorJoint_GetAngularHertz", {b3JointId}, C_FLOAT)
public function b3MotorJoint_GetAngularHertz(sequence jointId)
	return c_func(b3MotorJoint_GetAngularHertz_, {jointId})
end function

constant b3MotorJoint_SetAngularDampingRatio_ = define_c_proc(lib_, "b3MotorJoint_SetAngularDampingRatio", {b3JointId, C_FLOAT})
public procedure b3MotorJoint_SetAngularDampingRatio(sequence jointId, atom damping)
	c_proc(b3MotorJoint_SetAngularDampingRatio_, {jointId, damping})
end procedure

constant b3MotorJoint_GetAngularDampingRatio_ = define_c_func(lib_, "b3MotorJoint_GetAngularDampingRatio", {b3JointId}, C_FLOAT)
public function b3MotorJoint_GetAngularDampingRatio(sequence jointId)
	return c_func(b3MotorJoint_GetAngularDampingRatio_, {jointId})
end function

constant b3MotorJoint_SetMaxSpringForce_ = define_c_proc(lib_, "b3MotorJoint_SetMaxSpringForce", {b3JointId, C_FLOAT})
public procedure b3MotorJoint_SetMaxSpringForce(sequence jointId, atom maxForce)
	c_proc(b3MotorJoint_SetMaxSpringForce_, {jointId, maxForce})
end procedure

constant b3MotorJoint_GetMaxSpringForce_ = define_c_func(lib_, "b3MotorJoint_GetMaxSpringForce", {b3JointId}, C_FLOAT)
public function b3MotorJoint_GetMaxSpringForce(sequence jointId)
	return c_func(b3MotorJoint_GetMaxSpringForce_, {jointId})
end function

constant b3MotorJoint_SetMaxSpringTorque_ = define_c_proc(lib_, "b3MotorJoint_SetMaxSpringTorque", {b3JointId, C_FLOAT})
public procedure b3MotorJoint_SetMaxSpringTorque(sequence jointId, atom maxTorque)
	c_proc(b3MotorJoint_SetMaxSpringTorque_, {jointId, maxTorque})
end procedure

constant b3MotorJoint_GetMaxSpringTorque_ = define_c_func(lib_, "b3MotorJoint_GetMaxSpringTorque", {b3JointId}, C_FLOAT)
public function b3MotorJoint_GetMaxSpringTorque(sequence jointId)
	return c_func(b3MotorJoint_GetMaxSpringTorque_, {jointId})
end function

constant b3CreateMoverJoint_ = define_c_func(lib_, "b3CreateMoverJoint", {b3WorldId, {b3MoverJointDef}}, b3JointId)
public function b3CreateMoverJoint(sequence worldId, object def)
	return c_func(b3CreateMoverJoint_, {worldId, structs_(def, 2)})
end function

constant b3MoverJoint_SetLinearVelocity_ = define_c_proc(lib_, "b3MoverJoint_SetLinearVelocity", {b3JointId, b3Vec3})
public procedure b3MoverJoint_SetLinearVelocity(sequence jointId, sequence velocity)
	c_proc(b3MoverJoint_SetLinearVelocity_, {jointId, velocity})
end procedure

constant b3MoverJoint_GetLinearVelocity_ = define_c_func(lib_, "b3MoverJoint_GetLinearVelocity", {b3JointId}, b3Vec3)
public function b3MoverJoint_GetLinearVelocity(sequence jointId)
	return c_func(b3MoverJoint_GetLinearVelocity_, {jointId})
end function

constant b3MoverJoint_SetMaxVelocityForce_ = define_c_proc(lib_, "b3MoverJoint_SetMaxVelocityForce", {b3JointId, C_FLOAT})
public procedure b3MoverJoint_SetMaxVelocityForce(sequence jointId, atom maxForce)
	c_proc(b3MoverJoint_SetMaxVelocityForce_, {jointId, maxForce})
end procedure

constant b3MoverJoint_GetMaxVelocityForce_ = define_c_func(lib_, "b3MoverJoint_GetMaxVelocityForce", {b3JointId}, C_FLOAT)
public function b3MoverJoint_GetMaxVelocityForce(sequence jointId)
	return c_func(b3MoverJoint_GetMaxVelocityForce_, {jointId})
end function

constant b3CreatePogoJoint_ = define_c_func(lib_, "b3CreatePogoJoint", {b3WorldId, {b3PogoJointDef}}, b3JointId)
public function b3CreatePogoJoint(sequence worldId, object def)
	return c_func(b3CreatePogoJoint_, {worldId, structs_(def, 2)})
end function

constant b3PogoJoint_SetRestLength_ = define_c_proc(lib_, "b3PogoJoint_SetRestLength", {b3JointId, C_FLOAT})
public procedure b3PogoJoint_SetRestLength(sequence jointId, atom length_)
	c_proc(b3PogoJoint_SetRestLength_, {jointId, length_})
end procedure

constant b3PogoJoint_GetRestLength_ = define_c_func(lib_, "b3PogoJoint_GetRestLength", {b3JointId}, C_FLOAT)
public function b3PogoJoint_GetRestLength(sequence jointId)
	return c_func(b3PogoJoint_GetRestLength_, {jointId})
end function

constant b3PogoJoint_SetSpringHertz_ = define_c_proc(lib_, "b3PogoJoint_SetSpringHertz", {b3JointId, C_FLOAT})
public procedure b3PogoJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b3PogoJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b3PogoJoint_GetSpringHertz_ = define_c_func(lib_, "b3PogoJoint_GetSpringHertz", {b3JointId}, C_FLOAT)
public function b3PogoJoint_GetSpringHertz(sequence jointId)
	return c_func(b3PogoJoint_GetSpringHertz_, {jointId})
end function

constant b3PogoJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b3PogoJoint_SetSpringDampingRatio", {b3JointId, C_FLOAT})
public procedure b3PogoJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3PogoJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3PogoJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b3PogoJoint_GetSpringDampingRatio", {b3JointId}, C_FLOAT)
public function b3PogoJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b3PogoJoint_GetSpringDampingRatio_, {jointId})
end function

constant b3PogoJoint_SetMaxTensionForce_ = define_c_proc(lib_, "b3PogoJoint_SetMaxTensionForce", {b3JointId, C_FLOAT})
public procedure b3PogoJoint_SetMaxTensionForce(sequence jointId, atom force)
	c_proc(b3PogoJoint_SetMaxTensionForce_, {jointId, force})
end procedure

constant b3PogoJoint_GetMaxTensionForce_ = define_c_func(lib_, "b3PogoJoint_GetMaxTensionForce", {b3JointId}, C_FLOAT)
public function b3PogoJoint_GetMaxTensionForce(sequence jointId)
	return c_func(b3PogoJoint_GetMaxTensionForce_, {jointId})
end function

constant b3PogoJoint_SetMaxCompressionForce_ = define_c_proc(lib_, "b3PogoJoint_SetMaxCompressionForce", {b3JointId, C_FLOAT})
public procedure b3PogoJoint_SetMaxCompressionForce(sequence jointId, atom force)
	c_proc(b3PogoJoint_SetMaxCompressionForce_, {jointId, force})
end procedure

constant b3PogoJoint_GetMaxCompressionForce_ = define_c_func(lib_, "b3PogoJoint_GetMaxCompressionForce", {b3JointId}, C_FLOAT)
public function b3PogoJoint_GetMaxCompressionForce(sequence jointId)
	return c_func(b3PogoJoint_GetMaxCompressionForce_, {jointId})
end function

constant b3PogoJoint_SetNormal_ = define_c_proc(lib_, "b3PogoJoint_SetNormal", {b3JointId, b3Vec3})
public procedure b3PogoJoint_SetNormal(sequence jointId, sequence normal)
	c_proc(b3PogoJoint_SetNormal_, {jointId, normal})
end procedure

constant b3PogoJoint_GetNormal_ = define_c_func(lib_, "b3PogoJoint_GetNormal", {b3JointId}, b3Vec3)
public function b3PogoJoint_GetNormal(sequence jointId)
	return c_func(b3PogoJoint_GetNormal_, {jointId})
end function

constant b3PogoJoint_GetCurrentLength_ = define_c_func(lib_, "b3PogoJoint_GetCurrentLength", {b3JointId}, C_FLOAT)
public function b3PogoJoint_GetCurrentLength(sequence jointId)
	return c_func(b3PogoJoint_GetCurrentLength_, {jointId})
end function

constant b3PogoJoint_GetCurrentSpeed_ = define_c_func(lib_, "b3PogoJoint_GetCurrentSpeed", {b3JointId}, C_FLOAT)
public function b3PogoJoint_GetCurrentSpeed(sequence jointId)
	return c_func(b3PogoJoint_GetCurrentSpeed_, {jointId})
end function

constant b3PogoJoint_GetImpulse_ = define_c_func(lib_, "b3PogoJoint_GetImpulse", {b3JointId}, C_FLOAT)
public function b3PogoJoint_GetImpulse(sequence jointId)
	return c_func(b3PogoJoint_GetImpulse_, {jointId})
end function

constant b3CreateFilterJoint_ = define_c_func(lib_, "b3CreateFilterJoint", {b3WorldId, {b3FilterJointDef}}, b3JointId)
public function b3CreateFilterJoint(sequence worldId, object def)
	return c_func(b3CreateFilterJoint_, {worldId, structs_(def, 2)})
end function

constant b3CreatePrismaticJoint_ = define_c_func(lib_, "b3CreatePrismaticJoint", {b3WorldId, {b3PrismaticJointDef}}, b3JointId)
public function b3CreatePrismaticJoint(sequence worldId, object def)
	return c_func(b3CreatePrismaticJoint_, {worldId, structs_(def, 2)})
end function

constant b3PrismaticJoint_EnableSpring_ = define_c_proc(lib_, "b3PrismaticJoint_EnableSpring", {b3JointId, C_BOOL8})
public procedure b3PrismaticJoint_EnableSpring(sequence jointId, atom enableSpring)
	c_proc(b3PrismaticJoint_EnableSpring_, {jointId, enableSpring})
end procedure

constant b3PrismaticJoint_IsSpringEnabled_ = define_c_func(lib_, "b3PrismaticJoint_IsSpringEnabled", {b3JointId}, C_BOOL8)
public function b3PrismaticJoint_IsSpringEnabled(sequence jointId)
	return c_func(b3PrismaticJoint_IsSpringEnabled_, {jointId})
end function

constant b3PrismaticJoint_SetSpringHertz_ = define_c_proc(lib_, "b3PrismaticJoint_SetSpringHertz", {b3JointId, C_FLOAT})
public procedure b3PrismaticJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b3PrismaticJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b3PrismaticJoint_GetSpringHertz_ = define_c_func(lib_, "b3PrismaticJoint_GetSpringHertz", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetSpringHertz(sequence jointId)
	return c_func(b3PrismaticJoint_GetSpringHertz_, {jointId})
end function

constant b3PrismaticJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b3PrismaticJoint_SetSpringDampingRatio", {b3JointId, C_FLOAT})
public procedure b3PrismaticJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3PrismaticJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3PrismaticJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b3PrismaticJoint_GetSpringDampingRatio", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b3PrismaticJoint_GetSpringDampingRatio_, {jointId})
end function

constant b3PrismaticJoint_SetTargetTranslation_ = define_c_proc(lib_, "b3PrismaticJoint_SetTargetTranslation", {b3JointId, C_FLOAT})
public procedure b3PrismaticJoint_SetTargetTranslation(sequence jointId, atom targetTranslation)
	c_proc(b3PrismaticJoint_SetTargetTranslation_, {jointId, targetTranslation})
end procedure

constant b3PrismaticJoint_GetTargetTranslation_ = define_c_func(lib_, "b3PrismaticJoint_GetTargetTranslation", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetTargetTranslation(sequence jointId)
	return c_func(b3PrismaticJoint_GetTargetTranslation_, {jointId})
end function

constant b3PrismaticJoint_EnableLimit_ = define_c_proc(lib_, "b3PrismaticJoint_EnableLimit", {b3JointId, C_BOOL8})
public procedure b3PrismaticJoint_EnableLimit(sequence jointId, atom enableLimit)
	c_proc(b3PrismaticJoint_EnableLimit_, {jointId, enableLimit})
end procedure

constant b3PrismaticJoint_IsLimitEnabled_ = define_c_func(lib_, "b3PrismaticJoint_IsLimitEnabled", {b3JointId}, C_BOOL8)
public function b3PrismaticJoint_IsLimitEnabled(sequence jointId)
	return c_func(b3PrismaticJoint_IsLimitEnabled_, {jointId})
end function

constant b3PrismaticJoint_GetLowerLimit_ = define_c_func(lib_, "b3PrismaticJoint_GetLowerLimit", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetLowerLimit(sequence jointId)
	return c_func(b3PrismaticJoint_GetLowerLimit_, {jointId})
end function

constant b3PrismaticJoint_GetUpperLimit_ = define_c_func(lib_, "b3PrismaticJoint_GetUpperLimit", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetUpperLimit(sequence jointId)
	return c_func(b3PrismaticJoint_GetUpperLimit_, {jointId})
end function

constant b3PrismaticJoint_SetLimits_ = define_c_proc(lib_, "b3PrismaticJoint_SetLimits", {b3JointId, C_FLOAT, C_FLOAT})
public procedure b3PrismaticJoint_SetLimits(sequence jointId, atom lower, atom upper)
	c_proc(b3PrismaticJoint_SetLimits_, {jointId, lower, upper})
end procedure

constant b3PrismaticJoint_EnableMotor_ = define_c_proc(lib_, "b3PrismaticJoint_EnableMotor", {b3JointId, C_BOOL8})
public procedure b3PrismaticJoint_EnableMotor(sequence jointId, atom enableMotor)
	c_proc(b3PrismaticJoint_EnableMotor_, {jointId, enableMotor})
end procedure

constant b3PrismaticJoint_IsMotorEnabled_ = define_c_func(lib_, "b3PrismaticJoint_IsMotorEnabled", {b3JointId}, C_BOOL8)
public function b3PrismaticJoint_IsMotorEnabled(sequence jointId)
	return c_func(b3PrismaticJoint_IsMotorEnabled_, {jointId})
end function

constant b3PrismaticJoint_SetMotorSpeed_ = define_c_proc(lib_, "b3PrismaticJoint_SetMotorSpeed", {b3JointId, C_FLOAT})
public procedure b3PrismaticJoint_SetMotorSpeed(sequence jointId, atom motorSpeed)
	c_proc(b3PrismaticJoint_SetMotorSpeed_, {jointId, motorSpeed})
end procedure

constant b3PrismaticJoint_GetMotorSpeed_ = define_c_func(lib_, "b3PrismaticJoint_GetMotorSpeed", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetMotorSpeed(sequence jointId)
	return c_func(b3PrismaticJoint_GetMotorSpeed_, {jointId})
end function

constant b3PrismaticJoint_SetMaxMotorForce_ = define_c_proc(lib_, "b3PrismaticJoint_SetMaxMotorForce", {b3JointId, C_FLOAT})
public procedure b3PrismaticJoint_SetMaxMotorForce(sequence jointId, atom force)
	c_proc(b3PrismaticJoint_SetMaxMotorForce_, {jointId, force})
end procedure

constant b3PrismaticJoint_GetMaxMotorForce_ = define_c_func(lib_, "b3PrismaticJoint_GetMaxMotorForce", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetMaxMotorForce(sequence jointId)
	return c_func(b3PrismaticJoint_GetMaxMotorForce_, {jointId})
end function

constant b3PrismaticJoint_GetMotorForce_ = define_c_func(lib_, "b3PrismaticJoint_GetMotorForce", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetMotorForce(sequence jointId)
	return c_func(b3PrismaticJoint_GetMotorForce_, {jointId})
end function

constant b3PrismaticJoint_GetTranslation_ = define_c_func(lib_, "b3PrismaticJoint_GetTranslation", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetTranslation(sequence jointId)
	return c_func(b3PrismaticJoint_GetTranslation_, {jointId})
end function

constant b3PrismaticJoint_GetSpeed_ = define_c_func(lib_, "b3PrismaticJoint_GetSpeed", {b3JointId}, C_FLOAT)
public function b3PrismaticJoint_GetSpeed(sequence jointId)
	return c_func(b3PrismaticJoint_GetSpeed_, {jointId})
end function

constant b3CreateRevoluteJoint_ = define_c_func(lib_, "b3CreateRevoluteJoint", {b3WorldId, {b3RevoluteJointDef}}, b3JointId)
public function b3CreateRevoluteJoint(sequence worldId, object def)
	return c_func(b3CreateRevoluteJoint_, {worldId, structs_(def, 2)})
end function

constant b3RevoluteJoint_EnableSpring_ = define_c_proc(lib_, "b3RevoluteJoint_EnableSpring", {b3JointId, C_BOOL8})
public procedure b3RevoluteJoint_EnableSpring(sequence jointId, atom enableSpring)
	c_proc(b3RevoluteJoint_EnableSpring_, {jointId, enableSpring})
end procedure

constant b3RevoluteJoint_IsSpringEnabled_ = define_c_func(lib_, "b3RevoluteJoint_IsSpringEnabled", {b3JointId}, C_BOOL8)
public function b3RevoluteJoint_IsSpringEnabled(sequence jointId)
	return c_func(b3RevoluteJoint_IsSpringEnabled_, {jointId})
end function

constant b3RevoluteJoint_SetSpringHertz_ = define_c_proc(lib_, "b3RevoluteJoint_SetSpringHertz", {b3JointId, C_FLOAT})
public procedure b3RevoluteJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b3RevoluteJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b3RevoluteJoint_GetSpringHertz_ = define_c_func(lib_, "b3RevoluteJoint_GetSpringHertz", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetSpringHertz(sequence jointId)
	return c_func(b3RevoluteJoint_GetSpringHertz_, {jointId})
end function

constant b3RevoluteJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b3RevoluteJoint_SetSpringDampingRatio", {b3JointId, C_FLOAT})
public procedure b3RevoluteJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3RevoluteJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3RevoluteJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b3RevoluteJoint_GetSpringDampingRatio", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b3RevoluteJoint_GetSpringDampingRatio_, {jointId})
end function

constant b3RevoluteJoint_SetMaxSpringTorque_ = define_c_proc(lib_, "b3RevoluteJoint_SetMaxSpringTorque", {b3JointId, C_FLOAT})
public procedure b3RevoluteJoint_SetMaxSpringTorque(sequence jointId, atom torque)
	c_proc(b3RevoluteJoint_SetMaxSpringTorque_, {jointId, torque})
end procedure

constant b3RevoluteJoint_GetMaxSpringTorque_ = define_c_func(lib_, "b3RevoluteJoint_GetMaxSpringTorque", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetMaxSpringTorque(sequence jointId)
	return c_func(b3RevoluteJoint_GetMaxSpringTorque_, {jointId})
end function

constant b3RevoluteJoint_SetTargetAngle_ = define_c_proc(lib_, "b3RevoluteJoint_SetTargetAngle", {b3JointId, C_FLOAT})
public procedure b3RevoluteJoint_SetTargetAngle(sequence jointId, atom targetRadians)
	c_proc(b3RevoluteJoint_SetTargetAngle_, {jointId, targetRadians})
end procedure

constant b3RevoluteJoint_GetTargetAngle_ = define_c_func(lib_, "b3RevoluteJoint_GetTargetAngle", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetTargetAngle(sequence jointId)
	return c_func(b3RevoluteJoint_GetTargetAngle_, {jointId})
end function

constant b3RevoluteJoint_GetAngle_ = define_c_func(lib_, "b3RevoluteJoint_GetAngle", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetAngle(sequence jointId)
	return c_func(b3RevoluteJoint_GetAngle_, {jointId})
end function

constant b3RevoluteJoint_EnableLimit_ = define_c_proc(lib_, "b3RevoluteJoint_EnableLimit", {b3JointId, C_BOOL8})
public procedure b3RevoluteJoint_EnableLimit(sequence jointId, atom enableLimit)
	c_proc(b3RevoluteJoint_EnableLimit_, {jointId, enableLimit})
end procedure

constant b3RevoluteJoint_IsLimitEnabled_ = define_c_func(lib_, "b3RevoluteJoint_IsLimitEnabled", {b3JointId}, C_BOOL8)
public function b3RevoluteJoint_IsLimitEnabled(sequence jointId)
	return c_func(b3RevoluteJoint_IsLimitEnabled_, {jointId})
end function

constant b3RevoluteJoint_GetLowerLimit_ = define_c_func(lib_, "b3RevoluteJoint_GetLowerLimit", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetLowerLimit(sequence jointId)
	return c_func(b3RevoluteJoint_GetLowerLimit_, {jointId})
end function

constant b3RevoluteJoint_GetUpperLimit_ = define_c_func(lib_, "b3RevoluteJoint_GetUpperLimit", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetUpperLimit(sequence jointId)
	return c_func(b3RevoluteJoint_GetUpperLimit_, {jointId})
end function

constant b3RevoluteJoint_SetLimits_ = define_c_proc(lib_, "b3RevoluteJoint_SetLimits", {b3JointId, C_FLOAT, C_FLOAT})
public procedure b3RevoluteJoint_SetLimits(sequence jointId, atom lowerLimitRadians, atom upperLimitRadians)
	c_proc(b3RevoluteJoint_SetLimits_, {jointId, lowerLimitRadians, upperLimitRadians})
end procedure

constant b3RevoluteJoint_EnableMotor_ = define_c_proc(lib_, "b3RevoluteJoint_EnableMotor", {b3JointId, C_BOOL8})
public procedure b3RevoluteJoint_EnableMotor(sequence jointId, atom enableMotor)
	c_proc(b3RevoluteJoint_EnableMotor_, {jointId, enableMotor})
end procedure

constant b3RevoluteJoint_IsMotorEnabled_ = define_c_func(lib_, "b3RevoluteJoint_IsMotorEnabled", {b3JointId}, C_BOOL8)
public function b3RevoluteJoint_IsMotorEnabled(sequence jointId)
	return c_func(b3RevoluteJoint_IsMotorEnabled_, {jointId})
end function

constant b3RevoluteJoint_SetMotorSpeed_ = define_c_proc(lib_, "b3RevoluteJoint_SetMotorSpeed", {b3JointId, C_FLOAT})
public procedure b3RevoluteJoint_SetMotorSpeed(sequence jointId, atom motorSpeed)
	c_proc(b3RevoluteJoint_SetMotorSpeed_, {jointId, motorSpeed})
end procedure

constant b3RevoluteJoint_GetMotorSpeed_ = define_c_func(lib_, "b3RevoluteJoint_GetMotorSpeed", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetMotorSpeed(sequence jointId)
	return c_func(b3RevoluteJoint_GetMotorSpeed_, {jointId})
end function

constant b3RevoluteJoint_GetMotorTorque_ = define_c_func(lib_, "b3RevoluteJoint_GetMotorTorque", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetMotorTorque(sequence jointId)
	return c_func(b3RevoluteJoint_GetMotorTorque_, {jointId})
end function

constant b3RevoluteJoint_SetMaxMotorTorque_ = define_c_proc(lib_, "b3RevoluteJoint_SetMaxMotorTorque", {b3JointId, C_FLOAT})
public procedure b3RevoluteJoint_SetMaxMotorTorque(sequence jointId, atom torque)
	c_proc(b3RevoluteJoint_SetMaxMotorTorque_, {jointId, torque})
end procedure

constant b3RevoluteJoint_GetMaxMotorTorque_ = define_c_func(lib_, "b3RevoluteJoint_GetMaxMotorTorque", {b3JointId}, C_FLOAT)
public function b3RevoluteJoint_GetMaxMotorTorque(sequence jointId)
	return c_func(b3RevoluteJoint_GetMaxMotorTorque_, {jointId})
end function

constant b3CreateSphericalJoint_ = define_c_func(lib_, "b3CreateSphericalJoint", {b3WorldId, {b3SphericalJointDef}}, b3JointId)
public function b3CreateSphericalJoint(sequence worldId, object def)
	return c_func(b3CreateSphericalJoint_, {worldId, structs_(def, 2)})
end function

constant b3SphericalJoint_EnableConeLimit_ = define_c_proc(lib_, "b3SphericalJoint_EnableConeLimit", {b3JointId, C_BOOL8})
public procedure b3SphericalJoint_EnableConeLimit(sequence jointId, atom enableLimit)
	c_proc(b3SphericalJoint_EnableConeLimit_, {jointId, enableLimit})
end procedure

constant b3SphericalJoint_IsConeLimitEnabled_ = define_c_func(lib_, "b3SphericalJoint_IsConeLimitEnabled", {b3JointId}, C_BOOL8)
public function b3SphericalJoint_IsConeLimitEnabled(sequence jointId)
	return c_func(b3SphericalJoint_IsConeLimitEnabled_, {jointId})
end function

constant b3SphericalJoint_GetConeLimit_ = define_c_func(lib_, "b3SphericalJoint_GetConeLimit", {b3JointId}, C_FLOAT)
public function b3SphericalJoint_GetConeLimit(sequence jointId)
	return c_func(b3SphericalJoint_GetConeLimit_, {jointId})
end function

constant b3SphericalJoint_SetConeLimit_ = define_c_proc(lib_, "b3SphericalJoint_SetConeLimit", {b3JointId, C_FLOAT})
public procedure b3SphericalJoint_SetConeLimit(sequence jointId, atom angleRadians)
	c_proc(b3SphericalJoint_SetConeLimit_, {jointId, angleRadians})
end procedure

constant b3SphericalJoint_GetConeAngle_ = define_c_func(lib_, "b3SphericalJoint_GetConeAngle", {b3JointId}, C_FLOAT)
public function b3SphericalJoint_GetConeAngle(sequence jointId)
	return c_func(b3SphericalJoint_GetConeAngle_, {jointId})
end function

constant b3SphericalJoint_EnableTwistLimit_ = define_c_proc(lib_, "b3SphericalJoint_EnableTwistLimit", {b3JointId, C_BOOL8})
public procedure b3SphericalJoint_EnableTwistLimit(sequence jointId, atom enableLimit)
	c_proc(b3SphericalJoint_EnableTwistLimit_, {jointId, enableLimit})
end procedure

constant b3SphericalJoint_IsTwistLimitEnabled_ = define_c_func(lib_, "b3SphericalJoint_IsTwistLimitEnabled", {b3JointId}, C_BOOL8)
public function b3SphericalJoint_IsTwistLimitEnabled(sequence jointId)
	return c_func(b3SphericalJoint_IsTwistLimitEnabled_, {jointId})
end function

constant b3SphericalJoint_GetLowerTwistLimit_ = define_c_func(lib_, "b3SphericalJoint_GetLowerTwistLimit", {b3JointId}, C_FLOAT)
public function b3SphericalJoint_GetLowerTwistLimit(sequence jointId)
	return c_func(b3SphericalJoint_GetLowerTwistLimit_, {jointId})
end function

constant b3SphericalJoint_GetUpperTwistLimit_ = define_c_func(lib_, "b3SphericalJoint_GetUpperTwistLimit", {b3JointId}, C_FLOAT)
public function b3SphericalJoint_GetUpperTwistLimit(sequence jointId)
	return c_func(b3SphericalJoint_GetUpperTwistLimit_, {jointId})
end function

constant b3SphericalJoint_SetTwistLimits_ = define_c_proc(lib_, "b3SphericalJoint_SetTwistLimits", {b3JointId, C_FLOAT, C_FLOAT})
public procedure b3SphericalJoint_SetTwistLimits(sequence jointId, atom lowerLimitRadians, atom upperLimitRadians)
	c_proc(b3SphericalJoint_SetTwistLimits_, {jointId, lowerLimitRadians, upperLimitRadians})
end procedure

constant b3SphericalJoint_GetTwistAngle_ = define_c_func(lib_, "b3SphericalJoint_GetTwistAngle", {b3JointId}, C_FLOAT)
public function b3SphericalJoint_GetTwistAngle(sequence jointId)
	return c_func(b3SphericalJoint_GetTwistAngle_, {jointId})
end function

constant b3SphericalJoint_EnableSpring_ = define_c_proc(lib_, "b3SphericalJoint_EnableSpring", {b3JointId, C_BOOL8})
public procedure b3SphericalJoint_EnableSpring(sequence jointId, atom enableSpring)
	c_proc(b3SphericalJoint_EnableSpring_, {jointId, enableSpring})
end procedure

constant b3SphericalJoint_IsSpringEnabled_ = define_c_func(lib_, "b3SphericalJoint_IsSpringEnabled", {b3JointId}, C_BOOL8)
public function b3SphericalJoint_IsSpringEnabled(sequence jointId)
	return c_func(b3SphericalJoint_IsSpringEnabled_, {jointId})
end function

constant b3SphericalJoint_SetSpringHertz_ = define_c_proc(lib_, "b3SphericalJoint_SetSpringHertz", {b3JointId, C_FLOAT})
public procedure b3SphericalJoint_SetSpringHertz(sequence jointId, atom hertz)
	c_proc(b3SphericalJoint_SetSpringHertz_, {jointId, hertz})
end procedure

constant b3SphericalJoint_GetSpringHertz_ = define_c_func(lib_, "b3SphericalJoint_GetSpringHertz", {b3JointId}, C_FLOAT)
public function b3SphericalJoint_GetSpringHertz(sequence jointId)
	return c_func(b3SphericalJoint_GetSpringHertz_, {jointId})
end function

constant b3SphericalJoint_SetSpringDampingRatio_ = define_c_proc(lib_, "b3SphericalJoint_SetSpringDampingRatio", {b3JointId, C_FLOAT})
public procedure b3SphericalJoint_SetSpringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3SphericalJoint_SetSpringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3SphericalJoint_GetSpringDampingRatio_ = define_c_func(lib_, "b3SphericalJoint_GetSpringDampingRatio", {b3JointId}, C_FLOAT)
public function b3SphericalJoint_GetSpringDampingRatio(sequence jointId)
	return c_func(b3SphericalJoint_GetSpringDampingRatio_, {jointId})
end function

constant b3SphericalJoint_SetTargetRotation_ = define_c_proc(lib_, "b3SphericalJoint_SetTargetRotation", {b3JointId, b3Quat})
public procedure b3SphericalJoint_SetTargetRotation(sequence jointId, sequence targetRotation)
	c_proc(b3SphericalJoint_SetTargetRotation_, {jointId, targetRotation})
end procedure

constant b3SphericalJoint_GetTargetRotation_ = define_c_func(lib_, "b3SphericalJoint_GetTargetRotation", {b3JointId}, b3Quat)
public function b3SphericalJoint_GetTargetRotation(sequence jointId)
	return c_func(b3SphericalJoint_GetTargetRotation_, {jointId})
end function

constant b3SphericalJoint_EnableMotor_ = define_c_proc(lib_, "b3SphericalJoint_EnableMotor", {b3JointId, C_BOOL8})
public procedure b3SphericalJoint_EnableMotor(sequence jointId, atom enableMotor)
	c_proc(b3SphericalJoint_EnableMotor_, {jointId, enableMotor})
end procedure

constant b3SphericalJoint_IsMotorEnabled_ = define_c_func(lib_, "b3SphericalJoint_IsMotorEnabled", {b3JointId}, C_BOOL8)
public function b3SphericalJoint_IsMotorEnabled(sequence jointId)
	return c_func(b3SphericalJoint_IsMotorEnabled_, {jointId})
end function

constant b3SphericalJoint_SetMotorVelocity_ = define_c_proc(lib_, "b3SphericalJoint_SetMotorVelocity", {b3JointId, b3Vec3})
public procedure b3SphericalJoint_SetMotorVelocity(sequence jointId, sequence motorVelocity)
	c_proc(b3SphericalJoint_SetMotorVelocity_, {jointId, motorVelocity})
end procedure

constant b3SphericalJoint_GetMotorVelocity_ = define_c_func(lib_, "b3SphericalJoint_GetMotorVelocity", {b3JointId}, b3Vec3)
public function b3SphericalJoint_GetMotorVelocity(sequence jointId)
	return c_func(b3SphericalJoint_GetMotorVelocity_, {jointId})
end function

constant b3SphericalJoint_GetMotorTorque_ = define_c_func(lib_, "b3SphericalJoint_GetMotorTorque", {b3JointId}, b3Vec3)
public function b3SphericalJoint_GetMotorTorque(sequence jointId)
	return c_func(b3SphericalJoint_GetMotorTorque_, {jointId})
end function

constant b3SphericalJoint_SetMaxMotorTorque_ = define_c_proc(lib_, "b3SphericalJoint_SetMaxMotorTorque", {b3JointId, C_FLOAT})
public procedure b3SphericalJoint_SetMaxMotorTorque(sequence jointId, atom torque)
	c_proc(b3SphericalJoint_SetMaxMotorTorque_, {jointId, torque})
end procedure

constant b3SphericalJoint_GetMaxMotorTorque_ = define_c_func(lib_, "b3SphericalJoint_GetMaxMotorTorque", {b3JointId}, C_FLOAT)
public function b3SphericalJoint_GetMaxMotorTorque(sequence jointId)
	return c_func(b3SphericalJoint_GetMaxMotorTorque_, {jointId})
end function

constant b3CreateTireJoint_ = define_c_func(lib_, "b3CreateTireJoint", {b3WorldId, {b3TireJointDef}}, b3JointId)
public function b3CreateTireJoint(sequence worldId, object def)
	return c_func(b3CreateTireJoint_, {worldId, structs_(def, 2)})
end function

constant b3TireJoint_SetContact_ = define_c_proc(lib_, "b3TireJoint_SetContact", {b3JointId, b3Vec3, b3Vec3})
public procedure b3TireJoint_SetContact(sequence jointId, sequence localPointA, sequence normal)
	c_proc(b3TireJoint_SetContact_, {jointId, localPointA, normal})
end procedure

constant b3TireJoint_GetNormal_ = define_c_func(lib_, "b3TireJoint_GetNormal", {b3JointId}, b3Vec3)
public function b3TireJoint_GetNormal(sequence jointId)
	return c_func(b3TireJoint_GetNormal_, {jointId})
end function

constant b3TireJoint_SetBrakeForce_ = define_c_proc(lib_, "b3TireJoint_SetBrakeForce", {b3JointId, C_FLOAT})
public procedure b3TireJoint_SetBrakeForce(sequence jointId, atom force)
	c_proc(b3TireJoint_SetBrakeForce_, {jointId, force})
end procedure

constant b3TireJoint_GetBrakeForce_ = define_c_func(lib_, "b3TireJoint_GetBrakeForce", {b3JointId}, C_FLOAT)
public function b3TireJoint_GetBrakeForce(sequence jointId)
	return c_func(b3TireJoint_GetBrakeForce_, {jointId})
end function

constant b3TireJoint_GetSuspensionLength_ = define_c_func(lib_, "b3TireJoint_GetSuspensionLength", {b3JointId}, C_FLOAT)
public function b3TireJoint_GetSuspensionLength(sequence jointId)
	return c_func(b3TireJoint_GetSuspensionLength_, {jointId})
end function

constant b3TireJoint_GetNormalForce_ = define_c_func(lib_, "b3TireJoint_GetNormalForce", {b3JointId}, C_FLOAT)
public function b3TireJoint_GetNormalForce(sequence jointId)
	return c_func(b3TireJoint_GetNormalForce_, {jointId})
end function

constant b3TireJoint_GetLateralForce_ = define_c_func(lib_, "b3TireJoint_GetLateralForce", {b3JointId}, C_FLOAT)
public function b3TireJoint_GetLateralForce(sequence jointId)
	return c_func(b3TireJoint_GetLateralForce_, {jointId})
end function

constant b3TireJoint_GetRollingForce_ = define_c_func(lib_, "b3TireJoint_GetRollingForce", {b3JointId}, C_FLOAT)
public function b3TireJoint_GetRollingForce(sequence jointId)
	return c_func(b3TireJoint_GetRollingForce_, {jointId})
end function

constant b3TireJoint_IsSaturated_ = define_c_func(lib_, "b3TireJoint_IsSaturated", {b3JointId}, C_BOOL8)
public function b3TireJoint_IsSaturated(sequence jointId)
	return c_func(b3TireJoint_IsSaturated_, {jointId})
end function

constant b3TireJoint_GetSuspensionImpulse_ = define_c_func(lib_, "b3TireJoint_GetSuspensionImpulse", {b3JointId}, C_FLOAT)
public function b3TireJoint_GetSuspensionImpulse(sequence jointId)
	return c_func(b3TireJoint_GetSuspensionImpulse_, {jointId})
end function

constant b3TireJoint_GetStopImpulse_ = define_c_func(lib_, "b3TireJoint_GetStopImpulse", {b3JointId}, C_FLOAT)
public function b3TireJoint_GetStopImpulse(sequence jointId)
	return c_func(b3TireJoint_GetStopImpulse_, {jointId})
end function

constant b3TireJoint_GetLateralImpulse_ = define_c_func(lib_, "b3TireJoint_GetLateralImpulse", {b3JointId}, C_FLOAT)
public function b3TireJoint_GetLateralImpulse(sequence jointId)
	return c_func(b3TireJoint_GetLateralImpulse_, {jointId})
end function

constant b3TireJoint_GetRollingImpulse_ = define_c_func(lib_, "b3TireJoint_GetRollingImpulse", {b3JointId}, C_FLOAT)
public function b3TireJoint_GetRollingImpulse(sequence jointId)
	return c_func(b3TireJoint_GetRollingImpulse_, {jointId})
end function

constant b3CreateWeldJoint_ = define_c_func(lib_, "b3CreateWeldJoint", {b3WorldId, {b3WeldJointDef}}, b3JointId)
public function b3CreateWeldJoint(sequence worldId, object def)
	return c_func(b3CreateWeldJoint_, {worldId, structs_(def, 2)})
end function

constant b3WeldJoint_SetLinearHertz_ = define_c_proc(lib_, "b3WeldJoint_SetLinearHertz", {b3JointId, C_FLOAT})
public procedure b3WeldJoint_SetLinearHertz(sequence jointId, atom hertz)
	c_proc(b3WeldJoint_SetLinearHertz_, {jointId, hertz})
end procedure

constant b3WeldJoint_GetLinearHertz_ = define_c_func(lib_, "b3WeldJoint_GetLinearHertz", {b3JointId}, C_FLOAT)
public function b3WeldJoint_GetLinearHertz(sequence jointId)
	return c_func(b3WeldJoint_GetLinearHertz_, {jointId})
end function

constant b3WeldJoint_SetLinearDampingRatio_ = define_c_proc(lib_, "b3WeldJoint_SetLinearDampingRatio", {b3JointId, C_FLOAT})
public procedure b3WeldJoint_SetLinearDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3WeldJoint_SetLinearDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3WeldJoint_GetLinearDampingRatio_ = define_c_func(lib_, "b3WeldJoint_GetLinearDampingRatio", {b3JointId}, C_FLOAT)
public function b3WeldJoint_GetLinearDampingRatio(sequence jointId)
	return c_func(b3WeldJoint_GetLinearDampingRatio_, {jointId})
end function

constant b3WeldJoint_SetAngularHertz_ = define_c_proc(lib_, "b3WeldJoint_SetAngularHertz", {b3JointId, C_FLOAT})
public procedure b3WeldJoint_SetAngularHertz(sequence jointId, atom hertz)
	c_proc(b3WeldJoint_SetAngularHertz_, {jointId, hertz})
end procedure

constant b3WeldJoint_GetAngularHertz_ = define_c_func(lib_, "b3WeldJoint_GetAngularHertz", {b3JointId}, C_FLOAT)
public function b3WeldJoint_GetAngularHertz(sequence jointId)
	return c_func(b3WeldJoint_GetAngularHertz_, {jointId})
end function

constant b3WeldJoint_SetAngularDampingRatio_ = define_c_proc(lib_, "b3WeldJoint_SetAngularDampingRatio", {b3JointId, C_FLOAT})
public procedure b3WeldJoint_SetAngularDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3WeldJoint_SetAngularDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3WeldJoint_GetAngularDampingRatio_ = define_c_func(lib_, "b3WeldJoint_GetAngularDampingRatio", {b3JointId}, C_FLOAT)
public function b3WeldJoint_GetAngularDampingRatio(sequence jointId)
	return c_func(b3WeldJoint_GetAngularDampingRatio_, {jointId})
end function

constant b3CreateWheelJoint_ = define_c_func(lib_, "b3CreateWheelJoint", {b3WorldId, {b3WheelJointDef}}, b3JointId)
public function b3CreateWheelJoint(sequence worldId, object def)
	return c_func(b3CreateWheelJoint_, {worldId, structs_(def, 2)})
end function

constant b3WheelJoint_EnableSuspension_ = define_c_proc(lib_, "b3WheelJoint_EnableSuspension", {b3JointId, C_BOOL8})
public procedure b3WheelJoint_EnableSuspension(sequence jointId, atom flag)
	c_proc(b3WheelJoint_EnableSuspension_, {jointId, flag})
end procedure

constant b3WheelJoint_IsSuspensionEnabled_ = define_c_func(lib_, "b3WheelJoint_IsSuspensionEnabled", {b3JointId}, C_BOOL8)
public function b3WheelJoint_IsSuspensionEnabled(sequence jointId)
	return c_func(b3WheelJoint_IsSuspensionEnabled_, {jointId})
end function

constant b3WheelJoint_SetSuspensionHertz_ = define_c_proc(lib_, "b3WheelJoint_SetSuspensionHertz", {b3JointId, C_FLOAT})
public procedure b3WheelJoint_SetSuspensionHertz(sequence jointId, atom hertz)
	c_proc(b3WheelJoint_SetSuspensionHertz_, {jointId, hertz})
end procedure

constant b3WheelJoint_GetSuspensionHertz_ = define_c_func(lib_, "b3WheelJoint_GetSuspensionHertz", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetSuspensionHertz(sequence jointId)
	return c_func(b3WheelJoint_GetSuspensionHertz_, {jointId})
end function

constant b3WheelJoint_SetSuspensionDampingRatio_ = define_c_proc(lib_, "b3WheelJoint_SetSuspensionDampingRatio", {b3JointId, C_FLOAT})
public procedure b3WheelJoint_SetSuspensionDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3WheelJoint_SetSuspensionDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3WheelJoint_GetSuspensionDampingRatio_ = define_c_func(lib_, "b3WheelJoint_GetSuspensionDampingRatio", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetSuspensionDampingRatio(sequence jointId)
	return c_func(b3WheelJoint_GetSuspensionDampingRatio_, {jointId})
end function

constant b3WheelJoint_EnableSuspensionLimit_ = define_c_proc(lib_, "b3WheelJoint_EnableSuspensionLimit", {b3JointId, C_BOOL8})
public procedure b3WheelJoint_EnableSuspensionLimit(sequence jointId, atom flag)
	c_proc(b3WheelJoint_EnableSuspensionLimit_, {jointId, flag})
end procedure

constant b3WheelJoint_IsSuspensionLimitEnabled_ = define_c_func(lib_, "b3WheelJoint_IsSuspensionLimitEnabled", {b3JointId}, C_BOOL8)
public function b3WheelJoint_IsSuspensionLimitEnabled(sequence jointId)
	return c_func(b3WheelJoint_IsSuspensionLimitEnabled_, {jointId})
end function

constant b3WheelJoint_GetLowerSuspensionLimit_ = define_c_func(lib_, "b3WheelJoint_GetLowerSuspensionLimit", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetLowerSuspensionLimit(sequence jointId)
	return c_func(b3WheelJoint_GetLowerSuspensionLimit_, {jointId})
end function

constant b3WheelJoint_GetUpperSuspensionLimit_ = define_c_func(lib_, "b3WheelJoint_GetUpperSuspensionLimit", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetUpperSuspensionLimit(sequence jointId)
	return c_func(b3WheelJoint_GetUpperSuspensionLimit_, {jointId})
end function

constant b3WheelJoint_SetSuspensionLimits_ = define_c_proc(lib_, "b3WheelJoint_SetSuspensionLimits", {b3JointId, C_FLOAT, C_FLOAT})
public procedure b3WheelJoint_SetSuspensionLimits(sequence jointId, atom lower, atom upper)
	c_proc(b3WheelJoint_SetSuspensionLimits_, {jointId, lower, upper})
end procedure

constant b3WheelJoint_EnableSpinMotor_ = define_c_proc(lib_, "b3WheelJoint_EnableSpinMotor", {b3JointId, C_BOOL8})
public procedure b3WheelJoint_EnableSpinMotor(sequence jointId, atom flag)
	c_proc(b3WheelJoint_EnableSpinMotor_, {jointId, flag})
end procedure

constant b3WheelJoint_IsSpinMotorEnabled_ = define_c_func(lib_, "b3WheelJoint_IsSpinMotorEnabled", {b3JointId}, C_BOOL8)
public function b3WheelJoint_IsSpinMotorEnabled(sequence jointId)
	return c_func(b3WheelJoint_IsSpinMotorEnabled_, {jointId})
end function

constant b3WheelJoint_SetSpinMotorSpeed_ = define_c_proc(lib_, "b3WheelJoint_SetSpinMotorSpeed", {b3JointId, C_FLOAT})
public procedure b3WheelJoint_SetSpinMotorSpeed(sequence jointId, atom speed)
	c_proc(b3WheelJoint_SetSpinMotorSpeed_, {jointId, speed})
end procedure

constant b3WheelJoint_GetSpinMotorSpeed_ = define_c_func(lib_, "b3WheelJoint_GetSpinMotorSpeed", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetSpinMotorSpeed(sequence jointId)
	return c_func(b3WheelJoint_GetSpinMotorSpeed_, {jointId})
end function

constant b3WheelJoint_SetMaxSpinTorque_ = define_c_proc(lib_, "b3WheelJoint_SetMaxSpinTorque", {b3JointId, C_FLOAT})
public procedure b3WheelJoint_SetMaxSpinTorque(sequence jointId, atom torque)
	c_proc(b3WheelJoint_SetMaxSpinTorque_, {jointId, torque})
end procedure

constant b3WheelJoint_GetMaxSpinTorque_ = define_c_func(lib_, "b3WheelJoint_GetMaxSpinTorque", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetMaxSpinTorque(sequence jointId)
	return c_func(b3WheelJoint_GetMaxSpinTorque_, {jointId})
end function

constant b3WheelJoint_GetSpinSpeed_ = define_c_func(lib_, "b3WheelJoint_GetSpinSpeed", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetSpinSpeed(sequence jointId)
	return c_func(b3WheelJoint_GetSpinSpeed_, {jointId})
end function

constant b3WheelJoint_GetSpinTorque_ = define_c_func(lib_, "b3WheelJoint_GetSpinTorque", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetSpinTorque(sequence jointId)
	return c_func(b3WheelJoint_GetSpinTorque_, {jointId})
end function

constant b3WheelJoint_EnableSteering_ = define_c_proc(lib_, "b3WheelJoint_EnableSteering", {b3JointId, C_BOOL8})
public procedure b3WheelJoint_EnableSteering(sequence jointId, atom flag)
	c_proc(b3WheelJoint_EnableSteering_, {jointId, flag})
end procedure

constant b3WheelJoint_IsSteeringEnabled_ = define_c_func(lib_, "b3WheelJoint_IsSteeringEnabled", {b3JointId}, C_BOOL8)
public function b3WheelJoint_IsSteeringEnabled(sequence jointId)
	return c_func(b3WheelJoint_IsSteeringEnabled_, {jointId})
end function

constant b3WheelJoint_SetSteeringHertz_ = define_c_proc(lib_, "b3WheelJoint_SetSteeringHertz", {b3JointId, C_FLOAT})
public procedure b3WheelJoint_SetSteeringHertz(sequence jointId, atom hertz)
	c_proc(b3WheelJoint_SetSteeringHertz_, {jointId, hertz})
end procedure

constant b3WheelJoint_GetSteeringHertz_ = define_c_func(lib_, "b3WheelJoint_GetSteeringHertz", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetSteeringHertz(sequence jointId)
	return c_func(b3WheelJoint_GetSteeringHertz_, {jointId})
end function

constant b3WheelJoint_SetSteeringDampingRatio_ = define_c_proc(lib_, "b3WheelJoint_SetSteeringDampingRatio", {b3JointId, C_FLOAT})
public procedure b3WheelJoint_SetSteeringDampingRatio(sequence jointId, atom dampingRatio)
	c_proc(b3WheelJoint_SetSteeringDampingRatio_, {jointId, dampingRatio})
end procedure

constant b3WheelJoint_GetSteeringDampingRatio_ = define_c_func(lib_, "b3WheelJoint_GetSteeringDampingRatio", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetSteeringDampingRatio(sequence jointId)
	return c_func(b3WheelJoint_GetSteeringDampingRatio_, {jointId})
end function

constant b3WheelJoint_SetMaxSteeringTorque_ = define_c_proc(lib_, "b3WheelJoint_SetMaxSteeringTorque", {b3JointId, C_FLOAT})
public procedure b3WheelJoint_SetMaxSteeringTorque(sequence jointId, atom torque)
	c_proc(b3WheelJoint_SetMaxSteeringTorque_, {jointId, torque})
end procedure

constant b3WheelJoint_GetMaxSteeringTorque_ = define_c_func(lib_, "b3WheelJoint_GetMaxSteeringTorque", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetMaxSteeringTorque(sequence jointId)
	return c_func(b3WheelJoint_GetMaxSteeringTorque_, {jointId})
end function

constant b3WheelJoint_EnableSteeringLimit_ = define_c_proc(lib_, "b3WheelJoint_EnableSteeringLimit", {b3JointId, C_BOOL8})
public procedure b3WheelJoint_EnableSteeringLimit(sequence jointId, atom flag)
	c_proc(b3WheelJoint_EnableSteeringLimit_, {jointId, flag})
end procedure

constant b3WheelJoint_IsSteeringLimitEnabled_ = define_c_func(lib_, "b3WheelJoint_IsSteeringLimitEnabled", {b3JointId}, C_BOOL8)
public function b3WheelJoint_IsSteeringLimitEnabled(sequence jointId)
	return c_func(b3WheelJoint_IsSteeringLimitEnabled_, {jointId})
end function

constant b3WheelJoint_GetLowerSteeringLimit_ = define_c_func(lib_, "b3WheelJoint_GetLowerSteeringLimit", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetLowerSteeringLimit(sequence jointId)
	return c_func(b3WheelJoint_GetLowerSteeringLimit_, {jointId})
end function

constant b3WheelJoint_GetUpperSteeringLimit_ = define_c_func(lib_, "b3WheelJoint_GetUpperSteeringLimit", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetUpperSteeringLimit(sequence jointId)
	return c_func(b3WheelJoint_GetUpperSteeringLimit_, {jointId})
end function

constant b3WheelJoint_SetSteeringLimits_ = define_c_proc(lib_, "b3WheelJoint_SetSteeringLimits", {b3JointId, C_FLOAT, C_FLOAT})
public procedure b3WheelJoint_SetSteeringLimits(sequence jointId, atom lowerRadians, atom upperRadians)
	c_proc(b3WheelJoint_SetSteeringLimits_, {jointId, lowerRadians, upperRadians})
end procedure

constant b3WheelJoint_SetTargetSteeringAngle_ = define_c_proc(lib_, "b3WheelJoint_SetTargetSteeringAngle", {b3JointId, C_FLOAT})
public procedure b3WheelJoint_SetTargetSteeringAngle(sequence jointId, atom radians)
	c_proc(b3WheelJoint_SetTargetSteeringAngle_, {jointId, radians})
end procedure

constant b3WheelJoint_GetTargetSteeringAngle_ = define_c_func(lib_, "b3WheelJoint_GetTargetSteeringAngle", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetTargetSteeringAngle(sequence jointId)
	return c_func(b3WheelJoint_GetTargetSteeringAngle_, {jointId})
end function

constant b3WheelJoint_GetSteeringAngle_ = define_c_func(lib_, "b3WheelJoint_GetSteeringAngle", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetSteeringAngle(sequence jointId)
	return c_func(b3WheelJoint_GetSteeringAngle_, {jointId})
end function

constant b3WheelJoint_GetSteeringTorque_ = define_c_func(lib_, "b3WheelJoint_GetSteeringTorque", {b3JointId}, C_FLOAT)
public function b3WheelJoint_GetSteeringTorque(sequence jointId)
	return c_func(b3WheelJoint_GetSteeringTorque_, {jointId})
end function

constant b3Contact_IsValid_ = define_c_func(lib_, "b3Contact_IsValid", {b3ContactId}, C_BOOL8)
public function b3Contact_IsValid(sequence id)
	return c_func(b3Contact_IsValid_, {id})
end function

constant b3Contact_GetData_ = define_c_func(lib_, "b3Contact_GetData", {b3ContactId}, b3ContactData)
public function b3Contact_GetData(sequence contactId)
	return c_func(b3Contact_GetData_, {contactId})
end function

-- Not bound:
--   b3_emptyDistanceCache: not a constant expression: b3SimplexCache{ .metric = @floatFromInt(@as(c_int, 0)), .count = 0, .indexA = @import("std").mem.zeroes([4]u8), .indexB = @import("std").mem.zeroes([4]u8), }
--   B3_HUGE: not a constant expression: @as(f32, 1.0e5) * b3GetLengthUnitsPerMeter()
--   B3_LINEAR_SLOP: not a constant expression: @as(f32, 0.005) * b3GetLengthUnitsPerMeter()
--   B3_MIN_CAPSULE_LENGTH: not a constant expression: B3_LINEAR_SLOP
--   B3_OVERLAP_SLOP: not a constant expression: @as(f32, 0.1) * B3_LINEAR_SLOP
--   B3_SPECULATIVE_DISTANCE: not a constant expression: @as(f32, 4.0) * B3_LINEAR_SLOP
--   B3_MESH_REST_OFFSET: not a constant expression: @as(f32, 1.0) * B3_LINEAR_SLOP
--   B3_CONTACT_RECYCLE_DISTANCE: not a constant expression: @as(f32, 10.0) * B3_LINEAR_SLOP
--   B3_MAX_AABB_MARGIN: not a constant expression: @as(f32, 0.05) * b3GetLengthUnitsPerMeter()
--   b3DebugShape: member unnamed_0 is type union_unnamed_3
--   b3TreeNode: member unnamed_0 is type union_unnamed_4
--   b3ChildShape: member unnamed_0 is type union_unnamed_7
--   b3GetCompoundChild: its result is an opaque struct by value
