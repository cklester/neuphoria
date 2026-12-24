-- Text is characters of any language in a program, and UTF-8 in files, on the console, in
-- pipes, for C and in the source: every place where text goes in and out. The conversions
-- themselves are in t_unicode.e, file names in t_unicode_files.e.

include std/base64.e as base64
include std/cmdline.e
include std/convert.e
include std/dll.e
include std/eds.e as eds
include std/filesys.e
include std/get.e as reader
include std/io.e
include std/machine.e
include std/map.e as map
include std/net/url.e as url
include std/pipeio.e as pipe
include std/regex.e as regex
include std/text.e
include std/types.e
include std/unicode.e
include std/unittest.e

constant NAME = "characters.tmp"

sequence cmd = command_line()
if length(cmd) > 3 and equal(cmd[$ - 1], "characters-child") then
	-- what comes in at the standard input goes out again, with its length
	object line
	if equal(cmd[$], "lines") then
		line = gets(0)
		while sequence(line) do
			printf(1, "%d:%s", {length(line), line})
			line = gets(0)
		end while
	else
		integer c = getc(0)
		while c != -1 do
			printf(1, "%d,", c)
			puts(1, c)
			c = getc(0)
		end while
	end if
	abort(0)
end if

-- a text in several languages, with characters of one to four bytes
constant
	TEXT = "naïve привет 日本語 中文 😀!",
	BYTES = {'n', 'a', #C3, #AF, 'v', 'e', ' ', #D0, #BF, #D1, #80, #D0, #B8, #D0, #B2, #D0, #B5, #D1, #82,
		' ', #E6, #97, #A5, #E6, #9C, #AC, #E8, #AA, #9E, ' ', #E4, #B8, #AD, #E6, #96, #87, ' ',
		#F0, #9F, #98, #80, '!'}

---------------------------------------------------------------- in the source

test_equal("the characters of a text", {'n', 'a', #EF, 'v', 'e', ' ', #43F, #440, #438, #432, #435, #442, ' ',
	#65E5, #672C, #8A9E, ' ', #4E2D, #6587, ' ', #1F600, '!'}, TEXT)
test_equal("a character", #E9, 'é')
test_equal("a character of four bytes", #1F600, '😀')
test_equal("an escape is one character", {#C3, #A9}, "\xC3\xA9")
test_equal("an escape for a character", "é中😀", "\u00E9\u4E2D\U0001F600")
test_equal("raw text", {#E9, '"', #4E2D}, `é"中`)
test_equal("raw text of several lines", "é\n中\n", """
_____é
     中
""")
test_equal("characters and texts together", {'x', #E9, #FF}, "x" & 'é' & "ÿ")
test_equal("nested", {{#E9}, {#4E2D}, -1, 1.5}, {"é", "中", -1, 1.5})
constant NUMBERS = {200, 201}, TWO_BYTES = {#C3, #A9}, NO_CHARACTER = {#D800, 5}
test_equal("numbers stay numbers", 401, NUMBERS[1] + NUMBERS[2])
test_equal("two numbers are not one character", 2, length(TWO_BYTES))
test_equal("half of a pair is a number too", #D800, NO_CHARACTER[1])
test_equal("in the order of their numbers", {1, 1, 1}, {compare("é", "z"), compare("中", "é"), compare("😀", "中")})
switch "中文" do
	case "é" then
		test_fail("switch")
	case "中文" then
		test_pass("switch")
	case else
		test_fail("switch")
end switch

----------------------------------------------------------------------- files

-- the bytes of the file, without the CR that Windows has at the end of lines
function file_bytes()
	sequence bytes = read_file(NAME, BINARY_MODE), result = ""
	for i = 1 to length(bytes) do
		if bytes[i] != '\r' then
			result &= bytes[i]
		end if
	end for
	return result
end function

procedure write_bytes_file(sequence bytes)
	integer ignored = write_file(NAME, bytes, BINARY_MODE)
end procedure

integer fn = open(NAME, "w")
puts(fn, TEXT & "\n")
puts(fn, 'é')
puts(fn, '\n')
printf(fn, "[%-4s|%4s|%.2s]\n", {"é", "中", "éé中"})
puts(fn, "last")
close(fn)
test_equal("puts and printf", BYTES & '\n' & {#C3, #A9, '\n'} & "[" & {#C3, #A9} & "   |   " &
	{#E4, #B8, #AD} & "|" & {#C3, #A9, #C3, #A9} & "]\nlast", file_bytes())

fn = open(NAME, "r")
test_equal("gets", TEXT & "\n", gets(fn))
test_equal("getc", 'é', getc(fn))
test_equal("getc, the end of the line", '\n', getc(fn))
test_equal("gets after getc", "[é   |   中|éé]\n", gets(fn))
test_equal("gets, the last line", "last\n", gets(fn))
test_equal("gets, the end", -1, gets(fn))
close(fn)
test_equal("read_lines", {TEXT, "é", "[é   |   中|éé]", "last"}, read_lines(NAME))

fn = open(NAME, "a")
puts(fn, "ж")
close(fn)
test_equal("append", {'t', #D0, #B6}, tail(file_bytes(), 3))

fn = open(NAME, "u")
test_equal("update: read", "naïve", {getc(fn), getc(fn), getc(fn), getc(fn), getc(fn)})
integer moved = seek(fn, 2)
puts(fn, "é")
moved = seek(fn, 0)
test_equal("update: written", "naéve", {getc(fn), getc(fn), getc(fn), getc(fn), getc(fn)})
close(fn)

fn = open(NAME, "wb")
puts(fn, "ÿ" & 0 & 128)
close(fn)
test_equal("a binary file has a byte for each element", {255, 0, 128}, read_file(NAME, BINARY_MODE))
fn = open(NAME, "rb")
test_equal("a binary file is read as bytes", {255, 0, 128, -1}, {getc(fn), getc(fn), getc(fn), getc(fn)})
close(fn)

-- bytes that are not UTF-8 become the characters with their numbers
constant
	DAMAGED = {'a', #C3, 'b', #E4, #B8, 'c', #F0, #9F, #98, #80, #F0, #9F, #98, #E4, #B8, #AD, #C3},
	READ_AS = {'a', #C3, 'b', #E4, #B8, 'c', #1F600, #F0, #9F, #98, #4E2D, #C3}

function by_character()
	sequence s = ""
	integer f = open(NAME, "r"), c = getc(f)
	while c != -1 do
		s &= c
		c = getc(f)
	end while
	close(f)
	return s
end function

function by_line()
	sequence s = ""
	integer f = open(NAME, "r")
	object line = gets(f)
	while sequence(line) do
		s &= line
		line = gets(f)
	end while
	close(f)
	return s
end function

for i = 0 to 1 do
	-- the second time with a byte order mark, which is left out
	sequence what = "damaged: ", mark = ""
	if i then
		what = "damaged, with a byte order mark: "
		mark = {#EF, #BB, #BF}
	end if
	write_bytes_file(mark & DAMAGED)
	test_equal(what & "getc", READ_AS, by_character())
	test_equal(what & "gets", READ_AS & '\n', by_line())
	test_equal(what & "read_file", READ_AS, read_file(NAME))
	test_equal(what & "read_file, as text", READ_AS & '\n', read_file(NAME, TEXT_MODE))
	test_equal(what & "read_file, as bytes", mark & DAMAGED, read_file(NAME, BINARY_MODE))
end for

-- where the text ends in the middle of a character
for i = 1 to 4 do
	sequence character = {#F0, #9F, #98, #80}, start = character[1 .. i], expected = start
	if i = 4 then
		expected = {#1F600}
	end if
	write_bytes_file("x" & start)
	test_equal(sprintf("%d bytes of a character: getc", i), "x" & expected, by_character())
	test_equal(sprintf("%d bytes of a character: gets", i), "x" & expected & "\n", by_line())
	write_bytes_file(start & "\nx\n")
	test_equal(sprintf("%d bytes of a character, then a new line", i), expected & "\nx\n", by_line())
end for

-- positions are in bytes
write_bytes_file({'a', #C3, #A9, #F0, 'b'})
fn = open(NAME, "r")
sequence places = {}
for i = 1 to 4 do
	places &= getc(fn) & where(fn)
end for
test_equal("where", {'a', 1, 'é', 3, #F0, 4, 'b', 5}, places)
moved = seek(fn, 3)
test_equal("seek", {0, #F0, 'b'}, {moved, getc(fn), getc(fn)})
moved = seek(fn, 1)
test_equal("seek, then gets", {'é', #F0, 'b', '\n'}, gets(fn))
close(fn)

-- characters on both sides of the runtime's buffers
for size = 250 to 260 do
	sequence long = repeat('x', size) & "é中😀" & repeat('y', 300)
	fn = open(NAME, "w")
	puts(fn, long)
	close(fn)
	test_equal(sprintf("a long line, %d", size), 1, equal(long & "\n", by_line()))
end for
sequence large = ""
for i = 1 to 20000 do
	large &= "é中😀 " & remainder(i, 26) + 'a'
end for
test_equal("a large file: write_file", 1, write_file(NAME, large))
test_equal("a large file: read_file", 1, equal(large, read_file(NAME)))
test_equal("a large file: getc", 1, equal(large, by_character()))
test_equal("a large file: gets", 1, equal(large & '\n', by_line()))

test_equal("write_file and read_file leave the lines as they are", {1, "é\r\n中\n"},
	{write_file(NAME, "é\r\n中\n"), read_file(NAME)})
test_equal("write_file, DOS_TEXT", {1, {#C3, #A9, 13, 10}}, {write_file(NAME, "é\n", DOS_TEXT), read_file(NAME, BINARY_MODE)})
test_equal("write_file, UNIX_TEXT", {1, {#C3, #A9, 10}}, {write_file(NAME, "é\r\n", UNIX_TEXT), read_file(NAME, BINARY_MODE)})
test_equal("write_lines", {1, {"é", "中"}}, {write_lines(NAME, {"é", "中"}), read_lines(NAME)})

-- print() and get()
fn = open(NAME, "w")
print(fn, {TEXT, 'é'})
puts(fn, ` "中文" '😀'`)
close(fn)
fn = open(NAME, "r")
test_equal("get: numbers", {GET_SUCCESS, {TEXT, 'é'}}, reader:get(fn))
test_equal("get: a text", {GET_SUCCESS, "中文"}, reader:get(fn))
test_equal("get: a character", {GET_SUCCESS, '😀'}, reader:get(fn))
close(fn)
test_equal("value", {GET_SUCCESS, {"é中", '😀'}}, reader:value(`{"é中", '😀'}`))

------------------------------------------------------------ text functions

test_equal("sprintf", "é中5%", sprintf("é%s%d%%", {"中", 5}))
test_equal("sprintf: widths are characters", "[  é|中  |éé]", sprintf("[%3s|%-3s|%.2s]", {"é", "中", "ééé"}))
test_equal("sprintf: a character", "😀", sprintf("%s", '😀'))
test_equal("upper", "ÉŁ ПРИВЕТ ΩΜΈΓΑ Ա 中 STRAßE", upper("éł привет ωμέγα ա 中 straße"))
test_equal("lower", "éł привет ωμέγα ա 中", lower("ÉŁ ПРИВЕТ ΩΜΈΓΑ Ա 中"))
test_equal("upper: a character", 'É', upper('é'))
test_equal("upper: nested", {"É", {'Ж'}}, upper({"é", {'ж'}}))
test_equal("upper: ÿ and µ go above 255", "ŸΜ", upper("ÿµ"))
test_equal("proper", "Élan Vital Привет Мир", proper("élan VITAL привет МИР"))
test_equal("trim", "é", trim("  é \n"))
test_equal("format", "é: 中", format("[1]: [2]", {"é", "中"}))
test_equal("to_number: the euro sign", 12.5, to_number("€12.50"))

procedure same_case_as_unicode()
	-- wherever the full rules give one character, the simple ones give the same. A
	-- capital sigma depends on where it is.
	integer differ = 0
	for c = 0 to #10FFFF do
		if is_code_point(c) and c != 'Σ' then
			sequence u = upper_case({c}), l = lower_case({c})
			if (length(u) = 1 and upper(c) != u[1]) or (length(l) = 1 and lower(c) != l[1]) then
				differ += 1
			end if
		end if
	end for
	test_equal("upper and lower of every character", 0, differ)
end procedure

same_case_as_unicode()

---------------------------------------------------------------- expressions

regex:regex word = regex:new(`\w+`)
test_equal("regex: places are in characters", {{{1, 2}}, {{4, 5}}, {{8, 8}}}, regex:find_all(word, "éà 日本 😀x"))
test_equal("regex: from", {{4, 5}}, regex:find(word, "éà 日本", 3))
test_equal("regex: groups", {{2, 2}, {0, 0}, {2, 2}}, regex:find(regex:new("(b)|(é)"), "aé"))
test_equal("regex: matches", {"naïve"}, regex:matches(word, "naïve привет"))
test_equal("regex: one character", 1, regex:is_match(regex:new("^.$"), "😀"))
test_equal("regex: case", 1, regex:is_match(regex:new("^ПРИВЕТ É$", regex:CASELESS), "привет é"))
test_equal("regex: a class", {{2, 2}}, regex:find(regex:new("[а-я]"), "xж"))
test_equal("regex: replace", "<Naïve:NAÏVE> <É:É>", regex:find_replace(word, "naïve é", `<\u\1\0:\U\0\E>`))
test_equal("regex: replace with other characters", "中😀", regex:find_replace(regex:new("é"), "é😀", "中"))
test_equal("regex: replace nothing", "-é-😀-", regex:find_replace(regex:new("x*"), "é😀", "-"))
test_true("regex: a look-behind that moves the start comes to an end", length(regex:find_all(regex:new(`(?<=\Ka)`), "aéaa")) >= 3)
test_equal("regex: split", {"é", "中", "xy"}, regex:split(regex:new("·"), "é·中·xy"))
test_equal("regex: escape", "é\\.中", regex:escape("é.中"))

function in_capitals(sequence groups)
	return upper(groups[1])
end function
test_equal("regex: callback", "АБВ x", regex:find_replace_callback(regex:new("[а-я]+"), "абв x", routine_id("in_capitals")))

---------------------------------------------------------------------- memory

atom memory = allocate_string(TEXT)
test_equal("allocate_string", BYTES & 0, peek({memory, length(BYTES) + 1}))
test_equal("peek_string", TEXT, peek_string(memory))
free(memory)
memory = allocate_wstring("é😀")
test_equal("allocate_wstring", {#E9, #D83D, #DE00, 0}, peek2u({memory, 4}))
test_equal("peek_wstring", "é😀", peek_wstring(memory))
free(memory)
atom c_library
ifdef WINDOWS then
	c_library = open_dll("msvcrt.dll")
elsifdef OSX then
	c_library = open_dll("libc.dylib")
elsedef
	c_library = open_dll({"libc.so.6", "libc.so.7", "libc.so"})
end ifdef
integer strlen_ = define_c_func(c_library, "strlen", {C_STRING}, C_SIZE_T)
if strlen_ != -1 then
	test_equal("C gets UTF-8", length(BYTES), c_func(strlen_, {TEXT}))
end if

----------------------------------------------------------- pipes, the console

-- the command that starts this program again
sequence self = "\"" & cmd[1] & "\" "
ifdef EUI then
	self &= "-batch \"" & cmd[2] & "\" "
end ifdef

function answer(sequence how, sequence bytes, integer piece)
	object process = pipe:exec(self & "characters-child " & how, pipe:create())
	if atom(process) then
		return "could not start"
	end if
	integer ignored = pipe:write_bytes(process[pipe:STDIN], bytes)
	ignored = pipe:close(process[pipe:STDIN])
	sequence said = "", part = pipe:read(process[pipe:STDOUT], piece)
	while length(part) do
		for i = 1 to length(part) do
			if part[i] != '\r' then
				said &= part[i]
			end if
		end for
		part = pipe:read(process[pipe:STDOUT], piece)
	end while
	pipe:kill(process)
	return said
end function

test_equal("standard input and output, lines", sprintf("%d:%s\n2:é\n", {length(TEXT) + 1, TEXT}),
	answer("lines", BYTES & '\n' & {#C3, #A9, '\n'}, 256))
test_equal("standard input and output, characters", "233,é20013,中128512,😀",
	answer("characters", {#C3, #A9, #E4, #B8, #AD, #F0, #9F, #98, #80}, 256))
test_equal("a pipe that is read byte by byte", "233,é20013,中128512,😀",
	answer("characters", {#C3, #A9, #E4, #B8, #AD, #F0, #9F, #98, #80}, 1))

object cat = pipe:exec(self & "characters-child lines", pipe:create())
if sequence(cat) then
	test_equal("pipe: write counts bytes", 3, pipe:write(cat[pipe:STDIN], "é\n"))
	integer ignored = pipe:close(cat[pipe:STDIN])
	sequence came = "", some = pipe:read_bytes(cat[pipe:STDOUT], 1)
	while length(some) do
		came &= some
		some = pipe:read_bytes(cat[pipe:STDOUT], 1)
	end while
	test_equal("pipe: read_bytes", {'2', ':', #C3, #A9}, came[1 .. 4])
	pipe:kill(cat)
else
	test_fail("pipe")
end if

--------------------------------------------------------------- other libraries

test_equal("url: encode", "%C3%A9+%E4%B8%AD%2Fx", url:encode("é 中/x"))
test_equal("url: decode", "é 中/x é", url:decode("%C3%A9+%E4%B8%AD%2Fx é"))
map:map query = url:parse_querystring("a%20b=%C3%A9&c=%D0%B6x")
test_equal("url: a query", {"é", "жx"}, {map:get(query, "a b"), map:get(query, "c")})
test_equal("base64 of encoded text", "w6nkuK0=", base64:encode(utf8_encode("é中")))
test_equal("base64 there and back", "é中", utf8_decode(base64:decode("w6nkuK0=")))

map:map m = map:new()
map:put(m, "né", "中文 😀")
map:put(m, "numbers", {1, 300})
for kind = SM_TEXT to SM_RAW do
	test_equal("save_map", 2, map:save_map(m, NAME, kind))
	map:map again = map:load_map(NAME)
	test_equal("load_map", {"中文 😀", {1, 300}}, {map:get(again, "né"), map:get(again, "numbers")})
end for
test_equal("a map file that somebody wrote", 1, write_file(NAME, "é = \"中\"\nname = \"ж\"\n"))
m = map:load_map(NAME)
test_equal("load_map of that", {"中", "ж"}, {map:get(m, "é"), map:get(m, "name")})
integer deleted = delete_file(NAME)

deleted = delete_file("characters.edb")
test_equal("a database", {DB_OK, DB_OK, DB_OK}, {db_create("characters.edb"), db_create_table("таблица 中"),
	db_insert("ключ", {"中文", '😀'})})
db_close()
test_equal("a database, opened again", {DB_OK, {"таблица 中"}, DB_OK}, {db_open("characters.edb"), db_table_list(),
	db_select_table("таблица 中")})
test_equal("a record", {"中文", '😀'}, db_record_data(db_find_key("ключ")))
db_rename_table("таблица 中", "é")
test_equal("a new name", {"é"}, db_table_list())
db_close()
deleted = delete_file("characters.edb")

test_report()
