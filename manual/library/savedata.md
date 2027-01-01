<!-- Made from include/std/savedata.e by source/make_library.neu: change the comments there -->
# Saved data

```euphoria
include std/savedata.e
```

Its namespace is `savedata`.

Keeps what a program wants to remember, such as settings and best scores, in the
right place on every system, and in a browser too.

```euphoria
include std/savedata.e

integer best = load_data("WordFall", "best", 0)
if points > best then
    save_data("WordFall", "best", points)
end if
```

## Two Kinds of Files

| Files | Where they are | May the program change them? |
| --- | --- | --- |
| shipped with it, such as pictures | beside the program; in a page, `neuc -web -pack` puts them there | no: a user often may not write there |
| saved by it | in its [`data_folder`] | yes |

## Where the Data Is

| System | Folder |
| --- | --- |
| Windows | `%APPDATA%\name` |
| macOS | `~/Library/Application Support/name` |
| Linux, BSD | `$XDG_DATA_HOME/name`, or else `~/.local/share/name` |
| a browser | `/saved/name`, which the page keeps in the browser's own database |

## In a Browser

- The data stays in one browser on one device, and belongs to the address of the page.
  A game that moves to another site starts without it.
- The user can delete it, a private window forgets it, and some browsers delete it when
  the page has not been visited for a while.
- Without the browser's database, everything works until the page closes.

So keep nothing there that a user cannot do without.

## Routines

### data_folder

```euphoria
function data_folder(sequence program)
```

Gives the folder where a program can keep its own files, and makes it if it is not there.

**Parameters:**

- `program`: a sequence, the name of the program. It becomes the name of the folder,
  so it should be one that no other program has.

**Returns:** A sequence, the path of the folder, without a slash at the end; or `""` if there is
no such folder and it cannot be made.

**Errors:** The name has to be good for a file on every system: 1 to 100 characters, none of
`\ / : * ? " < > |`, no dot or space at either end, and not a name that Windows keeps
for a device, such as `CON`.

All file routines work there as anywhere else, in a browser too. A page stores a file when
it is closed.

**Example:**

```euphoria
sequence folder = data_folder("Paint")
if length(folder) then
    write_file(folder & SLASH & "last.txt", picture_name)
end if
```

**See also:** [`save_data`], [`load_data`]

### save_data

```euphoria
function save_data(sequence program, sequence name, object value)
```

Saves a value, so that [`load_data`] can get it back when the program runs again.

**Parameters:**

- `program`: a sequence, the name of the program, as for [`data_folder`]
- `name`: a sequence, the name of the value. The rules are those for `program`.
- `value`: any object. Maps such as `{"a" => 1}` are fine, but one of
  `std/map.e` is only a number that is good while the program runs: save its `pairs()`.

**Returns:** An integer, 1 if it was saved, 0 if not: the disk is full, for example.

- An older value with this name is replaced, and stays whole if saving fails.
- Each name is a file, `name.data`, in the program's folder. On Windows and macOS
  `"Best"` and `"best"` are the same name.
- It writes a file every time, so call it when something changed, not for each picture.

**Example:**

```euphoria
save_data("Paint", "window", {x, y, width, height})
```

**See also:** [`load_data`], [`data_folder`]

### load_data

```euphoria
function load_data(sequence program, sequence name, object otherwise = 0)
```

Gets a value back that [`save_data`] saved.

**Parameters:**

- `program`: a sequence, the name of the program
- `name`: a sequence, the name of the value
- `otherwise`: an object, the result if nothing was saved. The default is 0.

**Returns:** An object, the value; or `otherwise` if there is none, or if its file is damaged.

A newer version of your program may find what an older one saved. If the form of a value
changes, check it, or give it a new name.

**Example:**

```euphoria
sequence place = load_data("Paint", "window", {100, 100, 800, 600})
```

**See also:** [`save_data`], [`data_folder`]

[`data_folder`]: #data_folder
[`load_data`]: #load_data
[`save_data`]: #save_data
