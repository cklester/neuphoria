-- (c) Copyright - See License.txt
--
-- For the library: did everything that was written to a file get there?
--
-- A write that fails is an error, which a program can catch. The library files that most
-- programs include have no try in them, as one try makes a translated program slower. They
-- ask here instead.

namespace written

constant M_WRITTEN = 131

-- Writes what still waits in memory. From then on, a write to this file that fails is no
-- error: call this again before you close it. The result is 1 if all is well, 0 if something
-- could not be written, and -1 if that was reported by an error already.
export function written(integer fn)
	return machine_func(M_WRITTEN, fn)
end function
