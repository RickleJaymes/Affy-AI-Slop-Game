## A friend's way in. Routers let nobody in who wasn't called first, so both sides call each other at
## the same time: each router then takes the other one's call for an answer ("hole punching"). Where
## to call, they tell each other at the MeetingPoint. As soon as a call of the host's comes through,
## it is known which address works. If none does, the addresses are simply tried one after the other,
## which is enough for a host whose router is open.
class_name Approach
extends RefCounted

const SAY_EVERY := 1.2
const TAP_EVERY := 0.2
const TAP := [0]                             ## too short for ENet, which drops it
const ALONE := 4.0                           ## seconds until it stops waiting for the meeting point
const LISTEN := 8.0                          ## seconds until it stops waiting for the host's call
const TRY := 2.5                             ## seconds for each address then
const MOST_WAYS := 8

var way := {}                                ## {"ip", "port", "local"} once there is one
var sure := false                            ## the host was heard there
var met := false                             ## the host answered at the meeting point

var _meeting: MeetingPoint
var _stun := Stun.new()                      # finds out our own address, first of all
var _ear: PacketPeerUDP                      # then listens on the same port
var _port := 0
var _ways: Array[String] = []                # "address:port"
var _mine: Array[String] = []
var _age := 0.0
var _tried := -1
var _next_say := 0.0
var _next_tap := 0.0


func _init(first: Dictionary, meeting: MeetingPoint) -> void:
	_ways.append("%s:%d" % [first.ip, first.port])
	_meeting = meeting
	_meeting.enter(first.code)
	_meeting.heard.connect(_on_heard)
	_stun.open(0)


func poll(delta: float) -> void:
	_age += delta
	if _stun:
		if not _stun.poll():
			return
		_port = _stun.local_port
		_mine = _stun.seen
		_ear = _stun.hand_over()
		_stun = null
	_next_say -= delta
	if _next_say <= 0.0 and _meeting.is_open():
		_next_say = SAY_EVERY
		_meeting.say({"at": _mine})
	_next_tap -= delta
	if _next_tap <= 0.0:
		_next_tap = TAP_EVERY
		for address in _ways if _ear else []:
			var to := split(address)
			_ear.set_dest_address(to[0], to[1])
			_ear.put_packet(PackedByteArray(TAP))
	if _ear:
		_listen()


func _listen() -> void:
	while _ear.get_available_packet_count() > 0:
		if _ear.get_packet() == PackedByteArray(TAP):
			way = {"ip": _ear.get_packet_ip(), "port": _ear.get_packet_port(), "local": _port}
			sure = true
			break
	if sure or _age > LISTEN or (_age > ALONE and not _meeting.is_open()):
		_ear.close()                         # the game itself needs the port now
		_ear = null
		if not sure:
			next()


## Nobody called, so it is trial and error: `way` becomes the next address.
func next() -> void:
	_tried = (_tried + 1) % _ways.size()
	var to := split(_ways[_tried])
	way = {"ip": to[0], "port": to[1], "local": _port}


func close() -> void:
	if _stun:
		_stun.close()
		_stun = null
	if _ear:
		_ear.close()
		_ear = null
	if _meeting.heard.is_connected(_on_heard):
		_meeting.heard.disconnect(_on_heard)
	_meeting.leave()


func _on_heard(message: Dictionary) -> void:
	if not message.get("host", false):               # another friend, on the way in like us
		return
	met = true
	for address in sound(message.get("at")):
		if not _ways.has(address) and _ways.size() < MOST_WAYS:
			_ways.append(address)


## What came in from outside, and really is a list of addresses.
static func sound(list: Variant) -> Array[String]:
	var good: Array[String] = []
	if list is Array:
		for address: Variant in list:
			if address is String and good.size() < 6 and address.count(":") == 1:
				var parts := split(address)
				if JoinCode.ip_to_int(parts[0]) >= 0 and parts[1] > 1023 and parts[1] < 65536 and not good.has(address):
					good.append(address)
	return good


## "address:port" -> [address, port]
static func split(address: String) -> Array:
	return [address.get_slice(":", 0), address.get_slice(":", 1).to_int()]
