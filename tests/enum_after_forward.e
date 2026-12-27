-- For t_enum_after_forward.e, which needs calls that are only known at the end of an
-- included file, with a default argument that is worked out
export constant D = {"a", "b"}
export function f(sequence x)
	return g(x)
end function
function g(sequence x, integer n = 1 + length("a"))
	return n
end function
