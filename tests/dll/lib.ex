-- Routines for a DLL or shared library, which use.ex calls.
sequence kept = {}
export function twice(sequence s)
	return {s, s & "!"}
end function
export function keep(object x)
	kept = append(kept, x)
	return length(kept)
end function
export function give_back()
	object x = kept
	kept = {}
	return x
end function
