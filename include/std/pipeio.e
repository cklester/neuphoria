--****
-- # Running another program and talking to it
--
-- Starts a program, gives it input and reads what it writes, without a window and while it runs. If you
-- only need to run a program and know whether it worked, [`system_exec`] is easier.
--
-- ```
-- include std/pipeio.e
--
-- object p = pipeio:exec("sort", pipeio:create())
-- if atom(p) then
--     puts(2, "cannot start it\n")
--     abort(1)
-- end if
--
-- pipeio:write(p[STDIN], "pear\napple\n")
-- pipeio:close(p[STDIN])                     -- that was all
--
-- while 1 do
--     sequence text = pipeio:read(p[STDOUT], 4096)
--     if length(text) = 0 then
--         exit                               -- it has ended
--     end if
--     puts(1, text)
-- end while
-- pipeio:kill(p)
-- ```
--
-- Write `pipeio:` before the routines, as `close` and others mean something else without it. If you
-- include `std/io.e` too, which has its own `STDIN`, it is `p[pipeio:STDIN]` as well.
--
-- ## What to watch for
--
-- - **Close the input** when you have written everything. Many programs wait for that before they answer.
-- - **Reading waits** until there is something to read, and all your [tasks](task.md) wait with it.
-- - **Both can wait for each other.** The system keeps only some thousands of characters between two
--   programs. If you write a lot while the other program waits for you to read, neither goes on. The same
--   happens if you read only its output while it writes many errors. In the command, `2>&1` sends the
--   errors to the output. On Windows that needs `cmd /c` before the command.
-- - **Call [`kill`] at the end**, also when the program has ended by itself. It gives back what the system
--   keeps for it.
-- - **Lines** from a Windows program end with `"\r\n"`.

namespace pipeio

include std/dll.e
include std/error.e
include std/machine.e
include std/seqops.e

ifdef WINDOWS then
include std/win32/w32dllconst.ew

	constant
		kernel32 = dll:open_dll("kernel32.dll"),
		--iGetExitCodeProcess=define_c_func(kernel32,"GetExitCodeProcess",{C_UINT,C_POINTER},C_INT),
		iCreatePipe = dll:define_c_func(kernel32,"CreatePipe",{dll:C_POINTER, dll:C_POINTER, dll:C_POINTER, dll:C_DWORD},dll:C_BOOL),
		iReadFile = dll:define_c_func(kernel32,"ReadFile",{dll:C_POINTER, dll:C_POINTER, dll:C_DWORD, dll:C_POINTER, dll:C_POINTER}, dll:C_BOOL),
		iWriteFile = dll:define_c_func(kernel32,"WriteFile",{dll:C_POINTER, dll:C_POINTER, dll:C_DWORD, dll:C_POINTER, dll:C_POINTER}, dll:C_BOOL),
		iCloseHandle = dll:define_c_func(kernel32,"CloseHandle",{dll:C_POINTER}, dll:C_BOOL),
		iTerminateProcess=dll:define_c_func(kernel32,"TerminateProcess",{dll:C_POINTER, dll:C_UINT}, dll:C_BOOL),
		iGetLastError = dll:define_c_func(kernel32,"GetLastError",{},dll:C_DWORD),
		iGetStdHandle = dll:define_c_func(kernel32,"GetStdHandle",{dll:C_DWORD}, w32dll:C_HANDLE),
		iSetHandleInformation = dll:define_c_func(kernel32,"SetHandleInformation",{dll:C_POINTER, dll:C_DWORD, dll:C_DWORD}, dll:C_BOOL),
		iCreateProcess = dll:define_c_func(kernel32,"CreateProcessW",{dll:C_POINTER, dll:C_POINTER, dll:C_POINTER,
			dll:C_POINTER, dll:C_BOOL, dll:C_DWORD, dll:C_POINTER, dll:C_POINTER, dll:C_POINTER, dll:C_POINTER},dll:C_BOOL)
	
	constant
		PIPE_WRITE_HANDLE = 1, PIPE_READ_HANDLE=2,
		HANDLE_FLAG_INHERIT=1,
		STARTF_USESHOWWINDOW = 1,
		STARTF_USESTDHANDLES = 256,
		FAIL = 0,
		$
ifdef BITS32 then
	constant
		SA_SIZE = 12,
		SUIdwFlags = 44, 
		SUIhStdInput = 56, 
		STARTUPINFO_SIZE = 68,
		PROCESS_INFORMATION_SIZE = 16,
		$
elsedef
	constant
		SA_SIZE = 24,
		SUIdwFlags = 60, 
		SUIhStdInput = 80, 
		STARTUPINFO_SIZE = 104,
		PROCESS_INFORMATION_SIZE = 24,
		$
	
end ifdef
elsedef
	constant
		PIPE   = dll:define_c_func(STDLIB, "pipe",   {dll:C_POINTER}, dll:C_INT),
		READ   = dll:define_c_func(STDLIB, "read",   {dll:C_INT, dll:C_POINTER, dll:C_SIZE_T}, dll:C_SSIZE_T),
		WRITE  = dll:define_c_func(STDLIB, "write",  {dll:C_INT, dll:C_POINTER, dll:C_SIZE_T}, dll:C_SSIZE_T),
		CLOSE  = dll:define_c_func(STDLIB, "close",  {dll:C_INT}, dll:C_INT),
		DUP2   = dll:define_c_func(STDLIB, "dup2",   {dll:C_INT, dll:C_INT}, dll:C_INT),
		KILL   = dll:define_c_func(STDLIB, "kill",   {dll:C_INT, dll:C_INT}, dll:C_INT),
		WAITPID = dll:define_c_func(STDLIB, "waitpid", {dll:C_INT, dll:C_POINTER, dll:C_INT}, dll:C_INT),
		WNOHANG = 1,
		FORK   = dll:define_c_func(STDLIB, "fork",   {}, dll:C_INT),
		EXECV  = dll:define_c_func(STDLIB, "execv",  {dll:C_POINTER, dll:C_POINTER}, dll:C_INT),
		SIGNAL = dll:define_c_func(STDLIB, "signal", {dll:C_INT, dll:C_POINTER}, dll:C_POINTER),
		FAIL   = -1

	-- errno is a name for what one of these functions gives
	integer errno_address = -1
	for name in {"__errno_location", "__error", "__errno"} do
		errno_address = dll:define_c_func(STDLIB, name, {}, dll:C_POINTER)
		if errno_address != -1 then
			exit
		end if
	end for
	
	enum
		os_stdin = 0, os_stdout, os_stderr,
		os_sig_dfl = 0, os_sig_ign

	constant SIGPIPE = 13
end ifdef

--****
-- ## The parts

public enum
	--** its input, to write to
	STDIN,
	--** its output, to read from
	STDOUT,
	--** its errors, to read from
	STDERR,
	--** its number. On Windows, a handle
	PID

--
public enum
	--** in what [`create`] gives: the ends for your program
	PARENT,
	--** the ends for the other program. Do not use them.
	CHILD

--
atom os_errno = 0

-- {handle, the start of a character that has not all been read yet}, ...
sequence incomplete = {}

-- The programs that were started and not killed: {PID, its handles}. A handle that was
-- closed is -1 here. The system soon gives its number to another one, which must stay open.
sequence programs = {}

-- Common functions
function get_errno()
	ifdef WINDOWS then
		return c_func(iGetLastError,{})
	elsedef
		if errno_address = -1 then
			return 0
		end if
		return peek4u(c_func(errno_address, {}))
	end ifdef
end function

--****
-- ## Starting and ending

--**
-- A program that was started, from [`exec`]: a sequence of four atoms, `{STDIN, STDOUT, STDERR, PID}`.

public type process(object o)
	if atom(o) then
		return 0
	end if

	if length(o) != 4 then
		return 0
	end if

	return 1
end type

--**
-- Closes one of the handles of a program.
--
-- Parameters:
-- - `fd`: the handle, such as `p[STDIN]`
--
-- Returns:
-- 0, or -1 if that failed.
--
-- Comments:
-- With its input closed, the program learns that nothing more comes.
--
-- See Also:
-- [`kill`]

public function close(atom fd)
	atom ret

	for i = 1 to length(programs) do
		integer k = find(fd, programs[i][2])
		if k then
			programs[i][2][k] = -1
			exit
		end if
	end for
	for i = 1 to length(incomplete) do
		if incomplete[i][1] = fd then
			incomplete = remove(incomplete, i)
			exit
		end if
	end for

	ifdef WINDOWS then
		ret=c_func(iCloseHandle,{fd})
	elsedef
		ret=c_func(CLOSE, {fd})
	end ifdef
	
	if ret = FAIL then
		os_errno = get_errno()
		return -1
	end if
	
	return 0
end function

--**
-- Ends a program and closes its handles.
--
-- Parameters:
-- - `p`: the program, from [`exec`]
-- - `signal`: on Linux and macOS, the number of the signal to send. 15 asks the program to end, 9 ends it
--   at once. Windows always ends it at once.
--
-- Comments:
-- Nothing happens if the program has ended already, so always call this when you are done with one.
--
-- See Also:
-- [`exec`]

public procedure kill(process p, atom signal=15)
	ifdef not WINDOWS then
		collect_killed()
	end ifdef

	sequence handles = {}
	for i = 1 to length(programs) do
		if programs[i][1] = p[PID] then
			handles = programs[i][2]
			programs = remove(programs, i)
			exit
		end if
	end for
	if length(handles) = 0 then
		return -- it was killed before
	end if
	for handle in handles do
		if handle != -1 then
			close(handle)
		end if
	end for

	ifdef WINDOWS then
		c_func(iTerminateProcess,{p[PID],signal and 0})
		c_func(iCloseHandle,{p[PID]})
	elsedef
		c_func(KILL, {p[PID], signal})
		killed &= p[PID]
		collect_killed()
	end ifdef
end procedure

ifdef not WINDOWS then
	-- A process that has ended stays in the system's list until its parent asks how it
	-- ended. Those that were killed but still needed a moment are asked for again later.
	sequence killed = {}

	procedure collect_killed()
		sequence running = {}
		for pid in killed do
			if c_func(WAITPID, {pid, 0, WNOHANG}) = 0 then
				running &= pid
			end if
		end for
		killed = running
	end procedure
end ifdef

function os_pipe()
	sequence handles
	atom ret
	
	ifdef WINDOWS then
		atom psaAttrib, phWriteToPipe, phReadFromPipe
		
		psaAttrib = machine:allocate(SA_SIZE + 2 * sizeof( C_POINTER ) )
		poke4( psaAttrib, SA_SIZE )
		poke_pointer(psaAttrib + sizeof( C_POINTER),{0,1})
		
		phWriteToPipe = psaAttrib + SA_SIZE
		phReadFromPipe = psaAttrib + SA_SIZE + sizeof( C_POINTER )
		
		ret = c_func(iCreatePipe,{phReadFromPipe,phWriteToPipe,psaAttrib,0})
		handles = peek_pointer({phWriteToPipe,2})
		
		machine:free(psaAttrib)
	elsedef
		atom cmd = machine:allocate(8)
		ret = c_func(PIPE,{cmd})
		handles = peek4u({cmd,2})
		machine:free(cmd)
	end ifdef
	
	if ret = FAIL then
		os_errno = get_errno()
		return -1
	end if
	
	return handles
end function

--****
-- ## Reading and writing

--**
-- Reads bytes, for data that is not text.
--
-- Parameters:
-- - `fd`: the handle, `p[STDOUT]` or `p[STDERR]`
-- - `bytes`: the most to read
--
-- Returns:
-- A sequence of numbers from 0 to 255. It can have fewer than you asked for. It is empty at the end, or
-- if reading failed.
--
-- See Also:
-- [`read`]

public function read_bytes(atom fd, integer bytes)
	if bytes=0 then return "" end if

	sequence data
	atom
		ret, ReadCount,
		buf = allocate(bytes)
	
	ifdef WINDOWS then
		atom pReadCount=machine:allocate(4)
		ret = c_func(iReadFile,{fd,buf,bytes,pReadCount,0})
		ReadCount=peek4u(pReadCount)
		machine:free(pReadCount)
	elsedef
		ret = c_func(READ, {fd, buf, bytes})
		ReadCount=ret
	end ifdef
	
	if ret = FAIL then
		os_errno = get_errno()
		machine:free(buf)
		return ""
	end if
	
	data=peek({buf,ReadCount})
	machine:free(buf)
	
	return data
end function

-- how many bytes at the end of data are the start of a longer character
function unfinished(sequence data)
	integer first = length(data) - 2
	if first < 1 then
		first = 1
	end if
	for i = length(data) to first by -1 do
		integer c = data[i], n = length(data) - i + 1
		if c < #80 then
			return 0
		elsif c >= #C0 then
			return n * ((c >= #C2 and n < 2) or (c >= #E0 and n < 3) or (c >= #F0 and c < #F5))
		end if
	end for
	return 0
end function

--**
-- Reads text.
--
-- Parameters:
-- - `fd`: the handle, `p[STDOUT]` or `p[STDERR]`
-- - `bytes`: the most bytes to read. A letter such as é has more than one.
--
-- Returns:
-- A sequence, the text. It has what is there now, which can be a part of a line. It is empty at the end,
-- or if reading failed.
--
-- Comments:
-- It waits until there is something, or the program has ended.
--
-- The text has to be UTF-8. If only a part of a character has come, you get that character with the next
-- `read`.
--
-- See Also:
-- [`read_bytes`], [`write`]

public function read(atom fd, integer bytes)
	sequence before = "", data
	integer at = 0
	if bytes = 0 then
		return ""
	end if
	for i = 1 to length(incomplete) do
		if incomplete[i][1] = fd then
			at = i
			before = incomplete[i][2]
			exit
		end if
	end for

	while 1 do
		data = read_bytes(fd, bytes)
		integer n = 0
		if length(data) then
			data = before & data
			n = unfinished(data)
		else
			data = before
		end if
		before = data[$ - n + 1 .. $]
		data = data[1 .. $ - n]
		-- an empty sequence is for the end only
		if length(data) or n = 0 then
			exit
		end if
	end while

	if at then
		incomplete = remove(incomplete, at)
	end if
	if length(before) then
		incomplete = append(incomplete, {fd, before})
	end if
	return seqops:bytes_to_text(data)
end function

--**
-- Writes text, in UTF-8.
--
-- Parameters:
-- - `fd`: the handle, `p[STDIN]`
-- - `str`: the text
--
-- Returns:
-- An integer, the number of bytes written, or -1 if that failed, mostly since the program has ended.
--
-- See Also:
-- [`write_bytes`], [`close`]

public function write(atom fd, sequence str)
	return write_bytes(fd, seqops:text_to_bytes(str))
end function

--**
-- Writes bytes, for data that is not text.
--
-- Parameters:
-- - `fd`: the handle, `p[STDIN]`
-- - `str`: a sequence of numbers from 0 to 255
--
-- Returns:
-- An integer, the number of bytes written, or -1 if that failed.
--
-- See Also:
-- [`write`]

public function write_bytes(atom fd, sequence str)
	atom
		buf = allocate(length(str) + 1),
		ret,WrittenCount
	
	poke(buf, str)
	
	ifdef WINDOWS then
		atom pWrittenCount=machine:allocate(4)
		ret=c_func(iWriteFile,{fd,buf,length(str),pWrittenCount,0})
		WrittenCount=peek4u(pWrittenCount)
		machine:free(pWrittenCount)
	elsedef
		-- or writing to a program that has ended would stop this one
		atom before = os_signal(SIGPIPE, os_sig_ign)
		ret = c_func(WRITE, {fd, buf, length(str)})
		WrittenCount=ret
		if ret = FAIL then
			os_errno = get_errno()
		end if
		os_signal(SIGPIPE, before)
	end ifdef
	
	ifdef WINDOWS then
		if ret = FAIL then
			os_errno = get_errno()
		end if
	end ifdef
	machine:free(buf)

	if ret = FAIL then
		return -1
	end if

	return WrittenCount
end function

procedure error()
    error:crash(sprintf("Errno = %d", os_errno))
end procedure

--**
-- Returns the system's number of the last error of these routines, or 0 if there was none.
--
-- Comments:
-- Windows and Linux have different numbers. On Windows, the end of what a program writes counts as an
-- error too, with the number 109.
public function error_no()
	return os_errno
end function

ifdef WINDOWS then
	function GetStdHandle(atom device)
		return c_func(iGetStdHandle,{device})
	end function
	
	function SetHandleInformation(atom hObject, atom dwMask, atom dwFlags)
		return c_func(iSetHandleInformation,{hObject,dwMask,dwFlags})
	end function
	
	procedure CloseAllHandles(sequence handles)
	   for i = 1 to length(handles) do
	     close(handles[i])
	   end for
	end procedure
	
	function CreateProcess(sequence CommandLine,sequence StdHandles)
	object fnVal
	atom pPI, pSUI, pCmdLine
	sequence ProcInfo
	
		pCmdLine = machine:allocate_wstring(CommandLine)
		
		pPI = machine:allocate(PROCESS_INFORMATION_SIZE)
		mem_set(pPI,0,PROCESS_INFORMATION_SIZE)
		
		pSUI = machine:allocate(STARTUPINFO_SIZE)
		mem_set( pSUI, 0, STARTUPINFO_SIZE)
		poke4( pSUI, STARTUPINFO_SIZE)
		poke4( pSUI + SUIdwFlags, or_bits( STARTF_USESTDHANDLES, STARTF_USESHOWWINDOW ) )
		poke_pointer( pSUI + SUIhStdInput, StdHandles)
		
		fnVal = c_func(iCreateProcess,{0,pCmdLine,0,0,1,0,0,0,pSUI,pPI})
		if not fnVal then
			os_errno = get_errno()
		end if
		machine:free(pCmdLine)
		machine:free(pSUI)
		ifdef BITS32 then
			ProcInfo = peek4u({pPI,4})
		elsedef
			ProcInfo = peek_pointer( {pPI, 2} ) & peek4u( {pPI + 16, 2})
		end ifdef
		machine:free(pPI)
		if not fnVal then
			return 0
		end if
		return ProcInfo
	end function

	--**
	-- Makes the handles for one program. Each call of [`exec`] needs new ones.
	--
	-- Returns:
	-- A sequence for [`exec`], or -1 if that failed.
	--
	-- See Also:
	-- [`exec`]
	public function create()
	atom hChildStdInRd,hChildStdOutWr, hChildStdErrWr,
	     hChildStdInWr, hChildStdOutRd,hChildStdErrRd
	
	object
	  StdInPipe = {},
	  StdOutPipe = {},
	  StdErrPipe = {}
	  
	    StdInPipe = os_pipe()
	    if atom(StdInPipe) then return -1 end if
	    hChildStdInRd = StdInPipe[PIPE_READ_HANDLE]
	    hChildStdInWr = StdInPipe[PIPE_WRITE_HANDLE]
	  
	    StdOutPipe = os_pipe()
	    if atom(StdOutPipe) then 
	      CloseAllHandles(StdInPipe)
	      return -1
	    end if
	    hChildStdOutWr = StdOutPipe[PIPE_WRITE_HANDLE]
	    hChildStdOutRd = StdOutPipe[PIPE_READ_HANDLE]
	  
	    StdErrPipe = os_pipe()
	    if atom(StdErrPipe) then
	       CloseAllHandles(StdInPipe & StdOutPipe)
	       return -1
	    end if
	    hChildStdErrWr = StdErrPipe[PIPE_WRITE_HANDLE]
	    hChildStdErrRd = StdErrPipe[PIPE_READ_HANDLE]

	    SetHandleInformation(StdInPipe[PIPE_WRITE_HANDLE],HANDLE_FLAG_INHERIT,0)
	    SetHandleInformation(StdOutPipe[PIPE_READ_HANDLE],HANDLE_FLAG_INHERIT,0)
	    SetHandleInformation(StdErrPipe[PIPE_READ_HANDLE],HANDLE_FLAG_INHERIT,0)

	  return {{hChildStdInWr,hChildStdOutRd,hChildStdErrRd},
	         {hChildStdInRd,hChildStdOutWr,hChildStdErrWr}}
	  
	end function
	
	--WIN32 version of exec()

	--**
	-- Starts a program.
	--
	-- Parameters:
	-- - `cmd`: the command, with its arguments
	-- - `pipe`: new handles, from [`create`]
	--
	-- Returns:
	-- A sequence, `{STDIN, STDOUT, STDERR, PID}`, or -1 if it could not start.
	--
	-- Comments:
	-- On Linux and macOS the shell runs the command. If there is no such program, you get no -1, but a message
	-- from the shell in `STDERR`.
	--
	-- On Windows no shell is involved. For a command of the shell, such as `dir`, or for signs such as `>` and
	-- `|`, write `cmd /c` before it.
	--
	-- Put `"` around a name with spaces.
	--
	-- Example:
	-- ```
	-- object p = pipeio:exec("git log --oneline", pipeio:create())
	-- ```
	--
	-- See Also:
	-- [`kill`], [`read`], [`system_exec`]

	public function exec(sequence cmd, sequence pipe)
	object fnVal
	atom hChildStdInRd,hChildStdOutWr, hChildStdErrWr,
	     hChildStdInWr, hChildStdOutRd,hChildStdErrRd
	
	hChildStdInWr = pipe[1][1]
	hChildStdOutRd = pipe[1][2]
	hChildStdErrRd = pipe[1][3]
	hChildStdInRd = pipe[2][1]
	hChildStdOutWr = pipe[2][2]
	hChildStdErrWr = pipe[2][3]

	atom hChildProcess
	
	  fnVal = CreateProcess(cmd,{hChildStdInRd,hChildStdOutWr,hChildStdErrWr})
	  if atom(fnVal) then
	    CloseAllHandles(pipe[1] & pipe[2])
	    return -1
	  end if
	  hChildProcess = fnVal[1]
	  close(fnVal[2])
	
	  close(hChildStdInRd)
	  
	  close(hChildStdOutWr)
	  
	  close(hChildStdErrWr)
	  
	  programs = append(programs, {hChildProcess, {hChildStdInWr, hChildStdOutRd, hChildStdErrRd}})
	  return {hChildStdInWr, hChildStdOutRd, hChildStdErrRd, hChildProcess}
	
	end function

elsedef

	function os_dup2(atom oldfd, atom newfd)
		atom r = c_func(DUP2, {oldfd, newfd})
		if r = -1 then
			os_errno = get_errno()
			return -1
		end if
		
		return r
	end function
	
	function os_fork()
		atom pid = c_func(FORK, {})
		if pid = -1 then
			os_errno = get_errno()
			return -1
		end if
		
		return pid
	end function
	
	function os_execv(sequence s, sequence v)
		atom sbuf
		atom vbuf
		sequence vbufseq
		atom r
		
		sbuf = machine:allocate_string(s)
		vbufseq = {sbuf}
		
		for i = 1 to length(v) do
			vbufseq &= machine:allocate_string(v[i])
		end for
		
		vbufseq &= 0
		vbuf = machine:allocate(length(vbufseq) * sizeof( C_POINTER ) )
		poke_pointer(vbuf, vbufseq)
		r = c_func(EXECV, {sbuf, vbuf})
		os_errno = get_errno()
		return -1
	end function
	
	function os_signal(integer signal, atom handler)
		return c_func(SIGNAL, {signal, handler})
	end function

	--See docs above in WIN32 version
	public function create()
	    object ipipe,opipe,epipe
	    integer ret
		
		ipipe=os_pipe()
		if atom(ipipe) then
			return -1
	    end if
	    
		opipe=os_pipe()
		if atom(opipe) then
			ret=close(ipipe[1])
			ret=close(ipipe[2])
			return -1
	    end if
	    
	    epipe=os_pipe()
		if atom(epipe) then
			ret=close(ipipe[1])
			ret=close(ipipe[2])
			ret=close(opipe[1])
			ret=close(opipe[2])
			return -1
	    end if
	    return {{ipipe[2],opipe[1],epipe[1]},{ipipe[1],opipe[2],epipe[2]}}
	end function
	
	function exec_args(sequence command,sequence args, sequence pipe)
	    atom pid
	    integer ret
	    sequence p
	    object ipipe,opipe,epipe

	    ipipe = pipe[2][1] & pipe[1][1]
	    opipe = pipe[1][2] & pipe[2][2]
	    epipe = pipe[1][3] & pipe[2][3]
	    
	    pid=os_fork()
		
	    if pid=0 then
			-- The new program must not hold on to the handles of the others: one that
			-- reads until its input is closed would wait for this one to end.
			for other in programs do
				for handle in other[2] do
					if handle != -1 then
						c_func(CLOSE, {handle})
					end if
				end for
			end for

			ret=close(ipipe[2])
			ret=close(opipe[1])
			ret=close(epipe[1])
			
			ret=os_signal(15, os_sig_dfl)
			
			ret=os_dup2(ipipe[1], os_stdin)
			ret=close(ipipe[1])
	
			ret=os_dup2(opipe[2], os_stdout)
			ret=close(opipe[2])
			
			ret=os_dup2(epipe[2], os_stderr)
			ret=close(epipe[2])
			
			ret=os_execv(command,args)
			
			error()
	    elsif pid=-1 then
			ret=close(ipipe[1])
			ret=close(ipipe[2])
			ret=close(opipe[1])
			ret=close(opipe[2])
			ret=close(epipe[1])
			ret=close(epipe[2])
			return -1
		else
			
			p={ipipe[2], opipe[1], epipe[1], pid}
			programs = append(programs, {pid, p[1 .. 3]})
			
			ret=close(ipipe[1])
			ret=close(opipe[2]) or ret
			ret=close(epipe[2]) or ret
			
			if ret then
				kill(p)
				return -1
			end if
			
		    return p
   		end if
	end function
	
	--See docs above in WIN32 version
	public function exec(sequence cmd, sequence pipe)
		return exec_args("/bin/sh",{"-c", cmd}, pipe)
	end function
end ifdef
