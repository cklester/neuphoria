include std/unittest.e
include std/socket.e as sock
-- UDP, the address of a socket, and multicast. All of it stays on this computer.

function udp()
	return sock:create(sock:AF_INET, sock:SOCK_DGRAM, 0)
end function

-- what arrives within some seconds, or 0
function arrives(sock:socket s, atom seconds = 5)
	if length(sock:poll({s}, {sock:POLL_READ}, seconds)) = 0 then
		return 0
	end if
	return sock:receive_from(s)
end function

procedure answers()
	sock:socket server = udp(), client = udp()
	test_equal("bind to a port that the system picks", sock:OK, sock:bind(server, "127.0.0.1", 0))
	test_equal("bind the client", sock:OK, sock:bind(client, "127.0.0.1", 0))
	sequence here = sock:local_address(server), there = sock:local_address(client)
	test_equal("local_address", "127.0.0.1", here[1])
	test_true("a port was picked", here[2] > 0 and here[2] < 65536 and here[2] != there[2])

	test_equal("send_to", 5, sock:send_to(client, "hello", here[1], here[2]))
	object packet = arrives(server)
	test_equal("receive_from gives the sender", there & {"hello"}, packet)
	if sequence(packet) then
		test_equal("answer", 4, sock:send_to(server, "back", packet[1], packet[2]))
		test_equal("the answer arrives", here & {"back"}, arrives(client))
	end if

	-- a packet is never cut, an empty one is a packet too
	sequence large = repeat('a', 9000) & "end"
	test_equal("send a large packet", length(large), sock:send_to(client, large, here[1], here[2]))
	test_equal("a large packet arrives whole", there & {large}, arrives(server))
	test_equal("send an empty packet", 0, sock:send_to(client, "", here[1], here[2]))
	test_equal("an empty packet arrives", there & {""}, arrives(server))
	test_equal("send to no address", sock:ERR_FAULT, sock:send_to(client, "a", "nonsense", here[2]))

	object ignored = sock:close(server)
	ignored = sock:close(client)
	test_true("local_address of a closed socket", integer(sock:local_address(server)))
end procedure
answers()

procedure tcp()
	sock:socket server = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0),
		client = sock:create(sock:AF_INET, sock:SOCK_STREAM, 0)
	test_equal("tcp: bind", sock:OK, sock:bind(server, "127.0.0.1", 0))
	test_equal("tcp: listen", sock:OK, sock:listen(server, 1))
	sequence here = sock:local_address(server)
	test_equal("tcp: no address", sock:ERR_FAULT, sock:connect(client, "nonsense", 80))
	test_equal("tcp: connect", sock:OK, sock:connect(client, here[1], here[2]))
	sequence accepted = sock:accept(server)
	test_equal("tcp: the port of the server's end", here, sock:local_address(accepted[1]))
	test_true("tcp: connect what is connected", sock:connect(accepted[1], here[1], here[2]) < 0)
	test_true("tcp: bind what is connected", sock:bind(accepted[1], here[1], 0) < 0)
	object ignored = sock:close(accepted[1])
	ignored = sock:close(client)
	ignored = sock:close(server)
end procedure
tcp()

constant GROUP = "239.77.33.11", HERE = "127.0.0.1"
procedure multicast()
	sock:socket hears = udp(), says = udp()
	test_equal("multicast: bind", sock:OK, sock:bind(hears, "0.0.0.0", 0))
	sequence address = sock:local_address(hears)
	test_equal("join_multicast", sock:OK, sock:join_multicast(hears, GROUP, HERE))
	test_equal("set_multicast_interface", sock:OK, sock:set_multicast_interface(says, HERE))
	test_equal("set_multicast_ttl", sock:OK, sock:set_multicast_ttl(says, 0))
	test_equal("set_multicast_loop", sock:OK, sock:set_multicast_loop(says, 1))
	test_equal("send to the group", 3, sock:send_to(says, "all", GROUP, address[2]))
	object packet = arrives(hears)
	test_true("the group gets it", sequence(packet))
	if sequence(packet) then
		test_equal("what the group gets", "all", packet[3])
	end if

	test_equal("leave_multicast", sock:OK, sock:leave_multicast(hears, GROUP, HERE))
	object sent = sock:send_to(says, "more", GROUP, address[2])
	test_equal("nothing after leaving", 0, arrives(hears, 0.3))
	test_true("leave twice", sock:leave_multicast(hears, GROUP, HERE) < 0)

	test_equal("join no address", sock:ERR_FAULT, sock:join_multicast(hears, "nonsense"))
	test_equal("join on no address", sock:ERR_FAULT, sock:join_multicast(hears, GROUP, "nonsense"))
	test_true("join what is no group", sock:join_multicast(hears, "10.0.0.1", HERE) < 0)
	test_equal("ttl too high", sock:ERR_INVAL, sock:set_multicast_ttl(says, 256))
	object ignored = sock:close(hears)
	ignored = sock:close(says)
end procedure
multicast()

test_report()
