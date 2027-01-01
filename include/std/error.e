--****
-- # Errors and warnings
--
-- To stop a program because something is wrong, and to choose what the user sees then. How a program
-- can go on after an error is in [Errors](../language/errors.md).
--
-- | To | Use |
-- |---|---|
-- | stop with an error | [`crash`] |
-- | stop without one | [`abort`] |
-- | show the user a message of your own | [`crash_message`] |
-- | save something before the program ends | [`crash_routine`] |
-- | write an error to a log | [`error_text`] |
--
-- ## Routines

namespace error

constant
	M_CRASH_MESSAGE = 37,
	M_CRASH_FILE = 57,
	M_CRASH_ROUTINE = 66,
	M_CRASH = 67,
	M_WARNING_FILE = 72

--**
-- Stops the program with an error.
--
-- Parameters:
-- - `fmt`: the message. It can have codes such as `%d` and `%s`, as for [`printf`]
-- - `data`: the values for the codes
--
-- The message goes to the screen and to the file `ex.err`, with the place in the program. A
-- [try statement](../language/errors.md) can catch the error, as any other.
--
-- Write `%%` for a percent sign.
--
-- Example:
-- ```text
-- if not file_exists(name) then
--     crash("There is no file %s", {name})
-- end if
-- ```
--
-- See Also:
-- [`abort`], [`crash_message`], [`crash_file`], [try statement](../language/errors.md)

public procedure crash(sequence fmt, object data={})
	object msg
	msg = sprintf(fmt, data)
	machine_proc(M_CRASH, msg)
end procedure

--**
-- Sets what the user sees if an error ends the program.
--
-- Parameters:
-- - `msg`: the text, with a new line at its end. An empty text brings back the usual message
--
-- The file `ex.err` still has the real error.
--
-- Example:
-- ```
-- crash_message("Sorry, something went wrong. Please send us the file ex.err.\n")
-- crash_message("")     -- as usual again
-- ```
--
-- See Also:
-- [`crash_file`], [`crash_routine`]

public procedure crash_message(sequence msg)
	machine_proc(M_CRASH_MESSAGE, msg)
end procedure

--**
-- Sets the file that gets the details if an error ends the program.
--
-- Parameters:
-- - `file_path`: the name of the file. With an empty text nothing is written, to the screen neither
--
-- Without this, it is `ex.err` in the current folder.
--
-- Example:
-- ```
-- crash_file("myprog.log")
-- crash_file("ex.err")     -- as usual again
-- ```
--
-- See Also:
-- [`crash_message`], [`crash`]

public procedure crash_file(sequence file_path)
	machine_proc(M_CRASH_FILE, file_path)
end procedure

--****
-- Built-in: procedure abort(atom error)
--
-- Ends the program at once.
--
-- Parameters:
-- - `error`: the exit code of the program, from 0 to 255: 0 if all went well, another number if not
--
-- Open files are closed. `abort` is not an error: a `try` does not catch it.
--
-- Whoever started the program can look at the code: [`system_exec`] returns it, and in a batch file
-- it is `%errorlevel%`. A program that runs to its end has 0, and one that an error ended has 1.
--
-- Example:
-- ```text
-- if length(files) = 0 then
--     puts(2, "Which file?\n")
--     abort(1)
-- end if
-- ```
--
-- See Also:
-- [`crash`], [`system_exec`]

--**
-- Sets where warnings go.
--
-- Parameters:
-- - `file_path`: the name of a file. 0 is the screen, as usual, and -1 is for no warnings
--
-- Warnings are shown when the program ends. A program made with `neuc` has none: there, `neuc`
-- shows them.
--
-- Example:
-- ```
-- warning_file("warnings.txt")
-- warning_file(0)     -- to the screen again
-- ```
--
-- See Also:
-- [`warning`], [with / without](../language/with.md)

public procedure warning_file(object file_path)
	machine_proc(M_WARNING_FILE, file_path)
end procedure

--****
-- Built-in: procedure warning(sequence message)
--
-- Gives a warning about the program that is being read.
--
-- Parameters:
-- - `message`: a text between quotes, or a constant with one
--
-- The warning is there as soon as Neuphoria reads this line, whether the line runs or not. It is for
-- whoever works on the program, not for its users. `without warning` turns it off.
--
-- Use it in a library, for a routine that should no longer be used. Anyone who includes the file
-- gets the warning.
--
-- Example:
-- ```text
-- public function old_price(atom x)
--     warning("old_price() will go: use price()")
--     return price(x)
-- end function
-- ```
--
-- ```text
-- Warning { custom }:
-- 	old_price() will go: use price()
-- ```
--
-- See Also:
-- [`warning_file`], [with / without](../language/with.md)

--**
-- Sets a function to call when an error ends the program.
--
-- Parameters:
-- - `func`: the function. It gets one parameter, which is always 0
--
-- Use it to save work, or to write a note to a log. The program ends afterwards in any case. To go on
-- after an error, use a [try statement](../language/errors.md).
--
-- There can be several. The last one that was set comes first. If one returns something else than
-- 0, the others are not called. You cannot take one away.
--
-- The file `ex.err` is complete by then, so the function can read it.
--
-- Example:
-- ```text
-- function save_work(integer unused)
--     write_file("rescued.txt", document)
--     return 0
-- end function
-- crash_routine(save_work)
-- ```
--
-- See Also:
-- [`crash_message`], [`crash_file`], [Debugging](../guides/debugging.md)

public procedure crash_routine(object func)
	machine_proc(M_CRASH_ROUTINE, func)
end procedure

--**
-- Gives an error as text: its message, and the places in the program that led to it.
--
-- Parameters:
-- - `problem`: what a `catch` got
--
-- Returns:
-- The text. It has several lines, and no new line at its end.
--
-- Example:
-- ```text
-- try
--     run(job)
-- catch problem
--     puts(2, error_text(problem) & "\n")
-- end try
-- -- subscript value 9 is out of bounds, reading from a sequence of length 3
-- --     at jobs.ex:12 in price_of()
-- --     at jobs.ex:30 in run()
-- ```
--
-- See Also:
-- [`crash`], [try statement](../language/errors.md)

-- (object and not map, since Euphoria 4.1 reads this file to build neu)
public function error_text(object problem)
	sequence text = problem["message"], stack = problem["stack"]
	for i = 1 to length(stack) do
		object call = stack[i]
		text &= "\n    at " & call["file"]
		if call["line"] then -- a translated program does not always know it
			text &= sprintf(":%d", call["line"])
		end if
		text &= " in " & call["routine"]
		if call["routine"][1] != '<' then
			text &= "()"
		end if
	end for
	return text
end function
