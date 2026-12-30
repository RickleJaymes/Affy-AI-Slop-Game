## Asks servers on the internet which address and port they see one of our ports at (STUN, RFC 8489).
## Asking two of them from the same port tells whether friends can find that port, too: if both see
## the same one, it is the same for everybody.
class_name Stun
extends RefCounted

const AGAIN := 250                   ## milliseconds until it asks once more
const PATIENCE := 800

static var servers: Array[String] = ["stun.l.google.com:19302", "stun.cloudflare.com:3478"]
static var _found := {}              # name -> address
static var _looking := {}            # name -> id of the resolver

var local_port := 0
var seen: Array[String] = []         ## "address:port", one for each server that answered

var _udp := PacketPeerUDP.new()
var _id := Crypto.new().generate_random_bytes(12)
var _started := 0
var _asked := -AGAIN
var _answered := {}


## Finds the servers' addresses in the background. Costs nothing if they are known.
static func look_up() -> void:
	for server in servers:
		var name := server.get_slice(":", 0)
		if name.is_valid_ip_address():
			_found[name] = name
		elif _looking.has(name):
			var state := IP.get_resolve_item_status(_looking[name])
			if state == IP.RESOLVER_STATUS_WAITING:
				continue
			if state == IP.RESOLVER_STATUS_DONE:
				_found[name] = IP.get_resolve_item_address(_looking[name])
			IP.erase_resolve_item(_looking[name])
			_looking.erase(name)
		elif not _found.has(name):
			var id := IP.resolve_hostname_queue_item(name, IP.TYPE_IPV4)
			if id != IP.RESOLVER_INVALID_ID:
				_looking[name] = id


## [address, port] of every server known so far.
static func known() -> Array:
	var list := []
	for server in servers:
		if _found.get(server.get_slice(":", 0), "") != "":
			list.append([_found[server.get_slice(":", 0)], server.get_slice(":", 1).to_int()])
	return list


## False if the port is taken. 0 takes any.
func open(port: int) -> bool:
	if _udp.bind(port) != OK:
		return false
	local_port = _udp.get_local_port()
	_started = Time.get_ticks_msec()
	look_up()
	return true


## True when there is nothing left to wait for.
func poll() -> bool:
	look_up()
	var now := Time.get_ticks_msec()
	if now - _asked >= AGAIN:
		_asked = now
		for server: Array in known():
			if not _answered.has(server[0]):
				_udp.set_dest_address(server[0], server[1])
				_udp.put_packet(request(_id))
	while _udp.get_available_packet_count() > 0:
		var what := read(_udp.get_packet(), _id)
		var who := _udp.get_packet_ip()
		if not what.is_empty() and not _answered.has(who):
			_answered[who] = true
			seen.append("%s:%d" % [what.ip, what.port])
	return seen.size() >= servers.size() or now - _started > PATIENCE


## For when nothing can be shown meanwhile anyway. Takes a few hundredths of a second as a rule.
func wait() -> void:
	while not poll():
		OS.delay_msec(4)


func close() -> void:
	_udp.close()


## The open port itself, for whoever goes on with it.
func hand_over() -> PacketPeerUDP:
	return _udp


## Every server sees another port, so nobody can know in advance which one a friend will see.
func is_shifty() -> bool:
	return seen.size() > 1 and seen[0] != seen[1]


static func request(id: PackedByteArray) -> PackedByteArray:
	return PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42]) + id


## {"ip", "port"}, or {} if it isn't an answer to that question.
static func read(answer: PackedByteArray, id: PackedByteArray) -> Dictionary:
	if answer.size() < 20 or answer.slice(8, 20) != id:
		return {}
	var at := 20
	while at + 12 <= answer.size():
		var kind := answer[at] << 8 | answer[at + 1]
		var size := answer[at + 2] << 8 | answer[at + 3]
		if kind in [0x0001, 0x0020] and size >= 8 and answer[at + 5] == 1:
			var port := answer[at + 6] << 8 | answer[at + 7]
			var number := 0
			for i in 4:
				number = number << 8 | answer[at + 8 + i]
			if kind == 0x0020:
				port ^= 0x2112
				number ^= 0x2112A442
			return {"ip": JoinCode.int_to_ip(number), "port": port}
		at += 4 + size + (4 - size % 4) % 4
	return {}
