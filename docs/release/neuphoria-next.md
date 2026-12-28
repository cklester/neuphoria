# Next release

## Programs in a browser (experimental)

`neuc -web game.neu` makes a folder with a web page that runs a raylib program on computers and phones, ready to upload. `-pack images` puts files with it, and `ifdef WEB` tells a program where it runs. 20 of the raylib demos run in a browser without a change. It needs Emscripten and a library that you build from Neuphoria's source: the manual's chapter "Programs in a browser" says how.

## Physics with Box2D

`include box2d/helpers.e` binds [Box2D](https://box2d.org) 3.2, a library of physics in two dimensions: things fall, stack, roll and hang from joints. The Windows download has it, and `demo/raylib/README.md` says how to get it elsewhere. `demo/raylib/topple.neu` swings a wrecking ball into a castle.

## Physics in three dimensions with Box3D (experimental)

`include box3d/helpers.e` binds [Box3D](https://github.com/erincatto/box3d), by the same author. It is new and still changes, so a later version of Neuphoria may break a program that uses it. `demo/raylib/tumble.neu` is the 3D castle, and `demo/raylib/README.md` says how to get the library where the download lacks it.

## Bindings made by neubind

- Where C takes a `const` pointer to a struct, a binding now takes the struct itself, a list of them, or an address as before.
- `-members` also binds the place of each member of a struct, so `def[b2BodyDef_position] = {0, 4}` sets one by name.
- Constant structs in a header (`static const`) are bound.
- `-address NAME` is for a struct with more data after it in memory: functions that read one take an address only.

A binding that you made before works as it did. Run neubind again to get these.

raylib's binding has them: `DrawLineStrip({{0, 0}, {50, 80}, {100, 20}}, 3, RED)` draws a line through three points, where you had to put them in memory first, and `image[Image_width]` is an image's width. Programs that pass an address still work.

## The largest 64-bit number goes to C as it was

A C `uint64_t` with all its bits set, often a mask that means "everything", is read as 2 to the power 64, because a Neuphoria number cannot hold it exactly. Given back to C it lost all bits but one. It now arrives with all of them set.

## A `switch` with a negative case

When one case of a `switch` was a constant that is only known when the program runs, such as `constant A = B + 4`, a negative case such as `case -1` was missed, and could damage the memory of the program. `neuc` could stop with an error. Both are right now.

## Programs started after a key was read

On Linux and macOS, a program started with `system()` or `system_exec()` did not show what the user typed, if `get_key()` or `wait_key()` had been used before. It now gets the terminal as it was at the start.

## Finding packages

`neupkg search` shows the packages that people offer on GitHub, and `neupkg search csv` those with that word in the name, topics or description. It also shows how many stars a package has on GitHub, and when it last changed. If you made a package, give its repository the topic `neuphoria-package` and it is in the list.

Nobody has to approve a package. If one turns out to be junk, it is hidden from the search. If it is harmful, `neupkg` refuses to add, install or update it, and says why. The manual has the rules, and the list is `packaging/hidden-packages.txt`.

## Installing with Scoop or Homebrew

On Windows, with [Scoop](https://scoop.sh):

```powershell
scoop bucket add neuphoria https://github.com/cklester/homebrew-neuphoria
scoop install neuphoria
```

On macOS and Linux, with [Homebrew](https://brew.sh):

```sh
brew install cklester/neuphoria/neuphoria
```

The downloads still run from any folder, with nothing to install.

## A new icon

`neu.exe`, `neuw.exe` and `neuc.exe` have an icon of their own: an N folded from the faces of a cube. The drawing is `source/neuphoria.svg`, and `source/neuphoria-small.svg` for sizes below 40 pixels.

## Clearing the screen on Windows

`clear_screen()` took about a quarter of a second in a classic console window, which keeps 9001 lines. It now takes about 0.02 seconds, so a game that draws its screen again after each key no longer lags.

## Exact division of long integers

`floor(a / b)` of two integers is exact now, whatever their signs. When one was negative and they had more than 53 bits, the last digits could be wrong. It is also faster.

## Translated programs

- `integer a = sqrt(x)`, or another integer that came from a calculation with decimals, could crash the program when `a` was put in another variable or in a sequence.
- 2 to the power 62, one more than the highest integer, is refused by an `integer` variable, as it was when interpreted.
- A `for` loop whose variable the translator cannot prove to be an integer is faster.

## Sockets

- `receive_from()` gives the right port of the sender, so an answer sent there arrives. Its two bytes were the wrong way round. **A program that turned them round itself must stop doing so.**
- `local_address(sock)` gives the address and port of a socket. Bind it to port 0, and this tells which free port the system picked.
- Multicast, with which programs on a local network can find one another: `join_multicast()`, `leave_multicast()`, `set_multicast_ttl()`, `set_multicast_loop()` and `set_multicast_interface()`.
- `connect()` to something that is no address kept a little memory each time.

## A long sequence joined to itself

`s &= s` could crash when `s` had been made shorter just before.

## Programs without a console window on Windows

`neuw`, and programs that `neuc` makes without `-con`, are now real window programs. Until now they were console programs by mistake, so an empty console window opened behind your own window when you started them from Explorer.

- A console window still opens when such a program first prints something or reads the keyboard, and closes when the program ends. After an error it stays open until you press Enter.
- Started from a terminal, such a program prints in a window of its own, not in the terminal, and the terminal does not wait for it. Use `neu`, or `neuc -con`, for a program that belongs in a terminal. Output sent to a file or a pipe still goes there.
- **`neuc` in the Windows download makes window programs unless you say `-con`.** Its `eu.cfg` had `-con` until now. For a program that prints in the terminal, write `neuc -con hello.ex`.
- `ifdef GUI` is now true in `neuw`, and `ifdef CONSOLE` is not. In a program made by `neuc` without `-con`, `CONSOLE` was true as well as `GUI`; now only `GUI` is.
