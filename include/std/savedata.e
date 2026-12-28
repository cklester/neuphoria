--****
-- == Saved Data
--
-- <<LEVELTOC level=2 depth=4>>
--
-- Keeps what a program wants to remember, such as settings and best scores, in the
-- right place on every system, and in a browser too.
--
-- <eucode>
-- include std/savedata.e
--
-- integer best = load_data("WordFall", "best", 0)
-- if points > best then
--     save_data("WordFall", "best", points)
-- end if
-- </eucode>
--
-- === Two Kinds of Files
--
-- |= Files               |= Where they are |= May the program change them? |
-- | shipped with it, such as pictures | beside the program; in a page, ##neuc -web -pack## puts them there | no: a user often may not write there |
-- | saved by it          | in its [[:data_folder]] | yes |
--
-- === Where the Data Is
--
-- |= System  |= Folder |
-- | Windows   | ##%APPDATA%\name## |
-- | macOS     | ##~~/Library/Application Support/name## |
-- | Linux, BSD | ##$XDG_DATA_HOME/name##, or else ##~~/.local/share/name## |
-- | a browser | ##/saved/name##, which the page keeps in the browser's own database |
--
-- === In a Browser
--
-- * The data stays in one browser on one device, and belongs to the address of the page.
--   A game that moves to another site starts without it.
-- * The user can delete it, a private window forgets it, and some browsers delete it when
--   the page has not been visited for a while.
-- * Without the browser's database, everything works until the page closes.
--
-- So keep nothing there that a user cannot do without.
--
-- === Routines

namespace savedata

include std/convert.e
include std/dll.e
include std/error.e
include std/filesys.e
include std/hash.e
include std/io.e
include std/machine.e
include std/os.e
include std/search.e
include std/serialize.e
include std/text.e

ifdef WINDOWS then
	constant xReplace = define_c_func(open_dll("kernel32"), "MoveFileExA", {C_POINTER, C_POINTER, C_INT}, C_BOOL)
elsifdef OSX then
	constant xReplace = define_c_func(open_dll("libc.dylib"), "rename", {C_POINTER, C_POINTER}, C_INT)
elsedef
	constant xReplace = define_c_func(open_dll(""), "rename", {C_POINTER, C_POINTER}, C_INT)
end ifdef

constant MARK = "NEUDATA1" -- how a file of save_data() starts

-- A name has to be good for a file on every system, not only on this one.
procedure check_name(sequence caller, sequence name)
	sequence reason = ""
	if length(name) = 0 then
		reason = "is empty"
	elsif length(name) > 100 then
		reason = "is longer than 100 characters"
	elsif name[1] = '.' or name[1] = ' ' or name[$] = '.' or name[$] = ' ' then
		reason = "starts or ends with a dot or a space"
	else
		for i = 1 to length(name) do
			if not integer(name[i]) or name[i] < 32 or find(name[i], `\/:*?"<>|`) then
				reason = `has a character that is not allowed: \ / : * ? " < > | or a control character`
			end if
		end for
	end if
	if length(reason) = 0 then
		sequence start = upper(name)
		integer dot = find('.', start)
		if dot then
			start = start[1 .. dot - 1]
		end if
		if find(start, {"CON", "PRN", "AUX", "NUL"}) or
				(length(start) = 4 and (begins("COM", start) or begins("LPT", start)) and find(start[4], "123456789")) then
			reason = "is the name of a device on Windows"
		end if
	end if
	if length(reason) then
		crash("%s: the name \"%s\" %s", {caller, name, reason})
	end if
end procedure

-- the folder for the data of all programs, or "" if the system names none
function folder_of_all()
	ifdef WEB then
		return "/saved"
	elsifdef WINDOWS then
		object folder = getenv("APPDATA")
		if sequence(folder) then
			return folder
		end if
		return ""
	elsedef
		object home = getenv("HOME")
		ifdef not OSX then
			object chosen = getenv("XDG_DATA_HOME")
			if sequence(chosen) and begins("/", chosen) then -- others do not count
				return chosen
			end if
		end ifdef
		if atom(home) or length(home) = 0 then
			return ""
		end if
		ifdef OSX then
			return home & "/Library/Application Support"
		elsedef
			return home & "/.local/share"
		end ifdef
	end ifdef
end function

--**
-- gives the folder where a program can keep its own files, and makes it if it is not there.
--
-- Parameters:
-- # ##program## : a sequence, the name of the program. It becomes the name of the folder,
--   so it should be one that no other program has.
--
-- Returns:
-- A **sequence**, the path of the folder, without a slash at the end; or ##""## if there is
-- no such folder and it cannot be made.
--
-- Errors:
-- The name has to be good for a file on every system: 1 to 100 characters, none of
-- ##\ / : * ? " < > |##, no dot or space at either end, and not a name that Windows keeps
-- for a device, such as ##CON##.
--
-- Comments:
-- All file routines work there as anywhere else, in a browser too. A page stores a file when
-- it is closed.
--
-- Example 1:
-- <eucode>
-- sequence folder = data_folder("Paint")
-- if length(folder) then
--     write_file(folder & SLASH & "last.txt", picture_name)
-- end if
-- </eucode>
--
-- See Also:
--    [[:save_data]], [[:load_data]]

public function data_folder(sequence program)
	check_name("data_folder", program)
	sequence folder = folder_of_all()
	if length(folder) = 0 then
		return ""
	end if
	folder &= SLASH & program
	if file_type(folder) = FILETYPE_DIRECTORY then
		return folder
	end if
	create_directory(folder)
	if file_type(folder) = FILETYPE_DIRECTORY then
		return folder
	end if
	return ""
end function

--**
-- saves a value, so that [[:load_data]] can get it back when the program runs again.
--
-- Parameters:
-- # ##program## : a sequence, the name of the program, as for [[:data_folder]]
-- # ##name## : a sequence, the name of the value. The rules are those for ##program##.
-- # ##value## : any object. Maps such as ##{"a" => 1}## are fine, but one of
--   ##std/map.e## is only a number that is good while the program runs: save its ##pairs()##.
--
-- Returns:
-- An **integer**, 1 if it was saved, 0 if not: the disk is full, for example.
--
-- Comments:
-- * An older value with this name is replaced, and stays whole if saving fails.
-- * Each name is a file, ##name.data##, in the program's folder. On Windows and macOS
--   ##"Best"## and ##"best"## are the same name.
-- * It writes a file every time, so call it when something changed, not for each picture.
--
-- Example 1:
-- <eucode>
-- save_data("Paint", "window", {x, y, width, height})
-- </eucode>
--
-- See Also:
--    [[:load_data]], [[:data_folder]]

public function save_data(sequence program, sequence name, object value)
	check_name("save_data", name)
	sequence folder = data_folder(program)
	if length(folder) = 0 then
		return 0
	end if
	sequence bytes = serialize(value), path = folder & SLASH & name & ".data", fresh = path & ".new"
	bytes = MARK & int_to_bytes(length(bytes)) & int_to_bytes(hash(bytes, HSIEH32)) & bytes
	-- first beside the old one: if the program stops halfway, that is still whole
	if write_file(fresh, bytes, BINARY_MODE) != 1 or not equal(read_file(fresh, BINARY_MODE), bytes) then
		delete_file(fresh)
		return 0
	end if
	atom from = allocate_string(fresh, 1), to_ = allocate_string(path, 1)
	integer done
	ifdef WINDOWS then
		done = c_func(xReplace, {from, to_, 1}) != 0 -- MOVEFILE_REPLACE_EXISTING
	elsedef
		done = c_func(xReplace, {from, to_}) = 0
	end ifdef
	if not done then
		delete_file(fresh)
	end if
	return done
end function

--**
-- gets a value back that [[:save_data]] saved.
--
-- Parameters:
-- # ##program## : a sequence, the name of the program
-- # ##name## : a sequence, the name of the value
-- # ##otherwise## : an object, the result if nothing was saved. The default is 0.
--
-- Returns:
-- An **object**, the value; or ##otherwise## if there is none, or if its file is damaged.
--
-- Comments:
-- A newer version of your program may find what an older one saved. If the form of a value
-- changes, check it, or give it a new name.
--
-- Example 1:
-- <eucode>
-- sequence place = load_data("Paint", "window", {100, 100, 800, 600})
-- </eucode>
--
-- See Also:
--    [[:save_data]], [[:data_folder]]

public function load_data(sequence program, sequence name, object otherwise = 0)
	check_name("load_data", name)
	check_name("load_data", program)
	sequence folder = folder_of_all() -- only looking makes no folder
	if length(folder) = 0 then
		return otherwise
	end if
	object bytes = read_file(folder & SLASH & program & SLASH & name & ".data", BINARY_MODE)
	integer start = length(MARK) + 8
	if atom(bytes) or length(bytes) <= start or not begins(MARK, bytes) then
		return otherwise
	end if
	sequence sizes = bytes[length(MARK) + 1 .. start]
	bytes = bytes[start + 1 .. $]
	if not equal(sizes, int_to_bytes(length(bytes)) & int_to_bytes(hash(bytes, HSIEH32))) then
		return otherwise
	end if
	sequence value = deserialize(bytes)
	return value[1]
end function
