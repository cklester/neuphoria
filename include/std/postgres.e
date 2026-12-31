--****
-- == PostgreSQL Databases
--
-- <<LEVELTOC level=2 depth=4>>
--
-- [[https://www.postgresql.org/|PostgreSQL]] is a database server, which many
-- programs on many computers can use at the same time. The functions here are like those
-- of [[:SQLite Databases]]. To write one program for both, use
-- [[:SQLite or PostgreSQL]].
--
-- This file uses PostgreSQL's own C library, **libpq**, which is not part of Neuphoria:
-- * //Linux//: the package is called ##libpq5## or ##postgresql-libs##.
-- * //macOS//: ##brew install libpq##, or [[https://postgresapp.com/|Postgres.app]].
-- * //Windows//: the [[https://www.postgresql.org/download/windows/|installer]] of PostgreSQL
--   brings it. Its "Command Line Tools" are enough. A ##libpq.dll## next to your program or
--   on the PATH works too.
--
-- Without libpq a program that includes this file still starts: [[:pg_available]] returns
-- 0, and [[:pg_open]] an error value.
--
-- <eucode>
-- include std/postgres.e
--
-- object db = pg_open("postgres://ann:secret@localhost/shop")
-- if pg_is_error(db) then
--     puts(2, db[3] & '\n')
--     abort(1)
-- end if
--
-- pg_must(pg_exec(db, "create table if not exists friend (name text, age int)"))
-- pg_must(pg_exec(db, "insert into friend values (?, ?)", {"Ann", 31}))
--
-- for row in pg_must(pg_query(db, "select name, age from friend where age > ?", {30})) do
--     puts(1, $"{row[1]} is {row[2]}\n")
-- end for
-- pg_close(db)
-- </eucode>
--
-- === Values
--
-- |= PostgreSQL                                  |= Neuphoria |
-- | smallint, integer, bigint                    | an integer |
-- | real, double precision, numeric              | an atom |
-- | boolean                                      | 1 or 0 |
-- | text, varchar, char                          | text: a sequence of characters |
-- | bytea                                        | ##{SQL_BLOB, bytes}##, from [[:pg_blob]] |
-- | a list of these, such as ##integer[]##       | a sequence; to give one, use [[:pg_list]] |
-- | NULL                                         | ##SQL_NULL## |
-- | anything else: dates, uuid, json and so on   | text, as PostgreSQL writes it |
--
-- * **Compare with** ##equal()##. ##SQL_NULL## is a sequence, so that it is
--   never mistaken for 0 or an empty text: write ##if equal(v, SQL_NULL) then##.
-- * An atom has about 16 digits. For every digit of a longer ##numeric##, get it as text:
--   ##select price::text##.
-- * [[:json_parse]] reads a ##json## or ##jsonb## value, and [[:json_text]] makes the text to
--   store in one.
--
-- === Parameters
--
-- Give values to a statement as parameters, not by putting them in the SQL
-- text. Then a quote in a name does no harm, and nobody can slip SQL of their
-- own into your program.
--
-- Each ##?## in the SQL takes the next value of a sequence. ##$1##, ##$2## and so on, as
-- PostgreSQL has them, take a value by its number. A name such as ##:age## takes its value
-- from a map:
--
-- <eucode>
-- pg_exec(db, "insert into friend values (?, ?)", {"Ann", 31})
-- pg_exec(db, "insert into friend values (:name, :age)", {"name" => "Bo", "age" => 27})
-- </eucode>
--
-- * One text is a sequence with that text in it: ##{"Ann"}##, not ##"Ann"##,
--   which would be three numbers.
-- * PostgreSQL works out the type of a parameter from what is around it. Where it cannot,
--   it says so, or takes it for text, as in ##select ?##. Then write the type:
--   ##select ?::int##.
-- * PostgreSQL has operators with a question mark, for ##jsonb##. Write it twice:
--   ##where data ?? 'name'##.
--
-- === Errors
--
-- A function that can fail returns an **error value** when it does:
-- ##{SQL_ERROR, code, message}##. [[:pg_is_error]] tells it from a
-- result. ##message## says what went wrong. ##code## is a text of five characters, one of
-- PostgreSQL's [[https://www.postgresql.org/docs/current/errcodes-appendix.html|error codes]].
--
-- [[:pg_must]] is for a program that cannot go on without the result: it
-- stops the program with the message if there was an error, and otherwise returns the
-- result. Use one or the other. A call whose result is ignored fails in silence.
--
-- A mistake in the program itself, such as using a database after closing it,
-- always stops the program.
--
-- === Tasks
--
-- While a statement waits for the server, other tasks run (see [[:Asynchronous Work]]). A
-- connection does one statement at a time, so tasks that use the same one take turns. For
-- real speed, and whenever a task has a transaction, give each task a connection of its own.
--
-- If a job is cancelled while it waits for a statement, the statement is cancelled as well, and
-- its error value has the code ##PG_CANCELLED##.
--
-- === Constants

namespace postgres

include std/async.e
include std/data.e
include std/dll.e
include std/error.e
include std/filesys.e
include std/json.e
include std/machine.e
include std/math.e
include std/mathcons.e
include std/search.e
include std/seqops.e
include std/socket.e as sock
include std/sort.e
include std/text.e
include std/utils.e

public include std/sqlcommon.e -- SQL_NULL and the like

--****
-- Some of the codes in an error value:

public constant
	--** libpq was not found. (This code is not one of PostgreSQL's.)
	PG_NO_LIBRARY = "NOLIB",
	--** the server cannot be reached, or did not answer in time
	PG_CANNOT_CONNECT = "08001",
	--** the connection to the server is lost
	PG_DISCONNECTED = "08006",
	--** wrong name or password
	PG_WRONG_PASSWORD = "28P01",
	--** there is no such database
	PG_NO_DATABASE = "3D000",
	--** the SQL is not right
	PG_SYNTAX_ERROR = "42601",
	--** there is no such table
	PG_NO_TABLE = "42P01",
	--** there is no such column
	PG_NO_COLUMN = "42703",
	--** a value has the wrong form for its type
	PG_BAD_VALUE = "22P02",
	--** too many or too few parameters, or one that cannot be stored
	PG_BAD_PARAMETER = "22023",
	--** a ##not null## column would be NULL
	PG_NOT_NULL = "23502",
	--** a foreign key refers to a row that does not exist
	PG_FOREIGN_KEY = "23503",
	--** a value of a ##unique## column or primary key exists already
	PG_UNIQUE = "23505",
	--** a ##check## failed
	PG_CHECK = "23514",
	--** a statement of this transaction failed before, so it can only be undone
	PG_FAILED_TRANSACTION = "25P02",
	--** two transactions got in each other's way: do this one again
	PG_TRY_AGAIN = "40001",
	--** two transactions waited for each other: do this one again
	PG_DEADLOCK = "40P01",
	--** the statement was cancelled, or took longer than [[:pg_timeout]] allows
	PG_CANCELLED = "57014"

------------------------------------------------------------------ libpq

constant
	CONNECTION_BAD = 1,
	POLLING_FAILED = 0, POLLING_READING = 1, POLLING_OK = 3,
	EMPTY_QUERY = 0, COMMAND_OK = 1, TUPLES_OK = 2, COPY_OUT = 3, COPY_IN = 4,
	SINGLE_TUPLE = 9,
	IN_TRANSACTION = 2, FAILED_TRANSACTION = 3,
	FIELD_CODE = 'C', FIELD_MESSAGE = 'M', FIELD_DETAIL = 'D', FIELD_HINT = 'H',
	TYPE_BYTEA = 17, TYPE_FLOAT8 = 701

atom lib = 0
integer looked = 0 -- whether libpq was looked for
object own_library = 0

integer
	PQconnectStartParams, PQconnectPoll, PQsocket, PQstatus, PQerrorMessage, PQfinish,
	PQsetnonblocking, PQsetNoticeProcessor, PQserverVersion, PQlibVersion, PQtransactionStatus,
	PQsendQuery, PQsendQueryParams, PQsendPrepare, PQsendQueryPrepared, PQsendDescribePrepared,
	PQsetSingleRowMode, PQflush, PQconsumeInput, PQisBusy, PQgetResult,
	PQresultStatus, PQresultErrorField, PQresultErrorMessage, PQcmdStatus, PQcmdTuples,
	PQntuples, PQnfields, PQfname, PQftype, PQgetvalue, PQgetisnull, PQclear,
	PQgetCancel, PQcancel, PQfreeCancel, PQputCopyEnd, PQgetCopyData, PQfreemem

-- what PostgreSQL has to say about something that is no error, such as a table that
-- exists already. libpq would write it to the error output.
function ignore_notice(atom user, atom message)
	return 0
end function
atom notice_callback = 0

function func(sequence name, sequence arguments, atom result)
	return define_c_func(lib, name, arguments, result)
end function

function by_version(sequence a, sequence b)
	return -compare(to_number(a), to_number(b))
end function

function to_number(sequence name)
	integer n = 0
	for c in name do
		if c < '0' or c > '9' then
			exit
		end if
		n = n * 10 + c - '0'
	end for
	return n
end function

-- libpq in the folder of PostgreSQL's own installer on Windows, the newest first. It needs
-- other libraries in that folder, which Windows only finds if it is told to look there.
function open_installed()
	object programs = getenv("ProgramFiles")
	if atom(programs) then
		return 0
	end if
	object found = dir(programs & `\PostgreSQL`)
	if atom(found) then
		return 0
	end if
	sequence versions = {}
	for item in found do
		if to_number(item[D_NAME]) then
			versions = append(versions, item[D_NAME])
		end if
	end for
	atom h = 0
	integer set_folder = define_c_func(open_dll("kernel32.dll"), "SetDllDirectoryW", {C_POINTER}, C_BOOL)
	for version in custom_sort(by_version, versions) do
		sequence folder = programs & `\PostgreSQL\` & version & `\bin`
		if file_exists(folder & `\libpq.dll`) then
			atom wide = allocate_wstring(folder)
			integer ignored = c_func(set_folder, {wide})
			h = open_dll(folder & `\libpq.dll`)
			ignored = c_func(set_folder, {0})
			free(wide)
			if h then
				exit
			end if
		end if
	end for
	return h
end function

procedure open_library()
	looked = 1
	if sequence(own_library) then
		lib = open_dll(own_library)
	else
		ifdef WINDOWS then
			lib = open_dll({"libpq.dll", "libpq-5.dll"})
			if lib = 0 then
				lib = open_installed()
			end if
		elsifdef OSX then
			sequence places = {
				"/opt/homebrew/opt/libpq/lib/libpq.5.dylib", "/usr/local/opt/libpq/lib/libpq.5.dylib",
				"/Applications/Postgres.app/Contents/Versions/latest/lib/libpq.5.dylib"}
			for version = 25 to 13 by -1 do
				for folder in {"/opt/homebrew", "/usr/local"} do
					places = append(places, $"{folder}/opt/postgresql@{version}/lib/libpq.5.dylib")
					places = append(places, $"{folder}/opt/postgresql@{version}/lib/postgresql/libpq.5.dylib")
				end for
			end for
			lib = open_dll(places & {"libpq.5.dylib"})
		elsedef
			lib = open_dll({"libpq.so.5", "/usr/local/lib/libpq.so.5"})
		end ifdef
	end if
	if lib = 0 then
		return
	end if
	atom P = C_POINTER, S = C_STRING, I = C_INT
	PQconnectStartParams = func("PQconnectStartParams", {P, P, I}, P)
	PQconnectPoll = func("PQconnectPoll", {P}, I)
	PQsocket = func("PQsocket", {P}, I)
	PQstatus = func("PQstatus", {P}, I)
	PQerrorMessage = func("PQerrorMessage", {P}, S)
	PQfinish = define_c_proc(lib, "PQfinish", {P})
	PQsetnonblocking = func("PQsetnonblocking", {P, I}, I)
	PQsetNoticeProcessor = func("PQsetNoticeProcessor", {P, P, P}, P)
	PQserverVersion = func("PQserverVersion", {P}, I)
	PQlibVersion = func("PQlibVersion", {}, I)
	PQtransactionStatus = func("PQtransactionStatus", {P}, I)
	PQsendQuery = func("PQsendQuery", {P, S}, I)
	PQsendQueryParams = func("PQsendQueryParams", {P, S, I, {C_UINT}, {P}, {I}, {I}, I}, I)
	PQsendPrepare = func("PQsendPrepare", {P, S, S, I, P}, I)
	PQsendQueryPrepared = func("PQsendQueryPrepared", {P, S, I, {P}, {I}, {I}, I}, I)
	PQsendDescribePrepared = func("PQsendDescribePrepared", {P, S}, I)
	PQsetSingleRowMode = func("PQsetSingleRowMode", {P}, I)
	PQflush = func("PQflush", {P}, I)
	PQconsumeInput = func("PQconsumeInput", {P}, I)
	PQisBusy = func("PQisBusy", {P}, I)
	PQgetResult = func("PQgetResult", {P}, P)
	PQresultStatus = func("PQresultStatus", {P}, I)
	PQresultErrorField = func("PQresultErrorField", {P, I}, S)
	PQresultErrorMessage = func("PQresultErrorMessage", {P}, S)
	PQcmdStatus = func("PQcmdStatus", {P}, S)
	PQcmdTuples = func("PQcmdTuples", {P}, S)
	PQntuples = func("PQntuples", {P}, I)
	PQnfields = func("PQnfields", {P}, I)
	PQfname = func("PQfname", {P, I}, S)
	PQftype = func("PQftype", {P, I}, C_UINT)
	PQgetvalue = func("PQgetvalue", {P, I, I}, S)
	PQgetisnull = func("PQgetisnull", {P, I, I}, I)
	PQclear = define_c_proc(lib, "PQclear", {P})
	PQgetCancel = func("PQgetCancel", {P}, P)
	PQcancel = func("PQcancel", {P, P, I}, I)
	PQfreeCancel = define_c_proc(lib, "PQfreeCancel", {P})
	PQputCopyEnd = func("PQputCopyEnd", {P, S}, I)
	PQgetCopyData = func("PQgetCopyData", {P, P, I}, I)
	PQfreemem = define_c_proc(lib, "PQfreemem", {P})
	notice_callback = call_back(ignore_notice, {C_POINTER, C_POINTER}, C_INT)
end procedure

------------------------------------------------------------------ connections

-- The databases and statements that are open, by number. A number is not used again.
enum
	C_HANDLE,  -- of libpq
	C_BUSY,    -- whether a task has its turn
	C_QUEUE,   -- events of the tasks that wait for theirs
	C_READING  -- the statement whose rows are still coming, or 0
enum
	S_DB, S_NAME,
	S_WANTS,   -- how many parameters, or a list of their names
	S_STATE, S_PARAMS, S_COLUMNS, S_WAITING, S_TAKEN, S_PROBLEM
enum NOT_STARTED, READING, READ
map connections = {=>}
map statements = {=>}
integer last_number = 0

function new_error(sequence code, sequence message)
	return {SQL_ERROR, code, message}
end function

procedure check_open(object x, integer statement, sequence who)
	sequence what = "database"
	if statement then
		what = "statement"
	end if
	if pg_is_error(x) then
		error:crash("%s: this is an error, not a %s: %s", {who, what, x[3]})
	elsif not atom(x) then
		error:crash("%s: the first argument is not a %s", {who, what})
	elsif has(connections, x) then
		if statement then
			error:crash("%s: this is a database, not a statement", {who})
		end if
	elsif has(statements, x) then
		if not statement then
			error:crash("%s: this is a statement, not a database", {who})
		end if
	else
		error:crash("%s: this %s is not open (any more)", {who, what})
	end if
end procedure

------------------------------------------------------------------ waiting

sequence w_sockets = {}, w_wants = {}, w_events = {}

procedure stop_watching(integer k)
	w_sockets = eu:remove(w_sockets, k)
	w_wants = eu:remove(w_wants, k)
	w_events = eu:remove(w_events, k)
end procedure

function poll_sockets(atom seconds)
	if length(w_sockets) = 0 then
		return 0
	end if
	object found = sock:poll(w_sockets, w_wants, seconds)
	if atom(found) then
		-- libpq finds out what is wrong
		for event in w_events do
			signal(event)
		end for
		w_sockets = {}
		w_wants = {}
		w_events = {}
	else
		for i = length(found) - 1 to 1 by -2 do
			atom event = w_events[found[i]]
			stop_watching(found[i])
			signal(event)
		end for
	end if
	return length(w_sockets) > 0
end function
constant POLL_SOCKETS = poll_sockets

enum type outcome
	IS_READY, IS_LATE, IS_CANCELLED
end type

-- Let others work until the connection has something to do
function wait_ready(atom h, integer want, atom stop_at = 0)
	sequence s = {c_func(PQsocket, {h}), 0}
	if s[1] = -1 then
		return IS_READY -- it is lost, as libpq is about to find out
	end if
	while is_alone() do
		atom left = 0.5
		if stop_at then
			left = min({left, stop_at - time()})
			if left <= 0 then
				return IS_LATE
			end if
		end if
		object found = sock:poll({s}, {want}, left)
		if atom(found) or length(found) then
			return IS_READY
		end if
	end while
	atom limit = 0
	if stop_at then
		limit = stop_at - time()
		if limit <= 0 then
			return IS_LATE
		end if
	end if
	atom event = new_event()
	w_sockets = append(w_sockets, s)
	w_wants &= want
	w_events &= event
	add_poller(POLL_SOCKETS)
	object result = wait_for(event, limit)
	integer k = find(event, w_events)
	if k then
		stop_watching(k)
	end if
	if was_cancelled(result) then
		return IS_CANCELLED
	elsif timed_out(result) then
		return IS_LATE
	end if
	return IS_READY
end function

function cancelled_error()
	return new_error(PG_CANCELLED, "the job was cancelled")
end function

-- Have the connection for this task alone. Returns 0 or an error value.
function take_turn(atom db)
	if not connections[db][C_BUSY] then
		connections[db][C_BUSY] = 1
		return 0
	end if
	atom event = new_event()
	connections[db][C_QUEUE] &= event
	object result = wait_for(event)
	if was_cancelled(result) then
		integer k = find(event, connections[db][C_QUEUE])
		if k then
			connections[db][C_QUEUE] = eu:remove(connections[db][C_QUEUE], k)
		else
			end_turn(db) -- it had just come
		end if
		return cancelled_error()
	end if
	return 0
end function

procedure end_turn(atom db)
	if not has(connections, db) then
		return
	end if
	sequence queue = connections[db][C_QUEUE]
	if length(queue) then
		connections[db][C_QUEUE] = queue[2 .. $]
		signal(queue[1])
	else
		connections[db][C_BUSY] = 0
	end if
end procedure

------------------------------------------------------------------ results

function connection_error(atom h)
	sequence message = trim(c_func(PQerrorMessage, {h}))
	if length(message) = 0 then
		message = "the connection to the server is lost"
	end if
	return new_error(PG_DISCONNECTED, message)
end function

-- the error of a result, or 0
function result_error(atom r)
	integer status = c_func(PQresultStatus, {r})
	if find(status, {COMMAND_OK, TUPLES_OK, SINGLE_TUPLE, EMPTY_QUERY}) then
		return 0
	end if
	object
		code = c_func(PQresultErrorField, {r, FIELD_CODE}),
		message = c_func(PQresultErrorField, {r, FIELD_MESSAGE})
	if atom(message) then
		message = trim(c_func(PQresultErrorMessage, {r}))
	end if
	if atom(code) then
		code = PG_DISCONNECTED
	end if
	for field in {FIELD_DETAIL, FIELD_HINT} do
		object more = c_func(PQresultErrorField, {r, field})
		if sequence(more) then
			message &= ". " & trim_tail(more, ".")
		end if
	end for
	return new_error(code, message)
end function

-- Send all that libpq has to send. Returns an outcome.
function flush(atom h)
	while c_func(PQflush, {h}) = 1 do
		integer waited = wait_ready(h, POLL_READ + POLL_WRITE)
		if waited = IS_CANCELLED then
			return waited
		end if
		if c_func(PQconsumeInput, {h}) = 0 then
			exit
		end if
	end while
	return IS_READY
end function

-- Give up what the server is doing, and wait for it to have done so. This holds up other
-- tasks, but not for long.
procedure stop_statement(atom h)
	atom cancel = c_func(PQgetCancel, {h})
	if cancel then
		atom message = allocate(256)
		integer ignored = c_func(PQcancel, {cancel, message, 256})
		c_proc(PQfreeCancel, {cancel})
		free(message)
	end if
	while 1 do
		atom r = c_func(PQgetResult, {h})
		if r = 0 then
			exit
		end if
		c_proc(PQclear, {r})
	end while
end procedure

-- The next result: an address, 0 after the last one, or an error value if the job was
-- cancelled. A result that is an error is an address too.
function next_result(atom h)
	while c_func(PQisBusy, {h}) do
		if wait_ready(h, POLL_READ) = IS_CANCELLED then
			stop_statement(h)
			return cancelled_error()
		end if
		if c_func(PQconsumeInput, {h}) = 0 then
			exit
		end if
	end while
	return c_func(PQgetResult, {h})
end function

-- the statement was one that copies rows from or to the program
function refuse_copy(atom h, integer status)
	if status = COPY_IN then
		integer ignored = c_func(PQputCopyEnd, {h, "not supported"})
		ignored = flush(h)
	else
		atom place = allocate(8)
		while c_func(PQgetCopyData, {h, place, 0}) > 0 do
			c_proc(PQfreemem, {peek_pointer(place)})
		end while
		free(place)
	end if
	return new_error("0A000", "copy from stdin and copy to stdout are not supported")
end function

constant
	INTEGERS = {20, 21, 23, 26}, FLOATS = {700, 701, 1700}, TYPE_BOOL = 16,
	-- lists, and the type of their elements
	LISTS = {1000, 1001, 1005, 1007, 1016, 1028, 1021, 1022, 1231,
		1002, 1003, 1009, 1014, 1015, 2951, 1182, 1183, 1115, 1185, 1270, 1187, 199, 3807},
	ELEMENTS = {16, 17, 21, 23, 20, 26, 700, 701, 1700} & repeat(25, 14)

enum KIND_TEXT, KIND_NUMBER, KIND_BOOL, KIND_BYTES, KIND_LIST

function kind_of(integer oid)
	if find(oid, INTEGERS) or find(oid, FLOATS) then
		return KIND_NUMBER
	elsif oid = TYPE_BOOL then
		return KIND_BOOL
	elsif oid = TYPE_BYTEA then
		return KIND_BYTES
	elsif find(oid, LISTS) then
		return KIND_LIST
	end if
	return KIND_TEXT
end function

function number(sequence text)
	integer n = 0, first = 1
	if text[1] = '-' and length(text) > 1 then
		first = 2
	end if
	if length(text) < 18 then
		for i = first to length(text) do
			integer c = text[i]
			if c < '0' or c > '9' then
				first = 0
				exit
			end if
			n = n * 10 + c - '0'
		end for
		if first = 1 then
			return n
		elsif first = 2 then
			return -n
		end if
	end if
	switch text do
		case "NaN" then
			return PINF - PINF
		case "Infinity" then
			return PINF
		case "-Infinity" then
			return MINF
	end switch
	return json_parse(text)
end function

function hex_digit(integer c)
	if c >= 'a' then
		return c - 'a' + 10
	end if
	return c - '0'
end function

function bytes(sequence text)
	sequence found
	if begins(`\x`, text) then
		found = repeat(0, (length(text) - 2) / 2)
		for i = 1 to length(found) do
			found[i] = hex_digit(text[i * 2 + 1]) * 16 + hex_digit(text[i * 2 + 2])
		end for
		return found
	end if
	-- the older form, if the server is set to that
	found = {}
	integer i = 1
	while i <= length(text) do
		if text[i] != '\\' then
			found &= text[i]
			i += 1
		elsif text[i + 1] = '\\' then
			found &= '\\'
			i += 2
		else
			found &= (text[i + 1] - '0') * 64 + (text[i + 2] - '0') * 8 + text[i + 3] - '0'
			i += 4
		end if
	end while
	return found
end function

integer list_at -- where list_value() has got to

-- the list in a text such as {1,NULL,"a b",{2,3}}, from the brace at list_at
function list_value(sequence text, integer oid)
	sequence list = {}
	list_at += 1
	while text[list_at] != '}' do
		if text[list_at] = '{' then
			list = append(list, list_value(text, oid))
		else
			sequence element = ""
			integer quoted = text[list_at] = '"'
			if quoted then
				list_at += 1
				while text[list_at] != '"' do
					if text[list_at] = '\\' then
						list_at += 1
					end if
					element &= text[list_at]
					list_at += 1
				end while
				list_at += 1
			else
				integer from = list_at
				while not find(text[list_at], ",}") do
					list_at += 1
				end while
				element = text[from .. list_at - 1]
			end if
			if not quoted and equal(element, "NULL") then
				list = append(list, SQL_NULL)
			else
				list = append(list, value_of(element, oid, kind_of(oid)))
			end if
		end if
		if text[list_at] = ',' then
			list_at += 1
		end if
	end while
	list_at += 1
	return list
end function

function value_of(sequence text, integer oid, integer kind)
	switch kind do
		case KIND_NUMBER then
			return number(text)
		case KIND_BOOL then
			return text[1] = 't'
		case KIND_BYTES then
			return {SQL_BLOB, bytes(text)}
		case KIND_LIST then
			list_at = find('{', text) -- "[0:1]={1,2}" has its bounds before it
			return list_value(text, ELEMENTS[find(oid, LISTS)])
	end switch
	return text
end function

function column_names(atom r)
	sequence names = {}
	for i = 0 to c_func(PQnfields, {r}) - 1 do
		names = append(names, c_func(PQfname, {r, i}))
	end for
	return names
end function

function row_map(sequence names, sequence row)
	map m = {=>}
	for i, name in names do
		m[name] = row[i]
	end for
	return m
end function

-- the rows of a result, each a sequence
function result_rows(atom r, integer most = -1)
	integer count = c_func(PQntuples, {r}), columns = c_func(PQnfields, {r})
	if most >= 0 and count > most then
		count = most
	end if
	sequence oids = repeat(0, columns), kinds = oids, row = oids, rows = repeat(0, count)
	for i = 1 to columns do
		oids[i] = c_func(PQftype, {r, i - 1})
		kinds[i] = kind_of(oids[i])
	end for
	for n = 1 to count do
		for i = 1 to columns do
			sequence text = c_func(PQgetvalue, {r, n - 1, i - 1})
			if length(text) = 0 and c_func(PQgetisnull, {r, n - 1, i - 1}) then
				row[i] = SQL_NULL
			elsif kinds[i] = KIND_TEXT then
				row[i] = text
			else
				row[i] = value_of(text, oids[i], kinds[i])
			end if
		end for
		rows[n] = row
	end for
	return rows
end function

-- how many rows an insert, update, delete or merge changed
function result_changes(atom r)
	sequence what = c_func(PQcmdStatus, {r})
	if begins("INSERT", what) or begins("UPDATE", what) or begins("DELETE", what) or begins("MERGE", what) then
		return number(c_func(PQcmdTuples, {r}))
	end if
	return 0
end function

enum GET_CHANGES, GET_ROWS, GET_MAPS, GET_FIRST, GET_COLUMNS, GET_WHAT

-- Send what is ready, and return what comes back, or an error value. sent is what
-- the function of libpq returned.
function answer(atom h, integer sent, integer get)
	if not sent then
		return connection_error(h)
	end if
	if flush(h) = IS_CANCELLED then
		stop_statement(h)
		return cancelled_error()
	end if
	object result = 0, problem = 0
	if find(get, {GET_ROWS, GET_MAPS, GET_FIRST, GET_COLUMNS}) then
		result = {}
	end if
	while 1 do
		object r = next_result(h)
		if sequence(r) then
			return r
		elsif r = 0 then
			exit
		end if
		integer status = c_func(PQresultStatus, {r})
		if status = COPY_IN or status = COPY_OUT then
			problem = refuse_copy(h, status)
		elsif atom(problem) then
			problem = result_error(r)
			if atom(problem) then
				switch get do
					case GET_CHANGES then
						result += result_changes(r)
					case GET_ROWS then
						result = result_rows(r)
					case GET_FIRST then
						result = result_rows(r, 1)
					case GET_COLUMNS then
						result = column_names(r)
					case GET_WHAT then
						result = c_func(PQcmdStatus, {r})
					case GET_MAPS then
						sequence names = column_names(r)
						result = result_rows(r)
						for i = 1 to length(result) do
							result[i] = row_map(names, result[i])
						end for
				end switch
			end if
		end if
		c_proc(PQclear, {r})
	end while
	if sequence(problem) then
		return problem
	end if
	return result
end function

------------------------------------------------------------------ parameters

constant
	WORD_START = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_",
	WORD = WORD_START & "0123456789"

-- where the part of the SQL that begins at i, and may have anything in it, ends: a text, a
-- name in quotes or a comment. i - 1 if there is none.
function skip_quoted(sequence sql, integer i)
	integer c = sql[i], last = length(sql), next = 0
	if i < last then
		next = sql[i + 1]
	end if
	if c = '\'' or c = '"' then
		-- E'...' has escapes
		integer escapes = c = '\'' and i > 1 and (sql[i - 1] = 'E' or sql[i - 1] = 'e')
				and (i = 2 or not find(sql[i - 2], WORD))
		integer k = i + 1
		while k <= last do
			if escapes and sql[k] = '\\' then
				k += 1
			elsif sql[k] = c then
				return k -- and '' starts another one at once
			end if
			k += 1
		end while
		return last
	elsif c = '-' and next = '-' then
		integer k = find('\n', sql, i)
		if k then
			return k
		end if
		return last
	elsif c = '/' and next = '*' then
		integer depth = 1, k = i + 2
		while k < last do
			if sql[k] = '*' and sql[k + 1] = '/' then
				depth -= 1
				k += 1
				if depth = 0 then
					return k
				end if
			elsif sql[k] = '/' and sql[k + 1] = '*' then
				depth += 1
				k += 1
			end if
			k += 1
		end while
		return last
	elsif c = '$' and (i = 1 or not find(sql[i - 1], WORD)) then
		-- $$...$$ or $name$...$name$
		integer k = i + 1
		if find(next, WORD_START) then
			while k <= last and find(sql[k], WORD) do
				k += 1
			end while
		end if
		if k <= last and sql[k] = '$' then
			sequence mark = sql[i .. k]
			k = match(mark, sql, k + 1)
			if k then
				return k + length(mark) - 1
			end if
			return last
		end if
	end if
	return i - 1
end function

-- The SQL with $1, $2 and so on for its parameters: {sql, how many}, or {sql, their names} if
-- the values are in a map
function numbered(sequence sql, integer by_name)
	if not find('?', sql) and not find('$', sql) and not (by_name and find(':', sql)) then
		if by_name then
			return {sql, {}}
		end if
		return {sql, 0}
	end if
	sequence parts = {}, names = {}
	integer count = 0, marks = 0, highest = 0, copied = 1, i = 1, last = length(sql)
	while i <= last do
		integer c = sql[i]
		if not find(c, "?:$'\"-/") then
			i += 1
			continue
		end if
		integer past = skip_quoted(sql, i)
		if past >= i then
			i = past + 1
			continue
		end if
		if c = '?' then
			if i < last and sql[i + 1] = '?' then
				parts = append(parts, sql[copied .. i])
				copied = i + 2
				i += 1
			elsif not by_name then
				count += 1
				marks = 1
				parts = append(parts, sql[copied .. i - 1] & sprintf("$%d", count))
				copied = i + 1
			end if
		elsif c = '$' and not by_name then
			integer n = to_number(sql[i + 1 .. $])
			if n and (i = 1 or not find(sql[i - 1], WORD)) then
				highest = max({highest, n})
			end if
		elsif c = ':' and i < last then
			if sql[i + 1] = ':' then
				i += 1 -- a type: ?::int
			elsif by_name and find(sql[i + 1], WORD_START) then
				integer k = i + 1
				while k <= last and find(sql[k], WORD) do
					k += 1
				end while
				sequence name = sql[i + 1 .. k - 1]
				integer n = find(name, names)
				if n = 0 then
					names = append(names, name)
					n = length(names)
				end if
				parts = append(parts, sql[copied .. i - 1] & sprintf("$%d", n))
				copied = k
				i = k - 1
			end if
		end if
		i += 1
	end while
	if marks and highest then
		return new_error(PG_SYNTAX_ERROR, "the SQL has both ? and $1: use one of them")
	end if
	parts = append(parts, sql[copied .. $])
	sql = ""
	for part in parts do
		sql &= part
	end for
	if by_name then
		return {sql, names}
	end if
	return {sql, max({count, highest})}
end function

-- the shortest text that gives this number again
function number_text(atom x)
	if x != x then
		return "NaN"
	elsif x = PINF then
		return "Infinity"
	elsif x = MINF then
		return "-Infinity"
	elsif x = floor(x) and x > -1e15 and x < 1e15 and not (x = 0 and begins("-", sprintf("%g", x))) then
		return sprintf("%d", x)
	elsif integer(x) then
		return sprintf("%d", x)
	end if
	for digits = 15 to 16 do
		sequence text = sprintf(sprintf("%%.%dg", digits), x)
		if equal(json_parse(text), x) then -- it is an error if rounding made it too large
			return text
		end if
	end for
	return sprintf("%.17g", x)
end function

-- whether each element is a character
function is_text(sequence x)
	if string(x) then
		return 1
	end if
	for c in x do
		if not integer(c) or c < 0 or c > #10FFFF then
			return 0
		end if
	end for
	return 1
end function

function list_text(sequence list)
	sequence text = "{"
	for i, x in list do
		if i > 1 then
			text &= ','
		end if
		if object(x) > 3 then
			return 0 -- a map or a routine
		elsif atom(x) then
			text &= number_text(x)
		elsif equal(x, SQL_NULL) then
			text &= "NULL"
		elsif is_text(x) then
			text &= '"' & match_replace(`"`, match_replace(`\`, x, `\\`), `\"`) & '"'
		else
			return 0
		end if
	end for
	return text & "}"
end function

function bad_parameter(object name, sequence problem)
	if atom(name) then
		name = sprintf("%d", name)
	else
		name = ":" & name
	end if
	return new_error(PG_BAD_PARAMETER, "parameter " & name & " " & problem)
end function

-- One value for libpq: {type, whether it is bytes, bytes}, with 0 for the bytes of NULL,
-- or an error value. Type 0 has the server work out the type.
function one_parameter(object x, object name)
	if map(x) then
		return bad_parameter(name, "is a map: store its text, from json_text()")
	elsif object(x) = 5 then
		return bad_parameter(name, "is a routine, which cannot be stored")
	elsif atom(x) then
		if integer(x) or x = floor(x) then
			return {0, 0, number_text(x)}
		end if
		return {TYPE_FLOAT8, 0, number_text(x)}
	elsif equal(x, SQL_NULL) then
		return {0, 0, 0}
	end if
	object text = x
	if length(x) and integer(x[1]) and x[1] < 0 then
		if length(x) = 2 and x[1] = SQL_BLOB and sequence(x[2]) then
			for b in x[2] do
				if not integer(b) or b < 0 or b > 255 then
					return bad_parameter(name, "is a blob with an element that is not a byte (0 to 255)")
				end if
			end for
			return {TYPE_BYTEA, 1, x[2]}
		elsif length(x) = 2 and x[1] = SQL_LIST and sequence(x[2]) then
			text = list_text(x[2])
			if atom(text) then
				return bad_parameter(name, "is a list with an element that is not a number, a text or SQL_NULL")
			end if
		elsif pg_is_error(x) then
			return bad_parameter(name, "is an error value")
		else
			return bad_parameter(name,
				"is a sequence that starts with a negative number, but not SQL_NULL, a blob or a list")
		end if
	elsif not is_text(x) then
		return bad_parameter(name, "is a sequence with an element that is not a character. For a list, use pg_list()")
	end if
	if find(0, text) then
		return bad_parameter(name, "has a character 0, which PostgreSQL cannot store in a text")
	end if
	return {0, 0, text_to_bytes(text)}
end function

-- All values: {types, whether they are bytes, bytes}, or an error value. wants is how many
-- there should be, or their names.
function all_parameters(object wants, object params)
	sequence types = {}, forms = {}, texts = {}
	if atom(params) then
		return new_error(PG_BAD_PARAMETER, "the parameters are a number, not a sequence or a map")
	elsif map(params) then
		if atom(wants) then
			if wants then
				return new_error(PG_BAD_PARAMETER,
					"the statement was prepared for a sequence of values, but they are in a map")
			end if
			wants = {}
		end if
	elsif sequence(wants) then
		if length(wants) or length(params) then
			return new_error(PG_BAD_PARAMETER, "the parameters have names, so their values must be in a map")
		end if
	elsif length(params) != wants then
		return new_error(PG_BAD_PARAMETER, sprintf("the SQL has %d parameter%s, but %d value%s given",
			{wants, iif(wants = 1, "", "s"), length(params), iif(length(params) = 1, " was", "s were")}))
	end if
	integer count = length(params)
	if sequence(wants) then
		count = length(wants)
	end if
	for i = 1 to count do
		sequence one
		if atom(wants) then
			one = one_parameter(params[i], i)
		elsif has(params, wants[i]) then
			one = one_parameter(params[wants[i]], wants[i])
		else
			one = bad_parameter(wants[i], "is not in the map of values")
		end if
		if pg_is_error(one) then
			return one
		end if
		types &= one[1]
		forms &= one[2]
		texts = append(texts, one[3])
	end for
	return {types, forms, texts}
end function

-- the bytes of the values in memory: {addresses, lengths}
function place_values(sequence texts)
	sequence addresses = {}, lengths = {}
	for text in texts do
		if atom(text) then
			addresses &= 0
			lengths &= 0
		else
			addresses &= allocate(length(text) + 1)
			poke(addresses[$], text)
			poke(addresses[$] + length(text), 0)
			lengths &= length(text)
		end if
	end for
	return {addresses, lengths}
end function

procedure free_values(sequence placed)
	for address in placed[1] do
		if address then
			free(address)
		end if
	end for
end procedure

function send_with_values(atom h, sequence sql, sequence values)
	sequence placed = place_values(values[3])
	integer sent = c_func(PQsendQueryParams,
		{h, sql, length(placed[1]), values[1], placed[1], placed[2], values[2], 0})
	free_values(placed)
	return sent
end function

function send_prepared(atom h, sequence name, sequence values)
	sequence placed = place_values(values[3])
	integer sent = c_func(PQsendQueryPrepared,
		{h, name, length(placed[1]), placed[1], placed[2], values[2], 0})
	free_values(placed)
	return sent
end function

------------------------------------------------------------------ rows one at a time

-- Take one more row of a statement that is being read from the server. Returns a list with
-- it, which is empty if there are no more. The connection must have its turn.
function read_row(atom st)
	atom db = statements[st][S_DB]
	atom h = connections[db][C_HANDLE]
	while 1 do
		object r = next_result(h), problem = 0
		if sequence(r) then
			problem = r
		elsif r then
			problem = result_error(r)
			sequence rows = {}
			if atom(problem) then
				if atom(statements[st][S_COLUMNS]) then
					statements[st][S_COLUMNS] = column_names(r)
				end if
				rows = result_rows(r)
			end if
			c_proc(PQclear, {r})
			if length(rows) then
				return rows
			end if
		end if
		if sequence(problem) then
			statements[st][S_PROBLEM] = problem
		end if
		if sequence(r) or r = 0 then
			statements[st][S_STATE] = READ
			connections[db][C_READING] = 0
			return {}
		end if
	end while
end function

-- A connection can do nothing else while rows are coming. So before it does, get them all.
procedure settle(atom db)
	atom st = connections[db][C_READING]
	if st then
		sequence rows = statements[st][S_WAITING]
		while connections[db][C_READING] do
			rows &= read_row(st)
		end while
		statements[st][S_WAITING] = rows
	end if
end procedure

-- Have the connection ready for another statement. Returns 0 or an error value.
function begin_work(atom db)
	object problem = take_turn(db)
	if atom(problem) then
		settle(db)
	end if
	return problem
end function

-- Run SQL that is not prepared
function run_sql(object db, sequence sql, object params, integer get, sequence who)
	check_open(db, 0, who)
	sequence made = numbered(sql, map(params))
	if pg_is_error(made) then
		return made
	end if
	sequence values = all_parameters(made[2], params)
	if pg_is_error(values) then
		return values
	end if
	if find(0, sql) then
		return new_error(PG_SYNTAX_ERROR, "the SQL has a character 0")
	end if
	object result = begin_work(db)
	if sequence(result) then
		return result
	end if
	atom h = connections[db][C_HANDLE]
	integer sent
	if length(values[1]) = 0 and get = GET_CHANGES then
		-- this way it can have several statements
		sent = c_func(PQsendQuery, {h, made[1]})
	else
		sent = send_with_values(h, made[1], values)
	end if
	result = answer(h, sent, get)
	end_turn(db)
	return result
end function

--****
-- === Opening and Closing

--**
-- tells whether libpq was found, so that databases can be opened.
--
-- Returns:
--   An **integer**, 1 if it was, else 0.
--
-- See Also:
--   [[:pg_library]]

public function pg_available()
	if not looked then
		open_library()
	end if
	return lib != 0
end function

--**
-- tells where libpq is, if it is not in one of the usual places.
--
-- Parameters:
--   # ##file## : a sequence, the name of the library, with its path
--
-- Returns:
--   An **integer**, 1 if it can be used, else 0.
--
-- Comments:
--   Call this before all else. Once libpq was found, it stays the same.

public function pg_library(sequence file)
	if lib = 0 then
		own_library = file
		open_library()
	end if
	return lib != 0
end function

--**
-- connects to a database.
--
-- Parameters:
--   # ##address## : a sequence: where the server and the database are, and who you are. It has
--     one of the two forms of
--     [[https://www.postgresql.org/docs/current/libpq-connect.html#LIBPQ-CONNSTRING|libpq]]:
--     ##"postgres:~//name:password@host:5432/database"## or
--     ##"host=localhost dbname=shop user=ann"##
--   # ##timeout## : an atom, the most seconds to wait for the server, or 0 for no limit
--
-- Returns:
--   An **object**, a number that stands for the database, or an error value.
--
-- Comments:
--   * What the address leaves out comes from the environment variables of PostgreSQL, such as
--     ##PGHOST## and ##PGUSER##. So does all of it if it is ##""##.
--   * Do not put a password in the program. Keep it in the environment variable
--     ##PGPASSWORD##, or in PostgreSQL's
--     [[https://www.postgresql.org/docs/current/libpq-pgpass.html|password file]].
--   * In an address that starts with ##postgres:~//##, a character such as ##@## or ##/## in a
--     password is written as ##%40## or ##%2F##: see [[:url_encode]].
--   * The connection is encrypted if the server can do that. Over the internet, demand it, and
--     that it is the right server: add ##?sslmode=verify-full## to the address.
--   * Finding the address of a host by its name holds up other tasks.
--
-- Example 1:
-- <eucode>
-- object db = pg_open("postgres://ann@localhost/shop")
-- if pg_is_error(db) then
--     puts(2, db[3] & '\n')
--     abort(1)
-- end if
-- </eucode>
--
-- See Also:
--   [[:pg_close]], [[:pg_must]]

public function pg_open(sequence address, atom timeout = 30)
	if not pg_available() then
		return new_error(PG_NO_LIBRARY,
			"PostgreSQL's library libpq was not found. The manual of std/postgres.e tells how to get it")
	end if
	if timeout < 0 then
		error:crash("pg_open: the timeout is negative")
	end if
	-- a database name that is an address stands for all it has in it
	sequence names = {"dbname", "client_encoding", "fallback_application_name"},
		values = {address, "UTF8", "Neuphoria"}
	atom keys = allocate_string_pointer_array(names), texts = allocate_string_pointer_array(values)
	atom h = c_func(PQconnectStartParams, {keys, texts, 1})
	free_pointer_array(keys)
	free_pointer_array(texts)
	if h = 0 then
		return new_error(PG_CANNOT_CONNECT, "libpq has no memory left")
	end if
	atom stop_at = 0
	if timeout then
		stop_at = time() + timeout
	end if
	object problem = 0
	integer want = POLL_WRITE
	if c_func(PQstatus, {h}) = CONNECTION_BAD then
		problem = open_error(h)
	end if
	while atom(problem) do
		integer waited = wait_ready(h, want, stop_at)
		if waited = IS_CANCELLED then
			problem = cancelled_error()
			exit
		elsif waited = IS_LATE then
			problem = new_error(PG_CANNOT_CONNECT, "the server did not answer in time")
			exit
		end if
		integer state = c_func(PQconnectPoll, {h})
		if state = POLLING_OK then
			exit
		elsif state = POLLING_FAILED then
			problem = open_error(h)
		elsif state = POLLING_READING then
			want = POLL_READ
		else
			want = POLL_WRITE
		end if
	end while
	if sequence(problem) then
		c_proc(PQfinish, {h})
		return problem
	end if
	integer ignored = c_func(PQsetnonblocking, {h, 1})
	atom before = c_func(PQsetNoticeProcessor, {h, notice_callback, 0})
	last_number += 1
	connections[last_number] = {h, 0, {}, 0}
	return last_number
end function

-- why there is no connection. libpq does not give the code here.
function open_error(atom h)
	sequence message = trim(c_func(PQerrorMessage, {h})), code = PG_CANNOT_CONNECT
	if match("password authentication failed", message) or match("no password supplied", message) then
		code = PG_WRONG_PASSWORD
	elsif match("database \"", message) and match("does not exist", message) then
		code = PG_NO_DATABASE
	end if
	return new_error(code, message)
end function

--**
-- closes a database, and its prepared statements with it.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--
-- Comments:
--   A transaction that was not committed is undone.
--
-- See Also:
--   [[:pg_open]]

public procedure pg_close(object db)
	check_open(db, 0, "pg_close")
	if connections[db][C_BUSY] then
		error:crash("pg_close: another task is using this database")
	end if
	for st in keys(statements) do
		if statements[st][S_DB] = db then
			statements = remove(statements, st)
		end if
	end for
	c_proc(PQfinish, {connections[db][C_HANDLE]})
	connections = remove(connections, db)
end procedure

--**
-- sets how long a statement may take.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--   # ##seconds## : an atom, the longest time, or 0 for no limit, as it is at first
--
-- Returns:
--   An **object**, 0, or an error value.
--
-- Comments:
--   A statement that takes longer is stopped, and returns an error value with the code
--   ##PG_CANCELLED##.

public function pg_timeout(object db, atom seconds)
	check_open(db, 0, "pg_timeout")
	if seconds < 0 or seconds > 2000000 then
		error:crash("pg_timeout: the time is negative or too long")
	end if
	return pg_exec(db, sprintf("set statement_timeout = %d", floor(seconds * 1000 + 0.999)))
end function

--**
-- tells which version of PostgreSQL the server has.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--
-- Returns:
--   A **sequence**, such as ##"17.2"##.

public function pg_version(object db)
	check_open(db, 0, "pg_version")
	return version_text(c_func(PQserverVersion, {connections[db][C_HANDLE]}))
end function

function version_text(integer n)
	return $"{floor(n / 10000)}.{remainder(n, 10000)}"
end function

--**
-- tells which version of libpq was found.
--
-- Returns:
--   A **sequence**, such as ##"17.2"##, or ##""## if there is none.

public function pg_library_version()
	if not pg_available() then
		return ""
	end if
	return version_text(c_func(PQlibVersion, {}))
end function

--****
-- === Errors and Special Values

--**
-- tells whether a result is an error value.
--
-- Parameters:
--   # ##x## : any object
--
-- Returns:
--   An **integer**, 1 if ##x## is ##{SQL_ERROR, code, message}##, else 0.
--
-- Example 1:
-- <eucode>
-- object n = pg_exec(db, "insert into friend (id, name) values (?, ?)", {7, "Ann"})
-- if pg_is_error(n) then
--     if equal(n[2], PG_UNIQUE) then
--         puts(1, "There is a friend with that number already.\n")
--     else
--         puts(1, n[3] & '\n')
--     end if
-- end if
-- </eucode>
--
-- See Also:
--   [[:pg_must]]

public function pg_is_error(object x)
	if sequence(x) and length(x) = 3 and equal(x[1], SQL_ERROR) then
		return 1
	end if
	return 0
end function

--**
-- stops the program if a result is an error value.
--
-- Parameters:
--   # ##x## : any object, the result of one of the other functions
--
-- Returns:
--   An **object**, ##x## itself, if it is not an error value.
--
-- Comments:
--   The program stops as it does for [[:crash]], so ##try## and ##catch##
--   can deal with it. The message has the code in it.
--
-- Example 1:
-- <eucode>
-- atom db = pg_must(pg_open("postgres://ann@localhost/shop"))
-- pg_must(pg_exec(db, "delete from friend where age < 18"))
-- </eucode>
--
-- See Also:
--   [[:pg_is_error]]

public function pg_must(object x)
	if pg_is_error(x) then
		error:crash("PostgreSQL: %s [code %s]", {x[3], x[2]})
	end if
	return x
end function

--**
-- makes a blob, to store bytes that are not text.
--
-- Parameters:
--   # ##bytes## : a sequence of integers from 0 to 255
--
-- Returns:
--   A **sequence**, ##{SQL_BLOB, bytes}##. A ##bytea## value in a row has this form too: its
--   bytes are ##value[2]##.

public function pg_blob(sequence bytes)
	return {SQL_BLOB, bytes}
end function

--**
-- makes a list to give to a statement as one value.
--
-- Parameters:
--   # ##elements## : a sequence of numbers, texts and ##SQL_NULL##
--
-- Returns:
--   A **sequence**, ##{SQL_LIST, elements}##. In a row that you get, a list is just a
--   sequence.
--
-- Example 1:
-- <eucode>
-- sequence rows = pg_must(pg_query(db, "select * from friend where name = any(?)",
--     {pg_list({"Ann", "Bo"})}))
-- </eucode>

public function pg_list(sequence elements)
	return {SQL_LIST, elements}
end function

--****
-- === Running SQL

--**
-- runs SQL that returns no rows.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--   # ##sql## : a sequence, the SQL. Without parameters it can have several
--     statements, with a semicolon after each.
--   # ##params## : an object, the values of the parameters: a sequence or a map
--
-- Returns:
--   An **object**, the number of rows that were inserted, updated or deleted, or an
--   error value.
--
-- Comments:
--   * If one of several statements fails, none of them is done, unless they have transactions of
--     their own.
--   * If the SQL does return rows, they are ignored.
--
-- Example 1:
-- <eucode>
-- integer n = pg_must(pg_exec(db, "update friend set age = age + 1 where name = ?", {"Ann"}))
-- puts(1, $"{n} changed\n")
-- </eucode>
--
-- See Also:
--   [[:pg_query]], [[:pg_run]]

public function pg_exec(object db, sequence sql, object params = {})
	return run_sql(db, sql, params, GET_CHANGES, "pg_exec")
end function

--**
-- runs a query and returns all its rows.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--   # ##sql## : a sequence, one SQL statement
--   # ##params## : an object, the values of the parameters: a sequence or a map
--   # ##form## : ##SQL_ROWS## (the default) or ##SQL_MAPS##
--
-- Returns:
--   A **sequence** of rows, which is empty if there are none, or an error value.
--   A row is a sequence of values, or a map if ##form## is ##SQL_MAPS##.
--
-- Comments:
--   * To go through more rows than fit in memory, use [[:pg_prepare]] and
--     [[:pg_next]].
--   * In a map, if two columns have the same name, the last one counts. Name them with
--     ##as## in the SQL.
--
-- Example 1:
-- <eucode>
-- for row in pg_must(pg_query(db, "select * from friend", {}, SQL_MAPS)) do
--     puts(1, $"{row["name"]} is {row["age"]}\n")
-- end for
-- </eucode>
--
-- See Also:
--   [[:pg_value]], [[:pg_exec]], [[:pg_all]]

public function pg_query(object db, sequence sql, object params = {}, integer form = SQL_ROWS)
	return run_sql(db, sql, params, rows_or_maps(form), "pg_query")
end function

function rows_or_maps(integer form)
	if form = SQL_MAPS then
		return GET_MAPS
	end if
	return GET_ROWS
end function

--**
-- runs a query and returns one value: the first column of the first row.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--   # ##sql## : a sequence, one SQL statement
--   # ##params## : an object, the values of the parameters: a sequence or a map
--   # ##default## : an object to return if there are no rows
--
-- Returns:
--   An **object**, the value, or ##default##, or an error value.
--
-- Comments:
--   This is also how to learn the number that PostgreSQL gave to a new row: end the ##insert##
--   with ##returning id##.
--
-- Example 1:
-- <eucode>
-- pg_must(pg_exec(db, """
--     create table note (id int generated always as identity primary key, body text)"""))
-- ? pg_value(db, "insert into note (body) values (?) returning id", {"Buy milk"})  -- 1
-- ? pg_value(db, "select count(*) from note")  -- 1
-- </eucode>
--
-- See Also:
--   [[:pg_query]]

public function pg_value(object db, sequence sql, object params = {}, object default = SQL_NULL)
	object rows = run_sql(db, sql, params, GET_FIRST, "pg_value")
	if pg_is_error(rows) then
		return rows
	elsif length(rows) = 0 or length(rows[1]) = 0 then
		return default
	end if
	return rows[1][1]
end function

--****
-- === Transactions
--
-- The changes in a transaction are made all together or not at all, even if the
-- power fails in the middle.
--
-- <eucode>
-- pg_must(pg_begin(db))
-- object a = pg_exec(db, "update account set money = money - 50 where name = 'Ann'")
-- object b = pg_exec(db, "update account set money = money + 50 where name = 'Bo'")
-- if pg_is_error(a) or pg_is_error(b) then
--     pg_must(pg_rollback(db))
-- else
--     pg_must(pg_commit(db))
-- end if
-- </eucode>
--
-- Once a statement in a transaction fails, PostgreSQL refuses all others until
-- [[:pg_rollback]]. (SQLite goes on.)

--**
-- starts a transaction.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--
-- Returns:
--   An **object**, 0, or an error value.
--
-- Comments:
--   Transactions do not nest: this is an error value while one is open. SQL's ##savepoint##
--   does.
--
-- See Also:
--   [[:pg_commit]], [[:pg_rollback]], [[:pg_in_transaction]]

public function pg_begin(object db)
	check_open(db, 0, "pg_begin")
	if pg_in_transaction(db) then
		-- to PostgreSQL this is only worth a warning
		return new_error("25001", "there is a transaction already")
	end if
	return pg_exec(db, "begin")
end function

--**
-- ends a transaction and keeps its changes.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--
-- Returns:
--   An **object**, 0, or an error value. If a statement in the transaction failed, nothing is
--   kept, and the error value has the code ##PG_FAILED_TRANSACTION##.
--
-- Comments:
--   Either way the transaction is over.
--
-- See Also:
--   [[:pg_begin]], [[:pg_rollback]]

public function pg_commit(object db)
	return end_transaction(db, "commit", "pg_commit")
end function

--**
-- ends a transaction and undoes its changes.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--
-- Returns:
--   An **object**, 0, or an error value.
--
-- See Also:
--   [[:pg_begin]], [[:pg_commit]]

public function pg_rollback(object db)
	return end_transaction(db, "rollback", "pg_rollback")
end function

function end_transaction(object db, sequence sql, sequence who)
	check_open(db, 0, who)
	if not pg_in_transaction(db) then
		return new_error("25P01", "there is no transaction")
	end if
	object what = run_sql(db, sql, {}, GET_WHAT, who)
	if pg_is_error(what) then
		return what
	elsif equal(sql, "commit") and equal(what, "ROLLBACK") then
		return new_error(PG_FAILED_TRANSACTION,
			"nothing was kept, because a statement in the transaction failed")
	end if
	return 0
end function

--**
-- tells whether a transaction is open.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--
-- Returns:
--   An **integer**, 1 or 0. It is 1 for a transaction that has failed, too.

public function pg_in_transaction(object db)
	check_open(db, 0, "pg_in_transaction")
	-- while rows are coming, or another task has its turn, libpq cannot tell
	if atom(begin_work(db)) then
		end_turn(db)
	end if
	atom h = connections[db][C_HANDLE]
	return find(c_func(PQtransactionStatus, {h}), {IN_TRANSACTION, FAILED_TRANSACTION}) != 0
end function

--****
-- === Prepared Statements
--
-- PostgreSQL reads SQL and works out a plan before it runs it. A prepared statement
-- does that once, however often it runs with other values. It is also the way to get
-- rows one at a time.
--
-- <eucode>
-- atom add = pg_must(pg_prepare(db, "insert into friend values (?, ?)"))
-- pg_must(pg_begin(db))
-- for friend in friends do
--     pg_must(pg_run(add, friend))
-- end for
-- pg_must(pg_commit(db))
-- pg_finalize(add)
-- </eucode>

--**
-- prepares one SQL statement.
--
-- Parameters:
--   # ##db## : a database from [[:pg_open]]
--   # ##sql## : a sequence, one SQL statement
--
-- Returns:
--   An **object**, a number that stands for the statement, or an error value.
--
-- Comments:
--   * The SQL has either names such as ##:age##, or ##?##, or ##$1##.
--   * PostgreSQL works out the types of the parameters now. If one stands for a whole number, a
--     value such as 2.5 is an error later.
--
-- See Also:
--   [[:pg_run]], [[:pg_all]], [[:pg_bind]], [[:pg_next]],
--   [[:pg_finalize]]

public function pg_prepare(object db, sequence sql)
	check_open(db, 0, "pg_prepare")
	sequence made = numbered(sql, 0)
	if not pg_is_error(made) and made[2] = 0 then
		made = numbered(sql, 1)
		if length(made[2]) = 0 then
			made[2] = 0
		end if
	end if
	if pg_is_error(made) then
		return made
	elsif find(0, sql) then
		return new_error(PG_SYNTAX_ERROR, "the SQL has a character 0")
	end if
	object problem = begin_work(db)
	if sequence(problem) then
		return problem
	end if
	atom h = connections[db][C_HANDLE]
	last_number += 1
	atom st = last_number
	sequence name = sprintf("neuphoria_%d", st)
	problem = answer(h, c_func(PQsendPrepare, {h, name, made[1], 0, 0}), GET_CHANGES)
	end_turn(db)
	if sequence(problem) then
		return problem
	end if
	statements[st] = {db, name, made[2], NOT_STARTED, 0, 0, {}, 0, 0}
	if equal(made[2], 0) then
		statements[st][S_PARAMS] = {{}, {}, {}}
	end if
	return st
end function

--**
-- lets go of a prepared statement.
--
-- Parameters:
--   # ##stmt## : a statement from [[:pg_prepare]]
--
-- Comments:
--   [[:pg_close]] does this for all statements of the database.

public procedure pg_finalize(object stmt)
	check_open(stmt, 1, "pg_finalize")
	atom db = statements[stmt][S_DB]
	sequence name = statements[stmt][S_NAME]
	-- in a failed transaction this does nothing, and the server keeps the statement until
	-- the connection is closed
	object ignored = pg_exec(db, "deallocate " & name)
	statements = remove(statements, stmt)
end procedure

-- run a prepared statement from its start to its end
function run_prepared(object stmt, object params, integer get, sequence who)
	check_open(stmt, 1, who)
	sequence values = all_parameters(statements[stmt][S_WANTS], params)
	if pg_is_error(values) then
		return values
	end if
	atom db = statements[stmt][S_DB]
	object result = begin_work(db)
	if sequence(result) then
		return result
	end if
	atom h = connections[db][C_HANDLE]
	result = answer(h, send_prepared(h, statements[stmt][S_NAME], values), get)
	end_turn(db)
	return result
end function

--**
-- runs a prepared statement that returns no rows.
--
-- Parameters:
--   # ##stmt## : a statement from [[:pg_prepare]]
--   # ##params## : an object, the values of the parameters: a sequence or a map
--
-- Returns:
--   An **object**, the number of rows that were inserted, updated or deleted, or an
--   error value.
--
-- See Also:
--   [[:pg_exec]]

public function pg_run(object stmt, object params = {})
	return run_prepared(stmt, params, GET_CHANGES, "pg_run")
end function

--**
-- runs a prepared query and returns all its rows.
--
-- Parameters:
--   # ##stmt## : a statement from [[:pg_prepare]]
--   # ##params## : an object, the values of the parameters: a sequence or a map
--   # ##form## : ##SQL_ROWS## (the default) or ##SQL_MAPS##
--
-- Returns:
--   A **sequence** of rows, or an error value, as from [[:pg_query]].

public function pg_all(object stmt, object params = {}, integer form = SQL_ROWS)
	return run_prepared(stmt, params, rows_or_maps(form), "pg_all")
end function

--**
-- gives a prepared query its values, so that [[:pg_next]] returns its first
-- row next.
--
-- Parameters:
--   # ##stmt## : a statement from [[:pg_prepare]]
--   # ##params## : an object, the values of the parameters: a sequence or a map
--
-- Returns:
--   An **object**, 0, or an error value.
--
-- Comments:
--   A query without parameters does not need this, except to start again.

public function pg_bind(object stmt, object params = {})
	check_open(stmt, 1, "pg_bind")
	sequence values = all_parameters(statements[stmt][S_WANTS], params)
	if pg_is_error(values) then
		return values
	end if
	if statements[stmt][S_STATE] = READING then
		atom db = statements[stmt][S_DB]
		object problem = begin_work(db)
		if sequence(problem) then
			return problem
		end if
		end_turn(db)
	end if
	statements[stmt][S_STATE] = NOT_STARTED
	statements[stmt][S_PARAMS] = values
	statements[stmt][S_WAITING] = {}
	statements[stmt][S_TAKEN] = 0
	statements[stmt][S_PROBLEM] = 0
	return 0
end function

--**
-- returns the next row of a prepared query.
--
-- Parameters:
--   # ##stmt## : a statement from [[:pg_prepare]]
--   # ##form## : ##SQL_ROWS## (the default) or ##SQL_MAPS##
--
-- Returns:
--   An **object**: a row, as from [[:pg_query]], or 0 after the last one, or
--   an error value.
--
-- Comments:
--   Rows come from the server as they are needed. If the connection is used for something else
--   before the last one, the rest is fetched into memory first. So to change something for each
--   of a great many rows, use a second connection.
--
-- Example 1:
-- <eucode>
-- atom stmt = pg_must(pg_prepare(db, "select name, age from friend where age > ?"))
-- pg_must(pg_bind(stmt, {30}))
-- while 1 do
--     object row = pg_must(pg_next(stmt))
--     if atom(row) then
--         exit
--     end if
--     puts(1, $"{row[1]} is {row[2]}\n")
-- end while
-- pg_finalize(stmt)
-- </eucode>

public function pg_next(object stmt, integer form = SQL_ROWS)
	check_open(stmt, 1, "pg_next")
	atom db = statements[stmt][S_DB]
	if statements[stmt][S_STATE] = NOT_STARTED then
		if atom(statements[stmt][S_PARAMS]) then
			return new_error(PG_BAD_PARAMETER, "the query has parameters: give their values with pg_bind()")
		end if
		object problem = begin_work(db)
		if sequence(problem) then
			return problem
		end if
		atom h = connections[db][C_HANDLE]
		if send_prepared(h, statements[stmt][S_NAME], statements[stmt][S_PARAMS]) then
			integer ignored = c_func(PQsetSingleRowMode, {h})
			statements[stmt][S_STATE] = READING
			connections[db][C_READING] = stmt
			if flush(h) = IS_CANCELLED then
				stop_statement(h)
				statements[stmt][S_STATE] = READ
				statements[stmt][S_PROBLEM] = cancelled_error()
				connections[db][C_READING] = 0
			end if
		else
			problem = connection_error(h)
		end if
		end_turn(db)
		if sequence(problem) then
			return problem
		end if
	end if
	integer taken = statements[stmt][S_TAKEN]
	if taken = length(statements[stmt][S_WAITING]) then
		statements[stmt][S_WAITING] = {}
		statements[stmt][S_TAKEN] = 0
		taken = 0
		if statements[stmt][S_STATE] = READING then
			object problem = take_turn(db)
			if sequence(problem) then
				return problem
			end if
			-- another task may have read them meanwhile
			if statements[stmt][S_STATE] = READING and length(statements[stmt][S_WAITING]) = 0 then
				sequence more = read_row(stmt) -- first, as it changes the statement too
				statements[stmt][S_WAITING] = more
			end if
			end_turn(db)
		end if
		if length(statements[stmt][S_WAITING]) = 0 then
			object problem = statements[stmt][S_PROBLEM]
			statements[stmt][S_PROBLEM] = 0
			return problem -- or 0, at the end
		end if
	end if
	taken += 1
	statements[stmt][S_TAKEN] = taken
	sequence row = statements[stmt][S_WAITING][taken]
	if form = SQL_MAPS then
		return row_map(statements[stmt][S_COLUMNS], row)
	end if
	return row
end function

--**
-- returns the names of the columns of a prepared query.
--
-- Parameters:
--   # ##stmt## : a statement from [[:pg_prepare]]
--
-- Returns:
--   A **sequence** of names, which is empty if the statement returns no rows, or an error value.
--
-- Example 1:
-- <eucode>
-- atom stmt = pg_must(pg_prepare(db, "select name, age * 2 as twice from friend"))
-- ? pg_columns(stmt)  -- {"name", "twice"}
-- </eucode>

public function pg_columns(object stmt)
	check_open(stmt, 1, "pg_columns")
	atom db = statements[stmt][S_DB]
	object result = begin_work(db)
	if sequence(result) then
		return result
	end if
	atom h = connections[db][C_HANDLE]
	result = answer(h, c_func(PQsendDescribePrepared, {h, statements[stmt][S_NAME]}), GET_COLUMNS)
	end_turn(db)
	return result
end function
