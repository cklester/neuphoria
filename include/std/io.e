--****
-- # Reading and writing
namespace io

include std/error.e
include std/machine.e
include std/text.e
include std/search.e
include std/seqops.e
include std/types.e
include std/written.e

constant M_SEEK  = 19,
		 M_WHERE = 20,
		 M_FLUSH = 60,
		 M_LOCK_FILE = 61,
		 M_UNLOCK_FILE = 62

--****
-- ## Constants

--**
-- What comes in: the keyboard, or what is sent to the program with `<` or `|`.

public constant STDIN = 0

--**
-- What goes out: the screen, or where the output is sent with `>` or `|`.

public constant STDOUT = 1

--**
-- For messages about errors. It is the screen, also if the output is sent elsewhere.

public constant STDERR = 2

--**
-- The same as [`STDOUT`].

public constant SCREEN = 1

--**
-- What [`getc`] and [`gets`] return when there is nothing left to read: -1.

public constant EOF = (-1)

--****
-- ## Bit by bit

--****
-- Built-in: procedure ?
-- Writes a value of any kind to the screen, as it is written in a program, and a line end. It is
-- the quickest way to look at something. It has no parentheses.
--
-- A sequence with sequences in it goes over several lines. [`print`] writes it on one.
--
-- Example:
-- ```
-- ? {1, 2} + {3, 4}      -- {4, 6}
-- ? "a\tb"               -- "a\tb"
-- ```
--
-- See Also:
-- [`print`], [`pretty_print`]

--****
-- Built-in: procedure print(integer fn, object x)
-- Writes a value of any kind, as it is written in a program. To write a text as it is, use
-- [`puts`].
--
-- Parameters:
-- - `fn`: the number of the file. 1 is the screen
-- - `x`: the value
--
-- Numbers have ten digits at most. There is no line end after it.
--
-- Example:
-- ```
-- print(1, {65, "ABC", 2 / 3})      -- writes {65,"ABC",0.6666666667}
-- puts(1, "\n")
-- puts(1, "ABC\n")                  -- writes ABC
-- ```
--
-- See Also:
-- [`?`], [`puts`], [`printf`], [`sprint`]

--****
-- Built-in: procedure printf(integer fn, sequence format, object values)
-- Writes a text with values in it.
--
-- Parameters:
-- - `fn`: the number of the file. 1 is the screen
-- - `format`: the text, with a code where each value goes
-- - `values`: a sequence of the values. If there is only one and it is an atom, the braces can be
--   left out
--
-- | Code | How the value is written |
-- | --- | --- |
-- | `%d` | A whole number. What is after the decimal point is left out |
-- | `%s` | A text, or one character |
-- | `%v` | A value of any kind: a text as it is, and the rest as [`print`] does |
-- | `%f` | A number with six digits after the decimal point |
-- | `%e` | A number with a power of ten |
-- | `%g` | A number, in the shortest way |
-- | `%x`, `%o` | A whole number in hexadecimal or octal |
-- | `%%` | A `%` |
--
-- Between the `%` and the letter you can say how wide it is. This does not go with `%v`.
--
-- | Code | What it does |
-- | --- | --- |
-- | `%5d` | At least five characters, with spaces before it |
-- | `%-5d` | The same, with the spaces after it |
-- | `%05d` | The same, with zeros before it |
-- | `%+d` | A `+` before a number that is not below 0 |
-- | `%.2f` | Two digits after the decimal point |
-- | `%.4s` | Four characters at most |
-- | `%8.2f`, `%-10.4s` | Two of them together |
--
-- Errors:
-- The program stops if there are more codes than values, or if a value does not go with its code,
-- such as a sequence of texts with `%s`.
--
-- The braces matter for a text: each code takes one element, so without them `%s` takes the first
-- character.
--
-- Example:
-- ```
-- printf(1, "%s has %d points\n", {"Ann", 12})         -- Ann has 12 points
-- printf(1, "The rate is %.2f%%\n", 7.875)             -- The rate is 7.88%
-- printf(1, "|%-8s|%6.1f|\n", {"abc", 3.14159})        -- |abc     |   3.1|
-- printf(1, "Hello, %s\n", {"Ann"})                    -- Hello, Ann
-- printf(1, "Hello, %s\n", "Ann")                      -- Hello, A
-- printf(1, "It is %v\n", {{1, "two"}})                -- It is {1,"two"}
-- ```
--
-- See Also:
-- [`sprintf`], [`puts`], [`writef`]

--****
-- Built-in: procedure puts(integer fn, object text)
-- Writes a text, or one character, as it is.
--
-- Parameters:
-- - `fn`: the number of the file. 1 is the screen
-- - `text`: the text, or the character. It cannot have sequences in it
--
-- There is no line end after it: write `"\n"` for that. In a file that is open in text mode on
-- Windows, it becomes the two characters that Windows uses.
--
-- On the screen and in text mode the text is written as UTF-8. In binary mode each element is one
-- byte, from 0 to 255.
--
-- Errors:
-- The program stops if the text cannot be written, because the disk is full for example. What you
-- write waits in memory first, so the error can also come from a later [`puts`], [`flush`] or
-- [`close`].
--
-- Example:
-- ```
-- puts(1, "Hello\n")
-- puts(1, 'A')
-- ```
--
-- See Also:
-- [`printf`], [`print`], [`write_file`]

--****
-- Built-in: function getc(integer fn)
-- Reads one character, or one byte from a file that is open in binary mode.
--
-- Parameters:
-- - `fn`: the number of the file. 0 is the keyboard
--
-- Returns:
-- The character, or -1 at the end of the file.
--
-- From the keyboard it gets nothing until the user presses Enter. To read one key, use
-- [`get_key`] or [`wait_key`].
--
-- Example:
-- ```
-- integer fn = open("data.bin", "rb"), c
-- if fn != -1 then
-- 	while c != -1 with entry do
-- 		printf(1, "%d ", c)
-- 	entry
-- 		c = getc(fn)
-- 	end while
-- 	close(fn)
-- end if
-- ```
--
-- See Also:
-- [`gets`], [`get_bytes`]

--****
-- Built-in: function gets(integer fn)
-- Reads one line.
--
-- Parameters:
-- - `fn`: the number of the file. 0 is the keyboard
--
-- Returns:
-- The line, with the `'\n'` at its end, or -1 at the end of the file. The last line has no `'\n'`
-- if the file does not end with one.
--
-- In text mode the file is read as UTF-8. A byte that is not valid there becomes the character
-- with that number. In binary mode each element is one byte.
--
-- To ask the user something, [`prompt_string`] is easier. To read a whole file, [`read_lines`] is.
--
-- Example:
-- ```
-- integer fn = open("names.txt", "r")
-- if fn != -1 then
-- 	object line = gets(fn)
-- 	while sequence(line) do
-- 		puts(1, line)
-- 		line = gets(fn)
-- 	end while
-- 	close(fn)
-- end if
-- ```
--
-- See Also:
-- [`read_lines`], [`process_lines`], [`getc`], [`prompt_string`]

constant CHUNK = 100

--**
-- Reads a number of bytes. Open the file in binary mode for it.
--
-- Parameters:
-- - `fn`: the number of the file
-- - `n`: how many bytes
--
-- Returns:
-- A sequence of the bytes. It is shorter than `n` if the file ends before, and empty at the end.
--
-- Example:
-- ```
-- write_file("data.bin", {1, 2, 3, 4, 5}, BINARY_MODE)
-- integer fn = open("data.bin", "rb")
-- ? get_bytes(fn, 3)      -- {1, 2, 3}
-- ? get_bytes(fn, 3)      -- {4, 5}
-- ? get_bytes(fn, 3)      -- {}
-- close(fn)
-- ```
--
-- See Also:
-- [`getc`], [`read_file`], [`get_integer32`]

public function get_bytes(integer fn, integer n)
	sequence s
	integer c, first, last

	if n = 0 then
		return {}
	elsif n > 0 then
		object some = seqops:read_some(fn, n)
		if sequence(some) then
			return some
		end if
	end if

	-- text, or the keyboard
	c = getc(fn)
	if c = EOF then
		return {}
	end if

	s = repeat(c, n)

	last = 1
	while last < n do
		-- for speed, read a chunk without checking for EOF
		first = last+1
		last  = last+CHUNK
		if last > n then
			last = n
		end if
		for i = first to last do
			s[i] = getc(fn)
		end for
		-- check for EOF after each chunk
		if s[last] = EOF then
			-- trim the EOF's and return
			while s[last] = EOF do
				last -= 1
			end while
			return s[1..last]
		end if
	end while
	return s
end function


atom mem0, mem1, mem2, mem3
mem0 = machine:allocate(4)
mem1 = mem0 + 1
mem2 = mem0 + 2
mem3 = mem0 + 3

--**
-- Reads a number of four bytes, the lowest byte first. Open the file in binary mode for it.
--
-- Parameters:
-- - `fh`: the number of the file
--
-- Returns:
-- A number from 0 to 4,294,967,295, or -1 if the file ends before the fourth byte.
--
-- Example:
-- ```
-- integer fn = open("data.bin", "wb")
-- put_integer32(fn, 100_000)
-- put_integer16(fn, 500)
-- close(fn)
--
-- fn = open("data.bin", "rb")
-- ? get_integer32(fn)      -- 100000
-- ? get_integer16(fn)      -- 500
-- ? get_integer16(fn)      -- -1
-- close(fn)
-- ```
--
-- See Also:
-- [`put_integer32`], [`get_integer16`], [`get_bytes`]

public function get_integer32(integer fh)
-- read the 4 bytes as a single integer value at current position in file
	integer c -- a positive byte integer, 0 or -1
	c = getc(fh)
	poke(mem0, c)
	c = getc(fh)
	poke(mem1, c)
	c = getc(fh)
	poke(mem2, c)
	c = getc(fh)
	if c = -1 then
		return -1
	end if
	poke(mem3, c)
	return peek4u(mem0)
end function

--**
-- Reads a number of two bytes, the lowest byte first. Open the file in binary mode for it.
--
-- Parameters:
-- - `fh`: the number of the file
--
-- Returns:
-- A number from 0 to 65,535, or -1 if the file ends before the second byte.
--
-- See Also:
-- [`put_integer16`], [`get_integer32`]

public function get_integer16(integer fh)
-- read the 2 bytes as a single integer value at current position in file
	integer c -- a positive byte integer from 0 to 255 or -1
	c = getc(fh)
	poke(mem0, c)
	c = getc(fh)
	if c = -1 then
		return -1
	end if
	poke(mem1, c)
	return peek2u(mem0)
end function

--**
-- Writes a number as four bytes, the lowest byte first. Open the file in binary mode for it.
--
-- Parameters:
-- - `fh`: the number of the file
-- - `val`: the number
--
-- See Also:
-- [`get_integer32`], [`put_integer16`]

public procedure put_integer32(integer fh, atom val)
	poke4(mem0, val)
	puts(fh, peek({mem0,4}))
end procedure

--**
-- Writes a number as two bytes, the lowest byte first. Open the file in binary mode for it.
--
-- Parameters:
-- - `fh`: the number of the file
-- - `val`: the number
--
-- See Also:
-- [`get_integer16`], [`put_integer32`]

public procedure put_integer16(integer fh, atom val)
	poke2(mem0, val)
	puts(fh, peek({mem0,2}))
end procedure

--**
-- Reads up to a certain byte, such as the 0 after a text in a binary file.
--
-- Parameters:
-- - `fh`: the number of the file
-- - `delim`: the byte where it stops
--
-- Returns:
-- What is before that byte. If the file ends first, the last element of the result is -1.
--
-- Example:
-- ```
-- write_file("data.bin", "one" & 0 & "two" & 0, BINARY_MODE)
-- integer fn = open("data.bin", "rb")
-- ? get_dstring(fn)      -- "one"
-- ? get_dstring(fn)      -- "two"
-- ? get_dstring(fn)      -- {-1}
-- close(fn)
-- ```
--
-- See Also:
-- [`get_bytes`], [`gets`]

public function get_dstring(integer fh, integer delim = 0)
	sequence s
	integer c
	integer i

	s = repeat(-1, 256)
	i = 0
	while c != delim with entry do
		i += 1
		if i > length(s) then
			s &= repeat(-1, 256)
		end if

		if c = -1 then
			exit
		end if
		s[i] = c
	  entry
		c = getc(fh)
	end while

	return seqops:to_string(s[1..i])
end function

--****
-- ## Files that are open

--
-- Described under lock_file()
--

public enum LOCK_SHARED, LOCK_EXCLUSIVE

--**
-- A type for the number of a file: a whole number, 0 or more.

public type file_number(object f)
	if integer(f) and f >= 0 then
		return 1
	else
		return 0
	end if
end type

--**
-- A type for a position in a file: a number that is -1 or more.

public type file_position(object p)
	if atom(p) and p >= -1 then
		return 1
	else
		return 0
	end if
end type


--**
-- A type for the second parameter of [`lock_file`]: `LOCK_SHARED` or `LOCK_EXCLUSIVE`.

public type lock_type(object t)
	if integer(t) and (t = LOCK_SHARED or t = LOCK_EXCLUSIVE) then
		return 1
	else
		return 0
	end if
end type

--**
-- A type for a part of a file: `{first byte, last byte}`, or `{}` for the whole file.

public type byte_range(object r)
	if atom(r) then
		return 0
	end if
	if length(r) = 0 then
		return 1
	end if
	if length(r) != 2 then
		return 0
	end if
	
	if not (atom(r[1]) and atom(r[2])) then
		return 0
	end if
	
	if r[1] < 0 or r[2] < 0 then
		return 0
	end if
	
	return r[1] <= r[2]

end type

--****
-- Built-in: function open(sequence path, sequence mode, integer cleanup = 0)
-- Opens a file.
--
-- Parameters:
-- - `path`: the file
-- - `mode`: what you want to do with it
-- - `cleanup`: with 1, the file closes by itself when nothing has its number any more
--
-- Returns:
-- The number of the file, for the other routines on this page, or -1 if it cannot be opened.
--
-- | Mode | What it is for |
-- | --- | --- |
-- | `"r"` | Reading. The file must exist |
-- | `"w"` | Writing. A file that exists is made empty |
-- | `"a"` | Adding at the end. The file is made if it does not exist |
-- | `"u"` | Reading and writing. The file must exist |
-- | `"rb"`, `"wb"`, `"ab"`, `"ub"` | The same in binary mode |
--
-- Without a `b` the file is text. It is read and written as UTF-8, and a byte order mark at its
-- start is skipped: see [Text in any language](../language/text.md). On Windows a line end in
-- the file is two characters, `"\r\n"`, and the program only sees `'\n'`. A character 26
-- (Control+Z) is the end of the file there.
--
-- In binary mode each element is a byte, and nothing is changed.
--
-- Errors:
-- The program stops for a mode that is not in the table.
--
-- On Windows some names are not files, in any folder and with any extension: `CON`, `PRN`, `AUX`,
-- `NUL`, and `COM1` or `LPT1` and the like.
--
-- Example:
-- ```
-- integer fn = open("scores.txt", "a")
-- if fn = -1 then
-- 	puts(2, "Cannot open scores.txt\n")
-- 	abort(1)
-- end if
-- puts(fn, "Ann 12\n")
-- close(fn)
-- ```
--
-- See Also:
-- [`close`], [`read_file`], [`read_lines`], [`write_file`]

--****
-- Built-in: procedure close(atom fn)
-- Closes a file, after writing what still waits in memory.
--
-- Parameters:
-- - `fn`: the number of the file
--
-- Errors:
-- The program stops if what waits cannot be written, because the disk is full for example. The
-- file is closed all the same.
--
-- Files that are still open at the end of the program are closed then, but without an error if
-- something goes wrong.
--
-- See Also:
-- [`open`], [`flush`]

--**
-- Goes to a position in a file. What you read or write next is there.
--
-- Parameters:
-- - `fn`: the number of the file
-- - `pos`: the position: 0 is the first byte, and -1 is the end
--
-- Returns:
-- 0 if it worked, or 1.
--
-- It counts bytes, so open the file in binary mode for it. In text mode a character can be more
-- than one byte. Between reading and writing in the same file, call it even if the position stays
-- the same.
--
-- You can go past the end. If you write there, the bytes between have no certain value.
--
-- Example:
-- ```
-- write_file("data.bin", "abcdef", BINARY_MODE)
-- integer fn = open("data.bin", "rb")
-- ? seek(fn, 2)           -- 0
-- ? get_bytes(fn, 2)      -- "cd"
-- ? where(fn)             -- 4
-- close(fn)
-- ```
--
-- See Also:
-- [`where`]

public function seek(file_number fn, file_position pos)
	return machine_func(M_SEEK, {fn, pos})
end function

--**
-- Gives the position in a file where the next byte is read or written. The first one is 0.
--
-- Parameters:
-- - `fn`: the number of the file
--
-- See Also:
-- [`seek`], [`file_length`]

public function where(file_number fn)
	return machine_func(M_WHERE, fn)
end function

--**
-- Writes what still waits in memory to the file.
--
-- Parameters:
-- - `fn`: the number of the file
--
-- What you write is collected in memory, because that is faster. [`close`] and the end of the
-- program write it. Use `flush` if another program has to see it before, or to be sure that it is
-- in the file if yours stops with an error.
--
-- Example:
-- ```
-- integer log = open("log.txt", "a")
-- puts(log, "started\n")
-- flush(log)
-- ```
--
-- See Also:
-- [`close`]

public procedure flush(file_number fn)
	machine_proc(M_FLUSH, fn)
end procedure

--**
-- Keeps other programs from using a file, for as long as yours is busy with it.
--
-- Parameters:
-- - `fn`: the number of the file
-- - `t`: `LOCK_SHARED` if you are going to read: others can read too, but not write.
--   `LOCK_EXCLUSIVE` if you are going to write: others can do neither
-- - `r`: `{first byte, last byte}`, for a part of the file. This is for Windows only. Without it, it
--   is the whole file
--
-- Returns:
-- 1 if it worked. It is 0 if another program has a lock that does not go with yours. It does not
-- wait, so try again after a while.
--
-- On Linux and macOS it only works between programs that all use it. A program that does not ask
-- for a lock can read and write as before.
--
-- Example:
-- ```
-- include std/os.e
--
-- integer fn = open("visitors.txt", "a")
-- integer tries = 0
-- while not lock_file(fn, LOCK_EXCLUSIVE) do
-- 	tries += 1
-- 	if tries > 20 then
-- 		puts(2, "The file stays busy.\n")
-- 		abort(1)
-- 	end if
-- 	sleep(0.5)
-- end while
-- puts(fn, "one more\n")
-- flush(fn)
-- unlock_file(fn)
-- close(fn)
-- ```
--
-- See Also:
-- [`unlock_file`]

public function lock_file(file_number fn, lock_type t, byte_range r={})
	return machine_func(M_LOCK_FILE, {fn, t, r})
end function

--**
-- Ends the lock of [`lock_file`]. Do it as soon as you can. It also ends when the file is closed.
--
-- Parameters:
-- - `fn`: the number of the file
-- - `r`: the same part as you gave to [`lock_file`]

public procedure unlock_file(file_number fn, byte_range r={})
-- The byte range can be {} if you want to unlock the whole file.
	machine_proc(M_UNLOCK_FILE, {fn, r})
end procedure

--****
-- ## Whole files

--**
-- Reads a whole text file, as a sequence of lines.
--
-- Parameters:
-- - `file`: the file, or the number of one that is open. With `""` it reads from the keyboard
--
-- Returns:
-- The lines, without line ends, or -1 if the file cannot be opened.
--
-- Example:
-- ```
-- write_lines("names.txt", {"Ann", "Bob"})
-- ? read_lines("names.txt")        -- {"Ann", "Bob"}
-- ? read_lines("nothing.txt")      -- -1
-- ```
--
-- See Also:
-- [`write_lines`], [`process_lines`], [`read_file`]

public function read_lines(object file)
	object fn, ret, y
	if sequence(file) then
		if length(file) = 0 then
			fn = 0
		else
			fn = open(file, "r")
		end if
	else
		fn = file
	end if
	if fn < 0 then return -1 end if

	ret = {}
	while sequence(y) with entry do
		if y[$] = '\n' then
			y = y[1..$-1]
			ifdef UNIX then
				if length(y) then
					if y[$] = '\r' then
						y = y[1..$-1]
					end if
				end if
			end ifdef
		end if
		ret = append(ret, y)
		if fn = 0 then
			puts(2, '\n')
		end if
	entry
		y = gets(fn)
	end while

	if sequence(file) and length(file) != 0 then
		close(fn)
	end if

	return ret
end function

--**
-- Calls a function for each line of a text file. The file is not in memory as a whole, so it can
-- be a very large one.
--
-- Parameters:
-- - `file`: the file, or the number of one that is open. With `""` it reads from the keyboard
-- - `proc`: the function. It gets the line without its line end, the number of the line, and
--   `user_data`. It returns 0 to go on, or something else to stop
-- - `user_data`: anything that the function needs
--
-- Returns:
-- 0, or what the function returned to stop. It is also -1 if the file cannot be opened.
--
-- Example:
-- ```
-- function find_word(sequence line, integer nr, sequence word)
-- 	if match(word, line) then
-- 		return nr
-- 	end if
-- 	return 0
-- end function
--
-- write_lines("names.txt", {"Ann", "Bob", "Cas"})
-- ? process_lines("names.txt", find_word, "Bo")      -- 2
-- ```
--
-- See Also:
-- [`read_lines`], [`gets`]

public function process_lines(object file, object proc, object user_data = 0)
	integer fh
	object aLine
	object res
	integer line_no = 0
	
	res = 0
	if sequence(file) then
		if length(file) = 0 then
			fh = 0
		else
			fh = open(file, "r")
		end if
	else
		fh = file
	end if
	if fh < 0 then 
		return -1 
	end if
	
	while sequence(aLine) with entry do
		line_no += 1
		if length(aLine) then
			if aLine[$] = '\n' then
				aLine = aLine[1 .. $-1]
				ifdef UNIX then
					if length(aLine) then
						if aLine[$] = '\r' then
							aLine = aLine[1 .. $-1]
						end if
					end if
				end ifdef
			end if
		end if
		res = call_func(proc, {aLine, line_no, user_data})
		if not equal(res, 0) then
			exit
		end if
		
	entry
		aLine = gets(fh)
	end while

	if sequence(file) and length(file) != 0 then
		close(fh)
	end if

	return res
end function

--**
-- Writes a text file from a sequence of lines. A file that exists is replaced.
--
-- Parameters:
-- - `file`: the file, or the number of one that is open
-- - `lines`: the lines, without line ends
--
-- Returns:
-- 1 if it worked, or -1.
--
-- Errors:
-- The program stops if a line is no text. If you gave the number of an open file, it also stops if
-- the disk is full.
--
-- Example:
-- ```
-- if write_lines("names.txt", {"Ann", "Bob"}) = -1 then
-- 	puts(2, "Cannot write names.txt\n")
-- end if
-- ```
--
-- See Also:
-- [`read_lines`], [`append_lines`], [`write_file`]

public function write_lines(object file, sequence lines)
	object fn

	if sequence(file) then
    	fn = open(file, "w")
	else
		fn = file
	end if
	if fn < 0 then return -1 end if

	return write_all(file, fn, lines, 1)
end function

-- Write to a file, and close it if file is its name. The result is 1, or -1 if that failed,
-- because the disk is full for example.
function write_all(object file, integer fn, sequence parts, integer lines)
	integer ok = 1
	if sequence(file) then
		ok = written(fn)
	end if
	for i = 1 to length(parts) do
		puts(fn, parts[i])
		if lines then
			puts(fn, '\n')
		end if
	end for
	if sequence(file) then
		ok = written(fn)
		close(fn)
	end if
	if ok != 1 then
		return -1
	end if
	return 1
end function

--**
-- Adds lines at the end of a text file. The file is made if it does not exist.
--
-- Parameters:
-- - `file`: the file
-- - `lines`: the lines, without line ends
--
-- Returns:
-- 1 if it worked, or -1.
--
-- Errors:
-- The program stops if a line is no text.
--
-- Example:
-- ```
-- write_lines("names.txt", {"Ann"})
-- append_lines("names.txt", {"Bob", "Cas"})
-- ? read_lines("names.txt")      -- {"Ann", "Bob", "Cas"}
-- ```
--
-- See Also:
-- [`write_lines`]

public function append_lines(sequence file, sequence lines)
	object fn

  	fn = open(file, "a")
	if fn < 0 then return -1 end if

	return write_all(file, fn, lines, 1)
end function

public enum
	BINARY_MODE,
	TEXT_MODE,
	UNIX_TEXT,
	DOS_TEXT,
	PLAIN_TEXT

--**
-- Reads a whole file, as one text or as bytes.
--
-- Parameters:
-- - `file`: the file, or the number of one that is open
-- - `as_text`: what it is
--
-- | `as_text` | What you get |
-- | --- | --- |
-- | `PLAIN_TEXT` | Text, read as UTF-8. Line ends stay as they are in the file. This is the default |
-- | `TEXT_MODE` | The same, but each line end is one `'\n'`, and there is always one at the end. It stops at a character 26 (Control+Z) |
-- | `BINARY_MODE` | The bytes, for a picture or anything else that is no text |
--
-- `UNIX_TEXT` and `DOS_TEXT` do the same as `TEXT_MODE` here.
--
-- Returns:
-- The text or the bytes, or -1 if the file cannot be opened.
--
-- With the number of an open file, the mode in which it was opened says whether you get text or
-- bytes.
--
-- Example:
-- ```
-- write_file("note.txt", "one\ntwo")
-- ? read_file("note.txt")                 -- "one\ntwo"
-- ? read_file("note.txt", TEXT_MODE)      -- "one\ntwo\n"
-- ```
--
-- See Also:
-- [`write_file`], [`read_lines`]

public function read_file(object file, integer as_text = PLAIN_TEXT)
	integer fn
	sequence ret

	if sequence(file) then
		fn = open(file, "rb")
	else
		fn = file
	end if
	if fn < 0 then return -1 end if

	seek(fn, 0)
	ret = seqops:read_rest(fn)

	if sequence(file) then
		close(fn)
		if as_text != BINARY_MODE then
			if length(ret) >= 3 and equal(ret[1..3], {#EF, #BB, #BF}) then
				ret = ret[4..$]
			end if
			ret = seqops:bytes_to_text(ret)
		end if
	end if

	if as_text = BINARY_MODE or as_text = PLAIN_TEXT then
		return ret
	end if
	
	-- Treat as a text file.
	fn = find(26, ret) -- Any Ctrl-Z found?
	if fn then
		-- Ok, so truncate the file data
		ret = ret[1 .. fn - 1]
	end if

	-- Convert Windows endings
	ret = search:match_replace({13,10}, ret, {10})
	if length(ret) > 0 then
		if ret[$] != 10 then
			ret &= 10
		end if
	else
		ret = {10}
	end if

	return ret
end function

--**
-- Writes a whole file, from one text or from bytes. A file that exists is replaced.
--
-- Parameters:
-- - `file`: the file, or the number of one that is open
-- - `data`: the text or the bytes
-- - `as_text`: what it is
--
-- | `as_text` | What is written |
-- | --- | --- |
-- | `PLAIN_TEXT` | Text, as UTF-8. Line ends are written as they are. This is the default |
-- | `TEXT_MODE` | Text with the line ends of this system: `"\r\n"` on Windows, and `"\n"` elsewhere |
-- | `UNIX_TEXT` | Text with `"\n"` everywhere |
-- | `DOS_TEXT` | Text with `"\r\n"` everywhere |
-- | `BINARY_MODE` | Bytes, from 0 to 255 |
--
-- The three in the middle also write a line end at the end of the file, and stop at a character 26
-- (Control+Z).
--
-- Returns:
-- 1 if it worked, or -1.
--
-- Errors:
-- The program stops if `data` has something in it that cannot be written. If you gave the number
-- of an open file, it also stops if the disk is full.
--
-- Example:
-- ```
-- if write_file("note.txt", "one\ntwo\n") = -1 then
-- 	puts(2, "Cannot write note.txt\n")
-- end if
-- ```
--
-- See Also:
-- [`read_file`], [`write_lines`]

public function write_file(object file, sequence data, integer as_text = PLAIN_TEXT)
	integer fn

	if as_text != BINARY_MODE and as_text != PLAIN_TEXT then
		-- Truncate at first Ctrl-Z
		fn = find(26, data)
		if fn then
			data = data[1 .. fn-1]
		end if
		-- Ensure last line has a line-end marker.
		if length(data) > 0 then
			if data[$] != 10 then
				data &= 10
			end if
		else
			data = {10}
		end if

		if as_text = TEXT_MODE then
			-- Standardize all line endings
			data = search:match_replace({13,10}, data, {10})

		elsif as_text = UNIX_TEXT then
			data = search:match_replace({13,10}, data, {10})

		elsif as_text = DOS_TEXT then
			data = search:match_replace({13,10}, data, {10})
			data = search:match_replace({10}, data, {13,10})
		end if
	end if

		
	if sequence(file) then
		if as_text = TEXT_MODE then
			fn = open(file, "w")
		else
			if as_text != BINARY_MODE then
				data = seqops:text_to_bytes(data)
			end if
			fn = open(file, "wb")
		end if
	else
		fn = file
	end if
	if fn < 0 then return -1 end if

	return write_all(file, fn, {data}, 0)
end function


--**
-- Writes a text with values in it, to the screen or to a file. In the text it has the codes of
-- [`text:format`].
--
-- Parameters:
-- - `fm`: the text
-- - `data`: a sequence of the values. If there is only one, the braces can be left out
-- - `fn`: where to write: the number of an open file, or the name of a file. That one is replaced.
--   With `{name, "a"}` the text is added at its end
-- - `data_not_string`: with 1, `data` is always taken as a sequence of values. You need it if they
--   are all numbers that could also be characters, such as `{65, 100}`
--
-- You can also give the number of the file first, as with [`printf`]: `writef(2, text, values)`.
--
-- Errors:
-- The program stops if the file cannot be opened.
--
-- Example:
-- ```
-- writef("[] has [] points\n", {"Ann", 12})                    -- Ann has 12 points
-- writef("Hello, []\n", "Ann")                                 -- Hello, Ann
-- writef("[] and []\n", {65, 100}, 1, 1)                       -- 65 and 100
-- writef("[] has [] points\n", {"Ann", 12}, {"log.txt", "a"})
-- writef(2, "Cannot find []\n", "log.txt")
-- ```
--
-- See Also:
-- [`writefln`], [`printf`]

public procedure writef(object fm, object data={}, object fn = 1, object data_not_string = 0)
	integer real_fn = 0
	integer close_fn = 0
	sequence out_style = "w"
	
	if integer(fm) then
		object ts
		-- File Handle in first arguement so rotate the arguments.
		ts = fm
		fm = data
		data = fn
		fn = ts
	end if
	
	if sequence(fn) then
		if length(fn) = 2 then
			if sequence(fn[1]) then
				if equal(fn[2], 'a') then
					out_style = "a"
				elsif not equal(fn[2], "a") then
					out_style = "w"
				else
					out_style = "a"
				end if
				fn = fn[1]
			end if
		end if
		real_fn = open(fn, out_style)
		
		if real_fn = -1 then
			error:crash("Unable to write to '%s'", {fn})
		end if
		close_fn = 1
	else
		real_fn = fn
	end if
	
	if equal(data_not_string, 0) then
		if types:t_display(data) then
			data = {data}
		end if
	end if
    puts(real_fn, text:format( fm, data ) )
    if close_fn then
    	close(real_fn)
    end if
end procedure

--**
-- Does the same as [`writef`], and writes a line end after it.
--
-- Example:
-- ```
-- writefln("[] has [] points", {"Ann", 12})      -- Ann has 12 points
-- ```
--
-- See Also:
-- [`writef`], [`printf`]
public procedure writefln(object fm, object data={}, object fn = 1, object data_not_string = 0)
	if integer(fm) then
		writef(data & '\n', fn, fm, data_not_string)
	else
		writef(fm & '\n', data, fn, data_not_string)
	end if
end procedure
