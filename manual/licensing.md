# Licensing

Neuphoria is free and open source. You may use it for anything, also at work, change it, and
give it to others. So you may with the library, the demos and the editor.

**The programs that you make are yours.** Sell them, give them away, or keep their source to
yourself. You owe nothing for them, and need not say that they were made with Neuphoria.

The licence of Neuphoria is that of OpenEuphoria. It is short, and much like the MIT licence:
see [LICENSE](../LICENSE).

## When you give a program to others

A program that `neuc` makes has the parts of other projects that it needs. They are free too, but most of
them ask that their licence goes along with the program. The easy way is to put the folder
`licenses` of your Neuphoria next to your program, without the ones that it does not use.

| In the program | What it is for | Licence |
| --- | --- | --- |
| [libffi](https://github.com/libffi/libffi) | Calling C functions | MIT |
| [miniz](https://github.com/richgel999/miniz) | Unpacking archives | MIT |
| [Monocypher](https://monocypher.org/) | Passwords | BSD with 2 clauses, or CC0 |
| [PCRE](https://www.pcre.org/) | Regular expressions | BSD |
| [SQLite](https://sqlite.org/) | Databases | None: it is in the public domain |
| [Unicode](https://www.unicode.org/) data | Letters of every language | Unicode License V3 |
| [yyjson](https://github.com/ibireme/yyjson) | JSON | MIT |

The same parts are in `neu` and `neuc`. A program that you give away as source has none of
them.

These are files of their own. Only a program that uses one needs it, and its licence:

| File | What it is for | Licence |
| --- | --- | --- |
| [raylib and raygui](https://www.raylib.com/) | Games and graphics | zlib |
| [Box2D and Box3D](https://box2d.org/) | Physics | MIT |
| [IUP](https://github.com/gen2brain/iup-go) | Windows and buttons. It is not in the download | MIT |
| [libcurl](https://curl.se/) | The web client, on Windows. Linux and macOS have their own | curl, like MIT. What it is built with has licences of its own, in `licenses/libcurl/dep` |
| [libpq](https://www.postgresql.org/) | PostgreSQL. It is not in the download | PostgreSQL |

## Zig

A download has [Zig](https://ziglang.org/) in the folder `zig`, as the C compiler of `neuc`.
Its licence is MIT. What it brings along, such as the C libraries, has licences of its own,
which are in that folder. You need not give Zig to others with your program.

## The demos and tools

- `words_enable.txt`, the list of English words of some demos, may be used freely with the
  notice in [words_enable_licence.txt](../demo/words_enable_licence.txt).
- `lcssp.e`, a part of the test tool eutest, is by James Jonathan Cook, under the GNU Lesser General
  Public License, version 3 or later. It is not in the programs that you make.
- A demo that gets data from a website is bound by the terms of that site.
