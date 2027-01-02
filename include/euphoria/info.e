
--****
-- # Version and build of Neuphoria
--
-- The version here is that of the language, which is 4.2.0. Neuphoria itself has its own version, such as
-- 1.0.0-alpha.8: `neu -version` shows it.
--
-- ```
-- include euphoria/info.e
--
-- ? version()                              -- 40200
-- puts(1, version_string_long() & "\n")
-- -- such as 4.2.0 development (8c454fd3a1b2, 2027-01-02 03:04:12) for Windows 64-bit
-- ```

namespace info

constant M_EU_INFO=75

enum MAJ_VER, MIN_VER, PAT_VER, VER_TYPE, NODE, REVISION, REVISION_DATE, START_TIME

include std/dll.e
include std/machine.e

constant version_info = machine_func(M_EU_INFO, {})


--****
-- ## The version

--**
-- 1 if this is a development version, otherwise 0. So far all versions are.
public constant is_developmental = equal(version_info[VER_TYPE], "development")


--**
-- 1 if this is not a development version, otherwise 0.
public constant is_release = (is_developmental = 0)


--**
-- Gives the version of the language as one number, which is easy to compare.
--
-- Returns:
-- An integer: 10000 times the first part, plus 100 times the second, plus the third. So 4.2.0 is 40200.
--
-- Example:
-- ```
-- if version() < 40200 then
--     puts(2, "This program needs a newer Neuphoria.\n")
--     abort(1)
-- end if
-- ```
--
-- See Also:
-- [`version_string_short`]
public function version()
	return (version_info[MAJ_VER] * 10000) +
		(version_info[MIN_VER] * 100) + 
		version_info[PAT_VER]
end function


--**
-- Gives the first part of the version: 4 for 4.2.0.
public function version_major()
	return version_info[MAJ_VER]
end function


--**
-- Gives the second part of the version: 2 for 4.2.0.
public function version_minor()
	return version_info[MIN_VER]
end function


--**
-- Gives the third part of the version: 0 for 4.2.0.
public function version_patch()
	return version_info[PAT_VER]
end function


--**
-- Gives the commit that this Neuphoria was built from.
--
-- Parameters:
-- - `full`: 1 to have the whole id. The default is 0.
-- - `n`: how many characters to give otherwise. The default is 12.
--
-- Returns:
-- A text: the start of the commit's id, or all 40 characters of it.
public function version_node(integer full = 0, integer n = 12)
	if full or length(version_info[NODE]) < n then
		return version_info[NODE]
	end if

	return version_info[NODE][1..n]
end function


--**
-- Gives the number of the revision. It is always -1, because git has no such numbers: use
-- [`version_node`].
public function version_revision()
	return version_info[REVISION]
end function


--**
-- Gives the date of the commit that this Neuphoria was built from, in UTC.
--
-- Parameters:
-- - `full`: 1 to have the time too. A development version always gives it. The default is 0.
--
-- Returns:
-- A text, such as `"2027-01-02"` or `"2027-01-02 03:04:12"`.
public function version_date(integer full = 0)
	--
	-- Date could be "unknown" if the version could not be determined in a very
	-- rare case. Thus, we also check for length here.
	--

	if full or is_developmental or length(version_info[REVISION_DATE]) < 10 then
		return version_info[REVISION_DATE]
	end if

	return version_info[REVISION_DATE][1..10]
end function


--**
-- Gives the kind of version.
--
-- Returns:
-- A text: `"development"`, or another word in a version that is not one.
public function version_type()
	return version_info[VER_TYPE]
end function


--**
-- Gives the version with the commit it was built from.
--
-- Parameters:
-- - `full`: 1 to have the time of the commit too. A development version always shows it. The default is 0.
--
-- Returns:
-- A text, such as `"4.2.0 development (8c454fd3a1b2, 2027-01-02 03:04:12)"`.
--
-- See Also:
-- [`version_string_long`], [`version_string_short`]
public function version_string(integer full = 0)
	return sprintf("%d.%d.%d %s (%s, %s)", {
		version_info[MAJ_VER],
		version_info[MIN_VER],
		version_info[PAT_VER],
		version_info[VER_TYPE],
		version_node(),
		version_date(full)
	})
end function


--**
-- Gives the version as a text.
--
-- Example:
-- ```
-- puts(1, version_string_short() & "\n")
-- -- such as 4.2.0
-- ```
--
-- See Also:
-- [`version`], [`version_string`]
public function version_string_short()
	return sprintf("%d.%d.%d", version_info[MAJ_VER..PAT_VER])
end function


--**
-- Gives what [`version_string`] does, with the system and the number of bits.
--
-- Parameters:
-- - `full`: as for [`version_string`].
--
-- Returns:
-- A text, such as `"4.2.0 development (8c454fd3a1b2, 2027-01-02 03:04:12) for Windows 64-bit"`.
public function version_string_long(integer full = 0)
	return version_string(full) & " for " & platform_name() & " " & arch_bits()
end function


--****
-- ## The system

--**
-- Gives the name of the system that the program runs on.
--
-- Returns:
-- A text: `"Windows"`, `"Linux"`, `"OS X"` (which is macOS), `"FreeBSD"`, `"OpenBSD"` or `"NetBSD"`.
--
-- See Also:
-- [`platform`]
public function platform_name()
	ifdef WINDOWS then
		return "Windows"
	elsifdef LINUX then
		return "Linux"
	elsifdef OSX then
		return "OS X"
	elsifdef FREEBSD then
		return "FreeBSD"
	elsifdef OPENBSD then
		return "OpenBSD"
	elsifdef NETBSD then
		return "NetBSD"
	elsedef
		return "Unknown"
	end ifdef
end function

--**
-- Gives how many bits an address has in this Neuphoria.
--
-- Returns:
-- A text: `"64-bit"` or `"32-bit"`.
public function arch_bits()
	return sprintf( "%d-bit", 8 * sizeof( C_POINTER ) )
end function


--****
-- ## Copyrights

--**
-- Gives the copyright of Neuphoria itself.
--
-- Returns:
-- `{name and version, copyright}`: two texts.
public function euphoria_copyright()
	return {
		"Neuphoria, language version " & version_string_short(),
		"Copyright (c) 2007-2024 by OpenEuphoria Group\n" &
		"Copyright (c) 1993-2006 Rapid Deployment Software (RDS)"
	}
end function


--**
-- Gives the copyright of PCRE, which does the regular expressions.
--
-- Returns:
-- `{name and version, copyright}`: two texts.
public function pcre_copyright()
	return {"PCRE 8.45", "Copyright (c) 1997-2021 University of Cambridge"}
end function


--**
-- Gives the copyrights of Neuphoria and of what it has inside. `neu -copyright` shows them. The
-- licences themselves are in the folder `licenses` of a download.
--
-- Returns:
-- A sequence of pairs: `{name, copyright}`.
public function all_copyrights()
	return {
		euphoria_copyright(),
		{"libffi", "Copyright (c) 1996-2026 Anthony Green, Red Hat, Inc and others"},
		{"miniz", "Copyright 2013-2014 RAD Game Tools and Valve Software\n" &
			"Copyright 2010-2014 Rich Geldreich and Tenacious Software LLC"},
		{"Monocypher", "Copyright (c) 2017-2023, Loup Vaillant\n" &
			"Copyright (c) 2017-2019, Michael Savage\n" &
			"Copyright (c) 2017-2023, Fabio Scotoni"},
		pcre_copyright(),
		{"SQLite", "In the public domain"},
		{"Unicode data", "Copyright (c) 1991-2026 Unicode, Inc."},
		{"yyjson", "Copyright (c) 2020 YaoYuan"}
	}
end function


--****
-- ## The start

--**
-- Gives when Neuphoria started, before it read the program.
--
-- Returns:
-- An atom, to compare with [`time`].
--
-- Example:
-- ```
-- printf(1, "Ready after %.2f seconds\n", time() - start_time())
-- -- such as Ready after 0.05 seconds
-- ```
public function start_time()
	return version_info[START_TIME]
end function


--****
-- ## Folders of libraries

--****
-- Built-in: function include_paths(integer convert)
--
-- Gives the folders in which Neuphoria looks for the files of an `include`.
--
-- Parameters:
-- - `convert`: has no effect. It is there for older programs.
--
-- Returns:
-- A sequence of paths, in the order in which they are searched.
--
-- Comments:
-- In a program made with `neuc` the list is empty. The folders would be those of the computer that made the
-- program, and it does not tell others about them.
--
-- Example:
-- ```
-- for folder in include_paths(0) do
--     puts(1, folder & "\n")
-- end for
-- ```
--
-- See Also:
-- [eu.cfg](../configuration.md), [include](../language/include.md), [`option_switches`]
