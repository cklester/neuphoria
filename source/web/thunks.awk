# Reads the names of raylib's routines that a program calls, and then raylib.h.
# Writes C: for each routine, one that calls it with libffi's arguments, and the
# table of linked.h. A call through these stays in WebAssembly, while libffi's
# own goes through JavaScript.
FNR == NR { wanted[$1] = 1; next }
/^RLAPI/ {
	sub(/^RLAPI[ \t]+/, ""); sub(/\);.*/, "")
	open = index($0, "(")
	args = substr($0, open + 1)
	name = head = substr($0, 1, open - 1)
	sub(/.*[ *]/, "", name)
	type = substr(head, 1, length(head) - length(name))
	gsub(/^ +| +$/, "", type)
	if (!(name in wanted))
		next
	if (args ~ /\.\.\./) { # libffi can do these
		table = table "\t{\"" name "\", (void *)" name ", 0},\n"
		next
	}
	call = ""
	n = args == "void" ? 0 : split(args, arg, /, */)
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
	table = table "\t{\"" name "\", (void *)" name ", call_" name "},\n"
}
END { printf "const struct neu_linked neu_linked_routines[] = {\n%s\t{0, 0, 0}\n};\n", table }
