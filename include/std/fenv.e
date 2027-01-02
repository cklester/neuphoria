--****
-- # What went wrong in calculations
--
-- A calculation with atoms never stops the program because a number gets too large: you get infinity, or
-- something that is not a number. The processor notes such things in flags, which you can look at after
-- a long calculation.
--
-- ```
-- include std/fenv.e as fenv
--
-- fenv:clear(FE_ALL_EXCEPT)
-- atom x = 1e200
-- x *= 1e200
-- ? fenv:test({FE_OVERFLOW, FE_INVALID})      -- {111}
-- if fenv:test(FE_OVERFLOW) then
--     puts(1, "a number was too large\n")
-- end if
-- ```
--
-- A flag stays until you clear it. Other routines set flags too, so clear them just before the
-- calculation.

namespace fenv

include std/dll.e
include std/machine.e
include std/utils.e

-- true if running wine
constant wine = not equal(getenv("WINELOADERNOEXEC"),-1)
-- Where the C99 fenv functions live. On Linux libm.so is only a symlink from
-- the -dev package, so try the runtime name libm.so.6 first; Windows has them
-- in the Universal CRT (ucrtbase.dll, Windows 10 and later).
ifdef WINDOWS then
	constant libm_names = {"ucrtbase.dll", "msvcr120.dll"}
elsifdef OSX then
	constant libm_names = {"libm.dylib", "libc.dylib"}
elsedef
	constant libm_names = {"libm.so.6", "libm.so", "libm.so.5"}
end ifdef
constant libm = iff(wine, 0, open_dll(libm_names))
constant feclearexcept = iff(wine, -1, define_c_func(libm, "feclearexcept", {C_INT}, C_INT))
constant feraiseexcept = iff(wine, -1, define_c_func(libm, "feraiseexcept", {C_INT}, C_INT))
constant fetestexcept = iff(wine, -1, define_c_func(libm, "fetestexcept", {C_INT}, C_INT))
-- ucrtbase.dll does not export feraiseexcept (Microsoft ships it only in the
-- static CRT), so set the flags with fesetexceptflag there instead.
constant fesetexceptflag = iff(wine or feraiseexcept != -1, -1,
	define_c_func(libm, "fesetexceptflag", {C_POINTER, C_INT}, C_INT))

--****
-- ## Flags
--
-- Each is a letter.

public constant
	--** a result is not exact. Nearly any calculation with fractions sets this
	FE_INEXACT = 'e',
	--** a C library divided by 0. In Neuphoria itself that is an error
	FE_DIVBYZERO = 'z',
	--** a number was too close to 0, and lost digits or became 0
	FE_UNDERFLOW = 'u',
	--** a number was too large, and became infinity
	FE_OVERFLOW  = 'o',
	--** there is no result, as for infinity minus infinity
	FE_INVALID   = 'i',
	--** all of them
	FE_ALL_EXCEPT = "eiouz"

--**
-- A sequence of these letters, which can be empty.

public type fexcept_t(object s)
    if atom(s) then
    	return 0
    end if
    for i = 1 to length(s) do
    	integer ef = s[i]
    	if find(ef, "uozei") = 0 then
    		return 0
    	end if
    end for
    return 1
end type

-- The C library's FE_* bit values, which differ by platform.
ifdef WINDOWS then
	-- Microsoft's fenv.h (the x87 status-word order), on x64 and ARM64 alike
	constant
		C_FE_INEXACT   = 1,
		C_FE_UNDERFLOW = 2,
		C_FE_OVERFLOW  = 4,
		C_FE_DIVBYZERO = 8,
		C_FE_INVALID   = 16,
		C_FE_MAX       = 16
elsifdef ARM or ARM64 then
	constant
		C_FE_INVALID   = 1,
		C_FE_DIVBYZERO = 2,
		C_FE_OVERFLOW  = 4,
		C_FE_UNDERFLOW = 8,
		C_FE_INEXACT   = 16,
		C_FE_MAX       = 16
elsedef
	constant
		C_FE_INVALID   = 1,
		C_FE_DIVBYZERO = 4,
		C_FE_OVERFLOW  = 8,
		C_FE_UNDERFLOW = 16,
		C_FE_INEXACT   = 32,
		C_FE_MAX       = 32
end ifdef

sequence conv_table = repeat(0, 'z')
conv_table[FE_INEXACT] = C_FE_INEXACT
conv_table[FE_DIVBYZERO] = C_FE_DIVBYZERO
conv_table[FE_OVERFLOW] = C_FE_OVERFLOW
conv_table[FE_UNDERFLOW] = C_FE_UNDERFLOW
conv_table[FE_INVALID] = C_FE_INVALID

sequence rev = repeat(0, C_FE_MAX)
rev[C_FE_INEXACT]   = FE_INEXACT
rev[C_FE_DIVBYZERO] = FE_DIVBYZERO
rev[C_FE_OVERFLOW]  = FE_OVERFLOW
rev[C_FE_UNDERFLOW] = FE_UNDERFLOW
rev[C_FE_INVALID]   = FE_INVALID


function e_to_c(fexcept_t ee)
-- convert our sequence style flag set to
-- the C bitwise combo set.
	integer ce = 0
	for i = 1 to length(ee) do
		ce = or_bits(ce, conv_table[ee[i]])
	end for
	return ce
end function

-- convert the C bitwise combo set to
-- our sequence style flag set.
function c_to_e(integer ce)
	sequence ee = {}
	integer i = 1
	while i <= C_FE_MAX do
		if and_bits(ce, i) = i then
			ee = append(ee, rev[i])
		end if
		i *= 2
	end while
	return ee
end function

--****
-- ## Routines

--**
-- Clears flags.
--
-- Parameters:
-- - `e_p`: one flag, or a sequence of several
--
-- Returns:
-- 0, or something else if the system could not do it.
--
-- See Also:
-- [`test`], [`raise`]

public function clear(object e_p)
	fexcept_t ee
	if integer(e_p) then
		ee = {e_p}
	else
		ee = e_p
	end if
	if feclearexcept != -1 then
		return c_func(feclearexcept, {e_to_c(ee)})
	else
		return -1
	end if
end function

--**
-- Sets flags, as a calculation does. This is for a library with calculations of its own.
--
-- Parameters:
-- - `e_p`: one flag, or a sequence of several
--
-- Returns:
-- 0, or something else if the system could not do it.
--
-- See Also:
-- [`clear`], [`test`]

public function raise(object e_p)
	fexcept_t ee
	if integer(e_p) then
		ee = {e_p}
	else
		ee = e_p
	end if
	if feraiseexcept != -1 then
		return c_func(feraiseexcept, {e_to_c(ee)})
	elsif fesetexceptflag != -1 then
		-- fesetexceptflag reads the flags from memory: an fexcept_t, a 32-bit
		-- unsigned long that ucrt fills (in fegetexceptflag) with the x87
		-- flags in the low bits and the SSE flags shifted up 24 bits. Atoms
		-- are computed in SSE registers, so both copies must be set.
		integer ce = e_to_c(ee)
		atom flags = allocate(4)
		poke4(flags, ce + ce * #1000000)
		integer r = c_func(fesetexceptflag, {flags, ce})
		free(flags)
		return r
	end if
	return -1
end function


--**
-- Tells which flags are set.
--
-- Parameters:
-- - `e_p`: one flag, or a sequence of several
--
-- Returns:
-- For one flag, 0 if it is not set, or another number. For a sequence, those of them that are set.
--
-- See Also:
-- [`clear`]

public function test(object e_p)
	fexcept_t ee
	if integer(e_p) then
		ee = {e_p}
	else
		ee = e_p
	end if
	if fetestexcept = -1 then
		if sequence(e_p) then
			return {}
		end if
		return 0
	end if
	integer ce = c_func(fetestexcept, {e_to_c(ee)})
	sequence ans = c_to_e(ce)
	if integer(e_p) then
		return ce
	end if
	return ans
end function
