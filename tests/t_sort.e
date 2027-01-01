include std/sort.e
include std/unittest.e
include std/wildcard.e

-----  sort() ------
test_equal("sort() empty sequence",         
                    {}, 
                    sort({})
           )
test_equal("sort() one item sequence",
                    {9}, 
                    sort({9})
          )
test_equal("sort() integer sorted ",
                    {1,2,3}, 
                    sort({1,2,3})
          )
test_equal("sort() integer rev sorted ",
                    {1,2,3}, 
                    sort({3,2,1})
           )
test_equal("sort() integer dups ",
                    {1,1,2,2,3},
                    sort({1,2,3,2,1})
           )
test_equal("sort() integer sequence",
                    {1,2,3},
                    sort({3,1,2})
           )
test_equal("sort() float sequence",
                    {5.1, 5.2, 6.5},
                    sort({5.1, 6.5, 5.2})
          )
test_equal("sort() string", 
                    "ABa", 
                    sort("BaA")
          )
test_equal("sort() mixed", 
                    {2.477, 3,  "", {-5}, {1,{2,3}, 4.5}, "ABa"}, 
                    sort({"ABa",3, "", 2.477, {-5}, {1,{2,3},4.5}})
          )

-----  custom_sort() ------
function rs(object a, object b) -- reverse sort
    return -(compare(a, b))
end function

test_equal("custom_sort() empty sequence",         
                    {}, 
                    custom_sort( routine_id("rs"), {})
           )
test_equal("custom_sort() one item sequence",
                    {9}, 
                    custom_sort( routine_id("rs"), {9})
          )
test_equal("custom_sort() integer sorted ",
                    {3,2,1}, 
                    custom_sort( routine_id("rs"), {1,2,3})
          )
test_equal("custom_sort() integer rev sorted ",
                    {3,2,1}, 
                    custom_sort( routine_id("rs"), {3,2,1})
           )
test_equal("custom_sort() integer dups ",
                    {3,2,2,1,1},
                    custom_sort( routine_id("rs"), {1,2,3,2,1})
           )
test_equal("custom_sort() integer sequence",
                    {3,2,1},
                    custom_sort( routine_id("rs"), {3,1,2})
           )
test_equal("custom_sort() float sequence",
                    {6.5, 5.2, 5.1},
                    custom_sort( routine_id("rs"), {5.1, 6.5, 5.2})
          )
test_equal("custom_sort() string", 
                    "aBA", 
                    custom_sort( routine_id("rs"), "BaA")
          )
test_equal("custom_sort() mixed", 
                    {"ABa",  {1,{2,3}, 4.5}, {-5}, "", 3, 2.477},
                    custom_sort( routine_id("rs"), {"ABa",3, "", 2.477, {-5}, {1,{2,3},4.5}})
          )

-----  sort_reverse() ------
test_equal("sort_reverse() empty sequence",         
                    {}, 
                    sort(  {}, DESCENDING)
           )
test_equal("sort_reverse() one item sequence",
                    {9}, 
                    sort(  {9}, DESCENDING)
          )
test_equal("sort_reverse() integer sorted ",
                    {3,2,1}, 
                    sort(  {1,2,3}, DESCENDING)
          )
test_equal("sort_reverse() integer rev sorted ",
                    {3,2,1}, 
                    sort(  {3,2,1}, DESCENDING)
           )
test_equal("sort_reverse() integer dups ",
                    {3,2,2,1,1},
                    sort(  {1,2,3,2,1}, DESCENDING)
           )
test_equal("sort_reverse() integer sequence",
                    {3,2,1},
                    sort(  {3,1,2}, DESCENDING)
           )
test_equal("sort_reverse() float sequence",
                    {6.5, 5.2, 5.1},
                    sort(  {5.1, 6.5, 5.2}, DESCENDING)
          )
test_equal("sort_reverse() string", 
                    "aBA", 
                    sort(  "BaA", DESCENDING)
          )
test_equal("sort_reverse() mixed", 
                    {"ABa",  {1,{2,3}, 4.5}, {-5}, "", 3, 2.477},
                    sort(  {"ABa",3, "", 2.477, {-5}, {1,{2,3},4.5}}, DESCENDING)
          )

function rsu(object a, object b, sequence c) -- asc/desc sort
    if equal(c, "rev") then
         return -(compare(a, b))
    end if
    return compare(a, b)
end function
integer rid_rsu = routine_id("rsu")
test_equal("custom_sort() empty sequence",         
                    {}, 
                    custom_sort( rid_rsu, {}, {"rev"})
           )
test_equal("custom_sort() one item sequence",
                    {9}, 
                    custom_sort( rid_rsu, {9}, {"rev"})
          )
test_equal("custom_sort() integer sorted ",
                    {3,2,1}, 
                    custom_sort( rid_rsu, {1,2,3}, {"rev"})
          )
test_equal("custom_sort() integer rev sorted ",
                    {3,2,1}, 
                    custom_sort( rid_rsu, {3,2,1}, {"rev"})
           )
test_equal("custom_sort() integer dups ",
                    {3,2,2,1,1},
                    custom_sort( rid_rsu, {1,2,3,2,1}, {"rev"})
           )
test_equal("custom_sort() integer dups asc",
                    {1,1,2,2,3},
                    custom_sort( rid_rsu, {1,2,3,2,1}, {"norm"})
           )
test_equal("custom_sort() integer sequence",
                    {3,2,1},
                    custom_sort( rid_rsu, {3,1,2}, {"rev"})
           )
test_equal("custom_sort() float sequence",
                    {6.5, 5.2, 5.1},
                    custom_sort( rid_rsu, {5.1, 6.5, 5.2}, {"rev"})
          )
test_equal("custom_sort() string", 
                    "aBA", 
                    custom_sort( rid_rsu, "BaA", {"rev"})
          )
test_equal("custom_sort() mixed", 
                    {"ABa",  {1,{2,3}, 4.5}, {-5}, "", 3, 2.477},
                    custom_sort( rid_rsu, {"ABa",3, "", 2.477, {-5}, {1,{2,3},4.5}}, {"rev"})
          )

-----  sort_columns() ------
test_equal("sort_columns() empty sequence",
                    {},
                    sort_columns({}, {})
           )
           
test_equal("sort_columns() single item sequence",
                    {{1,2,3}},
                    sort_columns({{1,2,3}}, {2,-3})
           )           
           
test_equal("sort_columns() single item sequence",
                    {{1,2,4}, {1,2,3}, {1,2,1}, {5,3,4}, {1,3,3}},
                    sort_columns({{1,2,3}, {1,2,4}, {1,2,1}, {1,3,3}, {5,3,4}}, {2,-3})
           )                      

---- merge() ----
test_equal("merge std", {0,1,2,3,4,5,6,7,8,9,10}, merge({1,3,5,7,9}, {0, 2,4,6,8,10}))
test_equal("merge custom", {10,9,8,7,6,5,4,3,2,1,0}, merge({9,7,5,3,1}, {10,8,6,4,2,0}, rid_rsu, "rev"))
           
test_equal("merge null all", {}, merge({}, {}))
test_equal("merge null one", {1,2,3}, merge({}, {1,2,3}))
test_equal("merge null two", {1,2,3}, merge({1,2,3}, {}))

test_equal("merge single one", {2}, merge({2}, {}))
test_equal("merge single two", {2}, merge({}, {2}))
test_equal("merge single both", {1,2}, merge({1}, {2}))


---- insertion_sort() ----
sequence isrt
isrt = {}
isrt = insertion_sort(isrt, 8)
isrt = insertion_sort(isrt, 3)
isrt = insertion_sort(isrt, 1)
isrt = insertion_sort(isrt, 5)
isrt = insertion_sort(isrt, 9)
isrt = insertion_sort(isrt, 4)
isrt = insertion_sort(isrt, 6)
isrt = insertion_sort(isrt, 2)
isrt = insertion_sort(isrt, 7)
test_equal("insertion_sort std", {1,2,3,4,5,6,7,8,9}, isrt)

isrt = {}
isrt = insertion_sort(isrt, 8, rid_rsu, "rev")
isrt = insertion_sort(isrt, 3, rid_rsu, "rev")
isrt = insertion_sort(isrt, 1, rid_rsu, "rev")
isrt = insertion_sort(isrt, 5, rid_rsu, "rev")
isrt = insertion_sort(isrt, 9, rid_rsu, "rev")
isrt = insertion_sort(isrt, 4, rid_rsu, "rev")
isrt = insertion_sort(isrt, 6, rid_rsu, "rev")
isrt = insertion_sort(isrt, 2, rid_rsu, "rev")
isrt = insertion_sort(isrt, 7, rid_rsu, "rev")
test_equal("insertion_sort custom", {9,8,7,6,5,4,3,2,1}, isrt)

test_equal("insertion_sort two lists", {1,2,3,4,5,6,7,8,9}, insertion_sort({9,6,3,1,7}, {2,4,5,8}))

test_equal("insertion_sort list of one", {1,2,3}, insertion_sort({3,1}, {2}))
function largest_first(object a, object b, object data)
	return compare(b, a)
end function
test_equal("insertion_sort function by name", {3,2,1}, insertion_sort({1,3,2},, largest_first))
test_equal("merge function by name", {4,3,2,1}, merge({3,1}, {4,2}, largest_first))
test_equal("sort_columns() column that no row has", {{1},{2},{3}}, sort_columns({{3},{1},{2}}, {5,1}))
test_equal("sort_columns() column that one row has not", {{1,1},{0,5},{1}}, sort_columns({{1},{0,5},{1,1}}, {2}))
test_equal("insertion_sort null all", {}, insertion_sort({}))
test_equal("insertion_sort null one", {1,2,3}, insertion_sort({}, {3,2,1}))

test_equal("insertion_sort single one", {2}, insertion_sort({2}))
test_equal("insertion_sort single two", {2}, insertion_sort({}, 2))
test_equal("insertion_sort single both", {1,2}, insertion_sort({1}, 2))

---- custom_sort() keeps the order of equal elements ----
function by_first(object a, object b)
	return compare(a[1], b[1])
end function
function backwards(object a, object b)
	return compare(b, a)
end function
for size = 0 to 70 do
	sequence unsorted = {}, expected
	for i = 1 to size do
		unsorted = append(unsorted, {remainder(i * 37, 11), i})
	end for
	expected = sort(unsorted)
	if not equal(expected, custom_sort(routine_id("by_first"), unsorted)) then
		test_fail(sprintf("custom_sort() of %d in order", size))
	end if
	if not equal(expected, sort_columns(unsorted, {1})) then
		test_fail(sprintf("sort_columns() of %d in order", size))
	end if
	if not equal(sort(unsorted, DESCENDING), custom_sort(routine_id("backwards"), unsorted)) then
		test_fail(sprintf("custom_sort() of %d backwards", size))
	end if
end for
test_equal("custom_sort() descending, equal ones in order", {{2, 1}, {2, 2}, {1, 1}, {1, 2}},
	custom_sort(routine_id("by_first"), {{1, 1}, {2, 1}, {1, 2}, {2, 2}}, {}, DESCENDING))

-- a comparison can hand something on to the next one
integer most = 0
function counting(object a, object b, integer count)
	most = count
	return {compare(a, b), count + 1}
end function
test_equal("custom_sort() with a count", {1, 2, 3, 4}, custom_sort(routine_id("counting"), {4, 2, 3, 1}, {1}))
test_true("every comparison got the count", most >= 4)

test_report()

