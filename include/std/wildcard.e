--****
-- # Names with * and ?
--
-- Simple patterns, as for file names: `*` stands for any characters, also none, and `?` for exactly one.
-- [Regular expressions](regex.md) can do much more.
--
-- ## Routines
namespace wildcard

ifdef not UNIX then
	include std/text.e
end ifdef

--****
-- ## Routines

function qmatch(sequence p, sequence s)
-- find pattern p in string s
-- p may have '?' wild cards (but not '*')
	integer k
	
	if not find('?', p) then
		return match(p, s) -- fast
	end if
	-- must allow for '?' wildcard
	for i = 1 to length(s) - length(p) + 1 do
		k = i
		for j = 1 to length(p) do
			if p[j] != s[k] and p[j] != '?' then
				k = 0
				exit
			end if
			k += 1
		end for
		if k != 0 then
			return i
		end if
	end for
	return 0
end function

constant END_MARKER = -1

--**
-- Tells whether a text fits a pattern.
--
-- Parameters:
-- - `pattern`: the pattern
-- - `string`: the text
--
-- Returns:
-- 1 if all of the text fits, or 0.
--
-- Comments:
-- Capitals and small letters differ. If that should not matter, use [`lower`] for both.
--
-- To find the pattern anywhere in the text, put a `*` at both of its ends.
--
-- A `*` or `?` in the pattern cannot stand for itself.
--
-- Example:
-- ```
-- ? is_match("*.txt", "notes.txt")          -- 1
-- ? is_match("A?B*", "AQBXXYY")             -- 1
-- ? is_match("A?B", "AB")                   -- 0
-- ? is_match("*.txt", "NOTES.TXT")          -- 0
-- ? is_match("*note*", "my notes.txt")      -- 1
-- ```
--
-- See Also:
-- [`lower`], [`match`], [`regex:is_match`]

public function is_match(sequence pattern, sequence string)
	integer p, f, t 
	sequence match_string
	
	pattern = pattern & END_MARKER
	string = string & END_MARKER
	p = 1
	f = 1
	while f <= length(string) do
		if pattern[p] = '*' or not find(pattern[p], {string[f], '?'}) then
			if pattern[p] = '*' then
				while pattern[p] = '*' do
					p += 1
				end while
				if pattern[p] = END_MARKER then
					return 1
				end if
				match_string = ""
				while pattern[p] != '*' do
					match_string = match_string & pattern[p]
					if pattern[p] = END_MARKER then
						exit
					end if
					p += 1
				end while
				if pattern[p] = '*' then
					p -= 1
				end if
				t = qmatch(match_string, string[f..$])
				if t = 0 then
					return 0
				else
					f += t + length(match_string) - 2
				end if
			else
				return 0
			end if
		end if
		p += 1
		f += 1
		if p > length(pattern) then
			return f > length(string) 
		end if
	end while
	return 0
end function
