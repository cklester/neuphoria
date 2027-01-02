include std/unittest.e
include std/filesys.e

include std/image.e
include std/console.e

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
		{TWO & TWO & TWO, image}, {{{300, 0, 0}, {0, 0, 0}}, image}, {{1, 2}, image}} do
	test_equal(sprintf("save a wrong picture %d", i), BMP_INVALID_MODE, save_bitmap(wrong, "test.bmp"))
end for
test_equal("the good picture is still there", {TWO, image}, read_bitmap("test.bmp"))
delete_file("test.bmp")

-- doesn't truly test, but at least makes sure it's not completely broken:
sequence img = save_text_image( {1,1}, {3, 50})
display_text_image( {24,2}, img )
test_pass( "save / display text image" )

test_report()
