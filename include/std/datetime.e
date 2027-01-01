--****
-- # Dates and times
--
-- A date with a time is a sequence of six numbers: `{year, month, day, hour, minute, second}`. The
-- type [`datetime`] is for these.
--
-- ```
-- datetime party = new(2027, 5, 14, 20, 30)
-- ? party                                       -- {2027, 5, 14, 20, 30, 0}
-- ? format(party, "%A, %B %d, %H:%M")           -- "Friday, May 14, 20:30"
-- ? format(add(party, 2, WEEKS), "%Y-%m-%d")    -- "2027-05-28"
-- ```
--
-- Two of these names are in other parts of the library too. If a program has both, write
-- `datetime:format`, and `datetime:new`.
namespace datetime

include std/seqops.e

integer yydiff = 80

include std/dll.e
include std/machine.e
include std/types.e

ifdef LINUX then
	constant gmtime_ = dll:define_c_func(dll:open_dll(""), "gmtime", {dll:C_POINTER}, dll:C_POINTER)
	constant time_ = dll:define_c_func(dll:open_dll(""), "time", {dll:C_POINTER}, dll:C_POINTER)
elsifdef OSX then
	constant gmtime_ = dll:define_c_func(dll:open_dll("libc.dylib"), "gmtime", {dll:C_POINTER}, dll:C_POINTER)
	constant time_ = dll:define_c_func(dll:open_dll("libc.dylib"), "time", {dll:C_POINTER}, dll:C_INT)
elsifdef WINDOWS then
	constant gmtime_ = dll:define_c_func(dll:open_dll("msvcrt.dll"), "+gmtime", {dll:C_POINTER}, dll:C_POINTER)
	constant time_ = dll:define_c_proc(dll:open_dll("kernel32.dll"), "GetSystemTimeAsFileTime", {dll:C_POINTER})
elsifdef UNIX then
	constant gmtime_ = dll:define_c_func(STDLIB, "gmtime", {dll:C_POINTER}, dll:C_POINTER)
	constant time_ = dll:define_c_func(STDLIB, "time", {dll:C_POINTER}, dll:C_INT)
end ifdef

enum TM_SEC, TM_MIN, TM_HOUR, TM_MDAY, TM_MON, TM_YEAR --, TM_WDAY, TM_YDAY, TM_ISDST

function time()
	ifdef WINDOWS then
		atom ptra, valhi, vallow, deltahi, deltalow
		deltahi = 27111902
		deltalow = 3577643008
		ptra = machine:allocate(8)
		c_proc(time_, {ptra})
		vallow = peek4u(ptra)
		valhi = peek4u(ptra+4)
		machine:free(ptra)
		vallow -= deltalow
		valhi -= deltahi
		if vallow < 0 then
			vallow += power(2, 32)
			valhi -= 1
		end if
		return floor(((valhi * power(2,32)) + vallow) / 10000000)
	elsedef
		return c_func(time_, {dll:NULL})
	end ifdef
end function

function gmtime(atom time)
	sequence ret
	atom timep, tm_p
	integer n

	timep = machine:allocate( sizeof( C_POINTER ) )
	poke_pointer(timep, time)
	
	tm_p = c_func(gmtime_, {timep})
	
	machine:free(timep)
	if tm_p != 0 then
		return peek4s(tm_p & 9 )
	else
		return repeat( 0, 9 )
	end if
end function

constant
	Gregorian_Reformation = 1752,
	Gregorian_Reformation00 = 1700,
	DaysPerMonth = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31},
	EPOCH_1970 = 62135856000,
	DayLengthInSeconds = 86400

-- Helpers ------------------------------------------------------------------

function tolower(object x)
	return seqops:like(x + (x >= 'A' and x <= 'Z') * ('a' - 'A'), x)
end function

-- Date Handling ------------------------------------------------------------

function isLeap(integer year) -- returns integer (0 or 1)
	sequence ly

		ly = (remainder(year, {4, 100, 400, 3200, 80000})=0)

		if not ly[1] then return 0 end if

		if year <= Gregorian_Reformation then
				return 1 -- ly[1] can't possibly be 0 here so set shortcut as '1'.
		else
				return ly[1] - ly[2] + ly[3] - ly[4] + ly[5]
		end if
end function

function daysInMonth(integer year, integer month) -- returns a month_
	if year = Gregorian_Reformation and month = 9 then
		return 19
	elsif month != 2 then
		return DaysPerMonth[month]
	else
		return DaysPerMonth[month] + isLeap(year)
	end if
end function

function daysInYear(integer year) -- returns a jday_ (355, 365 or 366)
	if year = Gregorian_Reformation then
		return 355
	end if
	
	return 365 + isLeap(year)
end function

-- Functions using the new data-types

function julianDayOfYear(object ymd) -- returns an integer
	integer year, month, day
	integer d

	year = ymd[1]
	month = ymd[2]
	day = ymd[3]

	if month = 1 then return day end if

	d = 0
	for i = 1 to month - 1 do
		d += daysInMonth(year, i)
	end for

	d += day

	if year = Gregorian_Reformation and month = 9 then
		if day > 13 then
			d -= 11
		elsif day > 2 then
			return 0
		end if
	end if

	return d
end function

function julianDay(object ymd) -- returns an integer
	integer year
	integer j, greg00

	year = ymd[1]
	j = julianDayOfYear(ymd)

	year  -= 1
	greg00 = year - Gregorian_Reformation00

	j += (
		365 * year
		+ floor(year/4)
		+ (greg00 > 0)
			* (
				- floor(greg00/100)
				+ floor(greg00/400+.25)
			)
		- 11 * (year >= Gregorian_Reformation)
	)

	if year >= 3200 then
		j -= floor(year/ 3200)
		if year >= 80000 then
			j += floor(year/80000)
		end if
	end if

	return j
end function

function julianDate(integer j) -- returns a Date
	integer year, doy

	-- Take a guesstimate at the year -- this is usually v.close
	if j >= 0 then
		year = floor(j / (12 * 30.43687604)) + 1
	else
		year = -floor(-j / 365.25) + 1
	end if

	-- Calculate the day in the guessed year
	doy = j - (julianDay({year, 1, 1}) - 1) -- = j - last day of prev year

	-- Correct any errors

	-- The guesstimate is usually so close that these whiles could probably
	-- be made into ifs, but I haven't checked all possible dates yet... ;)

	while doy <= 0 do -- we guessed too high for the year
		year -= 1
		doy += daysInYear(year)
	end while

	while doy > daysInYear(year) do -- we guessed too low
		doy -= daysInYear(year)
		year += 1
	end while

	-- guess month
	if doy <= daysInMonth(year, 1) then
		return {year, 1, doy}
	end if
	for month = 2 to 12 do
		doy -= daysInMonth(year, month-1)
		if doy <= daysInMonth(year, month) then
			return {year, month, doy}
		end if
	end for

	-- Skip to the next year on overflow
	-- The alternative is a crash, listed below
	return {year+1, 1, doy-31}
end function

-- Conversions to and from seconds

function datetimeToSeconds(object dt) -- returns an atom
	if equal(dt[1..3], {0,0,0}) then -- a time without a date
		return (dt[4] * 60 + dt[5]) * 60 + dt[6]
	end if
	return julianDay(dt) * DayLengthInSeconds + (dt[4] * 60 + dt[5]) * 60 + dt[6]
end function

function secondsToDateTime(atom seconds) -- returns a DateTime
	integer days, minutes, hours

	days = floor(seconds / DayLengthInSeconds)
	seconds = remainder(seconds, DayLengthInSeconds)

		hours = floor( seconds / 3600 )
		seconds -= hours * 3600

		minutes = floor( seconds / 60 )
		seconds -= minutes* 60
	return julianDate(days) & {hours, minutes, seconds}
end function

--****
-- ## Names of months and days
--
-- [`format`] uses these. They are variables, so a program can put the words of another language in
-- them.

--**
-- The twelve months: `"January"`, `"February"` and so on.

public sequence month_names = { 
	"January", "February", "March", "April", "May", "June", 
	"July", "August", "September", "October", "November", "December" 
}

--**
-- The twelve months in short: `"Jan"`, `"Feb"` and so on.

public sequence month_abbrs = { 
	"Jan", "Feb", "Mar", "Apr", "May", "Jun",
	"Jul", "Aug", "Sep", "Oct", "Nov", "Dec" 
}

--**
-- The seven days. The first one is `"Sunday"`.

public sequence day_names = { 
	"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday",
	"Saturday" 
}

--**
-- The seven days in short. The first one is `"Sun"`.

public sequence day_abbrs = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }

--**
-- `{"AM", "PM"}`

public sequence ampm = { "AM", "PM" }

--****
-- ## Parts of a date
--
-- These are the positions in a [`datetime`]: `party[YEAR]` is the year of `party`.

public enum	
	--**
	-- The year, in full
	
	YEAR, 
	
	--**
	-- Month (1-12)
	
	MONTH, 
	
	--**
	-- Day (1-31)
	
	DAY, 
	
	--**
	-- Hour (0-23)
	
	HOUR,
		
	--**
	-- Minute (0-59)
	
	MINUTE,
		
	--**
	-- Second (from 0 up to 60)
	
	SECOND

--****
-- ## Lengths of time
--
-- These are for [`add`] and [`subtract`]. Do not take `YEAR` for `YEARS`: the one without the s is a
-- part of a date.

public enum 
	--**
	-- Years
	YEARS,
		
	--**
	-- Months
	MONTHS, 

	--**
	-- Weeks
	WEEKS, 

	--**
	-- Days
	DAYS,
	
	--**
	-- Hours
	HOURS,
	
	--**
	-- Minutes
	MINUTES, 

	--**
	-- Seconds
	SECONDS, 

	--**
	-- A time from [`new_time`]
	DATE

--****
-- ## The type

--**
-- A date with a time: `{year, month, day, hour, minute, second}`. It has to be one that exists, so
-- February 30 does not fit. The second can have a part after the decimal point.
--
-- If year, month and day are all 0, it is a time without a date: see [`new_time`].
--
-- Example:
-- ```
-- ? datetime({2027, 1, 10, 12, 0, 0})      -- 1
-- ? datetime({2027, 2, 30, 12, 0, 0})      -- 0
-- ? datetime({2027, 1, 10})                -- 0
-- ```
--
-- See Also:
-- [`new`], [`now`]

public type datetime(object o)
	if atom(o) then return 0 end if

	if length(o) != 6 then return 0 end if

	if not integer(o[YEAR]) then return 0 end if

	if not integer(o[MONTH]) then return 0 end if

	if not integer(o[DAY]) then return 0 end if

	if not integer(o[HOUR]) then return 0 end if

	if not integer(o[MINUTE]) then return 0 end if

	if not atom(o[SECOND]) then return 0 end if

	if not equal(o[1..3], {0,0,0}) then
		-- Special case of all zeros is allowed; used when the data is a time only.
		if o[MONTH] < 1 then return 0 end if

		if o[MONTH] > 12 then return 0 end if

		if o[DAY] < 1 then return 0 end if

		if o[DAY] > daysInMonth(o[YEAR],o[MONTH]) then return 0 end if
	end if

	if o[HOUR] < 0 then return 0 end if

	if o[HOUR] > 23 then return 0 end if

	if o[MINUTE] < 0 then return 0 end if

	if o[MINUTE] > 59 then return 0 end if

	if o[SECOND] < 0 then return 0 end if

	if o[SECOND] >= 60 then return 0 end if

	return 1
end type

--****
-- ## Routines

--****
-- Built-in: function time()
-- Gives a number of seconds, to measure how long something takes.
--
-- The number itself means nothing. The difference between two of them is the time that has passed. It
-- counts in steps of 0.001 second on Windows, and in smaller ones on other systems. Changing the
-- clock of the computer does not change it.
--
-- Example:
-- ```
-- atom start = time()
-- integer total = 0
-- for i = 1 to 1_000_000 do
--     total += i
-- end for
-- printf(1, "That took %.3f seconds\n", {time() - start})
-- ```
--
-- See Also:
-- [`now`], [`date`]
 
--****
-- Built-in: function date()
-- Gives the date and the time of now, as eight numbers. [`now`] is easier to use.
--
-- Returns:
-- `{year, month, day, hour, minute, second, day of the week, day of the year}`. The year counts from
-- 1900, so 127 is 2027. Sunday is 1, and January 1 is 1.
--
-- See Also:
-- [`now`], [`from_date`], [`time`]

--**
-- Makes a [`datetime`] from what [`date`] gives.
--
-- Parameters:
-- - `src`: the eight numbers
--
-- Example:
-- ```
-- ? from_date({127, 1, 15, 21, 0, 57, 6, 15})      -- {2027, 1, 15, 21, 0, 57}
-- ```
--
-- See Also:
-- [`now`]

public function from_date(sequence src)
	return {src[YEAR]+1900, src[MONTH], src[DAY], src[HOUR], src[MINUTE], src[SECOND]}
end function

--**
-- Gives the date and the time of now, where you are.
--
-- Returns:
-- A [`datetime`].
--
-- Example:
-- ```
-- ? now()      -- such as {2027, 1, 15, 21, 0, 57}
-- ```
--
-- See Also:
-- [`now_gmt`], [`new`], [`format`]

public function now()
	return from_date(date())
end function

--**
-- Gives the date and the time of now in Greenwich (UTC), wherever you are.
--
-- Returns:
-- A [`datetime`].
--
-- See Also:
-- [`now`], [`to_unix`]

public function now_gmt()
	sequence t1 = gmtime(time())

	return { 
		t1[TM_YEAR] + 1900, t1[TM_MON] + 1, t1[TM_MDAY], 
		t1[TM_HOUR], t1[TM_MIN], t1[TM_SEC]
	}
end function

--**
-- Makes a [`datetime`].
--
-- Parameters:
-- - `year`: the year, in full
-- - `month`: 1 to 12
-- - `day`: 1 to 31
-- - `hour`: 0 to 23
-- - `minute`: 0 to 59
-- - `second`: from 0 up to 60
--
-- If all are 0, or left out, you get the time of now.
--
-- Errors:
-- The program stops if there is no such date.
--
-- Example:
-- ```
-- ? new(2027, 5, 14)              -- {2027, 5, 14, 0, 0, 0}
-- ? new(2027, 5, 14, 20, 30)      -- {2027, 5, 14, 20, 30, 0}
-- ```
--
-- See Also:
-- [`new_time`], [`now`], [`parse`]

public function new(integer year=0, integer month=0, integer day=0,
			integer hour=0, integer minute=0, atom second=0)
	datetime d
	d = {year, month, day, hour, minute, second}
	if equal(d, {0,0,0,0,0,0}) then
		return now()
	else
		return d
	end if
end function

--**
-- Makes a time without a date.
--
-- Parameters:
-- - `hour`: 0 to 23
-- - `minute`: 0 to 59
-- - `second`: from 0 up to 60
--
-- Returns:
-- A [`datetime`] with 0 for year, month and day.
--
-- Example:
-- ```
-- datetime start = new_time(23, 30, 0)
-- ? start                       -- {0, 0, 0, 23, 30, 0}
-- ? add(start, 1, HOURS)        -- {0, 0, 0, 0, 30, 0}
-- ```
--
-- See Also:
-- [`new`]

public function new_time(integer hour, integer minute, atom second)
	datetime d = {0, 0, 0, hour, minute, second}
	return d
end function

--**
-- Gives the day of the week.
--
-- Parameters:
-- - `dt`: the date
--
-- Returns:
-- 1 for Sunday, up to 7 for Saturday.
--
-- Example:
-- ```
-- ? weeks_day(new(2027, 5, 14))                  -- 6
-- ? day_names[weeks_day(new(2027, 5, 14))]       -- "Friday"
-- ```
--
-- See Also:
-- [`years_day`], [`day_names`]

public function weeks_day(datetime dt)
	return remainder(julianDay(dt)-1+4094, 7) + 1
end function

--**
-- Gives the day of the year.
--
-- Parameters:
-- - `dt`: the date
--
-- Returns:
-- 1 to 366.
--
-- Example:
-- ```
-- ? years_day(new(2027, 2, 1))      -- 32
-- ```
--
-- See Also:
-- [`weeks_day`]

public function years_day(datetime dt)
	return julianDayOfYear({dt[YEAR], dt[MONTH], dt[DAY]})
end function

--**
-- Says whether the year of a date has a February 29.
--
-- Parameters:
-- - `dt`: the date
--
-- Returns:
-- 1 or 0.
--
-- Example:
-- ```
-- ? is_leap_year(new(2028, 1, 1))      -- 1
-- ? is_leap_year(new(2027, 1, 1))      -- 0
-- ```
--
-- See Also:
-- [`days_in_year`], [`days_in_month`]

public function is_leap_year(datetime dt)
	return isLeap(dt[YEAR])
end function

--**
-- Gives the number of days in the month of a date.
--
-- Parameters:
-- - `dt`: the date
--
-- Example:
-- ```
-- ? days_in_month(new(2027, 2, 1))      -- 28
-- ? days_in_month(new(2028, 2, 1))      -- 29
-- ```
--
-- See Also:
-- [`days_in_year`], [`is_leap_year`]

public function days_in_month(datetime dt)
	return daysInMonth(dt[YEAR], dt[MONTH])
end function

--**
-- Gives the number of days in the year of a date.
--
-- Parameters:
-- - `dt`: the date
--
-- Example:
-- ```
-- ? days_in_year(new(2027, 1, 1))      -- 365
-- ```
--
-- See Also:
-- [`days_in_month`], [`is_leap_year`]

public function days_in_year(datetime dt)
	return daysInYear(dt[YEAR])
end function

--**
-- Gives the number of seconds since the start of 1970. Many other programs keep a time like that.
--
-- Parameters:
-- - `dt`: the date, which has to be in UTC, such as from [`now_gmt`]
--
-- Example:
-- ```
-- ? to_unix(new(2000, 1, 1))      -- 946684800
-- ```
--
-- See Also:
-- [`from_unix`], [`now_gmt`]

public function to_unix(datetime dt)
	return datetimeToSeconds(dt) - EPOCH_1970
end function

--**
-- Makes a [`datetime`] from the number of seconds since the start of 1970. It is in UTC.
--
-- Parameters:
-- - `unix`: the number
--
-- Example:
-- ```
-- ? from_unix(946684800)      -- {2000, 1, 1, 0, 0, 0}
-- ```
--
-- See Also:
-- [`to_unix`]

public function from_unix(atom unix)
	return secondsToDateTime(EPOCH_1970 + unix)
end function

--**
-- Writes a date as a text.
--
-- Parameters:
-- - `d`: the date
-- - `pattern`: how to write it: a text, with these codes in it
--
-- | Code | What comes there | For May 2, 2027, 15:04:05 |
-- | --- | --- | --- |
-- | `%Y`, `%y`, `%C` | Year, its last two digits, its first two | 2027, 27, 20 |
-- | `%m`, `%B`, `%b` | Month | 05, May, May |
-- | `%d`, `%j` | Day of the month, of the year | 02, 122 |
-- | `%A`, `%a` | Day of the week | Sunday, Sun |
-- | `%u`, `%w` | The same as a number: Sunday is 7, or 0 | 7, 0 |
-- | `%H`, `%k` | Hour, with a 0 before it or not | 15, 15 |
-- | `%I`, `%l` | Hour up to 12, with a 0 before it or not | 03, 3 |
-- | `%p`, `%P` | AM or PM | PM, pm |
-- | `%M`, `%S` | Minute, second | 04, 05 |
-- | `%s` | Seconds since the start of 1970 | 1809270245 |
-- | `%%` | A `%` | % |
--
-- Example:
-- ```
-- datetime d = new(2027, 5, 2, 15, 4, 5)
-- ? format(d)                                -- "2027-05-02 15:04:05"
-- ? format(d, "%A, %B %d, %I:%M %p")         -- "Sunday, May 02, 03:04 PM"
-- ? format(d, "%s")                          -- "1809270245"
-- ```
--
-- See Also:
-- [`parse`], [`month_names`], [`now`]

public function format(datetime d, sequence pattern = "%Y-%m-%d %H:%M:%S")
	integer in_fmt, ch, tmp
	sequence res

	in_fmt = 0
	res = ""

	for i = 1 to length(pattern) do
		ch = pattern[i]

		if in_fmt then
			in_fmt = 0

			if ch = '%' then
				res &= '%'
			elsif ch = 'a' then
				res &= day_abbrs[weeks_day(d)]
			elsif ch = 'A' then
				res &= day_names[weeks_day(d)]
			elsif ch = 'b' then
				res &= month_abbrs[d[MONTH]]
			elsif ch = 'B' then
				res &= month_names[d[MONTH]]
			elsif ch = 'C' then
				res &= sprintf("%02d", d[YEAR] / 100)
			elsif ch = 'd' then
				res &= sprintf("%02d", d[DAY])
			elsif ch = 'H' then
				res &= sprintf("%02d", d[HOUR])
			elsif ch = 'I' then
				tmp = d[HOUR]
				if tmp > 12 then
					tmp -= 12
				elsif tmp = 0 then
					tmp = 12
				end if
				res &= sprintf("%02d", tmp)
			elsif ch = 'j' then
				res &= sprintf("%d", julianDayOfYear(d))
			elsif ch = 'k' then
				res &= sprintf("%d", d[HOUR])
			elsif ch = 'l' then
				tmp = d[HOUR]
				if tmp > 12 then
					tmp -= 12
				elsif tmp = 0 then
					tmp = 12
				end if
				res &= sprintf("%d", tmp)
			elsif ch = 'm' then
				res &= sprintf("%02d", d[MONTH])
			elsif ch = 'M' then
				res &= sprintf("%02d", d[MINUTE])
			elsif ch = 'p' then
				if d[HOUR] < 12 then
					res &= ampm[1]
				else
					res &= ampm[2]
				end if
			elsif ch = 'P' then
				if d[HOUR] < 12 then
					res &= tolower(ampm[1])
				else
					res &= tolower(ampm[2])
				end if
			elsif ch = 's' then
				res &= sprintf("%d", to_unix(d))
			elsif ch = 'S' then
				res &= sprintf("%02d", d[SECOND])
			elsif ch = 'u' then
				tmp = weeks_day(d)
				if tmp = 1 then
					res &= "7" -- Sunday
				else
					res &= sprintf("%d", weeks_day(d) - 1)
				end if
			elsif ch = 'w' then
				res &= sprintf("%d", weeks_day(d) - 1)
			elsif ch = 'y' then
			   tmp = floor(d[YEAR] / 100)
			   res &= sprintf("%02d", d[YEAR] - (tmp * 100))
			elsif ch = 'Y' then
				res &= sprintf("%04d", d[YEAR])
			else
				-- TODO: error or just add?
			end if
		elsif ch = '%' then
			in_fmt = 1
		else
			res &= ch
		end if
	end for
	return res
end function

--
-- Used to determine how to handle %y in parse()
--

constant date_now = now()

--**
-- Reads a date from a text.
--
-- Parameters:
-- - `val`: the text
-- - `fmt`: what is in it, with these codes of [`format`]: `%Y`, `%y`, `%m`, `%d`, `%H`, `%M` and `%S`
-- - `yylower`: where a year of two digits falls. With -80 it is not more than 80 years ago, and
--   otherwise in the future
--
-- Returns:
-- A [`datetime`], or -1 if the text is not such a date.
--
-- It looks only at the digits, and at their order. What is between them does not matter. It knows no
-- names of months.
--
-- Example:
-- ```
-- ? parse("2027-05-14 20:30:00")                    -- {2027, 5, 14, 20, 30, 0}
-- ? parse("5/14/2027", "%m/%d/%Y")                  -- {2027, 5, 14, 0, 0, 0}
-- ? parse("2027-02-30", "%Y-%m-%d")                 -- -1
-- ? parse("tomorrow")                               -- -1
-- ```
--
-- See Also:
-- [`format`], [`new`]

public function parse(sequence val, sequence fmt="%Y-%m-%d %H:%M:%S", integer yylower = -80)
	integer fpos = 1, spos = 1, maxlen, rpos 
	sequence res = {0,0,0,0,0,0}

	while fpos <= length(fmt) do
		if fmt[fpos] = '%' then
			fpos += 1

			switch fmt[fpos] do
				case 'Y' then
					rpos = 1
					maxlen = 4

				case 'y' then
					rpos = 1
					maxlen = 2

				case 'm' then
					rpos = 2
					maxlen = 2

				case 'd' then
					rpos = 3
					maxlen = 2

				case 'H' then
					rpos = 4
					maxlen = 2

				case 'M' then
					rpos = 5
					maxlen = 2

				case 'S' then
					rpos = 6
					maxlen = 2

				case else
					-- Ignore any invalid format character.
					rpos = 0
					
			end switch
			
			if rpos then
				integer got
				integer epos
				while spos <= length(val) do
					if types:t_digit(val[spos]) then
						exit
					end if
					spos += 1
				end while
			    
				epos = spos + 1
				while epos <= length(val) and epos < spos + maxlen do
					if not types:t_digit(val[epos]) then
						exit
					end if
					epos += 1
				end while
				
				if spos > length(val) then
					return -1
				end if
				got = 0
				for i = spos to epos - 1 do
					got = got * 10 + val[i] - '0'
				end for

				-- If this is a 2 digit year we have to do some special handling
				if fmt[fpos] = 'y' then
					-- Adjust the date to be not more than yysplit years ago
					integer century = floor(date_now[YEAR] / 100) * 100
					integer year = got + (century - 100)
					if year < (date_now[YEAR] + yylower) then
						year = got + century
					end if

					got = year
				end if

				res[rpos] = got
				spos = epos
			end if
		end if
		fpos += 1

	end while

	-- Ensure that what we got could be a date-time value.
	if not datetime(res) then
		return -1
	end if
	
	-- Ensure no remaining digits in string.
	while spos <= length(val) do
		if types:t_digit(val[spos]) then
			return -1
		end if
		spos += 1
	end while
	
	return res
end function

function day_or_last(integer day, integer year, integer month)
-- the day, or the last one of the month if that is before it
	if day > daysInMonth(year, month) then
		return daysInMonth(year, month)
	end if
	return day
end function

--**
-- Gives the date that is some time later.
--
-- Parameters:
-- - `dt`: the date
-- - `qty`: how many
-- - `interval`: of what: `SECONDS`, `MINUTES`, `HOURS`, `DAYS`, `WEEKS`, `MONTHS` or `YEARS`. With
--   `DATE`, `qty` is a time from [`new_time`]
--
-- If the new month does not have that day, you get its last day.
--
-- With a time without a date, it goes on at 0:00 after midnight.
--
-- Example:
-- ```
-- datetime d = new(2027, 1, 31)
-- ? add(d, 1, DAYS)                     -- {2027, 2, 1, 0, 0, 0}
-- ? add(d, 1, MONTHS)                   -- {2027, 2, 28, 0, 0, 0}
-- ? add(d, 90, MINUTES)                 -- {2027, 1, 31, 1, 30, 0}
-- ? add(d, new_time(8, 15, 0), DATE)    -- {2027, 1, 31, 8, 15, 0}
-- ```
--
-- See Also:
-- [`subtract`], [`diff`]

public function add(datetime dt, object qty, integer interval)
	integer no_date = equal(dt[YEAR .. DAY], {0,0,0})

	if no_date and (interval = MONTHS or interval = YEARS) then
		return dt
	elsif interval = SECONDS then
	elsif interval = MINUTES then
		qty *= 60
	elsif interval = HOURS then
		qty *= 3600
	elsif interval = DAYS then
		qty *= 86400
	elsif interval = WEEKS then
		qty *= 604800
	elsif interval = MONTHS then
		if qty < 0 then
			qty = -floor(-qty)
		end if
		integer months = dt[YEAR] * 12 + dt[MONTH] - 1 + floor(qty)
		integer year = floor(months / 12), month = months - year * 12 + 1
		-- all at once, because it has to be a date
		return {year, month, day_or_last(dt[DAY], year, month)} & dt[HOUR .. SECOND]
	elsif interval = YEARS then
		integer year = dt[YEAR] + qty
		-- all at once, because it has to be a date
		return {year, dt[MONTH], day_or_last(dt[DAY], year, dt[MONTH])} & dt[HOUR .. SECOND]
	elsif interval = DATE then
		qty = datetimeToSeconds(qty)
	end if

	if no_date then
		-- the time of day, which goes around at midnight
		atom seconds = datetimeToSeconds(dt) + qty
		seconds -= floor(seconds / DayLengthInSeconds) * DayLengthInSeconds
		dt = secondsToDateTime(seconds)
		return {0, 0, 0} & dt[HOUR .. SECOND]
	end if
	return secondsToDateTime(datetimeToSeconds(dt) + qty)
end function

--**
-- Gives the date that is some time earlier.
--
-- Parameters:
-- - `dt`: the date
-- - `qty`: how many
-- - `interval`: of what, as for [`add`], but not `DATE`
--
-- Example:
-- ```
-- ? subtract(new(2027, 3, 1), 1, DAYS)        -- {2027, 2, 28, 0, 0, 0}
-- ? subtract(new(2027, 3, 1), 2, YEARS)       -- {2025, 3, 1, 0, 0, 0}
-- ```
--
-- See Also:
-- [`add`], [`diff`]

public function subtract(datetime dt, atom qty, integer interval)
	return add(dt, -(qty), interval)
end function

--**
-- Gives the number of seconds from one date to another.
--
-- Parameters:
-- - `dt1`: the first date
-- - `dt2`: the second date
--
-- Returns:
-- The number. It is below 0 if `dt2` is before `dt1`.
--
-- Example:
-- ```
-- atom seconds = diff(new(2027, 1, 1), new(2027, 12, 25))
-- ? seconds / (24 * 60 * 60)      -- 358
-- ```
--
-- See Also:
-- [`add`], [`time`]

public function diff(datetime dt1, datetime dt2)
	return datetimeToSeconds(dt2) - datetimeToSeconds(dt1)
end function
