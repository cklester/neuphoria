-- a program that has a namespace of its own called neu
include std/unittest.e
include std/text.e as neu

test_equal("its own", "ABC", neu:upper("abc"))
test_true("routine_id", routine_id("neu:upper") >= 0)
test_equal("the built-in one by its other name", 3, eu:length("abc"))

test_report()
