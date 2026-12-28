# Reads the headers of raylib and raygui, and writes C: for each routine, one
# that calls it with libffi's arguments, and what linked.h needs to know of it.
# A call through these stays in WebAssembly, while libffi's own goes through
# JavaScript. The linker leaves out what a program does not use.
/^(RLAPI|RAYGUIAPI)[ \t]/ {
	sub(/^[A-Z]+[ \t]+/, ""); sub(/\);.*/, "")
	open = index($0, "(")
	args = substr($0, open + 1)
	name = head = substr($0, 1, open - 1)
	sub(/.*[ *]/, "", name)
	type = substr(head, 1, length(head) - length(name))
	gsub(/^ +| +$/, "", type)
	if (args ~ /\.\.\./) { # libffi can do these
		print "const struct neu_linked neu_c_" name " = {\"" name "\", (void *)" name ", 0};"
		next
	}
	call = ""
	n = args == "void" || args == "" ? 0 : split(args, arg, /, */)
	for (i = 1; i <= n; i++) {
		sub(/[A-Za-z0-9_]+$/, "", arg[i])
		call = call (i > 1 ? ", " : "") "*(" arg[i] "*)a[" i - 1 "]"
	}
	call = name "(" call ")"
	if (type ~ /^(bool|char|unsigned char|short|unsigned short|int|unsigned int)$/)
		call = "*(ffi_arg *)r = (ffi_arg)" call # libffi widens these
	else if (type != "void")
		call = "*(" type " *)r = " call
	print "static void call_" name "(void *r, void **a) { " call "; }"
	print "const struct neu_linked neu_c_" name " = {\"" name "\", (void *)" name ", call_" name "};"
}
