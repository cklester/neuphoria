ifdef ETYPE_CHECK then
	with type_check
elsedef
	without type_check
end ifdef

include std/datetime.e
include std/dll.e
include std/filesys.e as filesys
include std/io.e
include std/regex.e as regex
include std/text.e
include std/hash.e
include std/search.e as search
include std/seqops.e
include std/sequence.e as stdseq
include std/map.e as map
include std/utils.e
include c_decl.e
include c_out.e
include error.e
include global.e
include platform.e
include pathopen.e
include reswords.e
include msgtext.e
include places.e
include std/math.e as math

constant
	re_include = regex:new(`^[ ]*(public)*[ \t]*include[ \t]+([A-Za-z0-9_/.]+)`)

function find_file(sequence fname)
	sequence inc_dirs = { "." } & Include_paths()
	for i = 1 to length(inc_dirs) do
		if file_exists(inc_dirs[i] & "/" & fname) then
			return inc_dirs[i] & "/" & fname
		end if
	end for

	return 0
end function

function find_all_includes(sequence fname, sequence includes = {})
	sequence lines = read_lines(fname)

	for i = 1 to length(lines) do
		object m = regex:matches(re_include, lines[i])
		if sequence(m) then
			object full_fname = find_file(m[3])
			if sequence(full_fname) then
				if eu:find(full_fname, includes) = 0 then
					includes &= { full_fname }
					includes = find_all_includes(full_fname, includes)
				end if
			end if
		end if
	end for

	return includes
end function

export function quick_has_changed(sequence fname)
	object d1 = file_timestamp(output_dir & build_file_name(filebase(fname)) & ".bld")

	if atom(d1) then
		return 1
	end if

	sequence all_files = append(find_all_includes(fname), fname)
	for i = 1 to length(all_files) do
		object d2 = file_timestamp(all_files[i])
		if atom(d2) then
			return 1
		end if
		if datetime:diff(d1, d2) > 0 then
			return 1
		end if
	end for

	return 0
end function

--****
-- = buildsys.e
--
-- Deals with writing files for various build systems:
--   * Makefile - full
--   * Makefile - partial (for inclusion into a parent Makefile)
--   * None
--

export enum
	--**
	-- No build system will be written (C/H files written only).

	BUILD_NONE = 0,

	--**
	-- Makefile containing only ##PRGNAME_SOURCES## and ##PRGNAME_OBJECTS##
	-- Makefile that is for inclusion into a parent Makefile.

	BUILD_MAKEFILE_PARTIAL,

	--**
	-- A full Makefile project suitable for building the resulting project
	-- entirely.

	BUILD_MAKEFILE_FULL,

	--**
	-- build directly from the translator

	BUILD_DIRECT

--**
-- Build system type. This defaults to the BUILD_DIRECT

export integer build_system_type = BUILD_DIRECT

--**
-- Known/Supported compiler types

export enum
	COMPILER_UNKNOWN = 0,
	COMPILER_GCC

--**
-- Compiler type flag for this invocation

export integer compiler_type = COMPILER_UNKNOWN

--**
-- Prefix for the compiler and other related binaries.
export sequence compiler_prefix = ""

--**
-- When true, compile and link with "zig cc", a gcc-compatible driver.
export integer use_zig = 0

-- Translated C still relies on pre-C99 features that clang rejects by default.
constant ZIG_CFLAGS = " -Wno-error=implicit-function-declaration -Wno-error=implicit-int" &
	" -Wno-error=int-conversion -Wno-error=incompatible-pointer-types -Wno-error=return-type"

--**
-- Compiler directory (only used for a few compilers)

export sequence compiler_dir = ""

--**
-- Resulting executable names
-- exe_name[D_NAME] is what we show to the user in error and warning messages
-- exe_name[D_ALTNAME] is what we show to the compiler in command scripts
-- both of these names open to the same data.
-- 
export sequence exe_name = repeat("", math:max(D_NAME&D_ALTNAME))

--**
-- Resource file to link into executable
-- rc_file[D_NAME] is the passed name
-- rc_file[D_ALTNAME] is what is passed to the command line tools
-- which is possibily a different form but will always point to the
-- same data as rc_file[D_NAME]
export sequence rc_file = repeat("", math:max(D_NAME&D_ALTNAME))

--**
-- Compiled resource file
-- res_file[D_NAME] is the passed name
-- res_file[D_ALTNAME] is what is passed to the command line tool
-- which is possibily a different form but will always point to the
-- same data as res_file[D_NAME]

export sequence res_file = rc_file

--**
-- Maximum C file size before splitting the file into multiple chunks

export integer max_cfile_size = 100_000

--**
-- Calculated value for detecting when c files have changed

atom cfile_check = 0

--**
-- Optional flags to pass to the compiler

export sequence cflags = ""

--**
-- Optional flags to append to default compiler options

export sequence extra_cflags = ""

--**
-- Optional flags to pass to the linker

export sequence lflags = ""

--**
-- Optional flags to append to default linker options

export sequence extra_lflags = ""

--**
-- Force the build of even up-to-date source files

export integer force_build = 0

--**
-- Output directory was a system generated name, remove when done

export integer remove_output_dir = 0

--**
-- Use the -mno-cygwin flag with MinGW.
export integer mno_cygwin = 0

enum SETUP_CEXE, SETUP_CFLAGS, SETUP_LEXE, SETUP_LFLAGS, SETUP_OBJ_EXT, SETUP_EXE_EXT,
	SETUP_LFLAGS_BEGIN, SETUP_RC_COMPILER, SETUP_RUNTIME_LIBRARY

--**
-- Calculate a checksum to be used for detecting changes to generated c files.
export procedure update_checksum( object raw_data )
	cfile_check = xor_bits(cfile_check, hash( raw_data, stdhash:HSIEH32))
end procedure

--**
-- Writes the checksum to the file and resets the checksum to zero.
export procedure write_checksum( integer file )
	printf( file, "\n// 0x%08x\n", cfile_check )
	cfile_check = 0
end procedure

-- searches for the file name needle in a list of files
-- returned by dir().  First a case-sensitive search and
-- then a case-insensitive search.  To handle the case when
-- we use case-sensitive file systems under WINDOWS
function find_file_element(sequence needle, sequence files)
	for j = 1 to length(files) do
		if equal(files[j][D_NAME],needle) then
			return j
		end if
	end for
	for j = 1 to length(files) do
		if equal(lower(files[j][D_NAME]),lower(needle)) then
			return j
		end if
	end for
	-- check to see if it is already a short name
	for j = 1 to length(files) do
		if equal(lower(files[j][D_ALTNAME]),lower(needle)) then
			return j
		end if
	end for
	return 0
end function

-- A pattern for valid file seperators
ifdef WINDOWS then
    constant slash_pattern = regex:new(`[\\/]`) 
elsedef
    constant slash_pattern = regex:new("/")
end ifdef
constant quote_pattern = regex:new("[\"\'`]")
constant space_pattern = regex:new(" ")
-- cannot use SLASHES here because
-- we need the colon to be left in the list.

-- Change paths and filenmames into values that do not have
-- any spaces.  In Windows this means to use the short-name.   
-- In UNIX, this should return the same path, but with spaces
-- preceeded with backslashes.
-- This is a work-around for any command line
-- but it could also be needed for any compiler and environment
-- that is using spaces and build_commandline() will not work 
-- in place of this.
--
-- Now, we will say that a folder is adjusted if it undergoes the
-- above transformation.  
--
-- An ancestor directory of a file or directory, is a either a parent of the 
-- the said file or a parent of another ancestor.
--
-- Return Value:
--
-- If the path passed in does exist, the entire passed parameter is
-- adjusted as described above.
--
-- If the path passed in doesn't exist but an ancestor directory does,
-- that ancestor is adjusted in the return value and the non-existent
-- version is left unchanged. That part, and any part without a short name,
-- can still contain spaces, so pass the result through quote_argument().
--
-- Examples:
--
-- Consider: 
-- <eucode>
--  x = adjust_for_command_line_passing(`C:\Program Files\Euphoria\winlib-70.1`)
-- </eucode>
--
-- Suppose 'C:\Program Files\Euphoria' exists but not
-- 'C:\Program Files\Euphoria\winlib-70.1'.  Now, winlib-70.1 contains no
-- no spaces.  x probably will be "C:\Progra~1\EUPHORIA\winlib-70.1".  This
-- string will allow access to the same as the passed path.
--
-- Suppose this is run on a Spanish distribution of Windows where 
-- 'C:\Program Files' does not exist.  x will be the path unchanged, except
-- for its slashes.
--
-- 
export function adjust_for_command_line_passing(sequence long_path)
-- UNIX hands things to programs as an array of strings
-- so all we need to do is protect it from the shell.  This should
-- just return what is passed in the UNIX case.
--
-- WINDOWS sends all parameters as one string so and programs have to 
-- split the command line string up itself.  So, we need this
-- for programs that do not use escape characters for spaces.
	integer slash
	if compiler_type = COMPILER_GCC then
		slash = '/'
	else
		slash = SLASH
	end if
	ifdef UNIX then
		return long_path
	elsifdef WINDOWS then
		long_path = regex:find_replace(quote_pattern, long_path, "")
		sequence longs = regex:split( slash_pattern, long_path )
		if length(longs)=0 then
			return long_path
		end if
		sequence short_path = longs[1] & slash
		for i = 2 to length(longs) do
			object files = dir(short_path)
			integer file_location = 0
			if sequence(files) then
				file_location = find_file_element(longs[i], files)
			end if
			if file_location then
				if sequence(files[file_location][D_ALTNAME]) then
					short_path &= files[file_location][D_ALTNAME]
				else
					short_path &= files[file_location][D_NAME]
				end if
				short_path &= slash
			else
				short_path &= longs[i] & slash
			end if
		end for -- i
		if short_path[$] = slash then
			short_path = short_path[1..$-1]
		end if
		return short_path
	end ifdef
end function

--**
-- Quote a command-line argument if it contains a space.
function quote_argument(sequence arg)
	if not eu:find(' ', arg) then
		return arg
	end if
	ifdef UNIX then
		-- system_exec() runs a shell
		return "'" & search:match_replace("'", arg, `'\''`) & "'"
	elsedef
		return '"' & arg & '"'
	end ifdef
end function

function adjust_for_build_file(sequence long_path)
	sequence short_path = adjust_for_command_line_passing(long_path)
	if compiler_type = COMPILER_GCC and build_system_type != BUILD_DIRECT and TWINDOWS then
		return windows_to_mingw_path(short_path)
	else
		return short_path
	end if
end function

--**
-- The zig that comes with a release, in the folder zig beside bin, or "" when
-- there is none.
function included_zig()
	sequence path = filesys:canonical_path(get_eudir() & SLASH & "zig" & SLASH & "zig")
	ifdef WINDOWS then
		path &= ".exe"
	end ifdef
	if file_exists(path) then
		return path
	end if
	return ""
end function

--**
-- The command that runs zig: the included one, or else the one on PATH.
function zig_command()
	sequence path = included_zig()
	if length(path) then
		return quote_argument(adjust_for_build_file(path))
	end if
	return "zig"
end function

--**
-- The first program takes longer, because zig builds its C library then. Say so,
-- or neuc seems to hang. zig keeps what it builds in this folder.
procedure explain_first_build()
	object cache = getenv("ZIG_GLOBAL_CACHE_DIR")
	if atom(cache) then
		ifdef WINDOWS then
			cache = getenv("LOCALAPPDATA")
		elsedef
			cache = getenv("XDG_CACHE_HOME")
			if atom(cache) then
				cache = getenv("HOME")
				if sequence(cache) then
					cache &= "/.cache"
				end if
			end if
		end ifdef
		if atom(cache) then
			return
		end if
		cache &= SLASH & "zig"
	end if
	if not file_exists(cache) then
		puts(1, "The first program takes longer, while Zig prepares its libraries\n")
	end if
end procedure

--**
-- Setup the build environment. This includes things such as the
-- compiler/linker executable, c flags, linker flags, debug settings,
-- etc...

function setup_build()
	sequence
		c_exe   = "",
		c_flags = "",
		l_exe   = "",
		l_flags = "",
		obj_ext = "",
		exe_ext = "",
		l_flags_begin = "",
		rc_comp = "",
		l_names,
		l_ext,
		t_slash

	if dll_option
	and length( user_pic_library ) > 0
	and not TWINDOWS then
		user_library = user_pic_library
	end if
	
	if length(user_library) = 0 then
		if debug_option then
			l_names = { "eudbg", "eu" }
		else
			l_names = { "eu", "eudbg" }
		end if

		-- We assume the platform the compiler will **build on** is the same
		-- as the platform the compiler will **build for*.
		if TUNIX or compiler_type = COMPILER_GCC then
			l_ext = "a"
			t_slash = "/"
			if dll_option and not TWINDOWS then
				for i = 1 to length( l_names ) do
					-- use the -fPIC compiled library
					l_names[i] &= "so"
				end for
			end if
		elsif TWINDOWS then
			l_ext = "lib"
			t_slash = "\\"
		end if

		object eudir = get_eucompiledir()
		if not file_exists(eudir) then
			printf(2,"Supplied directory \'%s\' is not a valid EUDIR\n",{get_eucompiledir()})
			abort(1)
		end if
		for tk = 1 to length(l_names) label "translation kind" do
			user_library = eudir & sprintf("%sbin%s%s.%s",{t_slash, t_slash, l_names[tk],l_ext})
			if TUNIX or compiler_type = COMPILER_GCC then
				ifdef UNIX then
					sequence locations = { "/usr/local/lib/%s.a", "/usr/lib/%s.a"}
					if match( "/share/euphoria", eudir ) then
						-- EUDIR probably not set, look in /usr/local/lib or /usr/lib
						for i = 1 to length(locations) do
							if file_exists( sprintf(locations[i],{l_names[tk]}) ) then
								user_library = sprintf(locations[i],{l_names[tk]})
								exit "translation kind"
							end if
						end for
					end if
				end ifdef -- The translation or interpretation of the translator
				          -- is done on a UNIX computer
			end if -- compiling for UNIX and/or with GCC
			if file_exists(user_library) then
				exit "translation kind"
			end if
		end for -- tk
	end if -- user_library = 0
	user_library = adjust_for_build_file(user_library)
	
	if TWINDOWS then
		c_flags &= " -DEWINDOWS"
		
		if dll_option then
			exe_ext = ".dll"
		else
			exe_ext = ".exe"
		end if
	elsif TOSX then
		if dll_option then
			exe_ext = ".dylib"
		end if
	else
		if dll_option then
			exe_ext = ".so"
		end if
	end if

	object compile_dir = get_eucompiledir()
	if not file_exists(compile_dir) then
		printf(2,"Couldn't get include directory '%s'",{get_eucompiledir()})
		abort(1)
	end if
	
--	integer bits = 32
--	if TX86_64 then
--		bits = 64
--	end if
	
	switch compiler_type do
		case COMPILER_GCC then
			if use_zig then
				-- Without -mcpu, zig cc builds for the CPU it runs on, and the
				-- program crashes on an older one. The link needs it too: zig
				-- builds its C library then. -extra-cflags -mcpu=native undoes it.
				c_exe = zig_command() & " cc -mcpu=baseline"
				l_exe = c_exe
			else
				c_exe = compiler_prefix & "gcc"
				l_exe = compiler_prefix & "gcc"
			end if
			obj_ext = "o"

			sequence m_flag = ""
			if TX86_64 then
				m_flag = "-m64"
			elsif TX86 then
				m_flag = "-m32"
		--	if not TARM then
		--		-- current gcc for ARM does not support -m32
		--		m_flag = sprintf( "-m%d", bits )
			end if
			
			if TWINDOWS then
				m_flag &= " -lws2_32"
			end if
			
			-- compiling object flags
			if debug_option then
				c_flags &= " -g3 -gdwarf-4"
			else
				c_flags &= " -fomit-frame-pointer"
			end if

			if dll_option and not TWINDOWS then
				c_flags &= " -fPIC"
			end if

			if use_zig then
				-- no -ffast-math: clang then assumes no infinities or NaNs,
				-- which Euphoria's inf/nan handling depends on
				-- -ffp-contract=off: a product and a sum are rounded one by one,
				-- as the interpreter does it
				-- -jump-threading-...=0: with jump threading, clang 22 can take a
				-- sum for never negative and give 0 for floor(x + x / 2). See tests/t_clang.e.
				c_flags &= sprintf(" -c -w -fsigned-char -O2 -ffp-contract=off -mllvm -jump-threading-threshold=0 -mllvm -jump-threading-phi-threshold=0 %s %s%s",
						{ m_flag, quote_argument("-I" & adjust_for_build_file(get_eucompiledir())), ZIG_CFLAGS })
			else
				c_flags &= sprintf(" -c -w -fsigned-char -O2 -ffp-contract=off %s %s",
						{ m_flag, quote_argument("-I" & adjust_for_build_file(get_eucompiledir())) })
			end if
			
			if TWINDOWS and mno_cygwin then
				-- we must use this compile flag here to ensure that we load the MINGW include
				-- files when compiling under a cygwin environment.
				c_flags &= " -mno-cygwin"
			end if

			if build_system_type != BUILD_DIRECT then
				l_flags = sprintf( " $(RUNTIME_LIBRARY) %s", { m_flag })
			else
				l_flags = sprintf( " %s %s",
								   { quote_argument(adjust_for_command_line_passing( user_library )), m_flag })
			end if

			if dll_option then
				l_flags &= " -shared "
			end if

			if TLINUX then
				l_flags &= " -ldl -lm"
			elsif TBSD then
				l_flags &= " -lm"
			elsif TWINDOWS then
				if mno_cygwin then
					-- we must use this option to avoid linking to the cygwin dll.
					l_flags &= " -mno-cygwin"
				end if				
				if not con_option then
					-- we must use this flag to prevent a new console from appearing
					-- when running this program from explorer (the GUI).
					-- Not -mwindows, which zig cc ignores. gcc takes this too.
					l_flags &= " -Wl,--subsystem,windows"
				end if
			end if
			
			-- input/output
			if use_zig then
				-- "-" for the options: a makefile's shell may be MSYS, which
				-- rewrites "/fo" into a path. gnu: zig's own Windows headers,
				-- even where Microsoft's are installed. 65001: UTF-8.
				-- A resource file has SRCDIR outside quotes, where a path may not
				-- have a space or a "~". So it is ".", which -i finds.
				rc_comp = zig_command() & " rc -:auto-includes gnu -c 65001 -d SRCDIR=. -i " &
					quote_argument(adjust_for_build_file(current_dir())) & " -fo [2] -- [1]"
			else
				rc_comp = compiler_prefix & "windres -DSRCDIR=\"" & adjust_for_build_file(current_dir()) & "\" [1] -O coff -o [2]"
			end if
			
		case else
			CompileErr(COMPILER_IS_UNKNOWN)
	end switch

	if length(cflags) then
		-- if the user supplied flags, use those instead
		c_flags = cflags
	end if

	if build_system_type = BUILD_DIRECT and not debug_option then
		-- for places.e. This does not change the machine code. It comes first, so
		-- that -cflags can ask for more.
		c_flags = " -gdwarf-4 -g1" & c_flags
	end if

	if uses_try then
		c_flags &= " -fexceptions" -- see be_unwind.c
	end if

	if length(extra_cflags) then
		c_flags &= " " & extra_cflags
	end if

	if length(lflags) then
		l_flags = lflags
		l_flags_begin = ""
	end if

	if use_zig and (uses_try or not TWINDOWS) then
		l_flags &= " -lunwind"
	end if

	if length(extra_lflags) then
		l_flags &= " " & extra_lflags
	end if

	return { 
		c_exe, c_flags, l_exe, l_flags, obj_ext, exe_ext, l_flags_begin, rc_comp, user_library
	}
end function

--**
-- Ensure exe_name[D_ALTNAME] contains data, if not use the source file's name

procedure ensure_exename(sequence ext)
	if length(exe_name[D_ALTNAME]) = 0 then
		exe_name[D_NAME] = current_dir() & SLASH & program_name & ext
		exe_name[D_ALTNAME] = adjust_for_command_line_passing(exe_name[D_NAME])
	end if
end procedure

-- The output file's path for the linker, unquoted. This is not the short name:
-- linking to that would replace "my prog.exe" by a file called MYPROG~1.EXE.
function linker_exename()
	ifdef WINDOWS then
		-- MINGW requires forward slashes
		return search:match_replace(`\`, exe_name[D_NAME], "/")
	elsedef
		return exe_name[D_NAME]
	end ifdef
end function

constant CONTCHAR = '\\'
-- A makefile has the line ends of the system it is for, so its file is in binary mode.
procedure put(integer fh, sequence text, sequence values = {})
	if length(values) then
		text = sprintf(text, values)
	end if
	puts(fh, seqops:text_to_bytes(text))
end procedure

procedure write_makefile_srcobj_list(integer fh)
	put(fh, "%s_SOURCES =", { upper(file0) })
	for i = 1 to length(generated_files) do
		if generated_files[i][$] = 'c' then
			if i > 1 then
				put(fh, " %s%s\t", { CONTCHAR, HOSTNL }  )
			end if
			put(fh, " " & generated_files[i])
		end if
	end for
	put(fh, HOSTNL)

	put(fh, "%s_OBJECTS =", { upper(file0) })
	integer file_count = 0
	for i = 1 to length(generated_files) do
		if match(".o", generated_files[i]) then
			if file_count then
				put(fh, " %s%s\t", { CONTCHAR, HOSTNL }  )
			end if
			file_count += 1
			put(fh, " " & generated_files[i])
		end if
	end for
	put(fh, HOSTNL)

	put(fh, "%s_GENERATED_FILES = ", { upper(file0) })
	for i = 1 to length(generated_files) do
		if i > 1 then
			put(fh, " %s%s\t", { CONTCHAR, HOSTNL }  )
		end if
		put(fh, " " & generated_files[i])
	end for
	put(fh, HOSTNL)
end procedure

--** 
-- Convert to Mingw/Cygwin style from Windows style path
-- Windows OS accepts forward slashes as back-slashes but
-- be careful not to pass this into file_exists() and friends
-- for it could cause problems with some older versions of
-- Windows.
function windows_to_mingw_path(sequence s)
	ifdef TEST_FOR_WIN9X_ON_MING then
		-- Define the above word, to make sure we are not
		-- passing ming like paths to OS functions like file_exists().
		-- Normally, these will pass anyway but not in all Windows versions,
		-- this conversion breaks this yet it also breaks cygwin so
		-- we leave this off in production.
		if length(s)>3 and s[2] = ':' and eu:find(s[3],"/\\") then
			s = '/' & s[1] & '/' & s[4..$]
		end if
	end ifdef
	return search:find_replace('\\',s,'/')
end function

--**
-- Write a full Makefile

procedure write_makefile_full()
	sequence settings = setup_build()

	ensure_exename(settings[SETUP_EXE_EXT])

	-- make's shell would drop the "\"
	sequence
		rc = windows_to_mingw_path(rc_file[D_ALTNAME]),
		res = quote_argument(windows_to_mingw_path(res_file[D_ALTNAME]))

	integer fh = open(output_dir & file0 & ".mak", "wb")

	put(fh, "CC     = %s" & HOSTNL, { settings[SETUP_CEXE] })
	put(fh, "CFLAGS = %s" & HOSTNL, { settings[SETUP_CFLAGS] })
	put(fh, "LINKER = %s" & HOSTNL, { settings[SETUP_LEXE] })
	
	put(fh, "LFLAGS = %s" & HOSTNL, { settings[SETUP_LFLAGS] })

	write_makefile_srcobj_list(fh)
	put(fh, HOSTNL)

	put(fh, "RUNTIME_LIBRARY=%s\n", { settings[SETUP_RUNTIME_LIBRARY] } )
	put(fh, "%s: $(%s_OBJECTS) $(RUNTIME_LIBRARY) %s " & HOSTNL, {
		search:match_replace(" ", linker_exename(), `\ `), upper(file0),
		search:match_replace(" ", rc, `\ `) })
	if length(rc) then
		put(fh, text:format("\t" & settings[SETUP_RC_COMPILER] & HOSTNL, { quote_argument(rc), res }))
	end if
	put(fh, "\t$(LINKER) -o %s $(%s_OBJECTS) %s $(LFLAGS)" & HOSTNL, {
		quote_argument(linker_exename()), upper(file0), res })
	put(fh, HOSTNL)
	put(fh, ".PHONY: %s-clean %s-clean-all" & HOSTNL, { file0, file0 })
	put(fh, HOSTNL)
	put(fh, "%s-clean:" & HOSTNL, { file0 })
	put(fh, "\trm -rf $(%s_OBJECTS) %s" & HOSTNL, { upper(file0), res })
	put(fh, HOSTNL)
	put(fh, "%s-clean-all: %s-clean" & HOSTNL, { file0, file0 })
	put(fh, "\trm -rf $(%s_SOURCES) %s %s" & HOSTNL, { upper(file0), res, quote_argument(linker_exename()) })
	put(fh, HOSTNL)
	put(fh, "%.o: %.c" & HOSTNL)
	put(fh, "\t$(CC) $(CFLAGS) $*.c -o $*.o" & HOSTNL)
	put(fh, HOSTNL)

	close(fh)
end procedure

--**
-- Write a partial Makefile

procedure write_makefile_partial()
	sequence settings = setup_build()
	integer fh = open(output_dir & file0 & ".mak", "wb")

	write_makefile_srcobj_list(fh)

	close(fh)
end procedure

--**
-- Build the translated code directly from this process. If the compiler or the
-- linker fails, this ends the translator with exit status 1.

-- Puts the C libraries of the project's packages next to the program, where open_dll()
-- looks for them. neupkg gets those of the system that it runs on.
procedure copy_libraries()
	sequence folder = packages_folder()
	if length(folder) = 0 or IWINDOWS != TWINDOWS or IOSX != TOSX or ILINUX != TLINUX then
		return
	end if
	folder &= ".libraries"
	object files = dir(folder)
	if atom(files) then
		return
	end if
	sequence target = dirname(canonical_path(linker_exename()))
	for i = 1 to length(files) do
		if eu:find('d', files[i][D_ATTRIBUTES]) then
			continue
		end if
		if not copy_file(folder & SLASH & files[i][D_NAME], target & SLASH & files[i][D_NAME], 1) then
			printf(2, "Could not copy %s to %s\n", {folder & SLASH & files[i][D_NAME], target})
		elsif not silent then
			printf(1, "Copied %s, which has to stay next to the program\n", {files[i][D_NAME]})
		end if
	end for
end procedure

export procedure build_direct(integer link_only=0, sequence the_file0="")
	if length(the_file0) then
		program_name = filebase(the_file0)
		file0 = build_file_name(program_name)
	end if
	sequence cmd, objs = "", settings = setup_build(), cwd = current_dir()
	integer status = 0

	ensure_exename(settings[SETUP_EXE_EXT])

	if not link_only and not silent then
		ShowMsg(1, COMPILING_WITH_1, {iif(use_zig, "zig cc", "GCC")})
		if use_zig then
			explain_first_build()
		end if
	end if

	if sequence(output_dir) and length(output_dir) > 0 then
		chdir(output_dir)
	end if

	sequence link_files = {}

	-- One zig cc command compiles the C files in parallel and links them. The
	-- names go in a response file: Windows limits a command's length. -keep
	-- needs the object files, for linking again later.
	integer one_command = use_zig and not link_only and not keep
	sequence response_file = file0 & ".rsp"
	integer keep_files = keep

	if one_command then
		for i = 1 to length(generated_files) do
			if generated_files[i][$] = 'c' then
				link_files = append(link_files, generated_files[i])
			end if
		end for
		write_lines(response_file, link_files)
		-- "-c" would stop before linking
		objs = search:match_replace(" -c ", " " & settings[SETUP_CFLAGS] & " ", " ") & "@" & response_file
	elsif not link_only then
		for i = 1 to length(generated_files) do
			if generated_files[i][$] = 'c' then
				cmd = sprintf("%s %s %s", { settings[SETUP_CEXE], settings[SETUP_CFLAGS],
					generated_files[i] })
				if use_zig then
					-- zig cc names Windows objects .obj; the link step expects .o
					cmd &= " -o " & filebase(generated_files[i]) & ".o"
				end if

				link_files = append(link_files, generated_files[i])

				if not silent then
					atom pdone = 100 * (i / length(generated_files))
					if not verbose then
						-- disabled until ticket:59 can be fixed
						-- results in longer build times, but output is correct
						if 0 and outdated_files[i] = 0 and force_build = 0 then
							ShowMsg(1, SKIPPING__130_2_UPTODATE, { pdone, generated_files[i] })
							continue
						else
							ShowMsg(1, COMPILING_130_2, { pdone, generated_files[i] })
						end if
					else
						ShowMsg(1, COMPILING_130_2, { pdone, cmd })
					end if

				end if

				status = system_exec(cmd, 0)
				if status != 0 then
					ShowMsg(2, COULDNT_COMPILE_FILE_1, { generated_files[i] })
					ShowMsg(2, STATUS_1_COMMAND_2, { status, cmd })
					goto "build_direct_cleanup"
				end if
			elsif match(".o", generated_files[i]) then
				objs &= " " & generated_files[i]
			end if
		end for
	else
		object files = read_lines(file0 & ".bld")
		for i = 1 to length(files) do
			objs &= " " & filebase(files[i]) & "." & settings[SETUP_OBJ_EXT]
		end for
	end if

	if keep and not link_only and length(link_files) then
		write_lines(file0 & ".bld", link_files)
	elsif keep = 0 then
		-- Delete a .bld file that may be left over from a previous -keep invocation
		delete_file(file0 & ".bld")
	end if

	-- For MinGW the RC file gets compiled to a .res file and then put in the normal link line
	if length(rc_file[D_ALTNAME]) and length(settings[SETUP_RC_COMPILER]) and compiler_type = COMPILER_GCC then
		cmd = text:format(settings[SETUP_RC_COMPILER], {
			quote_argument(rc_file[D_ALTNAME]), quote_argument(res_file[D_ALTNAME]) })
		status = system_exec(cmd, 0)
		if status != 0 then
			ShowMsg(2, UNABLE_TO_COMPILE_RESOURCE_FILE_1, { rc_file[D_NAME] })
			ShowMsg(2, STATUS_1_COMMAND_2_A, { status, cmd })
			
			goto "build_direct_cleanup"
		end if
	end if

	switch compiler_type do
		case COMPILER_GCC then
			cmd = sprintf("%s -o %s %s %s %s", { 
				settings[SETUP_LEXE],
				quote_argument(linker_exename()),
				objs, 
				quote_argument(res_file[D_ALTNAME]),
				settings[SETUP_LFLAGS]
			})
			
		case else
			ShowMsg(2, UNKNOWN_COMPILER_TYPE_1, { compiler_type })
			status = 1
			
			goto "build_direct_cleanup"
	end switch

	if not silent then
		if one_command then
			printf(1, "Compiling %d C files\n", { length(link_files) })
		end if
		if not verbose then
			ShowMsg(1, LINKING_100_1, { abbreviate_path(exe_name[D_NAME]) })
		else
			ShowMsg(1, LINKING_100_1, { cmd })
		end if
	end if

	status = system_exec(cmd, 0)
	if status != 0 then
		ShowMsg(2, UNABLE_TO_LINK_1, { exe_name[D_NAME] })
		ShowMsg(2, STATUS_1_COMMAND_2_A, { status, cmd })
		if one_command then
			-- zig stops at the first error, while its other compiles still
			-- read these files
			keep_files = 1
			printf(2, "The C files are in %s\n", { current_dir() })
		end if
		
		goto "build_direct_cleanup"
	end if
	add_places(linker_exename(), debug_option)
	copy_libraries()
	
label "build_direct_cleanup"
	if one_command and not keep_files then
		delete_file(response_file)
	end if

	if keep_files = 0 then
		for i = 1 to length(generated_files) do
			if verbose then
				ShowMsg(1, DELETING_1, { generated_files[i] })
			end if
			delete_file(generated_files[i])
		end for
		
		if length(res_file[D_ALTNAME]) then
			delete_file(res_file[D_ALTNAME])
		end if

		if remove_output_dir then
			chdir(cwd)

			-- remove the trailing slash
			if not remove_directory(output_dir) then
				ShowMsg(2, COULD_NOT_REMOVE_DIRECTORY_1, { abbreviate_path(output_dir) })
			end if
		end if
	end if

	chdir(cwd)

	if status != 0 then
		Cleanup(1)
	end if
end procedure

procedure web_error(sequence text)
	puts(2, text & "\n")
	abort(1)
end procedure

function web_library()
-- the folder that "make web-library" made
	sequence folder
	if length(user_library) then
		folder = user_library
		if file_type(folder) != FILETYPE_DIRECTORY then
			folder = dirname(folder) & SLASH & "web"
		end if
	else
		folder = get_eucompiledir() & SLASH & "bin" & SLASH & "web"
	end if
	folder = canonical_path(folder)
	if not file_exists(folder & SLASH & "routines.txt") then
		web_error("-web needs its own library, and there is none in\n  " & folder &
			"\nIn Neuphoria's source folder, \"make web-library\" builds it; docs/web.txt\n" &
			"tells what it needs. -lib names another folder.")
	end if
	return search:match_replace(`\`, folder, "/")
end function

export procedure check_web()
-- finds mistakes before the program is translated
	if build_system_type != BUILD_DIRECT then
		return
	end if
	sequence library = web_library()
	for i = 1 to length(web_files) do
		if not file_exists(web_files[i]) then
			web_error("-pack: there is no " & web_files[i])
		end if
	end for
end procedure

function emcc_command()
	object sdk = getenv("EMSDK")
	sequence name = "emcc"
	ifdef WINDOWS then
		name = "emcc.exe"
	end ifdef
	if sequence(sdk) then
		sequence path = sdk & SLASH & "upstream" & SLASH & "emscripten" & SLASH & name
		if file_exists(path) then
			return quote_argument(path)
		end if
	end if
	return "emcc"
end function

function linked_routines(sequence library)
-- the C routines of raylib and raygui that the program may call
	sequence named = {}, found = {}, always = {}
	for i = 1 to length(web_routines) do
		-- raylib.e's constant for InitWindow is InitWindow_, and the translator
		-- made it InitWindow__123
		named = append(named, text:trim_tail(text:trim_tail(web_routines[i], "0123456789"), "_"))
	end for
	-- A program can name a routine itself. Then it is somewhere in quotes. The
	-- files that come with Neuphoria do not, but have such names in examples.
	sequence own = search:match_replace(`\`, canonical_path(get_eucompiledir()), "/") & "/include/"
	for i = 1 to length(known_files) do
		sequence path = search:match_replace(`\`, canonical_path(known_files[i]), "/")
		if not search:begins(own, path) then
			object code = read_file(known_files[i])
			if sequence(code) and (match("raylib", code) or match("raygui", code)) then
				named &= stdseq:split(code, '"')
			end if
		end if
	end for
	map:map wanted = map:new()
	for i = 1 to length(named) do
		map:put(wanted, named[i], 1)
	end for
	object names = read_lines(library & "/routines.txt")
	for i = 1 to length(names) do
		if search:ends(" ...", names[i]) then
			-- raylib.e reaches those with any number of arguments in another way
			always = append(always, names[i][1..$-4])
			names[i] = names[i][1..$-4]
			if map:has(wanted, names[i]) then
				found = append(found, names[i])
			end if
		elsif map:has(wanted, names[i]) then
			found = append(found, names[i])
		end if
	end for
	if length(found) then
		for i = 1 to length(always) do
			if not eu:find(always[i], found) then
				found = append(found, always[i])
			end if
		end for
	end if
	return found
end function

function web_pack(sequence program_folder)
-- emcc's options for the files that go with the program. It finds them where
-- they are on this computer, seen from the program's own folder.
	sequence options = {}
	for i = 1 to length(web_files) do
		sequence path = canonical_path(web_files[i])
		if path[$] = SLASH then
			path = path[1..$-1]
		end if
		if not search:begins(program_folder, path) then
			web_error("-pack: " & web_files[i] & " is not in the program's folder,\n  " & program_folder)
		end if
		sequence inside = path[length(program_folder)+1..$]
		-- "@" separates the two names
		options = append(options, "--preload-file")
		options = append(options, search:match_replace("@", search:match_replace(`\`, path, "/"), "@@") &
			"@/" & search:match_replace("@", search:match_replace(`\`, inside, "/"), "@@"))
	end for
	return options
end function

function response_argument(sequence arg)
	return `"` & search:match_replace(`"`, search:match_replace(`\`, arg, `\\`), `\"`) & `"`
end function

procedure build_web()
-- -web: a folder with index.html, game.js, game.wasm and, with -pack, game.data
	sequence library = web_library(), emcc = emcc_command(), cwd = current_dir()
	sequence folder, program_folder = dirname(canonical_path(known_files[1])) & SLASH
	if length(exe_name[D_NAME]) then
		folder = exe_name[D_NAME]
	else
		folder = cwd & SLASH & program_name & "-web"
	end if
	folder = canonical_path(folder)
	if file_type(folder) = FILETYPE_FILE then
		web_error(folder & " is a file. -web makes a folder")
	end if
	sequence pack = web_pack(program_folder)
	if file_type(folder) != FILETYPE_DIRECTORY and not create_directory(folder) then
		web_error("Couldn't make the folder " & folder)
	end if
	sequence names = {"game.js", "game.wasm", "game.data", "index.html"}
	for i = 1 to length(names) do
		-- of an earlier build
		delete_file(folder & SLASH & names[i])
	end for

	if length(output_dir) then
		chdir(output_dir)
	end if
	sequence routines = linked_routines(library), table = {
		"/* as web/linked.h has it */",
		"struct neu_linked { const char *name; void *address; void (*call)(void *, void **); };"}
	for i = 1 to length(routines) do
		table = append(table, "extern const struct neu_linked neu_c_" & routines[i] & ";")
	end for
	table = append(table, "const struct neu_linked *const neu_linked_routines[] = {")
	for i = 1 to length(routines) do
		table = append(table, "\t&neu_c_" & routines[i] & ",")
	end for
	table &= {"\t0", "};", sprintf("const int neu_linked_count = %d;", length(routines))}
	write_lines("web-routines.c", table)
	-- the page shows the text of a program without a window
	write_lines("web-page.js", {sprintf("Module.showsText = %d;", length(routines) = 0)})

	sequence arguments = {"-O2", "-sMEMORY64=2", "-w", "-fsigned-char", "-ffp-contract=off", "-I" & get_eucompiledir(),
		"-o", folder & SLASH & "game.html"}
	for i = 1 to length(generated_files) do
		if generated_files[i][$] = 'c' then
			arguments = append(arguments, generated_files[i])
		end if
	end for
	arguments = append(arguments, "web-routines.c")
	arguments = append(arguments, library & "/eu.a")
	if length(routines) then
		arguments &= {library & "/raylib.a", "-sUSE_GLFW=3", "-sMIN_WEBGL_VERSION=2", "-sMAX_WEBGL_VERSION=2",
			-- where raylib's JavaScript for sound calls C with addresses
			"-sSIGNATURE_CONVERSIONS=ma_device_process_pcm_frames_playback__webaudio:_p_p," &
			"ma_device_process_pcm_frames_capture__webaudio:_p_p,ma_device__on_notification_unlocked:_p"}
	end if
	-- Asyncify lets a program wait in the middle of its loop, but makes the
	-- routines that may be waiting slower. So it only gets those that lead to a
	-- wait. It cannot see where these lead: see web/linked.c. dynCall_vj is
	-- Emscripten's own, and starts a task.
	arguments &= {"--shell-file", library & "/shell.html", "--pre-js", "web-page.js", "-sASYNCIFY",
		"-sASYNCIFY_IGNORE_INDIRECT", "-sASYNCIFY_ADD=neu_linked_call,neu_web_call" & iif(uses_tasks, ",dynCall_vj", ""),
		"-sALLOW_MEMORY_GROWTH", "-sSTACK_SIZE=1MB", "-sASYNCIFY_STACK_SIZE=262144", "-sEXIT_RUNTIME=1"} & pack
	sequence saved = search:match_replace(`\`, canonical_path(get_eucompiledir()), "/") & "/include/std/savedata.e"
	for i = 1 to length(known_files) do
		if equal(search:match_replace(`\`, canonical_path(known_files[i]), "/"), saved) then
			arguments &= {"--pre-js", library & "/saved.js",
				"-sDEFAULT_LIBRARY_FUNCS_TO_INCLUDE=$FS,$addRunDependency,$removeRunDependency"}
		end if
	end for
	if uses_try then
		-- a routine with a try calls others through JavaScript
		arguments = append(arguments, "-sASYNCIFY_IMPORTS=invoke_*")
	end if
	for i = 1 to length(arguments) do
		arguments[i] = response_argument(arguments[i])
	end for
	write_lines("web.rsp", arguments)
	sequence cmd = emcc & " @web.rsp"
	if length(cflags) then
		cmd &= " " & cflags
	end if
	cmd &= " " & extra_cflags & " " & lflags & " " & extra_lflags
	if not silent then
		printf(1, "Compiling %d C files with Emscripten\n", {length(generated_files)})
	end if
	integer status = system_exec(cmd, 0)
	if status = 0 then
		status = not rename_file(folder & SLASH & "game.html", folder & SLASH & "index.html", 1)
	else
		printf(2, "Emscripten couldn't build the page. The C files are in %s\n" &
			"If there is no emcc on this computer, install Emscripten: docs/web.txt tells how.\n", {current_dir()})
	end if
	if status = 0 and not keep then
		for i = 1 to length(generated_files) do
			delete_file(generated_files[i])
		end for
		names = {"web-routines.c", "web-page.js", "web.rsp"}
		for i = 1 to length(names) do
			delete_file(names[i])
		end for
		chdir(cwd)
		if remove_output_dir then
			remove_directory(output_dir)
		end if
	end if
	chdir(cwd)
	if status != 0 then
		Cleanup(1)
	end if
	if not silent then
		printf(1, "The page is in %s\n", {abbreviate_path(folder)})
	end if
end procedure

--**
-- Call's a write_BUILDSYS procedure based on the compiler setting enum
--
-- See Also:
--   [[:build_system_type]], [[:BUILD_NONE]], [[:BUILD_MAKEFILE_FULL]],
--   [[:BUILD_MAKEFILE_PARTIAL]]
export procedure write_buildfile()
	switch build_system_type do
		case BUILD_MAKEFILE_FULL then
			write_makefile_full()
			
			if not silent then
				sequence make_command = "make -f "

				ShowMsg(1, MSG_1C_FILES_WERE_CREATED, { cfile_count + 2 })
					
				if sequence(output_dir) and length(output_dir) > 0 then
					ShowMsg(1, TO_BUILD_YOUR_PROJECT_CHANGE_DIRECTORY_TO_1_AND_TYPE_23MAK, { output_dir, make_command, file0 })
				else
					ShowMsg(1, TO_BUILD_YOUR_PROJECT_TYPE_12MAK, { make_command, file0 })
				end if
			end if

		case BUILD_MAKEFILE_PARTIAL then
			write_makefile_partial()

			if not silent then
				ShowMsg(1, MSG_1C_FILES_WERE_CREATED, { cfile_count + 2 })
				ShowMsg(1, TO_BUILD_YOUR_PROJECT_INCLUDE_1MAK_INTO_A_LARGER_MAKEFILE_PROJECT, { file0 })
			end if

		case BUILD_DIRECT then
			if TWEB then
				build_web()
				return
			end if
			build_direct()

			if not silent then
				sequence settings = setup_build()
				--ShowMsg(1, TO_RUN_YOUR_PROJECT_TYPE_1, { exe_name[D_NAME] })
			end if

		case BUILD_NONE then
			if not silent then
				ShowMsg(1, MSG_1C_FILES_WERE_CREATED, { cfile_count + 2 })
			end if

			-- Do not write any build file

		case else
			CompileErr(UNKNOWN_BUILD_FILE_TYPE)
	end switch
end procedure
