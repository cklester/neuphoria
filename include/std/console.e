--****
-- # The console
namespace console

include std/get.e
include std/pretty.e
include std/text.e
include std/types.e

public include std/graphcst.e

-- machine() commands
constant
	M_WAIT_KEY    = 26,
	M_ALLOW_BREAK = 42,
	M_CHECK_BREAK = 43,
	M_CURSOR      = 6,
	M_TEXTROWS    = 12,
	M_FREE_CONSOLE = 54,
	M_GET_SCREEN_CHAR = 58,
	M_PUT_SCREEN_CHAR = 59,
	M_HAS_CONSOLE = 99,
	$


--****
-- ## Information

--**
-- Says whether the program runs in a terminal that was there before it. If you start it with a
-- double-click on Windows, it gets a window of its own, which closes when it ends.
--
-- Returns:
-- 1 or 0. On Linux and macOS it is always 1.
--
-- See Also:
-- [`maybe_any_key`], [`free_console`]

public function has_console()
	return machine_func(M_HAS_CONSOLE, 0)
end function


--****
-- ## Names of keys
--
-- What [`get_key`] and [`wait_key`] give for the keys that are not characters. The
-- numbers are the same on Windows, Linux and macOS, and no character has them.
--
-- When Ctrl, Shift or Alt is held down with one of the keys from `KC_CLEAR` on,
-- `KM_CONTROL`, `KM_SHIFT` or `KM_ALT` is added to its number.
--
-- Example 1:
-- ```
-- include std/console.e
--
-- constant CONTROL_LEFT = KC_LEFT + KM_CONTROL -- a case cannot have a sum in it
-- integer place = 20, done = 0
--
-- while not done do
--     integer key = wait_key()
--     switch key do
--         case KC_LEFT then
--             place -= 1
--         case CONTROL_LEFT then
--             place -= 10
--         case KC_ESCAPE, 'q' then
--             done = 1
--         case else
--             if key < #F8000 or key > #FFFFF then
--                 puts(1, key) -- a character
--             end if
--     end switch
-- end while
-- ```
--
-- Comments:
-- - The names start with `KC_`, not `KEY_`, because the library for raylib has names
--   with `KEY_` for the numbers of raylib. A program can use both.
-- - Ctrl with a letter gives a character: 1 for Ctrl+A to 26 for Ctrl+Z. So Ctrl+H is the
--   same as Backspace, Ctrl+I as Tab, and Ctrl+M as Enter.
-- - In a terminal of Linux or macOS, a special key arrives as several characters that
--   start with the one of Esc. `get_key` puts them together. After an Esc it waits up to a
--   twentieth of a second, to see whether it was the Esc key itself.
-- - A terminal may keep some keys for itself, or not say that Ctrl, Shift or Alt was held
--   down. Many terminals send Esc and the letter for Alt with a letter. Windows gives
--   only the letter.
--
-- See Also:
-- [`get_key`], [`wait_key`]

public constant
	KC_BACKSPACE = 8,
	KC_ENTER     = 13,  -- also the one of the numeric keypad
	KC_ESCAPE    = 27,
	KC_BACK_TAB  = #FA080,  -- Shift and Tab; Tab alone is the character 9
	KC_CLEAR     = #F8090,  -- 5 on the numeric keypad, without Num Lock
	KC_INSERT    = #F81E0,
	KC_DELETE    = #F81F0,
	KC_PAGE_UP   = #F8200,
	KC_PAGE_DOWN = #F8210,
	KC_END       = #F8220,
	KC_HOME      = #F8230,
	KC_LEFT      = #F8240,
	KC_UP        = #F8250,
	KC_RIGHT     = #F8260,
	KC_DOWN      = #F8270,
	KC_F1        = #F8700,
	KC_F2        = #F8710,
	KC_F3        = #F8720,
	KC_F4        = #F8730,
	KC_F5        = #F8740,
	KC_F6        = #F8750,
	KC_F7        = #F8760,
	KC_F8        = #F8770,
	KC_F9        = #F8780,
	KC_F10       = #F8790,
	KC_F11       = #F87A0,
	KC_F12       = #F87B0,
	KC_F13       = #F87C0,
	KC_F14       = #F87D0,
	KC_F15       = #F87E0,
	KC_F16       = #F87F0,
	KC_F17       = #F8800,
	KC_F18       = #F8810,
	KC_F19       = #F8820,
	KC_F20       = #F8830,
	KC_F21       = #F8840,
	KC_F22       = #F8850,
	KC_F23       = #F8860,
	KC_F24       = #F8870,
	KM_CONTROL   = #1000,  -- added when Ctrl is held down
	KM_SHIFT     = #2000,  -- added when Shift is held down
	KM_ALT       = #4000,  -- added when Alt is held down
	$

--****
-- ## Kinds of cursor
--
-- These are for [`cursor`]: none, a line, a thick line, half a block, and a block.

public constant
	NO_CURSOR              = #2000,
	UNDERLINE_CURSOR       = #0607,
	THICK_UNDERLINE_CURSOR = #0507,
	HALF_BLOCK_CURSOR      = #0407,
	BLOCK_CURSOR           = #0007

--****
-- ## The keyboard

--****
-- Built-in: function get_key()
-- Gives the key that was pressed, without waiting for one.
--
-- Returns:
-- The number of the key, or -1 if none was pressed. For a character it is the character itself. Other
-- keys have a name, such as `KC_LEFT`: see [Names of keys](#names-of-keys).
--
-- Example:
-- ```
-- while get_key() != KC_ESCAPE do
--     -- draw the next picture of a game
--     task_yield()
-- end while
-- ```
--
-- See Also:
-- [`wait_key`]

--**
-- Says whether Ctrl+C may end the program.
--
-- Parameters:
-- - `b`: 1 if it may, as when the program starts, or 0 if not
--
-- See Also:
-- [`check_break`]

public procedure allow_break( types:boolean b)
	machine_proc(M_ALLOW_BREAK, b)
end procedure

--**
-- Says how often Ctrl+C was pressed since the last time that you called this. It is for after
-- `allow_break(0)`: the program can then end in its own way.
--
-- Returns:
-- The number of times.
--
-- Example:
-- ```
-- allow_break(0)
-- while not check_break() do
--     task_yield()
-- end while
-- puts(1, "Goodbye\n")
-- ```
--
-- See Also:
-- [`allow_break`]

public function check_break()
	return machine_func(M_CHECK_BREAK, 0)
end function

--**
-- Waits until a key is pressed, and gives its number. If one was pressed already, it does not wait.
--
-- Returns:
-- The number of the key, as with [`get_key`].
--
-- See Also:
-- [`get_key`], [`any_key`]

public function wait_key()
	return machine_func(M_WAIT_KEY, 0)
end function

--**
-- Shows a text and waits until a key is pressed.
--
-- Parameters:
-- - `prompt`: the text
-- - `con`: where to show it: 1 for the screen, or 2 for the place of errors
--
-- Example:
-- ```
-- any_key("Press a key to begin")
-- ```
--
-- See Also:
-- [`maybe_any_key`], [`wait_key`]

public procedure any_key(sequence prompt="Press Any Key to continue...", integer con = 1)
	if not find(con, {1,2}) then
		con = 1
	end if
	puts(con, prompt)
	wait_key()
	puts(con, "\n")
end procedure

--**
-- Does the same as [`any_key`], but only if the window would close at the end of the program. So
-- someone who starts it with a double-click can read what it shows, and in a terminal it does not
-- wait.
--
-- Parameters:
-- - `prompt`: the text
-- - `con`: where to show it: 1 for the screen, or 2 for the place of errors
--
-- See Also:
-- [`has_console`], [`any_key`]

public procedure maybe_any_key(sequence prompt="Press Any Key to continue...", integer con = 1)
	if not has_console() then
		any_key(prompt, con)
	end if
end procedure

--**
-- Asks for a number, and asks again until it gets one.
--
-- Parameters:
-- - `prompt`: the question
-- - `range`: `{lowest, highest}`, or `{}` for any number
--
-- Returns:
-- The number. If the input has ended, it is a sequence: `{-1}`.
--
-- Example:
-- ```
-- object age = prompt_number("How old are you? ", {0, 150})
-- if atom(age) then
--     printf(1, "Next year you will be %d\n", {age + 1})
-- end if
-- ```
--
-- See Also:
-- [`prompt_string`]

public function prompt_number(sequence prompt, sequence range={})
	object answer

	while 1 do
		 puts(1, prompt)
		 answer = gets(0) -- make sure whole line is read
		 puts(1, '\n')

		 if not sequence(answer) then
		 	return {answer}
		 end if
		 
		 answer = stdget:value(answer)
		 if answer[1] != stdget:GET_SUCCESS or sequence(answer[2]) then
			  puts(1, "A number is expected - try again\n")
		 else
			 if length(range) = 2 then
				  if range[1] <= answer[2] and answer[2] <= range[2] then
					  return answer[2]
				  else
					printf(1, "A number from %g to %g is expected here - try again\n", range)
				  end if
			  else
				  return answer[2]
			  end if
		 end if
	end while
end function

--**
-- Asks for a text.
--
-- Parameters:
-- - `prompt`: the question
--
-- Returns:
-- What was typed, without the new line at the end. It is empty if the input has ended.
--
-- Example:
-- ```
-- sequence name = prompt_string("What is your name? ")
-- printf(1, "Hello, %s\n", {name})
-- ```
--
-- See Also:
-- [`prompt_number`], [`gets`]

public function prompt_string(sequence prompt)
	object answer

	puts(1, prompt)
	answer = gets(0)
	puts(1, '\n')
	if sequence(answer) and length(answer) > 0 then
		return answer[1..$-1] -- trim the \n
	else
		return ""
	end if
end function

--****
-- ## The screen
--
-- To write in colours or at a place on the screen, see also [Graphics](graphics.md). For a program
-- that fills the whole terminal, use [`std/terminal.e`].

type positive_atom(atom x)
	return x >= 1
end type

type text_point(sequence p)
	return length(p) = 2 and p[1] >= 1 and p[2] >= 1
		   and p[1] <= 200 and p[2] <= 500 -- rough sanity check
end type

public type positive_int(object x)
	if integer(x) and x >= 1 then
		return 1
	else
		return 0
	end if
end type

--****
-- Built-in: procedure clear_screen()
-- Empties the screen, in the colour that [`bk_color`] has set.
--
-- See Also:
-- [`bk_color`], [`position`]

--**
-- Gives the character at a place on the screen, with its colours.
--
-- Parameters:
-- - `line`, `column`: the place. The top left is 1, 1
-- - `fgbg`: 1 to get the colours as two numbers
--
-- Returns:
-- `{character, attribute}`, as [`put_screen_char`] takes it, or `{character, colour, background}` if
-- `fgbg` is 1. An attribute is one number for both colours: see [`attr_to_colors`].
--
-- On Linux and macOS it knows only what the program itself has written.
--
-- See Also:
-- [`put_screen_char`], [`save_text_image`], [`attr_to_colors`]

public function get_screen_char(positive_atom line, positive_atom column, integer fgbg = 0)
	sequence ca
	
	ca = machine_func(M_GET_SCREEN_CHAR, {line, column})
	if fgbg then
		ca = ca[1] & and_bits({ca[2], ca[2]/16}, 0x0F)
	end if
	
	return ca
end function

--**
-- Writes characters with their colours at a place on the screen. The cursor stays where it was.
--
-- Parameters:
-- - `line`, `column`: the place of the first one
-- - `char_attr`: `{character, attribute, character, attribute, ...}`
--
-- Errors:
-- The program stops if the length of `char_attr` is odd.
--
-- Example:
-- ```
-- integer colours = colors_to_attr(YELLOW, BLUE)
-- put_screen_char(1, 1, {'O', colours, 'K', colours})
-- ```
--
-- See Also:
-- [`get_screen_char`], [`colors_to_attr`], [`display_text_image`]

public procedure put_screen_char(positive_atom line, positive_atom column, sequence char_attr)
	machine_proc(M_PUT_SCREEN_CHAR, {line, column, char_attr})
end procedure


--**
-- Splits an attribute into its two colours.
--
-- Parameters:
-- - `attr_code`: the attribute, such as from [`get_screen_char`]
--
-- Returns:
-- `{colour, background}`
--
-- Example:
-- ```
-- ? attr_to_colors(colors_to_attr(YELLOW, BLUE)) == {YELLOW, BLUE}      -- 1
-- ```
--
-- See Also:
-- [`colors_to_attr`]

public function attr_to_colors(integer attr_code)
    sequence fgbg = and_bits({attr_code, attr_code/16}, 0x0F)
    return {find(fgbg[1],true_fgcolor)-1, find(fgbg[2],true_bgcolor)-1}
end function

--**
-- Makes an attribute from two colours.
--
-- Parameters:
-- - `fgbg`: the colour of the character, or `{colour, background}`
-- - `bg`: the background, if `fgbg` is one colour
--
-- Returns:
-- The attribute, for [`put_screen_char`].
--
-- See Also:
-- [`attr_to_colors`], [`put_screen_char`]

public function colors_to_attr(object fgbg, integer bg = 0)
	if sequence(fgbg) then
                return true_fgcolor[fgbg[1]+1] + true_bgcolor[fgbg[2]+1] * 16
	else
                return true_fgcolor[fgbg+1] + true_bgcolor[bg+1] * 16
	end if
end function

--**
-- Puts back a part of the screen that [`save_text_image`] has copied, or one that you made yourself.
--
-- Parameters:
-- - `xy`: `{line, column}` of the first corner
-- - `text`: a sequence with for each line `{character, attribute, character, attribute, ...}`
--
-- What does not fit on the screen is left out.
--
-- See Also:
-- [`save_text_image`], [`put_screen_char`]

public procedure display_text_image(text_point xy, sequence text)
	integer extra_col2, extra_lines
	sequence vc, one_row

	vc = graphcst:video_config()
	if xy[1] < 1 or xy[2] < 1 then
		return -- bad starting point
	end if
	extra_lines = vc[graphcst:VC_LINES] - xy[1] + 1
	if length(text) > extra_lines then
		if extra_lines <= 0 then
			return -- nothing to display
		end if
		text = text[1..extra_lines] -- truncate
	end if
	extra_col2 = 2 * (vc[graphcst:VC_COLUMNS] - xy[2] + 1)
	for row = 1 to length(text) do
		one_row = text[row]
		if length(one_row) > extra_col2 then
			if extra_col2 <= 0 then
				return -- nothing to display
			end if
			one_row = one_row[1..extra_col2] -- truncate
		end if
		
		machine_proc(M_PUT_SCREEN_CHAR, {xy[1]+row-1, xy[2], one_row})
	end for
end procedure

--**
-- Copies a part of the screen, so that you can put it back later. With this, a menu or a question can
-- appear and go away again.
--
-- Parameters:
-- - `top_left`: `{line, column}` of the first corner
-- - `bottom_right`: `{line, column}` of the last one
--
-- Returns:
-- A sequence with a row of characters and attributes for each line.
--
-- Example:
-- ```
-- sequence under = save_text_image({5, 10}, {8, 40})
-- -- show a menu there
-- display_text_image({5, 10}, under)
-- ```
--
-- See Also:
-- [`display_text_image`], [`get_screen_char`]

public function save_text_image(text_point top_left, text_point bottom_right)
	sequence image, row_chars

	image = {}
	for row = top_left[1] to bottom_right[1] do
		row_chars = {}
		for col = top_left[2] to bottom_right[2] do
			row_chars &= machine_func(M_GET_SCREEN_CHAR, {row, col})
		end for

		image = append(image, row_chars)
	end for
	return image
end function

--**
-- Sets the number of lines of the window.
--
-- Parameters:
-- - `rows`: how many
--
-- Platform:
-- Windows. On other systems it changes nothing.
--
-- Returns:
-- The number of lines that it has now.
--
-- See Also:
-- [`video_config`]

public function text_rows(positive_int rows)
	return machine_func(M_TEXTROWS, rows)
end function

--**
-- Changes how the cursor looks.
--
-- Parameters:
-- - `style`: [`NO_CURSOR`], [`UNDERLINE_CURSOR`], [`THICK_UNDERLINE_CURSOR`], [`HALF_BLOCK_CURSOR`] or
--   [`BLOCK_CURSOR`]
--
-- Platform:
-- Windows. On other systems it does nothing.

public procedure cursor(integer style)
	machine_proc(M_CURSOR, style)
end procedure

--**
-- Lets go of the console window. On Windows, one that belongs only to the program closes. If the
-- program shows something after that, it gets a new one.
--
-- See Also:
-- [`has_console`]

public procedure free_console()
	machine_proc(M_FREE_CONSOLE, 0)
end procedure


--**
-- Shows a value, and begins a new line.
--
-- Parameters:
-- - `data_in`: the value
-- - `args`: for a text, what to put in the places `[1]`, `[2]` and so on, as [`text:format`] does. For
--   another sequence, the options of [`pretty_print`]
-- - `finalnl`: 0 to stay on the line
--
-- A text that ends with a `_` also stays on the line, and does not show the `_`.
--
-- Example:
-- ```
-- display("The answer is _")
-- display(42)                                  -- The answer is 42
-- display("[1] is [2]", {"Ann", 31})           -- Ann is 31
-- display(0.5)                                 -- 0.5
-- ```
--
-- See Also:
-- [`puts`], [`printf`], [`text:format`], [`pretty_print`]

public procedure display( object data_in, object args = 1, integer finalnl = -918_273_645)

	if atom(data_in) then
		if integer(data_in) then
			printf(1, "%d", data_in)
		else
			sequence shown = text:trim_tail(sprintf("%.15f", data_in), '0')
			puts(1, text:trim_tail(shown, '.'))
		end if

	elsif length(data_in) > 0 then
		if types:t_display( data_in ) then
			if data_in[$] = '_' then
				data_in = data_in[1..$-1]
				finalnl = 0
			end if
			
			puts(1, text:format(data_in, args))
			
		else
			if atom(args) or length(args) = 0 then
				pretty:pretty_print(1, data_in, {2})
			else
				pretty:pretty_print(1, data_in, args)
			end if
		end if
	else
		if equal(args, 2) then
			puts(1, `""`)
		end if
	end if
	
	if finalnl = 0 then
		-- no new line
	elsif finalnl = -918_273_645 and equal(args,0) then
		-- no new line
	else
		puts(1, '\n')
	end if

	return
end procedure
