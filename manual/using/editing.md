# Editing a program

A program is a text file, so any editor for plain text will do. Save it as UTF-8, which nearly all of them do by themselves.

## Colours

There is no extension for Neuphoria yet. These come close:

**Visual Studio Code.** Neuphoria's words and comments look much like those of Lua, which it knows. Add this to the settings (`settings.json`):

```json
"files.associations": { "*.neu": "lua" }
```

Comments, texts, numbers and most words, such as `if`, `then` and `end`, then have colours. If you have an extension for Lua, it may mark mistakes that are none.

**Vim** has colours for Euphoria 4. Add this to your `.vimrc`:

```vim
autocmd BufRead,BufNewFile *.neu setfiletype euphoria4
```

**`ned`** comes with Neuphoria, and knows its colours: see [below](#ned).

## Finding mistakes while you write

`neu -test` checks a program without running it:

```
neu -test game.neu
```

It says nothing if all is well. Otherwise it shows the mistake, with the file and the line:

```
C:\games\game.neu:3
<0074>:: Errors resolving the following references:
	'live' (game.neu:3) has not been declared.

    ? live
          ^
```

Most editors can run a command with one key, and have you jump to a place such as `game.neu:12`. The exit code is 0 if there is no mistake, and 1 if there is one.

An error while the program runs is shown in the same way, and the file `ex.err` has the values of all variables at that moment: see [Debugging].

## ned

`ned` is a small editor for the terminal:

```
ned game.neu
```

`F5` saves the program and runs it. After an error the cursor is at its place, with the message below. `F1` shows the keys, which are those of most editors: `Ctrl+S` saves, `Ctrl+Z` undoes, `Ctrl+Q` leaves.
[The page on ned] has all of them.

[Debugging]: ../guides/debugging.md
[The page on ned]: ../tools/ned.md
