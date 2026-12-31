--****
-- == Windows and Buttons (experimental)
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Programs with windows, on Windows, Linux and macOS: buttons, text, lists,
-- tables, menus and dialogs, all of them the system's own.
--
-- **This library is experimental.** Its routines may still change from one
-- release to the next, and it may be replaced by one built on something else.
-- Try it, and say what is missing.
--
-- It needs IUP 4.2, which does not come with Neuphoria. The file
-- ##demo/iup/README.md## says where to get it. [[:gui_available]] tells
-- whether it is there.
--
-- <eucode>
-- include iup/gui.e
--
-- atom name = gui:text_box()
-- atom answer = gui:static_text("Type your name")
--
-- procedure greet(atom button)
--     gui:set_text(answer, "Hello, " & gui:text_of(name) & "!")
-- end procedure
--
-- atom win = gui:window("Greeting", gui:column({
--     gui:row({name, gui:button("Greet", greet)}),
--     answer}))
-- gui:show(win)
-- gui:run()
-- </eucode>
--
-- === How it works
--
-- Every part of a window is an **element**, an atom. [[:column]] and [[:row]]
-- put elements below or beside each other; the window becomes as large as they
-- need. Give your own sizes only where you must: text has another size on
-- every system and screen.
--
-- [[:run]] shows the windows until the last one is closed. Meanwhile your
-- routines are called when something happens: a button is pressed, a text
-- changes. See [[:on]].
--
-- === Work that takes time
--
-- While one of your routines runs, the windows stand still. So let it do
-- little, and start a job for the rest, with [[:async]]. Jobs go on while the
-- windows are up, and also while a menu or a dialog is open. A job may change
-- the windows:
--
-- <eucode>
-- procedure fetch(atom status)
--     sequence page = http_get("https://example.com")
--     gui:set_text(status, "done")
-- end procedure
--
-- procedure on_fetch(atom button)
--     async(fetch, {status})
-- end procedure
-- </eucode>
--
-- A job that calculates for long calls ##task_yield## now and then. While a job
-- shows a dialog of its own, the other jobs wait.

namespace gui

include std/convert.e
include std/dll.e
include std/error.e
include std/machine.e
include std/map.e
include std/sequence.e
include std/task.e
include std/text.e
include iup/iup.e

--****
-- === Constants

--**
-- What can happen to an element, for [[:on]].
--
-- |= event            |= happens to       |= more parameters of your routine |
-- | ##CLICKED##       | a button, a check box, a menu item | |
-- | ##CHANGED##       | a text or check box, a list | |
-- | ##ENTERED##       | a text box: the Enter key | |
-- | ##CARET_MOVED##   | a text box         | line, column; both from 1 |
-- | ##CELL_CHOSEN##   | a table            | row, column |
-- | ##FILE_DROPPED##  | a window, a text box | the file's name; once for each file |
-- | ##KEY_PRESSED##   | a window, or an element that the user can be in | the key |
-- | ##CLOSING##       | a window           | |

public constant
	CLICKED      = "ACTION",
	CHANGED      = "VALUECHANGED_CB",
	ENTERED      = "K_CR",
	CARET_MOVED  = "CARET_CB",
	CELL_CHOSEN  = "ENTERITEM_CB",
	FILE_DROPPED = "DROPFILES_CB",
	KEY_PRESSED  = "K_ANY",
	CLOSING      = "CLOSE_CB"

--**
-- Keys without a character, for ##KEY_PRESSED##. A key with one is its character,
-- such as ##'a'##, ##'A'## or ##'+'##. The others are in ##iup/iup.e##: ##K_F1## is
-- F1, ##K_cS## is Ctrl+S.

public constant
	KEY_ENTER     = K_CR,
	KEY_ESCAPE    = K_ESC,
	KEY_BACKSPACE = K_BS,
	KEY_DELETE    = K_DEL,
	KEY_LEFT      = K_LEFT,
	KEY_RIGHT     = K_RIGHT,
	KEY_UP        = K_UP,
	KEY_DOWN      = K_DOWN,
	KEY_HOME      = K_HOME,
	KEY_END       = K_END,
	KEY_PAGE_UP   = K_PGUP,
	KEY_PAGE_DOWN = K_PGDN

--**
-- Answers of [[:ask]].

public constant
	CANCEL = 0,
	NO     = 1,
	YES    = 2

constant TICK_MS = 10          -- how often jobs get their turn
constant TICK_WORK = 0.008     -- how long they may go on then

integer started = 0
integer to_front = 1           -- to do yet: bring the program to the front
integer has_edit_items = 0     -- edit_items() was used
atom ticker = 0
atom loop_task = -1            -- the task that waits in IUP's own loop
map:map kinds = map:new()      -- element -> IUP's name for what it is
map:map handlers = map:new()   -- element -> map of event -> {routine, {its value} or {}}
sequence open_windows = {}
sequence closed_windows = {}   -- to be taken away later
sequence old_elements = {}     -- the same, for what set_elements() took out
integer at_work = 0            -- how many routines of the user are running

function c_text(atom p)
	if p = 0 then
		return ""
	end if
	return peek_string(p)
end function

-- IUP keeps the address it is given, except by the calls with Str in their
-- names. The text at an address of ours is soon gone, so only those will do.
procedure put(atom el, sequence name, object value)
	if atom(value) then
		if integer(value) then
			value = sprintf("%d", value)
		else
			value = sprintf("%.10g", value)
		end if
	end if
	IupSetStrAttribute(el, name, value)
end procedure

procedure check_routine(object rid, sequence what)
	if not routine(rid) then
		error:crash("gui:%s: there is no such routine", {what})
	end if
end procedure

-- What a routine gets if you give it no value of your own: a value that nobody
-- else can have.
function no_value()
	return 0
end function

-- Elements that set_elements() took out cannot be destroyed at once: one of them
-- may be the button whose routine did it, and the system is not done with that.
procedure destroy_old()
	for i = 1 to length(old_elements) do
		IupDestroy(old_elements[i])
	end for
	old_elements = {}
end procedure

-- Gives the jobs their turn. The C calls of two tasks may not end in another
-- order than the opposite of how they began, so only the task that was first
-- to wait in IUP lets others run from there.
function on_tick(atom ih)
	ifdef OSX then
		if to_front and length(open_windows) then
			-- macOS leaves a new program behind the others, and does this only
			-- once its loop is going
			to_front = 0
			put(open_windows[$], "BRINGFRONT", "YES")
		end if
	end ifdef
	if at_work = 0 and length(old_elements) then
		destroy_old()
	end if
	if task_self() = loop_task then
		atom until_ = time() + TICK_WORK, before = time(), now
		while 1 do
			task_yield()
			now = time()
			-- go on while there is work: a turn with none takes no time
			if now >= until_ or now - before < 0.0002 then
				exit
			end if
			before = now
		end while
	end if
	return IUP_DEFAULT
end function

ifdef OSX then
	-- IUP 4.2.0's table takes Cmd+C and Cmd+V from every other element of its
	-- window. This gives it back the method of the system's table, which does
	-- not; edit_items() copies from a table instead.
	procedure free_table_keys()
		atom objc = open_dll("/usr/lib/libobjc.A.dylib")
		if objc = 0 then
			return
		end if
		integer named = define_c_func(objc, "objc_getClass", {C_POINTER}, C_POINTER),
			selector = define_c_func(objc, "sel_registerName", {C_POINTER}, C_POINTER),
			method = define_c_func(objc, "class_getInstanceMethod", {C_POINTER, C_POINTER}, C_POINTER),
			code = define_c_func(objc, "class_getMethodImplementation", {C_POINTER, C_POINTER}, C_POINTER),
			set_code = define_c_func(objc, "method_setImplementation", {C_POINTER, C_POINTER}, C_POINTER)
		atom table_name = allocate_string("IupCocoaTableView"),
			system_name = allocate_string("NSTableView"),
			key_name = allocate_string("performKeyEquivalent:"),
			ours = c_func(named, {table_name}),
			system_class = c_func(named, {system_name}),
			key_method = c_func(selector, {key_name})
		if ours and system_class then
			c_func(set_code, {c_func(method, {ours, key_method}), c_func(code, {system_class, key_method})})
		end if
		free(table_name)
		free(system_name)
		free(key_name)
	end procedure
end ifdef

procedure start()
	if started then
		return
	end if
	if not iup_has() then
		error:crash("This program needs IUP 4.2, a library for windows and buttons. " &
			"demo/iup/README.md in Neuphoria's folder says how to get it.")
	end if
	if IupOpen(0, 0) = IUP_ERROR then
		error:crash("gui: no window can be opened here (is there a display?)")
	end if
	started = 1
	ifdef OSX then
		free_table_keys()
	end ifdef
	IupSetStrGlobal("UTF8MODE", "YES")
	IupSetStrGlobal("UTF8MODE_FILE", "YES")
	ticker = IupTimer()
	IupSetInt(ticker, "TIME", TICK_MS)
	IupSetCallback(ticker, "ACTION_CB", call_back(on_tick, {C_POINTER}, C_INT))
end procedure

-- before and after the program waits in IUP
function enter_loop()
	integer first = loop_task = -1
	if first then
		loop_task = task_self()
		put(ticker, "RUN", "YES")
	end if
	return first
end function

procedure leave_loop(integer first)
	if first then
		put(ticker, "RUN", "NO")
		loop_task = -1
	end if
end procedure

-- a new element
function made(atom el)
	if el = 0 then
		error:crash("gui: IUP could not make this")
	end if
	-- the address may be that of an element that is gone
	map:put(handlers, el, map:new())
	map:put(kinds, el, c_text(IupGetClassName(el)))
	return el
end function

function filled(atom box, sequence children)
	for i = 1 to length(children) do
		IupAppend(box, children[i])
	end for
	return made(box)
end function

--****
-- === Events

function handler_of(atom el, sequence event)
	if not map:has(handlers, el) then
		return {}
	end if
	return map:get(map:get(handlers, el), event, {})
end function

-- asks the function for an event, if there is one
function answer_to(atom el, sequence event, sequence more, integer otherwise)
	sequence handler = handler_of(el, event)
	if length(handler) = 0 then
		return otherwise
	end if
	at_work += 1
	object answer = call_func(handler[1], el & more & handler[2])
	at_work -= 1
	return not equal(answer, 0)
end function

-- calls the routine for an event, if there is one
procedure happened(atom el, sequence event, sequence more = {})
	sequence handler = handler_of(el, event)
	if length(handler) then
		at_work += 1
		call_proc(handler[1], el & more & handler[2])
		at_work -= 1
	end if
end procedure

function on_clicked(atom el)
	happened(el, CLICKED)
	return IUP_DEFAULT
end function

function on_changed(atom el)
	happened(el, CHANGED)
	return IUP_DEFAULT
end function

function on_entered(atom el, integer key)
	happened(el, ENTERED)
	return IUP_IGNORE
end function

function on_caret(atom el, integer line, integer col, integer pos)
	happened(el, CARET_MOVED, {line, col})
	return IUP_DEFAULT
end function

function on_cell(atom el, integer line, integer col)
	happened(el, CELL_CHOSEN, {line, col})
	return IUP_DEFAULT
end function

function on_dropped(atom el, atom file, integer left, integer x, integer y)
	happened(el, FILE_DROPPED, {c_text(file)})
	return IUP_DEFAULT
end function

function on_key(atom el, atom key)
	-- the keys on the right of a keyboard have numbers of their own: the same as the
	-- others are in the last 7 bits
	if key = #FF8D or key = #FFBD or (key >= #FFAA and key <= #FFB9) then
		key = and_bits(key, #7F)
	end if
	if answer_to(el, KEY_PRESSED, {key}, 0) then
		return IUP_IGNORE
	end if
	return IUP_CONTINUE -- to what the element is in, and then to the system
end function

procedure note_closed(atom win)
	integer at = find(win, open_windows)
	if at then
		open_windows = eu:remove(open_windows, at)
		closed_windows &= win
	end if
end procedure

function on_closing(atom win)
	if not answer_to(win, CLOSING, {}, 1) then
		return IUP_IGNORE
	end if
	note_closed(win)
	return IUP_DEFAULT -- IUP hides it, and ends its loop after the last one
end function

-- each event, and how many parameters your routine has for it
constant EVENTS = {
	{CLICKED,      on_clicked, {C_POINTER}, 1},
	{CHANGED,      on_changed, {C_POINTER}, 1},
	{ENTERED,      on_entered, {C_POINTER, C_INT}, 1},
	{CARET_MOVED,  on_caret,   {C_POINTER, C_INT, C_INT, C_INT}, 3},
	{CELL_CHOSEN,  on_cell,    {C_POINTER, C_INT, C_INT}, 3},
	{FILE_DROPPED, on_dropped, {C_POINTER, C_POINTER, C_INT, C_INT, C_INT}, 2},
	{KEY_PRESSED,  on_key,     {C_POINTER, C_UINT}, 2},
	{CLOSING,      on_closing, {C_POINTER}, 1}
}
sequence c_routines = repeat(0, length(EVENTS)) -- made when first needed

procedure listen(atom el, sequence event)
	for i = 1 to length(EVENTS) do
		if equal(EVENTS[i][1], event) then
			if c_routines[i] = 0 then
				c_routines[i] = call_back(EVENTS[i][2], EVENTS[i][3], C_INT)
			end if
			IupSetCallback(el, event, c_routines[i])
			return
		end if
	end for
	error:crash("gui:on: there is no event \"%s\"", {event})
end procedure

constant M_ROUTINE_INFO = 114

-- finds a routine with the wrong parameters now, and not at the first click
procedure check_parameters(object rid, sequence event, integer has_value)
	object info = machine_func(M_ROUTINE_INFO, rid)
	if atom(info) then
		return
	end if
	for i = 1 to length(EVENTS) do
		if equal(EVENTS[i][1], event) and info[2] != EVENTS[i][4] + has_value then
			sequence why = ""
			if has_value then
				why = ", the last for the value you gave"
			end if
			error:crash("gui: %s() is called here with %d argument(s)%s, but it has %d parameter(s)",
				{info[3], EVENTS[i][4] + has_value, why, info[2]})
		end if
	end for
end procedure

--**
-- has a routine of yours called when something happens to an element.
--
-- Parameters:
--   # ##el## : the element
--   # ##event## : ##CLICKED##, ##CHANGED##, ##ENTERED##, ##CARET_MOVED##,
--     ##CELL_CHOSEN##, ##FILE_DROPPED##, ##KEY_PRESSED## or ##CLOSING##
--   # ##rid## : a procedure. Its first parameter is the
--     element; some events have more, see above. For ##CLOSING## it is a
--     function, which returns 1 if the window may close and 0 if not. For
--     ##KEY_PRESSED## it is a function too. It returns 1 if it used the key, and 0
--     if the key has to do what it always does.
--   # ##value## : anything; your routine gets it as its last parameter. Without
--     it, the routine has no such parameter.
--
-- Comments:
--   Use ##value## if many elements have the same routine, so that it knows what
--   each is for. [[:button]], [[:check_box]] and the others that take a routine
--   take a value too. In a list that can change, give the number that the thing
--   has in your data, not the number of the row: that is another one as soon as
--   a row above it is gone.
--
--   ##KEY_PRESSED## of a window has the keys of everything in it, but what the user
--   types in a text box comes there as well. The Enter key and the space bar press
--   the button that the user is in, before anything else. A button that must leave
--   the user where they are, as on a calculator, has
--   ##gui:set_attribute(el, "CANFOCUS", "NO")## before the window is shown.
--
--   An element has one routine for each event; a second call replaces the
--   first. Set ##FILE_DROPPED## before you show the window.
--
-- Example 1:
-- <eucode>
-- function may_close(atom win)
--     return gui:ask("Really stop?", "Work", "YESNO", win) = gui:YES
-- end function
-- gui:on(win, gui:CLOSING, may_close)
-- </eucode>

public procedure on(atom el, sequence event, object rid, object value = no_value)
	check_routine(rid, "on")
	if not map:has(handlers, el) then
		error:crash("gui:on: this is not an element")
	end if
	if equal(event, CLICKED) and equal(map:get(kinds, el, ""), "toggle") then
		event = CHANGED -- IUP's other event for a check box has one parameter more
	end if
	sequence values = {}
	if not equal(value, no_value) then
		values = {value}
	end if
	check_parameters(rid, event, length(values))
	map:map all = map:get(handlers, el)
	map:put(all, event, {rid, values})
	map:put(handlers, el, all)
	listen(el, event)
end procedure

--****
-- === Elements

--**
-- makes a text that the user cannot change.

public function static_text(sequence text = "")
	start()
	atom el = made(IupLabel(text))
	put(el, "EXPAND", "HORIZONTAL")
	return el
end function

--**
-- makes a button. ##rid## is the routine that is called when it is pressed;
-- its parameter is the button. If you give a ##value##, that is its second
-- parameter.
--
-- Example 1:
-- <eucode>
-- procedure on_digit(atom button, integer digit)
--     gui:set_text(display, gui:text_of(display) & ('0' + digit))
-- end procedure
--
-- sequence digits = {}
-- for i = 0 to 9 do
--     digits &= gui:button(sprintf("%d", i), on_digit, i)
-- end for
-- </eucode>

public function button(sequence text, object rid, object value = no_value)
	check_routine(rid, "button")
	start()
	atom el = made(IupButton(text))
	put(el, "PADDING", "8x2")
	on(el, CLICKED, rid, value)
	return el
end function

--**
-- makes a box to tick. ##rid##, if you give one, is called when it changes.
-- See [[:is_ticked]]. For ##value##, see [[:on]].

public function check_box(sequence text, object rid = -1, object value = no_value)
	start()
	atom el = made(IupToggle(text))
	if not equal(rid, -1) then
		on(el, CHANGED, rid, value)
	end if
	return el
end function

--**
-- makes a box for one line of text. ##rid##, if you give one, is called when
-- the user changes the text. For ##value##, see [[:on]].

public function text_box(sequence text = "", object rid = -1, object value = no_value)
	start()
	atom el = made(IupText())
	put(el, "EXPAND", "HORIZONTAL")
	put(el, "VALUE", text)
	if not equal(rid, -1) then
		on(el, CHANGED, rid, value)
	end if
	return el
end function

--**
-- makes a box for many lines of text. They end with ##"\n"##, on Windows too.
--
-- Parameters:
--   # ##text## : what is in it at first
--   # ##rid## : the routine that is called when the user changes the text, or -1
--   # ##wrap## : 1 to break long lines at the edge, 0 to let them go on. This
--     cannot be changed later.
--   # ##value## : for the routine; see [[:on]]

public function text_area(sequence text = "", object rid = -1, integer wrap = 0, object value = no_value)
	start()
	atom el = IupText()
	put(el, "MULTILINE", "YES")
	put(el, "APPENDNEWLINE", "NO")
	if wrap then
		put(el, "WORDWRAP", "YES")
	end if
	put(el, "EXPAND", "YES")
	put(el, "VISIBLECOLUMNS", 40)
	put(el, "VISIBLELINES", 10)
	put(el, "VALUE", text)
	made(el)
	if not equal(rid, -1) then
		on(el, CHANGED, rid, value)
	end if
	return el
end function

--**
-- makes a list to choose one line from. See [[:set_items]] and [[:chosen]].
--
-- Parameters:
--   # ##items## : a sequence of texts
--   # ##rid## : the routine that is called when the user chooses, or -1
--   # ##drop_down## : 1 for a list that opens when it is clicked
--   # ##value## : for the routine; see [[:on]]

public function list_box(sequence items = {}, object rid = -1, integer drop_down = 0, object value = no_value)
	start()
	atom el = IupList()
	if drop_down then
		put(el, "DROPDOWN", "YES")
	else
		put(el, "EXPAND", "YES")
	end if
	made(el)
	set_items(el, items)
	if not equal(rid, -1) then
		on(el, CHANGED, rid, value)
	end if
	return el
end function

--**
-- makes a table. ##titles## has the text above each column. See [[:set_rows]].

public function table(sequence titles)
	start()
	atom el = made(IupTable())
	IupSetInt(el, "NUMCOL", length(titles))
	IupSetInt(el, "NUMLIN", 0)
	put(el, "EXPAND", "YES")
	for i = 1 to length(titles) do
		IupSetStrAttributeId(el, "TITLE", i, titles[i])
	end for
	return el
end function

--**
-- makes a bar that shows how far some work is. See [[:set_progress]].

public function progress_bar()
	start()
	atom el = made(IupProgressBar())
	put(el, "EXPAND", "HORIZONTAL")
	return el
end function

--**
-- makes an empty place that takes all the room that is left. It pushes the
-- elements after it to the end of a row or a column.

public function space()
	start()
	return made(IupFill())
end function

--**
-- puts elements beside each other.

public function row(sequence elements)
	start()
	atom el = filled(IupHbox(0), elements)
	put(el, "NGAP", 8)
	put(el, "ALIGNMENT", "ACENTER")
	return el
end function

--**
-- puts elements below each other.

public function column(sequence elements)
	start()
	atom el = filled(IupVbox(0), elements)
	put(el, "NGAP", 8)
	return el
end function

-- a size on a screen at 100%, in this screen's own dots; 0 is for no size
function size_here(integer width, integer height)
	atom scale = 1
	ifdef WINDOWS then
		-- elsewhere the system does this
		scale = IupGetInt(0, "SCREENDPI") / 96
	end ifdef
	sequence size = "x"
	if width then
		size = sprintf("%d", floor(width * scale)) & size
	end if
	if height then
		size &= sprintf("%d", floor(height * scale))
	end if
	return size
end function

--**
-- makes a box that scrolls: it shows a part of an element that has no room.
--
-- Parameters:
--   # ##content## : an element, mostly a [[:column]]
--   # ##width##, ##height## : the size that it has at least, on a screen at 100%.
--     It takes the room that is left in the window.
--
-- See Also:
--   [[:set_elements]]

public function scroll_box(atom content, integer width = 200, integer height = 150)
	start()
	atom el = made(IupScrollBox(content))
	put(el, "RASTERSIZE", size_here(width, height))
	put(el, "EXPAND", "YES")
	return el
end function

-- a size such as "480x59" as two numbers
function two_numbers(sequence size)
	sequence parts = split(size, 'x')
	if length(parts) != 2 then
		return {0, 0}
	end if
	return {to_number(parts[1]), to_number(parts[2])}
end function

-- makes a window as large as its elements need, if it is smaller
procedure grow(atom win)
	-- The window's own NATURALSIZE is no less than a size it was given, and says
	-- nothing about its elements.
	sequence now = two_numbers(get_attribute(win, "RASTERSIZE")),
		inside = two_numbers(get_attribute(win, "CLIENTSIZE")),
		needed = two_numbers(get_attribute(IupGetChild(win, 0), "NATURALSIZE")) - inside
	if needed[1] <= 0 and needed[2] <= 0 then
		return
	end if
	for i = 1 to 2 do
		if needed[i] > 0 then
			now[i] += needed[i]
		end if
	end for
	put(win, "RASTERSIZE", sprintf("%dx%d", now))
	IupRefresh(win)
end procedure

-- Windows draws after every element that is made or moved. This has it wait, and
-- draw once at the end, which takes half the time for a long list.
ifdef WINDOWS then
	constant user32 = open_dll("user32.dll"),
		SendMessage = define_c_func(user32, "SendMessageW", {C_POINTER, C_UINT, C_POINTER, C_POINTER}, C_POINTER),
		RedrawWindow = define_c_func(user32, "RedrawWindow", {C_POINTER, C_POINTER, C_POINTER, C_UINT}, C_INT),
		IsWindowVisible = define_c_func(user32, "IsWindowVisible", {C_POINTER}, C_INT),
		WM_SETREDRAW = #0B,
		RDW_ALL = #585 -- invalidate, erase, the frame and the elements too, now
end ifdef

-- returns what draw_again() needs
function stop_drawing(atom win)
	ifdef WINDOWS then
		if win then
			atom handle = IupGetAttribute(win, "WID")
			-- to draw again would show a window that is hidden
			if handle and c_func(IsWindowVisible, {handle}) then
				c_func(SendMessage, {handle, WM_SETREDRAW, 0, 0})
				return handle
			end if
		end if
	end ifdef
	return 0
end function

procedure draw_again(atom handle)
	ifdef WINDOWS then
		if handle then
			c_func(SendMessage, {handle, WM_SETREDRAW, 1, 0})
			c_func(RedrawWindow, {handle, 0, 0, RDW_ALL})
		end if
	end ifdef
end procedure

-- An element is about to go, and those in it: no more events. Only what the
-- system has of it is still there.
procedure forget(atom el)
	atom child = IupGetChild(el, 0)
	while child do
		forget(child)
		child = IupGetBrother(child)
	end while
	map:remove(handlers, el)
	map:remove(kinds, el)
end procedure

--**
-- puts other elements in a row or a column, also while the window is up.
--
-- Parameters:
--   # ##box## : what [[:row]] or [[:column]] gave you
--   # ##elements## : all that has to be in it now
--
-- Comments:
--   An element that was in the box and is not in ##elements## is gone: do not use
--   it again. The others stay as they are, but get the places they have in
--   ##elements##.
--
--   The routine of a button can take out the button itself.
--
--   The window becomes larger if it must. If there can be many elements, put the
--   box in a [[:scroll_box]] instead.
--
--   **Keep the rows that did not change**, and give them again: that is many times
--   as fast as making all of them anew. ##demo/iup/people.neu## shows how.
--
--   This is for tens of rows, or a few hundred. For more, show a part of them, or
--   use a [[:table]].
--
-- Example 1:
-- <eucode>
-- atom list = gui:column({})
--
-- procedure show_people()
--     sequence rows = {}
--     for p in people do
--         rows &= gui:row({
--             gui:static_text(p.name),
--             gui:button("Delete", on_delete, p.id)})
--     end for
--     gui:set_elements(list, rows)
-- end procedure
--
-- atom win = gui:window("People", gui:scroll_box(list), 300, 400)
-- </eucode>

public procedure set_elements(atom box, sequence elements)
	if not find(map:get(kinds, box, ""), {"vbox", "hbox"}) then
		error:crash("gui:set_elements: this is not a row or a column")
	end if
	for i = 1 to length(elements) do
		if not map:has(kinds, elements[i]) then
			error:crash("gui:set_elements: element %d is not an element, or it is gone", {i})
		end if
	end for
	atom win = IupGetDialog(box), paused = stop_drawing(win)
	atom child = IupGetChild(box, 0)
	while child do
		atom next = IupGetBrother(child)
		if map:has(kinds, child) and not find(child, elements) then
			forget(child)
			put(child, "FLOATING", "YES")
			put(child, "VISIBLE", "NO")
			old_elements &= child
		end if
		child = next
	end while
	integer is_up = IupGetAttribute(box, "WID") != 0
	for i = 1 to length(elements) do
		if IupGetParent(elements[i]) then
			IupReparent(elements[i], box, 0) -- to the end
		else
			IupAppend(box, elements[i])
			if is_up then
				IupMap(elements[i])
			end if
		end if
	end for
	if loop_task = -1 then
		destroy_old()
	end if
	if win then
		IupRefresh(win)
		if is_up then
			grow(win)
		end if
	end if
	draw_again(paused)
end procedure

--****
-- === What elements show

-- the attribute that has an element's text
function text_name(atom el)
	if equal(map:get(kinds, el, ""), "text") then
		return "VALUE"
	end if
	return "TITLE"
end function

--**
-- returns the text of an element: what is in a text box, what is on a button,
-- a window's title.

public function text_of(atom el)
	return c_text(IupGetAttribute(el, text_name(el)))
end function

--**
-- changes the text of an element. This does not call the routine for
-- ##CHANGED##, which is for what the user does.

public procedure set_text(atom el, sequence text)
	put(el, text_name(el), text)
end procedure

--**
-- tells whether a check box or a menu item is ticked.

public function is_ticked(atom el)
	return equal(c_text(IupGetAttribute(el, "VALUE")), "ON")
end function

--**
-- ticks a check box or a menu item, or takes the tick away.

public procedure set_ticked(atom el, integer yes)
	if yes then
		put(el, "VALUE", "ON")
	else
		put(el, "VALUE", "OFF")
	end if
end procedure

--**
-- gives a list other lines. None is chosen then.

public procedure set_items(atom el, sequence items)
	IupSetStrAttributeId(el, "", 1, 0) -- this empties it
	for i = 1 to length(items) do
		IupSetStrAttributeId(el, "", i, items[i])
	end for
	put(el, "VALUE", 0) -- macOS chooses the first by itself
end procedure

--**
-- returns the number of the line that is chosen in a list, or 0.

public function chosen(atom el)
	return IupGetInt(el, "VALUE")
end function

--**
-- chooses a line of a list by its number; 0 for none.

public procedure choose(atom el, integer item)
	put(el, "VALUE", item)
end procedure

--**
-- gives a table its rows. Each is a sequence with a text for each column.

public procedure set_rows(atom el, sequence rows)
	IupSetInt(el, "NUMLIN", length(rows))
	for i = 1 to length(rows) do
		for j = 1 to length(rows[i]) do
			IupSetStrAttributeId2(el, "", i, j, rows[i][j])
		end for
	end for
end procedure

--**
-- shows on a progress bar how much is done, from 0 to 1.

public procedure set_progress(atom el, atom part)
	put(el, "VALUE", part)
end procedure

--**
-- lets the user use an element, or makes it gray.

public procedure enable(atom el, integer yes = 1)
	if yes then
		put(el, "ACTIVE", "YES")
	else
		put(el, "ACTIVE", "NO")
	end if
end procedure

--**
-- shows an element of a window, or hides it. The others take its room.

public procedure set_visible(atom el, integer yes)
	if yes then
		put(el, "FLOATING", "NO")
		put(el, "VISIBLE", "YES")
	else
		put(el, "FLOATING", "YES")
		put(el, "VISIBLE", "NO")
	end if
	atom win = IupGetDialog(el)
	if win then
		IupRefresh(win)
	end if
end procedure

--**
-- has an element get what the user types.

public procedure focus(atom el)
	IupSetFocus(el)
end procedure

--**
-- sets the size of an element's letters, in points.

public procedure set_font_size(atom el, integer points)
	put(el, "FONTSIZE", points)
end procedure

--**
-- sets an attribute of IUP itself, for all that has no routine here.
-- ##value## is a text or a number. IUP's manual lists the attributes. If this
-- library is ever built on something else, these calls will not work.

public procedure set_attribute(atom el, sequence name, object value)
	put(el, name, value)
end procedure

--**
-- returns an attribute of IUP itself, as a text.

public function get_attribute(atom el, sequence name)
	return c_text(IupGetAttribute(el, name))
end function

--****
-- === Text boxes

--**
-- returns where the user is typing: the index in [[:text_of]] of what comes
-- after the caret. At the end of the text that is its length plus 1.

public function caret(atom el)
	return IupGetInt(el, "CARETPOS") + 1
end function

--**
-- returns which part of a text is selected: the index of its first and of its
-- last character. If nothing is, the first is that of [[:caret]] and the last
-- is one less.

public function selection(atom el)
	sequence places = get_attribute(el, "SELECTIONPOS") -- "3:7"; counted from 0
	integer colon = find(':', places)
	if colon = 0 then
		return {caret(el), caret(el) - 1}
	end if
	return {to_number(places[1 .. colon - 1]) + 1, to_number(places[colon + 1 .. $])}
end function

--**
-- selects the part of a text from index ##first## to ##last##, and brings it
-- into view. If ##last## is less than ##first##, nothing is selected and the
-- caret goes before ##first##. This works only while the window is shown, as do
-- [[:caret]] and [[:selection]].

public procedure select_text(atom el, integer first, integer last)
	integer from = first - 1 -- IUP counts from 0
	if last < first then
		put(el, "SELECTION", "NONE")
		put(el, "CARETPOS", from)
	else
		put(el, "CARETPOS", from)
		put(el, "SELECTIONPOS", sprintf("%d:%d", {from, last}))
	end if
	put(el, "SCROLLTOPOS", from)
end procedure

--**
-- returns the text that is selected, or ##""##.

public function selected_text(atom el)
	return c_text(IupGetAttribute(el, "SELECTEDTEXT"))
end function

--**
-- puts a text in place of what is selected, or where the caret is.

public procedure insert_text(atom el, sequence text)
	if length(selected_text(el)) then
		put(el, "SELECTEDTEXT", text)
	else
		put(el, "INSERT", text)
	end if
end procedure

--**
-- selects the whole text.

public procedure select_all(atom el)
	put(el, "SELECTION", "ALL")
end procedure

--**
-- puts what is selected on the clipboard, and with ##cut## takes it away.

public procedure copy(atom el, integer cut = 0)
	if cut then
		put(el, "CLIPBOARD", "CUT")
	else
		put(el, "CLIPBOARD", "COPY")
	end if
end procedure

--**
-- puts the clipboard's text in place of what is selected.

public procedure paste(atom el)
	put(el, "CLIPBOARD", "PASTE")
end procedure

--****
-- === Menus

--**
-- makes a line of a menu. ##rid## is called when the user chooses it.
--
-- Parameters:
--   # ##text## : its text. After a tab comes its key, which works without the
--     menu too: ##"Save\tCtrl+S"##. On macOS Ctrl is the Command key. A ##&##
--     stands before the letter that chooses it on Windows and Linux.
--   # ##rid## : a procedure; its parameter is the menu item
--   # ##value## : its second parameter, if you give one; see [[:on]]

public function menu_item(sequence text, object rid, object value = no_value)
	check_routine(rid, "menu_item")
	start()
	atom el = made(IupMenuItem(text))
	on(el, CLICKED, rid, value)
	return el
end function

--**
-- makes a line between groups of menu items.

public function menu_line()
	start()
	return made(IupMenuSeparator())
end function

-- the text box the user is in, or 0
function focused_text()
	atom el = IupGetFocus()
	if el and find(map:get(kinds, el, ""), {"text", "multiline"}) then
		return el
	end if
	return 0
end function

-- does something with the clipboard as if the user did it in the text box
procedure edit(sequence what)
	atom el = focused_text()
	if el then
		sequence before = text_of(el)
		put(el, "CLIPBOARD", what)
		if not equal(before, text_of(el)) then
			happened(el, CHANGED)
		end if
		return
	end if
	el = IupGetFocus()
	if equal(what, "COPY") and el and equal(map:get(kinds, el, ""), "table") then
		atom clipboard = IupClipboard()
		put(clipboard, "TEXT", get_attribute(el, get_attribute(el, "FOCUSCELL")))
		IupDestroy(clipboard)
	end if
end procedure

procedure on_cut(atom item)
	edit("CUT")
end procedure

procedure on_copy(atom item)
	edit("COPY")
end procedure

procedure on_paste(atom item)
	edit("PASTE")
end procedure

procedure on_select_all(atom item)
	atom el = focused_text()
	if el then
		select_all(el)
	end if
end procedure

--**
-- makes four menu items: Cut, Copy, Paste and Select All, with their usual
-- keys. They work in the text box the user is in; Copy also copies the chosen
-- cell of a table.
--
-- Comments:
--   On macOS those keys do nothing without such items. If a program there does
--   not use this function, [[:set_menus]] adds a menu "Edit" with them.
--
-- Example 1:
-- <eucode>
-- gui:menu("&Edit", gui:edit_items() & gui:menu_item("Clear", clear))
-- </eucode>

public function edit_items()
	has_edit_items = 1
	return {
		menu_item("Cu&t\tCtrl+X", on_cut),
		menu_item("&Copy\tCtrl+C", on_copy),
		menu_item("&Paste\tCtrl+V", on_paste),
		menu_item("Select &All\tCtrl+A", on_select_all)}
end function

--**
-- makes a menu from its items. A menu can be an item of another one.

public function menu(sequence text, sequence items)
	start()
	return made(IupSubmenu(text, filled(IupMenu(0), items)))
end function

--**
-- gives a window its menus. Do this before you show it.
--
-- Example 1:
-- <eucode>
-- gui:set_menus(win, {
--     gui:menu("&File", {
--         gui:menu_item("&Open...\tCtrl+O", on_open),
--         gui:menu_line(),
--         gui:menu_item("E&xit", on_exit)})})
-- </eucode>

public procedure set_menus(atom win, sequence menus)
	ifdef OSX then
		-- there the keys to copy and paste work only if a menu has them
		if not has_edit_items then
			integer place = 1
			if length(menus) then
				place = 2 -- after "File"
			end if
			menus = insert(menus, menu("Edit", edit_items()), place)
		end if
	end ifdef
	IupSetAttributeHandle(win, "MENU", filled(IupMenu(0), menus))
end procedure

--****
-- === Windows

--**
-- makes a window. Nothing is seen of it before [[:show]].
--
-- Parameters:
--   # ##title## : the text at its top
--   # ##content## : an element, mostly a [[:column]]
--   # ##width##, ##height## : its size on a screen at 100%, or 0 for as large
--     as its elements need

public function window(sequence title, atom content, integer width = 0, integer height = 0)
	start()
	atom win = made(IupDialog(content))
	put(win, "TITLE", title)
	if find(map:get(kinds, content, ""), {"vbox", "hbox"}) then
		put(content, "NMARGIN", "10x10")
	end if
	if width or height then
		put(win, "RASTERSIZE", size_here(width, height))
	end if
	listen(win, CLOSING)
	return win
end function

--**
-- shows a window, in the middle of the screen the first time.

public procedure show(atom win)
	IupShowXY(win, IUP_CENTER, IUP_CENTER)
	if not find(win, open_windows) then
		open_windows &= win
		integer at = find(win, closed_windows)
		if at then
			closed_windows = eu:remove(closed_windows, at)
		end if
	end if
end procedure

--**
-- closes a window, without asking the routine for ##CLOSING##.

public procedure close_window(atom win)
	note_closed(win)
	IupHide(win)
end procedure

--**
-- keeps the windows up, calls your routines and lets jobs go on, until the
-- last window is closed. Call it once, after you have shown the first window,
-- from the main part of the program.

public procedure run()
	start()
	if length(open_windows) = 0 then
		return
	end if
	integer first = enter_loop()
	IupMainLoop()
	leave_loop(first)
	if first then
		destroy_old()
	end if
	for i = 1 to length(closed_windows) do
		IupDestroy(closed_windows[i])
	end for
	closed_windows = {}
end procedure

--**
-- tells whether IUP is there, so that a program can do without it.

public function gui_available()
	return iup_has()
end function

--****
-- === Dialogs
--
-- These wait for the user. Jobs go on.

-- shows one of the system's dialogs, in front of win unless that is 0
procedure pop_up(atom dialog, atom win)
	if win then
		IupSetAttributeHandle(dialog, "PARENTDIALOG", win)
	end if
	integer first = enter_loop()
	IupPopup(dialog, IUP_CENTERPARENT, IUP_CENTERPARENT)
	leave_loop(first)
end procedure

function message_box(sequence kind, sequence buttons, sequence text, sequence title, atom win)
	start()
	atom d = IupMessageDlg()
	put(d, "DIALOGTYPE", kind)
	put(d, "BUTTONS", buttons)
	put(d, "TITLE", title)
	put(d, "VALUE", text)
	pop_up(d, win)
	integer response = IupGetInt(d, "BUTTONRESPONSE")
	IupDestroy(d)
	return response
end function

--**
-- shows a message with an OK button.
--
-- Parameters:
--   # ##text## : the message
--   # ##title## : the text at the top
--   # ##win## : the window that it belongs to, or 0
--   # ##is_error## : 1 to show it as an error

public procedure message(sequence text, sequence title = "", atom win = 0, integer is_error = 0)
	sequence kind = "INFORMATION"
	if is_error then
		kind = "ERROR"
	end if
	message_box(kind, "OK", text, title, win)
end procedure

--**
-- asks a question.
--
-- Parameters:
--   # ##text## : the question
--   # ##title## : the text at the top
--   # ##buttons## : ##"YESNOCANCEL"##, ##"YESNO"## or ##"OKCANCEL"##
--   # ##win## : the window that it belongs to, or 0
--
-- Returns:
--   ##YES## (for OK too), ##NO## or ##CANCEL##.

public function ask(sequence text, sequence title = "", sequence buttons = "YESNOCANCEL", atom win = 0)
	integer response = message_box("QUESTION", buttons, text, title, win)
	if response = 1 then
		return YES
	elsif response = 2 and not equal(buttons, "OKCANCEL") then
		return NO
	end if
	return CANCEL
end function

function file_dialog(sequence kind, sequence title, sequence filters, atom win, sequence name)
	start()
	atom d = IupFileDlg()
	put(d, "DIALOGTYPE", kind)
	put(d, "TITLE", title)
	if length(filters) then
		sequence all = ""
		for i = 1 to length(filters) do
			all &= filters[i][1] & "|" & filters[i][2] & "|"
		end for
		put(d, "EXTFILTER", all)
	end if
	if length(name) then
		put(d, "FILE", name)
	end if
	pop_up(d, win)
	sequence result = ""
	if IupGetInt(d, "STATUS") != -1 then
		result = c_text(IupGetAttribute(d, "VALUE"))
	end if
	IupDestroy(d)
	return result
end function

--**
-- lets the user choose a file to open.
--
-- Parameters:
--   # ##title## : the text at the top
--   # ##filters## : kinds of files, each a name and a pattern, such as
--     ##{{"Text files", "*.txt"}, {"All files", "*.*"}}##
--   # ##win## : the window that it belongs to, or 0
--
-- Returns:
--   The file's name with its folder, or ##""## if the user chose none.

public function open_file_dialog(sequence title = "Open", sequence filters = {}, atom win = 0)
	return file_dialog("OPEN", title, filters, win, "")
end function

--**
-- lets the user choose a name to save a file under. It asks before one that
-- exists is chosen. The parameters are those of [[:open_file_dialog]], and
-- ##name##, the name it suggests.

public function save_file_dialog(sequence title = "Save As", sequence filters = {}, atom win = 0, sequence name = "")
	return file_dialog("SAVE", title, filters, win, name)
end function
