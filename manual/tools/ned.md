# ned, the editor

`ned` is an editor for programs and other text. It runs in the terminal, and comes with Neuphoria:

```
ned game.neu
```

| Command | What it does |
| --- | --- |
| `ned game.neu notes.txt` | opens these files. One that does not exist is new |
| `ned game.neu:12` | goes to line 12 |
| `ned` | after an error, goes to the place in `ex.err`. Otherwise it starts with an empty file |

If the system does not find `ned`, the folder `bin` of Neuphoria is not in your `PATH`.

`F1` shows all the keys. They are those of most editors, and the same on Windows, macOS and Linux. On a Mac, use `Ctrl` as well, not `Cmd`.

## Writing a program

**F5 saves the program and runs it**, in the same terminal. `Enter` then brings you back. If there was an error, the cursor is at its place, the line is red, and the message is in the last row. `F4` goes there again. `Esc` takes the red away.

The program runs in the folder where you started `ned`, and not in that of the file.

Programs in Neuphoria have colours. Other files have none.

`Enter` after a line such as `if x then`, `for i = 1 to 10 do` or `function area(atom w)` also writes the `end` that belongs to it, if there is none yet.

`Tab` goes as far to the right as the rest of the file does: with tabs if the file has those, and otherwise with spaces. In a new file it is four spaces.

## Themes

`Ctrl+T` goes to the next theme, and ned keeps your choice for next time.

| Theme | |
| --- | --- |
| `dark` | light text on dark gray. This is the first one |
| `light` | dark text on white |
| `green` | an old monitor with green letters |
| `amber` | an old monitor with amber letters |
| `c64` | a Commodore 64 |

The letters themselves come from your terminal, and so do effects such as a glow. In Windows Terminal, *Retro terminal effects* in the settings of a profile adds a glow and lines to the `green` and `amber` themes.

## Keys

### Files

| Key | |
| --- | --- |
| `Ctrl+S` | save |
| `F2` | save under another name |
| `Ctrl+O` | open a file. `Tab` completes its name |
| `Ctrl+N` | new file |
| `Ctrl+W` | close this file |
| `F6`, `Shift+F6` | next file, previous file. Or click on its name |
| `Ctrl+Q` | leave. It asks about each file that is not saved |
| `F5` | save and run |
| `F4` | go to the last error |
| `Ctrl+T` | the next [theme](#themes) |

### Moving and selecting

| Key | |
| --- | --- |
| arrows, `Home`, `End`, `PgUp`, `PgDn` | move. `Home` goes to the first letter of the line, and then to its start |
| `Ctrl+Left`, `Ctrl+Right` | a word |
| `Ctrl+Home`, `Ctrl+End` | the start and the end of the file |
| `Shift` with any of these | select |
| `Ctrl+A` | select everything |
| `Ctrl+G` | go to a line |
| mouse | click, drag, double click for a word, triple click for a line. The wheel scrolls |

### Changing

| Key | |
| --- | --- |
| `Ctrl+Z`, `Ctrl+Y` | undo, redo, as far back as you like |
| `Ctrl+C`, `Ctrl+X`, `Ctrl+V` | copy, cut, paste. If nothing is selected, copy and cut take the line |
| `Ctrl+K` | take out the line. Press it several times and `Ctrl+V` puts all of them back |
| `Alt+Up`, `Alt+Down` | move the line, or the selected ones |
| `Tab`, `Shift+Tab` | move selected lines to the right or left |
| `Ctrl+/` | make lines a comment, or not one any more |
| `Ctrl+Backspace`, `Ctrl+Delete` | delete a word |

### Finding

| Key | |
| --- | --- |
| `Ctrl+F` | find while you type. The down and up arrows go to the next and the previous one, `Enter` stays there, `Esc` goes back |
| `F3`, `Shift+F3` | next, previous |
| `Ctrl+R` | replace. For each one: `y`, `n`, `a` for all that are left, or `Esc` to stop |

`name` also finds `Name`. With a capital in it, `Name` finds only that.

## What it does with a file

- **It changes only what you change.** Tabs, spaces at the end of lines, and the ends of the lines (`\n`, or `\r\n` of Windows) stay as they were.
- **Saving is safe.** The text first goes to a second file, with `.ned-save` at the end of its name, which is deleted when all is well. So if the power fails, one of the two is complete.
- If another program changed the file in the meantime, `ned` asks before it writes over it.
- A file that is not in UTF-8 is shown with one character for each byte, and is saved in the same way, unless you type a character that does not fit. Then all of it is saved in UTF-8.

## If something does not work

- **A key does nothing.** The terminal, or the system, may keep it for itself. macOS uses `Ctrl` with an arrow to switch desktops, for example.
- **Selecting with the mouse for another program.** Hold down `Shift` (`Option` or `Fn` on a Mac), and the terminal selects, as without `ned`.
- **Copying does not reach other programs, on Linux.** Install `wl-clipboard`, `xclip` or `xsel`. Without them, it depends on the terminal.
- **Few colours.** The terminal shows 256 colours and not 16 million. If yours has them all, set `COLORTERM=truecolor`.

## The source

The editor is written in Neuphoria: `bin/ned.neu` starts it, and the rest is in `bin/ned.e`. It draws with [`std/terminal.e`], which your own programs can use too, for a menu, a table that changes, or a game with text.

[`std/terminal.e`]: ../../include/std/terminal.e
