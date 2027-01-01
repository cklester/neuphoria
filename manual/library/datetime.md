<!-- Made from include/std/datetime.e by source/make_library.neu: change the comments there -->
# Dates and times

```euphoria
include std/datetime.e
```

Its namespace is `datetime`.

A date with a time is a sequence of six numbers: `{year, month, day, hour, minute, second}`. The
type [`datetime`] is for these.

```euphoria
datetime party = new(2027, 5, 14, 20, 30)
? party                                       -- {2027, 5, 14, 20, 30, 0}
? format(party, "%A, %B %d, %H:%M")           -- "Friday, May 14, 20:30"
? format(add(party, 2, WEEKS), "%Y-%m-%d")    -- "2027-05-28"
```

Two of these names are in other parts of the library too. If a program has both, write
`datetime:format`, and `datetime:new`.

- [Names of months and days](#names-of-months-and-days): [`month_names`](#month_names), [`month_abbrs`](#month_abbrs), [`day_names`](#day_names), [`day_abbrs`](#day_abbrs), [`ampm`](#ampm)
- [Parts of a date](#parts-of-a-date)
- [Lengths of time](#lengths-of-time)
- [The type](#the-type): [`datetime`](#datetime)
- [Routines](#routines): [`time`](#time), [`date`](#date), [`from_date`](#from_date), [`now`](#now), [`now_gmt`](#now_gmt), [`new`](#new), [`new_time`](#new_time), [`weeks_day`](#weeks_day), [`years_day`](#years_day), [`is_leap_year`](#is_leap_year), [`days_in_month`](#days_in_month), [`days_in_year`](#days_in_year), [`to_unix`](#to_unix), [`from_unix`](#from_unix), [`format`](#format), [`parse`](#parse), [`add`](#add), [`subtract`](#subtract), [`diff`](#diff)

## Names of months and days

[`format`] uses these. They are variables, so a program can put the words of another language in
them.

### month_names

```euphoria
sequence month_names
```

The twelve months: `"January"`, `"February"` and so on.

### month_abbrs

```euphoria
sequence month_abbrs
```

The twelve months in short: `"Jan"`, `"Feb"` and so on.

### day_names

```euphoria
sequence day_names
```

The seven days. The first one is `"Sunday"`.

### day_abbrs

```euphoria
sequence day_abbrs
```

The seven days in short. The first one is `"Sun"`.

### ampm

```euphoria
sequence ampm
```

`{"AM", "PM"}`

## Parts of a date

These are the positions in a [`datetime`]: `party[YEAR]` is the year of `party`.

| Name | Meaning |
| --- | --- |
| `YEAR` | The year, in full |
| `MONTH` | Month (1-12) |
| `DAY` | Day (1-31) |
| `HOUR` | Hour (0-23) |
| `MINUTE` | Minute (0-59) |
| `SECOND` | Second (from 0 up to 60) |

## Lengths of time

These are for [`add`] and [`subtract`]. Do not take `YEAR` for `YEARS`: the one without the s is a
part of a date.

| Name | Meaning |
| --- | --- |
| `YEARS` | Years |
| `MONTHS` | Months |
| `WEEKS` | Weeks |
| `DAYS` | Days |
| `HOURS` | Hours |
| `MINUTES` | Minutes |
| `SECONDS` | Seconds |
| `DATE` | A time from [`new_time`] |

## The type

### datetime

```euphoria
type datetime(object o)
```

A date with a time: `{year, month, day, hour, minute, second}`. It has to be one that exists, so
February 30 does not fit. The second can have a part after the decimal point.

If year, month and day are all 0, it is a time without a date: see [`new_time`].

**Example:**

```euphoria
? datetime({2027, 1, 10, 12, 0, 0})      -- 1
? datetime({2027, 2, 30, 12, 0, 0})      -- 0
? datetime({2027, 1, 10})                -- 0
```

**See also:** [`new`], [`now`]

## Routines

### time

```euphoria
function time()
```

Gives a number of seconds, to measure how long something takes.

The number itself means nothing. The difference between two of them is the time that has passed. It
counts in steps of 0.001 second on Windows, and in smaller ones on other systems. Changing the
clock of the computer does not change it.

**Example:**

```euphoria
atom start = time()
integer total = 0
for i = 1 to 1_000_000 do
    total += i
end for
printf(1, "That took %.3f seconds\n", {time() - start})
```

**See also:** [`now`], [`date`]

### date

```euphoria
function date()
```

Gives the date and the time of now, as eight numbers. [`now`] is easier to use.

**Returns:** `{year, month, day, hour, minute, second, day of the week, day of the year}`. The year counts from
1900, so 127 is 2027. Sunday is 1, and January 1 is 1.

**See also:** [`now`], [`from_date`], [`time`]

### from_date

```euphoria
function from_date(sequence src)
```

Makes a [`datetime`] from what [`date`] gives.

**Parameters:**

- `src`: the eight numbers

**Example:**

```euphoria
? from_date({127, 1, 15, 21, 0, 57, 6, 15})      -- {2027, 1, 15, 21, 0, 57}
```

**See also:** [`now`]

### now

```euphoria
function now()
```

Gives the date and the time of now, where you are.

**Returns:** A [`datetime`].

**Example:**

```euphoria
? now()      -- such as {2027, 1, 15, 21, 0, 57}
```

**See also:** [`now_gmt`], [`new`], [`format`]

### now_gmt

```euphoria
function now_gmt()
```

Gives the date and the time of now in Greenwich (UTC), wherever you are.

**Returns:** A [`datetime`].

**See also:** [`now`], [`to_unix`]

### new

```euphoria
function new(integer year=0, integer month=0, integer day=0, integer hour=0, integer minute=0, atom second=0)
```

Makes a [`datetime`].

**Parameters:**

- `year`: the year, in full
- `month`: 1 to 12
- `day`: 1 to 31
- `hour`: 0 to 23
- `minute`: 0 to 59
- `second`: from 0 up to 60

If all are 0, or left out, you get the time of now.

**Errors:** The program stops if there is no such date.

**Example:**

```euphoria
? new(2027, 5, 14)              -- {2027, 5, 14, 0, 0, 0}
? new(2027, 5, 14, 20, 30)      -- {2027, 5, 14, 20, 30, 0}
```

**See also:** [`new_time`], [`now`], [`parse`]

### new_time

```euphoria
function new_time(integer hour, integer minute, atom second)
```

Makes a time without a date.

**Parameters:**

- `hour`: 0 to 23
- `minute`: 0 to 59
- `second`: from 0 up to 60

**Returns:** A [`datetime`] with 0 for year, month and day.

**Example:**

```euphoria
datetime start = new_time(23, 30, 0)
? start                       -- {0, 0, 0, 23, 30, 0}
? add(start, 1, HOURS)        -- {0, 0, 0, 0, 30, 0}
```

**See also:** [`new`]

### weeks_day

```euphoria
function weeks_day(datetime dt)
```

Gives the day of the week.

**Parameters:**

- `dt`: the date

**Returns:** 1 for Sunday, up to 7 for Saturday.

**Example:**

```euphoria
? weeks_day(new(2027, 5, 14))                  -- 6
? day_names[weeks_day(new(2027, 5, 14))]       -- "Friday"
```

**See also:** [`years_day`], [`day_names`]

### years_day

```euphoria
function years_day(datetime dt)
```

Gives the day of the year.

**Parameters:**

- `dt`: the date

**Returns:** 1 to 366.

**Example:**

```euphoria
? years_day(new(2027, 2, 1))      -- 32
```

**See also:** [`weeks_day`]

### is_leap_year

```euphoria
function is_leap_year(datetime dt)
```

Says whether the year of a date has a February 29.

**Parameters:**

- `dt`: the date

**Returns:** 1 or 0.

**Example:**

```euphoria
? is_leap_year(new(2028, 1, 1))      -- 1
? is_leap_year(new(2027, 1, 1))      -- 0
```

**See also:** [`days_in_year`], [`days_in_month`]

### days_in_month

```euphoria
function days_in_month(datetime dt)
```

Gives the number of days in the month of a date.

**Parameters:**

- `dt`: the date

**Example:**

```euphoria
? days_in_month(new(2027, 2, 1))      -- 28
? days_in_month(new(2028, 2, 1))      -- 29
```

**See also:** [`days_in_year`], [`is_leap_year`]

### days_in_year

```euphoria
function days_in_year(datetime dt)
```

Gives the number of days in the year of a date.

**Parameters:**

- `dt`: the date

**Example:**

```euphoria
? days_in_year(new(2027, 1, 1))      -- 365
```

**See also:** [`days_in_month`], [`is_leap_year`]

### to_unix

```euphoria
function to_unix(datetime dt)
```

Gives the number of seconds since the start of 1970. Many other programs keep a time like that.

**Parameters:**

- `dt`: the date, which has to be in UTC, such as from [`now_gmt`]

**Example:**

```euphoria
? to_unix(new(2000, 1, 1))      -- 946684800
```

**See also:** [`from_unix`], [`now_gmt`]

### from_unix

```euphoria
function from_unix(atom unix)
```

Makes a [`datetime`] from the number of seconds since the start of 1970. It is in UTC.

**Parameters:**

- `unix`: the number

**Example:**

```euphoria
? from_unix(946684800)      -- {2000, 1, 1, 0, 0, 0}
```

**See also:** [`to_unix`]

### format

```euphoria
function format(datetime d, sequence pattern = "%Y-%m-%d %H:%M:%S")
```

Writes a date as a text.

**Parameters:**

- `d`: the date
- `pattern`: how to write it: a text, with these codes in it

| Code | What comes there | For May 2, 2027, 15:04:05 |
| --- | --- | --- |
| `%Y`, `%y`, `%C` | Year, its last two digits, its first two | 2027, 27, 20 |
| `%m`, `%B`, `%b` | Month | 05, May, May |
| `%d`, `%j` | Day of the month, of the year | 02, 122 |
| `%A`, `%a` | Day of the week | Sunday, Sun |
| `%u`, `%w` | The same as a number: Sunday is 7, or 0 | 7, 0 |
| `%H`, `%k` | Hour, with a 0 before it or not | 15, 15 |
| `%I`, `%l` | Hour up to 12, with a 0 before it or not | 03, 3 |
| `%p`, `%P` | AM or PM | PM, pm |
| `%M`, `%S` | Minute, second | 04, 05 |
| `%s` | Seconds since the start of 1970 | 1809270245 |
| `%%` | A `%` | % |

**Example:**

```euphoria
datetime d = new(2027, 5, 2, 15, 4, 5)
? format(d)                                -- "2027-05-02 15:04:05"
? format(d, "%A, %B %d, %I:%M %p")         -- "Sunday, May 02, 03:04 PM"
? format(d, "%s")                          -- "1809270245"
```

**See also:** [`parse`], [`month_names`], [`now`]

### parse

```euphoria
function parse(sequence val, sequence fmt="%Y-%m-%d %H:%M:%S", integer yylower = -80)
```

Reads a date from a text.

**Parameters:**

- `val`: the text
- `fmt`: what is in it, with these codes of [`format`]: `%Y`, `%y`, `%m`, `%d`, `%H`, `%M` and `%S`
- `yylower`: where a year of two digits falls. With -80 it is not more than 80 years ago, and
  otherwise in the future

**Returns:** A [`datetime`], or -1 if the text is not such a date.

It looks only at the digits, and at their order. What is between them does not matter. It knows no
names of months.

**Example:**

```euphoria
? parse("2027-05-14 20:30:00")                    -- {2027, 5, 14, 20, 30, 0}
? parse("5/14/2027", "%m/%d/%Y")                  -- {2027, 5, 14, 0, 0, 0}
? parse("2027-02-30", "%Y-%m-%d")                 -- -1
? parse("tomorrow")                               -- -1
```

**See also:** [`format`], [`new`]

### add

```euphoria
function add(datetime dt, object qty, integer interval)
```

Gives the date that is some time later.

**Parameters:**

- `dt`: the date
- `qty`: how many
- `interval`: of what: `SECONDS`, `MINUTES`, `HOURS`, `DAYS`, `WEEKS`, `MONTHS` or `YEARS`. With
  `DATE`, `qty` is a time from [`new_time`]

If the new month does not have that day, you get its last day.

With a time without a date, it goes on at 0:00 after midnight.

**Example:**

```euphoria
datetime d = new(2027, 1, 31)
? add(d, 1, DAYS)                     -- {2027, 2, 1, 0, 0, 0}
? add(d, 1, MONTHS)                   -- {2027, 2, 28, 0, 0, 0}
? add(d, 90, MINUTES)                 -- {2027, 1, 31, 1, 30, 0}
? add(d, new_time(8, 15, 0), DATE)    -- {2027, 1, 31, 8, 15, 0}
```

**See also:** [`subtract`], [`diff`]

### subtract

```euphoria
function subtract(datetime dt, atom qty, integer interval)
```

Gives the date that is some time earlier.

**Parameters:**

- `dt`: the date
- `qty`: how many
- `interval`: of what, as for [`add`], but not `DATE`

**Example:**

```euphoria
? subtract(new(2027, 3, 1), 1, DAYS)        -- {2027, 2, 28, 0, 0, 0}
? subtract(new(2027, 3, 1), 2, YEARS)       -- {2025, 3, 1, 0, 0, 0}
```

**See also:** [`add`], [`diff`]

### diff

```euphoria
function diff(datetime dt1, datetime dt2)
```

Gives the number of seconds from one date to another.

**Parameters:**

- `dt1`: the first date
- `dt2`: the second date

**Returns:** The number. It is below 0 if `dt2` is before `dt1`.

**Example:**

```euphoria
atom seconds = diff(new(2027, 1, 1), new(2027, 12, 25))
? seconds / (24 * 60 * 60)      -- 358
```

**See also:** [`add`], [`time`]

[`add`]: #add
[`date`]: #date
[`datetime`]: #datetime
[`day_names`]: #day_names
[`days_in_month`]: #days_in_month
[`days_in_year`]: #days_in_year
[`diff`]: #diff
[`format`]: #format
[`from_date`]: #from_date
[`from_unix`]: #from_unix
[`is_leap_year`]: #is_leap_year
[`month_names`]: #month_names
[`new_time`]: #new_time
[`new`]: #new
[`now_gmt`]: #now_gmt
[`now`]: #now
[`parse`]: #parse
[`subtract`]: #subtract
[`time`]: #time
[`to_unix`]: #to_unix
[`weeks_day`]: #weeks_day
[`years_day`]: #years_day
