# Demos

Run a demo from this folder with `neu`, for example `neu buzz.ex`.

Each file's extension tells you where it runs:

- **`.ex` and `.exw`** run in Neuphoria and in Euphoria 4.x. They are
  Euphoria's own demos, kept working as they were.
- **`.neu`** needs Neuphoria. It uses something Euphoria 4.x doesn't have.

Give the whole name when there are two files of the same name. `neu hash`
looks for `hash.neu` first, so it runs the Neuphoria version. `neu hash.ex`
runs the other one.

## Demos with a Neuphoria version

Each pair does the same job, so you can compare the two. The `.neu` file
only exists where Neuphoria makes the program shorter, clearer or faster.
Its first lines say what is different.

| Demo | What the `.neu` version shows |
| --- | --- |
| `hash.ex` / `hash.neu` | Counts the words in a file. The `.ex` version builds its own hash table. The `.neu` version uses the built-in `map` type and lists the words from most to least frequent. |
| `net/chat_server.ex` / `net/chat_server.neu` | A chat server for `net/chat_client.ex`. The `.ex` version keeps track of every socket in one loop. The `.neu` version uses `std/async.e` and gives each person a job of their own; someone who stops reading holds up nobody. `raylib/chat.neu` is a client with a window. |

## Demos that need Neuphoria

The first three of these short programs read a whole book. It is *Alice's Adventures in Wonderland*
by Lewis Carroll, in `alice.txt`; give them another text file to read that one.
The text comes from [Project Gutenberg](https://www.gutenberg.org/ebooks/11),
without the parts around the story, and is in the public domain in the United
States and most other countries.

| Demo | What it does |
| --- | --- |
| `words.neu` | Counts the words of a book and ranks them, in about 20 lines. |
| `markov.neu` | Writes nonsense in the style of a book: each word is one that followed the last two somewhere in it. |
| `spell.neu` | Corrects your spelling with the words of a book, as Peter Norvig's [well-known short program in Python](https://norvig.com/spell-correct.html) does. The corrector is in `spelling.neu`. |
| `lisp.neu` | A small Lisp, close to Scheme, that you can type into or give a file; `lisp.scm` has examples. It covers about the same as Peter Norvig's [well-known one in Python](https://norvig.com/lispy.html). The interpreter is in `lisping.neu`. |
| `squares.neu` | Finds double word squares: every row and every column is a word, and all are different. Give it a word for the top, or a size. The search is in `squaring.neu`; the words are in `words_enable.txt`, which says where they come from. |
| `billion.neu` | The [One Billion Row Challenge](https://github.com/gunnarmorling/1brc): the lowest, average and highest temperature of each place in a big file. It makes a file of a million rows, or as many as you ask for. The reading is in `rows.neu`. |

[The comparison](https://github.com/cklester/neuphoria/blob/main/bench/COMPARISON.md) has the speed of `spell.neu`, `lisp.neu`, `billion.neu` and
other programs beside the same ones in Python, Lua and C.

These five used to be `.ex` demos. They read Web pages, which Euphoria 4.x
does with its HTTP client, `std/net/http.e`. That client only speaks plain
`http://`, and nearly every site now requires `https://`, so the demos had
stopped working. Neuphoria replaced it with `std/net/webclient.e`, which also
speaks `https://` (through the system's libcurl) and WebSockets. The demos
were rewritten for the new client, so they no longer run in Euphoria 4.x. In
Neuphoria, a program that still includes `std/net/http.e` stops with a message
telling you what to use instead.

| Demo | What it does |
| --- | --- |
| `news.neu` | Counts a word on several news sites, reading all the pages at the same time with `std/async.e`. |
| `notes.neu` | Keeps notes in an SQLite or PostgreSQL database with `std/sql.e`: adds, lists, finds, counts and deletes them. |
| `net/live.neu` | A program that works, and a Web page that shows its numbers and a chart live, with buttons that change what it does. `neu live.neu share` lets a phone in your network see it too. It uses the WebSockets of `std/net/server.e`. |
| `net/login.neu` | A small web site with accounts, made with `std/net/server.e`, `std/password.e` and `std/sqlite.e`: sign up, log in, log out, and a page that only you can see. |
| `net/web_app.neu` | A small web app made with `std/net/server.e`: a guest book with pages, a form, a cookie, and the same entries as JSON. |
| `net/wget.neu` | Downloads a Web page. |
| `net/webget.neu` | Downloads a page, or listens to a WebSocket. |
| `net/pastey.neu` | Sends a file to OpenEuphoria's pastebin. |
| `net/google_tts.neu` | Turns a sentence into speech, saved as an MP3 file. |

The `raylib` folder has more demos that need Neuphoria: games, graphics,
an emulator of a small computer of 1977, falling sand, a Sudoku solver, a maze, a ray tracer, colliding galaxies, a flock of birds, a live
dashboard of weather, earthquakes and prices, a chat, a drawing board to share,
and an application with buttons.
Its own README lists them.

The `iup` folder has a small Notepad, made with `iup/gui.e`, the experimental library
for windows, menus and dialogs. Its README says how to get IUP, which it needs.

## The other demos

All of these run in Neuphoria and in Euphoria 4.x.

| Demo | What it does |
| --- | --- |
| `allsorts.ex` | Compares several sorting algorithms. |
| `animal.ex` | Guess the animal: a game that learns as you play. |
| `ascii.ex` | Shows the ASCII chart. |
| `bench/sieve8k.ex` | A prime sieve, used as a benchmark. |
| `buzz.ex` | Makes up business buzzwords. |
| `callmach.ex` | Calls machine code from Euphoria. |
| `color.ex` | Tests the terminal's colors. |
| `csort.ex` | Sorts with `custom_sort()`, which gets a function to compare with. |
| `dsearch.ex` | Finds which DLL has a given routine. |
| `eprint.ex` | Prints a Euphoria program. |
| `eused.ex` | A `sed`-like tool. |
| `guru.ex` | Finds the documentation that best matches some words. |
| `key.ex` | Shows the code of each key you press. |
| `langwar/lw.ex` | Language War, a space game in the console. |
| `loaddb.ex`, `mydata.ex` | Euphoria's database system (EDS). |
| `net/chat_client.ex` | The client for either chat server. |
| `net/httpd.ex` | A small Web server, on sockets alone. For a real one see `net/web_app.neu`. |
| `net/sock_client.ex`, `net/sock_server.ex` | A socket client and server. |
| `net/udp_client.ex`, `net/udp_server.ex` | The same over UDP. |
| `pipes.ex` | Talks to another program through pipes. |
| `preproc/` | Preprocessors, which change a program before it runs. |
| `queens.ex` | Solves the N queens problem. |
| `regexps.ex` | Regular expressions. |
| `sanity.ex` | A quick test of hundreds of the language's features. |
| `search.ex` | Searches files for a string. |
| `tree.ex` | Counts words with a binary tree. |
| `unix/` | Calls C from Euphoria, and Euphoria from C, on Linux and macOS. |
| `where.ex` | Finds a file on the `PATH`. |
| `dep.exw` | Tests Data Execution Prevention on Windows. |
| `win32/` | Windows programs that open their own windows. |
