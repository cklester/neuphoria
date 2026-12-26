--****
-- == Archives: zip and tar.gz
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Reads and unpacks the archives that files are downloaded in: ##.zip##, ##.tar.gz##
-- (or ##.tgz##) and ##.tar##. The kind is seen from what is in the file, not from its
-- name. Nothing else has to be installed. This file does not make archives.
--
-- <eucode>
-- include std/archive.e
-- object done = unpack_archive("letters.zip", "letters")
-- if archive_is_error(done) then
--     printf(1, "It could not be unpacked: %s\n", {done[2]})
-- end if
-- </eucode>
--
-- === Errors
--
-- A function here that can fail returns an **error value** when it does:
-- ##{code, message}##, where ##code## is one of ##ARCHIVE_ERR_~##, which are negative,
-- and ##message## says in English what is wrong. [[:archive_is_error]] tells an error
-- value from a result.
--
-- === Security
--
-- An archive from somebody else can be made to do harm. So [[:unpack_archive]] looks
-- at all of it first, and writes nothing if there is
-- * a name that leads out of the folder, such as ##"../../x"## or ##"C:/x"##
-- * a name that some system does not allow or gives another meaning, such as ##"nul"##
--   or ##"a:b"##
-- * a link, or anything else that is neither a file nor a folder
-- * more data than you allow, 1 GB if you do not say. A small archive can hold a great
--   deal.
--
-- [[:read_archive]] writes no files, and returns names and links as they are: use
-- [[:is_safe_name]] before you make a file with such a name.

namespace archive

include std/data.e as data
include std/dll.e
include std/filesys.e
include std/io.e
include std/machine.e
include std/search.e
include std/sequence.e
include std/text.e
include std/unicode.e

constant
	M_INFLATE = 124,
	M_CRC32 = 125

--****
-- === Constants

--****
-- What an entry has, as [[:read_archive]] returns it:

public enum
	ENTRY_NAME,   -- with ##/## between folders, on every system
	ENTRY_KIND,   -- one of the four below
	ENTRY_DATA,   -- the bytes of a file, or what a link leads to
	ENTRY_MODE    -- its permissions on //Unix//, or 0 if the archive has none

--****
-- Kinds of entries:

public enum
	ENTRY_FILE,
	ENTRY_FOLDER,
	ENTRY_LINK,
	ENTRY_OTHER

--****
-- Codes of errors:

public constant
	ARCHIVE_ERR_FILE    = -1, -- a file cannot be read or written
	ARCHIVE_ERR_FORMAT  = -2, -- it is not an archive of these kinds
	ARCHIVE_ERR_DAMAGED = -3, -- it is damaged, or not complete
	ARCHIVE_ERR_SIZE    = -4, -- there is more data in it than is allowed
	ARCHIVE_ERR_UNSAFE  = -5  -- unpacking it could do harm

constant ONE_GB = 1073741824

constant DAMAGED = {ARCHIVE_ERR_DAMAGED, "a part of it is damaged"}

--****
-- === Routines

--**
-- tells whether a value that a function of this file returned is an error value.
--
-- Parameters:
--   # ##x## : an object, what the function returned
--
-- Returns:
--   An **integer**, 1 if it is an error value, else 0.
--
-- See Also:
--   [[:unpack_archive]], [[:read_archive]]

public function archive_is_error(object x)
	if sequence(x) and length(x) = 2 and integer(x[1]) and x[1] < 0 then
		return 1
	end if
	return 0
end function

function inflate_at(sequence bytes, integer start, atom most)
	object result = machine_func(M_INFLATE, {bytes, start, most})
	if atom(result) then
		if result = -3 then
			return {ARCHIVE_ERR_SIZE, "there is more data in it than is allowed"}
		elsif result = -2 then
			return {ARCHIVE_ERR_DAMAGED, "it is not complete"}
		end if
		return {ARCHIVE_ERR_DAMAGED, "the compressed data is damaged"}
	end if
	return result
end function

-- whole numbers of 2 and 4 bytes, the lowest first
function two(sequence b, integer i)
	return b[i] + b[i+1] * #100
end function

function four(sequence b, integer i)
	return b[i] + b[i+1] * #100 + b[i+2] * #10000 + b[i+3] * #1000000
end function

--**
-- calculates the CRC-32 of some bytes, the check that zip and gzip files have.
--
-- Parameters:
--   # ##bytes## : a sequence of bytes, 0 to 255
--
-- Returns:
--   An **atom**, from 0 to #FFFFFFFF.
--
-- Comments:
--   It finds damage that happens by chance. Somebody can easily make other data with
--   the same CRC, so use [[:sha256]] where that matters.
--
-- Example 1:
-- <eucode>
-- printf(1, "%x\n", crc32("123456789"))  -- CBF43926
-- </eucode>
--
-- See Also:
--   [[:sha256]]

public function crc32(sequence bytes)
	return machine_func(M_CRC32, bytes)
end function

--**
-- decompresses the contents of a ##.gz## file.
--
-- Parameters:
--   # ##bytes## : a sequence, all bytes of the file
--   # ##most## : an atom, how many bytes the result may have, 1 GB if you do not say
--
-- Returns:
--   A **sequence**, the bytes that were compressed, or an error value.
--
-- Example 1:
-- <eucode>
-- object text = gunzip(read_file("notes.txt.gz", BINARY_MODE))
-- if not archive_is_error(text) then
--     puts(1, utf8_decode(text))
-- end if
-- </eucode>
--
-- See Also:
--   [[:read_archive]]

public function gunzip(sequence bytes, atom most = ONE_GB)
	sequence result = "", parts = {}
	integer p = 1, n = length(bytes)
	atom total = 0

	-- a file can have several parts, one after the other
	while p <= n do
		if p > 1 and bytes[p] = 0 then
			-- some programs fill up the end with zeros
			for i = p to n do
				if bytes[i] != 0 then
					return {ARCHIVE_ERR_DAMAGED, "there is something else after the compressed data"}
				end if
			end for
			exit
		end if
		if n - p < 17 or bytes[p] != #1F or bytes[p+1] != #8B or bytes[p+2] != 8 then
			if p = 1 then
				return {ARCHIVE_ERR_FORMAT, "it is not a gzip file"}
			end if
			return {ARCHIVE_ERR_DAMAGED, "there is something else after the compressed data"}
		end if
		integer flags = bytes[p+3]
		p += 10
		if and_bits(flags, 4) then -- extra data
			p += 2 + two(bytes, p)
		end if
		for bit = 1 to 2 do -- the file's name, and a comment, each with a zero after it
			if and_bits(flags, bit * 8) then
				while p <= n and bytes[p] != 0 do
					p += 1
				end while
				p += 1
			end if
		end for
		if and_bits(flags, 2) then -- a check of all this
			p += 2
		end if
		if p > n then
			return {ARCHIVE_ERR_DAMAGED, "it is not complete"}
		end if
		sequence got = inflate_at(bytes, p, most - total)
		if archive_is_error(got) then
			return got
		end if
		sequence data = got[1]
		p += got[2]
		if p + 7 > n then
			return {ARCHIVE_ERR_DAMAGED, "it is not complete"}
		end if
		if four(bytes, p) != crc32(data) or four(bytes, p + 4) != remainder(length(data), #100000000) then
			return {ARCHIVE_ERR_DAMAGED, "the data is not what was compressed"}
		end if
		p += 8
		total += length(data)
		parts = append(parts, data)
	end while
	if length(parts) = 0 then
		return {ARCHIVE_ERR_FORMAT, "it is not a gzip file"}
	elsif length(parts) = 1 then
		return parts[1]
	end if
	return join(parts, "")
end function

function as_name(sequence bytes)
	if utf8_valid(bytes) then
		return utf8_decode(bytes)
	end if
	return bytes -- in an old character set, which the archive does not name
end function

-- The bytes from first to last before a zero
function field(sequence b, integer first, integer last)
	for i = first to last do
		if b[i] = 0 then
			return b[first..i-1]
		end if
	end for
	return b[first..last]
end function

-- A number in the header of a tar file: octal digits, or if the first bit is set,
-- bytes with the highest first. -1 if it is neither.
function tar_number(sequence b, integer first, integer last)
	atom n = 0
	integer digits = 0
	if b[first] = #80 then
		for i = first + 1 to last do
			n = n * 256 + b[i]
		end for
		return n
	end if
	for i = first to last do
		if b[i] >= '0' and b[i] <= '7' then
			n = n * 8 + b[i] - '0'
			digits = 1
		elsif b[i] = 0 or (b[i] = ' ' and digits) then
			exit
		elsif b[i] != ' ' then
			return -1
		end if
	end for
	return n
end function

-- The "length name=value" lines of a pax header
function pax_values(sequence data)
	map found = {=>}
	integer p = 1
	while p <= length(data) do
		integer space = find(' ', data, p), size = 0
		if space = 0 or space - p > 9 then
			return 0
		end if
		for i = p to space - 1 do
			if data[i] < '0' or data[i] > '9' then
				return 0
			end if
			size = size * 10 + data[i] - '0'
		end for
		integer stop = p + size - 1, equals = find('=', data, space)
		if stop > length(data) or equals = 0 or equals > stop or data[stop] != '\n' then
			return 0
		end if
		found[data[space+1..equals-1]] = data[equals+1..stop-1]
		p = stop + 1
	end while
	return found
end function

function read_tar(sequence b, atom most)
	sequence entries = {}
	map next = {=>} -- what a header says about the entry after it
	integer p = 1, n = length(b)
	while p + 511 <= n do
		sequence head = b[p..p+511]
		atom size = tar_number(head, 125, 136)
		integer kind = head[157]
		if find(0, head) = 1 and equal(head, repeat(0, 512)) then
			return entries -- the end
		end if
		-- the sum of all bytes, with spaces for the sum itself
		if sum_of(head) - sum_of(head[149..156]) + 8 * ' ' != tar_number(head, 149, 156) or size < 0 then
			return DAMAGED
		end if
		if data:has(next, "size") and not find(kind, "xgLK") then
			size = to_size(next["size"])
		end if
		p += 512
		if size < 0 or size > n - p + 1 then
			return {ARCHIVE_ERR_DAMAGED, "it is not complete"}
		end if
		sequence data = b[p..p+size-1]
		p += 512 * floor((size + 511) / 512)

		if kind = 'x' then
			object values = pax_values(data)
			if atom(values) and not map(values) then
				return DAMAGED
			end if
			for name => value in values do
				next[name] = value
			end for
			continue
		elsif kind = 'g' then
			continue -- about all files; git puts the commit here
		elsif kind = 'L' then
			next["path"] = field(data, 1, length(data))
			continue
		elsif kind = 'K' then
			next["linkpath"] = field(data, 1, length(data))
			continue
		end if

		sequence name = field(head, 1, 100), target = field(head, 158, 257)
		if equal(head[258..262], "ustar") and head[263] = 0 and head[346] != 0 then
			name = field(head, 346, 500) & "/" & name
		end if
		if data:has(next, "path") then
			name = next["path"]
		end if
		if data:has(next, "linkpath") then
			target = next["linkpath"]
		end if
		next = {=>}
		name = as_name(name)
		integer mode = and_bits(tar_number(head, 101, 108), 0t777)
		if kind = '5' or (find(kind, {0, '0', '7'}) and length(name) and name[$] = '/') then
			entries = append(entries, {name, ENTRY_FOLDER, "", mode})
		elsif find(kind, {0, '0', '7'}) then
			entries = append(entries, {name, ENTRY_FILE, data, mode})
		elsif kind = '1' or kind = '2' then
			entries = append(entries, {name, ENTRY_LINK, as_name(target), mode})
		else
			entries = append(entries, {name, ENTRY_OTHER, "", mode})
		end if
	end while
	if length(entries) = 0 then
		return {ARCHIVE_ERR_FORMAT, "it is not a zip, tar.gz or tar file"}
	end if
	return {ARCHIVE_ERR_DAMAGED, "it is not complete"}
end function

function sum_of(sequence b)
	atom total = 0
	for x in b do
		total += x
	end for
	return total
end function

function to_size(sequence digits)
	atom n = 0
	if length(digits) = 0 then
		return -1
	end if
	for d in digits do
		if d < '0' or d > '9' then
			return -1
		end if
		n = n * 10 + d - '0'
	end for
	return n
end function

function read_zip(sequence b, atom most)
	-- The list of the files is at the end, before a comment of up to 65535 bytes
	integer n = length(b), tail = 0
	for i = n - 21 to max_of(1, n - 21 - 65535) by -1 do
		if b[i] = 'P' and b[i+1] = 'K' and b[i+2] = 5 and b[i+3] = 6 and i + 21 + two(b, i + 20) = n then
			tail = i
			exit
		end if
	end for
	if tail = 0 then
		return {ARCHIVE_ERR_DAMAGED, "it is not complete"}
	end if
	integer count = two(b, tail + 10)
	atom p = four(b, tail + 16) + 1, total = 0
	if count = #FFFF or p > #FFFFFFFF then
		return {ARCHIVE_ERR_FORMAT, "zip files as large as this are not supported"}
	end if

	sequence entries = {}
	for i = 1 to count do
		if p + 45 > tail or not equal(b[p..p+3], {'P', 'K', 1, 2}) then
			return DAMAGED
		end if
		integer system = b[p+5], flags = two(b, p + 8), method = two(b, p + 10),
			name_size = two(b, p + 28), mode = two(b, p + 40)
		atom crc = four(b, p + 16), packed = four(b, p + 20), size = four(b, p + 24),
			local = four(b, p + 42) + 1
		if p + 45 + name_size > tail then
			return DAMAGED
		end if
		sequence name = as_name(b[p+46..p+45+name_size])
		p += 46 + name_size + two(b, p + 30) + two(b, p + 32)

		if and_bits(flags, 1) then
			return {ARCHIVE_ERR_FORMAT, "it needs a password, which is not supported"}
		elsif packed = #FFFFFFFF or size = #FFFFFFFF or local > #FFFFFFFF then
			return {ARCHIVE_ERR_FORMAT, "zip files as large as this are not supported"}
		elsif local + 29 > n or not equal(b[local..local+3], {'P', 'K', 3, 4}) then
			return DAMAGED
		end if
		total += size
		if total > most then
			return {ARCHIVE_ERR_SIZE, "there is more data in it than is allowed"}
		end if
		atom start = local + 30 + two(b, local + 26) + two(b, local + 28)
		if start + packed - 1 > n then
			return DAMAGED
		end if
		sequence data
		if method = 0 then
			data = b[start..start+packed-1]
		elsif method = 8 then
			sequence got = inflate_at(b, start, size)
			if archive_is_error(got) then
				return DAMAGED
			end if
			data = got[1]
		else
			return {ARCHIVE_ERR_FORMAT, sprintf("a file in it is compressed in a way (%d) that is not supported", method)}
		end if
		if length(data) != size or crc32(data) != crc then
			return DAMAGED
		end if

		if system != 3 then -- not from Unix: there are no permissions
			mode = 0
			name = match_replace("\\", name, "/") -- some old programs for Windows
		end if
		integer kind = floor(mode / 0t10000)
		mode = and_bits(mode, 0t777)
		if length(name) and name[$] = '/' then
			entries = append(entries, {name, ENTRY_FOLDER, "", mode})
		elsif kind = 0t12 then
			entries = append(entries, {name, ENTRY_LINK, as_name(data), mode})
		elsif kind = 0 or kind = 0t10 then
			entries = append(entries, {name, ENTRY_FILE, data, mode})
		else
			entries = append(entries, {name, ENTRY_OTHER, "", mode})
		end if
	end for
	return entries
end function

function max_of(integer a, integer b)
	if a > b then
		return a
	end if
	return b
end function

--**
-- reads all that is in an archive.
--
-- Parameters:
--   # ##bytes## : a sequence, all bytes of a ##.zip##, ##.tar.gz## or ##.tar## file
--   # ##most## : an atom, how many bytes the unpacked data may have, 1 GB if you do not
--     say
--
-- Returns:
--   A **sequence**, the entries in their order in the archive, or an error value. Each
--   has the elements ##ENTRY_NAME##, ##ENTRY_KIND##, ##ENTRY_DATA## and ##ENTRY_MODE##.
--
-- Comments:
--   * The data of a file is bytes. Use [[:utf8_decode]] if it is text.
--   * An archive need not have entries for its folders.
--
-- Example 1:
-- <eucode>
-- object entries = read_archive(read_file("letters.zip", BINARY_MODE))
-- if not archive_is_error(entries) then
--     for e in entries do
--         printf(1, "%s: %d bytes\n", {e[ENTRY_NAME], length(e[ENTRY_DATA])})
--     end for
-- end if
-- </eucode>
--
-- See Also:
--   [[:unpack_archive]], [[:is_safe_name]]

public function read_archive(sequence bytes, atom most = ONE_GB)
	if length(bytes) >= 22 and bytes[1] = 'P' and bytes[2] = 'K' and (equal(bytes[3..4], {3, 4})
			or equal(bytes[3..4], {5, 6})) then
		return read_zip(bytes, most)
	elsif length(bytes) >= 2 and bytes[1] = #1F and bytes[2] = #8B then
		bytes = gunzip(bytes, most)
		if archive_is_error(bytes) then
			return bytes
		end if
	elsif length(bytes) > most then
		return {ARCHIVE_ERR_SIZE, "there is more data in it than is allowed"}
	end if
	if length(bytes) < 512 then
		return {ARCHIVE_ERR_FORMAT, "it is not a zip, tar.gz or tar file"}
	end if
	return read_tar(bytes, most)
end function

constant DEVICES = {"con", "prn", "aux", "nul", "conin$", "conout$"}

--**
-- tells whether a name from an archive can be used for a file inside a folder, on every
-- system.
--
-- Parameters:
--   # ##name## : a sequence, the name, with ##/## between folders
--
-- Returns:
--   An **integer**, 1 if the name is safe, or 0 if it leads out of the folder, or some
--   system does not allow it or gives it another meaning.
--
-- Example 1:
-- <eucode>
-- ? is_safe_name("letters/ann.txt")   -- 1
-- ? is_safe_name("../ann.txt")        -- 0
-- ? is_safe_name("/etc/passwd")       -- 0
-- ? is_safe_name("C:/ann.txt")        -- 0
-- ? is_safe_name("nul.txt")           -- 0
-- </eucode>
--
-- See Also:
--   [[:read_archive]]

public function is_safe_name(sequence name)
	if length(name) and name[$] = '/' then
		name = name[1..$-1]
	end if
	if length(name) = 0 then
		return 0
	end if
	for c in name do
		if c < 32 or c = 127 or find(c, `\:*?"<>|`) then
			return 0
		end if
	end for
	for part in split(name, '/') do
		if length(part) = 0 or find(part[$], ". ") then
			return 0 -- "", "." and "..", and Windows drops a dot or a space at the end
		end if
		sequence base = lower(part)
		integer dot = find('.', base)
		if dot then
			base = trim(base[1..dot-1])
		end if
		if find(base, DEVICES) then
			return 0
		elsif length(base) = 4 and find(base[1..3], {"com", "lpt"})
				and find(base[4], "0123456789" & {#B9, #B2, #B3}) then
			return 0
		end if
	end for
	return 1
end function

ifdef UNIX then
	constant libc = open_dll({"", "libc.dylib", "libc.so.6"}),
		chmod_ = define_c_func(libc, "chmod", {C_POINTER, C_INT}, C_INT)
end ifdef

-- Makes a file that is a program one that can be run
procedure allow_running(sequence path, integer mode)
	ifdef UNIX then
		if and_bits(mode, 0t100) and chmod_ != -1 then
			atom p = allocate_string(path)
			atom ignored = c_func(chmod_, {p, 0t755})
			free(p)
		end if
	end ifdef
end procedure

function make_folder(sequence path)
	if file_type(path) = FILETYPE_DIRECTORY then
		return 1
	end if
	return create_directory(path, 0t755)
end function

--**
-- writes the files of an archive to a folder.
--
-- Parameters:
--   # ##archive## : a sequence, the name of a ##.zip##, ##.tar.gz## or ##.tar## file
--   # ##folder## : a sequence, the folder for its files. It is made if it is not there.
--     Files that are there already are replaced if the archive has the same names.
--   # ##skip## : an integer, how many folders to leave out of the start of each name.
--     Source code often comes with all of it in one folder: 1 unpacks what is in that.
--   # ##most## : an atom, how many bytes the unpacked data may have, 1 GB if you do not
--     say
--
-- Returns:
--   An **object**, the number of files written, or an error value.
--
-- Comments:
--   Nothing is written if the archive is damaged, or if unpacking it could do harm: see
--   Security above. If the disk is full, some files may be there already.
--
-- Example 1:
-- <eucode>
-- object n = unpack_archive("raygui-5.0.tar.gz", "raygui", 1)
-- if archive_is_error(n) then
--     puts(1, n[2] & "\n")
-- else
--     printf(1, "%d files\n", n)
-- end if
-- </eucode>
--
-- See Also:
--   [[:read_archive]]

public function unpack_archive(sequence archive, sequence folder, integer skip = 0, atom most = ONE_GB)
	object bytes = read_file(archive, BINARY_MODE)
	if atom(bytes) then
		return {ARCHIVE_ERR_FILE, "cannot read " & archive}
	end if
	sequence entries = read_archive(bytes, most)
	if archive_is_error(entries) then
		return entries
	end if

	sequence wanted = {}
	for e in entries do
		sequence name = e[ENTRY_NAME]
		while begins("./", name) do
			name = name[3..$]
		end while
		if length(name) = 0 then
			continue -- "./", the folder itself
		end if
		if not is_safe_name(name) then
			return {ARCHIVE_ERR_UNSAFE, sprintf(`"%s" is not a safe name for a file`, {name})}
		elsif e[ENTRY_KIND] = ENTRY_LINK then
			return {ARCHIVE_ERR_UNSAFE, sprintf(`"%s" is a link`, {name})}
		elsif e[ENTRY_KIND] = ENTRY_OTHER then
			return {ARCHIVE_ERR_UNSAFE, sprintf(`"%s" is neither a file nor a folder`, {name})}
		end if
		for i = 1 to skip do
			integer slash = find('/', name)
			if slash = 0 then
				name = ""
				exit
			end if
			name = name[slash+1..$]
		end for
		if length(name) then
			wanted = append(wanted, {name, e[ENTRY_KIND], e[ENTRY_DATA], e[ENTRY_MODE]})
		end if
	end for

	folder = canonical_path(folder)
	if folder[$] = SLASH then
		folder = folder[1..$-1]
	end if
	if not make_folder(folder) then
		return {ARCHIVE_ERR_FILE, "cannot make the folder " & folder}
	end if
	integer files = 0
	for e in wanted do
		sequence path = folder & SLASH & match_replace("/", e[ENTRY_NAME], {SLASH})
		if e[ENTRY_KIND] = ENTRY_FOLDER then
			path = path[1..$-(path[$] = SLASH)]
			if not make_folder(path) then
				return {ARCHIVE_ERR_FILE, "cannot make the folder " & path}
			end if
		else
			if not make_folder(path[1..rfind(SLASH, path)-1]) then
				return {ARCHIVE_ERR_FILE, "cannot make the folder for " & path}
			end if
			if write_file(path, e[ENTRY_DATA], BINARY_MODE) != 1 then
				return {ARCHIVE_ERR_FILE, "cannot write " & path}
			end if
			allow_running(path, e[ENTRY_MODE])
			files += 1
		end if
	end for
	return files
end function
