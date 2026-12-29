--****
-- == Passwords
--
-- <<LEVELTOC level=2 depth=4>>
--
-- A program that lets people log in has to know whether a password is right, but
-- should not keep the password itself: files get copied and stolen, and people use
-- one password in many places. These routines make a text from which nobody can
-- read the password, and with which it can still be checked.
--
-- <eucode>
-- include std/password.e
--
-- sequence saved = hash_password("correct horse battery staple")
-- -- keep saved in your database or file, in place of the password
--
-- ? check_password("correct horse battery staple", saved)  -- 1
-- ? check_password("correct horse", saved)                 -- 0
-- </eucode>
--
-- The method is Argon2id, which is slow on purpose and needs much memory: a visitor
-- does not notice a few hundredths of a second, but someone who tries billions of
-- passwords on a stolen file does. The text is in the usual form, which starts with
-- ##$argon2id$##, so programs in other languages can check it too.
--
-- For the secret that a browser keeps after someone has logged in, see
-- [[:random_token]]. ##demo/net/login.neu## is a small web site with accounts.
--
-- === Routines
--

namespace password

include std/base64.e as base64
include std/convert.e
include std/error.e
include std/math.e
include std/rand.e
include std/sequence.e
include std/unicode.e

constant M_ARGON2 = 130

-- What a new password gets: 19 MiB of memory, 2 passes and 1 lane. This is one of the
-- settings that OWASP's Password Storage Cheat Sheet gives as the least to use.
constant MEMORY = 19456, PASSES = 2, LANES = 1
constant SALT_SIZE = 16, HASH_SIZE = 32

-- The most memory to use for a hash from somewhere else, in KiB, and the most work
constant MOST_MEMORY = 4 * 1024 * 1024, MOST_PASSES = 1000

constant START = "$argon2id$v=19$"

function plain_base64(sequence bytes)
	-- without the = at the end, as these texts have it
	sequence text = base64:encode(bytes)
	while length(text) and text[$] = '=' do
		text = text[1 .. $ - 1]
	end while
	return text
end function

function argon2(sequence text, sequence salt, integer memory, integer passes, integer lanes, integer size)
	object hash = machine_func(M_ARGON2, {utf8_encode(text), salt, memory, passes, lanes, size})
	if equal(hash, -1) then
		crash("not enough memory to check a password: it takes %d MiB", {ceil(memory / 1024)})
	end if
	return hash
end function

-- A setting such as "m=19456", or 0 if it is not one
function setting(sequence text, integer letter, integer most)
	if length(text) < 3 or length(text) > 12 or text[1] != letter or text[2] != '=' then
		return 0
	end if
	for i = 3 to length(text) do
		if text[i] < '0' or text[i] > '9' then
			return 0
		end if
	end for
	atom n = to_number(text[3 .. $])
	if n > most then
		return 0
	end if
	return n
end function

function from_base64(sequence text)
	if length(text) = 0 or remainder(length(text), 4) = 1 then
		return 0
	end if
	for i = 1 to length(text) do
		integer c = text[i]
		if not ((c >= 'A' and c <= 'Z') or (c >= 'a' and c <= 'z') or (c >= '0' and c <= '9')
		or c = '+' or c = '/') then
			return 0
		end if
	end for
	return base64:decode(text & repeat('=', remainder(4 - remainder(length(text), 4), 4)))
end function

-- {memory, passes, lanes, salt, hash}, or 0 if this is not a text of hash_password()
function parts_of(sequence saved)
	if length(saved) <= length(START) or length(saved) > 500
	or not equal(saved[1 .. length(START)], START) then
		return 0
	end if
	sequence parts = split(saved[length(START) + 1 .. $], '$')
	if length(parts) != 3 then
		return 0
	end if
	sequence settings = split(parts[1], ',')
	if length(settings) != 3 then
		return 0
	end if
	integer memory = setting(settings[1], 'm', MOST_MEMORY),
		passes = setting(settings[2], 't', MOST_PASSES),
		lanes = setting(settings[3], 'p', 255)
	object salt = from_base64(parts[2]), hash = from_base64(parts[3])
	if passes = 0 or lanes = 0 or memory < 8 * lanes or atom(salt) or atom(hash) then
		return 0
	end if
	if length(salt) < 8 or length(hash) < 16 or length(hash) > 64 then
		return 0
	end if
	return {memory, passes, lanes, salt, hash}
end function

--**
-- makes the text to keep in place of a password.
--
-- Parameters:
--   # ##password## : a sequence of characters. Any will do, and any number of them.
--
-- Returns:
--   A **sequence**, about 100 letters, digits and signs. It holds all that
--   [[:check_password]] needs.
--
-- Comments:
--   * The same password gives another text every time, so nobody can see which people
--     have the same one.
--   * Every character counts, spaces and capitals too.
--   * It takes a few hundredths of a second, and 19 MiB of memory meanwhile. A web
--     server does nothing else in that time.
--   * Whether a password is good enough is for your program to say: ask for at least
--     eight characters, or better, more. Rules about digits and signs help little.
--
-- Example 1:
-- <eucode>
-- sqlite_exec(db, "insert into users (name, password) values (?, ?)",
--     {name, hash_password(password)})
-- </eucode>
--
-- See Also:
--   [[:check_password]], [[:needs_rehash]], [[:random_token]]

public function hash_password(sequence password)
	sequence salt = random_bytes(SALT_SIZE)
	return START & sprintf("m=%d,t=%d,p=%d$", {MEMORY, PASSES, LANES}) & plain_base64(salt) &
		"$" & plain_base64(argon2(password, salt, MEMORY, PASSES, LANES, HASH_SIZE))
end function

--**
-- tells whether a password is the right one.
--
-- Parameters:
--   # ##password## : a sequence of characters, what someone typed
--   # ##saved## : an object, the text that [[:hash_password]] made, or any atom if
--     there is no such user
--
-- Returns:
--   An **integer**, 1 if the password is right, or 0
--
-- Comments:
--   * With an atom for ##saved## the answer is 0, but it takes as long as for a user
--     who exists. Otherwise anyone could find out who has an account, from how quickly
--     your program says no. This is why ##sqlite_value()## fits here so well: it gives
--     an atom of your choice when nothing is found.
--   * A text that did not come from Argon2id is an error, as it means that something
--     else, perhaps the password itself, was saved.
--   * It limits nothing. A public web site should also slow down someone who keeps
--     trying.
--
-- Example 1:
-- <eucode>
-- object saved = sqlite_value(db, "select password from users where name = ?", {name}, 0)
-- if check_password(password, saved) then
--     -- log in
-- end if
-- </eucode>
--
-- See Also:
--   [[:hash_password]], [[:needs_rehash]]

public function check_password(sequence password, object saved)
	if atom(saved) then
		argon2(password, repeat(0, SALT_SIZE), MEMORY, PASSES, LANES, HASH_SIZE)
		return 0
	end if
	object parts = parts_of(saved)
	if atom(parts) then
		crash("check_password: what was saved is not a text made by hash_password()")
	end if
	sequence right = parts[5],
		given = argon2(password, parts[4], parts[1], parts[2], parts[3], length(right))
	-- look at all of it, so that the time does not tell how much was right
	integer different = 0
	for i = 1 to length(right) do
		different = or_bits(different, xor_bits(right[i], given[i]))
	end for
	return different = 0
end function

--**
-- tells whether a saved text should be made again, since Neuphoria now makes stronger
-- ones.
--
-- Parameters:
--   # ##saved## : a sequence, the text that [[:hash_password]] made earlier
--
-- Returns:
--   An **integer**, 1 if it was made with other settings than today's, or with something
--   else than [[:hash_password]], or 0
--
-- Comments:
--   Computers get faster, so a later Neuphoria will ask for more work. Only someone
--   who logs in gives you the password to make a new text from, so that is the time
--   to do it.
--
-- Example 1:
-- <eucode>
-- if check_password(password, saved) then
--     if needs_rehash(saved) then
--         sqlite_exec(db, "update users set password = ? where name = ?",
--             {hash_password(password), name})
--     end if
-- end if
-- </eucode>
--
-- See Also:
--   [[:hash_password]], [[:check_password]]

public function needs_rehash(sequence saved)
	object parts = parts_of(saved)
	if atom(parts) then
		return 1
	end if
	return not equal({MEMORY, PASSES, LANES, SALT_SIZE, HASH_SIZE},
		{parts[1], parts[2], parts[3], length(parts[4]), length(parts[5])})
end function
