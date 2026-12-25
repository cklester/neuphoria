-- Bindings for raygui.h, made by bin/neubind.neu. Do not edit: run neubind
-- again instead.

namespace raygui

public include std/dll.e
public include raylib/raylib.e
include std/error.e

ifdef WINDOWS then
	constant lib_ = open_dll({"raygui.dll"})
elsifdef OSX then
	constant lib_ = open_dll({"libraygui.dylib", "/opt/homebrew/lib/libraygui.dylib", "/usr/local/lib/libraygui.dylib"})
elsedef
	constant lib_ = open_dll({"libraygui.so"})
end ifdef
if lib_ = 0 then
	error:crash("cannot open the library for raygui.h")
end if

public constant
	RESULT_NONE = 0,
	RESULT_PRESSED = 1,
	RESULT_CHANGED = 2,
	RESULT_TAB_CLOSE = 4,
	STATE_NORMAL = 0,
	STATE_FOCUSED = 1,
	STATE_PRESSED = 2,
	STATE_DISABLED = 3,
	TEXT_ALIGN_LEFT = 0,
	TEXT_ALIGN_CENTER = 1,
	TEXT_ALIGN_RIGHT = 2,
	TEXT_ALIGN_TOP = 0,
	TEXT_ALIGN_MIDDLE = 1,
	TEXT_ALIGN_BOTTOM = 2,
	TEXT_WRAP_NONE = 0,
	TEXT_WRAP_CHAR = 1,
	TEXT_WRAP_WORD = 2,
	DEFAULT = 0,
	LABEL = 1,
	BUTTON = 2,
	TOGGLE = 3,
	SLIDER = 4,
	PROGRESSBAR = 5,
	CHECKBOX = 6,
	COMBOBOX = 7,
	DROPDOWNBOX = 8,
	TEXTBOX = 9,
	VALUEBOX = 10,
	TABBAR = 11,
	LISTVIEW = 12,
	COLORPICKER = 13,
	SCROLLBAR = 14,
	STATUSBAR = 15,
	BORDER_COLOR_NORMAL = 0,
	BASE_COLOR_NORMAL = 1,
	TEXT_COLOR_NORMAL = 2,
	BORDER_COLOR_FOCUSED = 3,
	BASE_COLOR_FOCUSED = 4,
	TEXT_COLOR_FOCUSED = 5,
	BORDER_COLOR_PRESSED = 6,
	BASE_COLOR_PRESSED = 7,
	TEXT_COLOR_PRESSED = 8,
	BORDER_COLOR_DISABLED = 9,
	BASE_COLOR_DISABLED = 10,
	TEXT_COLOR_DISABLED = 11,
	BORDER_WIDTH = 12,
	TEXT_PADDING = 13,
	TEXT_ALIGNMENT = 14,
	BASEPROP16 = 15,
	TEXT_SIZE = 16,
	TEXT_SPACING = 17,
	LINE_COLOR = 18,
	BACKGROUND_COLOR = 19,
	TEXT_LINE_SPACING = 20,
	TEXT_ALIGNMENT_VERTICAL = 21,
	TEXT_WRAP_MODE = 22,
	EXTPROP08 = 23,
	GROUP_PADDING = 16,
	GROUP_WIDTH_FULL = 17,
	SLIDER_WIDTH = 16,
	SLIDER_PADDING = 17,
	PROGRESS_PADDING = 16,
	PROGRESS_SIDE = 17,
	ARROWS_SIZE = 16,
	ARROWS_VISIBLE = 17,
	SCROLL_SLIDER_PADDING = 18,
	SCROLL_SLIDER_SIZE = 19,
	SCROLL_PADDING = 20,
	SCROLL_SPEED = 21,
	CHECK_PADDING = 16,
	COMBO_BUTTON_WIDTH = 16,
	COMBO_BUTTON_SPACING = 17,
	ARROW_PADDING = 16,
	DROPDOWN_ITEMS_SPACING = 17,
	DROPDOWN_ARROW_HIDDEN = 18,
	DROPDOWN_ROLL_UP = 19,
	TEXT_READONLY = 16,
	SPINNER_BUTTON_WIDTH = 16,
	SPINNER_BUTTON_SPACING = 17,
	TAB_ITEMS_WIDTH = 16,
	TAB_CLOSE_BUTTON = 17,
	TAB_LINE_SIDE = 18,
	LIST_ITEMS_HEIGHT = 16,
	LIST_ITEMS_SPACING = 17,
	SCROLLBAR_WIDTH = 18,
	SCROLLBAR_SIDE = 19,
	LIST_ITEMS_BORDER_NORMAL = 20,
	LIST_ITEMS_BORDER_WIDTH = 21,
	COLOR_SELECTOR_SIZE = 16,
	HUEBAR_WIDTH = 17,
	HUEBAR_PADDING = 18,
	HUEBAR_SELECTOR_HEIGHT = 19,
	HUEBAR_SELECTOR_OVERFLOW = 20,
	ICON_NONE = 0,
	ICON_FOLDER_FILE_OPEN = 1,
	ICON_FILE_SAVE_CLASSIC = 2,
	ICON_FOLDER_OPEN = 3,
	ICON_FOLDER_SAVE = 4,
	ICON_FILE_OPEN = 5,
	ICON_FILE_SAVE = 6,
	ICON_FILE_EXPORT = 7,
	ICON_FILE_ADD = 8,
	ICON_FILE_DELETE = 9,
	ICON_FILETYPE_TEXT = 10,
	ICON_FILETYPE_AUDIO = 11,
	ICON_FILETYPE_IMAGE = 12,
	ICON_FILETYPE_PLAY = 13,
	ICON_FILETYPE_VIDEO = 14,
	ICON_FILETYPE_INFO = 15,
	ICON_FILE_COPY = 16,
	ICON_FILE_CUT = 17,
	ICON_FILE_PASTE = 18,
	ICON_CURSOR_HAND = 19,
	ICON_CURSOR_POINTER = 20,
	ICON_CURSOR_CLASSIC = 21,
	ICON_PENCIL = 22,
	ICON_PENCIL_BIG = 23,
	ICON_BRUSH_CLASSIC = 24,
	ICON_BRUSH_PAINTER = 25,
	ICON_WATER_DROP = 26,
	ICON_COLOR_PICKER = 27,
	ICON_RUBBER = 28,
	ICON_COLOR_BUCKET = 29,
	ICON_TEXT_T = 30,
	ICON_TEXT_A = 31,
	ICON_SCALE = 32,
	ICON_RESIZE = 33,
	ICON_FILTER_POINT = 34,
	ICON_FILTER_BILINEAR = 35,
	ICON_CROP = 36,
	ICON_CROP_ALPHA = 37,
	ICON_SQUARE_TOGGLE = 38,
	ICON_SYMMETRY = 39,
	ICON_SYMMETRY_HORIZONTAL = 40,
	ICON_SYMMETRY_VERTICAL = 41,
	ICON_LENS = 42,
	ICON_LENS_BIG = 43,
	ICON_EYE_ON = 44,
	ICON_EYE_OFF = 45,
	ICON_FILTER_TOP = 46,
	ICON_FILTER = 47,
	ICON_TARGET_POINT = 48,
	ICON_TARGET_SMALL = 49,
	ICON_TARGET_BIG = 50,
	ICON_TARGET_MOVE = 51,
	ICON_CURSOR_MOVE = 52,
	ICON_CURSOR_SCALE = 53,
	ICON_CURSOR_SCALE_RIGHT = 54,
	ICON_CURSOR_SCALE_LEFT = 55,
	ICON_UNDO = 56,
	ICON_REDO = 57,
	ICON_REREDO = 58,
	ICON_MUTATE = 59,
	ICON_ROTATE = 60,
	ICON_REPEAT = 61,
	ICON_SHUFFLE = 62,
	ICON_EMPTYBOX = 63,
	ICON_TARGET = 64,
	ICON_TARGET_SMALL_FILL = 65,
	ICON_TARGET_BIG_FILL = 66,
	ICON_TARGET_MOVE_FILL = 67,
	ICON_CURSOR_MOVE_FILL = 68,
	ICON_CURSOR_SCALE_FILL = 69,
	ICON_CURSOR_SCALE_RIGHT_FILL = 70,
	ICON_CURSOR_SCALE_LEFT_FILL = 71,
	ICON_UNDO_FILL = 72,
	ICON_REDO_FILL = 73,
	ICON_REREDO_FILL = 74,
	ICON_MUTATE_FILL = 75,
	ICON_ROTATE_FILL = 76,
	ICON_REPEAT_FILL = 77,
	ICON_SHUFFLE_FILL = 78,
	ICON_EMPTYBOX_SMALL = 79,
	ICON_BOX = 80,
	ICON_BOX_TOP = 81,
	ICON_BOX_TOP_RIGHT = 82,
	ICON_BOX_RIGHT = 83,
	ICON_BOX_BOTTOM_RIGHT = 84,
	ICON_BOX_BOTTOM = 85,
	ICON_BOX_BOTTOM_LEFT = 86,
	ICON_BOX_LEFT = 87,
	ICON_BOX_TOP_LEFT = 88,
	ICON_BOX_CENTER = 89,
	ICON_BOX_CIRCLE_MASK = 90,
	ICON_POT = 91,
	ICON_ALPHA_MULTIPLY = 92,
	ICON_ALPHA_CLEAR = 93,
	ICON_DITHERING = 94,
	ICON_MIPMAPS = 95,
	ICON_BOX_GRID = 96,
	ICON_GRID = 97,
	ICON_BOX_CORNERS_SMALL = 98,
	ICON_BOX_CORNERS_BIG = 99,
	ICON_FOUR_BOXES = 100,
	ICON_GRID_FILL = 101,
	ICON_BOX_MULTISIZE = 102,
	ICON_ZOOM_SMALL = 103,
	ICON_ZOOM_MEDIUM = 104,
	ICON_ZOOM_BIG = 105,
	ICON_ZOOM_ALL = 106,
	ICON_ZOOM_CENTER = 107,
	ICON_BOX_DOTS_SMALL = 108,
	ICON_BOX_DOTS_BIG = 109,
	ICON_BOX_CONCENTRIC = 110,
	ICON_BOX_GRID_BIG = 111,
	ICON_OK_TICK = 112,
	ICON_CROSS = 113,
	ICON_ARROW_LEFT = 114,
	ICON_ARROW_RIGHT = 115,
	ICON_ARROW_DOWN = 116,
	ICON_ARROW_UP = 117,
	ICON_ARROW_LEFT_FILL = 118,
	ICON_ARROW_RIGHT_FILL = 119,
	ICON_ARROW_DOWN_FILL = 120,
	ICON_ARROW_UP_FILL = 121,
	ICON_AUDIO = 122,
	ICON_FX = 123,
	ICON_WAVE = 124,
	ICON_WAVE_SINUS = 125,
	ICON_WAVE_SQUARE = 126,
	ICON_WAVE_TRIANGULAR = 127,
	ICON_CROSS_SMALL = 128,
	ICON_PLAYER_PREVIOUS = 129,
	ICON_PLAYER_PLAY_BACK = 130,
	ICON_PLAYER_PLAY = 131,
	ICON_PLAYER_PAUSE = 132,
	ICON_PLAYER_STOP = 133,
	ICON_PLAYER_NEXT = 134,
	ICON_PLAYER_RECORD = 135,
	ICON_MAGNET = 136,
	ICON_LOCK_CLOSE = 137,
	ICON_LOCK_OPEN = 138,
	ICON_CLOCK = 139,
	ICON_TOOLS = 140,
	ICON_GEAR = 141,
	ICON_GEAR_BIG = 142,
	ICON_BIN = 143,
	ICON_HAND_POINTER = 144,
	ICON_LASER = 145,
	ICON_COIN = 146,
	ICON_EXPLOSION = 147,
	ICON_1UP = 148,
	ICON_PLAYER = 149,
	ICON_PLAYER_JUMP = 150,
	ICON_KEY = 151,
	ICON_DEMON = 152,
	ICON_TEXT_POPUP = 153,
	ICON_GEAR_EX = 154,
	ICON_CRACK = 155,
	ICON_CRACK_POINTS = 156,
	ICON_STAR = 157,
	ICON_DOOR = 158,
	ICON_EXIT = 159,
	ICON_MODE_2D = 160,
	ICON_MODE_3D = 161,
	ICON_CUBE = 162,
	ICON_CUBE_FACE_TOP = 163,
	ICON_CUBE_FACE_LEFT = 164,
	ICON_CUBE_FACE_FRONT = 165,
	ICON_CUBE_FACE_BOTTOM = 166,
	ICON_CUBE_FACE_RIGHT = 167,
	ICON_CUBE_FACE_BACK = 168,
	ICON_CAMERA = 169,
	ICON_SPECIAL = 170,
	ICON_LINK_NET = 171,
	ICON_LINK_BOXES = 172,
	ICON_LINK_MULTI = 173,
	ICON_LINK = 174,
	ICON_LINK_BROKE = 175,
	ICON_TEXT_NOTES = 176,
	ICON_NOTEBOOK = 177,
	ICON_SUITCASE = 178,
	ICON_SUITCASE_ZIP = 179,
	ICON_MAILBOX = 180,
	ICON_MONITOR = 181,
	ICON_PRINTER = 182,
	ICON_PHOTO_CAMERA = 183,
	ICON_PHOTO_CAMERA_FLASH = 184,
	ICON_HOUSE = 185,
	ICON_HEART = 186,
	ICON_CORNER = 187,
	ICON_VERTICAL_BARS = 188,
	ICON_VERTICAL_BARS_FILL = 189,
	ICON_LIFE_BARS = 190,
	ICON_INFO = 191,
	ICON_CROSSLINE = 192,
	ICON_HELP = 193,
	ICON_FILETYPE_ALPHA = 194,
	ICON_FILETYPE_HOME = 195,
	ICON_LAYERS_VISIBLE = 196,
	ICON_LAYERS = 197,
	ICON_WINDOW = 198,
	ICON_HIDPI = 199,
	ICON_FILETYPE_BINARY = 200,
	ICON_HEX = 201,
	ICON_SHIELD = 202,
	ICON_FILE_NEW = 203,
	ICON_FOLDER_ADD = 204,
	ICON_ALARM = 205,
	ICON_CPU = 206,
	ICON_ROM = 207,
	ICON_STEP_OVER = 208,
	ICON_STEP_INTO = 209,
	ICON_STEP_OUT = 210,
	ICON_RESTART = 211,
	ICON_BREAKPOINT_ON = 212,
	ICON_BREAKPOINT_OFF = 213,
	ICON_BURGER_MENU = 214,
	ICON_CASE_SENSITIVE = 215,
	ICON_REG_EXP = 216,
	ICON_FOLDER = 217,
	ICON_FILE = 218,
	ICON_SAND_TIMER = 219,
	ICON_WARNING = 220,
	ICON_HELP_BOX = 221,
	ICON_INFO_BOX = 222,
	ICON_PRIORITY = 223,
	ICON_LAYERS_ISO = 224,
	ICON_LAYERS2 = 225,
	ICON_MLAYERS = 226,
	ICON_MAPS = 227,
	ICON_HOT = 228,
	ICON_LABEL = 229,
	ICON_NAME_ID = 230,
	ICON_SLICING = 231,
	ICON_MANUAL_CONTROL = 232,
	ICON_COLLISION = 233,
	ICON_CIRCLE_ADD = 234,
	ICON_CIRCLE_ADD_FILL = 235,
	ICON_CIRCLE_WARNING = 236,
	ICON_CIRCLE_WARNING_FILL = 237,
	ICON_BOX_MORE = 238,
	ICON_BOX_MORE_FILL = 239,
	ICON_BOX_MINUS = 240,
	ICON_BOX_MINUS_FILL = 241,
	ICON_UNION = 242,
	ICON_INTERSECTION = 243,
	ICON_DIFFERENCE = 244,
	ICON_SPHERE = 245,
	ICON_CYLINDER = 246,
	ICON_CONE = 247,
	ICON_ELLIPSOID = 248,
	ICON_CAPSULE = 249,
	ICON_FILETYPE_FONT = 250,
	ICON_FILETYPE_3D = 251,
	ICON_FILETYPE_CODE_XML = 252,
	ICON_FILETYPE_CODE_C = 253,
	ICON_FILETYPE_CODE_PYTHON = 254,
	ICON_FILETYPE_CODE_JS = 255,
	ICON_FILETYPE_ICON = 256,
	RAYGUI_VERSION_MAJOR = 5,
	RAYGUI_VERSION_MINOR = 0,
	RAYGUI_VERSION_PATCH = 0,
	RAYGUI_VERSION = "5.0",
	SCROLLBAR_LEFT_SIDE = 0,
	SCROLLBAR_RIGHT_SIDE = 1

-- struct types; their values are sequences of their members
public constant
	GuiStyleProp = define_c_struct({{"controlId", C_USHORT}, {"propertyId", C_USHORT}, {"propertyValue", C_INT}})

constant GuiEnable_ = define_c_proc(lib_, "GuiEnable", {})
public procedure GuiEnable()
	c_proc(GuiEnable_, {})
end procedure

constant GuiDisable_ = define_c_proc(lib_, "GuiDisable", {})
public procedure GuiDisable()
	c_proc(GuiDisable_, {})
end procedure

constant GuiLock_ = define_c_proc(lib_, "GuiLock", {})
public procedure GuiLock()
	c_proc(GuiLock_, {})
end procedure

constant GuiUnlock_ = define_c_proc(lib_, "GuiUnlock", {})
public procedure GuiUnlock()
	c_proc(GuiUnlock_, {})
end procedure

constant GuiIsLocked_ = define_c_func(lib_, "GuiIsLocked", {}, C_BOOL8)
public function GuiIsLocked()
	return c_func(GuiIsLocked_, {})
end function

constant GuiSetAlpha_ = define_c_proc(lib_, "GuiSetAlpha", {C_FLOAT})
public procedure GuiSetAlpha(atom alpha)
	c_proc(GuiSetAlpha_, {alpha})
end procedure

constant GuiSetState_ = define_c_proc(lib_, "GuiSetState", {C_INT})
public procedure GuiSetState(atom state)
	c_proc(GuiSetState_, {state})
end procedure

constant GuiGetState_ = define_c_func(lib_, "GuiGetState", {}, C_INT)
public function GuiGetState()
	return c_func(GuiGetState_, {})
end function

constant GuiSetFont_ = define_c_proc(lib_, "GuiSetFont", {Font})
public procedure GuiSetFont(sequence font)
	c_proc(GuiSetFont_, {font})
end procedure

constant GuiGetFont_ = define_c_func(lib_, "GuiGetFont", {}, Font)
public function GuiGetFont()
	return c_func(GuiGetFont_, {})
end function

constant GuiSetStyle_ = define_c_proc(lib_, "GuiSetStyle", {C_INT, C_INT, C_INT})
public procedure GuiSetStyle(atom control, atom property, atom value)
	c_proc(GuiSetStyle_, {control, property, value})
end procedure

constant GuiGetStyle_ = define_c_func(lib_, "GuiGetStyle", {C_INT, C_INT}, C_INT)
public function GuiGetStyle(atom control, atom property)
	return c_func(GuiGetStyle_, {control, property})
end function

constant GuiLoadStyle_ = define_c_proc(lib_, "GuiLoadStyle", {C_STRING})
public procedure GuiLoadStyle(object fileName)
	c_proc(GuiLoadStyle_, {fileName})
end procedure

constant GuiLoadStyleFromMemory_ = define_c_proc(lib_, "GuiLoadStyleFromMemory", {C_STRING, C_INT})
public procedure GuiLoadStyleFromMemory(object fileData, atom dataSize)
	c_proc(GuiLoadStyleFromMemory_, {fileData, dataSize})
end procedure

constant GuiLoadStyleDefault_ = define_c_proc(lib_, "GuiLoadStyleDefault", {})
public procedure GuiLoadStyleDefault()
	c_proc(GuiLoadStyleDefault_, {})
end procedure

constant GuiEnableTooltip_ = define_c_proc(lib_, "GuiEnableTooltip", {})
public procedure GuiEnableTooltip()
	c_proc(GuiEnableTooltip_, {})
end procedure

constant GuiDisableTooltip_ = define_c_proc(lib_, "GuiDisableTooltip", {})
public procedure GuiDisableTooltip()
	c_proc(GuiDisableTooltip_, {})
end procedure

constant GuiSetTooltip_ = define_c_proc(lib_, "GuiSetTooltip", {C_STRING})
public procedure GuiSetTooltip(object tooltip)
	c_proc(GuiSetTooltip_, {tooltip})
end procedure

constant GuiIconText_ = define_c_func(lib_, "GuiIconText", {C_INT, C_STRING}, C_STRING)
public function GuiIconText(atom iconId, object text)
	return c_func(GuiIconText_, {iconId, text})
end function

constant GuiSetIconScale_ = define_c_proc(lib_, "GuiSetIconScale", {C_INT})
public procedure GuiSetIconScale(atom scale)
	c_proc(GuiSetIconScale_, {scale})
end procedure

constant GuiGetIcons_ = define_c_func(lib_, "GuiGetIcons", {}, C_POINTER)
public function GuiGetIcons()
	return c_func(GuiGetIcons_, {})
end function

constant GuiLoadIcons_ = define_c_func(lib_, "GuiLoadIcons", {C_STRING, C_BOOL8}, C_POINTER)
public function GuiLoadIcons(object fileName, atom loadIconsName)
	return c_func(GuiLoadIcons_, {fileName, loadIconsName})
end function

constant GuiLoadIconsFromMemory_ = define_c_func(lib_, "GuiLoadIconsFromMemory", {C_STRING, C_INT, C_BOOL8}, C_POINTER)
public function GuiLoadIconsFromMemory(object fileData, atom dataSize, atom loadIconsName)
	return c_func(GuiLoadIconsFromMemory_, {fileData, dataSize, loadIconsName})
end function

constant GuiDrawIcon_ = define_c_proc(lib_, "GuiDrawIcon", {C_INT, C_INT, C_INT, C_INT, Color})
public procedure GuiDrawIcon(atom iconId, atom posX, atom posY, atom pixelSize, sequence color)
	c_proc(GuiDrawIcon_, {iconId, posX, posY, pixelSize, color})
end procedure

constant GuiGetTextWidth_ = define_c_func(lib_, "GuiGetTextWidth", {C_STRING}, C_INT)
public function GuiGetTextWidth(object text)
	return c_func(GuiGetTextWidth_, {text})
end function

constant GuiWindowBox_ = define_c_func(lib_, "GuiWindowBox", {Rectangle, C_STRING}, C_INT)
public function GuiWindowBox(sequence bounds, object title)
	return c_func(GuiWindowBox_, {bounds, title})
end function

constant GuiGroupBox_ = define_c_func(lib_, "GuiGroupBox", {Rectangle, C_STRING}, C_INT)
public function GuiGroupBox(sequence bounds, object text)
	return c_func(GuiGroupBox_, {bounds, text})
end function

constant GuiLine_ = define_c_func(lib_, "GuiLine", {Rectangle, C_STRING}, C_INT)
public function GuiLine(sequence bounds, object text)
	return c_func(GuiLine_, {bounds, text})
end function

constant GuiPanel_ = define_c_func(lib_, "GuiPanel", {Rectangle, C_STRING}, C_INT)
public function GuiPanel(sequence bounds, object text)
	return c_func(GuiPanel_, {bounds, text})
end function

constant GuiScrollPanel_ = define_c_func(lib_, "GuiScrollPanel", {Rectangle, C_STRING, Rectangle, C_POINTER, C_POINTER}, C_INT)
public function GuiScrollPanel(sequence bounds, object text, sequence content, atom scroll, atom view)
	return c_func(GuiScrollPanel_, {bounds, text, content, scroll, view})
end function

constant GuiLabel_ = define_c_func(lib_, "GuiLabel", {Rectangle, C_STRING}, C_INT)
public function GuiLabel(sequence bounds, object text)
	return c_func(GuiLabel_, {bounds, text})
end function

constant GuiButton_ = define_c_func(lib_, "GuiButton", {Rectangle, C_STRING}, C_INT)
public function GuiButton(sequence bounds, object text)
	return c_func(GuiButton_, {bounds, text})
end function

constant GuiLabelButton_ = define_c_func(lib_, "GuiLabelButton", {Rectangle, C_STRING}, C_INT)
public function GuiLabelButton(sequence bounds, object text)
	return c_func(GuiLabelButton_, {bounds, text})
end function

constant GuiToggle_ = define_c_func(lib_, "GuiToggle", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiToggle(sequence bounds, object text, atom active)
	return c_func(GuiToggle_, {bounds, text, active})
end function

constant GuiToggleGroup_ = define_c_func(lib_, "GuiToggleGroup", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiToggleGroup(sequence bounds, object text, atom active)
	return c_func(GuiToggleGroup_, {bounds, text, active})
end function

constant GuiToggleSlider_ = define_c_func(lib_, "GuiToggleSlider", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiToggleSlider(sequence bounds, object text, atom active)
	return c_func(GuiToggleSlider_, {bounds, text, active})
end function

constant GuiCheckBox_ = define_c_func(lib_, "GuiCheckBox", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiCheckBox(sequence bounds, object text, atom checked)
	return c_func(GuiCheckBox_, {bounds, text, checked})
end function

constant GuiComboBox_ = define_c_func(lib_, "GuiComboBox", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiComboBox(sequence bounds, object text, atom active)
	return c_func(GuiComboBox_, {bounds, text, active})
end function

constant GuiDropdownBox_ = define_c_func(lib_, "GuiDropdownBox", {Rectangle, C_STRING, C_POINTER, C_BOOL8}, C_INT)
public function GuiDropdownBox(sequence bounds, object text, atom active, atom editMode)
	return c_func(GuiDropdownBox_, {bounds, text, active, editMode})
end function

constant GuiSpinner_ = define_c_func(lib_, "GuiSpinner", {Rectangle, C_STRING, C_POINTER, C_INT, C_INT, C_BOOL8}, C_INT)
public function GuiSpinner(sequence bounds, object text, atom value, atom minValue, atom maxValue, atom editMode)
	return c_func(GuiSpinner_, {bounds, text, value, minValue, maxValue, editMode})
end function

constant GuiValueBox_ = define_c_func(lib_, "GuiValueBox", {Rectangle, C_STRING, C_POINTER, C_INT, C_INT, C_BOOL8}, C_INT)
public function GuiValueBox(sequence bounds, object text, atom value, atom minValue, atom maxValue, atom editMode)
	return c_func(GuiValueBox_, {bounds, text, value, minValue, maxValue, editMode})
end function

constant GuiValueBoxFloat_ = define_c_func(lib_, "GuiValueBoxFloat", {Rectangle, C_STRING, C_POINTER, C_POINTER, C_BOOL8}, C_INT)
public function GuiValueBoxFloat(sequence bounds, object text, atom textValue, atom value, atom editMode)
	return c_func(GuiValueBoxFloat_, {bounds, text, textValue, value, editMode})
end function

constant GuiTextBox_ = define_c_func(lib_, "GuiTextBox", {Rectangle, C_POINTER, C_INT, C_BOOL8}, C_INT)
public function GuiTextBox(sequence bounds, atom text, atom textSize, atom editMode)
	return c_func(GuiTextBox_, {bounds, text, textSize, editMode})
end function

constant GuiSlider_ = define_c_func(lib_, "GuiSlider", {Rectangle, C_STRING, C_STRING, C_POINTER, C_FLOAT, C_FLOAT}, C_INT)
public function GuiSlider(sequence bounds, object textLeft, object textRight, atom value, atom minValue, atom maxValue)
	return c_func(GuiSlider_, {bounds, textLeft, textRight, value, minValue, maxValue})
end function

constant GuiSliderBar_ = define_c_func(lib_, "GuiSliderBar", {Rectangle, C_STRING, C_STRING, C_POINTER, C_FLOAT, C_FLOAT}, C_INT)
public function GuiSliderBar(sequence bounds, object textLeft, object textRight, atom value, atom minValue, atom maxValue)
	return c_func(GuiSliderBar_, {bounds, textLeft, textRight, value, minValue, maxValue})
end function

constant GuiProgressBar_ = define_c_func(lib_, "GuiProgressBar", {Rectangle, C_STRING, C_STRING, C_POINTER, C_FLOAT, C_FLOAT}, C_INT)
public function GuiProgressBar(sequence bounds, object textLeft, object textRight, atom value, atom minValue, atom maxValue)
	return c_func(GuiProgressBar_, {bounds, textLeft, textRight, value, minValue, maxValue})
end function

constant GuiStatusBar_ = define_c_func(lib_, "GuiStatusBar", {Rectangle, C_STRING}, C_INT)
public function GuiStatusBar(sequence bounds, object text)
	return c_func(GuiStatusBar_, {bounds, text})
end function

constant GuiDummyRec_ = define_c_func(lib_, "GuiDummyRec", {Rectangle, C_STRING}, C_INT)
public function GuiDummyRec(sequence bounds, object text)
	return c_func(GuiDummyRec_, {bounds, text})
end function

constant GuiGrid_ = define_c_func(lib_, "GuiGrid", {Rectangle, C_STRING, C_FLOAT, C_INT, C_POINTER}, C_INT)
public function GuiGrid(sequence bounds, object text, atom spacing, atom subdivs, atom mouseCell)
	return c_func(GuiGrid_, {bounds, text, spacing, subdivs, mouseCell})
end function

constant GuiListView_ = define_c_func(lib_, "GuiListView", {Rectangle, C_STRING, C_POINTER, C_POINTER}, C_INT)
public function GuiListView(sequence bounds, object text, atom scrollIndex, atom active)
	return c_func(GuiListView_, {bounds, text, scrollIndex, active})
end function

constant GuiListViewEx_ = define_c_func(lib_, "GuiListViewEx", {Rectangle, C_POINTER, C_INT, C_POINTER, C_POINTER, C_POINTER}, C_INT)
public function GuiListViewEx(sequence bounds, atom text, atom count, atom scrollIndex, atom active, atom focus)
	return c_func(GuiListViewEx_, {bounds, text, count, scrollIndex, active, focus})
end function

constant GuiTabBar_ = define_c_func(lib_, "GuiTabBar", {Rectangle, C_STRING, C_POINTER, C_POINTER}, C_INT)
public function GuiTabBar(sequence bounds, object text, atom hscroll, atom active)
	return c_func(GuiTabBar_, {bounds, text, hscroll, active})
end function

constant GuiTabBarEx_ = define_c_func(lib_, "GuiTabBarEx", {Rectangle, C_POINTER, C_INT, C_POINTER, C_POINTER, C_POINTER}, C_INT)
public function GuiTabBarEx(sequence bounds, atom text, atom count, atom hscroll, atom active, atom focus)
	return c_func(GuiTabBarEx_, {bounds, text, count, hscroll, active, focus})
end function

constant GuiMessageBox_ = define_c_func(lib_, "GuiMessageBox", {Rectangle, C_STRING, C_STRING, C_STRING, C_POINTER}, C_INT)
public function GuiMessageBox(sequence bounds, object title, object message, object btnText, atom btnActive)
	return c_func(GuiMessageBox_, {bounds, title, message, btnText, btnActive})
end function

constant GuiTextInputBox_ = define_c_func(lib_, "GuiTextInputBox", {Rectangle, C_STRING, C_STRING, C_POINTER, C_INT, C_STRING, C_POINTER, C_POINTER}, C_INT)
public function GuiTextInputBox(sequence bounds, object title, object message, atom text, atom textSize, object btnText, atom btnActive, atom secretViewActive)
	return c_func(GuiTextInputBox_, {bounds, title, message, text, textSize, btnText, btnActive, secretViewActive})
end function

constant GuiColorPicker_ = define_c_func(lib_, "GuiColorPicker", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiColorPicker(sequence bounds, object text, atom color)
	return c_func(GuiColorPicker_, {bounds, text, color})
end function

constant GuiColorPanel_ = define_c_func(lib_, "GuiColorPanel", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiColorPanel(sequence bounds, object text, atom color)
	return c_func(GuiColorPanel_, {bounds, text, color})
end function

constant GuiColorBarAlpha_ = define_c_func(lib_, "GuiColorBarAlpha", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiColorBarAlpha(sequence bounds, object text, atom alpha)
	return c_func(GuiColorBarAlpha_, {bounds, text, alpha})
end function

constant GuiColorBarHue_ = define_c_func(lib_, "GuiColorBarHue", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiColorBarHue(sequence bounds, object text, atom value)
	return c_func(GuiColorBarHue_, {bounds, text, value})
end function

constant GuiColorPickerHSV_ = define_c_func(lib_, "GuiColorPickerHSV", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiColorPickerHSV(sequence bounds, object text, atom colorHsv)
	return c_func(GuiColorPickerHSV_, {bounds, text, colorHsv})
end function

constant GuiColorPanelHSV_ = define_c_func(lib_, "GuiColorPanelHSV", {Rectangle, C_STRING, C_POINTER}, C_INT)
public function GuiColorPanelHSV(sequence bounds, object text, atom colorHsv)
	return c_func(GuiColorPanelHSV_, {bounds, text, colorHsv})
end function

-- Not bound:
--   GUI_BUTTON_DOWN: not a constant expression: (IsMouseButtonDown(MOUSE_LEFT_BUTTON) != 0) or (IsGamepadButtonDown(@as(c_int, 0), GAMEPAD_BUTTON_RIGHT_FACE_DOWN) != 0)
--   GUI_BUTTON_DOWN_ALT: not a constant expression: (IsMouseButtonDown(MOUSE_RIGHT_BUTTON) != 0) or (IsGamepadButtonDown(@as(c_int, 0), GAMEPAD_BUTTON_RIGHT_FACE_RIGHT) != 0)
--   GUI_BUTTON_PRESSED: not a constant expression: (IsMouseButtonPressed(MOUSE_LEFT_BUTTON) != 0) or (IsGamepadButtonPressed(@as(c_int, 0), GAMEPAD_BUTTON_RIGHT_FACE_DOWN) != 0)
--   GUI_BUTTON_PRESSED_MID: not a constant expression: (IsMouseButtonPressed(MOUSE_MIDDLE_BUTTON) != 0) or (IsGamepadButtonPressed(@as(c_int, 0), GAMEPAD_BUTTON_RIGHT_FACE_UP) != 0)
--   GUI_BUTTON_RELEASED: not a constant expression: (IsMouseButtonReleased(MOUSE_LEFT_BUTTON) != 0) or (IsGamepadButtonReleased(@as(c_int, 0), GAMEPAD_BUTTON_RIGHT_FACE_DOWN) != 0)
--   GUI_SCROLL_DELTA: not a constant expression: (GetMouseWheelMove() + (GetGamepadAxisMovement(@as(c_int, 0), GAMEPAD_AXIS_RIGHT_TRIGGER) + @as(c_int, 1))) - (GetGamepadAxisMovement(@as(c_int, 0), GAMEPAD_AXIS_LEFT_TRIGGER) + @as(c_int, 1))
--   GUI_POINTER_POSITION: not a constant expression: GetMousePosition()
--   GUI_INPUT_KEY: not a constant expression: GetCharPressed()
