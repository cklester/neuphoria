-- (c) Copyright - See License.txt
ifdef ETYPE_CHECK then
	with type_check
elsedef
	without type_check
end ifdef

include std/convert.e
include std/error.e
include std/seqops.e
include std/dll.e
include std/fenv.e as fenv
include std/mathcons.e
--****
-- # Numbers in scientific notation
--
-- Turns a text such as `"6.02e23"` into a number. [`to_number`] does that too, and is easier. This file is
-- for the bytes of numbers with 80 bits, which some C libraries and files have, with all their digits.
--
-- An atom has 64 bits, which is 15 to 17 digits. A number with 80 bits has 18 to 21.


--****
-- ## The kinds of numbers

public enum type floating_point
	--** `EXTENDED`, or `DOUBLE` in a Neuphoria of 32 bits
	NATIVE,
	--** 64 bits, as an atom
	DOUBLE,
	--** 80 bits
	EXTENDED
end type

integer NATIVE_FORMAT

if sizeof( C_POINTER ) = 4 then
	NATIVE_FORMAT = DOUBLE
else
	NATIVE_FORMAT = EXTENDED
end if

-- taken from misc.e to avoid including
function reverse(sequence s)
-- reverse the top-level elements of a sequence.
-- Thanks to Hawke' for helping to make this run faster.
	integer lower, n, n2
	sequence t
	
	n = length(s)
	n2 = floor(n/2)+1
	t = repeat(0, n)
	lower = 1
	for upper = n to n2 by -1 do
		t[upper] = s[lower]
		t[lower] = s[upper]
		lower += 1
	end for
	return t
end function


function carry( sequence a, integer radix )
	atom q, r, b, rmax, i
	rmax = radix - 1
	i = 1
	while i <= length(a) do
		b = a[i]
		if b > rmax then
			q = floor( b / radix )
			r = remainder( b, radix )
			a[i] = r
			if i = length(a) then
				a &= 0
			end if
			a[i+1] += q
		end if
		i += 1
	end while
	
	return a
end function

function add( sequence a, sequence b )
	
	if length(a) < length(b) then
		a &= repeat( 0, length(b) - length(a) )
	elsif length(b) < length(a) then
		b &= repeat( 0, length(a) - length(b) )
	end if
	
	return a + b
	
end function

function borrow( sequence a, integer radix )
	for i = length(a) to 2 by -1 do
		if a[i] < 0 then
			a[i] += radix
			a[i-1] -= 1
		end if
	end for
	return a
end function

--****
-- ## Routines

--**
-- Puts bits together to bytes.
--
-- Parameters:
-- - `bits`: a sequence of zeros and ones, the lowest bit first. If the last byte is not full, it gets
--   zeros.
--
-- Returns:
-- A sequence of numbers from 0 to 255.
--
-- Example:
-- ```
-- ? bits_to_bytes({1, 0, 0, 0, 0, 0, 0, 0, 1})      -- {1, 1}
-- ```
--
-- See Also:
-- [`bytes_to_bits`], [`bits_to_int`]
public function bits_to_bytes( sequence bits )
	sequence bytes
	integer r
	r = remainder( length(bits), 8 )
	if r  then
		bits &= repeat( 0, 8 - r )
	end if
	
	bytes = {}
	for i = 1 to length(bits) by 8 do
		bytes &= bits_to_int( bits[i..i+7] )
	end for
	return bytes
end function

--**
-- Takes bytes apart into bits.
--
-- Parameters:
-- - `bytes`: a sequence of numbers from 0 to 255
--
-- Returns:
-- A sequence of zeros and ones, 8 for each byte, the lowest first.
--
-- Example:
-- ```
-- ? bytes_to_bits({5})      -- {1, 0, 1, 0, 0, 0, 0, 0}
-- ```
--
-- See Also:
-- [`bits_to_bytes`], [`int_to_bits`]
public  function bytes_to_bits( sequence bytes )
	sequence bits
	bits = {}
	for i = 1 to length(bytes) do
		bits &= int_to_bits( bytes[i], 8 )
	end for
	
	return bits
end function

function convert_radix( sequence number, integer from_radix, integer to_radix )
	sequence target, base
	
	base = {1}
	target = {0}
	for i = 1 to length(number) do
		target = carry( add( base * number[i], target ), to_radix )
		base *= from_radix
		base = carry( base, to_radix )
	end for
	
	return target
end function

function half( sequence decimal )
	sequence quotient
	atom q, Q
	
	quotient = repeat( 0, length(decimal) )
	for i = 1 to length( decimal ) do
		q = decimal[i] / 2
		Q = floor( q )
		quotient[i] +=  Q
		
		if q != Q then
			if length(quotient) = i then
				quotient &= 0
			end if
			quotient[i+1] += 5
		end if
	end for
	return reverse( carry( reverse( quotient ), 10 ) )
end function

function first_non_zero( sequence s )
	for i = 1 to length(s) do
		if  s[i] then
			return i
		end if
	end for
	return 0
end function

function decimals_to_bits( sequence decimals, integer size )
	sequence sub, bits
	integer bit, assigned
	sub = {5}
	bits = repeat( 0, size )
	bit = 1
	assigned = 0

	-- Check for the simple case of zero. It must be guaranteed that no element of decimals
	-- is itself negative when this function is called and that its length is less than size+2.
	if compare(decimals, bits) > 0 then 

		while (not assigned) or (bit < find( 1, bits ) + size + 1)  do
			if compare( sub, decimals ) <= 0 then
				assigned = 1
				if length( bits ) < bit then
					bits &= repeat( 0, bit - length(bits)) 
				end if
				
				bits[bit] += 1
				decimals = borrow( add( decimals, -sub ), 10 )
			end if
			sub = half( sub )
			
			bit += 1
		end while

	end if	
	return reverse(bits)
end function

function string_to_int( sequence s )
	integer int
	int = 0
	for i = 1 to length(s) do
		int *= 10
		int += s[i] - '0'
	end for
	return int
end function

function trim_bits( sequence bits )
		while length(bits) and not bits[$] do
			bits = remove( bits, length( bits ) )
		end while
		return bits
end function

constant
	EXTENDED_SIGNIFICAND =     64,
	EXTENDED_EXPONENT    =     15,
	EXTENDED_MIN_EXP     = -16382,
	EXTENDED_EXP_BIAS    =  16383,
	EXTENDED_MAX_EXP     =  16384,
	-- not sure about this one.
	$


function nearest_atom( sequence s )
	object number = seqops:plain_number( s, '.' )
	if sequence( number ) then
		error:crash( "'%s' is not a number in scientific notation", { s } )
	end if
	return number
end function

--**
-- Gives the bytes of a number, as C has them in memory.
--
-- Parameters:
-- - `s`: the text, such as `"-1.23e4"`
-- - `fp`: `DOUBLE` for 64 bits, `EXTENDED` for 80. `NATIVE` is `EXTENDED`, or `DOUBLE` in a Neuphoria of
--   32 bits.
--
-- Returns:
-- A sequence of 8 or 10 bytes.
--
-- Errors:
-- It is an error if the text is not a number. Spaces are not allowed.
--
-- Example:
-- ```
-- ? scientific_to_float("1.5", DOUBLE)      -- {0, 0, 0, 0, 0, 0, 248, 63}
-- ```
--
-- See Also:
-- [`float64_to_atom`], [`float80_to_atom`]
public  function scientific_to_float( sequence s, floating_point fp = NATIVE )
	integer dp, e, exp
	sequence int_bits, frac_bits, mbits, ebits, sbits
	
	integer significand, exponent, min_exp, exp_bias, max_exp
	
	-- if true, this number might evaluate to zero although the user wrote a non-zero matissa
	integer almost_nothing = 0
	-- if true, the mbits has overflowed and we need to adjust exp
	integer carried = 0
	
	
	if fp = NATIVE then
		fp = NATIVE_FORMAT
	end if
	if fp = DOUBLE then
		return atom_to_float64( nearest_atom( s ) )
	end if
	nearest_atom( s ) -- an error if it is not a number
	if not find( 'e', s ) and not find( 'E', s ) then
		s &= "e0"
	end if
	significand = EXTENDED_SIGNIFICAND
	exponent    = EXTENDED_EXPONENT
	min_exp     = EXTENDED_MIN_EXP
	exp_bias    = EXTENDED_EXP_BIAS
	max_exp     = EXTENDED_MAX_EXP
	integer base10_ceiling = floor((exponent+1+max_exp) * log(2) / log(10))
	integer base10_floor   = floor((min_exp+1-significand)*log(2)/log(10))
	
	-- Determine if negative or positive
	if s[1] = '-' then
		sbits = {1}
		s = remove( s, 1 )
	else
		sbits = {0}
		if s[1] = '+' then
			s = remove( s, 1 )
		end if
	end if
	
	-- find the decimal point (if exists) and the exponent
	dp = find('.', s)
	e = find( 'e', s )
	if not e then
		e = find('E', s )
	end if
	
	-- calculate the exponent
	exp = 0
	if s[e+1] = '-' then
		exp -= string_to_int( s[e+2..$] )
	else

		if s[e+1] = '+' then
			exp += string_to_int( s[e+2..$] )
		else
			exp += string_to_int( s[e+1..$] )
		end if
	end if
	
	if dp then
		-- remove the decimal point
		s = remove( s, dp )
		e -= 1
		
		-- Adjust the exponent, because we moved the decimal point:
		exp -= e - dp
	end if
	
	-- We split the integral and fractional parts, because they have to be
	-- calculated differently.
	
	-- strip off leading zeroes on the significand
	integer zx = 1
	while zx < length(s) and s[zx] = '0' do
		zx += 1
	end while
	if length(s) then
		s = remove( s, 1, zx-1)
		e -= zx-1
	end if
	
	s = s[1..e-1] - '0'
	
	-- If LHS only consists of zeros, then return zero.
	if not find(0, s = 0) then
		return atom_to_float80(0)
	end if
	
	if exp + length(s) - 1 > base10_ceiling then
		-- make inf or -inf
		fenv:raise(fenv:FE_OVERFLOW)
		
		atom inf = PINF
		if equal( sbits, {1} ) then
			inf = MINF
		end if
		
		return atom_to_float80( inf )
		
	elsif exp + length(s) - 1 < base10_floor then
		-- make 0
		fenv:raise(FE_UNDERFLOW)
		return atom_to_float80( 0 )
	elsif exp >= 0 then
		-- We have a large exponent, so it's all integral.  Pad it to account for 
		-- the positive exponent.
		int_bits = trim_bits( bytes_to_bits( convert_radix( repeat( 0, exp ) & reverse( s ), 10, #100 ) ) )
		frac_bits = {}
	elsif -exp > length(s) then
			-- all fractional
			int_bits = {}
			frac_bits = decimals_to_bits( repeat( 0, -exp-length(s) ) & s, significand ) 
		
	else
			-- some int, some frac
			int_bits = trim_bits( bytes_to_bits( convert_radix( reverse( s[1..$+exp] ), 10, #100 ) ) )
			frac_bits =  decimals_to_bits( s[$+exp+1..$], significand )
	end if
	
	if length(int_bits) > significand then
		-- Can disregard the fractional component, because the integral 
		-- component takes up all of the precision for which we have room.
		-- EXTENDED precision floats don't have an implicit bit
		mbits = int_bits[$-significand+1..$]
		
		if int_bits[$-significand] and (mbits[1] or find(1, int_bits[1..$-significand-1])
		or find(1, frac_bits)) then
			-- The first bit that missed the precision is '1', so round up. Exactly in the
			-- middle, that is only if the last bit is '1'.
			mbits[1] += 1
			mbits = carry( mbits, 2 )
			if length(mbits) = significand+1 then
				-- this only happens if mbits is now: { 0, 0, ..., 0, 0, 1 }
				-- and is heavy one because it was    { 1, 1, ....,1, 1 }
				--    1.000000000000 (implicit 1)
				-- +  0.111111111111 (mbits before)
				--    0.000000000001 (value to round off the number)
				--    --------------
				-- + 10.000000000000 (implicit 1)
				--    0.000000000000 (new mbits)
				mbits = mbits[2..$]
				-- set carried flag so we increment exp later.
				carried = 1
			end if
		end if
		exp = length(int_bits)-1
			
	else
		if length(int_bits) then
			-- both fractional and integral
			exp = length(int_bits)-1
			
		else
			-- fractional only
			exp = - find( 1, reverse( frac_bits ) )
			if exp < min_exp then
				-- min_exp is the smallest exponent possible, so we may have to lose
				-- some precision.
				exp = min_exp
			end if
			
			if exp then
				-- Truncate it based on the exponent.\
				frac_bits = remove( frac_bits, length(frac_bits) + exp + 2, length( frac_bits ) )
			end if
			
		end if
		
		-- Now we combine the integral and fracional parts, and pad them
		-- just to make the slice easier.
		mbits = frac_bits & int_bits
		mbits = repeat( 0, significand + 1 ) & mbits
			
		integer mbits_len = length(mbits)
		if exp > min_exp then
			-- normalized
			if mbits[$-significand] then
				-- If the first bit that missed the precision is '1', then round up
				mbits[$-significand] += 1
				mbits = carry( mbits, 2 )
				if length(mbits) = mbits_len + 1 then
					carried = 1
				end if
			end if
			-- EXTENDED precision floats don't have an implicit bit
			mbits = remove( mbits, 1, length(mbits) - significand )
		else
			-- denormalized
			if mbits[$-significand] then
				-- If the first bit that missed the precision is '1', then round up
				mbits[$-significand] += 1
				mbits = carry( mbits, 2 )
				if length(mbits) = mbits_len + 1 then
					carried = 1
				end if
			end if
			mbits = remove( mbits, 1, length(mbits) - significand )
		end if
			
	end if
	
	exp += carried
	
	if exp > max_exp then
		-- we have exceeded exp's legal values for real numbers
		-- meaning that we cannot represent this number being parsed
		-- set to inf or -inf and raise an overflow floating point exception.
		-- This value is a special value for infinity.
		exp   = max_exp+1
		mbits = repeat(0, significand)
		fenv:raise(fenv:FE_OVERFLOW)
	end if

	-- Add the IEEE 784 specified exponent bias and turn it into bits
	ebits = int_to_bits( exp + exp_bias, exponent )
	
	if almost_nothing and not find(1, mbits & ebits) then
		-- the user wrote a non-zero value but in the end it is evaluated as 0.
		-- ebits is only all 0, in the subnormal or 0 cases
		-- mbits is only all 0, in the case of 0.
		-- but the case of 0 is handled about 120 lines above, so this 
		-- non-zero number when parsed turns out to be too small for EUPHORIA.
		fenv:raise(fenv:FE_UNDERFLOW)
	end if
	
	-- Combine everything and convert to bytes (float64 or float80)
	return bits_to_bytes( mbits & ebits & sbits )
end function

--**
-- Gives the number in a text.
--
-- Parameters:
-- - `s`: the text, such as `"-1.23e4"`
-- - `fp`: makes no difference
--
-- Returns:
-- An atom, the one nearest to the number in the text.
--
-- Errors:
-- It is an error if the text is not a number. Spaces are not allowed.
--
-- Example:
-- ```
-- ? scientific_to_atom("-1.23e4")      -- -12300
-- ```
--
-- See Also:
-- [`to_number`]

public  function scientific_to_atom( sequence s, floating_point fp = NATIVE )
	-- an atom is a double, so fp makes no difference: this is the one nearest to s
	fp = fp
	return nearest_atom( s )
end function
