-- check_headless.ex: raylib through its binding, without opening a window,
-- for machines with no OpenGL: macOS CI runners are VMs without a GPU. It
-- checks structs in and out by value, bools, a variadic function and image
-- functions that run on the CPU. run-all.sh leaves it out.
--
--   eui check_headless.ex
include std/unittest.e
include raylib/raylib.e

-- structs by value, both ways
test_equal("Color out", {255, 0, 0, 255}, ColorFromHSV(0, 1, 1))
-- a C int, so signed: #FF0000FF reads as negative
test_equal("Color in", #FF0000FF - #100000000, ColorToInt({255, 0, 0, 255}))
test_equal("two Rectangles in, one out", {5, 5, 5, 5}, GetCollisionRec({0, 0, 10, 10}, {5, 5, 10, 10}))
test_equal("Vector2 and floats in", 1, CheckCollisionPointCircle({1, 1}, {0, 0}, 2))
test_equal("Vector2s and a float in, Vector2 out", {2, 4}, GetSplinePointLinear({0, 0}, {4, 8}, 0.5))

-- bools
test_equal("bool true", 1, CheckCollisionRecs({0, 0, 10, 10}, {5, 5, 10, 10}))
test_equal("bool false", 0, CheckCollisionRecs({0, 0, 10, 10}, {20, 20, 5, 5}))

-- strings, and a variadic function with an int, a string and a double
-- a char * result (not const) is an address: the caller may have to free it
test_equal("string in, char * out", "HELLO", peek_string(TextToUpper("hello")))
test_equal("variadic", "7 ab 2.50", TextFormat("%d %s %.2f", {7, "ab", 2.5}))
test_equal("variadic, typed", "3.00", TextFormat("%.2f", {3}, {C_DOUBLE}))

-- an Image struct (with a pointer to its pixels) out, then back in
sequence img = GenImageColor(4, 3, ORANGE)
test_equal("Image size", {4, 3}, img[2 .. 3])
test_equal("Image in, Color out", ORANGE, GetImageColor(img, 2, 1))
UnloadImage(img)

test_report()
