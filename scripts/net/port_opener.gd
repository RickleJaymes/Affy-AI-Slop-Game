## Asks the router to let friends in (UPnP), on a thread of its own because routers take their time.
## Without UPnP it at least finds out which address the internet sees (STUN), for ports opened by hand.
class_name PortOpener
extends RefCounted

signal finished(result: Dictionary)          ## see _work

const LABEL := "AFFY AI SLOP"
static var stun_servers: Array[String] = ["stun.l.google.com:19302", "stun.cloudflare.com:3478"]

var _thread: Thread
var _upnp: UPNP
var _port := 0


func open(port: int) -> void:
	_port = port
	_thread = Thread.new()
	_thread.start(_work.bind(port, UPNP.new()))


## {"open": did the router agree, "ip": address seen from outside ("" = unknown), "shared": the
## provider puts several homes behind one address, "router": whether one answered at all}
func _work(port: int, upnp: UPNP) -> void:
	var result := {"open": false, "ip": "", "shared": false, "router": false}
	if upnp.discover(2500, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and upnp.get_gateway() and upnp.get_gateway().is_valid_gateway():
		result.router = true
		# Some routers only do limited leases, others only endless ones.
		for lease: int in [0, 86400]:
			if upnp.add_port_mapping(port, port, LABEL, "UDP", lease) == UPNP.UPNP_RESULT_SUCCESS:
				result.open = true
				_upnp = upnp
				break
		result.ip = upnp.query_external_address()
	for i in upnp.get_device_count():        # a router that has no address on the internet itself
		if upnp.get_device(i).igd_status == UPNPDevice.IGD_STATUS_DISCONNECTED:
			result.router = true
			result.shared = true
	var seen := _ask_stun()
	if JoinCode.ip_to_int(result.ip) < 0:
		result.ip = seen
		result.shared = result.shared and seen != "" and not result.open
	elif JoinCode.is_private(result.ip) or (seen != "" and seen != result.ip):
		result.shared = true                 # the router itself sits behind another one
		if seen != "":
			result.ip = seen
	_done.call_deferred(result)


func _done(result: Dictionary) -> void:
	_thread.wait_to_finish()
	_thread = null
	finished.emit(result)


## Takes the opening back. Waits for the router, but not for long.
func close() -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
	if _upnp:
		_upnp.delete_port_mapping(_port, "UDP")
		_upnp = null


## The address a server on the internet sees this computer at, or "".
static func _ask_stun() -> String:
	for server in stun_servers:
		var ip := IP.resolve_hostname(server.get_slice(":", 0), IP.TYPE_IPV4)
		if ip == "":
			continue
		var found := ask_stun_at(ip, server.get_slice(":", 1).to_int())
		if found != "":
			return found
	return ""


static func ask_stun_at(ip: String, port: int, patience := 700) -> String:
	var udp := PacketPeerUDP.new()
	if udp.connect_to_host(ip, port) != OK:
		return ""
	var id := Crypto.new().generate_random_bytes(12)
	var ask := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
	ask.append_array(id)
	for attempt in 2:
		udp.put_packet(ask)
		var until := Time.get_ticks_msec() + patience
		while Time.get_ticks_msec() < until:
			if udp.get_available_packet_count() > 0:
				return _read_stun(udp.get_packet(), id)
			OS.delay_msec(10)
	return ""


static func _read_stun(answer: PackedByteArray, id: PackedByteArray) -> String:
	if answer.size() < 20 or answer.slice(8, 20) != id:
		return ""
	var at := 20
	while at + 8 <= answer.size():
		var kind := answer[at] << 8 | answer[at + 1]
		var size := answer[at + 2] << 8 | answer[at + 3]
		if kind in [0x0001, 0x0020] and size >= 8 and answer[at + 5] == 1:
			var number := 0
			for i in 4:
				number = number << 8 | answer[at + 8 + i]
			return JoinCode.int_to_ip(number ^ 0x2112A442 if kind == 0x0020 else number)
		at += 4 + size + (4 - size % 4) % 4
	return ""
