--****
-- # The operating system
--
-- Variables of the environment, other programs, and which system this is.
namespace os

ifdef WINDOWS then
	include std/dll.e
end ifdef

include std/machine.e

constant
	M_SLEEP     = 64,
	M_SET_ENV   = 73,
	M_UNSET_ENV = 74

--****
-- ## Names of systems
--
-- What [`platform`] returns:

public enum
	WIN32 = 2, -- Windows, also with 64 bits
	WINDOWS = WIN32, -- Windows
	LINUX, -- Linux
	OSX, -- macOS
	OPENBSD = 6, -- OpenBSD
	NETBSD, -- NetBSD
	FREEBSD -- FreeBSD

--****
-- ## This computer and this program

constant M_INSTANCE = 55

--**
-- Gives the handle of the program on Windows, and the number of its process elsewhere.
--
-- Returns:
-- A number. Some routines of Windows ask for this handle, `hInstance`. For the number of the
-- process on all systems, use [`get_pid`].
--
-- See Also:
-- [`get_pid`]

public function instance()
	return machine_func(M_INSTANCE, 0)
end function

ifdef WINDOWS then
	atom cur_pid = -1
end ifdef

--**
-- Gives the number that the system has for the running program.
--
-- Returns:
-- The number of the process.
--
-- Example:
-- ```
-- ? get_pid()     -- such as 48584
-- ```
--
-- See Also:
-- [`instance`]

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
-- Gives the name and version of the system.
--
-- Returns:
-- A sequence of texts and numbers, or `{}` if that failed. What is in it depends on the system:
--
-- | | Windows | Linux, macOS and BSD |
-- |---|---|---|
-- | 1 | `"WinNT"` | the name, such as `"Linux"` or `"Darwin"` |
-- | 2 | `"Windows11"`, `"Windows10"` or older | the name of the computer |
-- | 3 | the service pack, usually `""` | the version of the kernel |
-- | 4 | 2 | more about the kernel, such as its date |
-- | 5 | the build number | the processor, such as `"x86_64"` |
-- | 6 | the second part of the version | |
-- | 7 | the first part of the version: 10, for Windows 11 too | |
--
-- Example:
-- ```
-- ? uname()     -- such as {"WinNT", "Windows11", "", 2, 26300, 0, 10}
-- ```
--
-- See Also:
-- [`platform`]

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
-- Tells if the program runs on a Windows of the NT family. Every Windows since XP is one.
--
-- Returns:
-- 1 on Windows, and -1 on other systems.
--
-- See Also:
-- [`platform`], [`uname`]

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
-- Gives the value of a variable of the environment.
--
-- Parameters:
-- - `var_name`: its name. On Windows, capitals and small letters are the same
--
-- Returns:
-- The value, or -1 if there is no such variable.
--
-- Example:
-- ```
-- object folder = getenv("TEMP")
-- if atom(folder) then
--     folder = "."
-- end if
-- ```
--
-- See Also:
-- [`setenv`], [`unsetenv`]

--**
-- Sets a variable of the environment.
--
-- Parameters:
-- - `name`: its name
-- - `val`: its new value. On Windows, `""` removes the variable
-- - `overwrite`: 0 to leave it alone if there is one already
--
-- Returns:
-- 1, or 0 if it failed. It is 1 too if there was one already and it was left alone.
--
-- The change is for this program and for the programs that it starts. It is gone when the
-- program ends.
--
-- Example:
-- ```
-- setenv("COLOR", "green")
-- setenv("COLOR", "red", 0)
-- ? getenv("COLOR")     -- "green"
-- ```
--
-- See Also:
-- [`getenv`], [`unsetenv`]

public function setenv(sequence name, sequence val, integer overwrite=1)
	return machine_func(M_SET_ENV, {name, val, overwrite})
end function

--**
-- Removes a variable of the environment, for this program and the ones that it starts.
--
-- Parameters:
-- - `env`: its name
--
-- Returns:
-- 1, or 0 if it failed. It is 1 too if there was no such variable.
--
-- Example:
-- ```
-- setenv("COLOR", "green")
-- unsetenv("COLOR")
-- ? getenv("COLOR")     -- -1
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
-- Tells which system the program runs on.
--
-- Returns:
-- One of the [names of systems](#names-of-systems), such as `WINDOWS`.
--
-- Example:
-- ```
-- if platform() = WINDOWS then
--     puts(1, "Press Ctrl+Z and Enter to end\n")
-- else
--     puts(1, "Press Ctrl+D to end\n")
-- end if
-- ```
--
-- With `ifdef`, a program can leave out what the other system does not have, such as the
-- routines of a DLL: see [ifdef](../language/ifdef.md).
--
-- See Also:
-- [`uname`], [Platforms](../guides/platforms.md)


ifdef UNIX then

	--** The characters that an option on the command line can begin with: `"-"`, and on Windows `"-/"`
	public constant CMD_SWITCHES = "-"

elsifdef WINDOWS then

	public constant CMD_SWITCHES = "-/"

end ifdef

--****
-- ## Running other programs
--
-- Both routines wait until the other program has ended.
--
-- | | [`system`] | [`system_exec`] |
-- |---|---|---|
-- | gives the exit code | no | yes |
-- | knows `dir`, `copy`, `>` and `\|` on Windows | yes | no |
-- | knows them on Linux, macOS and BSD | yes | yes |
--
-- Put a file name with spaces between double quotes. [`build_commandline`] does that. To read what
-- another program writes, see `std/pipeio.e`.

--****
-- Built-in: procedure system(sequence command, integer mode=0)
--
-- Gives a command to the shell of the system, and waits until it has ended.
--
-- Parameters:
-- - `command`: the command, as a user would type it
-- - `mode`: 1 to wait for a key afterwards. 0 and 2 both go on at once
--
-- A command from outside, such as a name that someone typed, can have an `&` or a `;` in it and
-- then do something else. Do not put such a text in a command.
--
-- Example:
-- ```text
-- system("dir > files.txt")
-- system(`copy "my notes.txt" backup`)
-- ```
--
-- See Also:
-- [`system_exec`], [`build_commandline`]

--****
-- Built-in: function system_exec(sequence command, integer mode=0)
--
-- Runs a program, waits until it has ended, and gives its exit code.
--
-- Parameters:
-- - `command`: the program and its arguments
-- - `mode`: 1 to wait for a key afterwards. 0 and 2 both go on at once
--
-- Returns:
-- The exit code: 0 usually means that all went well. If there is no such program, it is -1 on Windows
-- and 127 elsewhere.
--
-- Platform:
-- On Windows the program starts without a shell, so `dir`, `copy` and `>` do not work, and nor do
-- batch files. Elsewhere the shell starts it.
--
-- Example:
-- ```text
-- if system_exec("neuc -con myprog.neu") != 0 then
--     puts(2, "It was not translated\n")
-- end if
-- ```
--
-- See Also:
-- [`system`], [`abort`], [`build_commandline`]

--****
-- ## Waiting

--**
-- Waits. The computer can do other things in that time.
--
-- Parameters:
-- - `t`: how many seconds. It can be a fraction. If it is less than 0, nothing happens
--
-- All tasks of the program wait. To let only one wait, use [`task_delay`].
--
-- Example:
-- ```
-- sleep(0.25)
-- ```
--
-- See Also:
-- [`task_delay`], [`time`]

public procedure sleep(atom t)
-- go to sleep for t seconds
-- allowing other processes to run
	if t >= 0 then
		machine_proc(M_SLEEP, t)
	end if
end procedure

