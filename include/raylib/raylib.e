-- Bindings for raylib.h, made by bin/neubind.neu. Do not edit: run neubind
-- again instead.

namespace raylib

public include std/dll.e
include std/error.e

ifdef WINDOWS then
	constant lib_ = open_dll({"raylib.dll"})
elsifdef OSX then
	constant lib_ = open_dll({"libraylib.dylib", "/opt/homebrew/lib/libraylib.dylib", "/usr/local/lib/libraylib.dylib"})
elsedef
	constant lib_ = open_dll({"libraylib.so"})
end ifdef
if lib_ = 0 then
	error:crash("cannot open the library for raylib.h")
end if

public constant
	FLAG_VSYNC_HINT = 64,
	FLAG_FULLSCREEN_MODE = 2,
	FLAG_WINDOW_RESIZABLE = 4,
	FLAG_WINDOW_UNDECORATED = 8,
	FLAG_WINDOW_HIDDEN = 128,
	FLAG_WINDOW_MINIMIZED = 512,
	FLAG_WINDOW_MAXIMIZED = 1024,
	FLAG_WINDOW_UNFOCUSED = 2048,
	FLAG_WINDOW_TOPMOST = 4096,
	FLAG_WINDOW_ALWAYS_RUN = 256,
	FLAG_WINDOW_TRANSPARENT = 16,
	FLAG_WINDOW_HIGHDPI = 8192,
	FLAG_WINDOW_MOUSE_PASSTHROUGH = 16384,
	FLAG_BORDERLESS_WINDOWED_MODE = 32768,
	FLAG_MSAA_4X_HINT = 32,
	FLAG_INTERLACED_HINT = 65536,
	LOG_ALL = 0,
	LOG_TRACE = 1,
	LOG_DEBUG = 2,
	LOG_INFO = 3,
	LOG_WARNING = 4,
	LOG_ERROR = 5,
	LOG_FATAL = 6,
	LOG_NONE = 7,
	KEY_NULL = 0,
	KEY_APOSTROPHE = 39,
	KEY_COMMA = 44,
	KEY_MINUS = 45,
	KEY_PERIOD = 46,
	KEY_SLASH = 47,
	KEY_ZERO = 48,
	KEY_ONE = 49,
	KEY_TWO = 50,
	KEY_THREE = 51,
	KEY_FOUR = 52,
	KEY_FIVE = 53,
	KEY_SIX = 54,
	KEY_SEVEN = 55,
	KEY_EIGHT = 56,
	KEY_NINE = 57,
	KEY_SEMICOLON = 59,
	KEY_EQUAL = 61,
	KEY_A = 65,
	KEY_B = 66,
	KEY_C = 67,
	KEY_D = 68,
	KEY_E = 69,
	KEY_F = 70,
	KEY_G = 71,
	KEY_H = 72,
	KEY_I = 73,
	KEY_J = 74,
	KEY_K = 75,
	KEY_L = 76,
	KEY_M = 77,
	KEY_N = 78,
	KEY_O = 79,
	KEY_P = 80,
	KEY_Q = 81,
	KEY_R = 82,
	KEY_S = 83,
	KEY_T = 84,
	KEY_U = 85,
	KEY_V = 86,
	KEY_W = 87,
	KEY_X = 88,
	KEY_Y = 89,
	KEY_Z = 90,
	KEY_LEFT_BRACKET = 91,
	KEY_BACKSLASH = 92,
	KEY_RIGHT_BRACKET = 93,
	KEY_GRAVE = 96,
	KEY_SPACE = 32,
	KEY_ESCAPE = 256,
	KEY_ENTER = 257,
	KEY_TAB = 258,
	KEY_BACKSPACE = 259,
	KEY_INSERT = 260,
	KEY_DELETE = 261,
	KEY_RIGHT = 262,
	KEY_LEFT = 263,
	KEY_DOWN = 264,
	KEY_UP = 265,
	KEY_PAGE_UP = 266,
	KEY_PAGE_DOWN = 267,
	KEY_HOME = 268,
	KEY_END = 269,
	KEY_CAPS_LOCK = 280,
	KEY_SCROLL_LOCK = 281,
	KEY_NUM_LOCK = 282,
	KEY_PRINT_SCREEN = 283,
	KEY_PAUSE = 284,
	KEY_F1 = 290,
	KEY_F2 = 291,
	KEY_F3 = 292,
	KEY_F4 = 293,
	KEY_F5 = 294,
	KEY_F6 = 295,
	KEY_F7 = 296,
	KEY_F8 = 297,
	KEY_F9 = 298,
	KEY_F10 = 299,
	KEY_F11 = 300,
	KEY_F12 = 301,
	KEY_LEFT_SHIFT = 340,
	KEY_LEFT_CONTROL = 341,
	KEY_LEFT_ALT = 342,
	KEY_LEFT_SUPER = 343,
	KEY_RIGHT_SHIFT = 344,
	KEY_RIGHT_CONTROL = 345,
	KEY_RIGHT_ALT = 346,
	KEY_RIGHT_SUPER = 347,
	KEY_KB_MENU = 348,
	KEY_KP_0 = 320,
	KEY_KP_1 = 321,
	KEY_KP_2 = 322,
	KEY_KP_3 = 323,
	KEY_KP_4 = 324,
	KEY_KP_5 = 325,
	KEY_KP_6 = 326,
	KEY_KP_7 = 327,
	KEY_KP_8 = 328,
	KEY_KP_9 = 329,
	KEY_KP_DECIMAL = 330,
	KEY_KP_DIVIDE = 331,
	KEY_KP_MULTIPLY = 332,
	KEY_KP_SUBTRACT = 333,
	KEY_KP_ADD = 334,
	KEY_KP_ENTER = 335,
	KEY_KP_EQUAL = 336,
	KEY_BACK = 4,
	KEY_MENU = 5,
	KEY_VOLUME_UP = 24,
	KEY_VOLUME_DOWN = 25,
	MOUSE_BUTTON_LEFT = 0,
	MOUSE_BUTTON_RIGHT = 1,
	MOUSE_BUTTON_MIDDLE = 2,
	MOUSE_BUTTON_SIDE = 3,
	MOUSE_BUTTON_EXTRA = 4,
	MOUSE_BUTTON_FORWARD = 5,
	MOUSE_BUTTON_BACK = 6,
	MOUSE_CURSOR_DEFAULT = 0,
	MOUSE_CURSOR_ARROW = 1,
	MOUSE_CURSOR_IBEAM = 2,
	MOUSE_CURSOR_CROSSHAIR = 3,
	MOUSE_CURSOR_POINTING_HAND = 4,
	MOUSE_CURSOR_RESIZE_EW = 5,
	MOUSE_CURSOR_RESIZE_NS = 6,
	MOUSE_CURSOR_RESIZE_NWSE = 7,
	MOUSE_CURSOR_RESIZE_NESW = 8,
	MOUSE_CURSOR_RESIZE_ALL = 9,
	MOUSE_CURSOR_NOT_ALLOWED = 10,
	GAMEPAD_BUTTON_UNKNOWN = 0,
	GAMEPAD_BUTTON_LEFT_FACE_UP = 1,
	GAMEPAD_BUTTON_LEFT_FACE_RIGHT = 2,
	GAMEPAD_BUTTON_LEFT_FACE_DOWN = 3,
	GAMEPAD_BUTTON_LEFT_FACE_LEFT = 4,
	GAMEPAD_BUTTON_RIGHT_FACE_UP = 5,
	GAMEPAD_BUTTON_RIGHT_FACE_RIGHT = 6,
	GAMEPAD_BUTTON_RIGHT_FACE_DOWN = 7,
	GAMEPAD_BUTTON_RIGHT_FACE_LEFT = 8,
	GAMEPAD_BUTTON_LEFT_TRIGGER_1 = 9,
	GAMEPAD_BUTTON_LEFT_TRIGGER_2 = 10,
	GAMEPAD_BUTTON_RIGHT_TRIGGER_1 = 11,
	GAMEPAD_BUTTON_RIGHT_TRIGGER_2 = 12,
	GAMEPAD_BUTTON_MIDDLE_LEFT = 13,
	GAMEPAD_BUTTON_MIDDLE = 14,
	GAMEPAD_BUTTON_MIDDLE_RIGHT = 15,
	GAMEPAD_BUTTON_LEFT_THUMB = 16,
	GAMEPAD_BUTTON_RIGHT_THUMB = 17,
	GAMEPAD_AXIS_LEFT_X = 0,
	GAMEPAD_AXIS_LEFT_Y = 1,
	GAMEPAD_AXIS_RIGHT_X = 2,
	GAMEPAD_AXIS_RIGHT_Y = 3,
	GAMEPAD_AXIS_LEFT_TRIGGER = 4,
	GAMEPAD_AXIS_RIGHT_TRIGGER = 5,
	MATERIAL_MAP_ALBEDO = 0,
	MATERIAL_MAP_METALNESS = 1,
	MATERIAL_MAP_NORMAL = 2,
	MATERIAL_MAP_ROUGHNESS = 3,
	MATERIAL_MAP_OCCLUSION = 4,
	MATERIAL_MAP_EMISSION = 5,
	MATERIAL_MAP_HEIGHT = 6,
	MATERIAL_MAP_CUBEMAP = 7,
	MATERIAL_MAP_IRRADIANCE = 8,
	MATERIAL_MAP_PREFILTER = 9,
	MATERIAL_MAP_BRDF = 10,
	SHADER_LOC_VERTEX_POSITION = 0,
	SHADER_LOC_VERTEX_TEXCOORD01 = 1,
	SHADER_LOC_VERTEX_TEXCOORD02 = 2,
	SHADER_LOC_VERTEX_NORMAL = 3,
	SHADER_LOC_VERTEX_TANGENT = 4,
	SHADER_LOC_VERTEX_COLOR = 5,
	SHADER_LOC_MATRIX_MVP = 6,
	SHADER_LOC_MATRIX_VIEW = 7,
	SHADER_LOC_MATRIX_PROJECTION = 8,
	SHADER_LOC_MATRIX_MODEL = 9,
	SHADER_LOC_MATRIX_NORMAL = 10,
	SHADER_LOC_VECTOR_VIEW = 11,
	SHADER_LOC_COLOR_DIFFUSE = 12,
	SHADER_LOC_COLOR_SPECULAR = 13,
	SHADER_LOC_COLOR_AMBIENT = 14,
	SHADER_LOC_MAP_ALBEDO = 15,
	SHADER_LOC_MAP_METALNESS = 16,
	SHADER_LOC_MAP_NORMAL = 17,
	SHADER_LOC_MAP_ROUGHNESS = 18,
	SHADER_LOC_MAP_OCCLUSION = 19,
	SHADER_LOC_MAP_EMISSION = 20,
	SHADER_LOC_MAP_HEIGHT = 21,
	SHADER_LOC_MAP_CUBEMAP = 22,
	SHADER_LOC_MAP_IRRADIANCE = 23,
	SHADER_LOC_MAP_PREFILTER = 24,
	SHADER_LOC_MAP_BRDF = 25,
	SHADER_LOC_VERTEX_BONEIDS = 26,
	SHADER_LOC_VERTEX_BONEWEIGHTS = 27,
	SHADER_LOC_MATRIX_BONETRANSFORMS = 28,
	SHADER_LOC_VERTEX_INSTANCETRANSFORM = 29,
	SHADER_UNIFORM_FLOAT = 0,
	SHADER_UNIFORM_VEC2 = 1,
	SHADER_UNIFORM_VEC3 = 2,
	SHADER_UNIFORM_VEC4 = 3,
	SHADER_UNIFORM_INT = 4,
	SHADER_UNIFORM_IVEC2 = 5,
	SHADER_UNIFORM_IVEC3 = 6,
	SHADER_UNIFORM_IVEC4 = 7,
	SHADER_UNIFORM_UINT = 8,
	SHADER_UNIFORM_UIVEC2 = 9,
	SHADER_UNIFORM_UIVEC3 = 10,
	SHADER_UNIFORM_UIVEC4 = 11,
	SHADER_UNIFORM_SAMPLER2D = 12,
	SHADER_ATTRIB_FLOAT = 0,
	SHADER_ATTRIB_VEC2 = 1,
	SHADER_ATTRIB_VEC3 = 2,
	SHADER_ATTRIB_VEC4 = 3,
	PIXELFORMAT_UNCOMPRESSED_GRAYSCALE = 1,
	PIXELFORMAT_UNCOMPRESSED_GRAY_ALPHA = 2,
	PIXELFORMAT_UNCOMPRESSED_R5G6B5 = 3,
	PIXELFORMAT_UNCOMPRESSED_R8G8B8 = 4,
	PIXELFORMAT_UNCOMPRESSED_R5G5B5A1 = 5,
	PIXELFORMAT_UNCOMPRESSED_R4G4B4A4 = 6,
	PIXELFORMAT_UNCOMPRESSED_R8G8B8A8 = 7,
	PIXELFORMAT_UNCOMPRESSED_R32 = 8,
	PIXELFORMAT_UNCOMPRESSED_R32G32B32 = 9,
	PIXELFORMAT_UNCOMPRESSED_R32G32B32A32 = 10,
	PIXELFORMAT_UNCOMPRESSED_R16 = 11,
	PIXELFORMAT_UNCOMPRESSED_R16G16B16 = 12,
	PIXELFORMAT_UNCOMPRESSED_R16G16B16A16 = 13,
	PIXELFORMAT_COMPRESSED_DXT1_RGB = 14,
	PIXELFORMAT_COMPRESSED_DXT1_RGBA = 15,
	PIXELFORMAT_COMPRESSED_DXT3_RGBA = 16,
	PIXELFORMAT_COMPRESSED_DXT5_RGBA = 17,
	PIXELFORMAT_COMPRESSED_ETC1_RGB = 18,
	PIXELFORMAT_COMPRESSED_ETC2_RGB = 19,
	PIXELFORMAT_COMPRESSED_ETC2_EAC_RGBA = 20,
	PIXELFORMAT_COMPRESSED_PVRT_RGB = 21,
	PIXELFORMAT_COMPRESSED_PVRT_RGBA = 22,
	PIXELFORMAT_COMPRESSED_ASTC_4x4_RGBA = 23,
	PIXELFORMAT_COMPRESSED_ASTC_8x8_RGBA = 24,
	TEXTURE_FILTER_POINT = 0,
	TEXTURE_FILTER_BILINEAR = 1,
	TEXTURE_FILTER_TRILINEAR = 2,
	TEXTURE_FILTER_ANISOTROPIC_4X = 3,
	TEXTURE_FILTER_ANISOTROPIC_8X = 4,
	TEXTURE_FILTER_ANISOTROPIC_16X = 5,
	TEXTURE_WRAP_REPEAT = 0,
	TEXTURE_WRAP_CLAMP = 1,
	TEXTURE_WRAP_MIRROR_REPEAT = 2,
	TEXTURE_WRAP_MIRROR_CLAMP = 3,
	CUBEMAP_LAYOUT_AUTO_DETECT = 0,
	CUBEMAP_LAYOUT_LINE_VERTICAL = 1,
	CUBEMAP_LAYOUT_LINE_HORIZONTAL = 2,
	CUBEMAP_LAYOUT_CROSS_THREE_BY_FOUR = 3,
	CUBEMAP_LAYOUT_CROSS_FOUR_BY_THREE = 4,
	FONT_DEFAULT = 0,
	FONT_BITMAP = 1,
	FONT_SDF = 2,
	BLEND_ALPHA = 0,
	BLEND_ADDITIVE = 1,
	BLEND_MULTIPLIED = 2,
	BLEND_ADD_COLORS = 3,
	BLEND_SUBTRACT_COLORS = 4,
	BLEND_ALPHA_PREMULTIPLY = 5,
	BLEND_CUSTOM = 6,
	BLEND_CUSTOM_SEPARATE = 7,
	GESTURE_NONE = 0,
	GESTURE_TAP = 1,
	GESTURE_DOUBLETAP = 2,
	GESTURE_HOLD = 4,
	GESTURE_DRAG = 8,
	GESTURE_SWIPE_RIGHT = 16,
	GESTURE_SWIPE_LEFT = 32,
	GESTURE_SWIPE_UP = 64,
	GESTURE_SWIPE_DOWN = 128,
	GESTURE_PINCH_IN = 256,
	GESTURE_PINCH_OUT = 512,
	CAMERA_CUSTOM = 0,
	CAMERA_FREE = 1,
	CAMERA_ORBITAL = 2,
	CAMERA_FIRST_PERSON = 3,
	CAMERA_THIRD_PERSON = 4,
	CAMERA_PERSPECTIVE = 0,
	CAMERA_ORTHOGRAPHIC = 1,
	NPATCH_NINE_PATCH = 0,
	NPATCH_THREE_PATCH_VERTICAL = 1,
	NPATCH_THREE_PATCH_HORIZONTAL = 2,
	_WIN32 = 1,
	RAYLIB_VERSION_MAJOR = 6,
	RAYLIB_VERSION_MINOR = 2,
	RAYLIB_VERSION_PATCH = 0,
	RAYLIB_VERSION = "6.2",
	DEG2RAD = 0.017453292519943295,
	RAD2DEG = 57.295779513082323,
	LIGHTGRAY = {200, 200, 200, 255},
	GRAY = {130, 130, 130, 255},
	DARKGRAY = {80, 80, 80, 255},
	YELLOW = {253, 249, 0, 255},
	GOLD = {255, 203, 0, 255},
	ORANGE = {255, 161, 0, 255},
	PINK = {255, 109, 194, 255},
	RED = {230, 41, 55, 255},
	MAROON = {190, 33, 55, 255},
	GREEN = {0, 228, 48, 255},
	LIME = {0, 158, 47, 255},
	DARKGREEN = {0, 117, 44, 255},
	SKYBLUE = {102, 191, 255, 255},
	BLUE = {0, 121, 241, 255},
	DARKBLUE = {0, 82, 172, 255},
	PURPLE = {200, 122, 255, 255},
	VIOLET = {135, 60, 190, 255},
	DARKPURPLE = {112, 31, 126, 255},
	BEIGE = {211, 176, 131, 255},
	BROWN = {127, 106, 79, 255},
	DARKBROWN = {76, 63, 47, 255},
	WHITE = {255, 255, 255, 255},
	BLACK = {0, 0, 0, 255},
	BLANK = {0, 0, 0, 0},
	MAGENTA = {255, 0, 255, 255},
	RAYWHITE = {245, 245, 245, 255},
	MOUSE_LEFT_BUTTON = 0,
	MOUSE_RIGHT_BUTTON = 1,
	MOUSE_MIDDLE_BUTTON = 2,
	MATERIAL_MAP_DIFFUSE = 0,
	MATERIAL_MAP_SPECULAR = 1,
	SHADER_LOC_MAP_DIFFUSE = 15,
	SHADER_LOC_MAP_SPECULAR = 16

-- struct types; their values are sequences of their members
public constant
	Vector2 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}}),
	Vector3 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}, {"z", C_FLOAT}}),
	Vector4 = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}, {"z", C_FLOAT}, {"w", C_FLOAT}}),
	Matrix = define_c_struct({{"m0", C_FLOAT}, {"m4", C_FLOAT}, {"m8", C_FLOAT}, {"m12", C_FLOAT}, {"m1", C_FLOAT}, {"m5", C_FLOAT}, {"m9", C_FLOAT}, {"m13", C_FLOAT}, {"m2", C_FLOAT}, {"m6", C_FLOAT}, {"m10", C_FLOAT}, {"m14", C_FLOAT}, {"m3", C_FLOAT}, {"m7", C_FLOAT}, {"m11", C_FLOAT}, {"m15", C_FLOAT}}),
	Color = define_c_struct({{"r", C_UCHAR}, {"g", C_UCHAR}, {"b", C_UCHAR}, {"a", C_UCHAR}}),
	Rectangle = define_c_struct({{"x", C_FLOAT}, {"y", C_FLOAT}, {"width", C_FLOAT}, {"height", C_FLOAT}}),
	Image = define_c_struct({{"data", C_POINTER}, {"width", C_INT}, {"height", C_INT}, {"mipmaps", C_INT}, {"format", C_INT}}),
	Texture = define_c_struct({{"id", C_UINT}, {"width", C_INT}, {"height", C_INT}, {"mipmaps", C_INT}, {"format", C_INT}}),
	RenderTexture = define_c_struct({{"id", C_UINT}, {"texture", Texture}, {"depth", Texture}}),
	NPatchInfo = define_c_struct({{"source", Rectangle}, {"left", C_INT}, {"top", C_INT}, {"right", C_INT}, {"bottom", C_INT}, {"layout", C_INT}}),
	GlyphInfo = define_c_struct({{"value", C_INT}, {"offsetX", C_INT}, {"offsetY", C_INT}, {"advanceX", C_INT}, {"image", Image}}),
	Font = define_c_struct({{"baseSize", C_INT}, {"glyphCount", C_INT}, {"glyphPadding", C_INT}, {"texture", Texture}, {"recs", C_POINTER}, {"glyphs", C_POINTER}}),
	Camera3D = define_c_struct({{"position", Vector3}, {"target", Vector3}, {"up", Vector3}, {"fovy", C_FLOAT}, {"projection", C_INT}}),
	Camera2D = define_c_struct({{"offset", Vector2}, {"target", Vector2}, {"rotation", C_FLOAT}, {"zoom", C_FLOAT}}),
	Mesh = define_c_struct({{"vertexCount", C_INT}, {"triangleCount", C_INT}, {"vertices", C_POINTER}, {"texcoords", C_POINTER}, {"texcoords2", C_POINTER}, {"normals", C_POINTER}, {"tangents", C_POINTER}, {"colors", C_POINTER}, {"indices", C_POINTER}, {"boneCount", C_INT}, {"boneIndices", C_POINTER}, {"boneWeights", C_POINTER}, {"animVertices", C_POINTER}, {"animNormals", C_POINTER}, {"vaoId", C_UINT}, {"vboId", C_POINTER}}),
	Shader = define_c_struct({{"id", C_UINT}, {"locs", C_POINTER}}),
	MaterialMap = define_c_struct({{"texture", Texture}, {"color", Color}, {"value", C_FLOAT}}),
	Material = define_c_struct({{"shader", Shader}, {"maps", C_POINTER}, {"params", C_FLOAT, 4}}),
	Transform = define_c_struct({{"translation", Vector3}, {"rotation", Vector4}, {"scale", Vector3}}),
	BoneInfo = define_c_struct({{"name", C_UCHAR, 32}, {"parent", C_INT}}),
	ModelSkeleton = define_c_struct({{"boneCount", C_UINT}, {"bones", C_POINTER}, {"bindPose", C_POINTER}}),
	Model = define_c_struct({{"transform", Matrix}, {"meshCount", C_INT}, {"materialCount", C_INT}, {"meshes", C_POINTER}, {"materials", C_POINTER}, {"meshMaterial", C_POINTER}, {"skeleton", ModelSkeleton}, {"currentPose", C_POINTER}, {"boneMatrices", C_POINTER}}),
	ModelAnimation = define_c_struct({{"name", C_UCHAR, 32}, {"boneCount", C_UINT}, {"keyframeCount", C_INT}, {"keyframePoses", C_POINTER}}),
	Ray = define_c_struct({{"position", Vector3}, {"direction", Vector3}}),
	RayCollision = define_c_struct({{"hit", C_BOOL8}, {"distance", C_FLOAT}, {"point", Vector3}, {"normal", Vector3}}),
	BoundingBox = define_c_struct({{"min", Vector3}, {"max", Vector3}}),
	Wave = define_c_struct({{"frameCount", C_UINT}, {"sampleRate", C_UINT}, {"sampleSize", C_UINT}, {"channels", C_UINT}, {"data", C_POINTER}}),
	AudioStream = define_c_struct({{"buffer", C_POINTER}, {"processor", C_POINTER}, {"sampleRate", C_UINT}, {"sampleSize", C_UINT}, {"channels", C_UINT}}),
	Sound = define_c_struct({{"stream", AudioStream}, {"frameCount", C_UINT}}),
	Music = define_c_struct({{"stream", AudioStream}, {"frameCount", C_UINT}, {"looping", C_BOOL8}, {"ctxType", C_INT}, {"ctxData", C_POINTER}}),
	VrDeviceInfo = define_c_struct({{"hResolution", C_INT}, {"vResolution", C_INT}, {"hScreenSize", C_FLOAT}, {"vScreenSize", C_FLOAT}, {"eyeToScreenDistance", C_FLOAT}, {"lensSeparationDistance", C_FLOAT}, {"interpupillaryDistance", C_FLOAT}, {"lensDistortionValues", C_FLOAT, 4}, {"chromaAbCorrection", C_FLOAT, 4}}),
	VrStereoConfig = define_c_struct({{"projection", Matrix, 2}, {"viewOffset", Matrix, 2}, {"leftLensCenter", C_FLOAT, 2}, {"rightLensCenter", C_FLOAT, 2}, {"leftScreenCenter", C_FLOAT, 2}, {"rightScreenCenter", C_FLOAT, 2}, {"scale", C_FLOAT, 2}, {"scaleIn", C_FLOAT, 2}}),
	FilePathList = define_c_struct({{"count", C_UINT}, {"paths", C_POINTER}}),
	AutomationEvent = define_c_struct({{"frame", C_UINT}, {"type", C_UINT}, {"params", C_INT, 4}}),
	AutomationEventList = define_c_struct({{"capacity", C_UINT}, {"count", C_UINT}, {"events", C_POINTER}}),
	Quaternion = Vector4,
	Texture2D = Texture,
	TextureCubemap = Texture,
	RenderTexture2D = RenderTexture,
	Camera = Camera3D

-- the number of each struct's members, to get or set one in a sequence
public constant
	Vector2_x = 1,
	Vector2_y = 2,
	Vector3_x = 1,
	Vector3_y = 2,
	Vector3_z = 3,
	Vector4_x = 1,
	Vector4_y = 2,
	Vector4_z = 3,
	Vector4_w = 4,
	Matrix_m0 = 1,
	Matrix_m4 = 2,
	Matrix_m8 = 3,
	Matrix_m12 = 4,
	Matrix_m1 = 5,
	Matrix_m5 = 6,
	Matrix_m9 = 7,
	Matrix_m13 = 8,
	Matrix_m2 = 9,
	Matrix_m6 = 10,
	Matrix_m10 = 11,
	Matrix_m14 = 12,
	Matrix_m3 = 13,
	Matrix_m7 = 14,
	Matrix_m11 = 15,
	Matrix_m15 = 16,
	Color_r = 1,
	Color_g = 2,
	Color_b = 3,
	Color_a = 4,
	Rectangle_x = 1,
	Rectangle_y = 2,
	Rectangle_width = 3,
	Rectangle_height = 4,
	Image_data = 1,
	Image_width = 2,
	Image_height = 3,
	Image_mipmaps = 4,
	Image_format = 5,
	Texture_id = 1,
	Texture_width = 2,
	Texture_height = 3,
	Texture_mipmaps = 4,
	Texture_format = 5,
	RenderTexture_id = 1,
	RenderTexture_texture = 2,
	RenderTexture_depth = 3,
	NPatchInfo_source = 1,
	NPatchInfo_left = 2,
	NPatchInfo_top = 3,
	NPatchInfo_right = 4,
	NPatchInfo_bottom = 5,
	NPatchInfo_layout = 6,
	GlyphInfo_value = 1,
	GlyphInfo_offsetX = 2,
	GlyphInfo_offsetY = 3,
	GlyphInfo_advanceX = 4,
	GlyphInfo_image = 5,
	Font_baseSize = 1,
	Font_glyphCount = 2,
	Font_glyphPadding = 3,
	Font_texture = 4,
	Font_recs = 5,
	Font_glyphs = 6,
	Camera3D_position = 1,
	Camera3D_target = 2,
	Camera3D_up = 3,
	Camera3D_fovy = 4,
	Camera3D_projection = 5,
	Camera2D_offset = 1,
	Camera2D_target = 2,
	Camera2D_rotation = 3,
	Camera2D_zoom = 4,
	Mesh_vertexCount = 1,
	Mesh_triangleCount = 2,
	Mesh_vertices = 3,
	Mesh_texcoords = 4,
	Mesh_texcoords2 = 5,
	Mesh_normals = 6,
	Mesh_tangents = 7,
	Mesh_colors = 8,
	Mesh_indices = 9,
	Mesh_boneCount = 10,
	Mesh_boneIndices = 11,
	Mesh_boneWeights = 12,
	Mesh_animVertices = 13,
	Mesh_animNormals = 14,
	Mesh_vaoId = 15,
	Mesh_vboId = 16,
	Shader_id = 1,
	Shader_locs = 2,
	MaterialMap_texture = 1,
	MaterialMap_color = 2,
	MaterialMap_value = 3,
	Material_shader = 1,
	Material_maps = 2,
	Material_params = 3,
	Transform_translation = 1,
	Transform_rotation = 2,
	Transform_scale = 3,
	BoneInfo_name = 1,
	BoneInfo_parent = 2,
	ModelSkeleton_boneCount = 1,
	ModelSkeleton_bones = 2,
	ModelSkeleton_bindPose = 3,
	Model_transform = 1,
	Model_meshCount = 2,
	Model_materialCount = 3,
	Model_meshes = 4,
	Model_materials = 5,
	Model_meshMaterial = 6,
	Model_skeleton = 7,
	Model_currentPose = 8,
	Model_boneMatrices = 9,
	ModelAnimation_name = 1,
	ModelAnimation_boneCount = 2,
	ModelAnimation_keyframeCount = 3,
	ModelAnimation_keyframePoses = 4,
	Ray_position = 1,
	Ray_direction = 2,
	RayCollision_hit = 1,
	RayCollision_distance = 2,
	RayCollision_point = 3,
	RayCollision_normal = 4,
	BoundingBox_min = 1,
	BoundingBox_max = 2,
	Wave_frameCount = 1,
	Wave_sampleRate = 2,
	Wave_sampleSize = 3,
	Wave_channels = 4,
	Wave_data = 5,
	AudioStream_buffer = 1,
	AudioStream_processor = 2,
	AudioStream_sampleRate = 3,
	AudioStream_sampleSize = 4,
	AudioStream_channels = 5,
	Sound_stream = 1,
	Sound_frameCount = 2,
	Music_stream = 1,
	Music_frameCount = 2,
	Music_looping = 3,
	Music_ctxType = 4,
	Music_ctxData = 5,
	VrDeviceInfo_hResolution = 1,
	VrDeviceInfo_vResolution = 2,
	VrDeviceInfo_hScreenSize = 3,
	VrDeviceInfo_vScreenSize = 4,
	VrDeviceInfo_eyeToScreenDistance = 5,
	VrDeviceInfo_lensSeparationDistance = 6,
	VrDeviceInfo_interpupillaryDistance = 7,
	VrDeviceInfo_lensDistortionValues = 8,
	VrDeviceInfo_chromaAbCorrection = 9,
	VrStereoConfig_projection = 1,
	VrStereoConfig_viewOffset = 2,
	VrStereoConfig_leftLensCenter = 3,
	VrStereoConfig_rightLensCenter = 4,
	VrStereoConfig_leftScreenCenter = 5,
	VrStereoConfig_rightScreenCenter = 6,
	VrStereoConfig_scale = 7,
	VrStereoConfig_scaleIn = 8,
	FilePathList_count = 1,
	FilePathList_paths = 2,
	AutomationEvent_frame = 1,
	AutomationEvent_type = 2,
	AutomationEvent_params = 3,
	AutomationEventList_capacity = 1,
	AutomationEventList_count = 2,
	AutomationEventList_events = 3

-- a TraceLogCallback call-back that calls the routine rid
public function TraceLogCallback(integer rid)
	return call_back(rid, {C_INT, C_STRING, C_POINTER}, 0)
end function

-- a LoadFileDataCallback call-back that calls the routine rid
public function LoadFileDataCallback(integer rid)
	return call_back(rid, {C_STRING, C_POINTER}, C_POINTER)
end function

-- a SaveFileDataCallback call-back that calls the routine rid
public function SaveFileDataCallback(integer rid)
	return call_back(rid, {C_STRING, C_POINTER, C_INT}, C_BOOL8)
end function

-- a LoadFileTextCallback call-back that calls the routine rid
public function LoadFileTextCallback(integer rid)
	return call_back(rid, {C_STRING}, C_POINTER)
end function

-- a SaveFileTextCallback call-back that calls the routine rid
public function SaveFileTextCallback(integer rid)
	return call_back(rid, {C_STRING, C_STRING}, C_BOOL8)
end function

-- a AudioCallback call-back that calls the routine rid
public function AudioCallback(integer rid)
	return call_back(rid, {C_POINTER, C_UINT}, 0)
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

-- A variadic function is defined again for each list of argument types.
sequence variadic_keys_ = {}, variadic_ids_ = {}
function variadic_(sequence name, sequence fixed, atom result, sequence args,
		sequence types)
	sequence key
	integer k
	if length(types) = 0 then
		for i = 1 to length(args) do
			if integer(args[i]) then
				if args[i] >= -#80000000 and args[i] <= #7FFFFFFF then
					types &= C_INT
				else
					types &= C_LONGLONG
				end if
			elsif atom(args[i]) then
				types &= C_DOUBLE
			else
				types &= C_STRING
			end if
		end for
	end if
	key = {name, types, result}
	k = find(key, variadic_keys_)
	if k = 0 then
		variadic_keys_ = append(variadic_keys_, key)
		if result = 0 then
			variadic_ids_ &= define_c_proc(lib_, name, fixed & C_VARARGS & types)
		else
			variadic_ids_ &= define_c_func(lib_, name, fixed & C_VARARGS & types, result)
		end if
		k = length(variadic_ids_)
	end if
	return variadic_ids_[k]
end function

constant InitWindow_ = define_c_proc(lib_, "InitWindow", {C_INT, C_INT, C_STRING})
public procedure InitWindow(atom width, atom height, object title)
	c_proc(InitWindow_, {width, height, title})
end procedure

constant CloseWindow_ = define_c_proc(lib_, "CloseWindow", {})
public procedure CloseWindow()
	c_proc(CloseWindow_, {})
end procedure

constant WindowShouldClose_ = define_c_func(lib_, "WindowShouldClose", {}, C_BOOL8)
public function WindowShouldClose()
	return c_func(WindowShouldClose_, {})
end function

constant IsWindowReady_ = define_c_func(lib_, "IsWindowReady", {}, C_BOOL8)
public function IsWindowReady()
	return c_func(IsWindowReady_, {})
end function

constant IsWindowFullscreen_ = define_c_func(lib_, "IsWindowFullscreen", {}, C_BOOL8)
public function IsWindowFullscreen()
	return c_func(IsWindowFullscreen_, {})
end function

constant IsWindowHidden_ = define_c_func(lib_, "IsWindowHidden", {}, C_BOOL8)
public function IsWindowHidden()
	return c_func(IsWindowHidden_, {})
end function

constant IsWindowMinimized_ = define_c_func(lib_, "IsWindowMinimized", {}, C_BOOL8)
public function IsWindowMinimized()
	return c_func(IsWindowMinimized_, {})
end function

constant IsWindowMaximized_ = define_c_func(lib_, "IsWindowMaximized", {}, C_BOOL8)
public function IsWindowMaximized()
	return c_func(IsWindowMaximized_, {})
end function

constant IsWindowFocused_ = define_c_func(lib_, "IsWindowFocused", {}, C_BOOL8)
public function IsWindowFocused()
	return c_func(IsWindowFocused_, {})
end function

constant IsWindowResized_ = define_c_func(lib_, "IsWindowResized", {}, C_BOOL8)
public function IsWindowResized()
	return c_func(IsWindowResized_, {})
end function

constant IsWindowState_ = define_c_func(lib_, "IsWindowState", {C_UINT}, C_BOOL8)
public function IsWindowState(atom flag)
	return c_func(IsWindowState_, {flag})
end function

constant SetWindowState_ = define_c_proc(lib_, "SetWindowState", {C_UINT})
public procedure SetWindowState(atom flags)
	c_proc(SetWindowState_, {flags})
end procedure

constant ClearWindowState_ = define_c_proc(lib_, "ClearWindowState", {C_UINT})
public procedure ClearWindowState(atom flags)
	c_proc(ClearWindowState_, {flags})
end procedure

constant ToggleFullscreen_ = define_c_proc(lib_, "ToggleFullscreen", {})
public procedure ToggleFullscreen()
	c_proc(ToggleFullscreen_, {})
end procedure

constant ToggleBorderlessWindowed_ = define_c_proc(lib_, "ToggleBorderlessWindowed", {})
public procedure ToggleBorderlessWindowed()
	c_proc(ToggleBorderlessWindowed_, {})
end procedure

constant MaximizeWindow_ = define_c_proc(lib_, "MaximizeWindow", {})
public procedure MaximizeWindow()
	c_proc(MaximizeWindow_, {})
end procedure

constant MinimizeWindow_ = define_c_proc(lib_, "MinimizeWindow", {})
public procedure MinimizeWindow()
	c_proc(MinimizeWindow_, {})
end procedure

constant RestoreWindow_ = define_c_proc(lib_, "RestoreWindow", {})
public procedure RestoreWindow()
	c_proc(RestoreWindow_, {})
end procedure

constant SetWindowIcon_ = define_c_proc(lib_, "SetWindowIcon", {Image})
public procedure SetWindowIcon(sequence image)
	c_proc(SetWindowIcon_, {image})
end procedure

constant SetWindowIcons_ = define_c_proc(lib_, "SetWindowIcons", {C_POINTER, C_INT})
public procedure SetWindowIcons(atom images, atom count)
	c_proc(SetWindowIcons_, {images, count})
end procedure

constant SetWindowTitle_ = define_c_proc(lib_, "SetWindowTitle", {C_STRING})
public procedure SetWindowTitle(object title)
	c_proc(SetWindowTitle_, {title})
end procedure

constant SetWindowPosition_ = define_c_proc(lib_, "SetWindowPosition", {C_INT, C_INT})
public procedure SetWindowPosition(atom x, atom y)
	c_proc(SetWindowPosition_, {x, y})
end procedure

constant SetWindowMonitor_ = define_c_proc(lib_, "SetWindowMonitor", {C_INT})
public procedure SetWindowMonitor(atom monitor)
	c_proc(SetWindowMonitor_, {monitor})
end procedure

constant SetWindowMinSize_ = define_c_proc(lib_, "SetWindowMinSize", {C_INT, C_INT})
public procedure SetWindowMinSize(atom width, atom height)
	c_proc(SetWindowMinSize_, {width, height})
end procedure

constant SetWindowMaxSize_ = define_c_proc(lib_, "SetWindowMaxSize", {C_INT, C_INT})
public procedure SetWindowMaxSize(atom width, atom height)
	c_proc(SetWindowMaxSize_, {width, height})
end procedure

constant SetWindowSize_ = define_c_proc(lib_, "SetWindowSize", {C_INT, C_INT})
public procedure SetWindowSize(atom width, atom height)
	c_proc(SetWindowSize_, {width, height})
end procedure

constant SetWindowOpacity_ = define_c_proc(lib_, "SetWindowOpacity", {C_FLOAT})
public procedure SetWindowOpacity(atom opacity)
	c_proc(SetWindowOpacity_, {opacity})
end procedure

constant SetWindowFocused_ = define_c_proc(lib_, "SetWindowFocused", {})
public procedure SetWindowFocused()
	c_proc(SetWindowFocused_, {})
end procedure

constant GetWindowHandle_ = define_c_func(lib_, "GetWindowHandle", {}, C_POINTER)
public function GetWindowHandle()
	return c_func(GetWindowHandle_, {})
end function

constant GetScreenWidth_ = define_c_func(lib_, "GetScreenWidth", {}, C_INT)
public function GetScreenWidth()
	return c_func(GetScreenWidth_, {})
end function

constant GetScreenHeight_ = define_c_func(lib_, "GetScreenHeight", {}, C_INT)
public function GetScreenHeight()
	return c_func(GetScreenHeight_, {})
end function

constant GetRenderWidth_ = define_c_func(lib_, "GetRenderWidth", {}, C_INT)
public function GetRenderWidth()
	return c_func(GetRenderWidth_, {})
end function

constant GetRenderHeight_ = define_c_func(lib_, "GetRenderHeight", {}, C_INT)
public function GetRenderHeight()
	return c_func(GetRenderHeight_, {})
end function

constant GetMonitorCount_ = define_c_func(lib_, "GetMonitorCount", {}, C_INT)
public function GetMonitorCount()
	return c_func(GetMonitorCount_, {})
end function

constant GetCurrentMonitor_ = define_c_func(lib_, "GetCurrentMonitor", {}, C_INT)
public function GetCurrentMonitor()
	return c_func(GetCurrentMonitor_, {})
end function

constant GetMonitorPosition_ = define_c_func(lib_, "GetMonitorPosition", {C_INT}, Vector2)
public function GetMonitorPosition(atom monitor)
	return c_func(GetMonitorPosition_, {monitor})
end function

constant GetMonitorWidth_ = define_c_func(lib_, "GetMonitorWidth", {C_INT}, C_INT)
public function GetMonitorWidth(atom monitor)
	return c_func(GetMonitorWidth_, {monitor})
end function

constant GetMonitorHeight_ = define_c_func(lib_, "GetMonitorHeight", {C_INT}, C_INT)
public function GetMonitorHeight(atom monitor)
	return c_func(GetMonitorHeight_, {monitor})
end function

constant GetMonitorPhysicalWidth_ = define_c_func(lib_, "GetMonitorPhysicalWidth", {C_INT}, C_INT)
public function GetMonitorPhysicalWidth(atom monitor)
	return c_func(GetMonitorPhysicalWidth_, {monitor})
end function

constant GetMonitorPhysicalHeight_ = define_c_func(lib_, "GetMonitorPhysicalHeight", {C_INT}, C_INT)
public function GetMonitorPhysicalHeight(atom monitor)
	return c_func(GetMonitorPhysicalHeight_, {monitor})
end function

constant GetMonitorRefreshRate_ = define_c_func(lib_, "GetMonitorRefreshRate", {C_INT}, C_INT)
public function GetMonitorRefreshRate(atom monitor)
	return c_func(GetMonitorRefreshRate_, {monitor})
end function

constant GetWindowPosition_ = define_c_func(lib_, "GetWindowPosition", {}, Vector2)
public function GetWindowPosition()
	return c_func(GetWindowPosition_, {})
end function

constant GetWindowScaleDPI_ = define_c_func(lib_, "GetWindowScaleDPI", {}, Vector2)
public function GetWindowScaleDPI()
	return c_func(GetWindowScaleDPI_, {})
end function

constant GetMonitorName_ = define_c_func(lib_, "GetMonitorName", {C_INT}, C_STRING)
public function GetMonitorName(atom monitor)
	return c_func(GetMonitorName_, {monitor})
end function

constant SetClipboardText_ = define_c_proc(lib_, "SetClipboardText", {C_STRING})
public procedure SetClipboardText(object text)
	c_proc(SetClipboardText_, {text})
end procedure

constant GetClipboardText_ = define_c_func(lib_, "GetClipboardText", {}, C_STRING)
public function GetClipboardText()
	return c_func(GetClipboardText_, {})
end function

constant GetClipboardImage_ = define_c_func(lib_, "GetClipboardImage", {}, Image)
public function GetClipboardImage()
	return c_func(GetClipboardImage_, {})
end function

constant EnableEventWaiting_ = define_c_proc(lib_, "EnableEventWaiting", {})
public procedure EnableEventWaiting()
	c_proc(EnableEventWaiting_, {})
end procedure

constant DisableEventWaiting_ = define_c_proc(lib_, "DisableEventWaiting", {})
public procedure DisableEventWaiting()
	c_proc(DisableEventWaiting_, {})
end procedure

constant ShowCursor_ = define_c_proc(lib_, "ShowCursor", {})
public procedure ShowCursor()
	c_proc(ShowCursor_, {})
end procedure

constant HideCursor_ = define_c_proc(lib_, "HideCursor", {})
public procedure HideCursor()
	c_proc(HideCursor_, {})
end procedure

constant IsCursorHidden_ = define_c_func(lib_, "IsCursorHidden", {}, C_BOOL8)
public function IsCursorHidden()
	return c_func(IsCursorHidden_, {})
end function

constant EnableCursor_ = define_c_proc(lib_, "EnableCursor", {})
public procedure EnableCursor()
	c_proc(EnableCursor_, {})
end procedure

constant DisableCursor_ = define_c_proc(lib_, "DisableCursor", {})
public procedure DisableCursor()
	c_proc(DisableCursor_, {})
end procedure

constant IsCursorOnScreen_ = define_c_func(lib_, "IsCursorOnScreen", {}, C_BOOL8)
public function IsCursorOnScreen()
	return c_func(IsCursorOnScreen_, {})
end function

constant ClearBackground_ = define_c_proc(lib_, "ClearBackground", {Color})
public procedure ClearBackground(sequence color)
	c_proc(ClearBackground_, {color})
end procedure

constant BeginDrawing_ = define_c_proc(lib_, "BeginDrawing", {})
public procedure BeginDrawing()
	c_proc(BeginDrawing_, {})
end procedure

constant EndDrawing_ = define_c_proc(lib_, "EndDrawing", {})
public procedure EndDrawing()
	c_proc(EndDrawing_, {})
end procedure

constant BeginMode2D_ = define_c_proc(lib_, "BeginMode2D", {Camera2D})
public procedure BeginMode2D(sequence camera)
	c_proc(BeginMode2D_, {camera})
end procedure

constant EndMode2D_ = define_c_proc(lib_, "EndMode2D", {})
public procedure EndMode2D()
	c_proc(EndMode2D_, {})
end procedure

constant BeginMode3D_ = define_c_proc(lib_, "BeginMode3D", {Camera3D})
public procedure BeginMode3D(sequence camera)
	c_proc(BeginMode3D_, {camera})
end procedure

constant EndMode3D_ = define_c_proc(lib_, "EndMode3D", {})
public procedure EndMode3D()
	c_proc(EndMode3D_, {})
end procedure

constant BeginTextureMode_ = define_c_proc(lib_, "BeginTextureMode", {RenderTexture})
public procedure BeginTextureMode(sequence target)
	c_proc(BeginTextureMode_, {target})
end procedure

constant EndTextureMode_ = define_c_proc(lib_, "EndTextureMode", {})
public procedure EndTextureMode()
	c_proc(EndTextureMode_, {})
end procedure

constant BeginShaderMode_ = define_c_proc(lib_, "BeginShaderMode", {Shader})
public procedure BeginShaderMode(sequence shader)
	c_proc(BeginShaderMode_, {shader})
end procedure

constant EndShaderMode_ = define_c_proc(lib_, "EndShaderMode", {})
public procedure EndShaderMode()
	c_proc(EndShaderMode_, {})
end procedure

constant BeginBlendMode_ = define_c_proc(lib_, "BeginBlendMode", {C_INT})
public procedure BeginBlendMode(atom mode)
	c_proc(BeginBlendMode_, {mode})
end procedure

constant EndBlendMode_ = define_c_proc(lib_, "EndBlendMode", {})
public procedure EndBlendMode()
	c_proc(EndBlendMode_, {})
end procedure

constant BeginScissorMode_ = define_c_proc(lib_, "BeginScissorMode", {C_INT, C_INT, C_INT, C_INT})
public procedure BeginScissorMode(atom x, atom y, atom width, atom height)
	c_proc(BeginScissorMode_, {x, y, width, height})
end procedure

constant EndScissorMode_ = define_c_proc(lib_, "EndScissorMode", {})
public procedure EndScissorMode()
	c_proc(EndScissorMode_, {})
end procedure

constant BeginVrStereoMode_ = define_c_proc(lib_, "BeginVrStereoMode", {VrStereoConfig})
public procedure BeginVrStereoMode(sequence config)
	c_proc(BeginVrStereoMode_, {config})
end procedure

constant EndVrStereoMode_ = define_c_proc(lib_, "EndVrStereoMode", {})
public procedure EndVrStereoMode()
	c_proc(EndVrStereoMode_, {})
end procedure

constant LoadVrStereoConfig_ = define_c_func(lib_, "LoadVrStereoConfig", {VrDeviceInfo}, VrStereoConfig)
public function LoadVrStereoConfig(sequence device)
	return c_func(LoadVrStereoConfig_, {device})
end function

constant UnloadVrStereoConfig_ = define_c_proc(lib_, "UnloadVrStereoConfig", {VrStereoConfig})
public procedure UnloadVrStereoConfig(sequence config)
	c_proc(UnloadVrStereoConfig_, {config})
end procedure

constant LoadShader_ = define_c_func(lib_, "LoadShader", {C_STRING, C_STRING}, Shader)
public function LoadShader(object vsFileName, object fsFileName)
	return c_func(LoadShader_, {vsFileName, fsFileName})
end function

constant LoadShaderFromMemory_ = define_c_func(lib_, "LoadShaderFromMemory", {C_STRING, C_STRING}, Shader)
public function LoadShaderFromMemory(object vsCode, object fsCode)
	return c_func(LoadShaderFromMemory_, {vsCode, fsCode})
end function

constant IsShaderValid_ = define_c_func(lib_, "IsShaderValid", {Shader}, C_BOOL8)
public function IsShaderValid(sequence shader)
	return c_func(IsShaderValid_, {shader})
end function

constant GetShaderLocation_ = define_c_func(lib_, "GetShaderLocation", {Shader, C_STRING}, C_INT)
public function GetShaderLocation(sequence shader, object uniformName)
	return c_func(GetShaderLocation_, {shader, uniformName})
end function

constant GetShaderLocationAttrib_ = define_c_func(lib_, "GetShaderLocationAttrib", {Shader, C_STRING}, C_INT)
public function GetShaderLocationAttrib(sequence shader, object attribName)
	return c_func(GetShaderLocationAttrib_, {shader, attribName})
end function

constant SetShaderValue_ = define_c_proc(lib_, "SetShaderValue", {Shader, C_INT, C_POINTER, C_INT})
public procedure SetShaderValue(sequence shader, atom locIndex, atom value, atom uniformType)
	c_proc(SetShaderValue_, {shader, locIndex, value, uniformType})
end procedure

constant SetShaderValueV_ = define_c_proc(lib_, "SetShaderValueV", {Shader, C_INT, C_POINTER, C_INT, C_INT})
public procedure SetShaderValueV(sequence shader, atom locIndex, atom value, atom uniformType, atom count)
	c_proc(SetShaderValueV_, {shader, locIndex, value, uniformType, count})
end procedure

constant SetShaderValueMatrix_ = define_c_proc(lib_, "SetShaderValueMatrix", {Shader, C_INT, Matrix})
public procedure SetShaderValueMatrix(sequence shader, atom locIndex, sequence mat)
	c_proc(SetShaderValueMatrix_, {shader, locIndex, mat})
end procedure

constant SetShaderValueTexture_ = define_c_proc(lib_, "SetShaderValueTexture", {Shader, C_INT, Texture})
public procedure SetShaderValueTexture(sequence shader, atom locIndex, sequence texture)
	c_proc(SetShaderValueTexture_, {shader, locIndex, texture})
end procedure

constant UnloadShader_ = define_c_proc(lib_, "UnloadShader", {Shader})
public procedure UnloadShader(sequence shader)
	c_proc(UnloadShader_, {shader})
end procedure

constant GetScreenToWorldRay_ = define_c_func(lib_, "GetScreenToWorldRay", {Vector2, Camera3D}, Ray)
public function GetScreenToWorldRay(sequence position_, sequence camera)
	return c_func(GetScreenToWorldRay_, {position_, camera})
end function

constant GetScreenToWorldRayEx_ = define_c_func(lib_, "GetScreenToWorldRayEx", {Vector2, Camera3D, C_INT, C_INT}, Ray)
public function GetScreenToWorldRayEx(sequence position_, sequence camera, atom width, atom height)
	return c_func(GetScreenToWorldRayEx_, {position_, camera, width, height})
end function

constant GetWorldToScreen_ = define_c_func(lib_, "GetWorldToScreen", {Vector3, Camera3D}, Vector2)
public function GetWorldToScreen(sequence position_, sequence camera)
	return c_func(GetWorldToScreen_, {position_, camera})
end function

constant GetWorldToScreenEx_ = define_c_func(lib_, "GetWorldToScreenEx", {Vector3, Camera3D, C_INT, C_INT}, Vector2)
public function GetWorldToScreenEx(sequence position_, sequence camera, atom width, atom height)
	return c_func(GetWorldToScreenEx_, {position_, camera, width, height})
end function

constant GetWorldToScreen2D_ = define_c_func(lib_, "GetWorldToScreen2D", {Vector2, Camera2D}, Vector2)
public function GetWorldToScreen2D(sequence position_, sequence camera)
	return c_func(GetWorldToScreen2D_, {position_, camera})
end function

constant GetScreenToWorld2D_ = define_c_func(lib_, "GetScreenToWorld2D", {Vector2, Camera2D}, Vector2)
public function GetScreenToWorld2D(sequence position_, sequence camera)
	return c_func(GetScreenToWorld2D_, {position_, camera})
end function

constant GetCameraMatrix_ = define_c_func(lib_, "GetCameraMatrix", {Camera3D}, Matrix)
public function GetCameraMatrix(sequence camera)
	return c_func(GetCameraMatrix_, {camera})
end function

constant GetCameraMatrix2D_ = define_c_func(lib_, "GetCameraMatrix2D", {Camera2D}, Matrix)
public function GetCameraMatrix2D(sequence camera)
	return c_func(GetCameraMatrix2D_, {camera})
end function

constant SetTargetFPS_ = define_c_proc(lib_, "SetTargetFPS", {C_INT})
public procedure SetTargetFPS(atom fps)
	c_proc(SetTargetFPS_, {fps})
end procedure

constant GetFrameTime_ = define_c_func(lib_, "GetFrameTime", {}, C_FLOAT)
public function GetFrameTime()
	return c_func(GetFrameTime_, {})
end function

constant GetTime_ = define_c_func(lib_, "GetTime", {}, C_DOUBLE)
public function GetTime()
	return c_func(GetTime_, {})
end function

constant GetFPS_ = define_c_func(lib_, "GetFPS", {}, C_INT)
public function GetFPS()
	return c_func(GetFPS_, {})
end function

constant SwapScreenBuffer_ = define_c_proc(lib_, "SwapScreenBuffer", {})
public procedure SwapScreenBuffer()
	c_proc(SwapScreenBuffer_, {})
end procedure

constant PollInputEvents_ = define_c_proc(lib_, "PollInputEvents", {})
public procedure PollInputEvents()
	c_proc(PollInputEvents_, {})
end procedure

constant WaitTime_ = define_c_proc(lib_, "WaitTime", {C_DOUBLE})
public procedure WaitTime(atom seconds)
	c_proc(WaitTime_, {seconds})
end procedure

constant SetRandomSeed_ = define_c_proc(lib_, "SetRandomSeed", {C_UINT})
public procedure SetRandomSeed(atom seed)
	c_proc(SetRandomSeed_, {seed})
end procedure

constant GetRandomValue_ = define_c_func(lib_, "GetRandomValue", {C_INT, C_INT}, C_INT)
public function GetRandomValue(atom min, atom max)
	return c_func(GetRandomValue_, {min, max})
end function

constant LoadRandomSequence_ = define_c_func(lib_, "LoadRandomSequence", {C_UINT, C_INT, C_INT}, C_POINTER)
public function LoadRandomSequence(atom count, atom min, atom max)
	return c_func(LoadRandomSequence_, {count, min, max})
end function

constant UnloadRandomSequence_ = define_c_proc(lib_, "UnloadRandomSequence", {C_POINTER})
public procedure UnloadRandomSequence(atom sequence_)
	c_proc(UnloadRandomSequence_, {sequence_})
end procedure

constant TakeScreenshot_ = define_c_proc(lib_, "TakeScreenshot", {C_STRING})
public procedure TakeScreenshot(object fileName)
	c_proc(TakeScreenshot_, {fileName})
end procedure

constant SetConfigFlags_ = define_c_proc(lib_, "SetConfigFlags", {C_UINT})
public procedure SetConfigFlags(atom flags)
	c_proc(SetConfigFlags_, {flags})
end procedure

constant OpenURL_ = define_c_proc(lib_, "OpenURL", {C_STRING})
public procedure OpenURL(object url)
	c_proc(OpenURL_, {url})
end procedure

constant SetTraceLogLevel_ = define_c_proc(lib_, "SetTraceLogLevel", {C_INT})
public procedure SetTraceLogLevel(atom logLevel)
	c_proc(SetTraceLogLevel_, {logLevel})
end procedure

public procedure TraceLog(atom logLevel, object text, sequence varargs = {}, sequence vartypes = {})
	c_proc(variadic_("TraceLog", {C_INT, C_STRING}, 0, varargs, vartypes), {logLevel, text} & varargs)
end procedure

constant SetTraceLogCallback_ = define_c_proc(lib_, "SetTraceLogCallback", {C_POINTER})
public procedure SetTraceLogCallback(atom callback)
	c_proc(SetTraceLogCallback_, {callback})
end procedure

constant MemAlloc_ = define_c_func(lib_, "MemAlloc", {C_UINT}, C_POINTER)
public function MemAlloc(atom size)
	return c_func(MemAlloc_, {size})
end function

constant MemRealloc_ = define_c_func(lib_, "MemRealloc", {C_POINTER, C_UINT}, C_POINTER)
public function MemRealloc(atom ptr, atom size)
	return c_func(MemRealloc_, {ptr, size})
end function

constant MemFree_ = define_c_proc(lib_, "MemFree", {C_POINTER})
public procedure MemFree(atom ptr)
	c_proc(MemFree_, {ptr})
end procedure

constant LoadFileData_ = define_c_func(lib_, "LoadFileData", {C_STRING, C_POINTER}, C_POINTER)
public function LoadFileData(object fileName, atom dataSize)
	return c_func(LoadFileData_, {fileName, dataSize})
end function

constant UnloadFileData_ = define_c_proc(lib_, "UnloadFileData", {C_POINTER})
public procedure UnloadFileData(atom data)
	c_proc(UnloadFileData_, {data})
end procedure

constant SaveFileData_ = define_c_func(lib_, "SaveFileData", {C_STRING, C_POINTER, C_INT}, C_BOOL8)
public function SaveFileData(object fileName, atom data, atom dataSize)
	return c_func(SaveFileData_, {fileName, data, dataSize})
end function

constant ExportDataAsCode_ = define_c_func(lib_, "ExportDataAsCode", {C_STRING, C_INT, C_STRING}, C_BOOL8)
public function ExportDataAsCode(object data, atom dataSize, object fileName)
	return c_func(ExportDataAsCode_, {data, dataSize, fileName})
end function

constant LoadFileText_ = define_c_func(lib_, "LoadFileText", {C_STRING}, C_POINTER)
public function LoadFileText(object fileName)
	return c_func(LoadFileText_, {fileName})
end function

constant UnloadFileText_ = define_c_proc(lib_, "UnloadFileText", {C_POINTER})
public procedure UnloadFileText(atom text)
	c_proc(UnloadFileText_, {text})
end procedure

constant SaveFileText_ = define_c_func(lib_, "SaveFileText", {C_STRING, C_STRING}, C_BOOL8)
public function SaveFileText(object fileName, object text)
	return c_func(SaveFileText_, {fileName, text})
end function

constant SetLoadFileDataCallback_ = define_c_proc(lib_, "SetLoadFileDataCallback", {C_POINTER})
public procedure SetLoadFileDataCallback(atom callback)
	c_proc(SetLoadFileDataCallback_, {callback})
end procedure

constant SetSaveFileDataCallback_ = define_c_proc(lib_, "SetSaveFileDataCallback", {C_POINTER})
public procedure SetSaveFileDataCallback(atom callback)
	c_proc(SetSaveFileDataCallback_, {callback})
end procedure

constant SetLoadFileTextCallback_ = define_c_proc(lib_, "SetLoadFileTextCallback", {C_POINTER})
public procedure SetLoadFileTextCallback(atom callback)
	c_proc(SetLoadFileTextCallback_, {callback})
end procedure

constant SetSaveFileTextCallback_ = define_c_proc(lib_, "SetSaveFileTextCallback", {C_POINTER})
public procedure SetSaveFileTextCallback(atom callback)
	c_proc(SetSaveFileTextCallback_, {callback})
end procedure

constant FileRename_ = define_c_func(lib_, "FileRename", {C_STRING, C_STRING}, C_INT)
public function FileRename(object fileName, object fileRename)
	return c_func(FileRename_, {fileName, fileRename})
end function

constant FileRemove_ = define_c_func(lib_, "FileRemove", {C_STRING}, C_INT)
public function FileRemove(object fileName)
	return c_func(FileRemove_, {fileName})
end function

constant FileCopy_ = define_c_func(lib_, "FileCopy", {C_STRING, C_STRING}, C_INT)
public function FileCopy(object srcPath, object dstPath)
	return c_func(FileCopy_, {srcPath, dstPath})
end function

constant FileMove_ = define_c_func(lib_, "FileMove", {C_STRING, C_STRING}, C_INT)
public function FileMove(object srcPath, object dstPath)
	return c_func(FileMove_, {srcPath, dstPath})
end function

constant FileTextReplace_ = define_c_func(lib_, "FileTextReplace", {C_STRING, C_STRING, C_STRING}, C_INT)
public function FileTextReplace(object fileName, object search, object replacement)
	return c_func(FileTextReplace_, {fileName, search, replacement})
end function

constant FileTextFindIndex_ = define_c_func(lib_, "FileTextFindIndex", {C_STRING, C_STRING}, C_INT)
public function FileTextFindIndex(object fileName, object search)
	return c_func(FileTextFindIndex_, {fileName, search})
end function

constant FileExists_ = define_c_func(lib_, "FileExists", {C_STRING}, C_BOOL8)
public function FileExists(object fileName)
	return c_func(FileExists_, {fileName})
end function

constant DirectoryExists_ = define_c_func(lib_, "DirectoryExists", {C_STRING}, C_BOOL8)
public function DirectoryExists(object dirPath)
	return c_func(DirectoryExists_, {dirPath})
end function

constant IsFileExtension_ = define_c_func(lib_, "IsFileExtension", {C_STRING, C_STRING}, C_BOOL8)
public function IsFileExtension(object fileName, object ext)
	return c_func(IsFileExtension_, {fileName, ext})
end function

constant IsFileHidden_ = define_c_func(lib_, "IsFileHidden", {C_STRING}, C_BOOL8)
public function IsFileHidden(object filePath)
	return c_func(IsFileHidden_, {filePath})
end function

constant GetFileLength_ = define_c_func(lib_, "GetFileLength", {C_STRING}, C_INT)
public function GetFileLength(object fileName)
	return c_func(GetFileLength_, {fileName})
end function

constant GetFileModTime_ = define_c_func(lib_, "GetFileModTime", {C_STRING}, C_LONG)
public function GetFileModTime(object fileName)
	return c_func(GetFileModTime_, {fileName})
end function

constant GetFileExtension_ = define_c_func(lib_, "GetFileExtension", {C_STRING}, C_STRING)
public function GetFileExtension(object fileName)
	return c_func(GetFileExtension_, {fileName})
end function

constant GetFileName_ = define_c_func(lib_, "GetFileName", {C_STRING}, C_STRING)
public function GetFileName(object filePath)
	return c_func(GetFileName_, {filePath})
end function

constant GetFileNameWithoutExt_ = define_c_func(lib_, "GetFileNameWithoutExt", {C_STRING}, C_STRING)
public function GetFileNameWithoutExt(object filePath)
	return c_func(GetFileNameWithoutExt_, {filePath})
end function

constant GetDirectoryPath_ = define_c_func(lib_, "GetDirectoryPath", {C_STRING}, C_STRING)
public function GetDirectoryPath(object filePath)
	return c_func(GetDirectoryPath_, {filePath})
end function

constant GetPrevDirectoryPath_ = define_c_func(lib_, "GetPrevDirectoryPath", {C_STRING}, C_STRING)
public function GetPrevDirectoryPath(object dirPath)
	return c_func(GetPrevDirectoryPath_, {dirPath})
end function

constant GetWorkingDirectory_ = define_c_func(lib_, "GetWorkingDirectory", {}, C_STRING)
public function GetWorkingDirectory()
	return c_func(GetWorkingDirectory_, {})
end function

constant GetApplicationDirectory_ = define_c_func(lib_, "GetApplicationDirectory", {}, C_STRING)
public function GetApplicationDirectory()
	return c_func(GetApplicationDirectory_, {})
end function

constant MakeDirectory_ = define_c_func(lib_, "MakeDirectory", {C_STRING}, C_INT)
public function MakeDirectory(object dirPath)
	return c_func(MakeDirectory_, {dirPath})
end function

constant ChangeDirectory_ = define_c_func(lib_, "ChangeDirectory", {C_STRING}, C_INT)
public function ChangeDirectory(object dirPath)
	return c_func(ChangeDirectory_, {dirPath})
end function

constant IsPathFile_ = define_c_func(lib_, "IsPathFile", {C_STRING}, C_BOOL8)
public function IsPathFile(object path)
	return c_func(IsPathFile_, {path})
end function

constant IsPathDirectory_ = define_c_func(lib_, "IsPathDirectory", {C_STRING}, C_BOOL8)
public function IsPathDirectory(object path)
	return c_func(IsPathDirectory_, {path})
end function

constant IsPathAbsolute_ = define_c_func(lib_, "IsPathAbsolute", {C_STRING}, C_BOOL8)
public function IsPathAbsolute(object path)
	return c_func(IsPathAbsolute_, {path})
end function

constant IsFileNameValid_ = define_c_func(lib_, "IsFileNameValid", {C_STRING}, C_BOOL8)
public function IsFileNameValid(object fileName)
	return c_func(IsFileNameValid_, {fileName})
end function

constant LoadDirectoryFiles_ = define_c_func(lib_, "LoadDirectoryFiles", {C_STRING}, FilePathList)
public function LoadDirectoryFiles(object dirPath)
	return c_func(LoadDirectoryFiles_, {dirPath})
end function

constant LoadDirectoryFilesEx_ = define_c_func(lib_, "LoadDirectoryFilesEx", {C_STRING, C_STRING, C_BOOL8}, FilePathList)
public function LoadDirectoryFilesEx(object basePath, object filter, atom scanSubdirs)
	return c_func(LoadDirectoryFilesEx_, {basePath, filter, scanSubdirs})
end function

constant UnloadDirectoryFiles_ = define_c_proc(lib_, "UnloadDirectoryFiles", {FilePathList})
public procedure UnloadDirectoryFiles(sequence files)
	c_proc(UnloadDirectoryFiles_, {files})
end procedure

constant IsFileDropped_ = define_c_func(lib_, "IsFileDropped", {}, C_BOOL8)
public function IsFileDropped()
	return c_func(IsFileDropped_, {})
end function

constant LoadDroppedFiles_ = define_c_func(lib_, "LoadDroppedFiles", {}, FilePathList)
public function LoadDroppedFiles()
	return c_func(LoadDroppedFiles_, {})
end function

constant UnloadDroppedFiles_ = define_c_proc(lib_, "UnloadDroppedFiles", {FilePathList})
public procedure UnloadDroppedFiles(sequence files)
	c_proc(UnloadDroppedFiles_, {files})
end procedure

constant GetDirectoryFileCount_ = define_c_func(lib_, "GetDirectoryFileCount", {C_STRING}, C_UINT)
public function GetDirectoryFileCount(object dirPath)
	return c_func(GetDirectoryFileCount_, {dirPath})
end function

constant GetDirectoryFileCountEx_ = define_c_func(lib_, "GetDirectoryFileCountEx", {C_STRING, C_STRING, C_BOOL8}, C_UINT)
public function GetDirectoryFileCountEx(object basePath, object filter, atom scanSubdirs)
	return c_func(GetDirectoryFileCountEx_, {basePath, filter, scanSubdirs})
end function

constant CompressData_ = define_c_func(lib_, "CompressData", {C_STRING, C_INT, C_POINTER}, C_POINTER)
public function CompressData(object data, atom dataSize, atom compDataSize)
	return c_func(CompressData_, {data, dataSize, compDataSize})
end function

constant DecompressData_ = define_c_func(lib_, "DecompressData", {C_STRING, C_INT, C_POINTER}, C_POINTER)
public function DecompressData(object compData, atom compDataSize, atom dataSize)
	return c_func(DecompressData_, {compData, compDataSize, dataSize})
end function

constant EncodeDataBase64_ = define_c_func(lib_, "EncodeDataBase64", {C_STRING, C_INT, C_POINTER}, C_POINTER)
public function EncodeDataBase64(object data, atom dataSize, atom outputSize)
	return c_func(EncodeDataBase64_, {data, dataSize, outputSize})
end function

constant DecodeDataBase64_ = define_c_func(lib_, "DecodeDataBase64", {C_STRING, C_POINTER}, C_POINTER)
public function DecodeDataBase64(object text, atom outputSize)
	return c_func(DecodeDataBase64_, {text, outputSize})
end function

constant ComputeCRC32_ = define_c_func(lib_, "ComputeCRC32", {C_STRING, C_INT}, C_UINT)
public function ComputeCRC32(object data, atom dataSize)
	return c_func(ComputeCRC32_, {data, dataSize})
end function

constant ComputeMD5_ = define_c_func(lib_, "ComputeMD5", {C_STRING, C_INT}, C_POINTER)
public function ComputeMD5(object data, atom dataSize)
	return c_func(ComputeMD5_, {data, dataSize})
end function

constant ComputeSHA1_ = define_c_func(lib_, "ComputeSHA1", {C_STRING, C_INT}, C_POINTER)
public function ComputeSHA1(object data, atom dataSize)
	return c_func(ComputeSHA1_, {data, dataSize})
end function

constant ComputeSHA256_ = define_c_func(lib_, "ComputeSHA256", {C_STRING, C_INT}, C_POINTER)
public function ComputeSHA256(object data, atom dataSize)
	return c_func(ComputeSHA256_, {data, dataSize})
end function

constant LoadAutomationEventList_ = define_c_func(lib_, "LoadAutomationEventList", {C_STRING}, AutomationEventList)
public function LoadAutomationEventList(object fileName)
	return c_func(LoadAutomationEventList_, {fileName})
end function

constant UnloadAutomationEventList_ = define_c_proc(lib_, "UnloadAutomationEventList", {AutomationEventList})
public procedure UnloadAutomationEventList(sequence list)
	c_proc(UnloadAutomationEventList_, {list})
end procedure

constant ExportAutomationEventList_ = define_c_func(lib_, "ExportAutomationEventList", {AutomationEventList, C_STRING}, C_BOOL8)
public function ExportAutomationEventList(sequence list, object fileName)
	return c_func(ExportAutomationEventList_, {list, fileName})
end function

constant SetAutomationEventList_ = define_c_proc(lib_, "SetAutomationEventList", {C_POINTER})
public procedure SetAutomationEventList(atom list)
	c_proc(SetAutomationEventList_, {list})
end procedure

constant SetAutomationEventBaseFrame_ = define_c_proc(lib_, "SetAutomationEventBaseFrame", {C_INT})
public procedure SetAutomationEventBaseFrame(atom frame)
	c_proc(SetAutomationEventBaseFrame_, {frame})
end procedure

constant StartAutomationEventRecording_ = define_c_proc(lib_, "StartAutomationEventRecording", {})
public procedure StartAutomationEventRecording()
	c_proc(StartAutomationEventRecording_, {})
end procedure

constant StopAutomationEventRecording_ = define_c_proc(lib_, "StopAutomationEventRecording", {})
public procedure StopAutomationEventRecording()
	c_proc(StopAutomationEventRecording_, {})
end procedure

constant PlayAutomationEvent_ = define_c_proc(lib_, "PlayAutomationEvent", {AutomationEvent})
public procedure PlayAutomationEvent(sequence event)
	c_proc(PlayAutomationEvent_, {event})
end procedure

constant IsKeyPressed_ = define_c_func(lib_, "IsKeyPressed", {C_INT}, C_BOOL8)
public function IsKeyPressed(atom key)
	return c_func(IsKeyPressed_, {key})
end function

constant IsKeyPressedRepeat_ = define_c_func(lib_, "IsKeyPressedRepeat", {C_INT}, C_BOOL8)
public function IsKeyPressedRepeat(atom key)
	return c_func(IsKeyPressedRepeat_, {key})
end function

constant IsKeyDown_ = define_c_func(lib_, "IsKeyDown", {C_INT}, C_BOOL8)
public function IsKeyDown(atom key)
	return c_func(IsKeyDown_, {key})
end function

constant IsKeyReleased_ = define_c_func(lib_, "IsKeyReleased", {C_INT}, C_BOOL8)
public function IsKeyReleased(atom key)
	return c_func(IsKeyReleased_, {key})
end function

constant IsKeyUp_ = define_c_func(lib_, "IsKeyUp", {C_INT}, C_BOOL8)
public function IsKeyUp(atom key)
	return c_func(IsKeyUp_, {key})
end function

constant GetKeyPressed_ = define_c_func(lib_, "GetKeyPressed", {}, C_INT)
public function GetKeyPressed()
	return c_func(GetKeyPressed_, {})
end function

constant GetCharPressed_ = define_c_func(lib_, "GetCharPressed", {}, C_INT)
public function GetCharPressed()
	return c_func(GetCharPressed_, {})
end function

constant GetKeyName_ = define_c_func(lib_, "GetKeyName", {C_INT}, C_STRING)
public function GetKeyName(atom key)
	return c_func(GetKeyName_, {key})
end function

constant SetExitKey_ = define_c_proc(lib_, "SetExitKey", {C_INT})
public procedure SetExitKey(atom key)
	c_proc(SetExitKey_, {key})
end procedure

constant IsGamepadAvailable_ = define_c_func(lib_, "IsGamepadAvailable", {C_INT}, C_BOOL8)
public function IsGamepadAvailable(atom gamepad)
	return c_func(IsGamepadAvailable_, {gamepad})
end function

constant GetGamepadName_ = define_c_func(lib_, "GetGamepadName", {C_INT}, C_STRING)
public function GetGamepadName(atom gamepad)
	return c_func(GetGamepadName_, {gamepad})
end function

constant IsGamepadButtonPressed_ = define_c_func(lib_, "IsGamepadButtonPressed", {C_INT, C_INT}, C_BOOL8)
public function IsGamepadButtonPressed(atom gamepad, atom button)
	return c_func(IsGamepadButtonPressed_, {gamepad, button})
end function

constant IsGamepadButtonDown_ = define_c_func(lib_, "IsGamepadButtonDown", {C_INT, C_INT}, C_BOOL8)
public function IsGamepadButtonDown(atom gamepad, atom button)
	return c_func(IsGamepadButtonDown_, {gamepad, button})
end function

constant IsGamepadButtonReleased_ = define_c_func(lib_, "IsGamepadButtonReleased", {C_INT, C_INT}, C_BOOL8)
public function IsGamepadButtonReleased(atom gamepad, atom button)
	return c_func(IsGamepadButtonReleased_, {gamepad, button})
end function

constant IsGamepadButtonUp_ = define_c_func(lib_, "IsGamepadButtonUp", {C_INT, C_INT}, C_BOOL8)
public function IsGamepadButtonUp(atom gamepad, atom button)
	return c_func(IsGamepadButtonUp_, {gamepad, button})
end function

constant GetGamepadButtonPressed_ = define_c_func(lib_, "GetGamepadButtonPressed", {}, C_INT)
public function GetGamepadButtonPressed()
	return c_func(GetGamepadButtonPressed_, {})
end function

constant GetGamepadAxisCount_ = define_c_func(lib_, "GetGamepadAxisCount", {C_INT}, C_INT)
public function GetGamepadAxisCount(atom gamepad)
	return c_func(GetGamepadAxisCount_, {gamepad})
end function

constant GetGamepadAxisMovement_ = define_c_func(lib_, "GetGamepadAxisMovement", {C_INT, C_INT}, C_FLOAT)
public function GetGamepadAxisMovement(atom gamepad, atom axis)
	return c_func(GetGamepadAxisMovement_, {gamepad, axis})
end function

constant SetGamepadMappings_ = define_c_func(lib_, "SetGamepadMappings", {C_STRING}, C_INT)
public function SetGamepadMappings(object mappings)
	return c_func(SetGamepadMappings_, {mappings})
end function

constant SetGamepadVibration_ = define_c_proc(lib_, "SetGamepadVibration", {C_INT, C_FLOAT, C_FLOAT, C_FLOAT})
public procedure SetGamepadVibration(atom gamepad, atom leftMotor, atom rightMotor, atom duration)
	c_proc(SetGamepadVibration_, {gamepad, leftMotor, rightMotor, duration})
end procedure

constant IsMouseButtonPressed_ = define_c_func(lib_, "IsMouseButtonPressed", {C_INT}, C_BOOL8)
public function IsMouseButtonPressed(atom button)
	return c_func(IsMouseButtonPressed_, {button})
end function

constant IsMouseButtonDown_ = define_c_func(lib_, "IsMouseButtonDown", {C_INT}, C_BOOL8)
public function IsMouseButtonDown(atom button)
	return c_func(IsMouseButtonDown_, {button})
end function

constant IsMouseButtonReleased_ = define_c_func(lib_, "IsMouseButtonReleased", {C_INT}, C_BOOL8)
public function IsMouseButtonReleased(atom button)
	return c_func(IsMouseButtonReleased_, {button})
end function

constant IsMouseButtonUp_ = define_c_func(lib_, "IsMouseButtonUp", {C_INT}, C_BOOL8)
public function IsMouseButtonUp(atom button)
	return c_func(IsMouseButtonUp_, {button})
end function

constant GetMouseX_ = define_c_func(lib_, "GetMouseX", {}, C_INT)
public function GetMouseX()
	return c_func(GetMouseX_, {})
end function

constant GetMouseY_ = define_c_func(lib_, "GetMouseY", {}, C_INT)
public function GetMouseY()
	return c_func(GetMouseY_, {})
end function

constant GetMousePosition_ = define_c_func(lib_, "GetMousePosition", {}, Vector2)
public function GetMousePosition()
	return c_func(GetMousePosition_, {})
end function

constant GetMouseDelta_ = define_c_func(lib_, "GetMouseDelta", {}, Vector2)
public function GetMouseDelta()
	return c_func(GetMouseDelta_, {})
end function

constant SetMousePosition_ = define_c_proc(lib_, "SetMousePosition", {C_INT, C_INT})
public procedure SetMousePosition(atom x, atom y)
	c_proc(SetMousePosition_, {x, y})
end procedure

constant SetMouseOffset_ = define_c_proc(lib_, "SetMouseOffset", {C_INT, C_INT})
public procedure SetMouseOffset(atom offsetX, atom offsetY)
	c_proc(SetMouseOffset_, {offsetX, offsetY})
end procedure

constant SetMouseScale_ = define_c_proc(lib_, "SetMouseScale", {C_FLOAT, C_FLOAT})
public procedure SetMouseScale(atom scaleX, atom scaleY)
	c_proc(SetMouseScale_, {scaleX, scaleY})
end procedure

constant GetMouseWheelMove_ = define_c_func(lib_, "GetMouseWheelMove", {}, C_FLOAT)
public function GetMouseWheelMove()
	return c_func(GetMouseWheelMove_, {})
end function

constant GetMouseWheelMoveV_ = define_c_func(lib_, "GetMouseWheelMoveV", {}, Vector2)
public function GetMouseWheelMoveV()
	return c_func(GetMouseWheelMoveV_, {})
end function

constant SetMouseCursor_ = define_c_proc(lib_, "SetMouseCursor", {C_INT})
public procedure SetMouseCursor(atom cursor)
	c_proc(SetMouseCursor_, {cursor})
end procedure

constant GetTouchX_ = define_c_func(lib_, "GetTouchX", {}, C_INT)
public function GetTouchX()
	return c_func(GetTouchX_, {})
end function

constant GetTouchY_ = define_c_func(lib_, "GetTouchY", {}, C_INT)
public function GetTouchY()
	return c_func(GetTouchY_, {})
end function

constant GetTouchPosition_ = define_c_func(lib_, "GetTouchPosition", {C_INT}, Vector2)
public function GetTouchPosition(atom index)
	return c_func(GetTouchPosition_, {index})
end function

constant GetTouchPointId_ = define_c_func(lib_, "GetTouchPointId", {C_INT}, C_INT)
public function GetTouchPointId(atom index)
	return c_func(GetTouchPointId_, {index})
end function

constant GetTouchPointCount_ = define_c_func(lib_, "GetTouchPointCount", {}, C_INT)
public function GetTouchPointCount()
	return c_func(GetTouchPointCount_, {})
end function

constant SetGesturesEnabled_ = define_c_proc(lib_, "SetGesturesEnabled", {C_UINT})
public procedure SetGesturesEnabled(atom flags)
	c_proc(SetGesturesEnabled_, {flags})
end procedure

constant IsGestureDetected_ = define_c_func(lib_, "IsGestureDetected", {C_UINT}, C_BOOL8)
public function IsGestureDetected(atom gesture)
	return c_func(IsGestureDetected_, {gesture})
end function

constant GetGestureDetected_ = define_c_func(lib_, "GetGestureDetected", {}, C_INT)
public function GetGestureDetected()
	return c_func(GetGestureDetected_, {})
end function

constant GetGestureHoldDuration_ = define_c_func(lib_, "GetGestureHoldDuration", {}, C_FLOAT)
public function GetGestureHoldDuration()
	return c_func(GetGestureHoldDuration_, {})
end function

constant GetGestureDragVector_ = define_c_func(lib_, "GetGestureDragVector", {}, Vector2)
public function GetGestureDragVector()
	return c_func(GetGestureDragVector_, {})
end function

constant GetGestureDragAngle_ = define_c_func(lib_, "GetGestureDragAngle", {}, C_FLOAT)
public function GetGestureDragAngle()
	return c_func(GetGestureDragAngle_, {})
end function

constant GetGesturePinchVector_ = define_c_func(lib_, "GetGesturePinchVector", {}, Vector2)
public function GetGesturePinchVector()
	return c_func(GetGesturePinchVector_, {})
end function

constant GetGesturePinchAngle_ = define_c_func(lib_, "GetGesturePinchAngle", {}, C_FLOAT)
public function GetGesturePinchAngle()
	return c_func(GetGesturePinchAngle_, {})
end function

constant UpdateCamera_ = define_c_proc(lib_, "UpdateCamera", {C_POINTER, C_INT})
public procedure UpdateCamera(atom camera, atom mode)
	c_proc(UpdateCamera_, {camera, mode})
end procedure

constant UpdateCameraPro_ = define_c_proc(lib_, "UpdateCameraPro", {C_POINTER, Vector3, Vector3, C_FLOAT})
public procedure UpdateCameraPro(atom camera, sequence movement, sequence rotation, atom zoom)
	c_proc(UpdateCameraPro_, {camera, movement, rotation, zoom})
end procedure

constant SetShapesTexture_ = define_c_proc(lib_, "SetShapesTexture", {Texture, Rectangle})
public procedure SetShapesTexture(sequence texture, sequence rec)
	c_proc(SetShapesTexture_, {texture, rec})
end procedure

constant GetShapesTexture_ = define_c_func(lib_, "GetShapesTexture", {}, Texture)
public function GetShapesTexture()
	return c_func(GetShapesTexture_, {})
end function

constant GetShapesTextureRectangle_ = define_c_func(lib_, "GetShapesTextureRectangle", {}, Rectangle)
public function GetShapesTextureRectangle()
	return c_func(GetShapesTextureRectangle_, {})
end function

constant DrawPixel_ = define_c_proc(lib_, "DrawPixel", {C_INT, C_INT, Color})
public procedure DrawPixel(atom posX, atom posY, sequence color)
	c_proc(DrawPixel_, {posX, posY, color})
end procedure

constant DrawPixelV_ = define_c_proc(lib_, "DrawPixelV", {Vector2, Color})
public procedure DrawPixelV(sequence position_, sequence color)
	c_proc(DrawPixelV_, {position_, color})
end procedure

constant DrawLine_ = define_c_proc(lib_, "DrawLine", {C_INT, C_INT, C_INT, C_INT, Color})
public procedure DrawLine(atom startPosX, atom startPosY, atom endPosX, atom endPosY, sequence color)
	c_proc(DrawLine_, {startPosX, startPosY, endPosX, endPosY, color})
end procedure

constant DrawLineV_ = define_c_proc(lib_, "DrawLineV", {Vector2, Vector2, Color})
public procedure DrawLineV(sequence startPos, sequence endPos, sequence color)
	c_proc(DrawLineV_, {startPos, endPos, color})
end procedure

constant DrawLineEx_ = define_c_proc(lib_, "DrawLineEx", {Vector2, Vector2, C_FLOAT, Color})
public procedure DrawLineEx(sequence startPos, sequence endPos, atom thick, sequence color)
	c_proc(DrawLineEx_, {startPos, endPos, thick, color})
end procedure

constant DrawLineStrip_ = define_c_proc(lib_, "DrawLineStrip", {{Vector2}, C_INT, Color})
public procedure DrawLineStrip(object points, atom pointCount, sequence color)
	c_proc(DrawLineStrip_, {structs_(points, 1), pointCount, color})
end procedure

constant DrawLineBezier_ = define_c_proc(lib_, "DrawLineBezier", {Vector2, Vector2, C_FLOAT, Color})
public procedure DrawLineBezier(sequence startPos, sequence endPos, atom thick, sequence color)
	c_proc(DrawLineBezier_, {startPos, endPos, thick, color})
end procedure

constant DrawLineDashed_ = define_c_proc(lib_, "DrawLineDashed", {Vector2, Vector2, C_INT, C_INT, Color})
public procedure DrawLineDashed(sequence startPos, sequence endPos, atom dashSize, atom spaceSize, sequence color)
	c_proc(DrawLineDashed_, {startPos, endPos, dashSize, spaceSize, color})
end procedure

constant DrawTriangle_ = define_c_proc(lib_, "DrawTriangle", {Vector2, Vector2, Vector2, Color})
public procedure DrawTriangle(sequence v1, sequence v2, sequence v3, sequence color)
	c_proc(DrawTriangle_, {v1, v2, v3, color})
end procedure

constant DrawTriangleGradient_ = define_c_proc(lib_, "DrawTriangleGradient", {Vector2, Vector2, Vector2, Color, Color, Color})
public procedure DrawTriangleGradient(sequence v1, sequence v2, sequence v3, sequence c1, sequence c2, sequence c3)
	c_proc(DrawTriangleGradient_, {v1, v2, v3, c1, c2, c3})
end procedure

constant DrawTriangleLines_ = define_c_proc(lib_, "DrawTriangleLines", {Vector2, Vector2, Vector2, Color})
public procedure DrawTriangleLines(sequence v1, sequence v2, sequence v3, sequence color)
	c_proc(DrawTriangleLines_, {v1, v2, v3, color})
end procedure

constant DrawTriangleLinesEx_ = define_c_proc(lib_, "DrawTriangleLinesEx", {Vector2, Vector2, Vector2, C_FLOAT, Color})
public procedure DrawTriangleLinesEx(sequence v1, sequence v2, sequence v3, atom thick, sequence color)
	c_proc(DrawTriangleLinesEx_, {v1, v2, v3, thick, color})
end procedure

constant DrawTriangleFan_ = define_c_proc(lib_, "DrawTriangleFan", {{Vector2}, C_INT, Color})
public procedure DrawTriangleFan(object points, atom pointCount, sequence color)
	c_proc(DrawTriangleFan_, {structs_(points, 1), pointCount, color})
end procedure

constant DrawTriangleStrip_ = define_c_proc(lib_, "DrawTriangleStrip", {{Vector2}, C_INT, Color})
public procedure DrawTriangleStrip(object points, atom pointCount, sequence color)
	c_proc(DrawTriangleStrip_, {structs_(points, 1), pointCount, color})
end procedure

constant DrawRectangle_ = define_c_proc(lib_, "DrawRectangle", {C_INT, C_INT, C_INT, C_INT, Color})
public procedure DrawRectangle(atom posX, atom posY, atom width, atom height, sequence color)
	c_proc(DrawRectangle_, {posX, posY, width, height, color})
end procedure

constant DrawRectangleV_ = define_c_proc(lib_, "DrawRectangleV", {Vector2, Vector2, Color})
public procedure DrawRectangleV(sequence position_, sequence size, sequence color)
	c_proc(DrawRectangleV_, {position_, size, color})
end procedure

constant DrawRectangleRec_ = define_c_proc(lib_, "DrawRectangleRec", {Rectangle, Color})
public procedure DrawRectangleRec(sequence rec, sequence color)
	c_proc(DrawRectangleRec_, {rec, color})
end procedure

constant DrawRectanglePro_ = define_c_proc(lib_, "DrawRectanglePro", {Rectangle, Vector2, C_FLOAT, Color})
public procedure DrawRectanglePro(sequence rec, sequence origin, atom rotation, sequence color)
	c_proc(DrawRectanglePro_, {rec, origin, rotation, color})
end procedure

constant DrawRectangleGradientV_ = define_c_proc(lib_, "DrawRectangleGradientV", {C_INT, C_INT, C_INT, C_INT, Color, Color})
public procedure DrawRectangleGradientV(atom posX, atom posY, atom width, atom height, sequence top, sequence bottom)
	c_proc(DrawRectangleGradientV_, {posX, posY, width, height, top, bottom})
end procedure

constant DrawRectangleGradientH_ = define_c_proc(lib_, "DrawRectangleGradientH", {C_INT, C_INT, C_INT, C_INT, Color, Color})
public procedure DrawRectangleGradientH(atom posX, atom posY, atom width, atom height, sequence left, sequence right)
	c_proc(DrawRectangleGradientH_, {posX, posY, width, height, left, right})
end procedure

constant DrawRectangleGradientEx_ = define_c_proc(lib_, "DrawRectangleGradientEx", {Rectangle, Color, Color, Color, Color})
public procedure DrawRectangleGradientEx(sequence rec, sequence col1, sequence col2, sequence col3, sequence col4)
	c_proc(DrawRectangleGradientEx_, {rec, col1, col2, col3, col4})
end procedure

constant DrawRectangleLines_ = define_c_proc(lib_, "DrawRectangleLines", {C_INT, C_INT, C_INT, C_INT, Color})
public procedure DrawRectangleLines(atom posX, atom posY, atom width, atom height, sequence color)
	c_proc(DrawRectangleLines_, {posX, posY, width, height, color})
end procedure

constant DrawRectangleLinesEx_ = define_c_proc(lib_, "DrawRectangleLinesEx", {Rectangle, C_FLOAT, Color})
public procedure DrawRectangleLinesEx(sequence rec, atom thick, sequence color)
	c_proc(DrawRectangleLinesEx_, {rec, thick, color})
end procedure

constant DrawRectangleRounded_ = define_c_proc(lib_, "DrawRectangleRounded", {Rectangle, C_FLOAT, C_INT, Color})
public procedure DrawRectangleRounded(sequence rec, atom roundness, atom segments, sequence color)
	c_proc(DrawRectangleRounded_, {rec, roundness, segments, color})
end procedure

constant DrawRectangleRoundedLines_ = define_c_proc(lib_, "DrawRectangleRoundedLines", {Rectangle, C_FLOAT, C_INT, Color})
public procedure DrawRectangleRoundedLines(sequence rec, atom roundness, atom segments, sequence color)
	c_proc(DrawRectangleRoundedLines_, {rec, roundness, segments, color})
end procedure

constant DrawRectangleRoundedLinesEx_ = define_c_proc(lib_, "DrawRectangleRoundedLinesEx", {Rectangle, C_FLOAT, C_INT, C_FLOAT, Color})
public procedure DrawRectangleRoundedLinesEx(sequence rec, atom roundness, atom segments, atom thick, sequence color)
	c_proc(DrawRectangleRoundedLinesEx_, {rec, roundness, segments, thick, color})
end procedure

constant DrawPoly_ = define_c_proc(lib_, "DrawPoly", {Vector2, C_INT, C_FLOAT, C_FLOAT, Color})
public procedure DrawPoly(sequence center, atom sides, atom radius, atom rotation, sequence color)
	c_proc(DrawPoly_, {center, sides, radius, rotation, color})
end procedure

constant DrawPolyLines_ = define_c_proc(lib_, "DrawPolyLines", {Vector2, C_INT, C_FLOAT, C_FLOAT, Color})
public procedure DrawPolyLines(sequence center, atom sides, atom radius, atom rotation, sequence color)
	c_proc(DrawPolyLines_, {center, sides, radius, rotation, color})
end procedure

constant DrawPolyLinesEx_ = define_c_proc(lib_, "DrawPolyLinesEx", {Vector2, C_INT, C_FLOAT, C_FLOAT, C_FLOAT, Color})
public procedure DrawPolyLinesEx(sequence center, atom sides, atom radius, atom rotation, atom thick, sequence color)
	c_proc(DrawPolyLinesEx_, {center, sides, radius, rotation, thick, color})
end procedure

constant DrawCircle_ = define_c_proc(lib_, "DrawCircle", {C_INT, C_INT, C_FLOAT, Color})
public procedure DrawCircle(atom centerX, atom centerY, atom radius, sequence color)
	c_proc(DrawCircle_, {centerX, centerY, radius, color})
end procedure

constant DrawCircleV_ = define_c_proc(lib_, "DrawCircleV", {Vector2, C_FLOAT, Color})
public procedure DrawCircleV(sequence center, atom radius, sequence color)
	c_proc(DrawCircleV_, {center, radius, color})
end procedure

constant DrawCircleGradient_ = define_c_proc(lib_, "DrawCircleGradient", {Vector2, C_FLOAT, Color, Color})
public procedure DrawCircleGradient(sequence center, atom radius, sequence inner, sequence outer)
	c_proc(DrawCircleGradient_, {center, radius, inner, outer})
end procedure

constant DrawCircleSector_ = define_c_proc(lib_, "DrawCircleSector", {Vector2, C_FLOAT, C_FLOAT, C_FLOAT, C_INT, Color})
public procedure DrawCircleSector(sequence center, atom radius, atom startAngle, atom endAngle, atom segments, sequence color)
	c_proc(DrawCircleSector_, {center, radius, startAngle, endAngle, segments, color})
end procedure

constant DrawCircleSectorLines_ = define_c_proc(lib_, "DrawCircleSectorLines", {Vector2, C_FLOAT, C_FLOAT, C_FLOAT, C_INT, Color})
public procedure DrawCircleSectorLines(sequence center, atom radius, atom startAngle, atom endAngle, atom segments, sequence color)
	c_proc(DrawCircleSectorLines_, {center, radius, startAngle, endAngle, segments, color})
end procedure

constant DrawCircleSectorLinesEx_ = define_c_proc(lib_, "DrawCircleSectorLinesEx", {Vector2, C_FLOAT, C_FLOAT, C_FLOAT, C_INT, C_FLOAT, Color})
public procedure DrawCircleSectorLinesEx(sequence center, atom radius, atom startAngle, atom endAngle, atom segments, atom thick, sequence color)
	c_proc(DrawCircleSectorLinesEx_, {center, radius, startAngle, endAngle, segments, thick, color})
end procedure

constant DrawCircleLines_ = define_c_proc(lib_, "DrawCircleLines", {C_INT, C_INT, C_FLOAT, Color})
public procedure DrawCircleLines(atom centerX, atom centerY, atom radius, sequence color)
	c_proc(DrawCircleLines_, {centerX, centerY, radius, color})
end procedure

constant DrawCircleLinesV_ = define_c_proc(lib_, "DrawCircleLinesV", {Vector2, C_FLOAT, Color})
public procedure DrawCircleLinesV(sequence center, atom radius, sequence color)
	c_proc(DrawCircleLinesV_, {center, radius, color})
end procedure

constant DrawCircleLinesEx_ = define_c_proc(lib_, "DrawCircleLinesEx", {Vector2, C_FLOAT, C_FLOAT, Color})
public procedure DrawCircleLinesEx(sequence center, atom radius, atom thick, sequence color)
	c_proc(DrawCircleLinesEx_, {center, radius, thick, color})
end procedure

constant DrawEllipse_ = define_c_proc(lib_, "DrawEllipse", {C_INT, C_INT, C_FLOAT, C_FLOAT, Color})
public procedure DrawEllipse(atom centerX, atom centerY, atom radiusH, atom radiusV, sequence color)
	c_proc(DrawEllipse_, {centerX, centerY, radiusH, radiusV, color})
end procedure

constant DrawEllipseV_ = define_c_proc(lib_, "DrawEllipseV", {Vector2, C_FLOAT, C_FLOAT, Color})
public procedure DrawEllipseV(sequence center, atom radiusH, atom radiusV, sequence color)
	c_proc(DrawEllipseV_, {center, radiusH, radiusV, color})
end procedure

constant DrawEllipseLines_ = define_c_proc(lib_, "DrawEllipseLines", {C_INT, C_INT, C_FLOAT, C_FLOAT, Color})
public procedure DrawEllipseLines(atom centerX, atom centerY, atom radiusH, atom radiusV, sequence color)
	c_proc(DrawEllipseLines_, {centerX, centerY, radiusH, radiusV, color})
end procedure

constant DrawEllipseLinesV_ = define_c_proc(lib_, "DrawEllipseLinesV", {Vector2, C_FLOAT, C_FLOAT, Color})
public procedure DrawEllipseLinesV(sequence center, atom radiusH, atom radiusV, sequence color)
	c_proc(DrawEllipseLinesV_, {center, radiusH, radiusV, color})
end procedure

constant DrawEllipseLinesEx_ = define_c_proc(lib_, "DrawEllipseLinesEx", {Vector2, C_FLOAT, C_FLOAT, C_FLOAT, Color})
public procedure DrawEllipseLinesEx(sequence center, atom radiusH, atom radiusV, atom thick, sequence color)
	c_proc(DrawEllipseLinesEx_, {center, radiusH, radiusV, thick, color})
end procedure

constant DrawRing_ = define_c_proc(lib_, "DrawRing", {Vector2, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_INT, Color})
public procedure DrawRing(sequence center, atom innerRadius, atom outerRadius, atom startAngle, atom endAngle, atom segments, sequence color)
	c_proc(DrawRing_, {center, innerRadius, outerRadius, startAngle, endAngle, segments, color})
end procedure

constant DrawRingLines_ = define_c_proc(lib_, "DrawRingLines", {Vector2, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_INT, Color})
public procedure DrawRingLines(sequence center, atom innerRadius, atom outerRadius, atom startAngle, atom endAngle, atom segments, sequence color)
	c_proc(DrawRingLines_, {center, innerRadius, outerRadius, startAngle, endAngle, segments, color})
end procedure

constant DrawRingLinesEx_ = define_c_proc(lib_, "DrawRingLinesEx", {Vector2, C_FLOAT, C_FLOAT, C_FLOAT, C_FLOAT, C_INT, C_FLOAT, Color})
public procedure DrawRingLinesEx(sequence center, atom innerRadius, atom outerRadius, atom startAngle, atom endAngle, atom segments, atom thick, sequence color)
	c_proc(DrawRingLinesEx_, {center, innerRadius, outerRadius, startAngle, endAngle, segments, thick, color})
end procedure

constant DrawSplineLinear_ = define_c_proc(lib_, "DrawSplineLinear", {{Vector2}, C_INT, C_FLOAT, Color})
public procedure DrawSplineLinear(object points, atom pointCount, atom thick, sequence color)
	c_proc(DrawSplineLinear_, {structs_(points, 1), pointCount, thick, color})
end procedure

constant DrawSplineBasis_ = define_c_proc(lib_, "DrawSplineBasis", {{Vector2}, C_INT, C_FLOAT, Color})
public procedure DrawSplineBasis(object points, atom pointCount, atom thick, sequence color)
	c_proc(DrawSplineBasis_, {structs_(points, 1), pointCount, thick, color})
end procedure

constant DrawSplineCatmullRom_ = define_c_proc(lib_, "DrawSplineCatmullRom", {{Vector2}, C_INT, C_FLOAT, Color})
public procedure DrawSplineCatmullRom(object points, atom pointCount, atom thick, sequence color)
	c_proc(DrawSplineCatmullRom_, {structs_(points, 1), pointCount, thick, color})
end procedure

constant DrawSplineBezierQuadratic_ = define_c_proc(lib_, "DrawSplineBezierQuadratic", {{Vector2}, C_INT, C_FLOAT, Color})
public procedure DrawSplineBezierQuadratic(object points, atom pointCount, atom thick, sequence color)
	c_proc(DrawSplineBezierQuadratic_, {structs_(points, 1), pointCount, thick, color})
end procedure

constant DrawSplineBezierCubic_ = define_c_proc(lib_, "DrawSplineBezierCubic", {{Vector2}, C_INT, C_FLOAT, Color})
public procedure DrawSplineBezierCubic(object points, atom pointCount, atom thick, sequence color)
	c_proc(DrawSplineBezierCubic_, {structs_(points, 1), pointCount, thick, color})
end procedure

constant DrawSplineSegmentLinear_ = define_c_proc(lib_, "DrawSplineSegmentLinear", {Vector2, Vector2, C_FLOAT, Color})
public procedure DrawSplineSegmentLinear(sequence p1, sequence p2, atom thick, sequence color)
	c_proc(DrawSplineSegmentLinear_, {p1, p2, thick, color})
end procedure

constant DrawSplineSegmentBasis_ = define_c_proc(lib_, "DrawSplineSegmentBasis", {Vector2, Vector2, Vector2, Vector2, C_FLOAT, Color})
public procedure DrawSplineSegmentBasis(sequence p1, sequence p2, sequence p3, sequence p4, atom thick, sequence color)
	c_proc(DrawSplineSegmentBasis_, {p1, p2, p3, p4, thick, color})
end procedure

constant DrawSplineSegmentCatmullRom_ = define_c_proc(lib_, "DrawSplineSegmentCatmullRom", {Vector2, Vector2, Vector2, Vector2, C_FLOAT, Color})
public procedure DrawSplineSegmentCatmullRom(sequence p1, sequence p2, sequence p3, sequence p4, atom thick, sequence color)
	c_proc(DrawSplineSegmentCatmullRom_, {p1, p2, p3, p4, thick, color})
end procedure

constant DrawSplineSegmentBezierQuadratic_ = define_c_proc(lib_, "DrawSplineSegmentBezierQuadratic", {Vector2, Vector2, Vector2, C_FLOAT, Color})
public procedure DrawSplineSegmentBezierQuadratic(sequence p1, sequence c2, sequence p3, atom thick, sequence color)
	c_proc(DrawSplineSegmentBezierQuadratic_, {p1, c2, p3, thick, color})
end procedure

constant DrawSplineSegmentBezierCubic_ = define_c_proc(lib_, "DrawSplineSegmentBezierCubic", {Vector2, Vector2, Vector2, Vector2, C_FLOAT, Color})
public procedure DrawSplineSegmentBezierCubic(sequence p1, sequence c2, sequence c3, sequence p4, atom thick, sequence color)
	c_proc(DrawSplineSegmentBezierCubic_, {p1, c2, c3, p4, thick, color})
end procedure

constant GetSplinePointLinear_ = define_c_func(lib_, "GetSplinePointLinear", {Vector2, Vector2, C_FLOAT}, Vector2)
public function GetSplinePointLinear(sequence startPos, sequence endPos, atom t)
	return c_func(GetSplinePointLinear_, {startPos, endPos, t})
end function

constant GetSplinePointBasis_ = define_c_func(lib_, "GetSplinePointBasis", {Vector2, Vector2, Vector2, Vector2, C_FLOAT}, Vector2)
public function GetSplinePointBasis(sequence p1, sequence p2, sequence p3, sequence p4, atom t)
	return c_func(GetSplinePointBasis_, {p1, p2, p3, p4, t})
end function

constant GetSplinePointCatmullRom_ = define_c_func(lib_, "GetSplinePointCatmullRom", {Vector2, Vector2, Vector2, Vector2, C_FLOAT}, Vector2)
public function GetSplinePointCatmullRom(sequence p1, sequence p2, sequence p3, sequence p4, atom t)
	return c_func(GetSplinePointCatmullRom_, {p1, p2, p3, p4, t})
end function

constant GetSplinePointBezierQuadratic_ = define_c_func(lib_, "GetSplinePointBezierQuadratic", {Vector2, Vector2, Vector2, C_FLOAT}, Vector2)
public function GetSplinePointBezierQuadratic(sequence p1, sequence c2, sequence p3, atom t)
	return c_func(GetSplinePointBezierQuadratic_, {p1, c2, p3, t})
end function

constant GetSplinePointBezierCubic_ = define_c_func(lib_, "GetSplinePointBezierCubic", {Vector2, Vector2, Vector2, Vector2, C_FLOAT}, Vector2)
public function GetSplinePointBezierCubic(sequence p1, sequence c2, sequence c3, sequence p4, atom t)
	return c_func(GetSplinePointBezierCubic_, {p1, c2, c3, p4, t})
end function

constant CheckCollisionRecs_ = define_c_func(lib_, "CheckCollisionRecs", {Rectangle, Rectangle}, C_BOOL8)
public function CheckCollisionRecs(sequence rec1, sequence rec2)
	return c_func(CheckCollisionRecs_, {rec1, rec2})
end function

constant CheckCollisionCircles_ = define_c_func(lib_, "CheckCollisionCircles", {Vector2, C_FLOAT, Vector2, C_FLOAT}, C_BOOL8)
public function CheckCollisionCircles(sequence center1, atom radius1, sequence center2, atom radius2)
	return c_func(CheckCollisionCircles_, {center1, radius1, center2, radius2})
end function

constant CheckCollisionCircleRec_ = define_c_func(lib_, "CheckCollisionCircleRec", {Vector2, C_FLOAT, Rectangle}, C_BOOL8)
public function CheckCollisionCircleRec(sequence center, atom radius, sequence rec)
	return c_func(CheckCollisionCircleRec_, {center, radius, rec})
end function

constant CheckCollisionCircleLine_ = define_c_func(lib_, "CheckCollisionCircleLine", {Vector2, C_FLOAT, Vector2, Vector2}, C_BOOL8)
public function CheckCollisionCircleLine(sequence center, atom radius, sequence p1, sequence p2)
	return c_func(CheckCollisionCircleLine_, {center, radius, p1, p2})
end function

constant CheckCollisionPointRec_ = define_c_func(lib_, "CheckCollisionPointRec", {Vector2, Rectangle}, C_BOOL8)
public function CheckCollisionPointRec(sequence point, sequence rec)
	return c_func(CheckCollisionPointRec_, {point, rec})
end function

constant CheckCollisionPointCircle_ = define_c_func(lib_, "CheckCollisionPointCircle", {Vector2, Vector2, C_FLOAT}, C_BOOL8)
public function CheckCollisionPointCircle(sequence point, sequence center, atom radius)
	return c_func(CheckCollisionPointCircle_, {point, center, radius})
end function

constant CheckCollisionPointTriangle_ = define_c_func(lib_, "CheckCollisionPointTriangle", {Vector2, Vector2, Vector2, Vector2}, C_BOOL8)
public function CheckCollisionPointTriangle(sequence point, sequence p1, sequence p2, sequence p3)
	return c_func(CheckCollisionPointTriangle_, {point, p1, p2, p3})
end function

constant CheckCollisionPointLine_ = define_c_func(lib_, "CheckCollisionPointLine", {Vector2, Vector2, Vector2, C_INT}, C_BOOL8)
public function CheckCollisionPointLine(sequence point, sequence p1, sequence p2, atom threshold)
	return c_func(CheckCollisionPointLine_, {point, p1, p2, threshold})
end function

constant CheckCollisionPointPoly_ = define_c_func(lib_, "CheckCollisionPointPoly", {Vector2, {Vector2}, C_INT}, C_BOOL8)
public function CheckCollisionPointPoly(sequence point, object points, atom pointCount)
	return c_func(CheckCollisionPointPoly_, {point, structs_(points, 1), pointCount})
end function

constant CheckCollisionLines_ = define_c_func(lib_, "CheckCollisionLines", {Vector2, Vector2, Vector2, Vector2, C_POINTER}, C_BOOL8)
public function CheckCollisionLines(sequence startPos1, sequence endPos1, sequence startPos2, sequence endPos2, atom collisionPoint)
	return c_func(CheckCollisionLines_, {startPos1, endPos1, startPos2, endPos2, collisionPoint})
end function

constant GetCollisionRec_ = define_c_func(lib_, "GetCollisionRec", {Rectangle, Rectangle}, Rectangle)
public function GetCollisionRec(sequence rec1, sequence rec2)
	return c_func(GetCollisionRec_, {rec1, rec2})
end function

constant LoadImage_ = define_c_func(lib_, "LoadImage", {C_STRING}, Image)
public function LoadImage(object fileName)
	return c_func(LoadImage_, {fileName})
end function

constant LoadImageRaw_ = define_c_func(lib_, "LoadImageRaw", {C_STRING, C_INT, C_INT, C_INT, C_INT}, Image)
public function LoadImageRaw(object fileName, atom width, atom height, atom format, atom headerSize)
	return c_func(LoadImageRaw_, {fileName, width, height, format, headerSize})
end function

constant LoadImageAnim_ = define_c_func(lib_, "LoadImageAnim", {C_STRING, C_POINTER}, Image)
public function LoadImageAnim(object fileName, atom frames)
	return c_func(LoadImageAnim_, {fileName, frames})
end function

constant LoadImageAnimFromMemory_ = define_c_func(lib_, "LoadImageAnimFromMemory", {C_STRING, C_STRING, C_INT, C_POINTER}, Image)
public function LoadImageAnimFromMemory(object fileType, object fileData, atom dataSize, atom frames)
	return c_func(LoadImageAnimFromMemory_, {fileType, fileData, dataSize, frames})
end function

constant LoadImageFromMemory_ = define_c_func(lib_, "LoadImageFromMemory", {C_STRING, C_STRING, C_INT}, Image)
public function LoadImageFromMemory(object fileType, object fileData, atom dataSize)
	return c_func(LoadImageFromMemory_, {fileType, fileData, dataSize})
end function

constant LoadImageFromTexture_ = define_c_func(lib_, "LoadImageFromTexture", {Texture}, Image)
public function LoadImageFromTexture(sequence texture)
	return c_func(LoadImageFromTexture_, {texture})
end function

constant LoadImageFromScreen_ = define_c_func(lib_, "LoadImageFromScreen", {}, Image)
public function LoadImageFromScreen()
	return c_func(LoadImageFromScreen_, {})
end function

constant IsImageValid_ = define_c_func(lib_, "IsImageValid", {Image}, C_BOOL8)
public function IsImageValid(sequence image)
	return c_func(IsImageValid_, {image})
end function

constant UnloadImage_ = define_c_proc(lib_, "UnloadImage", {Image})
public procedure UnloadImage(sequence image)
	c_proc(UnloadImage_, {image})
end procedure

constant ExportImage_ = define_c_func(lib_, "ExportImage", {Image, C_STRING}, C_BOOL8)
public function ExportImage(sequence image, object fileName)
	return c_func(ExportImage_, {image, fileName})
end function

constant ExportImageToMemory_ = define_c_func(lib_, "ExportImageToMemory", {Image, C_STRING, C_POINTER}, C_POINTER)
public function ExportImageToMemory(sequence image, object fileType, atom fileSize)
	return c_func(ExportImageToMemory_, {image, fileType, fileSize})
end function

constant ExportImageAsCode_ = define_c_func(lib_, "ExportImageAsCode", {Image, C_STRING}, C_BOOL8)
public function ExportImageAsCode(sequence image, object fileName)
	return c_func(ExportImageAsCode_, {image, fileName})
end function

constant GenImageColor_ = define_c_func(lib_, "GenImageColor", {C_INT, C_INT, Color}, Image)
public function GenImageColor(atom width, atom height, sequence color)
	return c_func(GenImageColor_, {width, height, color})
end function

constant GenImageGradientLinear_ = define_c_func(lib_, "GenImageGradientLinear", {C_INT, C_INT, C_INT, Color, Color}, Image)
public function GenImageGradientLinear(atom width, atom height, atom direction, sequence start, sequence end_)
	return c_func(GenImageGradientLinear_, {width, height, direction, start, end_})
end function

constant GenImageGradientRadial_ = define_c_func(lib_, "GenImageGradientRadial", {C_INT, C_INT, C_FLOAT, Color, Color}, Image)
public function GenImageGradientRadial(atom width, atom height, atom density, sequence inner, sequence outer)
	return c_func(GenImageGradientRadial_, {width, height, density, inner, outer})
end function

constant GenImageGradientSquare_ = define_c_func(lib_, "GenImageGradientSquare", {C_INT, C_INT, C_FLOAT, Color, Color}, Image)
public function GenImageGradientSquare(atom width, atom height, atom density, sequence inner, sequence outer)
	return c_func(GenImageGradientSquare_, {width, height, density, inner, outer})
end function

constant GenImageChecked_ = define_c_func(lib_, "GenImageChecked", {C_INT, C_INT, C_INT, C_INT, Color, Color}, Image)
public function GenImageChecked(atom width, atom height, atom checksX, atom checksY, sequence col1, sequence col2)
	return c_func(GenImageChecked_, {width, height, checksX, checksY, col1, col2})
end function

constant GenImageWhiteNoise_ = define_c_func(lib_, "GenImageWhiteNoise", {C_INT, C_INT, C_FLOAT}, Image)
public function GenImageWhiteNoise(atom width, atom height, atom factor)
	return c_func(GenImageWhiteNoise_, {width, height, factor})
end function

constant GenImagePerlinNoise_ = define_c_func(lib_, "GenImagePerlinNoise", {C_INT, C_INT, C_INT, C_INT, C_FLOAT}, Image)
public function GenImagePerlinNoise(atom width, atom height, atom offsetX, atom offsetY, atom scale)
	return c_func(GenImagePerlinNoise_, {width, height, offsetX, offsetY, scale})
end function

constant GenImageCellular_ = define_c_func(lib_, "GenImageCellular", {C_INT, C_INT, C_INT}, Image)
public function GenImageCellular(atom width, atom height, atom tileSize)
	return c_func(GenImageCellular_, {width, height, tileSize})
end function

constant GenImageText_ = define_c_func(lib_, "GenImageText", {C_INT, C_INT, C_STRING}, Image)
public function GenImageText(atom width, atom height, object text)
	return c_func(GenImageText_, {width, height, text})
end function

constant ImageCopy_ = define_c_func(lib_, "ImageCopy", {Image}, Image)
public function ImageCopy(sequence image)
	return c_func(ImageCopy_, {image})
end function

constant ImageFromImage_ = define_c_func(lib_, "ImageFromImage", {Image, Rectangle}, Image)
public function ImageFromImage(sequence image, sequence rec)
	return c_func(ImageFromImage_, {image, rec})
end function

constant ImageFromChannel_ = define_c_func(lib_, "ImageFromChannel", {Image, C_INT}, Image)
public function ImageFromChannel(sequence image, atom selectedChannel)
	return c_func(ImageFromChannel_, {image, selectedChannel})
end function

constant ImageText_ = define_c_func(lib_, "ImageText", {C_STRING, C_INT, Color}, Image)
public function ImageText(object text, atom fontSize, sequence color)
	return c_func(ImageText_, {text, fontSize, color})
end function

constant ImageTextEx_ = define_c_func(lib_, "ImageTextEx", {Font, C_STRING, C_FLOAT, C_FLOAT, Color}, Image)
public function ImageTextEx(sequence font, object text, atom fontSize, atom spacing, sequence tint)
	return c_func(ImageTextEx_, {font, text, fontSize, spacing, tint})
end function

constant ImageFormat_ = define_c_proc(lib_, "ImageFormat", {C_POINTER, C_INT})
public procedure ImageFormat(atom image, atom newFormat)
	c_proc(ImageFormat_, {image, newFormat})
end procedure

constant ImageToPOT_ = define_c_proc(lib_, "ImageToPOT", {C_POINTER, Color})
public procedure ImageToPOT(atom image, sequence fill)
	c_proc(ImageToPOT_, {image, fill})
end procedure

constant ImageCrop_ = define_c_proc(lib_, "ImageCrop", {C_POINTER, Rectangle})
public procedure ImageCrop(atom image, sequence crop)
	c_proc(ImageCrop_, {image, crop})
end procedure

constant ImageAlphaCrop_ = define_c_proc(lib_, "ImageAlphaCrop", {C_POINTER, C_FLOAT})
public procedure ImageAlphaCrop(atom image, atom threshold)
	c_proc(ImageAlphaCrop_, {image, threshold})
end procedure

constant ImageAlphaClear_ = define_c_proc(lib_, "ImageAlphaClear", {C_POINTER, Color, C_FLOAT})
public procedure ImageAlphaClear(atom image, sequence color, atom threshold)
	c_proc(ImageAlphaClear_, {image, color, threshold})
end procedure

constant ImageAlphaMask_ = define_c_proc(lib_, "ImageAlphaMask", {C_POINTER, Image})
public procedure ImageAlphaMask(atom image, sequence alphaMask)
	c_proc(ImageAlphaMask_, {image, alphaMask})
end procedure

constant ImageAlphaPremultiply_ = define_c_proc(lib_, "ImageAlphaPremultiply", {C_POINTER})
public procedure ImageAlphaPremultiply(atom image)
	c_proc(ImageAlphaPremultiply_, {image})
end procedure

constant ImageBlurGaussian_ = define_c_proc(lib_, "ImageBlurGaussian", {C_POINTER, C_INT})
public procedure ImageBlurGaussian(atom image, atom blurSize)
	c_proc(ImageBlurGaussian_, {image, blurSize})
end procedure

constant ImageKernelConvolution_ = define_c_proc(lib_, "ImageKernelConvolution", {C_POINTER, C_POINTER, C_INT})
public procedure ImageKernelConvolution(atom image, atom kernel, atom kernelSize)
	c_proc(ImageKernelConvolution_, {image, kernel, kernelSize})
end procedure

constant ImageResize_ = define_c_proc(lib_, "ImageResize", {C_POINTER, C_INT, C_INT})
public procedure ImageResize(atom image, atom newWidth, atom newHeight)
	c_proc(ImageResize_, {image, newWidth, newHeight})
end procedure

constant ImageResizeNN_ = define_c_proc(lib_, "ImageResizeNN", {C_POINTER, C_INT, C_INT})
public procedure ImageResizeNN(atom image, atom newWidth, atom newHeight)
	c_proc(ImageResizeNN_, {image, newWidth, newHeight})
end procedure

constant ImageResizeCanvas_ = define_c_proc(lib_, "ImageResizeCanvas", {C_POINTER, C_INT, C_INT, C_INT, C_INT, Color})
public procedure ImageResizeCanvas(atom image, atom newWidth, atom newHeight, atom offsetX, atom offsetY, sequence fill)
	c_proc(ImageResizeCanvas_, {image, newWidth, newHeight, offsetX, offsetY, fill})
end procedure

constant ImageMipmaps_ = define_c_proc(lib_, "ImageMipmaps", {C_POINTER})
public procedure ImageMipmaps(atom image)
	c_proc(ImageMipmaps_, {image})
end procedure

constant ImageDither_ = define_c_proc(lib_, "ImageDither", {C_POINTER, C_INT, C_INT, C_INT, C_INT})
public procedure ImageDither(atom image, atom rBpp, atom gBpp, atom bBpp, atom aBpp)
	c_proc(ImageDither_, {image, rBpp, gBpp, bBpp, aBpp})
end procedure

constant ImageFlipVertical_ = define_c_proc(lib_, "ImageFlipVertical", {C_POINTER})
public procedure ImageFlipVertical(atom image)
	c_proc(ImageFlipVertical_, {image})
end procedure

constant ImageFlipHorizontal_ = define_c_proc(lib_, "ImageFlipHorizontal", {C_POINTER})
public procedure ImageFlipHorizontal(atom image)
	c_proc(ImageFlipHorizontal_, {image})
end procedure

constant ImageRotate_ = define_c_proc(lib_, "ImageRotate", {C_POINTER, C_INT})
public procedure ImageRotate(atom image, atom degrees)
	c_proc(ImageRotate_, {image, degrees})
end procedure

constant ImageRotateCW_ = define_c_proc(lib_, "ImageRotateCW", {C_POINTER})
public procedure ImageRotateCW(atom image)
	c_proc(ImageRotateCW_, {image})
end procedure

constant ImageRotateCCW_ = define_c_proc(lib_, "ImageRotateCCW", {C_POINTER})
public procedure ImageRotateCCW(atom image)
	c_proc(ImageRotateCCW_, {image})
end procedure

constant ImageColorTint_ = define_c_proc(lib_, "ImageColorTint", {C_POINTER, Color})
public procedure ImageColorTint(atom image, sequence color)
	c_proc(ImageColorTint_, {image, color})
end procedure

constant ImageColorInvert_ = define_c_proc(lib_, "ImageColorInvert", {C_POINTER})
public procedure ImageColorInvert(atom image)
	c_proc(ImageColorInvert_, {image})
end procedure

constant ImageColorGrayscale_ = define_c_proc(lib_, "ImageColorGrayscale", {C_POINTER})
public procedure ImageColorGrayscale(atom image)
	c_proc(ImageColorGrayscale_, {image})
end procedure

constant ImageColorContrast_ = define_c_proc(lib_, "ImageColorContrast", {C_POINTER, C_INT})
public procedure ImageColorContrast(atom image, atom contrast)
	c_proc(ImageColorContrast_, {image, contrast})
end procedure

constant ImageColorBrightness_ = define_c_proc(lib_, "ImageColorBrightness", {C_POINTER, C_INT})
public procedure ImageColorBrightness(atom image, atom brightness)
	c_proc(ImageColorBrightness_, {image, brightness})
end procedure

constant ImageColorReplace_ = define_c_proc(lib_, "ImageColorReplace", {C_POINTER, Color, Color})
public procedure ImageColorReplace(atom image, sequence color, sequence replace_)
	c_proc(ImageColorReplace_, {image, color, replace_})
end procedure

constant LoadImageColors_ = define_c_func(lib_, "LoadImageColors", {Image}, C_POINTER)
public function LoadImageColors(sequence image)
	return c_func(LoadImageColors_, {image})
end function

constant LoadImagePalette_ = define_c_func(lib_, "LoadImagePalette", {Image, C_INT, C_POINTER}, C_POINTER)
public function LoadImagePalette(sequence image, atom maxPaletteSize, atom colorCount)
	return c_func(LoadImagePalette_, {image, maxPaletteSize, colorCount})
end function

constant UnloadImageColors_ = define_c_proc(lib_, "UnloadImageColors", {C_POINTER})
public procedure UnloadImageColors(atom colors)
	c_proc(UnloadImageColors_, {colors})
end procedure

constant UnloadImagePalette_ = define_c_proc(lib_, "UnloadImagePalette", {C_POINTER})
public procedure UnloadImagePalette(atom colors)
	c_proc(UnloadImagePalette_, {colors})
end procedure

constant GetImageAlphaBorder_ = define_c_func(lib_, "GetImageAlphaBorder", {Image, C_FLOAT}, Rectangle)
public function GetImageAlphaBorder(sequence image, atom threshold)
	return c_func(GetImageAlphaBorder_, {image, threshold})
end function

constant GetImageColor_ = define_c_func(lib_, "GetImageColor", {Image, C_INT, C_INT}, Color)
public function GetImageColor(sequence image, atom x, atom y)
	return c_func(GetImageColor_, {image, x, y})
end function

constant ImageClearBackground_ = define_c_proc(lib_, "ImageClearBackground", {C_POINTER, Color})
public procedure ImageClearBackground(atom dst, sequence color)
	c_proc(ImageClearBackground_, {dst, color})
end procedure

constant ImageDrawPixel_ = define_c_proc(lib_, "ImageDrawPixel", {C_POINTER, C_INT, C_INT, Color})
public procedure ImageDrawPixel(atom dst, atom posX, atom posY, sequence color)
	c_proc(ImageDrawPixel_, {dst, posX, posY, color})
end procedure

constant ImageDrawPixelV_ = define_c_proc(lib_, "ImageDrawPixelV", {C_POINTER, Vector2, Color})
public procedure ImageDrawPixelV(atom dst, sequence position_, sequence color)
	c_proc(ImageDrawPixelV_, {dst, position_, color})
end procedure

constant ImageDrawLine_ = define_c_proc(lib_, "ImageDrawLine", {C_POINTER, C_INT, C_INT, C_INT, C_INT, Color})
public procedure ImageDrawLine(atom dst, atom startPosX, atom startPosY, atom endPosX, atom endPosY, sequence color)
	c_proc(ImageDrawLine_, {dst, startPosX, startPosY, endPosX, endPosY, color})
end procedure

constant ImageDrawLineV_ = define_c_proc(lib_, "ImageDrawLineV", {C_POINTER, Vector2, Vector2, Color})
public procedure ImageDrawLineV(atom dst, sequence start, sequence end_, sequence color)
	c_proc(ImageDrawLineV_, {dst, start, end_, color})
end procedure

constant ImageDrawLineEx_ = define_c_proc(lib_, "ImageDrawLineEx", {C_POINTER, Vector2, Vector2, C_INT, Color})
public procedure ImageDrawLineEx(atom dst, sequence start, sequence end_, atom thick, sequence color)
	c_proc(ImageDrawLineEx_, {dst, start, end_, thick, color})
end procedure

constant ImageDrawLineStrip_ = define_c_proc(lib_, "ImageDrawLineStrip", {C_POINTER, {Vector2}, C_INT, Color})
public procedure ImageDrawLineStrip(atom dst, object points, atom pointCount, sequence color)
	c_proc(ImageDrawLineStrip_, {dst, structs_(points, 1), pointCount, color})
end procedure

constant ImageDrawTriangle_ = define_c_proc(lib_, "ImageDrawTriangle", {C_POINTER, Vector2, Vector2, Vector2, Color})
public procedure ImageDrawTriangle(atom dst, sequence v1, sequence v2, sequence v3, sequence color)
	c_proc(ImageDrawTriangle_, {dst, v1, v2, v3, color})
end procedure

constant ImageDrawTriangleGradient_ = define_c_proc(lib_, "ImageDrawTriangleGradient", {C_POINTER, Vector2, Vector2, Vector2, Color, Color, Color})
public procedure ImageDrawTriangleGradient(atom dst, sequence v1, sequence v2, sequence v3, sequence c1, sequence c2, sequence c3)
	c_proc(ImageDrawTriangleGradient_, {dst, v1, v2, v3, c1, c2, c3})
end procedure

constant ImageDrawTriangleLines_ = define_c_proc(lib_, "ImageDrawTriangleLines", {C_POINTER, Vector2, Vector2, Vector2, Color})
public procedure ImageDrawTriangleLines(atom dst, sequence v1, sequence v2, sequence v3, sequence color)
	c_proc(ImageDrawTriangleLines_, {dst, v1, v2, v3, color})
end procedure

constant ImageDrawTriangleFan_ = define_c_proc(lib_, "ImageDrawTriangleFan", {C_POINTER, {Vector2}, C_INT, Color})
public procedure ImageDrawTriangleFan(atom dst, object points, atom pointCount, sequence color)
	c_proc(ImageDrawTriangleFan_, {dst, structs_(points, 1), pointCount, color})
end procedure

constant ImageDrawTriangleStrip_ = define_c_proc(lib_, "ImageDrawTriangleStrip", {C_POINTER, {Vector2}, C_INT, Color})
public procedure ImageDrawTriangleStrip(atom dst, object points, atom pointCount, sequence color)
	c_proc(ImageDrawTriangleStrip_, {dst, structs_(points, 1), pointCount, color})
end procedure

constant ImageDrawRectangle_ = define_c_proc(lib_, "ImageDrawRectangle", {C_POINTER, C_INT, C_INT, C_INT, C_INT, Color})
public procedure ImageDrawRectangle(atom dst, atom posX, atom posY, atom width, atom height, sequence color)
	c_proc(ImageDrawRectangle_, {dst, posX, posY, width, height, color})
end procedure

constant ImageDrawRectangleV_ = define_c_proc(lib_, "ImageDrawRectangleV", {C_POINTER, Vector2, Vector2, Color})
public procedure ImageDrawRectangleV(atom dst, sequence position_, sequence size, sequence color)
	c_proc(ImageDrawRectangleV_, {dst, position_, size, color})
end procedure

constant ImageDrawRectangleRec_ = define_c_proc(lib_, "ImageDrawRectangleRec", {C_POINTER, Rectangle, Color})
public procedure ImageDrawRectangleRec(atom dst, sequence rec, sequence color)
	c_proc(ImageDrawRectangleRec_, {dst, rec, color})
end procedure

constant ImageDrawRectanglePro_ = define_c_proc(lib_, "ImageDrawRectanglePro", {C_POINTER, Rectangle, Vector2, C_FLOAT, Color})
public procedure ImageDrawRectanglePro(atom dst, sequence rec, sequence origin, atom rotation, sequence color)
	c_proc(ImageDrawRectanglePro_, {dst, rec, origin, rotation, color})
end procedure

constant ImageDrawRectangleLines_ = define_c_proc(lib_, "ImageDrawRectangleLines", {C_POINTER, C_INT, C_INT, C_INT, C_INT, Color})
public procedure ImageDrawRectangleLines(atom dst, atom posX, atom posY, atom width, atom height, sequence color)
	c_proc(ImageDrawRectangleLines_, {dst, posX, posY, width, height, color})
end procedure

constant ImageDrawRectangleLinesEx_ = define_c_proc(lib_, "ImageDrawRectangleLinesEx", {C_POINTER, Rectangle, C_INT, Color})
public procedure ImageDrawRectangleLinesEx(atom dst, sequence rec, atom thick, sequence color)
	c_proc(ImageDrawRectangleLinesEx_, {dst, rec, thick, color})
end procedure

constant ImageDrawRectangleGradientEx_ = define_c_proc(lib_, "ImageDrawRectangleGradientEx", {C_POINTER, Rectangle, Color, Color, Color, Color})
public procedure ImageDrawRectangleGradientEx(atom dst, sequence rec, sequence col1, sequence col2, sequence col3, sequence col4)
	c_proc(ImageDrawRectangleGradientEx_, {dst, rec, col1, col2, col3, col4})
end procedure

constant ImageDrawCircle_ = define_c_proc(lib_, "ImageDrawCircle", {C_POINTER, C_INT, C_INT, C_INT, Color})
public procedure ImageDrawCircle(atom dst, atom centerX, atom centerY, atom radius, sequence color)
	c_proc(ImageDrawCircle_, {dst, centerX, centerY, radius, color})
end procedure

constant ImageDrawCircleV_ = define_c_proc(lib_, "ImageDrawCircleV", {C_POINTER, Vector2, C_INT, Color})
public procedure ImageDrawCircleV(atom dst, sequence center, atom radius, sequence color)
	c_proc(ImageDrawCircleV_, {dst, center, radius, color})
end procedure

constant ImageDrawCircleLines_ = define_c_proc(lib_, "ImageDrawCircleLines", {C_POINTER, C_INT, C_INT, C_INT, Color})
public procedure ImageDrawCircleLines(atom dst, atom centerX, atom centerY, atom radius, sequence color)
	c_proc(ImageDrawCircleLines_, {dst, centerX, centerY, radius, color})
end procedure

constant ImageDrawCircleLinesV_ = define_c_proc(lib_, "ImageDrawCircleLinesV", {C_POINTER, Vector2, C_INT, Color})
public procedure ImageDrawCircleLinesV(atom dst, sequence center, atom radius, sequence color)
	c_proc(ImageDrawCircleLinesV_, {dst, center, radius, color})
end procedure

constant ImageDrawCircleGradient_ = define_c_proc(lib_, "ImageDrawCircleGradient", {C_POINTER, Vector2, C_FLOAT, Color, Color})
public procedure ImageDrawCircleGradient(atom dst, sequence center, atom radius, sequence inner, sequence outer)
	c_proc(ImageDrawCircleGradient_, {dst, center, radius, inner, outer})
end procedure

constant ImageDrawImage_ = define_c_proc(lib_, "ImageDrawImage", {C_POINTER, Image, C_INT, C_INT, Color})
public procedure ImageDrawImage(atom dst, sequence src, atom posX, atom posY, sequence tint)
	c_proc(ImageDrawImage_, {dst, src, posX, posY, tint})
end procedure

constant ImageDrawImageEx_ = define_c_proc(lib_, "ImageDrawImageEx", {C_POINTER, Image, Vector2, C_FLOAT, C_FLOAT, Color})
public procedure ImageDrawImageEx(atom dst, sequence src, sequence position_, atom rotation, atom scale, sequence tint)
	c_proc(ImageDrawImageEx_, {dst, src, position_, rotation, scale, tint})
end procedure

constant ImageDrawImageRec_ = define_c_proc(lib_, "ImageDrawImageRec", {C_POINTER, Image, Rectangle, Vector2, Color})
public procedure ImageDrawImageRec(atom dst, sequence src, sequence srcRec, sequence position_, sequence tint)
	c_proc(ImageDrawImageRec_, {dst, src, srcRec, position_, tint})
end procedure

constant ImageDrawImagePro_ = define_c_proc(lib_, "ImageDrawImagePro", {C_POINTER, Image, Rectangle, Rectangle, Vector2, C_FLOAT, Color})
public procedure ImageDrawImagePro(atom dst, sequence src, sequence srcRec, sequence dstRec, sequence origin, atom rotation, sequence tint)
	c_proc(ImageDrawImagePro_, {dst, src, srcRec, dstRec, origin, rotation, tint})
end procedure

constant ImageDrawText_ = define_c_proc(lib_, "ImageDrawText", {C_POINTER, C_STRING, C_INT, C_INT, C_INT, Color})
public procedure ImageDrawText(atom dst, object text, atom posX, atom posY, atom fontSize, sequence color)
	c_proc(ImageDrawText_, {dst, text, posX, posY, fontSize, color})
end procedure

constant ImageDrawTextEx_ = define_c_proc(lib_, "ImageDrawTextEx", {C_POINTER, Font, C_STRING, Vector2, C_FLOAT, C_FLOAT, Color})
public procedure ImageDrawTextEx(atom dst, sequence font, object text, sequence position_, atom fontSize, atom spacing, sequence tint)
	c_proc(ImageDrawTextEx_, {dst, font, text, position_, fontSize, spacing, tint})
end procedure

constant ImageDrawTextPro_ = define_c_proc(lib_, "ImageDrawTextPro", {C_POINTER, Font, C_STRING, Vector2, Vector2, C_FLOAT, C_FLOAT, C_FLOAT, Color})
public procedure ImageDrawTextPro(atom dst, sequence font, object text, sequence position_, sequence origin, atom rotation, atom fontSize, atom spacing, sequence tint)
	c_proc(ImageDrawTextPro_, {dst, font, text, position_, origin, rotation, fontSize, spacing, tint})
end procedure

constant LoadTexture_ = define_c_func(lib_, "LoadTexture", {C_STRING}, Texture)
public function LoadTexture(object fileName)
	return c_func(LoadTexture_, {fileName})
end function

constant LoadTextureFromImage_ = define_c_func(lib_, "LoadTextureFromImage", {Image}, Texture)
public function LoadTextureFromImage(sequence image)
	return c_func(LoadTextureFromImage_, {image})
end function

constant LoadTextureCubemap_ = define_c_func(lib_, "LoadTextureCubemap", {Image, C_INT}, Texture)
public function LoadTextureCubemap(sequence image, atom layout)
	return c_func(LoadTextureCubemap_, {image, layout})
end function

constant LoadRenderTexture_ = define_c_func(lib_, "LoadRenderTexture", {C_INT, C_INT}, RenderTexture)
public function LoadRenderTexture(atom width, atom height)
	return c_func(LoadRenderTexture_, {width, height})
end function

constant LoadRenderTextureEx_ = define_c_func(lib_, "LoadRenderTextureEx", {C_INT, C_INT, C_INT}, RenderTexture)
public function LoadRenderTextureEx(atom width, atom height, atom format)
	return c_func(LoadRenderTextureEx_, {width, height, format})
end function

constant IsTextureValid_ = define_c_func(lib_, "IsTextureValid", {Texture}, C_BOOL8)
public function IsTextureValid(sequence texture)
	return c_func(IsTextureValid_, {texture})
end function

constant UnloadTexture_ = define_c_proc(lib_, "UnloadTexture", {Texture})
public procedure UnloadTexture(sequence texture)
	c_proc(UnloadTexture_, {texture})
end procedure

constant IsRenderTextureValid_ = define_c_func(lib_, "IsRenderTextureValid", {RenderTexture}, C_BOOL8)
public function IsRenderTextureValid(sequence target)
	return c_func(IsRenderTextureValid_, {target})
end function

constant UnloadRenderTexture_ = define_c_proc(lib_, "UnloadRenderTexture", {RenderTexture})
public procedure UnloadRenderTexture(sequence target)
	c_proc(UnloadRenderTexture_, {target})
end procedure

constant UpdateTexture_ = define_c_proc(lib_, "UpdateTexture", {Texture, C_POINTER})
public procedure UpdateTexture(sequence texture, atom pixels)
	c_proc(UpdateTexture_, {texture, pixels})
end procedure

constant UpdateTextureRec_ = define_c_proc(lib_, "UpdateTextureRec", {Texture, Rectangle, C_POINTER})
public procedure UpdateTextureRec(sequence texture, sequence rec, atom pixels)
	c_proc(UpdateTextureRec_, {texture, rec, pixels})
end procedure

constant GenTextureMipmaps_ = define_c_proc(lib_, "GenTextureMipmaps", {C_POINTER})
public procedure GenTextureMipmaps(atom texture)
	c_proc(GenTextureMipmaps_, {texture})
end procedure

constant SetTextureFilter_ = define_c_proc(lib_, "SetTextureFilter", {Texture, C_INT})
public procedure SetTextureFilter(sequence texture, atom filter)
	c_proc(SetTextureFilter_, {texture, filter})
end procedure

constant SetTextureWrap_ = define_c_proc(lib_, "SetTextureWrap", {Texture, C_INT})
public procedure SetTextureWrap(sequence texture, atom wrap)
	c_proc(SetTextureWrap_, {texture, wrap})
end procedure

constant DrawTexture_ = define_c_proc(lib_, "DrawTexture", {Texture, C_INT, C_INT, Color})
public procedure DrawTexture(sequence texture, atom posX, atom posY, sequence tint)
	c_proc(DrawTexture_, {texture, posX, posY, tint})
end procedure

constant DrawTextureV_ = define_c_proc(lib_, "DrawTextureV", {Texture, Vector2, Color})
public procedure DrawTextureV(sequence texture, sequence position_, sequence tint)
	c_proc(DrawTextureV_, {texture, position_, tint})
end procedure

constant DrawTextureEx_ = define_c_proc(lib_, "DrawTextureEx", {Texture, Vector2, C_FLOAT, C_FLOAT, Color})
public procedure DrawTextureEx(sequence texture, sequence position_, atom rotation, atom scale, sequence tint)
	c_proc(DrawTextureEx_, {texture, position_, rotation, scale, tint})
end procedure

constant DrawTextureRec_ = define_c_proc(lib_, "DrawTextureRec", {Texture, Rectangle, Vector2, Color})
public procedure DrawTextureRec(sequence texture, sequence rec, sequence position_, sequence tint)
	c_proc(DrawTextureRec_, {texture, rec, position_, tint})
end procedure

constant DrawTexturePro_ = define_c_proc(lib_, "DrawTexturePro", {Texture, Rectangle, Rectangle, Vector2, C_FLOAT, Color})
public procedure DrawTexturePro(sequence texture, sequence srcrec, sequence dstrec, sequence origin, atom rotation, sequence tint)
	c_proc(DrawTexturePro_, {texture, srcrec, dstrec, origin, rotation, tint})
end procedure

constant DrawTextureNPatch_ = define_c_proc(lib_, "DrawTextureNPatch", {Texture, NPatchInfo, Rectangle, Vector2, C_FLOAT, Color})
public procedure DrawTextureNPatch(sequence texture, sequence nPatchInfo, sequence dstrec, sequence origin, atom rotation, sequence tint)
	c_proc(DrawTextureNPatch_, {texture, nPatchInfo, dstrec, origin, rotation, tint})
end procedure

constant ColorIsEqual_ = define_c_func(lib_, "ColorIsEqual", {Color, Color}, C_BOOL8)
public function ColorIsEqual(sequence col1, sequence col2)
	return c_func(ColorIsEqual_, {col1, col2})
end function

constant Fade_ = define_c_func(lib_, "Fade", {Color, C_FLOAT}, Color)
public function Fade(sequence color, atom alpha)
	return c_func(Fade_, {color, alpha})
end function

constant ColorToInt_ = define_c_func(lib_, "ColorToInt", {Color}, C_INT)
public function ColorToInt(sequence color)
	return c_func(ColorToInt_, {color})
end function

constant ColorNormalize_ = define_c_func(lib_, "ColorNormalize", {Color}, Vector4)
public function ColorNormalize(sequence color)
	return c_func(ColorNormalize_, {color})
end function

constant ColorFromNormalized_ = define_c_func(lib_, "ColorFromNormalized", {Vector4}, Color)
public function ColorFromNormalized(sequence normalized)
	return c_func(ColorFromNormalized_, {normalized})
end function

constant ColorToHSV_ = define_c_func(lib_, "ColorToHSV", {Color}, Vector3)
public function ColorToHSV(sequence color)
	return c_func(ColorToHSV_, {color})
end function

constant ColorFromHSV_ = define_c_func(lib_, "ColorFromHSV", {C_FLOAT, C_FLOAT, C_FLOAT}, Color)
public function ColorFromHSV(atom hue, atom saturation, atom value)
	return c_func(ColorFromHSV_, {hue, saturation, value})
end function

constant ColorTint_ = define_c_func(lib_, "ColorTint", {Color, Color}, Color)
public function ColorTint(sequence color, sequence tint)
	return c_func(ColorTint_, {color, tint})
end function

constant ColorBrightness_ = define_c_func(lib_, "ColorBrightness", {Color, C_FLOAT}, Color)
public function ColorBrightness(sequence color, atom factor)
	return c_func(ColorBrightness_, {color, factor})
end function

constant ColorContrast_ = define_c_func(lib_, "ColorContrast", {Color, C_FLOAT}, Color)
public function ColorContrast(sequence color, atom contrast)
	return c_func(ColorContrast_, {color, contrast})
end function

constant ColorAlpha_ = define_c_func(lib_, "ColorAlpha", {Color, C_FLOAT}, Color)
public function ColorAlpha(sequence color, atom alpha)
	return c_func(ColorAlpha_, {color, alpha})
end function

constant ColorAlphaBlend_ = define_c_func(lib_, "ColorAlphaBlend", {Color, Color, Color}, Color)
public function ColorAlphaBlend(sequence dst, sequence src, sequence tint)
	return c_func(ColorAlphaBlend_, {dst, src, tint})
end function

constant ColorLerp_ = define_c_func(lib_, "ColorLerp", {Color, Color, C_FLOAT}, Color)
public function ColorLerp(sequence color1, sequence color2, atom factor)
	return c_func(ColorLerp_, {color1, color2, factor})
end function

constant GetColor_ = define_c_func(lib_, "GetColor", {C_UINT}, Color)
public function GetColor(atom hexValue)
	return c_func(GetColor_, {hexValue})
end function

constant GetPixelColor_ = define_c_func(lib_, "GetPixelColor", {C_POINTER, C_INT}, Color)
public function GetPixelColor(atom srcPtr, atom format)
	return c_func(GetPixelColor_, {srcPtr, format})
end function

constant SetPixelColor_ = define_c_proc(lib_, "SetPixelColor", {C_POINTER, Color, C_INT})
public procedure SetPixelColor(atom dstPtr, sequence color, atom format)
	c_proc(SetPixelColor_, {dstPtr, color, format})
end procedure

constant GetPixelDataSize_ = define_c_func(lib_, "GetPixelDataSize", {C_INT, C_INT, C_INT}, C_INT)
public function GetPixelDataSize(atom width, atom height, atom format)
	return c_func(GetPixelDataSize_, {width, height, format})
end function

constant GetFontDefault_ = define_c_func(lib_, "GetFontDefault", {}, Font)
public function GetFontDefault()
	return c_func(GetFontDefault_, {})
end function

constant LoadFont_ = define_c_func(lib_, "LoadFont", {C_STRING}, Font)
public function LoadFont(object fileName)
	return c_func(LoadFont_, {fileName})
end function

constant LoadFontEx_ = define_c_func(lib_, "LoadFontEx", {C_STRING, C_INT, C_POINTER, C_INT}, Font)
public function LoadFontEx(object fileName, atom fontSize, atom codepoints, atom codepointCount)
	return c_func(LoadFontEx_, {fileName, fontSize, codepoints, codepointCount})
end function

constant LoadFontFromImage_ = define_c_func(lib_, "LoadFontFromImage", {Image, Color, C_INT}, Font)
public function LoadFontFromImage(sequence image, sequence key, atom firstChar)
	return c_func(LoadFontFromImage_, {image, key, firstChar})
end function

constant LoadFontFromMemory_ = define_c_func(lib_, "LoadFontFromMemory", {C_STRING, C_STRING, C_INT, C_INT, C_POINTER, C_INT}, Font)
public function LoadFontFromMemory(object fileType, object fileData, atom dataSize, atom fontSize, atom codepoints, atom codepointCount)
	return c_func(LoadFontFromMemory_, {fileType, fileData, dataSize, fontSize, codepoints, codepointCount})
end function

constant IsFontValid_ = define_c_func(lib_, "IsFontValid", {Font}, C_BOOL8)
public function IsFontValid(sequence font)
	return c_func(IsFontValid_, {font})
end function

constant LoadFontData_ = define_c_func(lib_, "LoadFontData", {C_STRING, C_INT, C_INT, C_POINTER, C_INT, C_INT, C_POINTER}, C_POINTER)
public function LoadFontData(object fileData, atom dataSize, atom fontSize, atom codepoints, atom codepointCount, atom type_, atom glyphCount)
	return c_func(LoadFontData_, {fileData, dataSize, fontSize, codepoints, codepointCount, type_, glyphCount})
end function

constant GenImageFontAtlas_ = define_c_func(lib_, "GenImageFontAtlas", {{GlyphInfo}, C_POINTER, C_INT, C_INT, C_INT, C_INT}, Image)
public function GenImageFontAtlas(object glyphs, atom glyphRecs, atom glyphCount, atom fontSize, atom padding, atom packMethod)
	return c_func(GenImageFontAtlas_, {structs_(glyphs, 1), glyphRecs, glyphCount, fontSize, padding, packMethod})
end function

constant UnloadFontData_ = define_c_proc(lib_, "UnloadFontData", {C_POINTER, C_INT})
public procedure UnloadFontData(atom glyphs, atom glyphCount)
	c_proc(UnloadFontData_, {glyphs, glyphCount})
end procedure

constant UnloadFont_ = define_c_proc(lib_, "UnloadFont", {Font})
public procedure UnloadFont(sequence font)
	c_proc(UnloadFont_, {font})
end procedure

constant ExportFontAsCode_ = define_c_func(lib_, "ExportFontAsCode", {Font, C_STRING}, C_BOOL8)
public function ExportFontAsCode(sequence font, object fileName)
	return c_func(ExportFontAsCode_, {font, fileName})
end function

constant DrawFPS_ = define_c_proc(lib_, "DrawFPS", {C_INT, C_INT})
public procedure DrawFPS(atom posX, atom posY)
	c_proc(DrawFPS_, {posX, posY})
end procedure

constant DrawText_ = define_c_proc(lib_, "DrawText", {C_STRING, C_INT, C_INT, C_INT, Color})
public procedure DrawText(object text, atom posX, atom posY, atom fontSize, sequence color)
	c_proc(DrawText_, {text, posX, posY, fontSize, color})
end procedure

constant DrawTextEx_ = define_c_proc(lib_, "DrawTextEx", {Font, C_STRING, Vector2, C_FLOAT, C_FLOAT, Color})
public procedure DrawTextEx(sequence font, object text, sequence position_, atom fontSize, atom spacing, sequence tint)
	c_proc(DrawTextEx_, {font, text, position_, fontSize, spacing, tint})
end procedure

constant DrawTextPro_ = define_c_proc(lib_, "DrawTextPro", {Font, C_STRING, Vector2, Vector2, C_FLOAT, C_FLOAT, C_FLOAT, Color})
public procedure DrawTextPro(sequence font, object text, sequence position_, sequence origin, atom rotation, atom fontSize, atom spacing, sequence tint)
	c_proc(DrawTextPro_, {font, text, position_, origin, rotation, fontSize, spacing, tint})
end procedure

constant DrawTextCodepoint_ = define_c_proc(lib_, "DrawTextCodepoint", {Font, C_INT, Vector2, C_FLOAT, Color})
public procedure DrawTextCodepoint(sequence font, atom codepoint, sequence position_, atom fontSize, sequence tint)
	c_proc(DrawTextCodepoint_, {font, codepoint, position_, fontSize, tint})
end procedure

constant DrawTextCodepoints_ = define_c_proc(lib_, "DrawTextCodepoints", {Font, C_POINTER, C_INT, Vector2, C_FLOAT, C_FLOAT, Color})
public procedure DrawTextCodepoints(sequence font, atom codepoints, atom codepointCount, sequence position_, atom fontSize, atom spacing, sequence tint)
	c_proc(DrawTextCodepoints_, {font, codepoints, codepointCount, position_, fontSize, spacing, tint})
end procedure

constant SetTextLineSpacing_ = define_c_proc(lib_, "SetTextLineSpacing", {C_INT})
public procedure SetTextLineSpacing(atom spacing)
	c_proc(SetTextLineSpacing_, {spacing})
end procedure

constant MeasureText_ = define_c_func(lib_, "MeasureText", {C_STRING, C_INT}, C_INT)
public function MeasureText(object text, atom fontSize)
	return c_func(MeasureText_, {text, fontSize})
end function

constant MeasureTextEx_ = define_c_func(lib_, "MeasureTextEx", {Font, C_STRING, C_FLOAT, C_FLOAT}, Vector2)
public function MeasureTextEx(sequence font, object text, atom fontSize, atom spacing)
	return c_func(MeasureTextEx_, {font, text, fontSize, spacing})
end function

constant MeasureTextCodepoints_ = define_c_func(lib_, "MeasureTextCodepoints", {Font, C_POINTER, C_INT, C_FLOAT, C_FLOAT}, Vector2)
public function MeasureTextCodepoints(sequence font, atom codepoints, atom length_, atom fontSize, atom spacing)
	return c_func(MeasureTextCodepoints_, {font, codepoints, length_, fontSize, spacing})
end function

constant GetGlyphIndex_ = define_c_func(lib_, "GetGlyphIndex", {Font, C_INT}, C_INT)
public function GetGlyphIndex(sequence font, atom codepoint)
	return c_func(GetGlyphIndex_, {font, codepoint})
end function

constant GetGlyphInfo_ = define_c_func(lib_, "GetGlyphInfo", {Font, C_INT}, GlyphInfo)
public function GetGlyphInfo(sequence font, atom codepoint)
	return c_func(GetGlyphInfo_, {font, codepoint})
end function

constant GetGlyphAtlasRec_ = define_c_func(lib_, "GetGlyphAtlasRec", {Font, C_INT}, Rectangle)
public function GetGlyphAtlasRec(sequence font, atom codepoint)
	return c_func(GetGlyphAtlasRec_, {font, codepoint})
end function

constant LoadUTF8_ = define_c_func(lib_, "LoadUTF8", {C_POINTER, C_INT}, C_POINTER)
public function LoadUTF8(atom codepoints, atom length_)
	return c_func(LoadUTF8_, {codepoints, length_})
end function

constant UnloadUTF8_ = define_c_proc(lib_, "UnloadUTF8", {C_POINTER})
public procedure UnloadUTF8(atom text)
	c_proc(UnloadUTF8_, {text})
end procedure

constant LoadCodepoints_ = define_c_func(lib_, "LoadCodepoints", {C_STRING, C_POINTER}, C_POINTER)
public function LoadCodepoints(object text, atom count)
	return c_func(LoadCodepoints_, {text, count})
end function

constant UnloadCodepoints_ = define_c_proc(lib_, "UnloadCodepoints", {C_POINTER})
public procedure UnloadCodepoints(atom codepoints)
	c_proc(UnloadCodepoints_, {codepoints})
end procedure

constant GetCodepointCount_ = define_c_func(lib_, "GetCodepointCount", {C_STRING}, C_INT)
public function GetCodepointCount(object text)
	return c_func(GetCodepointCount_, {text})
end function

constant GetCodepoint_ = define_c_func(lib_, "GetCodepoint", {C_STRING, C_POINTER}, C_INT)
public function GetCodepoint(object text, atom codepointSize)
	return c_func(GetCodepoint_, {text, codepointSize})
end function

constant GetCodepointNext_ = define_c_func(lib_, "GetCodepointNext", {C_STRING, C_POINTER}, C_INT)
public function GetCodepointNext(object text, atom codepointSize)
	return c_func(GetCodepointNext_, {text, codepointSize})
end function

constant GetCodepointPrevious_ = define_c_func(lib_, "GetCodepointPrevious", {C_STRING, C_POINTER}, C_INT)
public function GetCodepointPrevious(object text, atom codepointSize)
	return c_func(GetCodepointPrevious_, {text, codepointSize})
end function

constant CodepointToUTF8_ = define_c_func(lib_, "CodepointToUTF8", {C_INT, C_POINTER}, C_STRING)
public function CodepointToUTF8(atom codepoint, atom utf8Size)
	return c_func(CodepointToUTF8_, {codepoint, utf8Size})
end function

constant LoadTextLines_ = define_c_func(lib_, "LoadTextLines", {C_STRING, C_POINTER}, C_POINTER)
public function LoadTextLines(object text, atom count)
	return c_func(LoadTextLines_, {text, count})
end function

constant UnloadTextLines_ = define_c_proc(lib_, "UnloadTextLines", {C_POINTER, C_INT})
public procedure UnloadTextLines(atom text, atom lineCount)
	c_proc(UnloadTextLines_, {text, lineCount})
end procedure

constant TextCopy_ = define_c_func(lib_, "TextCopy", {C_POINTER, C_STRING}, C_INT)
public function TextCopy(atom dst, object src)
	return c_func(TextCopy_, {dst, src})
end function

constant TextIsEqual_ = define_c_func(lib_, "TextIsEqual", {C_STRING, C_STRING}, C_BOOL8)
public function TextIsEqual(object text1, object text2)
	return c_func(TextIsEqual_, {text1, text2})
end function

constant TextLength_ = define_c_func(lib_, "TextLength", {C_STRING}, C_UINT)
public function TextLength(object text)
	return c_func(TextLength_, {text})
end function

public function TextFormat(object text, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("TextFormat", {C_STRING}, C_STRING, varargs, vartypes), {text} & varargs)
end function

constant TextSubtext_ = define_c_func(lib_, "TextSubtext", {C_STRING, C_INT, C_INT}, C_STRING)
public function TextSubtext(object text, atom position_, atom length_)
	return c_func(TextSubtext_, {text, position_, length_})
end function

constant TextRemoveSpaces_ = define_c_func(lib_, "TextRemoveSpaces", {C_STRING}, C_STRING)
public function TextRemoveSpaces(object text)
	return c_func(TextRemoveSpaces_, {text})
end function

constant GetTextBetween_ = define_c_func(lib_, "GetTextBetween", {C_STRING, C_STRING, C_STRING}, C_POINTER)
public function GetTextBetween(object text, object begin, object end_)
	return c_func(GetTextBetween_, {text, begin, end_})
end function

constant TextReplace_ = define_c_func(lib_, "TextReplace", {C_STRING, C_STRING, C_STRING}, C_POINTER)
public function TextReplace(object text, object search, object replacement)
	return c_func(TextReplace_, {text, search, replacement})
end function

constant TextReplaceAlloc_ = define_c_func(lib_, "TextReplaceAlloc", {C_STRING, C_STRING, C_STRING}, C_POINTER)
public function TextReplaceAlloc(object text, object search, object replacement)
	return c_func(TextReplaceAlloc_, {text, search, replacement})
end function

constant TextReplaceBetween_ = define_c_func(lib_, "TextReplaceBetween", {C_STRING, C_STRING, C_STRING, C_STRING}, C_POINTER)
public function TextReplaceBetween(object text, object begin, object end_, object replacement)
	return c_func(TextReplaceBetween_, {text, begin, end_, replacement})
end function

constant TextReplaceBetweenAlloc_ = define_c_func(lib_, "TextReplaceBetweenAlloc", {C_STRING, C_STRING, C_STRING, C_STRING}, C_POINTER)
public function TextReplaceBetweenAlloc(object text, object begin, object end_, object replacement)
	return c_func(TextReplaceBetweenAlloc_, {text, begin, end_, replacement})
end function

constant TextInsert_ = define_c_func(lib_, "TextInsert", {C_STRING, C_STRING, C_INT}, C_POINTER)
public function TextInsert(object text, object insert_, atom position_)
	return c_func(TextInsert_, {text, insert_, position_})
end function

constant TextInsertAlloc_ = define_c_func(lib_, "TextInsertAlloc", {C_STRING, C_STRING, C_INT}, C_POINTER)
public function TextInsertAlloc(object text, object insert_, atom position_)
	return c_func(TextInsertAlloc_, {text, insert_, position_})
end function

constant TextJoin_ = define_c_func(lib_, "TextJoin", {C_POINTER, C_INT, C_STRING}, C_POINTER)
public function TextJoin(atom textList, atom count, object delimiter)
	return c_func(TextJoin_, {textList, count, delimiter})
end function

constant TextSplit_ = define_c_func(lib_, "TextSplit", {C_STRING, C_UCHAR, C_POINTER}, C_POINTER)
public function TextSplit(object text, atom delimiter, atom count)
	return c_func(TextSplit_, {text, delimiter, count})
end function

constant TextAppend_ = define_c_proc(lib_, "TextAppend", {C_POINTER, C_STRING, C_POINTER})
public procedure TextAppend(atom text, object append_, atom position_)
	c_proc(TextAppend_, {text, append_, position_})
end procedure

constant TextFindIndex_ = define_c_func(lib_, "TextFindIndex", {C_STRING, C_STRING}, C_INT)
public function TextFindIndex(object text, object search)
	return c_func(TextFindIndex_, {text, search})
end function

constant TextToUpper_ = define_c_func(lib_, "TextToUpper", {C_STRING}, C_POINTER)
public function TextToUpper(object text)
	return c_func(TextToUpper_, {text})
end function

constant TextToLower_ = define_c_func(lib_, "TextToLower", {C_STRING}, C_POINTER)
public function TextToLower(object text)
	return c_func(TextToLower_, {text})
end function

constant TextToPascal_ = define_c_func(lib_, "TextToPascal", {C_STRING}, C_POINTER)
public function TextToPascal(object text)
	return c_func(TextToPascal_, {text})
end function

constant TextToSnake_ = define_c_func(lib_, "TextToSnake", {C_STRING}, C_POINTER)
public function TextToSnake(object text)
	return c_func(TextToSnake_, {text})
end function

constant TextToCamel_ = define_c_func(lib_, "TextToCamel", {C_STRING}, C_POINTER)
public function TextToCamel(object text)
	return c_func(TextToCamel_, {text})
end function

constant TextToInteger_ = define_c_func(lib_, "TextToInteger", {C_STRING}, C_INT)
public function TextToInteger(object text)
	return c_func(TextToInteger_, {text})
end function

constant TextToFloat_ = define_c_func(lib_, "TextToFloat", {C_STRING}, C_FLOAT)
public function TextToFloat(object text)
	return c_func(TextToFloat_, {text})
end function

constant DrawLine3D_ = define_c_proc(lib_, "DrawLine3D", {Vector3, Vector3, Color})
public procedure DrawLine3D(sequence startPos, sequence endPos, sequence color)
	c_proc(DrawLine3D_, {startPos, endPos, color})
end procedure

constant DrawPoint3D_ = define_c_proc(lib_, "DrawPoint3D", {Vector3, Color})
public procedure DrawPoint3D(sequence position_, sequence color)
	c_proc(DrawPoint3D_, {position_, color})
end procedure

constant DrawCircle3D_ = define_c_proc(lib_, "DrawCircle3D", {Vector3, C_FLOAT, Vector3, C_FLOAT, Color})
public procedure DrawCircle3D(sequence center, atom radius, sequence rotationAxis, atom rotationAngle, sequence color)
	c_proc(DrawCircle3D_, {center, radius, rotationAxis, rotationAngle, color})
end procedure

constant DrawTriangle3D_ = define_c_proc(lib_, "DrawTriangle3D", {Vector3, Vector3, Vector3, Color})
public procedure DrawTriangle3D(sequence v1, sequence v2, sequence v3, sequence color)
	c_proc(DrawTriangle3D_, {v1, v2, v3, color})
end procedure

constant DrawTriangleStrip3D_ = define_c_proc(lib_, "DrawTriangleStrip3D", {{Vector3}, C_INT, Color})
public procedure DrawTriangleStrip3D(object points, atom pointCount, sequence color)
	c_proc(DrawTriangleStrip3D_, {structs_(points, 1), pointCount, color})
end procedure

constant DrawCube_ = define_c_proc(lib_, "DrawCube", {Vector3, C_FLOAT, C_FLOAT, C_FLOAT, Color})
public procedure DrawCube(sequence position_, atom width, atom height, atom length_, sequence color)
	c_proc(DrawCube_, {position_, width, height, length_, color})
end procedure

constant DrawCubeV_ = define_c_proc(lib_, "DrawCubeV", {Vector3, Vector3, Color})
public procedure DrawCubeV(sequence position_, sequence size, sequence color)
	c_proc(DrawCubeV_, {position_, size, color})
end procedure

constant DrawCubeWires_ = define_c_proc(lib_, "DrawCubeWires", {Vector3, C_FLOAT, C_FLOAT, C_FLOAT, Color})
public procedure DrawCubeWires(sequence position_, atom width, atom height, atom length_, sequence color)
	c_proc(DrawCubeWires_, {position_, width, height, length_, color})
end procedure

constant DrawCubeWiresV_ = define_c_proc(lib_, "DrawCubeWiresV", {Vector3, Vector3, Color})
public procedure DrawCubeWiresV(sequence position_, sequence size, sequence color)
	c_proc(DrawCubeWiresV_, {position_, size, color})
end procedure

constant DrawSphere_ = define_c_proc(lib_, "DrawSphere", {Vector3, C_FLOAT, Color})
public procedure DrawSphere(sequence centerPos, atom radius, sequence color)
	c_proc(DrawSphere_, {centerPos, radius, color})
end procedure

constant DrawSphereEx_ = define_c_proc(lib_, "DrawSphereEx", {Vector3, C_FLOAT, C_INT, C_INT, Color})
public procedure DrawSphereEx(sequence centerPos, atom radius, atom rings, atom slices, sequence color)
	c_proc(DrawSphereEx_, {centerPos, radius, rings, slices, color})
end procedure

constant DrawSphereWires_ = define_c_proc(lib_, "DrawSphereWires", {Vector3, C_FLOAT, C_INT, C_INT, Color})
public procedure DrawSphereWires(sequence centerPos, atom radius, atom rings, atom slices, sequence color)
	c_proc(DrawSphereWires_, {centerPos, radius, rings, slices, color})
end procedure

constant DrawCylinder_ = define_c_proc(lib_, "DrawCylinder", {Vector3, C_FLOAT, C_FLOAT, C_FLOAT, C_INT, Color})
public procedure DrawCylinder(sequence position_, atom radiusTop, atom radiusBottom, atom height, atom sides, sequence color)
	c_proc(DrawCylinder_, {position_, radiusTop, radiusBottom, height, sides, color})
end procedure

constant DrawCylinderEx_ = define_c_proc(lib_, "DrawCylinderEx", {Vector3, Vector3, C_FLOAT, C_FLOAT, C_INT, Color})
public procedure DrawCylinderEx(sequence startPos, sequence endPos, atom startRadius, atom endRadius, atom sides, sequence color)
	c_proc(DrawCylinderEx_, {startPos, endPos, startRadius, endRadius, sides, color})
end procedure

constant DrawCylinderWires_ = define_c_proc(lib_, "DrawCylinderWires", {Vector3, C_FLOAT, C_FLOAT, C_FLOAT, C_INT, Color})
public procedure DrawCylinderWires(sequence position_, atom radiusTop, atom radiusBottom, atom height, atom sides, sequence color)
	c_proc(DrawCylinderWires_, {position_, radiusTop, radiusBottom, height, sides, color})
end procedure

constant DrawCylinderWiresEx_ = define_c_proc(lib_, "DrawCylinderWiresEx", {Vector3, Vector3, C_FLOAT, C_FLOAT, C_INT, Color})
public procedure DrawCylinderWiresEx(sequence startPos, sequence endPos, atom startRadius, atom endRadius, atom sides, sequence color)
	c_proc(DrawCylinderWiresEx_, {startPos, endPos, startRadius, endRadius, sides, color})
end procedure

constant DrawCapsule_ = define_c_proc(lib_, "DrawCapsule", {Vector3, Vector3, C_FLOAT, C_INT, C_INT, Color})
public procedure DrawCapsule(sequence startPos, sequence endPos, atom radius, atom rings, atom slices, sequence color)
	c_proc(DrawCapsule_, {startPos, endPos, radius, rings, slices, color})
end procedure

constant DrawCapsuleWires_ = define_c_proc(lib_, "DrawCapsuleWires", {Vector3, Vector3, C_FLOAT, C_INT, C_INT, Color})
public procedure DrawCapsuleWires(sequence startPos, sequence endPos, atom radius, atom rings, atom slices, sequence color)
	c_proc(DrawCapsuleWires_, {startPos, endPos, radius, rings, slices, color})
end procedure

constant DrawPlane_ = define_c_proc(lib_, "DrawPlane", {Vector3, Vector2, Color})
public procedure DrawPlane(sequence centerPos, sequence size, sequence color)
	c_proc(DrawPlane_, {centerPos, size, color})
end procedure

constant DrawRay_ = define_c_proc(lib_, "DrawRay", {Ray, Color})
public procedure DrawRay(sequence ray, sequence color)
	c_proc(DrawRay_, {ray, color})
end procedure

constant DrawGrid_ = define_c_proc(lib_, "DrawGrid", {C_INT, C_FLOAT})
public procedure DrawGrid(atom slices, atom spacing)
	c_proc(DrawGrid_, {slices, spacing})
end procedure

constant LoadModel_ = define_c_func(lib_, "LoadModel", {C_STRING}, Model)
public function LoadModel(object fileName)
	return c_func(LoadModel_, {fileName})
end function

constant LoadModelFromMesh_ = define_c_func(lib_, "LoadModelFromMesh", {Mesh}, Model)
public function LoadModelFromMesh(sequence mesh)
	return c_func(LoadModelFromMesh_, {mesh})
end function

constant IsModelValid_ = define_c_func(lib_, "IsModelValid", {Model}, C_BOOL8)
public function IsModelValid(sequence model)
	return c_func(IsModelValid_, {model})
end function

constant UnloadModel_ = define_c_proc(lib_, "UnloadModel", {Model})
public procedure UnloadModel(sequence model)
	c_proc(UnloadModel_, {model})
end procedure

constant GetModelBoundingBox_ = define_c_func(lib_, "GetModelBoundingBox", {Model}, BoundingBox)
public function GetModelBoundingBox(sequence model)
	return c_func(GetModelBoundingBox_, {model})
end function

constant DrawModel_ = define_c_proc(lib_, "DrawModel", {Model, Vector3, C_FLOAT, Color})
public procedure DrawModel(sequence model, sequence position_, atom scale, sequence tint)
	c_proc(DrawModel_, {model, position_, scale, tint})
end procedure

constant DrawModelEx_ = define_c_proc(lib_, "DrawModelEx", {Model, Vector3, Vector3, C_FLOAT, Vector3, Color})
public procedure DrawModelEx(sequence model, sequence position_, sequence rotationAxis, atom rotationAngle, sequence scale, sequence tint)
	c_proc(DrawModelEx_, {model, position_, rotationAxis, rotationAngle, scale, tint})
end procedure

constant DrawModelWires_ = define_c_proc(lib_, "DrawModelWires", {Model, Vector3, C_FLOAT, Color})
public procedure DrawModelWires(sequence model, sequence position_, atom scale, sequence tint)
	c_proc(DrawModelWires_, {model, position_, scale, tint})
end procedure

constant DrawModelWiresEx_ = define_c_proc(lib_, "DrawModelWiresEx", {Model, Vector3, Vector3, C_FLOAT, Vector3, Color})
public procedure DrawModelWiresEx(sequence model, sequence position_, sequence rotationAxis, atom rotationAngle, sequence scale, sequence tint)
	c_proc(DrawModelWiresEx_, {model, position_, rotationAxis, rotationAngle, scale, tint})
end procedure

constant DrawBoundingBox_ = define_c_proc(lib_, "DrawBoundingBox", {BoundingBox, Color})
public procedure DrawBoundingBox(sequence box, sequence color)
	c_proc(DrawBoundingBox_, {box, color})
end procedure

constant DrawBillboard_ = define_c_proc(lib_, "DrawBillboard", {Camera3D, Texture, Vector3, C_FLOAT, Color})
public procedure DrawBillboard(sequence camera, sequence texture, sequence position_, atom scale, sequence tint)
	c_proc(DrawBillboard_, {camera, texture, position_, scale, tint})
end procedure

constant DrawBillboardRec_ = define_c_proc(lib_, "DrawBillboardRec", {Camera3D, Texture, Rectangle, Vector3, Vector2, Color})
public procedure DrawBillboardRec(sequence camera, sequence texture, sequence rec, sequence position_, sequence size, sequence tint)
	c_proc(DrawBillboardRec_, {camera, texture, rec, position_, size, tint})
end procedure

constant DrawBillboardPro_ = define_c_proc(lib_, "DrawBillboardPro", {Camera3D, Texture, Rectangle, Vector3, Vector3, Vector2, Vector2, C_FLOAT, Color})
public procedure DrawBillboardPro(sequence camera, sequence texture, sequence rec, sequence position_, sequence up, sequence size, sequence origin, atom rotation, sequence tint)
	c_proc(DrawBillboardPro_, {camera, texture, rec, position_, up, size, origin, rotation, tint})
end procedure

constant UploadMesh_ = define_c_proc(lib_, "UploadMesh", {C_POINTER, C_BOOL8})
public procedure UploadMesh(atom mesh, atom dynamic)
	c_proc(UploadMesh_, {mesh, dynamic})
end procedure

constant UpdateMeshBuffer_ = define_c_proc(lib_, "UpdateMeshBuffer", {Mesh, C_INT, C_POINTER, C_INT, C_INT})
public procedure UpdateMeshBuffer(sequence mesh, atom index, atom data, atom dataSize, atom offset)
	c_proc(UpdateMeshBuffer_, {mesh, index, data, dataSize, offset})
end procedure

constant UnloadMesh_ = define_c_proc(lib_, "UnloadMesh", {Mesh})
public procedure UnloadMesh(sequence mesh)
	c_proc(UnloadMesh_, {mesh})
end procedure

constant DrawMesh_ = define_c_proc(lib_, "DrawMesh", {Mesh, Material, Matrix})
public procedure DrawMesh(sequence mesh, sequence material, sequence transform)
	c_proc(DrawMesh_, {mesh, material, transform})
end procedure

constant DrawMeshInstanced_ = define_c_proc(lib_, "DrawMeshInstanced", {Mesh, Material, {Matrix}, C_INT})
public procedure DrawMeshInstanced(sequence mesh, sequence material, object transforms, atom instances)
	c_proc(DrawMeshInstanced_, {mesh, material, structs_(transforms, 1), instances})
end procedure

constant GetMeshBoundingBox_ = define_c_func(lib_, "GetMeshBoundingBox", {Mesh}, BoundingBox)
public function GetMeshBoundingBox(sequence mesh)
	return c_func(GetMeshBoundingBox_, {mesh})
end function

constant GenMeshTangents_ = define_c_proc(lib_, "GenMeshTangents", {C_POINTER})
public procedure GenMeshTangents(atom mesh)
	c_proc(GenMeshTangents_, {mesh})
end procedure

constant ExportMesh_ = define_c_func(lib_, "ExportMesh", {Mesh, C_STRING}, C_BOOL8)
public function ExportMesh(sequence mesh, object fileName)
	return c_func(ExportMesh_, {mesh, fileName})
end function

constant ExportMeshAsCode_ = define_c_func(lib_, "ExportMeshAsCode", {Mesh, C_STRING}, C_BOOL8)
public function ExportMeshAsCode(sequence mesh, object fileName)
	return c_func(ExportMeshAsCode_, {mesh, fileName})
end function

constant GenMeshPoly_ = define_c_func(lib_, "GenMeshPoly", {C_INT, C_FLOAT}, Mesh)
public function GenMeshPoly(atom sides, atom radius)
	return c_func(GenMeshPoly_, {sides, radius})
end function

constant GenMeshPlane_ = define_c_func(lib_, "GenMeshPlane", {C_FLOAT, C_FLOAT, C_INT, C_INT}, Mesh)
public function GenMeshPlane(atom width, atom length_, atom resX, atom resZ)
	return c_func(GenMeshPlane_, {width, length_, resX, resZ})
end function

constant GenMeshCube_ = define_c_func(lib_, "GenMeshCube", {C_FLOAT, C_FLOAT, C_FLOAT}, Mesh)
public function GenMeshCube(atom width, atom height, atom length_)
	return c_func(GenMeshCube_, {width, height, length_})
end function

constant GenMeshSphere_ = define_c_func(lib_, "GenMeshSphere", {C_FLOAT, C_INT, C_INT}, Mesh)
public function GenMeshSphere(atom radius, atom rings, atom slices)
	return c_func(GenMeshSphere_, {radius, rings, slices})
end function

constant GenMeshHemiSphere_ = define_c_func(lib_, "GenMeshHemiSphere", {C_FLOAT, C_INT, C_INT}, Mesh)
public function GenMeshHemiSphere(atom radius, atom rings, atom slices)
	return c_func(GenMeshHemiSphere_, {radius, rings, slices})
end function

constant GenMeshCylinder_ = define_c_func(lib_, "GenMeshCylinder", {C_FLOAT, C_FLOAT, C_INT}, Mesh)
public function GenMeshCylinder(atom radius, atom height, atom slices)
	return c_func(GenMeshCylinder_, {radius, height, slices})
end function

constant GenMeshCone_ = define_c_func(lib_, "GenMeshCone", {C_FLOAT, C_FLOAT, C_INT}, Mesh)
public function GenMeshCone(atom radius, atom height, atom slices)
	return c_func(GenMeshCone_, {radius, height, slices})
end function

constant GenMeshTorus_ = define_c_func(lib_, "GenMeshTorus", {C_FLOAT, C_FLOAT, C_INT, C_INT}, Mesh)
public function GenMeshTorus(atom radius, atom size, atom radSeg, atom sides)
	return c_func(GenMeshTorus_, {radius, size, radSeg, sides})
end function

constant GenMeshKnot_ = define_c_func(lib_, "GenMeshKnot", {C_FLOAT, C_FLOAT, C_INT, C_INT}, Mesh)
public function GenMeshKnot(atom radius, atom size, atom radSeg, atom sides)
	return c_func(GenMeshKnot_, {radius, size, radSeg, sides})
end function

constant GenMeshHeightmap_ = define_c_func(lib_, "GenMeshHeightmap", {Image, Vector3}, Mesh)
public function GenMeshHeightmap(sequence heightmap, sequence size)
	return c_func(GenMeshHeightmap_, {heightmap, size})
end function

constant GenMeshCubicmap_ = define_c_func(lib_, "GenMeshCubicmap", {Image, Vector3}, Mesh)
public function GenMeshCubicmap(sequence cubicmap, sequence cubeSize)
	return c_func(GenMeshCubicmap_, {cubicmap, cubeSize})
end function

constant LoadMaterials_ = define_c_func(lib_, "LoadMaterials", {C_STRING, C_POINTER}, C_POINTER)
public function LoadMaterials(object fileName, atom materialCount)
	return c_func(LoadMaterials_, {fileName, materialCount})
end function

constant LoadMaterialDefault_ = define_c_func(lib_, "LoadMaterialDefault", {}, Material)
public function LoadMaterialDefault()
	return c_func(LoadMaterialDefault_, {})
end function

constant IsMaterialValid_ = define_c_func(lib_, "IsMaterialValid", {Material}, C_BOOL8)
public function IsMaterialValid(sequence material)
	return c_func(IsMaterialValid_, {material})
end function

constant UnloadMaterial_ = define_c_proc(lib_, "UnloadMaterial", {Material})
public procedure UnloadMaterial(sequence material)
	c_proc(UnloadMaterial_, {material})
end procedure

constant SetMaterialTexture_ = define_c_proc(lib_, "SetMaterialTexture", {C_POINTER, C_INT, Texture})
public procedure SetMaterialTexture(atom material, atom mapType, sequence texture)
	c_proc(SetMaterialTexture_, {material, mapType, texture})
end procedure

constant SetModelMeshMaterial_ = define_c_proc(lib_, "SetModelMeshMaterial", {C_POINTER, C_INT, C_INT})
public procedure SetModelMeshMaterial(atom model, atom meshId, atom materialId)
	c_proc(SetModelMeshMaterial_, {model, meshId, materialId})
end procedure

constant LoadModelAnimations_ = define_c_func(lib_, "LoadModelAnimations", {C_STRING, C_POINTER}, C_POINTER)
public function LoadModelAnimations(object fileName, atom animCount)
	return c_func(LoadModelAnimations_, {fileName, animCount})
end function

constant UpdateModelAnimation_ = define_c_proc(lib_, "UpdateModelAnimation", {Model, ModelAnimation, C_FLOAT})
public procedure UpdateModelAnimation(sequence model, sequence anim, atom frame)
	c_proc(UpdateModelAnimation_, {model, anim, frame})
end procedure

constant UpdateModelAnimationEx_ = define_c_proc(lib_, "UpdateModelAnimationEx", {Model, ModelAnimation, C_FLOAT, ModelAnimation, C_FLOAT, C_FLOAT})
public procedure UpdateModelAnimationEx(sequence model, sequence animA, atom frameA, sequence animB, atom frameB, atom blend)
	c_proc(UpdateModelAnimationEx_, {model, animA, frameA, animB, frameB, blend})
end procedure

constant UnloadModelAnimations_ = define_c_proc(lib_, "UnloadModelAnimations", {C_POINTER, C_INT})
public procedure UnloadModelAnimations(atom animations, atom animCount)
	c_proc(UnloadModelAnimations_, {animations, animCount})
end procedure

constant IsModelAnimationValid_ = define_c_func(lib_, "IsModelAnimationValid", {Model, ModelAnimation}, C_BOOL8)
public function IsModelAnimationValid(sequence model, sequence anim)
	return c_func(IsModelAnimationValid_, {model, anim})
end function

constant CheckCollisionSpheres_ = define_c_func(lib_, "CheckCollisionSpheres", {Vector3, C_FLOAT, Vector3, C_FLOAT}, C_BOOL8)
public function CheckCollisionSpheres(sequence center1, atom radius1, sequence center2, atom radius2)
	return c_func(CheckCollisionSpheres_, {center1, radius1, center2, radius2})
end function

constant CheckCollisionBoxes_ = define_c_func(lib_, "CheckCollisionBoxes", {BoundingBox, BoundingBox}, C_BOOL8)
public function CheckCollisionBoxes(sequence box1, sequence box2)
	return c_func(CheckCollisionBoxes_, {box1, box2})
end function

constant CheckCollisionBoxSphere_ = define_c_func(lib_, "CheckCollisionBoxSphere", {BoundingBox, Vector3, C_FLOAT}, C_BOOL8)
public function CheckCollisionBoxSphere(sequence box, sequence center, atom radius)
	return c_func(CheckCollisionBoxSphere_, {box, center, radius})
end function

constant GetRayCollisionSphere_ = define_c_func(lib_, "GetRayCollisionSphere", {Ray, Vector3, C_FLOAT}, RayCollision)
public function GetRayCollisionSphere(sequence ray, sequence center, atom radius)
	return c_func(GetRayCollisionSphere_, {ray, center, radius})
end function

constant GetRayCollisionBox_ = define_c_func(lib_, "GetRayCollisionBox", {Ray, BoundingBox}, RayCollision)
public function GetRayCollisionBox(sequence ray, sequence box)
	return c_func(GetRayCollisionBox_, {ray, box})
end function

constant GetRayCollisionMesh_ = define_c_func(lib_, "GetRayCollisionMesh", {Ray, Mesh, Matrix}, RayCollision)
public function GetRayCollisionMesh(sequence ray, sequence mesh, sequence transform)
	return c_func(GetRayCollisionMesh_, {ray, mesh, transform})
end function

constant GetRayCollisionTriangle_ = define_c_func(lib_, "GetRayCollisionTriangle", {Ray, Vector3, Vector3, Vector3}, RayCollision)
public function GetRayCollisionTriangle(sequence ray, sequence p1, sequence p2, sequence p3)
	return c_func(GetRayCollisionTriangle_, {ray, p1, p2, p3})
end function

constant GetRayCollisionQuad_ = define_c_func(lib_, "GetRayCollisionQuad", {Ray, Vector3, Vector3, Vector3, Vector3}, RayCollision)
public function GetRayCollisionQuad(sequence ray, sequence p1, sequence p2, sequence p3, sequence p4)
	return c_func(GetRayCollisionQuad_, {ray, p1, p2, p3, p4})
end function

constant InitAudioDevice_ = define_c_proc(lib_, "InitAudioDevice", {})
public procedure InitAudioDevice()
	c_proc(InitAudioDevice_, {})
end procedure

constant CloseAudioDevice_ = define_c_proc(lib_, "CloseAudioDevice", {})
public procedure CloseAudioDevice()
	c_proc(CloseAudioDevice_, {})
end procedure

constant IsAudioDeviceReady_ = define_c_func(lib_, "IsAudioDeviceReady", {}, C_BOOL8)
public function IsAudioDeviceReady()
	return c_func(IsAudioDeviceReady_, {})
end function

constant SetMasterVolume_ = define_c_proc(lib_, "SetMasterVolume", {C_FLOAT})
public procedure SetMasterVolume(atom volume)
	c_proc(SetMasterVolume_, {volume})
end procedure

constant GetMasterVolume_ = define_c_func(lib_, "GetMasterVolume", {}, C_FLOAT)
public function GetMasterVolume()
	return c_func(GetMasterVolume_, {})
end function

constant LoadWave_ = define_c_func(lib_, "LoadWave", {C_STRING}, Wave)
public function LoadWave(object fileName)
	return c_func(LoadWave_, {fileName})
end function

constant LoadWaveFromMemory_ = define_c_func(lib_, "LoadWaveFromMemory", {C_STRING, C_STRING, C_INT}, Wave)
public function LoadWaveFromMemory(object fileType, object fileData, atom dataSize)
	return c_func(LoadWaveFromMemory_, {fileType, fileData, dataSize})
end function

constant IsWaveValid_ = define_c_func(lib_, "IsWaveValid", {Wave}, C_BOOL8)
public function IsWaveValid(sequence wave)
	return c_func(IsWaveValid_, {wave})
end function

constant LoadSound_ = define_c_func(lib_, "LoadSound", {C_STRING}, Sound)
public function LoadSound(object fileName)
	return c_func(LoadSound_, {fileName})
end function

constant LoadSoundFromWave_ = define_c_func(lib_, "LoadSoundFromWave", {Wave}, Sound)
public function LoadSoundFromWave(sequence wave)
	return c_func(LoadSoundFromWave_, {wave})
end function

constant LoadSoundAlias_ = define_c_func(lib_, "LoadSoundAlias", {Sound}, Sound)
public function LoadSoundAlias(sequence source)
	return c_func(LoadSoundAlias_, {source})
end function

constant IsSoundValid_ = define_c_func(lib_, "IsSoundValid", {Sound}, C_BOOL8)
public function IsSoundValid(sequence sound)
	return c_func(IsSoundValid_, {sound})
end function

constant UpdateSound_ = define_c_proc(lib_, "UpdateSound", {Sound, C_POINTER, C_INT})
public procedure UpdateSound(sequence sound, atom data, atom frameCount)
	c_proc(UpdateSound_, {sound, data, frameCount})
end procedure

constant UnloadWave_ = define_c_proc(lib_, "UnloadWave", {Wave})
public procedure UnloadWave(sequence wave)
	c_proc(UnloadWave_, {wave})
end procedure

constant UnloadSound_ = define_c_proc(lib_, "UnloadSound", {Sound})
public procedure UnloadSound(sequence sound)
	c_proc(UnloadSound_, {sound})
end procedure

constant UnloadSoundAlias_ = define_c_proc(lib_, "UnloadSoundAlias", {Sound})
public procedure UnloadSoundAlias(sequence alias)
	c_proc(UnloadSoundAlias_, {alias})
end procedure

constant ExportWave_ = define_c_func(lib_, "ExportWave", {Wave, C_STRING}, C_BOOL8)
public function ExportWave(sequence wave, object fileName)
	return c_func(ExportWave_, {wave, fileName})
end function

constant ExportWaveAsCode_ = define_c_func(lib_, "ExportWaveAsCode", {Wave, C_STRING}, C_BOOL8)
public function ExportWaveAsCode(sequence wave, object fileName)
	return c_func(ExportWaveAsCode_, {wave, fileName})
end function

constant PlaySound_ = define_c_proc(lib_, "PlaySound", {Sound})
public procedure PlaySound(sequence sound)
	c_proc(PlaySound_, {sound})
end procedure

constant StopSound_ = define_c_proc(lib_, "StopSound", {Sound})
public procedure StopSound(sequence sound)
	c_proc(StopSound_, {sound})
end procedure

constant PauseSound_ = define_c_proc(lib_, "PauseSound", {Sound})
public procedure PauseSound(sequence sound)
	c_proc(PauseSound_, {sound})
end procedure

constant ResumeSound_ = define_c_proc(lib_, "ResumeSound", {Sound})
public procedure ResumeSound(sequence sound)
	c_proc(ResumeSound_, {sound})
end procedure

constant IsSoundPlaying_ = define_c_func(lib_, "IsSoundPlaying", {Sound}, C_BOOL8)
public function IsSoundPlaying(sequence sound)
	return c_func(IsSoundPlaying_, {sound})
end function

constant SetSoundVolume_ = define_c_proc(lib_, "SetSoundVolume", {Sound, C_FLOAT})
public procedure SetSoundVolume(sequence sound, atom volume)
	c_proc(SetSoundVolume_, {sound, volume})
end procedure

constant SetSoundPitch_ = define_c_proc(lib_, "SetSoundPitch", {Sound, C_FLOAT})
public procedure SetSoundPitch(sequence sound, atom pitch)
	c_proc(SetSoundPitch_, {sound, pitch})
end procedure

constant SetSoundPan_ = define_c_proc(lib_, "SetSoundPan", {Sound, C_FLOAT})
public procedure SetSoundPan(sequence sound, atom pan)
	c_proc(SetSoundPan_, {sound, pan})
end procedure

constant WaveCopy_ = define_c_func(lib_, "WaveCopy", {Wave}, Wave)
public function WaveCopy(sequence wave)
	return c_func(WaveCopy_, {wave})
end function

constant WaveCrop_ = define_c_proc(lib_, "WaveCrop", {C_POINTER, C_INT, C_INT})
public procedure WaveCrop(atom wave, atom initFrame, atom finalFrame)
	c_proc(WaveCrop_, {wave, initFrame, finalFrame})
end procedure

constant WaveFormat_ = define_c_proc(lib_, "WaveFormat", {C_POINTER, C_INT, C_INT, C_INT})
public procedure WaveFormat(atom wave, atom sampleRate, atom sampleSize, atom channels)
	c_proc(WaveFormat_, {wave, sampleRate, sampleSize, channels})
end procedure

constant LoadWaveSamples_ = define_c_func(lib_, "LoadWaveSamples", {Wave}, C_POINTER)
public function LoadWaveSamples(sequence wave)
	return c_func(LoadWaveSamples_, {wave})
end function

constant UnloadWaveSamples_ = define_c_proc(lib_, "UnloadWaveSamples", {C_POINTER})
public procedure UnloadWaveSamples(atom samples)
	c_proc(UnloadWaveSamples_, {samples})
end procedure

constant LoadMusicStream_ = define_c_func(lib_, "LoadMusicStream", {C_STRING}, Music)
public function LoadMusicStream(object fileName)
	return c_func(LoadMusicStream_, {fileName})
end function

constant LoadMusicStreamFromMemory_ = define_c_func(lib_, "LoadMusicStreamFromMemory", {C_STRING, C_STRING, C_INT}, Music)
public function LoadMusicStreamFromMemory(object fileType, object data, atom dataSize)
	return c_func(LoadMusicStreamFromMemory_, {fileType, data, dataSize})
end function

constant IsMusicValid_ = define_c_func(lib_, "IsMusicValid", {Music}, C_BOOL8)
public function IsMusicValid(sequence music)
	return c_func(IsMusicValid_, {music})
end function

constant UnloadMusicStream_ = define_c_proc(lib_, "UnloadMusicStream", {Music})
public procedure UnloadMusicStream(sequence music)
	c_proc(UnloadMusicStream_, {music})
end procedure

constant PlayMusicStream_ = define_c_proc(lib_, "PlayMusicStream", {Music})
public procedure PlayMusicStream(sequence music)
	c_proc(PlayMusicStream_, {music})
end procedure

constant IsMusicStreamPlaying_ = define_c_func(lib_, "IsMusicStreamPlaying", {Music}, C_BOOL8)
public function IsMusicStreamPlaying(sequence music)
	return c_func(IsMusicStreamPlaying_, {music})
end function

constant UpdateMusicStream_ = define_c_proc(lib_, "UpdateMusicStream", {Music})
public procedure UpdateMusicStream(sequence music)
	c_proc(UpdateMusicStream_, {music})
end procedure

constant StopMusicStream_ = define_c_proc(lib_, "StopMusicStream", {Music})
public procedure StopMusicStream(sequence music)
	c_proc(StopMusicStream_, {music})
end procedure

constant PauseMusicStream_ = define_c_proc(lib_, "PauseMusicStream", {Music})
public procedure PauseMusicStream(sequence music)
	c_proc(PauseMusicStream_, {music})
end procedure

constant ResumeMusicStream_ = define_c_proc(lib_, "ResumeMusicStream", {Music})
public procedure ResumeMusicStream(sequence music)
	c_proc(ResumeMusicStream_, {music})
end procedure

constant SeekMusicStream_ = define_c_proc(lib_, "SeekMusicStream", {Music, C_FLOAT})
public procedure SeekMusicStream(sequence music, atom position_)
	c_proc(SeekMusicStream_, {music, position_})
end procedure

constant SetMusicVolume_ = define_c_proc(lib_, "SetMusicVolume", {Music, C_FLOAT})
public procedure SetMusicVolume(sequence music, atom volume)
	c_proc(SetMusicVolume_, {music, volume})
end procedure

constant SetMusicPitch_ = define_c_proc(lib_, "SetMusicPitch", {Music, C_FLOAT})
public procedure SetMusicPitch(sequence music, atom pitch)
	c_proc(SetMusicPitch_, {music, pitch})
end procedure

constant SetMusicPan_ = define_c_proc(lib_, "SetMusicPan", {Music, C_FLOAT})
public procedure SetMusicPan(sequence music, atom pan)
	c_proc(SetMusicPan_, {music, pan})
end procedure

constant GetMusicTimeLength_ = define_c_func(lib_, "GetMusicTimeLength", {Music}, C_FLOAT)
public function GetMusicTimeLength(sequence music)
	return c_func(GetMusicTimeLength_, {music})
end function

constant GetMusicTimePlayed_ = define_c_func(lib_, "GetMusicTimePlayed", {Music}, C_FLOAT)
public function GetMusicTimePlayed(sequence music)
	return c_func(GetMusicTimePlayed_, {music})
end function

constant LoadAudioStream_ = define_c_func(lib_, "LoadAudioStream", {C_UINT, C_UINT, C_UINT}, AudioStream)
public function LoadAudioStream(atom sampleRate, atom sampleSize, atom channels)
	return c_func(LoadAudioStream_, {sampleRate, sampleSize, channels})
end function

constant IsAudioStreamValid_ = define_c_func(lib_, "IsAudioStreamValid", {AudioStream}, C_BOOL8)
public function IsAudioStreamValid(sequence stream)
	return c_func(IsAudioStreamValid_, {stream})
end function

constant UnloadAudioStream_ = define_c_proc(lib_, "UnloadAudioStream", {AudioStream})
public procedure UnloadAudioStream(sequence stream)
	c_proc(UnloadAudioStream_, {stream})
end procedure

constant UpdateAudioStream_ = define_c_proc(lib_, "UpdateAudioStream", {AudioStream, C_POINTER, C_INT})
public procedure UpdateAudioStream(sequence stream, atom data, atom frameCount)
	c_proc(UpdateAudioStream_, {stream, data, frameCount})
end procedure

constant IsAudioStreamProcessed_ = define_c_func(lib_, "IsAudioStreamProcessed", {AudioStream}, C_BOOL8)
public function IsAudioStreamProcessed(sequence stream)
	return c_func(IsAudioStreamProcessed_, {stream})
end function

constant PlayAudioStream_ = define_c_proc(lib_, "PlayAudioStream", {AudioStream})
public procedure PlayAudioStream(sequence stream)
	c_proc(PlayAudioStream_, {stream})
end procedure

constant PauseAudioStream_ = define_c_proc(lib_, "PauseAudioStream", {AudioStream})
public procedure PauseAudioStream(sequence stream)
	c_proc(PauseAudioStream_, {stream})
end procedure

constant ResumeAudioStream_ = define_c_proc(lib_, "ResumeAudioStream", {AudioStream})
public procedure ResumeAudioStream(sequence stream)
	c_proc(ResumeAudioStream_, {stream})
end procedure

constant IsAudioStreamPlaying_ = define_c_func(lib_, "IsAudioStreamPlaying", {AudioStream}, C_BOOL8)
public function IsAudioStreamPlaying(sequence stream)
	return c_func(IsAudioStreamPlaying_, {stream})
end function

constant StopAudioStream_ = define_c_proc(lib_, "StopAudioStream", {AudioStream})
public procedure StopAudioStream(sequence stream)
	c_proc(StopAudioStream_, {stream})
end procedure

constant SetAudioStreamVolume_ = define_c_proc(lib_, "SetAudioStreamVolume", {AudioStream, C_FLOAT})
public procedure SetAudioStreamVolume(sequence stream, atom volume)
	c_proc(SetAudioStreamVolume_, {stream, volume})
end procedure

constant SetAudioStreamPitch_ = define_c_proc(lib_, "SetAudioStreamPitch", {AudioStream, C_FLOAT})
public procedure SetAudioStreamPitch(sequence stream, atom pitch)
	c_proc(SetAudioStreamPitch_, {stream, pitch})
end procedure

constant SetAudioStreamPan_ = define_c_proc(lib_, "SetAudioStreamPan", {AudioStream, C_FLOAT})
public procedure SetAudioStreamPan(sequence stream, atom pan)
	c_proc(SetAudioStreamPan_, {stream, pan})
end procedure

constant SetAudioStreamBufferSizeDefault_ = define_c_proc(lib_, "SetAudioStreamBufferSizeDefault", {C_INT})
public procedure SetAudioStreamBufferSizeDefault(atom size)
	c_proc(SetAudioStreamBufferSizeDefault_, {size})
end procedure

constant SetAudioStreamCallback_ = define_c_proc(lib_, "SetAudioStreamCallback", {AudioStream, C_POINTER})
public procedure SetAudioStreamCallback(sequence stream, atom callback)
	c_proc(SetAudioStreamCallback_, {stream, callback})
end procedure

constant AttachAudioStreamProcessor_ = define_c_proc(lib_, "AttachAudioStreamProcessor", {AudioStream, C_POINTER})
public procedure AttachAudioStreamProcessor(sequence stream, atom processor)
	c_proc(AttachAudioStreamProcessor_, {stream, processor})
end procedure

constant DetachAudioStreamProcessor_ = define_c_proc(lib_, "DetachAudioStreamProcessor", {AudioStream, C_POINTER})
public procedure DetachAudioStreamProcessor(sequence stream, atom processor)
	c_proc(DetachAudioStreamProcessor_, {stream, processor})
end procedure

constant AttachAudioMixedProcessor_ = define_c_proc(lib_, "AttachAudioMixedProcessor", {C_POINTER})
public procedure AttachAudioMixedProcessor(atom processor)
	c_proc(AttachAudioMixedProcessor_, {processor})
end procedure

constant DetachAudioMixedProcessor_ = define_c_proc(lib_, "DetachAudioMixedProcessor", {C_POINTER})
public procedure DetachAudioMixedProcessor(atom processor)
	c_proc(DetachAudioMixedProcessor_, {processor})
end procedure
