-- g[n] = append(g[n], x), when something goes wrong: g must stay as it was. (Apart
-- from t_append_element.e, as neuc makes other code for a program with a try.)
include std/unittest.e

-- an error leaves everything as it was
function fails()
	throw("no")
	return 1
end function
procedure errors()
	sequence h = {{1}, {{2}}, 3}
	integer caught = 0, k = 9
	for i = 1 to 3 do
		try h[1] = append(h[1], fails()) catch e caught += 1 end try
		try h[k] = append(h[k], 1) catch e caught += 1 end try
		try h[k] = append(h[1], 1) catch e caught += 1 end try
		try h[k] &= {1} catch e caught += 1 end try
		try h[2][k] = append(h[2][1], 1) catch e caught += 1 end try
		try h[2][k] &= 1 catch e caught += 1 end try
		try h[3] = append(h[3], 1) catch e caught += 1 end try
	end for
	test_equal("errors", 21, caught)
	test_equal("errors: the list", {{1}, {{2}}, 3}, h)
	h[1] = append(h[1], 4)
	h[2][1] = append(h[2][1], 5)
	test_equal("after the errors", {{1, 4}, {{2, 5}}, 3}, h)
end procedure
errors()

-- a function that changes the element while it waits
sequence g = {{1}, 2}
function change()
	g[1] = append(g[1], 50)
	return 4
end function
procedure changing()
	try
		g[1] = append(g[1], change())
		test_equal("x adds to the element", {{1, 4}, 2}, g)
		sequence x = g[1] & change() & fails()
	catch e
		test_equal("error after a change", {{1, 4, 50}, 2}, g)
	end try
end procedure
changing()

test_report()
