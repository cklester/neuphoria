# Example programs

Two small programs, explained, and then where to find more.

## Guess the number

```euphoria
-- guess.neu: the computer thinks of a number, and you guess it.
include std/console.e

integer secret = rand(100), guess = 0, tries = 0

puts(1, "I am thinking of a number from 1 to 100.\n")
while guess != secret do
    guess = prompt_number("Your guess: ", {1, 100})
    tries += 1
    if guess < secret then
        puts(1, "It is higher.\n")
    elsif guess > secret then
        puts(1, "It is lower.\n")
    end if
end while
puts(1, $"Yes! You needed {tries} guesses.\n")
```

- `include std/console.e` brings in `prompt_number`, which asks until it gets a number from 1 to 100.
- `integer secret = rand(100), guess = 0, tries = 0` declares three variables. `rand(100)` is a number from 1 to 100.
- The part between `while` and `end while` runs again as long as the guess is wrong.
- `puts(1, ...)` writes to the screen, and `\n` ends the line.
- `$"... {tries} ..."` puts the value of a variable into a text.

To play it, save it as `guess.neu` and type `neu guess.neu`.

## Adding up what you spent

This one reads a file, `spending.txt`, with a word and an amount on each line:

```
food 12.50
books 20
food 7.25

bus 2.80
food
```

```euphoria
-- spending.neu: adds up what was spent, for each kind of thing.
include std/convert.e          -- to_number
include std/data.e             -- has
include std/io.e               -- read_lines
include std/sequence.e         -- split

function read_spending(string file_name)
    map total = {=>}
    for i, line in read_lines(file_name) do
        if length(line) = 0 then
            continue
        end if
        sequence parts = split(line, ' ')
        if length(parts) != 2 then
            puts(2, $"Line {i} is not right: {line}\n")
            continue
        end if
        string kind = parts[1]
        atom amount = to_number(parts[2])
        if not has(total, kind) then
            total[kind] = 0
        end if
        total[kind] += amount
    end for
    return total
end function

map total = read_spending("spending.txt")
atom sum = 0
for kind => amount in total do
    puts(1, $"{kind %-8s} {amount %8.2f}\n")
    sum += amount
end for
puts(1, $"all      {sum %8.2f}\n")
```

It prints:

```
Line 6 is not right: food
food        19.75
books       20.00
bus          2.80
all         42.55
```

- The four files that it includes are from the library. What comes from each is in the comment.
- `read_spending` is a [function][routines]: it gets the name of a file, and returns a [map], with an amount for each kind of thing.
- `for i, line in read_lines(file_name) do` goes through the lines, and counts them in `i`.
- `continue` goes on with the next line. So an empty line is skipped, and so is a wrong one, after a message. `puts(2, ...)` is for messages about errors.
- `split(line, ' ')` makes `{"food", "12.50"}` of `"food 12.50"`, and `to_number` makes a number of the second part.
- `total[kind] += amount` adds to the amount of that kind. The first time, there is none yet, so it is set to 0 first.
- The statements below the function are where the program starts.
- `{amount %8.2f}` shows a number with two decimals, in a column that is 8 wide. `%-8s` does that for a text, with the blanks after it.

## More programs

They come with Neuphoria. Go to their folder, and run them with `neu`, such as `neu words.neu`. In the folder `demo`:

| Program | What it does |
| --- | --- |
| `words.neu` | counts the words of a book, in about 20 lines |
| `markov.neu` | writes nonsense in the style of a book |
| `spell.neu` | corrects spelling |
| `notes.neu` | keeps notes in a database |
| `squares.neu` | finds squares of words |
| `net/web_app.neu` | a small web site, with a guest book |
| `net/live.neu` | shows the numbers of a program on a web page, live |
| `raylib/snake.neu` | a game with a window, also for several players with their phones |
| `langwar/lw.ex` | Language War, a space game for the terminal, from the early days of Euphoria |

[The list of demos] has all of them, and [raylib has its own][raylib demos].

The folder `tutorial` has short programs for beginners. Most of them run step by step, so that you see what each line does. `neu learn.ex` is a quiz.

## Things to try

- Let `guess.neu` say whether you were close.
- Let the computer guess, and you say "higher" or "lower".
- Show the largest amount first in `spending.neu`. `custom_sort` of `std/sort.e` can do that.
- Give the name of the file as an argument: see [Creating programs].
- Make an executable file of one of them, with `neuc -con guess.neu`.
- Change a demo. Their sources are made to be read.

[Creating programs]: creating-programs.md#arguments
[map]: ../language/values.md#maps
[raylib demos]: ../../demo/raylib/README.md
[routines]: ../language/routines.md
[The list of demos]: ../../demo/README.md
