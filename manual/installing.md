# Installation

There are two ways: let a package manager install Neuphoria, or download a folder that runs from
any place.

## What you need

| System | Version |
| --- | --- |
| Windows | 64-bit Windows 10, version 1903 (May 2019), or later |
| macOS | 13 or later, with Apple silicon or an Intel processor |
| Linux | glibc 2.28 or later, as in Debian 10, Ubuntu 20.04 and RHEL 8. On a PC or 64-bit ARM, such as a Raspberry Pi |

To make executable files with `neuc`, Linux needs glibc 2.31 or later: Debian 11, Ubuntu 20.04 or
RHEL 9. Alpine Linux does not have glibc, so Neuphoria does not run there.

No C compiler is needed. `neuc` uses Zig, which is included.

## With a package manager

On Windows, with [Scoop](https://scoop.sh):

```powershell
scoop bucket add neuphoria https://github.com/cklester/homebrew-neuphoria
scoop install neuphoria
```

On macOS and Linux, with [Homebrew](https://brew.sh):

```sh
brew install cklester/neuphoria/neuphoria
```

A new version may take a day to arrive there. To get it:

| | Scoop | Homebrew |
| --- | --- | --- |
| Update | `scoop update neuphoria` | `brew upgrade neuphoria` |
| Remove | `scoop uninstall neuphoria` | `brew uninstall neuphoria` |

## With a download

1. Get the file for your computer from the
   [releases](https://github.com/cklester/neuphoria/releases):

   | Your computer | The file ends in |
   | --- | --- |
   | Windows | `windows-x64.zip` |
   | Mac with Apple silicon (M1 and later) | `macos-arm64.tar.gz` |
   | Mac with an Intel processor | `macos-x64.tar.gz` |
   | Linux on a PC | `linux-x64.tar.gz` |
   | Linux on 64-bit ARM | `linux-arm64.tar.gz` |

2. Unpack it anywhere you like.
3. Open a terminal in the unpacked folder and try it. On Windows:

   ```powershell
   bin\neu demo\sanity.ex
   ```

   On macOS and Linux:

   ```sh
   bin/neu demo/sanity.ex
   ```

To remove Neuphoria, delete the folder. To update it, unpack the new version and delete the old one.

### If your computer warns you

The programs are not signed yet.

- **Windows** may say "Windows protected your PC". Choose *More info*, then *Run anyway*.
- **macOS** may refuse to open them. This allows them, for the folder that you unpacked only:

  ```sh
  xattr -dr com.apple.quarantine /path/to/the/folder
  ```

The file `SHA256SUMS` of the release lets you check that your download is complete and unchanged.

### Running it from any folder

Add the `bin` folder to your `PATH`, and `neu` works everywhere. A package manager does this for you.

- **Windows:** search for *environment variables* in the Start menu and choose *Edit environment
  variables for your account*. Select *Path*, then *Edit* and *New*, and enter the full path of the
  `bin` folder. Terminals that you open after that know it.
- **macOS and Linux:** add this line to `~/.zshrc`, or to `~/.bashrc` if you use bash:

  ```sh
  export PATH="/path/to/the/folder/bin:$PATH"
  ```

## Your first program

Save this as `hello.neu`:

```euphoria
puts(1, "Hello, World\n")
```

Then run it, in the folder where it is:

```sh
neu hello.neu
```

`neu hello` is enough: it looks for `hello.neu`, then for `hello.ex` and `hello.exw`.

To make an executable file of it:

```sh
neuc -con hello.neu
```

That makes `hello.exe` on Windows, and `hello` elsewhere. It runs without Neuphoria. The first time
takes longer, while Zig prepares its libraries. On Windows, `-con` is for a program that prints in the
terminal. Leave it out if yours has a window of its own.

## Opening programs with a double-click

On Windows, run `file-types.cmd` once. It is in Neuphoria's folder. With Scoop, type:

```powershell
& "$(scoop prefix neuphoria)\file-types.cmd"
```

- `.neu` programs then open with Neuphoria. So do `.ex` and `.exw` programs, unless another program,
  such as Euphoria, already opens them. `file-types /force` takes those too.
- `file-types /remove` undoes it.
- If you move the folder, run it again.

It changes settings only for you, and needs no administrator.

## What is in the folder

| Folder | Contents |
| --- | --- |
| `bin` | `neu`, `neuc`, `neupkg` and the smaller tools. On Windows also `neuw`, and the libraries for HTTPS, graphics and physics |
| `include` | the library. Its files explain each routine |
| `demo` | example programs. `demo/raylib` has games, and `demo/net` has web programs |
| `tutorial` | short programs that teach the language |
| `licenses` | the licenses of the libraries that Neuphoria contains |
| `zig` | Zig, for `neuc` |

On macOS and Linux, the demos in `demo/raylib` need raylib, which is not included:
[their README](../demo/raylib/README.md) says how to get it. HTTPS uses the system's own libcurl, which macOS
and nearly every Linux have.

## Next to Euphoria 4

Both can be on one computer, and on the `PATH` together, because their programs have different names:
`eui`, `euiw` and `euc` are now `neu`, `neuw` and `neuc`. Neuphoria finds its own library, even
if the variable `EUDIR` names the folder of Euphoria.

A `eu.cfg` that you made for Euphoria can get in the way, because Neuphoria reads files of that name
too. See [Configuration](configuration.md#where-it-looks).

## Building it yourself

The [README](../README.md#building) tells how to build Neuphoria from its source.
