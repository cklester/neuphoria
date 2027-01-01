--****
-- == Full-Screen Programs in the Terminal
--
-- <<LEVELTOC level=2 depth=4>>
--
-- With this file a program can use the whole terminal: an editor, a menu, a game with
-- text, a table that changes while you look. It has colours, the mouse, pasting, and the
-- clipboard, and it is the same on //Windows//, //Linux// and //macOS//.
--
-- <eucode>
-- include std/terminal.e
--
-- if not screen_open() then
--     puts(2, "This program needs a terminal.\n")
--     abort(1)
-- end if
--
-- integer title = screen_style("bold white on blue")
-- screen_write(2, 5, " Press a key, or q to leave ", title)
-- screen_show()
--
-- while 1 do
--     event e = next_event()
--     if e.kind == "text" then
--         if e.text == "q" then
--             exit
--         end if
--         screen_write(4, 5, "You typed " & e.text)
--         screen_show()
--     end if
-- end while
-- screen_close()
-- </eucode>
--
-- * **Draw, then show.** [[:screen_write]] only changes a picture of the screen in memory.
--   [[:screen_show]] sends what is different from last time to the terminal. So you can
--   draw everything again after each key: it is quick and does not flicker.
-- * **Places** are a row and a column, and ##1, 1## is the top left corner. What does not
--   fit on the screen is cut off.
-- * **Leaving.** [[:screen_close]] brings back what was on the terminal before. If an error
--   stops the program, that happens by itself, and the message is there to read.
-- * Do not use ##puts(1, ...)##, ##position()## or ##get_key()## while the screen is open.
--
-- For a few colours in text that is printed line by line, this file is more than you need:
-- the package ##cklester/ansi## does that.
--
-- === Events

namespace terminal

include std/console.e
include std/convert.e
include std/data.e as data
include std/dll.e
include std/error.e
include std/io.e
include std/base64.e
include std/machine.e
include std/os.e
include std/sequence.e
include std/unicode.e

constant ESC = 27

--**
-- Something that the person at the terminal did. [[:next_event]] returns it.
--
-- Fields:
--   # ##kind## : a **string**, what happened:
--   ** ##"text"## ~-- ##text## was typed: one character, or a few if they came quickly
--   ** ##"key"## ~-- any other key; ##key## tells which
--   ** ##"paste"## ~-- ##text## was pasted. Its lines end with ##'\n'##
--   ** ##"mouse"## ~-- see ##action##, ##button##, ##row##, ##column## and ##clicks##
--   ** ##"resize"## ~-- the terminal has another size: see [[:screen_size]]. Draw everything again
--   ** ##"none"## ~-- nothing, in the time that [[:next_event]] was given
--   # ##key## : an **integer**, one of the names in [[:Names of Keys]], such as ##KC_LEFT##,
--     with ##KM_CONTROL##, ##KM_SHIFT## and ##KM_ALT## added if they were held down. Ctrl with
--     a letter is 1 for Ctrl+A to 26 for Ctrl+Z, and Tab is 9. With Alt and a character it is
--     that character, and ##modifiers## is ##KM_ALT##.
--   # ##modifiers## : an **integer**, the sum of the ##KM_## of those held down, for a key
--     or the mouse
--   # ##action## : a **string**, ##"press"##, ##"release"##, ##"drag"## (moved with a button
--     down) or ##"wheel"##
--   # ##button## : a **string**, ##"left"##, ##"middle"##, ##"right"##, or for the wheel
--     ##"up"##, ##"down"##
--   # ##clicks## : an **integer**, 2 for the second press of a double click, 3 for a triple one
public record event
	string kind = "none"
	string text = ""
	integer key = 0
	integer modifiers = 0
	string action = ""
	string button = ""
	integer row = 0
	integer column = 0
	integer clicks = 0
end record

-- What is known about the terminal ------------------------------------------------------

integer
	is_open = 0,
	is_test = 0,          -- there is no terminal: screen_open_test()
	all_colours = 1,      -- 16 million, and not only 256
	crash_known = 0,
	total_rows = 24,
	total_columns = 80

sequence
	waiting = {},         -- events that were read and not given yet
	unread = {},          -- what came from the terminal and is not complete yet
	input_bytes = {}      -- of Unix: bytes that are not a whole character yet

integer pasting = 0       -- 1 between the start and the end of a paste
sequence pasted = ""

atom last_press_time = 0
integer last_press_row = 0, last_press_column = 0, press_count = 0

function setting(sequence name)
	object value = getenv(name)
	if atom(value) then
		return ""
	end if
	return value
end function

-- The system ----------------------------------------------------------------------------

ifdef WINDOWS then

constant
	VT_INPUT = #200, WINDOW_INPUT = 8, EXTENDED_FLAGS = #80,
	VT_OUTPUT = 4, PROCESSED_OUTPUT = 1, NO_AUTO_RETURN = 8,
	RECORD_SIZE = 20, MOST_RECORDS = 1024,
	CF_UNICODETEXT = 13, GMEM_MOVEABLE = 2

constant
	kernel = open_dll("kernel32.dll"),
	user = open_dll("user32.dll"),
	xGetStdHandle = define_c_func(kernel, "GetStdHandle", {C_INT}, C_POINTER),
	xGetConsoleMode = define_c_func(kernel, "GetConsoleMode", {C_POINTER, C_POINTER}, C_INT),
	xSetConsoleMode = define_c_func(kernel, "SetConsoleMode", {C_POINTER, C_UINT}, C_INT),
	xGetInfo = define_c_func(kernel, "GetConsoleScreenBufferInfo", {C_POINTER, C_POINTER}, C_INT),
	xWait = define_c_func(kernel, "WaitForSingleObject", {C_POINTER, C_UINT}, C_UINT),
	xReadInput = define_c_func(kernel, "ReadConsoleInputW", {C_POINTER, C_POINTER, C_UINT, C_POINTER}, C_INT),
	xWrite = define_c_func(kernel, "WriteConsoleW", {C_POINTER, C_POINTER, C_UINT, C_POINTER, C_POINTER}, C_INT),
	xGlobalAlloc = define_c_func(kernel, "GlobalAlloc", {C_UINT, C_SIZE_T}, C_POINTER),
	xGlobalLock = define_c_func(kernel, "GlobalLock", {C_POINTER}, C_POINTER),
	xGlobalUnlock = define_c_func(kernel, "GlobalUnlock", {C_POINTER}, C_INT),
	xOpenClipboard = define_c_func(user, "OpenClipboard", {C_POINTER}, C_INT),
	xCloseClipboard = define_c_func(user, "CloseClipboard", {}, C_INT),
	xEmptyClipboard = define_c_func(user, "EmptyClipboard", {}, C_INT),
	xGetClipboardData = define_c_func(user, "GetClipboardData", {C_UINT}, C_POINTER),
	xSetClipboardData = define_c_func(user, "SetClipboardData", {C_UINT, C_POINTER}, C_POINTER)

atom input = 0, output = 0, old_input_mode = 0, old_output_mode = 0, records = 0

function system_open()
	atom place = allocate(4)
	input = c_func(xGetStdHandle, {-10})
	output = c_func(xGetStdHandle, {-11})
	integer good = c_func(xGetConsoleMode, {input, place})
	old_input_mode = peek4u(place)
	good = good and c_func(xGetConsoleMode, {output, place})
	old_output_mode = peek4u(place)
	free(place)
	if not good then
		return 0
	end if
	-- keys arrive as the same codes as on Unix. Only Windows 10 and later know that.
	if not c_func(xSetConsoleMode, {output, PROCESSED_OUTPUT + VT_OUTPUT + NO_AUTO_RETURN}) then
		return 0
	end if
	if not c_func(xSetConsoleMode, {input, VT_INPUT + WINDOW_INPUT + EXTENDED_FLAGS}) then
		c_func(xSetConsoleMode, {output, old_output_mode})
		return 0
	end if
	if records = 0 then
		records = allocate(RECORD_SIZE * MOST_RECORDS + 4)
	end if
	all_colours = 1
	return 1
end function

procedure system_close()
	c_func(xSetConsoleMode, {input, or_bits(old_input_mode, EXTENDED_FLAGS)})
	c_func(xSetConsoleMode, {output, old_output_mode})
end procedure

function system_size()
	atom info = allocate(22)
	sequence size = {total_rows, total_columns}
	if c_func(xGetInfo, {output, info}) then
		-- srWindow: left, top, right, bottom
		sequence window = peek2s({info + 10, 4})
		size = {window[4] - window[2] + 1, window[3] - window[1] + 1}
	end if
	free(info)
	return size
end function

procedure system_write(sequence text)
	sequence units = utf16_encode(text)
	integer from = 1
	atom place = allocate(2 * 8192 + 8)
	while from <= length(units) do
		integer upto = from + 8191
		if upto >= length(units) then
			upto = length(units)
		elsif units[upto] >= #D800 and units[upto] <= #DBFF then
			upto -= 1 -- not between the halves of a character
		end if
		poke2(place, units[from .. upto])
		if not c_func(xWrite, {output, place, upto - from + 1, place + 2 * 8192, 0}) then
			exit
		end if
		from = upto + 1
	end while
	free(place)
end procedure

sequence half = {} -- the first unit of a character that is two

-- What was typed within some seconds, as characters. -1 is for ever.
function system_read(atom seconds)
	atom milliseconds = #FFFFFFFF
	if seconds >= 0 then
		milliseconds = floor(seconds * 1000)
	end if
	if c_func(xWait, {input, milliseconds}) != 0 then
		return ""
	end if
	atom count = records + RECORD_SIZE * MOST_RECORDS
	if not c_func(xReadInput, {input, records, MOST_RECORDS, count}) then
		return ""
	end if
	sequence units = half
	half = {}
	for i = 0 to peek4u(count) - 1 do
		atom place = records + i * RECORD_SIZE
		integer kind = peek2u(place)
		if kind = 1 then
			integer letter = peek2u(place + 14), key = peek2u(place + 10)
			-- a character typed as Alt and digits comes when the Alt key goes up
			if letter != 0 and (peek4s(place + 4) or key = #12) then
				units &= repeat(letter, peek4s(place + 4) * (peek2u(place + 8) - 1) + 1)
			elsif key = #20 and peek4s(place + 4) and and_bits(peek4u(place + 16), #C) then
				units &= 0 -- Ctrl and the space bar
			end if
		end if
	end for
	integer n = length(units)
	if n and units[n] >= #D800 and units[n] <= #DBFF then
		half = units[n .. n]
		units = units[1 .. n - 1]
	end if
	return utf16_decode(units)
end function

elsedef

constant
	libc = open_dll({"", "libc.so.6", "libc.dylib", "libc.so"}),
	xisatty = define_c_func(libc, "isatty", {C_INT}, C_INT),
	xtcgetattr = define_c_func(libc, "tcgetattr", {C_INT, C_POINTER}, C_INT),
	xtcsetattr = define_c_func(libc, "tcsetattr", {C_INT, C_INT, C_POINTER}, C_INT),
	xcfmakeraw = define_c_proc(libc, "cfmakeraw", {C_POINTER}),
	xioctl = define_c_func(libc, "ioctl", {C_INT, C_ULONG, C_VARARGS, C_POINTER}, C_INT),
	xselect = define_c_func(libc, "select", {C_INT, C_POINTER, C_POINTER, C_POINTER, C_POINTER}, C_INT),
	xread = define_c_func(libc, "read", {C_INT, C_POINTER, C_SIZE_T}, C_SSIZE_T),
	xwrite = define_c_func(libc, "write", {C_INT, C_POINTER, C_SIZE_T}, C_SSIZE_T),
	xpopen = define_c_func(libc, "popen", {C_POINTER, C_POINTER}, C_POINTER),
	xpclose = define_c_func(libc, "pclose", {C_POINTER}, C_INT),
	xfread = define_c_func(libc, "fread", {C_POINTER, C_SIZE_T, C_SIZE_T, C_POINTER}, C_SIZE_T),
	xfwrite = define_c_func(libc, "fwrite", {C_POINTER, C_SIZE_T, C_SIZE_T, C_POINTER}, C_SIZE_T)

ifdef LINUX then
	constant TIOCGWINSZ = #5413
elsedef
	constant TIOCGWINSZ = #40087468
end ifdef

constant READ_SIZE = 65536

-- A struct termios has 44 to 72 bytes, and only the C library looks into it
atom old_mode = 0, raw_mode = 0, read_place = 0

function system_open()
	if not c_func(xisatty, {0}) or not c_func(xisatty, {1}) or find(setting("TERM"), {"", "dumb"}) then
		return 0
	end if
	if old_mode = 0 then
		old_mode = allocate(256)
		raw_mode = allocate(256)
		read_place = allocate(READ_SIZE)
	end if
	if c_func(xtcgetattr, {0, old_mode}) != 0 then
		return 0
	end if
	mem_copy(raw_mode, old_mode, 256)
	c_proc(xcfmakeraw, {raw_mode})
	if c_func(xtcsetattr, {0, 0, raw_mode}) != 0 then
		return 0
	end if
	all_colours = find(setting("COLORTERM"), {"truecolor", "24bit"}) != 0
	return 1
end function

procedure system_close()
	c_func(xtcsetattr, {0, 0, old_mode})
end procedure

function system_size()
	atom place = allocate(8)
	sequence size = {total_rows, total_columns}
	if c_func(xioctl, {1, TIOCGWINSZ, place}) = 0 then
		sequence found = peek2u({place, 2})
		if found[1] and found[2] then
			size = found
		end if
	end if
	free(place)
	return size
end function

procedure system_write(sequence text)
	sequence bytes = utf8_encode(text)
	integer n = length(bytes), done = 0, tries = 0
	atom place = allocate(n + 1)
	poke(place, bytes)
	while done < n and tries < 1000 do
		atom written = c_func(xwrite, {1, place + done, n - done})
		if written > 0 then
			done += written
			tries = 0
		else
			tries += 1 -- a signal came in between, or the terminal is busy
		end if
	end while
	free(place)
end procedure

-- What was typed within some seconds, as characters
function system_read(atom seconds)
	atom place = allocate(144)
	poke(place, 1 & repeat(0, 143)) -- a set with only file 0, the standard input
	poke8(place + 128, {floor(seconds), floor(remainder(seconds, 1) * 1000000)})
	integer ready = c_func(xselect, {1, place, 0, 0, place + 128})
	free(place)
	if ready <= 0 then
		return ""
	end if
	integer n = c_func(xread, {0, read_place, READ_SIZE})
	if n = 0 then
		crash("the terminal is gone")
	elsif n < 0 then
		return ""
	end if
	sequence bytes = input_bytes & peek({read_place, n})
	-- a character of several bytes may not be complete yet
	n = length(bytes)
	integer back = 0
	while back < 3 and back < n and and_bits(bytes[n - back], #C0) = #80 do
		back += 1
	end while
	input_bytes = {}
	if back < n then
		integer first = bytes[n - back], size = 1
		if first >= #F0 then
			size = 4
		elsif first >= #E0 then
			size = 3
		elsif first >= #C0 then
			size = 2
		end if
		if size > back + 1 then
			input_bytes = bytes[n - back .. n]
			bytes = bytes[1 .. n - back - 1]
		end if
	end if
	return utf8_decode(bytes)
end function

end ifdef

-- From what the terminal sends to events ------------------------------------------------

constant
	LETTER_KEYS = "ABCDEFHPQRSZ",
	LETTER_CODES = {KC_UP, KC_DOWN, KC_RIGHT, KC_LEFT, KC_CLEAR, KC_END, KC_HOME,
		KC_F1, KC_F2, KC_F3, KC_F4, KC_BACK_TAB},
	NUMBER_KEYS = {1, 2, 3, 4, 5, 6, 7, 8, 11, 12, 13, 14, 15, 17, 18, 19, 20, 21, 23, 24},
	NUMBER_CODES = {KC_HOME, KC_INSERT, KC_DELETE, KC_END, KC_PAGE_UP, KC_PAGE_DOWN, KC_HOME, KC_END,
		KC_F1, KC_F2, KC_F3, KC_F4, KC_F5, KC_F6, KC_F7, KC_F8, KC_F9, KC_F10, KC_F11, KC_F12},
	PASTE_START = ESC & "[200~",
	PASTE_END = ESC & "[201~",
	BUTTONS = {"left", "middle", "right", ""}

function one_kind_of_line_end(sequence text)
	if not find('\r', text) then
		return to_string_type(text)
	end if
	sequence result = ""
	for i = 1 to length(text) do
		if text[i] = '\r' then
			result &= '\n'
		elsif text[i] != '\n' or i = 1 or text[i - 1] != '\r' then
			result &= text[i]
		end if
	end for
	return result
end function

function to_string_type(sequence text)
	string result = ""
	result &= text
	return result
end function

-- a character below 32, or 127
function control_event(integer letter, integer held)
	integer key = letter
	if letter = 127 then
		key = KC_BACKSPACE
	elsif letter = 10 then
		key = KC_ENTER
	elsif letter = 8 then
		ifdef WINDOWS then
			key = KC_BACKSPACE
			held = or_bits(held, KM_CONTROL)
		end ifdef
	elsif letter != 9 and letter != 13 and letter != ESC then
		held = or_bits(held, KM_CONTROL)
		return event(kind => "key", key => key, modifiers => held)
	end if
	return event(kind => "key", key => key + held, modifiers => held)
end function

function mouse_event(sequence numbers, integer last)
	integer b = numbers[1], held = 0
	event e = event(kind => "mouse", column => numbers[2], row => numbers[3])
	if and_bits(b, 4) then
		held += KM_SHIFT
	end if
	if and_bits(b, 8) then
		held += KM_ALT
	end if
	if and_bits(b, 16) then
		held += KM_CONTROL
	end if
	e.modifiers = held
	if and_bits(b, 64) then
		e.action = "wheel"
		e.button = "up"
		if and_bits(b, 1) then
			e.button = "down"
		end if
		if and_bits(b, 2) then
			e.kind = "none" -- to the left or right
		end if
		return e
	end if
	e.button = BUTTONS[and_bits(b, 3) + 1]
	if last = 'm' then
		e.action = "release"
	elsif and_bits(b, 32) then
		e.action = "drag"
		if e.button == "" then
			e.kind = "none"
		end if
	else
		e.action = "press"
		atom now = time()
		if now - last_press_time < 0.5 and e.row = last_press_row and e.column = last_press_column then
			press_count += 1
		else
			press_count = 1
		end if
		last_press_time = now
		last_press_row = e.row
		last_press_column = e.column
		e.clicks = press_count
	end if
	return e
end function

-- The event for ESC [ parameters last
function code_event(sequence parameters, integer last)
	integer is_mouse = length(parameters) and parameters[1] = '<'
	if is_mouse then
		parameters = parameters[2 .. $]
	end if
	sequence numbers = {}
	for part in split(parameters, ';') do
		integer n = 0
		for c in part do
			if c >= '0' and c <= '9' and n < 100000 then
				n = n * 10 + c - '0'
			end if
		end for
		numbers &= n
	end for
	if is_mouse then
		if length(numbers) = 3 then
			return mouse_event(numbers, last)
		end if
		return event()
	end if
	integer held = 0, key = 0
	if length(numbers) >= 2 and numbers[2] > 1 then
		integer bits = numbers[2] - 1
		if and_bits(bits, 1) then
			held += KM_SHIFT
		end if
		if and_bits(bits, 2) then
			held += KM_ALT
		end if
		if and_bits(bits, 4) then
			held += KM_CONTROL
		end if
	end if
	if last = '~' and length(numbers) then
		integer at = find(numbers[1], NUMBER_KEYS)
		if at then
			key = NUMBER_CODES[at]
		end if
	else
		integer at = find(last, LETTER_KEYS)
		if at then
			key = LETTER_CODES[at]
			if key = KC_BACK_TAB then
				return event(kind => "key", key => key, modifiers => KM_SHIFT)
			end if
		end if
	end if
	if key = 0 then
		return event()
	end if
	return event(kind => "key", key => key + held, modifiers => held)
end function

-- Takes events out of what came from the terminal: {the events, what is not complete yet}.
-- With is_all, nothing more comes soon, so that an ESC is the key and not the start of
-- something.
export function parse_input(sequence s, integer is_all)
	sequence events = {}
	integer i = 1, n = length(s)

	-- A terminal that does not tell what is pasted sends it as if it were typed. Nobody
	-- types several lines at once.
	if not pasting and n > 20 and not find(ESC, s) then
		integer at = find('\r', s)
		if at = 0 then
			at = find('\n', s)
		end if
		if at and at < n then
			return {{event(kind => "paste", text => one_kind_of_line_end(s))}, {}}
		end if
	end if

	while i <= n do
		if pasting then
			integer stop = match(PASTE_END, s, i)
			if stop = 0 then
				-- the end itself may have come in part
				integer keep = n - length(PASTE_END) + 2
				if keep < i then
					keep = i
				end if
				pasted &= s[i .. keep - 1]
				return {events, s[keep .. n]}
			end if
			pasted &= s[i .. stop - 1]
			events = append(events, event(kind => "paste", text => one_kind_of_line_end(pasted)))
			pasted = ""
			pasting = 0
			i = stop + length(PASTE_END)
			continue
		end if

		integer c = s[i]
		if c != ESC then
			if c < 32 or c = 127 then
				events = append(events, control_event(c, 0))
				i += 1
			else
				integer first = i
				while i <= n and s[i] >= 32 and s[i] != 127 do
					i += 1
				end while
				events = append(events, event(kind => "text", text => to_string_type(s[first .. i - 1])))
			end if
			continue
		end if

		if i = n then
			if not is_all then
				return {events, s[i .. n]}
			end if
			events = append(events, event(kind => "key", key => KC_ESCAPE))
			i += 1
			continue
		end if
		c = s[i + 1]
		if c = '[' or c = 'O' then
			integer last = i + 2
			if c = '[' then
				while last <= n and s[last] >= #20 and s[last] <= #3F do
					last += 1
				end while
			end if
			if last <= n then
				sequence parameters = s[i + 2 .. last - 1]
				if c = '[' and s[last] = '~' and equal(parameters, "200") then
					pasting = 1
					pasted = ""
				else
					event e = code_event(parameters, s[last])
					if not (e.kind == "none") then
						events = append(events, e)
					end if
				end if
				i = last + 1
				continue
			end if
			if not is_all then
				return {events, s[i .. n]}
			end if
		end if
		-- Alt and a key, or the Esc key twice
		if c = ESC then
			events = append(events, event(kind => "key", key => KC_ESCAPE))
			i += 1
		elsif c < 32 or c = 127 then
			events = append(events, control_event(c, KM_ALT))
			i += 2
		else
			events = append(events, event(kind => "key", key => c, modifiers => KM_ALT))
			i += 2
		end if
	end while
	return {events, {}}
end function

--**
-- waits for the person at the terminal to do something.
--
-- Parameters:
--   # ##seconds## : how long to wait at most. 0 is not at all, and -1, the default, is
--     for as long as it takes.
--
-- Returns:
--   An [[:event]]. If nothing happened in that time, its ##kind## is ##"none"##.
--
-- Comments:
-- While this waits, other tasks do not run. In a program with tasks, call it with 0.
--
-- Example 1:
-- <eucode>
-- event e = next_event()
-- switch e.kind do
--     case "text", "paste" then
--         insert(e.text)
--     case "key" then
--         if e.key = KC_LEFT then
--             move(-1)
--         elsif e.key = KC_LEFT + KM_SHIFT then
--             select(-1)
--         end if
--     case "mouse" then
--         if e.action == "press" then
--             go_to(e.row, e.column)
--         end if
--     case "resize" then
--         draw()
-- end switch
-- </eucode>
public function next_event(atom seconds = -1)
	if not is_open then
		crash("next_event() needs screen_open() first")
	end if
	atom limit = time() + seconds
	while length(waiting) = 0 do
		if is_test then
			return event()
		end if
		sequence size = system_size()
		if not equal(size, {total_rows, total_columns}) then
			set_size(size[1], size[2])
			return event(kind => "resize")
		end if
		-- look at the size now and then, for Unix does not tell
		atom pause = 0.25
		if length(unread) then
			pause = 0.05
		elsif seconds >= 0 and limit - time() < pause then
			pause = limit - time()
			if pause < 0 then
				pause = 0
			end if
		end if
		sequence more = system_read(pause)
		if length(more) or length(unread) then
			sequence result = parse_input(unread & more, length(more) = 0)
			waiting = result[1]
			unread = result[2]
		end if
		if length(waiting) = 0 and seconds >= 0 and time() >= limit then
			return event()
		end if
	end while
	event first = waiting[1]
	waiting = waiting[2 .. $]
	return first
end function

--**
-- adds an event to those that [[:next_event]] gives, after the ones that already wait.
--
-- Comments:
-- It is for tests, together with [[:screen_open_test]], and for programs that play
-- back what somebody did.
public procedure push_event(event e)
	waiting = append(waiting, e)
end procedure

-- The picture ---------------------------------------------------------------------------

-- Each row has a list of cells and a list of their styles. A cell is a character, 0 for the
-- second half of a wide one, or a sequence: a character and the marks on it.
sequence
	cells = {}, cell_styles = {},
	shown_cells = {}, shown_styles = {},
	cursor_place = {0, 0}

sequence style_codes = {"0"} -- what comes between ESC [ and m. Style 0 is the first.
map style_numbers = {=>}

--****
-- === Opening and Closing

--**
-- takes over the terminal, and shows an empty screen.
--
-- Parameters:
--   # ##mouse## : 1, the default, to get events for the mouse. The person can then mark text
--     with the mouse, as the terminal does it, only with Shift held down. 0 leaves the mouse
--     to the terminal.
--
-- Returns:
--   An **integer**, 1 if it worked, or 0 if there is no terminal that can do this, for
--   instance because the output of the program goes to a file. //Windows// has to be
--   version 10 or later.
--
-- See Also:
--   [[:screen_close]]
public function screen_open(integer mouse = 1)
	if is_open then
		return 1
	end if
	if not system_open() then
		return 0
	end if
	is_open = 1
	is_test = 0
	unread = {}
	waiting = {}
	pasting = 0
	if not crash_known then
		crash_known = 1
		crash_routine(routine_id("close_after_crash"))
	end if
	-- the other screen, no lines that wrap, tell what is pasted
	system_write(ESC & "[?1049h" & ESC & "[?7l" & ESC & "[?2004h" & ESC & "[?25l")
	if mouse then
		system_write(ESC & "[?1000h" & ESC & "[?1002h" & ESC & "[?1006h")
	end if
	sequence size = system_size()
	set_size(size[1], size[2])
	return 1
end function

--**
-- gives the terminal back, as it was before [[:screen_open]].
--
-- Comments:
-- To run another program in the terminal, close the screen, run it with ##system()##, and
-- open the screen again. What was drawn is gone then, so draw everything.
public procedure screen_close()
	if not is_open then
		return
	end if
	is_open = 0
	if is_test then
		return
	end if
	system_write(ESC & "[?1006l" & ESC & "[?1002l" & ESC & "[?1000l" & ESC & "[?2004l" &
		ESC & "[?7h" & ESC & "[0m" & ESC & "[0 q" & ESC & "[?25h" & ESC & "[?1049l")
	system_close()
end procedure

-- The message of the error went to the screen that closes here, so show it once more
function close_after_crash(object x)
	if not is_open or is_test then
		return 0
	end if
	screen_close()
	object lines = read_lines("ex.err")
	if atom(lines) then
		puts(2, "The program was stopped by an error.\n")
		return 0
	end if
	for i = 1 to length(lines) do
		if i > 40 or match("Public & Export", lines[i]) = 1 then
			exit
		end if
		puts(2, lines[i] & '\n')
	end for
	return 0
end function

--**
-- opens a screen that is only in memory, to test a program without a terminal.
--
-- Comments:
-- [[:next_event]] then returns what [[:push_event]] added, and after that events with
-- the kind ##"none"##. [[:screen_text]] tells what is on the screen.
--
-- Example 1:
-- <eucode>
-- screen_open_test(5, 20)
-- screen_write(2, 3, "Hello")
-- test_equal("the greeting", "  Hello", screen_text()[2])
-- </eucode>
public procedure screen_open_test(integer rows, integer columns)
	is_open = 1
	is_test = 1
	waiting = {}
	unread = {}
	pasting = 0
	set_size(rows, columns)
end procedure

--**
-- returns 1 if the screen is one of [[:screen_open_test]].
public function screen_is_test()
	return is_open and is_test
end function

--**
-- returns the size of the screen: ##{rows, columns}##.
public function screen_size()
	return {total_rows, total_columns}
end function

procedure set_size(integer rows, integer columns)
	total_rows = rows
	total_columns = columns
	cells = repeat(repeat(' ', columns), rows)
	cell_styles = repeat(repeat(0, columns), rows)
	shown_cells = {} -- that is, unknown
	shown_styles = {}
end procedure

--****
-- === Drawing

constant
	COLOURS = {"black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"},
	STYLE_WORDS = {"bold", "dim", "italic", "underline", "inverse", "strike"},
	STYLE_NUMBERS = {1, 2, 3, 4, 7, 9}

-- The nearest of the 6 levels that the 256 colours have: 0, 95, 135, 175, 215, 255
function level(integer x)
	if x < 48 then
		return 0
	elsif x < 115 then
		return 1
	end if
	return floor((x - 35) / 40)
end function

-- the codes for #rrggbb, or "" if it is none
function hex_codes(sequence word, integer back)
	sequence rgb = {0, 0, 0}
	if length(word) != 7 then
		return ""
	end if
	for i = 2 to 7 do
		integer digit = find(word[i], "0123456789abcdef")
		if digit = 0 then
			digit = find(word[i], "0123456789ABCDEF")
		end if
		if digit = 0 then
			return ""
		end if
		integer part = floor(i / 2)
		rgb[part] = rgb[part] * 16 + digit - 1
	end for
	if all_colours then
		return sprintf("%d;2;%d;%d;%d", (38 + back) & rgb)
	elsif rgb[1] = rgb[2] and rgb[2] = rgb[3] and rgb[1] >= 8 and rgb[1] < 243 then
		return sprintf("%d;5;%d", {38 + back, 232 + floor((rgb[1] - 3) / 10)}) -- a gray
	end if
	return sprintf("%d;5;%d", {38 + back, 16 + 36 * level(rgb[1]) + 6 * level(rgb[2]) + level(rgb[3])})
end function

--**
-- makes a style for [[:screen_write]] from words.
--
-- Parameters:
--   # ##words## : a **string** with spaces between the words, such as ##"bold white on blue"##
--
-- Returns:
--   An **integer**, the number of the style. The same words always give the same number.
--   Style 0 is the plain one of the terminal.
--
-- Comments:
-- The words are:
-- * ##bold##, ##dim##, ##italic##, ##underline##, ##inverse##, ##strike##
-- * ##black##, ##red##, ##green##, ##yellow##, ##blue##, ##magenta##, ##cyan##, ##white##,
--   ##gray##, and ##bright red## and so on. The terminal decides how these look.
-- * ##~#ff8800##, any colour. Where the terminal has only 256 colours, it is a near one.
-- * ##on## before a colour is for the background: ##on yellow##, ##on ~#202020##
--
-- A wrong word is an error. Call this after [[:screen_open]], which finds out how many
-- colours there are.
public function screen_style(sequence words)
	if data:has(style_numbers, words) then
		return style_numbers[words]
	end if
	sequence codes = "0"
	integer back = 0, bright = 0
	for word in split(words, ' ', 1) do
		sequence one = ""
		integer colour = find(word, COLOURS), at = find(word, STYLE_WORDS)
		if equal(word, "on") then
			back = 10
			continue
		elsif equal(word, "bright") then
			bright = 60
			continue
		elsif equal(word, "gray") or equal(word, "grey") then
			one = sprintf("%d", 90 + back)
		elsif colour then
			one = sprintf("%d", 29 + colour + back + bright)
		elsif at then
			one = sprintf("%d", STYLE_NUMBERS[at])
		elsif length(word) and word[1] = '#' then
			one = hex_codes(word, back)
		end if
		if length(one) = 0 then
			crash("screen_style: \"%s\" does not fit in the style \"%s\"", {word, words})
		end if
		codes &= ';' & one
		back = 0
		bright = 0
	end for
	if back or bright then
		crash("screen_style: a colour is missing at the end of the style \"%s\"", {words})
	end if
	style_codes = append(style_codes, codes)
	style_numbers[words] = length(style_codes) - 1
	return length(style_codes) - 1
end function

-- {first, last, columns}: the same as neu_char_width() in source/be_utf8.c
constant WIDTHS = {
	{#0300, #036F, 0}, {#0483, #0489, 0}, {#0591, #05BD, 0}, {#0610, #061A, 0},
	{#064B, #065F, 0}, {#093C, #093C, 0}, {#0941, #0948, 0}, {#094D, #094D, 0},
	{#0E34, #0E3A, 0}, {#0E47, #0E4E, 0}, {#1100, #115F, 2}, {#1AB0, #1AFF, 0},
	{#1DC0, #1DFF, 0}, {#200B, #200F, 0}, {#20D0, #20FF, 0}, {#231A, #231B, 2},
	{#23E9, #23EC, 2}, {#2614, #2615, 2}, {#2E80, #303E, 2}, {#3041, #A4CF, 2},
	{#A960, #A97F, 2}, {#AC00, #D7A3, 2}, {#F900, #FAFF, 2}, {#FE00, #FE0F, 0},
	{#FE20, #FE2F, 0}, {#FE30, #FE6F, 2}, {#FF00, #FF60, 2}, {#FFE0, #FFE6, 2},
	{#1F300, #1F64F, 2}, {#1F680, #1F6FF, 2}, {#1F900, #1F9FF, 2}, {#1FA70, #1FAFF, 2},
	{#20000, #3FFFD, 2}, {#E0100, #E01EF, 0}
}

--**
-- returns how many columns a character takes: 1, 2 for most Chinese, Japanese and Korean
-- characters and emoji, or 0 for a mark that goes on the character before it.
public function character_width(integer character)
	if character < #0300 then
		return 1
	end if
	integer low = 1, high = length(WIDTHS)
	while low <= high do
		integer middle = floor((low + high) / 2)
		if character < WIDTHS[middle][1] then
			high = middle - 1
		elsif character > WIDTHS[middle][2] then
			low = middle + 1
		else
			return WIDTHS[middle][3]
		end if
	end while
	return 1
end function

--**
-- returns how many columns a text takes.
public function text_width(sequence text)
	integer columns = 0
	for c in text do
		if c < #0300 then
			columns += 1
		else
			columns += character_width(c)
		end if
	end for
	return columns
end function

--**
-- draws a text at a place.
--
-- Parameters:
--   # ##row##, ##column## : the place of its first character, from 1. The column can be less
--     than 1: then the start of the text is cut off.
--   # ##text## : the text, for one row. A control character, such as ##'\n'##, is drawn
--     as a small square.
--   # ##style## : a number from [[:screen_style]], or 0 for plain text
--
-- See Also:
--   [[:screen_show]], [[:screen_fill]]
public procedure screen_write(integer row, integer column, sequence text, integer style = 0)
	if row < 1 or row > total_rows then
		return
	end if
	sequence line = cells[row], styles = cell_styles[row]
	cells[row] = 0 -- so that line can change in place
	cell_styles[row] = 0
	integer first = 1
	for letter in text do
		integer c = letter, width = 1
		if c >= #0300 then
			width = character_width(c)
		elsif c < 32 or (c >= 127 and c < 160) then
			c = #25AB
		end if
		if column > total_columns then
			exit
		elsif width = 0 then
			integer at = column - 1
			if at > 1 and equal(line[at], 0) then
				at -= 1
			end if
			if not first and at >= 1 then
				line[at] &= c
			end if
		elsif column >= 1 then
			if equal(line[column], 0) and column > 1 then
				line[column - 1] = ' ' -- half of a wide one goes, so all of it does
			end if
			if width = 2 and column = total_columns then
				c = ' '
				width = 1
			end if
			integer after = column + width
			if after <= total_columns and equal(line[after], 0) then
				line[after] = ' '
			end if
			line[column] = c
			styles[column] = style
			if width = 2 then
				line[column + 1] = 0
				styles[column + 1] = style
			end if
			first = 0
		elsif column + width > 1 then
			line[1] = ' ' -- the second half of a wide one
			styles[1] = style
		end if
		column += width
	end for
	cells[row] = line
	cell_styles[row] = styles
end procedure

--**
-- makes a part of the screen empty, in a style.
--
-- Parameters:
--   # ##row##, ##column## : the top left corner
--   # ##rows##, ##columns## : how large it is. What is not on the screen does not matter.
--   # ##style## : a number from [[:screen_style]]; its background is what one sees
--
-- Example 1:
-- <eucode>
-- sequence size = screen_size()
-- screen_fill(1, 1, size[1], size[2])        -- everything
-- </eucode>
public procedure screen_fill(integer row, integer column, integer rows, integer columns, integer style = 0)
	if column < 1 then
		columns += column - 1
		column = 1
	end if
	if columns > total_columns - column + 1 then
		columns = total_columns - column + 1
	end if
	if columns < 1 then
		return
	end if
	for r = row to row + rows - 1 do
		screen_write(r, column, repeat(' ', columns), style)
	end for
end procedure

--**
-- puts the cursor at a place, or hides it with ##screen_cursor(0, 0)##. It is hidden at first.
-- [[:screen_show]] moves the real one.
public procedure screen_cursor(integer row, integer column)
	if row < 1 or column < 1 or row > total_rows or column > total_columns then
		row = 0
		column = 0
	end if
	cursor_place = {row, column}
end procedure

function code(sequence s, integer last)
	return ESC & "[" & s & last
end function

-- what to send so that the terminal shows the picture
function changes()
	sequence out = ""
	integer style = -1, known = length(shown_cells) > 0
	if not known then
		out &= code("0", 'm') & code("2", 'J')
		style = 0
		shown_cells = repeat(repeat(' ', total_columns), total_rows)
		shown_styles = repeat(repeat(0, total_columns), total_rows)
	end if
	for row = 1 to total_rows do
		sequence line = cells[row], styles = cell_styles[row],
			old = shown_cells[row], old_styles = shown_styles[row]
		if equal(line, old) and equal(styles, old_styles) then
			continue
		end if
		integer first = 1, last = total_columns
		while equal(line[first], old[first]) and styles[first] = old_styles[first] do
			first += 1
		end while
		while equal(line[last], old[last]) and styles[last] = old_styles[last] do
			last -= 1
		end while
		while first > 1 and (equal(line[first], 0) or equal(old[first], 0)) do
			first -= 1 -- not from the middle of a wide one
		end while
		out &= code(sprintf("%d;%d", {row, first}), 'H')
		for column = first to last do
			object cell = line[column]
			if styles[column] != style then
				style = styles[column]
				out &= code(style_codes[style + 1], 'm')
			end if
			if sequence(cell) then
				out &= cell
			elsif cell then
				out &= cell
				if cell >= #0300 and column < last then
					-- terminals do not agree on the width of some: say where the next one goes
					integer next = column + 1
					if equal(line[next], 0) then
						next += 1
					end if
					out &= code(sprintf("%d", next), 'G')
				end if
			end if
		end for
	end for
	shown_cells = cells
	shown_styles = cell_styles
	return out
end function

sequence shown_cursor = {-1, -1}

--**
-- shows on the terminal what was drawn since the last time.
public procedure screen_show()
	if not is_open then
		crash("screen_show() needs screen_open() first")
	end if
	integer all = length(shown_cells) = 0
	sequence out = changes()
	if is_test or (length(out) = 0 and equal(cursor_place, shown_cursor) and not all) then
		return
	end if
	-- between these two codes, the terminal waits with showing it
	sequence before = code("?2026", 'h') & code("?25", 'l'), after = code("?2026", 'l')
	if cursor_place[1] then
		after = code(sprintf("%d;%d", cursor_place), 'H') & code("?25", 'h') & after
	end if
	shown_cursor = cursor_place
	system_write(before & out & after)
end procedure

--**
-- returns the text that was drawn, for tests: a **sequence** with a string for each row,
-- without the spaces at its end.
public function screen_text()
	sequence rows = {}
	for line in cells do
		string text = ""
		integer last = 0
		for cell in line do
			if sequence(cell) or cell then
				text &= cell
				if not equal(cell, ' ') then
					last = length(text)
				end if
			end if
		end for
		rows = append(rows, text[1 .. last])
	end for
	return rows
end function

--**
-- returns the styles that were drawn, for tests: for each row, the number of the style of
-- each column.
public function screen_styles()
	return cell_styles
end function

--****
-- === The Clipboard

string own_clipboard = "" -- for where there is no other

ifdef WINDOWS then

-- another program may have it open for a moment
function open_clipboard()
	for i = 1 to 20 do
		if c_func(xOpenClipboard, {0}) then
			return 1
		end if
		sleep(0.01)
	end for
	return 0
end function

elsedef

-- {the command that takes text, the one that gives it}, or {} if there is none
function clipboard_commands()
	ifdef OSX then
		return {"LC_CTYPE=UTF-8 pbcopy", "LC_CTYPE=UTF-8 pbpaste"}
	elsedef
		sequence tools = {}
		if length(setting("WAYLAND_DISPLAY")) then
			tools = {{"wl-copy", "wl-copy", "wl-paste -n"}}
		end if
		if length(setting("DISPLAY")) then
			tools &= {
				{"xclip", "xclip -selection clipboard", "xclip -selection clipboard -o"},
				{"xsel", "xsel -b -i", "xsel -b -o"}
			}
		end if
		for t in tools do
			for folder in split(setting("PATH"), ':', 1) do
				integer fn = open(folder & '/' & t[1], "rb")
				if fn != -1 then
					close(fn)
					return {t[2] & " >/dev/null 2>&1", t[3] & " 2>/dev/null"}
				end if
			end for
		end for
		return {}
	end ifdef
end function

function start_command(sequence command, sequence mode)
	atom a = allocate_string(command), b = allocate_string(mode)
	atom pipe = c_func(xpopen, {a, b})
	free(a)
	free(b)
	return pipe
end function

end ifdef

--**
-- puts a text on the clipboard, for other programs too.
--
-- Comments:
-- On //Linux// this uses ##wl-copy##, ##xclip## or ##xsel##, if one is installed. Without
-- them it asks the terminal to do it, which many can, also over ##ssh##. In any case
-- [[:get_clipboard]] of the same program gives the text back.
public procedure set_clipboard(sequence text)
	own_clipboard = ""
	own_clipboard &= text
	if is_test then
		return
	end if
	ifdef WINDOWS then
		sequence units = {}
		for c in utf16_encode(text) do
			if c = '\n' and (length(units) = 0 or units[$] != '\r') then
				units &= '\r'
			end if
			units &= c
		end for
		if not open_clipboard() then
			return
		end if
		c_func(xEmptyClipboard, {})
		atom handle = c_func(xGlobalAlloc, {GMEM_MOVEABLE, 2 * length(units) + 2})
		if handle then
			atom place = c_func(xGlobalLock, {handle})
			poke2(place, units & 0)
			c_func(xGlobalUnlock, {handle})
			c_func(xSetClipboardData, {CF_UNICODETEXT, handle}) -- now it belongs to Windows
		end if
		c_func(xCloseClipboard, {})
	elsedef
		sequence commands = clipboard_commands(), bytes = utf8_encode(text)
		if length(commands) then
			atom pipe = start_command(commands[1], "w")
			if pipe then
				atom place = allocate(length(bytes) + 1)
				poke(place, bytes)
				c_func(xfwrite, {place, 1, length(bytes), pipe})
				c_func(xpclose, {pipe})
				free(place)
				return
			end if
		end if
		if is_open then
			system_write(ESC & "]52;c;" & base64:encode(bytes) & 7)
		end if
	end ifdef
end procedure

--**
-- returns the text on the clipboard, with ##'\n'## at the end of its lines, or ##""## if there
-- is none.
--
-- Comments:
-- Where [[:set_clipboard]] has to ask the terminal, this only knows what the program itself
-- put there. The person can still paste with the keys of the terminal, often Ctrl+Shift+V,
-- and [[:next_event]] gives that.
public function get_clipboard()
	if is_test then
		return own_clipboard
	end if
	ifdef WINDOWS then
		sequence text = ""
		if not open_clipboard() then
			return own_clipboard
		end if
		atom handle = c_func(xGetClipboardData, {CF_UNICODETEXT})
		if handle then
			atom place = c_func(xGlobalLock, {handle})
			if place then
				text = peek_wstring(place)
				c_func(xGlobalUnlock, {handle})
			end if
		end if
		c_func(xCloseClipboard, {})
		return one_kind_of_line_end(text)
	elsedef
		sequence commands = clipboard_commands()
		if length(commands) = 0 then
			return own_clipboard
		end if
		atom pipe = start_command(commands[2], "r")
		if pipe = 0 then
			return own_clipboard
		end if
		atom place = allocate(READ_SIZE)
		sequence bytes = {}
		while 1 do
			integer n = c_func(xfread, {place, 1, READ_SIZE, pipe})
			if n <= 0 then
				exit
			end if
			bytes &= peek({place, n})
		end while
		c_func(xpclose, {pipe})
		free(place)
		return one_kind_of_line_end(utf8_decode(bytes))
	end ifdef
end function
