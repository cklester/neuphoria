--****
-- # Working with text
namespace text

include std/types.e
include std/convert.e
include std/error.e
include std/filesys.e
include std/io.e
include std/math.e
include std/pretty.e
include std/search.e
include std/seqops.e
include std/sequence.e
include std/serialize.e

constant M_MAP = 115, MAP_PAIRS = 5

--****
-- ## Routines

--****
-- Built-in: function sprintf(sequence format, object values)
-- Puts values into a text, and gives the text. [`printf`] does the same and writes it, and its
-- page has the list of what can be in `format`.
--
-- Parameters:
-- - `format`: the text, with a code such as `%d` or `%s` for each value
-- - `values`: a sequence of the values. If there is only one and it is an atom, the braces can be
--   left out
--
-- Example:
-- ```
-- ? sprintf("%s has %d points", {"Ann", 12})      -- "Ann has 12 points"
-- ? sprintf("%08d", 12345)                        -- "00012345"
-- ? sprintf("%.2f", 2 / 3)                        -- "0.67"
-- ```
--
-- See Also:
-- [`printf`], [`format`], [`sprint`]

--**
-- Gives a value as text, in the way that [`print`] writes it.
--
-- Parameters:
-- - `x`: a value of any kind
--
-- Numbers have ten digits at most.
--
-- Example:
-- ```
-- ? sprint(12345)                         -- "12345"
-- ? sprint({1, {2.5, "ab"}, 1 / 3})       -- `{1,{2.5,"ab"},0.3333333333}`
-- ```
--
-- See Also:
-- [`sprintf`], [`pretty_sprint`]

public function sprint(object x)
	sequence s

	if atom(x) then
		return sprintf("%.10g", x)
	elsif object(x) = 5 then
		return sprintf("%v", {x}) -- the name of a routine
	elsif not sequence(x) then
		-- a map
		x = machine_func(M_MAP, {MAP_PAIRS, x})
		if length(x) = 0 then
			return "{=>}"
		end if
		s = "{"
		for i = 1 to length(x) do
			s &= sprint(x[i][1]) & "=>" & sprint(x[i][2]) & ','
		end for
		s[$] = '}'
		return s
	elsif seqops:is_string(x) then
		return seqops:quoted(x)
	else
		s = "{"
		for i = 1 to length(x) do
			if atom(x[i]) then
				s &= sprintf("%.10g", x[i])
			else
				s &= sprint(x[i])
			end if
			s &= ','
		end for
		if s[$] = ',' then
			s[$] = '}'
		else
			s &= '}'
		end if
		return s
	end if
end function

--**
-- Removes spaces, tabs and line ends from the start of a text. It can remove other things too.
--
-- Parameters:
-- - `source`: the text
-- - `what`: the characters to remove
-- - `ret_index`: with 1, you get the position of the first character that stays
--
-- Example:
-- ```
-- ? trim_head("  a line\n")            -- "a line\n"
-- ? trim_head("007", "0")              -- "7"
-- ? trim_head("  a line\n", , 1)       -- 3
-- ```
--
-- See Also:
-- [`trim_tail`], [`trim`]

public function trim_head(sequence source, object what=" \t\r\n", integer ret_index = 0)
	if ret_index then
		sequence part = seqops:trimmed_part(source, what, AT_HEAD)
		return part[1]
	end if
	return seqops:trim_ends(source, what, AT_HEAD)
end function

--**
-- Removes spaces, tabs and line ends from the end of a text. It can remove other things too.
--
-- Parameters:
-- - `source`: the text
-- - `what`: the characters to remove
-- - `ret_index`: with 1, you get the position of the last character that stays
--
-- Example:
-- ```
-- ? trim_tail("  a line\n")            -- "  a line"
-- ? trim_tail("1.500", "0")            -- "1.5"
-- ? trim_tail("  a line\n", , 1)       -- 8
-- ```
--
-- See Also:
-- [`trim_head`], [`trim`]

public function trim_tail(sequence source, object what=" \t\r\n", integer ret_index = 0)
	if ret_index then
		sequence part = seqops:trimmed_part(source, what, AT_TAIL)
		return part[2]
	end if
	return seqops:trim_ends(source, what, AT_TAIL)
end function

--**
-- Removes spaces, tabs and line ends from both ends of a text. It can remove other things too.
--
-- Parameters:
-- - `source`: the text
-- - `what`: the characters to remove
-- - `ret_index`: with 1, you get `{first, last}`: the positions of what stays. If nothing stays,
--   `last` is less than `first`
--
-- Example:
-- ```
-- ? trim("  a line\n")            -- "a line"
-- ? trim("--help--", "-")         -- "help"
-- ? trim("  a line\n", , 1)       -- {3, 8}
-- ```
--
-- See Also:
-- [`trim_head`], [`trim_tail`]

public function trim(sequence source, object what=" \t\r\n", integer ret_index = 0)
	if ret_index then
		return seqops:trimmed_part(source, what, AT_HEAD + AT_TAIL)
	end if
	return seqops:trim_ends(source, what, AT_HEAD + AT_TAIL)
end function

constant TO_LOWER = 'a' - 'A'

sequence lower_case_SET = {}
sequence upper_case_SET = {}
sequence encoding_NAME = "ASCII"

function load_code_page(sequence cpname)
	object cpdata
	integer pos
	sequence kv
	sequence cp_source
	sequence cp_db

	cp_source = filesys:defaultext(cpname, ".ecp")
	cp_source = filesys:locate_file(cp_source)

	cpdata = io:read_lines(cp_source)
	if sequence(cpdata) then

		pos = 0
		while pos < length(cpdata) do
			pos += 1
			cpdata[pos]  = trim(cpdata[pos])
			if search:begins("--HEAD--", cpdata[pos]) then
				continue
			end if
			if cpdata[pos][1] = ';' then
				continue	-- A comment line
			end if
			if search:begins("--CASE--", cpdata[pos]) then
				exit
			end if

			kv = keyvalues(cpdata[pos],,,,"")
			if equal(lower(kv[1][1]), "title") then
				encoding_NAME = kv[1][2]
			end if
		end while
		if pos > length(cpdata) then
			return -2 -- No Case Conversion table found.
		end if

		upper_case_SET = ""
		lower_case_SET = ""
		while pos < length(cpdata) do
			pos += 1
			cpdata[pos]  = trim(cpdata[pos])
			if length(cpdata[pos]) < 3 then
				continue
			end if
			if cpdata[pos][1] = ';' then
				continue	-- A comment line
			end if
			if cpdata[pos][1] = '-' then
				exit
			end if

			kv = keyvalues(cpdata[pos])
			upper_case_SET &= convert:hex_text(kv[1][1])
			lower_case_SET &= convert:hex_text(kv[1][2])
		end while

	else
		-- See if its in the database.
		cp_db = filesys:locate_file("ecp.dat")
		integer fh = open(cp_db, "rb")
		if fh = -1 then
			return -2 -- Couldn't open DB
		end if
		object idx
		object vers
		vers = serialize:deserialize(fh)  -- get the database version
		if atom(vers) or length(vers) = 0 then
			return -3 -- DB is wrong or corrupted.
		end if
		
		switch vers[1] do
			case 1, 2 then
				idx = serialize:deserialize(fh)  -- get Code Page index offset
				pos = io:seek(fh, idx)
				idx = serialize:deserialize(fh)	-- get the Code Page Index
				pos = find(cpname, idx[1])
				if pos != 0 then
					pos = io:seek(fh, idx[2][pos])
					upper_case_SET = serialize:deserialize(fh) -- "uppercase"
					lower_case_SET = serialize:deserialize(fh) -- "lowercase"
					encoding_NAME = serialize:deserialize(fh) -- "title"
				end if
			
			case else
				return -4 -- Unhandled ecp database version.
				
		end switch
		close(fh)

	end if
	return 0
end function

--**
-- Says which letters [`lower`] and [`upper`] change. You only need it for texts in an old code
-- page, in which a letter is one byte. Without it, they know the letters of every alphabet.
--
-- Parameters:
-- - `en`: the name of the code page, such as `"1251"`. With only this, its table is read from the
--   file `ecp.dat`, which [`locate_file`] has to find
-- - `lc`, `uc`: the small letters and the capitals, in the same order, for a table of your own
--
-- Without any parameter, everything is as it was at the start.
--
-- Example:
-- ```
-- set_encoding_properties("mine", "aeiou", "AEIOU")
-- ? upper("neuphoria")                                    -- "nEUphOrIA"
-- set_encoding_properties()
-- ? upper("neuphoria")                                    -- "NEUPHORIA"
-- ```
--
-- See Also:
-- [`get_encoding_properties`]

public procedure set_encoding_properties(sequence en = "", sequence lc = "", sequence uc = "")
	integer res

	if length(en) > 0 and length(lc) = 0 and length(uc) = 0 then
		res = load_code_page(en)
		if res != 0 then
			printf(2, "Failed to load code page '%s'. Error # %d\n", {en, res})
		end if
		return
	end if

	if length(lc) = length(uc) then
		if length(lc) = 0 and length(en) = 0 then
			en = "ASCII"
		end if
		lower_case_SET = lc
		upper_case_SET = uc
		encoding_NAME = en
	end if
end procedure

--**
-- Gives what was set with [`set_encoding_properties`].
--
-- Returns:
-- `{name, small letters, capitals}`. If nothing was set it is `{"ASCII", "", ""}`.

public function get_encoding_properties( )
	return {encoding_NAME, lower_case_SET, upper_case_SET}
end function

--**
-- Changes capitals to small letters, in every alphabet that has them.
--
-- Parameters:
-- - `x`: a text, a character, or a sequence of texts
--
-- A number that is not meant as a character changes too if it is that of a capital, such as 65.
--
-- Example:
-- ```
-- ? lower("Neuphoria")             -- "neuphoria"
-- ? lower('B')                     -- 'b'
-- ? lower({"ÉTÉ", "ОКНО"})         -- {"été", "окно"}
-- ```
--
-- See Also:
-- [`upper`], [`proper`], [`lower_case`]

public function lower(object x)
	if length(lower_case_SET) != 0 then
		return stdseq:mapping(x, upper_case_SET, lower_case_SET)
	end if
	return seqops:lower_letters(x)
end function

--**
-- Changes small letters to capitals, in every alphabet that has them.
--
-- Parameters:
-- - `x`: a text, a character, or a sequence of texts
--
-- The length stays the same, so a letter whose capital is two letters does not change.
-- [`upper_case`] does change it.
--
-- A number that is not meant as a character changes too if it is that of a small letter, such as
-- 97.
--
-- Example:
-- ```
-- ? upper("Neuphoria")             -- "NEUPHORIA"
-- ? upper('b')                     -- 'B'
-- ? upper({"été", "Straße"})       -- {"ÉTÉ", "STRAßE"}
-- ```
--
-- See Also:
-- [`lower`], [`proper`], [`upper_case`]

public function upper(object x)
	if length(upper_case_SET) != 0 then
		return stdseq:mapping(x, lower_case_SET, upper_case_SET)
	end if
	return seqops:upper_letters(x)
end function

--**
-- Gives each word a capital, and makes the rest of it small.
--
-- Parameters:
-- - `x`: a text, or a sequence of texts
--
-- A sequence that also has other things than characters is no text, and its characters stay as
-- they are. The texts inside it do change.
--
-- Example:
-- ```
-- ? proper("the old man")                     -- "The Old Man"
-- ? proper({"THE OLD MAN", "and", 3.5})       -- {"The Old Man", "And", 3.5}
-- ```
--
-- See Also:
-- [`lower`], [`upper`]

public function proper(sequence x)
	integer pos
	integer inword
	integer convert
	sequence res

	inword = 0	-- Initially not in a word
	convert = 1	-- Initially convert text
	res = x		-- Work on a copy of the original, in case we need to restore.
	for i = 1 to length(res) do
		if integer(res[i]) then
			if convert then
				-- Check for upper case
				pos = types:t_upper(res[i])
				if pos = 0 then
					-- Not upper, so check for lower case
					pos = types:t_lower(res[i])
					if pos = 0 then
						-- Not lower so check for digits
						-- n.b. digits have no effect on if its in a word or not.
						pos = t_digit(res[i])
						if pos = 0 then
							-- not digit so check for special word chars
							pos = t_specword(res[i])
							if pos then
								inword = 1
							else
								inword = 0
							end if
						end if
					else
						if inword = 0 then
							-- start of word, so convert only lower to upper.
							if pos <= 26 then
								res[i] = upper(res[i]) -- Convert to uppercase
							end if
							inword = 1	-- now we are in a word
						end if
					end if
				else
					if inword = 1 then
						-- Upper, but as we are in a word convert it to lower.
						res[i] = lower(res[i]) -- Convert to lowercase
					else
						inword = 1	-- now we are in a word
					end if
				end if
			end if
		else
			-- A non-integer means this is NOT a text sequence, so
			-- only convert sub-sequences.
			if convert then
				-- Restore any values that might have been converted.
				for j = 1 to i-1 do
					if atom(x[j]) then
						res[j] = x[j]
					end if
				end for
				-- Turn conversion off for the rest of this level.
				convert = 0
			end if

			if sequence(res[i]) then
				res[i] = proper(res[i])	-- recursive conversion
			end if
		end if
	end for
	return res
end function

--**
-- Reads a text with names and values, such as `size=10, color=red`.
--
-- Parameters:
-- - `source`: the text
-- - `pair_delim`: the characters that can end a pair
-- - `kv_delim`: the characters that can come between a name and its value
-- - `quotes`: the characters that can be around a name or a value
-- - `whitespace`: the characters that count as space
-- - `haskeys`: with 0, there are only values
--
-- Returns:
-- A sequence of pairs, `{name, value}`. Both are texts, also if the value is a number. With
-- `haskeys` 0 it is a sequence of the values.
--
-- - Something without a name gets one: `p[1]` if it comes first, `p[2]` if it is the second, and
--   so on.
-- - A value that has one of the special characters in it needs quotes around it.
-- - A value in `( )` is a list of pairs again. A value in `[ ]` or `{ }` is a list of values.
-- - A `~` at the start of a value says that the bracket after it is an ordinary character. The `~` itself goes.
--
-- Example 1:
-- ```
-- ? keyvalues("size=10, color=red")
-- -- {{"size", "10"}, {"color", "red"}}
--
-- ? keyvalues("say='hello, you'; to:Ann")
-- -- {{"say", "hello, you"}, {"to", "Ann"}}
--
-- ? keyvalues("copy, from=here")
-- -- {{"p[1]", "copy"}, {"from", "here"}}
-- ```
--
-- Example 2:
-- ```
-- ? keyvalues("box=(w=3, h=4)")
-- -- {{"box", {{"w", "3"}, {"h", "4"}}}}
--
-- ? keyvalues("colors=[red, blue]")
-- -- {{"colors", {"red", "blue"}}}
--
-- ? keyvalues("colors=~[red, blue]")
-- -- {{"colors", "[red, blue]"}}
-- ```
--
-- See Also:
-- [`split`], [`split_any`]

public function keyvalues(sequence source, object pair_delim = ";,",
			object kv_delim = ":=", object quotes =  "\"'`",
			object whitespace = " \t\n\r", integer haskeys = 1)
	sequence lKeyValues
	sequence value_
	sequence key_
	sequence lAllDelim
	sequence lWhitePair
	sequence lStartBracket
	sequence lEndBracket
	sequence lBracketed
	integer lQuote
	integer pos_
	integer lChar
	integer lBPos
	integer lWasKV

	source = trim(source)
	if length(source) = 0 then
		return {}
	end if

	if atom(pair_delim) then
		pair_delim = {pair_delim}
	end if
	if atom(kv_delim) then
		kv_delim = {kv_delim}
	end if
	if atom(quotes) then
		quotes = {quotes}
	end if
	if atom(whitespace) then
		whitespace = {whitespace}
	end if

	lAllDelim = whitespace & pair_delim & kv_delim
	lWhitePair = whitespace & pair_delim
	lStartBracket = "{[("
	lEndBracket   = "}])"

	lKeyValues = {}
	pos_ = 1
	while pos_ <= length(source) do
		-- ignore leading whitespace
		while pos_ < length(source) do
			if find(source[pos_], whitespace) = 0 then
				exit
			end if
			pos_ +=1
		end while

		-- Get key. Ends at any of unquoted whitespace or unquoted delimiter
		key_ = ""
		lQuote = 0
		lChar = 0
		lWasKV = 0
		if haskeys then
			while pos_ <= length(source) do
				lChar = source[pos_]
				if find(lChar, quotes) != 0 then
					if lChar = lQuote then
						-- End of quoted span
						lQuote = 0
						lChar = -1
					elsif lQuote = 0 then
						-- Start of quoted span
						lQuote = lChar
						lChar = -1
					end if

				elsif lQuote = 0 and find(lChar, lAllDelim) != 0 then
					exit

				end if
				if lChar > 0 then
					key_ &= lChar
				end if
				pos_ += 1
			end while

			-- ignore next whitespace
			if find(lChar, whitespace) != 0 then
				pos_ += 1
				while pos_ <= length(source) do
					lChar = source[pos_]
					if find(lChar, whitespace) = 0 then
						exit
					end if
					pos_ +=1
				end while
			end if
		else
			pos_ -= 1	-- Put back the last char.
		end if

		value_ = ""
		if find(lChar, kv_delim) != 0  or not haskeys then

			if find(lChar, kv_delim) != 0 then
				lWasKV = 1
			end if

			-- ignore next whitespace
			pos_ += 1
			while pos_ <= length(source) do
				lChar = source[pos_]
				if find(lChar, whitespace) = 0 then
					exit
				end if
				pos_ +=1
			end while

			-- Get value. Ends at any of unquoted whitespace or unquoted delimiter
			lQuote = 0
			lChar = 0
			lBracketed = {}
			while pos_ <= length(source) do
				lChar = source[pos_]
				
				if length(lBracketed) = 0 and find(lChar, quotes) != 0 then
					if lChar = lQuote then
						-- End of quoted span
						lQuote = 0
						lChar = -1
					elsif lQuote = 0 then
						-- Start of quoted span
						lQuote = lChar
						lChar = -1
					end if
				elsif length(value_) = 1 and value_[1] = '~' and find(lChar, lStartBracket) > 0 then
					lBPos = find(lChar, lStartBracket)
					lBracketed &= lEndBracket[lBPos]

				elsif find(lChar, lStartBracket) > 0 then
					lBPos = find(lChar, lStartBracket)
					lBracketed &= lEndBracket[lBPos]

				elsif length(lBracketed) != 0 and lChar = lBracketed[$] then
					lBracketed = lBracketed[1..$-1]

				elsif length(lBracketed) = 0 and lQuote = 0 and find(lChar, lWhitePair) != 0 then
					exit

				end if

				if lChar > 0 then
					value_ &= lChar
				end if
				pos_ += 1
			end while

			if find(lChar, whitespace) != 0  then
				-- ignore next whitespace
				pos_ += 1
				while pos_ <= length(source) do
					lChar = source[pos_]
					if find(lChar, whitespace) = 0 then
						exit
					end if
					pos_ +=1
				end while
			end if

			if find(lChar, pair_delim) != 0  then
				pos_ += 1
				if pos_ <= length(source) then
					lChar = source[pos_]
				end if
			end if
		end if

		if find(lChar, pair_delim) != 0  then
			pos_ += 1
		end if

		if length(value_) = 0 then
			if length(key_) = 0 then
				lKeyValues = append(lKeyValues, {})
				continue
			end if

			if not lWasKV then
				value_ = key_
				key_ = ""
			end if
		end if

		if length(key_) = 0 then
			if haskeys then
				key_ =  sprintf("p[%d]", length(lKeyValues) + 1)
			end if
		end if

		if length(value_) > 0 then
			lChar = value_[1]
			lBPos = find(lChar, lStartBracket)
			if lBPos > 0 and value_[$] = lEndBracket[lBPos] then
				if lChar = '(' then
					value_ = keyvalues(value_[2..$-1], pair_delim, kv_delim, quotes, whitespace, haskeys)
				else
					value_ = keyvalues(value_[2..$-1], pair_delim, kv_delim, quotes, whitespace, 0)
				end if
			elsif lChar = '~' then
				value_ = value_[2 .. $]
			end if
		end if

		key_ = trim(key_)
		value_ = trim(value_)
		if length(key_) = 0 then
			lKeyValues = append(lKeyValues, value_)
		else
			lKeyValues = append(lKeyValues, {key_, value_})
		end if

	end while

	return lKeyValues
end function

--**
-- Puts a `\` before some of the characters in a text.
--
-- Parameters:
-- - `s`: the text
-- - `what`: the characters that get one. Without it, that is only `"`
--
-- Example:
-- ```
-- ? escape(`say "hi"`)            -- `say \"hi\"`
-- ? escape("50%, a_b", "%_")      -- `50\%, a\_b`
-- ```
--
-- See Also:
-- [`quote`]

public function escape(sequence s, sequence what="\"")
	sequence r = ""

	for i = 1 to length(s) do
		if find(s[i], what) then
			r &= "\\"
		end if
		r &= s[i]
	end for

	return r
end function


--**
-- Puts quotes around a text.
--
-- Parameters:
-- - `text_in`: the text, or a sequence of texts
-- - `quote_pair`: the two quotes: `{"(", ")"}`. If they are the same, one is enough: `"'"`
-- - `esc`: a character to put before each quote that is in the text. Without it they stay as they
--   are
-- - `sp`: characters. If you give some, only a text that has one of them gets quotes
--
-- An empty text stays empty.
--
-- Example:
-- ```
-- ? quote("a b")                                    -- `"a b"`
-- ? quote("a b", {"<", ">"})                        -- "<a b>"
-- ? quote("it's", "'", '\\')                        -- `'it\'s'`
-- ? quote({"a b", "cd"}, "'", , " ")                -- {"'a b'", "cd"}
-- ```
--
-- See Also:
-- [`dequote`], [`escape`]

public function quote( sequence text_in, object quote_pair = {"\"", "\""}, integer esc = -1, 
		t_text sp = "" )
	if length(text_in) = 0 then
		return text_in
	end if

	if atom(quote_pair) then
		quote_pair = {{quote_pair}, {quote_pair}}
	elsif length(quote_pair) = 1 then
		quote_pair = {quote_pair[1], quote_pair[1]}
	elsif length(quote_pair) = 0 then
		quote_pair = {"\"", "\""}
	end if

	if sequence(text_in[1]) then
		for i = 1 to length(text_in) do
			if sequence(text_in[i]) then
				text_in[i] = quote(text_in[i], quote_pair, esc, sp)
			end if
		end for

		return text_in
	end if

	-- Only quote the input if it contains any of the items in 'sp'
	for i = 1 to length(sp) do
		if find(sp[i], text_in) then
			exit
		end if

		if i = length(sp) then
			-- Contains none of them, so just return the input untouched.
			return text_in
		end if
	end for

	if esc >= 0  then
		-- If the input already contains a quote, replace them with esc-quote,
		-- but make sure that if the input already contains esc-quote that all
		-- embedded escapes are replaced with esc-esc first.
		if atom(quote_pair[1]) then
			quote_pair[1] = {quote_pair[1]}
		end if
		if atom(quote_pair[2]) then
			quote_pair[2] = {quote_pair[2]}
		end if

		if equal(quote_pair[1], quote_pair[2]) then
			-- Simple case where both open and close quote are the same.
			if match(quote_pair[1], text_in) then
				if match(esc & quote_pair[1], text_in) then
					text_in = search:match_replace(esc, text_in, esc & esc)
				end if
				text_in = search:match_replace(quote_pair[1], text_in, esc & quote_pair[1])
			end if
		else
			if match(quote_pair[1], text_in) or
			   match(quote_pair[2], text_in) then
				if match(esc & quote_pair[1], text_in) then
					text_in = search:match_replace(esc & quote_pair[1], text_in, esc & esc & quote_pair[1])
				end if
				text_in = match_replace(quote_pair[1], text_in, esc & quote_pair[1])
			end if

			if match(quote_pair[2], text_in) then
				if match(esc & quote_pair[2], text_in) then
					text_in = search:match_replace(esc & quote_pair[2], text_in, esc & esc & quote_pair[2])
				end if
				text_in = search:match_replace(quote_pair[2], text_in, esc & quote_pair[2])
			end if
		end if
	end if

	return quote_pair[1] & text_in & quote_pair[2]

end function

--**
-- Removes the quotes around a text. If there are none, it stays as it is.
--
-- Parameters:
-- - `text_in`: the text, or a sequence of texts
-- - `quote_pairs`: a list of pairs, such as `{{"(", ")"}, {"<", ">"}}`, or one character. Without
--   it, that is `"`
-- - `esc`: the character that is before each quote that belongs to the text. It is removed too
--
-- Example:
-- ```
-- ? dequote(`"a b"`)                                -- "a b"
-- ? dequote("<a b>", {{"(", ")"}, {"<", ">"}})      -- "a b"
-- ? dequote(`'it\'s'`, '\'', '\\')                  -- "it's"
-- ```
--
-- See Also:
-- [`quote`]

public function dequote(sequence text_in, object quote_pairs = {{"\"", "\""}}, integer esc = -1)

	if length(text_in) = 0 then
		return text_in
	end if

	if atom(quote_pairs) then
		quote_pairs = {{{quote_pairs}, {quote_pairs}}}
	elsif length(quote_pairs) = 1 then
		quote_pairs = {quote_pairs[1], quote_pairs[1]}
	elsif length(quote_pairs) = 0 then
		quote_pairs = {{"\"", "\""}}
	end if

	if sequence(text_in[1]) then
		for i = 1 to length(text_in) do
			if sequence(text_in[i]) then
				text_in[i] = dequote(text_in[i], quote_pairs, esc)
			end if
		end for

		return text_in
	end if

	-- If the text begins and ends with a quote-pair then strip them off and
	-- remove the 'escape' from any 'escaped' quote_pairs within the text.
	for i = 1 to length(quote_pairs) do
		if length(text_in) >= length(quote_pairs[i][1]) + length(quote_pairs[i][2]) then
			if search:begins(quote_pairs[i][1], text_in) and search:ends(quote_pairs[i][2], text_in) then
				text_in = text_in[1 + length(quote_pairs[i][1]) .. $ - length(quote_pairs[i][2])]
				integer pos = 1
				while pos > 0 with entry do
					if search:begins(quote_pairs[i][1], text_in[pos+1 .. $]) then
						text_in = text_in[1 .. pos-1] & text_in[pos + 1 .. $]
					elsif search:begins(quote_pairs[i][2], text_in[pos+1 .. $]) then
						text_in = text_in[1 .. pos-1] & text_in[pos + 1 .. $]
					else
						pos += 1
					end if
				entry
					pos = find(esc, text_in, pos)
				end while
				exit
			end if
		end if
	end for

	return text_in
end function

--**
-- Puts values into a text, and gives the text. Where a value has to go, `[]` is written.
-- [`sprintf`] does the same with other codes.
--
-- Parameters:
-- - `format_pattern`: the text
-- - `arg_list`: a sequence of the values, or one number
--
-- Without anything between the brackets, a value is written in its shortest way, and the first
-- `[]` gets the first value, and so on. These go between them, in any order:
--
-- | Code | What it does |
-- | --- | --- |
-- | `2` | Takes the second value |
-- | `{id}` | Takes the value that starts with `id=` |
-- | `%NAME%` | Takes an environment variable |
-- | `[` | Writes a `[`, and takes no value |
-- | `:8` | Makes it 8 characters long, by adding spaces or cutting off |
-- | `:08` or `z:8` | Adds zeros instead of spaces, for a number |
-- | `<`, `>`, `c` | With a length: to the left, to the right, or in the middle |
-- | `.2` | Two digits after the decimal point |
-- | `,,` | A comma for each three digits. The second character is what is written. With `,.` the decimal point becomes a comma |
-- | `+` | A `+` before a number above 0 |
-- | `(` | A number below 0 in parentheses |
-- | `b` | With a length: 0 is written as spaces |
-- | `X`, `B` | A whole number in hexadecimal or binary |
-- | `T` | A number as the character that it stands for |
-- | `u`, `l`, `w` | In capitals, in small letters, or with a capital for each word |
-- | `s` | A space if the value is empty |
-- | `t` | Trims what is written so far |
-- | `?` | The value is a pair of texts. The second is used if the value before it was 1, or a text that is not empty, and the first one if not |
--
-- If there is no value, nothing is written. A sequence that is no text is written in braces.
--
-- Example 1:
-- ```
-- ? format("Cannot open '[]', code [].", {"work.dat", 32})       -- "Cannot open 'work.dat', code 32."
-- ? format("Code [2]: '[1]'", {"work.dat", 32})                  -- "Code 32: 'work.dat'"
-- ? format("[{day}] at [{time}]", {"time=12:30", "day=Monday"})  -- "Monday at 12:30"
-- ? format("[] file[?]", {1, {"s", ""}})                         -- "1 file"
-- ? format("[] file[?]", {5, {"s", ""}})                         -- "5 files"
-- ? format("seq is []", {{1.2, "ab", {3}}})                      -- `seq is {1.2,"ab",{3}}`
-- ? format("'A' is [T]", 65)                                     -- "'A' is A"
-- ```
--
-- Example 2:
-- ```
-- ? format("[:8]|[<:8]|[c:8]", {12, 12, 12})       -- "      12|12      |   12   "
-- ? format("[:5]|[>:5]", {"abcdefg", "abcdefg"})   -- "abcde|cdefg"
-- ? format("[:08] [.2]", {12, 2 / 3})              -- "00000012 0.67"
-- ? format("[,,.2] [,..2]", {1234.5, 1234.5})      -- "1,234.50 1.234,50"
-- ? format("[X] [B]", {255, 5})                    -- "FF 101"
-- ? format("[u] [w]", {"abc", "john doe"})         -- "ABC John Doe"
-- ```
--
-- See Also:
-- [`sprintf`]

ifdef BITS64 then
    constant MAX_BITS =  64
    -- atoms are IEEE doubles on every platform: 15 significant digits round-trip
    constant MAX_DIGS =  15
    constant MAX_INT  =  0x3FFF_FFFF_FFFF_FFFF
    constant MIN_INT  = -0x4000_0000_0000_0000
elsedef
    constant MAX_BITS =  32
    constant MAX_DIGS =  15
    constant MAX_INT  =  0x3FFF_FFFF
    constant MIN_INT  = -0x4000_0000
end ifdef

constant MAX_UCS4 =  0xFFFF_FFFF
constant MAX_IFMT =  0x3FFF_FFFF
constant MIN_IFMT = -0x4000_0000

public function format(sequence format_pattern, object arg_list = {})
	sequence result
	integer in_token
	integer tch
	integer i
	integer tend
	integer cap
	integer align
	integer psign
	integer msign
	integer zfill
	integer bwz
	integer spacer
	integer alt
	integer width
	integer decs
	integer pos
	integer argn
	integer argl
	integer trimming
	integer hexout
	integer binout
	integer tsep
	integer istext
	object prevargv
	object currargv
	sequence idname
	object envsym
	object envvar
	integer ep
	integer pflag
	integer count
	sequence fmt
	atom argval
		
	if atom(arg_list) then
		arg_list = {arg_list}
	end if

	result = ""
	in_token = 0


	i = 0
	tend = 0
	argl = 0
	spacer = 0
	prevargv = 0
    while i < length(format_pattern) do
    	i += 1
    	tch = format_pattern[i]
    	if not in_token then
    		if tch = '[' then
    			in_token = 1
    			tend = 0
				cap = 0
				align = 0
				psign = 0
				msign = 0
				zfill = 0
				bwz = 0
				spacer = 0
				alt = 0
    			width = 0
    			decs = -1
    			argn = 0
    			hexout = 0
    			binout = 0
    			trimming = 0
    			tsep = 0
    			istext = 0
    			idname = ""
    			envvar = ""
    			envsym = ""
    		else
    			result &= tch
    		end if
    	else
			switch tch do
    			case ']' then
    				in_token = 0
    				tend = i

    			case '[' then
	    			result &= tch
	    			while i < length(format_pattern) do
	    				i += 1
	    				if format_pattern[i] = ']' then
	    					in_token = 0
	    					tend = 0
	    					exit
	    				end if
	    			end while

	    		case 'w', 'u', 'l' then
	    			cap = tch

	    		case 'b' then
	    			bwz = 1

	    		case 's' then
	    			spacer = 1

	    		case 't' then
	    			trimming = 1

	    		case 'z' then
	    			zfill = 1

	    		case 'X' then
	    			hexout = 1

	    		case 'B' then
	    			binout = 1
	    			
	    		case 'c', '<', '>' then
	    			align = tch

	    		case '+' then
	    			psign = 1

	    		case '(' then
	    			msign = 1

	    		case '?' then
	    			alt = 1

	    		case 'T' then
	    			istext = 1

	    		case ':' then
	    			while i < length(format_pattern) do
	    				i += 1
	    				tch = format_pattern[i]
	    				pos = find(tch, "0123456789")
	    				if pos = 0 then
	    					i -= 1
	    					exit
	    				end if
	    				width = width * 10 + pos - 1
	    				if width = 0 then
	    					zfill = 1
	    				end if
	    			end while

	    		case '.' then
	    			decs = 0
	    			while i < length(format_pattern) do
	    				i += 1
	    				tch = format_pattern[i]
	    				pos = find(tch, "0123456789")
	    				if pos = 0 then
	    					i -= 1
	    					exit
	    				end if
	    				decs = decs * 10 + pos - 1
	    			end while

	    		case '{' then
	    			-- Use a named argument.
	    			integer sp

	    			sp = i + 1
	    			i = sp
	    			while i < length(format_pattern) do
	    				if format_pattern[i] = '}' then
	    					exit
	    				end if
	    				if format_pattern[i] = ']' then
	    					exit
	    				end if
	    				i += 1
	    			end while
	    			idname = trim(format_pattern[sp .. i-1]) & '='
    				if format_pattern[i] = ']' then
    					i -= 1
    				end if

    				for j = 1 to length(arg_list) do
    					if sequence(arg_list[j]) then
    						if search:begins(idname, arg_list[j]) then
    							if argn = 0 then
    								argn = j
    								exit
    							end if
    						end if
    					end if
    					if j = length(arg_list) then
    						idname = ""
    						argn = -1
    					end if
    				end for
	    		case '%' then
	    			-- Use the environment symbol
	    			integer sp

	    			sp = i + 1
	    			i = sp
	    			while i < length(format_pattern) do
	    				if format_pattern[i] = '%' then
	    					exit
	    				end if
	    				if format_pattern[i] = ']' then
	    					exit
	    				end if
	    				i += 1
	    			end while
	    			envsym = trim(format_pattern[sp .. i-1])
    				if format_pattern[i] = ']' then
    					i -= 1
    				end if

    				envvar = getenv(envsym)

    				argn = -1
    				if atom(envvar) then
    					envvar = ""
    				end if
	    			
	    		
	    		case '0', '1', '2', '3', '4', '5', '6', '7', '8', '9' then
	    			if argn = 0 then
		    			i -= 1
		    			while i < length(format_pattern) do
		    				i += 1
		    				tch = format_pattern[i]
		    				pos = find(tch, "0123456789")
		    				if pos = 0 then
		    					i -= 1
		    					exit
		    				end if
		    				argn = argn * 10 + pos - 1
		    			end while
		    		end if

	    		case ',' then
	    			if i < length(format_pattern) then
	    				i +=1
	    				tsep = format_pattern[i]
	    			end if

	    		case else
	    			-- ignore it
    		end switch

    		if tend > 0 then
    			-- Time to replace the token.
    			sequence argtext = ""

    			if argn = 0 then
    				argn = argl + 1
    			end if
    			argl = argn

    			if argn < 1 or argn > length(arg_list) then
    				if length(envvar) > 0 then
    					argtext = envvar
	    				currargv = envvar
    				else
    					argtext = ""
	    				currargv =""
	    			end if
				else
					if types:all_characters(arg_list[argn]) then
						if length(idname) > 0 then
							argtext = arg_list[argn][length(idname) + 1 .. $]
						else
							argtext = arg_list[argn]
						end if
						
					elsif integer(arg_list[argn])
					    -- for consistent formatting, we need to test in case of 64-bit euphoria
					    and arg_list[argn] <= MAX_IFMT
					    and arg_list[argn] >= MIN_IFMT then
						if istext then
							argtext = {and_bits(MAX_UCS4, math:abs(arg_list[argn]))}
							
						elsif bwz != 0 and arg_list[argn] = 0 then
							argtext = repeat(' ', width)
							
						elsif binout = 1 then
							argtext = stdseq:reverse( convert:int_to_bits(arg_list[argn], MAX_BITS)) + '0'
							if zfill != 0 and width > 0 then
								if width > length(argtext) then
									argtext = repeat('0', width - length(argtext)) & argtext
								end if
							else
								count = 1
								while count < length(argtext) and argtext[count] = '0' do
									count += 1
								end while
								argtext = argtext[count .. $]
							end if

						elsif hexout = 0 then
							argtext = sprintf("%d", arg_list[argn])
							if zfill != 0 and width > 0 then
								if argtext[1] = '-' then
									if width > length(argtext) then
										argtext = '-' & repeat('0', width - length(argtext)) & argtext[2..$]
									end if
								else
									if width > length(argtext) then
										argtext = repeat('0', width - length(argtext)) & argtext
									end if
								end if
							end if
							
							if arg_list[argn] > 0 then
								if psign then
									if zfill = 0 then
										argtext = '+' & argtext
									elsif argtext[1] = '0' then
										argtext[1] = '+'
									end if
								end if
							elsif arg_list[argn] < 0 then
								if msign then
									if zfill = 0 then
										argtext = '(' & argtext[2..$] & ')'
									else
										if argtext[2] = '0' then
											argtext = '(' & argtext[3..$] & ')'
										else
											-- Don't need the '(' prefix as its just going to
											-- be trunctated to fit the requested width.
											argtext = argtext[2..$] & ')'
										end if
									end if
								end if
							end if
						else
							argtext = sprintf("%x", arg_list[argn])
							if zfill != 0 and width > 0 then
								if width > length(argtext) then
									argtext = repeat('0', width - length(argtext)) & argtext
								end if
							end if
						end if

					elsif atom(arg_list[argn]) then
						if istext then
							argtext = {and_bits(MAX_UCS4, math:abs(floor(arg_list[argn])))}
							
						else
							if hexout then
								argtext = sprintf("%x", arg_list[argn])
								if zfill != 0 and width > 0 then
									if width > length(argtext) then
										argtext = repeat('0', width - length(argtext)) & argtext
									end if
								end if
							else
								argval = arg_list[argn]
								if argval < 0 then
								   argval = -argval
								end if
								if decs < 0 then
									fmt = sprintf("%%.%dg", MAX_DIGS)   -- default '%g' format precision
								elsif argval >= power(10, 15) or
									  argval < 1e-4 then
									fmt = sprintf("%%.%de", decs)
								else
									fmt = sprintf("%%.%df", decs)
								end if
								argtext = sprintf(fmt, arg_list[argn])
								-- Remove any leading 0 after e+
								while ep != 0 with entry do
									argtext = remove(argtext, ep+2)
								entry
									ep = match("e+0", argtext)
								end while
								if zfill != 0 and width > 0 then
									if width > length(argtext) then
										if argtext[1] = '-' then
											argtext = '-' & repeat('0', width - length(argtext) - msign) & argtext[2..$]
										else
											argtext = repeat('0', width - length(argtext)) & argtext
										end if
									end if
								end if
								if arg_list[argn] > 0 then
									if psign  then
										if zfill = 0 then
											argtext = '+' & argtext
										elsif argtext[1] = '0' then
											argtext[1] = '+'
										end if
									end if
								elsif arg_list[argn] < 0 then
									if msign then
										if zfill = 0 then
											argtext = '(' & argtext[2..$] & ')'
										else
											if argtext[2] = '0' then
												argtext = '(' & argtext[2..$] & ')'
											else
												argtext = argtext[2..$] & ')'
											end if
										end if
									end if
								end if
							end if
						end if

					else
						if alt != 0 and length(arg_list[argn]) = 2 then
							object tempv
							if atom(prevargv) then
								if prevargv != 1 then
									tempv = arg_list[argn][1]
								else
									tempv = arg_list[argn][2]
								end if
							else
								if length(prevargv) = 0 then
									tempv = arg_list[argn][1]
								else
									tempv = arg_list[argn][2]
								end if
							end if

							if types:all_characters(tempv) then
								argtext = tempv
							elsif integer(tempv) then
								if istext then
									argtext = {and_bits(MAX_UCS4, math:abs(tempv))}
							
								elsif bwz != 0 and tempv = 0 then
									argtext = repeat(' ', width)
								else
									argtext = sprintf("%d", tempv)
								end if

							elsif atom(tempv) then
								if istext then
									argtext = {and_bits(MAX_UCS4, math:abs(floor(tempv)))}
								elsif bwz != 0 and tempv = 0 then
									argtext = repeat(' ', width)
								else
									fmt = sprintf("%%%d.%dg", {MAX_DIGS, MAX_DIGS})
									argtext = trim(sprintf(fmt, tempv))
								end if
							else
								fmt = sprintf("%%.%dg", MAX_DIGS)
								argtext = pretty:pretty_sprint( tempv,
											{2,0,1,1000,"%d",fmt,32,127,1,0}
											)
							end if
						else
							fmt = sprintf("%%.%dg", MAX_DIGS)
							argtext = pretty:pretty_sprint( arg_list[argn],
										{2,0,1,1000,"%d",fmt,32,127,1,0}
										)
						end if
						-- Remove any leading 0 after e+
						while ep != 0 with entry do
							argtext = remove(argtext, ep+2)
						entry
							ep = match("e+0", argtext)
						end while
					end if
	    			currargv = arg_list[argn]
    			end if


    			if length(argtext) > 0 then
    				switch cap do
    					case 'u' then
    						argtext = upper(argtext)
    					case 'l' then
    						argtext = lower(argtext)
    					case 'w' then
    						argtext = proper(argtext)
    					case 0 then
    						-- do nothing
							cap = cap

    					case else
    						error:crash("logic error: 'cap' mode in format.")

    				end switch

					if atom(currargv) then
						if find('e', argtext) = 0 then
							-- Only applies to non-scientific notation.
							pflag = 0
							if msign and currargv < 0 then
								pflag = 1
							end if
							if decs != -1 then
								pos = find('.', argtext)
								if pos then
									if decs = 0 then
										argtext = argtext [1 .. pos - 1 ]
									else
										pos = length(argtext) - pos - pflag
										if pos > decs then
											argtext = argtext[ 1 .. $ - pos + decs ]
										elsif pos < decs then
											if pflag then
												argtext = argtext[ 1 .. $ - 1 ] & repeat('0', decs - pos) & ')'
											else
												argtext = argtext & repeat('0', decs - pos)
											end if
										end if
									end if
								elsif decs > 0 then
									if pflag then
										argtext = argtext[1 .. $ - 1] & '.' & repeat('0', decs) & ')'
									else
										argtext = argtext & '.' & repeat('0', decs)
									end if
								end if
							end if

						end if
					end if

    				if align = 0 then
    					if atom(currargv) then
    						align = '>'
    					else
    						align = '<'
    					end if
    				end if

    				if atom(currargv) then
	    				if tsep != 0 and zfill = 0 then
	    					integer dpos
	    					integer dist
	    					integer bracketed

	    					if binout or hexout then
	    						dist = 4
							psign = 0
	    					else
	    						dist = 3
	    					end if
	    					bracketed = (argtext[1] = '(')
	    					if bracketed then
	    						argtext = argtext[2 .. $-1]
	    					end if
	    					dpos = find('.', argtext)
	    					if dpos = 0 then
	    						dpos = length(argtext) + 1
	    					else
	    						if tsep = '.' then
	    							argtext[dpos] = ','
	    						end if
	    					end if
	    					while dpos > dist do
	    						dpos -= dist
	    						if dpos > 1 + (currargv < 0) * not msign + (currargv > 0) * psign then
	    							argtext = argtext[1.. dpos - 1] & tsep & argtext[dpos .. $]
	    						end if
	    					end while
	    					if bracketed then
	    						argtext = '(' & argtext & ')'
	    					end if
	    				end if
					end if

    				if width <= 0 then
    					width = length(argtext)
    				end if


    				if width < length(argtext) then
    					if align = '>' then
    						argtext = argtext[ $ - width + 1 .. $]
    					elsif align = 'c' then
    						pos = length(argtext) - width
    						if remainder(pos, 2) = 0 then
    							pos = pos / 2
    							argtext = argtext[ pos + 1 .. $ - pos ]
    						else
    							pos = floor(pos / 2)
    							argtext = argtext[ pos + 1 .. $ - pos - 1]
    						end if
    					else
    						argtext = argtext[ 1 .. width]
    					end if
    				elsif width > length(argtext) then
						if align = '>' then
							argtext = repeat(' ', width - length(argtext)) & argtext
    					elsif align = 'c' then
    						pos = width - length(argtext)
    						if remainder(pos, 2) = 0 then
    							pos = pos / 2
    							argtext = repeat(' ', pos) & argtext & repeat(' ', pos)
    						else
    							pos = floor(pos / 2)
    							argtext = repeat(' ', pos) & argtext & repeat(' ', pos + 1)
    						end if

    					else
							argtext = argtext & repeat(' ', width - length(argtext))
						end if
    				end if
    				result &= seqops:to_string(argtext)

    			else
    				if spacer then
    					result &= ' '
    				end if
    			end if

   				if trimming then
   					result = trim(result)
   				end if

    			tend = 0
		    	prevargv = currargv
    		end if
    	end if
    end while

	return result
end function



--**
-- Divides a long text into lines.
--
-- Parameters:
-- - `content`: the text
-- - `width`: each line is shorter than this. Only a word that is too long itself makes a longer line
-- - `wrap_with`: what to put between the lines. With `"\n  "` all lines but the first start
--   with two spaces
-- - `wrap_at`: the characters after which a line can end
--
-- Line ends that are already in the text are not seen as such, so give it one paragraph at a time.
--
-- Example:
-- ```
-- sequence s = "Today we are going to learn about apples."
-- ? wrap(s, 20)            -- "Today we are going\nto learn about\napples."
-- ? wrap(s, 25, "\n  ")    -- "Today we are going to\n  learn about apples."
-- ```

public function wrap(sequence content, integer width = 78, sequence wrap_with = "\n",
			sequence wrap_at = " \t")
	if length(content) < width then
		return content
	end if

	sequence result = "", part
	integer first = 1, last = length(content) -- what is left of content
	
	while first <= last do
		-- Find the first whitespace before width
		integer split_at = 0
		for i = first + width - 1 to first by -1 do
			if find(content[i], wrap_at) then
				split_at = i
				exit
			end if
		end for
	
		if split_at = 0 then
			-- Cannot split at width or less, try the closest thing to width
			for i = first + width - 1 to last do
				if find(content[i], wrap_at) then
					split_at = i
					exit
				end if
			end for
		
			-- Didn't find any place to split, attache the entire string
			if split_at = 0 then
				if length(result) then
					result &= wrap_with
				end if
				
				result &= content[first .. last]
				exit
			end if
		end if
	
		if length(result) then
			result &= wrap_with
		end if
	
		part = content[first .. split_at]
		result &= trim(part)
		first = split_at + 1
		while first <= last and find(content[first], " \t\r\n") do
			first += 1
		end while
		while last >= first and find(content[last], " \t\r\n") do
			last -= 1
		end while
		if last - first + 1 < width then
			result &= wrap_with
			result &= content[first .. last]
			exit
		end if
	end while

	return result
end function
