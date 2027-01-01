include std/machine.e
include std/unittest.e

atom ptr = allocate( 256 )

test_equal( "poke_string with null pointer", 0,       poke_string( 0, 10, "foo" ) )
test_equal( "poke_string with bad data",     0,       poke_string( ptr, 256, {"foo","bar"} ) )
test_equal( "poke_string with small buffer", 0,       poke_string( ptr, 3, "foo" ) )
test_equal( "poke_string",                   ptr + 3, poke_string( ptr, 256, "foo" ) )

test_equal( "poke_wstring with null pointer", 0,       poke_wstring( 0, 10, "foo" ) )
test_equal( "poke_wstring with small buffer", 0,       poke_wstring( ptr, 3, "foo" ) )
test_equal( "poke_wstring",                   ptr + 6, poke_wstring( ptr, 256, "foo" ) )
test_equal( "peek_wstring",                   "foo",   peek_wstring( ptr ) )

-- texts that are not ASCII
test_equal( "poke_string, UTF-8", 5, poke_string( ptr, 6, "caf\u00E9" ) - ptr )
test_equal( "poke_string, the bytes", {99, 97, 102, 195, 169, 0}, peek( {ptr, 6} ) )
test_equal( "poke_string, room for the characters but not the bytes", 0, poke_string( ptr, 5, "caf\u00E9" ) )
test_equal( "poke_wstring, two numbers for a large one", 6, poke_wstring( ptr, 8, {'a', #1F600} ) - ptr )
test_equal( "peek_wstring, a large one", {'a', #1F600}, peek_wstring( ptr ) )
test_equal( "poke_wstring, one byte too small", 0, poke_wstring( ptr, 7, "foo" ) )
free( ptr )

ifdef WINDOWS then
	test_equal( "PAGE_SIZE", 4096, PAGE_SIZE )
end ifdef

test_true( "allocate_wstring", allocate_wstring( "foo", 1 ) )

test_true( "allocate_data with cleanup", allocate_data( 5, 1 ) )

ptr = allocate_data( 5 )
test_true( "allocate_data", allocate_data( 5 ) )
free( ptr )

ptr = allocate_protect( {1,2,3}, 2, PAGE_EXECUTE )
test_true( "allocate_protect wordsize 2", ptr )
free_code( ptr, 6 )

ptr = allocate_protect( {1,2,3}, 4, PAGE_EXECUTE )
test_true( "allocate_protect wordsize 4", ptr )
free_code( ptr, 12 )

ptr = allocate_protect( {1,-1}, 8, PAGE_READ )
test_equal( "allocate_protect wordsize 8", {1,-1}, peek8s( {ptr, 2} ) )
free_code( ptr, 2, 8 )

-- more than 32 bits: it was cut off to a small number of bytes
integer refused = 0
try
	ptr = allocate( power( 2, 46 ) )
catch e
	refused = 1
end try
test_true( "allocate: too much", refused )

-- call() into machine code that just returns
sequence ret_code = {}
ifdef ARM64 then
	ret_code = {#C0, #03, #5F, #D6} -- ret
elsifdef X86_64 or X86 then
	ret_code = {#C3} -- ret
end ifdef
if length( ret_code ) then
	ptr = allocate_protect( ret_code, 1, PAGE_EXECUTE )
	call( ptr )
	test_pass( "call() PAGE_EXECUTE" )
	free_code( ptr, length( ret_code ) )

	-- writable and executable memory (MAP_JIT on Apple Silicon)
	ptr = allocate_protect( ret_code, 1, PAGE_READ_WRITE_EXECUTE )
	call( ptr )
	poke( ptr, ret_code )
	call( ptr )
	test_pass( "call() PAGE_READ_WRITE_EXECUTE, poke, call()" )
	free_code( ptr, length( ret_code ) )
end if

ptr = allocate( 32 )
atom big = 0x4000_0000
poke4( ptr, big )
test_equal( "poke4 / peek4s atom", big, peek4s( ptr ) )
test_equal( "poke4 / peek4u atom", big, peek4u( ptr ) )

big *= -1
poke4( ptr, big )
test_equal( "poke4 / peek4s negative atom", big, peek4s( ptr ) )

poke( ptr, {77, -1, 5.1, -1.1})
test_equal( "poke/peek negagive, doubles",{77, 255, 5, 255}, peek( ptr & 4 ) )

poke2( ptr, {77, -1, 5.1, -1.1})
test_equal( "poke2/peek2u negagive, doubles",{77, 0xffff, 5, 0xffff}, peek2u( ptr & 4 ) )

poke4( ptr, {77, -1, 5.1, -1.1})
test_equal( "poke4/peek4u negagive, doubles",{77, 0xffff_ffff, 5, 0xffff_ffff}, peek4u( ptr & 4 ) )

poke8( ptr, {77, -1, 5.1, -1.1})
test_equal( "poke8/peek8u negagive, doubles",{77, 0xffff_ffff_ffff_ffff, 5, 0xffff_ffff_ffff_ffff}, peek8u( ptr & 4 ) )

poke8( ptr, {0xffff_ffff, 0xffff_ffff_ffff_f800, 0x7fff_ffff_ffff_fe00, 0x3fff_ffff_ffff_ff00})
test_equal( "poke8/peek8u long long doubles",{0xffff_ffff, 0xffff_ffff_ffff_f800, 0x7fff_ffff_ffff_fe00, 0x3fff_ffff_ffff_ff00}, peek8u( ptr & 4 ) )

poke8( ptr, #7FFF_FFFF_FFFF_FC00)
test_equal( "poke8/peek8s long long double", #7FFF_FFFF_FFFF_FC00, peek8s( ptr ) )

test_report()
