-- the editor bin/ned.neu, without a terminal: keys go in, and the text is looked at
include std/console.e
include std/filesys.e
include std/io.e
include std/os.e
include std/search.e
include std/terminal.e
include std/unicode.e
include std/unittest.e
include ../bin/ned.e

constant FOLDER = "ned-test"

procedure key(integer code, integer held = 0)
	push_event(event(kind => "key", key => code + held, modifiers => held))
end procedure

-- Ctrl and a letter
procedure ctrl(integer letter)
	push_event(event(kind => "key", key => letter - 'A' + 1, modifiers => KM_CONTROL))
end procedure

-- types a text, with \n for Enter
procedure write(sequence text)
	for c in text do
		if c = '\n' then
			key(KC_ENTER)
		elsif c = '\t' then
			key(9)
		else
			push_event(event(kind => "text", text => "" & c))
		end if
	end for
end procedure

procedure click(integer row, integer column, sequence action = "press", integer clicks = 1)
	push_event(event(kind => "mouse", action => action, button => "left", row => row, column => column,
		clicks => clicks))
end procedure

-- does all that, and returns what there is then
function now()
	edit()
	return state()
end function

function text()
	map s = now()
	return s["text"]
end function

procedure fresh(sequence name = "", object bytes = 0)
	start_again()
	if sequence(bytes) then
		write_file(FOLDER & "/" & name, bytes, BINARY_MODE)
	end if
	if length(name) then
		open_file(FOLDER & "/" & name)
	end if
end procedure

function on_disk(sequence name)
	return read_file(FOLDER & "/" & name, BINARY_MODE)
end function

screen_open_test(20, 80)
create_directory(FOLDER)
clear_directory(FOLDER)

-- typing and undo
fresh()
write("one two\nthree")
test_equal("typed", "one two\nthree", text())
ctrl('Z')
test_equal("undo takes a word", "one two\n", text())
ctrl('Z') ctrl('Z')
test_equal("and the one before", "one ", text())
ctrl('Y') ctrl('Y') ctrl('Y')
test_equal("redo", "one two\nthree", text())
ctrl('Z') ctrl('Z') ctrl('Z') ctrl('Z') ctrl('Z')
test_equal("undo everything", {"", 0, "Nothing to undo"}, {text(), state()["changed"], state()["message"]})

-- moving, selecting, deleting
fresh("a.txt", "one two three\nsecond line\n\nfourth")
key(KC_RIGHT, KM_CONTROL) key(KC_RIGHT, KM_CONTROL + KM_SHIFT) key(KC_DELETE)
test_equal("a word selected and deleted", "one three\nsecond line\n\nfourth", text())
key(KC_DOWN) key(KC_END) key(KC_BACKSPACE, KM_CONTROL) key(KC_BACKSPACE)
test_equal("word deleted", "one three\nsecond\n\nfourth", text())
key(KC_DELETE) key(KC_DELETE)
test_equal("lines joined", "one three\nsecondfourth", text())
ctrl('A') write("x")
test_equal("typing replaces the selection", "x", text())
ctrl('Z')
test_equal("and back", "one three\nsecondfourth", text())
key(KC_HOME, KM_CONTROL) key(KC_END) key(KC_DOWN) key(KC_UP)
test_equal("keeps its column", {1, 10}, {now()["row"], state()["column"]})

-- clipboard
fresh("a.txt", "one\ntwo\nthree\n")
ctrl('K') ctrl('K') key(KC_DOWN) ctrl('V')
test_equal("lines moved", "three\none\ntwo\n", text())
key(KC_HOME, KM_CONTROL) ctrl('C') ctrl('V')
test_equal("a line copied", "three\nthree\none\ntwo\n", text())
push_event(event(kind => "paste", text => "if x then\n    y()\n"))
test_equal("a paste goes in as it is", "three\nif x then\n    y()\nthree\none\ntwo\n", text())
ctrl('Z')
test_equal("and is undone at once", "three\nthree\none\ntwo\n", text())
fresh("a.txt", "one\ntwo\nthree\n")
key(KC_DOWN, KM_ALT)
test_equal("line down", "two\none\nthree\n", text())
key(KC_UP, KM_ALT)
test_equal("line up", "one\ntwo\nthree\n", text())
ctrl('A') ctrl('X')
test_equal("all cut", "", text())

-- programs
fresh("a.neu", "")
write("if x then\ny()")
test_equal("the end comes by itself", "if x then\n    y()\nend if", text())
key(KC_DOWN) key(KC_END)
write("\npublic function f(integer a) -- hello\nreturn a")
test_equal("also of a function", "if x then\n    y()\nend if\npublic function f(integer a) -- hello\n    return a\nend function", text())
fresh("a.neu", "while 1 do\n\tx()\nend while\n")
key(KC_END) write("\ny()")
test_equal("not if there is one; and a tab, as in the file", "while 1 do\n\ty()\n\tx()\nend while\n", text())
fresh("a.neu", "/* start\n")
key(KC_DOWN) write("if x then\ny")
test_equal("not in a comment", "/* start\nif x then\ny", text())
fresh("a.txt", "")
write("if this then\nthat")
test_equal("not in other files", "if this then\nthat", text())
fresh("a.neu", "a\n\n    b\nc\n")
ctrl('A') push_event(event(kind => "key", key => 31, modifiers => KM_CONTROL))
test_equal("comments", "-- a\n\n--     b\n-- c\n", text())
push_event(event(kind => "key", key => 31, modifiers => KM_CONTROL))
test_equal("no comments", "a\n\n    b\nc\n", text())
key(9)
test_equal("to the right", "    a\n\n        b\n    c\n", text())
key(KC_BACK_TAB, 0)
test_equal("to the left", "a\n\n    b\nc\n", text())
fresh("a.neu", "")
write("\tx")
test_equal("tab is spaces", "    x", text())
key(KC_LEFT) key(KC_BACKSPACE)
test_equal("backspace takes them together", "x", text())

-- finding
fresh("a.txt", "one Two\ntwo three\nTwo")
ctrl('F') write("two\n")
test_equal("found", {1, 8}, {now()["row"], state()["column"]})
key(KC_F3) key(KC_F3)
test_equal("next, next", {3, 4}, {now()["row"], state()["column"]})
key(KC_F3)
test_equal("from the start again", {1, 8}, {now()["row"], state()["column"]})
key(KC_F3, KM_SHIFT)
test_equal("previous", {3, 4}, {now()["row"], state()["column"]})
key(KC_HOME, KM_CONTROL) ctrl('R') write("two\n2two\na")
test_equal("replaced", {"one 2two\n2two three\n2two", "Replaced 3"}, {text(), state()["message"]})
ctrl('Z')
test_equal("undone at once", "one Two\ntwo three\nTwo", text())


fresh("a.txt", "a b a b a")
ctrl('R') write("a\nc\nyny")
test_equal("replace some", "c b a b c", text())
ctrl('G') write("1\n")
test_equal("line 1", 1, now()["row"])

-- what is in a file stays as it is
procedure same(sequence what, sequence before, sequence after)
	fresh("b.neu", before)
	write("x") ctrl('S')
	map s = now()
	test_equal(what, after, on_disk("b.neu"))
	test_equal(what & ": saved", 0, s["changed"])
end procedure
same("spaces and tabs", "        a\n\tb\n  \t c  \n", "x        a\n\tb\n  \t c  \n")
same("no end of line at the end", "a\nb", "xa\nb")
same("Windows lines", "a\r\nb\r\n", "xa\r\nb\r\n")
same("mixed lines", "a\r\nb\nc\r\n", "xa\r\nb\nc\r\n")
same("byte order mark", {#EF, #BB, #BF} & "a\n", {#EF, #BB, #BF} & "xa\n")
same("UTF-8", utf8("é中\n"), "x" & utf8("é中\n"))
same("not UTF-8", {'a', #E9, 10}, {'x', 'a', #E9, 10})
same("control characters", {'a', 0, 26, 12, 10, 'b'}, {'x', 'a', 0, 26, 12, 10, 'b'})
fresh("b.neu", {'a', #E9, 10})
write("中") ctrl('S')
now()
test_equal("becomes UTF-8", utf8("中aé\n"), on_disk("b.neu"))
test_false("nothing left behind", file_exists(FOLDER & "/b.neu.ned-save"))

-- saving
fresh()
write("new") ctrl('S') write(FOLDER & "/new.neu\n")
map s = now()
test_equal("a new file", {"new", FOLDER & "/new.neu", 0}, {on_disk("new.neu"), s["name"], s["changed"]})
write("er") ctrl('Z')
test_equal("undone to what was saved", 0, now()["changed"])
ctrl('Z')
test_equal("and before that", 1, now()["changed"])
write("x")
test_equal("what was saved is out of reach", 1, now()["changed"])
fresh("c.txt", "mine")
write_file(FOLDER & "/c.txt", "of another program", BINARY_MODE)
write("x") ctrl('S') write("n")
s = now()
test_equal("does not write over it unasked", {"of another program", 1}, {on_disk("c.txt"), s["changed"]})
ctrl('S') write("y")
s = now()
test_equal("but if told to", {"xmine", 0}, {on_disk("c.txt"), s["changed"]})

-- several files
fresh("a.txt", "first")
write_file(FOLDER & "/b.txt", "second")
ctrl('O') write(FOLDER & "/b.t\t\n")
s = now()
test_equal("opened", {"second", 2}, {s["text"], s["documents"]})
key(KC_F6)
test_equal("next", "first", text())
ctrl('O') write(FOLDER & "/../" & FOLDER & "/b.txt\n")
s = now()
test_equal("open already", {"second", 2}, {s["text"], s["documents"]})
write("x") ctrl('W') key(KC_ESCAPE)
test_equal("not closed", 2, now()["documents"])
ctrl('W') write("n")
s = now()
test_equal("closed", {"first", 1, "second"}, {s["text"], s["documents"], on_disk("b.txt")})
ctrl('N') write("x") key(KC_F6) write("y") ctrl('Q') write("n") key(KC_ESCAPE)
s = now()
test_equal("Esc: stay, and nothing is lost", {0, 2}, {s["leaving"], s["documents"]})
ctrl('Q') write("nn")
test_equal("leave", 1, now()["leaving"])

-- the screen and the mouse
fresh("m.neu", utf8("if a then -- é\n\tb()\nend if\n中x\n"))
now()
sequence rows = screen_text()
test_equal("first row", "  1 if a then -- é", rows[2])
test_equal("a tab", "  2     b()", rows[3])
test_true("name", match("m.neu", rows[1]))
click(3, 9)
test_equal("click", {2, 2}, {now()["row"], state()["column"]})
click(3, 10, "press", 2) write("c")
test_equal("double click", "if a then -- é\n\tc()\nend if\n中x\n", text())
click(5, 7) write("y")
test_equal("after a wide character", "if a then -- é\n\tc()\nend if\n中yx\n", text())
click(2, 5) click(3, 9, "drag") key(KC_DELETE)
test_equal("drag", "c()\nend if\n中yx\n", text())
fresh("m.txt", repeat('\n', 99))
push_event(event(kind => "mouse", action => "wheel", button => "down", row => 5, column => 5))
test_equal("wheel", {4, 1}, {now()["top"], state()["row"]})
key(KC_END, KM_CONTROL)
test_equal("to the end", {100 - 18 + 1, 100}, {now()["top"], state()["row"]})
fresh("long.txt", repeat('a', 200) & "bcd")
key(KC_END)
now()
test_true("a long line moves", match("aaabcd", screen_text()[2]))

-- Ctrl+T goes through the themes, and the last one is kept for next time
setenv("APPDATA", current_dir() & "/" & FOLDER)
setenv("XDG_CONFIG_HOME", current_dir() & "/" & FOLDER)
constant SETTINGS = FOLDER & "/ned/settings.txt"
fresh()
write("if")
now()
sequence looks = {screen_styles()}
for name in {"light", "green", "amber", "c64", "dark"} do
	ctrl('T')
	test_equal("theme " & name, "Theme: " & name, now()["message"])
	test_equal("kept " & name, "theme = " & name & "\n", read_file(SETTINGS))
	looks = append(looks, screen_styles())
end for
test_equal("back at the first theme", looks[1], looks[$])
for i = 1 to 5 do
	test_equal("a theme of its own", i, find(looks[i], looks))
end for
write_file(SETTINGS, "theme = amber\n")
read_settings()
ctrl('T')
test_equal("the kept theme is read", "Theme: c64", now()["message"])
write_file(SETTINGS, "theme = nothing\n")
read_settings()
ctrl('T')
test_equal("an unknown theme changes nothing", "Theme: dark", now()["message"])

-- after an error
write_file(FOLDER & "/wrong.neu", "\n\tx = 5\n")
write_file("ex.err", FOLDER & "/wrong.neu:2\n<0074>:: 'x' has not been declared.\n\n\tx = 5\n\t^\n")
start_again()
test_true("there is an error", go_to_error())
s = state()
test_equal("its place", {2, 2, 2}, {s["row"], s["column"], s["error_row"]})
test_true("its message", match("has not been declared", s["message"]))
delete_file("ex.err")
test_equal("place", {"C:\\a b.neu", 12}, split_place("C:\\a b.neu:12 in function f()"))

screen_close()
remove_directory(FOLDER, 1)
test_report()

function utf8(sequence s)
	return utf8_encode(s)
end function
