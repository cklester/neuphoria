# Next release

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

## Clearing the screen on Windows

`clear_screen()` took about a quarter of a second in a classic console window, which keeps 9001 lines. It now takes about 0.02 seconds, so a game that draws its screen again after each key no longer lags.
