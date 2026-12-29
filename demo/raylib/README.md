# raylib demos

[raylib](https://www.raylib.com) is a small C library for games and graphics:
windows, 2D and 3D drawing, input, sound. Neuphoria binds it with
`include raylib/raylib.e`, made by `bin/neubind.neu` from raylib 6.2's
`raylib.h`. Structs are plain sequences (`RED` is `{230, 41, 55, 255}`, a
`Vector2` is `{x, y}`), so raylib's API reads as it does in C.

| Demo | Shows |
| --- | --- |
| `bounce.neu` | a window, shapes and text; structs passed by value |
| `paint.neu` | mouse and keys; drawing into a `RenderTexture2D` |
| `orbit3d.neu` | 3D drawing and an orbiting camera, kept in memory with `poke_c`/`peek_c` |
| `particles.neu` | 6,000 particles moved with sequence arithmetic |
| `bricks.neu` | a brick-breaker game: collisions, levels, lives |
| `life.neu` | the Game of Life, each generation computed for the whole grid with sequence arithmetic and poked into a texture |
| `fractal.neu` | the Mandelbrot set in a GPU shader; shader values set through memory |
| `terrain.neu` | a landscape from Perlin noise: an `Image` struct built as a sequence, a `Model` passed by value |
| `plot.neu` | a line chart with a legend and a readout that follows the mouse |
| `uptime.neu` | an application with buttons: checks Web sites with `std/async.e` while the window goes on, and cancels a check that hangs. It needs raygui, below, and libcurl (see `std/net/webclient.e`) |
| `crypto.neu` | live candles and trades of Bitcoin, Ethereum and Solana over a WebSocket; it connects again when the connection is lost. The feed is in `crypto_feed.neu`. It needs raygui and libcurl too, and the internet |
| `board.neu` | a drawing board for several people: one window keeps it, and others join from another window or from a browser, on this computer or, if you allow it, on a phone in your network. Everyone sees the others draw, and latecomers get the whole drawing. It needs raygui. Joining from a second window needs a libcurl with WebSockets, which the Windows download has and Ubuntu 24.04 does not; a browser can always join. Its Phone button shows a QR code that opens the board in a phone's browser. There is no password, so allow it only on your own network. The board is in `board_feed.neu`, the page in `board.html` |
| `chat.neu` | a chat in a window, for as many people as like, on one computer or several. Start `../net/chat_server.neu` first. It needs raygui. Nothing is encrypted and there is no password, so keep it on your own network. The talking is in `chat_feed.neu` |
| `sand.neu` | falling sand: paint sand, water, oil, stone, wood, fire and taps, and watch them pile up, flow and burn. The grid is one texture written row by row; rows where nothing moved are skipped. The rules are in `sand_world.neu`. `neu` moves about 5.7 million cells a second on a recent PC, enough for 60 frames a second with the screen full; a program made by `neuc` about 38 million |
| `dashboard.neu` | weather for your city, the past day's earthquakes on a world map, and crypto prices, live in one window. Each source is fetched by a task of its own, so a slow one holds up nothing. The fetching is in `dashboard_feed.neu`. It needs raygui and libcurl, and the internet |
| `raytrace.neu` | a ray tracer: shiny balls with shadows and reflections, worked out one point at a time by Neuphoria and not the graphics card. Drag to walk round them. The tracing is in `raytrace_world.neu` |
| `galaxy.neu` | two galaxies of stars that all pull on each other meet and tear each other apart: 3,000 stars under `neu`, 5,000 in a program made by `neuc`. The pulling is in `galaxy_world.neu` |
| `birds.neu` | 2,500 birds that form flocks by themselves and flee from the mouse (4,000 in a program made by `neuc`). The rules are in `birds_world.neu` |
| `mandelbrot.neu` | explore the Mandelbrot set by clicking, far deeper than `fractal.neu`: the sums are Neuphoria's, with 16 digits, where the graphics card has 7. They are in `mandelbrot_world.neu` |
| `sudoku.neu` | watch a Sudoku being solved guess by guess, or solve it at full speed: some of the hardest take about a hundredth of a second. Enter your own, too. The solver is in `sudoku_world.neu`. It needs raygui |
| `patchword.neu` | a puzzle between a crossword and a Sudoku: every row and every column is two short words, one after the other, and you find the missing letters. There are three levels, and each puzzle has only one solution with common words. How they are made is in `patchword_world.neu` |
| `maze.neu` | a maze is dug, then searched like water flowing through it, and the shortest way lights up. Click for the way to another place. The digging and the search are in `maze_world.neu` |
| `music.neu` | hear and see a tune that the program makes itself: every tone as a bar or in a ring, and the wave. Drop an MP3, OGG or WAV file on it to see that. The tune and the fast Fourier transform are in `music_world.neu` |
| `filters.neu` | blur, edges, pencil, cartoon, text art and more, on a picture or on a photo that you drop on it. Drag the line to compare before and after. The filters are in `filters_world.neu`. It needs raygui |
| `plants.neu` | trees, ferns and flowers grow and sway in the wind, through the seasons. Click to plant one. How they grow is in `plants_world.neu` |
| `flight.neu` | a flight over mountains and lakes that never end: the land is made ahead of you. It flies by itself until you steer. The land is made in `flight_world.neu` |
| `snake.neu` | Snake for up to eight players on one screen: two at the keyboard, the others with their phones, and the computer too. Press P for a QR code that a phone's camera can read; others can join only if you allow it. The rules are in `snake_world.neu`, with a record for a snake, the server for the phones is in `snake_feed.neu`, and their page is `snake.html`. It needs raygui |
| `meteors.neu` | fly a small ship through a field of rocks that break when you shoot them. Tab lets the computer fly. The rules are in `meteors_world.neu`, with a record for each kind of thing that flies, and `made_sounds.neu` calculates the sounds |
| `quarry.neu` | a puzzle with falling slabs of two, three or five stones. Fill a row to dig it away; stones that then hang loose fall, and may fill another. Tab lets the computer play. The rules are in `quarry_world.neu` |
| `wordfall.neu` | a word puzzle: spell words with the letters of a grid, and the letters above fall down. Clear the grid, which is always possible. There are three ways to play: with letters that touch each other, or with those of the bottom row, in any order or from left to right. The grids hide common words, less common ones too, or for experts any at all. Tab lets the computer play. The rules, and how it makes a grid that can be cleared, are in `wordfall_world.neu`; the words are in `../words_enable.txt`, which says where they come from |
| `chip8.neu` | an emulator of the CHIP-8, a small computer of 1977 that only ever existed as a program. It shows the instructions and registers while a game runs, and can go on one instruction at a time. Two games come with it, written for this demo in the machine's own language: their texts are in the folder `chip8`. Drop another game on the window (`.ch8`, or `.asm` for a text) to play that. The machine and its assembler are in `chip8_world.neu` |
| `topple.neu` | a wrecking ball on a chain swings into a castle of 300 blocks. Pick anything up with the mouse and throw it, set off explosions, or drive the car into it. [Box2D](https://box2d.org) works out how everything moves: see below for how to get it. The castle, the crane and the car are in `topple_world.neu` |
| `tumble.neu` | the same in three dimensions: a castle of 600 bricks, a ball on a chain, a car that steers, and cannon balls that you fire at the mouse. [Box3D](https://github.com/erincatto/box3d) works out how everything moves. raylib draws thousands of bricks in one call, `DrawMeshInstanced`. The world is in `tumble_world.neu` |

## Speed

The work of the demos that calculate the most, without their windows, against the
same program in Python. Seconds, so less is faster:

| Work | `neu` | `neuc` | Python 3.13 | NumPy 2.5 |
| --- | ---: | ---: | ---: | ---: |
| `raytrace.neu`: a picture of 320 by 180 | 0.198 | 0.035 | 0.303 | 0.044 |
| `galaxy.neu`: 2,000 stars, 10 steps | 0.145 | 0.021 | 0.250 | 0.536 |
| `birds.neu`: 2,000 birds, 60 steps | 0.411 | 0.065 | 0.772 | 4.37 |
| `mandelbrot.neu`: 640 by 360 points | 0.183 | 0.010 | 0.331 | 0.039 |
| `chip8.neu`: 6 million instructions | 0.250 | 0.068 | 1.19 | |

These are medians of 7 runs (5 for NumPy) on one Windows PC. The Python programs are plain
loops that do the same sums in the same order and end with the same result.
There is no NumPy version of the emulator, which has no arrays to work on.
A program made by `neuc` is the fastest in all five: it works with plain C numbers, one point at
a time, where NumPy goes through whole arrays in memory for each step. For the stars and the
birds these NumPy versions work through every pair, the simplest way there, where the other
three only look at what is near or group what is far, so NumPy has much more to do. The programs
are `b_raytrace`, `b_galaxy`, `b_birds`, `b_mandelbrot` and `b_chip8` in `bench`, and CI times all but NumPy
on every platform.

`crypto.neu` reads the public price feed of [Bitstamp](https://www.bitstamp.net/api/),
without an account or key. It only shows prices; it cannot trade. When libcurl
has no WebSockets, as in Ubuntu 24.04, it asks for new trades every two seconds
instead. An exchange
has its own terms for its data: Bitstamp asks for a licence for commercial use.
Read them before you build on this demo.

`dashboard.neu` reads three sources with no account or key: the weather and the
place search from [Open-Meteo](https://open-meteo.com/), whose place names come from
[GeoNames](https://www.geonames.org/); earthquakes from the
[U.S. Geological Survey](https://earthquake.usgs.gov/); and prices from Bitstamp,
as above. Open-Meteo is free for non-commercial use and asks for a link to it
wherever its data is shown; USGS asks for credit. The window shows each credit as a
link. The city you type is kept in `dashboard.place`, beside the demo.

## Getting raylib

The Windows release has raylib and raygui in it already. Otherwise, the binding needs
raylib 6.2's shared library, which is not in this repository. Download your platform's archive from the
[raylib 6.2 release](https://github.com/raysan5/raylib/releases/tag/6.2):

| Platform | Archive | Library |
| --- | --- | --- |
| Windows x64 | `raylib-6.2_win64_mingw-w64.zip` | `lib/raylib.dll` |
| Linux x64 | `raylib-6.2_linux_amd64.tar.gz` | `lib/libraylib.so*` |
| Linux arm64 | `raylib-6.2_linux_arm64.tar.gz` | `lib/libraylib.so*` |
| macOS | `raylib-6.2_macos.tar.gz` | `lib/libraylib*.dylib` |

Then put the library where the system looks for it:

- **Windows**: next to the program you run, or in a folder on `PATH`.
- **Linux**: in a folder on `LD_LIBRARY_PATH`, or install it
  (`sudo cp lib/libraylib.so* /usr/local/lib && sudo ldconfig`).
- **macOS**: in a folder on `DYLD_LIBRARY_PATH`, or `/usr/local/lib`.

## Getting raygui

[raygui](https://github.com/raysan5/raygui) adds buttons, check boxes, lists and
text boxes to raylib. Neuphoria binds it with `include raylib/raygui.e`. The
Windows release has it. Otherwise, it is published as source only, one header, which zig builds in a second:

```
curl -LO https://raw.githubusercontent.com/raysan5/raygui/5.0/src/raygui.h
bash build-raygui.sh path/to/raylib-6.2_win64_mingw-w64 raygui.h
```

The first argument is raylib's unpacked archive. Put the library it makes, such
as `raygui.dll`, next to raylib's.

A control returns 1 when it was used, which for a button is a click. One that
changes a value, such as a check box or a text box, takes the address of memory
that holds it; `uptime.neu` shows both.

## Getting Box2D

[Box2D](https://github.com/erincatto/box2d) is a library of physics in two
dimensions: things fall, stack, roll, bounce and hang from joints. Neuphoria binds
it with `include box2d/box2d.e`. The Windows release has it. Otherwise, it is
published as source only, which zig builds in a minute:

```
curl -LO https://github.com/erincatto/box2d/archive/refs/tags/v3.2.0.tar.gz
tar -xzf v3.2.0.tar.gz
bash build-box.sh box2d-3.2.0
```

Put the library it makes, such as `box2d.dll`, next to raylib's. It draws nothing, so
a program can use it without raylib.

```
include box2d/helpers.e   -- box2d.e, and what Box2D has only in its headers

sequence world = b2CreateWorld(b2DefaultWorldDef())
sequence def = b2DefaultBodyDef()
def[b2BodyDef_type] = b2_dynamicBody
def[b2BodyDef_position] = {0, 10}
sequence body = b2CreateBody(world, def)
b2CreatePolygonShape(body, b2DefaultShapeDef(), b2MakeBox(0.5, 0.5))
for i = 1 to 60 do
	b2World_Step(world, 1 / 60, 4)
end for
? b2Body_GetPosition(body)
```

A struct is a sequence, and `b2BodyDef_type` is the place of its member `type`. Where
Box2D takes the address of a struct or of a list of them, give it the sequence.
`helpers.e` also has the small vector functions, and gives the events of a step as
sequences. To draw many bodies, read `body_move_events()` once a step: it has only those
that moved.

On a recent PC, 2,300 blocks that all move take about 1.4 thousandths of a second a
step under `neu`, and as long again to draw. A frame at 60 a second has 16.

## Getting Box3D

[Box3D](https://github.com/erincatto/box3d) is the same author's library for three
dimensions, and much alike. It is new, and still changes: its only release is 0.1, of
June 2026, so Neuphoria uses its source of 15 December 2026, which has many repairs since.
**A later version may need changes in your program.** The Windows release has it. Elsewhere:

```
curl -Lo box3d.tar.gz https://github.com/erincatto/box3d/archive/804557eb957ae77454c33f09b34a23bd4ffb0708.tar.gz
tar -xzf box3d.tar.gz
bash build-box.sh box3d-804557eb957ae77454c33f09b34a23bd4ffb0708
```

```
include box3d/helpers.e   -- box3d.e, and what Box3D has only in its headers

sequence world = b3CreateWorld(b3DefaultWorldDef())
sequence def = b3DefaultBodyDef()
def[b3BodyDef_type] = b3_dynamicBody
def[b3BodyDef_position] = {0, 10, 0}
sequence body = b3CreateBody(world, def)
create_box_shape(body, b3DefaultShapeDef(), {0.5, 0.5, 0.5})
for i = 1 to 60 do
	b3World_Step(world, 1 / 60, 4)
end for
? b3Body_GetPosition(body)
```

What differs from Box2D: a rotation is a quaternion, `{{x, y, z}, s}`, and density is in
kilograms a cubic metre, so water has 1000. A solid with flat faces is a hull, which stays
in memory: `b3CreateHull(points, count, most)` gives its address and `b3DestroyHull()`
frees it. `create_box_shape()` in `helpers.e` does both for a box. The same holds for
meshes and height fields, but do not free those while a shape uses them.

`def[b3WorldDef_workerCount] = 4` lets four threads share the work, with exactly the same
result. On a recent PC, 3,600 things that all move take about 2 thousandths of a second a
step that way, and `tumble.neu` 3 more to draw them.

## Running

```
neu bounce.neu
```

Each demo also takes a number of frames: `neu bounce.neu 150` saves
`bounce.png` after 150 frames and stops, which is how they are tested.

## Making the binding again

For a new raylib, run neubind on its `raylib.h` from the repository's root:

```
neu bin/neubind.neu -lib raylib -ns raylib -members -o include/raylib/raylib.e path/to/raylib.h
```

raygui's binding builds on that one, so neubind gets it with `-use`. Keep
`raygui.h` in a folder without a `raylib.h`, whose names would be bound again:

```
neu bin/neubind.neu -lib raygui -ns raygui -use include/raylib/raylib.e \
    -skip RAYGUIAPI -I path/to/raylib/include \
    -o include/raylib/raygui.e path/to/raygui.h
```

`-members` binds the places of the members of each struct. For Box2D:

```
neu bin/neubind.neu -lib box2d -ns box2d -members -prefix b2 -prefix B2 \
    -I path/to/box2d-3.2.0/include -o include/box2d/box2d.e \
    path/to/box2d-3.2.0/include/box2d/box2d.h
```

Some of Box3D's structs have more data after them in memory, so `-address` makes the
functions that read them take an address only. The five that return a box as a struct are
left out, since Neuphoria's numbers cannot hold the 64-bit number in it exactly:

```
neu bin/neubind.neu -lib box3d -ns box3d -members -prefix b3 -prefix B3 \
    -address b3HullData -address b3MeshData -address b3HeightFieldData \
    -address b3CompoundData -skip b3MakeCubeHull -skip b3MakeBoxHull \
    -skip b3MakeOffsetBoxHull -skip b3MakeTransformedBoxHull -skip b3MakeScaledBoxHull \
    -I path/to/box3d/include -o include/box3d/box3d.e path/to/box3d/include/box3d/box3d.h
```

neubind runs `zig translate-c`, with the Zig that comes with Neuphoria, or else the
one on `PATH`. raylib's `PI` is
left out: Euphoria's `std/math.e` has it.

## Testing

`run-all.sh` runs every demo for a number of frames and checks that each
saves its screenshot:

```
bash run-all.sh path/to/neu path/to/include shots-folder 150
```

For `crypto.neu` it starts an exchange that is made up on the same machine, from
`tests/t_crypto_feed.e`, so that no test needs the internet.

CI does this on Linux and Windows for each change to the demos, the binding or the
FFI, and every night on macOS too (`.github/workflows/raylib-demos.yml`), and keeps the
screenshots as artifacts. Its runners have no GPU, so Linux draws with
Mesa's software OpenGL under Xvfb, and Windows with Mesa's `opengl32.dll`.

`check_box2d.neu` tests Box2D's binding and the world of `topple.neu` without a window, and
`check_box3d.neu` Box3D's and that of `tumble.neu`,
on every platform. The same start must give the same end on all of them, to the last digit.

macOS runners have no OpenGL, so no demo can open a window there. CI runs
`check_headless.neu` on macOS instead: it calls raylib through the binding
without a window (structs in and out, bools, a variadic function, images).
