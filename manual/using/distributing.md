# Distributing a program

There are three ways to give a program to others.

| | They need | They get |
| --- | --- | --- |
| [An executable file](#an-executable-file) | nothing | a fast program, for one system |
| [The source](#the-source) | Neuphoria | something to read and change |
| [The source with neu](#the-source-with-neu) | nothing | both, in a folder |

For a library, make [a package][packages]. For a game or a picture that moves, there is a fourth way: [a page for the browser][web].

## An executable file

```
neuc -con greet.neu
```

This is the best way for most programs. See [Giving it to others] for the files that go along with it, and for other systems.

## The source

Send the `.neu` files. Those of the library are not needed, because everyone with Neuphoria has them. If the program uses [packages], send `neu.json` too, and not the folder `neu_packages`: `neupkg install` gets them.

## The source with neu

Put these in one folder:

- your program, with its own files
- `neu` (`neu.exe` on Windows), or `neuw.exe` for a program with windows of its own
- the folders `std` and `euphoria`, from the folder `include` of Neuphoria, and others from there that you use, such as `raylib`
- the files of C libraries that it uses, such as `raylib.dll`. On Windows they are in Neuphoria's `bin`
- the folder `neu_packages` and the file `neu.json`, if it uses packages

```
greet/
    greet.neu
    neu.exe
    std/
    euphoria/
```

Then `neu greet.neu` works there. For a double-click on Windows, add a file `greet.bat` with this line:

```
@"%~dp0neu.exe" "%~dp0greet.neu" %*
```

Each system needs its own `neu`.

## Licences

You may sell or give away what you make with Neuphoria, and owe nothing for it. Some of the libraries in it ask that you include their licences: see [Licensing].

[Giving it to others]: ../guides/translator.md#giving-it-to-others
[Licensing]: ../licensing.md
[packages]: packages.md
[web]: ../guides/web.md
