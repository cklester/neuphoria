-- for t_sequence_of.e: records in a file of their own
namespace shapes

public record dot
	integer x = 0, y = 0
end record

public record drawing
	string title
	sequence of dot dots = {}
end record

record hidden
	integer x = 0
end record

public function all_dots(sequence of drawing list)
	sequence of dot result = {}
	for d in list do
		result &= d.dots
	end for
	return result
end function
