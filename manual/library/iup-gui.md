<!-- Made from include/iup/gui.e by source/make_library.neu: change the comments there -->
# Windows and buttons (experimental)

```euphoria
include iup/gui.e
```

Its namespace is `gui`.

Programs with windows, on Windows, Linux and macOS: buttons, text, lists,
tables, menus and dialogs, all of them the system's own.

**This library is experimental.** Its routines may still change from one
release to the next, and it may be replaced by one built on something else.
Try it, and say what is missing.

It needs IUP 4.2, which does not come with Neuphoria. The file
`demo/iup/README.md` says where to get it. [`gui_available`] tells
whether it is there.

```euphoria
include iup/gui.e

atom name = gui:text_box()
atom answer = gui:static_text("Type your name")

procedure greet(atom button)
    gui:set_text(answer, "Hello, " & gui:text_of(name) & "!")
end procedure

atom win = gui:window("Greeting", gui:column({
    gui:row({name, gui:button("Greet", greet)}),
    answer}))
gui:show(win)
gui:run()
```

- [How it works](#how-it-works)
- [Work that takes time](#work-that-takes-time)
- [Constants](#constants)
- [Events](#events): [`on`](#on)
- [Elements](#elements): [`static_text`](#static_text), [`button`](#button), [`check_box`](#check_box), [`text_box`](#text_box), [`text_area`](#text_area), [`list_box`](#list_box), [`table`](#table), [`progress_bar`](#progress_bar), [`space`](#space), [`row`](#row), [`column`](#column), [`scroll_box`](#scroll_box), [`set_elements`](#set_elements)
- [What elements show](#what-elements-show): [`text_of`](#text_of), [`set_text`](#set_text), [`is_ticked`](#is_ticked), [`set_ticked`](#set_ticked), [`set_items`](#set_items), [`chosen`](#chosen), [`choose`](#choose), [`set_rows`](#set_rows), [`set_progress`](#set_progress), [`enable`](#enable), [`set_visible`](#set_visible), [`focus`](#focus), [`set_font_size`](#set_font_size), [`set_attribute`](#set_attribute), [`get_attribute`](#get_attribute)
- [Text boxes](#text-boxes): [`caret`](#caret), [`selection`](#selection), [`select_text`](#select_text), [`selected_text`](#selected_text), [`insert_text`](#insert_text), [`select_all`](#select_all), [`copy`](#copy), [`paste`](#paste)
- [Menus](#menus): [`menu_item`](#menu_item), [`menu_line`](#menu_line), [`edit_items`](#edit_items), [`menu`](#menu), [`set_menus`](#set_menus)
- [Windows](#windows): [`window`](#window), [`show`](#show), [`close_window`](#close_window), [`run`](#run), [`gui_available`](#gui_available)
- [Dialogs](#dialogs): [`message`](#message), [`ask`](#ask), [`open_file_dialog`](#open_file_dialog), [`save_file_dialog`](#save_file_dialog)

## How it works

Every part of a window is an **element**, an atom. [`column`] and [`row`]
put elements below or beside each other; the window becomes as large as they
need. Give your own sizes only where you must: text has another size on
every system and screen.

[`run`] shows the windows until the last one is closed. Meanwhile your
routines are called when something happens: a button is pressed, a text
changes. See [`on`].

## Work that takes time

While one of your routines runs, the windows stand still. So let it do
little, and start a job for the rest, with [`async`]. Jobs go on while the
windows are up, and also while a menu or a dialog is open. A job may change
the windows:

```euphoria
procedure fetch(atom status)
    sequence page = http_get("https://example.com")
    gui:set_text(status, "done")
end procedure

procedure on_fetch(atom button)
    async(fetch, {status})
end procedure
```

A job that calculates for long calls `task_yield` now and then. While a job
shows a dialog of its own, the other jobs wait.

## Constants

What can happen to an element, for [`on`].

| event | happens to | more parameters of your routine |
| --- | --- | --- |
| `CLICKED` | a button, a check box, a menu item |  |
| `CHANGED` | a text or check box, a list |  |
| `ENTERED` | a text box: the Enter key |  |
| `CARET_MOVED` | a text box | line, column; both from 1 |
| `CELL_CHOSEN` | a table | row, column |
| `FILE_DROPPED` | a window, a text box | the file's name; once for each file |
| `KEY_PRESSED` | a window, or an element that the user can be in | the key |
| `CLOSING` | a window |  |

`CLICKED`, `CHANGED`, `ENTERED`, `CARET_MOVED`, `CELL_CHOSEN`, `FILE_DROPPED`, `KEY_PRESSED`, `CLOSING`

Keys without a character, for `KEY_PRESSED`. A key with one is its character,
such as `'a'`, `'A'` or `'+'`. The others are in `iup/iup.e`: `K_F1` is
F1, `K_cS` is Ctrl+S.

`KEY_ENTER`, `KEY_ESCAPE`, `KEY_BACKSPACE`, `KEY_DELETE`, `KEY_LEFT`, `KEY_RIGHT`, `KEY_UP`, `KEY_DOWN`, `KEY_HOME`, `KEY_END`, `KEY_PAGE_UP`, `KEY_PAGE_DOWN`

Answers of [`ask`].

`CANCEL`, `NO`, `YES`

## Events

### on

```euphoria
procedure on(atom el, sequence event, object rid, object value = no_value)
```

Has a routine of yours called when something happens to an element.

**Parameters:**

- `el`: the element
- `event`: `CLICKED`, `CHANGED`, `ENTERED`, `CARET_MOVED`,
  `CELL_CHOSEN`, `FILE_DROPPED`, `KEY_PRESSED` or `CLOSING`
- `rid`: a procedure. Its first parameter is the
  element; some events have more, see above. For `CLOSING` it is a
  function, which returns 1 if the window may close and 0 if not. For
  `KEY_PRESSED` it is a function too. It returns 1 if it used the key, and 0
  if the key has to do what it always does.
- `value`: anything; your routine gets it as its last parameter. Without
  it, the routine has no such parameter.

Use `value` if many elements have the same routine, so that it knows what
each is for. [`button`], [`check_box`] and the others that take a routine
take a value too. In a list that can change, give the number that the thing
has in your data, not the number of the row: that is another one as soon as
a row above it is gone.

`KEY_PRESSED` of a window has the keys of everything in it, but what the user
types in a text box comes there as well. The Enter key and the space bar press
the button that the user is in, before anything else. A button that must leave
the user where they are, as on a calculator, has
`gui:set_attribute(el, "CANFOCUS", "NO")` before the window is shown.

An element has one routine for each event; a second call replaces the
first. Set `FILE_DROPPED` before you show the window.

**Example:**

```euphoria
function may_close(atom win)
    return gui:ask("Really stop?", "Work", "YESNO", win) = gui:YES
end function
gui:on(win, gui:CLOSING, may_close)
```

## Elements

### static_text

```euphoria
function static_text(sequence text = "")
```

Makes a text that the user cannot change.

### button

```euphoria
function button(sequence text, object rid, object value = no_value)
```

Makes a button. `rid` is the routine that is called when it is pressed;
its parameter is the button. If you give a `value`, that is its second
parameter.

**Example:**

```euphoria
procedure on_digit(atom button, integer digit)
    gui:set_text(display, gui:text_of(display) & ('0' + digit))
end procedure

sequence digits = {}
for i = 0 to 9 do
    digits &= gui:button(sprintf("%d", i), on_digit, i)
end for
```

### check_box

```euphoria
function check_box(sequence text, object rid = -1, object value = no_value)
```

Makes a box to tick. `rid`, if you give one, is called when it changes.
See [`is_ticked`]. For `value`, see [`on`].

### text_box

```euphoria
function text_box(sequence text = "", object rid = -1, object value = no_value)
```

Makes a box for one line of text. `rid`, if you give one, is called when
the user changes the text. For `value`, see [`on`].

### text_area

```euphoria
function text_area(sequence text = "", object rid = -1, integer wrap = 0, object value = no_value)
```

Makes a box for many lines of text. They end with `"\n"`, on Windows too.

**Parameters:**

- `text`: what is in it at first
- `rid`: the routine that is called when the user changes the text, or -1
- `wrap`: 1 to break long lines at the edge, 0 to let them go on. This
  cannot be changed later.
- `value`: for the routine; see [`on`]

### list_box

```euphoria
function list_box(sequence items = {}, object rid = -1, integer drop_down = 0, object value = no_value)
```

Makes a list to choose one line from. See [`set_items`] and [`chosen`].

**Parameters:**

- `items`: a sequence of texts
- `rid`: the routine that is called when the user chooses, or -1
- `drop_down`: 1 for a list that opens when it is clicked
- `value`: for the routine; see [`on`]

### table

```euphoria
function table(sequence titles)
```

Makes a table. `titles` has the text above each column. See [`set_rows`].

### progress_bar

```euphoria
function progress_bar()
```

Makes a bar that shows how far some work is. See [`set_progress`].

### space

```euphoria
function space()
```

Makes an empty place that takes all the room that is left. It pushes the
elements after it to the end of a row or a column.

### row

```euphoria
function row(sequence elements)
```

Puts elements beside each other.

### column

```euphoria
function column(sequence elements)
```

Puts elements below each other.

### scroll_box

```euphoria
function scroll_box(atom content, integer width = 200, integer height = 150)
```

Makes a box that scrolls: it shows a part of an element that has no room.

**Parameters:**

- `content`: an element, mostly a [`column`]
- `width`, `height`: the size that it has at least, on a screen at 100%.
  It takes the room that is left in the window.

**See also:** [`set_elements`]

### set_elements

```euphoria
procedure set_elements(atom box, sequence elements)
```

Puts other elements in a row or a column, also while the window is up.

**Parameters:**

- `box`: what [`row`] or [`column`] gave you
- `elements`: all that has to be in it now

An element that was in the box and is not in `elements` is gone: do not use
it again. The others stay as they are, but get the places they have in
`elements`.

The routine of a button can take out the button itself.

The window becomes larger if it must. If there can be many elements, put the
box in a [`scroll_box`] instead.

**Keep the rows that did not change**, and give them again: that is many times
as fast as making all of them anew. `demo/iup/people.neu` shows how.

This is for tens of rows, or a few hundred. For more, show a part of them, or
use a [`table`].

**Example:**

```euphoria
atom list = gui:column({})

procedure show_people()
    sequence rows = {}
    for p in people do
        rows &= gui:row({
            gui:static_text(p.name),
            gui:button("Delete", on_delete, p.id)})
    end for
    gui:set_elements(list, rows)
end procedure

atom win = gui:window("People", gui:scroll_box(list), 300, 400)
```

## What elements show

### text_of

```euphoria
function text_of(atom el)
```

Returns the text of an element: what is in a text box, what is on a button,
a window's title.

### set_text

```euphoria
procedure set_text(atom el, sequence text)
```

Changes the text of an element. This does not call the routine for
`CHANGED`, which is for what the user does.

### is_ticked

```euphoria
function is_ticked(atom el)
```

Tells whether a check box or a menu item is ticked.

### set_ticked

```euphoria
procedure set_ticked(atom el, integer yes)
```

Ticks a check box or a menu item, or takes the tick away.

### set_items

```euphoria
procedure set_items(atom el, sequence items)
```

Gives a list other lines. None is chosen then.

### chosen

```euphoria
function chosen(atom el)
```

Returns the number of the line that is chosen in a list, or 0.

### choose

```euphoria
procedure choose(atom el, integer item)
```

Chooses a line of a list by its number; 0 for none.

### set_rows

```euphoria
procedure set_rows(atom el, sequence rows)
```

Gives a table its rows. Each is a sequence with a text for each column.

### set_progress

```euphoria
procedure set_progress(atom el, atom part)
```

Shows on a progress bar how much is done, from 0 to 1.

### enable

```euphoria
procedure enable(atom el, integer yes = 1)
```

Lets the user use an element, or makes it gray.

### set_visible

```euphoria
procedure set_visible(atom el, integer yes)
```

Shows an element of a window, or hides it. The others take its room.

### focus

```euphoria
procedure focus(atom el)
```

Has an element get what the user types.

### set_font_size

```euphoria
procedure set_font_size(atom el, integer points)
```

Sets the size of an element's letters, in points.

### set_attribute

```euphoria
procedure set_attribute(atom el, sequence name, object value)
```

Sets an attribute of IUP itself, for all that has no routine here.
`value` is a text or a number. IUP's manual lists the attributes. If this
library is ever built on something else, these calls will not work.

### get_attribute

```euphoria
function get_attribute(atom el, sequence name)
```

Returns an attribute of IUP itself, as a text.

## Text boxes

### caret

```euphoria
function caret(atom el)
```

Returns where the user is typing: the index in [`text_of`] of what comes
after the caret. At the end of the text that is its length plus 1.

### selection

```euphoria
function selection(atom el)
```

Returns which part of a text is selected: the index of its first and of its
last character. If nothing is, the first is that of [`caret`] and the last
is one less.

### select_text

```euphoria
procedure select_text(atom el, integer first, integer last)
```

Selects the part of a text from index `first` to `last`, and brings it
into view. If `last` is less than `first`, nothing is selected and the
caret goes before `first`. This works only while the window is shown, as do
[`caret`] and [`selection`].

### selected_text

```euphoria
function selected_text(atom el)
```

Returns the text that is selected, or `""`.

### insert_text

```euphoria
procedure insert_text(atom el, sequence text)
```

Puts a text in place of what is selected, or where the caret is.

### select_all

```euphoria
procedure select_all(atom el)
```

Selects the whole text.

### copy

```euphoria
procedure copy(atom el, integer cut = 0)
```

Puts what is selected on the clipboard, and with `cut` takes it away.

### paste

```euphoria
procedure paste(atom el)
```

Puts the clipboard's text in place of what is selected.

## Menus

### menu_item

```euphoria
function menu_item(sequence text, object rid, object value = no_value)
```

Makes a line of a menu. `rid` is called when the user chooses it.

**Parameters:**

- `text`: its text. After a tab comes its key, which works without the
  menu too: `"Save\tCtrl+S"`. On macOS Ctrl is the Command key. A `&`
  stands before the letter that chooses it on Windows and Linux.
- `rid`: a procedure; its parameter is the menu item
- `value`: its second parameter, if you give one; see [`on`]

### menu_line

```euphoria
function menu_line()
```

Makes a line between groups of menu items.

### edit_items

```euphoria
function edit_items()
```

Makes four menu items: Cut, Copy, Paste and Select All, with their usual
keys. They work in the text box the user is in; Copy also copies the chosen
cell of a table.

On macOS those keys do nothing without such items. If a program there does
not use this function, [`set_menus`] adds a menu "Edit" with them.

**Example:**

```euphoria
gui:menu("&Edit", gui:edit_items() & gui:menu_item("Clear", clear))
```

### menu

```euphoria
function menu(sequence text, sequence items)
```

Makes a menu from its items. A menu can be an item of another one.

### set_menus

```euphoria
procedure set_menus(atom win, sequence menus)
```

Gives a window its menus. Do this before you show it.

**Example:**

```euphoria
gui:set_menus(win, {
    gui:menu("&File", {
        gui:menu_item("&Open...\tCtrl+O", on_open),
        gui:menu_line(),
        gui:menu_item("E&xit", on_exit)})})
```

## Windows

### window

```euphoria
function window(sequence title, atom content, integer width = 0, integer height = 0)
```

Makes a window. Nothing is seen of it before [`show`].

**Parameters:**

- `title`: the text at its top
- `content`: an element, mostly a [`column`]
- `width`, `height`: its size on a screen at 100%, or 0 for as large
  as its elements need

### show

```euphoria
procedure show(atom win)
```

Shows a window, in the middle of the screen the first time.

### close_window

```euphoria
procedure close_window(atom win)
```

Closes a window, without asking the routine for `CLOSING`.

### run

```euphoria
procedure run()
```

Keeps the windows up, calls your routines and lets jobs go on, until the
last window is closed. Call it once, after you have shown the first window,
from the main part of the program.

### gui_available

```euphoria
function gui_available()
```

Tells whether IUP is there, so that a program can do without it.

## Dialogs

These wait for the user. Jobs go on.

### message

```euphoria
procedure message(sequence text, sequence title = "", atom win = 0, integer is_error = 0)
```

Shows a message with an OK button.

**Parameters:**

- `text`: the message
- `title`: the text at the top
- `win`: the window that it belongs to, or 0
- `is_error`: 1 to show it as an error

### ask

```euphoria
function ask(sequence text, sequence title = "", sequence buttons = "YESNOCANCEL", atom win = 0)
```

Asks a question.

**Parameters:**

- `text`: the question
- `title`: the text at the top
- `buttons`: `"YESNOCANCEL"`, `"YESNO"` or `"OKCANCEL"`
- `win`: the window that it belongs to, or 0

**Returns:** `YES` (for OK too), `NO` or `CANCEL`.

### open_file_dialog

```euphoria
function open_file_dialog(sequence title = "Open", sequence filters = {}, atom win = 0)
```

Lets the user choose a file to open.

**Parameters:**

- `title`: the text at the top
- `filters`: kinds of files, each a name and a pattern, such as
  `{{"Text files", "*.txt"}, {"All files", "*.*"}}`
- `win`: the window that it belongs to, or 0

**Returns:** The file's name with its folder, or `""` if the user chose none.

### save_file_dialog

```euphoria
function save_file_dialog(sequence title = "Save As", sequence filters = {}, atom win = 0, sequence name = "")
```

Lets the user choose a name to save a file under. It asks before one that
exists is chosen. The parameters are those of [`open_file_dialog`], and
`name`, the name it suggests.

[`ask`]: #ask
[`async`]: async.md#async
[`button`]: #button
[`caret`]: #caret
[`check_box`]: #check_box
[`chosen`]: #chosen
[`column`]: #column
[`gui_available`]: #gui_available
[`is_ticked`]: #is_ticked
[`on`]: #on
[`open_file_dialog`]: #open_file_dialog
[`row`]: #row
[`run`]: #run
[`scroll_box`]: #scroll_box
[`selection`]: #selection
[`set_elements`]: #set_elements
[`set_items`]: #set_items
[`set_menus`]: #set_menus
[`set_progress`]: #set_progress
[`set_rows`]: #set_rows
[`show`]: #show
[`table`]: #table
[`text_of`]: #text_of
