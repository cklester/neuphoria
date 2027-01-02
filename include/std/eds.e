--****
-- # The Euphoria database, EDS
--
-- **For a new program, use a store or SQLite instead:** see [Keeping values by name] and
-- [SQLite databases]. Their files can be larger than 2 GB, and stay whole if the program stops in the
-- middle of a change. EDS is here for programs that have such databases. [`store_from_eds`] copies
-- one to a store.
--
-- An EDS database is one file, with tables in it. A table has records, and each record is a key with
-- some data. Both can be any number or sequence. A key is in a table only once.
--
-- ```
-- include std/eds.e
--
-- if db_create("parts") != DB_OK or db_create_table("prices") != DB_OK then
--     puts(2, "The database cannot be made\n")
--     abort(1)
-- end if
-- db_insert("saw", {25.95, "red"})
-- db_insert("hammer", {15.95, "black"})
--
-- ? db_table_size()          -- 2
-- ? db_find_key("hammer")    -- 1
-- ? db_record_data(1)        -- {15.95,"black"}
-- db_close()
-- ```
--
-- - There is one **current database**, and in it one **current table**. All routines work on these.
--   [`db_select`] and [`db_select_table`] choose others.
-- - Records are in the order of their keys, and have numbers from 1. The number of a record changes
--   when one before it is added or deleted.
-- - Text comes back as a list of numbers. It is equal to the string that you stored, but `string(x)`
--   is 0 for it.
-- - A map cannot be stored. Use a store for that, or [`serialize`] it first.
-- - A file can be 2 GB at most.

namespace eds

include std/types.e
include std/convert.e
include std/datetime.e
include std/error.e
include std/filesys.e
include std/io.e
include std/machine.e
include std/math.e
include std/pretty.e
include std/seqops.e
include std/text.e
include std/written.e

-- === Database File Format
--
-- ==== Header
-- * byte 0: magic number for this file-type: 77
-- * byte 1: version number (major)
-- * byte 2: version number (minor)
-- * byte 3: 4-byte pointer to block of table headers
-- * byte 7: number of free blocks
-- * byte 11: 4-byte pointer to block of free blocks
--
-- ==== Block of Table Headers
-- * -4: allocated size of this block (for possible reallocation)
-- *  0: number of table headers currently in use
-- *  4: table header1
-- * 16: table header2
-- * 28: etc.
--
-- ==== Table Header
-- * 0: pointer to the name of this table
-- * 4: total number of records in this table
-- * 8: number of blocks of records
-- * 12: pointer to the index block for this table
--
-- There are two levels of pointers. The logical array of key pointers
-- is split up across many physical blocks. A single index block
-- is used to select the correct small block. This allows
-- inserts and deletes to be made without having to shift a
-- large number of key pointers. Only one small block needs to
-- be adjusted. This is particularly helpful when the table contains
-- many thousands of records.
--
-- ==== Index Block
-- one per table
--
-- * -4: allocated size of index block
-- * 0: number of records in 1st block of key pointers
-- * 4: pointer to 1st block
-- * 8: number of records in 2nd "                   "
-- * 12: pointer to 2nd block
-- * 16: etc.
--
-- ==== Block of Key Pointers
-- many per table
--
-- * -4: allocated size of this block in bytes
-- * 0: key pointer 1
-- * 4: key pointer 2
-- * 8: etc.
--
-- ==== Free List
-- in ascending order of address
--
-- * -4: allocated size of block of free blocks
-- * 0: address of 1st free block
-- * 4: size of 1st free block
-- * 8: address of 2nd free block
-- * 12: size of 2nd free block
-- * 16: etc.
--
-- The key value and the data value for a record are allocated space
-- as needed. A pointer to the data value is stored just before the
-- key value. Euphoria objects, key and data, are stored in a compact form.
--
-- All allocated blocks have the size of the block in bytes, stored in the 
-- four bytes just before the address.

--****
-- ## Results
--
-- What most of the functions return. Everything but `DB_OK` is an error:

public enum
	--** It worked
	DB_OK = 0,
	--** The database, or the table, cannot be opened
	DB_OPEN_FAIL = -1,
	--** There is one with that name or key already
	DB_EXISTS_ALREADY = -2,
	--** The file cannot be locked: another program uses it
	DB_LOCK_FAIL = -3,
	--** The name of a table is not a text
	DB_BAD_NAME = -4,
	--** Something else. [`db_get_errors`] tells more.
	DB_FATAL_FAIL = -404,
	$

--****
-- ## Ways to open a database

public enum
	--** To read and write, without a lock. Only good if no other program uses the file.
	DB_LOCK_NO = 0,
	
	--** Only to read. Others can read too, but not write. On Windows it locks the file, as `DB_LOCK_EXCLUSIVE` does.
	DB_LOCK_SHARED,
	
	--** To read and write. Others cannot use the file.
	DB_LOCK_EXCLUSIVE,
	
	--** Only to read, without a lock
	DB_LOCK_READ_ONLY,
	
	$

--****
-- ## Kinds of errors
--
-- The numbers that [`db_get_errors`] gives:

public enum
	--** Not used any more
	MISSING_END = 900,
	--** There is no current database
	NO_DATABASE,
	--** A place in the file cannot be reached
	BAD_SEEK,
	--** There is no such table, or no current one
	NO_TABLE,
	--** There is a table with that name already
	DUP_TABLE,
	--** There is no record with that number
	BAD_RECNO,
	--** A record cannot be added
	INSERT_FAILED,
	--** Not used
	LAST_ERROR_CODE,
	--** The file cannot be written
	BAD_FILE,
	--** The name of a table is not a text
	BAD_TABLE_NAME,
	$

constant DB_MAGIC = 77
constant DB_MAJOR = 4, DB_MINOR = 0   -- database created with Euphoria v4.0
constant SIZEOF_TABLE_HEADER = 16
constant TABLE_HEADERS = 3, FREE_COUNT = 7, FREE_LIST = 11 --, SIZEOF_DATABASE_HEADER = 14


-- initial sizes for various things:
constant DEF_INIT_FREE = 5,
		 DEF_INIT_TABLES = 5,
		 MAX_INDEX = 10,
		 DEF_INIT_RECORDS = 50

-- 
--****
-- ## The parts of a connection
--
-- `db_connect(name, , CONNECTION)` returns a path and a list. These are the places in that list:

public enum 
	--** The way to open it
	CONNECT_LOCK,
	
	--** How many tables to make room for
	CONNECT_TABLES,
	
	--** How many free places to make room for
	CONNECT_FREE,
	$
	
constant TRUE = 1

integer  current_db = -1
atom     current_table_pos = -1
sequence current_table_name = ""
sequence db_names = {}
sequence db_file_nums = {}
sequence db_lock_methods = {}
integer  current_lock = 0
sequence key_pointers = {}
sequence key_cache = {}
sequence cache_index = {}
integer  caching_option = 1

--****
-- ## Options for db_connect

public constant
	--** In place of the options: forget the name
	DISCONNECT   = "!disconnect!",
	
	--** One of the [ways to open a database](#ways-to-open-a-database)
	LOCK_METHOD  = "lock_method",
	
	--** For a new database: how many tables to make room for, 5 if you do not say
	INIT_TABLES  = "init_tables",
	
	--** For a new database: how many free places in the file to make room for
	INIT_FREE    = "init_free",
	
	--** In place of the options: return what the name stands for
	CONNECTION   = "?connection?",
	
	$
	
sequence Known_Aliases = {}
sequence Alias_Details = {}

--****
-- ## Errors
--
-- Functions return a code if they fail. Procedures cannot, and do nothing. Both keep a note of the
-- error, which [`db_get_errors`] returns. To stop at once instead, or to write a log, set
-- [`db_fatal_id`].
--
-- A file that is damaged stops the program with an error, and so does [`db_close`] if the disk is
-- full. Use `try` if your program has to go on.

--**
-- A procedure of yours that is called for each error, such as the number of a record that does not
-- exist. It gets one argument, a text that says what is wrong. Without one, the errors are only kept
-- for [`db_get_errors`].
--
-- Example:
-- ```
-- procedure stop(sequence message)
--     puts(2, message & "\n")
--     abort(1)
-- end procedure
--
-- db_fatal_id = stop
-- ```

public object db_fatal_id 

db_fatal_id = DB_FATAL_FAIL	-- Initialized separately from declaration so
                            -- the initial value doesn't show up in docs.


sequence vLastErrors = {}


procedure fatal(integer errcode, sequence msg, sequence routine_name, sequence parms)
	vLastErrors = append(vLastErrors, {errcode, msg, routine_name, parms})
	if not integer(db_fatal_id) or db_fatal_id >= 0 then
		call_proc(db_fatal_id, {sprintf("Error Code %d: %s, from %s", {errcode, msg, routine_name})})
	end if
end procedure

procedure damaged()
	sequence name = ""
	integer n = eu:find(current_db, db_file_nums)
	if n then
		name = db_names[n]
	end if
	error:crash("the EDS database %s is damaged", {name})
end procedure

function get1()
-- read 1-byte value at current position in database file
	return getc(current_db)
end function

atom mem0, mem1, mem2, mem3
mem0 = machine:allocate(8)
mem1 = mem0 + 1
mem2 = mem0 + 2
mem3 = mem0 + 3

function get4()
-- read 4-byte value at current position in database file
	integer last
	poke(mem0, getc(current_db))
	poke(mem1, getc(current_db))
	poke(mem2, getc(current_db))
	last = getc(current_db)
	if last < 0 then -- after the end of the file
		damaged()
	end if
	poke(mem3, last)
	return peek4u(mem0)
end function

function room_for(atom count, integer size)
-- count, if the file can have that many things of size bytes
	atom here = io:where(current_db)
	io:seek(current_db, -1)
	if count * size > io:where(current_db) then
		damaged()
	end if
	io:seek(current_db, here)
	return count
end function

-- The names of tables are in UTF-8. Records and keys keep any numbers.

function get_string()
-- read a 0-terminated string at current position in database file
	sequence s
	integer c
	integer i

	s = repeat(0, 256)
	i = 0
	while c with entry do
		if c = -1 then
			damaged()
		end if
		i += 1
		if i > length(s) then
			s &= repeat(0, 256)
		end if
		s[i] = c
	  entry
		c = getc(current_db)
	end while
	return seqops:bytes_to_text(s[1..i])
end function

function equal_string(sequence target)
-- test if string at current position in database file equals given string
	integer c
	integer i

	target = seqops:text_to_bytes(target)
	i = 0
	while c with entry do
		if c = -1 then
			damaged()
		end if
		i += 1
		if i > length(target) then
			return 0
		end if
		if target[i] != c then
			return 0
		end if
	  entry
		c = getc(current_db)
	end while
	return (i = length(target))
end function

-- Compressed format of Euphoria objects on disk
--
-- First byte:
--          0..248    -- immediate small integer, -9 to 239
					  -- since small negative integers -9..-1 might be common
constant I2B = 249,   -- 2-byte signed integer follows
		 I3B = 250,   -- 3-byte signed integer follows
		 I4B = 251,   -- 4-byte signed integer follows
		 F4B = 252,   -- 4-byte f.p. number follows
		 F8B = 253,   -- 8-byte f.p. number follows
		 S1B = 254,   -- sequence, 1-byte length follows, then elements
		 S4B = 255    -- sequence, 4-byte length follows, then elements
					  -- a length of 0 (S1B has the real ones): an 8-byte signed integer follows

constant MIN1B = -9,
		 MAX1B = 239,
		 MIN2B = -power(2, 15),
		 MAX2B =  power(2, 15)-1,
		 MIN3B = -power(2, 23),
		 MAX3B =  power(2, 23)-1,
		 MIN4B = -power(2, 31),
		 MAX4B =  power(2, 31)-1

function decompress(integer c)
-- read a compressed Euphoria object from disk
-- if c is set, then c is not <= 248
	sequence s
	integer len

	if c = 0 then
		c = getc(current_db)
		if c < I2B then
			if c < 0 then
				damaged()
			end if
			return c + MIN1B
		end if
	end if

	switch c with fallthru do
		case I2B then
			return getc(current_db) +
				#100 * getc(current_db) +
				MIN2B

		case I3B then
			return getc(current_db) +
				#100 * getc(current_db) +
				#10000 * getc(current_db) +
				MIN3B

		case I4B then
			return get4() + MIN4B

		case F4B then
			return convert:float32_to_atom({getc(current_db), getc(current_db),
				getc(current_db), getc(current_db)})

		case F8B then
			return convert:float64_to_atom({getc(current_db), getc(current_db),
				getc(current_db), getc(current_db),
				getc(current_db), getc(current_db),
				getc(current_db), getc(current_db)})

		case else
			-- sequence
			if c = S1B then
				len = getc(current_db)
				if len < 0 then
					damaged()
				end if
			else
				len = get4()
				if len = 0 then
					s = repeat(0, 8)
					for i = 1 to 8 do
						s[i] = getc(current_db)
					end for
					if s[8] < 0 then
						damaged()
					end if
					poke(mem0, s)
					return peek8s(mem0)
				end if
				if len > 10_000 then
					len = room_for(len, 1)
				end if
			end if
			s = repeat(0, len)
			for i = 1 to len do
				-- in-line small integer for greater speed on strings
				c = getc(current_db)
				if c >= I2B then
					s[i] = decompress(c)
				elsif c >= 0 then
					s[i] = c + MIN1B
				else
					damaged()
				end if
			end for
			return s
	end switch
end function

function compress(object x)
-- return the compressed representation of a Euphoria object
-- as a sequence of bytes
	sequence x4, s

	if integer(x) then
		if x >= MIN1B and x <= MAX1B then
			return {x - MIN1B}

		elsif x >= MIN2B and x <= MAX2B then
			x -= MIN2B
			return {I2B, and_bits(x, #FF), floor(x / #100)}

		elsif x >= MIN3B and x <= MAX3B then
			x -= MIN3B
			return {I3B, and_bits(x, #FF), and_bits(floor(x / #100), #FF), floor(x / #10000)}

		elsif x >= MIN4B and x <= MAX4B then
			return I4B & convert:int_to_bytes(x-MIN4B)

		else
			-- as Euphoria 4 writes it, if that has all the digits
			if x > -power(2, 53) and x < power(2, 53) then
				return F8B & convert:atom_to_float64(x)
			end if
			return S4B & {0, 0, 0, 0} & convert:int_to_bytes(x, 8)
		end if

	elsif atom(x) then
		-- floating point
		x4 = convert:atom_to_float32(x)
		if x = convert:float32_to_atom(x4) then
			-- can represent as 4-byte float
			return F4B & x4
		else
			return F8B & convert:atom_to_float64(x)
		end if

	elsif not sequence(x) then
		error:crash("an EDS database cannot keep a map or a routine: %v. Use std/store.e, or write serialize() of a map", {x})

	else
		-- sequence
		if length(x) <= 255 then
			s = {S1B, length(x)}
		else
			s = S4B & convert:int_to_bytes(length(x))
		end if
		for i = 1 to length(x) do
			s &= compress(x[i])
		end for
		return s
	end if
end function

procedure put1(integer x)
-- write 1 byte to current database file
	puts(current_db, x)
end procedure

sequence memseq
memseq = {mem0, 4}

procedure put4(atom x)
-- write 4 bytes to current database file
-- x is 32-bits max
	poke4(mem0, x) -- faster than doing divides etc.
	puts(current_db, peek(memseq))
end procedure

procedure putn(sequence s)
-- write a sequence of bytes to current database file
	puts(current_db, s)
end procedure

procedure safe_seek(atom pos, sequence msg = "")
-- Seek to a position in the current db file, but do it with care.
	atom eofpos
	if current_db = -1 then
		fatal(NO_DATABASE, "no current database defined", "safe_seek", {pos})
		return
	end if
	
	io:seek(current_db, -1)
	eofpos = io:where(current_db)
	if pos > eofpos then
		fatal(BAD_SEEK, "io:seeking past EOF", "safe_seek", {pos})
		return
	end if
	if io:seek(current_db, pos) != 0 then
		fatal(BAD_SEEK, "io:seek to position failed", "safe_seek", {pos})
		return
	end if
	if pos != -1 then
		if io:where(current_db) != pos then
			fatal(BAD_SEEK, "io:seek not in position", "safe_seek", {pos})
			return
		end if
	end if
end procedure

--****
-- ## Looking for trouble

--**
-- Lists the errors since the last time that you called this.
--
-- Parameters:
-- - `clearing`: with 0, the errors stay in the list. The default is 1.
--
-- Returns:
-- A **sequence**, which is empty if there were none. Each error is
-- `{code, message, routine, arguments}`, where `code` is one of the
-- [kinds of errors](#kinds-of-errors).
--
-- Example:
-- ```
-- db_delete_record(55)
-- for e in db_get_errors() do
--     printf(2, "%s: %s\n", {e[3], e[2]})     -- db_delete_record: bad record number
-- end for
-- ```

public function db_get_errors(integer clearing = 1)
	sequence lErrors
	
	lErrors = vLastErrors
	if clearing then
		vLastErrors = {}
	end if
	
	return lErrors
end function

--**
-- Writes all that is in the current database as text, for a person to read.
--
-- Parameters:
-- - `file_id`: the name of a file, or the number of one that is open, such as 1 for the screen
-- - `low_level_too`: with 1, every byte of the database is written as well. That is only of use if you
--   know how the file is built.
--
-- Example:
-- ```
-- if db_open("parts", DB_LOCK_READ_ONLY) = DB_OK then
--     db_dump("parts.txt")
--     db_close()
-- end if
-- ```

public procedure db_dump(object file_id, integer low_level_too = 0)
-- print an open database in readable form to file fn
-- (Note: If you turn database.e into a .dll or .so, you will
-- have to use a file name, rather than an open file number.
-- All other database.e routines are ok as they are.)
	integer magic, minor, major
	integer fn
	atom tables, ntables, tname, trecords, t_header, tnrecs,
		 key_ptr, data_ptr, size, addr, tindex, fbp
	object key, data
	integer c, n, tblocks
	atom a
	sequence ll_line
	integer hi, ci

	if sequence(file_id) then
		fn = open(file_id, "w")
	elsif file_id > 0 then
		fn = file_id
		puts(fn, '\n')
	else
		fn = file_id
	end if
	if fn <= 0 then
		fatal( BAD_FILE, "bad file", "db_dump", {file_id, low_level_too})
		return
	end if

	printf(fn, "Database dump as at %s\n", {datetime:format( datetime:now(), "%Y-%m-%d %H:%M:%S")})
	if current_db = -1 then
		fatal(NO_DATABASE, "no current database defined", "db_dump", {})
		return
	end if
	io:seek(current_db, 0)
	magic = get1()
	if magic != DB_MAGIC then
		puts(fn, "This is not a Euphoria Database file.\n")
	else
		major = get1()
		minor = get1()
		printf(fn, "Euphoria Database System Version %d.%d\n\n", {major, minor})
		tables = get4()
		io:seek(current_db, tables)
		ntables = get4()
		printf(fn, "The \"%s\" database has %d table",
			   {db_names[eu:find(current_db, db_file_nums)], ntables})
		if ntables = 1 then
			puts(fn, "\n")
		else
			puts(fn, "s\n")
		end if
	end if

	if low_level_too then
		-- low level dump: show all bytes in the file
		puts(fn, "            Disk Dump\nDiskAddr " & repeat('-', 58))
		io:seek(current_db, 0)
		a = 0
		while c >= 0 with entry do

			if c = -1 then
				exit
			end if
			if remainder(a, 16) = 0 then
				if a > 0 then
					printf(fn, "%s\n", {ll_line})
				else
					puts(fn, '\n')
				end if
				ll_line = repeat(' ', 67)
				ll_line[9] = ':'
				ll_line[48] = '|'
				ll_line[67] = '|'
				hi = 11
				ci = 50
				ll_line[1..8] = sprintf("%08x", a)
			end if
			ll_line[hi .. hi + 1] = sprintf("%02x", c)
			hi += 2
			if eu:find(hi, {19, 28, 38}) then
				hi += 1
				if hi = 29 then
					hi = 30
				end if
			end if
			if c > ' ' and c < '~' then
				ll_line[ci] = c
			else
				ll_line[ci] = '.'
			end if
			ci += 1

			a += 1
		  entry
			c = getc(current_db)
		end while
		printf(fn, "%s\n", {ll_line})
		puts(fn, repeat('-', 67) & "\n\n")
	end if

	-- high level dump
	io:seek(current_db, 0)
	magic = get1()
	if magic != DB_MAGIC then
		if sequence(file_id) then
			close(fn)
		end if
		return
	end if

	major = get1()
	minor = get1()

	tables = get4()
	if low_level_too then printf(fn, "[tables:#%08x]\n", tables) end if
	io:seek(current_db, tables)
	ntables = get4()
	t_header = io:where(current_db)
	for t = 1 to ntables do
		if low_level_too then printf(fn, "\n---------------\n[table header:#%08x]\n", t_header) end if
		-- display the next table
		tname = get4()
		tnrecs = get4()
		tblocks = get4()
		tindex = get4()
		if low_level_too then printf(fn, "[table name:#%08x]\n", tname) end if
		io:seek(current_db, tname)
		printf(fn, "\ntable \"%s\", records:%d    indexblks: %d\n\n\n", {get_string(), tnrecs, tblocks})
		if tnrecs > 0 then
			for b = 1 to tblocks do
				if low_level_too then printf(fn, "[table block %d:#%08x]\n", {b, tindex+(b-1)*8}) end if
				io:seek(current_db, tindex+(b-1)*8)
				tnrecs = get4()
				trecords = get4()
				if tnrecs > 0 then
					printf(fn, "\n--------------------------\nblock #%d, ptrs:%d\n--------------------------\n", {b, tnrecs})
					for r = 1 to tnrecs do
						-- display the next record
						if low_level_too then printf(fn, "[record %d:#%08x]\n", {r, trecords+(r-1)*4}) end if
						io:seek(current_db, trecords+(r-1)*4)
						key_ptr = get4()
						if low_level_too then printf(fn, "[key %d:#%08x]\n", {r, key_ptr}) end if
						io:seek(current_db, key_ptr)
						data_ptr = get4()
						key = decompress(0)
						puts(fn, "  key: ")
						pretty:pretty_print(fn, key, {2, 2, 8})
						puts(fn, '\n')
						if low_level_too then printf(fn, "[data %d:#%08x]\n", {r, data_ptr}) end if
						io:seek(current_db, data_ptr)
						data = decompress(0)
						puts(fn, "  data: ")
						pretty:pretty_print(fn, data, {2, 2, 9})
						puts(fn, "\n\n")
					end for
				else
					printf(fn, "\nblock #%d (empty)\n\n", b)
				end if
			end for
		end if
		t_header += SIZEOF_TABLE_HEADER
		io:seek(current_db, t_header)
	end for
	-- show the free list
	if low_level_too then printf(fn, "[free blocks:#%08x]\n", FREE_COUNT) end if
	io:seek(current_db, FREE_COUNT)
	n = get4()
	puts(fn, '\n')
	if n > 0 then
		fbp = get4()
		printf(fn, "Number of Free blocks: %d ", n)
		if low_level_too then printf(fn, " [#%08x]:", fbp) end if
		puts(fn, '\n')
		io:seek(current_db, fbp)
		for i = 1 to n do
			addr = get4()
			size = get4()
			printf(fn, "%08x: %6d bytes\n", {addr, size})
		end for
	else
		puts(fn, "No free blocks available.\n")
	end if
	if sequence(file_id) then
		close(fn)
	end if

end procedure

--**
-- Looks for damage in the list of free places in the current database. The program stops with an
-- error if it finds any. It was made to test EDS itself.
public procedure check_free_list()
	atom free_count, free_list, addr, size, free_list_space
	atom max

	if current_db = -1 then
		fatal(NO_DATABASE, "no current database defined", "check_free_list", {})
		return
	end if
	safe_seek(-1)
	max = io:where(current_db)
	safe_seek( FREE_COUNT)
	free_count = get4()
	if free_count > max/13 then
		error:crash("free count is too high")
	end if
	free_list = get4()
	if free_list > max then
		error:crash("bad free list pointer")
	end if
	safe_seek( free_list - 4)
	free_list_space = get4()
	if free_list_space > max or free_list_space < 0 then
		error:crash("free list space is bad")
	end if
	for i = 0 to free_count - 1 do
		safe_seek( free_list + i * 8)
		addr = get4()
		if addr > max then
			error:crash("bad block address")
		end if
		size = get4()
		if size > max then
			error:crash("block size too big")
		end if
		safe_seek( addr - 4)
		if get4() > size then
			error:crash("bad size in front of free block")
		end if
	end for
end procedure

function db_allocate(atom n)
-- Allocate (at least) n bytes of space in the database file.
-- The usable size + 4 is stored in the 4 bytes before the returned address.
-- Upon return, the file pointer points at the allocated space, so data
-- can be stored into the space immediately without a safe_seek.
-- When space is allocated at the end of the file, it will be exactly
-- n bytes in size, and the caller must fill up all the space immediately.
	atom free_list, size, size_ptr, addr
	integer free_count
	sequence remaining

	io:seek(current_db, FREE_COUNT)
	free_count = get4()
	if free_count > 0 then
		free_list = get4()
		io:seek(current_db, free_list)
		size_ptr = free_list + 4
		for i = 1 to free_count do
			addr = get4()
			size = get4()
			if size >= n+4 then
				-- found a big enough block
				addr = room_for(addr + size - 4, 1) - size + 4 -- never write far after the end
				if size >= n+16 then
					-- loose fit: shrink first part, return 2nd part
					io:seek(current_db, addr - 4)
					put4(size-n-4) -- shrink the block
					io:seek(current_db, size_ptr)
					put4(size-n-4) -- update size on free list too
					addr += size-n-4
					io:seek(current_db, addr - 4) 
					put4(n+4)
				else
					-- close fit: remove whole block from list and return it
					remaining = io:get_bytes(current_db, (free_count-i) * 8)
					io:seek(current_db, free_list+8*(i-1))
					putn(remaining)
					io:seek(current_db, FREE_COUNT)
					put4(free_count-1)
					io:seek(current_db, addr - 4)
					put4(size) -- in case size was not updated by db_free()
				end if
				return addr
			end if
			size_ptr += 8
		end for
	end if
	-- no free block available - point to end of file
	io:seek(current_db, -1)
	put4(n+4)
	return io:where(current_db)
end function

procedure db_free(atom p)
-- Put a block of storage onto the free list in order of address.
-- Combine the new free block with any adjacent free blocks.
	atom psize, i, size, addr, free_list, free_list_space
	atom new_space, to_be_freed, prev_addr, prev_size
	integer free_count
	sequence remaining

	io:seek(current_db, p-4)
	psize = get4()

	io:seek(current_db, FREE_COUNT)
	free_count = get4()
	free_list = get4()
	io:seek(current_db, free_list - 4)
	free_list_space = get4()-4
	if free_list_space < 8 * (free_count+1) then
		-- need more space for free list
		new_space = room_for(free_list_space, 1)
		new_space = floor(new_space + new_space / 2)
		to_be_freed = free_list
		free_list = db_allocate(new_space)
		io:seek(current_db, FREE_COUNT)
		free_count = get4() -- db_allocate may have changed it
		io:seek(current_db, FREE_LIST)
		put4(free_list)
		io:seek(current_db, to_be_freed)
		remaining = io:get_bytes(current_db, 8*free_count)
		if new_space < length(remaining) then
			damaged()
		end if
		io:seek(current_db, free_list)
		putn(remaining)
		putn(repeat(0, new_space-length(remaining)))
		io:seek(current_db, free_list)
	else
		new_space = 0
	end if

	i = 1
	prev_addr = 0
	prev_size = 0
	while i <= free_count do
		addr = get4()
		size = get4()
		if p < addr then
			exit
		end if
		prev_addr = addr
		prev_size = size
		i += 1
	end while

	if i > 1 and prev_addr + prev_size = p then
		-- combine with previous block
		io:seek(current_db, free_list+(i-2)*8+4)
		if i < free_count and p + psize = addr then
			-- combine space for all 3, delete the following block
			put4(prev_size+psize+size) -- update size on free list (only)
			io:seek(current_db, free_list+i*8)
			remaining = io:get_bytes(current_db, (free_count-i)*8)
			io:seek(current_db, free_list+(i-1)*8)
			putn(remaining)
			free_count -= 1
			io:seek(current_db, FREE_COUNT)
			put4(free_count)
		else
			put4(prev_size+psize) -- increase previous size on free list (only)
		end if
	elsif i < free_count and p + psize = addr then
		-- combine with following block - only size on free list is updated
		io:seek(current_db, free_list+(i-1)*8)
		put4(p)
		put4(psize+size)
	else
		-- insert a new block, shift the others down
		io:seek(current_db, free_list+(i-1)*8)
		remaining = io:get_bytes(current_db, (free_count-i+1)*8)
		free_count += 1
		io:seek(current_db, FREE_COUNT)
		put4(free_count)
		io:seek(current_db, free_list+(i-1)*8)
		put4(p)
		put4(psize)
		putn(remaining)
	end if

	if new_space then
		db_free(to_be_freed) -- free the old space
	end if
end procedure

procedure save_keys()
	integer k
	if caching_option = 1 then
		if current_table_pos > 0 then
			k = eu:find({current_db, current_table_pos}, cache_index)
			if k != 0 then
				key_cache[k] = key_pointers
			else
				key_cache = append(key_cache, key_pointers)
				cache_index = append(cache_index, {current_db, current_table_pos})
			end if
		end if
	end if
end procedure

--****
-- ## Databases

--**
-- Gives a database a short name, which also stands for the way to open it. Use the name in
-- [`db_create`], [`db_open`] and [`db_select`] from then on.
--
-- Parameters:
-- - `dbalias`: the short name
-- - `path`: the file. `.edb` is added if the name has no extension.
-- - `dboptions`: a list of `{option, value}`, or a text such as `"init_tables=1,lock_method=2"`.
--   Instead of these, `CONNECTION` asks what the name stands for, and `DISCONNECT` forgets it.
--
-- Returns:
-- `DB_OK`, or `DB_OPEN_FAIL` if the name is taken already, or is not known. With `CONNECTION`, a
-- **sequence**: `{path, {lock method, tables, free places}}`.
--
-- Comments:
-- This does not open or make the file, and does not look whether it is there.
--
-- Example:
-- ```
-- db_connect("parts", "/home/ann/data/parts-2027.edb", {{LOCK_METHOD, DB_LOCK_READ_ONLY}})
-- if db_open("parts") = DB_OK then
--     puts(1, db_current() & "\n")     -- /home/ann/data/parts-2027.edb
-- end if
-- ```

public function db_connect(sequence dbalias, sequence path="", sequence dboptions = {})
	integer lPos
	sequence lOptions

	-- See if I know about this one already.	
	lPos = find(dbalias, Known_Aliases)
	if lPos then
		-- I do, so only disconnect and connection options are allowed.
		if equal(dboptions, DISCONNECT) or find(DISCONNECT, dboptions) then
			Known_Aliases = remove(Known_Aliases, lPos)
			Alias_Details = remove(Alias_Details, lPos)
			return DB_OK
		end if
		if equal(dboptions, CONNECTION) or find(CONNECTION, dboptions) then
			return Alias_Details[lPos]
		end if
		return DB_OPEN_FAIL
	else
		-- I don't so disallow disconnect and connection options.
		if equal(dboptions, DISCONNECT) or find(DISCONNECT, dboptions) or
		   equal(dboptions, CONNECTION) or find(CONNECTION, dboptions) then
			return DB_OPEN_FAIL
		end if
	end if

	-- A path is mandatory at this point.	
	if length(path) = 0 then
		return DB_OPEN_FAIL
	end if
	
	-- If the options are in a single string, convert it to a list of key-value pairs.
	if types:all_characters(dboptions) then
		dboptions = text:keyvalues(dboptions)
		for i = 1 to length(dboptions) do
			if types:all_characters(dboptions[i][2]) then
				dboptions[i][2] = convert:to_number(dboptions[i][2])
			end if
		end for
	end if
	
	-- Assume default options for now.
	lOptions = {DB_LOCK_NO, DEF_INIT_TABLES, 0}
	
	-- Extract the supplied values.
	for i = 1 to length(dboptions) do
		switch dboptions[i][1] do
			case LOCK_METHOD then
				lOptions[CONNECT_LOCK] = dboptions[i][2]
				
			case INIT_TABLES then
				lOptions[CONNECT_TABLES] = dboptions[i][2]
				
			case INIT_FREE then
				lOptions[CONNECT_FREE] = dboptions[i][2]
				
			case else				
				return DB_OPEN_FAIL
				
		end switch
	end for
	
	-- Do some validation on the supplied values.
	if lOptions[CONNECT_TABLES] < 1 then
		lOptions[CONNECT_TABLES] = DEF_INIT_TABLES
	end if
	
	if lOptions[CONNECT_FREE] < 1 then
		lOptions[CONNECT_FREE] = math:min({lOptions[CONNECT_TABLES], MAX_INDEX})
	end if
	
	-- Save the alias.
	Known_Aliases = append(Known_Aliases, dbalias)
	Alias_Details = append(Alias_Details, { filesys:canonical_path( filesys:defaultext(path, "edb") ) , lOptions})
	
	return DB_OK
	
end function


--**
-- Makes a new database, which becomes the current one.
--
-- Parameters:
-- - `path`: the file. `.edb` is added if the name has no extension.
-- - `lock_method`: `DB_LOCK_NO`, the default, or `DB_LOCK_EXCLUSIVE` to keep other programs out
-- - `init_tables`: how many tables to make room for. There can be more later.
-- - `init_free`: how many free places in the file to make room for. There can be more later.
--
-- Returns:
-- `DB_OK`, or an error. `DB_EXISTS_ALREADY` means that there is such a file. It is left as it is.
--
-- See Also:
-- [`db_open`], [`db_create_table`]

public function db_create(sequence path, integer lock_method = DB_LOCK_NO, integer init_tables = DEF_INIT_TABLES, integer init_free = DEF_INIT_FREE )
	integer db

	db = find(path, Known_Aliases)
	if db then
		-- Fetch parameters from connection details.
		path = Alias_Details[db][1]
		lock_method = Alias_Details[db][2][CONNECT_LOCK]
		init_tables = Alias_Details[db][2][CONNECT_TABLES]
		init_free = Alias_Details[db][2][CONNECT_FREE]
	else		
		path = filesys:canonical_path( defaultext(path, "edb") )
	
		if init_tables < 1 then
			init_tables = 1
		end if
		
		if init_free < 0 then
			init_free = 0
		end if
	end if


	-- see if it already exists
	db = open(path, "rb")
	if db != -1 then
		-- don't destroy an existing db - let user delete himself
		close(db)
		return DB_EXISTS_ALREADY
	end if

	-- file must exist before "ub" can be used
	db = open(path, "wb")
	if db = -1 then
		return DB_OPEN_FAIL
	end if
	close(db)

	-- get read and write access, "ub"
	db = open(path, "ub")
	if db = -1 then
		return DB_OPEN_FAIL
	end if
	if lock_method = DB_LOCK_SHARED then
		-- shared lock doesn't make sense for create
		lock_method = DB_LOCK_NO
	end if
	if lock_method = DB_LOCK_EXCLUSIVE then
		if not io:lock_file(db, io:LOCK_EXCLUSIVE, {}) then
			return DB_LOCK_FAIL
		end if
	end if
	save_keys()
	current_db = db
	current_lock = lock_method
	current_table_pos = -1
	current_table_name = ""
	db_names = append(db_names, path)
	db_lock_methods = append(db_lock_methods, lock_method)
	db_file_nums = append(db_file_nums, db)

	-- initialize the header
	put1(DB_MAGIC) -- so we know what type of file it is
	put1(DB_MAJOR) -- major version
	put1(DB_MINOR) -- minor version
	-- 3:
	put4(19)  -- pointer to tables
	-- 7:
	put4(0)   -- number of free blocks
	-- 11:
	put4(23 + init_tables * SIZEOF_TABLE_HEADER + 4)   -- pointer to free list
	-- 15: initial table block:
	put4( 8 + init_tables * SIZEOF_TABLE_HEADER)  -- allocated size
	-- 19:
	put4(0)   -- number of tables that currently exist
	-- 23: initial space for tables
	putn(repeat(0, init_tables * SIZEOF_TABLE_HEADER))
	-- initial space for free list
	put4(4+init_free*8)   -- allocated size
	putn(repeat(0, init_free * 8))
	return DB_OK
end function

--**
-- Opens a database, which becomes the current one. It has no current table yet: call
-- [`db_select_table`] next.
--
-- Parameters:
-- - `path`: the file. `.edb` is added if the name has no extension.
-- - `lock_method`: one of the [ways to open a database](#ways-to-open-a-database). The default is
--   `DB_LOCK_NO`.
--
-- Returns:
-- `DB_OK`, or an error: `DB_OPEN_FAIL` if there is no such database, or `DB_LOCK_FAIL` if another
-- program has locked it. Then try again a little later.
--
-- Comments:
-- - If several programs use the database, let all of them use `DB_LOCK_EXCLUSIVE`. Without locks they
--   damage it. Keep it open only as long as you need it.
-- - A database that this program has open already becomes the current one again, as with [`db_select`]. One
--   [`db_close`] closes it. With another `lock_method` than the first time you get `DB_LOCK_FAIL`.
-- - To change a database that was opened only to read stops the program with an error.
--
-- Example:
-- ```
-- include std/os.e
--
-- integer result = db_open("parts", DB_LOCK_EXCLUSIVE)
-- for i = 1 to 10 do
--     if result != DB_LOCK_FAIL then
--         exit
--     end if
--     sleep(1)
--     result = db_open("parts", DB_LOCK_EXCLUSIVE)
-- end for
-- if result != DB_OK then
--     puts(2, "The database cannot be opened\n")
--     abort(1)
-- end if
-- ```
--
-- See Also:
-- [`db_close`], [`db_select`]

public function db_open(sequence path, integer lock_method = DB_LOCK_NO)
	integer db, magic

	db = find(path, Known_Aliases)
	if db then
		-- Fetch parameters from connection details.
		path = Alias_Details[db][1]
		lock_method = Alias_Details[db][2][CONNECT_LOCK]
	else		
		path = filesys:canonical_path( filesys:defaultext(path, "edb") )
	end if

	integer index = eu:find(path, db_names)
	if index then
		-- opened twice, each would know nothing of what the other changes
		ifdef WINDOWS then
			if lock_method = DB_LOCK_SHARED then
				lock_method = DB_LOCK_EXCLUSIVE
			end if
		end ifdef
		if db_lock_methods[index] != lock_method then
			return DB_LOCK_FAIL
		end if
		make_current(index)
		return DB_OK
	end if

	if lock_method = DB_LOCK_NO or
	   lock_method = DB_LOCK_EXCLUSIVE then
		-- get read and write access, "ub"
		db = open(path, "ub")
	else
		-- DB_LOCK_SHARED, DB_LOCK_READ_ONLY
		db = open(path, "rb")
	end if

ifdef WINDOWS then
	if lock_method = DB_LOCK_SHARED then
		lock_method = DB_LOCK_EXCLUSIVE
	end if

end ifdef

	if db = -1 then
		return DB_OPEN_FAIL
	end if
	if lock_method = DB_LOCK_EXCLUSIVE then
		if not io:lock_file(db, io:LOCK_EXCLUSIVE, {}) then
			close(db)
			return DB_LOCK_FAIL
		end if
	elsif lock_method = DB_LOCK_SHARED then
		if not io:lock_file(db, io:LOCK_SHARED, {}) then
			close(db)
			return DB_LOCK_FAIL
		end if
	end if
	magic = getc(db)
	if magic != DB_MAGIC then
		close(db)
		return DB_OPEN_FAIL
	end if
	save_keys()
	current_db = db 
	current_table_pos = -1
	current_table_name = ""
	current_lock = lock_method
	db_names = append(db_names, path)
	db_lock_methods = append(db_lock_methods, lock_method)
	db_file_nums = append(db_file_nums, db)
	return DB_OK
end function

--**
-- Makes another open database the current one.
--
-- Parameters:
-- - `path`: the file, as you gave it to [`db_open`] or [`db_create`]
-- - `lock_method`: if you give this, and the database is not open yet, it is opened
--
-- Returns:
-- `DB_OK`, or `DB_OPEN_FAIL` if the database is not open, or another error of [`db_open`].
--
-- Comments:
-- After this there is no current table. Call [`db_select_table`].

public function db_select(sequence path, integer lock_method = -1)
	integer index

	index = find(path, Known_Aliases)
	if index then
		-- Fetch parameters from connection details.
		path = Alias_Details[index][1]
		lock_method = Alias_Details[index][2][CONNECT_LOCK]
	else		
		path = filesys:canonical_path( filesys:defaultext(path, "edb") )
	end if

	index = eu:find(path, db_names)
	if index = 0 then
		if lock_method = -1 then
			return DB_OPEN_FAIL
		end if
		index = db_open(path, lock_method)
		if index != DB_OK then
			return index
		end if
		index = eu:find(path, db_names)
	end if
	make_current(index)
	return DB_OK
end function

-- makes this one of the open databases the current one
procedure make_current(integer index)
	save_keys()
	current_db = db_file_nums[index]
	current_lock = db_lock_methods[index]
	current_table_pos = -1
	current_table_name = ""
	key_pointers = {}
end procedure

--**
-- Tells which database is the current one.
--
-- Returns:
-- A **sequence**, the whole path of its file, or `""` if there is none.

public function db_current ()
	integer index

	index = find (current_db, db_file_nums)
	if index != 0 then
		return db_names [index]
	else
		return ""
	end if
end function

--**
-- Closes the current database and ends its lock. After this there is no current database, also if
-- others are open. If none is open, nothing happens.
--
-- Errors:
-- It is an error if not everything could be written, because the disk is full for example. The
-- database is closed all the same.

public procedure db_close()
	sequence name = db_current()
	if close_database() = 0 then
		crash("the EDS database %s could not be written: the disk may be full", {name})
	end if
end procedure

-- Forget the keys of the tables of this database. They are kept by the place of the table in the
-- file, so this is needed when tables move there.
procedure forget_keys()
	for i = length(cache_index) to 1 by -1 do
		if cache_index[i][1] = current_db then
			cache_index = remove(cache_index, i)
			key_cache = remove(key_cache, i)
		end if
	end for
end procedure

-- close the current database. The result is from written().
function close_database()
	integer index, result = 1

	if current_db = -1 then
		return result
	end if
	-- What waits in memory is written before the lock ends.
	if eu:find(db_lock_methods[eu:find(current_db, db_file_nums)], {DB_LOCK_NO, DB_LOCK_EXCLUSIVE}) then
		result = written(current_db)
	end if
	-- unlock the database
	if current_lock then
		io:unlock_file(current_db, {})
	end if
	close(current_db)
	-- delete info for current_db
	index = eu:find(current_db, db_file_nums)
	db_names = remove(db_names, index)
	db_file_nums = remove(db_file_nums, index)
	db_lock_methods = remove(db_lock_methods, index)
	forget_keys()
	current_table_pos = -1
	current_table_name = ""	
	current_db = -1
	key_pointers = {}
	return result
end function

function table_find(sequence name)
-- find a table, given its name
-- return table pointer
	atom tables
	atom nt
	atom t_header, name_ptr

	if current_db = -1 then
		fatal(NO_DATABASE, "no current database defined", "table_find", {})
		return -1
	end if
	io:seek(current_db, TABLE_HEADERS)
	tables = get4()
	io:seek(current_db, tables)
	nt = get4()
	t_header = tables+4
	for i = 1 to nt do
		io:seek(current_db, t_header)
		name_ptr = get4()
		io:seek(current_db, name_ptr)
		if equal_string(name) > 0 then
			-- found it
			return t_header
		end if
		t_header += SIZEOF_TABLE_HEADER
	end for
	return -1
end function

--****
-- ## Tables

--**
-- Makes a table of the current database the current one.
--
-- Parameters:
-- - `name`: the name of the table. Capitals count.
--
-- Returns:
-- `DB_OK`, or `DB_OPEN_FAIL` if there is no such table.
--
-- Example:
-- ```
-- if db_select_table("prices") != DB_OK then
--     puts(2, "There is no table with prices\n")
-- end if
-- ```

public function db_select_table(sequence name)
-- let table with the given name be the current table
	atom table, nkeys, index
	atom block_ptr, block_size
	integer blocks, k

	if equal(current_table_name, name) and current_table_pos != -1 then
		return DB_OK
	end if
	table = table_find(name)
	if table = -1 then
		return DB_OPEN_FAIL
	end if

	save_keys()

	current_table_pos = table
	current_table_name = name

	k = 0
	if caching_option = 1 then
		k = eu:find({current_db, current_table_pos}, cache_index)
		if k != 0 then
			key_pointers = key_cache[k]
		end if
	end if
	if k = 0 then
		-- read in all the key pointers for the current table
		io:seek(current_db, table+4)
		nkeys = get4()
		blocks = get4()
		index = get4()
		key_pointers = repeat(0, room_for(nkeys, 4))
		k = 1
		for b = 0 to blocks-1 do
			io:seek(current_db, index)
			block_size = get4()
			block_ptr = get4()
			io:seek(current_db, block_ptr)
			if k + block_size - 1 > nkeys then
				damaged()
			end if
			for j = 1 to block_size do
				key_pointers[k] = get4()
				k += 1
			end for
			index += 8
		end for
	end if
	return DB_OK
end function

--**
-- Tells which table is the current one.
--
-- Returns:
-- A **sequence**, its name, or `""` if there is none.

public function db_current_table()
	return current_table_name
end function

--**
-- Makes a new table in the current database. It becomes the current table.
--
-- Parameters:
-- - `name`: the name of the table
-- - `init_records`: how many records to make room for. There can be more later.
--
-- Returns:
-- `DB_OK`, or an error: `DB_EXISTS_ALREADY`, or `DB_BAD_NAME` if the name is not a text.

public function db_create_table(sequence name, integer init_records = DEF_INIT_RECORDS)
	atom name_ptr, nt, tables, newtables, table, records_ptr
	atom size, newsize, index_ptr
	sequence remaining
	integer init_index

	if not types:cstring(name) then
		return DB_BAD_NAME
	end if
	
	table = table_find(name)
	if table != -1 then
		return DB_EXISTS_ALREADY
	end if

	if init_records < MAX_INDEX then
		init_records = MAX_INDEX
	end if
	init_index = MAX_INDEX
	
	-- increment number of tables
	io:seek(current_db, TABLE_HEADERS)
	tables = get4()
	io:seek(current_db, tables-4)
	size = get4()
	nt = get4()+1
	if nt*SIZEOF_TABLE_HEADER + 8 > size then
		-- enlarge the block of table headers
		size = room_for(size, 1)
		newsize = floor(size + size / 2)
		newtables = db_allocate(newsize)
		put4(nt)
		-- copy all table headers to the new block
		io:seek(current_db, tables+4)
		remaining = io:get_bytes(current_db, (nt-1)*SIZEOF_TABLE_HEADER)
		io:seek(current_db, newtables+4)
		putn(remaining)
		-- fill the rest
		putn(repeat(0, newsize - 4 - (nt-1)*SIZEOF_TABLE_HEADER))
		db_free(tables)
		io:seek(current_db, TABLE_HEADERS)
		put4(newtables)
		tables = newtables
		forget_keys()
		current_table_pos = -1 -- the new table is selected below
	else
		io:seek(current_db, tables)
		put4(nt)
	end if

	-- allocate initial space for 1st block of record pointers
	records_ptr = db_allocate(init_records * 4)
	putn(repeat(0, init_records * 4))

	-- allocate initial space for the index
	index_ptr = db_allocate(init_index * 8)
	put4(0)  -- 0 records
	put4(records_ptr) -- point to 1st block
	putn(repeat(0, (init_index-1) * 8))

	-- store new table
	sequence stored_name = seqops:text_to_bytes(name)
	name_ptr = db_allocate(length(stored_name)+1)
	putn(stored_name & 0)

	io:seek(current_db, tables+4+(nt-1)*SIZEOF_TABLE_HEADER)
	put4(name_ptr)
	put4(0)  -- start with 0 records total
	put4(1)  -- start with 1 block of records in index
	put4(index_ptr)
	if db_select_table(name) then
	end if
	return DB_OK
end function

--**
-- Deletes a table with all its records.
--
-- Parameters:
-- - `name`: the name of the table. If there is none with that name, nothing happens.
--
-- Comments:
-- If it was the current table, there is no current table after this.

public procedure db_delete_table(sequence name)
-- delete an existing table and all of its records
	atom table, tables, nt, nrecs, records_ptr, blocks
	atom p, data_ptr, index
	sequence remaining

	table = table_find(name)
	if table = -1 then
		return
	end if

	-- free the table name
	io:seek(current_db, table)
	db_free(get4())

	io:seek(current_db, table+4)
	nrecs = get4()
	blocks = get4()
	index = get4()

	-- free all the records
	for b = 0 to blocks-1 do
		io:seek(current_db, index+b*8)
		nrecs = get4()
		records_ptr = get4()
		for r = 0 to nrecs-1 do
			io:seek(current_db, records_ptr + r*4)
			p = get4()
			io:seek(current_db, p)
			data_ptr = get4()
			db_free(data_ptr)
			db_free(p)
		end for
		-- free the block
		db_free(records_ptr)
	end for

	-- free the index
	db_free(index)

	-- get tables & number of tables
	io:seek(current_db, TABLE_HEADERS)
	tables = get4()
	io:seek(current_db, tables)
	nt = get4()

	-- shift later tables up
	io:seek(current_db, table+SIZEOF_TABLE_HEADER)
	remaining = io:get_bytes(current_db,
						  tables+4+nt*SIZEOF_TABLE_HEADER-
						  (table+SIZEOF_TABLE_HEADER))
	io:seek(current_db, table)
	putn(remaining)

	-- decrement number of tables
	nt -= 1
	io:seek(current_db, tables)
	put4(nt)

	forget_keys()
	if table = current_table_pos then
		current_table_pos = -1
		current_table_name = ""
	elsif table < current_table_pos then
		current_table_pos -= SIZEOF_TABLE_HEADER
		io:seek(current_db, current_table_pos)
		data_ptr = get4()
		io:seek(current_db, data_ptr)
		current_table_name = get_string()
	end if
end procedure

--**
-- Deletes all records of a table. The table itself stays.
--
-- Parameters:
-- - `name`: the name of the table. If there is none with that name, nothing happens.
-- - `init_records`: how many records to make room for

public procedure db_clear_table(sequence name, integer init_records = DEF_INIT_RECORDS)
-- delete all of records in the table
	atom table, nrecs, records_ptr, blocks
	atom p, data_ptr, index_ptr
	integer init_index

	table = table_find(name)
	if table = -1 then
		return
	end if

	if init_records < MAX_INDEX then
		init_records = MAX_INDEX
	end if
	init_index = MAX_INDEX

	io:seek(current_db, table + 4)
	nrecs = get4()
	blocks = get4()
	index_ptr = get4()

	-- free all the records
	for b = 0 to blocks-1 do
		io:seek(current_db, index_ptr + b*8)
		nrecs = get4()
		records_ptr = get4()
		for r = 0 to nrecs-1 do
			io:seek(current_db, records_ptr + r*4)
			p = get4()
			io:seek(current_db, p)
			data_ptr = get4()
			db_free(data_ptr)
			db_free(p)
		end for
		-- free the block
		db_free(records_ptr)
	end for

	-- free the index
	db_free(index_ptr)

	-- allocate initial space for 1st block of record pointers
	data_ptr = db_allocate(init_records * 4)
	putn(repeat(0, init_records * 4))

	-- allocate initial space for the index block
	index_ptr = db_allocate(init_index * 8)
	put4(0)  -- 0 records
	put4(data_ptr) -- point to 1st block
	putn(repeat(0, (init_index-1) * 8))

	io:seek(current_db, table + 4)
	put4(0)  -- start with 0 records total
	put4(1)  -- start with 1 block of records in index
	put4(index_ptr)

	-- Clear cache and RAM pointers
	forget_keys()
	if table = current_table_pos then
		key_pointers = {}
	end if

end procedure

--**
-- Gives a table of the current database another name.
--
-- Parameters:
-- - `name`: the name that it has
-- - `new_name`: the new name
--
-- Errors:
-- Nothing changes if there is no such table, if there is one with the new name already, or if the new name
-- is not a text:
-- [`db_get_errors`] tells.

public procedure db_rename_table(sequence name, sequence new_name)
-- rename an existing table - written by Jordah Ferguson
	atom table, table_ptr

	table = table_find(name)
	if table = -1 then
		fatal(NO_TABLE, "source table doesn't exist", "db_rename_table", {name, new_name})
		return
	end if

	if not types:cstring(new_name) then
		fatal(BAD_TABLE_NAME, "target table name is not a text", "db_rename_table", {name, new_name})
		return
	end if

	if table_find(new_name) != -1 then
		fatal(DUP_TABLE, "target table name already exists", "db_rename_table", {name, new_name})
		return
	end if

	io:seek(current_db, table)
	db_free(get4())

	sequence stored_name = seqops:text_to_bytes(new_name)
	table_ptr = db_allocate(length(stored_name)+1)
	putn(stored_name & 0)

	io:seek(current_db, table)
	put4(table_ptr)
	if equal(current_table_name, name) then
		current_table_name = new_name
	end if
end procedure

--**
-- Lists the tables of the current database.
--
-- Returns:
-- A **sequence** with their names.
--
-- Example:
-- ```
-- for name in db_table_list() do
--     printf(1, "%s: %d records\n", {name, db_table_size(name)})
-- end for
-- ```

public function db_table_list()
	sequence table_names
	atom tables, nt, name

	if current_db = -1 then
		fatal(NO_DATABASE, "no current database defined", "db_table_list", {})
		return {}
	end if
	io:seek(current_db, TABLE_HEADERS)
	tables = get4()
	io:seek(current_db, tables)
	nt = room_for(get4(), SIZEOF_TABLE_HEADER)
	table_names = repeat(0, nt)
	for i = 0 to nt-1 do
		io:seek(current_db, tables + 4 + i*SIZEOF_TABLE_HEADER)
		name = get4()
		io:seek(current_db, name)
		table_names[i+1] = get_string()
	end for
	return table_names
end function

function key_value(atom ptr)
-- return the value of a key,
-- given a pointer to the key in the database
	io:seek(current_db, ptr+4) -- skip ptr to data
	return decompress(0)
end function

--****
-- ## Records
--
-- All these routines have a last parameter, `table_name`. If you give it, that table becomes the
-- current one first.

--**
-- Finds a record by its key.
--
-- Parameters:
-- - `key`: the key
--
-- Returns:
-- An **integer**:
--
-- - above 0: the number of the record
-- - below 0: there is no such key. With the sign changed, it is the number that a record with this key
--   would have.
-- - 0: an error, such as no current table
--
-- Comments:
-- This is fast in a large table too. With it you can also find all keys in a range.
--
-- Example:
-- ```
-- include std/math.e
--
-- -- all names that start with M
-- integer first = db_find_key("M"), after = db_find_key("N")
-- for i = abs(first) to abs(after) - 1 do
--     puts(1, db_record_key(i) & "\n")
-- end for
-- ```
--
-- See Also:
-- [`db_fetch_record`], [`db_record_data`]

public function db_find_key(object key, object table_name=current_table_name)
	integer lo, hi, mid, c  -- works up to 1.07 billion records

	if not equal(table_name, current_table_name) then
		if db_select_table(table_name) != DB_OK then
			fatal(NO_TABLE, "invalid table name given", "db_find_key", {key, table_name})
			return 0
		end if
	end if

	if current_table_pos = -1 then
		fatal(NO_TABLE, "no table selected", "db_find_key", {key, table_name})
		return 0
	end if

	lo = 1
	hi = length(key_pointers)
	mid = 1
	c = 0
	while lo <= hi do
		mid = floor((lo + hi) / 2)
		c = eu:compare(key, key_value(key_pointers[mid]))
		if c < 0 then
			hi = mid - 1
		elsif c > 0 then
			lo = mid + 1
		else
			return mid
		end if
	end while
	-- return the position it would have, if inserted now
	if c > 0 then
		mid += 1
	end if
	return -mid
end function

--**
-- Adds a record.
--
-- Parameters:
-- - `key`: the key, a number or a sequence
-- - `data`: what to keep under it, a number or a sequence
--
-- Returns:
-- `DB_OK`, or an error: `DB_EXISTS_ALREADY` if the table has the key already, or `DB_FATAL_FAIL` if
-- there is no such table.
--
-- Example:
-- ```
-- if db_insert("saw", {25.95, "red"}) = DB_EXISTS_ALREADY then
--     db_replace_data(db_find_key("saw"), {25.95, "red"})
-- end if
-- ```
--
-- See Also:
-- [`db_replace_data`]

public function db_insert(object key, object data, object table_name=current_table_name)
	sequence key_string, data_string, last_part, remaining
	atom key_ptr, data_ptr, records_ptr, nrecs, current_block, size, new_size
	atom key_location, new_block, index_ptr, new_index_ptr, total_recs
	integer r, blocks, new_recs, n

	key_location = db_find_key(key, table_name) -- Let it set the current table if necessary
	
	if key_location > 0 then
		-- key is already in the table
		return DB_EXISTS_ALREADY
	elsif key_location = 0 then
		return DB_FATAL_FAIL -- there is no such table: db_find_key() has recorded it
	end if
	key_location = -key_location

	data_string = compress(data)
	key_string  = compress(key)

	data_ptr = db_allocate(length(data_string))
	putn(data_string)

	key_ptr = db_allocate(4+length(key_string))
	put4(data_ptr)
	putn(key_string)

	-- increment number of records in whole table

	io:seek(current_db, current_table_pos+4)
	total_recs = get4()+1
	blocks = get4()
	io:seek(current_db, current_table_pos+4)
	put4(total_recs)

	n = length(key_pointers)
	if key_location >= floor(n/2) then
		-- add space at end
		key_pointers = append(key_pointers, 0)
		-- shift up
		key_pointers[key_location+1..n+1] = key_pointers[key_location..n]
	else
		-- add space at beginning
		key_pointers = prepend(key_pointers, 0)
		-- shift down
		key_pointers[1..key_location-1] = key_pointers[2..key_location]
	end if
	key_pointers[key_location] = key_ptr

	io:seek(current_db, current_table_pos+12) -- get after put - seek is necessary
	index_ptr = get4()

	io:seek(current_db, index_ptr)
	r = 0
	while TRUE do
		nrecs = get4()
		records_ptr = get4()
		r += nrecs
		if r + 1 >= key_location then
			exit
		end if
	end while
	if r >= length(key_pointers) then -- which has the new one already
		damaged()
	end if

	current_block = io:where(current_db)-8

	key_location -= (r-nrecs)

	io:seek(current_db, records_ptr+4*(key_location-1))
	for i = key_location to nrecs+1 do
		put4(key_pointers[i+r-nrecs])
	end for

	-- increment number of records in this block
	io:seek(current_db, current_block)
	nrecs += 1
	put4(nrecs)

	-- check allocated size for this block
	io:seek(current_db, records_ptr - 4)
	size = get4() - 4
	if nrecs*4 > size-4 then
		-- This block is now full - split it into 2 pieces.
		-- Magic formula: On average we'd like to have N blocks with
		-- N records in each block and space for 2N records,
		-- with N-squared total records in the table. We should also
		-- avoid allocating extremely small blocks, and we should
		-- anticipate some future growth of the database.

		new_size = 8 * (20 + floor(sqrt(1.5 * total_recs)))

		new_recs = floor(new_size/8)
		if new_recs > floor(nrecs/2) then
			new_recs = floor(nrecs/2)
		end if

		-- copy last portion to the new block
		io:seek(current_db, records_ptr + (nrecs-new_recs)*4)
		last_part = io:get_bytes(current_db, new_recs*4)
		new_block = db_allocate(new_size)
		putn(last_part)
		-- fill the rest
		putn(repeat(0, new_size-length(last_part)))

		-- change nrecs for this block in index
		io:seek(current_db, current_block)
		put4(nrecs-new_recs)

		-- insert new block into index after current block
		io:seek(current_db, current_block+8)
		remaining = io:get_bytes(current_db, index_ptr+blocks*8-(current_block+8))
		io:seek(current_db, current_block+8)
		put4(new_recs)
		put4(new_block)
		putn(remaining)
		io:seek(current_db, current_table_pos+8)
		blocks += 1
		put4(blocks)
		-- enlarge index if full
		io:seek(current_db, index_ptr-4)
		size = get4() - 4
		if blocks*8 > size-8 then
			-- grow the index
			remaining = io:get_bytes(current_db, blocks*8)
			size = room_for(size, 1)
			new_size = floor(size + size/2)
			new_index_ptr = db_allocate(new_size)
			putn(remaining)
			putn(repeat(0, new_size-blocks*8))
			db_free(index_ptr)
			io:seek(current_db, current_table_pos+12)
			put4(new_index_ptr)
		end if
	end if
	return DB_OK
end function

--**
-- Deletes a record. The ones after it get a number that is one less.
--
-- Parameters:
-- - `key_location`: the number of the record. If there is none, nothing happens, and
--   [`db_get_errors`] tells.
--
-- Example:
-- ```
-- integer n = db_find_key("saw")
-- if n > 0 then
--     db_delete_record(n)
-- end if
-- ```

public procedure db_delete_record(integer key_location, object table_name=current_table_name)
	atom key_ptr, nrecs, records_ptr, data_ptr, index_ptr, current_block
	integer r, blocks, n
	sequence remaining

	if not equal(table_name, current_table_name) then
		if db_select_table(table_name) != DB_OK then
			fatal(NO_TABLE, "invalid table name given", "db_delete_record", {key_location, table_name})
			return
		end if
	end if

	if current_table_pos = -1 then
		fatal(NO_TABLE, "no table selected", "db_delete_record", {key_location, table_name})
		return
	end if
	if key_location < 1 or key_location > length(key_pointers) then
		fatal(BAD_RECNO, "bad record number", "db_delete_record", {key_location, table_name})
		return
	end if
	key_ptr = key_pointers[key_location]
	if current_db = -1 then
		fatal(NO_DATABASE, "no current database defined", "db_delete_record", {})
		return
	end if
	io:seek(current_db, key_ptr)
	data_ptr = get4()
	db_free(key_ptr)
	db_free(data_ptr)

	n = length(key_pointers)
	if key_location >= floor(n/2) then
		-- shift down
		key_pointers[key_location..n-1] = key_pointers[key_location+1..n]
		key_pointers = key_pointers[1..n-1]
	else
		-- shift up
		key_pointers[2..key_location] = key_pointers[1..key_location-1]
		key_pointers = key_pointers[2..n]
	end if

	-- decrement number of records in whole table
	io:seek(current_db, current_table_pos+4)
	nrecs = get4()-1
	blocks = get4()
	io:seek(current_db, current_table_pos+4)
	put4(nrecs)

	io:seek(current_db, current_table_pos+12)
	index_ptr = get4()

	io:seek(current_db, index_ptr)
	r = 0
	while TRUE do
		nrecs = get4()
		records_ptr = get4()
		r += nrecs
		if r >= key_location then
			exit
		end if
	end while

	r -= nrecs
	current_block = io:where(current_db)-8
	nrecs -= 1

	if nrecs = 0 and blocks > 1 then
		-- delete this block from the index (unless it's the very last block)
		remaining = io:get_bytes(current_db, index_ptr+blocks*8-(current_block+8))
		io:seek(current_db, current_block)
		putn(remaining)
		io:seek(current_db, current_table_pos+8)
		put4(blocks-1)
		db_free(records_ptr)
	else
		key_location -= r
		-- decrement the record count in the index
		io:seek(current_db, current_block)
		put4(nrecs)
		-- delete one record
		io:seek(current_db, records_ptr+4*(key_location-1))
		for i = key_location to nrecs do
			put4(key_pointers[i+r])
		end for
	end if
end procedure

--**
-- Puts other data in a record. Its key stays.
--
-- Parameters:
-- - `key_location`: the number of the record. If there is none, nothing happens, and
--   [`db_get_errors`] tells.
-- - `data`: the new data
--
-- See Also:
-- [`db_insert`], [`db_find_key`]

public procedure db_replace_data(integer key_location, object data, object table_name=current_table_name)
	if not equal(table_name, current_table_name) then
		if db_select_table(table_name) != DB_OK then
			fatal(NO_TABLE, "invalid table name given", "db_replace_data", {key_location, data, table_name})
			return
		end if
	end if

	if current_table_pos = -1 then
		fatal(NO_TABLE, "no table selected", "db_replace_data", {key_location, data, table_name})
		return
	end if
	if key_location < 1 or key_location > length(key_pointers) then
		fatal(BAD_RECNO, "bad record number", "db_replace_data", {key_location, data, table_name})
		return
	end if
	db_replace_recid(key_pointers[key_location], data)
end procedure

--**
-- Counts the records of a table.
--
-- Returns:
-- An **integer**, or -1 if there is no such table or no current one.

public function db_table_size(object table_name=current_table_name)
	if not equal(table_name, current_table_name) then
		if db_select_table(table_name) != DB_OK then
			fatal(NO_TABLE, "invalid table name given", "db_table_size", {table_name})
			return -1
		end if
	end if

	if current_table_pos = -1 then
		fatal(NO_TABLE, "no table selected", "db_table_size", {table_name})
		return -1
	end if
	return length(key_pointers)
end function

--**
-- Returns the data of a record.
--
-- Parameters:
-- - `key_location`: the number of the record, such as from [`db_find_key`]
--
-- Returns:
-- The **data**. After an error, such as a record that does not exist, it is -1, and
-- [`db_get_errors`] tells more.

public function db_record_data(integer key_location, object table_name=current_table_name)
	atom data_ptr
	object data_value

	if not equal(table_name, current_table_name) then
		if db_select_table(table_name) != DB_OK then
			fatal(NO_TABLE, "invalid table name given", "db_record_data", {key_location, table_name})
			return -1
		end if
	end if

	if current_table_pos = -1 then
		fatal(NO_TABLE, "no table selected", "db_record_data", {key_location, table_name})
		return -1
	end if
	if key_location < 1 or key_location > length(key_pointers) then
		fatal(BAD_RECNO, "bad record number", "db_record_data", {key_location, table_name})
		return -1
	end if

	if current_db = -1 then
		fatal(NO_DATABASE, "no current database defined", "db_record_data", {})
		return -1
	end if
	io:seek(current_db, key_pointers[key_location])
	data_ptr = get4()
	io:seek(current_db, data_ptr)
	data_value = decompress(0)

	return data_value
end function

--**
-- Returns the data of the record with a key.
--
-- Parameters:
-- - `key`: the key
--
-- Returns:
-- The **data**. If there is no such key, it is the number below 0 that [`db_find_key`] gives, and after
-- an error 0.
--
-- Comments:
-- Use this only if your data is always a sequence. Otherwise you cannot tell the data from such a
-- number: use [`db_find_key`] and [`db_record_data`].
--
-- Example:
-- ```
-- object saw = db_fetch_record("saw")
-- if sequence(saw) then
--     printf(1, "It costs %.2f\n", saw[1])
-- end if
-- ```

public function db_fetch_record(object key, object table_name=current_table_name)
	integer pos
	
	pos = db_find_key(key, table_name)
	if pos > 0 then
		return db_record_data(pos, table_name)
	else
		return pos
	end if
end function

--**
-- Returns the key of a record.
--
-- Parameters:
-- - `key_location`: the number of the record
--
-- Returns:
-- The **key**. After an error, such as a record that does not exist, it is -1, and
-- [`db_get_errors`] tells more.
--
-- Example:
-- ```
-- for i = 1 to db_table_size() do
--     printf(1, "%s costs %.2f\n", {db_record_key(i), db_record_data(i)[1]})
-- end for
-- ```

public function db_record_key(integer key_location, object table_name=current_table_name)
	if not equal(table_name, current_table_name) then
		if db_select_table(table_name) != DB_OK then
			fatal(NO_TABLE, "invalid table name given", "db_record_key", {key_location, table_name})
			return -1
		end if
	end if

	if current_table_pos = -1 then
		fatal(NO_TABLE, "no table selected", "db_record_key", {key_location, table_name})
		return -1
	end if
	if key_location < 1 or key_location > length(key_pointers) then
		fatal(BAD_RECNO, "bad record number", "db_record_key", {key_location, table_name})
		return -1
	end if
	return key_value(key_pointers[key_location])
end function

--****
-- ## Size and speed

--**
-- Makes the file of the current database smaller. Records that were deleted leave free places in it.
-- They are used again for new records, but the file does not shrink by itself.
--
-- Returns:
-- `DB_OK`, or an error, and then the database is as it was.
--
-- Comments:
-- - The records are copied to a new file, which takes the place of the old one. So the disk needs room
--   for both.
-- - The old file is kept in the system's folder for temporary files. Delete it there if you do not
--   want it.
-- - After this there is no current table, and the numbers of [`db_get_recid`] are no longer good. The
--   database is open without a lock.

public function db_compress()
	integer index
	sequence path, new_path, backup

	if current_db = -1 then
		fatal(NO_DATABASE, "no current database", "db_compress", {})
		return -1
	end if

	index = eu:find(current_db, db_file_nums)
	path = text:trim(db_names[index])
	db_close()

	-- the new database gets another name until all of it is there
	new_path = filesys:temp_file()
	index = db_create(new_path, DB_LOCK_NO)
	if index != DB_OK then
		return index
	end if
	integer ok = written(current_db) -- a failure to write is no error now
	index = db_open(path, DB_LOCK_NO)
	if index = DB_OK then
		index = copy_database(path, new_path)
		if db_select(path) = DB_OK then
			ok = close_database()
		end if
	end if
	if db_select(new_path) = DB_OK and close_database() != 1 then
		index = DB_FATAL_FAIL
	end if
	if index = DB_OK then
		backup = filesys:temp_file()
		if not filesys:move_file(path, backup) then
			index = DB_OPEN_FAIL
		elsif not filesys:move_file(new_path, path) then
			ok = filesys:move_file(backup, path)
			index = DB_OPEN_FAIL
		end if
	end if
	if index != DB_OK then
		ok = filesys:delete_file(new_path)
		return index
	end if
	return db_open(path, DB_LOCK_NO)
end function

-- The part of db_compress() that copies the records. Both databases are open.
function copy_database(sequence path, sequence new_path)
	integer index, chunk_size, nrecs, r
	sequence table_list, record, chunk

	index = db_select(path)
	table_list = db_table_list()

	for i = 1 to length(table_list) do
		index = db_select(new_path)
		index = db_create_table(table_list[i])

		index = db_select(path)
		index = db_select_table(table_list[i])

		nrecs = db_table_size()
		r = 1
		while r <= nrecs do
			chunk_size = nrecs - r + 1
			if chunk_size > 20 then
				chunk_size = 20  -- copy up to 20 records at a time
			end if
			-- read a bunch of records
			chunk = {}
			for j = 1 to chunk_size do
				record = {db_record_key(r), db_record_data(r)}
				r += 1
				chunk = append(chunk, record)
			end for
			-- switch to new table
			index = db_select(new_path)
			index = db_select_table(table_list[i])
			-- insert a bunch of records
			for j = 1 to chunk_size do
				if db_insert(chunk[j][1], chunk[j][2]) != DB_OK then
					fatal(INSERT_FAILED, "couldn't insert into new database", "db_compress", {})
					return DB_FATAL_FAIL
				end if
			end for
			-- switch back to old table
			index = db_select(path)
			index = db_select_table(table_list[i])
		end while
	end for
	return DB_OK
end function

--**
-- Forgets the places of the records that are kept in memory. That only saves memory: they are read
-- from the file again when they are needed.

public procedure db_cache_clear()
	cache_index = {}
	key_cache = {}
end procedure

--**
-- Tells whether to keep the places of the records of other tables in memory. That makes
-- [`db_select_table`] faster for a table that was the current one before.
--
-- Parameters:
-- - `new_setting`: 1, as it is at first, or 0
--
-- Returns:
-- An **integer**, the setting until now.

public function db_set_caching(atom new_setting)
	integer lOldVal

	lOldVal = caching_option
	caching_option = (new_setting != 0)

	if caching_option = 0 then
		-- Wipe existing cache data.
		db_cache_clear()
	end if
	return lOldVal
end function

--****
-- ## Places of records

--**
-- Puts other data in a record.
--
-- Parameters:
-- - `recid`: from [`db_get_recid`]. It is not checked: a wrong number damages the database.
-- - `data`: the new data

public procedure db_replace_recid(integer recid, object data)
	atom old_size, new_size, data_ptr
	sequence data_string

	seek(current_db, recid)
	data_ptr = get4()
	seek(current_db, data_ptr-4)
	old_size = get4()-4
	data_string = compress(data)
	new_size = length(data_string)
	if new_size <= old_size and
	   new_size >= old_size - 16 then
		-- keep the same data block
		seek(current_db, data_ptr)
	else
		-- free the old block
		db_free(data_ptr)
		-- get a new data block
		data_ptr = db_allocate(new_size + 8)
		seek(current_db, recid)
		put4(data_ptr)
		seek(current_db, data_ptr)
		
		-- if the data comes from the end of the file, we need to 
		-- make sure it gets filled
		data_string &= repeat( 0, 8 )
		
	end if
	putn(data_string)
end procedure

--**
-- Returns the key and the data of a record.
--
-- Parameters:
-- - `recid`: from [`db_get_recid`]. It is not checked: a wrong number gives nonsense or an error.
--
-- Returns:
-- A **sequence**, `{key, data}`.

public function db_record_recid(integer recid)
	atom data_ptr
	object data_value
	object key_value

	seek(current_db, recid)
	data_ptr = get4()
	key_value = decompress(0)
	seek(current_db, data_ptr)
	data_value = decompress(0)

	return {key_value, data_value}
end function

--**
-- Finds the place of a record in the file, its **recid**. It is a quick way to come back to the same
-- record: it needs no search and no current table.
--
-- Parameters:
-- - `key`: the key
--
-- Returns:
-- An **integer**: the recid, -1 if there is no such key, or 0 after an error.
--
-- Comments:
-- A recid is good until the record is deleted, or [`db_compress`] is called.
--
-- Example:
-- ```
-- integer id = db_get_recid("saw")
-- if id > 0 then
--     sequence saw = db_record_recid(id)     -- the key and the data
--     saw[2][1] *= 1.1
--     db_replace_recid(id, saw[2])
-- end if
-- ```

public function db_get_recid(object key, object table_name=current_table_name)
	integer lo, hi, mid, c  -- works up to 1.07 billion records

	if not equal(table_name, current_table_name) then
		if db_select_table(table_name) != DB_OK then
			fatal(NO_TABLE, "invalid table name given", "db_get_recid", {key, table_name})
			return 0
		end if
	end if

	if current_table_pos = -1 then
		fatal(NO_TABLE, "no table selected", "db_get_recid", {key, table_name})
		return 0
	end if
	lo = 1
	hi = length(key_pointers)
	mid = 1
	c = 0
	while lo <= hi do
		mid = floor((lo + hi) / 2)
		c = eu:compare(key, key_value(key_pointers[mid]))
		if c < 0 then
			hi = mid - 1
		elsif c > 0 then
			lo = mid + 1
		else
			return key_pointers[mid]
		end if
	end while
	return -1
end function

