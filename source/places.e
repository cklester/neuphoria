-- (c) Copyright - See License.txt
--
--****
-- == places.e: Where run-time errors happen in a translated program
--
-- A translated program keeps no line numbers while it runs, as that would make
-- it slower. When an error stops it, it finds the return addresses on its
-- stack, and looks these up in a table at the end of its own file.
--
-- This module makes that table. While compile.e writes the C code, it tells
-- here which statement each line of C is from. The C compiler, asked for debug
-- information (-gdwarf-4 -g1), tells which addresses each line of C has. That
-- does not change the code that it makes. After the program is linked,
-- [[:add_places]] puts the two together.
--
-- be_places.c reads the table: see there for what is in it.

ifdef ETYPE_CHECK then
	with type_check
elsedef
	without type_check
end ifdef

include std/filesys.e
include std/io.e
include std/map.e as map
include std/seqops.e
include std/sort.e

include common.e
include global.e
include reswords.e
include shift.e as shift
include symtab.e

--****
-- === While the C code is written

export integer c_line = 1 -- the line of the C file that is written next

-- Nodes: {the node of the call that this is inlined for, or 0; routine; global
-- line, or 0 if that is not known}
sequence nodes = {}
map:map node_numbers = map:new()

function node_number(integer caller, integer routine_sym, integer gline)
	sequence node = {caller, routine_sym, gline}
	integer number = map:get(node_numbers, node, 0)
	if number = 0 then
		nodes = append(nodes, node)
		number = length(nodes)
		map:put(node_numbers, node, number)
	end if
	return number
end function

-- For each C file its name, the lines of it where another node starts, and
-- those nodes.
sequence c_names = {}, c_lines = {}, c_nodes = {}
integer last_node = 0

export procedure start_c_file(sequence name)
	c_names = append(c_names, name)
	c_lines = append(c_lines, {})
	c_nodes = append(c_nodes, {})
	c_line = 1
	last_node = 0
end procedure

procedure next_node(integer node)
	if node != last_node and length(c_names) then
		c_lines[$] &= c_line
		c_nodes[$] &= node
		last_node = node
	end if
end procedure

integer this_routine
integer next_line, gline, next_change
sequence changes -- the pcs where S_INLINED says something else

integer main_line = 0

--**
-- The body of main(), or of what there is instead, starts at the next line.
export procedure note_main()
	main_line = c_line
end procedure

--**
-- The C code of a routine starts here.
export procedure start_places(integer routine_sym)
	this_routine = routine_sym
	next_line = 1
	gline = SymTab[routine_sym][S_FIRSTLINE]
	changes = {}
	next_change = 1
	object inlined = SymTab[routine_sym][S_INLINED]
	if sequence(inlined) then
		for i = 1 to length(inlined) do
			changes &= {inlined[i][shift:PLACE_BEFORE] + 1, inlined[i][shift:PLACE_LAST] + 1}
			for j = 3 to length(inlined[i][shift:PLACE_LINES]) by 2 do
				changes &= inlined[i][shift:PLACE_LINES][j] + 1
			end for
		end for
		changes = sort(changes)
	end if
	next_node(node_number(0, routine_sym, gline))
end procedure

--**
-- What is written next is the C code of the instruction at pc.
export procedure note_place(integer pc)
	object lines = SymTab[this_routine][S_LINETAB]
	integer changed = 0
	if sequence(lines) then
		while next_line <= length(lines) and lines[next_line] < pc and lines[next_line] != -2 do
			if lines[next_line] != -1 then
				gline = SymTab[this_routine][S_FIRSTLINE] + next_line - 1
				changed = 1
			end if
			next_line += 1
		end while
	end if
	while next_change <= length(changes) and changes[next_change] <= pc do
		next_change += 1
		changed = 1
	end while
	if changed then
		sequence places = shift:places_at(this_routine, pc, gline)
		integer node = 0
		for i = length(places) to 1 by -1 do
			node = node_number(node, places[i][1], places[i][2])
		end for
		next_node(node)
	end if
end procedure

--**
-- The C code that follows is not from the program.
export procedure end_places()
	next_node(0)
end procedure

function node_at(integer file, integer line)
-- the node of a line of C
	integer low = 1, high = length(c_lines[file])
	while low <= high do
		integer middle = floor((low + high) / 2)
		if c_lines[file][middle] <= line then
			low = middle + 1
		else
			high = middle - 1
		end if
	end while
	if high = 0 then
		return 0
	end if
	return c_nodes[file][high]
end function

function inside(integer node, integer caller)
-- node, in a routine that the C compiler made part of another one, which
-- called it at the node caller
	if node = 0 then
		return caller
	end if
	sequence it = nodes[node]
	return node_number(inside(it[1], caller), it[2], it[3])
end function

function outermost(integer node)
	while nodes[node][1] do
		node = nodes[node][1]
	end while
	return node
end function

--****
-- === Reading the debug information
--
-- See the DWARF standard, version 4. The numbers here are from there.

sequence data = ""  -- the section that is being read
integer at          -- the next byte of it

function number(integer size)
-- little-endian
	atom n = 0, unit = 1
	for i = at to at + size - 1 do
		n += data[i] * unit
		unit *= 256
	end for
	at += size
	return n
end function

function uleb()
	atom n = 0, unit = 1
	while data[at] >= 128 do
		n += (data[at] - 128) * unit
		unit *= 128
		at += 1
	end while
	n += data[at] * unit
	at += 1
	return n
end function

function sleb()
	atom n = 0, unit = 1
	integer byte
	while 1 do
		byte = data[at]
		at += 1
		n += and_bits(byte, 127) * unit
		unit *= 128
		if byte < 128 then
			exit
		end if
	end while
	if and_bits(byte, 64) then
		n -= unit
	end if
	return n
end function

function text_at(sequence bytes, integer from)
	integer finish = find(0, bytes, from)
	return bytes[from..finish-1]
end function

function text()
	sequence s = text_at(data, at)
	at += length(s) + 1
	return s
end function

integer fh -- the file that is being read

function piece(atom offset, atom size)
	if seek(fh, offset) then
		return ""
	end if
	sequence bytes = get_bytes(fh, size)
	return bytes
end function

enum INFO, ABBREV, LINES, RANGES, STRINGS
constant SECTIONS = {"debug_info", "debug_abbrev", "debug_line", "debug_ranges", "debug_str"}

function elf_sections()
	sequence found = repeat("", length(SECTIONS))
	data = piece(0, 64)
	if data[5] != 2 then
		return found -- not a 64-bit program
	end if
	at = 41
	atom table = number(8)
	at = 59
	integer size = number(2), count = number(2), names_index = number(2)
	sequence headers = piece(table, size * count)
	data = headers
	at = names_index * size + 25
	atom offset = number(8)
	sequence names = piece(offset, number(8))
	for i = 0 to count - 1 do
		at = i * size + 1
		integer which = find(text_at(names, number(4) + 1), {".debug_info", ".debug_abbrev",
			".debug_line", ".debug_ranges", ".debug_str"})
		atom flags = 0
		at += 4
		flags = number(8)
		if which and not and_bits(flags, #800) then -- (not a compressed one)
			at = i * size + 25
			offset = number(8)
			found[which] = piece(offset, number(8))
			data = headers
		end if
	end for
	return found
end function

atom image_base = 0

function pe_sections()
	sequence found = repeat("", length(SECTIONS))
	data = piece(60, 4)
	at = 1
	atom header = number(4) + 4 -- after "PE"
	data = piece(header, 24 + 240)
	at = 3
	integer count = number(2)
	at = 9
	atom symbols = number(4), symbol_count = number(4)
	integer optional = number(2)
	at = 21
	if number(2) != #20B then
		return found -- not a 64-bit program
	end if
	at = 21 + 24
	image_base = number(8)
	sequence names = ""
	if symbols then
		data = piece(symbols + 18 * symbol_count, 4)
		at = 1
		names = piece(symbols + 18 * symbol_count, number(4))
	end if
	sequence headers = piece(header + 20 + optional, 40 * count)
	for i = 0 to count - 1 do
		sequence name = headers[40*i+1..40*i+8] & 0
		name = text_at(name, 1)
		if length(name) and name[1] = '/' and length(names) then
			integer n = 0
			for j = 2 to length(name) do
				n = n * 10 + name[j] - '0'
			end for
			name = text_at(names, n + 1)
		end if
		integer which = 0
		if length(name) then
			which = find(name[2..$], SECTIONS)
		end if
		if which then
			data = headers
			at = 40 * i + 9
			atom size = number(4), address = number(4), raw = number(4), offset = number(4)
			if size < raw then
				raw = size
			end if
			found[which] = piece(offset, raw)
		end if
	end for
	return found
end function

function as_bytes(atom n, integer size)
	sequence bytes = {}
	for i = 1 to size do
		bytes &= and_bits(n, 255)
		n = floor(n / 256)
	end for
	return bytes
end function

procedure drop_debug_sections(sequence program)
-- Windows: they were there for the table only, and make the program bigger. The linker
-- puts them last.
	object bytes = read_file(program, BINARY_MODE)
	if atom(bytes) then
		return
	end if
	data = bytes[1..1024]
	at = 61
	integer header = number(4) + 5
	at = header + 2
	integer count = number(2)
	at = header + 16
	integer optional = number(2), first = header + 20 + optional
	-- a name of more than 8 letters is a number here, and such a section is only for debugging
	integer keep = count
	while keep > 0 and data[first + 40 * (keep - 1)] = '/' do
		keep -= 1
	end while
	for i = 0 to keep - 1 do
		if data[first + 40 * i] = '/' then
			return
		end if
	end for
	if keep = count or keep = 0 then
		return
	end if
	at = first + 40 * keep + 12
	atom address = number(4)
	at += 4
	atom offset = number(4)
	bytes[header+2..header+3] = as_bytes(keep, 2)
	bytes[header+8..header+15] = repeat(0, 8)              -- there are no symbols
	bytes[header+20+56..header+20+59] = as_bytes(address, 4)  -- the size in memory
	bytes[first+40*keep..first+40*count-1] = repeat(0, 40 * (count - keep))
	write_file(program, bytes[1..offset], BINARY_MODE)
end procedure

export procedure drop_elf_debug_sections(sequence program)
-- Linux: the same. They also name the folders where the program was made. What comes
-- after the first one moves down. The sections keep their numbers, as symbols use them.
	object bytes = read_file(program, BINARY_MODE)
	if atom(bytes) then
		return
	end if
	data = bytes[1..64]
	if data[5] != 2 then
		return -- not a 64-bit program
	end if
	at = 33
	atom segments = number(8), table = number(8)
	at = 55
	integer segment_size = number(2), segment_count = number(2),
		size = number(2), count = number(2), names_index = number(2)
	if size != 64 or count = 0 or table + size * count > length(bytes) then
		return
	end if
	sequence headers = bytes[table+1..table+size*count]
	data = headers
	at = names_index * size + 25
	atom offset = number(8)
	sequence names = bytes[offset+1..offset+number(8)]

	-- {where it is in the file, its number, its size, its alignment}
	sequence sections = {}, dropped = {}
	atom first = length(bytes)
	for i = 0 to count - 1 do
		data = headers
		at = i * size + 1
		sequence name = text_at(names, number(4) + 1)
		integer kind = number(4)
		atom flags = number(8)
		at += 8
		offset = number(8)
		atom section_size = number(8)
		at += 8
		atom alignment = number(8)
		if match(".debug_", name) = 1 and not and_bits(flags, 2) then
			dropped &= i
			if offset < first then
				first = offset
			end if
		elsif kind != 0 and kind != 8 then -- (8 has nothing in the file)
			sections = append(sections, {offset, i, section_size, alignment, and_bits(flags, 2)})
		end if
	end for
	if length(dropped) = 0 or table < first then
		return
	end if
	-- nothing that is loaded when the program runs may move
	for i = 1 to length(sections) do
		if sections[i][5] and sections[i][1] + sections[i][3] > first then
			return
		end if
	end for
	data = bytes[segments+1..segments+segment_size*segment_count]
	for i = 0 to segment_count - 1 do
		at = i * segment_size + 9
		offset = number(8)
		at += 16
		if offset + number(8) > first then
			return
		end if
	end for

	sequence made = bytes[1..first]
	sections = sort(sections)
	for i = 1 to length(sections) do
		sequence section = sections[i]
		if section[1] >= first then
			while section[4] > 1 and remainder(length(made), section[4]) do
				made &= 0
			end while
			integer header_at = section[2] * size
			headers[header_at+25..header_at+32] = as_bytes(length(made), 8)
			made &= bytes[section[1]+1..section[1]+section[3]]
		end if
	end for
	for i = 1 to length(dropped) do
		integer header_at = dropped[i] * size
		headers[header_at+9..header_at+16] = repeat(0, 8)            -- not compressed any more
		headers[header_at+25..header_at+32] = as_bytes(first, 8)
		headers[header_at+33..header_at+40] = repeat(0, 8)
	end for
	while remainder(length(made), 8) do
		made &= 0
	end while
	made[41..48] = as_bytes(length(made), 8)
	write_file(program, made & headers, BINARY_MODE)
end procedure

export function without_mach_paths(sequence bytes)
-- For macOS, the debug information is not in the program, but the paths of the object
-- files and the folders of the C files are. This gives {the program without them, whether
-- it is signed}.
	data = bytes
	at = 17
	integer count = number(4), command_at = 33, signed = 0
	for i = 1 to count do
		at = command_at
		integer command = number(4)
		command_at += number(4)
		if command = #1D then -- LC_CODE_SIGNATURE
			signed = 1
		elsif command = 2 then -- LC_SYMTAB
			atom symbols = number(4), symbol_count = number(4), strings = number(4)
			for j = 0 to symbol_count - 1 do
				at = symbols + 16 * j + 1
				atom name = number(4)
				if name and find(number(1), {#64, #66}) then -- N_SO and N_OSO
					atom letter = strings + name + 1
					while bytes[letter] do
						bytes[letter] = 0
						letter += 1
					end while
				end if
			end for
		end if
	end for
	return {bytes, signed}
end function

procedure drop_mach_paths(sequence program)
	object bytes = read_file(program, BINARY_MODE)
	if atom(bytes) then
		return
	end if
	sequence made = without_mach_paths(bytes)
	if equal(made[1], bytes) then
		return
	end if
	write_file(program, made[1], BINARY_MODE)
	if not made[2] then
		return
	end if
	-- a Mac does not run a program that changed after it was signed. Every Mac has codesign.
	if system_exec(sprintf(`/usr/bin/codesign --force --sign - "%s" 2> /dev/null`, {program}), 2) then
		write_file(program, bytes, BINARY_MODE)
	end if
end procedure

--**
-- For macOS, the debug information stays in the object files, and the program tells which
-- those are. This gives {{object file, {name, address in the program, ...}}, ...}.
function mach_objects()
	sequence found = {}
	data = piece(0, 32)
	at = 17
	integer count = number(4)
	atom size = number(4)
	sequence commands = piece(32, size)
	integer command_at = 1
	for i = 1 to count do
		data = commands
		at = command_at
		integer command = number(4)
		command_at += number(4)
		if command = 2 then -- LC_SYMTAB
			atom symbols = number(4), symbol_count = number(4), strings = number(4)
			sequence names = piece(strings, number(4))
			data = piece(symbols, 16 * symbol_count)
			at = 1
			for j = 1 to symbol_count do
				atom name = number(4)
				integer kind = number(1)
				at += 3
				atom value = number(8)
				if kind = #66 then -- N_OSO: an object file
					found = append(found, {text_at(names, name + 1), {}})
				elsif kind = #24 and name and length(found) then -- N_FUN: a function in it
					sequence function_name = text_at(names, name + 1)
					if length(function_name) then
						found[$][2] = append(append(found[$][2], function_name), value)
					end if
				end if
			end for
		end if
	end for
	return found
end function

function mach_object_sections()
-- the sections of an object file, and {name, address, ...} of its functions
	sequence found = repeat("", length(SECTIONS)), functions = {}
	data = piece(0, 32)
	at = 17
	integer count = number(4)
	atom size = number(4)
	sequence commands = piece(32, size)
	integer command_at = 1
	for i = 1 to count do
		data = commands
		integer start = command_at
		at = start
		integer command = number(4)
		command_at += number(4)
		if command = #19 then -- LC_SEGMENT_64
			at = start + 64
			integer sections = number(4)
			for j = 0 to sections - 1 do
				integer section_at = start + 72 + 80 * j
				data = commands
				sequence name = text_at(commands[section_at..section_at+15] & 0, 1)
				integer which = 0
				if length(name) > 2 then
					which = find(name[3..$], SECTIONS)
				end if
				if which then
					at = section_at + 40
					atom length_of = number(8)
					found[which] = piece(number(4), length_of)
				end if
			end for
		elsif command = 2 then -- LC_SYMTAB
			atom symbols = number(4), symbol_count = number(4), strings = number(4)
			sequence names = piece(strings, number(4))
			data = piece(symbols, 16 * symbol_count)
			at = 1
			for j = 1 to symbol_count do
				atom name = number(4)
				integer kind = number(1)
				at += 3
				atom value = number(8)
				if and_bits(kind, #EE) = #E then -- N_SECT
					functions = append(append(functions, text_at(names, name + 1)), value)
				end if
			end for
		end if
	end for
	return {found, functions}
end function

-- The rows of the table: addresses, and the node that each starts
sequence row_addresses = {}, row_nodes = {}
atom main_address = -1

function abbreviations(sequence section, atom offset)
-- {tag, has children, {attribute, form, ...}} for each code
	sequence found = {}
	data = section
	at = offset + 1
	while 1 do
		integer code = uleb()
		if code = 0 then
			return found
		end if
		integer tag = uleb(), children = number(1)
		sequence attributes = {}
		while 1 do
			integer attribute = uleb(), form = uleb()
			if attribute = 0 then
				exit
			end if
			attributes &= {attribute, form}
		end while
		if code > length(found) then
			found &= repeat(0, code - length(found))
		end if
		found[code] = {tag, children, attributes}
	end while
end function

function value_of(integer form, sequence strings, atom unit)
-- the value of an attribute
	atom size
	switch form do
		case #01, #07 then -- addr, data8
			return number(8)
		case #0B, #0C then -- data1, flag
			return number(1)
		case #05 then
			return number(2)
		case #06, #17 then -- data4, sec_offset
			return number(4)
		case #0D then
			return sleb()
		case #0F then
			return uleb()
		case #08 then
			return text()
		case #0E then -- strp
			return text_at(strings, number(4) + 1)
		case #11 then -- ref1
			return unit + number(1)
		case #12 then
			return unit + number(2)
		case #13 then
			return unit + number(4)
		case #14 then
			return unit + number(8)
		case #15 then
			return unit + uleb()
		case #10 then -- ref_addr
			return number(4) + 1
		case #19 then -- flag_present
			return 1
		case #18, #09 then -- exprloc, block
			size = uleb()
		case #0A then
			size = number(1)
		case #03 then
			size = number(2)
		case #04 then
			size = number(4)
		case else
			return -1 -- not one that there can be
	end switch
	at += size
	return 0
end function

function line_rows(sequence section, atom offset, sequence c_name)
-- {addresses, lines} for the C file: a line of -1 is the end, and 0 is one that is not known
	sequence addresses = {}, lines = {}
	data = section
	at = offset + 1
	atom finish = number(4)
	finish += at
	at += 2 -- version
	atom program = number(4)
	program += at
	integer least = number(1)
	at += 2
	integer line_base = number(1), line_range = number(1), opcode_base = number(1)
	if line_base > 127 then
		line_base -= 256
	end if
	sequence lengths = data[at..at+opcode_base-2]
	at += opcode_base - 1
	while data[at] do
		at = find(0, data, at) + 1 -- folders
	end while
	at += 1
	sequence ours = {} -- which files are the C file
	while data[at] do
		sequence name = text()
		name = filename(with_slashes(name))
		ours &= equal(name, c_name)
		integer skip = uleb() + uleb() + uleb()
	end while
	at = program

	atom address = 0
	integer line = 1, file = 1
	while at < finish do
		integer op = data[at], row = 0
		at += 1
		if op >= opcode_base then
			op -= opcode_base
			address += floor(op / line_range) * least
			line += line_base + remainder(op, line_range)
			row = 1
		else
			switch op do
				case 0 then
					integer size = uleb(), next = at + size
					op = number(1)
					if op = 1 then -- the end
						addresses &= address
						lines &= -1
						address = 0
						line = 1
						file = 1
					elsif op = 2 then
						address = number(size - 1)
					end if
					at = next
				case 1 then
					row = 1
				case 2 then
					address += uleb() * least
				case 3 then
					line += sleb()
				case 4 then
					file = uleb()
				case 8 then
					address += floor((255 - opcode_base) / line_range) * least
				case 9 then
					address += number(2)
				case else
					for i = 1 to lengths[op] do
						integer skip = uleb()
					end for
			end switch
		end if
		if row then
			integer known = line
			if file > length(ours) or not ours[file] then
				known = 0
			end if
			if length(addresses) and addresses[$] = address then
				lines[$] = known
			elsif length(lines) = 0 or lines[$] != known then
				addresses &= address
				lines &= known
			end if
		end if
	end while
	return {addresses, lines}
end function

function with_slashes(sequence path)
	for i = 1 to length(path) do
		if path[i] = '\\' then
			path[i] = '/'
		end if
	end for
	return path
end function

-- Machine code of a routine that the C compiler made part of another one. PART_CALLER
-- has {the line of the call, the place in the debug information of the routine that is
-- called}, the outermost call first, or 0 for a block in between.
enum PART_LOW, PART_HIGH, PART_CALLER

function filename_only(sequence path)
	return filename(with_slashes(path))
end function

procedure read_unit(sequence sections, atom start, map:map routine_of, sequence moved)
-- One C file. moved: how far each function of an object file is moved, for macOS:
-- {{address, address in the program or -1}, ...}, in order
	data = sections[INFO]
	at = start
	atom finish = number(4)
	finish += at
	integer version = number(2)
	atom offset = number(4)
	at += 1
	if version != 4 then
		return
	end if
	integer die_at = at
	sequence abbrevs = abbreviations(sections[ABBREV], offset)
	data = sections[INFO]
	at = die_at

	sequence parts = {}       -- see PART_LOW
	map:map names = map:new() -- by the place of the description
	sequence c_name = ""
	integer file = 0
	atom lines_at = -1, base = 0
	integer depth = 0, function_depth = 0
	sequence callers = {}     -- the line of the call, for each depth
	while at < finish do
		integer here = at, code = uleb()
		if code = 0 then
			depth -= 1
		else
			sequence abbrev = abbrevs[code], attributes = abbrev[3]
			integer tag = abbrev[1]
			atom low = -1, high = -1, ranges = -1, call_line = 0, origin = 0
			integer high_is_size = 0
			object name = 0
			for i = 1 to length(attributes) by 2 do
				object value = value_of(attributes[i+1], sections[STRINGS], start)
				switch attributes[i] do
					case #03 then
						name = value
					case #10 then
						lines_at = value
					case #11 then
						low = value
					case #12 then
						high = value
						high_is_size = attributes[i+1] != #01
					case #55 then
						ranges = value
					case #31 then
						origin = value
					case #59 then
						call_line = value
				end switch
			end for
			if high_is_size then
				high += low
			end if
			if tag = #11 then -- the C file
				c_name = filename_only(name)
				if low != -1 then
					base = low
				end if
				for i = 1 to length(c_names) do
					if equal(c_names[i] & ".c", c_name) then
						file = i
					end if
				end for
				if file = 0 then
					return
				end if
			elsif tag = #2E then -- a function
				if sequence(name) then
					map:put(names, here, name)
				elsif origin then
					name = map:get(names, origin, 0)
				end if
				if low != -1 or ranges != -1 then
					function_depth = depth
					callers = {}
				end if
			elsif tag = #1D then -- one that is inlined
				sequence caller = callers
				if length(caller) > depth - function_depth - 1 then
					caller = caller[1..depth-function_depth-1]
				end if
				caller = append(caller, {call_line, origin})
				callers = caller
				if ranges != -1 then
					sequence info = data
					integer info_at = at
					data = sections[RANGES]
					at = ranges + 1
					while 1 do
						low = number(8)
						high = number(8)
						if low = 0 and high = 0 then
							exit
						end if
						parts = append(parts, {low + base, high + base, caller})
					end while
					data = info
					at = info_at
				elsif low != -1 then
					parts = append(parts, {low, high, caller})
				end if
			elsif depth > function_depth and length(callers) < depth - function_depth then
				-- (a block between two inlined ones)
				callers = append(callers, 0)
			end if
			depth += abbrev[2]
		end if
	end while
	if lines_at = -1 then
		return
	end if

	sequence rows = line_rows(sections[LINES], lines_at, c_name)
	sequence addresses = rows[1], lines = rows[2], active = {}
	integer next_part = 1, function_at = 0
	integer current = TopLevelSub -- the routine that the C function is for
	atom move = 0
	parts = sort(parts)
	for i = 1 to length(addresses) do
		atom address = addresses[i]
		integer line = lines[i], node
		if length(moved) then
			while function_at < length(moved) and moved[function_at+1][1] <= address do
				function_at += 1
			end while
			if function_at = 0 or moved[function_at][2] = -1 then
				continue -- the linker left it out
			end if
			move = moved[function_at][2] - moved[function_at][1]
		end if
		if file = 1 and line = main_line and main_address = -1 then
			main_address = address + move
		end if

		-- which routines the C compiler made part of the one that has this address
		while next_part <= length(parts) and parts[next_part][PART_LOW] <= address do
			active = append(active, parts[next_part])
			next_part += 1
		end while
		sequence caller = {}
		for j = length(active) to 1 by -1 do
			if active[j][PART_HIGH] <= address then
				active = eu:remove(active, j)
			elsif length(active[j][PART_CALLER]) > length(caller) then
				caller = active[j][PART_CALLER]
			end if
		end for
		integer outer = 0, inner = 0
		for j = 1 to length(caller) do
			if sequence(caller[j]) then
				if caller[j][1] then
					outer = inside(node_at(file, caller[j][1]), outer)
				elsif inner or j = 1 then
					-- the C compiler does not know the line of the call
					if inner = 0 then
						inner = current
					end if
					outer = node_number(outer, inner, 0)
				end if
				inner = map:get(routine_of, map:get(names, caller[j][2], ""), 0)
			end if
		end for

		if line = -1 then
			node = 0
		elsif line > 0 then
			node = node_at(file, line)
			if node then
				node = inside(node, outer)
				current = nodes[outermost(node)][2]
			end if
		elsif outer and inner = 0 then
			node = outer -- in a helper of euphoria.h
		else
			if inner = 0 then
				inner = current
			end if
			node = node_number(outer, inner, 0)
		end if
		row_addresses &= address + move
		row_nodes &= node
	end for
end procedure

procedure read_units(sequence sections, map:map routine_of, sequence moved = {})
	atom next = 1
	while next + 11 <= length(sections[INFO]) do
		data = sections[INFO]
		at = next
		atom size = number(4)
		read_unit(sections, next, routine_of, moved)
		next += 4 + size
	end while
end procedure

--****
-- === Writing the table

function as_uleb(atom n)
	sequence bytes = {}
	while n >= 128 do
		bytes &= 128 + and_bits(n, 127)
		n = floor(n / 128)
	end while
	return bytes & n
end function

function make_table()
	sequence order = repeat(0, length(row_addresses))
	for i = 1 to length(order) do
		-- (where a function starts at the end of another one, its own node is last)
		order[i] = {row_addresses[i], row_nodes[i] != 0, row_nodes[i]}
	end for
	order = sort(order)

	-- Nodes get a number when they are first seen. A caller gets one first.
	sequence new_numbers = repeat(0, length(nodes)), used = {}
	sequence rows = "", last = {-1, 0, 0}
	atom address = main_address
	integer row_count = 0, last_number = 0
	map:map routines = map:new()
	sequence routine_table = "", node_table = "", files = {}
	integer routine_count = 0

	atom first = 0
	if length(order) then
		first = order[1][1]
	end if
	address = first
	for i = 1 to length(order) do
		if i < length(order) and order[i+1][1] = order[i][1] then
			continue
		end if
		integer node = order[i][3]
		if node = last[3] then
			continue
		end if
		last = order[i]
		sequence todo = {}
		integer n = node
		while n and new_numbers[n] = 0 do
			todo = prepend(todo, n)
			n = nodes[n][1]
		end while
		for j = 1 to length(todo) do
			n = todo[j]
			used &= n
			new_numbers[n] = length(used)
			integer caller = nodes[n][1], line = 0, file = SymTab[nodes[n][2]][S_FILE_NO]
			integer routine_sym = nodes[n][2]
			if caller then
				caller = new_numbers[caller]
			end if
			if nodes[n][3] then
				line = slist[nodes[n][3]][LINE]
				file = slist[nodes[n][3]][LOCAL_FILE_NO]
			end if
			sequence key = {routine_sym, file}
			integer number_of = map:get(routines, key, 0)
			if number_of = 0 then
				routine_count += 1
				number_of = routine_count
				map:put(routines, key, number_of)
				integer kind = find(SymTab[routine_sym][S_TOKEN], {PROC, FUNC, TYPE})
				sequence name = SymTab[routine_sym][S_NAME]
				if routine_sym = TopLevelSub then
					kind = 0
					name = "<TopLevel>"
				end if
				integer f = find(file, files)
				if f = 0 then
					files &= file
					f = length(files)
				end if
				routine_table &= kind & as_uleb(f) & text_to_bytes(name) & 0
			end if
			node_table &= as_uleb(caller) & as_uleb(number_of) & as_uleb(line)
		end for
		if node then
			node = new_numbers[node]
		end if
		-- most often it is the node after the last one
		integer change = node - last_number
		if change > 0 then
			change = 2 * change - 2
		else
			change = -2 * change + 1
		end if
		rows &= as_uleb(order[i][1] - address) & as_uleb(change)
		address = order[i][1]
		last_number = node
		row_count += 1
	end for

	sequence file_table = ""
	for i = 1 to length(files) do
		file_table &= text_to_bytes(name_ext(known_files[files[i]])) & 0
	end for
	-- the first address, seen from main(), can be before it
	integer before = first < main_address
	atom from_main = first - main_address
	if before then
		from_main = -from_main
	end if
	return as_uleb(length(files)) & file_table &
		as_uleb(routine_count) & routine_table &
		as_uleb(length(used)) & node_table &
		before & as_uleb(from_main) & as_uleb(row_count) & rows
end function

--**
-- Puts the table at the end of a program that was just linked. If it cannot make one, the
-- program is all right, but its errors do not say where they are.
export procedure add_places(sequence program, integer keep_debug)
	map:map routine_of = map:new() -- by the name of the C function
	integer s = SymTab[TopLevelSub][S_NEXT]
	while s do
		if find(SymTab[s][S_TOKEN], RTN_TOKS) then
			map:put(routine_of, sprintf("_%d%s", {SymTab[s][S_FILE_NO], SymTab[s][S_NAME]}), s)
		end if
		s = SymTab[s][S_NEXT]
	end while

	fh = open(program, "rb")
	if fh = -1 then
		return
	end if
	sequence magic = piece(0, 4)
	if equal(magic, {#7F, 'E', 'L', 'F'}) then
		read_units(elf_sections(), routine_of)
	elsif equal(magic[1..2], "MZ") then
		read_units(pe_sections(), routine_of)
	elsif equal(magic, {#CF, #FA, #ED, #FE}) then
		sequence objects = mach_objects()
		integer program_fh = fh
		for i = 1 to length(objects) do
			sequence path = objects[i][1]
			-- it can be the current folder and then a whole path
			integer whole = match("//", path)
			if whole and not file_exists(path) then
				path = path[whole+1..$]
			end if
			fh = open(path, "rb")
			if fh != -1 then
				sequence object_sections = mach_object_sections(), moved = {}
				close(fh)
				sequence places = object_sections[2], targets = objects[i][2]
				map:map address_of = map:new()
				for j = 1 to length(targets) by 2 do
					map:put(address_of, targets[j], targets[j+1])
				end for
				for j = 1 to length(places) by 2 do
					moved = append(moved, {places[j+1], map:get(address_of, places[j], -1)})
				end for
				if length(moved) then
					read_units(object_sections[1], routine_of, sort(moved))
				end if
			end if
		end for
		fh = program_fh
	end if
	close(fh)
	if not keep_debug then
		if equal(magic[1..2], "MZ") then
			drop_debug_sections(program)
		elsif equal(magic, {#7F, 'E', 'L', 'F'}) then
			drop_elf_debug_sections(program)
		elsif equal(magic, {#CF, #FA, #ED, #FE}) then
			drop_mach_paths(program)
		end if
	end if
	data = ""
	if main_address = -1 or length(row_addresses) = 0 then
		return
	end if

	sequence table = make_table()
	fh = open(program, "ab")
	if fh != -1 then
		puts(fh, table)
		integer size = length(table)
		for i = 1 to 4 do
			puts(fh, remainder(size, 256))
			size = floor(size / 256)
		end for
		puts(fh, "NEUPLACE")
		close(fh)
	end if
end procedure
