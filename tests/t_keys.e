-- What get_key() and wait_key() give for the keys. The keys are really typed: on Unix into
-- a pseudo-terminal that becomes the standard input, on Windows into the console.

include std/unittest.e
include std/console.e
include std/graphics.e
include std/dll.e
include std/machine.e
include std/unicode.e
include std/os.e
include std/filesys.e

function keys()
-- everything that is typed, in order
	sequence all = {}
	integer nothing = 0
	while nothing < 3 do
		integer key = get_key()
		if key = -1 then
			nothing += 1
		else
			nothing = 0
			all &= key
		end if
	end while
	return all
end function

constant ESC = 27

ifdef UNIX then

	atom libc = open_dll({"libc.so.6", "libc.dylib", "libSystem.B.dylib"})
	integer posix_openpt = define_c_func(libc, "posix_openpt", {C_INT}, C_INT),
		grantpt = define_c_func(libc, "grantpt", {C_INT}, C_INT),
		unlockpt = define_c_func(libc, "unlockpt", {C_INT}, C_INT),
		ptsname = define_c_func(libc, "ptsname", {C_INT}, C_POINTER),
		c_open = define_c_func(libc, "open", {C_POINTER, C_INT}, C_INT),
		dup2 = define_c_func(libc, "dup2", {C_INT, C_INT}, C_INT),
		c_write = define_c_func(libc, "write", {C_INT, C_POINTER, C_SIZE_T}, C_SSIZE_T)

	constant READ_AND_WRITE = 2
	integer main_side = c_func(posix_openpt, {READ_AND_WRITE})
	integer ready = 0
	if main_side >= 0 and c_func(grantpt, {main_side}) = 0 and c_func(unlockpt, {main_side}) = 0 then
		integer other_side = c_func(c_open, {c_func(ptsname, {main_side}), READ_AND_WRITE})
		ready = other_side >= 0 and c_func(dup2, {other_side, 0}) = 0
	end if
	test_true("a pseudo-terminal", ready)

	procedure send(sequence bytes)
		atom p = allocate_data(length(bytes), 1)
		poke(p, bytes)
		if c_func(c_write, {main_side, p, length(bytes)}) != length(bytes) then
			test_fail("write to the pseudo-terminal")
		end if
	end procedure

	procedure test_key(sequence name, sequence bytes, object want)
		send(bytes)
		test_equal(name, {} & want, keys())
	end procedure

	if ready then
		if get_key() then
			-- so that the terminal is no longer in the mode for lines
		end if

		test_key("characters", utf8_encode("aé中😀"), "aé中😀")
		test_key("a byte that is not UTF-8", {'a', #E9, 'b'}, {'a', #E9, 'b'})
		test_key("Enter", {13}, KC_ENTER)
		test_key("Enter as a new line", {10}, KC_ENTER)
		test_key("Tab", {9}, '\t')
		test_key("Backspace", {127}, KC_BACKSPACE)
		test_key("Backspace as 8", {8}, KC_BACKSPACE)
		test_key("Ctrl+A", {1}, 1)
		test_key("Ctrl and space", {0}, #F9190)

		atom start = time()
		test_key("Esc", {ESC}, KC_ESCAPE)
		test_true("Esc does not take long", time() - start < 1)
		test_key("Esc twice", {ESC, ESC}, {KC_ESCAPE, KC_ESCAPE})
		test_key("Alt and a letter", {ESC, 'x'}, {KC_ESCAPE, 'x'})
		test_key("Esc and [", {ESC, '['}, {KC_ESCAPE, '['})

		sequence kinds = "[O"
		for i = 1 to 2 do
			integer kind = kinds[i]
			sequence final = "ABCDFHE"
			sequence want = {KC_UP, KC_DOWN, KC_RIGHT, KC_LEFT, KC_END, KC_HOME, KC_CLEAR}
			for j = 1 to length(final) do
				test_key("Esc " & kind & ' ' & final[j], {ESC, kind, final[j]}, want[j])
			end for
		end for

		sequence numbered = {
			{1, KC_HOME}, {2, KC_INSERT}, {3, KC_DELETE}, {4, KC_END}, {5, KC_PAGE_UP},
			{6, KC_PAGE_DOWN}, {7, KC_HOME}, {8, KC_END}, {11, KC_F1}, {12, KC_F2}, {13, KC_F3},
			{14, KC_F4}, {15, KC_F5}, {17, KC_F6}, {18, KC_F7}, {19, KC_F8}, {20, KC_F9},
			{21, KC_F10}, {23, KC_F11}, {24, KC_F12}, {25, KC_F13}, {26, KC_F14}, {28, KC_F15},
			{29, KC_F16}, {31, KC_F17}, {32, KC_F18}, {33, KC_F19}, {34, KC_F20}
		}
		for i = 1 to length(numbered) do
			test_key(sprintf("Esc [ %d ~", numbered[i][1]), sprintf(ESC & "[%d~", numbered[i][1]),
				numbered[i][2])
		end for
		for i = 0 to 3 do
			test_key(sprintf("F%d, as in xterm", i + 1), {ESC, 'O', 'P' + i}, KC_F1 + 16 * i)
			test_key(sprintf("F%d, as in the Linux console", i + 1), {ESC, '[', '[', 'A' + i}, KC_F1 + 16 * i)
		end for

		test_key("Ctrl and left", ESC & "[1;5D", KC_LEFT + KM_CONTROL)
		test_key("Shift and right", ESC & "[1;2C", KC_RIGHT + KM_SHIFT)
		test_key("Alt and up", ESC & "[1;3A", KC_UP + KM_ALT)
		test_key("Ctrl, Shift, Alt and Home", ESC & "[1;8H", KC_HOME + KM_CONTROL + KM_SHIFT + KM_ALT)
		test_key("Ctrl and Delete", ESC & "[3;5~", KC_DELETE + KM_CONTROL)
		test_key("Shift and F3", ESC & "[1;2R", KC_F3 + KM_SHIFT)
		test_key("Shift and F5", ESC & "[15;2~", KC_F5 + KM_SHIFT)
		test_key("Ctrl and right, rxvt", ESC & "Oc", KC_RIGHT + KM_CONTROL)
		test_key("Shift and right, rxvt", ESC & "[c", KC_RIGHT + KM_SHIFT)
		test_key("Ctrl and Page Up, rxvt", ESC & "[5^", KC_PAGE_UP + KM_CONTROL)
		test_key("Shift and Tab", ESC & "[Z", KC_BACK_TAB)
		test_key("keypad: Enter, + and 5", ESC & "OM" & ESC & "Ok" & ESC & "Ou", {KC_ENTER, '+', '5'})

		test_key("keys in a row", ESC & "[A" & ESC & "[1;5Bx" & ESC & "[3~" & utf8_encode("中"),
			{KC_UP, KC_DOWN + KM_CONTROL, 'x', KC_DELETE, '中'})
		test_key("a sequence that is no key", "a" & ESC & "[200~b", "ab")
		test_key("a sequence without an end", ESC & "[12", {KC_ESCAPE} & "[12")

		send(ESC & "[7;33Rz")
		test_equal("the answer about the cursor is no key", "z", keys())
		test_equal("the answer about the cursor", {7, 33}, get_position())

		send(ESC & "[D")
		test_equal("wait_key", KC_LEFT, wait_key())

		-- a program that this one starts gets the terminal as it was, and not without echo
		sequence off = `stty -a | tr ' ' '\n' | grep -qx -e -echo -e -icanon`
		test_equal("the echo for another program", 1, system_exec(off, 2))
		send("q")
		test_equal("a key after another program", 'q', wait_key())
		system(off & " || echo good > t_keys.out", 2)
		test_true("the echo for another program, with system()", file_exists("t_keys.out"))
		if delete_file("t_keys.out") then
		end if
	end if

elsedef

	atom kernel32 = open_dll("kernel32.dll")
	integer CreateFile = define_c_func(kernel32, "CreateFileW",
			{C_POINTER, C_DWORD, C_DWORD, C_POINTER, C_DWORD, C_DWORD, C_POINTER}, C_POINTER),
		WriteConsoleInput = define_c_func(kernel32, "WriteConsoleInputW",
			{C_POINTER, C_POINTER, C_DWORD, C_POINTER}, C_BOOL),
		SetStdHandle = define_c_func(kernel32, "SetStdHandle", {C_DWORD, C_POINTER}, C_BOOL),
		AllocConsole = define_c_func(kernel32, "AllocConsole", {}, C_BOOL)

	constant SHIFT = #10, LEFT_CTRL = 8, RIGHT_CTRL = 4, LEFT_ALT = 2, RIGHT_ALT = 1
	function open_console()
		return c_func(CreateFile, {allocate_wstring("CONIN$", 1), #C0000000, 3, 0, 3, 0, 0})
	end function

	atom console_input = open_console()
	if not press(#10) and sequence(getenv("CI")) and c_func(AllocConsole, {}) then
		-- not on somebody's own computer, where a window would appear
		console_input = open_console()
	end if

	function press(integer vk, integer unit = 0, integer state = 0, integer up = 1)
	-- the key goes down and up again
		atom event = allocate_data(20, 1), written = allocate_data(4, 1)
		for down = 1 to up = 0 by -1 do
			poke(event, repeat(0, 20))
			poke2(event, 1)
			poke4(event + 4, down)
			poke2(event + 8, {1, vk, 0, unit})
			poke4(event + 16, state)
			if c_func(WriteConsoleInput, {console_input, event, 1, written}) = 0 then
				return 0
			end if
		end for
		return 1
	end function

	procedure test_key(sequence name, sequence event, object want)
		integer ok
		switch length(event) do
			case 1 then ok = press(event[1])
			case 2 then ok = press(event[1], event[2])
			case 3 then ok = press(event[1], event[2], event[3])
		end switch
		test_equal(name, {} & want, keys())
	end procedure

	if not press(#10) or not c_func(SetStdHandle, {-10, console_input}) then
		puts(2, "t_keys.e: no console, so no keys were typed\n")
	else
		-- starts the console in the runtime, and drops what was typed
		sequence before = get_position()
		before = keys()

		test_key("a letter", {'A', 'a'}, 'a')
		test_key("a letter with an accent", {0, 'é'}, 'é')
		test_key("a Chinese character", {0, '中'}, '中')
		integer ok = press(0, #D83D) and press(0, #DE00)
		test_equal("an emoji", {'😀'}, keys())
		test_key("AltGr and a character", {'E', '€', RIGHT_ALT + LEFT_CTRL}, '€')
		test_key("Enter", {#0D, 13}, KC_ENTER)
		test_key("Ctrl and Enter", {#0D, 10, LEFT_CTRL}, KC_ENTER)
		test_key("Tab", {9, 9}, '\t')
		test_key("Shift and Tab", {9, 9, SHIFT}, KC_BACK_TAB)
		test_key("Backspace", {8, 8}, KC_BACKSPACE)
		test_key("Ctrl and Backspace", {8, 127, LEFT_CTRL}, KC_BACKSPACE)
		test_key("Esc", {ESC, ESC}, KC_ESCAPE)
		test_key("Ctrl+A", {'A', 1, LEFT_CTRL}, 1)
		test_key("Ctrl and space", {' ', ' ', LEFT_CTRL}, #F9190)

		sequence special = {
			{#0C, KC_CLEAR}, {#21, KC_PAGE_UP}, {#22, KC_PAGE_DOWN}, {#23, KC_END}, {#24, KC_HOME},
			{#25, KC_LEFT}, {#26, KC_UP}, {#27, KC_RIGHT}, {#28, KC_DOWN}, {#2D, KC_INSERT},
			{#2E, KC_DELETE}
		}
		for i = 0 to 23 do
			special = append(special, {#70 + i, KC_F1 + 16 * i})
		end for
		for i = 1 to length(special) do
			integer vk = special[i][1], want = special[i][2]
			test_key(sprintf("key #%x", vk), {vk}, want)
			test_key(sprintf("Ctrl and key #%x", vk), {vk, 0, RIGHT_CTRL}, want + KM_CONTROL)
			test_key(sprintf("Shift and key #%x", vk), {vk, 0, SHIFT}, want + KM_SHIFT)
			test_key(sprintf("Alt and key #%x", vk), {vk, 0, LEFT_ALT}, want + KM_ALT)
		end for

		test_key("Shift alone", {#10, 0, SHIFT}, {})
		test_key("Ctrl alone", {#11, 0, LEFT_CTRL}, {})
		test_key("Alt alone", {#12, 0, LEFT_ALT}, {})
		test_key("Caps Lock", {#14}, {})

		ok = press(#10, 0, SHIFT) and press(#25)
		test_equal("wait_key", KC_LEFT, wait_key())
	end if

end ifdef

test_equal("F24", #F8870, KC_F24)
test_equal("F20", #F8830, KC_F20)

test_report()
