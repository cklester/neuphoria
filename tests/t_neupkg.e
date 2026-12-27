-- source/neupkg.neu, with a pretend git host on this machine: a server that sends the
-- files of a folder. No other computer is asked for anything.

include std/cmdline.e
include std/filesys.e
include std/hash.e
include std/io.e
include std/json.e
include std/net/webclient.e
include std/os.e
include std/pipeio.e as pipe
include std/search.e
include std/sequence.e
include std/unicode.e
include std/unittest.e
include free_port.e
include make_tar.e

ifdef EUI then
if not web_available() then
	puts(1, "t_neupkg.e: there is no libcurl here\n")
	test_report()
	abort(0)
end if

constant
	cl = command_line(),
	neu = canonical_path(cl[1]),
	start_dir = current_dir(),
	tests_dir = start_dir,
	work = start_dir & SLASH & "neupkg_test_dir",
	tool = canonical_path(".." & SLASH & "source" & SLASH & "neupkg.neu"),
	includes = canonical_path(".." & SLASH & "include"),
	host = work & SLASH & "host",
	app = work & SLASH & "app"

function under(sequence folder, sequence name)
	return folder & SLASH & match_replace("/", name, {SLASH})
end function

procedure make(sequence path, sequence bytes)
	create_directory(dirname(path))
	write_file(path, bytes, BINARY_MODE)
end procedure

integer runs = 0
-- {status, what it wrote}
function run(sequence arguments, sequence program = tool)
	runs += 1
	sequence out = sprintf("%s%sout%d.txt", {work, SLASH, runs}),
		cmd = sprintf(`"%s" -batch -i "%s" "%s" %s > "%s" 2>&1`, {neu, includes, program, arguments, out})
	ifdef WINDOWS then
		sequence bat = sprintf("%s%srun%d.bat", {work, SLASH, runs})
		write_file(bat, "@" & cmd & "\r\n")
		cmd = `cmd /c "` & bat & `"`
	end ifdef
	integer status = system_exec(cmd, 2)
	return {status, read_file(out, TEXT_MODE)}
end function

procedure works(sequence name, sequence arguments, sequence wanted)
	sequence r = run(arguments)
	test_equal(name & ": status", 0, r[1])
	if not match(wanted, r[2]) then
		test_equal(name, wanted, r[2])
	else
		test_pass(name)
	end if
end procedure

procedure fails(sequence name, sequence arguments, sequence wanted)
	sequence r = run(arguments)
	test_equal(name & ": status", 1, r[1])
	if not match(wanted, r[2]) or match("ex.err", r[2]) then
		test_equal(name, wanted, r[2])
	else
		test_pass(name)
	end if
end procedure

--
-- The pretend host
--

function pkt(sequence line)
	return sprintf("%04x", length(line) + 4) & line
end function

map tags = {=>} -- address => {{tag, commit}, ...}

procedure write_refs(sequence address)
	sequence s = pkt("# service=git-upload-pack\n") & "0000" &
		pkt(repeat('e', 40) & " HEAD" & 0 & "multi_ack symref=HEAD:refs/heads/main\n") &
		pkt(repeat('e', 40) & " refs/heads/main\n")
	for t in tags[address] do
		s &= pkt(t[2] & " refs/tags/" & t[1] & "\n")
	end for
	make(under(host, address & ".git/info/refs"), s & "0000")
end procedure

-- files: {{name, bytes}, ...}
procedure publish(sequence address, sequence tag, sequence files, sequence extra = "")
	sequence commit = address & tag & extra
	for f in files do
		commit &= f[1] & 0 & f[2] & 0
	end for
	commit = sha256(commit)
	commit = commit[1..40]
	sequence tar = tar_entry("top-" & commit & "/", "", '5')
	for f in files do
		tar &= tar_entry("top-" & commit & "/" & f[1], f[2])
	end for
	sequence folder = "/archive/"
	if begins("gitlab.com/", address) then
		folder = "/-/archive/"
	end if
	make(under(host, address & folder & commit & ".tar.gz"), make_gzip(tar & extra & END_OF_TAR))
	sequence list = {}
	if find(address, map_keys(tags)) then
		for t in tags[address] do
			if not equal(t[1], tag) then
				list = append(list, t)
			end if
		end for
	end if
	tags[address] = append(list, {tag, commit})
	write_refs(address)
end procedure

function map_keys(map m)
	sequence result = {}
	for key => value in m do
		result = append(result, key)
	end for
	return result
end function

-- a package with one file, whose function says which version it is
procedure package(sequence address, sequence tag, sequence needs = "", sequence more = "")
	sequence name = address[rfind('/', address)+1..$]
	publish(address, tag, {
		{"neu.json", sprintf(`{"name": "%s", "packages": {%s}%s}`, {name, needs, more})},
		{name & ".e", sprintf("namespace %s\npublic function version()\nreturn \"%s %s\"\nend function\n", {name, name, tag})}
	})
end procedure

if file_exists(work) then
	remove_directory(work, 1)
end if
create_directory(work)
create_directory(host)

constant port = free_port(), address = "http://127.0.0.1:" & port
-- GitHub's search: page N of the answer is in the file searchN.json, and a file with a
-- number in it stands for that status
constant SEARCH = `
include std/convert.e
include std/io.e
include std/json.e
function search(map request)
	if not equal(param(request, "q"), "topic:neuphoria-package") or
			not equal(param(request, "per_page"), "100") or
			not equal(header(request, "User-Agent"), "neupkg") then
		return error_reply(422)
	end if
	object text = read_file(FOLDER & "/search" & param(request, "page") & ".json", TEXT_MODE)
	if atom(text) then
		return error_reply(404)
	elsif length(text) < 5 then
		return error_reply(to_number(text[1..3]))
	end if
	return json_reply(json_parse(text))
end function
route("GET /api.github.com/search/repositories", routine_id("search"))
`
make(under(work, "host.neu"), "include std/net/server.e\n" &
	sprintf("constant FOLDER = `%s`\n", {host}) & SEARCH &
	sprintf("static_files(\"/\", `%s`)\nserve(%s, {\"log\" => 0})\n", {host, port}))
make(under(host, "ready.txt"), "yes")
object server = pipe:exec(sprintf(`"%s" -batch -i "%s" "%s"`, {neu, includes, under(work, "host.neu")}), pipe:create())
integer ready = 0
for i = 1 to 100 do
	object r = http_get(address & "/ready.txt", {}, 2)
	if not is_error(r) and r[HTTP_STATUS] = 200 then
		ready = 1
		exit
	end if
	sleep(0.1)
end for
test_true("the pretend host answers", ready)
setenv("NEUPKG_MIRROR", address)
setenv("NEUPKG_CACHE", work & SLASH & "cache")

constant HIDDEN = "raw.githubusercontent.com/cklester/neuphoria/main/packaging/hidden-packages.txt"
procedure hide(sequence lines)
	make(under(host, HIDDEN), "# hidden\n" & lines)
end procedure
hide("")

package("github.com/ann/text", "v1.0.0")
package("github.com/ann/text", "v1.2.0")
package("github.com/ann/text", "v1.10.0")
package("github.com/ann/text", "v2.0.0")
package("github.com/ann/text", "v3.0.0-beta")
package("github.com/ann/csv", "v1.0.0", `"github.com/ann/text": "1.0.0"`)
package("github.com/ann/csv", "1.1.0", `"github.com/ann/text": "1.2.0"`)
package("gitlab.com/bob/group/tab", "v0.3.0", `"github.com/ann/text": "1.0"`)
package("codeberg.org/cat/old", "v1.0.0", `"github.com/ann/text": "2.0.0"`)
package("codeberg.org/cat/csv", "v1.0.0")

--
-- new
--

chdir(work)
works("new", "new app", "neu.json")
test_true("new: .gitignore", match("neu_packages/", read_file(under(app, ".gitignore"), TEXT_MODE)))
test_equal("new: the program runs", {0, "Hello from app!\n"}, run("", under(app, "app.neu")))
object json = json_to_data(json_parse(read_file(under(app, "neu.json"), TEXT_MODE)))
test_equal("new: the name", "app", json["name"])
test_equal("new: no packages", {=>}, json["packages"])
fails("new, again", "new app", "has a neu.json already")
fails("new, a bad name", "new App!", "cannot be the name of a project")
fails("new, a reserved name", "new std", "cannot be the name of a project")
create_directory(work & SLASH & "My Game")
chdir(work & SLASH & "My Game")
works("new, in this folder", "new", "neu.json")
json = json_to_data(json_parse(read_file("neu.json", TEXT_MODE)))
test_equal("new, in this folder: the name", "my_game", json["name"])

--
-- Words
--

works("help", "help", "neupkg add ann/csv")
works("nothing", "", "neupkg add ann/csv")
fails("a wrong command", "instal", "there is no command instal")
fails("a wrong option", "install -quiet", "there is no option -quiet")
fails("add without a package", "add", "needs the package too")
fails("too much", "list all", "too much")
chdir(host)
fails("no project", "install", "neupkg new")

--
-- search, which needs no project
--

procedure answer(integer page, sequence text)
	write_file(sprintf("%s%ssearch%d.json", {host, SLASH, page}), text, TEXT_MODE)
end procedure

function repository(sequence name, sequence about, sequence topics = "")
	return sprintf(`{"full_name": "%s", "description": %s, "topics": ["neuphoria-package"%s]}`, {name, about, topics})
end function

answer(1, `{"total_count": 5, "items": [` & join({
	repository("bob/table", `"Tables with lines"`, `, "terminal"`),
	repository("Ann/csv", `"Reads and writes CSV"`),
	repository("ann/plain", "null"),
	repository("cat/caf\u00e9", `"cannot be added"`),
	repository("cat/words", `"Gr\u00fc\u00dfe \u001b[31m in the terminal"`)}, ", ") & "]}")
constant
	ADVICE = "Anyone can offer a package, and nobody checks them: look at it on GitHub first.\n",
	WORDS = "cat/words  Gr" & #FC & #DF & "e [31m in the terminal\n"
test_equal("search", {0, "Ann/csv    Reads and writes CSV\nann/plain\nbob/table  Tables with lines\n" & WORDS &
	"\nTo add one: neupkg add Ann/csv\n" & ADVICE}, run("search"))
test_equal("search, a word", {0, "Ann/csv  Reads and writes CSV\n\nTo add one: neupkg add Ann/csv\n" & ADVICE},
	run("search WRITES"))
test_equal("search, a topic", {0, "bob/table  Tables with lines\n" & WORDS & "\nTo add one: neupkg add bob/table\n" &
	ADVICE}, run("search terminal"))
test_equal("search, all of the words", {0, "bob/table  Tables with lines\n\nTo add one: neupkg add bob/table\n" &
	ADVICE}, run("search terminal lines"))
works("search, nothing fits", "search terminal csv", "No package on GitHub has terminal and csv")
works("search, not the topic that all have", "search neuphoria-package", "No package on GitHub has")

function popular(sequence name, sequence about, sequence stars, sequence date)
	return sprintf(`{"full_name": "%s", "description": %s, "stargazers_count": %s, "pushed_at": %s}`,
		{name, about, stars, date})
end function
sequence before_stars = read_file(host & SLASH & "search1.json", TEXT_MODE)
answer(1, `{"items": [` & join({
	popular("ann/a", `"Many"`, "1234", `"2026-12-27T18:03:01Z"`),
	popular("ann/b", `"One"`, "1", `"2025-01-02T03:04:05Z"`),
	popular("ann/c", `"None"`, "0", `"2026-09-30T00:00:00Z"`),
	popular("ann/d", "null", "2", "null"),
	popular("ann/e", `"Odd"`, "null", `"2026-13-01"`)}, ", ") & "]}")
test_equal("search, stars and date", {0, "ann/a  Many (1234 stars, changed Dec 2026)\n" &
	"ann/b  One (1 star, changed Jan 2025)\nann/c  None (changed Sep 2026)\nann/d  (2 stars)\nann/e  Odd\n" &
	"\nTo add one: neupkg add ann/a\n" & ADVICE}, run("search"))
works("search, not in stars and date", "search changed", "No package on GitHub has")
answer(1, before_stars)

hide("junk github.com/ann Everything of hers\r\nharmful github.com/Bob/Table Bad\n")
test_equal("search, without what is hidden", {0, WORDS & "\nTo add one: neupkg add cat/words\n" & ADVICE}, run("search"))
hide("junk github.com/an Another owner\njunk github.com/ann/cs Another name\njunk github.com All\n" &
	"later github.com/ann/csv A kind that is not known\njunk\n\n")
works("search, nothing hidden by mistake", "search writes", "Ann/csv  Reads")
works("search, no word about the list", "search writes", "Ann/csv")
make(under(host, HIDDEN), "<html>")
works("search, the list is something else", "search writes", "cannot be reached")
delete_file(under(host, HIDDEN))
works("search, no list", "search writes", "cannot be reached")
works("search, no list: the packages", "search writes", "Ann/csv  Reads")
hide("")

-- the real list: each line has a level, an address and a reason
sequence real = read_lines(tests_dir & SLASH & ".." & SLASH & "packaging" & SLASH & "hidden-packages.txt")
test_equal("the real list starts with #", '#', real[1][1])
for line in real do
	sequence words = split(line, ' ', 1)
	if length(words) and line[1] != '#' then
		test_true("the real list: " & line, length(words) > 2 and find(words[1], {"junk", "harmful"}) and
			find('/', words[2]))
	end if
end for

sequence many = {}
for i = 1 to 100 do
	many = append(many, repository(sprintf("dan/p%d", i), `"One of many"`))
end for
answer(1, `{"items": [` & join(many, ", ") & "]}")
answer(2, `{"items": [` & repository("eve/last", `"On the second page"`) & "]}")
works("search, a second page", "search second", "eve/last  On the second page")
answer(1, `{"items": []}`)
works("search, no packages", "search", "There are no packages")
answer(1, `{"message": "no"}`)
fails("search, another answer", "search", "does not understand")
answer(1, "403")
fails("search, too often", "search", "Try again in a minute")
answer(1, "500")
fails("search, an error", "search", "GitHub answered with status 500")

--
-- add
--

function program()
	return run("", under(app, "use.neu"))
end function

chdir(app)
works("list, empty", "list", "no packages")
works("install, empty", "install", "0 packages")
works("add", "add ann/csv 1.0.0", "Added csv 1.0.0")
make(under(app, "use.neu"), "include csv/csv.e\ninclude text/text.e\nputs(1, csv:version() & \", \" & text:version() & \"\\n\")\n")
test_equal("the lowest version that is enough", {0, "csv v1.0.0, text v1.0.0\n"}, program())
works("add, a newer one", "add https://github.com/Ann/CSV.git", "Added csv 1.1.0")
test_equal("its need came too", {0, "csv 1.1.0, text v1.2.0\n"}, program())
works("add, for more than one", "add gitlab.com/bob/group/tab", "To use it: include tab/tab.e")
test_equal("the highest that is asked for", {0, "csv 1.1.0, text v1.2.0\n"}, program())
works("list", "list", "needed by csv and tab")
works("check", "check", "3 packages are as")
json = json_to_data(json_parse(read_file("neu.json", TEXT_MODE)))
test_equal("neu.json", {"github.com/ann/csv" => "1.1.0", "gitlab.com/bob/group/tab" => "0.3.0"}, json["packages"])
sequence lock_text = read_file("neu.lock", TEXT_MODE), json_text_before = read_file("neu.json", TEXT_MODE)

fails("a version that does not go with others", "add codeberg.org/cat/old",
	"Those versions do not go together")
fails("two with the same name", "add codeberg.org/cat/csv", "are both called csv")
fails("no such repository", "add ann/nothing", "there is no public repository github.com/ann/nothing")
fails("no such version", "add ann/text 1.5.0", "It has 3.0.0-beta, 2.0.0, 1.10.0, 1.2.0, 1.0.0")
fails("not an address", "add csv", "is not the address of a package")
fails("another host", "add example.com/ann/csv", "is not the address of a package")
fails("not a version", "add ann/text new", "is not a version")
test_equal("neu.json is as before", json_text_before, read_file("neu.json", TEXT_MODE))
test_equal("neu.lock is as before", lock_text, read_file("neu.lock", TEXT_MODE))
test_equal("the packages are as before", {0, "csv 1.1.0, text v1.2.0\n"}, program())

--
-- install, from neu.lock
--

remove_directory(app & SLASH & "neu_packages", 1)
fails("check, nothing there", "check", "is missing")
create_directory(app & SLASH & "deep")
chdir(app & SLASH & "deep")
works("install, from a folder in the project", "install", "3 packages")
chdir(app)
test_equal("installed", {0, "csv 1.1.0, text v1.2.0\n"}, program())
test_equal("neu.lock did not change", lock_text, read_file("neu.lock", TEXT_MODE))
setenv("NEUPKG_MIRROR", "http://127.0.0.1:1")
remove_directory(app & SLASH & "neu_packages", 1)
works("install, without a network", "install", "3 packages")
works("list, without a network", "list", "text")
fails("the host cannot be reached", "add ann/text", "cannot reach github.com/ann/text")
fails("search, without a network", "search", "cannot reach GitHub")
setenv("NEUPKG_MIRROR", address)

--
-- Changes here
--

make(under(app, "neu_packages/csv/csv.e"), "namespace csv\npublic function version()\nreturn \"mine\"\nend function\n")
fails("check, changed", "check", "csv is not what neu.lock describes")
fails("install, changed", "install", "were changed here")
test_equal("the change is still there", {0, "mine, text v1.2.0\n"}, program())
works("install -force", "install -force", "3 packages")
test_equal("the change is gone", {0, "csv 1.1.0, text v1.2.0\n"}, program())
make(under(app, "neu_packages/tab/more.e"), "")
fails("check, a file more", "check", "tab is not what")
delete_file(under(app, "neu_packages/tab/more.e"))
works("check, right again", "check", "3 packages")
make(under(app, "neu_packages/mine/mine.e"), "-- not from neupkg\n")
works("install, with a folder of my own", "install", "3 packages")
test_true("which stays", file_exists(under(app, "neu_packages/mine/mine.e")))

--
-- update and remove
--

works("add, directly", "add ann/text 1.2.0", "Added text 1.2.0")
works("update", "update text", "github.com/ann/text: 1.10.0, was 1.2.0")
test_equal("updated", {0, "csv 1.1.0, text v1.10.0\n"}, program())
works("update, nothing", "update", "There is nothing newer")
works("update, a larger step", "update", "there is 2.0.0 too")
fails("update, not there", "update none", "has no package none")
works("remove, still needed", "remove text", "stays because csv and tab need it")
test_equal("back to what is asked for", {0, "csv 1.1.0, text v1.2.0\n"}, program())
fails("remove, not direct", "remove text", "text is here because csv and tab need it")
works("remove", "remove csv", "Removed csv")
test_equal("removed", 0, file_exists(under(app, "neu_packages/csv")))
works("remove the last", "remove tab", "Removed tab")
test_equal("and what it needed", 0, file_exists(under(app, "neu_packages/text")))
test_true("but not my own folder", file_exists(under(app, "neu_packages/mine/mine.e")))
works("check, none", "check", "0 packages")

--
-- Hidden packages
--

package("github.com/eve/junk", "v1.0.0")
package("github.com/eve/harm", "v1.0.0")
package("github.com/eve/uses", "v1.0.0", `"github.com/eve/harm": "1.0.0"`)
hide("junk github.com/eve Junk\n")
works("add, junk", "add eve/junk", "Added junk 1.0.0")
works("add, not yet known as harmful", "add eve/harm", "Added harm 1.0.0")
hide("harmful github.com/eve/harm It reads your passwords\njunk github.com/eve Junk\n" &
	"harmful github.com/eve/gone Its host removed it\n")
fails("add, harmful", "add eve/harm", "github.com/eve/harm is on the list of harmful packages: It reads your passwords")
fails("add, harmful and gone", "add eve/gone", "Its host removed it")
fails("add, it needs a harmful one", "add eve/uses", "github.com/eve/harm is on the list")
test_equal("which is not there", 0, file_exists(under(app, "neu_packages/uses")))
fails("install, harmful", "install", "\"neupkg remove\" takes it out")
fails("install -force, harmful", "install -force", "github.com/eve/harm is on the list")
fails("update, harmful", "update", "github.com/eve/harm is on the list")
works("remove, harmful", "remove harm", "Removed harm")
test_equal("it is gone", 0, file_exists(under(app, "neu_packages/harm")))
works("install, junk", "install", "1 package is")
works("remove, junk", "remove junk", "Removed junk")
hide("")

--
-- Things that are wrong at the host
--

function lock_with(sequence what, sequence instead)
	sequence text = read_file("neu.lock", TEXT_MODE)
	write_file("neu.lock", match_replace(what, text, instead), TEXT_MODE)
	return text
end function

works("add text", "add ann/text 1.0.0", "Added text")
sequence before = tags["github.com/ann/text"]
publish("github.com/ann/text", "v1.0.0", {{"neu.json", `{"name": "text"}`}, {"text.e", "-- bad"}}, repeat(0, 512))
fails("a tag that was moved", "add ann/text 1.0.0", "was moved to other files")
remove_directory(work & SLASH & "cache", 1)
works("install still gets the first files", "install", "1 package is")
tags["github.com/ann/text"] = before
write_refs("github.com/ann/text")

sequence kept = lock_with(sha256(""), "")
object locked = json_to_data(json_parse(kept))
locked = locked["packages"]
locked = locked["github.com/ann/text"]
kept = lock_with(locked["sha256"], repeat('0', 64))
remove_directory(work & SLASH & "cache", 1)
fails("other files than in neu.lock", "install", "are not the ones that neu.lock describes")
write_file("neu.lock", kept, TEXT_MODE)
sequence cached = under(work, "cache/github.com/ann/text/" & locked["commit"] & ".tar.gz")
make(cached, "damaged")
works("a damaged download is fetched again", "install", "1 package is")
test_true("and replaced", length(read_file(cached, BINARY_MODE)) > 1000)
write_file("neu.lock", "{", TEXT_MODE)
fails("a damaged neu.lock", "install", "neu.lock is not right")
write_file("neu.lock", kept, TEXT_MODE)

constant GOOD = {"neu.json", `{"name": "bad"}`}
procedure bad(sequence name, sequence files, sequence wanted, sequence extra = "")
	publish("github.com/eve/bad", "v1.0.0", files, extra)
	fails(name, "add eve/bad", wanted)
	test_equal(name & ": nothing is left", 0, file_exists(under(app, "neu_packages/bad")))
end procedure
bad("no neu.json", {{"a.e", ""}}, "is not a Neuphoria package")
bad("a damaged neu.json", {{"neu.json", "{"}}, "its neu.json is not right")
bad("no name", {{"neu.json", "{}"}}, `"name" in its neu.json is missing`)
bad("the name std", {{"neu.json", `{"name": "std"}`}}, `"name" in its neu.json is missing`)
bad("a name that leads out", {{"neu.json", `{"name": "../x"}`}}, `"name" in its neu.json is missing`)
bad("a file that leads out", {GOOD, {"../../../evil.e", ""}}, "a name that is not safe")
bad("a link", {GOOD}, "which is a link", tar_entry("top/link", "", '2', "/etc/passwd"))
bad("two names that differ in case", {GOOD, {"a.e", ""}, {"A.e", ""}}, "two files named")
bad("a newer Neuphoria", {{"neu.json", `{"name": "bad", "neuphoria": "99.0"}`}}, "bad 1.0.0 needs Neuphoria 99.0")
bad("a need that is not an address", {{"neu.json", `{"name": "bad", "packages": {"csv": "1.0"}}`}},
	"is not the address of a package")
make(under(host, "github.com/eve/web.git/info/refs"), "<html>")
fails("not a git host", "add eve/web", "did not answer as a git repository does")
tags["github.com/eve/empty"] = {}
write_refs("github.com/eve/empty")
fails("no versions", "add eve/empty", "its author has to add a tag")

-- a tag with a message: the commit is in the line with ^{}
package("github.com/eve/noted", "v1.0.0")
sequence noted = tags["github.com/eve/noted"]
tags["github.com/eve/noted"] = {{"v1.0.0", repeat('a', 40)}, {"v1.0.0^{}", noted[1][2]}}
write_refs("github.com/eve/noted")
works("a tag with a message", "add eve/noted", "Added noted 1.0.0")

--
-- Notes about the files
--

publish("github.com/eve/spaces", "v1.0.0", {{"neu.json", `{"name": "spaces"}`},
	{"spaces.e", "-- hello\n\nnamespace text\nglobal integer x = 1\n"}})
works("the same namespace", "add eve/spaces", "both use the namespace text")
works("global names", "install", "declares global names")
works("remove spaces", "remove spaces", "Removed")

--
-- C libraries
--

ifdef WINDOWS then
	constant SYSTEM = "windows"
elsifdef OSX then
	constant SYSTEM = "macos"
elsedef
	constant SYSTEM = "linux"
end ifdef

constant LIBRARY = "not really a library",
	ARCHIVE = make_gzip(tar_entry("lib-1/", "", '5') & tar_entry("lib-1/liba.so", LIBRARY) & END_OF_TAR)
make(under(host, "example.com/lib.tar.gz"), ARCHIVE)
make(under(host, "example.com/plain.so"), LIBRARY)

procedure library(sequence tag, sequence inside)
	package("github.com/eve/wrap", tag, "", sprintf(`, "libraries": [{"name": "a", "%s": {%s}}]`, {SYSTEM, inside}))
end procedure
constant IN_ARCHIVE = `"url": "https://example.com/lib.tar.gz", "sha256": "` & sha256(ARCHIVE) & `", "file": "lib-1/`
library("v1.0.0", IN_ARCHIVE & `liba.so"`)
library("v1.1.0", IN_ARCHIVE & `liba.so", "as": "b.so"`)
library("v1.2.0", `"url": "https://example.com/plain.so", "sha256": "` & sha256(LIBRARY) & `", "file": "plain.so"`)
library("v1.3.0", `"install": "sudo apt install a"`)
library("v1.4.0", `"url": "https://example.com/plain.so", "sha256": "` & repeat('0', 64) & `", "file": "plain.so"`)
library("v1.5.0", IN_ARCHIVE & `other.so"`)
library("v1.6.0", IN_ARCHIVE & `liba.so", "as": "../x.so"`)
library("v1.7.0", `"url": "http://example.com/plain.so", "sha256": "` & sha256(LIBRARY) & `", "file": "plain.so"`)
package("github.com/eve/wrap", "v1.8.0", "", `, "libraries": [{"name": "a", "amiga": {}}]`)

function libraries()
	object list = dir(app & SLASH & "neu_packages" & SLASH & ".libraries")
	sequence names = {}
	if sequence(list) then
		for l in list do
			if not find(l[D_NAME], {".", ".."}) then
				names = append(names, l[D_NAME])
			end if
		end for
	end if
	return names
end function

works("a library in an archive", "add eve/wrap 1.0.0", "Added wrap")
test_equal("it is there", LIBRARY, read_file(under(app, "neu_packages/.libraries/liba.so"), BINARY_MODE))
works("a library with another name", "add eve/wrap 1.1.0", "Added wrap")
test_equal("only that one", {"b.so"}, libraries())
works("a library that is a file", "add eve/wrap 1.2.0", "Added wrap")
test_equal("only the file", {"plain.so"}, libraries())
fails("a library that was changed", "add eve/wrap 1.4.0", "its SHA-256 is different")
fails("a library that is not in the archive", "add eve/wrap 1.5.0", `has no file "lib-1/other.so"`)
fails("a library that leads out", "add eve/wrap 1.6.0", "a file name that is not right")
fails("a library without https", "add eve/wrap 1.7.0", "which starts with https://")
test_equal("still the file", {"plain.so"}, libraries())
works("a library of the system", "add eve/wrap 1.3.0", "To install it: sudo apt install a")
test_equal("no file", {}, libraries())
works("no library for this system", "add eve/wrap 1.8.0", "It may not work here")

pipe:kill(server)
chdir(start_dir)
sleep(0.3) -- Windows keeps the folder of a program that is ending
remove_directory(work, 1)

end ifdef

test_report()
