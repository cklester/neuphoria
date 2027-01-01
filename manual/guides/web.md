# Programs in a browser

`neuc -web` makes a folder with a web page that runs your program, for computers and
phones. You write no HTML and no JavaScript:

```
neuc -web game.neu
```

The folder is `game-web`, or what `-o` names:

| File | What it is |
| --- | --- |
| `index.html` | the page |
| `game.wasm` | your program and the C libraries it uses, as WebAssembly, which every browser runs |
| `game.js` | the part between WebAssembly and the browser, made by Emscripten |
| `game.data` | the files that you packed with the program, if any |

Upload all of it to any web site. For *itch.io*, make a ZIP file of what is in the folder.

This is new. It is made for programs that draw with raylib, and for those that only print
text: then the page shows the text.

## What it needs

Neuphoria's source, because the downloads do not have the browser library yet, and:

- [Emscripten](https://emscripten.org/docs/getting_started/downloads.html) 7.0.5.
  `EMSDK` has to name its folder.
- the source of [raylib](https://github.com/raysan5/raylib/releases/tag/6.2) 6.2
- for programs with raygui, `raygui.h` 5.0

Then this builds the library, once:

```
cd source
EMSDK=~/emsdk RAYLIB=~/raylib RAYGUI=~/raygui.h make web-library
```

It is in `source/build/web`. `neuc` looks for `bin/web` in Neuphoria's folder, and
for `web` beside the library that `-lib` names. `-lib` can also name the folder
itself.

## Trying it

A browser does not run such a page from your disk: it has to come from a web server. This one
is in Neuphoria's `demo/net` folder. It also shows a QR code, so that a phone in your home
network can open the page:

```
neu serve.neu game-web
```

## Files

A page cannot see the files of the computer. `-pack` puts a file or a folder with the
program, and can be used more than once:

```
neuc -web game.neu -pack images -pack sounds
```

The program opens them as before, with `"images/ship.png"`. They have to be in the folder of
the program or below it. The program can write files too, but they are gone when the page
closes.

Those that a program should still have next time, such as best scores, go in its
[data_folder]. [save_data] and [load_data] put any value there. The page keeps them in
the browser's database, and the same program works on a computer.

## What is different

`ifdef WEB` is for code that only a page needs, or that it cannot have. `LINUX` and
`UNIX` are defined as well.

```euphoria
ifdef WEB then
    puts(1, "This runs in a browser.\n")
end ifdef
```

- **Loops have to wait.** A page that never does freezes. `WindowShouldClose`, `WaitTime`,
  `sleep`, `task_yield` and `task_delay` wait, so the usual loop of a raylib program is
  right as it is.
- **A call-back from C cannot wait.** A routine that you give to `call_back` has to
  finish without one of these.
- **Sound starts with the first click or key.** That is a rule of all browsers.
- **Shaders** for `#version 330` work: the page changes the first line to what a browser wants.
- **Other C libraries** are not there, only raylib, raygui and a few routines of C itself. So
  there is no network, no database and no window of the system's own.
- **There is no keyboard on a phone.** raylib takes a finger for the mouse.
- **Positions have fractions.** A page makes the picture fit the screen, so `GetMousePosition`
  and `GetMouseDelta` can give 497.5. Keep what they give in an `atom`, not an `integer`.

A run-time error shows on the page, in red, with its message. It does not say at which line it is: run the
program with **neu** to see that.

[data_folder]: ../library/savedata.md#data_folder
[load_data]: ../library/savedata.md#load_data
[save_data]: ../library/savedata.md#save_data
