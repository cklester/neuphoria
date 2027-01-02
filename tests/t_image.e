include std/unittest.e
include std/filesys.e

include std/image.e
include std/console.e
include std/convert.e
include std/io.e

sequence palette = { {1,1,1} }
sequence image = {
	{ 1, 0, 1, 0 },
	{ 0, 1, 0, 1 }
	}

procedure test_bmp( integer i, sequence p, sequence img )
	test_equal( sprintf("save bitmap %d", i), BMP_SUCCESS, save_bitmap( { p, img }, "test.bmp" ) )
	test_true( sprintf( "read bitmap sequence %d", i ), sequence( read_bitmap("test.bmp") ) )
	delete_file( "test.bmp" )
end procedure

delete_file( "test.bmp" )
-- test the various palette sizes...
for i = 1 to 7 do
	palette &= palette + 1
	if find( length(palette), { 2, 4, 16, 256} ) then
		test_bmp( i, palette, image )
	end if
end for


test_equal( "no bmp file", BMP_OPEN_FAILED, read_bitmap("not a real file" ) )

-- a picture that cannot be saved leaves the file as it is
constant TWO = {{0, 0, 0}, {255, 255, 255}}
test_equal("save a good picture", BMP_SUCCESS, save_bitmap({TWO, image}, "test.bmp"))
for i, wrong in {{TWO, {}}, {TWO, {{}}}, {TWO, {1, 2}}, {TWO, {{1, 0}, {1}}}, {TWO, {{2, 0}}}, {TWO, {{0.5, 0}}},
		{{}, image}, {{{300, 0, 0}, {0, 0, 0}}, image}, {{1, 2}, image}} do
	test_equal(sprintf("save a wrong picture %d", i), BMP_INVALID_MODE, save_bitmap(wrong, "test.bmp"))
end for
test_equal("the good picture is still there", {TWO, image}, read_bitmap("test.bmp"))
delete_file("test.bmp")

-- doesn't truly test, but at least makes sure it's not completely broken:
sequence img = save_text_image( {1,1}, {3, 50})
display_text_image( {24,2}, img )
test_pass( "save / display text image" )


-- other numbers of colors
constant BLACK = {0, 0, 0}
test_equal("save six colors", BMP_SUCCESS, save_bitmap({TWO & TWO & {{1, 2, 3}, {4, 5, 6}}, {{5, 0}, {1, 4}}}, "test.bmp"))
test_equal("they come back with black ones", {TWO & TWO & {{1, 2, 3}, {4, 5, 6}} & repeat(BLACK, 10), {{5, 0}, {1, 4}}},
	read_bitmap("test.bmp"))

-- more than 256 colors
sequence many = {}, numbers = {}
for i = 0 to 299 do
	many = append(many, {remainder(i, 256), floor(i / 256), 7})
end for
for y = 0 to 9 do
	sequence row = {}
	for x = 0 to 29 do
		row &= y * 30 + x
	end for
	numbers = append(numbers, row)
end for
test_equal("save 300 colors", BMP_SUCCESS, save_bitmap({many, numbers}, "test.bmp"))
function shown(sequence picture)
	sequence result = {}
	for row in picture[2] do
		for number in row do
			result = append(result, picture[1][number + 1])
		end for
	end for
	return result
end function
object again = read_bitmap("test.bmp")
test_equal("300 colors come back", 300, length(again[1]))
test_equal("each point has its color", shown({many, numbers}), shown(again))

-- a file as other programs make it: 24 and 32 bits, the first row last or first, a longer header
function four(atom n)
	return int_to_bytes(n, 4)
end function
function bitmap(integer bits, atom height, integer header, sequence data)
	return "BM" & four(0) & four(0) & four(14 + header) & four(header) & four(3) & four(height) & {1, 0, bits, 0}
		& repeat(0, 24) & repeat(0, header - 40) & data
end function
constant RED = {255, 0, 0}, GREEN = {0, 255, 0}, BLUE = {0, 0, 255}
sequence low = {0,0,255, 0,255,0, 0,0,255, 9,9,9}, high = {255,0,0, 255,0,0, 0,255,0, 9,9,9}
write_file("test.bmp", bitmap(24, 2, 40, low & high), BINARY_MODE)
test_equal("24 bits", {BLUE, BLUE, GREEN, RED, GREEN, RED}, shown(read_bitmap("test.bmp")))
write_file("test.bmp", bitmap(24, #100000000 - 2, 124, low & high), BINARY_MODE)
test_equal("24 bits, from the top", {RED, GREEN, RED, BLUE, BLUE, GREEN}, shown(read_bitmap("test.bmp")))
write_file("test.bmp", bitmap(32, 1, 108, {0,0,255,1, 0,255,0,2, 255,0,0,3}), BINARY_MODE)
test_equal("32 bits", {{RED, GREEN, BLUE}, {{0, 1, 2}}}, read_bitmap("test.bmp"))
write_file("test.bmp", bitmap(24, 2, 40, low), BINARY_MODE)
test_equal("24 bits, the end is missing", BMP_UNEXPECTED_EOF, read_bitmap("test.bmp"))
delete_file("test.bmp")

test_report()
