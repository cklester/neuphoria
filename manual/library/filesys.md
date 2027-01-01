<!-- Made from include/std/filesys.e by source/make_library.neu: change the comments there -->
# Files and folders

```euphoria
include std/filesys.e
```

Its namespace is `filesys`.

Finding, copying, moving and deleting files and folders, and working with their names.

- [Constants](#constants): [`SLASH`](#slash), [`SLASHES`](#slashes), [`EOLSEP`](#eolsep), [`EOL`](#eol), [`PATHSEP`](#pathsep), [`NULLDEVICE`](#nulldevice), [`SHARED_LIB_EXT`](#shared_lib_ext)
- [Folders](#folders): [`W_BAD_PATH`](#w_bad_path), [`W_SKIP_DIRECTORY`](#w_skip_directory), [`dir`](#dir), [`current_dir`](#current_dir), [`chdir`](#chdir), [`my_dir`](#my_dir), [`walk_dir`](#walk_dir), [`create_directory`](#create_directory), [`create_file`](#create_file), [`delete_file`](#delete_file), [`curdir`](#curdir), [`init_curdir`](#init_curdir), [`clear_directory`](#clear_directory), [`remove_directory`](#remove_directory)
- [Names and paths](#names-and-paths): [`pathinfo`](#pathinfo), [`dirname`](#dirname), [`pathname`](#pathname), [`filename`](#filename), [`filebase`](#filebase), [`fileext`](#fileext), [`driveid`](#driveid), [`defaultext`](#defaultext), [`absolute_path`](#absolute_path), [`canonical_path`](#canonical_path), [`abbreviate_path`](#abbreviate_path), [`split_path`](#split_path), [`join_path`](#join_path)
- [Files](#files): [`file_type`](#file_type)
- [Copying, finding and measuring](#copying-finding-and-measuring): [`file_exists`](#file_exists), [`file_timestamp`](#file_timestamp), [`copy_file`](#copy_file), [`rename_file`](#rename_file), [`move_file`](#move_file), [`file_length`](#file_length), [`locate_file`](#locate_file), [`disk_metrics`](#disk_metrics), [`disk_size`](#disk_size), [`dir_size`](#dir_size), [`temp_file`](#temp_file), [`checksum`](#checksum)

## Constants

### SLASH

```euphoria
constant SLASH
```

What is between the parts of a path: `'\\'` on Windows, and `'/'` on other systems.

### SLASHES

```euphoria
constant SLASHES
```

What can be between the parts of a path: `"\\/:"` on Windows, and `"/"` on other systems.

### EOLSEP

```euphoria
constant EOLSEP
```

The line end in the text files of this system: `"\r\n"` on Windows, and `"\n"` elsewhere.

### EOL

```euphoria
constant EOL
```

The line end in a program: `'\n'`. A text file that is read or written in text mode has this one
on every system.

### PATHSEP

```euphoria
constant PATHSEP
```

What is between the folders in a list such as `PATH`: `';'` on Windows, and `':'` elsewhere.

### NULLDEVICE

```euphoria
constant NULLDEVICE
```

A file that takes everything and keeps nothing: `"NUL:"` on Windows, and `"/dev/null"`
elsewhere.

### SHARED_LIB_EXT

```euphoria
constant SHARED_LIB_EXT
```

The extension of a shared library: `"dll"`, `"so"` on Linux, or `"dylib"` on macOS.

## Folders

`D_NAME`, `D_ATTRIBUTES`, `D_SIZE`, `D_YEAR`, `D_MONTH`, `D_DAY`, `D_HOUR`, `D_MINUTE`, `D_SECOND`, `D_MILLISECOND`, `D_ALTNAME`

### W_BAD_PATH

```euphoria
constant W_BAD_PATH
```

What [`walk_dir`] returns if the folder cannot be read: -1.

### W_SKIP_DIRECTORY

```euphoria
constant W_SKIP_DIRECTORY
```

What your function for [`walk_dir`] returns to leave out the folder that it was called for.

### dir

```euphoria
function dir(sequence name)
```

Gives a list of what is in a folder, or of the files that fit a pattern.

**Parameters:**

- `name`: a folder, a file, or a pattern with `*` and `?`, such as `"*.txt"`

**Returns:** A sequence with an entry for each file, or -1 if there is nothing. In a folder there are also
`"."` and `".."`: the folder itself and the one that it is in.

An entry is a sequence:

| Element | What it is |
| --- | --- |
| `D_NAME` | The name, without the folder |
| `D_ATTRIBUTES` | A text with a letter for each thing that is special |
| `D_SIZE` | How many bytes |
| `D_YEAR`, `D_MONTH`, `D_DAY` | The day when it was last changed |
| `D_HOUR`, `D_MINUTE`, `D_SECOND`, `D_MILLISECOND` | The time. On Linux and macOS the last one is always 0 |
| `D_ALTNAME` | On Windows, its short name such as `"PROGRA~1"`, or 0 |

`'d'` among the attributes says that it is a folder. This is the only one on Linux and macOS.
Windows also has `'r'` for read-only, `'h'` for hidden, `'s'` for a file of the system, `'a'`
for changed since the last backup, `'c'` for compressed, `'e'` for encrypted and `'R'` for a
link.

**Example:**

```euphoria
include std/io.e

create_directory("notes")
write_file("notes/one.txt", "abc")

object files = dir("notes")
if sequence(files) then
	for f in files do
		if not find('d', f[D_ATTRIBUTES]) then
			? {f[D_NAME], f[D_SIZE]}      -- {"one.txt", 3}
		end if
	end for
end if
? dir("nothing")                      -- -1
```

**See also:** [`walk_dir`], [`file_type`], [`file_exists`]

### current_dir

```euphoria
function current_dir()
```

Gives the folder in which the program works. A file name without a folder is looked for there.

There is no slash at its end, except for the top of a drive, such as `"C:\\"`.

**Example:**

```euphoria
? current_dir()      -- such as "C:\\Users\\ann\\notes"
```

**See also:** [`chdir`], [`curdir`], [`init_curdir`]

### chdir

```euphoria
function chdir(sequence newdir)
```

Goes to another folder, so that [`current_dir`] changes.

**Parameters:**

- `newdir`: the folder

**Returns:** 1 if it worked, or 0.

Only your program goes there, and the programs that it starts. The window from which it was
started stays where it is.

**Example:**

```euphoria
create_directory("notes")
? chdir("notes")        -- 1
? chdir("..")           -- 1
? chdir("nothing")      -- 0
```

**See also:** [`current_dir`], [`init_curdir`]

### my_dir

```euphoria
object my_dir
```

An old way to give [`walk_dir`] another list of files. Use its fourth parameter instead.

### walk_dir

```euphoria
function walk_dir(sequence path_name, object your_function, integer scan_subdirs = types:FALSE, object dir_source = types:NO_ROUTINE_ID)
```

Calls a function for each file in a folder, and if you want in all the folders inside it.

**Parameters:**

- `path_name`: the folder
- `your_function`: the function. To give it something extra, write `{function, extra}`
- `scan_subdirs`: with 1, it also goes into the folders inside
- `dir_source`: a function that gives the list of files of a folder, instead of [`dir`]. To
  give it something extra, write `{function, extra}`

**Returns:** 0, or what your function returned to stop. It is `W_BAD_PATH` if the folder cannot be read.

Your function gets the folder, and the entry of the file as [`dir`] gives it. It is also called for
each folder. What it returns says how to go on:

| Result | What happens |
| --- | --- |
| 0 | It goes on |
| `W_SKIP_DIRECTORY` | It goes on, but not into this folder |
| Anything else | It stops, and [`walk_dir`] returns this |

**Example:**

```euphoria
function show(sequence folder, sequence item)
	if find('d', item[D_ATTRIBUTES]) then
		if item[D_NAME] == ".git" then
			return W_SKIP_DIRECTORY
		end if
	elsif fileext(item[D_NAME]) == "txt" then
		printf(1, "%s%s%s: %d bytes\n", {folder, SLASH, item[D_NAME], item[D_SIZE]})
	end if
	return 0
end function

walk_dir(".", show, 1)
```

**See also:** [`dir`], [`dir_size`]

### create_directory

```euphoria
function create_directory(sequence name, integer mode=448, integer mkparent = 1)
```

Makes a folder.

**Parameters:**

- `name`: the folder
- `mode`: on Linux and macOS, who can do what with it. 448 is everything for the user, and
  nothing for others
- `mkparent`: with 1, the folders that it is in are made too if they do not exist

**Returns:** 1 if it was made. It is 0 if not, also if it is there already.

**Example:**

```euphoria
? create_directory("letters/2027/january")           -- 1
? create_directory("letters/2027/january")           -- 0
? create_directory("photos/2027/january", , 0)       -- 0
```

**See also:** [`remove_directory`], [`file_exists`]

### create_file

```euphoria
function create_file(sequence name)
```

Makes an empty file. A file that exists is made empty.

**Parameters:**

- `name`: the file

**Returns:** 1 if it worked, or 0.

**See also:** [`write_file`], [`temp_file`]

### delete_file

```euphoria
function delete_file(sequence name)
```

Deletes a file. It does not go to the recycle bin.

**Parameters:**

- `name`: the file

**Returns:** 1 if it was deleted. It is 0 if not, also if there was no such file.

**Example:**

```euphoria
create_file("old.txt")
? delete_file("old.txt")      -- 1
? delete_file("old.txt")      -- 0
```

**See also:** [`remove_directory`], [`clear_directory`]

### curdir

```euphoria
function curdir(integer drive_id = 0)
```

Gives the folder in which the program works, with a slash at its end.

**Parameters:**

- `drive_id`: on Windows, the letter of a drive, such as `'D'`. Each drive has such a folder. Without it, it
  is the drive that you are on

**Example:**

```euphoria
? curdir()      -- such as "C:\\Users\\ann\\notes\\"
```

**See also:** [`current_dir`], [`init_curdir`]

### init_curdir

```euphoria
function init_curdir()
```

Gives the folder in which the program worked when it started, with a slash at its end. You can go
back to it after [`chdir`].

**See also:** [`current_dir`]

### clear_directory

```euphoria
function clear_directory(sequence path, integer recurse = 1)
```

Deletes the files in a folder. The folders stay.

**Parameters:**

- `path`: the folder
- `recurse`: with 1, the files in the folders inside it are deleted too, also if such a folder is
  a link to another place

**Returns:** 0 if something could not be deleted, or if there is no such folder. If all went well it is a
number above 0: how many files were deleted, plus how many folders it was in.

On Linux and macOS, what has a name that starts with a dot stays.

**Example:**

```euphoria
create_directory("old/older")
create_file("old/a.txt")
create_file("old/older/b.txt")
? clear_directory("old")      -- 4
```

**See also:** [`remove_directory`], [`delete_file`]

### remove_directory

```euphoria
function remove_directory(sequence dir_name, integer force=0)
```

Removes a folder.

**Parameters:**

- `dir_name`: the folder
- `force`: with 1, everything in it is deleted too. With 0, only an empty folder is removed. Of
  a link to another folder, only the link is deleted

**Returns:** 1 if it worked, or 0.

**Example:**

```euphoria
create_directory("old")
create_file("old/a.txt")
? remove_directory("old")         -- 0
? remove_directory("old", 1)      -- 1
```

**See also:** [`create_directory`], [`clear_directory`]

## Names and paths

`PATH_DIR`, `PATH_FILENAME`, `PATH_BASENAME`, `PATH_FILEEXT`, `PATH_DRIVEID`

### pathinfo

```euphoria
function pathinfo(sequence path, integer std_slash = 0)
```

Divides a path into its parts.

**Parameters:**

- `path`: the path. The file does not have to exist
- `std_slash`: a slash to write in the folder instead of the ones that are there. -1 is the one
  of this system

**Returns:** A sequence of five texts:

| Element | What it is | For `C:\docs\note.txt` |
| --- | --- | --- |
| `PATH_DIR` | The folder | `C:\docs` |
| `PATH_FILENAME` | The name | `note.txt` |
| `PATH_BASENAME` | The name without its extension | `note` |
| `PATH_FILEEXT` | The extension | `txt` |
| `PATH_DRIVEID` | The letter of the drive, on Windows | `C` |

If you need only one of them, there is a function for each.

**Example:**

```euphoria
? pathinfo("/docs/note.txt")      -- {"/docs", "note.txt", "note", "txt", ""}
? pathinfo("note")                -- {"", "note", "note", "", ""}
```

**See also:** [`dirname`], [`filename`], [`filebase`], [`fileext`], [`driveid`]

### dirname

```euphoria
function dirname(sequence path, integer pcd = 0)
```

Gives the folder in a path, as it is written there.

**Parameters:**

- `path`: the path
- `pcd`: with 1, you get `"."` if there is no folder in it

**Example:**

```euphoria
? dirname("/docs/note.txt")      -- "/docs"
? dirname("note.txt")            -- ""
? dirname("note.txt", 1)         -- "."
```

**See also:** [`pathname`], [`pathinfo`]

### pathname

```euphoria
function pathname(sequence path)
```

Gives the folder that a file is in, as a full path. If the path has no folder, that is the one in
which the program works.

**Parameters:**

- `path`: the path

**Example:**

```euphoria
? pathname("note.txt") == current_dir()      -- 1
? pathname("docs/note.txt")                  -- such as "C:\\Users\\ann\\docs"
```

**See also:** [`dirname`], [`canonical_path`]

### filename

```euphoria
function filename(sequence path)
```

Gives the name of the file in a path.

**Parameters:**

- `path`: the path

**Example:**

```euphoria
? filename("/docs/note.txt")      -- "note.txt"
```

**See also:** [`filebase`], [`fileext`], [`pathinfo`]

### filebase

```euphoria
function filebase(sequence path)
```

Gives the name of the file in a path, without its extension.

**Parameters:**

- `path`: the path

**Example:**

```euphoria
? filebase("/docs/note.txt")      -- "note"
? filebase("backup.tar.gz")       -- "backup.tar"
```

**See also:** [`filename`], [`fileext`], [`pathinfo`]

### fileext

```euphoria
function fileext(sequence path)
```

Gives the extension in a path: what comes after the last dot of the name.

**Parameters:**

- `path`: the path

**Example:**

```euphoria
? fileext("/docs/note.txt")      -- "txt"
? fileext("/docs/note")          -- ""
```

**See also:** [`filename`], [`filebase`], [`defaultext`], [`pathinfo`]

### driveid

```euphoria
function driveid(sequence path)
```

Gives the letter of the drive in a path, on Windows. On other systems it is always empty.

**Parameters:**

- `path`: the path

**Example:**

```euphoria
? driveid("C:\\docs\\note.txt")      -- on Windows: "C"
```

**See also:** [`pathinfo`]

### defaultext

```euphoria
function defaultext(sequence path, sequence defext)
```

Adds an extension to a path, if it has none.

**Parameters:**

- `path`: the path
- `defext`: the extension

**Example:**

```euphoria
? defaultext("docs/note", "txt")         -- "docs/note.txt"
? defaultext("docs/note.md", "txt")      -- "docs/note.md"
```

**See also:** [`fileext`]

### absolute_path

```euphoria
function absolute_path(sequence filename)
```

Says whether a path is complete, so that it does not matter in which folder the program works.

**Parameters:**

- `filename`: the path

**Returns:** 1 or 0.

**Example:**

```euphoria
? absolute_path("/docs/note.txt")       -- 1
? absolute_path("docs/note.txt")        -- 0
? absolute_path("../note.txt")          -- 0
? absolute_path("C:\\docs\\note.txt")   -- on Windows: 1
```

**See also:** [`canonical_path`]

`AS_IS`, `TO_LOWER`, `CORRECT`, `TO_SHORT`

### canonical_path

```euphoria
function canonical_path(sequence path_in, integer directory_given = 0, case_flagset_type case_flags = AS_IS)
```

Makes a path complete, and as simple as it can be.

**Parameters:**

- `path_in`: the path. The file does not have to exist
- `directory_given`: with 1, it is a folder, and the result has a slash at its end
- `case_flags`: what to do with capitals

| `case_flags` | What happens |
| --- | --- |
| `AS_IS` | They stay as you wrote them |
| `TO_LOWER` | Everything becomes small |
| `CORRECT` | They become as they are on the disk |
| `CORRECT + TO_LOWER` | The same, and what does not exist becomes small |
| `TO_SHORT` | On Windows, each part that has a short name gets that |

`.` and `..` are worked out, a `~` at the start becomes the home folder of the user, and quotes around
the path are removed. On Windows each `/` becomes `\`.

**Example:**

```euphoria
? canonical_path("a/../note.txt") == curdir() & "note.txt"      -- 1
? canonical_path("~/note.txt")                                  -- such as "/home/ann/note.txt"
? canonical_path("c:/program files", , CORRECT)                 -- on Windows: "C:\\Program Files"
```

**See also:** [`abbreviate_path`], [`absolute_path`]

### abbreviate_path

```euphoria
function abbreviate_path(sequence orig_path, sequence base_paths = {})
```

Makes a path shorter, for a message on the screen.

**Parameters:**

- `orig_path`: the path. The file does not have to exist
- `base_paths`: folders that can be left out if the path starts with one of them

It leaves out the folder in which the program works. If that is not possible it tries `..`, and
if that is not shorter either, you get the path back as it was.

**Example:**

```euphoria
? abbreviate_path(curdir() & "note.txt")              -- "note.txt"
? abbreviate_path("/docs/note.txt", {"/docs"})        -- "note.txt"
```

**See also:** [`canonical_path`]

### split_path

```euphoria
function split_path(sequence fname)
```

Divides a path at each slash.

**Parameters:**

- `fname`: the path. Only the slash of this system counts: see [`SLASH`]

**Example:**

```euphoria
? split_path("/home/ann/note.txt")            -- on Linux: {"home", "ann", "note.txt"}
? split_path("C:\\docs\\note.txt")            -- on Windows: {"C:", "docs", "note.txt"}
```

**See also:** [`join_path`], [`pathinfo`]

### join_path

```euphoria
function join_path(sequence path_elements)
```

Makes a path from its parts, with the slash of this system before each of them.

**Parameters:**

- `path_elements`: the parts. None of them can be empty

The path starts with a slash too, so this is for a complete path. On Windows the first part can be
a drive. For a path that starts from where you are, use [`join`] with [`SLASH`].

**Example:**

```euphoria
? join_path({"home", "ann", "note.txt"})          -- on Linux: "/home/ann/note.txt"
? join_path({"C:", "docs", "note.txt"})           -- on Windows: "C:\\docs\\note.txt"
```

**See also:** [`split_path`]

## Files

`FILETYPE_UNDEFINED`, `FILETYPE_NOT_FOUND`, `FILETYPE_FILE`, `FILETYPE_DIRECTORY`

### file_type

```euphoria
function file_type(sequence filename)
```

Says what there is under a name.

**Parameters:**

- `filename`: the name, without `*` or `?`

**Returns:** One of these:

| Result | What it is |
| --- | --- |
| `FILETYPE_FILE` | A file |
| `FILETYPE_DIRECTORY` | A folder |
| `FILETYPE_NOT_FOUND` | Nothing. This is 0 |
| `FILETYPE_UNDEFINED` | There is a `*` or `?` in the name |

**Example:**

```euphoria
? file_type(current_dir()) = FILETYPE_DIRECTORY      -- 1
? file_type("nothing.txt")                           -- 0
```

**See also:** [`file_exists`], [`dir`]

## Copying, finding and measuring

`SECTORS_PER_CLUSTER`, `BYTES_PER_SECTOR`, `NUMBER_OF_FREE_CLUSTERS`, `TOTAL_NUMBER_OF_CLUSTERS`

`TOTAL_BYTES`, `FREE_BYTES`, `USED_BYTES`

`COUNT_DIRS`, `COUNT_FILES`, `COUNT_SIZE`, `COUNT_TYPES`

`EXT_NAME`, `EXT_COUNT`, `EXT_SIZE`

### file_exists

```euphoria
function file_exists(object name)
```

Says whether there is a file or a folder with a name.

**Parameters:**

- `name`: the name

**Returns:** 1 or 0.

**Example:**

```euphoria
create_file("note.txt")
? file_exists("note.txt")         -- 1
? file_exists("nothing.txt")      -- 0
```

**See also:** [`file_type`]

### file_timestamp

```euphoria
function file_timestamp(sequence fname)
```

Gives the time at which a file was last changed.

**Parameters:**

- `fname`: the file

**Returns:** A [`datetime`], or -1 if there is no such file.

**Example:**

```euphoria
include std/datetime.e

create_file("note.txt")
object t = file_timestamp("note.txt")
if sequence(t) then
	puts(1, datetime:format(t, "%Y-%m-%d %H:%M") & "\n")
end if
```

### copy_file

```euphoria
function copy_file(sequence src, sequence dest, integer overwrite = 0)
```

Copies a file.

**Parameters:**

- `src`: the file
- `dest`: the name of the copy, or the folder where it has to come
- `overwrite`: with 1, a file that is there already is replaced

**Returns:** 1 if it worked, or 0.

**Example:**

```euphoria
create_file("note.txt")
? copy_file("note.txt", "copy.txt")         -- 1
? copy_file("note.txt", "copy.txt")         -- 0
? copy_file("note.txt", "copy.txt", 1)      -- 1
```

**See also:** [`move_file`], [`rename_file`]

### rename_file

```euphoria
function rename_file(sequence old_name, sequence new_name, integer overwrite=0)
```

Gives a file or a folder another name. It can be in another folder, on the same drive.

**Parameters:**

- `old_name`: the file or folder
- `new_name`: its new name
- `overwrite`: with 1, a file that is there already is replaced. If something goes wrong, that
  one is put back

**Returns:** 1 if it worked, or 0.

**Example:**

```euphoria
create_file("first.txt")
? rename_file("first.txt", "second.txt")      -- 1
? file_exists("first.txt")                    -- 0
```

**See also:** [`move_file`], [`copy_file`]

### move_file

```euphoria
function move_file(sequence src, sequence dest, integer overwrite=0)
```

Moves a file to another folder. On Linux and macOS it can also go to another disk.

**Parameters:**

- `src`: the file
- `dest`: its new place, with the name that it gets there
- `overwrite`: with 1, a file that is there already is replaced. If something goes wrong, that
  one is put back

**Returns:** 1 if it worked, or 0.

**Example:**

```euphoria
create_file("first.txt")
create_directory("done")
? move_file("first.txt", "done/first.txt")      -- 1
```

**See also:** [`rename_file`], [`copy_file`]

### file_length

```euphoria
function file_length(sequence filename)
```

Gives the size of a file, in bytes.

**Parameters:**

- `filename`: the file

**Returns:** The size, or -1 if there is no such file. For a folder it says nothing useful: see [`dir_size`].

**Example:**

```euphoria
include std/io.e

write_file("note.txt", "hello")
? file_length("note.txt")         -- 5
? file_length("nothing.txt")      -- -1
```

**See also:** [`dir_size`], [`dir`]

### locate_file

```euphoria
function locate_file(sequence filename, sequence search_list = {}, sequence subdir = {})
```

Looks for a file in a number of folders.

**Parameters:**

- `filename`: the file. If it is a complete path, you get it back at once
- `search_list`: the folders, as a sequence, or as one text with [`PATHSEP`] between them
- `subdir`: a folder in each of these. If you give it, the file is looked for there

**Returns:** The complete path of the first one that is found. If there is none, you get `filename` back.

Without a `search_list`, it looks in these places:

1. The folder in which the program works.
2. The folder of the program itself.
3. The home folder of the user.
4. The folder above the one in which the program works.
5. `bin` and `docs` in the folder `EUDIR`.
6. The folder `EUDIST`, and `etc` and `data` in it.
7. The folders of the include files. A program made with `neuc` has none.
8. The folders in `USERPATH`, and those in `PATH`.

`EUDIR`, `EUDIST`, `USERPATH` and `PATH` are environment variables.

**Example:**

```euphoria
create_directory("settings")
create_file("settings/my.cfg")
? filename(locate_file("my.cfg", {"old", "settings"}))      -- "my.cfg"
? locate_file("nothing.cfg")                                -- "nothing.cfg"
```

**See also:** [`file_exists`]

### disk_metrics

```euphoria
function disk_metrics(object disk_path)
```

Tells how a disk is divided. To know how much room there is, use [`disk_size`].

**Parameters:**

- `disk_path`: a folder on the disk. On Windows, the top of the drive: `"C:\\"`

**Returns:** A sequence of four numbers: `SECTORS_PER_CLUSTER`, `BYTES_PER_SECTOR`,
`NUMBER_OF_FREE_CLUSTERS` and `TOTAL_NUMBER_OF_CLUSTERS`. They are all 0 if the disk is not
found.

**See also:** [`disk_size`]

### disk_size

```euphoria
function disk_size(object disk_path)
```

Tells how much room there is on a disk.

**Parameters:**

- `disk_path`: a folder on the disk. On Windows, the top of the drive: `"C:\\"`

**Returns:** A sequence: `TOTAL_BYTES`, `FREE_BYTES`, `USED_BYTES`, and the name of the disk. The numbers are
0 if the disk is not found.

**Example:**

```euphoria
sequence size = disk_size(head(current_dir(), 3))
if size[TOTAL_BYTES] > 0 then
	printf(1, "%.1f%% is free\n", 100 * size[FREE_BYTES] / size[TOTAL_BYTES])
end if
```

**See also:** [`dir_size`], [`disk_metrics`]

### dir_size

```euphoria
function dir_size(sequence dir_path, integer count_all = 0)
```

Counts the files in a folder, and adds up their sizes. What is in the folders inside it does not
count.

**Parameters:**

- `dir_path`: the folder
- `count_all`: with 1, hidden files and those of the system count too, on Windows

**Returns:** A sequence:

| Element | What it is |
| --- | --- |
| `COUNT_DIRS` | How many folders there are in it |
| `COUNT_FILES` | How many files |
| `COUNT_SIZE` | How many bytes they have together |
| `COUNT_TYPES` | The same for each extension: a sequence of `{EXT_NAME, EXT_COUNT, EXT_SIZE}` |

**Example:**

```euphoria
include std/io.e

create_directory("papers")
write_file("papers/a.txt", "abc")
write_file("papers/b.txt", "abcd")
write_file("papers/c.md", "ab")

sequence size = dir_size("papers")
? size[COUNT_FILES]      -- 3
? size[COUNT_TYPES]      -- {{"md", 1, 2}, {"txt", 2, 7}}
```

**See also:** [`file_length`], [`walk_dir`]

### temp_file

```euphoria
function temp_file(sequence temp_location = "", sequence temp_prefix = "", sequence temp_extn = "_T_", integer reserve_temp = 0)
```

Makes up a name for a file that you only need for a while. No other file has it.

**Parameters:**

- `temp_location`: the folder. Without it, it is the one that the system has for this. If you
  give a file, it is the folder of that
- `temp_prefix`: how the name starts
- `temp_extn`: the extension
- `reserve_temp`: with 1, an empty file is made too

**Returns:** The path. You have to delete the file yourself.

**Example:**

```euphoria
? temp_file()                     -- such as "/tmp/277382._T_"
? temp_file("", "my", "txt")      -- such as "/tmp/my736321.txt"
```

**See also:** [`create_file`], [`delete_file`]

### checksum

```euphoria
function checksum(sequence filename, integer size = 4, integer usename = 0, integer return_text = 0)
```

Gives a few numbers that are made from what is in a file. If two files give other numbers, they
are not the same.

**Parameters:**

- `filename`: the file
- `size`: how many numbers. The more there are, the less chance that two different files have
  the same
- `usename`: with 1, the name of the file counts too
- `return_text`: with 1, you get them as a text in hexadecimal

**Returns:** A sequence of `size` numbers of 32 bits, or the text. It is empty if the file cannot be opened.

It is a quick check, and not safe against somebody who changes a file on purpose. For that, use
[`sha256`].

**Example:**

```euphoria
create_file("one.txt")
create_file("two.txt")
? checksum("one.txt") == checksum("two.txt")      -- 1
? checksum("one.txt", 2, , 1)                     -- such as "41D69223 C1E09BA0"
```

**See also:** [`hash`]

[`PATHSEP`]: #pathsep
[`SLASH`]: #slash
[`abbreviate_path`]: #abbreviate_path
[`absolute_path`]: #absolute_path
[`canonical_path`]: #canonical_path
[`chdir`]: #chdir
[`clear_directory`]: #clear_directory
[`copy_file`]: #copy_file
[`create_directory`]: #create_directory
[`create_file`]: #create_file
[`curdir`]: #curdir
[`current_dir`]: #current_dir
[`datetime`]: datetime.md#datetime
[`defaultext`]: #defaultext
[`delete_file`]: #delete_file
[`dir_size`]: #dir_size
[`dir`]: #dir
[`dirname`]: #dirname
[`disk_metrics`]: #disk_metrics
[`disk_size`]: #disk_size
[`driveid`]: #driveid
[`file_exists`]: #file_exists
[`file_length`]: #file_length
[`file_type`]: #file_type
[`filebase`]: #filebase
[`fileext`]: #fileext
[`filename`]: #filename
[`hash`]: hash.md#hash
[`init_curdir`]: #init_curdir
[`join_path`]: #join_path
[`join`]: sequence.md#join
[`move_file`]: #move_file
[`pathinfo`]: #pathinfo
[`pathname`]: #pathname
[`remove_directory`]: #remove_directory
[`rename_file`]: #rename_file
[`sha256`]: hash.md#sha256
[`split_path`]: #split_path
[`temp_file`]: #temp_file
[`walk_dir`]: #walk_dir
[`write_file`]: io.md#write_file
