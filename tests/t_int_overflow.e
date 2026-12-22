-- A sum or difference of whole numbers just past the largest or smallest whole
-- number becomes a fraction. The C compiler dropped the test for this in some
-- places, and the result was a damaged value that crashed the program.
include std/unittest.e
include std/text.e

ifdef BITS64 then
	constant BIG = 0x3FFFFFFFFFFFFFFF
elsedef
	constant BIG = 1073741823
end ifdef

-- values the compiler cannot work out in advance
function v(atom x)
	return x
end function

object x
sequence s

x = v(-BIG + 1) - 12
test_equal("below the smallest", -BIG + 1 - 12.0, x)
x = v(BIG - 1) + 12
test_equal("above the largest", BIG - 1 + 12.0, x)

s = {v(-BIG + 1), 1} + {-12, 1}
test_equal("a sequence element below the smallest", -BIG + 1 - 12.0, s[1])
s = {v(BIG - 1), 1} + {12, 1}
test_equal("a sequence element above the largest", BIG - 1 + 12.0, s[1])
s = {v(-BIG + 1), 1} - {12, 1}
test_equal("a difference below the smallest", -BIG + 1 - 12.0, s[1])
s = {v(BIG - 1), 1} - {-12, 1}
test_equal("a difference above the largest", BIG - 1 + 12.0, s[1])
s = v(-BIG + 1) + {-12, 0}
test_equal("a number plus a sequence", -BIG + 1 - 12.0, s[1])
s = {v(-BIG - 1), -BIG} - 1
test_equal("the smallest minus one", -BIG - 2.0, s[1])
test_true("the next is still whole", integer(s[2]))
test_true("the result can be printed", length(sprint(s)) > 5)

test_report()
