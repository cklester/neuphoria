-- demo/raylib/chip8_world.neu, the machine of chip8.neu, and its two games
include std/filesys.e
include std/io.e
include std/unittest.e
include ../demo/raylib/chip8_world.neu

-- runs a program until it jumps to itself
procedure run(sequence text, integer rules = 0)
	sequence made = assemble(text & "\nend: JP end")
	test_equal("assembled", "", made[2])
	original = rules
	if start(made[1], 1) then
		integer before = 0
		while pc != before and length(trouble) = 0 do
			before = pc
			step()
		end while
	end if
end procedure

-- calculations: V1 and V2, then what V1 and VF are afterwards
procedure check(sequence what, integer a, integer b, integer result, integer flag, integer rules = 0)
	run(sprintf("LD V1, %d\nLD V2, %d\nLD VF, 7\n%s", {a, b, what}), rules)
	test_equal(sprintf("%s with %d and %d", {what, a, b}), {result, flag}, {v[2], v[16]})
end procedure
check("LD V1, V2", 3, 5, 5, 7)
check("ADD V1, 250", 10, 0, 4, 7)
check("OR V1, V2", 12, 10, 14, 7)
check("AND V1, V2", 12, 10, 8, 7)
check("XOR V1, V2", 12, 10, 6, 7)
check("XOR V1, V2", 12, 10, 6, 0, 1)
check("ADD V1, V2", 200, 55, 255, 0)
check("ADD V1, V2", 200, 56, 0, 1)
check("SUB V1, V2", 5, 5, 0, 1)
check("SUB V1, V2", 5, 6, 255, 0)
check("SUBN V1, V2", 5, 6, 1, 1)
check("SUBN V1, V2", 6, 5, 255, 0)
check("SHR V1, V2", 5, 8, 2, 1)
check("SHR V1, V2", 5, 8, 4, 0, 1)
check("SHL V1, V2", 129, 3, 2, 1)
check("SHL V1, V2", 129, 3, 6, 0, 1)
run("LD VF, 200\nLD V1, 100\nADD VF, V1")
test_equal("the flag replaces a result in VF", 1, v[16])

-- skips
procedure skips(sequence what, integer yes)
	run("LD V1, 4\nLD V2, 4\nLD V3, 5\n" & what & "\nLD V0, 1")
	test_equal(what, not yes, v[1])
end procedure
skips("SE V1, 4", 1)
skips("SE V1, 5", 0)
skips("SNE V1, 4", 0)
skips("SNE V1, 5", 1)
skips("SE V1, V2", 1)
skips("SE V1, V3", 0)
skips("SNE V1, V2", 0)
skips("SNE V1, V3", 1)
skips("SKP V1", 0)
skips("SKNP V1", 1)

-- calls, jumps and memory
run("CALL one\nADD V0, 1\nJP end\none: ADD V0, 10\nCALL two\nRET\ntwo: ADD V0, 100\nRET")
test_equal("calls inside each other", 111, v[1])
run("LD V0, 2\nLD V2, 4\nJP V0, table\ntable: LD V5, 1\nLD V5, 2\nLD V6, 3", 1)
test_equal("a jump with V0", {0, 0}, {v[6] = 1, v[7] != 3})
run("LD V0, 254\nLD I, place\nLD B, V0\nLD V2, [I]\nJP end\nplace: DB 0, 0, 0")
test_equal("three decimal digits", {2, 5, 4}, v[1 .. 3])
run("LD V0, 1\nLD V1, 2\nLD I, #300\nLD [I], V1")
test_equal("I stays", #300, i_reg)
run("LD V0, 1\nLD V1, 2\nLD I, #300\nLD [I], V1", 1)
test_equal("I moves on in the original", #302, i_reg)
test_equal("in memory", {1, 2, 0}, {peek_memory(#300), peek_memory(#301), peek_memory(#302)})

-- the picture
function lit()
	integer count = 0
	for i = 1 to length(picture) do
		count += picture[i]
	end for
	return count
end function
constant BOX = "\nJP end\nbox: DB %11111111, %10000001, %11111111"
run("LD I, box\nLD V1, 2\nDRW V1, V1, 3" & BOX)
test_equal("a shape", {18, 0, {0, 1, 1}}, {lit(), v[16], picture[2 * WIDE + 2 .. 2 * WIDE + 4]})
run("LD I, box\nLD V1, 2\nDRW V1, V1, 3\nDRW V1, V1, 3" & BOX)
test_equal("the same again takes it away", {0, 1}, {lit(), v[16]})
run("LD I, box\nLD V1, 60\nLD V2, 30\nDRW V1, V2, 3" & BOX)
test_equal("cut off at the edges", {5, 0}, {lit(), v[16]})
run("LD I, box\nLD V1, 66\nLD V2, 34\nDRW V1, V2, 1" & BOX)
test_equal("it begins inside", {8, 1}, {lit(), picture[2 * WIDE + 3]})
run("LD V1, 10\nLD F, V1\nDRW V0, V0, 5\nCLS")
test_equal("cleared", 0, lit())
run("LD V1, 1\nLD F, V1\nDRW V0, V0, 5")
test_equal("the digit 1", 8, lit())

-- timers and keys
run("LD V1, 3\nLD DT, V1\nLD V1, 1\nLD ST, V1")
tick()
tick()
test_equal("timers", {1, 0}, {delay, sound})
sequence made = assemble("LD V3, K\nend: JP end")
test_true("starts", start(made[1]))
for i = 1 to 5 do
	step()
end for
test_equal("it waits for a key", {#200, 0}, {pc, v[4]})
keys[12] = 1
for i = 1 to 5 do
	step()
end for
test_equal("and until it is let go", #200, pc)
keys[12] = 0
step()
test_equal("the key", {#202, 11}, {pc, v[4]})

-- trouble does not crash
procedure fails(sequence text, sequence reason)
	run(text)
	test_equal(reason, reason, trouble)
	step() -- nothing happens
	test_equal("still " & reason, reason, trouble)
end procedure
fails("DB 0, 0", "no such instruction")
fails("DB #81, #29", "no such instruction")
fails("DB #E1, 0", "no such instruction")
fails("DB #F1, 0", "no such instruction")
fails("RET", "a return without a call")
fails("again: CLS\nCALL again", "too many calls inside each other")
fails("JP #FFF", "it ran past the end of the memory")
test_equal("an empty program", 0, start({}))
test_equal("one that is too long", 0, start(repeat(0, 3585)))
test_equal("one that just fits", 1, start(repeat(0, 3584)))
i_reg = #FFFF
run("LD I, #FFF\nLD V0, 255\nADD I, V0\nLD V2, [I]\nDRW V0, V0, 15\nLD [I], V2\nLD B, V0")
test_equal("addresses go round", "", trouble)

-- any bytes at all: it stops with a message or goes on, and does not crash
for seed = 1 to 60 do
	sequence junk = repeat(0, 3584)
	for i = 1 to length(junk) do
		junk[i] = rand(256) - 1
	end for
	original = and_bits(seed, 1)
	integer ok = start(junk)
	for i = 1 to 2000 do
		step()
	end for
end for
original = 0

-- the language
integer wrong = 0
for op = 0 to #FFFF by 7 do
	sequence text = disassemble(op)
	made = assemble(text)
	if not equal(made, {{floor(op / 256), and_bits(op, 255)}, ""}) then
		wrong += 1
		printf(2, "%x: %s\n", {op, text})
	end if
end for
test_equal("instructions to text and back", 0, wrong)
test_equal("the text", {"LD V3, #1F", "DRW V1, V2, #5", "CLS", "JP V0, #300", "DB #FF, #FF"},
	{disassemble(#631F), disassemble(#D125), disassemble(#00E0), disassemble(#B300), disassemble(#FFFF)})
test_equal("names", {{#63, 255, #83, #40}, ""}, assemble("ball = V3\nld ball, 255 ; a remark\nLD ball, V4"))
test_equal("a mistake", {{}, "line 2: LD V1, 256"}, assemble("CLS\n  LD V1, 256"))
test_equal("no such label", {{}, "line 1: JP there"}, assemble("JP there"))
test_equal("two labels", {{}, "line 2: there are two labels A"}, assemble("a: CLS\na: CLS"))
test_equal("not a byte", {{}, "line 1: 300 is not a byte"}, assemble("DB 1, 300"))

-- the games play by themselves until someone presses a key
function game(sequence name)
	sequence text = read_file("../demo/raylib/chip8/" & name)
	made = assemble(text)
	test_equal(name, "", made[2])
	return start(made[1], 5)
end function
integer most = 0 -- the highest score
procedure play(atom seconds)
	for i = 1 to seconds * 60 do
		tick()
		for k = 1 to 15 do
			step()
		end for
		if v[9] > most then
			most = v[9]
		end if
	end for
end procedure
integer minute = 60
ifdef FEW_ROUNDS then
	minute = 5
end ifdef
if game("bricks.asm") then
	play(minute)
	test_equal("bricks: no trouble", "", trouble)
	test_true("bricks: it hits some", most > 1)
	test_equal("bricks: by itself, and it never misses", {1, 3}, {v[11], v[10]})
	keys[5] = 1
	play(1)
	test_equal("bricks: now it is you", {0, 0, 3}, {v[11], v[9], v[10]})
	test_true("bricks: to the left", v[8] < 28)
	keys = repeat(0, 16)
	play(minute)
	test_equal("bricks: still no trouble", "", trouble)
end if
most = 0
if game("tower.asm") then
	play(minute)
	test_equal("tower: no trouble", "", trouble)
	test_true("tower: it grows", most > 1)
	keys[6] = 1
	play(0.1)
	keys[6] = 0
	play(0.2)
	test_equal("tower: now it is you", {0, 0, 16}, {v[11], v[9], v[5]})
	keys[6] = 1
	play(0.1) -- while the slab is far from the tower
	keys[6] = 0
	play(4)
	test_equal("tower: missed, so it plays by itself again", 1, v[11])
	test_equal("tower: still no trouble", "", trouble)
end if

-- the rules of 1977 make no difference to these two
original = 1
sequence games = {"bricks.asm", "tower.asm"}
for i = 1 to length(games) do
	most = 0
	if game(games[i]) then
		play(10)
		test_equal(games[i] & " in 1977", {"", 1}, {trouble, most > 1})
	end if
end for

test_report()
