--****
-- # Names of colors and screen settings
--
-- The names that [`std/graphics.e`](graphics.md), [`std/console.e`](console.md) and
-- [`std/image.e`](image.md) use. Each of them includes this file, so you do not have to.
--****
-- ## Errors of bitmap files
--
-- [`read_bitmap`] and [`save_bitmap`] return these.

namespace graphcst

public enum
	--** it worked
	BMP_SUCCESS,
	--** the file cannot be opened
	BMP_OPEN_FAILED,
	--** the end of the file is missing
	BMP_UNEXPECTED_EOF,
	--** it is not a bitmap, or one with more than 256 colors or compressed
	BMP_UNSUPPORTED_FORMAT,
	--** what should be saved is not a picture
	BMP_INVALID_MODE,
	--** the file cannot be written
	BMP_WRITE_FAILED,
	$

--****
-- ## Places in the screen settings
--
-- These are the places in what [`video_config`] returns.

public enum
	--** always 1: there are colors
	VC_COLOR,
	--** always 3
	VC_MODE,
	--** rows. On Windows also those that one can scroll back to, often 9001
	VC_LINES,
	--** columns. On Windows also those outside the window, if it can scroll to the side
	VC_COLUMNS,
	--** always 0
	VC_XPIXELS,
	--** always 0
	VC_YPIXELS,
	--** 32 on Windows, 16 on Linux and macOS. There are 16 colors on all of them
	VC_NCOLORS,
	--** always 1
	VC_PAGES,
	--** rows that one can see. At most 100 on Linux and macOS
	VC_SCRNLINES,
	--** columns that one can see. At most 200 on Linux and macOS
	VC_SCRNCOLS,
	$

--****
-- ## Colors
--
-- For [`text_color`], [`bk_color`] and [`colors_to_attr`]. The terminal decides how they look, and
-- many let the user choose. `WHITE` is a light gray, and the usual color of text. `BROWN` is a dark
-- yellow.

public constant
	BLACK          =  0,
	BLUE           =  1,
	GREEN          =  2,
	CYAN           =  3,
	RED            =  4,
	MAGENTA        =  5,
	BROWN          =  6,
	WHITE          =  7,
	GRAY           =  8,
	BRIGHT_BLUE    =  9,
	BRIGHT_GREEN   = 10,
	BRIGHT_CYAN    = 11,
	BRIGHT_RED     = 12,
	BRIGHT_MAGENTA = 13,
	YELLOW         = 14,
	BRIGHT_WHITE   = 15,
	$

ifdef WINDOWS then
-- **
-- @devdoc@
export sequence true_fgcolor = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9,10,11,12,13,14,15,
                                16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31}
-- **
-- @devdoc@
export sequence true_bgcolor = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9,10,11,12,13,14,15,
                                16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31}
-- 	BLACK          =  0,
-- 	BLUE           =  1,
-- 	GREEN          =  2,
-- 	CYAN           =  3,
-- 	RED            =  4,
-- 	MAGENTA        =  5,
-- 	BROWN          =  6,
-- 	WHITE          =  7,
-- 	GRAY           =  8,
-- 	BRIGHT_BLUE    =  9,
-- 	BRIGHT_GREEN   = 10,
-- 	BRIGHT_CYAN    = 11,
-- 	BRIGHT_RED     = 12,
-- 	BRIGHT_MAGENTA = 13,
-- 	YELLOW         = 14,
-- 	BRIGHT_WHITE   = 15,
elsifdef OSX then
-- **
-- @devdoc@
export sequence true_fgcolor = { 0, 4, 2, 6, 1, 5, 3, 7, 8,12,10,14, 9,13,11,15,
                                16,20,18,22,17,21,19,23,24,28,26,30,25,29,27,31}
-- **
-- @devdoc@
export sequence true_bgcolor = { 0, 4, 2, 6, 1, 5, 3, 7, 8,12,10,14, 9,13,11,15,
                                16,20,18,22,17,21,19,23,24,28,26,30,25,29,27,31}
-- 	BLACK          =  0,
-- 	RED            =  1,
-- 	GREEN          =  2,
-- 	BROWN          =  3,
-- 	BLUE           =  4,
-- 	MAGENTA        =  5,
-- 	CYAN           =  6,
-- 	WHITE          =  7,
-- 	GRAY           =  8,
-- 	BRIGHT_RED     =  9,
-- 	BRIGHT_GREEN   = 10,
-- 	YELLOW         = 11,
-- 	BRIGHT_BLUE    = 12,
-- 	BRIGHT_MAGENTA = 13,
-- 	BRIGHT_CYAN    = 14,
-- 	BRIGHT_WHITE   = 15,
elsifdef UNIX then
-- **
-- @devdoc@
export sequence true_fgcolor = { 0, 4, 2, 6, 1, 5, 3, 7, 8,12,10,14, 9,13,11,15,
                                16,20,18,22,17,21,19,23,24,28,26,30,25,29,27,31}
-- **
-- @devdoc@
export sequence true_bgcolor = { 0, 4, 2, 6, 1, 5, 3, 7, 8,12,10,14, 9,13,11,15,
                                16,20,18,22,17,21,19,23,24,28,26,30,25,29,27,31}
-- 	BLACK          =  0,
-- 	RED            =  1,
-- 	GREEN          =  2,
-- 	BROWN          =  3,
-- 	BLUE           =  4,
-- 	MAGENTA        =  5,
-- 	CYAN           =  6,
-- 	WHITE          =  7,
-- 	GRAY           =  8,
-- 	BRIGHT_RED     =  9,
-- 	BRIGHT_GREEN   = 10,
-- 	YELLOW         = 11,
-- 	BRIGHT_BLUE    = 12,
-- 	BRIGHT_MAGENTA = 13,
-- 	BRIGHT_CYAN    = 14,
-- 	BRIGHT_WHITE   = 15,
end ifdef

--**
-- Has no effect any more. Once, a color plus this made the text blink.
public constant BLINKING = 16

--**
-- How many numbers [`save_text_image`] gives for each character: the character and its attribute.
public constant BYTES_PER_CHAR = 2

--**
-- Tells whether a value is an integer from 0 to 255. [`text_color`] and [`bk_color`] use only 16
-- of them: the names of colors above.
--
-- Example 1:
-- ```
-- ? color(YELLOW)      -- 1
-- ```
public type color(object x)
	if integer(x) and x >= 0 and x <= 255 then
		return 1
	else
		return 0
	end if
end type

--****
-- ## Routines

--**
-- Tells whether a value is a color made of red, green and blue, each from 0 to 63.
--
-- Comments:
-- Nothing in the library uses it. The pictures of [`std/image.e`](image.md) have colors from 0 to 255.
--
-- Example 1:
-- ```
-- ? mixture({63, 0, 20})       -- 1
-- ? mixture({255, 0, 20})      -- 0
-- ```

public type mixture(object s)
	if atom(s) then
		return 0
	end if
	
	if length(s) != 3 then
		return 0
	end if
	
	for i=1 to 3 do
		if not integer(s[i]) then
			return 0
		end if
  		if and_bits(s[i],#FFFFFFC0) then
  			return 0
  		end if
	end for
	return 1
end type

constant
	M_VIDEO_CONFIG   = 13

--**
-- Tells how large the screen is.
--
-- Returns:
-- A list of 10 integers. The `VC_` names above are their places.
--
-- Comments:
-- Ask again when it matters: the user can change the size of the window at any time.
--
-- Example 1:
-- ```
-- sequence screen = video_config()
-- integer rows = screen[VC_SCRNLINES], columns = screen[VC_SCRNCOLS]
-- position(floor(rows / 2), floor(columns / 2) - 2)
-- puts(1, "Hello")
-- ```
--
-- See Also:
-- [`text_rows`], [`position`]

public function video_config()
	return machine_func(M_VIDEO_CONFIG, 0)
end function


--****
-- ## The two lists of console_colors
--
-- These are the places in what [`console_colors`] returns.
public enum
	--** the colors of the text
	FGSET,

	--** the colors behind the text
	BGSET,
	
	$
