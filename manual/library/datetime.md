<!-- Made from include/std/datetime.e by source/make_library.neu: change the comments there -->
# Dates and times

```euphoria
include std/datetime.e
```

Its namespace is `datetime`.

- [Localized Variables](#localized-variables): [`month_names`](#month_names), [`month_abbrs`](#month_abbrs), [`day_names`](#day_names), [`day_abbrs`](#day_abbrs), [`ampm`](#ampm)
- [Date and Time Type Accessors](#date-and-time-type-accessors)
- [Intervals](#intervals)
- [Types](#types): [`datetime`](#datetime)
- [Routines](#routines): [`time`](#time), [`date`](#date), [`from_date`](#from_date), [`now`](#now), [`now_gmt`](#now_gmt), [`new`](#new), [`new_time`](#new_time), [`weeks_day`](#weeks_day), [`years_day`](#years_day), [`is_leap_year`](#is_leap_year), [`days_in_month`](#days_in_month), [`days_in_year`](#days_in_year), [`to_unix`](#to_unix), [`from_unix`](#from_unix), [`format`](#format), [`parse`](#parse), [`add`](#add), [`subtract`](#subtract), [`diff`](#diff)

## Localized Variables

### month_names

```euphoria
sequence month_names
```

Month Names

### month_abbrs

```euphoria
sequence month_abbrs
```

Abbreviations of Month Names

### day_names

```euphoria
sequence day_names
```

Day Names

### day_abbrs

```euphoria
sequence day_abbrs
```

Abbreviations of Day Names

### ampm

```euphoria
sequence ampm
```

AM and PM

## Date and Time Type Accessors

These accessors can be used with the [`datetime`] type.

| Name | Meaning |
| --- | --- |
| `YEAR` | Year (full year, i.e. 2010, 1922, ) |
| `MONTH` | Month (1-12) |
| `DAY` | Day (1-31) |
| `HOUR` | Hour (0-23) |
| `MINUTE` | Minute (0-59) |
| `SECOND` | Second (0-59) |

## Intervals

These constant enums are to be used with the [`add`] and [`subtract`] routines.

| Name | Meaning |
| --- | --- |
| `YEARS` | Years |
| `MONTHS` | Months |
| `WEEKS` | Weeks |
| `DAYS` | Days |
| `HOURS` | Hours |
| `MINUTES` | Minutes |
| `SECONDS` | Seconds |
| `DATE` | Date |

## Types

### datetime

```euphoria
type datetime(object o)
```

Datetime type

**Parameters:**

- `obj`: any object, so no crash takes place.

A datetime type consists of a sequence of length six in the form
`{year, month, day_of_month, hour, minute, second}`. Checks are made to guarantee
those values are in range.

datetime can be used to declare a variable as a datetime type, or used to check if a variable is a datetime type.
(See examples below.)

**Note:** All elements must be integers except for
seconds which could either integer or atom values.

**Example 1:**

```euphoria
include std/datetime.e
datetime x = now() -- x is a datetime variable, and now() returns a datetime
? x
? datetime(x) -- is it a datetime variable?

Result:
{2019,9,8,3,23,23}
1
```

**Example 2:**

```euphoria
include std/datetime.e
object y = {2019,1,10} -- y is not a datetime variable, just a sequence containing a date {year,month,day}
? y
? datetime(y) -- is it a datetime variable?

Result:
{2019,1,10}
0
```

**Example 3:**

```euphoria
include std/datetime.e
datetime z = {2019,1,10} -- z is declared as a datetime type; it is validated on assignment
-- Since what we assigned was not a valid datetime variable, we get an error.

Result:
type_check failure, z is {2019,1,1}
```

## Routines

### time

```euphoria
function time()
```

Returns the number of seconds since some fixed point in the past.

**Returns:** An atom, which represents an absolute number of seconds.

Take the difference between two readings of `time()` to measure, for example, how long
a section of code takes to execute.

On some machines, `time()` can return a negative number. However, you can still use the
difference in calls to `time()` to measure elapsed time.

It counts in steps of 0.001 seconds on Windows, and in much smaller ones on other
systems. Setting the clock of the computer does not change it.

**Example:**

```euphoria
constant ITERATIONS = 1000000
integer p
atom t0, loop_overhead

t0 = time()
for i = 1 to ITERATIONS do
    -- time an empty loop
end for
loop_overhead = time() - t0

t0 = time()
for i = 1 to ITERATIONS do
    p = power(2, 20)
end for
? (time() - t0 - loop_overhead)/ITERATIONS
-- calculates time (in seconds) for one call to power
```

**See also:** [`date`], [`now`]

### date

```euphoria
function date()
```

Returns a sequence with information on the current date.

**Returns:** A sequence of length 8, laid out as follows:

- year  -- since 1900
- month -- January = 1
- day   -- day of month, starting at 1
- hour  -- 0 to 23
- minute -- 0 to 59
- second -- 0 to 59
- day of the week -- Sunday = 1
- day of the year -- January 1st = 1

The value returned for the year is actually the number of years since 1900 (not the last 2 digits of the year).
In the year 2000 this value was 100. In 2001 it was 101, and so on.

**Example:**

```euphoria
include std/datetime.e
sequence now = date()
-- now has: {95,3,24,23,47,38,6,83}
-- i.e. Friday March 24, 1995 at 11:47:38pm, day 83 of the year
```

**See also:** [`time`], [`now`]

### from_date

```euphoria
function from_date(sequence src)
```

Converts a sequence formatted according to the built-in `date` function to a valid datetime
sequence.

**Parameters:**

- `src`: a sequence which `date` might have returned

**Returns:** A sequence, more precisely a [`datetime`], corresponding to the same moment
in time.

**Example:**

```euphoria
include std/datetime.e

sequence a_date
datetime today

a_date = date()
today = from_date(a_date)

?a_date
-- {119,9,20,21,0,57,6,263}

?today
-- {2019,9,20,21,0,57}
```

**See also:** [`date`], [`from_unix`], [`now`], [`new`]

### now

```euphoria
function now()
```

Creates a new datetime value initialized with the current date and time.

**Returns:** A sequence, more precisely a [`datetime`], corresponding to the current
moment in time.

**Example:**

```euphoria
include std/datetime.e
datetime dt = now()
?dt

Result:

{2019,09,19,8,47,13}
```

**See also:** [`from_date`], [`from_unix`], [`new`], [`new_time`], [`now_gmt`]

### now_gmt

```euphoria
function now_gmt()
```

Create a new datetime value that falls into the Greenwich Mean Time (GMT) timezone.

This function will return a datetime that is GMT no matter what timezone the system
is running under.

**Example:**

```euphoria
include std/datetime.e
datetime lt = now() -- local time
datetime gmt = now_gmt()
?lt
?gmt

Result (varies depending on time and date!):

This result is from Central Standard Timezone.

{2019,9,23,11,3,42}
{2019,9,23,16,3,42}
```

**See also:** [`now`]

### new

```euphoria
function new(integer year=0, integer month=0, integer day=0, integer hour=0, integer minute=0, atom second=0)
```

Creates a new datetime value.

**Parameters:**

- `year`: the full year.
- `month`: the month (1-12).
- `day`: the day of the month (1-31).
- `hour`: the hour (0-23) (defaults to 0)
- `minute`: the minute (0-59) (defaults to 0)
- `second`: the second (0-59) (defaults to 0)

**Example:**

```euphoria
dt = new(2010, 1, 1, 0, 0, 0)
-- dt is Jan 1st, 2010
```

**See also:** [`from_date`], [`from_unix`], [`now`], [`new_time`]

### new_time

```euphoria
function new_time(integer hour, integer minute, atom second)
```

Creates a new datetime value with a date of zeros.

**Parameters:**

- `hour`: is the hour (0-23)
- `minute`: is the minute (0-59)
- `second`: is the second (0-59)

**Example:**

```euphoria
dt = new_time(10, 30, 55)
dt is 10:30:55 AM
```

**See also:** [`from_date`], [`from_unix`], [`now`], [`new`]

### weeks_day

```euphoria
function weeks_day(datetime dt)
```

Gets the day of week of the datetime `dt`.

**Parameters:**

- `dt`: a datetime to be queried.

**Returns:** An integer, between 1 (Sunday) and 7 (Saturday).

**Example:**

```euphoria
d = new(2008, 5, 2, 0, 0, 0)
day = weeks_day(d) -- day is 6 because May 2, 2008 is a Friday.
```

### years_day

```euphoria
function years_day(datetime dt)
```

Gets the Julian day of year of the supplied date.

**Parameters:**

- `dt`: a datetime to be queried.

**Returns:** An integer, between 1 and 366.

For dates earlier than 1800, this routine may give inaccurate results if the date
applies to a country other than United Kingdom or a former colony thereof. The
change from Julian to Gregorian calendar took place much earlier in some other
European countries.

**Example:**

```euphoria
d = new(2008, 5, 2, 0, 0, 0)
day = years_day(d) -- day is 123
```

### is_leap_year

```euphoria
function is_leap_year(datetime dt)
```

Determines if `dt` falls within leap year.

**Parameters:**

- `dt`: a datetime to be queried.

**Returns:** An integer, of 1 if leap year, otherwise 0.

**Example:**

```euphoria
d = new(2008, 1, 1, 0, 0, 0)
? is_leap_year(d) -- prints 1
d = new(2005, 1, 1, 0, 0, 0)
? is_leap_year(d) -- prints 0
```

**See also:** [`days_in_month`]

### days_in_month

```euphoria
function days_in_month(datetime dt)
```

Returns the number of days in the month of `dt`.

This takes into account leap year.

**Parameters:**

- `dt`: a datetime to be queried.

**Example:**

```euphoria
d = new(2008, 1, 1, 0, 0, 0)
? days_in_month(d) -- 31
d = new(2008, 2, 1, 0, 0, 0) -- Leap year
? days_in_month(d) -- 29
```

**See also:** [`is_leap_year`]

### days_in_year

```euphoria
function days_in_year(datetime dt)
```

Returns the number of days in the year of `dt`.

This takes into account leap year.

**Parameters:**

- `dt`: a datetime to be queried.

**Example:**

```euphoria
d = new(2007, 1, 1, 0, 0, 0)
? days_in_year(d) -- 365
d = new(2008, 1, 1, 0, 0, 0) -- leap year
? days_in_year(d) -- 366
```

**See also:** [`is_leap_year`], [`days_in_month`]

### to_unix

```euphoria
function to_unix(datetime dt)
```

Converts a datetime value to the Unix numeric format (seconds since `EPOCH_1970`).

**Parameters:**

- `dt`: a datetime to be queried.

**Returns:** An atom, so this will not overflow during the winter 2038-2039.

**Example:**

```euphoria
secs_since_epoch = to_unix(now())
-- secs_since_epoch is equal to the current seconds since epoch
```

**See also:** [`from_unix`], [`format`]

### from_unix

```euphoria
function from_unix(atom unix)
```

Creates a datetime value from the Unix numeric format (seconds since EPOCH).

**Parameters:**

- `unix`: an atom, counting seconds elapsed since EPOCH.

**Returns:** A sequence, more precisely a datetime representing the same moment
in time.

**Example:**

```euphoria
d = from_unix(0)
-- d is 1970-01-01 00:00:00  (zero seconds since EPOCH)
```

**See also:** [`to_unix`], [`from_date`], [`now`], [`new`]

### format

```euphoria
function format(datetime d, sequence pattern = "%Y-%m-%d %H:%M:%S")
```

Formats the date according to the format pattern string.

**Parameters:**

- `d`: a datetime which is to be printed out
- `pattern`: a format string, similar to the ones `sprintf` uses, but with
  some Unicode encoding. The default is `"%Y-%m-%d %H:%M:%S"`.

**Returns:** A string, with the date `d` formatted according to the specification in `pattern`.

Pattern string can include the following specifiers:

- `%%`: a literal %
- `%a`: locale's abbreviated weekday name (e.g., Sun)
- `%A`: locale's full weekday name (e.g., Sunday)
- `%b`: locale's abbreviated month name (e.g., Jan)
- `%B`: locale's full month name (e.g., January)
- `%C`: century; like %Y, except omit last two digits (e.g., 21)
- `%d`: day of month (e.g, 01)
- `%H`: hour (00..23)
- `%I`: hour (01..12)
- `%j`: day of year (001..366)
- `%k`: hour ( 0..23)
- `%l`: hour ( 1..12)
- `%m`: month (01..12)
- `%M`: minute (00..59)
- `%p`: locale's equivalent of either AM or PM; blank if not known
- `%P`: like %p, but lower case
- `%s`: seconds since 1970-01-01 00:00:00 UTC
- `%S`: second (00..60)
- `%u`: day of week (1..7); 1 is Monday
- `%w`: day of week (0..6); 0 is Sunday
- `%y`: last two digits of year (00..99)
- `%Y`: year

**Example 1:**

```euphoria
d = new(2008, 5, 2, 12, 58, 32)
s = format(d, "%Y-%m-%d %H:%M:%S")
-- s is "2008-05-02 12:58:32"
```

**Example 2:**

```euphoria
d = new(2008, 5, 2, 12, 58, 32)
s = format(d, "%A, %B %d '%y %H:%M%p")
-- s is "Friday, May 2 '08 12:58PM"
```

**See also:** [`to_unix`], [`parse`]

### parse

```euphoria
function parse(sequence val, sequence fmt="%Y-%m-%d %H:%M:%S", integer yylower = -80)
```

Parses a datetime string according to the given format.

**Parameters:**

- `val`: string datetime value
- `fmt`: datetime format. Default is `"%Y-%m-%d %H:%M:%S"`
- `yysplit`: Set the maximum difference from the current year when parsing
  a two digit year. Defaults to -80/+20.

**Returns:** A datetime, value.

Only a subset of the format specification is currently supported:

- `%d`: day of month (e.g, 01)
- `%H`: hour (00..23)
- `%m`: month (01..12)
- `%M`: minute (00..59)
- `%S`: second (00..60)
- `%y`: 2-digit year (YY)
- `%Y`: 4-digit year (CCYY)

More format codes will be added in future versions.

All non-format characters in the format string are ignored and are not
matched against the input string.

All non-digits in the input string are ignored.

Parsing Two Digit Years:

When parsing a two digit year `parse` has to make a decision if a given year
is in the past or future. For example, 10/18/44. Is that Oct 18, 1944 or
Oct 18, 2044. A common rule has come about for this purpose and that is the -80/+20
rule. Based on research it was found that more historical events are recorded than
future events, thus it favors history rather than future. Some other applications may
require a different rule, thus the `yylower` parameter can be supplied.

Assuming today is 12/22/2010 here is an example of the -80/+20 rule:
|| YY || Diff   || CCYY ||
| 18   | -92/+8  |  2018 |
| 95   | -15/+85 |  1995 |
| 33   | -77/+23 |  1933 |
| 29   | -81/+19 |  2029 |

Another rule in use is the -50/+50 rule. Therefore, if you supply -50 to the `yylower`
to set the lower bounds, some examples may be (given that today is 12/22/2010):
|| YY || Diff   || CCYY ||
| 18   | -92/+8  |  2018 |
| 95   | -15/+85 |  1995 |
| 33   | -77/+23 |  2033 |
| 29   | -81/+19 |  2029 |

**Note:**

- Since 4.0.1 -- 2-digit year parsing and `yylower` parameter.

**Example 1:**

```euphoria
datetime d = parse("05/01/2009 10:20:30", "%m/%d/%Y %H:%M:%S")
-- d is { 2009, 5, 1, 10, 20, 30 }
```

**Example 2:**

```euphoria
datetime d = parse("05/01/44", "%m/%d/%y", -50) -- -50/+50 rule
-- d is { 2044, 5, 14, 0, 0, 0 }
```

**See also:** [`format`]

### add

```euphoria
function add(datetime dt, object qty, integer interval)
```

Adds a number of *intervals* to a datetime.

**Parameters:**

- `dt`: the base datetime
- `qty`: the number of *intervals* to add. It should be positive.
- `interval`: which kind of interval to add.

**Returns:** A sequence, more precisely a datetime representing the new moment in time.

Please see Constants for Date and Time for a reference of valid intervals.

Do not confuse the item access constants (such as `YEAR`, `MONTH`, `DAY` ) with the
interval constants (`YEARS`, `MONTHS`, `DAYS` ).

When adding `MONTHS`, it is a calendar based addition. For instance, a date of
5/2/2008 with 5 `MONTHS` added will become 10/2/2008. `MONTHS` does not compute the number
of days per each month and the average number of days per month. If the month does not
have the day, the result is the last day of that month: a month after January 31 is
February 28 or 29.

When adding `YEARS`, leap year is taken into account. Adding 4 `YEARS` to a date may result
in a different day of month number due to leap year.

**Example:**

```euphoria
d2 = add(d1, 35, SECONDS) -- add 35 seconds to d1
d2 = add(d1, 7, WEEKS)    -- add 7 weeks to d1
d2 = add(d1, 19, YEARS)   -- add 19 years to d1
```

**See also:** [`subtract`], [`diff`]

### subtract

```euphoria
function subtract(datetime dt, atom qty, integer interval)
```

Subtracts a number of *intervals* to a base datetime.

**Parameters:**

- `dt`: the base datetime
- `qty`: the number of *intervals* to subtract. It should be positive.
- `interval`: which kind of interval to subtract.

**Returns:** A sequence, more precisely a datetime representing the new moment
in time.

Please see Constants for Date and Time for a reference of valid intervals.

See the function `add` for more information on adding and subtracting date
intervals

**Example:**

```euphoria
dt2 = subtract(dt1, 18, MINUTES) -- subtract 18 minutes from dt1
dt2 = subtract(dt1, 7, MONTHS)   -- subtract 7 months from dt1
dt2 = subtract(dt1, 12, HOURS)   -- subtract 12 hours from dt1
```

**See also:** [`add`], [`diff`]

### diff

```euphoria
function diff(datetime dt1, datetime dt2)
```

Computes the difference, in seconds, between two dates.

**Parameters:**

- `dt1`: the end datetime
- `dt2`: the start datetime

**Returns:** An atom, the number of seconds elapsed from `dt2` to `dt1`.

`dt2` is subtracted from `dt1`, therefore, you can come up with a negative
value.

**Example:**

```euphoria
d1 = now()
sleep(15)  -- sleep for 15 seconds
d2 = now()

i = diff(d1, d2) -- i is 15
```

**See also:** [`add`], [`subtract`]

[`add`]: #add
[`date`]: #date
[`datetime`]: #datetime
[`days_in_month`]: #days_in_month
[`diff`]: #diff
[`format`]: #format
[`from_date`]: #from_date
[`from_unix`]: #from_unix
[`is_leap_year`]: #is_leap_year
[`new_time`]: #new_time
[`new`]: #new
[`now_gmt`]: #now_gmt
[`now`]: #now
[`parse`]: #parse
[`subtract`]: #subtract
[`time`]: #time
[`to_unix`]: #to_unix
