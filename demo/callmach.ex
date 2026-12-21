--****
-- === callmach.ex
--
-- Examples of calling a machine code routine from Euphoria

include std/os.e
include std/machine.e
include std/dll.e
include std/console.e
include std/convert.e

sequence add_code
integer r, x, w 
atom y
atom code_space
sequence vc
sequence string_copy_code, string
atom string_space, screen_location
atom screen

clear_screen()

-- Example #1 - Any Platform 
-- Use define_c_func() to allow parameters to be passed to machine code. 
-- This particular example demonstrates integer calculations only.


ifdef X86_64 then
	-- 64-bit code gets its parameters in registers, not on the stack:
	-- different ones on Windows than on Linux and macOS
	ifdef WINDOWS then
		add_code = {
			#8D, #04, #11,             -- lea   eax, [rcx+rdx]
			#C3                        -- ret
		}
	elsedef
		add_code = {
			#8D, #04, #37,             -- lea   eax, [rdi+rsi]
			#C3                        -- ret
		}
	end ifdef
elsifdef X86 then
	add_code = {
	       -- first int argument is at stack offset +4, 2nd int is at +8 
	       #8B, #44, #24, #04,        -- mov   eax, +4[esp]
	       #03, #44, #24, #08,        -- add   eax, +8[esp]
	       #C2, #00, #08 * (platform() = WIN32) -- ret 8  -- pop 8 bytes off the stack
	}
elsedef
	puts(1, "This demo has machine code for x86 processors only.\n")
	abort(1)
end ifdef

code_space = allocate_code(add_code)
    
r = define_c_func("", code_space, {C_INT, C_INT}, C_INT)

x = -17
w = 80
printf(1, "  the result of %d + %d is: %d\n", {x, w, c_func(r, {x, w})})

free_code(code_space,length(add_code))


-- Example #2
-- Use define_c_func() to allow parameters to be passed
-- to machine code. 
-- 32-bit code returns floating-point results in ST(0), the top of the
-- floating-point register stack; 64-bit code returns them in xmm0.

sequence multiply_code
ifdef X86_64 then
	ifdef WINDOWS then
		multiply_code = {
			#F2, #0F, #2A, #C1,        -- cvtsi2sd xmm0, ecx
			#F2, #0F, #59, #C1,        -- mulsd    xmm0, xmm1
			#C3                        -- ret
		}
	elsedef
		multiply_code = {
			#F2, #0F, #2A, #CF,        -- cvtsi2sd xmm1, edi
			#F2, #0F, #59, #C1,        -- mulsd    xmm0, xmm1
			#C3                        -- ret
		}
	end ifdef
elsedef
	multiply_code = {
	   -- int argument is at stack offset +4, double is at +8 
	   #DB, #44, #24, #04,        -- fild  dword ptr +4[esp]
	   #DC, #4C, #24, #08,        -- fmul  qword ptr +8[esp]
	   #C2, #0C * (platform()=WIN32), #00  -- ret C -- pop 12 (or 0) bytes 
						   -- off the stack
	}
end ifdef

code_space = allocate_code(multiply_code)

r = define_c_func("", code_space, {C_INT, C_DOUBLE}, C_DOUBLE)

x = 7
y = 8.5
printf(1, "  the result of %d * %.2f is: %g\n",  
      {x, y, c_func(r, {x, y})})

free_code(code_space,length(multiply_code))
maybe_any_key("Finished.  Press any key to exit.\n")

