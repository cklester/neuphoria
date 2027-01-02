--****
-- # Colors and the cursor
--
-- Colors for the text that you print, and places on the screen to print it. It works with `puts`
-- and `printf`, in the terminal that the program runs in.
--
-- ```
-- include std/graphics.e
--
-- clear_screen()
-- text_color(YELLOW)
-- bk_color(BLUE)
-- position(3, 10)
-- puts(1, " Hello ")
-- text_color(WHITE)
-- bk_color(BLACK)
-- puts(1, "\n")
-- ```
--
-- For a program that uses the whole screen, such as an editor or a menu,
-- [`std/terminal.e`](terminal.md) is better: it has the mouse and any color, and it does not
-- flicker. For pictures and games in a window, see [Using C libraries](../guides/c-libraries.md).
namespace graphics

include std/types.e

public include std/console.e
public include std/graphcst.e

constant
	M_GRAPHICS_MODE  = 5,
	M_WRAP           = 7,
	M_SCROLL         = 8,
	M_SET_T_COLOR    = 9,
	M_SET_B_COLOR    = 10,
	M_GET_POSITION   = 25

--****
-- ## The cursor

--****
-- Built-in: procedure position(integer row, integer column)
--
-- Puts the cursor at a place. The next text that you print starts there.
--
-- Parameters:
-- - `row`: the row, from 1 at the top
-- - `column`: the column, from 1 at the left
--
-- Comments:
-- A column that is not on the screen is an error, and so is a row below 1. Use [`video_config`] to
-- find out how large the screen is.
--
-- On Windows, a row can be as large as the number of lines that the window keeps, often 9001. In a
-- terminal on Linux and macOS, a row below the last one is the last one.
--
-- Example 1:
-- ```
-- position(2, 1)
-- puts(1, "This is on the second row")
-- ```
--
-- See Also:
-- [`get_position`], [`clear_screen`]

--**
-- Returns the place of the cursor: `{row, column}`.
--
-- Comments:
-- On Linux and macOS, this is where the program itself has put it. At the start it is `{1, 1}`, also
-- if the cursor is further down. After [`clear_screen`] or [`position`] it is right.
--
-- Example 1:
-- ```
-- position(3, 5)
-- puts(1, "ab")
-- sequence place = get_position()
-- -- place is {3, 7}
-- ```
--
-- See Also:
-- [`position`]

public function get_position()
	return machine_func(M_GET_POSITION, 0)
end function

--****
-- ## Colors

--**
-- Sets the color of the text that is printed from now on.
--
-- Parameters:
-- - `c`: one of the [names of colors](graphcst.md#colors), such as `YELLOW`
--
-- Comments:
-- The color stays when the program ends. So go back to `WHITE` before that, and to `BLACK` for the
-- background.
--
-- Example 1:
-- ```
-- text_color(BRIGHT_RED)
-- puts(1, "Stop!\n")
-- text_color(WHITE)
-- ```
--
-- See Also:
-- [`bk_color`], [`console_colors`]

public procedure text_color(color c)
-- set the foreground text color to c - text or graphics modes
	c = and_bits(c, 0x1F)
	c = true_fgcolor[c+1]
	machine_proc(M_SET_T_COLOR, c)
end procedure

--**
-- Sets the color behind the text that is printed from now on.
--
-- Parameters:
-- - `c`: one of the [names of colors](graphcst.md#colors), such as `BLUE`
--
-- Comments:
-- To give the whole screen a color, call [`clear_screen`] after this.
--
-- Example 1:
-- ```
-- bk_color(BLUE)
-- clear_screen()
-- ```
--
-- See Also:
-- [`text_color`], [`console_colors`]

public procedure bk_color(color c)
-- set the background color to c - text or graphics modes
	c = and_bits(c, 0x1F)
	c = true_bgcolor[c+1]
	machine_proc(M_SET_B_COLOR, c)
end procedure

--**
-- Changes which colors the names stand for, or only tells it.
--
-- Parameters:
-- - `colorset`: 16 numbers from 0 to 15, for both text and background, or `{text, background}` with
--   16 numbers each. Without it, nothing changes.
--
-- Returns:
-- What was set before: `{text, background}`, each with 16 numbers. `FGSET` and `BGSET` are the places
-- of the two.
--
-- Comments:
-- In each list, the number for a color is at the place of its name plus 1, such as `[RED + 1]`. The
-- numbers themselves are those of the system, and they are not the same on Windows as on Linux and
-- macOS. So do not write them down: take them from the list that this gives.
--
-- If `colorset` has another form, nothing changes, and there is no error.
--
-- Example 1:
-- ```
-- -- from now on, the backgrounds have no bright colors
-- sequence colors = console_colors()
-- for c = GRAY to BRIGHT_WHITE do
--     colors[BGSET][c + 1] = colors[BGSET][c - 8 + 1]
-- end for
-- console_colors(colors)
-- ```
--
-- See Also:
-- [`text_color`], [`bk_color`]

public function console_colors(sequence colorset = {})
	sequence currentset
	
	-- Save the current values 
	currentset = {true_fgcolor[1 .. 16], true_bgcolor[1 .. 16]}
	
	if length(colorset) = 16 then
		-- A single set to be used for both fg and bg.
		colorset = {colorset, colorset}
	end if
	
	-- Check the sanity of the input, do nothing if it's not valid.
	if length(colorset) != 2 then
		return currentset
	end if
	if length(colorset[FGSET]) != 16 then
	   	return currentset
	end if
	if not types:char_test( colorset[FGSET], {{0,15}} ) then
	   	return currentset
	end if
	if length(colorset[BGSET]) != 16 then
	   	return currentset
	end if
	if not types:char_test( colorset[BGSET], {{0,15}} ) then
	   	return currentset
	end if
		
	-- Set text colors
	true_fgcolor[1..16]  = colorset[FGSET]
	true_fgcolor[17..32] = colorset[FGSET] + BLINKING
	
	-- Set background colors.
	true_bgcolor[1..16]  = colorset[BGSET]
	true_bgcolor[17..32] = colorset[BGSET] + BLINKING

	return currentset
end function

--****
-- ## The screen

--**
-- Says what happens to text that is longer than the row.
--
-- Parameters:
-- - `on`: 1, the default, to go on in the next row, or 0 to leave out what does not fit
--
-- Comments:
-- At the start of a program, long text goes on in the next row.
--
-- Example 1:
-- ```
-- wrap(0)
-- puts(1, repeat('x', 500) & "\n")      -- one row of x
-- wrap(1)
-- ```
--
-- See Also:
-- [`puts`], [`position`]

public procedure wrap(object on = 1)
	machine_proc(M_WRAP, not equal(on, 0))
end procedure

--**
-- Moves some rows of the screen up or down. The rows that come free are empty.
--
-- Parameters:
-- - `amount`: how many rows to move: above 0 is up, below 0 is down
-- - `top_line`, `bottom_line`: the first and the last row of the part that moves. The rest of the
--   screen stays.
--
-- Comments:
-- What moves out of that part is gone. The cursor stays where it is.
--
-- Example 1:
-- ```
-- scroll(1, 5, 20)
-- position(20, 1)
-- puts(1, "a new last row")
-- ```
--
-- See Also:
-- [`clear_screen`], [`position`]

public procedure scroll(integer amount, 
						console:positive_int top_line, 
						console:positive_int bottom_line)
	machine_proc(M_SCROLL, {amount, top_line, bottom_line})
end procedure

--****
-- ## For older programs

--**
-- Does nothing on Linux and macOS. On Windows it opens a console window, if the program has none.
--
-- Parameters:
-- - `m`: has no effect
--
-- Returns:
-- Always 0.
--
-- Comments:
-- Long ago this switched the screen to pictures. For pictures, see
-- [Using C libraries](../guides/c-libraries.md).
--
-- See Also:
-- [`video_config`]

public function graphics_mode(object m = -1)
   return machine_func(M_GRAPHICS_MODE, m)
end function
