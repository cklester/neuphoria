-- (c) Copyright - See License.txt
--
-- Modularizes the code, while allowing files to explicitly include the
-- files they need.

ifdef ETYPE_CHECK then
	with type_check
elsedef
	without type_check
end ifdef

integer interpret
integer translate
integer do_extra_check
integer init_backend_rid = -1
integer backend_rid = -1
integer check_platform_rid = -1
integer target_plat = platform()

type valid_mode( sequence mode )
	return find(mode, {"interpret","translate"})
end type


export procedure set_mode( valid_mode mode, integer extra_check )
	interpret = equal( mode, "interpret" )
	translate = equal( mode, "translate" )
	do_extra_check = extra_check
end procedure

export procedure set_backend( integer rid )
	backend_rid = rid
end procedure

export procedure set_init_backend( integer rid )
	init_backend_rid = rid
end procedure

export procedure InitBackEnd( integer x )
	call_proc( init_backend_rid, {x} )
end procedure

export procedure BackEnd( atom x )
	call_proc( backend_rid, {x} )
end procedure

export procedure CheckPlatform()
	if check_platform_rid != -1 then
		call_proc( check_platform_rid, {} )
	end if
end procedure

export procedure set_check_platform( integer rid )
	check_platform_rid = rid
end procedure

export function get_interpret()
		return interpret
end function

export function get_translate()
	return translate
end function

export function get_extra_check()
	return do_extra_check
end function

export procedure set_target_platform( integer target )
	target_plat = target
end procedure

export function target_platform()
	return target_plat
end function
