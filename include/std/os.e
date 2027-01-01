--****
-- # The operating system
namespace os

ifdef WINDOWS then
	include std/dll.e
end ifdef

include std/machine.e

ifdef UNIX then

	public constant CMD_SWITCHES = "-"

elsifdef WINDOWS then

	public constant CMD_SWITCHES = "-/"

end ifdef

constant
	M_SLEEP     = 64,
	M_SET_ENV   = 73,
	M_UNSET_ENV = 74

--****
-- ## Operating System Constants

public enum
	WIN32 = 2,
	WINDOWS = WIN32,
	LINUX,
	OSX,
	OPENBSD = 6,
	NETBSD,
	FREEBSD

--****
-- These constants are returned by the [`platform`] function.
--
-- - `WIN32`: Host operating system is Windows
-- - `LINUX`: Host operating system is Linux
-- - `FREEBSD`: Host operating system is FreeBSD
-- - `OSX`: Host operating system is Mac OS X
-- - `OPENBSD`: Host operating system is OpenBSD
-- - `NETBSD`: Host operating system is NetBSD
--
-- Note:
-- In most situations you are better off to test the host platform by using
-- the [ifdef statement](../language/ifdef.md). It is faster.

--****
-- ## Environment

constant M_INSTANCE = 55

--**
-- Returns `hInstance` on Windows and Process ID (pid) on Unix.
--
-- Comments:
-- On Windows the `hInstance` can be passed around to various
-- Windows routines.

public function instance()
	return machine_func(M_INSTANCE, 0)
end function

ifdef WINDOWS then
	atom cur_pid = -1
end ifdef

--**
-- Returns the ID of the current Process (pid).
--
-- Returns:
-- An atom: The current id for a process.
--
-- Example 1:
-- ```
-- mypid = get_pid()
-- ```

public function get_pid()
	ifdef UNIX then
		return machine_func(M_INSTANCE, 0)
	elsifdef WINDOWS then
		if cur_pid = -1 then
			cur_pid = dll:define_c_func( dll:open_dll("kernel32.dll"), "GetCurrentProcessId", {}, dll:C_DWORD)
			if cur_pid >= 0 then
				cur_pid = c_func(cur_pid, {})
			end if
		end if
		
		return cur_pid
	end ifdef
end function

ifdef WINDOWS then
	constant M_UNAME = dll:define_c_func( dll:open_dll("ntdll.dll"), "RtlGetVersion", { dll:C_POINTER }, dll:C_INT)
elsifdef UNIX then
	constant M_UNAME = 76
end ifdef

--**
-- Retrieves the name of the host OS.
--
-- Returns:
-- A sequence, starting with the OS name. If identification fails, returns
-- an OS name of `UNKNOWN`. Extra information depends on the OS.
--
-- On Unix returns the same information as the `uname` syscall in the same
-- order as the struct `utsname`. This information is:
--
-- ```text
-- OS Name/Kernel Name
-- Local Hostname
-- Kernel Version/Kernel Release
-- Kernel Specific Version information (This is usually the date that the
-- kernel was compiled on and the name of the host that performed the compiling.)
-- Architecture Name (Usually a string of i386 vs x86_64 vs ARM vs etc)
-- ```
--
-- On Windows returns the following in order:
--
-- ```text
-- Windows Platform (always WinNT)
-- Name of Windows OS (Windows10 or Windows11; a server has the name of the
-- Windows it was made from)
-- Service Pack (usually an empty string)
-- Platform Number (always 2)
-- Build Number
-- Minor OS version number
-- Major OS version number (10 on Windows 11 too; its build numbers start at 22000)
-- ```
--
-- On `UNKNOWN` returns an OS name of `"UNKNOWN"`. No other information is returned.
--
-- Returns an empty string of "" if an internal error has occured.
--
-- Comments:
-- On Unix  `M_UNAME` is defined as a `machine_func` and this is passed to the C
-- backend. If the `M_UNAME` call fails, the raw `machine_func` returns -1.
-- On non-Unix platforms, calling the `machine_func` directly returns 0.

public function uname()
	ifdef WINDOWS then
		-- RtlGetVersion, because GetVersionEx says Windows 8 to every program whose
		-- manifest does not name a later Windows.
		integer size = 276 -- of an OSVERSIONINFOW
		atom buf = machine:allocate(size)
		poke4(buf, size)
		if c_func(M_UNAME, {buf}) != 0 then
			machine:free(buf)
			return {}
		end if
		integer maj = peek4u(buf+4), mine = peek4u(buf+8), build = peek4u(buf+12), plat = peek4u(buf+16)
		sequence service_pack = machine:peek_wstring(buf+20), name
		machine:free(buf)
		if maj = 10 and build >= 22000 then
			name = "Windows11"
		elsif maj = 10 then
			name = "Windows10"
		else
			name = sprintf("Windows %d.%d", {maj, mine})
		end if
		return {"WinNT", name, service_pack, plat, build, mine, maj}
	elsifdef UNIX then
		object o = machine_func(M_UNAME, {})
		if atom(o) then
			return {}
		else
			return o
		end if
	elsedef
		return {"UNKNOWN"} --TODO
	end ifdef
end function

--**
-- Reports whether the host system is a newer Windows version (NT/2K/XP/Vista).
--
-- Returns:
-- An integer, 1 if host system is a newer Windows (NT/2K/XP/Vista), else 0.

public function is_win_nt()
	ifdef WINDOWS then
		sequence s
		s = uname()
		return equal(s[1], "WinNT")
	elsedef
		return -1
	end ifdef
end function

--****
-- Built-in: function getenv(sequence var_name)
--
-- Returns the value of an environment variable.
--
-- Parameters:
-- - `var_name`: a string, the name of the variable being queried.
--
-- Returns:
-- An object, -1 if the variable does not exist, else a sequence holding its value.
--
-- Comments:
-- Both the argument and the return value, may, or may not be, case sensitive. You might need to test this on your own system.
--
-- Example 1:
-- ```
--  e = getenv("EUDIR")
-- -- e will be "C:\EUPHORIA" -- or perhaps D:, E: etc.
-- ```
--
-- See Also:
-- [`setenv`], [`command_line`]

--**
-- Sets an environment variable.
--
-- Parameters:
-- - `name`: a string, the environment variable name
-- - `val`: a string, the value to set to
-- - `overwrite`: an integer, nonzero to overwrite an existing variable, 0 to disallow this.
--
-- Example 1:
-- ```
-- ? setenv("NAME", "John Doe")
-- ? setenv("NAME", "Jane Doe")
-- ? setenv("NAME", "Jim Doe", 0)
-- ```
--
-- See Also:
-- [`getenv`], [`unsetenv`]

public function setenv(sequence name, sequence val, integer overwrite=1)
	return machine_func(M_SET_ENV, {name, val, overwrite})
end function

--**
-- Unsets an environment variable.
--
-- Parameters:
-- - `name`: name of environment variable to unset
--
-- Example 1:
-- ```
-- ? unsetenv("NAME")
-- ```
--
-- See Also:
-- [`setenv`], [`getenv`]

public function unsetenv(sequence env)
	return machine_func(M_UNSET_ENV, {env})
end function

--****
-- Built-in: function platform()
--
-- Indicates the platform that the program is being executed on.
--
-- Returns:
-- An integer,
--
-- ```
-- public constant
--     WIN32 = WINDOWS,
--     LINUX,
--     FREEBSD,
--     OSX,
--        OPENBSD,
--     NETBSD,
--     FREEBSD
-- ```
--
-- Comments:
-- The [ifdef statement](../language/ifdef.md) is much more versatile and in most cases supersedes `platform`.
--
-- `platform` used to be the way to execute different code depending on which platform the program
-- is running on. Additional platforms will be added as Neuphoria is ported to new machines and
-- operating environments.
--
-- Example 1:
-- ```
--  ifdef WINDOWS then
--     -- call system Beep routine
--     err = c_func(Beep, {0,0})
-- elsedef
--     -- do nothing (Linux/FreeBSD)
-- end if
-- ```
--
-- See Also:
-- [Platform-Specific Issues](../guides/platforms.md), [ifdef statement](../language/ifdef.md)


--****
-- ## Interacting with the OS

--****
-- Built-in: procedure system(sequence command, integer mode=0)
--
-- Passes a command string to the operating system command interpreter.
--
-- Parameters:
-- - `command`: a string to be passed to the shell
-- - `mode`: an integer, indicating the manner in which to return from the call.
--
-- Errors:
-- `command` should not exceed 1_024 characters.
--
-- Comments:
-- Allowable values for `mode` are:
--
-- - 0: the previous graphics mode is restored and the screen is cleared.
-- - 1: a beep sound will be made and the program will wait for the user to press a key before the previous graphics mode is restored.
-- - 2: the graphics mode is not restored and the screen is not cleared.
--
-- `mode` = 2 should only be used when it is known that the command executed by `system` will not change the graphics mode.
--
-- You can use Neuphoria as a sophisticated "batch" (.bat) language by making calls to `system` and `system_exec`.
--
-- `system` will start a new command shell.
--
-- `system` allows you to use command-line redirection of standard input and output in
-- `command`.
--
-- Example 1:
-- ```
--  system("copy temp.txt a:\\temp.bak", 2)
-- -- note use of double backslash in literal string to get
-- -- single backslash
-- ```
--
-- Example 2:
-- ```
--  system("neu \\test\\myprog.ex < indata > outdata", 2)
-- -- executes myprog by redirecting standard input and
-- -- standard output
-- ```
--
-- See Also:
-- [`system_exec`], [`command_line`], [`current_dir`], [`getenv`]

--****
-- Built-in: function system_exec(sequence command, integer mode=0)
--
-- Tries to run the a shell executable command.
--
-- Parameters:
-- - `command`: a string to be passed to the shell, representing an executable command
-- - `mode`: an integer, indicating the manner in which to return from the call.
--
-- Returns:
-- An integer, basically the exit or return code from the called process.
--
-- Errors:
-- `command` should not exceed 1_024 characters.
--
-- Comments:
-- Allowable values for `mode` are:
--
-- - 0 -- the previous graphics mode is restored and the screen is cleared.
-- - 1 -- a beep sound will be made and the program will wait for the user to press a key before the previous graphics mode is restored.
-- - 2 -- the graphics mode is not restored and the screen is not cleared.
--
-- If it is not possible to run the program, `system_exec` will return -1.
--
-- On Windows `system_exec` will only run `.exe` and `.com` programs.
-- To run `.bat` files, or built-in shell commands, you need [`system`]. Some commands,
-- such as `DEL`, are not programs, they are actually built-in to the command interpreter.
--
-- On Windows `system_exec` does not allow the use of command-line redirection in `command`.
-- Nor does it allow you to quote strings that contain blanks, such as file names.
--
-- exit codes from Windows programs are normally in the range 0 to 255, with 0 indicating "success".
--
-- You can run a Neuphoria program using `system_exec`. A Neuphoria program can return an exit code using [`abort`].
--
-- `system_exec` does not start a new command shell.
--
-- Example 1:
-- ```
--  integer exit_code
-- exit_code = system_exec("xcopy temp1.dat temp2.dat", 2)
--
-- if exit_code = -1 then
--     puts(2, "\n couldn't run xcopy.exe\n")
-- elsif exit_code = 0 then
--     puts(2, "\n xcopy succeeded\n")
-- else
--     printf(2, "\n xcopy failed with code %d\n", exit_code)
-- end if
-- ```
--
-- Example 2:
-- ```
--  -- executes myprog with two file names as arguments
-- if system_exec("neu \\test\\myprog.ex indata outdata", 2) then
--     puts(2, "failure!\n")
-- end if
-- ```
--
-- See Also:
-- [`system`], [`abort`]

--****
-- ## Miscellaneous

--**
-- Suspend thread execution for `t` seconds.
--
-- Parameters:
-- - `t`: an atom, the number of seconds for which to sleep.
--
-- Comments:
-- The operating system will suspend your process and schedule other processes.
--
-- With multiple tasks, the whole program sleeps, not just the current task. To make
-- just the current task sleep, you can call [`task_schedule`]`(`[`task_self`]`(), {i, i})`
-- and then execute [`task_yield`]. Another option is to call [`task_delay`].
--
-- Example 1:
-- ```
-- puts(1, "Waiting 15 seconds and a quarter...\n")
-- sleep(15.25)
-- puts(1, "Done.\n")
-- ```
--
-- See Also:
-- [`task_schedule`], [`task_yield`], [`task_delay`]

public procedure sleep(atom t)
-- go to sleep for t seconds
-- allowing other processes to run
	if t >= 0 then
		machine_proc(M_SLEEP, t)
	end if
end procedure

