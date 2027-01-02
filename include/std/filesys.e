--****
-- # Files and folders
--
-- Finding, copying, moving and deleting files and folders, and working with their names.

namespace filesys

include std/datetime.e
include std/dll.e
include std/io.e
include std/machine.e
include std/hash.e
include std/math.e
include std/search.e
include std/sequence.e
include std/sort.e
include std/text.e
include std/wildcard.e

include std/types.e

ifdef UNIX then
	include std/get.e -- for disk_size()
end ifdef

constant
	M_DIR	      = 22,
	M_CURRENT_DIR = 23,
	M_CHDIR       = 63

ifdef WINDOWS then	
	constant lib = dll:open_dll("kernel32")

elsifdef LINUX then
	constant lib = dll:open_dll("")

elsifdef OSX then
	constant lib = dll:open_dll("libc.dylib")

elsifdef UNIX then
	constant lib = STDLIB
	
end ifdef

ifdef LINUX then
	integer STAT_VER
	if sizeof( C_POINTER ) = 8 then
		STAT_VER = 0
	else
		STAT_VER = 3
	end if
	constant xStatFile = dll:define_c_func(lib, "__xstat", {dll:C_INT, dll:C_POINTER, dll:C_POINTER}, dll:C_INT)
elsifdef OSX then
	function define_stat()
		integer xStatFile = dll:define_c_func(lib, "stat64", {dll:C_POINTER, dll:C_POINTER}, dll:C_INT)
		if xStatFile = -1 then
			xStatFile = dll:define_c_func(lib, "stat", {dll:C_POINTER, dll:C_POINTER}, dll:C_INT)
		end if
		return xStatFile
	end function
	constant xStatFile = define_stat()
	
elsifdef UNIX then
	constant xStatFile = dll:define_c_func(lib, "stat", {dll:C_POINTER, dll:C_POINTER}, dll:C_INT)
end ifdef

ifdef UNIX then
	constant xMoveFile        = dll:define_c_func(lib, "rename", {dll:C_POINTER, dll:C_POINTER}, dll:C_INT)
	--constant xDeleteFile      = define_c_func(lib, "remove", {C_POINTER}, C_LONG)
	constant xDeleteFile      = dll:define_c_func(lib, "unlink", {dll:C_POINTER}, dll:C_INT)
	constant xCreateDirectory = dll:define_c_func(lib, "mkdir", {dll:C_POINTER, dll:C_INT}, dll:C_INT)
	constant xRemoveDirectory = dll:define_c_func(lib, "rmdir", {dll:C_POINTER}, dll:C_INT)
	constant xReadLink        = dll:define_c_func(lib, "readlink", {dll:C_POINTER, dll:C_POINTER, dll:C_SIZE_T}, dll:C_LONG)
	constant xGetFileAttributes = dll:define_c_func(lib, "access", {dll:C_POINTER, dll:C_INT}, dll:C_INT)
elsifdef WINDOWS then
	constant xCopyFile         = dll:define_c_func(lib, "CopyFileA",   {dll:C_POINTER, dll:C_POINTER, dll:C_BOOL},
		C_BOOL)
	constant xMoveFile         = dll:define_c_func(lib, "MoveFileA",   {dll:C_POINTER, dll:C_POINTER}, dll:C_BOOL)
	constant xDeleteFile       = dll:define_c_func(lib, "DeleteFileA", {dll:C_POINTER}, dll:C_BOOL)
	constant xCreateDirectory  = dll:define_c_func(lib, "CreateDirectoryA", 
		{C_POINTER, C_POINTER}, C_BOOL)
	constant xRemoveDirectory  = dll:define_c_func(lib, "RemoveDirectoryA", {dll:C_POINTER}, dll:C_BOOL)
	constant xGetFileAttributes= dll:define_c_func(lib, "GetFileAttributesA", {dll:C_POINTER}, dll:C_INT) -- N.B DWORD return fails this.
	constant xGetDiskFreeSpace = dll:define_c_func(lib, "GetDiskFreeSpaceA", 
		{dll:C_POINTER, dll:C_POINTER, dll:C_POINTER, dll:C_POINTER, dll:C_POINTER}, dll:C_BOOL)	 
elsedef
	constant xCopyFile          = -1
	constant xMoveFile          = -1
	constant xDeleteFile        = -1
	constant xCreateDirectory   = -1
	constant xRemoveDirectory   = -1
	constant xGetFileAttributes = -1
end ifdef


--****
-- ## Constants

--****
-- Constant: SLASH
-- What is between the parts of a path: `'\\'` on Windows, and `'/'` on other systems.

--****
-- Constant: SLASHES
-- What can be between the parts of a path: `"\\/:"` on Windows, and `"/"` on other systems.

--****
-- Constant: SLASHES
-- What can be between the parts of a path: `"\\/:"` on Windows, and `"/"` on other systems.

--****
-- Constant: EOLSEP
-- The line end in the text files of this system: `"\r\n"` on Windows, and `"\n"` elsewhere.

--****
-- Constant: EOL
-- The line end in a program: `'\n'`. A text file that is read or written in text mode has this one
-- on every system.

--****
-- Constant: PATHSEP
-- What is between the folders in a list such as `PATH`: `';'` on Windows, and `':'` elsewhere.

--****
-- Constant: NULLDEVICE
-- A file that takes everything and keeps nothing: `"NUL:"` on Windows, and `"/dev/null"`
-- elsewhere.

--****
-- Constant: SHARED_LIB_EXT
-- The extension of a shared library: `"dll"`, `"so"` on Linux, or `"dylib"` on macOS.

ifdef UNIX then
	public constant SLASH='/'
	public constant SLASHES = "/"
	public constant EOLSEP = "\n"
	public constant PATHSEP = ':'
	public constant NULLDEVICE = "/dev/null"
	ifdef OSX then
		public constant SHARED_LIB_EXT = "dylib"
	elsedef
		public constant SHARED_LIB_EXT = "so"
	end ifdef

elsifdef WINDOWS then

	public constant SLASH='\\'
	public constant SLASHES = "\\/:"
	public constant EOLSEP = "\r\n"
	public constant PATHSEP = ';'
	public constant NULLDEVICE = "NUL:"
	public constant SHARED_LIB_EXT = "dll"
end ifdef

public constant EOL = '\n'

--****
-- ## Folders

public enum 
	D_NAME,
	D_ATTRIBUTES,
	D_SIZE,
	D_YEAR,
	D_MONTH,
	D_DAY,
	D_HOUR,
	D_MINUTE,
	D_SECOND,
	D_MILLISECOND,
	D_ALTNAME


--****
-- Constant: W_BAD_PATH
-- What [`walk_dir`] returns if the folder cannot be read: -1.

--****
-- Constant: W_SKIP_DIRECTORY
-- What your function for [`walk_dir`] returns to leave out the folder that it was called for.



public constant 
	W_BAD_PATH = -1, -- error code
	W_SKIP_DIRECTORY = -975864

function find_first_wildcard( sequence name, integer from = 1 )
	integer asterisk_at = eu:find('*', name, from)
	integer question_at = eu:find('?', name, from)
	integer first_wildcard_at = asterisk_at
	if asterisk_at or question_at then
		-- Empty if so that we can short circuit if * is found, otherwise
		-- we would have to run a search for * and ? even if * is found.
		if question_at and (not asterisk_at or question_at < asterisk_at) then
			first_wildcard_at = question_at
		end if
	end if
	return first_wildcard_at
end function

--**
-- Gives a list of what is in a folder, or of the files that fit a pattern.
--
-- Parameters:
-- - `name`: a folder, a file, or a pattern with `*` and `?`, such as `"*.txt"`
--
-- Returns:
-- A sequence with an entry for each file, or -1 if there is nothing. In a folder there are also
-- `"."` and `".."`: the folder itself and the one that it is in.
--
-- An entry is a sequence:
--
-- | Element | What it is |
-- | --- | --- |
-- | `D_NAME` | The name, without the folder |
-- | `D_ATTRIBUTES` | A text with a letter for each thing that is special |
-- | `D_SIZE` | How many bytes |
-- | `D_YEAR`, `D_MONTH`, `D_DAY` | The day when it was last changed |
-- | `D_HOUR`, `D_MINUTE`, `D_SECOND`, `D_MILLISECOND` | The time. On Linux and macOS the last one is always 0 |
-- | `D_ALTNAME` | On Windows, its short name such as `"PROGRA~1"`, or 0 |
--
-- `'d'` among the attributes says that it is a folder. This is the only one on Linux and macOS.
-- Windows also has `'r'` for read-only, `'h'` for hidden, `'s'` for a file of the system, `'a'`
-- for changed since the last backup, `'c'` for compressed, `'e'` for encrypted and `'R'` for a
-- link.
--
-- Example:
-- ```
-- include std/io.e
--
-- create_directory("notes")
-- write_file("notes/one.txt", "abc")
--
-- object files = dir("notes")
-- if sequence(files) then
-- 	for f in files do
-- 		if not find('d', f[D_ATTRIBUTES]) then
-- 			? {f[D_NAME], f[D_SIZE]}      -- {"one.txt", 3}
-- 		end if
-- 	end for
-- end if
-- ? dir("nothing")                      -- -1
-- ```
--
-- See Also:
-- [`walk_dir`], [`file_type`], [`file_exists`]

public function dir(sequence name)
	ifdef WINDOWS then
		return machine_func(M_DIR, name)
	elsedef
		object dir_data, data, the_name, the_dir, the_suffix = 0
		integer idx

		-- Did the user give a wildcard? If not, just return the standard dir.
		integer first_wildcard_at = find_first_wildcard( name )
		if first_wildcard_at = 0 then
			return machine_func(M_DIR, name)
		end if

		-- Is there a path involved?
		if first_wildcard_at then
			idx = search:rfind(SLASH, name, first_wildcard_at )
		else
			idx = search:rfind(SLASH, name )
		end if
		
		if idx = 0 then
			the_dir = "."
			the_name = name
		else
			-- Find a SLASH character and break the name there resulting in
			-- a directory and file name.
			the_dir = name[1 .. idx]
			integer next_slash = 0
			if first_wildcard_at then
				next_slash = eu:find( SLASH, name, first_wildcard_at )
			end if
			
			if next_slash then
				first_wildcard_at = find_first_wildcard( name, next_slash )
				if first_wildcard_at then
					the_name = name[idx+1..next_slash-1]
					the_suffix = name[next_slash..$]
				end if
			else
				the_name = name[idx+1 .. $]
				the_suffix = 0
			end if
			
		end if

		-- Get directory contents
		dir_data = dir( the_dir )
		
		-- Did an error occur?
		if atom(dir_data) then
			return dir_data
		end if
		
		-- Filter the directory contents returning only those items
		-- matching name.
		data = {}
		for i = 1 to length(dir_data) do
			if wildcard:is_match(the_name, dir_data[i][1]) then
					data = append(data, dir_data[i])
			end if
		end for

		if not length(data) then
			-- no matches found, act like it doesn't exist
			return -1
		end if
		
		if sequence( the_suffix ) then
			sequence wild_data = {}
			for i = 1 to length( dir_data ) do
				sequence interim_dir = the_dir & dir_data[i][D_NAME] & SLASH
				object dir_results = dir( interim_dir & the_suffix )
				if sequence( dir_results ) then
					for j = 1 to length( dir_results ) do
						dir_results[j][D_NAME] = interim_dir & dir_results[j][D_NAME]
					end for
					wild_data &= dir_results
				end if
			end for
			return wild_data
		end if
		
		return data
	end ifdef
end function

--**
-- Gives the folder in which the program works. A file name without a folder is looked for there.
--
-- There is no slash at its end, except for the top of a drive, such as `"C:\\"`.
--
-- Example:
-- ```
-- ? current_dir()      -- such as "C:\\Users\\ann\\notes"
-- ```
--
-- See Also:
-- [`chdir`], [`curdir`], [`init_curdir`]

public function current_dir()
-- returns name of current working directory
	return machine_func(M_CURRENT_DIR, 0)
end function

--**
-- Goes to another folder, so that [`current_dir`] changes.
--
-- Parameters:
-- - `newdir`: the folder
--
-- Returns:
-- 1 if it worked, or 0.
--
-- Only your program goes there, and the programs that it starts. The window from which it was
-- started stays where it is.
--
-- Example:
-- ```
-- create_directory("notes")
-- ? chdir("notes")        -- 1
-- ? chdir("..")           -- 1
-- ? chdir("nothing")      -- 0
-- ```
--
-- See Also:
-- [`current_dir`], [`init_curdir`]

public function chdir(sequence newdir)
	return machine_func(M_CHDIR, newdir)
end function

-- Generalized recursive directory walker

function default_dir(sequence path)
-- Default directory sorting function for walk_dir().
-- * sorts by name *
	object d
	
	d = dir(path)
	if atom(d) then
		return d
	else
		-- sort by name
		return stdsort:sort(d)
	end if
end function

-- override the dir sorting function with your own function
constant DEFAULT_DIR_SOURCE = -2

-- it's better not to use routine_id() here,
-- or else users will have to bind with clear routine names

--**
-- An old way to give [`walk_dir`] another list of files. Use its fourth parameter instead.
public object my_dir = DEFAULT_DIR_SOURCE  

--**
-- Calls a function for each file in a folder, and if you want in all the folders inside it.
--
-- Parameters:
-- - `path_name`: the folder
-- - `your_function`: the function. To give it something extra, write `{function, extra}`
-- - `scan_subdirs`: with 1, it also goes into the folders inside
-- - `dir_source`: a function that gives the list of files of a folder, instead of [`dir`]. To
--   give it something extra, write `{function, extra}`
--
-- Returns:
-- 0, or what your function returned to stop. It is `W_BAD_PATH` if the folder cannot be read.
--
-- Your function gets the folder, and the entry of the file as [`dir`] gives it. It is also called for
-- each folder. What it returns says how to go on:
--
-- | Result | What happens |
-- | --- | --- |
-- | 0 | It goes on |
-- | `W_SKIP_DIRECTORY` | It goes on, but not into this folder |
-- | Anything else | It stops, and [`walk_dir`] returns this |
--
-- Example:
-- ```
-- function show(sequence folder, sequence item)
-- 	if find('d', item[D_ATTRIBUTES]) then
-- 		if item[D_NAME] == ".git" then
-- 			return W_SKIP_DIRECTORY
-- 		end if
-- 	elsif fileext(item[D_NAME]) == "txt" then
-- 		printf(1, "%s%s%s: %d bytes\n", {folder, SLASH, item[D_NAME], item[D_SIZE]})
-- 	end if
-- 	return 0
-- end function
--
-- walk_dir(".", show, 1)
-- ```
--
-- See Also:
-- [`dir`], [`dir_size`]

public function walk_dir(sequence path_name, object your_function, integer scan_subdirs = types:FALSE, object dir_source = types:NO_ROUTINE_ID)
	object d, abort_now
	object orig_func
	sequence user_data = {path_name, 0}
	object source_orig_func
	object source_user_data = ""
	
	orig_func = your_function
	if sequence(your_function) then
		user_data = append(user_data, your_function[2])
		your_function = your_function[1]
	end if
	
	source_orig_func = dir_source
	if sequence(dir_source) then
		source_user_data = dir_source[2]
		dir_source = dir_source[1]
	end if

	-- get the full directory information
	if not equal(dir_source, types:NO_ROUTINE_ID) then
		if not sequence(source_orig_func) then
			d = call_func(dir_source, {path_name})
		else
			d = call_func(dir_source, {path_name, source_user_data})
		end if
		
	elsif equal(my_dir, DEFAULT_DIR_SOURCE) then
		d = machine_func(M_DIR, path_name)
	else
		d = call_func(my_dir, {path_name})
	end if
	if atom(d) then
		return W_BAD_PATH
	end if
	
	-- trim any trailing blanks or '\' '/' characters from the path
	ifdef not UNIX then
		path_name = match_replace('/', path_name, '\\')
	end ifdef
	path_name = text:trim_tail(path_name, {' ', SLASH, '\n'})
	user_data[1] = path_name
	
	for i = 1 to length(d) do
		if eu:find(d[i][D_NAME], {".", ".."}) then
			continue
		end if
		
		user_data[2] = d[i]
		abort_now = call_func(your_function, user_data)
		if not find(abort_now, {0, W_SKIP_DIRECTORY}) then
			return abort_now
		end if
		
		if eu:find('d', d[i][D_ATTRIBUTES]) then
			-- a directory
			if scan_subdirs and abort_now != W_SKIP_DIRECTORY then
				abort_now = walk_dir(path_name & SLASH & d[i][D_NAME],
									 orig_func, scan_subdirs, source_orig_func)
				
				if not equal(abort_now, 0) and 
				   not equal(abort_now, W_BAD_PATH) then
					-- allow BAD PATH, user might delete a file or directory 
					return abort_now
				end if
			end if
		end if
	end for
	return 0
end function

--**
-- Makes a folder.
--
-- Parameters:
-- - `name`: the folder
-- - `mode`: on Linux and macOS, who can do what with it. 448 is everything for the user, and
--   nothing for others
-- - `mkparent`: with 1, the folders that it is in are made too if they do not exist
--
-- Returns:
-- 1 if it was made. It is 0 if not, also if it is there already.
--
-- Example:
-- ```
-- ? create_directory("letters/2027/january")           -- 1
-- ? create_directory("letters/2027/january")           -- 0
-- ? create_directory("photos/2027/january", , 0)       -- 0
-- ```
--
-- See Also:
-- [`remove_directory`], [`file_exists`]

public function create_directory(sequence name, integer mode=448, integer mkparent = 1)
	atom pname, ret
	integer pos

	if length(name) = 0 then
		return 0 -- failed
	end if
	
	-- Remove any trailing slash. Windows takes both kinds.
	if find(name[$], SLASH & "/") then
		name = name[1 .. $-1]
	end if
	
	if mkparent != 0 then
		pos = length(name)
		while pos > 0 and not find(name[pos], SLASH & "/") do
			pos -= 1
		end while
		if pos != 0 then
			ret = create_directory(name[1.. pos-1], mode, mkparent)
		end if
	end if
	
	pname = machine:allocate_string(name)

	ifdef UNIX then
		ret = not c_func(xCreateDirectory, {pname, mode})
	elsifdef WINDOWS then
		ret = c_func(xCreateDirectory, {pname, 0})
		mode = mode -- get rid of not used warning
	end ifdef

	machine:free(pname)
	return ret
end function

--**
-- Makes an empty file. A file that exists is made empty.
--
-- Parameters:
-- - `name`: the file
--
-- Returns:
-- 1 if it worked, or 0.
--
-- See Also:
-- [`write_file`], [`temp_file`]

public function create_file(sequence name)
	integer fh = open(name, "wb")
	integer ret = (fh != -1)
	if ret then
		close(fh)
	end if
	return ret
end function

--**
-- Deletes a file. It does not go to the recycle bin.
--
-- Parameters:
-- - `name`: the file
--
-- Returns:
-- 1 if it was deleted. It is 0 if not, also if there was no such file.
--
-- Example:
-- ```
-- create_file("old.txt")
-- ? delete_file("old.txt")      -- 1
-- ? delete_file("old.txt")      -- 0
-- ```
--
-- See Also:
-- [`remove_directory`], [`clear_directory`]

public function delete_file(sequence name)

	atom pfilename = machine:allocate_string(name)
	integer success = c_func(xDeleteFile, {pfilename})
		
	ifdef UNIX then
		success = not success
	end ifdef
	
	machine:free(pfilename)

	return success
end function

--**
-- Gives the folder in which the program works, with a slash at its end.
--
-- Parameters:
-- - `drive_id`: on Windows, the letter of a drive, such as `'D'`. Each drive has such a folder. Without it, it
--   is the drive that you are on
--
-- Example:
-- ```
-- ? curdir()      -- such as "C:\\Users\\ann\\notes\\"
-- ```
--
-- See Also:
-- [`current_dir`], [`init_curdir`]

public function curdir(integer drive_id = 0)

    sequence lCurDir
	ifdef not LINUX then
	    sequence lOrigDir = ""
	    sequence lDrive
	
	    if t_alpha(drive_id) then
		    lOrigDir =  current_dir()
		    lDrive = "  "
		    lDrive[1] = drive_id
		    lDrive[2] = ':'
		    if chdir(lDrive) = 0 then
		    	lOrigDir = ""
		    end if
		end if
	end ifdef
    
    lCurDir = current_dir()
	ifdef not LINUX then
		if length(lOrigDir) > 0 then
	    	chdir(lOrigDir[1..2])
	    end if
	end ifdef

	-- Ensure that it ends in a path separator.
	if (lCurDir[$] != SLASH) then
		lCurDir &= SLASH
	end if
	
	return lCurDir
end function

sequence InitCurDir = curdir() -- Capture the original PWD

--**
-- Gives the folder in which the program worked when it started, with a slash at its end. You can go
-- back to it after [`chdir`].
--
-- See Also:
-- [`current_dir`]

public function init_curdir()
	return InitCurDir
end function

--- TODO
--- copy_directory( srcpath, destpath, structonly = 0)

--**
-- Deletes the files in a folder. The folders stay.
--
-- Parameters:
-- - `path`: the folder
-- - `recurse`: with 1, which is the default, the files in the folders inside it are deleted too. A link
--   to another folder stays, and so do the files there
--
-- Returns:
-- 0 if something could not be deleted, or if there is no such folder. If all went well it is a
-- number above 0: how many files were deleted, plus how many folders it was in.
--
-- Example:
-- ```
-- create_directory("old/older")
-- create_file("old/a.txt")
-- create_file("old/older/b.txt")
-- ? clear_directory("old")      -- 4
-- ```
--
-- See Also:
-- [`remove_directory`], [`delete_file`]

public function clear_directory(sequence path, integer recurse = 1)
	object files
	integer ret

	if length(path) > 0 then
		if path[$] = SLASH then
			path = path[1 .. $-1]
		end if
	end if
	
	if length(path) = 0 then
		return 0 -- Nothing specified to clear. Not safe to assume anything.
		         -- (btw, not allowed to clear root directory)
	end if
	ifdef WINDOWS then
		if length(path) = 2 then
			if path[2] = ':' then
				return 0 -- nothing specified to delete
			end if
		end if
	end ifdef

	
	files = dir(path)
	if atom(files) then
		return 0
	end if
	
	ifdef WINDOWS then
		if length( files ) < 3 then
			return 0 -- Supplied name was not a directory
		end if
		if not equal(files[1][D_NAME], ".") then
			return 0 -- Supplied name was not a directory
		end if
		if not eu:find('d', files[1][D_ATTRIBUTES]) then
			return 0 -- Supplied name was not a directory
		end if
	elsedef
		if length( files ) < 2 then
			return 0 -- not a directory
		end if
	end ifdef
	
	ret = 1
	path &= SLASH

	for i = 1 to length(files) do
		sequence name = files[i][D_NAME]
		if find(name, {".", ".."}) then
			continue
		end if
		if eu:find('d', files[i][D_ATTRIBUTES]) then
			if recurse and not is_link(path & name, files[i][D_ATTRIBUTES]) then
				integer cnt = clear_directory(path & name, recurse)
				if cnt = 0 then
					return 0
				end if
				ret += cnt
			end if
		else
			if delete_file(path & name) = 0 then
				return 0
			end if
			ret += 1
		end if
	end for
	return ret
end function

-- Is this folder a link to another one?
function is_link(sequence name, sequence attributes)
	ifdef UNIX then
		attributes = attributes
		atom pname = machine:allocate_string(name), buffer = machine:allocate(16)
		atom size = c_func(xReadLink, {pname, buffer, 16})
		machine:free(pname)
		machine:free(buffer)
		return size != -1
	elsedef
		name = name
		return eu:find('R', attributes) != 0
	end ifdef
end function

-- Removes a link to a folder, and not what is in that folder. An empty folder goes too. It is 0
-- if there is a folder with something in it.
function remove_link(sequence name)
	ifdef UNIX then
		return delete_file(name) -- this cannot delete a folder
	elsifdef WINDOWS then
		atom pname = machine:allocate_string(name)
		integer ret = c_func(xRemoveDirectory, {pname})
		machine:free(pname)
		return ret != 0
	end ifdef
end function

--**
-- Removes a folder.
--
-- Parameters:
-- - `dir_name`: the folder
-- - `force`: with 1, everything in it is deleted too. With 0, only an empty folder is removed. Of
--   a link to another folder, only the link is deleted
--
-- Returns:
-- 1 if it worked, or 0.
--
-- Example:
-- ```
-- create_directory("old")
-- create_file("old/a.txt")
-- ? remove_directory("old")         -- 0
-- ? remove_directory("old", 1)      -- 1
-- ```
--
-- See Also:
-- [`create_directory`], [`clear_directory`]

public function remove_directory(sequence dir_name, integer force=0)
	atom pname, ret
	object files
	integer D_NAME = 1, D_ATTRIBUTES = 2
	
	-- Remove any trailing slash
 	if length(dir_name) > 0 then
		if dir_name[$] = SLASH then
			dir_name = dir_name[1 .. $-1]
		end if
	end if
	
	if length(dir_name) = 0 then
		return 0	-- nothing specified to delete.
		            -- (not allowed to delete root directory btw)
	end if
	
	ifdef WINDOWS then
		if length(dir_name) = 2 then
			if dir_name[2] = ':' then
				return 0 -- nothing specified to delete
			end if
		end if
	end ifdef

	files = dir(dir_name)
	if atom(files) then
		return 0
	end if
	if length( files ) < 2 then
		return 0	-- Supplied dir_name was not a directory
	end if
	ifdef WINDOWS then
	
		if not equal(files[1][D_NAME], ".") then
			return 0 -- Supplied name was not a directory
		end if
		if not eu:find('d', files[1][D_ATTRIBUTES]) then
			return 0 -- Supplied name was not a directory
		end if
		if length(files) > 2 then
			if not force then
				return 0 -- Directory is not already emptied.
			end if
		end if
	elsedef
		if not force then
			for i = 1 to length(files) do
				if not find(files[i][D_NAME], {".", ".."}) then
					return 0 -- Directory is not already emptied.
				end if
			end for
		end if
	end ifdef
	
	dir_name &= SLASH
	ifdef WINDOWS then
		for i = 3 to length(files) do
			if eu:find('d', files[i][D_ATTRIBUTES]) then
				ret = remove_link(dir_name & files[i][D_NAME])
				if not ret then
					ret = remove_directory(dir_name & files[i][D_NAME] & SLASH, force)
				end if
			else
				
				ret = delete_file(dir_name & files[i][D_NAME])
			end if
			if not ret then
				return 0
			end if

		end for
	elsedef
		for i = 1 to length(files) do
			if find( files[i][D_NAME], {".",".."}) then
				continue
			end if
			if eu:find('d', files[i][D_ATTRIBUTES]) then
				ret = remove_link(dir_name & files[i][D_NAME])
				if not ret then
					ret = remove_directory(dir_name & files[i][D_NAME] & SLASH, force)
				end if
			else
				ret = delete_file(dir_name & files[i][D_NAME])
			end if
			if not ret then
				return 0
			end if
		end for
	end ifdef
	pname = machine:allocate_string(dir_name)
	ret = c_func(xRemoveDirectory, {pname})
	ifdef UNIX then
			ret = not ret 
	end ifdef
	machine:free(pname)
	return ret
end function


--****
-- ## Names and paths

public enum
	PATH_DIR,
	PATH_FILENAME,
	PATH_BASENAME,
	PATH_FILEEXT,
	PATH_DRIVEID

--**
-- Divides a path into its parts.
--
-- Parameters:
-- - `path`: the path. The file does not have to exist
-- - `std_slash`: a slash to write in the folder instead of the ones that are there. -1 is the one
--   of this system
--
-- Returns:
-- A sequence of five texts:
--
-- | Element | What it is | For `C:\docs\note.txt` |
-- | --- | --- | --- |
-- | `PATH_DIR` | The folder | `C:\docs` |
-- | `PATH_FILENAME` | The name | `note.txt` |
-- | `PATH_BASENAME` | The name without its extension | `note` |
-- | `PATH_FILEEXT` | The extension | `txt` |
-- | `PATH_DRIVEID` | The letter of the drive, on Windows | `C` |
--
-- If you need only one of them, there is a function for each.
--
-- Example:
-- ```
-- ? pathinfo("/docs/note.txt")      -- {"/docs", "note.txt", "note", "txt", ""}
-- ? pathinfo("note")                -- {"", "note", "note", "", ""}
-- ```
--
-- See Also:
-- [`dirname`], [`filename`], [`filebase`], [`fileext`], [`driveid`]

public function pathinfo(sequence path, integer std_slash = 0)
	integer slash, period, ch
	sequence dir_name, file_name, file_ext, file_full, drive_id

	dir_name  = ""
	file_name = ""
	file_ext  = ""
	file_full = ""
	drive_id  = ""

	slash = 0
	period = 0

	for i = length(path) to 1 by -1 do
		ch = path[i]
		if period = 0 and ch = '.' then
			period = i
		elsif eu:find(ch, SLASHES) then
			slash = i
			exit
		end if
	end for

	if slash > 0 then
		dir_name = path[1..slash-1]
		
		ifdef not UNIX then
			-- The drive id is also reported separately, but it stays part
			-- of dir_name so that the directory remains usable (ticket 870).
			ch = eu:find(':', dir_name)
			if ch != 0 then
				drive_id = dir_name[1..ch-1]
			end if
		end ifdef
	end if
	if period > 0 then
		file_name = path[slash+1..period-1]
		file_ext = path[period+1..$]
		file_full = file_name & '.' & file_ext
	else
		file_name = path[slash+1..$]
		file_full = file_name
	end if
	
	if std_slash != 0 then
		if std_slash < 0 then
			std_slash = SLASH
			ifdef UNIX then
			sequence from_slash = "\\"
			elsedef
			sequence from_slash = "/"
			end ifdef
			dir_name = search:match_replace(from_slash, dir_name, std_slash)
		else
			dir_name = search:match_replace("\\", dir_name, std_slash)
			dir_name = search:match_replace("/", dir_name, std_slash)
		end if
	end if

	return {dir_name, file_full, file_name, file_ext, drive_id }
end function

--**
-- Gives the folder in a path, as it is written there.
--
-- Parameters:
-- - `path`: the path
-- - `pcd`: with 1, you get `"."` if there is no folder in it
--
-- Example:
-- ```
-- ? dirname("/docs/note.txt")      -- "/docs"
-- ? dirname("note.txt")            -- ""
-- ? dirname("note.txt", 1)         -- "."
-- ```
--
-- See Also:
-- [`pathname`], [`pathinfo`]

public function dirname(sequence path, integer pcd = 0)
	sequence data
	data = pathinfo(path)
	if pcd then
		if length(data[1]) = 0 then
			return "."
		end if
	end if
	return data[1]
end function

--**
-- Gives the folder that a file is in, as a full path. If the path has no folder, that is the one in
-- which the program works.
--
-- Parameters:
-- - `path`: the path
--
-- Example:
-- ```
-- ? pathname("note.txt") == current_dir()      -- 1
-- ? pathname("docs/note.txt")                  -- such as "C:\\Users\\ann\\docs"
-- ```
--
-- See Also:
-- [`dirname`], [`canonical_path`]

public function pathname(sequence path)
	sequence data
	integer stop
	
	data = canonical_path(path)
	stop = search:rfind(SLASH, data)
	
	return data[1 .. stop - 1]

end function

--**
-- Gives the name of the file in a path.
--
-- Parameters:
-- - `path`: the path
--
-- Example:
-- ```
-- ? filename("/docs/note.txt")      -- "note.txt"
-- ```
--
-- See Also:
-- [`filebase`], [`fileext`], [`pathinfo`]
  
public function filename(sequence path)
	sequence data

	data = pathinfo(path)

	return data[2]
end function

--**
-- Gives the name of the file in a path, without its extension.
--
-- Parameters:
-- - `path`: the path
--
-- Example:
-- ```
-- ? filebase("/docs/note.txt")      -- "note"
-- ? filebase("backup.tar.gz")       -- "backup.tar"
-- ```
--
-- See Also:
-- [`filename`], [`fileext`], [`pathinfo`]

public function filebase(sequence path)
	sequence data

	data = pathinfo(path)

	return data[3]
end function

--**
-- Gives the extension in a path: what comes after the last dot of the name.
--
-- Parameters:
-- - `path`: the path
--
-- Example:
-- ```
-- ? fileext("/docs/note.txt")      -- "txt"
-- ? fileext("/docs/note")          -- ""
-- ```
--
-- See Also:
-- [`filename`], [`filebase`], [`defaultext`], [`pathinfo`]

public function fileext(sequence path)
	sequence data
	data = pathinfo(path)
	return data[4]
end function
	
--**
-- Gives the letter of the drive in a path, on Windows. On other systems it is always empty.
--
-- Parameters:
-- - `path`: the path
--
-- Example:
-- ```
-- ? driveid("C:\\docs\\note.txt")      -- on Windows: "C"
-- ```
--
-- See Also:
-- [`pathinfo`]

public function driveid(sequence path)
	sequence data
	data = pathinfo(path)
	return data[5]
end function

--**
-- Adds an extension to a path, if it has none.
--
-- Parameters:
-- - `path`: the path
-- - `defext`: the extension
--
-- Example:
-- ```
-- ? defaultext("docs/note", "txt")         -- "docs/note.txt"
-- ? defaultext("docs/note.md", "txt")      -- "docs/note.md"
-- ```
--
-- See Also:
-- [`fileext`]

public function defaultext( sequence path, sequence defext)
	if length(defext) = 0 then
		return path
	end if
	
	for i = length(path) to 1 by -1 do
		if path[i] = '.' then
			-- There is a dot in the file name part
			return path
		end if
		if find(path[i], SLASHES) then
			if i = length(path) then
				-- No file name in supplied path
				return path
			else
				-- No dot in file name part.
				exit
			end if
		end if
	end for
	
	if defext[1] != '.' then
		path &= '.'
	end if
	
	return path & defext
end function

--**
-- Says whether a path is complete, so that it does not matter in which folder the program works.
--
-- Parameters:
-- - `filename`: the path
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? absolute_path("/docs/note.txt")       -- 1
-- ? absolute_path("docs/note.txt")        -- 0
-- ? absolute_path("../note.txt")          -- 0
-- ? absolute_path("C:\\docs\\note.txt")   -- on Windows: 1
-- ```
--
-- See Also:
-- [`canonical_path`]

public function absolute_path(sequence filename)
	if length(filename) = 0 then
		return 0
	end if
	
	if eu:find(filename[1], SLASHES) then
		return 1
	end if
	
	ifdef WINDOWS then
		if length(filename) = 1 then
			return 0
		end if
		
		if filename[2] != ':' then
			return 0
		end if
		
		if length(filename) < 3 then
			return 0
		end if
		
		if eu:find(filename[3], SLASHES) then
			return 1
		end if
	end ifdef
	return 0
end function


public enum
	AS_IS = 0, TO_LOWER = 1, CORRECT = 2, TO_SHORT = 4

ifdef WINDOWS then
	constant starting_current_dir = machine_func(M_CURRENT_DIR)
	constant system_drive_case = and_bits(and_bits('a',not_bits('A')),starting_current_dir[1]) -- 32 if lower case, 0 if upper case.
end ifdef

public type case_flagset_type(integer x)
	return x >= AS_IS and x < 2*TO_SHORT
end type


--**
-- Makes a path complete, and as simple as it can be.
--
-- Parameters:
-- - `path_in`: the path. The file does not have to exist
-- - `directory_given`: with 1, it is a folder, and the result has a slash at its end
-- - `case_flags`: what to do with capitals
--
-- | `case_flags` | What happens |
-- | --- | --- |
-- | `AS_IS` | They stay as you wrote them |
-- | `TO_LOWER` | Everything becomes small |
-- | `CORRECT` | They become as they are on the disk |
-- | `CORRECT + TO_LOWER` | The same, and what does not exist becomes small |
-- | `TO_SHORT` | On Windows, each part that has a short name gets that |
--
-- `.` and `..` are worked out, a `~` at the start becomes the home folder of the user, and quotes around
-- the path are removed. On Windows each `/` becomes `\`.
--
-- Example:
-- ```
-- ? canonical_path("a/../note.txt") == curdir() & "note.txt"      -- 1
-- ? canonical_path("~/note.txt")                                  -- such as "/home/ann/note.txt"
-- ? canonical_path("c:/program files", , CORRECT)                 -- on Windows: "C:\\Program Files"
-- ```
--
-- See Also:
-- [`abbreviate_path`], [`absolute_path`]
public function canonical_path(sequence path_in, integer directory_given = 0, case_flagset_type case_flags = AS_IS)
	
    sequence lPath = ""
    integer lPosA = -1
    integer lPosB = -1
    sequence lLevel = ""
    object lHome
    path_in = path_in
    
	ifdef UNIX then
		lPath = path_in
	elsedef
	    sequence lDrive
	    -- Replace unix style separators with Windows style
	    lPath = match_replace("/", path_in, SLASH)
	end ifdef

    -- Strip off any enclosing quotes.
    if (length(lPath) > 2 and lPath[1] = '"' and lPath[$] = '"') then
        lPath = lPath[2..$-1]
	end if

    -- Replace any leading tilde with 'HOME' directory.
    if (length(lPath) > 0 and lPath[1] = '~') then
    	-- Not common but can be set on Windows
		lHome = getenv("HOME")
		ifdef WINDOWS then
			if atom(lHome) then
				lHome = getenv("HOMEDRIVE") & getenv("HOMEPATH")
			end if
		end ifdef
		
		if lHome[$] != SLASH then
			lHome &= SLASH
		end if
		
		if length(lPath) > 1 and lPath[2] = SLASH then
			lPath = lHome & lPath[3 .. $]
		else
			lPath = lHome & lPath[2 .. $]
		end if
    end if

	ifdef WINDOWS then
		-- Strip off any drive letter attached.
	    if ( (length(lPath) > 1) and (lPath[2] = ':' ) ) then
			lDrive = lPath[1..2]
			lPath = lPath[3..$]
		else
			lDrive = driveid(current_dir()) & ':'
		end if
	end ifdef

	sequence wildcard_suffix
	integer first_wildcard_at = find_first_wildcard( lPath )
	if first_wildcard_at then
		integer last_slash = search:rfind( SLASH, lPath, first_wildcard_at )
		if last_slash then
			wildcard_suffix = lPath[last_slash..$]
			lPath = remove( lPath, last_slash, length( lPath ) )
		else
			wildcard_suffix = lPath
			lPath = ""
		end if
	else
		wildcard_suffix = ""
	end if
	
	-- If a relative path, prepend the PWD of the appropriate drive.
	if ((length(lPath) = 0) or not find(lPath[1], "/\\")) then
		ifdef UNIX then
			lPath = curdir() & lPath
		elsedef
			if (length(lDrive) = 0) then
				lPath = curdir() & lPath
			else
				lPath = curdir(lDrive[1]) & lPath
			end if
			-- Strip of the drive letter if it got attached again.
			if ( (length(lPath) > 1) and (lPath[2] = ':' ) ) then
				if (length(lDrive) = 0) then
					lDrive = lPath[1..2]
				end if
				lPath = lPath[3..$]
			end if
		end ifdef		
	end if

	-- If the input is supposed to be a directory, ensure it ends in a path separator.
	if ((directory_given != 0) and (lPath[$] != SLASH) ) then
		lPath &= SLASH
	end if
	
	-- Replace all instances of "/./" with "/"
	lLevel = SLASH & '.' & SLASH
	lPosA = 1
	while( lPosA != 0 ) with entry do
		lPath = eu:remove(lPath, lPosA, lPosA + 1)
		
	  entry
		lPosA = match(lLevel, lPath, lPosA )
	end while
	
	-- Replace all instances of "X/Y/../" with "X/"
	lLevel = SLASH & ".." & SLASH
	
	lPosB = 1
	while( lPosA != 0 ) with entry do
		-- Locate preceding directory separator.
		lPosB = lPosA-1
		while((lPosB > 0) and (lPath[lPosB] != SLASH)) do
			lPosB -= 1
		end while
		if (lPosB <= 0) then
			lPosB = 1
		end if
		lPath = eu:remove(lPath, lPosB, lPosA + 2)
		
	  entry
		lPosA = match(lLevel, lPath, lPosB )
	end while
	
	if case_flags = TO_LOWER then
		lPath = lower( lPath )
	
	elsif case_flags != AS_IS then
		sequence sl = find_all(SLASH,lPath) -- split apart lPath
		integer short_name = and_bits(TO_SHORT,case_flags)=TO_SHORT
		integer correct_name = and_bits(case_flags,CORRECT)=CORRECT
		integer lower_name = and_bits(TO_LOWER,case_flags)=TO_LOWER
		if lPath[$] != SLASH then
			sl = sl & {length(lPath)+1}
		end if

		for i = length(sl)-1 to 1 by -1 label "partloop" do
			ifdef WINDOWS then
				sequence part = lDrive & lPath[1..sl[i]-1]
			elsedef
				sequence part = lPath[1..sl[i]-1]
			end ifdef
			
			object list = dir( part & SLASH )
			sequence supplied_name = lPath[sl[i]+1..sl[i+1]-1]
			
			if atom(list) then
				if lower_name then
					lPath = part & lower(lPath[sl[i]..$])
				end if
				continue
			end if
				
			-- check for a case sensitive match
			for j = 1 to length(list) do
				sequence read_name = list[j][D_NAME]
				if equal(read_name, supplied_name) then
					if short_name and sequence(list[j][D_ALTNAME]) then
						lPath = lPath[1..sl[i]] & list[j][D_ALTNAME] & lPath[sl[i+1]..$]
						sl[$] = length(lPath)+1
					end if
					continue "partloop"
				end if
			end for
				
			-- the only way we get in this block is when the entity above is on
			-- a case-insensitive file system.  
			for j = 1 to length(list) do
				sequence read_name = list[j][D_NAME]
				if equal(lower(read_name), lower(supplied_name)) then
					if short_name and sequence(list[j][D_ALTNAME]) then
						lPath = lPath[1..sl[i]] & list[j][D_ALTNAME] & lPath[sl[i+1]..$]
						sl[$] = length(lPath)+1
					end if
					if correct_name then
						lPath = lPath[1..sl[i]] & read_name & lPath[sl[i+1]..$]
					end if
					continue "partloop"
				end if
			end for
				
			-- Entitiy doesn't exist.  Change the remaining to lowercase
			-- if requested with case_flags.
			if and_bits(TO_LOWER,case_flags) then
				lPath = lPath[1..sl[i]-1] & lower(lPath[sl[i]..$])
			end if
			exit
		end for
		if and_bits(case_flags,or_bits(CORRECT,TO_LOWER))=TO_LOWER and length(lPath) then
			lPath = lower(lPath)
		end if
	end if
	
	ifdef WINDOWS then
		if and_bits(CORRECT,case_flags) then
			-- must use if-block to handle non-ASCII correctly...
			if or_bits(system_drive_case,'A') = 'a' then
				lDrive = lower(lDrive)
			else
				lDrive = upper(lDrive)
			end if
		elsif and_bits(TO_LOWER,case_flags) then
			lDrive = lower(lDrive)
		end if
		lPath = lDrive & lPath
	end ifdef
	
	return lPath & wildcard_suffix
end function


-- Change the parts of s to lower case that exist on a case insensitive file 
-- system.
--
--        
function fs_case(sequence s)
	-- Bugs:
	-- Normally Windows is insensitive and others are sensitive.  
	-- On the other hand:
	--        EXT2 filesystem mounted on Windows is case sensitive.
	--        OS X's filesystems may be insensitive.
	--        SMB filesystems mounted on UNIX are insensitive.
	ifdef WINDOWS then
		return lower(s)
	elsedef
		return s
	end ifdef
end function


--**
-- Makes a path shorter, for a message on the screen.
--
-- Parameters:
-- - `orig_path`: the path. The file does not have to exist
-- - `base_paths`: folders that can be left out if the path starts with one of them
--
-- It leaves out the folder in which the program works. If that is not possible it tries `..`, and
-- if that is not shorter either, you get the path back as it was.
--
-- Example:
-- ```
-- ? abbreviate_path(curdir() & "note.txt")              -- "note.txt"
-- ? abbreviate_path("/docs/note.txt", {"/docs"})        -- "note.txt"
-- ```
--
-- See Also:
-- [`canonical_path`]

public function abbreviate_path(sequence orig_path, sequence base_paths = {})
	sequence expanded_path

	-- Get full path of the parameter
	expanded_path = canonical_path(orig_path)
	
	-- Add the current directory onto the list of base search paths.
	base_paths = append(base_paths, curdir())
	
	for i = 1 to length(base_paths) do
		base_paths[i] = canonical_path(base_paths[i], 1) -- assume each base path is meant to be a directory.
	end for
	
	-- normalize for OSes with case insensitive filesystems
	-- by setting all to lowercase
	base_paths = fs_case(base_paths)
	sequence lowered_expanded_path = fs_case(expanded_path)
	
	-- The first pass is to see if the parameter begins with any of the base paths.
	for i = 1 to length(base_paths) do
		if search:begins(base_paths[i], lowered_expanded_path) then
			-- Found one, so strip it off and return the remainder.
			return expanded_path[length(base_paths[i]) + 1 .. $]
		end if
	end for
	
	-- Second pass is to try and find the given path, relative to the current directory.
	ifdef WINDOWS then
		-- If not on same drive just return what was supplied.
		if not equal(base_paths[$][1], lowered_expanded_path[1]) then
			return orig_path
		end if
	end ifdef
	
	-- Separate the current dir into its component directories.
	base_paths = stdseq:split(base_paths[$], SLASH)
	-- Separate full given path into its components.
	expanded_path = stdseq:split(expanded_path, SLASH)
	lowered_expanded_path = ""
	
	-- locate where the two paths begin to get different.
	for i = 1 to math:min({length(expanded_path), length(base_paths) - 1}) do
		if not equal(fs_case(expanded_path[i]), base_paths[i]) then
			-- Create a new path by backing up from the current dir to
			-- the point of difference and tacking on the remainder of the
			-- parameter's path.
			expanded_path = repeat("..", length(base_paths) - i) & expanded_path[i .. $]
			expanded_path = stdseq:join(expanded_path, SLASH)
			if length(expanded_path) < length(orig_path) then
				-- If the result is actually smaller then we abbreviated it.
		  		return expanded_path
			end if
			exit
		end if
	end for
	
	-- If all else fails, just return the original data.
	return orig_path
end function

--**
-- Divides a path at each slash.
--
-- Parameters:
-- - `fname`: the path. Only the slash of this system counts: see [`SLASH`]
--
-- Example:
-- ```
-- ? split_path("/home/ann/note.txt")            -- on Linux: {"home", "ann", "note.txt"}
-- ? split_path("C:\\docs\\note.txt")            -- on Windows: {"C:", "docs", "note.txt"}
-- ```
--
-- See Also:
-- [`join_path`], [`pathinfo`]

public function split_path(sequence fname)
	return stdseq:split(fname, SLASH, 1)
end function

--**
-- Makes a path from its parts, with the slash of this system before each of them.
--
-- Parameters:
-- - `path_elements`: the parts. An empty one is left out
--
-- The path starts with a slash too, so this is for a complete path. On Windows the first part can be
-- a drive. For a path that starts from where you are, use [`join`] with [`SLASH`].
--
-- Example:
-- ```
-- ? join_path({"home", "ann", "note.txt"})          -- on Linux: "/home/ann/note.txt"
-- ? join_path({"C:", "docs", "note.txt"})           -- on Windows: "C:\\docs\\note.txt"
-- ```
--
-- See Also:
-- [`split_path`]

public function join_path(sequence path_elements)
	sequence fname = ""

	for i = 1 to length(path_elements) do
		sequence elem = path_elements[i]

		if length(elem) and elem[$] = SLASH then
			elem = elem[1..$ - 1]
		end if

		if length(elem) and elem[1] != SLASH then
			ifdef WINDOWS then
				if elem[$] != ':' then
					elem = SLASH & elem
				end if
			elsedef
				elem = SLASH & elem
			end ifdef
		end if

		fname &= elem
	end for

	return fname
end function

--****
-- ## Files

public enum
	FILETYPE_UNDEFINED = -1,
	FILETYPE_NOT_FOUND,
	FILETYPE_FILE,
	FILETYPE_DIRECTORY

--**
-- Says what there is under a name.
--
-- Parameters:
-- - `filename`: the name, without `*` or `?`
--
-- Returns:
-- One of these:
--
-- | Result | What it is |
-- | --- | --- |
-- | `FILETYPE_FILE` | A file |
-- | `FILETYPE_DIRECTORY` | A folder |
-- | `FILETYPE_NOT_FOUND` | Nothing. This is 0 |
-- | `FILETYPE_UNDEFINED` | There is a `*` or `?` in the name |
--
-- Example:
-- ```
-- ? file_type(current_dir()) = FILETYPE_DIRECTORY      -- 1
-- ? file_type("nothing.txt")                           -- 0
-- ```
--
-- See Also:
-- [`file_exists`], [`dir`]

public function file_type(sequence filename)
object dirfil
	if eu:find('*', filename) or eu:find('?', filename) then return FILETYPE_UNDEFINED end if
	
	ifdef WINDOWS then
		if length(filename) = 2 and filename[2] = ':' then
			filename &= "\\"
		end if
	end ifdef
	
	dirfil = dir(filename)
	if sequence(dirfil) then
		if length( dirfil ) > 1 or eu:find('d', dirfil[1][2]) or (length(filename)=3 and filename[2]=':') then
			return FILETYPE_DIRECTORY
		else
			return FILETYPE_FILE
		end if
	else
		return FILETYPE_NOT_FOUND
	end if
end function

--****
-- ## Copying, finding and measuring

public enum
	SECTORS_PER_CLUSTER,
	BYTES_PER_SECTOR,
	NUMBER_OF_FREE_CLUSTERS,
	TOTAL_NUMBER_OF_CLUSTERS

public enum
	TOTAL_BYTES,
	FREE_BYTES,
	USED_BYTES

public enum
	COUNT_DIRS,
	COUNT_FILES,
	COUNT_SIZE,
	COUNT_TYPES

public enum
	EXT_NAME,
	EXT_COUNT,
	EXT_SIZE

--**
-- Says whether there is a file or a folder with a name.
--
-- Parameters:
-- - `name`: the name
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- create_file("note.txt")
-- ? file_exists("note.txt")         -- 1
-- ? file_exists("nothing.txt")      -- 0
-- ```
--
-- See Also:
-- [`file_type`]

public function file_exists(object name)
	if atom(name) then
		return 0
	end if
	
	ifdef WINDOWS then
		atom pName = allocate_string(name)
		atom r = c_func(xGetFileAttributes, {pName})
		free(pName)

		return r > 0

	elsifdef UNIX then
		atom pName = machine:allocate_string(name)
		atom r = c_func(xGetFileAttributes, {pName, 0})
		machine:free(pName)

		return r = 0

	elsedef

		return sequence(dir(name))
	end ifdef
end function

--**
-- Gives the time at which a file was last changed.
--
-- Parameters:
-- - `fname`: the file
--
-- Returns:
-- A [`datetime`], or -1 if there is no such file.
--
-- Example:
-- ```
-- include std/datetime.e
--
-- create_file("note.txt")
-- object t = file_timestamp("note.txt")
-- if sequence(t) then
-- 	puts(1, datetime:format(t, "%Y-%m-%d %H:%M") & "\n")
-- end if
-- ```

public function file_timestamp(sequence fname)
	object d = dir(fname)
	if atom(d) then return -1 end if
	
	return datetime:new(d[1][D_YEAR], d[1][D_MONTH], d[1][D_DAY],
		d[1][D_HOUR], d[1][D_MINUTE], d[1][D_SECOND])
end function

--**
-- Copies a file.
--
-- Parameters:
-- - `src`: the file
-- - `dest`: the name of the copy, or the folder where it has to come
-- - `overwrite`: with 1, a file that is there already is replaced
--
-- Returns:
-- 1 if it worked, or 0.
--
-- Example:
-- ```
-- create_file("note.txt")
-- ? copy_file("note.txt", "copy.txt")         -- 1
-- ? copy_file("note.txt", "copy.txt")         -- 0
-- ? copy_file("note.txt", "copy.txt", 1)      -- 1
-- ```
--
-- See Also:
-- [`move_file`], [`rename_file`]

public function copy_file(sequence src, sequence dest, integer overwrite = 0)
	
	if length(dest) then
		if file_type( dest ) = FILETYPE_DIRECTORY then
			if dest[$] != SLASH then
				dest &= SLASH
			end if
			sequence info = pathinfo( src )
			dest &= info[PATH_FILENAME]
		end if
	end if
	
	ifdef WINDOWS then
		atom psrc = allocate_string(src)
		atom pdest = allocate_string(dest)
		integer success = c_func(xCopyFile, {psrc, pdest, not overwrite})
		free({pdest, psrc})
		
	elsedef
		integer success = 0
		object src_list = dir(src)
		if sequence(src_list) and length(src_list) = 1 and not find('d',src_list[1][D_ATTRIBUTES]) then
			object dest_list = dir(dest)
			if (overwrite and sequence(dest_list) and length(dest_list) = 1 and not find('d',dest_list[1][D_ATTRIBUTES])) 
				or not file_exists( dest ) then
				atom
					in  = open( src, "rb", 1 )
				if in != -1 then
					integer out = open( dest, "wb" )
					if out = -1 then
						return 0
					end if
					integer byte
					while byte != -1 with entry do
						puts( out, byte )
					entry
						byte = getc( in )
					end while
					success = 1
					close( out )
				end if
			end if
		end if
		
	end ifdef

	return success

end function

--**
-- Gives a file or a folder another name. It can be in another folder, on the same drive.
--
-- Parameters:
-- - `old_name`: the file or folder
-- - `new_name`: its new name
-- - `overwrite`: with 1, a file that is there already is replaced. If something goes wrong, that
--   one is put back
--
-- Returns:
-- 1 if it worked, or 0.
--
-- Example:
-- ```
-- create_file("first.txt")
-- ? rename_file("first.txt", "second.txt")      -- 1
-- ? file_exists("first.txt")                    -- 0
-- ```
--
-- See Also:
-- [`move_file`], [`copy_file`]

public function rename_file(sequence old_name, sequence new_name, integer overwrite=0)
	atom psrc, pdest, ret
	sequence tempfile = ""

	if not overwrite then
		if file_exists(new_name) then
			return 0
		end if
	else
		if file_exists(new_name) then
			tempfile = temp_file(new_name)
			ret = move_file(new_name, tempfile)
		end if
	end if
	
	
	psrc = machine:allocate_string(old_name)
	pdest = machine:allocate_string(new_name)
	ret = c_func(xMoveFile, {psrc, pdest})
		
	ifdef UNIX then
		ret = not ret 
	end ifdef
		
	machine:free({pdest, psrc})
	
	if overwrite then
		if not ret then
			if length(tempfile) > 0 then
				-- rename was unsuccessful so restore from tempfile
				ret = move_file(tempfile, new_name)
			end if
		end if
		delete_file(tempfile)
	end if
	
	return ret
end function

ifdef LINUX then
			ifdef BITS32 then
				constant
					STAT_ST_BLKSIZE = 48,
					SIZEOF_STAT     = 88,
					$
			elsedef
				constant
					STAT_ST_BLKSIZE = 88,
					SIZEOF_STAT     = 144,
					$
			end ifdef
	
elsifdef UNIX then
		ifdef OSX then
			ifdef BITS32 then
				constant
					STAT_ST_BLKSIZE = 76,
					SIZEOF_STAT     = 108,
					$
			elsedef
				constant
					STAT_ST_BLKSIZE = 112,
					SIZEOF_STAT     = 144,
					$
			end ifdef
		elsifdef FREEBSD then
			ifdef BITS32 then
				constant
					STAT_ST_BLKSIZE = 64,
					SIZEOF_STAT     = 96,
					$
			elsedef
				constant
					STAT_ST_BLKSIZE = 88,
					SIZEOF_STAT     = 120,
					$
			end ifdef
		elsifdef OPENBSD then
			constant
				STAT_ST_BLKSIZE = 72,
				SIZEOF_STAT     = 112,
				$
		elsifdef NETBSD then
			constant
				STAT_ST_BLKSIZE = 80,
				SIZEOF_STAT     = 100,
				$
			stat_t_offset = 80
			stat_buf_size = 100
		end ifdef
end ifdef

ifdef UNIX then
	enum
		STAT_DEV,
		STAT_BLKSIZE,
		STAT_RETURN,
		$
	
	constant
		STAT_ST_DEV = 0
	
	function stat( sequence src )
		atom psrc = machine:allocate_string( src, 1 )
		atom psrcbuf = machine:allocate( SIZEOF_STAT, 1 )
		sequence stat_result = repeat( 0, STAT_RETURN )
		ifdef LINUX then
			stat_result[STAT_RETURN] = c_func(xStatFile, {STAT_VER, psrc, psrcbuf})
		elsedef
			stat_result[STAT_RETURN] = c_func(xStatFile, {psrc, psrcbuf})
		end ifdef
		if stat_result[STAT_RETURN] then
			return stat_result -- there is nothing in psrcbuf then
		end if
		ifdef OSX or FREEBSD then
			stat_result[STAT_DEV] = peek4u( psrcbuf + STAT_ST_DEV )
		elsedef
			stat_result[STAT_DEV]    = peek8u( psrcbuf + STAT_ST_DEV )
		end ifdef
		ifdef FREEBSD then
			stat_result[STAT_BLKSIZE] = peek4u( psrcbuf + STAT_ST_BLKSIZE )
		elsedef
			stat_result[STAT_BLKSIZE] = peek_pointer( psrcbuf + STAT_ST_BLKSIZE )
		end ifdef
		return stat_result
	end function
end ifdef

--**
-- Moves a file to another folder. On Linux and macOS it can also go to another disk.
--
-- Parameters:
-- - `src`: the file
-- - `dest`: its new place, with the name that it gets there
-- - `overwrite`: with 1, a file that is there already is replaced. If something goes wrong, that
--   one is put back
--
-- Returns:
-- 1 if it worked, or 0.
--
-- Example:
-- ```
-- create_file("first.txt")
-- create_directory("done")
-- ? move_file("first.txt", "done/first.txt")      -- 1
-- ```
--
-- See Also:
-- [`rename_file`], [`copy_file`]
public function move_file(sequence src, sequence dest, integer overwrite=0)
	atom psrc = 0, pdest = 0, ret
	sequence tempfile = ""
	if not file_exists(src) then
		return 0
	end if
	
	if not overwrite then
		if file_exists( dest ) then
			return 0
		end if
	end if

	ifdef UNIX then
		sequence src_result, dest_result
		src_result = stat( src )
		ret = src_result[STAT_RETURN]
		if ret then
			return 0
		end if
		
		dest_result = stat( dest )
		ret = dest_result[STAT_RETURN]
		if ret then
			-- Assume destination doesn't exist
			atom pdir
			if length(dirname(dest)) = 0 then
				dest_result = stat( current_dir() )
			else
				dest_result = stat( dirname( dest ) )
			end if
			ret = dest_result[STAT_RETURN]
		end if
		
		if not ret and dest_result[STAT_DEV] != src_result[STAT_DEV] then
			-- on different filesystems, can not use rename
			-- fall back on copy&delete
			if copy_file(src, dest, overwrite) then
				return delete_file(src)
			else			    
 			    return 0
 			end if
		end if
		
	end ifdef
	
	psrc  = machine:allocate_string(src, 1)
	pdest = machine:allocate_string(dest, 1)
	

	if overwrite then
		-- return value is ignored, we don't care if it existed or not
		tempfile = temp_file(dest)
		move_file(dest, tempfile)
	end if
	
	ret = c_func(xMoveFile, {psrc, pdest})
	
	ifdef UNIX then
		ret = not ret
	end ifdef
	
	if overwrite then
		if not ret then
			-- move was unsuccessful so restore tempfile
			move_file(tempfile, dest)
		end if
		delete_file(tempfile)
	end if
	return ret
end function


--**
-- Gives the size of a file, in bytes.
--
-- Parameters:
-- - `filename`: the file
--
-- Returns:
-- The size, or -1 if there is no such file. For a folder it says nothing useful: see [`dir_size`].
--
-- Example:
-- ```
-- include std/io.e
--
-- write_file("note.txt", "hello")
-- ? file_length("note.txt")         -- 5
-- ? file_length("nothing.txt")      -- -1
-- ```
--
-- See Also:
-- [`dir_size`], [`dir`]

public function file_length(sequence filename)
	object list
	list = dir(filename)
	if atom(list) or length(list) = 0 then
		return -1
	end if
	return list[1][D_SIZE]
end function

--**
-- Looks for a file in a number of folders.
--
-- Parameters:
-- - `filename`: the file. If it is a complete path, you get it back at once
-- - `search_list`: the folders, as a sequence, or as one text with [`PATHSEP`] between them
-- - `subdir`: a folder in each of these. If you give it, the file is looked for there
--
-- Returns:
-- The complete path of the first one that is found. If there is none, you get `filename` back.
--
-- Without a `search_list`, it looks in these places:
--
-- 1. The folder in which the program works.
-- 2. The folder of the program itself.
-- 3. The home folder of the user.
-- 4. The folder above the one in which the program works.
-- 5. `bin` and `docs` in the folder `EUDIR`.
-- 6. The folder `EUDIST`, and `etc` and `data` in it.
-- 7. The folders of the include files. A program made with `neuc` has none.
-- 8. The folders in `USERPATH`, and those in `PATH`.
--
-- `EUDIR`, `EUDIST`, `USERPATH` and `PATH` are environment variables.
--
-- Example:
-- ```
-- create_directory("settings")
-- create_file("settings/my.cfg")
-- ? filename(locate_file("my.cfg", {"old", "settings"}))      -- "my.cfg"
-- ? locate_file("nothing.cfg")                                -- "nothing.cfg"
-- ```
--
-- See Also:
-- [`file_exists`]

public function locate_file(sequence filename, sequence search_list = {}, sequence subdir = {})
	object extra_paths
	sequence this_path
	
	if absolute_path(filename) then
		return filename
	end if

	if length(search_list) = 0 then
		search_list = append(search_list, "." & SLASH)
		
		extra_paths = command_line()
		extra_paths = canonical_path(dirname(extra_paths[2]), 1)
		search_list = append(search_list, extra_paths)

		ifdef UNIX then
			extra_paths = getenv("HOME")
			
		elsedef
			extra_paths = getenv("HOMEDRIVE") & getenv("HOMEPATH")
		end ifdef		
			
		if sequence(extra_paths) then
			search_list = append(search_list, extra_paths & SLASH)
		end if				
				
		search_list = append(search_list, ".." & SLASH)
		
		extra_paths = getenv("EUDIR")
		if sequence(extra_paths) then
			search_list = append(search_list, extra_paths & SLASH & "bin" & SLASH)
			search_list = append(search_list, extra_paths & SLASH & "docs" & SLASH)
		end if
		
		extra_paths = getenv("EUDIST")
		if sequence(extra_paths) then
			search_list = append(search_list, extra_paths & SLASH)
			search_list = append(search_list, extra_paths & SLASH & "etc" & SLASH)
			search_list = append(search_list, extra_paths & SLASH & "data" & SLASH)
		end if
		
		ifdef UNIX then
			-- typical install directories:
			search_list = append( search_list, "/usr/local/share/euphoria/bin/" )
			search_list = append( search_list, "/usr/share/euphoria/bin/" )
		end ifdef
		
		search_list &= include_paths(1)
		
		
		extra_paths = getenv("USERPATH")
		if sequence(extra_paths) then
			extra_paths = stdseq:split(extra_paths, PATHSEP)
			search_list &= extra_paths
		end if
		
		extra_paths = getenv("PATH")
		if sequence(extra_paths) then
			extra_paths = stdseq:split(extra_paths, PATHSEP)
			search_list &= extra_paths
		end if
	else
		if integer(search_list[1]) then
			search_list = stdseq:split(search_list, PATHSEP)
		end if
	end if

	if length(subdir) > 0 then
		if subdir[$] != SLASH then
			subdir &= SLASH
		end if	
	end if
			
	for i = 1 to length(search_list) do
		if length(search_list[i]) = 0 then
			continue
		end if
		
		if search_list[i][$] != SLASH then
			search_list[i] &= SLASH
		end if

		
		if length(subdir) > 0 then
			this_path = search_list[i] & subdir & filename
		else
			this_path = search_list[i] & filename
		end if
		
		if file_exists(this_path) then
			return canonical_path(this_path)
		end if		
		
	end for
	return filename
end function

--**
-- Tells how a disk is divided. To know how much room there is, use [`disk_size`].
--
-- Parameters:
-- - `disk_path`: a folder on the disk. On Windows, the top of the drive: `"C:\\"`
--
-- Returns:
-- A sequence of four numbers: `SECTORS_PER_CLUSTER`, `BYTES_PER_SECTOR`,
-- `NUMBER_OF_FREE_CLUSTERS` and `TOTAL_NUMBER_OF_CLUSTERS`. They are all 0 if the disk is not
-- found.
--
-- See Also:
-- [`disk_size`]

public function disk_metrics(object disk_path) 
	sequence result = {0, 0, 0, 0} 
	atom path_addr = 0
	atom metric_addr = 0
	
	ifdef WINDOWS then
		if sequence(disk_path) then 
			path_addr = allocate_string(disk_path) 
		else 
			path_addr = 0 
		end if 
	 
		metric_addr = allocate(16) 
	 
		if c_func(xGetDiskFreeSpace, {path_addr, 
		                               metric_addr + 0,
		                               metric_addr + 4,
		                               metric_addr + 8,
		                               metric_addr + 12
		                               }) then 
			result = peek4s({metric_addr, 4}) 
		end if 
	 
		free({path_addr, metric_addr}) 
	elsifdef UNIX then
	
		sequence size_of_disk = {0,0,0}

		atom bytes_per_cluster
		atom ret
		integer stat_t_offset, stat_buf_size

		sequence stat_result = stat( disk_path )
		ret               = stat_result[STAT_RETURN]
		bytes_per_cluster = stat_result[STAT_BLKSIZE]

		if ret then
			-- failure
			return result 
		end if

		size_of_disk = disk_size(disk_path)
		
		-- this is hardcoded for now, but may be x86 specific
		-- on other Unix platforms that run on non x86 hardware, this
		-- may need to be changed - there is no portable way to get this
		result[BYTES_PER_SECTOR] = 512

		result[SECTORS_PER_CLUSTER] = bytes_per_cluster / result[BYTES_PER_SECTOR]
		result[TOTAL_NUMBER_OF_CLUSTERS] = size_of_disk[TOTAL_BYTES] / bytes_per_cluster
		result[NUMBER_OF_FREE_CLUSTERS] = size_of_disk[FREE_BYTES] / bytes_per_cluster

	end ifdef 
	
	return result 
end function 
 
--**
-- Tells how much room there is on a disk.
--
-- Parameters:
-- - `disk_path`: a folder on the disk. On Windows, the top of the drive: `"C:\\"`
--
-- Returns:
-- A sequence: `TOTAL_BYTES`, `FREE_BYTES`, `USED_BYTES`, and the name of the disk. The numbers are
-- 0 if the disk is not found.
--
-- Example:
-- ```
-- sequence size = disk_size(head(current_dir(), 3))
-- if size[TOTAL_BYTES] > 0 then
-- 	printf(1, "%.1f%% is free\n", 100 * size[FREE_BYTES] / size[TOTAL_BYTES])
-- end if
-- ```
--
-- See Also:
-- [`dir_size`], [`disk_metrics`]

public function disk_size(object disk_path) 
	sequence disk_size = {0,0,0, disk_path}
	
	ifdef WINDOWS then
		sequence result 
		atom bytes_per_cluster
		
	
		result = disk_metrics(disk_path) 
		
		bytes_per_cluster = result[BYTES_PER_SECTOR] * result[SECTORS_PER_CLUSTER]
	
		disk_size[TOTAL_BYTES] = bytes_per_cluster * result[TOTAL_NUMBER_OF_CLUSTERS] 
		disk_size[FREE_BYTES]  = bytes_per_cluster * result[NUMBER_OF_FREE_CLUSTERS] 
		disk_size[USED_BYTES]  = disk_size[TOTAL_BYTES] - disk_size[FREE_BYTES] 
	elsifdef UNIX then
		integer temph
		sequence tempfile
		object data
		sequence filesys = ""

		tempfile = "/tmp/eudf" & sprintf("%d", rand(1000)) & ".tmp"
		system("df -k "&disk_path&" > "&tempfile, 2)

		temph = open(tempfile, "r")
		if temph = -1 then
			-- failure
			return disk_size
		end if
		-- skip the human readable header
		data = gets(temph)
		-- skip the name of the device node
		while 1 do 
			data = getc(temph)
			if find(data," \t\r\n") then
				exit
			end if
			if data = -1 then
				-- failure
				close(temph)
				temph = delete_file(tempfile)
				disk_size[4] = filesys
				return disk_size
			end if
			filesys &= data
			
		end while

		data = stdget:get(temph)
		disk_size[TOTAL_BYTES] = data[2] * 1024
		data = stdget:get(temph)
		disk_size[USED_BYTES] = data[2] * 1024
		data = stdget:get(temph)
		disk_size[FREE_BYTES] = data[2] * 1024
		disk_size[4] = filesys

		close(temph)
		temph = delete_file(tempfile)

	end ifdef 
	
	return disk_size 
end function 

sequence file_counters = {}

-- Parameter inst contains two items: 'count_all' flag, and 'index' into file_counters.

function count_files(sequence orig_path, sequence dir_info, sequence inst)
	integer pos = 0
	sequence ext

	orig_path = orig_path
	if equal(dir_info[D_NAME], ".") then
		return 0
	end if
	if equal(dir_info[D_NAME], "..") then
		return 0
	end if
	
	
	if inst[1] = 0 then -- count all is false
		if find('h', dir_info[D_ATTRIBUTES]) then
			return 0
		end if
		
		if find('s', dir_info[D_ATTRIBUTES]) then
			return 0
		end if
	end if
		
	file_counters[inst[2]][COUNT_SIZE] += dir_info[D_SIZE]
	if find('d', dir_info[D_ATTRIBUTES]) then
		file_counters[inst[2]][COUNT_DIRS] += 1
	else
		file_counters[inst[2]][COUNT_FILES] += 1
		ifdef not UNIX then
			ext = fileext(lower(dir_info[D_NAME]))
		elsedef
			ext = fileext(dir_info[D_NAME])
		end ifdef
			
		pos = 0
		for i = 1 to length(file_counters[inst[2]][COUNT_TYPES]) do
			if equal(file_counters[inst[2]][COUNT_TYPES][i][EXT_NAME], ext) then
				pos = i
				exit
			end if
		end for

		if pos = 0 then
			file_counters[inst[2]][COUNT_TYPES] &= {{ext, 0, 0}}
			pos = length(file_counters[inst[2]][COUNT_TYPES])
		end if

		file_counters[inst[2]][COUNT_TYPES][pos][EXT_COUNT] += 1
		file_counters[inst[2]][COUNT_TYPES][pos][EXT_SIZE] += dir_info[D_SIZE]
	end if

	return 0
end function


--**
-- Counts the files in a folder, and adds up their sizes. What is in the folders inside it does not
-- count.
--
-- Parameters:
-- - `dir_path`: the folder
-- - `count_all`: with 1, hidden files and those of the system count too, on Windows
--
-- Returns:
-- A sequence:
--
-- | Element | What it is |
-- | --- | --- |
-- | `COUNT_DIRS` | How many folders there are in it |
-- | `COUNT_FILES` | How many files |
-- | `COUNT_SIZE` | How many bytes they have together |
-- | `COUNT_TYPES` | The same for each extension: a sequence of `{EXT_NAME, EXT_COUNT, EXT_SIZE}` |
--
-- Example:
-- ```
-- include std/io.e
--
-- create_directory("papers")
-- write_file("papers/a.txt", "abc")
-- write_file("papers/b.txt", "abcd")
-- write_file("papers/c.md", "ab")
--
-- sequence size = dir_size("papers")
-- ? size[COUNT_FILES]      -- 3
-- ? size[COUNT_TYPES]      -- {{"md", 1, 2}, {"txt", 2, 7}}
-- ```
--
-- See Also:
-- [`file_length`], [`walk_dir`]

public function dir_size(sequence dir_path, integer count_all = 0)
	sequence fc

	-- We create our own instance of the global 'file_counters' to use in case
	-- the application is using threads.
	
	file_counters = append(file_counters, {0,0,0,{}})
	walk_dir(dir_path, {routine_id("count_files"), {count_all, length(file_counters)}}, 0)
	
	fc = file_counters[$]
	file_counters = file_counters[1 .. $-1]
	fc[COUNT_TYPES] = stdsort:sort(fc[COUNT_TYPES])

	return fc
end function

--**
-- Makes up a name for a file that you only need for a while. No other file has it.
--
-- Parameters:
-- - `temp_location`: the folder. Without it, it is the one that the system has for this. If you
--   give a file, it is the folder of that
-- - `temp_prefix`: how the name starts
-- - `temp_extn`: the extension
-- - `reserve_temp`: with 1, an empty file is made too
--
-- Returns:
-- The path. You have to delete the file yourself.
--
-- Example:
-- ```
-- ? temp_file()                     -- such as "/tmp/277382._T_"
-- ? temp_file("", "my", "txt")      -- such as "/tmp/my736321.txt"
-- ```
--
-- See Also:
-- [`create_file`], [`delete_file`]

public function temp_file(sequence temp_location = "", sequence temp_prefix = "", sequence temp_extn = "_T_", integer reserve_temp = 0)
	sequence  randname
	
	if length(temp_location) = 0 then
		object envtmp
		envtmp = getenv("TEMP")
		if atom(envtmp) then
			envtmp = getenv("TMP")
		end if
		ifdef WINDOWS then			
			if atom(envtmp) then
				envtmp = "C:\\temp\\"
			end if
		elsedef
			if atom(envtmp) then
				envtmp = "/tmp/"
			end if
		end ifdef
		temp_location = envtmp
	else
		switch file_type(temp_location) do
			case FILETYPE_FILE then
				temp_location = dirname(temp_location, 1)
				
			case FILETYPE_DIRECTORY then
				-- use temp_location
				temp_location = temp_location
								
			case FILETYPE_NOT_FOUND then
				object tdir = dirname(temp_location, 1)
				if file_exists(tdir) then
					temp_location = tdir
				else
					temp_location = "."
				end if
				
			case else
				temp_location = "."
				
		end switch
	end if
	
	if temp_location[$] != SLASH then
		temp_location &= SLASH
	end if
	
	if length(temp_extn) and temp_extn[1] != '.' then
		temp_extn = '.' & temp_extn
	end if
	
	while 1 do
		randname = sprintf("%s%s%06d%s", {temp_location, temp_prefix, rand(1_000_000) - 1, temp_extn})
		if not file_exists( randname ) then
			exit
		end if
	end while
	
	if reserve_temp then
		-- Reserve the name by creating an empty file.
		if not file_exists(temp_location) then
			if create_directory(temp_location) = 0 then
				return ""
			end if
		end if
		io:write_file(randname, "")
	end if
	
	return randname
	
end function


--**
-- Gives a few numbers that are made from what is in a file. If two files give other numbers, they
-- are not the same.
--
-- Parameters:
-- - `filename`: the file
-- - `size`: how many numbers. The more there are, the less chance that two different files have
--   the same
-- - `usename`: with 1, the name of the file counts too
-- - `return_text`: with 1, you get them as a text in hexadecimal
--
-- Returns:
-- A sequence of `size` numbers of 32 bits, or the text. It is empty if the file cannot be opened.
--
-- It is a quick check, and not safe against somebody who changes a file on purpose. For that, use
-- [`sha256`].
--
-- Example:
-- ```
-- create_file("one.txt")
-- create_file("two.txt")
-- ? checksum("one.txt") == checksum("two.txt")      -- 1
-- ? checksum("one.txt", 2, , 1)                     -- such as "41D69223 C1E09BA0"
-- ```
--
-- See Also:
-- [`hash`]

public function checksum(sequence filename, integer size = 4, integer usename = 0, integer return_text = 0)
	integer fn
	sequence cs
	sequence hits
	integer ix	
	atom jx
	atom fx
	sequence data
	integer nhit
	integer nmiss
	
	if size <= 0 then
		-- No checksum can be done.
		return {}
	end if
	fn = open(filename, "rb")
	if fn = -1 then
		-- No checksum can be done.
		return {}
	end if
	
	-- Initialize the result array based on the file's length and size of the array.
	jx = file_length(filename)
	cs = repeat(jx, size)
	for i = 1 to size do
		cs[i] = hash(i + size, cs[i])
	end for

	-- If filename is to be used, then seed each checksum bucket with a character
	-- from the file name plus the hash of the entire name. All buckets and
	-- every character is used to do this.	
	if usename != 0 then
		nhit = 0
		nmiss = 0
		hits = {0,0}
		fx = hash(filename, stdhash:HSIEH32) -- Get a hash value for the whole name.
		while find(0, hits) do
			-- find next character to use.
			nhit += 1
			if nhit > length(filename) then
				nhit = 1
				hits[1] = 1
			end if
			-- find next bucket to use.
			nmiss += 1
			if nmiss > length(cs) then
				nmiss = 1
				hits[2] = 1
			end if
			
			-- adjust the bucket's seed value
			cs[nmiss] = hash(filename[nhit], xor_bits(fx, cs[nmiss]))
		end while -- repeat until every bucket and every character has been used.
	end if
	
	hits = repeat(0, size)
	if jx != 0 then
		-- File is not empty file.
	
		-- Process the file, one set of bytes at a time
		-- The size of the byte set is dependant on the file length and the check sum length requested,
		-- and it is some value between 7 and 14 bytes long.
		data = repeat(0, remainder( hash(jx * jx / size , stdhash:HSIEH32), 8) + 7)
		
	
		while data[1] != -1 with entry do
			-- Determine which array entry gets affected. 
			-- Depends on the current byte value, array size and initial file length
			jx = hash(jx, data)
			ix = remainder(jx, size) + 1
			-- Change the index offset determinant for the next byte.
			
			-- flip some bits in the array, based on the byte set and current hash.
			cs[ix] = xor_bits(cs[ix], hash(data, stdhash:HSIEH32))
			hits[ix] += 1
							
		entry
			-- get the next set of bytes.
			-- Note that if a file ends before the 'set' is filled,
			-- this algorithm still uses the -1 values as if it were
			-- data from the file. This is by design to speed up the
			-- calculations.
			for i = 1 to length(data) do
				data[i] = getc(fn)
			end for
		end while
	
		-- Check for the situation where not all the check sum buckets have been
		-- updated. In this situation, use the affected buckets to update the ones
		-- not yet affected.
		nhit = 0
		while nmiss with entry do
			-- Find next 'affected' bucket to use.
			while 1 do
				nhit += 1
				if nhit > length(hits) then
					nhit = 1
				end if
				if hits[nhit] != 0 then
					exit
				end if
			end while
			
			-- Update the missed one.
			cs[nmiss] = hash(cs[nmiss], cs[nhit])
			hits[nmiss] += 1
		entry
			-- Find next missed bucket.
			nmiss = find(0, hits)	
		end while
	
	end if

	close(fn)
	if return_text then
		-- Convert set of atoms to fixed length (8) hex strings.
		sequence cs_text = ""
		for i = 1 to length(cs) do
			cs_text &= text:format("[:08X]", cs[i])
			if i != length(cs) then
				-- Add a space in between each 8-digit set
				cs_text &= ' '
			end if
		end for
		
		return cs_text
	else
		return cs
	end if
end function

