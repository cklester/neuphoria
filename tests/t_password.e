-- std/password.e, and random_bytes() and random_token() of std/rand.e
include std/password.e
include std/rand.e
include std/search.e
include std/unittest.e

-- Argon2id itself -------------------------------------------------------------

constant M_ARGON2 = 130

function hex( object bytes )
	if atom( bytes ) then
		return bytes
	end if
	sequence text = ""
	for b in bytes do
		text &= sprintf( "%02x", b )
	end for
	return text
end function

function argon2( object password, object salt, atom memory, atom passes, atom lanes, atom size )
	return hex( machine_func( M_ARGON2, {password, salt, memory, passes, lanes, size} ) )
end function

-- from the tests of the reference implementation, github.com/P-H-C/phc-winner-argon2
test_equal( "64 MiB", "09316115D5CF24ED5A15A31A3BA326E5CF32EDC24702987C02B6566F61913CF7",
	argon2( "password", "somesalt", 65536, 2, 1, 32 ) )
test_equal( "2 lanes", "6D093C501FD5999645E0EA3BF620D7B8BE7FD2DB59C20D9FFF9539DA2BF57037",
	argon2( "password", "somesalt", 256, 2, 2, 32 ) )
-- from OpenSSL 3.5
test_equal( "another size, 3 passes, 4 lanes, bytes", "6BBB338A2A49A5237E92BF077BFD7EFE26B3D070DFA34574",
	argon2( {#70, #C3, #A4, #C3, #9F}, "0123456789abcdef", 4096, 3, 4, 24 ) )

test_equal( "numbers that Argon2 does not take", repeat( 0, 8 ), {
	argon2( "a", "somesalt", 7, 2, 1, 32 ),
	argon2( "a", "somesalt", 15, 2, 2, 32 ),
	argon2( "a", "somesalt", 256, 0, 1, 32 ),
	argon2( "a", "somesalt", 256, 2, 0, 32 ),
	argon2( "a", "somesalt", 5000, 2, 256, 32 ),
	argon2( "a", "somesalt", 256, 2, 1, 3 ),
	argon2( "a", "somesalt", 256, 2, 1, 65 ),
	argon2( "a", "short", 256, 2, 1, 32 )} )

-- hash_password() and check_password() ---------------------------------------

sequence saved = hash_password( "correct horse" ), again = hash_password( "correct horse" )
test_true( "the text says how it was made", begins( "$argon2id$v=19$m=19456,t=2,p=1$", saved ) )
test_equal( "its length", 97, length( saved ) )
test_not_equal( "another text every time", saved, again )
test_equal( "right", {1, 1}, {check_password( "correct horse", saved ), check_password( "correct horse", again )} )
test_equal( "wrong", {0, 0, 0, 0}, {
	check_password( "correct hors", saved ), check_password( "correct horse ", saved ),
	check_password( "Correct horse", saved ), check_password( "", saved )} )
test_equal( "no such user", {0, 0}, {check_password( "correct horse", 0 ), check_password( "", -1 )} )

saved = hash_password( "" )
test_equal( "an empty password", {1, 0}, {check_password( "", saved ), check_password( " ", saved )} )
saved = hash_password( "pässwörd €" )
test_equal( "letters outside ASCII", {1, 0}, {check_password( "pässwörd €", saved ), check_password( "password €", saved )} )
saved = hash_password( repeat( 'x', 100_000 ) )
test_equal( "a long password", {1, 0},
	{check_password( repeat( 'x', 100_000 ), saved ), check_password( repeat( 'x', 99_999 ), saved )} )

-- made elsewhere
constant REFERENCE = "$argon2id$v=19$m=65536,t=2,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc"
test_equal( "a text of the reference implementation", {1, 0},
	{check_password( "password", REFERENCE ), check_password( "passwore", REFERENCE )} )

test_equal( "needs_rehash", {0, 1, 1, 1},
	{needs_rehash( again ), needs_rehash( REFERENCE ), needs_rehash( "secret" ), needs_rehash( "" )} )

-- What is not such a text is an error, also where it only just is not
function complaint( sequence text )
	try
		check_password( "password", text )
	catch e
		return match( "not a text made by hash_password", e["message"] ) > 0
	end try
	return 0
end function

sequence bad = {
	"",
	"password",
	"$2b$12$R9h/cIPz0gi.URNNX3kh2OPST9/PgBkqquzi.Ss7KIUgO2t0jWMUW",
	"$argon2i$v=19$m=65536,t=2,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc",
	"$argon2id$v=16$m=65536,t=2,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc",
	"$argon2id$v=19$",
	"$argon2id$v=19$m=65536,t=2,p=1$c29tZXNhbHQ",
	"$argon2id$v=19$m=65536,t=2,p=1$c29tZXNhbHQ$",
	"$argon2id$v=19$m=65536,t=2,p=1$$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc",
	"$argon2id$v=19$m=65536,t=2$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc",
	"$argon2id$v=19$m=65536,t=0,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc",
	"$argon2id$v=19$m=-5536,t=2,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc",
	"$argon2id$v=19$m=9999999999,t=2,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc",
	"$argon2id$v=19$m=65536,t=2,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRP!c",
	"$argon2id$v=19$m=65536,t=2,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc$",
	"$argon2id$v=19$m=65536,t=2,p=1$c29tZXNhbHQ$CTFh" }
for i = 1 to length( bad ) do
	test_true( "not a saved password: " & bad[i], complaint( bad[i] ) )
	test_true( "make it again: " & bad[i], needs_rehash( bad[i] ) )
end for

-- Random bytes and tokens ------------------------------------------------------

test_equal( "how many", {0, 1, 64, 65, 100_000},
	{length( random_bytes( 0 ) ), length( random_bytes( 1 ) ), length( random_bytes( 64 ) ),
	 length( random_bytes( 65 ) ), length( random_bytes( 100_000 ) )} )
set_rand( 5 )
sequence first = random_bytes( 16 )
set_rand( 5 )
test_not_equal( "set_rand() does not matter", first, random_bytes( 16 ) )

-- Each byte should come about 1000 times in 256,000. A count outside 750 to 1250 is
-- eight standard deviations away, so it means something is wrong.
sequence counts = repeat( 0, 256 )
for b in random_bytes( 256_000 ) do
	counts[b + 1] += 1
end for
integer uneven = 0
for n in counts do
	if n < 750 or n > 1250 then
		uneven += 1
	end if
end for
test_equal( "every byte is as likely", 0, uneven )

sequence token = random_token()
test_equal( "a token", 43, length( token ) )
test_equal( "its size", 100, length( random_token( 100 ) ) )
test_not_equal( "another token every time", token, random_token() )
sequence letters = repeat( 0, 128 )
for c in random_token( 64_000 ) do
	letters[c] += 1
end for
integer used = 0
for c = 1 to 128 do
	if letters[c] then
		used += 1
		if not find( c, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_" ) then
			test_fail( "a letter that does not belong in a token" )
		end if
	end if
end for
test_equal( "all 64 letters come", 64, used )

function fails( integer which )
	try
		switch which do
			case 1 then
				random_bytes( -1 )
			case 2 then
				random_bytes( 1_000_000_000 )
			case 3 then
				random_token( 21 )
		end switch
	catch e
		return 1
	end try
	return 0
end function
test_equal( "sizes that are not possible", {1, 1, 1}, {fails( 1 ), fails( 2 ), fails( 3 )} )

test_report()
