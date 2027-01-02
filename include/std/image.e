--****
-- # Bitmap pictures
--
-- Reads and writes `.bmp` files without compression. For
-- other pictures, such as `.png` and `.jpg`, use [raylib](../guides/c-libraries.md).
--
-- In your program, a picture is `{colors, rows}`:
--
-- - `colors` is a list of `{red, green, blue}`, each from 0 to 255.
-- - `rows` has the rows of the picture, from the top. A row has a number for each point, which says
--   which color it has. **These numbers start at 0**: 0 is the first color.
--
-- ```
-- include std/image.e
--
-- constant COLORS = {{255, 255, 255}, {200, 0, 0}}
-- constant ROWS = {
--     {0, 1, 0},
--     {1, 1, 1},
--     {0, 1, 0}
-- }
-- if save_bitmap({COLORS, ROWS}, "cross.bmp") != BMP_SUCCESS then
--     puts(2, "The picture cannot be saved\n")
-- end if
-- ? read_bitmap("cross.bmp")
-- -- {{{255,255,255},{200,0,0}},{{0,1,0},{1,1,1},{0,1,0}}}
-- ```
namespace image

include std/convert.e
include std/data.e
include std/io.e
include std/sequence.e
include std/written.e

public include std/graphcst.e

constant BMPFILEHDRSIZE = 14
constant OLDHDRSIZE = 12, NEWHDRSIZE = 40, MOSTHDRSIZE = 124
constant EOF = -1

integer fn, error_code

--**
-- Tells whether a value is a place in a picture: `{x, y}`, two integers that are not below 0.

public type graphics_point(object p)
	if atom(p) then
		return 0
	end if
	if length(p) != 2 then
		return 0
	end if
	
	if not integer(p[1]) or p[1] < 0 then
		return 0
	end if
	
	if not integer(p[2]) or p[2] < 0 then
		return 0
	end if
	
	return 1
end type

function get_word()
-- read 2 bytes
	integer lower, upper
	
	lower = getc(fn)
	upper = getc(fn)
	if upper = EOF then
		error_code = BMP_UNEXPECTED_EOF
	end if
	return upper * 256 + lower
end function

function get_dword()
-- read 4 bytes
	integer lower, upper
	
	lower = get_word()
	upper = get_word()
	return upper * 65536 + lower
end function

function get_c_block(atom num_bytes)
-- read num_bytes bytes, if the file has them
	atom here = io:where(fn)

	if io:seek(fn, -1) or io:where(fn) - here < num_bytes or io:seek(fn, here) then
		error_code = BMP_UNEXPECTED_EOF
		return {}
	end if
	return io:get_bytes(fn, num_bytes)
end function

function get_rgb(integer set_size)
-- get red, green, blue palette values
	integer red, green, blue
	
	blue = getc(fn)
	green = getc(fn)
	red = getc(fn)
	if set_size = 4 then
		if getc(fn) then
		end if
	end if
	return {red, green, blue}
end function

function get_rgb_block(integer num_dwords, integer set_size)
-- reads palette 
	sequence s

	s = {}
	for i = 1 to num_dwords do
		s = append(s, get_rgb(set_size))
	end for
	if s[$][3] = EOF then
		error_code = BMP_UNEXPECTED_EOF
	end if
	return s
end function

function row_bytes(atom BitCount, atom Width)
-- number of bytes per row of pixel data
	return floor(((BitCount * Width) + 31) / 32) * 4
end function

function unpack(sequence image, integer BitCount, integer Width, integer Height)
-- unpack the 1-d byte sequence into a 2-d sequence of pixels
	sequence pic_2d, row, bits
	integer bytes, next_byte, byte
	
	pic_2d = {}
	bytes = row_bytes(BitCount, Width)
	next_byte = 1
	for i = 1 to Height do
		row = {}
		if BitCount = 1 then
			for j = 1 to bytes do
				byte = image[next_byte]
				next_byte += 1
				bits = repeat(0, 8)
				for k = 8 to 1 by -1 do
					bits[k] = and_bits(byte, 1)
					byte = floor(byte/2)
				end for
				row &= bits
			end for
		elsif BitCount = 2 then
			for j = 1 to bytes do
				byte = image[next_byte]
				next_byte += 1
				bits = repeat(0, 4)
				for k = 4 to 1 by -1 do
					bits[k] = and_bits(byte, 3)
					byte = floor(byte/4)
				end for
				row &= bits
			end for
		elsif BitCount = 4 then
			for j = 1 to bytes do
				byte = image[next_byte]
				row = append(row, floor(byte/16))
				row = append(row, and_bits(byte, 15))
				next_byte += 1
			end for
		elsif BitCount = 8 then
			row = image[next_byte..next_byte+bytes-1]
			next_byte += bytes
		else
			error_code = BMP_UNSUPPORTED_FORMAT
			exit
		end if
		pic_2d = prepend(pic_2d, row[1..Width])
	end for
	return pic_2d
end function

-- Points that each have a color of their own, as blue, green, red. The result is the list of colors, and
-- rows with their numbers in it.
function unpack_colors(sequence image, integer BitCount, integer Width, integer Height)
	sequence colors = {}, rows = repeat(0, Height)
	map numbers = {=>}
	integer size = BitCount / 8, bytes = row_bytes(BitCount, Width)
	integer last = -1, number = 0
	for i = 1 to Height do
		sequence row = repeat(0, Width)
		integer at = (i - 1) * bytes + 1
		for j = 1 to Width do
			integer color = image[at] + image[at + 1] * #100 + image[at + 2] * #10000
			if color != last then
				if data:has(numbers, color) then
					number = numbers[color]
				else
					number = length(colors)
					numbers[color] = number
					colors = append(colors, {image[at + 2], image[at + 1], image[at]})
				end if
				last = color
			end if
			row[j] = number
			at += size
		end for
		rows[Height + 1 - i] = row
	end for
	return {colors, rows}
end function

--****
-- ## Files

--**
-- Reads a picture from a `.bmp` file.
--
-- Parameters:
-- - `file_name`: the name of the file
--
-- Returns:
-- A **sequence**, `{colors, rows}`, or an integer that says what is wrong:
--
-- | Value | Meaning |
-- | --- | --- |
-- | `BMP_OPEN_FAILED` | the file cannot be opened |
-- | `BMP_UNEXPECTED_EOF` | the end of the file is missing |
-- | `BMP_UNSUPPORTED_FORMAT` | it is not a bitmap, or one that this routine cannot read, such as a compressed one |
--
-- Comments:
-- Most programs save a `.bmp` with 24 bits for a point, and no list of colors. Then `colors` has the colors
-- that are in the picture, each once, and there can be more than 256.
--
-- Example:
-- ```
-- object picture = read_bitmap("cross.bmp")
-- if atom(picture) then
--     printf(2, "The picture cannot be read: error %d\n", picture)
-- else
--     printf(1, "%d by %d points\n", {length(picture[2][1]), length(picture[2])})
-- end if
-- ```
--
-- See Also:
-- [`save_bitmap`]

public function read_bitmap(sequence file_name)
	integer Planes, BitCount
	atom Width, Height, Compression, OffBits, SizeHeader, 
		 NumColors, ColorSize
	sequence Palette, Bits, two_d_bits

	error_code = 0
	fn = open(file_name, "rb")
	if fn = -1 then
		return BMP_OPEN_FAILED
	end if
	
	get_word() -- Size
	get_dword() -- Type
	get_word() -- X Hotspot
	get_word() -- Y Hotspot
	OffBits = get_dword()
	SizeHeader = get_dword()

	if SizeHeader >= NEWHDRSIZE and SizeHeader <= MOSTHDRSIZE then
		Width = get_dword()
		Height = get_dword()
		Planes = get_word()
		BitCount = get_word()
		Compression = get_dword()
		if Compression != 0 then
			close(fn)
			return BMP_UNSUPPORTED_FORMAT
		end if
		get_dword() -- Size of Image
		get_dword() -- X Pels/Meter
		get_dword() -- Y Pels/Meter
		get_dword() -- Color Used
		get_dword() -- Color Important
		for i = NEWHDRSIZE + 1 to SizeHeader do
			getc(fn) -- what newer headers have more
		end for
		ColorSize = 4
	elsif SizeHeader = OLDHDRSIZE then
		Width = get_word()
		Height = get_word()
		Planes = get_word()
		BitCount = get_word()
		ColorSize = 3
	else
		close(fn)
		return BMP_UNSUPPORTED_FORMAT
	end if
	-- a Height of 2^31 or more is a negative one: the first row is at the top
	integer from_top = Height >= #80000000
	if from_top then
		Height = #100000000 - Height
	end if
	if Planes != 1 or Height <= 0 or Width <= 0 or Width >= #80000000
			or not find(BitCount, {1, 2, 4, 8, 24, 32}) then
		close(fn)
		return BMP_UNSUPPORTED_FORMAT
	end if
	if BitCount <= 8 then
		NumColors = floor((OffBits - SizeHeader - BMPFILEHDRSIZE) / ColorSize)
		if NumColors < 2 or NumColors > 256 then
			close(fn)
			return BMP_UNSUPPORTED_FORMAT
		end if
		Palette = get_rgb_block(NumColors, ColorSize)
	elsif io:seek(fn, OffBits) then
		close(fn)
		return BMP_UNEXPECTED_EOF
	end if
	Bits = get_c_block(row_bytes(BitCount, Width) * Height)
	close(fn)
	if error_code then
		return error_code
	end if
	if BitCount <= 8 then
		two_d_bits = unpack(Bits, BitCount, Width, Height)
	else
		{Palette, two_d_bits} = unpack_colors(Bits, BitCount, Width, Height)
	end if
	if from_top then
		two_d_bits = reverse(two_d_bits)
	end if
	return {Palette, two_d_bits}
end function

-- type graphics_point(sequence p)
-- 	return length(p) = 2 and p[1] >= 0 and p[2] >= 0
-- end type
-- 
type text_point(sequence p)
	return length(p) = 2 and p[1] >= 1 and p[2] >= 1 
		   and p[1] <= 200 and p[2] <= 500 -- rough sanity check
end type

type positive_atom(atom x)
	return x >= 1
end type

integer numXPixels, numYPixels, bitCount, numRowBytes

type region(object r)
	-- a region on the screen
	if atom(r) then
		return r = 0
	else
		return length(r) = 2 and graphics_point(r[1]) and
								 graphics_point(r[2])
	end if
end type

type two_seq(sequence s)
	-- a two element sequence, both elements are sequences
	return length(s) = 2 and sequence(s[1]) and sequence(s[2])
end type

-- are all n of them integers from 0 to most?
function are_numbers(object s, integer n, integer most)
	if atom(s) or length(s) != n then
		return 0
	end if
	for i = 1 to n do
		if not integer(s[i]) or s[i] < 0 or s[i] > most then
			return 0
		end if
	end for
	return 1
end function

function is_picture(sequence color, sequence image)
	if length(color) = 0 or length(image) = 0 or atom(image[1])
			or length(image[1]) = 0 then
		return 0
	end if
	for i = 1 to length(color) do
		if not are_numbers(color[i], 3, 255) then
			return 0
		end if
	end for
	for i = 1 to length(image) do
		if not are_numbers(image[i], length(image[1]), length(color) - 1) then
			return 0
		end if
	end for
	return 1
end function

procedure putBmpFileHeader(integer numColors)
	integer offBytes
	
	-- calculate bitCount, ie, color bits per pixel, (1, 2, 4, 8, or error) 
	if numColors > 256 then
		bitCount = 24           -- each pixel has its color
		numColors = 0
	elsif numColors = 256 then
		bitCount = 8            -- 8 bits per pixel
	elsif numColors = 16 then
		bitCount = 4            -- 4 bits per pixel
	elsif numColors = 4 then
		bitCount = 2            -- 2 bits per pixel 
	elsif numColors = 2 then
		bitCount = 1            -- 1 bit per pixel
	else 
		error_code = BMP_INVALID_MODE
		return
	end if

	puts(fn, "BM")  -- file-type field in the file header
	offBytes = 4 * numColors + BMPFILEHDRSIZE + NEWHDRSIZE
	numRowBytes = row_bytes(bitCount, numXPixels)
	-- put total size of the file
	puts(fn, int_to_bytes(offBytes + numRowBytes * numYPixels))
 
	puts(fn, {0, 0, 0, 0})              -- reserved fields, must be 0
	puts(fn, int_to_bytes(offBytes))    -- offBytes is the offset to the start
										--   of the bitmap information
	puts(fn, int_to_bytes(NEWHDRSIZE))  -- size of the secondary header
	puts(fn, int_to_bytes(numXPixels))  -- width of the bitmap in pixels
	puts(fn, int_to_bytes(numYPixels))  -- height of the bitmap in pixels
	
	puts(fn, {1, 0})                    -- planes, must be a word of value 1
	
	puts(fn, {bitCount, 0})     -- bitCount
	
	puts(fn, {0, 0, 0, 0})      -- compression scheme
	puts(fn, {0, 0, 0, 0})      -- size image, not required
	puts(fn, {0, 0, 0, 0})      -- XPelsPerMeter, not required 
	puts(fn, {0, 0, 0, 0})      -- YPelsPerMeter, not required
	puts(fn, int_to_bytes(numColors))   -- num colors used in the image
	puts(fn, int_to_bytes(numColors))   -- num important colors in the image
end procedure

procedure putOneRowImage(sequence x, integer numPixelsPerByte, integer shift)
-- write out one row of image data
	integer  j, byte, numBytesFilled
		
	x &= repeat(0, 7)   -- 7 zeros is safe enough
		
	numBytesFilled = 0
	j = 1
	while j <= numXPixels do
		byte = x[j]
		for k = 1 to numPixelsPerByte - 1 do
			byte = byte * shift + x[j + k]
		end for
	
		puts(fn, byte)
		numBytesFilled += 1
		j += numPixelsPerByte
	end while
	
	for m = 1 to numRowBytes - numBytesFilled do
		puts(fn, 0)
	end for
end procedure

procedure putColorTable(integer numColors, sequence pal)
-- Write color table information to the .BMP file. 
-- palette data is given as a sequence {{r,g,b},..,{r,g,b}}, where each
-- r, g, or b value is 0 to 255. 

	for i = 1 to numColors do
		puts(fn, pal[i][3])     -- blue first in .BMP file
		puts(fn, pal[i][2])     -- green second
		puts(fn, pal[i][1])     -- red third
		puts(fn, 0)             -- reserved, must be 0
	end for
end procedure

procedure putColors(sequence image, sequence colors)
-- Write an image with more than 256 colors: three bytes for each pixel.
	sequence codes = repeat(0, length(colors))
	for i = 1 to length(colors) do
		codes[i] = reverse(colors[i]) -- blue first
	end for
	sequence filling = repeat(0, numRowBytes - 3 * numXPixels)
	for i = numYPixels to 1 by -1 do
		for j = 1 to numXPixels do
			puts(fn, codes[image[i][j] + 1])
		end for
		puts(fn, filling)
	end for
end procedure

procedure putImage1(sequence image)
-- Write image data packed according to the bitCount information, in the order
-- last row ... first row. Data for each row is padded to a 4-byte boundary.
-- Image data is given as a 2-d sequence in the order first row... last row.
	object   x
	integer  numPixelsPerByte, shift

	numPixelsPerByte = 8 / bitCount
	shift = power(2, bitCount)
	for i = numYPixels to 1 by -1 do
		x = image[i]
		if atom(x) then
			error_code = BMP_INVALID_MODE
			return
		elsif length(x) != numXPixels then
			error_code = BMP_INVALID_MODE
			return
		end if
		putOneRowImage(x, numPixelsPerByte, shift) 
	end for
end procedure

--**
-- Writes a picture to a `.bmp` file. If there is such a file, it is replaced.
--
-- Parameters:
-- - `palette_n_image`: `{colors, rows}`. All rows have the same length. If there are not 2, 4, 16
--   or 256 colors, or more, black ones are added in the file.
-- - `file_name`: the name of the file
--
-- Returns:
-- An **integer**:
--
-- | Value | Meaning |
-- | --- | --- |
-- | `BMP_SUCCESS` | the picture is saved |
-- | `BMP_OPEN_FAILED` | the file cannot be made |
-- | `BMP_INVALID_MODE` | this is not such a picture. The file is left as it was. |
-- | `BMP_WRITE_FAILED` | not all could be written: the disk is full, for example |
--
-- Comments:
-- `BMP_SUCCESS` is 1, and not 0. Some programs cannot read a `.bmp` with 4 colors.
--
-- See Also:
-- [`read_bitmap`]

public function save_bitmap(two_seq palette_n_image, sequence file_name)
	sequence color, image
	integer numColors

	color = palette_n_image[1]
	image = palette_n_image[2]
	if not is_picture(color, image) then
		return BMP_INVALID_MODE -- and a file that is there stays
	end if

	error_code = BMP_SUCCESS
	fn = open(file_name, "wb")
	if fn = -1 then
		return BMP_OPEN_FAILED
	end if

	numYPixels = length(image)
	numXPixels = length(image[1])
	-- a file has room for 2, 4, 16 or 256 colors, or a color for each point
	for size in {2, 4, 16, 256} do
		if length(color) <= size then
			color &= repeat({0, 0, 0}, size - length(color))
			exit
		end if
	end for
	numColors = length(color)

	integer ok = written(fn) -- a failure to write is no error now
	putBmpFileHeader(numColors)

	if error_code = BMP_SUCCESS then
		if numColors > 256 then
			putColors(image, color)
		else
			putColorTable(numColors, color)
			putImage1(image)
		end if
	end if
	if written(fn) != 1 then
		error_code = BMP_WRITE_FAILED
	end if
	close(fn)
	return error_code
end function

