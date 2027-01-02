-- what went wrong in calculations: std/fenv.e

include std/unittest.e
include std/fenv.e as fenv

test_equal("clear()", 0, fenv:clear(FE_ALL_EXCEPT))
-- not FE_INEXACT: what test() itself does can set that
test_equal("nothing", {}, fenv:test({FE_OVERFLOW, FE_INVALID, FE_DIVBYZERO, FE_UNDERFLOW}))
atom large = 1e200
large *= 1e200
test_equal("too large", {FE_OVERFLOW}, fenv:test({FE_OVERFLOW, FE_INVALID, FE_DIVBYZERO}))
test_not_equal("one flag", 0, fenv:test(FE_OVERFLOW))
atom nothing = large - large
test_equal("no result", {FE_INVALID}, fenv:test({FE_INVALID}))
fenv:clear(FE_OVERFLOW)
test_equal("clear() of one", {0, {FE_INVALID}}, {fenv:test(FE_OVERFLOW), fenv:test({FE_OVERFLOW, FE_INVALID})})
fenv:clear(FE_ALL_EXCEPT)
for flag in {FE_DIVBYZERO, FE_OVERFLOW, FE_INVALID, FE_UNDERFLOW} do
	fenv:clear(FE_ALL_EXCEPT)
	test_equal("raise()", 0, fenv:raise(flag))
	test_equal("raise() " & flag, {flag}, fenv:test({flag}))
end for
fenv:clear(FE_ALL_EXCEPT)
test_report()
