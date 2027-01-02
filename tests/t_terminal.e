include std/terminal.e
include std/console.e
include std/unittest.e

constant ESC = 27

function parsed(sequence s, integer is_all = 1)
	return parse_input(s, is_all)[1]
end function

function key_of(sequence s)
	sequence events = parsed(s)
	if length(events) != 1 then
		return events
	end if
	return {events[1].kind, events[1].key, events[1].modifiers}
end function

-- keys
test_equal("text", {event(kind => "text", text => "héé")}, parsed("héé"))
test_equal("enter", {"key", KC_ENTER, 0}, key_of("\r"))
test_equal("backspace", {"key", KC_BACKSPACE, 0}, key_of({127}))
test_equal("tab", {"key", 9, 0}, key_of("\t"))
test_equal("ctrl+s", {"key", 19, KM_CONTROL}, key_of({19}))
test_equal("escape", {"key", KC_ESCAPE, 0}, key_of({ESC}))
test_equal("escape may be the start of something", {{}, {ESC}}, parse_input({ESC}, 0))
test_equal("a code in two parts", {{}, ESC & "[1;"}, parse_input(ESC & "[1;", 0))
test_equal("left", {"key", KC_LEFT, 0}, key_of(ESC & "[D"))
test_equal("left, other mode", {"key", KC_LEFT, 0}, key_of(ESC & "OD"))
test_equal("shift+left", {"key", KC_LEFT + KM_SHIFT, KM_SHIFT}, key_of(ESC & "[1;2D"))
test_equal("ctrl+shift+end", {"key", KC_END + KM_CONTROL + KM_SHIFT, KM_CONTROL + KM_SHIFT}, key_of(ESC & "[1;6F"))
test_equal("delete", {"key", KC_DELETE, 0}, key_of(ESC & "[3~"))
test_equal("ctrl+delete", {"key", KC_DELETE + KM_CONTROL, KM_CONTROL}, key_of(ESC & "[3;5~"))
test_equal("F1", {"key", KC_F1, 0}, key_of(ESC & "OP"))
test_equal("F5", {"key", KC_F5, 0}, key_of(ESC & "[15~"))
test_equal("F12", {"key", KC_F12, 0}, key_of(ESC & "[24~"))
test_equal("shift+tab", {"key", KC_BACK_TAB, KM_SHIFT}, key_of(ESC & "[Z"))
test_equal("alt+x", {"key", 'x', KM_ALT}, key_of(ESC & "x"))
test_equal("alt+up", {"key", KC_UP + KM_ALT, KM_ALT}, key_of(ESC & "[1;3A"))
test_equal("an unknown code is left out", {}, parsed(ESC & "[99;99y"))
test_equal("several", 3, length(parsed("ab" & ESC & "[A" & "c")))

-- pasting
test_equal("paste", {event(kind => "paste", text => "a\nb\nc")}, parsed(ESC & "[200~a\r\nb\rc" & ESC & "[201~"))
sequence part = parse_input(ESC & "[200~one", 0)
test_equal("half a paste", {}, part[1])
test_equal("the other half", {event(kind => "paste", text => "one two"), event(kind => "text", text => "x")},
	parsed(part[2] & " two" & ESC & "[201~x"))
test_equal("many lines at once are a paste", "paste", parsed("first line of it\rsecond line of it\r")[1].kind)

-- mouse
event m = parsed(ESC & "[<0;10;5M")[1]
test_equal("press", {"mouse", "press", "left", 5, 10, 1}, {m.kind, m.action, m.button, m.row, m.column, m.clicks})
m = parsed(ESC & "[<0;10;5M")[1]
test_equal("double click", 2, m.clicks)
m = parsed(ESC & "[<0;10;5m")[1]
test_equal("release", "release", m.action)
m = parsed(ESC & "[<36;11;5M")[1]
test_equal("drag with shift", {"drag", "left", KM_SHIFT}, {m.action, m.button, m.modifiers})
m = parsed(ESC & "[<65;1;1M")[1]
test_equal("wheel", {"wheel", "down"}, {m.action, m.button})

-- drawing
screen_open_test(4, 10)
test_equal("size", {4, 10}, screen_size())
screen_write(1, 3, "Hello")
screen_write(2, 8, "cut off")
screen_write(3, -1, "abcdef")
screen_write(9, 1, "nowhere")
test_equal("text", {"  Hello", "       cut", "cdef", ""}, screen_text())
screen_write(4, 1, "中文x")
test_equal("wide", "中文x", screen_text()[4])
screen_write(4, 2, "a")
test_equal("half of a wide one is replaced", " a文x", screen_text()[4])
screen_write(4, 1, "e" & #301 & "f  ")
test_equal("a mark on a letter", "e" & #301 & "f  x", screen_text()[4])
test_equal("width", 6, text_width("ab中文"))
integer bold = screen_style("bold red on #102030")
test_equal("the same style", bold, screen_style("bold red on #102030"))
screen_fill(1, 2, 2, 3, bold)
test_equal("fill", {"    llo", 0, bold, bold, bold, 0}, {screen_text()[1]} & screen_styles()[1][1..5])
screen_show()

integer caught = 0
try
	screen_style("blod")
catch e
	caught = match("blod", e["message"]) > 0
end try
test_true("a wrong style", caught)
for words in {"on bold red", "bright underline", "bold on", "bright #102030"} do
	caught = 0
	try
		screen_style(words)
	catch e
		caught = match(words, e["message"]) > 0
	end try
	test_true("a wrong style: " & words, caught)
end for

-- events without a terminal
push_event(event(kind => "text", text => "q"))
test_equal("an event", "q", next_event().text)
test_equal("no event", "none", next_event().kind)

set_clipboard("für\nalle")
test_equal("clipboard", "für\nalle", get_clipboard())
screen_close()

test_report()
