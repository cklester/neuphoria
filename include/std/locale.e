--****
-- # Languages and countries
--
-- Writes numbers, money and dates the way a country does, and shows the texts of a program in
-- another language.
--
-- ```
-- include std/locale.e
-- include std/datetime.e as dt
--
-- if locale:set("de_DE") then
--     puts(1, number(1234.5) & "\n")      -- 1.234,50
--     puts(1, money(1234.5) & "\n")       -- 1.234,50 €
--     puts(1, locale:datetime("%A, %d. %B %Y", dt:new(2027, 3, 6)) & "\n")
--                                         -- Samstag, 06. März 2027
-- end if
-- ```
--
-- A **locale** is a language and a country. Its name is `de_DE` for German in Germany, and `de_AT`
-- for German in Austria. [Names of languages and countries](localeconv.md) has a list.
--
-- Windows knows all of them. On Linux, only those that are installed work: `locale -a` lists them.
namespace locale

include std/datetime.e as dt
include std/dll.e
include std/filesys.e
include std/io.e
include std/localeconv.e as lcc
include std/machine.e
include std/map.e
include std/mathcons.e
include std/search.e
include std/text.e
include std/eds.e
include std/types.e

------------------------------------------------------------------------------------------
--
-- Local Constants
--
------------------------------------------------------------------------------------------

constant P = dll:C_POINTER, I = dll:C_INT, L = dll:C_LONG

------------------------------------------------------------------------------------------
--
-- Local Variables
--
------------------------------------------------------------------------------------------

object def_lang = 0

object lang_path = 0

--****
-- ## Texts in other languages
--
-- Put the texts of each language in a file of its own, and ask for them with [`translate`]:
--
-- ```text
-- # de.lng
-- hello Hallo
-- greeting = %s, %s!
-- file not found = Die Datei gibt es nicht
-- ```
--
-- ```
-- set_lang_path("languages")       -- the folder with the files
-- locale:set("de_DE")              -- reads de_DE.lng, or else de.lng
-- puts(1, translate("hello"))      -- Hallo
-- ```

--**
-- Sets the folder in which [`set`] and [`lang_load`] look for language files.
--
-- Parameters:
-- - `pp`: the folder, `""` for the usual places of [`locate_file`], or 0, as at the start. With 0,
--   [`set`] reads no language file.
--
-- See Also:
-- [`get_lang_path`], [`set`]

public procedure set_lang_path(object pp)
	lang_path = pp
end procedure

--**
-- Returns the folder that [`set_lang_path`] has set, or 0.

public function get_lang_path()
	return lang_path
end function

--**
-- Reads a language file.
--
-- Parameters:
-- - `filename`: the file. Without an extension, it is `.lng`.
--
-- Returns:
-- The texts, for [`translate`] and [`set_def_lang`], or 0 if the file cannot be read.
--
-- Comments:
-- Each line of the file is one of these:
--
-- | Line | Meaning |
-- | --- | --- |
-- | `# anything` | a comment |
-- | `hello Hallo` | the text for a word: it starts after the first space |
-- | `not found = Nicht gefunden` | the text for anything up to the first `=` |
-- | empty | nothing |
--
-- So a text that has a `=` in it always needs one before it too: `sum = a = b`.
--
-- A text that ends with `&` goes on in the next line:
--
-- ```text
-- help = &
-- The first line &
-- and the second
-- ```
--
-- The file is in UTF-8.
--
-- See Also:
-- [`translate`], [`set_lang_path`]

public function lang_load(sequence filename)
	object lines
	sequence line, key, msg
	integer delim
	integer cont -- continuation
	map:map keylang
	map:map altlang
	
	keylang = map:new()
	altlang = map:new()
	cont = 0
	filename = filesys:defaultext(filename, "lng")

	if sequence(lang_path) and length(lang_path) > 0 then
		sequence tempname 
		tempname = filesys:locate_file(filename, {lang_path})
		if equal(tempname, filename) then
			filename = filesys:locate_file(filename)
		else
			filename = tempname
		end if
	else
		filename = filesys:locate_file(filename)
	end if

	lines = io:read_lines(filename)
	if atom(lines) then
		return 0  -- Language maps unchanged.
	end if

	for i = 1 to length(lines) do
		
		if cont then

			line = text:trim_tail(lines[i])
			if length(line) and line[$] = '&' then
				msg &= line[1..$-1] & '\n'
			else
				msg &= line
				map:put(keylang, key, msg)
				map:put(altlang, msg, key)
				cont = 0
			end if
		else
			line = text:trim(lines[i])
			if length(line) = 0 then
				continue
			end if
			if line[1] = '#' then
				continue
			end if
			
			delim = find('=', line)
			if delim = 0 then
				delim = find(' ', line)
				integer tab = find('\t', line)
				if tab and (delim = 0 or tab < delim) then
					delim = tab
				end if
			end if
			
			if delim = 0 then
				-- Ignore lines with missing translation text
				continue
			end if
			
			key = text:trim(line[1..delim-1])
			if line[$] = '&' then
				cont = 1
				msg = text:trim(line[delim+1..$-1])
				if length(msg) > 0 then
					msg &= '\n'
				end if
			else
				msg = text:trim(line[delim+1..$])
				map:put(keylang, key, msg)
				map:put(altlang, msg, key)
			end if
		end if
	end for
	if cont then
		-- the file ends with a line that should go on
		msg = text:trim_tail(msg)
		map:put(keylang, key, msg)
		map:put(altlang, msg, key)
	end if

	return {keylang, altlang}
end function

--**
-- Sets the texts that [`translate`] uses when you do not give it any.
--
-- Parameters:
-- - `langmap`: what [`lang_load`] has returned, or 0 for none
--
-- Example 1:
-- ```
-- set_def_lang(lang_load("german"))
-- ```
--
-- See Also:
-- [`get_def_lang`], [`set`]

public procedure set_def_lang( object langmap )
	if atom(langmap) and langmap = 0 then
		def_lang = langmap
	elsif length(langmap) = 2 then
		def_lang = langmap
	end if
end procedure

--**
-- Returns the texts that [`translate`] uses when you do not give it any, or 0 if there are none.
--
-- See Also:
-- [`set_def_lang`]

public function get_def_lang( )
	return def_lang
end function

--**
-- Gives the text for a word in another language.
--
-- Parameters:
-- - `word`: the word, as it is in the language file
-- - `langmap`: what [`lang_load`] has returned, or 0, the default, for the texts of [`set`] or
--   [`set_def_lang`]
-- - `defval`: what to return if there is no text for it. The default is `""`. `PINF`, from
--   `std/mathcons.e`, is for the word itself.
-- - `mode`: 1 to go the other way: from the text to the word
--
-- Returns:
-- The text, or `defval`.
--
-- Example 1:
-- ```
-- include std/io.e
-- write_file("german.lng", "hello Hallo\nnot found = Nicht gefunden\n")
-- object german = lang_load("german")
-- ? translate("hello", german)                 -- "Hallo"
-- ? translate("not found", german)             -- "Nicht gefunden"
-- ? translate("bye", german)                   -- ""
-- ? translate("bye", german, "bye")            -- "bye"
-- ? translate("Hallo", german, "", 1)          -- "hello"
-- ```
--
-- See Also:
-- [`trsprintf`], [`lang_load`]

public function translate(sequence word, object langmap = 0, object defval="", integer mode = 0)
	if equal(defval, mathcons:PINF) then
		defval = word
	end if
	
	if equal(langmap, 0) then
		if equal(def_lang, 0) then
			-- No default language map loaded yet.
			return defval
		else
			langmap = def_lang
		end if
	end if

	if atom(langmap) or length(langmap) != 2 then
		-- Not a valid language map passed.
		return defval
	end if
	
	if mode = 0 then
		return map:get(langmap[1], word, defval)
	else
		return map:get(langmap[2], word, defval)
	end if
end function

--**
-- Works as [`sprintf`], but translates the format first, and each text that goes into it.
--
-- Parameters:
-- - `fmt`: the format, or a word for it in the language file
-- - `data`: the values
-- - `langmap`: what [`lang_load`] has returned, or 0, the default, for the texts of [`set`] or
--   [`set_def_lang`]
--
-- Returns:
-- The text. What is not in the language file stays as it is.
--
-- Comments:
-- Put `__` before something that should not be translated, such as a name that is also a word. The two
-- signs are left out.
--
-- Example 1:
-- ```
-- include std/io.e
-- write_file("spanish.lng", "hello Hola\nRose Rosa\ngreeting = %s, %s!\n")
-- object spanish = lang_load("spanish")
-- ? trsprintf("greeting", {"hello", "Rose"}, spanish)        -- "Hola, Rosa!"
-- ? trsprintf("greeting", {"hello", "__Rose"}, spanish)      -- "Hola, Rose!"
-- ```
--
-- See Also:
-- [`translate`]

public function trsprintf(sequence fmt, sequence data, object langmap = 0)
	for i = 1 to length(data) do
		if sequence(data[i]) then
			data[i] = translate(data[i], langmap, mathcons:PINF)
			if search:begins("__", data[i]) then
				data[i] = data[i][3 .. $]
			end if
		end if
	end for

	fmt = translate(fmt, langmap, mathcons:PINF)

	if search:begins("__", fmt) then
		fmt = fmt[3 .. $]
	end if

	return sprintf(fmt, data)	
end function


------------------------------------------------------------------------------------------
--
-- Library Open/Checking
--
------------------------------------------------------------------------------------------

sequence current_locale = "C"

ifdef WINDOWS then
	constant
		kernel = open_dll("kernel32.dll"),
		c_library = open_dll("ucrtbase.dll"),
		f_info = define_c_func(kernel, "GetLocaleInfoEx", {P, C_UINT, P, I}, I),
		f_user_name = define_c_func(kernel, "GetUserDefaultLocaleName", {P, I}, I),
		f_money = define_c_func(kernel, "GetCurrencyFormatEx", {P, C_UINT, P, P, P, I}, I),
		f_number = define_c_func(kernel, "GetNumberFormatEx", {P, C_UINT, P, P, P, I}, I),
		f_setlocale = define_c_func(c_library, "+_wsetlocale", {I, P}, P),
		f_strftime = define_c_func(c_library, "+wcsftime", {P, C_SIZE_T, P, P}, C_SIZE_T),
		LC_TIME = 5,
		LOCALE_SDECIMAL = #0E, LOCALE_ICONSTRUCTEDLOCALE = #7D,
		RESULT_SIZE = 640

	-- the name as Windows wants it, such as "de-DE". "" has no language.
	sequence windows_name = ""

	-- a setting of a locale, or 0 if there is no such locale
	function locale_info(sequence name, integer what)
		atom name_w = machine:allocate_wstring(name), place = machine:allocate(2 * RESULT_SIZE)
		object result = 0
		if c_func(f_info, {name_w, what, place, RESULT_SIZE}) then
			result = peek_wstring(place)
		end if
		machine:free(name_w)
		machine:free(place)
		return result
	end function

	-- "de-DE" from "de_DE", "de_DE.UTF-8" or "German_Germany.1252", or 0 if there is none
	function name_for_windows(sequence name)
		integer dot = find('.', name)
		if dot then
			name = name[1 .. dot - 1]
		end if
		name = lcc:canonical(name)
		name = search:match_replace("_", name, "-")
		name = search:match_replace("ES-tradnl", name, "ES_tradnl")
		-- Windows makes one for a language that does not exist
		if length(name) and equal(locale_info(name, LOCALE_ICONSTRUCTEDLOCALE), "0") then
			return name
		end if
		return 0
	end function

	-- sets the language of dates, and returns its name for the C library, or 0
	function set_time_locale(sequence name)
		atom name_w = machine:allocate_wstring(name)
		atom result = c_func(f_setlocale, {LC_TIME, name_w})
		machine:free(name_w)
		if result = dll:NULL then
			return 0
		end if
		return peek_wstring(result)
	end function

	-- f_money or f_number, or 0 if Windows cannot do it
	function formatted(integer f, sequence amount)
		atom name_w = machine:allocate_wstring(windows_name),
			amount_w = machine:allocate_wstring(amount),
			place = machine:allocate(2 * RESULT_SIZE)
		object result = 0
		if c_func(f, {name_w, 0, amount_w, dll:NULL, place, RESULT_SIZE}) then
			result = peek_wstring(place)
		end if
		machine:free(name_w)
		machine:free(amount_w)
		machine:free(place)
		return result
	end function

elsedef
	ifdef OSX then
		constant
			c_library = dll:open_dll("libc.dylib"),
			LC_ALL = 0, LC_NUMERIC = 4
	elsifdef LINUX then
		constant
			c_library = dll:open_dll(""),
			LC_ALL = 6, LC_NUMERIC = 1
	elsedef
		constant
			c_library = STDLIB,
			LC_ALL = 0, LC_NUMERIC = 4
	end ifdef
	constant
		f_strfmon = dll:define_c_func(c_library, "strfmon", {P, C_SIZE_T, P, dll:C_VARARGS, dll:C_DOUBLE}, C_LONG),
		f_setlocale = dll:define_c_func(c_library, "setlocale", {I, P}, P),
		f_strftime = dll:define_c_func(c_library, "strftime", {P, C_SIZE_T, P, P}, C_SIZE_T),
		RESULT_SIZE = 1280

	-- returns its name for the C library, or 0
	function set_c_locale(integer category, sequence name)
		atom place = machine:allocate_string(name)
		atom result = c_func(f_setlocale, {category, place})
		machine:free(place)
		if result = dll:NULL then
			return 0
		end if
		return peek_string(result)
	end function

	-- or 0 if the C library cannot do it
	function formatted(sequence fmt, atom amount)
		atom place = machine:allocate(RESULT_SIZE), fmt_place = machine:allocate_string(fmt)
		object result = 0
		if c_func(f_strfmon, {place, RESULT_SIZE, fmt_place, amount}) >= 0 then
			result = peek_string(place)
		end if
		machine:free(place)
		machine:free(fmt_place)
		return result
	end function
end ifdef

-- the language file of a locale: that of the country, or of the language
procedure load_texts(sequence name)
	if atom(lang_path) then
		return
	end if
	name = lcc:canonical(name)
	integer last = find('.', name)
	if last then
		name = name[1 .. last - 1]
	end if
	if length(name) = 0 then
		def_lang = 0
		return
	end if
	def_lang = lang_load(name)
	last = find('_', name)
	if atom(def_lang) and last then
		def_lang = lang_load(name[1 .. last - 1])
	end if
end procedure

--****
-- ## Numbers, money and dates

--**
-- Chooses the locale for [`number`], [`money`] and [`datetime`](#datetime), and the language file.
--
-- Parameters:
-- - `new_locale`: a name, such as `"fr_FR"`. `""` is the one that the user has chosen for the
--   computer, and `"C"`, as at the start, is none.
--
-- Returns:
-- 1, or 0 if the system does not have this locale. Then the one before stays.
--
-- Comments:
-- - If [`set_lang_path`] has set a folder, this also reads the language file of the locale: for
--   `fr_BE` it is `fr_BE.lng`, or else `fr.lng`. It does so even if it returns 0. If there is no such
--   file, [`translate`] has no texts.
-- - `"fr-FR"` works as well. On Linux and macOS, `fr_FR` stands for `fr_FR.UTF-8`.
-- - [`printf`], [`sprintf`] and `?` do not change: they always write `1.5`.
--
-- Example 1:
-- ```
-- if not locale:set("") then
--     puts(2, "The locale of this computer is not installed\n")
-- end if
-- ```
--
-- See Also:
-- [`get`], [`set_lang_path`]

public function set(sequence new_locale)
	object found = 0
	ifdef WINDOWS then
		object name = ""
		if equal(new_locale, "C") then
			found = set_time_locale("C")
		else
			if length(new_locale) then
				name = name_for_windows(new_locale)
				if atom(name) then
					-- an older name, such as "German": the C library knows "German_Germany"
					object whole = set_time_locale(new_locale)
					if sequence(whole) then
						name = name_for_windows(whole)
					end if
				end if
			else
				atom place = machine:allocate(2 * RESULT_SIZE)
				if c_func(f_user_name, {place, RESULT_SIZE}) then
					name = peek_wstring(place)
				end if
				machine:free(place)
			end if
			if sequence(name) then
				found = set_time_locale(name)
			end if
		end if
		if atom(found) then
			if length(windows_name) then
				set_time_locale(windows_name)
			else
				set_time_locale("C")
			end if
			load_texts(new_locale) -- the program may know a language that the system does not
			return 0
		end if
		windows_name = name
		if length(new_locale) = 0 then
			new_locale = lcc:canonical(name)
		end if
	elsedef
		sequence name = lcc:canonical(new_locale)
		if length(name) and not find('.', name) and not equal(name, "C") then
			-- most systems have them only in UTF-8, and only under the whole name
			found = set_c_locale(LC_ALL, name & ".UTF-8")
		end if
		if atom(found) then
			found = set_c_locale(LC_ALL, name)
		end if
		if atom(found) then
			load_texts(new_locale)
			return 0
		end if
		-- or printf and sprintf would write 1,5 for 1.5
		set_c_locale(LC_NUMERIC, "C")
		if length(new_locale) = 0 then
			new_locale = found
			if find(';', found) or find('/', found) then
				new_locale = "" -- not the same for everything
			end if
		end if
	end ifdef
	current_locale = new_locale
	load_texts(new_locale)
	return 1
end function

--**
-- Returns the name of the locale, as it was given to [`set`]. At the start it is `"C"`. After
-- `set("")` it is the one of the user.
--
-- See Also:
-- [`set`]

public function get()
	return current_locale
end function

--**
-- Writes an amount of money.
--
-- Parameters:
-- - `amount`: a number
--
-- Returns:
-- The text, with the sign of the money and as many decimals as it has in that country.
--
-- Comments:
-- This does not convert money: 5 is `$5.00` in one country and `5,00 €` in another.
--
-- At the start, without a locale, there is no money of a country: use [`set`] first.
--
-- Example 1:
-- ```
-- locale:set("en_US")
-- puts(1, money(1020.5))      -- $1,020.50
-- ```
--
-- See Also:
-- [`number`], [`set`]

public function money(object amount)
	object result
	ifdef WINDOWS then
		result = formatted(f_money, sprintf("%.8f", {amount}))
	elsedef
		result = formatted("%n", amount)
	end ifdef
	if atom(result) then
		return sprintf("%.2f", {amount})
	end if
	return result
end function

--**
-- Writes a number, with a sign between the thousands.
--
-- Parameters:
-- - `num`: a number
--
-- Returns:
-- The text. A whole number has no decimals, and any other number has two.
--
-- Comments:
-- At the start, without a locale, Windows writes `1,020.50`, and Linux and macOS write `1020.50`.
-- For a number that looks the same everywhere, use [`format`](text.md#format) or [`sprintf`].
--
-- Example 1:
-- ```
-- locale:set("en_US")
-- puts(1, number(1020.5))      -- 1,020.50
-- puts(1, number(1020))        -- 1,020
-- ```
--
-- See Also:
-- [`money`], [`set`]

public function number(object num)
	object result
	integer is_whole = equal(num, floor(num))
	ifdef WINDOWS then
		result = formatted(f_number, sprintf("%.15f", {num}))
		if is_whole and sequence(result) then
			object point = locale_info(windows_name, LOCALE_SDECIMAL)
			integer from = 0
			if sequence(point) and length(point) then
				from = search:rmatch(point, result)
			end if
			if from then
				integer upto = from + length(point)
				while upto <= length(result) and result[upto] = '0' do
					upto += 1
				end while
				result = eu:remove(result, from, upto - 1)
			end if
		end if
	elsedef
		if is_whole then
			result = formatted("%!.0n", num)
		else
			result = formatted("%!.2n", num)
		end if
	end ifdef
	if atom(result) then
		if is_whole then
			return sprintf("%.0f", {num})
		end if
		return sprintf("%.2f", {num})
	end if
	return result
end function

function mk_tm_struct(datetime:datetime dtm)
	atom pDtm = machine:allocate(64) -- on Unix it has more than the nine numbers
	mem_set(pDtm, 0, 64)
	poke4(pDtm, {
		floor(dtm[SECOND]), dtm[MINUTE], dtm[HOUR],
		dtm[DAY], dtm[MONTH] - 1, dtm[YEAR] - 1900,
		datetime:weeks_day(dtm) - 1, datetime:years_day(dtm) - 1})
	return pDtm
end function

ifdef WINDOWS then
	-- Windows stops the program at a letter that it does not know: show that as it is
	function known_codes(sequence fmt)
		sequence result = ""
		integer i = 1
		while i <= length(fmt) do
			if fmt[i] = '%' then
				integer last = i + 1
				if last <= length(fmt) and find(fmt[last], "E#O") then
					last += 1
				end if
				if last > length(fmt) then
					last = length(fmt)
				end if
				if last = i or not find(fmt[last], "aAbBcCdDeFgGhHIjmMnprRStTuUVwWxXyYzZ%") then
					result &= '%' -- %% is a %
					last = i
				end if
				result &= fmt[i .. last]
				i = last + 1
			else
				result &= fmt[i]
				i += 1
			end if
		end while
		return result
	end function
end ifdef

--**
-- Writes a date, with the names of days and months in the language of the locale.
--
-- Parameters:
-- - `fmt`: a text with codes in it
-- - `dtm`: a date of [`std/datetime.e`](datetime.md)
--
-- Returns:
-- The text.
--
-- Comments:
-- These are the codes that one needs most:
--
-- | Code | Gives | Code | Gives |
-- | --- | --- | --- | --- |
-- | `%A`, `%a` | the day, whole and short | `%H`, `%M`, `%S` | hour, minute, second |
-- | `%B`, `%b` | the month, whole and short | `%I`, `%p` | hour from 1 to 12, AM or PM |
-- | `%d`, `%m`, `%Y` | day, month, year | `%x`, `%X` | the date and the time, as the country writes them |
-- | `%j` | the day of the year | `%%` | a `%` |
--
-- They are those of `strftime` in C, and not all the same as those of
-- [`format`](datetime.md#format) in `std/datetime.e`.
--
-- Example 1:
-- ```
-- include std/datetime.e as dt
-- ? locale:datetime("%A, %B %d, %Y", dt:new(2027, 3, 6))      -- "Saturday, March 06, 2027"
-- ```
--
-- See Also:
-- [`set`], [`std/datetime.e`](datetime.md)

public function datetime(sequence fmt, datetime:datetime dtm)
	if length(fmt) = 0 then
		return ""
	end if
	atom pDtm = mk_tm_struct(dtm), pFmt, pRes
	sequence res = ""
	integer size = 256 + 64 * length(fmt)
	pRes = machine:allocate(2 * size)
	ifdef WINDOWS then
		pFmt = machine:allocate_wstring(known_codes(fmt))
		if c_func(f_strftime, {pRes, size, pFmt, pDtm}) then
			res = peek_wstring(pRes)
		end if
	elsedef
		pFmt = machine:allocate_string(fmt)
		if c_func(f_strftime, {pRes, size, pFmt, pDtm}) then
			res = peek_string(pRes)
		end if
	end ifdef
	machine:free(pRes)
	machine:free(pFmt)
	machine:free(pDtm)
	return res
end function

--**
-- Gets a text by its number from a database. The messages of Neuphoria itself can be translated this
-- way: see `-l` and `-ldb` in [Command line switches](../using/command-line.md). For your own program,
-- [`translate`] is easier.
--
-- Parameters:
-- - `MsgNum`: the number of the text
-- - `LocalQuals`: the languages to look for, in this order, such as `{"de_AT", "de"}`, or one of them
-- - `DBBase`: the start of the name of the databases
--
-- Returns:
-- The text, or 0 if there is none.
--
-- Comments:
-- The databases are those of [`std/eds.e`](eds.md), and the texts are in their table `"1"`. With
-- `"de"` and `"texts"`, this looks for the number 42 in these places:
--
-- 1. the key `42` in `texts_de.edb`
-- 2. the keys `{"de", 42}`, `{"", 42}` and `42` in `texts.edb`
--
-- See Also:
-- [`translate`], [`locate_file`]

public function get_text(integer MsgNum, sequence LocalQuals = {}, sequence DBBase = "teksto")
	integer db_res
	object lMsgText
	sequence dbname

	db_res = -1
	lMsgText = 0
	-- First, scan through the specialized local dbs
	if types:all_characters(LocalQuals) and length(LocalQuals) > 0 then
		LocalQuals = {LocalQuals}
	end if
	for i = 1 to length(LocalQuals) do
		dbname = DBBase & "_" & LocalQuals[i] & ".edb"
		db_res = eds:db_select( filesys:locate_file( dbname ), eds:DB_LOCK_READ_ONLY)
		if db_res = eds:DB_OK then
			db_res = eds:db_select_table("1")
			if db_res = eds:DB_OK then
				lMsgText = eds:db_fetch_record(MsgNum)
				if sequence(lMsgText) then
					exit
				end if
			end if
		end if
	end for

	-- Next, scan through the generic db
	if atom(lMsgText) then
		dbname = filesys:locate_file( DBBase & ".edb" )
		db_res = eds:db_select(	dbname, DB_LOCK_READ_ONLY)
		if db_res = eds:DB_OK then
			db_res = eds:db_select_table("1")
			if db_res = eds:DB_OK then
				for i = 1 to length(LocalQuals) do
					lMsgText = eds:db_fetch_record({LocalQuals[i],MsgNum})
					if sequence(lMsgText) then
						exit
					end if
				end for
				if atom(lMsgText) then
					lMsgText = eds:db_fetch_record({"",MsgNum})
				end if
				if atom(lMsgText) then
					lMsgText = eds:db_fetch_record(MsgNum)
				end if
			end if
		end if
	end if
	if atom(lMsgText) then
		return 0
	else
		return lMsgText
	end if
end function
