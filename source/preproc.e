-- (c) Copyright - See License.txt

ifdef ETYPE_CHECK then
	with type_check
elsedef
	without type_check
end ifdef

include std/filesys.e
include std/sequence.e
include std/datetime.e as dt
include std/cmdline.e as cmdline

include global.e
include common.e
include error.e
include pathopen.e

enum PP_EXTENSION, PP_COMMAND, PP_PARAMS

function is_file_newer(sequence f1, sequence f2)
	object d1 = file_timestamp(f1)
	object d2 = file_timestamp(f2)
	
	if atom(d2) then return 1 end if

	if dt:diff(d1, d2) < 0 then
		return 1
	end if

	return 0
end function

--**
-- Add a pre-processor
-- 
-- Parameters:
--   # ##file_ext##: file extension of this pre-processor -or- if command
--	   is zero, file_ext is the pre-processor definition string, i.e.
--	   de,dex:dot4.ex
--	 # ##command##: pre-processor command name
--	 # ##params##: parameters to send to the pre-processor
--	 

public procedure add_preprocessor(sequence file_ext, object command=0, object params=0)
	if atom(command) then
		sequence tmp = split( file_ext, ":")
		file_ext = tmp[1]
		if length(tmp) < 2 or length(tmp[2]) = 0 then
			CompileErr(sprintf("-p needs an ending and a command, as in -p dat:datesub.neu, not -p %s\n",
				{ join(tmp, ":") }),,1)
		end if
		command = tmp[2]
		tmp = tmp[3..$]
		ifdef WINDOWS then
			-- the colon after a drive belongs to the command: dat:C:/tools/datesub.neu
			if length(command) = 1 and length(tmp) and length(tmp[1]) and find(tmp[1][1], `/\`) then
				command &= ":" & tmp[1]
				tmp = tmp[2..$]
			end if
		end ifdef
		if length(tmp) then
			params = join(tmp, ":")
		end if
	end if

	sequence file_exts = split( file_ext, "," )
	
	if atom(params) then
		params = ""
	end if
	
	sequence exts = split(file_ext, ",")
	for i = 1 to length(exts) do
		preprocessors &= { { exts[i], command, params } }
	end for
end procedure 

-- The interpreter that runs a preprocessor: this one, or the one next to neuc. If
-- there is none, the system looks for one in the PATH.
function interpreter()
	sequence folder = dirname(exe_path())
	if length(folder) then
		sequence name = folder & SLASH & "neu"
		ifdef WINDOWS then
			name &= ".exe"
		end ifdef
		if file_exists(name) then
			return canonical_path(name,,TO_SHORT)
		end if
	end if
	return "neu"
end function

--**
-- Pre-process a file based on it's extension and return the new filename.
-- 
-- If no preprocessors exist for the extension or if no preprocessors were
-- defined, then the original filename is returned.
-- 
-- Parameters:
--   # ##fname##: Filename to preprocess
--	 
-- Returns:
--   Post-processed filename
--

public function maybe_preprocess(sequence fname)
	sequence pp = {}

	if length(preprocessors) then
		sequence fext = fileext(fname)

		for i = 1 to length(preprocessors) do
			if equal(fext, preprocessors[i][1]) then
				pp = preprocessors[i]
				exit
			end if
		end for
	end if
		
	if length(pp) = 0 then 
		return fname
	end if
		
	sequence post_fname = filebase(fname) & ".pp." & fileext(fname)
	if length(dirname(fname)) > 0 then
		post_fname = dirname(fname) & SLASH & post_fname
	end if

	if not force_preprocessor then
		if not is_file_newer(fname, post_fname) then
			return post_fname
		end if
	end if
	

	if equal(fileext(pp[PP_COMMAND]), SHARED_LIB_EXT) then
		CompileErr(sprintf("Preprocessor '%s' is a shared library. Neuphoria runs preprocessors as programs: use the source file, or translate it without -dll\n",
			{ pp[PP_COMMAND] }),,1)
	else
		sequence public_cmd_args = {pp[PP_COMMAND]}
		sequence cmd_args = {canonical_path(pp[PP_COMMAND],,TO_SHORT)}
		
		if find(fileext(pp[PP_COMMAND]), {"ex", "neu"}) then
			public_cmd_args = { "neu" } & public_cmd_args
			if batch_job then
				cmd_args = { "-batch" } & cmd_args
			end if
			cmd_args = { interpreter() } & cmd_args
		end if

		cmd_args &= { "-i", canonical_path(fname,,TO_SHORT), "-o", canonical_path(post_fname,,TO_SHORT) }
		public_cmd_args &= { "-i", fname, "-o", post_fname }
		sequence cmd = build_commandline( cmd_args ) & " " & pp[PP_PARAMS]
		sequence pcmd = build_commandline(public_cmd_args) & " " & pp[PP_PARAMS]
		integer result = system_exec(cmd, 2)
		if result != 0 then
			CompileErr(sprintf("Preprocessor command failed (%d): %s\n", { result, pcmd } ),,1)

			Cleanup(1)
		end if
	end if
	
	return post_fname
end function
