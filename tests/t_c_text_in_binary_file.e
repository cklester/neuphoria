-- text cannot go to a file in binary mode without being encoded
sequence name = "/dev/null"
ifdef WINDOWS then
	name = "NUL"
end ifdef
integer fn = open(name, "wb")
puts(fn, "é is one byte, ")
puts(fn, "€ is not")
