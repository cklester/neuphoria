-- ned.e: the editor. ned.neu starts it.
--
-- How it works:
-- * A document is a file that is open: a list of lines, a cursor, and what can be undone.
-- * All changes to the text go through change(), which notes how to undo them.
-- * act_on() does what an event (a key, the mouse) asks for, and then draw() draws the
--   whole screen again. std/terminal.e sends only what is different to the terminal.
namespace ned

include std/console.e
include std/filesys.e
include std/io.e
include std/search.e
include std/sequence.e
include std/terminal.e
include std/text.e
include std/types.e
include std/unicode.e
include euphoria/tokenize.e as tok

ifdef WINDOWS then
	constant NATIVE_LINE_END = "\r\n"
elsedef
	constant NATIVE_LINE_END = "\n"
end ifdef

constant
	TAB_WIDTH = 4,          -- how wide a tab looks
	PROGRAM_FILES = {"neu", "e", "ex", "exw", "eu", "ew"},
	LONGEST_COLOURED = 2000 -- a longer line has no colours, to stay quick

record document
	string name = ""        -- "" if it was never saved
	sequence lines = {""}   -- without their ends
	string line_end = NATIVE_LINE_END
	integer bytes = 0       -- 1 if it is not UTF-8: each character is a byte
	integer mark = 0        -- 1 if it starts with a byte order mark
	object stamp = 0        -- how the file was on the disk when last seen
	string indent = "    "  -- what one step to the right is
	integer coloured = 0    -- 1 for a program in Neuphoria

	integer row = 1, column = 1          -- the cursor, before that character
	integer from_row = 0, from_column = 0 -- where the selection starts, 0 if there is none
	integer wish = 1        -- the place on the line to keep when moving up and down
	integer top = 1, left = 0 -- what is at the top left of the window

	sequence undos = {}, redos = {}
	integer saved = 0       -- how many undos there were when it was saved, or -1

	sequence states = {{0, 0}} -- for each line, whether it starts inside a comment or text
	integer error_row = 0   -- the line with an error
end record

document doc = document()       -- the one on the screen
sequence docs = {0}             -- all of them, with 0 in the place of doc
integer current = 1

string message = ""
integer leaving = 0             -- 1 to stop
integer follow = 1              -- 1 to scroll to the cursor
integer group = 0               -- changes with the same number are undone together
string last_action = ""         -- "typing" while a word is typed
string killed = ""              -- lines taken out with Ctrl+K, one after the other
string looked_for = "", replacement = ""
integer theme_number = 1        -- in THEMES
string interpreter = "neu"

-- Styles --------------------------------------------------------------------------------

enum NORMAL, COMMENT, KEYWORD, BUILTIN, STRING, NUMBER
enum PLAIN, HERE, SELECTED, WRONG

integer BAR, BAR_TAB, GUTTER, GUTTER_HERE, STATUS, HELP_BOX, HELP_KEY
sequence STYLES = {}            -- STYLES[where][what]

-- The colours of a theme:
--   text:  NORMAL, COMMENT, KEYWORD, BUILTIN, STRING, NUMBER
--   backs: PLAIN, HERE, SELECTED, WRONG
--   the rest: whole styles, for the parts around the text
record theme
	sequence name
	sequence text
	sequence backs
	sequence bar, bar_tab, gutter, gutter_here, status, help_box, help_key
end record

-- Ctrl+T goes through them in this order
constant THEMES = {
	theme(name => "dark",
		text => {"#d8dee9", "#7f8c98", "#82aaff", "#c792ea", "#c3e88d", "#f78c6c"},
		backs => {"#1b1f27", "#232936", "#3b4a66", "#5a2a32"},
		bar => "#9aa5b5 on #11141a", bar_tab => "bold #ffffff on #2f3a4d",
		gutter => "#4d5869 on #1b1f27", gutter_here => "#aab4c3 on #232936",
		status => "#d8dee9 on #2f3a4d",
		help_box => "#d8dee9 on #2f3a4d", help_key => "bold #c3e88d on #2f3a4d"),
	theme(name => "light",
		text => {"#24292f", "#6a737d", "#0550ae", "#8250df", "#116329", "#b35900"},
		backs => {"#ffffff", "#f1f4f8", "#b6d4fb", "#ffd7d5"},
		bar => "#57606a on #d8dee4", bar_tab => "bold #24292f on #ffffff",
		gutter => "#9aa3ad on #ffffff", gutter_here => "#24292f on #f1f4f8",
		status => "#24292f on #d8dee4",
		help_box => "#24292f on #e4eaf1", help_key => "bold #0550ae on #e4eaf1"),
	-- a monitor with one colour: only how bright it is differs
	theme(name => "green",
		text => {"#33e05a", "#1f8f3c", "#b6ffc4", "#7dfc98", "#58c474", "#9be8ac"},
		backs => {"#04120a", "#08200f", "#0f5526", "#4a4a08"},
		bar => "#1f9c42 on #020a05", bar_tab => "bold #04120a on #33e05a",
		gutter => "#17692d on #04120a", gutter_here => "#33e05a on #08200f",
		status => "#04120a on #2bc24e",
		help_box => "#33e05a on #0a2c15", help_key => "bold #b6ffc4 on #0a2c15"),
	theme(name => "amber",
		text => {"#ffb000", "#a87000", "#ffe3a3", "#ffcc55", "#d99a2b", "#f5cf85"},
		backs => {"#150c02", "#241604", "#5f3d08", "#661c08"},
		bar => "#b87c08 on #0c0701", bar_tab => "bold #150c02 on #ffb000",
		gutter => "#7a5206 on #150c02", gutter_here => "#ffb000 on #241604",
		status => "#150c02 on #e09a00",
		help_box => "#ffb000 on #332006", help_key => "bold #ffe3a3 on #332006"),
	-- the Commodore 64: light blue on blue in a light blue border, and its other colours.
	-- The light blue of the text is lighter than it was, to be easier to read.
	theme(name => "c64",
		text => {"#b0a8f5", "#9389de", "#edf171", "#84dbe0", "#a9ff9f", "#ffaa9c"},
		backs => {"#352879", "#40338a", "#1a1147", "#7a2436"},
		bar => "#1d1450 on #8a7fd8", bar_tab => "bold #ffffff on #352879",
		gutter => "#6c5eb5 on #352879", gutter_here => "#b0a8f5 on #40338a",
		status => "#1d1450 on #8a7fd8",
		help_box => "#d0cbff on #4a3c9a", help_key => "bold #edf171 on #4a3c9a")
}

procedure make_styles()
	theme t = THEMES[theme_number]
	BAR = screen_style(t.bar)
	BAR_TAB = screen_style(t.bar_tab)
	GUTTER = screen_style(t.gutter)
	GUTTER_HERE = screen_style(t.gutter_here)
	STATUS = screen_style(t.status)
	HELP_BOX = screen_style(t.help_box)
	HELP_KEY = screen_style(t.help_key)
	STYLES = {}
	for back in t.backs do
		sequence row = {}
		for colour in t.text do
			row &= screen_style(colour & " on " & back)
		end for
		STYLES = append(STYLES, row)
	end for
end procedure

-- Places in the text --------------------------------------------------------------------

function next_stop(integer at)
	return at + TAB_WIDTH - remainder(at, TAB_WIDTH)
end function

-- how many columns come before a place in a line
function columns_before(sequence line, integer column)
	integer at = 0
	for i = 1 to column - 1 do
		integer c = line[i]
		if c = '\t' then
			at = next_stop(at)
		elsif c < #0300 then
			at += 1
		else
			at += character_width(c)
		end if
	end for
	return at
end function

-- the place in a line that has so many columns before it
function place_at(sequence line, integer columns)
	integer at = 0
	for i = 1 to length(line) do
		integer c = line[i], after
		if c = '\t' then
			after = next_stop(at)
		else
			after = at + character_width(c)
		end if
		if after > columns then
			if c = '\t' and columns - at > after - columns then
				return i + 1 -- nearer to the end of the tab
			end if
			return i
		end if
		at = after
	end for
	return length(line) + 1
end function

function is_mark(integer c)
	return c >= #0300 and character_width(c) = 0
end function

function in_word(integer c)
	return t_alnum(c) or c = '_' or c > 127
end function

function has_selection()
	return doc.from_row != 0 and (doc.from_row != doc.row or doc.from_column != doc.column)
end function

-- the selection in order: {first row, column, last row, column}
function selection()
	sequence a = {doc.from_row, doc.from_column}, b = {doc.row, doc.column}
	if compare(a, b) > 0 then
		return b & a
	end if
	return a & b
end function

procedure no_selection()
	doc.from_row = 0
	doc.from_column = 0
end procedure

-- Moves the cursor. With select it takes the selection along.
procedure go(integer row, integer column, integer select = 0, integer keep_wish = 0)
	if not select then
		no_selection()
	elsif doc.from_row = 0 then
		doc.from_row = doc.row
		doc.from_column = doc.column
	end if
	integer count = length(doc.lines)
	if row < 1 then
		row = 1
	elsif row > count then
		row = count
	end if
	sequence line = doc.lines[row]
	if column < 1 then
		column = 1
	elsif column > length(line) + 1 then
		column = length(line) + 1
	end if
	while column > 1 and column <= length(line) and is_mark(line[column]) do
		column -= 1 -- not between a letter and the mark on it
	end while
	doc.row = row
	doc.column = column
	if not keep_wish then
		doc.wish = columns_before(line, column)
	end if
	last_action = ""
end procedure

-- Moves up or down, and stays as far to the right as it was
procedure go_lines(integer rows, integer select)
	integer row = doc.row + rows, wish = doc.wish
	if row < 1 then
		go(1, 1, select)
	elsif row > length(doc.lines) then
		go(length(doc.lines), length(doc.lines[$]) + 1, select)
	else
		go(row, place_at(doc.lines[row], wish), select, 1)
	end if
end procedure

function place_left()
	if doc.column > 1 then
		integer column = doc.column - 1
		while column > 1 and is_mark(doc.lines[doc.row][column]) do
			column -= 1
		end while
		return {doc.row, column}
	elsif doc.row > 1 then
		return {doc.row - 1, length(doc.lines[doc.row - 1]) + 1}
	end if
	return {1, 1}
end function

function place_right()
	sequence line = doc.lines[doc.row]
	if doc.column <= length(line) then
		integer column = doc.column + 1
		while column <= length(line) and is_mark(line[column]) do
			column += 1
		end while
		return {doc.row, column}
	elsif doc.row < length(doc.lines) then
		return {doc.row + 1, 1}
	end if
	return {doc.row, doc.column}
end function

function place_word_left()
	if doc.column = 1 then
		return place_left()
	end if
	sequence line = doc.lines[doc.row]
	integer column = doc.column
	while column > 1 and t_space(line[column - 1]) do
		column -= 1
	end while
	if column > 1 then
		integer word = in_word(line[column - 1])
		while column > 1 and not t_space(line[column - 1]) and in_word(line[column - 1]) = word do
			column -= 1
		end while
	end if
	return {doc.row, column}
end function

function place_word_right()
	sequence line = doc.lines[doc.row]
	integer column = doc.column, n = length(line)
	if column > n then
		return place_right()
	end if
	if not t_space(line[column]) then
		integer word = in_word(line[column])
		while column <= n and not t_space(line[column]) and in_word(line[column]) = word do
			column += 1
		end while
	end if
	while column <= n and t_space(line[column]) do
		column += 1
	end while
	return {doc.row, column}
end function

-- Changing the text ---------------------------------------------------------------------

function text_between(integer row1, integer column1, integer row2, integer column2)
	if row1 = row2 then
		return doc.lines[row1][column1 .. column2 - 1]
	end if
	sequence parts = doc.lines[row1 .. row2]
	parts[1] = parts[1][column1 .. $]
	parts[$] = parts[$][1 .. column2 - 1]
	return join(parts, '\n')
end function

-- at least one line, also for no text
function lines_of(sequence text)
	if length(text) = 0 then
		return {""}
	end if
	return split(text, '\n')
end function

-- Puts text in the place of what is between two places. Returns {where it ends, what was there}.
function put(integer row1, integer column1, integer row2, integer column2, sequence text)
	sequence old = text_between(row1, column1, row2, column2)
	sequence before = doc.lines[row1][1 .. column1 - 1], after = doc.lines[row2][column2 .. $]
	integer row = row1, column
	if row1 = row2 and not find('\n', text) then
		doc.lines[row1] = before & text & after
		column = column1 + length(text)
	else
		sequence new = lines_of(text)
		new[1] = before & new[1]
		column = length(new[$]) + 1
		new[$] = new[$] & after
		row = row1 + length(new) - 1
		doc.lines = replace(doc.lines, new, row1, row2)
		if doc.error_row > row2 then
			doc.error_row += row - row2
		end if
	end if
	if length(doc.states) > row1 then
		doc.states = doc.states[1 .. row1]
	end if
	return {{row, column}, old}
end function

enum U_GROUP, U_START, U_NEW_END, U_OLD_END, U_OLD, U_NEW, U_CURSOR

procedure change(integer row1, integer column1, integer row2, integer column2, sequence text)
	sequence cursor = {doc.row, doc.column, doc.from_row, doc.from_column}
	sequence result = put(row1, column1, row2, column2, text)
	if doc.saved > length(doc.undos) then
		doc.saved = -1 -- what was saved can no longer be reached
	end if
	doc.undos = append(doc.undos,
		{group, {row1, column1}, result[1], {row2, column2}, result[2], text, cursor})
	doc.redos = {}
	doc.row = result[1][1]
	doc.column = result[1][2]
	no_selection()
	doc.wish = columns_before(doc.lines[doc.row], doc.column)
	doc.error_row *= doc.error_row != doc.row
end procedure

function is_changed()
	return doc.saved != length(doc.undos)
end function

procedure undo()
	if length(doc.undos) = 0 then
		message = "Nothing to undo"
		return
	end if
	integer number = doc.undos[$][U_GROUP]
	while length(doc.undos) and doc.undos[$][U_GROUP] = number do
		sequence u = doc.undos[$]
		put(u[U_START][1], u[U_START][2], u[U_NEW_END][1], u[U_NEW_END][2], u[U_OLD])
		doc.undos = doc.undos[1 .. $ - 1]
		doc.redos = append(doc.redos, u)
		doc.row = u[U_CURSOR][1]
		doc.column = u[U_CURSOR][2]
		doc.from_row = u[U_CURSOR][3]
		doc.from_column = u[U_CURSOR][4]
	end while
	doc.wish = columns_before(doc.lines[doc.row], doc.column)
	last_action = ""
end procedure

procedure redo()
	if length(doc.redos) = 0 then
		message = "Nothing to do again"
		return
	end if
	integer number = doc.redos[$][U_GROUP]
	while length(doc.redos) and doc.redos[$][U_GROUP] = number do
		sequence u = doc.redos[$]
		put(u[U_START][1], u[U_START][2], u[U_OLD_END][1], u[U_OLD_END][2], u[U_NEW])
		doc.redos = doc.redos[1 .. $ - 1]
		doc.undos = append(doc.undos, u)
		go(u[U_NEW_END][1], u[U_NEW_END][2])
	end while
end procedure

-- Puts text at the cursor, or in the place of the selection
procedure insert_text(sequence text)
	if has_selection() then
		sequence s = selection()
		change(s[1], s[2], s[3], s[4], text)
	else
		change(doc.row, doc.column, doc.row, doc.column, text)
	end if
end procedure

procedure delete_to(sequence place)
	if has_selection() then
		insert_text("")
	elsif compare(place, {doc.row, doc.column}) < 0 then
		change(place[1], place[2], doc.row, doc.column, "")
	elsif compare(place, {doc.row, doc.column}) > 0 then
		change(doc.row, doc.column, place[1], place[2], "")
	end if
end procedure

-- Colours -------------------------------------------------------------------------------

atom colour_state = tok:new()
tok:keep_builtins(1, colour_state)
tok:keep_keywords(1, colour_state)
tok:keep_whitespace(1, colour_state)
tok:keep_newlines(1, colour_state)
tok:keep_comments(1, colour_state)
tok:string_numbers(1, colour_state)
tok:return_literal_string(1, colour_state)
tok:string_strip_quotes(0, colour_state)

-- {what each character of a line is, the state after it}
function colour_line(sequence line, sequence state)
	sequence kinds = {}
	if length(line) > LONGEST_COLOURED then
		return {repeat(NORMAL, length(line)), state}
	end if
	sequence tokens = tok:tokenize_string(line & '\n', colour_state, 0, state[1], state[2])
	for token in tokens[1] do
		integer kind = NORMAL, size = 1
		switch token[tok:TTYPE] do
			case tok:T_COMMENT then
				kind = COMMENT
			case tok:T_KEYWORD then
				kind = KEYWORD
			case tok:T_BUILTIN then
				kind = BUILTIN
			case tok:T_STRING, tok:T_CHAR then
				kind = STRING
			case tok:T_NUMBER then
				kind = NUMBER
		end switch
		if sequence(token[tok:TDATA]) then
			size = length(token[tok:TDATA])
		end if
		kinds &= repeat(kind, size)
	end for
	if length(kinds) < length(line) then
		kinds &= repeat(NORMAL, length(line) - length(kinds))
	end if
	return {kinds, {tok:last_multiline_token(), tok:last_multiline_depth()}}
end function

function kinds_of(integer row)
	if not doc.coloured then
		return repeat(NORMAL, length(doc.lines[row]))
	end if
	-- find out how the line starts, from the last one where that is known
	while length(doc.states) < row do
		sequence result = colour_line(doc.lines[length(doc.states)], doc.states[$])
		doc.states = append(doc.states, result[2])
	end while
	sequence result = colour_line(doc.lines[row], doc.states[row])
	return result[1]
end function

-- a line without its comment and the spaces around
function code_of(integer row)
	sequence line = doc.lines[row], kinds = kinds_of(row), code = ""
	for i = 1 to length(line) do
		if kinds[i] != COMMENT then
			code &= line[i]
		end if
	end for
	return trim(code)
end function

-- Drawing -------------------------------------------------------------------------------

function text_rows_shown()
	sequence size = screen_size()
	integer rows = size[1] - 2
	if rows < 1 then
		rows = 1
	end if
	return rows
end function

function gutter_width()
	integer digits = length(sprintf("%d", length(doc.lines)))
	if digits < 3 then
		digits = 3
	end if
	return digits + 1
end function

procedure scroll_to_cursor()
	integer rows = text_rows_shown()
	if doc.row < doc.top then
		doc.top = doc.row
	elsif doc.row >= doc.top + rows then
		doc.top = doc.row - rows + 1
	end if
	sequence size = screen_size()
	integer columns = size[2] - gutter_width() - 1, at = columns_before(doc.lines[doc.row], doc.column)
	if columns < 1 then
		columns = 1
	end if
	if at < doc.left then
		doc.left = at - 8
	elsif at >= doc.left + columns then
		doc.left = at - columns + 8
	end if
	if doc.left < 0 or at < columns then
		doc.left = 0
	end if
end procedure

function short_name(sequence name)
	if length(name) = 0 then
		return "untitled"
	end if
	return filename(name)
end function

-- where the name of each document is in the bar: {first column, last, number}
sequence tabs = {}

procedure draw_bar()
	sequence size = screen_size()
	integer column = 1
	screen_fill(1, 1, 1, size[2], BAR)
	tabs = {}
	for i = 1 to length(docs) do
		sequence name
		integer changed, style = BAR
		if i = current then
			name = short_name(doc.name)
			changed = is_changed()
			style = BAR_TAB
		else
			document other = docs[i]
			name = short_name(other.name)
			changed = other.saved != length(other.undos)
		end if
		name = ' ' & name & ' '
		if changed then
			name = name & "• "
		end if
		screen_write(1, column, name, style)
		tabs = append(tabs, {column, column + text_width(name) - 1, i})
		column += text_width(name)
	end for
	if column < size[2] - 10 then
		screen_write(1, size[2] - 8, "F1 help", BAR)
	end if
end procedure

procedure draw_line(integer row, integer screen_row, sequence chosen)
	sequence size = screen_size()
	integer gutter = gutter_width(), where = PLAIN
	if row > length(doc.lines) then
		screen_fill(screen_row, 1, 1, size[2], STYLES[PLAIN][NORMAL])
		return
	end if
	if row = doc.error_row then
		where = WRONG
	elsif row = doc.row then
		where = HERE
	end if
	sequence number = sprintf("%d", row)
	number = repeat(' ', gutter - 1 - length(number)) & number & ' '
	if row = doc.row then
		screen_write(screen_row, 1, number, GUTTER_HERE)
	else
		screen_write(screen_row, 1, number, GUTTER)
	end if
	screen_fill(screen_row, gutter + 1, 1, size[2] - gutter, STYLES[where][NORMAL])

	sequence line = doc.lines[row], kinds = kinds_of(row)
	integer first = 0, last = -1 -- what is selected of this line
	if length(chosen) and row >= chosen[1] and row <= chosen[3] then
		first = 1
		last = length(line) + 1
		if row = chosen[1] then
			first = chosen[2]
		end if
		if row = chosen[3] then
			last = chosen[4] - 1
		end if
	end if

	integer at = 0, start = 0, style = -1, edge = size[2] - gutter + doc.left
	sequence run = ""
	for i = 1 to length(line) do
		integer c = line[i], new_style, after = at + 1
		if i >= first and i <= last then
			new_style = STYLES[SELECTED][kinds[i]]
		else
			new_style = STYLES[where][kinds[i]]
		end if
		if c = '\t' then
			after = next_stop(at)
		elsif c >= #0300 then
			after = at + character_width(c)
		end if
		if new_style != style then
			if length(run) and at > doc.left then
				write_run(screen_row, gutter, start, run, style)
			end if
			run = ""
			start = at
			style = new_style
		end if
		if c = '\t' then
			run &= repeat(' ', after - at)
		else
			run &= c
		end if
		at = after
		if at > edge then
			exit
		end if
	end for
	if length(run) then
		write_run(screen_row, gutter, start, run, style)
	end if
	if last > length(line) and at >= doc.left then
		-- the end of the line is selected too
		screen_write(screen_row, gutter + 1 + at - doc.left, " ", STYLES[SELECTED][NORMAL])
	end if
	if at > edge then
		screen_write(screen_row, size[2], "›", GUTTER_HERE)
	end if
end procedure

-- a part of a line, which may start to the left of the window
procedure write_run(integer screen_row, integer gutter, integer start, sequence run, integer style)
	integer skip = doc.left - start
	if skip > 0 then
		integer i = 1
		while skip > 0 and i <= length(run) do
			skip -= character_width(run[i])
			i += 1
		end while
		run = repeat(' ', -skip) & run[i .. $]
		start = doc.left
	end if
	screen_write(screen_row, gutter + 1 + start - doc.left, run, style)
end procedure

procedure draw_status()
	sequence size = screen_size()
	integer row = size[1]
	screen_fill(row, 1, 1, size[2], STATUS)
	sequence right = sprintf("Line %d, column %d", {doc.row, doc.column})
	if has_selection() then
		sequence s = selection()
		right = sprintf("%d selected  ", length(text_between(s[1], s[2], s[3], s[4]))) & right
	end if
	if doc.bytes then
		right &= "  not UTF-8"
	end if
	if equal(doc.line_end, "\r\n") then
		right &= "  CRLF"
	else
		right &= "  LF"
	end if
	right &= ' '
	sequence text = message
	if length(text) = 0 then
		if length(doc.name) then
			text = doc.name
		else
			text = "Ctrl+S saves   Ctrl+O opens   Ctrl+Q leaves"
		end if
	end if
	integer room = size[2] - text_width(text) - 2
	screen_write(row, 2, text, STATUS)
	if room > length(right) then
		screen_write(row, size[2] - length(right) + 1, right, STATUS)
	end if
end procedure

procedure draw()
	if follow then
		scroll_to_cursor()
	end if
	sequence size = screen_size(), chosen = {}
	if has_selection() then
		chosen = selection()
	end if
	draw_bar()
	for i = 1 to text_rows_shown() do
		draw_line(doc.top + i - 1, i + 1, chosen)
	end for
	draw_status()
	integer row = doc.row - doc.top + 2,
		column = gutter_width() + 1 + columns_before(doc.lines[doc.row], doc.column) - doc.left
	if row >= 2 and row < size[1] and column > gutter_width() then
		screen_cursor(row, column)
	else
		screen_cursor(0, 0)
	end if
end procedure

-- Questions in the last row ---------------------------------------------------------------

-- Shows a question and a text that can be changed. Returns the text, or -1 after Esc.
-- while_typing(text, direction) is called at each change, and with 1 or -1 for down and up.
function ask(sequence question, sequence text = "", object while_typing = 0, integer files = 0)
	integer at = length(text) + 1, fresh = length(text) > 0 -- the first letter replaces it
	while 1 do
		draw()
		sequence size = screen_size()
		integer start = text_width(question) + 3, skip = 0
		screen_fill(size[1], 1, 1, size[2], STATUS)
		screen_write(size[1], 2, question, STATUS)
		while start + text_width(text[skip + 1 .. at - 1]) >= size[2] and skip < at - 1 do
			skip += 1
		end while
		if fresh then
			screen_write(size[1], start, text[skip + 1 .. $], STYLES[SELECTED][NORMAL])
		else
			screen_write(size[1], start, text[skip + 1 .. $], STATUS)
		end if
		if length(message) then
			screen_write(size[1], size[2] - text_width(message) - 1, message, STATUS)
		end if
		screen_cursor(size[1], start + text_width(text[skip + 1 .. at - 1]))
		screen_show()
		event e = next_event()
		sequence before = text
		message = ""
		switch e.kind do
			case "none" then
				return -1 -- only in a test
			case "text", "paste" then
				if fresh then
					text = ""
					at = 1
				end if
				sequence new = e.text
				integer stop = find('\n', new)
				if stop then
					new = new[1 .. stop - 1]
				end if
				text = text[1 .. at - 1] & new & text[at .. $]
				at += length(new)
			case "key" then
				switch e.key do
					case KC_ESCAPE, 3, 17 then
						return -1
					case KC_ENTER then
						return text
					case KC_BACKSPACE then
						if fresh then
							text = ""
							at = 1
						elsif at > 1 then
							text = text[1 .. at - 2] & text[at .. $]
							at -= 1
						end if
					case KC_DELETE then
						if at <= length(text) then
							text = text[1 .. at - 1] & text[at + 1 .. $]
						end if
					case KC_LEFT then
						at -= at > 1
					case KC_RIGHT then
						at += at <= length(text)
					case KC_HOME, 1 then
						at = 1
					case KC_END, 5 then
						at = length(text) + 1
					case 22 then
						text = text[1 .. at - 1] & first_line(get_clipboard()) & text[at .. $]
						at = length(text) + 1
					case KC_DOWN, KC_UP, KC_F3, 6, 7 then
						if not atom(while_typing) then
							integer direction = 1
							if e.key = KC_UP then
								direction = -1
							end if
							call_proc(while_typing, {text, direction})
						end if
					case 9 then
						if files then
							text = complete_name(text)
							at = length(text) + 1
						end if
				end switch
		end switch
		fresh = fresh and (e.kind == "resize" or e.kind == "mouse")
		if not equal(text, before) and not atom(while_typing) then
			call_proc(while_typing, {text, 0})
		end if
	end while
end function

function first_line(sequence text)
	integer stop = find('\n', text)
	if stop then
		return text[1 .. stop - 1]
	end if
	return text
end function

-- Shows a question that one letter answers. Returns the letter, or KC_ESCAPE.
function choose(sequence question, sequence letters)
	while 1 do
		draw()
		sequence size = screen_size()
		screen_fill(size[1], 1, 1, size[2], STATUS)
		screen_write(size[1], 2, question, STATUS)
		screen_cursor(0, 0)
		screen_show()
		event e = next_event()
		if e.kind == "none" or (e.kind == "key" and find(e.key, {KC_ESCAPE, 3})) then
			return KC_ESCAPE
		elsif e.kind == "text" then
			integer letter = lower(e.text[1])
			if find(letter, letters) then
				return letter
			end if
		end if
	end while
end function

-- As much more of the name of a file as is certain
function complete_name(sequence text)
	sequence folder = "", part = text
	integer slash = rfind('/', text)
	ifdef WINDOWS then
		integer other = rfind('\\', text)
		if other > slash then
			slash = other
		end if
	end ifdef
	if slash then
		folder = text[1 .. slash]
		part = text[slash + 1 .. $]
	end if
	sequence found = {}
	object entries = dir(folder & "*")
	ifdef UNIX then
		entries = dir(folder & ".")
	end ifdef
	if atom(entries) then
		return text
	end if
	for item in entries do
		sequence name = item[D_NAME]
		if find(name, {".", ".."}) or length(name) < length(part) or (name[1] = '.' and length(part) = 0) then
			continue
		end if
		integer same = equal(name[1 .. length(part)], part)
		ifdef WINDOWS then
			same = equal(lower(name[1 .. length(part)]), lower(part))
		end ifdef
		if same then
			if find('d', item[D_ATTRIBUTES]) then
				name = name & SLASH
			end if
			found = append(found, name)
		end if
	end for
	if length(found) = 0 then
		message = "No such file"
		return text
	end if
	sequence common = found[1]
	for name in found do
		integer n = 0
		while n < length(common) and n < length(name) and lower(name[n + 1]) = lower(common[n + 1]) do
			n += 1
		end while
		common = common[1 .. n]
	end for
	if length(found) > 1 then
		message = sprintf("%d files", length(found))
	end if
	return folder & common
end function

-- Files ---------------------------------------------------------------------------------

-- what tells whether a file was changed
function stamp_of(sequence name)
	if not file_exists(name) then
		return 0
	end if
	return {file_timestamp(name), file_length(name)}
end function

-- one step to the right in this text: a tab, or some spaces
function indent_in(sequence lines)
	integer with_tabs = 0, with_spaces = 0, least = 9
	for i = 1 to length(lines) do
		sequence line = lines[i]
		if i > 2000 then
			exit
		elsif length(line) > 1 and line[1] = '\t' then
			with_tabs += 1
		elsif length(line) > 2 and line[1] = ' ' and line[2] = ' ' then
			integer n = 2
			while n < length(line) and line[n + 1] = ' ' do
				n += 1
			end while
			with_spaces += 1
			if n < least then
				least = n
			end if
		end if
	end for
	if with_tabs > with_spaces then
		return "\t"
	elsif with_spaces and least <= 8 then
		return repeat(' ', least)
	end if
	return "    "
end function

-- Reads a file: a document, or a text that tells why not
function read_document(sequence name)
	document d = document(name => name)
	d.coloured = find(lower(fileext(name)), PROGRAM_FILES) != 0
	integer kind = file_type(name)
	if kind = FILETYPE_DIRECTORY then
		return name & " is a folder"
	elsif kind = FILETYPE_NOT_FOUND then
		return d
	end if
	object bytes = read_file(name, BINARY_MODE)
	if atom(bytes) then
		return "Cannot read " & name
	end if
	d.stamp = stamp_of(name)
	if length(bytes) >= 3 and equal(bytes[1 .. 3], {#EF, #BB, #BF}) then
		d.mark = 1
		bytes = bytes[4 .. $]
	end if
	d.bytes = not utf8_valid(bytes)
	sequence text = bytes
	if not d.bytes then
		text = utf8_decode(bytes)
	end if
	sequence lines = lines_of(text)
	-- If all lines end with \r\n, the editor does not see the \r. If only some do, they stay
	-- in the lines, so that nothing changes by itself.
	integer all_windows = length(lines) > 1
	for i = 1 to length(lines) - 1 do
		if length(lines[i]) = 0 or lines[i][$] != '\r' then
			all_windows = 0
			exit
		end if
	end for
	if all_windows then
		for i = 1 to length(lines) - 1 do
			lines[i] = lines[i][1 .. $ - 1]
		end for
		d.line_end = "\r\n"
	elsif length(lines) > 1 then
		d.line_end = "\n"
	end if
	d.lines = lines
	d.indent = indent_in(lines)
	return d
end function

-- Is this the same file, whatever it is called?
function same_file(sequence a, sequence b)
	return length(a) and length(b) and equal(canonical_path(a, 0, CORRECT), canonical_path(b, 0, CORRECT))
end function

procedure switch_to(integer number)
	docs[current] = doc
	current = number
	doc = docs[number]
	docs[number] = 0
	last_action = ""
end procedure

function is_empty()
	return length(doc.name) = 0 and not is_changed() and length(doc.lines) = 1 and length(doc.lines[1]) = 0
end function

-- Opens a file, or goes to it if it is open. Returns 1 if that worked.
export function open_file(sequence name)
	if same_file(doc.name, name) then
		return 1
	end if
	for i = 1 to length(docs) do
		if i != current then
			document other = docs[i]
			if same_file(other.name, name) then
				switch_to(i)
				return 1
			end if
		end if
	end for
	object d = read_document(name)
	if string(d) then
		message = d
		return 0
	end if
	if not is_empty() then
		docs = append(docs, 0)
		docs[current] = doc
		current = length(docs)
	end if
	doc = d
	if atom(doc.stamp) then
		message = "New file"
	end if
	return 1
end function

procedure new_document()
	docs[current] = doc
	docs = append(docs, 0)
	current = length(docs)
	doc = document()
end procedure

-- The bytes that the file will have
function file_bytes()
	sequence text = join(doc.lines, doc.line_end)
	if doc.bytes then
		for c in text do
			if c > 255 then
				doc.bytes = 0
				message = "Saved as UTF-8 from now on. "
				exit
			end if
		end for
	end if
	if not doc.bytes then
		text = utf8_encode(text)
	end if
	if doc.mark then
		text = {#EF, #BB, #BF} & text
	end if
	return text
end function

-- Writes a file and reads it back, for a full disk may go unnoticed otherwise
function write_and_check(sequence name, sequence bytes)
	integer fn = open(name, "wb")
	if fn = -1 then
		return 0
	end if
	integer good = 1
	try
		puts(fn, bytes)
	catch problem
		good = 0
	end try
	close(fn)
	return good and equal(read_file(name, BINARY_MODE), bytes)
end function

-- Saves the document under its name. First all of it goes to another file next to it, so that
-- at every moment there is one complete file, whatever happens. The file itself is then
-- written in place, which keeps its permissions, its owner and links to it.
function save()
	if length(doc.name) = 0 then
		return save_as()
	end if
	if not equal(doc.stamp, stamp_of(doc.name)) and file_exists(doc.name) then
		if choose(short_name(doc.name) & " was changed by another program. Write over it? y/n", "yn") != 'y' then
			message = "Not saved"
			return 0
		end if
	end if
	sequence bytes = file_bytes(), spare = doc.name & ".ned-save"
	integer has_spare = 0
	if file_exists(doc.name) and not file_exists(spare) then
		has_spare = write_and_check(spare, bytes)
		if not has_spare and file_exists(spare) then
			delete_file(spare)
			message = "Not saved: the disk is full"
			return 0
		end if
	end if
	if not write_and_check(doc.name, bytes) then
		message = "Cannot write " & doc.name
		if has_spare then
			if equal(stamp_of(doc.name), doc.stamp) then
				delete_file(spare)
			else
				message &= ". The text is in " & spare
			end if
		end if
		return 0
	end if
	if has_spare then
		delete_file(spare)
	end if
	doc.stamp = stamp_of(doc.name)
	doc.saved = length(doc.undos)
	message &= "Saved " & doc.name
	last_action = ""
	return 1
end function

function save_as()
	object name = ask("Save as:", doc.name, 0, 1)
	if atom(name) or length(trim(name)) = 0 then
		message = "Not saved"
		return 0
	end if
	name = trim(name)
	if same_file(name, doc.name) then
		return save()
	elsif file_type(name) = FILETYPE_DIRECTORY then
		message = name & " is a folder"
		return 0
	elsif file_exists(name) then
		if choose(name & " exists already. Write over it? y/n", "yn") != 'y' then
			message = "Not saved"
			return 0
		end if
	end if
	sequence old_name = doc.name
	object old_stamp = doc.stamp
	doc.name = name
	doc.stamp = stamp_of(name)
	if not save() then
		doc.name = old_name
		doc.stamp = old_stamp
		return 0
	end if
	doc.coloured = find(lower(fileext(name)), PROGRAM_FILES) != 0
	return 1
end function

-- Closes the document. Returns 0 if the person wants to keep it.
function close_document()
	if is_changed() then
		integer answer = choose("Save " & short_name(doc.name) & " first? y/n, or Esc to keep it open", "yn")
		if answer = KC_ESCAPE or (answer = 'y' and not save()) then
			return 0
		end if
	end if
	docs = remove(docs, current)
	if length(docs) = 0 then
		docs = {document()}
	end if
	if current > length(docs) then
		current = length(docs)
	end if
	doc = docs[current]
	docs[current] = 0
	return 1
end function

-- Asks about each document with changes. Nothing is closed before all are answered, so Esc
-- loses nothing.
procedure leave()
	for i = 1 to length(docs) do
		if i != current then
			document other = docs[i]
			if other.saved = length(other.undos) then
				continue
			end if
			switch_to(i)
		elsif not is_changed() then
			continue
		end if
		integer answer = choose("Save " & short_name(doc.name) & " first? y/n, or Esc to stay", "yn")
		if answer = KC_ESCAPE or (answer = 'y' and not save()) then
			return
		end if
	end for
	leaving = 1
end procedure

-- Editing -------------------------------------------------------------------------------

function spaces_before(sequence line)
	integer n = 0
	while n < length(line) and find(line[n + 1], " \t") do
		n += 1
	end while
	return line[1 .. n]
end function

-- The "end if" and so on that belongs to a line, or ""; or 1 if what follows only goes to
-- the right
function end_for(sequence code)
	sequence words = split_any(code, " \t(", 0, 1)
	if length(words) = 0 then
		return ""
	end if
	while length(words) > 1 and find(words[1], {"public", "export", "global", "override"}) do
		words = words[2 .. $]
	end while
	sequence first = words[1], last = words[$]
	if find(first, {"if", "ifdef"}) and equal(last, "then") then
		return "end " & first
	elsif find(first, {"while", "for", "switch"}) and equal(last, "do") then
		return "end " & first
	elsif find(first, {"procedure", "function", "type"}) and length(words) > 1 and code[$] = ')' then
		return "end " & first
	elsif equal(first, "record") and length(words) = 2 then
		return "end record"
	elsif equal(code, "try") then
		return "end try"
	elsif equal(code, "loop do")
	or (find(first, {"elsif", "elsifdef", "case"}) and equal(last, "then"))
	or find(code, {"else", "elsedef", "finally"})
	or (equal(first, "catch") and length(words) <= 2) then
		return 1
	end if
	return ""
end function

-- Does the block that starts here have an end already?
function is_closed(integer row, sequence spaces)
	for i = row + 1 to length(doc.lines) do
		sequence line = doc.lines[i]
		if length(trim(line)) then
			integer deep = length(spaces_before(line))
			if deep > length(spaces) then
				return 1
			elsif deep < length(spaces) then
				return 0
			end if
			sequence word = trim(line)
			for start in {"end", "else", "elsif", "catch", "finally", "until"} do
				if begins(start, word) then
					return 1
				end if
			end for
			return 0
		end if
	end for
	return 0
end function

procedure new_line()
	sequence spaces = spaces_before(doc.lines[doc.row])
	if has_selection() then
		insert_text("")
	end if
	if length(spaces) >= doc.column then
		spaces = spaces[1 .. doc.column - 1]
	end if
	integer at_end = length(trim(doc.lines[doc.row][doc.column .. $])) = 0
	if doc.coloured and at_end then
		sequence state = {0, 0}
		object last = end_for(code_of(doc.row))
		state = doc.states[doc.row]
		if state[1] then
			last = "" -- inside a comment or a text of several lines
		end if
		if atom(last) then
			insert_text('\n' & spaces & doc.indent)
			return
		elsif length(last) then
			if is_closed(doc.row, spaces) then
				insert_text('\n' & spaces & doc.indent)
			else
				insert_text('\n' & spaces & doc.indent & '\n' & spaces & last)
				doc.row -= 1
				doc.column = length(doc.lines[doc.row]) + 1
				doc.wish = columns_before(doc.lines[doc.row], doc.column)
			end if
			return
		end if
	end if
	if length(trim(doc.lines[doc.row])) = 0 and doc.column > length(doc.lines[doc.row]) then
		-- an empty line keeps no spaces
		change(doc.row, 1, doc.row, doc.column, '\n' & spaces)
	else
		insert_text('\n' & spaces)
	end if
end procedure

-- the lines that the selection touches, or that of the cursor
function chosen_rows()
	if not has_selection() then
		return {doc.row, doc.row}
	end if
	sequence s = selection()
	if s[4] = 1 and s[3] > s[1] then
		s[3] -= 1
	end if
	return {s[1], s[3]}
end function

-- Puts other lines in the place of some, and selects them
procedure replace_rows(integer first, integer last, sequence lines)
	integer keep = has_selection(), row = doc.row, from_end = length(doc.lines[doc.row]) - doc.column
	change(first, 1, last, length(doc.lines[last]) + 1, join(lines, '\n'))
	if keep then
		doc.from_row = first
		doc.from_column = 1
		doc.row = first + length(lines) - 1
		doc.column = length(doc.lines[doc.row]) + 1
	else
		go(row, length(doc.lines[row]) - from_end)
	end if
end procedure

procedure shift_right()
	sequence rows = chosen_rows()
	sequence lines = doc.lines[rows[1] .. rows[2]]
	for i = 1 to length(lines) do
		if length(lines[i]) then
			lines[i] = doc.indent & lines[i]
		end if
	end for
	replace_rows(rows[1], rows[2], lines)
end procedure

procedure shift_left()
	sequence rows = chosen_rows()
	sequence lines = doc.lines[rows[1] .. rows[2]], old = lines
	for i = 1 to length(lines) do
		sequence line = lines[i]
		if length(line) and line[1] = '\t' then
			lines[i] = line[2 .. $]
		else
			integer n = 0, most = length(doc.indent)
			if equal(doc.indent, "\t") then
				most = TAB_WIDTH
			end if
			while n < most and n < length(line) and line[n + 1] = ' ' do
				n += 1
			end while
			lines[i] = line[n + 1 .. $]
		end if
	end for
	if not equal(lines, old) then
		replace_rows(rows[1], rows[2], lines)
	end if
end procedure

-- Makes lines a comment, or takes that away if all of them are one
procedure switch_comment()
	sequence rows = chosen_rows(), sign = "--"
	if length(doc.name) and not doc.coloured then
		if find(lower(fileext(doc.name)), {"c", "h", "js", "ts", "cpp", "java", "go", "rs", "zig"}) then
			sign = "//"
		elsif not find(lower(fileext(doc.name)), {"sql", "lua"}) then
			sign = "#"
		end if
	end if
	sequence lines = doc.lines[rows[1] .. rows[2]]
	integer all = 1, least = 1000000
	for line in lines do
		if length(trim(line)) then
			all = all and begins(sign, trim(line))
			integer n = length(spaces_before(line))
			if n < least then
				least = n
			end if
		end if
	end for
	if least = 1000000 then
		return
	end if
	for i = 1 to length(lines) do
		sequence line = lines[i]
		if length(trim(line)) = 0 then
			continue
		elsif all then
			integer at = match(sign, line), after = at + length(sign)
			after += after <= length(line) and line[after] = ' '
			lines[i] = line[1 .. at - 1] & line[after .. $]
		else
			lines[i] = line[1 .. least] & sign & ' ' & line[least + 1 .. $]
		end if
	end for
	replace_rows(rows[1], rows[2], lines)
end procedure

procedure move_lines(integer direction)
	sequence rows = chosen_rows(),
		cursor = {doc.row, doc.column, doc.from_row, doc.from_column}
	integer first = rows[1], last = rows[2]
	if direction < 0 then
		if first = 1 then
			return
		end if
		change(first - 1, 1, last, length(doc.lines[last]) + 1,
			join(append(doc.lines[first .. last], doc.lines[first - 1]), '\n'))
	else
		if last = length(doc.lines) then
			return
		end if
		change(first, 1, last + 1, length(doc.lines[last + 1]) + 1,
			join(prepend(doc.lines[first .. last], doc.lines[last + 1]), '\n'))
	end if
	doc.row = cursor[1] + direction
	doc.column = cursor[2]
	if cursor[3] then
		doc.from_row = cursor[3] + direction
		doc.from_column = cursor[4]
	end if
	-- a selection can end at the start of the line after it, which may not exist
	if doc.row > length(doc.lines) then
		doc.row = length(doc.lines)
		doc.column = length(doc.lines[$]) + 1
	elsif doc.from_row > length(doc.lines) then
		doc.from_row = length(doc.lines)
		doc.from_column = length(doc.lines[$]) + 1
	end if
end procedure

-- Takes out the lines of the selection or the cursor. Several in a row go to the clipboard together.
procedure take_lines()
	sequence rows = chosen_rows()
	string text = text_between(rows[1], 1, rows[2], length(doc.lines[rows[2]]) + 1) & '\n'
	if last_action == "taking" then
		killed &= text
	else
		killed = text
	end if
	set_clipboard(killed)
	integer column = doc.column
	if rows[2] < length(doc.lines) then
		change(rows[1], 1, rows[2] + 1, 1, "")
	elsif rows[1] > 1 then
		change(rows[1] - 1, length(doc.lines[rows[1] - 1]) + 1, rows[2], length(doc.lines[rows[2]]) + 1, "")
		column = doc.column
	else
		change(1, 1, rows[2], length(doc.lines[rows[2]]) + 1, "")
	end if
	go(doc.row, column)
	last_action = "taking"
end procedure

procedure copy(integer cut)
	if has_selection() then
		sequence s = selection()
		set_clipboard(text_between(s[1], s[2], s[3], s[4]))
		if cut then
			insert_text("")
		end if
	elsif cut then
		take_lines()
	else
		set_clipboard(doc.lines[doc.row] & '\n')
		message = "Copied the line"
	end if
end procedure

-- Finding -------------------------------------------------------------------------------

-- Capitals only count if there is one in what is looked for
function looks_at_case(sequence what)
	return not equal(what, lower(what))
end function

-- The next place of a text from a place on, over the end of the text: {row, column}, or {}
function find_from(sequence what, integer row, integer column, integer direction)
	integer with_case = looks_at_case(what), n = length(doc.lines)
	if length(what) = 0 then
		return {}
	end if
	for i = 0 to n do
		integer r = remainder(row - 1 + i * direction + n * 2, n) + 1
		sequence line = doc.lines[r]
		if not with_case then
			line = lower(line)
		end if
		if direction > 0 then
			integer start = 1
			if i = 0 then
				start = column
			end if
			integer at = 0
			if start <= length(line) then
				at = match(what, line, start)
			end if
			if at then
				return {r, at}
			end if
		else
			integer before = length(line) + 1, best = 0, at = match(what, line)
			if i = 0 then
				before = column
			end if
			while at and at < before do
				best = at
				at = match(what, line, at + 1)
			end while
			if best then
				return {r, best}
			end if
		end if
	end for
	return {}
end function

procedure select_found(sequence place, integer size)
	go(place[1], place[2])
	go(place[1], place[2] + size, 1)
	integer rows = text_rows_shown()
	if doc.row < doc.top or doc.row >= doc.top + rows - 2 then
		doc.top = doc.row - floor(rows / 3)
		if doc.top < 1 then
			doc.top = 1
		end if
	end if
	follow = 1
end procedure

procedure find_next(integer direction)
	if length(looked_for) = 0 then
		start_find()
		return
	end if
	sequence start = {doc.row, doc.column}
	if direction < 0 and has_selection() then
		start = selection()
	end if
	sequence place = find_from(looked_for, start[1], start[2], direction)
	if length(place) = 0 then
		message = "Not found: " & looked_for
		return
	end if
	if compare(place, start[1 .. 2]) * direction < 0 then
		message = "Went on from the other end"
	end if
	select_found(place, length(looked_for))
end procedure

sequence find_start = {1, 1}

procedure while_finding(sequence text, integer direction)
	if direction then
		looked_for = text
		find_next(direction)
		return
	end if
	sequence place = find_from(text, find_start[1], find_start[2], 1)
	if length(place) then
		select_found(place, length(text))
	else
		go(find_start[1], find_start[2])
		if length(text) then
			message = "Not found"
		end if
	end if
end procedure

procedure start_find()
	sequence first = looked_for, back = {doc.row, doc.column, doc.top}
	find_start = {doc.row, doc.column}
	if has_selection() then
		sequence s = selection()
		find_start = s[1 .. 2]
		if s[1] = s[3] then
			first = text_between(s[1], s[2], s[3], s[4])
		end if
	end if
	object what = ask("Find (arrows: next, previous):", first, routine_id("while_finding"))
	if atom(what) then
		go(back[1], back[2])
		doc.top = back[3]
		return
	end if
	if length(what) then
		looked_for = what
		if not has_selection() then
			find_next(1)
		end if
	end if
end procedure

procedure start_replace()
	sequence first = looked_for
	if has_selection() then
		sequence s = selection()
		if s[1] = s[3] then
			first = text_between(s[1], s[2], s[3], s[4])
		end if
		go(s[1], s[2])
	end if
	object what = ask("Replace:", first)
	if atom(what) or length(what) = 0 then
		return
	end if
	object new = ask("Replace " & what & " with:", replacement)
	if atom(new) then
		return
	end if
	looked_for = what
	replacement = new
	integer count = 0, all = 0, size = length(what)
	sequence start = {doc.row, doc.column}, at = start
	integer wrapped = 0
	while 1 do
		sequence place = find_from(what, at[1], at[2], 1)
		if length(place) = 0 then
			exit
		end if
		if compare(place, at) < 0 then
			wrapped += 1
		end if
		-- once round, up to where it started
		if wrapped > 1 or (wrapped and compare(place, start) >= 0) then
			exit
		end if
		integer answer = 'y'
		if not all then
			select_found(place, size)
			answer = choose("Replace this one? y/n, a for all, Esc to stop", "yna")
			if answer = KC_ESCAPE then
				exit
			elsif answer = 'a' then
				all = 1
				answer = 'y'
			end if
		end if
		at = {place[1], place[2] + size}
		if answer = 'y' then
			change(place[1], place[2], place[1], place[2] + size, new)
			at = {doc.row, doc.column}
			if place[1] = start[1] and place[2] < start[2] then
				start[2] += length(new) - size -- the start moved along
			end if
			count += 1
		end if
	end while
	no_selection()
	message = sprintf("Replaced %d", count)
end procedure

procedure start_go_to()
	object answer = ask("Go to line:")
	if atom(answer) then
		return
	end if
	integer number = 0
	for c in trim(answer) do
		if c < '0' or c > '9' or number > 100000000 then
			message = "That is not a number"
			return
		end if
		number = number * 10 + c - '0'
	end for
	if number then
		go_to(number, 1)
	end if
end procedure

-- Goes to a line, and if it is not in the window, shows it in the middle
export procedure go_to(integer row, integer column)
	go(row, column)
	if doc.row >= doc.top and doc.row < doc.top + text_rows_shown() then
		return
	end if
	doc.top = doc.row - floor(text_rows_shown() / 2)
	if doc.top < 1 then
		doc.top = 1
	end if
end procedure

-- Running programs ------------------------------------------------------------------------

function number_in(sequence text)
	integer n = 0
	for c in text do
		if c < '0' or c > '9' or n > 100000000 then
			exit
		end if
		n = n * 10 + c - '0'
	end for
	return n
end function

-- Splits "file:12" or "file:12 and more" in {file, 12}. The number is 0 if there is none.
export function split_place(sequence text)
	for i = 2 to length(text) - 1 do
		if text[i] = ':' and text[i + 1] >= '0' and text[i + 1] <= '9' then
			return {text[1 .. i - 1], number_in(text[i + 1 .. $])}
		end if
	end for
	return {text, 0}
end function

-- Goes to the place of the error in ex.err. Returns 1 if there was one. If only_new, the
-- error does not count when the program was changed after it.
export function go_to_error(integer only_new = 0)
	object lines = read_lines("ex.err")
	if atom(lines) then
		message = "There is no ex.err here"
		return 0
	end if
	for i = 1 to length(lines) do
		if i > 4 then
			exit
		end if
		sequence place = split_place(lines[i])
		if place[2] and file_exists(place[1]) then
			if only_new and compare(file_timestamp(place[1]), file_timestamp("ex.err")) > 0 then
				return 0
			end if
			sequence text = {}
			integer at = 0
			for j = i + 1 to length(lines) do
				sequence line = lines[j]
				if j > i + 12 or begins("Public & Export", line) then
					exit
				elsif equal(trim(line), "^") then
					at = columns_wide(line, find('^', line))
					text = text[1 .. $ - (length(text) > 0)] -- the line itself was before it
				elsif length(trim(line)) then
					text = append(text, trim(line))
				end if
			end for
			if not open_file(place[1]) then
				return 0
			end if
			integer column = 1
			if place[2] <= length(doc.lines) then
				sequence line = doc.lines[place[2]]
				column = length(spaces_before(line)) + 1
				if at then
					integer wide = 0
					column = 1
					while column <= length(line) and columns_wide(line, column) < at do
						column += 1
					end while
				end if
			end if
			go_to(place[2], column)
			doc.error_row = doc.row
			message = join(text, " ")
			return 1
		end if
	end for
	message = "ex.err does not tell a place"
	return 0
end function

-- how far to the right a character is, with tabs of 8 as in a message of neu
function columns_wide(sequence line, integer column)
	integer at = 0
	for i = 1 to column - 1 do
		if line[i] = '\t' then
			at += 8 - remainder(at, 8)
		else
			at += 1
		end if
	end for
	return at
end function

procedure run_program()
	if length(doc.name) = 0 or is_changed() then
		if not save() then
			return
		end if
	end if
	if not doc.coloured then
		message = "F5 runs programs in Neuphoria: " & short_name(doc.name) & " is none"
		return
	end if
	sequence command = sprintf(`"%s" -batch "%s"`, {interpreter, doc.name})
	object before = stamp_of("ex.err")
	screen_close()
	printf(1, "\n--- %s\n", {doc.name})
	integer code = system_exec(command, 2)
	printf(1, "\n--- It ended with exit code %d. Press Enter to go back to ned. ", code)
	gets(0)
	if not screen_open() then
		puts(2, "ned cannot use the terminal any more.\n")
		leaving = 1
		return
	end if
	message = sprintf("Exit code %d", code)
	if code and not equal(before, stamp_of("ex.err")) then
		go_to_error()
	end if
end procedure

-- Settings --------------------------------------------------------------------------------

function settings_file()
	object folder
	ifdef WINDOWS then
		folder = getenv("APPDATA")
	elsedef
		folder = getenv("XDG_CONFIG_HOME")
		if atom(folder) or length(folder) = 0 then
			folder = getenv("HOME")
			if sequence(folder) then
				folder = folder & "/.config"
			end if
		end if
	end ifdef
	if atom(folder) then
		return ""
	end if
	return folder & SLASH & "ned" & SLASH & "settings.txt"
end function

export procedure read_settings()
	object lines = read_lines(settings_file())
	if sequence(lines) then
		for i = 1 to length(THEMES) do
			theme t = THEMES[i]
			if find("theme = " & t.name, lines) then
				theme_number = i
			end if
		end for
	end if
end procedure

procedure next_theme()
	theme_number = remainder(theme_number, length(THEMES)) + 1
	make_styles()
	theme t = THEMES[theme_number]
	message = "Theme: " & t.name
	sequence name = settings_file()
	if length(name) then
		create_directory(dirname(name))
		if write_file(name, "theme = " & t.name & "\n") = -1 then
			message = "The theme could not be kept for next time"
		end if
	end if
end procedure

-- Help ------------------------------------------------------------------------------------

constant HELP = {
	{"Ctrl+S", "save"},
	{"F2", "save under another name"},
	{"Ctrl+O", "open a file (Tab completes)"},
	{"Ctrl+N", "new file"},
	{"Ctrl+W", "close the file"},
	{"F6", "next file"},
	{"Ctrl+Q", "leave"},
	{"", ""},
	{"F5", "save and run the program"},
	{"F4", "go to the last error"},
	{"", ""},
	{"Ctrl+T", "next theme"},
	{"Mouse", "click, drag, double click, wheel"},
	{"Ctrl+Z  Ctrl+Y", "undo, redo"},
	{"Ctrl+C  Ctrl+X", "copy, cut (the line, if none marked)"},
	{"Ctrl+V", "paste"},
	{"Ctrl+A", "select all; Shift+arrows select"},
	{"Ctrl+K", "take out the line"},
	{"Alt+Up/Down", "move the line"},
	{"Tab  Shift+Tab", "lines to the right, left"},
	{"Ctrl+/", "comment on, off"},
	{"", ""},
	{"Ctrl+F", "find"},
	{"F3  Shift+F3", "next, previous"},
	{"Ctrl+R", "replace"},
	{"Ctrl+G", "go to a line"}
}

procedure help()
	integer first = 1
	while 1 do
		sequence size = screen_size()
		integer half = length(HELP) / 2, wide = size[2] >= 110, rows = length(HELP), columns = 58
		if wide then
			rows = half
			columns = 110
		end if
		integer shown = rows
		if shown > size[1] - 4 then
			shown = size[1] - 4
		end if
		if first > rows - shown + 1 then
			first = rows - shown + 1
		end if
		if first < 1 then
			first = 1
		end if
		integer top = floor((size[1] - shown - 2) / 2) + 1, left = floor((size[2] - columns) / 2) + 1
		if left < 1 then
			left = 1
		end if
		draw()
		screen_fill(top, left, shown + 2, columns, HELP_BOX)
		for i = first to first + shown - 1 do
			screen_write(top + i - first + 1, left + 2, HELP[i][1], HELP_KEY)
			screen_write(top + i - first + 1, left + 18, HELP[i][2], HELP_BOX)
			if wide then
				screen_write(top + i - first + 1, left + 56, HELP[half + i][1], HELP_KEY)
				screen_write(top + i - first + 1, left + 72, HELP[half + i][2], HELP_BOX)
			end if
		end for
		if first + shown - 1 < rows then
			screen_write(top + shown + 1, left + 2, "Arrow down shows more", HELP_KEY)
		end if
		screen_cursor(0, 0)
		screen_show()
		event e = next_event()
		if e.kind == "key" and find(e.key, {KC_DOWN, KC_PAGE_DOWN}) then
			first += 1
		elsif e.kind == "key" and find(e.key, {KC_UP, KC_PAGE_UP}) then
			first -= 1
		elsif not (e.kind == "resize") and not (e.kind == "mouse" and not (e.action == "press")) then
			exit
		end if
	end while
end procedure

-- The mouse -------------------------------------------------------------------------------

procedure use_mouse(event e)
	if e.action == "wheel" then
		integer rows = 3
		if e.button == "up" then
			rows = -3
		end if
		doc.top += rows
		if doc.top > length(doc.lines) then
			doc.top = length(doc.lines)
		end if
		if doc.top < 1 then
			doc.top = 1
		end if
		follow = 0
		return
	end if
	if not (e.button == "left") or e.action == "release" then
		follow = 0
		return
	end if
	if e.row = 1 and e.action == "press" then
		for t in tabs do
			if e.column >= t[1] and e.column <= t[2] and t[3] != current then
				switch_to(t[3])
				exit
			end if
		end for
		return
	end if
	integer row = doc.top + e.row - 2
	if e.row = 1 then
		row = doc.top - 1
	end if
	if row < 1 then
		row = 1
	elsif row > length(doc.lines) then
		row = length(doc.lines)
	end if
	integer columns = e.column - gutter_width() - 1 + doc.left
	if columns < 0 then
		columns = 0
	end if
	integer column = place_at(doc.lines[row], columns)
	if e.action == "drag" then
		go(row, column, 1)
	elsif e.clicks = 2 then
		sequence line = doc.lines[row]
		integer first = column, last = column
		while first > 1 and in_word(line[first - 1]) do
			first -= 1
		end while
		while last <= length(line) and in_word(line[last]) do
			last += 1
		end while
		go(row, first)
		go(row, last, 1)
	elsif e.clicks >= 3 then
		go(row, 1)
		if row < length(doc.lines) then
			go(row + 1, 1, 1)
		else
			go(row, length(doc.lines[row]) + 1, 1)
		end if
	else
		go(row, column, and_bits(e.modifiers, KM_SHIFT) != 0)
	end if
end procedure

-- Keys --------------------------------------------------------------------------------------

constant
	CTRL_LEFT = KC_LEFT + KM_CONTROL, CTRL_RIGHT = KC_RIGHT + KM_CONTROL,
	CTRL_HOME = KC_HOME + KM_CONTROL, CTRL_END = KC_END + KM_CONTROL

-- Keys that move the cursor. With Shift they select. Returns 1 if it was one.
function movement(integer key, integer select)
	sequence place
	if not select and has_selection() and find(key, {KC_LEFT, KC_RIGHT}) then
		-- to one end of what was selected
		sequence s = selection()
		if key = KC_LEFT then
			go(s[1], s[2])
		else
			go(s[3], s[4])
		end if
		return 1
	end if
	switch key do
		case KC_LEFT then
			place = place_left()
		case KC_RIGHT then
			place = place_right()
		case CTRL_LEFT then
			place = place_word_left()
		case CTRL_RIGHT then
			place = place_word_right()
		case KC_HOME then
			-- to the first letter, or if it is there, to the very start
			place = {doc.row, length(spaces_before(doc.lines[doc.row])) + 1}
			if place[2] = doc.column then
				place[2] = 1
			end if
		case KC_END then
			place = {doc.row, length(doc.lines[doc.row]) + 1}
		case CTRL_HOME then
			place = {1, 1}
		case CTRL_END then
			place = {length(doc.lines), length(doc.lines[$]) + 1}
		case KC_UP then
			go_lines(-1, select)
			return 1
		case KC_DOWN then
			go_lines(1, select)
			return 1
		case KC_PAGE_UP, KC_PAGE_DOWN then
			integer rows = text_rows_shown() - 1
			if key = KC_PAGE_UP then
				rows = -rows
			end if
			doc.top += rows
			if doc.top > length(doc.lines) then
				doc.top = length(doc.lines)
			end if
			if doc.top < 1 then
				doc.top = 1
			end if
			go_lines(rows, select)
			return 1
		case else
			return 0
	end switch
	go(place[1], place[2], select)
	return 1
end function

procedure use_key(event e)
	integer key = e.key, shift = and_bits(e.modifiers, KM_SHIFT) != 0
	if e.modifiers = KM_ALT and key < #F8000 then
		return -- Alt and a letter do nothing
	end if
	if shift and key != KC_BACK_TAB then
		if movement(key - KM_SHIFT, 1) then
			return
		end if
	elsif movement(key, 0) then
		return
	end if
	switch key do
		case KC_ENTER then
			new_line()
		case KC_BACKSPACE then
			sequence spaces = spaces_before(doc.lines[doc.row])
			integer step = length(doc.indent)
			if not has_selection() and doc.indent[1] = ' ' and doc.column > step
			and doc.column - 1 <= length(spaces) and remainder(doc.column - 1, step) = 0
			and not find('\t', spaces) then
				delete_to({doc.row, doc.column - step}) -- one step of spaces
			else
				delete_to(place_left())
			end if
		case KC_DELETE then
			delete_to(place_right())
		case 9 then
			sequence s = selection()
			if has_selection() and s[1] != s[3] then
				shift_right()
			elsif equal(doc.indent, "\t") then
				insert_text("\t")
			else
				integer step = length(doc.indent)
				if has_selection() then
					insert_text("")
				end if
				insert_text(repeat(' ', step - remainder(columns_before(doc.lines[doc.row], doc.column), step)))
			end if
		case KC_BACK_TAB then
			shift_left()
		case KC_ESCAPE then
			no_selection()
			doc.error_row = 0
		case 1 then  -- Ctrl+A
			go(1, 1)
			go(length(doc.lines), length(doc.lines[$]) + 1, 1)
			follow = 0
		case 3 then  -- Ctrl+C
			copy(0)
		case 6 then  -- Ctrl+F
			start_find()
		case 7 then  -- Ctrl+G
			start_go_to()
		case 11 then -- Ctrl+K
			take_lines()
		case 14 then -- Ctrl+N
			new_document()
		case 15 then -- Ctrl+O
			object name = ask("Open:", "", 0, 1)
			if sequence(name) and length(trim(name)) then
				open_file(trim(name))
			end if
		case 17 then -- Ctrl+Q
			leave()
		case 18 then -- Ctrl+R
			start_replace()
		case 19 then -- Ctrl+S
			save()
		case 20 then -- Ctrl+T
			next_theme()
		case 22 then -- Ctrl+V
			insert_text(get_clipboard())
		case 23 then -- Ctrl+W
			close_document()
		case 24 then -- Ctrl+X
			copy(1)
		case 25 then -- Ctrl+Y
			redo()
		case 26 then -- Ctrl+Z
			undo()
		case 31 then -- Ctrl+/
			switch_comment()
		case KC_F1 then
			help()
		case KC_F2 then
			save_as()
		case KC_F3 then
			find_next(1)
		case KC_F4 then
			go_to_error()
		case KC_F5 then
			run_program()
		case KC_F6 then
			switch_to(remainder(current, length(docs)) + 1)
		case else
			if key = KC_F3 + KM_SHIFT then
				find_next(-1)
			elsif key = KC_F6 + KM_SHIFT then
				switch_to(remainder(current - 2 + length(docs), length(docs)) + 1)
			elsif key = KC_UP + KM_ALT then
				move_lines(-1)
			elsif key = KC_DOWN + KM_ALT then
				move_lines(1)
			elsif key = KC_BACKSPACE + KM_CONTROL or key = KC_BACKSPACE + KM_ALT then
				delete_to(place_word_left())
			elsif key = KC_DELETE + KM_CONTROL then
				delete_to(place_word_right())
			end if
	end switch
end procedure

-- Does what an event asks for
export procedure act_on(event e)
	if not (e.kind == "resize" or e.kind == "mouse" and not (e.action == "press")) then
		message = ""
	end if
	follow = 1
	switch e.kind do
		case "text" then
			-- a word with the space after it is undone at once
			integer starts = not (last_action == "typing")
			if not starts and doc.column > 1 and doc.column - 1 <= length(doc.lines[doc.row]) then
				starts = doc.lines[doc.row][doc.column - 1] = ' ' and e.text[1] != ' '
			end if
			group += starts
			insert_text(e.text)
			last_action = "typing"
		case "paste" then
			group += 1
			insert_text(e.text)
			last_action = ""
		case "key" then
			group += 1
			string before = last_action
			use_key(e)
			if not (last_action == "taking" and (e.key = 11 or e.key = 24)) then
				last_action = ""
			end if
		case "mouse" then
			use_mouse(e)
	end switch
end procedure

-- After an error in the editor itself: keeps what was not saved, and tells where
function rescue()
	sequence names = {}
	docs[current] = doc
	for i = 1 to length(docs) do
		if sequence(docs[i]) or map(docs[i]) then
			doc = docs[i]
			if is_changed() then
				sequence name = doc.name & ".ned-rescue"
				if length(doc.name) = 0 then
					name = sprintf("untitled-%d.ned-rescue", i)
				end if
				if write_and_check(name, file_bytes()) then
					names = append(names, name)
				end if
			end if
		end if
	end for
	return names
end function

-- Draws, waits for something to happen, and does it, until the person leaves
export procedure edit()
	integer errors = 0
	leaving = 0
	make_styles()
	while not leaving do
		try
			event e = next_event(0)
			if e.kind == "none" then
				draw()
				screen_show()
				e = next_event()
				if e.kind == "none" then
					return -- only in a test: there is nothing more
				end if
			end if
			act_on(e)
			errors = 0
		catch problem
			errors += 1
			if screen_is_test() then
				throw(problem)
			end if
			message = sprintf("ned made a mistake: %s (%s:%d)",
				{problem["message"], filename(problem["file"]), problem["line"]})
			if errors = 3 then
				sequence names = rescue()
				screen_close()
				printf(2, "%s\n", {message})
				for name in names do
					printf(2, "What you changed is in %s\n", {name})
				end for
				abort(1)
			end if
		end try
	end while
end procedure

export procedure use_interpreter(sequence name)
	interpreter = name
end procedure

-- For tests -------------------------------------------------------------------------------

-- Starts again with one empty document
export procedure start_again()
	doc = document()
	docs = {0}
	current = 1
	message = ""
	last_action = ""
	looked_for = ""
	replacement = ""
end procedure

-- What there is to know about the document on the screen
export function state()
	return {
		"name" => doc.name, "text" => join(doc.lines, '\n'), "row" => doc.row, "column" => doc.column,
		"changed" => is_changed(), "message" => message, "documents" => length(docs),
		"leaving" => leaving, "top" => doc.top, "error_row" => doc.error_row
	}
end function
