## Asks the router to let friends in (UPnP), on a thread of its own because routers take their time.
## Without UPnP it at least finds out which address the internet sees (Stun), for ports opened by hand.
class_name PortOpener
extends RefCounted

signal finished(result: Dictionary)          ## see _work

const LABEL := "AFFY AI SLOP"

var _thread: Thread
var _upnp: UPNP
var _port := 0


## `seen` is the address the internet sees, "" if nobody said.
func open(port: int, seen: String) -> void:
	_port = port
	_thread = Thread.new()
	_thread.start(_work.bind(port, seen, UPNP.new()))


## {"open": did the router agree, "ip": address seen from outside ("" = unknown), "shared": the
## provider puts several homes behind one address, "router": whether one answered at
## all, "wan": the address the router itself has}
func _work(port: int, seen: String, upnp: UPNP) -> void:
	var result := {"open": false, "ip": "", "shared": false, "router": false, "wan": ""}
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
	result.wan = result.ip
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
