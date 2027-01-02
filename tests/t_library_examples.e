-- The examples in the comments of the library: do they give what they say?
--
-- A line such as   ? sqrt(16)      -- 4   is checked. The value can also be on the next line.
-- It is not if the value starts with "such as" or "on Windows": that one is only for the reader.
-- An example that has no such line is not run, but it must be a program without errors.
--
-- To check one file:  neu t_library_examples.e sequence

include std/unittest.e
include std/data.e as data
include std/filesys.e
include std/io.e
include std/sequence.e
include std/text.e
include std/search.e

ifdef not EUC then

-- those with texts that are written for this test
constant FILES = {"sequence", "text", "io", "filesys", "math", "sort", "search", "types", "convert", "map", "console", "datetime", "stats", "regex",
	"get", "pretty", "error", "utils", "cmdline", "os", "rand", "primes", "socket", "net/common", "net/url", "net/dns", "machine", "dll", "eumem",
	"eds", "serialize", "base64", "image", "hash", "json", "data", "store", "store_eds", "sqlite", "sql", "archive", "graphics", "graphcst",
	"unicode", "locale", "localeconv", "task",
	"flags", "wildcard", "stack", "mathcons", "fenv",
	"../euphoria/info", "../euphoria/keywords", "../euphoria/syncolor", "../euphoria/tokenize", "../euphoria/debug/debug"}

-- what the examples of a file take for granted: a variable, and how it is made
constant GIVEN = {
	"data" => {"game", `map game = {"players" => {{"name" => "Ann", "hp" => 100}, {"name" => "Bob", "hp" => 80}},
		"options" => {"sound" => {"volume" => 7}}}`},
	"store" => {"s", `atom s = store_open(":memory:")`},
	"sqlite" => {"db", `object db = sqlite_open(":memory:")
		sequence friends = {{"Ann", 31}, {"Bo", 27}}
		sqlite_must(sqlite_exec(db, "create table friend (name text, age int)"))`},
	"sql" => {"db", `object db = sql_open(":memory:")
		sequence friends = {{"Ann", 31}, {"Bo", 27}}`}
}

constant INCLUDE = canonical_path("../include")
integer failed = 0
constant WORK = "library_examples_dir"

constant CHECKER = `
integer bad = 0

function near(object a, object b)
	if atom(a) and atom(b) then
		atom size = 1
		if b > 1 or b < -1 then
			size = b
			if size < 0 then
				size = -size
			end if
		end if
		return a = b or (a - b < size * 0.00001 and b - a < size * 0.00001)
	elsif not sequence(a) or not sequence(b) then
		return equal(a, b)
	elsif length(a) != length(b) then
		return 0
	end if
	for i = 1 to length(a) do
		if not near(a[i], b[i]) then
			return 0
		end if
	end for
	return 1
end function

public procedure checks(object is, object says, sequence place)
	if not near(is, says) then
		bad += 1
		printf(1, "%s: the text says something else. It is\n", {place})
		? is
	end if
end procedure

public procedure runs(object is)
	is = is
end procedure

public procedure checks_end()
	abort(bad > 0)
end procedure
`

-- does the example make this variable itself?
function declares(sequence code, sequence name)
	for line in code do
		for kind in {"atom ", "object ", "map "} do
			if begins(kind & name & " = ", line) then
				return 1
			end if
		end for
	end for
	return 0
end function

-- the value that the text gives after code such as  ? x   -- value
function value_at(sequence line)
	integer at = 0
	for i = 2 to length(line) - 2 do
		if line[i .. i + 2] == "-- " and find(line[i - 1], " \t") then
			at = i
		end if
	end for
	return at
end function

sequence extra = command_line()
sequence wanted = FILES
if length(extra) > 2 and file_exists(INCLUDE & "/std/" & extra[3] & ".e") then
	wanted = extra[3 .. 3]
end if

delete_file("ex.err")
if file_exists(WORK) then
	remove_directory(WORK, 1) -- of a run that failed
end if
create_directory(WORK)
write_file(WORK & "/" & "checker.e", CHECKER)

integer count = 0
sequence neu = canonical_path(command_line()[1])

for name in wanted do
	sequence lines = read_lines(INCLUDE & "/std/" & name & ".e")
	sequence runs = "", others = ""
	sequence flat = find_replace('/', name, '_')
	sequence code = {}
	integer inside = 0, other = 0, checked = 0, started = 0
	for nr, line in lines do
		sequence text = trim_head(line)
		if not begins("--", text) then
			inside = 0
			other = 0
			continue
		end if
		text = tail(text, length(text) - 2)
		if begins(" ", text) then
			text = tail(text)
		end if
		if begins("```", text) then
			if other then
				other = 0 -- the end of one that is not a program
			elsif inside then
				count += 1
				if data:has(GIVEN, name) and not declares(code, GIVEN[name][1]) then
					code = prepend(code, GIVEN[name][2])
				end if
				sequence file = sprintf("%s_%d.e", {flat, started})
				write_file(WORK & "/" & file, "include checker.e\ninclude std/" & name & ".e\n"
					& join(code, "\n") & "\n")
				if checked then
					runs &= sprintf("include %s as ex%d\n", {file, started})
				else
					others &= sprintf("include %s as ex%d\n", {file, started})
				end if
				inside = 0
			else
				inside = trim(text) == "```"
				other = not inside
				code = {}
				checked = 0
				started = nr
			end if
			continue
		end if
		if not inside then
			continue
		end if
		sequence start = trim_head(text)
		if begins("? ", start) then
			integer at = value_at(text)
			sequence value = ""
			if at then
				value = text[at + 3 .. $]
				text = text[1 .. at - 1]
			elsif nr < length(lines) and match("-- -- ", lines[nr + 1]) then
				value = lines[nr + 1]
				value = value[match("-- -- ", value) + 6 .. $]
			end if
			if begins("such as ", value) or begins("on ", value) then
				text = sprintf("runs(%s)", {trim(trim_head(text, " \t?"))})
			elsif length(value) then
				checked = 1
				text = sprintf("checks(%s, %s, \"%s.e:%d\")",
					{trim(trim_head(text, " \t?")), value, name, nr})
			end if
		end if
		code = append(code, text)
	end for

	for how in {{runs, "", "run"}, {others, "-test ", "test"}} do
		if length(how[1]) = 0 then
			continue
		end if
		sequence main = flat & "_" & how[3] & ".ex"
		write_file(WORK & "/" & main, "include checker.e\n" & how[1] & "checks_end()\n")
		chdir(WORK)
		integer status = system_exec(sprintf(`"%s" -batch %s-i "%s" "%s"`, {neu, how[2], INCLUDE, main}), 2)
		chdir("..")
		failed += status != 0
		test_equal("the examples of " & name & ".e, " & how[3], 0, status)
	end for
end for

test_true("there are examples", count > 0)
if failed = 0 then
	remove_directory(WORK, 1)
end if

end ifdef

test_report()
