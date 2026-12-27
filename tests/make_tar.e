-- Makes archives for t_archive.e and t_neupkg.e, also ones that no good program makes
include std/archive.e
include std/convert.e
include std/math.e

public constant END_OF_TAR = repeat(0, 1024)

function octal(integer n, integer size)
	return sprintf("%0" & sprintf("%d", size) & "o", n)
end function

public function tar_entry(sequence name, sequence data = "", integer kind = '0', sequence target = "", integer mode = 0t644)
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

-- A .gz file, not compressed: that is one of the forms the format has
public function make_gzip(sequence bytes)
	sequence result = {#1F, #8B, 8, 0, 0, 0, 0, 0, 0, 255}
	integer from = 1
	while 1 do
		integer last = min({from + 65534, length(bytes)}), size = last - from + 1
		result &= {last = length(bytes), remainder(size, 256), floor(size / 256),
			255 - remainder(size, 256), 255 - floor(size / 256)} & bytes[from..last]
		if last = length(bytes) then
			exit
		end if
		from = last + 1
	end while
	return result & int_to_bytes(crc32(bytes)) & int_to_bytes(length(bytes))
end function
