## Finds games on the same network. The host answers calls, so friends in the same house can use the
## same code as everybody else, although most routers don't connect a house with itself.
class_name LanFinder
extends Node

signal found(game: Dictionary)          ## {"ip", "port", "code", "host", "players"}

const PORT := 27790
const TRIES := 6                         ## several games on one computer (tests) take the next one
const CALL := "AFFY?"
const ANSWER := "AFFY!"
const EVERY := 0.8

var _udp: PacketPeerUDP
var _about := Callable()                 # host: returns what to answer
var _listening := false
var _next := 0.0


## Host side: answers with what `about` returns.
func answer(about: Callable) -> void:
	stop()
	_about = about
	_udp = PacketPeerUDP.new()
	for i in TRIES:
		if _udp.bind(PORT + i) == OK:
			_listening = true
			return
	_udp = null


## Friend's side: calls out until stopped.
func search() -> void:
	stop()
	_about = Callable()
	_udp = PacketPeerUDP.new()
	_udp.set_broadcast_enabled(true)
	if _udp.bind(0) != OK:
		_udp = null
	_next = 0.0


func stop() -> void:
	if _udp:
		_udp.close()
	_udp = null
	_listening = false


func _process(delta: float) -> void:
	if _udp == null:
		return
	while _udp.get_available_packet_count() > 0:
		var text := _udp.get_packet().get_string_from_utf8()
		var ip := _udp.get_packet_ip()
		if _listening and text == CALL:
			_udp.set_dest_address(ip, _udp.get_packet_port())
			_udp.put_packet((ANSWER + JSON.stringify(_about.call())).to_utf8_buffer())
		elif not _listening and text.begins_with(ANSWER):
			var game: Variant = JSON.parse_string(text.trim_prefix(ANSWER))
			if game is Dictionary and game.has("port"):
				game.ip = ip
				game.port = int(game.port)
				found.emit(game)
	_next -= delta
	if not _listening and _next <= 0.0:
		_next = EVERY
		for i in TRIES:
			for address: String in ["255.255.255.255", "127.0.0.1"]:
				_udp.set_dest_address(address, PORT + i)
				_udp.put_packet(CALL.to_utf8_buffer())


func _exit_tree() -> void:
	stop()
