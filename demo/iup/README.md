# Windows and buttons (experimental)

`iup/gui.e` is for programs with windows, menus, buttons and dialogs. They are
the system's own on Windows, Linux and macOS, and one program works on all three.

**It is experimental.** Its routines may change, and it may be replaced. Try it
and say what is missing, but do not build on it yet.

```
include iup/gui.e

atom name = gui:text_box()
atom answer = gui:static_text("Type your name")

procedure greet(atom button)
    gui:set_text(answer, "Hello, " & gui:text_of(name) & "!")
end procedure

gui:show(gui:window("Greeting", gui:column({
    gui:row({name, gui:button("Greet", greet)}),
    answer})))
gui:run()
```

The comments in [`include/iup/gui.e`](../../include/iup/gui.e) explain every
routine.

| File | What it is |
| --- | --- |
| `notepad.neu` | A small text editor: `neu notepad.neu [file]`. It opens and saves texts in any language, finds, undoes, and counts words in the background. The program is in `notepad_app.neu`. |
| `people.neu` | People and their phone numbers: a list that scrolls, with buttons Edit and Delete in every row, kept in a database. A good start for a program of your own. |
| `calculator.neu` | A calculator, for the mouse and the keyboard. All its digits share one procedure. |
| `check.neu`, `check_notepad.neu`, `check_people.neu`, `check_calculator.neu` | Test the library and the programs by using them; `user.neu` does what a user would. |

## Getting IUP

`iup/gui.e` needs [IUP](https://www.tecgraf.puc-rio.br/iup/) 4.2, which does not
come with Neuphoria. It uses the version of
[gen2brain/iup-go](https://github.com/gen2brain/iup-go), under the MIT license.
These get the tested one, 4.2.0:

- **Windows**, in this folder: `powershell -ExecutionPolicy Bypass -File get-iup.ps1`.
  It puts `libiup.dll` here. For a program elsewhere, copy it beside the program.
- **Linux**: `sudo sh get-iup.sh /usr/local/lib`. GTK 3 must be there too, as it is on
  most desktops; on Debian and Ubuntu the package is `libgtk-3-0`.
- **macOS**: `sudo sh get-iup.sh /usr/local/lib`

Give `libiup` to the users of your program too, with IUP's
[license](https://github.com/gen2brain/iup-go/blob/iup/v0.42.0/iup/external/COPYRIGHT).

## Good to know

- Let elements choose their size. Text has another size on every system.
- A routine that a button calls must be quick, as the windows stand still
  meanwhile. Start a job with `async()` for work that takes time. Jobs go on
  while the windows are up, also behind an open menu or dialog.
- Many buttons can share one procedure: give each a value of its own, as in
  `gui:button("Delete", on_delete, p.id)`, and the procedure gets it as its second
  parameter. Give the number that the thing has in your data, not that of its row.
- `gui:on(win, gui:KEY_PRESSED, on_key)` has the keys that are pressed in a window.
- `gui:set_elements()` puts other elements in a row or a column while the window is
  up, and `gui:scroll_box()` makes room for a long column. `people.neu` has both.
- Put `gui:edit_items()` in the Edit menu, for Cut, Copy, Paste and Select All. On
  macOS their keys work only if a menu has them.
- `iup/iup.e` has all of IUP as it is in C, for what `gui.e` lacks. Never use
  its `IupSetAttribute` or `IupSetGlobal` with a text: IUP keeps the address, and the text
  is soon gone. `IupSetStrAttribute` and `IupSetStrGlobal` copy it.
- `iup/iup.e` has the keys too: `K_cS` is Ctrl+S, `K_sHOME` is Shift+Home. In a
  call-back such as `K_ANY`, give the key's type as `C_UINT`. As a `C_INT`, a key with
  Win or Cmd, such as `K_yS`, comes as a negative number and is not equal to it.

## Making the binding again

For a new IUP, run neubind on its `iup.h` from the repository's root (in Git Bash,
with `MSYS_NO_PATHCONV=1`):

```
neu bin/neubind.neu -optional -winlib libiup.dll -winlib iup.dll \
    -maclib libiup.dylib -maclib /opt/homebrew/lib/libiup.dylib \
    -maclib /usr/local/lib/libiup.dylib -unixlib libiup.so.4 -unixlib libiup.so \
    -I path/to/iup/include -o include/iup/iup.e path/to/iup/include/iup.h
```
