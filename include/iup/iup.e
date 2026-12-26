-- Bindings for iup.h, made by bin/neubind.neu. Do not edit: run neubind
-- again instead.

public include std/dll.e

ifdef WINDOWS then
	constant lib_ = open_dll({"libiup.dll", "iup.dll"})
elsifdef OSX then
	constant lib_ = open_dll({"libiup.dylib", "/opt/homebrew/lib/libiup.dylib", "/usr/local/lib/libiup.dylib"})
elsedef
	constant lib_ = open_dll({"libiup.so.4", "libiup.so"})
end ifdef

-- Whether the library was opened, and has the function called name, if
-- one is given. Call nothing else here when it was not.
public function iup_has(sequence name = "")
	if lib_ = 0 then
		return 0
	end if
	if length(name) = 0 then
		return 1
	end if
	return define_c_var(lib_, name) != -1
end function

public constant
	IUPAF_DEFAULT = 0,
	IUPAF_NO_INHERIT = 1,
	IUPAF_NO_DEFAULTVALUE = 2,
	IUPAF_NO_STRING = 4,
	IUPAF_NOT_MAPPED = 8,
	IUPAF_HAS_ID = 16,
	IUPAF_READONLY = 32,
	IUPAF_WRITEONLY = 64,
	IUPAF_HAS_ID2 = 128,
	IUPAF_CALLBACK = 256,
	IUPAF_NO_SAVE = 512,
	IUPAF_NOT_SUPPORTED = 1024,
	IUPAF_IHANDLENAME = 2048,
	IUPAF_IHANDLE = 4096,
	IUPGF_NORMAL = 0,
	IUPGF_READONLY = 1,
	IUPGF_POINTER = 2,
	IUPGF_WRITEONLY = 4,
	IUPDRV_WIN = 1,
	IUPDRV_MOTIF = 2,
	IUPDRV_GTK = 4,
	IUPDRV_COCOA = 8,
	IUPDRV_QT = 16,
	IUPDRV_GTK4 = 32,
	IUPDRV_EFL = 64,
	IUPDRV_WINUI = 128,
	IUPDRV_FLTK = 256,
	IUPDRV_ANDROID = 512,
	IUPDRV_COCOATOUCH = 1024,
	IUPDRV_HAIKU = 2048,
	IUPDRV_WASM = 4096,
	IUPDRV_QML = 8192,
	IUP_SHOW = 0,
	IUP_RESTORE = 1,
	IUP_MINIMIZE = 2,
	IUP_MAXIMIZE = 3,
	IUP_HIDE = 4,
	IUP_SBUP = 0,
	IUP_SBDN = 1,
	IUP_SBPGUP = 2,
	IUP_SBPGDN = 3,
	IUP_SBPOSV = 4,
	IUP_SBDRAGV = 5,
	IUP_SBLEFT = 6,
	IUP_SBRIGHT = 7,
	IUP_SBPGLEFT = 8,
	IUP_SBPGRIGHT = 9,
	IUP_SBPOSH = 10,
	IUP_SBDRAGH = 11,
	IUP_GESTURE_PINCH = 0,
	IUP_GESTURE_ROTATE = 1,
	IUP_GESTURE_PAN = 2,
	IUP_GESTURE_SWIPE = 3,
	IUP_GESTURE_TAP = 4,
	IUP_GESTURE_LONGPRESS = 5,
	IUP_GESTURE_BEGIN = 0,
	IUP_GESTURE_CHANGED = 1,
	IUP_GESTURE_END = 2,
	IUP_GESTURE_CANCEL = 3,
	IUP_GESTURE_SWIPE_RIGHT = 0,
	IUP_GESTURE_SWIPE_LEFT = 1,
	IUP_GESTURE_SWIPE_UP = 2,
	IUP_GESTURE_SWIPE_DOWN = 3,
	IUP_RECBINARY = 0,
	IUP_RECTEXT = 1,
	_WIN32 = 1,
	K_SP = 32,
	K_exclam = 33,
	K_quotedbl = 34,
	K_numbersign = 35,
	K_dollar = 36,
	K_percent = 37,
	K_ampersand = 38,
	K_apostrophe = 39,
	K_parentleft = 40,
	K_parentright = 41,
	K_asterisk = 42,
	K_plus = 43,
	K_comma = 44,
	K_minus = 45,
	K_period = 46,
	K_slash = 47,
	K_0 = 48,
	K_1 = 49,
	K_2 = 50,
	K_3 = 51,
	K_4 = 52,
	K_5 = 53,
	K_6 = 54,
	K_7 = 55,
	K_8 = 56,
	K_9 = 57,
	K_colon = 58,
	K_semicolon = 59,
	K_less = 60,
	K_equal = 61,
	K_greater = 62,
	K_question = 63,
	K_at = 64,
	K_A = 65,
	K_B = 66,
	K_C = 67,
	K_D = 68,
	K_E = 69,
	K_F = 70,
	K_G = 71,
	K_H = 72,
	K_I = 73,
	K_J = 74,
	K_K = 75,
	K_L = 76,
	K_M = 77,
	K_N = 78,
	K_O = 79,
	K_P = 80,
	K_Q = 81,
	K_R = 82,
	K_S = 83,
	K_T = 84,
	K_U = 85,
	K_V = 86,
	K_W = 87,
	K_X = 88,
	K_Y = 89,
	K_Z = 90,
	K_bracketleft = 91,
	K_backslash = 92,
	K_bracketright = 93,
	K_circum = 94,
	K_underscore = 95,
	K_grave = 96,
	K_a = 97,
	K_b = 98,
	K_c = 99,
	K_d = 100,
	K_e = 101,
	K_f = 102,
	K_g = 103,
	K_h = 104,
	K_i = 105,
	K_j = 106,
	K_k = 107,
	K_l = 108,
	K_m = 109,
	K_n = 110,
	K_o = 111,
	K_p = 112,
	K_q = 113,
	K_r = 114,
	K_s = 115,
	K_t = 116,
	K_u = 117,
	K_v = 118,
	K_w = 119,
	K_x = 120,
	K_y = 121,
	K_z = 122,
	K_braceleft = 123,
	K_bar = 124,
	K_braceright = 125,
	K_tilde = 126,
	K_BS = 8,
	K_TAB = 9,
	K_LF = 10,
	K_CR = 13,
	K_quoteleft = 96,
	K_quoteright = 39,
	K_PAUSE = 65299,
	K_ESC = 65307,
	K_HOME = 65360,
	K_LEFT = 65361,
	K_UP = 65362,
	K_RIGHT = 65363,
	K_DOWN = 65364,
	K_PGUP = 65365,
	K_PGDN = 65366,
	K_END = 65367,
	K_MIDDLE = 65291,
	K_Print = 65377,
	K_INS = 65379,
	K_Menu = 65383,
	K_DEL = 65535,
	K_F1 = 65470,
	K_F2 = 65471,
	K_F3 = 65472,
	K_F4 = 65473,
	K_F5 = 65474,
	K_F6 = 65475,
	K_F7 = 65476,
	K_F8 = 65477,
	K_F9 = 65478,
	K_F10 = 65479,
	K_F11 = 65480,
	K_F12 = 65481,
	K_F13 = 65482,
	K_F14 = 65483,
	K_F15 = 65484,
	K_F16 = 65485,
	K_F17 = 65486,
	K_F18 = 65487,
	K_F19 = 65488,
	K_F20 = 65489,
	K_LSHIFT = 65505,
	K_RSHIFT = 65506,
	K_LCTRL = 65507,
	K_RCTRL = 65508,
	K_LALT = 65513,
	K_RALT = 65514,
	K_LSUPER = 65515,
	K_RSUPER = 65516,
	K_NUM = 65407,
	K_SCROLL = 65300,
	K_CAPS = 65509,
	K_CLEAR = 65490,
	K_HELP = 65491,
	K_KP_CR = 65421,
	K_KP_HOME = 65429,
	K_KP_LEFT = 65430,
	K_KP_UP = 65431,
	K_KP_RIGHT = 65432,
	K_KP_DOWN = 65433,
	K_KP_PGUP = 65434,
	K_KP_PGDN = 65435,
	K_KP_END = 65436,
	K_KP_MIDDLE = 65437,
	K_KP_INS = 65438,
	K_KP_DEL = 65439,
	K_KP_MULT = 65450,
	K_KP_PLUS = 65451,
	K_KP_SEP = 65452,
	K_KP_MINUS = 65453,
	K_KP_DECIMAL = 65454,
	K_KP_DIV = 65455,
	K_KP_0 = 65456,
	K_KP_1 = 65457,
	K_KP_2 = 65458,
	K_KP_3 = 65459,
	K_KP_4 = 65460,
	K_KP_5 = 65461,
	K_KP_6 = 65462,
	K_KP_7 = 65463,
	K_KP_8 = 65464,
	K_KP_9 = 65465,
	K_KP_EQUAL = 65469,
	K_ccedilla = #00E7,
	K_Ccedilla = #00C7,
	K_acute = #00B4,
	K_diaeresis = #00A8,
	K_sHOME = 268500816,
	K_sUP = 268500818,
	K_sPGUP = 268500821,
	K_sLEFT = 268500817,
	K_sMIDDLE = 268500747,
	K_sRIGHT = 268500819,
	K_sEND = 268500823,
	K_sDOWN = 268500820,
	K_sPGDN = 268500822,
	K_sINS = 268500835,
	K_sDEL = 268500991,
	K_sSP = 268435488,
	K_sTAB = 268435465,
	K_sCR = 268435469,
	K_sBS = 268435464,
	K_sPAUSE = 268500755,
	K_sESC = 268500763,
	K_sCLEAR = 268500946,
	K_sF1 = 268500926,
	K_sF2 = 268500927,
	K_sF3 = 268500928,
	K_sF4 = 268500929,
	K_sF5 = 268500930,
	K_sF6 = 268500931,
	K_sF7 = 268500932,
	K_sF8 = 268500933,
	K_sF9 = 268500934,
	K_sF10 = 268500935,
	K_sF11 = 268500936,
	K_sF12 = 268500937,
	K_sF13 = 268500938,
	K_sF14 = 268500939,
	K_sF15 = 268500940,
	K_sF16 = 268500941,
	K_sF17 = 268500942,
	K_sF18 = 268500943,
	K_sF19 = 268500944,
	K_sF20 = 268500945,
	K_sPrint = 268500833,
	K_sMenu = 268500839,
	K_cHOME = 536936272,
	K_cUP = 536936274,
	K_cPGUP = 536936277,
	K_cLEFT = 536936273,
	K_cMIDDLE = 536936203,
	K_cRIGHT = 536936275,
	K_cEND = 536936279,
	K_cDOWN = 536936276,
	K_cPGDN = 536936278,
	K_cINS = 536936291,
	K_cDEL = 536936447,
	K_cSP = 536870944,
	K_cTAB = 536870921,
	K_cCR = 536870925,
	K_cBS = 536870920,
	K_cPAUSE = 536936211,
	K_cESC = 536936219,
	K_cCLEAR = 536936402,
	K_cCcedilla = 536871111,
	K_cF1 = 536936382,
	K_cF2 = 536936383,
	K_cF3 = 536936384,
	K_cF4 = 536936385,
	K_cF5 = 536936386,
	K_cF6 = 536936387,
	K_cF7 = 536936388,
	K_cF8 = 536936389,
	K_cF9 = 536936390,
	K_cF10 = 536936391,
	K_cF11 = 536936392,
	K_cF12 = 536936393,
	K_cF13 = 536936394,
	K_cF14 = 536936395,
	K_cF15 = 536936396,
	K_cF16 = 536936397,
	K_cF17 = 536936398,
	K_cF18 = 536936399,
	K_cF19 = 536936400,
	K_cF20 = 536936401,
	K_cPrint = 536936289,
	K_cMenu = 536936295,
	K_mHOME = 1073807184,
	K_mUP = 1073807186,
	K_mPGUP = 1073807189,
	K_mLEFT = 1073807185,
	K_mMIDDLE = 1073807115,
	K_mRIGHT = 1073807187,
	K_mEND = 1073807191,
	K_mDOWN = 1073807188,
	K_mPGDN = 1073807190,
	K_mINS = 1073807203,
	K_mDEL = 1073807359,
	K_mSP = 1073741856,
	K_mTAB = 1073741833,
	K_mCR = 1073741837,
	K_mBS = 1073741832,
	K_mPAUSE = 1073807123,
	K_mESC = 1073807131,
	K_mCLEAR = 1073807314,
	K_mCcedilla = 1073742023,
	K_mF1 = 1073807294,
	K_mF2 = 1073807295,
	K_mF3 = 1073807296,
	K_mF4 = 1073807297,
	K_mF5 = 1073807298,
	K_mF6 = 1073807299,
	K_mF7 = 1073807300,
	K_mF8 = 1073807301,
	K_mF9 = 1073807302,
	K_mF10 = 1073807303,
	K_mF11 = 1073807304,
	K_mF12 = 1073807305,
	K_mF13 = 1073807306,
	K_mF14 = 1073807307,
	K_mF15 = 1073807308,
	K_mF16 = 1073807309,
	K_mF17 = 1073807310,
	K_mF18 = 1073807311,
	K_mF19 = 1073807312,
	K_mF20 = 1073807313,
	K_mPrint = 1073807201,
	K_mMenu = 1073807207,
	K_yHOME = 2147549008,
	K_yUP = 2147549010,
	K_yPGUP = 2147549013,
	K_yLEFT = 2147549009,
	K_yMIDDLE = 2147548939,
	K_yRIGHT = 2147549011,
	K_yEND = 2147549015,
	K_yDOWN = 2147549012,
	K_yPGDN = 2147549014,
	K_yINS = 2147549027,
	K_yDEL = 2147549183,
	K_ySP = 2147483680,
	K_yTAB = 2147483657,
	K_yCR = 2147483661,
	K_yBS = 2147483656,
	K_yPAUSE = 2147548947,
	K_yESC = 2147548955,
	K_yCLEAR = 2147549138,
	K_yCcedilla = 2147483847,
	K_yF1 = 2147549118,
	K_yF2 = 2147549119,
	K_yF3 = 2147549120,
	K_yF4 = 2147549121,
	K_yF5 = 2147549122,
	K_yF6 = 2147549123,
	K_yF7 = 2147549124,
	K_yF8 = 2147549125,
	K_yF9 = 2147549126,
	K_yF10 = 2147549127,
	K_yF11 = 2147549128,
	K_yF12 = 2147549129,
	K_yF13 = 2147549130,
	K_yF14 = 2147549131,
	K_yF15 = 2147549132,
	K_yF16 = 2147549133,
	K_yF17 = 2147549134,
	K_yF18 = 2147549135,
	K_yF19 = 2147549136,
	K_yF20 = 2147549137,
	K_yPrint = 2147549025,
	K_yMenu = 2147549031,
	K_sPlus = 268435499,
	K_sComma = 268435500,
	K_sMinus = 268435501,
	K_sPeriod = 268435502,
	K_sSlash = 268435503,
	K_sAsterisk = 268435498,
	K_cA = 536870977,
	K_cB = 536870978,
	K_cC = 536870979,
	K_cD = 536870980,
	K_cE = 536870981,
	K_cF = 536870982,
	K_cG = 536870983,
	K_cH = 536870984,
	K_cI = 536870985,
	K_cJ = 536870986,
	K_cK = 536870987,
	K_cL = 536870988,
	K_cM = 536870989,
	K_cN = 536870990,
	K_cO = 536870991,
	K_cP = 536870992,
	K_cQ = 536870993,
	K_cR = 536870994,
	K_cS = 536870995,
	K_cT = 536870996,
	K_cU = 536870997,
	K_cV = 536870998,
	K_cW = 536870999,
	K_cX = 536871000,
	K_cY = 536871001,
	K_cZ = 536871002,
	K_c1 = 536870961,
	K_c2 = 536870962,
	K_c3 = 536870963,
	K_c4 = 536870964,
	K_c5 = 536870965,
	K_c6 = 536870966,
	K_c7 = 536870967,
	K_c8 = 536870968,
	K_c9 = 536870969,
	K_c0 = 536870960,
	K_cPlus = 536870955,
	K_cComma = 536870956,
	K_cMinus = 536870957,
	K_cPeriod = 536870958,
	K_cSlash = 536870959,
	K_cSemicolon = 536870971,
	K_cEqual = 536870973,
	K_cBracketleft = 536871003,
	K_cBracketright = 536871005,
	K_cBackslash = 536871004,
	K_cAsterisk = 536870954,
	K_mA = 1073741889,
	K_mB = 1073741890,
	K_mC = 1073741891,
	K_mD = 1073741892,
	K_mE = 1073741893,
	K_mF = 1073741894,
	K_mG = 1073741895,
	K_mH = 1073741896,
	K_mI = 1073741897,
	K_mJ = 1073741898,
	K_mK = 1073741899,
	K_mL = 1073741900,
	K_mM = 1073741901,
	K_mN = 1073741902,
	K_mO = 1073741903,
	K_mP = 1073741904,
	K_mQ = 1073741905,
	K_mR = 1073741906,
	K_mS = 1073741907,
	K_mT = 1073741908,
	K_mU = 1073741909,
	K_mV = 1073741910,
	K_mW = 1073741911,
	K_mX = 1073741912,
	K_mY = 1073741913,
	K_mZ = 1073741914,
	K_m1 = 1073741873,
	K_m2 = 1073741874,
	K_m3 = 1073741875,
	K_m4 = 1073741876,
	K_m5 = 1073741877,
	K_m6 = 1073741878,
	K_m7 = 1073741879,
	K_m8 = 1073741880,
	K_m9 = 1073741881,
	K_m0 = 1073741872,
	K_mPlus = 1073741867,
	K_mComma = 1073741868,
	K_mMinus = 1073741869,
	K_mPeriod = 1073741870,
	K_mSlash = 1073741871,
	K_mSemicolon = 1073741883,
	K_mEqual = 1073741885,
	K_mBracketleft = 1073741915,
	K_mBracketright = 1073741917,
	K_mBackslash = 1073741916,
	K_mAsterisk = 1073741866,
	K_yA = 2147483713,
	K_yB = 2147483714,
	K_yC = 2147483715,
	K_yD = 2147483716,
	K_yE = 2147483717,
	K_yF = 2147483718,
	K_yG = 2147483719,
	K_yH = 2147483720,
	K_yI = 2147483721,
	K_yJ = 2147483722,
	K_yK = 2147483723,
	K_yL = 2147483724,
	K_yM = 2147483725,
	K_yN = 2147483726,
	K_yO = 2147483727,
	K_yP = 2147483728,
	K_yQ = 2147483729,
	K_yR = 2147483730,
	K_yS = 2147483731,
	K_yT = 2147483732,
	K_yU = 2147483733,
	K_yV = 2147483734,
	K_yW = 2147483735,
	K_yX = 2147483736,
	K_yY = 2147483737,
	K_yZ = 2147483738,
	K_y1 = 2147483697,
	K_y2 = 2147483698,
	K_y3 = 2147483699,
	K_y4 = 2147483700,
	K_y5 = 2147483701,
	K_y6 = 2147483702,
	K_y7 = 2147483703,
	K_y8 = 2147483704,
	K_y9 = 2147483705,
	K_y0 = 2147483696,
	K_yPlus = 2147483691,
	K_yComma = 2147483692,
	K_yMinus = 2147483693,
	K_yPeriod = 2147483694,
	K_ySlash = 2147483695,
	K_ySemicolon = 2147483707,
	K_yEqual = 2147483709,
	K_yBracketleft = 2147483739,
	K_yBracketright = 2147483741,
	K_yBackslash = 2147483740,
	K_yAsterisk = 2147483690,
	IUP_NAME = "IUP - Portable User Interface",
	IUP_DESCRIPTION = "Multi-platform Toolkit for Building Graphical User Interfaces",
	IUP_COPYRIGHT = "Copyright (C) 1994-2025 Tecgraf/PUC-Rio, 2022-2026 gen2brain",
	IUP_VERSION = "4.2.0",
	IUP_VERSION_NUMBER = 402000,
	IUP_VERSION_DATE = "2026/12/07",
	IUPAF_SAMEASSYSTEM = -1,
	IUP_ERROR = 1,
	IUP_NOERROR = 0,
	IUP_OPENED = -1,
	IUP_INVALID = -1,
	IUP_INVALID_ID = -10,
	IUP_IGNORE = -1,
	IUP_DEFAULT = -2,
	IUP_CLOSE = -3,
	IUP_CONTINUE = -4,
	IUP_CENTER = 65535,
	IUP_LEFT = 65534,
	IUP_RIGHT = 65533,
	IUP_MOUSEPOS = 65532,
	IUP_CURRENT = 65531,
	IUP_CENTERPARENT = 65530,
	IUP_LEFTPARENT = 65529,
	IUP_RIGHTPARENT = 65528,
	IUP_TOP = 65534,
	IUP_BOTTOM = 65533,
	IUP_TOPPARENT = 65529,
	IUP_BOTTOMPARENT = 65528,
	IUP_BUTTON1 = 49,
	IUP_BUTTON2 = 50,
	IUP_BUTTON3 = 51,
	IUP_BUTTON4 = 52,
	IUP_BUTTON5 = 53,
	IUP_MASK_FLOAT = "[+/-]?(/d+/.?/d*|/./d+)",
	IUP_MASK_UFLOAT = "(/d+/.?/d*|/./d+)",
	IUP_MASK_EFLOAT = "[+/-]?(/d+/.?/d*|/./d+)([eE][+/-]?/d+)?",
	IUP_MASK_UEFLOAT = "(/d+/.?/d*|/./d+)([eE][+/-]?/d+)?",
	IUP_MASK_FLOATCOMMA = "[+/-]?(/d+/,?/d*|/,/d+)",
	IUP_MASK_UFLOATCOMMA = "(/d+/,?/d*|/,/d+)",
	IUP_MASK_INT = "[+/-]?/d+",
	IUP_MASK_UINT = "/d+",
	IUP_GETPARAM_BUTTON1 = -1,
	IUP_GETPARAM_INIT = -2,
	IUP_GETPARAM_BUTTON2 = -3,
	IUP_GETPARAM_BUTTON3 = -4,
	IUP_GETPARAM_CLOSE = -5,
	IUP_GETPARAM_MAP = -6,
	IUP_GETPARAM_OK = -1,
	IUP_GETPARAM_CANCEL = -3,
	IUP_GETPARAM_HELP = -4,
	IUP_PRIMARY = -1,
	IUP_SECONDARY = -2

-- a Icallback call-back that calls the routine rid
public function Icallback(integer rid)
	return call_back(rid, {C_POINTER}, C_INT)
end function

-- a Iparamcb call-back that calls the routine rid
public function Iparamcb(integer rid)
	return call_back(rid, {C_POINTER, C_INT, C_POINTER}, C_INT)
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

constant IupOpen_ = define_c_func(lib_, "IupOpen", {C_POINTER, C_POINTER}, C_INT)
public function IupOpen(atom argc, atom argv)
	return c_func(IupOpen_, {argc, argv})
end function

constant IupClose_ = define_c_proc(lib_, "IupClose", {})
public procedure IupClose()
	c_proc(IupClose_, {})
end procedure

constant IupIsOpened_ = define_c_func(lib_, "IupIsOpened", {}, C_INT)
public function IupIsOpened()
	return c_func(IupIsOpened_, {})
end function

constant IupMainLoop_ = define_c_func(lib_, "IupMainLoop", {}, C_INT)
public function IupMainLoop()
	return c_func(IupMainLoop_, {})
end function

constant IupLoopStep_ = define_c_func(lib_, "IupLoopStep", {}, C_INT)
public function IupLoopStep()
	return c_func(IupLoopStep_, {})
end function

constant IupLoopStepWait_ = define_c_func(lib_, "IupLoopStepWait", {}, C_INT)
public function IupLoopStepWait()
	return c_func(IupLoopStepWait_, {})
end function

constant IupMainLoopLevel_ = define_c_func(lib_, "IupMainLoopLevel", {}, C_INT)
public function IupMainLoopLevel()
	return c_func(IupMainLoopLevel_, {})
end function

constant IupFlush_ = define_c_proc(lib_, "IupFlush", {})
public procedure IupFlush()
	c_proc(IupFlush_, {})
end procedure

constant IupExitLoop_ = define_c_proc(lib_, "IupExitLoop", {})
public procedure IupExitLoop()
	c_proc(IupExitLoop_, {})
end procedure

constant IupPostMessage_ = define_c_proc(lib_, "IupPostMessage", {C_POINTER, C_STRING, C_INT, C_DOUBLE, C_POINTER})
public procedure IupPostMessage(atom ih, object s, atom i, atom d, atom p)
	c_proc(IupPostMessage_, {ih, s, i, d, p})
end procedure

constant IupFdWatch_ = define_c_func(lib_, "IupFdWatch", {}, C_POINTER)
public function IupFdWatch()
	return c_func(IupFdWatch_, {})
end function

constant IupRecordInput_ = define_c_func(lib_, "IupRecordInput", {C_STRING, C_INT}, C_INT)
public function IupRecordInput(object filename, atom mode)
	return c_func(IupRecordInput_, {filename, mode})
end function

constant IupPlayInput_ = define_c_func(lib_, "IupPlayInput", {C_STRING}, C_INT)
public function IupPlayInput(object filename)
	return c_func(IupPlayInput_, {filename})
end function

constant IupUpdate_ = define_c_proc(lib_, "IupUpdate", {C_POINTER})
public procedure IupUpdate(atom ih)
	c_proc(IupUpdate_, {ih})
end procedure

constant IupUpdateChildren_ = define_c_proc(lib_, "IupUpdateChildren", {C_POINTER})
public procedure IupUpdateChildren(atom ih)
	c_proc(IupUpdateChildren_, {ih})
end procedure

constant IupRedraw_ = define_c_proc(lib_, "IupRedraw", {C_POINTER, C_INT})
public procedure IupRedraw(atom ih, atom children)
	c_proc(IupRedraw_, {ih, children})
end procedure

constant IupRefresh_ = define_c_proc(lib_, "IupRefresh", {C_POINTER})
public procedure IupRefresh(atom ih)
	c_proc(IupRefresh_, {ih})
end procedure

constant IupRefreshChildren_ = define_c_proc(lib_, "IupRefreshChildren", {C_POINTER})
public procedure IupRefreshChildren(atom ih)
	c_proc(IupRefreshChildren_, {ih})
end procedure

constant IupExecute_ = define_c_func(lib_, "IupExecute", {C_STRING, C_STRING}, C_INT)
public function IupExecute(object filename, object parameters)
	return c_func(IupExecute_, {filename, parameters})
end function

constant IupExecuteWait_ = define_c_func(lib_, "IupExecuteWait", {C_STRING, C_STRING}, C_INT)
public function IupExecuteWait(object filename, object parameters)
	return c_func(IupExecuteWait_, {filename, parameters})
end function

constant IupHelp_ = define_c_func(lib_, "IupHelp", {C_STRING}, C_INT)
public function IupHelp(object url)
	return c_func(IupHelp_, {url})
end function

public procedure IupLog(object type_, object format, sequence varargs = {}, sequence vartypes = {})
	c_proc(variadic_("IupLog", {C_STRING, C_STRING}, 0, varargs, vartypes), {type_, format} & varargs)
end procedure

constant IupVersion_ = define_c_func(lib_, "IupVersion", {}, C_POINTER)
public function IupVersion()
	return c_func(IupVersion_, {})
end function

constant IupVersionDate_ = define_c_func(lib_, "IupVersionDate", {}, C_POINTER)
public function IupVersionDate()
	return c_func(IupVersionDate_, {})
end function

constant IupVersionNumber_ = define_c_func(lib_, "IupVersionNumber", {}, C_INT)
public function IupVersionNumber()
	return c_func(IupVersionNumber_, {})
end function

constant IupVersionShow_ = define_c_proc(lib_, "IupVersionShow", {})
public procedure IupVersionShow()
	c_proc(IupVersionShow_, {})
end procedure

constant IupSetLanguage_ = define_c_proc(lib_, "IupSetLanguage", {C_STRING})
public procedure IupSetLanguage(object lng)
	c_proc(IupSetLanguage_, {lng})
end procedure

constant IupGetLanguage_ = define_c_func(lib_, "IupGetLanguage", {}, C_POINTER)
public function IupGetLanguage()
	return c_func(IupGetLanguage_, {})
end function

constant IupSetLanguageString_ = define_c_proc(lib_, "IupSetLanguageString", {C_STRING, C_STRING})
public procedure IupSetLanguageString(object name, object str)
	c_proc(IupSetLanguageString_, {name, str})
end procedure

constant IupStoreLanguageString_ = define_c_proc(lib_, "IupStoreLanguageString", {C_STRING, C_STRING})
public procedure IupStoreLanguageString(object name, object str)
	c_proc(IupStoreLanguageString_, {name, str})
end procedure

constant IupGetLanguageString_ = define_c_func(lib_, "IupGetLanguageString", {C_STRING}, C_POINTER)
public function IupGetLanguageString(object name)
	return c_func(IupGetLanguageString_, {name})
end function

constant IupSetLanguagePack_ = define_c_proc(lib_, "IupSetLanguagePack", {C_POINTER})
public procedure IupSetLanguagePack(atom ih)
	c_proc(IupSetLanguagePack_, {ih})
end procedure

constant IupDestroy_ = define_c_proc(lib_, "IupDestroy", {C_POINTER})
public procedure IupDestroy(atom ih)
	c_proc(IupDestroy_, {ih})
end procedure

constant IupDetach_ = define_c_proc(lib_, "IupDetach", {C_POINTER})
public procedure IupDetach(atom child)
	c_proc(IupDetach_, {child})
end procedure

constant IupAppend_ = define_c_func(lib_, "IupAppend", {C_POINTER, C_POINTER}, C_POINTER)
public function IupAppend(atom ih, atom child)
	return c_func(IupAppend_, {ih, child})
end function

constant IupInsert_ = define_c_func(lib_, "IupInsert", {C_POINTER, C_POINTER, C_POINTER}, C_POINTER)
public function IupInsert(atom ih, atom ref_child, atom child)
	return c_func(IupInsert_, {ih, ref_child, child})
end function

constant IupGetChild_ = define_c_func(lib_, "IupGetChild", {C_POINTER, C_INT}, C_POINTER)
public function IupGetChild(atom ih, atom pos)
	return c_func(IupGetChild_, {ih, pos})
end function

constant IupGetChildPos_ = define_c_func(lib_, "IupGetChildPos", {C_POINTER, C_POINTER}, C_INT)
public function IupGetChildPos(atom ih, atom child)
	return c_func(IupGetChildPos_, {ih, child})
end function

constant IupGetChildCount_ = define_c_func(lib_, "IupGetChildCount", {C_POINTER}, C_INT)
public function IupGetChildCount(atom ih)
	return c_func(IupGetChildCount_, {ih})
end function

constant IupGetNextChild_ = define_c_func(lib_, "IupGetNextChild", {C_POINTER, C_POINTER}, C_POINTER)
public function IupGetNextChild(atom ih, atom child)
	return c_func(IupGetNextChild_, {ih, child})
end function

constant IupGetBrother_ = define_c_func(lib_, "IupGetBrother", {C_POINTER}, C_POINTER)
public function IupGetBrother(atom ih)
	return c_func(IupGetBrother_, {ih})
end function

constant IupGetParent_ = define_c_func(lib_, "IupGetParent", {C_POINTER}, C_POINTER)
public function IupGetParent(atom ih)
	return c_func(IupGetParent_, {ih})
end function

constant IupGetDialog_ = define_c_func(lib_, "IupGetDialog", {C_POINTER}, C_POINTER)
public function IupGetDialog(atom ih)
	return c_func(IupGetDialog_, {ih})
end function

constant IupGetDialogChild_ = define_c_func(lib_, "IupGetDialogChild", {C_POINTER, C_STRING}, C_POINTER)
public function IupGetDialogChild(atom ih, object name)
	return c_func(IupGetDialogChild_, {ih, name})
end function

constant IupReparent_ = define_c_func(lib_, "IupReparent", {C_POINTER, C_POINTER, C_POINTER}, C_INT)
public function IupReparent(atom ih, atom new_parent, atom ref_child)
	return c_func(IupReparent_, {ih, new_parent, ref_child})
end function

constant IupPopup_ = define_c_func(lib_, "IupPopup", {C_POINTER, C_INT, C_INT}, C_INT)
public function IupPopup(atom ih, atom x, atom y)
	return c_func(IupPopup_, {ih, x, y})
end function

constant IupShow_ = define_c_func(lib_, "IupShow", {C_POINTER}, C_INT)
public function IupShow(atom ih)
	return c_func(IupShow_, {ih})
end function

constant IupShowXY_ = define_c_func(lib_, "IupShowXY", {C_POINTER, C_INT, C_INT}, C_INT)
public function IupShowXY(atom ih, atom x, atom y)
	return c_func(IupShowXY_, {ih, x, y})
end function

constant IupHide_ = define_c_func(lib_, "IupHide", {C_POINTER}, C_INT)
public function IupHide(atom ih)
	return c_func(IupHide_, {ih})
end function

constant IupMap_ = define_c_func(lib_, "IupMap", {C_POINTER}, C_INT)
public function IupMap(atom ih)
	return c_func(IupMap_, {ih})
end function

constant IupUnmap_ = define_c_proc(lib_, "IupUnmap", {C_POINTER})
public procedure IupUnmap(atom ih)
	c_proc(IupUnmap_, {ih})
end procedure

constant IupResetAttribute_ = define_c_proc(lib_, "IupResetAttribute", {C_POINTER, C_STRING})
public procedure IupResetAttribute(atom ih, object name)
	c_proc(IupResetAttribute_, {ih, name})
end procedure

constant IupGetAllAttributes_ = define_c_func(lib_, "IupGetAllAttributes", {C_POINTER, C_POINTER, C_INT}, C_INT)
public function IupGetAllAttributes(atom ih, atom names, atom n)
	return c_func(IupGetAllAttributes_, {ih, names, n})
end function

constant IupCopyAttributes_ = define_c_proc(lib_, "IupCopyAttributes", {C_POINTER, C_POINTER})
public procedure IupCopyAttributes(atom src_ih, atom dst_ih)
	c_proc(IupCopyAttributes_, {src_ih, dst_ih})
end procedure

public function IupSetAtt(object handle_name, atom ih, object name, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupSetAtt", {C_STRING, C_POINTER, C_STRING}, C_POINTER, varargs, vartypes), {handle_name, ih, name} & varargs)
end function

constant IupSetAttributes_ = define_c_func(lib_, "IupSetAttributes", {C_POINTER, C_STRING}, C_POINTER)
public function IupSetAttributes(atom ih, object str)
	return c_func(IupSetAttributes_, {ih, str})
end function

constant IupGetAttributes_ = define_c_func(lib_, "IupGetAttributes", {C_POINTER}, C_POINTER)
public function IupGetAttributes(atom ih)
	return c_func(IupGetAttributes_, {ih})
end function

constant IupSetAttribute_ = define_c_proc(lib_, "IupSetAttribute", {C_POINTER, C_STRING, C_STRING})
public procedure IupSetAttribute(atom ih, object name, object value)
	c_proc(IupSetAttribute_, {ih, name, value})
end procedure

constant IupSetStrAttribute_ = define_c_proc(lib_, "IupSetStrAttribute", {C_POINTER, C_STRING, C_STRING})
public procedure IupSetStrAttribute(atom ih, object name, object value)
	c_proc(IupSetStrAttribute_, {ih, name, value})
end procedure

public procedure IupSetStrf(atom ih, object name, object format, sequence varargs = {}, sequence vartypes = {})
	c_proc(variadic_("IupSetStrf", {C_POINTER, C_STRING, C_STRING}, 0, varargs, vartypes), {ih, name, format} & varargs)
end procedure

constant IupSetInt_ = define_c_proc(lib_, "IupSetInt", {C_POINTER, C_STRING, C_INT})
public procedure IupSetInt(atom ih, object name, atom value)
	c_proc(IupSetInt_, {ih, name, value})
end procedure

constant IupSetFloat_ = define_c_proc(lib_, "IupSetFloat", {C_POINTER, C_STRING, C_FLOAT})
public procedure IupSetFloat(atom ih, object name, atom value)
	c_proc(IupSetFloat_, {ih, name, value})
end procedure

constant IupSetDouble_ = define_c_proc(lib_, "IupSetDouble", {C_POINTER, C_STRING, C_DOUBLE})
public procedure IupSetDouble(atom ih, object name, atom value)
	c_proc(IupSetDouble_, {ih, name, value})
end procedure

constant IupSetRGB_ = define_c_proc(lib_, "IupSetRGB", {C_POINTER, C_STRING, C_UCHAR, C_UCHAR, C_UCHAR})
public procedure IupSetRGB(atom ih, object name, atom r, atom g, atom b)
	c_proc(IupSetRGB_, {ih, name, r, g, b})
end procedure

constant IupSetRGBA_ = define_c_proc(lib_, "IupSetRGBA", {C_POINTER, C_STRING, C_UCHAR, C_UCHAR, C_UCHAR, C_UCHAR})
public procedure IupSetRGBA(atom ih, object name, atom r, atom g, atom b, atom a)
	c_proc(IupSetRGBA_, {ih, name, r, g, b, a})
end procedure

constant IupGetAttribute_ = define_c_func(lib_, "IupGetAttribute", {C_POINTER, C_STRING}, C_POINTER)
public function IupGetAttribute(atom ih, object name)
	return c_func(IupGetAttribute_, {ih, name})
end function

constant IupGetInt_ = define_c_func(lib_, "IupGetInt", {C_POINTER, C_STRING}, C_INT)
public function IupGetInt(atom ih, object name)
	return c_func(IupGetInt_, {ih, name})
end function

constant IupGetInt2_ = define_c_func(lib_, "IupGetInt2", {C_POINTER, C_STRING}, C_INT)
public function IupGetInt2(atom ih, object name)
	return c_func(IupGetInt2_, {ih, name})
end function

constant IupGetIntInt_ = define_c_func(lib_, "IupGetIntInt", {C_POINTER, C_STRING, C_POINTER, C_POINTER}, C_INT)
public function IupGetIntInt(atom ih, object name, atom i1, atom i2)
	return c_func(IupGetIntInt_, {ih, name, i1, i2})
end function

constant IupGetFloat_ = define_c_func(lib_, "IupGetFloat", {C_POINTER, C_STRING}, C_FLOAT)
public function IupGetFloat(atom ih, object name)
	return c_func(IupGetFloat_, {ih, name})
end function

constant IupGetDouble_ = define_c_func(lib_, "IupGetDouble", {C_POINTER, C_STRING}, C_DOUBLE)
public function IupGetDouble(atom ih, object name)
	return c_func(IupGetDouble_, {ih, name})
end function

constant IupGetRGB_ = define_c_proc(lib_, "IupGetRGB", {C_POINTER, C_STRING, C_POINTER, C_POINTER, C_POINTER})
public procedure IupGetRGB(atom ih, object name, atom r, atom g, atom b)
	c_proc(IupGetRGB_, {ih, name, r, g, b})
end procedure

constant IupGetRGBA_ = define_c_proc(lib_, "IupGetRGBA", {C_POINTER, C_STRING, C_POINTER, C_POINTER, C_POINTER, C_POINTER})
public procedure IupGetRGBA(atom ih, object name, atom r, atom g, atom b, atom a)
	c_proc(IupGetRGBA_, {ih, name, r, g, b, a})
end procedure

constant IupSetAttributeId_ = define_c_proc(lib_, "IupSetAttributeId", {C_POINTER, C_STRING, C_INT, C_STRING})
public procedure IupSetAttributeId(atom ih, object name, atom id, object value)
	c_proc(IupSetAttributeId_, {ih, name, id, value})
end procedure

constant IupSetStrAttributeId_ = define_c_proc(lib_, "IupSetStrAttributeId", {C_POINTER, C_STRING, C_INT, C_STRING})
public procedure IupSetStrAttributeId(atom ih, object name, atom id, object value)
	c_proc(IupSetStrAttributeId_, {ih, name, id, value})
end procedure

public procedure IupSetStrfId(atom ih, object name, atom id, object format, sequence varargs = {}, sequence vartypes = {})
	c_proc(variadic_("IupSetStrfId", {C_POINTER, C_STRING, C_INT, C_STRING}, 0, varargs, vartypes), {ih, name, id, format} & varargs)
end procedure

constant IupSetIntId_ = define_c_proc(lib_, "IupSetIntId", {C_POINTER, C_STRING, C_INT, C_INT})
public procedure IupSetIntId(atom ih, object name, atom id, atom value)
	c_proc(IupSetIntId_, {ih, name, id, value})
end procedure

constant IupSetFloatId_ = define_c_proc(lib_, "IupSetFloatId", {C_POINTER, C_STRING, C_INT, C_FLOAT})
public procedure IupSetFloatId(atom ih, object name, atom id, atom value)
	c_proc(IupSetFloatId_, {ih, name, id, value})
end procedure

constant IupSetDoubleId_ = define_c_proc(lib_, "IupSetDoubleId", {C_POINTER, C_STRING, C_INT, C_DOUBLE})
public procedure IupSetDoubleId(atom ih, object name, atom id, atom value)
	c_proc(IupSetDoubleId_, {ih, name, id, value})
end procedure

constant IupSetRGBId_ = define_c_proc(lib_, "IupSetRGBId", {C_POINTER, C_STRING, C_INT, C_UCHAR, C_UCHAR, C_UCHAR})
public procedure IupSetRGBId(atom ih, object name, atom id, atom r, atom g, atom b)
	c_proc(IupSetRGBId_, {ih, name, id, r, g, b})
end procedure

constant IupGetAttributeId_ = define_c_func(lib_, "IupGetAttributeId", {C_POINTER, C_STRING, C_INT}, C_POINTER)
public function IupGetAttributeId(atom ih, object name, atom id)
	return c_func(IupGetAttributeId_, {ih, name, id})
end function

constant IupGetIntId_ = define_c_func(lib_, "IupGetIntId", {C_POINTER, C_STRING, C_INT}, C_INT)
public function IupGetIntId(atom ih, object name, atom id)
	return c_func(IupGetIntId_, {ih, name, id})
end function

constant IupGetFloatId_ = define_c_func(lib_, "IupGetFloatId", {C_POINTER, C_STRING, C_INT}, C_FLOAT)
public function IupGetFloatId(atom ih, object name, atom id)
	return c_func(IupGetFloatId_, {ih, name, id})
end function

constant IupGetDoubleId_ = define_c_func(lib_, "IupGetDoubleId", {C_POINTER, C_STRING, C_INT}, C_DOUBLE)
public function IupGetDoubleId(atom ih, object name, atom id)
	return c_func(IupGetDoubleId_, {ih, name, id})
end function

constant IupGetRGBId_ = define_c_proc(lib_, "IupGetRGBId", {C_POINTER, C_STRING, C_INT, C_POINTER, C_POINTER, C_POINTER})
public procedure IupGetRGBId(atom ih, object name, atom id, atom r, atom g, atom b)
	c_proc(IupGetRGBId_, {ih, name, id, r, g, b})
end procedure

constant IupSetAttributeId2_ = define_c_proc(lib_, "IupSetAttributeId2", {C_POINTER, C_STRING, C_INT, C_INT, C_STRING})
public procedure IupSetAttributeId2(atom ih, object name, atom lin, atom col, object value)
	c_proc(IupSetAttributeId2_, {ih, name, lin, col, value})
end procedure

constant IupSetStrAttributeId2_ = define_c_proc(lib_, "IupSetStrAttributeId2", {C_POINTER, C_STRING, C_INT, C_INT, C_STRING})
public procedure IupSetStrAttributeId2(atom ih, object name, atom lin, atom col, object value)
	c_proc(IupSetStrAttributeId2_, {ih, name, lin, col, value})
end procedure

public procedure IupSetStrfId2(atom ih, object name, atom lin, atom col, object format, sequence varargs = {}, sequence vartypes = {})
	c_proc(variadic_("IupSetStrfId2", {C_POINTER, C_STRING, C_INT, C_INT, C_STRING}, 0, varargs, vartypes), {ih, name, lin, col, format} & varargs)
end procedure

constant IupSetIntId2_ = define_c_proc(lib_, "IupSetIntId2", {C_POINTER, C_STRING, C_INT, C_INT, C_INT})
public procedure IupSetIntId2(atom ih, object name, atom lin, atom col, atom value)
	c_proc(IupSetIntId2_, {ih, name, lin, col, value})
end procedure

constant IupSetFloatId2_ = define_c_proc(lib_, "IupSetFloatId2", {C_POINTER, C_STRING, C_INT, C_INT, C_FLOAT})
public procedure IupSetFloatId2(atom ih, object name, atom lin, atom col, atom value)
	c_proc(IupSetFloatId2_, {ih, name, lin, col, value})
end procedure

constant IupSetDoubleId2_ = define_c_proc(lib_, "IupSetDoubleId2", {C_POINTER, C_STRING, C_INT, C_INT, C_DOUBLE})
public procedure IupSetDoubleId2(atom ih, object name, atom lin, atom col, atom value)
	c_proc(IupSetDoubleId2_, {ih, name, lin, col, value})
end procedure

constant IupSetRGBId2_ = define_c_proc(lib_, "IupSetRGBId2", {C_POINTER, C_STRING, C_INT, C_INT, C_UCHAR, C_UCHAR, C_UCHAR})
public procedure IupSetRGBId2(atom ih, object name, atom lin, atom col, atom r, atom g, atom b)
	c_proc(IupSetRGBId2_, {ih, name, lin, col, r, g, b})
end procedure

constant IupGetAttributeId2_ = define_c_func(lib_, "IupGetAttributeId2", {C_POINTER, C_STRING, C_INT, C_INT}, C_POINTER)
public function IupGetAttributeId2(atom ih, object name, atom lin, atom col)
	return c_func(IupGetAttributeId2_, {ih, name, lin, col})
end function

constant IupGetIntId2_ = define_c_func(lib_, "IupGetIntId2", {C_POINTER, C_STRING, C_INT, C_INT}, C_INT)
public function IupGetIntId2(atom ih, object name, atom lin, atom col)
	return c_func(IupGetIntId2_, {ih, name, lin, col})
end function

constant IupGetFloatId2_ = define_c_func(lib_, "IupGetFloatId2", {C_POINTER, C_STRING, C_INT, C_INT}, C_FLOAT)
public function IupGetFloatId2(atom ih, object name, atom lin, atom col)
	return c_func(IupGetFloatId2_, {ih, name, lin, col})
end function

constant IupGetDoubleId2_ = define_c_func(lib_, "IupGetDoubleId2", {C_POINTER, C_STRING, C_INT, C_INT}, C_DOUBLE)
public function IupGetDoubleId2(atom ih, object name, atom lin, atom col)
	return c_func(IupGetDoubleId2_, {ih, name, lin, col})
end function

constant IupGetRGBId2_ = define_c_proc(lib_, "IupGetRGBId2", {C_POINTER, C_STRING, C_INT, C_INT, C_POINTER, C_POINTER, C_POINTER})
public procedure IupGetRGBId2(atom ih, object name, atom lin, atom col, atom r, atom g, atom b)
	c_proc(IupGetRGBId2_, {ih, name, lin, col, r, g, b})
end procedure

constant IupSetGlobal_ = define_c_proc(lib_, "IupSetGlobal", {C_STRING, C_STRING})
public procedure IupSetGlobal(object name, object value)
	c_proc(IupSetGlobal_, {name, value})
end procedure

constant IupSetStrGlobal_ = define_c_proc(lib_, "IupSetStrGlobal", {C_STRING, C_STRING})
public procedure IupSetStrGlobal(object name, object value)
	c_proc(IupSetStrGlobal_, {name, value})
end procedure

constant IupGetGlobal_ = define_c_func(lib_, "IupGetGlobal", {C_STRING}, C_POINTER)
public function IupGetGlobal(object name)
	return c_func(IupGetGlobal_, {name})
end function

constant IupSetFocus_ = define_c_func(lib_, "IupSetFocus", {C_POINTER}, C_POINTER)
public function IupSetFocus(atom ih)
	return c_func(IupSetFocus_, {ih})
end function

constant IupGetFocus_ = define_c_func(lib_, "IupGetFocus", {}, C_POINTER)
public function IupGetFocus()
	return c_func(IupGetFocus_, {})
end function

constant IupPreviousField_ = define_c_func(lib_, "IupPreviousField", {C_POINTER}, C_POINTER)
public function IupPreviousField(atom ih)
	return c_func(IupPreviousField_, {ih})
end function

constant IupNextField_ = define_c_func(lib_, "IupNextField", {C_POINTER}, C_POINTER)
public function IupNextField(atom ih)
	return c_func(IupNextField_, {ih})
end function

constant IupGetCallback_ = define_c_func(lib_, "IupGetCallback", {C_POINTER, C_STRING}, C_POINTER)
public function IupGetCallback(atom ih, object name)
	return c_func(IupGetCallback_, {ih, name})
end function

constant IupSetCallback_ = define_c_func(lib_, "IupSetCallback", {C_POINTER, C_STRING, C_POINTER}, C_POINTER)
public function IupSetCallback(atom ih, object name, atom func)
	return c_func(IupSetCallback_, {ih, name, func})
end function

public function IupSetCallbacks(atom ih, object name, atom func, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupSetCallbacks", {C_POINTER, C_STRING, C_POINTER}, C_POINTER, varargs, vartypes), {ih, name, func} & varargs)
end function

constant IupGetFunction_ = define_c_func(lib_, "IupGetFunction", {C_STRING}, C_POINTER)
public function IupGetFunction(object name)
	return c_func(IupGetFunction_, {name})
end function

constant IupSetFunction_ = define_c_func(lib_, "IupSetFunction", {C_STRING, C_POINTER}, C_POINTER)
public function IupSetFunction(object name, atom func)
	return c_func(IupSetFunction_, {name, func})
end function

constant IupGetHandle_ = define_c_func(lib_, "IupGetHandle", {C_STRING}, C_POINTER)
public function IupGetHandle(object name)
	return c_func(IupGetHandle_, {name})
end function

constant IupSetHandle_ = define_c_func(lib_, "IupSetHandle", {C_STRING, C_POINTER}, C_POINTER)
public function IupSetHandle(object name, atom ih)
	return c_func(IupSetHandle_, {name, ih})
end function

constant IupGetAllNames_ = define_c_func(lib_, "IupGetAllNames", {C_POINTER, C_INT}, C_INT)
public function IupGetAllNames(atom names, atom n)
	return c_func(IupGetAllNames_, {names, n})
end function

constant IupGetAllDialogs_ = define_c_func(lib_, "IupGetAllDialogs", {C_POINTER, C_INT}, C_INT)
public function IupGetAllDialogs(atom names, atom n)
	return c_func(IupGetAllDialogs_, {names, n})
end function

constant IupGetName_ = define_c_func(lib_, "IupGetName", {C_POINTER}, C_POINTER)
public function IupGetName(atom ih)
	return c_func(IupGetName_, {ih})
end function

constant IupSetAttributeHandle_ = define_c_proc(lib_, "IupSetAttributeHandle", {C_POINTER, C_STRING, C_POINTER})
public procedure IupSetAttributeHandle(atom ih, object name, atom ih_named)
	c_proc(IupSetAttributeHandle_, {ih, name, ih_named})
end procedure

constant IupGetAttributeHandle_ = define_c_func(lib_, "IupGetAttributeHandle", {C_POINTER, C_STRING}, C_POINTER)
public function IupGetAttributeHandle(atom ih, object name)
	return c_func(IupGetAttributeHandle_, {ih, name})
end function

constant IupSetAttributeHandleId_ = define_c_proc(lib_, "IupSetAttributeHandleId", {C_POINTER, C_STRING, C_INT, C_POINTER})
public procedure IupSetAttributeHandleId(atom ih, object name, atom id, atom ih_named)
	c_proc(IupSetAttributeHandleId_, {ih, name, id, ih_named})
end procedure

constant IupGetAttributeHandleId_ = define_c_func(lib_, "IupGetAttributeHandleId", {C_POINTER, C_STRING, C_INT}, C_POINTER)
public function IupGetAttributeHandleId(atom ih, object name, atom id)
	return c_func(IupGetAttributeHandleId_, {ih, name, id})
end function

constant IupSetAttributeHandleId2_ = define_c_proc(lib_, "IupSetAttributeHandleId2", {C_POINTER, C_STRING, C_INT, C_INT, C_POINTER})
public procedure IupSetAttributeHandleId2(atom ih, object name, atom lin, atom col, atom ih_named)
	c_proc(IupSetAttributeHandleId2_, {ih, name, lin, col, ih_named})
end procedure

constant IupGetAttributeHandleId2_ = define_c_func(lib_, "IupGetAttributeHandleId2", {C_POINTER, C_STRING, C_INT, C_INT}, C_POINTER)
public function IupGetAttributeHandleId2(atom ih, object name, atom lin, atom col)
	return c_func(IupGetAttributeHandleId2_, {ih, name, lin, col})
end function

constant IupGetClassName_ = define_c_func(lib_, "IupGetClassName", {C_POINTER}, C_POINTER)
public function IupGetClassName(atom ih)
	return c_func(IupGetClassName_, {ih})
end function

constant IupGetClassType_ = define_c_func(lib_, "IupGetClassType", {C_POINTER}, C_POINTER)
public function IupGetClassType(atom ih)
	return c_func(IupGetClassType_, {ih})
end function

constant IupGetAllClasses_ = define_c_func(lib_, "IupGetAllClasses", {C_POINTER, C_INT}, C_INT)
public function IupGetAllClasses(atom names, atom n)
	return c_func(IupGetAllClasses_, {names, n})
end function

constant IupGetClassAttributes_ = define_c_func(lib_, "IupGetClassAttributes", {C_STRING, C_POINTER, C_INT}, C_INT)
public function IupGetClassAttributes(object classname, atom names, atom n)
	return c_func(IupGetClassAttributes_, {classname, names, n})
end function

constant IupGetClassCallbacks_ = define_c_func(lib_, "IupGetClassCallbacks", {C_STRING, C_POINTER, C_INT}, C_INT)
public function IupGetClassCallbacks(object classname, atom names, atom n)
	return c_func(IupGetClassCallbacks_, {classname, names, n})
end function

constant IupGetClassAttributeInfo_ = define_c_func(lib_, "IupGetClassAttributeInfo", {C_STRING, C_STRING, C_POINTER, C_POINTER, C_POINTER}, C_INT)
public function IupGetClassAttributeInfo(object classname, object name, atom default_value, atom system_default, atom flags)
	return c_func(IupGetClassAttributeInfo_, {classname, name, default_value, system_default, flags})
end function

constant IupGetClassCallbackFormat_ = define_c_func(lib_, "IupGetClassCallbackFormat", {C_STRING, C_STRING}, C_POINTER)
public function IupGetClassCallbackFormat(object classname, object name)
	return c_func(IupGetClassCallbackFormat_, {classname, name})
end function

constant IupGetClassInfo_ = define_c_func(lib_, "IupGetClassInfo", {C_STRING, C_POINTER, C_POINTER, C_POINTER, C_POINTER, C_POINTER}, C_INT)
public function IupGetClassInfo(object classname, atom parent, atom native_type, atom child_type, atom is_interactive, atom has_attrib_id)
	return c_func(IupGetClassInfo_, {classname, parent, native_type, child_type, is_interactive, has_attrib_id})
end function

constant IupGetClassConstructor_ = define_c_func(lib_, "IupGetClassConstructor", {C_STRING, C_POINTER, C_POINTER}, C_INT)
public function IupGetClassConstructor(object classname, atom format, atom format_attr)
	return c_func(IupGetClassConstructor_, {classname, format, format_attr})
end function

constant IupGetAllGlobals_ = define_c_func(lib_, "IupGetAllGlobals", {C_POINTER, C_INT}, C_INT)
public function IupGetAllGlobals(atom names, atom n)
	return c_func(IupGetAllGlobals_, {names, n})
end function

constant IupGetGlobalInfo_ = define_c_func(lib_, "IupGetGlobalInfo", {C_STRING, C_POINTER, C_POINTER}, C_INT)
public function IupGetGlobalInfo(object name, atom flags, atom drivers)
	return c_func(IupGetGlobalInfo_, {name, flags, drivers})
end function

constant IupGetAllFunctions_ = define_c_func(lib_, "IupGetAllFunctions", {C_POINTER, C_INT}, C_INT)
public function IupGetAllFunctions(atom names, atom n)
	return c_func(IupGetAllFunctions_, {names, n})
end function

constant IupSaveClassAttributes_ = define_c_proc(lib_, "IupSaveClassAttributes", {C_POINTER})
public procedure IupSaveClassAttributes(atom ih)
	c_proc(IupSaveClassAttributes_, {ih})
end procedure

constant IupCopyClassAttributes_ = define_c_proc(lib_, "IupCopyClassAttributes", {C_POINTER, C_POINTER})
public procedure IupCopyClassAttributes(atom src_ih, atom dst_ih)
	c_proc(IupCopyClassAttributes_, {src_ih, dst_ih})
end procedure

constant IupSetClassDefaultAttribute_ = define_c_proc(lib_, "IupSetClassDefaultAttribute", {C_STRING, C_STRING, C_STRING})
public procedure IupSetClassDefaultAttribute(object classname, object name, object value)
	c_proc(IupSetClassDefaultAttribute_, {classname, name, value})
end procedure

constant IupClassMatch_ = define_c_func(lib_, "IupClassMatch", {C_POINTER, C_STRING}, C_INT)
public function IupClassMatch(atom ih, object classname)
	return c_func(IupClassMatch_, {ih, classname})
end function

constant IupCreate_ = define_c_func(lib_, "IupCreate", {C_STRING}, C_POINTER)
public function IupCreate(object classname)
	return c_func(IupCreate_, {classname})
end function

constant IupCreatev_ = define_c_func(lib_, "IupCreatev", {C_STRING, C_POINTER}, C_POINTER)
public function IupCreatev(object classname, atom params)
	return c_func(IupCreatev_, {classname, params})
end function

public function IupCreatep(object classname, atom first, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupCreatep", {C_STRING, C_POINTER}, C_POINTER, varargs, vartypes), {classname, first} & varargs)
end function

constant IupFill_ = define_c_func(lib_, "IupFill", {}, C_POINTER)
public function IupFill()
	return c_func(IupFill_, {})
end function

constant IupSpace_ = define_c_func(lib_, "IupSpace", {}, C_POINTER)
public function IupSpace()
	return c_func(IupSpace_, {})
end function

constant IupRadio_ = define_c_func(lib_, "IupRadio", {C_POINTER}, C_POINTER)
public function IupRadio(atom child)
	return c_func(IupRadio_, {child})
end function

public function IupVbox(atom child, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupVbox", {C_POINTER}, C_POINTER, varargs, vartypes), {child} & varargs)
end function

constant IupVboxv_ = define_c_func(lib_, "IupVboxv", {C_POINTER}, C_POINTER)
public function IupVboxv(atom children)
	return c_func(IupVboxv_, {children})
end function

public function IupZbox(atom child, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupZbox", {C_POINTER}, C_POINTER, varargs, vartypes), {child} & varargs)
end function

constant IupZboxv_ = define_c_func(lib_, "IupZboxv", {C_POINTER}, C_POINTER)
public function IupZboxv(atom children)
	return c_func(IupZboxv_, {children})
end function

public function IupHbox(atom child, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupHbox", {C_POINTER}, C_POINTER, varargs, vartypes), {child} & varargs)
end function

constant IupHboxv_ = define_c_func(lib_, "IupHboxv", {C_POINTER}, C_POINTER)
public function IupHboxv(atom children)
	return c_func(IupHboxv_, {children})
end function

public function IupNormalizer(atom ih_first, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupNormalizer", {C_POINTER}, C_POINTER, varargs, vartypes), {ih_first} & varargs)
end function

constant IupNormalizerv_ = define_c_func(lib_, "IupNormalizerv", {C_POINTER}, C_POINTER)
public function IupNormalizerv(atom ih_list)
	return c_func(IupNormalizerv_, {ih_list})
end function

public function IupCbox(atom child, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupCbox", {C_POINTER}, C_POINTER, varargs, vartypes), {child} & varargs)
end function

constant IupCboxv_ = define_c_func(lib_, "IupCboxv", {C_POINTER}, C_POINTER)
public function IupCboxv(atom children)
	return c_func(IupCboxv_, {children})
end function

constant IupSbox_ = define_c_func(lib_, "IupSbox", {C_POINTER}, C_POINTER)
public function IupSbox(atom child)
	return c_func(IupSbox_, {child})
end function

constant IupSplit_ = define_c_func(lib_, "IupSplit", {C_POINTER, C_POINTER}, C_POINTER)
public function IupSplit(atom child1, atom child2)
	return c_func(IupSplit_, {child1, child2})
end function

constant IupScrollBox_ = define_c_func(lib_, "IupScrollBox", {C_POINTER}, C_POINTER)
public function IupScrollBox(atom child)
	return c_func(IupScrollBox_, {child})
end function

public function IupGridBox(atom child, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupGridBox", {C_POINTER}, C_POINTER, varargs, vartypes), {child} & varargs)
end function

constant IupGridBoxv_ = define_c_func(lib_, "IupGridBoxv", {C_POINTER}, C_POINTER)
public function IupGridBoxv(atom children)
	return c_func(IupGridBoxv_, {children})
end function

public function IupMultiBox(atom child, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupMultiBox", {C_POINTER}, C_POINTER, varargs, vartypes), {child} & varargs)
end function

constant IupMultiBoxv_ = define_c_func(lib_, "IupMultiBoxv", {C_POINTER}, C_POINTER)
public function IupMultiBoxv(atom children)
	return c_func(IupMultiBoxv_, {children})
end function

constant IupExpander_ = define_c_func(lib_, "IupExpander", {C_POINTER}, C_POINTER)
public function IupExpander(atom child)
	return c_func(IupExpander_, {child})
end function

constant IupDetachBox_ = define_c_func(lib_, "IupDetachBox", {C_POINTER}, C_POINTER)
public function IupDetachBox(atom child)
	return c_func(IupDetachBox_, {child})
end function

constant IupBackgroundBox_ = define_c_func(lib_, "IupBackgroundBox", {C_POINTER}, C_POINTER)
public function IupBackgroundBox(atom child)
	return c_func(IupBackgroundBox_, {child})
end function

constant IupFrame_ = define_c_func(lib_, "IupFrame", {C_POINTER}, C_POINTER)
public function IupFrame(atom child)
	return c_func(IupFrame_, {child})
end function

constant IupDialog_ = define_c_func(lib_, "IupDialog", {C_POINTER}, C_POINTER)
public function IupDialog(atom child)
	return c_func(IupDialog_, {child})
end function

constant IupPopover_ = define_c_func(lib_, "IupPopover", {C_POINTER}, C_POINTER)
public function IupPopover(atom child)
	return c_func(IupPopover_, {child})
end function

constant IupImage_ = define_c_func(lib_, "IupImage", {C_INT, C_INT, C_STRING}, C_POINTER)
public function IupImage(atom width, atom height, object pixels)
	return c_func(IupImage_, {width, height, pixels})
end function

constant IupImageRGB_ = define_c_func(lib_, "IupImageRGB", {C_INT, C_INT, C_STRING}, C_POINTER)
public function IupImageRGB(atom width, atom height, object pixels)
	return c_func(IupImageRGB_, {width, height, pixels})
end function

constant IupImageRGBA_ = define_c_func(lib_, "IupImageRGBA", {C_INT, C_INT, C_STRING}, C_POINTER)
public function IupImageRGBA(atom width, atom height, object pixels)
	return c_func(IupImageRGBA_, {width, height, pixels})
end function

constant IupImageFromNative_ = define_c_func(lib_, "IupImageFromNative", {C_POINTER}, C_POINTER)
public function IupImageFromNative(atom handle)
	return c_func(IupImageFromNative_, {handle})
end function

constant IupMenuItem_ = define_c_func(lib_, "IupMenuItem", {C_STRING}, C_POINTER)
public function IupMenuItem(object title)
	return c_func(IupMenuItem_, {title})
end function

constant IupSubmenu_ = define_c_func(lib_, "IupSubmenu", {C_STRING, C_POINTER}, C_POINTER)
public function IupSubmenu(object title, atom child)
	return c_func(IupSubmenu_, {title, child})
end function

constant IupMenuSeparator_ = define_c_func(lib_, "IupMenuSeparator", {}, C_POINTER)
public function IupMenuSeparator()
	return c_func(IupMenuSeparator_, {})
end function

public function IupMenu(atom child, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupMenu", {C_POINTER}, C_POINTER, varargs, vartypes), {child} & varargs)
end function

constant IupMenuv_ = define_c_func(lib_, "IupMenuv", {C_POINTER}, C_POINTER)
public function IupMenuv(atom children)
	return c_func(IupMenuv_, {children})
end function

constant IupButton_ = define_c_func(lib_, "IupButton", {C_STRING}, C_POINTER)
public function IupButton(object title)
	return c_func(IupButton_, {title})
end function

constant IupSeparator_ = define_c_func(lib_, "IupSeparator", {}, C_POINTER)
public function IupSeparator()
	return c_func(IupSeparator_, {})
end function

constant IupCanvas_ = define_c_func(lib_, "IupCanvas", {}, C_POINTER)
public function IupCanvas()
	return c_func(IupCanvas_, {})
end function

constant IupUser_ = define_c_func(lib_, "IupUser", {}, C_POINTER)
public function IupUser()
	return c_func(IupUser_, {})
end function

constant IupThread_ = define_c_func(lib_, "IupThread", {}, C_POINTER)
public function IupThread()
	return c_func(IupThread_, {})
end function

constant IupLabel_ = define_c_func(lib_, "IupLabel", {C_STRING}, C_POINTER)
public function IupLabel(object title)
	return c_func(IupLabel_, {title})
end function

constant IupList_ = define_c_func(lib_, "IupList", {}, C_POINTER)
public function IupList()
	return c_func(IupList_, {})
end function

constant IupText_ = define_c_func(lib_, "IupText", {}, C_POINTER)
public function IupText()
	return c_func(IupText_, {})
end function

constant IupMultiLine_ = define_c_func(lib_, "IupMultiLine", {}, C_POINTER)
public function IupMultiLine()
	return c_func(IupMultiLine_, {})
end function

constant IupToggle_ = define_c_func(lib_, "IupToggle", {C_STRING}, C_POINTER)
public function IupToggle(object title)
	return c_func(IupToggle_, {title})
end function

constant IupTimer_ = define_c_func(lib_, "IupTimer", {}, C_POINTER)
public function IupTimer()
	return c_func(IupTimer_, {})
end function

constant IupTray_ = define_c_func(lib_, "IupTray", {}, C_POINTER)
public function IupTray()
	return c_func(IupTray_, {})
end function

constant IupNotify_ = define_c_func(lib_, "IupNotify", {}, C_POINTER)
public function IupNotify()
	return c_func(IupNotify_, {})
end function

constant IupLocation_ = define_c_func(lib_, "IupLocation", {}, C_POINTER)
public function IupLocation()
	return c_func(IupLocation_, {})
end function

constant IupSensor_ = define_c_func(lib_, "IupSensor", {}, C_POINTER)
public function IupSensor()
	return c_func(IupSensor_, {})
end function

constant IupSecret_ = define_c_func(lib_, "IupSecret", {}, C_POINTER)
public function IupSecret()
	return c_func(IupSecret_, {})
end function

constant IupClipboard_ = define_c_func(lib_, "IupClipboard", {}, C_POINTER)
public function IupClipboard()
	return c_func(IupClipboard_, {})
end function

constant IupProgressBar_ = define_c_func(lib_, "IupProgressBar", {}, C_POINTER)
public function IupProgressBar()
	return c_func(IupProgressBar_, {})
end function

constant IupVal_ = define_c_func(lib_, "IupVal", {C_STRING}, C_POINTER)
public function IupVal(object type_)
	return c_func(IupVal_, {type_})
end function

constant IupScrollbar_ = define_c_func(lib_, "IupScrollbar", {C_STRING}, C_POINTER)
public function IupScrollbar(object type_)
	return c_func(IupScrollbar_, {type_})
end function

public function IupTabs(atom child, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupTabs", {C_POINTER}, C_POINTER, varargs, vartypes), {child} & varargs)
end function

constant IupTabsv_ = define_c_func(lib_, "IupTabsv", {C_POINTER}, C_POINTER)
public function IupTabsv(atom children)
	return c_func(IupTabsv_, {children})
end function

constant IupTree_ = define_c_func(lib_, "IupTree", {}, C_POINTER)
public function IupTree()
	return c_func(IupTree_, {})
end function

constant IupTable_ = define_c_func(lib_, "IupTable", {}, C_POINTER)
public function IupTable()
	return c_func(IupTable_, {})
end function

constant IupLink_ = define_c_func(lib_, "IupLink", {C_STRING, C_STRING}, C_POINTER)
public function IupLink(object url, object title)
	return c_func(IupLink_, {url, title})
end function

constant IupAnimatedLabel_ = define_c_func(lib_, "IupAnimatedLabel", {C_POINTER}, C_POINTER)
public function IupAnimatedLabel(atom animation)
	return c_func(IupAnimatedLabel_, {animation})
end function

constant IupDatePick_ = define_c_func(lib_, "IupDatePick", {}, C_POINTER)
public function IupDatePick()
	return c_func(IupDatePick_, {})
end function

constant IupCalendar_ = define_c_func(lib_, "IupCalendar", {}, C_POINTER)
public function IupCalendar()
	return c_func(IupCalendar_, {})
end function

constant IupColorbar_ = define_c_func(lib_, "IupColorbar", {}, C_POINTER)
public function IupColorbar()
	return c_func(IupColorbar_, {})
end function

constant IupDial_ = define_c_func(lib_, "IupDial", {C_STRING}, C_POINTER)
public function IupDial(object type_)
	return c_func(IupDial_, {type_})
end function

constant IupTerminal_ = define_c_func(lib_, "IupTerminal", {}, C_POINTER)
public function IupTerminal()
	return c_func(IupTerminal_, {})
end function

constant IupColorBrowser_ = define_c_func(lib_, "IupColorBrowser", {}, C_POINTER)
public function IupColorBrowser()
	return c_func(IupColorBrowser_, {})
end function

constant IupSpin_ = define_c_func(lib_, "IupSpin", {}, C_POINTER)
public function IupSpin()
	return c_func(IupSpin_, {})
end function

constant IupSpinbox_ = define_c_func(lib_, "IupSpinbox", {C_POINTER}, C_POINTER)
public function IupSpinbox(atom child)
	return c_func(IupSpinbox_, {child})
end function

constant IupStringCompare_ = define_c_func(lib_, "IupStringCompare", {C_STRING, C_STRING, C_INT, C_INT}, C_INT)
public function IupStringCompare(object str1, object str2, atom casesensitive, atom lexicographic)
	return c_func(IupStringCompare_, {str1, str2, casesensitive, lexicographic})
end function

constant IupTextConvertLinColToPos_ = define_c_proc(lib_, "IupTextConvertLinColToPos", {C_POINTER, C_INT, C_INT, C_POINTER})
public procedure IupTextConvertLinColToPos(atom ih, atom lin, atom col, atom pos)
	c_proc(IupTextConvertLinColToPos_, {ih, lin, col, pos})
end procedure

constant IupTextConvertPosToLinCol_ = define_c_proc(lib_, "IupTextConvertPosToLinCol", {C_POINTER, C_INT, C_POINTER, C_POINTER})
public procedure IupTextConvertPosToLinCol(atom ih, atom pos, atom lin, atom col)
	c_proc(IupTextConvertPosToLinCol_, {ih, pos, lin, col})
end procedure

constant IupConvertXYToPos_ = define_c_func(lib_, "IupConvertXYToPos", {C_POINTER, C_INT, C_INT}, C_INT)
public function IupConvertXYToPos(atom ih, atom x, atom y)
	return c_func(IupConvertXYToPos_, {ih, x, y})
end function

constant IupStoreGlobal_ = define_c_proc(lib_, "IupStoreGlobal", {C_STRING, C_STRING})
public procedure IupStoreGlobal(object name, object value)
	c_proc(IupStoreGlobal_, {name, value})
end procedure

constant IupStoreAttribute_ = define_c_proc(lib_, "IupStoreAttribute", {C_POINTER, C_STRING, C_STRING})
public procedure IupStoreAttribute(atom ih, object name, object value)
	c_proc(IupStoreAttribute_, {ih, name, value})
end procedure

public procedure IupSetfAttribute(atom ih, object name, object format, sequence varargs = {}, sequence vartypes = {})
	c_proc(variadic_("IupSetfAttribute", {C_POINTER, C_STRING, C_STRING}, 0, varargs, vartypes), {ih, name, format} & varargs)
end procedure

public procedure IupSetfAttributeId(atom ih, object name, atom id, object f, sequence varargs = {}, sequence vartypes = {})
	c_proc(variadic_("IupSetfAttributeId", {C_POINTER, C_STRING, C_INT, C_STRING}, 0, varargs, vartypes), {ih, name, id, f} & varargs)
end procedure

public procedure IupSetfAttributeId2(atom ih, object name, atom lin, atom col, object format, sequence varargs = {}, sequence vartypes = {})
	c_proc(variadic_("IupSetfAttributeId2", {C_POINTER, C_STRING, C_INT, C_INT, C_STRING}, 0, varargs, vartypes), {ih, name, lin, col, format} & varargs)
end procedure

constant IupTreeSetUserId_ = define_c_func(lib_, "IupTreeSetUserId", {C_POINTER, C_INT, C_POINTER}, C_INT)
public function IupTreeSetUserId(atom ih, atom id, atom userid)
	return c_func(IupTreeSetUserId_, {ih, id, userid})
end function

constant IupTreeGetUserId_ = define_c_func(lib_, "IupTreeGetUserId", {C_POINTER, C_INT}, C_POINTER)
public function IupTreeGetUserId(atom ih, atom id)
	return c_func(IupTreeGetUserId_, {ih, id})
end function

constant IupTreeGetId_ = define_c_func(lib_, "IupTreeGetId", {C_POINTER, C_POINTER}, C_INT)
public function IupTreeGetId(atom ih, atom userid)
	return c_func(IupTreeGetId_, {ih, userid})
end function

constant IupTreeSetAttributeHandle_ = define_c_proc(lib_, "IupTreeSetAttributeHandle", {C_POINTER, C_STRING, C_INT, C_POINTER})
public procedure IupTreeSetAttributeHandle(atom ih, object name, atom id, atom ih_named)
	c_proc(IupTreeSetAttributeHandle_, {ih, name, id, ih_named})
end procedure

constant IupImageGetHandle_ = define_c_func(lib_, "IupImageGetHandle", {C_STRING}, C_POINTER)
public function IupImageGetHandle(object name)
	return c_func(IupImageGetHandle_, {name})
end function

constant IupImageSave_ = define_c_func(lib_, "IupImageSave", {C_POINTER, C_STRING, C_STRING}, C_INT)
public function IupImageSave(atom ih, object filename, object format)
	return c_func(IupImageSave_, {ih, filename, format})
end function

constant IupImageSaveToBuffer_ = define_c_func(lib_, "IupImageSaveToBuffer", {C_POINTER, C_STRING, C_POINTER}, C_POINTER)
public function IupImageSaveToBuffer(atom ih, object format, atom size)
	return c_func(IupImageSaveToBuffer_, {ih, format, size})
end function

constant IupImageFromBuffer_ = define_c_func(lib_, "IupImageFromBuffer", {C_STRING, C_INT}, C_POINTER)
public function IupImageFromBuffer(object data, atom size)
	return c_func(IupImageFromBuffer_, {data, size})
end function

constant IupFileDlg_ = define_c_func(lib_, "IupFileDlg", {}, C_POINTER)
public function IupFileDlg()
	return c_func(IupFileDlg_, {})
end function

constant IupMessageDlg_ = define_c_func(lib_, "IupMessageDlg", {}, C_POINTER)
public function IupMessageDlg()
	return c_func(IupMessageDlg_, {})
end function

constant IupColorDlg_ = define_c_func(lib_, "IupColorDlg", {}, C_POINTER)
public function IupColorDlg()
	return c_func(IupColorDlg_, {})
end function

constant IupFontDlg_ = define_c_func(lib_, "IupFontDlg", {}, C_POINTER)
public function IupFontDlg()
	return c_func(IupFontDlg_, {})
end function

constant IupPrintDlg_ = define_c_func(lib_, "IupPrintDlg", {}, C_POINTER)
public function IupPrintDlg()
	return c_func(IupPrintDlg_, {})
end function

constant IupShareDlg_ = define_c_func(lib_, "IupShareDlg", {}, C_POINTER)
public function IupShareDlg()
	return c_func(IupShareDlg_, {})
end function

constant IupProgressDlg_ = define_c_func(lib_, "IupProgressDlg", {}, C_POINTER)
public function IupProgressDlg()
	return c_func(IupProgressDlg_, {})
end function

constant IupGetFile_ = define_c_func(lib_, "IupGetFile", {C_POINTER}, C_INT)
public function IupGetFile(atom arq)
	return c_func(IupGetFile_, {arq})
end function

constant IupMessage_ = define_c_proc(lib_, "IupMessage", {C_STRING, C_STRING})
public procedure IupMessage(object title, object msg)
	c_proc(IupMessage_, {title, msg})
end procedure

public procedure IupMessagef(object title, object format, sequence varargs = {}, sequence vartypes = {})
	c_proc(variadic_("IupMessagef", {C_STRING, C_STRING}, 0, varargs, vartypes), {title, format} & varargs)
end procedure

constant IupMessageError_ = define_c_proc(lib_, "IupMessageError", {C_POINTER, C_STRING})
public procedure IupMessageError(atom parent, object message)
	c_proc(IupMessageError_, {parent, message})
end procedure

constant IupMessageAlarm_ = define_c_func(lib_, "IupMessageAlarm", {C_POINTER, C_STRING, C_STRING, C_STRING}, C_INT)
public function IupMessageAlarm(atom parent, object title, object message, object buttons)
	return c_func(IupMessageAlarm_, {parent, title, message, buttons})
end function

constant IupAlarm_ = define_c_func(lib_, "IupAlarm", {C_STRING, C_STRING, C_STRING, C_STRING, C_STRING}, C_INT)
public function IupAlarm(object title, object msg, object b1, object b2, object b3)
	return c_func(IupAlarm_, {title, msg, b1, b2, b3})
end function

constant IupListDialog_ = define_c_func(lib_, "IupListDialog", {C_INT, C_STRING, C_INT, C_POINTER, C_INT, C_INT, C_INT, C_POINTER}, C_INT)
public function IupListDialog(atom type_, object title, atom size, atom list, atom op, atom max_col, atom max_lin, atom marks)
	return c_func(IupListDialog_, {type_, title, size, list, op, max_col, max_lin, marks})
end function

constant IupGetText_ = define_c_func(lib_, "IupGetText", {C_STRING, C_POINTER, C_INT}, C_INT)
public function IupGetText(object title, atom text, atom maxsize)
	return c_func(IupGetText_, {title, text, maxsize})
end function

constant IupGetColor_ = define_c_func(lib_, "IupGetColor", {C_INT, C_INT, C_POINTER, C_POINTER, C_POINTER}, C_INT)
public function IupGetColor(atom x, atom y, atom r, atom g, atom b)
	return c_func(IupGetColor_, {x, y, r, g, b})
end function

public function IupGetParam(object title, atom action, atom user_data, object format, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupGetParam", {C_STRING, C_POINTER, C_POINTER, C_STRING}, C_INT, varargs, vartypes), {title, action, user_data, format} & varargs)
end function

constant IupGetParamv_ = define_c_func(lib_, "IupGetParamv", {C_STRING, C_POINTER, C_POINTER, C_STRING, C_INT, C_INT, C_POINTER}, C_INT)
public function IupGetParamv(object title, atom action, atom user_data, object format, atom param_count, atom param_extra, atom param_data)
	return c_func(IupGetParamv_, {title, action, user_data, format, param_count, param_extra, param_data})
end function

constant IupParam_ = define_c_func(lib_, "IupParam", {C_STRING}, C_POINTER)
public function IupParam(object format)
	return c_func(IupParam_, {format})
end function

public function IupParamBox(atom param, sequence varargs = {}, sequence vartypes = {})
	return c_func(variadic_("IupParamBox", {C_POINTER}, C_POINTER, varargs, vartypes), {param} & varargs)
end function

constant IupParamBoxv_ = define_c_func(lib_, "IupParamBoxv", {C_POINTER}, C_POINTER)
public function IupParamBoxv(atom param_array)
	return c_func(IupParamBoxv_, {param_array})
end function

constant IupElementPropertiesDialog_ = define_c_func(lib_, "IupElementPropertiesDialog", {C_POINTER, C_POINTER}, C_POINTER)
public function IupElementPropertiesDialog(atom parent, atom elem)
	return c_func(IupElementPropertiesDialog_, {parent, elem})
end function

constant IupGlobalsDialog_ = define_c_func(lib_, "IupGlobalsDialog", {}, C_POINTER)
public function IupGlobalsDialog()
	return c_func(IupGlobalsDialog_, {})
end function

constant IupClassInfoDialog_ = define_c_func(lib_, "IupClassInfoDialog", {C_POINTER}, C_POINTER)
public function IupClassInfoDialog(atom parent)
	return c_func(IupClassInfoDialog_, {parent})
end function

-- Not bound:
--   isxkey: not a constant expression: iup_isXkey
