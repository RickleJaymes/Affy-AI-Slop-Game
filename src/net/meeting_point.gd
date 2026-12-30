## Where a friend and the host find each other when neither can simply call the other: public message
## boards on the internet (MQTT 3.1.1), which anybody may use and both only ever call themselves.
## All that is left there are the two addresses, in a room named after the join code and locked with
## it; the game itself never goes through here. Several boards at once, in case one is closed.
class_name MeetingPoint
extends Node

signal opened                                ## the first board let us in
signal heard(message: Dictionary)

const AGAIN := 6.0                           ## seconds until it tries a board again
const ALIVE := 25.0
const LONGEST := 4096
const ROUNDS := 20000                        ## see _stretch

static var boards: Array[String] = ["broker.hivemq.com:1883", "broker.emqx.io:1883", "test.mosquitto.org:1883"]

var _room := ""
var _key := PackedByteArray()
var _me := Crypto.new().generate_random_bytes(8).hex_encode()
var _lines: Array[Line] = []


class Line:
	var where := ""
	var tcp: StreamPeerTCP
	var looking := IP.RESOLVER_INVALID_ID
	var asked := false
	var ready := false
	var age := 0.0
	var idle := 0.0
	var buffer := PackedByteArray()


func enter(code: String) -> void:
	leave()
	var slow := _stretch(code).hex_encode()
	_room = "affy-ai-slop/" + ("room " + slow).sha256_text().left(32)
	_key = ("key " + slow).sha256_buffer()
	for board in boards:
		var line := Line.new()
		line.where = board
		line.age = AGAIN
		_lines.append(line)


## A code is short enough to try them all. This makes every try cost something.
static func _stretch(code: String) -> PackedByteArray:
	var mixed := code.sha256_buffer()
	var context := HashingContext.new()
	for i in ROUNDS:
		context.start(HashingContext.HASH_SHA256)
		context.update(mixed)
		mixed = context.finish()
	return mixed


func leave() -> void:
	for line in _lines:
		_hang_up(line)
	_lines.clear()


func is_open() -> bool:
	return _lines.any(func(l: Line) -> bool: return l.ready)


## Everybody in the room hears it, on every board that is open. `message` must fit into JSON.
func say(message: Dictionary) -> void:
	message.me = _me
	var packet := _text(_room) + _lock(JSON.stringify(message).to_utf8_buffer())
	for line in _lines:
		if line.ready:
			_send(line, 0x30, packet)


func _exit_tree() -> void:
	leave()


func _process(delta: float) -> void:
	for line in _lines:
		_attend(line, delta)


func _attend(line: Line, delta: float) -> void:
	line.age += delta
	line.idle += delta
	if line.tcp == null:
		_call(line)
		return
	line.tcp.poll()
	var state := line.tcp.get_status()
	if state == StreamPeerTCP.STATUS_CONNECTING and line.age < AGAIN:
		return
	if state != StreamPeerTCP.STATUS_CONNECTED or (not line.ready and line.age > AGAIN):
		_hang_up(line)
		return
	if not line.asked:
		line.asked = true
		line.tcp.set_no_delay(true)
		_send(line, 0x10, _text("MQTT") + PackedByteArray([4, 2, 0, 60]) + _text("affy-" + _me + str(_lines.find(line))))
	if line.ready and line.idle > ALIVE:
		_send(line, 0xC0, PackedByteArray())
	var waiting := line.tcp.get_available_bytes()
	if waiting > 0:
		line.buffer.append_array(line.tcp.get_data(waiting)[1])
	while _read(line):
		pass


func _call(line: Line) -> void:
	if line.looking == IP.RESOLVER_INVALID_ID:
		if line.age < AGAIN:
			return
		line.looking = IP.resolve_hostname_queue_item(line.where.get_slice(":", 0), IP.TYPE_IPV4)
		line.age = 0.0
		return
	var state := IP.get_resolve_item_status(line.looking)
	if state == IP.RESOLVER_STATUS_WAITING:
		return
	var ip := IP.get_resolve_item_address(line.looking) if state == IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(line.looking)
	line.looking = IP.RESOLVER_INVALID_ID
	line.age = 0.0
	if ip == "":
		return
	line.tcp = StreamPeerTCP.new()
	if line.tcp.connect_to_host(ip, line.where.get_slice(":", 1).to_int()) != OK:
		line.tcp = null


func _hang_up(line: Line) -> void:
	if line.tcp:
		line.tcp.disconnect_from_host()
		line.tcp = null
	if line.looking != IP.RESOLVER_INVALID_ID:
		IP.erase_resolve_item(line.looking)
		line.looking = IP.RESOLVER_INVALID_ID
	line.asked = false
	line.ready = false
	line.age = 0.0
	line.buffer.clear()


## Takes one packet off the pile. False if there isn't a whole one.
func _read(line: Line) -> bool:
	var size := 0
	var at := 1
	while true:
		if at >= line.buffer.size():
			return false
		size |= (line.buffer[at] & 127) << (7 * (at - 1))
		at += 1
		if line.buffer[at - 1] < 128:
			break
		if at > 4:
			_hang_up(line)
			return false
	if size > LONGEST:                       # nothing we would send
		_hang_up(line)
		return false
	if line.buffer.size() < at + size:
		return false
	var kind := line.buffer[0] >> 4
	var body := line.buffer.slice(at, at + size)
	line.buffer = line.buffer.slice(at + size)
	match kind:
		2:                                   # welcome: into the room
			if size < 2 or body[1] != 0:
				_hang_up(line)
				return false
			_send(line, 0x82, PackedByteArray([0, 1]) + _text(_room) + PackedByteArray([0]))
		9:
			var first := not is_open()
			line.ready = true
			if first:
				opened.emit()
		3:
			if size > 2:
				_hear(body.slice(2 + (body[0] << 8 | body[1])))
	return line.tcp != null


func _hear(locked: PackedByteArray) -> void:
	var plain := _unlock(locked)
	if plain.is_empty():
		return
	var json := JSON.new()
	if json.parse(plain.get_string_from_utf8()) == OK and json.data is Dictionary and json.data.get("me") is String and json.data.me != _me:
		heard.emit(json.data)


func _send(line: Line, kind: int, body: PackedByteArray) -> void:
	var packet := PackedByteArray([kind])
	var left := body.size()
	while true:
		packet.append(left & 127 | (128 if left > 127 else 0))
		left >>= 7
		if left == 0:
			break
	line.tcp.put_data(packet + body)
	line.idle = 0.0


static func _text(text: String) -> PackedByteArray:
	var bytes := text.to_utf8_buffer()
	return PackedByteArray([bytes.size() >> 8, bytes.size() & 255]) + bytes


## Start, scrambled message, seal.
func _lock(plain: PackedByteArray) -> PackedByteArray:
	var start := Crypto.new().generate_random_bytes(16)
	var fill := 16 - plain.size() % 16
	plain = plain.duplicate()
	for i in fill:
		plain.append(fill)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _key, start)
	var out := start + aes.update(plain)
	aes.finish()
	return out + _seal(out)


func _unlock(locked: PackedByteArray) -> PackedByteArray:
	var size := locked.size() - 16
	if size < 32 or size % 16 != 0 or _seal(locked.slice(0, size)) != locked.slice(size):
		return PackedByteArray()
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _key, locked.slice(0, 16))
	var plain := aes.update(locked.slice(16, size))
	aes.finish()
	return plain.slice(0, plain.size() - clampi(plain[-1], 1, 16))


func _seal(what: PackedByteArray) -> PackedByteArray:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _key, what).slice(0, 16)
