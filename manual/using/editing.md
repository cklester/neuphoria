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

**`edx`** comes with Neuphoria, and knows its colours: see [below](#edx).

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

## edx

`edx` is a small editor for the terminal. It is written in Euphoria, and its source is in `bin/edx.ex`:

```
edx game.neu
```

On macOS and Linux, write `neu edx.ex game.neu`.

After an error, `edx` alone opens the file at the place of the error, with the message at the top. `Esc` shows the commands: `Esc` `s` saves and leaves, `Esc` `q` leaves.
[The page on edx] has all of them.

[Debugging]: ../guides/debugging.md
[The page on edx]: ../tools/edx.md
