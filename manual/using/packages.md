# Packages

A package is a set of include files that someone made for others to use. The program
`neupkg`, which comes with Neuphoria, gets the packages that your project needs, and
those that they need.

## Using packages

This makes a project, which is a folder with a few files, and adds a package to it:

```
neupkg new my-game
cd my-game
neupkg add ann/csv
```

`ann/csv` is `https://github.com/ann/csv`. For the other places, write
`gitlab.com/ann/csv` or `codeberg.org/ann/csv`.

`neupkg` says how to include the package, which is with its name as the folder:

```euphoria
include csv/csv.e

sequence rows = csv:parse("a,b\n1,2")
```

This works in every program in the project's folder, and in the folders inside it. Run
them with `neu`, or make them into programs with `neuc`, as always.

| Command | What it does |
| --- | --- |
| `neupkg new my-game` | makes the folder `my-game` with a small program |
| `neupkg new` | makes the current folder a project |
| `neupkg add ann/csv` | adds the newest version of a package |
| `neupkg add ann/csv 1.2.0` | adds that version, or moves to it |
| `neupkg install` | gets all packages of the project, exactly as they were |
| `neupkg update` | moves to newer versions that should not need changes in your program |
| `neupkg update csv` | the same, for one package |
| `neupkg remove csv` | removes a package, and what only that one needed |
| `neupkg list` | shows the packages, their versions, and who needs them |
| `neupkg check` | tells whether the files of a package were changed |
| `neupkg search` | shows the packages that others made |
| `neupkg search csv` | shows those with that word in the name, topics or description |

A program that was made with packages needs neither them nor `neupkg` to run, except
for C libraries: see below.

### Finding packages

`neupkg search` works in any folder. With several words, it shows the packages that have
all of them:

```
> neupkg search terminal
cklester/ansi   Colours and styles for text in the terminal (3 stars, changed Dec 2026)
cklester/table  Tables with lines and colours for the terminal (changed Dec 2026)

To add one: neupkg add cklester/ansi
Anyone can offer a package, and nobody checks them: look at it on GitHub first.
```

The stars are those that people gave the package on *GitHub*. If you like one, give it
yours: that helps others to choose. The date is that of the last change.

These are the public repositories on *GitHub* with the topic `neuphoria-package`. Those
on *GitLab* and *Codeberg* are not shown, but `neupkg add` gets them if you know their
address. *GitHub* allows about ten searches a minute.

### Hidden packages

Nobody approves packages, but some are on a
[list of hidden packages](https://github.com/cklester/neuphoria/blob/main/packaging/hidden-packages.txt),
with the reason. `neupkg` reads it each time. It has two levels:

| Level | What is on it | What `neupkg` does |
| --- | --- | --- |
| `junk` | advertising, a repository that is not a package, or one that cannot work at all | `search` does not show it |
| `harmful` | a package that does something bad to those who use it | `search` does not show it, and `add`, `install` and `update` refuse it and say why |

That somebody does not like a package is no reason to hide it, and one that was put right
comes off the list. To report a package, or to object, open an issue in
[Neuphoria's repository](https://github.com/cklester/neuphoria/issues).

If the list cannot be reached, `neupkg` says so and goes on. A package that is not on the
list is not known to be good: see below.

### The files of a project

- `neu.json` says what the project needs. You can edit it: `neupkg install` does the
  rest.
- `neu.lock` has the exact version of every package, and a checksum (SHA-256) of its
  files. `neupkg` writes it.
- `neu_packages` has the packages. `neupkg` can always make it again.

If you use *git*, put the first two into it, but not `neu_packages`. The
`.gitignore` that `neupkg new` makes takes care of that. Someone who gets your
project runs `neupkg install`, and has the same files as you.

Do not change the files in `neu_packages`. `neupkg` notices, and stops instead of
replacing them. With `-force` it does replace them.

The standard library, `std/`, is not a package. It belongs to Neuphoria.

### Versions

Versions have three numbers, such as `1.4.2`. A new first number means that programs
may need a change. Before `1.0.0`, a new second number has that meaning.

A program can have only one version of a package. If your project needs `text 1.2.0`,
and one of its packages needs `text 1.4.0`, you get `1.4.0`: the highest that
anything asks for, and never a newer one that nobody asked for. If one needs `1.2.0`
and another `2.0.0`, `neupkg` stops and says who needs which.

`"neuphoria": "1.0"` in `neu.json` is the version of Neuphoria that is needed. If
yours is older, `neupkg` says so.

### Is it safe?

A package is a part of your program, and can do all that your program can. Use packages
from people you trust, or read them: they are in `neu_packages`.

`neupkg` itself never runs anything from a package. It refuses files that would go
somewhere else, and links. If the files of a version are not the same as when
`neu.lock` was written, it stops.

### Names that clash

If two packages have the same namespace, `neupkg` tells you. Give one of them another
where you include it:

```euphoria
include csv/csv.e
include tables/csv.e as tables
```

## Make your first package

A package is a public *git* repository, with a file `neu.json` and include files.

**1.** Make a folder with the package's name, and in it the file `greet.e`:

```euphoria
namespace greet

public function hello(sequence name)
    return "Hello, " & name & "!"
end function
```

**2.** Run `neupkg new` there. Open the `neu.json` that it made, and fill it in:

```
{
    "name": "greet",
    "about": "Says hello",
    "licence": "MIT",
    "neuphoria": "1.0",
    "packages": {}
}
```

**3.** Put the folder on *GitHub*, *GitLab* or *Codeberg*, as a public repository.

**4.** Give it a version, which is a *git* tag:

```
git tag v1.0.0
git push origin v1.0.0
```

That is all. Others can now run `neupkg add you/greet`, and write
`include greet/greet.e`. On *GitHub*, give the repository the topic
`neuphoria-package` and a short description, so that `neupkg search` shows it.

Some advice:

- The name has lower-case letters, digits, `_` and `-`, and starts with a letter.
  Name the main file after the package, and give it a namespace of that name.
- Use `public` for what others may use, and never `global`, which the whole program
  would see.
- In your own files, include the others by their place next to them, such as
  `include parts/lines.e`.
- If your package needs others, add them with `neupkg add` as for any project. Those
  who use yours get them too.
- Never move a tag to other files. Make a new version instead: those who have the old
  one would get an error.

### C libraries

A package can say which C library it needs, for each system:

```
"libraries": [{
    "name": "raylib",
    "windows-x64": {
        "url": "https://example.com/raylib-win64.zip",
        "sha256": "9b1f...",
        "file": "raylib-win64/lib/raylib.dll"
    },
    "linux": {"install": "sudo apt install libraylib5"}
}]
```

The systems are `windows`, `linux` and `macos`, with `-x64`, `-arm64` or
`-x86` after that if they differ.

- With `"url"`, `neupkg` downloads the file, compares its SHA-256, and puts it in the
  project. `"file"` is its name in a `.zip` or `.tar.gz` file. `"as"` gives it
  another name.
- With `"install"`, `neupkg` shows that text to the user. It does not run it.

[open_dll] finds the library by its name alone. `neuc` copies it to the folder of the
program that it makes. Give people both files.

[open_dll]: ../library/dll.md#open_dll
