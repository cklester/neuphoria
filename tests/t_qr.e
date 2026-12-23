-- demo/net/qr.neu, which makes QR codes. The code below was checked with a reader
-- that was written separately.
include std/unittest.e
include ../demo/net/qr.neu

-- the example of the standard: "HELLO WORLD", version 1, level M
test_equal("repair bytes", {196, 35, 39, 119, 235, 215, 231, 226, 93, 23},
	qr_repair({32, 91, 11, 120, 209, 114, 220, 77, 67, 64, 236, 17, 236, 17, 236, 17}, 10))
test_equal("level L, mask 0", 0b111011111000100, qr_format(0))

function rows(sequence code)
	for i = 1 to length(code) do
		code[i] += '0'
	end for
	return code
end function

test_equal("an address", {
	"1111111001110010101111111",
	"1000001000011110001000001",
	"1011101001110001001011101",
	"1011101010110110001011101",
	"1011101010101010001011101",
	"1000001001100000101000001",
	"1111111010101010101111111",
	"0000000001001010100000000",
	"1100011101101101100011000",
	"0011110100100101110011110",
	"1001101011011001001101011",
	"1101110010110011100011001",
	"0101101011101010111000001",
	"1100100001101011000000010",
	"1011101111101111010101011",
	"1001100100101010100010101",
	"1001101101100100111110100",
	"0000000011011111100010100",
	"1111111010110010101011001",
	"1000001011001000100010000",
	"1011101000010101111111100",
	"1011101000111100001101011",
	"1011101000101000010000101",
	"1000001011001001101110001",
	"1111111011010011101001001"
	}, rows(qr_code("http://192.168.50.196:8090")))

test_equal("as short as can be", 21, length(qr_code("")))
test_equal("17 characters fit in version 1", 21, length(qr_code(repeat('a', 17))))
test_equal("18 do not", 25, length(qr_code(repeat('a', 18))))
test_equal("the longest", 37, length(qr_code(repeat('a', QR_MOST))))
test_equal("too long", {}, qr_code(repeat('a', QR_MOST + 1)))

test_report()
