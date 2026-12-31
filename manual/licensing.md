# Licensing

This product is free and open source, and has benefited from the contributions
of many people. You have complete royalty-free rights to distribute any
Euphoria programs that you develop. You are also free to distribute the
interpreter and even the translator, and the executable files that the
translator makes from your programs.

You may incorporate any Euphoria source files from this package into your
program, either "as is" or with your modifications. (You will probably need at
least a few of the standard `euphoria\include` files  in any large program).

We would appreciate it if you told people that your program was developed using
Euphoria, and gave them the address: <http://www.openeuphoria.org/> of our
Web page, but we do not require any such acknowledgment.

Icon files, such as `euphoria.ico` in `euphoria\bin`, may be distributed
with or without your changes.

The high-speed version of the Euphoria Interpreter back-end is written in ANSI
C, and can be compiled with many different C compilers. The complete source
code is in `euphoria\source`, along with `execute.e`, the alternate,
Euphoria-coded back-end. The generous Open Source License allows both
personal and commercial use, and unlike many other open source
licenses, your changes do not have to be made open source.

SQLite, which `std/sqlite.e` uses, is in the public domain
(<https://sqlite.org/copyright.html>). Nothing is asked of you for using it or
for distributing programs that contain it.

libpq, the library of PostgreSQL that `std/postgres.e` uses, is not part of Neuphoria or
of the programs that the translator makes. If you give it to others with your program,
include PostgreSQL's licence (<https://www.postgresql.org/about/licence/>).

These are built into Neuphoria too, and a program that the translator makes contains
those it needs. They are free to use, but their licences ask that you include their
notices when you distribute such a program. A release has the texts in its
`licenses` folder:

- libffi, which calls C functions
- PCRE, for regular expressions
- yyjson, for JSON
- miniz, which decompresses archives
- Monocypher, for passwords
- tables from the Unicode Character Database

Some additional 3rd-party legal restrictions might apply when you use the
[Euphoria To C Translator].

---

[Euphoria To C Translator]: guides/translator.md
