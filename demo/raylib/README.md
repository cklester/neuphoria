# raylib demos

[raylib](https://www.raylib.com) is a small C library for games and graphics:
windows, 2D and 3D drawing, input, sound. Neuphoria binds it with
`include raylib/raylib.e`, made by `bin/eubind.ex` from raylib 6.2's
`raylib.h`. Structs are plain sequences (`RED` is `{230, 41, 55, 255}`, a
`Vector2` is `{x, y}`), so raylib's API reads as it does in C.

| Demo | Shows |
| --- | --- |
| `bounce.ex` | a window, shapes and text; structs passed by value |
| `paint.ex` | mouse and keys; drawing into a `RenderTexture2D` |
| `orbit3d.ex` | 3D drawing and an orbiting camera, kept in memory with `poke_c`/`peek_c` |
| `particles.ex` | 6,000 particles moved with sequence arithmetic |
| `bricks.ex` | a brick-breaker game: collisions, levels, lives |
| `life.ex` | the Game of Life, each generation computed for the whole grid with sequence arithmetic and poked into a texture |
| `fractal.ex` | the Mandelbrot set in a GPU shader; shader values set through memory |
| `terrain.ex` | a landscape from Perlin noise: an `Image` struct built as a sequence, a `Model` passed by value |
| `plot.ex` | a line chart with a legend and a readout that follows the mouse |

## Getting raylib

The Windows release has raylib in it already. Otherwise, the binding needs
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

## Running

```
eui bounce.ex
```

Each demo also takes a number of frames: `eui bounce.ex 150` saves
`bounce.png` after 150 frames and stops, which is how they are tested.

## Making the binding again

For a new raylib, run eubind on its `raylib.h` from the repository's root:

```
eui bin/eubind.ex -lib raylib -ns raylib -o include/raylib/raylib.e path/to/raylib.h
```

eubind runs `zig translate-c`, so zig must be on `PATH`. raylib's `PI` is
left out: Euphoria's `std/math.e` has it.

## Testing

`run-all.sh` runs every demo for a number of frames and checks that each
saves its screenshot:

```
bash run-all.sh path/to/eui path/to/include shots-folder 150
```

CI does this on Linux, macOS and Windows for each change to the demos, the
binding or the FFI (`.github/workflows/raylib-demos.yml`), and keeps the
screenshots as artifacts. Its runners have no GPU, so Linux draws with
Mesa's software OpenGL under Xvfb, and Windows with Mesa's `opengl32.dll`.

macOS runners have no OpenGL, so no demo can open a window there. CI runs
`check_headless.ex` on macOS instead: it calls raylib through the binding
without a window (structs in and out, bools, a variadic function, images).
