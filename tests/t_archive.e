-- std/archive.e, and the SHA-256 of std/hash.e

include std/archive.e
include std/base64.e
include std/filesys.e
include std/hash.e
include std/io.e
include std/math.e
include std/unicode.e
include std/unittest.e

--
-- Checksums
--

test_equal("sha256 of nothing", "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", sha256(""))
test_equal("sha256 abc", "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", sha256("abc"))
test_equal("sha256, two blocks", "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1",
	sha256("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"))
test_equal("sha256, a million", "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0",
	sha256(repeat('a', 1000000)))
test_equal("sha256 of a list and of text", sha256("abc"), sha256({97, 98.5 - 0.5, 99}))
test_equal("hash() with SHA256", {#BA7816BF, #8F01CFEA, #414140DE, #5DAE2223, #B00361A3, #96177A9C, #B410FF61, #F20015AD},
	hash("abc", SHA256))
-- around the end of a block, where the length just fits or does not
test_equal("sha256, 55", "9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318", sha256(repeat('a', 55)))
test_equal("sha256, 56", "b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a", sha256(repeat('a', 56)))
test_equal("sha256, 64", "ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb", sha256(repeat('a', 64)))
test_equal("crc32", #CBF43926, crc32("123456789"))
test_equal("crc32 of nothing", 0, crc32(""))

procedure not_bytes(sequence name, object x)
	integer caught = 0
	try
		object ignored = hash(x, SHA256)
	catch e
		caught = 1
	end try
	test_equal("sha256 of " & name, 1, caught)
end procedure
not_bytes("an atom", 5)
not_bytes("other text", "中")
not_bytes("a fraction", {1.5})
not_bytes("a list in a list", {{1}})

--
-- Archives that other programs made (Python's zipfile and tarfile)
--

function unbase(sequence s)
	return base64:decode(s)
end function

constant
	ZIP = unbase("UEsDBBQAAAAAAAAAIVwAAAAAAAAAAAAAAAACAAAAYS9QSwMEFAAAAAgAAAAhXL38h5oiAAAAuAsAAAoAAABhL2xv" &
		"bmcudHh07cZJAQAgCACwSngg2r+YNXhsr8WYa+ep+8LMzMzMzJruA1BLAwQUAAAICAAAACFcRKdYMRAAAAANAAAA" &
		"CwAAAGEvw6l0w6kudHh0O7yy5PBKhSc71j6b1s4FAFBLAQIUAxQAAAAAAAAAIVwAAAAAAAAAAAAAAAACAAAAAAAA" &
		"AAAAAADtQQAAAABhL1BLAQIUAxQAAAAIAAAAIVy9/IeaIgAAALgLAAAKAAAAAAAAAAAAAADtgSAAAABhL2xvbmcu" &
		"dHh0UEsBAhQDFAAACAgAAAAhXESnWDEQAAAADQAAAAsAAAAAAAAAAAAAAO2BagAAAGEvw6l0w6kudHh0UEsFBgAA" &
		"AAADAAMAoQAAAKMAAAAJAGEgY29tbWVudA=="),
	PAX = unbase("H4sIAAAAAAAC/+3WPU7DMBjGcc+cwog9fl9/1GWo6MjIFdw2NEjkQ4kr5VLdORAHgYihalHFFAc1z29JlCVD9M/j" &
		"TGVq/RL65zzs8laMgn5cuxIZe7ofnjOxZyH3IoFDF0P7/XoxT3opt3VZ5lVcEWtj3cIvH8Nmu8tf7wTcvOwf9K/Z" &
		"X/av2QnZo//RsTWyCbFYxbpR/UTUe13ts9hH/HJSS/HZh6i9c9f3n/m8f+PYWiEJ/Y9uKE9WocyRAvZ/qvO/tr/3" &
		"n7H/Sc7/dJr/z48jRniG+/80fPUR3/H3/tN5/+TtgrD/KTShx/zPvP/2UGVdMWX/+rJ/Twb9p/BwrzZvleoKrD4A" &
		"AAAAAAAAwE36AmF2EDkAKAAA"),
	GNU = unbase("H4sIAAAAAAAC/+3TQQqDMBBA0TlKTpAMSWy2HiCX6EpEiKWNYG9filDowqVF7X+bGWY7fOusa/NYutyXQbahi7Wp" &
		"PqTPvtxTapKYLD8wPer1boz8qTre3HOXbJ2r4AT/f0d9iXG1f9Xw3X9ofPRilP4315WJCAAAAAAAAAAAAAAAAA7s" &
		"BcAmhKcAKAAA"),
	TWO = unbase("H4sIAAAAAAAC/8vPS1UAAElhrCMEAAAAH4sIAAAAAAAC/yspzwcAZorKEQMAAAA=")

sequence digits = ""
for i = 1 to 300 do
	digits &= "0123456789"
end for

test_equal("zip", {
		{"a/", ENTRY_FOLDER, "", 0t755},
		{"a/long.txt", ENTRY_FILE, digits, 0t755},
		{"a/été.txt", ENTRY_FILE, utf8_encode("été 中文\n"), 0t755}
	}, read_archive(ZIP))
test_equal("tar.gz with pax names", {
		{"top/" & repeat('x', 120) & "/long.txt", ENTRY_FILE, "long name", 0t755},
		{"top/中.txt", ENTRY_FILE, "pax name", 0t755},
		{"top/run.sh", ENTRY_FILE, "#!/bin/sh\n", 0t755}
	}, read_archive(PAX))
test_equal("tar.gz with GNU names", {{"top/" & repeat('y', 150) & ".txt", ENTRY_FILE, "gnu", 0t644}}, read_archive(GNU))
test_equal("tar", read_archive(PAX), read_archive(gunzip(PAX)))
test_equal("two parts in a gz", "one two", gunzip(TWO))
test_equal("zeros at the end of a gz", "one two", gunzip(TWO & repeat(0, 20)))

--
-- Archives that are damaged, or too large
--

function code(object x)
	if archive_is_error(x) then
		return x[1]
	end if
	return x
end function

test_equal("not an archive", ARCHIVE_ERR_FORMAT, code(read_archive("hello")))
test_equal("nothing", ARCHIVE_ERR_FORMAT, code(read_archive("")))
test_equal("not an archive, longer", 1, archive_is_error(read_archive(repeat('x', 2000))))
test_equal("not a gz", ARCHIVE_ERR_FORMAT, code(gunzip("hello")))
test_equal("junk after a gz", ARCHIVE_ERR_DAMAGED, code(gunzip(TWO & "junk")))
test_equal("too much in a zip", ARCHIVE_ERR_SIZE, code(read_archive(ZIP, 3000)))
test_equal("too much in a gz", ARCHIVE_ERR_SIZE, code(gunzip(TWO, 6)))
test_equal("just enough", "one two", gunzip(TWO, 7))

-- Whatever is cut off or changed, it must be an error value or an answer, and never a
-- crash
procedure damage(sequence name, sequence whole)
	integer good = 0, step = floor(length(whole) / 150) + 1
	for i = 1 to length(whole) - 1 by step do
		if archive_is_error(read_archive(whole[1..i])) then
			good += 1
		end if
	end for
	test_equal(name & " cut off", floor((length(whole) - 2) / step) + 1, good)
	sequence before = read_archive(whole)
	integer unseen = 0
	for i = 1 to length(whole) by step do
		sequence changed = whole
		changed[i] = xor_bits(changed[i], 1 + remainder(i, 255))
		object now = read_archive(changed)
		if not archive_is_error(now) then
			-- a name, permission or date can change, but no data
			for n, e in now do
				if n <= length(before) and e[ENTRY_KIND] = ENTRY_FILE and before[n][ENTRY_KIND] = ENTRY_FILE
						and not equal(e[ENTRY_DATA], before[n][ENTRY_DATA]) then
					unseen += 1
				end if
			end for
		end if
	end for
	test_equal(name & " changed", 0, unseen)
end procedure
damage("zip", ZIP)
damage("pax", PAX)
damage("gnu", GNU)

--
-- Archives made here, to do harm
--

function octal(integer n, integer size)
	return sprintf("%0" & sprintf("%d", size) & "o", n)
end function

function tar_entry(sequence name, sequence data = "", integer kind = '0', sequence target = "", integer mode = 0t644)
	sequence head = repeat(0, 512)
	head[1..length(name)] = name
	head[101..107] = octal(mode, 7)
	head[125..135] = octal(length(data), 11)
	head[149..156] = "        "
	head[157] = kind
	head[158..157+length(target)] = target
	head[258..262] = "ustar"
	head[264..265] = "00"
	head[149..154] = octal(sum(head), 6)
	head[155] = 0
	return head & data & repeat(0, remainder(512 - remainder(length(data), 512), 512))
end function

constant END_OF_TAR = repeat(0, 1024), work = current_dir() & SLASH & "archive_test_dir"

if file_exists(work) then
	remove_directory(work, 1)
end if
create_directory(work)

function unpack(sequence bytes, integer skip = 0, sequence folder = "out")
	write_file(work & SLASH & "a.bin", bytes, BINARY_MODE)
	return unpack_archive(work & SLASH & "a.bin", work & SLASH & folder, skip)
end function

test_equal("what the helper makes", {{"a.txt", ENTRY_FILE, "hi", 0t644}, {"b", ENTRY_LINK, "a.txt", 0t644}},
	read_archive(tar_entry("a.txt", "hi") & tar_entry("b", "", '2', "a.txt") & END_OF_TAR))

for name in {"../evil.txt", "a/../../evil.txt", "/evil.txt", "C:/evil.txt", "a\\b.txt", "nul", "a/con.txt",
		"a:b", "a.", "a ", "a//b", "com1", "a\nb"} do
	test_equal("not safe: " & name, 0, is_safe_name(name))
	test_equal("not unpacked: " & name, ARCHIVE_ERR_UNSAFE,
		code(unpack(tar_entry("first.txt", "1") & tar_entry(name, "x") & END_OF_TAR)))
end for
test_equal("a link", ARCHIVE_ERR_UNSAFE, code(unpack(tar_entry("l", "", '2', "/etc") & END_OF_TAR)))
test_equal("a hard link", ARCHIVE_ERR_UNSAFE, code(unpack(tar_entry("l", "", '1', "x") & END_OF_TAR)))
test_equal("a device", ARCHIVE_ERR_UNSAFE, code(unpack(tar_entry("d", "", '3') & END_OF_TAR)))
test_equal("and nothing was written", 0, file_exists(work & SLASH & "out"))
for name in {"a.txt", "a/b", "a/", ".gitignore", "console.e", "été/中.txt", "com10", "a b"} do
	test_equal("safe: " & name, 1, is_safe_name(name))
end for

--
-- Unpacking
--

test_equal("unpack a zip", 2, unpack(ZIP))
test_equal("its data", digits, read_file(work & SLASH & "out" & SLASH & "a" & SLASH & "long.txt", BINARY_MODE))
test_equal("its text", "été 中文\n", read_file(work & SLASH & "out" & SLASH & "a" & SLASH & "été.txt", TEXT_MODE))
test_equal("again, over it", 2, unpack(ZIP))
test_equal("without the first folder", 2, unpack(PAX[1..$], 1, "skipped") - 1)
test_equal("its name", "pax name", read_file(work & SLASH & "skipped" & SLASH & "中.txt", BINARY_MODE))
ifdef UNIX then
	test_equal("a program can run", 0, system_exec(`"` & work & `/skipped/run.sh"`, 2))
end ifdef
test_equal("a file named ./", 1, unpack(tar_entry("./", "", '5') & tar_entry("./b.txt", "b") & END_OF_TAR, 0, "dot"))
test_equal("no such file", ARCHIVE_ERR_FILE, code(unpack_archive(work & SLASH & "none.zip", work)))
test_equal("sha256_file", sha256(TWO), file_sum(TWO))
test_equal("sha256_file of nothing", -1, sha256_file(work & SLASH & "none"))

function file_sum(sequence bytes)
	write_file(work & SLASH & "b.bin", bytes, BINARY_MODE)
	return sha256_file(work & SLASH & "b.bin")
end function

remove_directory(work, 1)

test_report()
