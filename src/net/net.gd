## Playing with friends. The host's game runs the world, everybody else's shows it. Making the connection (join code, playit.gg
## relay, router, local network) is the part that was kept from the old game; what is new is how the world stays the same:
##   ask(what, args)    a player wants something; the host decides   -> World.on_ask
##   tell(what, args)   it happened, for everybody, in this order    -> World.on_tell
##   push / horde       where people and the dead are, many times a second; lost packets don't matter
## Alone, the same calls go straight to the own world, so there is one way through the game and not two.
extends Node

signal changed                       ## roster, code or state of the router
signal joined
signal join_failed(why: String)
signal lan_found(game: Dictionary)

enum Door { NONE, CHECKING, OPEN, MEET, UNSURE, SHARED, SHUT, RELAY, NO_RELAY }

const MOST := 8                      ## players, the host included
const KNOCK_TIME := 12.0             ## seconds until an address counts as dead
const COLORS: Array[Color] = [Color(0.45, 0.78, 0.95), Color(0.62, 0.85, 0.42), Color(0.95, 0.6, 0.85), Color(1.0, 0.75, 0.3),
		Color(0.7, 0.6, 1.0), Color(0.4, 0.9, 0.75), Color(1.0, 0.5, 0.4), Color(0.85, 0.85, 0.8)]
const MEET_TIME := 24.0             ## the same for a code, where both sides have to find each other
const LAN_TIME := 0.9                ## seconds the own network gets to answer first
const TAP_TIME := 10.0               ## how long the host calls a friend who wants in
## The friend has to call first. If a call comes in at a router before one went out, some of them take
## the line for busy and give the one going out another port.
const TAP_WAIT := 0.6
const AWAKE_EVERY := 12.0            ## routers forget a line nobody uses
const KEEP_EVERY := 30.0             ## how often guests hand their character to the host for the save

var active := false                  ## hosting or visiting
var guest := false                   ## somebody else runs the world
var door := Door.NONE
var code := ""                       ## to be passed on to friends, "" until known
var port := 0
var roster := {}                     ## peer id -> {"name", "character", "in_game"}
var parting := ""                    ## why the last game with friends ended, shown on the title screen

var _opener: PortOpener
var relay := {}                      ## host: the relay friends come in through, {"host", "port"}; empty = the usual way
var _relay_lookup := -1              # its name is being looked up
var _meeting := MeetingPoint.new()
var _approach: Approach              # friend: looking for a way in
var _tried_for := 0.0                # seconds with the address of the moment
var _found := {}                     # host: what the router said, see PortOpener._work
var _seen: Array[String] = []        # host: addresses the internet sees the port at
var _shifty := false                 # host: a different one for everybody
var _calling := {}                   # host: who wants in -> {"at": addresses, "left": seconds}
var _next_tap := 0.0
var _next_awake := 0.0
var _lan := LanFinder.new()
var _knocking := -1.0                # seconds since the first try to get in, below 0 = not trying
var _target := {}
var _early := {}                     # host: who has the level before the host has it
var _closing := false                # saying goodbye


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for part: Array in [["Lan", _lan], ["Meeting", _meeting]]:
		part[1].name = part[0]
		add_child(part[1])
	_lan.found.connect(_on_lan_found)
	_meeting.opened.connect(_judge_door)
	_meeting.heard.connect(_on_called)
	multiplayer.peer_disconnected.connect(_on_gone)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: _give_up("No answer."))
	multiplayer.server_disconnected.connect(func() -> void:
		if guest:
			_kicked("Lost connection to the host."))


func my_id() -> int:
	return multiplayer.get_unique_id() if active else 1


func my_name() -> String:
	return Settings.get_value("player_name")


func name_of(id: int) -> String:
	if not active:
		return Data.CAST[Game.character].name
	if not roster.has(id):
		return "Somebody"
	return roster[id].name if roster[id].name != "" else Data.CAST[roster[id].character].name


## A colour of their own for everybody, the same on every screen.
func color_of(id: int) -> Color:
	var ids := roster.keys()
	ids.sort()
	return COLORS[maxi(ids.find(id), 0) % COLORS.size()]


## How many are in the game right now, for everything that gets harder with more people.
func headcount() -> int:
	if not active:
		return 1
	return maxi(roster.values().reduce(func(n: int, p: Dictionary) -> int: return n + int(p.in_game), 0), 1)


# ---------------------------------------------------------------- hosting

## Opens the running (or next) game to friends. False if no port is free. `through` is the address a relay
## like playit.gg gave the host, see JoinCode.read_relay; friends then come in there and the router doesn't matter.
func host(through := {}) -> bool:
	if active:
		return not guest
	relay = through
	var peer := ENetMultiplayerPeer.new()
	port = 0
	for i in JoinCode.PORTS:
		var stun := Stun.new()               # has to ask from the very port the game will use
		if not stun.open(JoinCode.FIRST_PORT + i):
			continue
		if relay.is_empty():
			stun.wait()
		stun.close()
		_seen = stun.seen
		_shifty = stun.is_shifty()
		if peer.create_server(JoinCode.FIRST_PORT + i, MOST - 1) == OK:
			port = JoinCode.FIRST_PORT + i
			break
	if port == 0:
		return false
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	active = true
	guest = false
	parting = ""
	roster = {1: {"name": my_name(), "character": Game.character, "in_game": Game.world != null}}
	door = Door.CHECKING
	code = ""
	var mark := randi()                  # tells apart what looks the same, and knows what comes in twice
	_lan.answer(func() -> Dictionary: return {"mark": mark, "port": port, "code": code, "host": my_name(), "players": roster.size()})
	_found = {}
	if relay.is_empty():
		_opener = PortOpener.new()
		_opener.finished.connect(_on_door)
		_opener.open(port, "" if _seen.is_empty() else Approach.split(_seen[0])[0])
	else:
		_look_up_relay()
	get_tree().paused = false            # nobody waits behind a menu any more
	changed.emit()
	return true


## Codes carry numbers, relays go by names.
func _look_up_relay() -> void:
	if JoinCode.ip_to_int(relay.host) >= 0:
		_on_relay(relay.host)
	else:
		_relay_lookup = IP.resolve_hostname_queue_item(relay.host, IP.TYPE_IPV4)


func _on_relay(ip: String) -> void:
	code = JoinCode.make_relay(ip, relay.port)
	door = Door.RELAY if code != "" else Door.NO_RELAY
	if code == "":                        # friends can still type the address itself
		code = "%s:%d" % [relay.host, relay.port]
	changed.emit()


func _watch_relay_lookup() -> void:
	if _relay_lookup < 0:
		return
	var state := IP.get_resolve_item_status(_relay_lookup)
	if state == IP.RESOLVER_STATUS_WAITING:
		return
	var ip := IP.get_resolve_item_address(_relay_lookup) if state == IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(_relay_lookup)
	_relay_lookup = -1
	if active and not guest and not relay.is_empty():
		_on_relay(ip)


func _on_door(result: Dictionary) -> void:
	if not active or guest:
		return
	_found = result
	code = JoinCode.make(result.ip if result.ip != "" else local_ip(), port)
	_meeting.enter(code)
	_judge_door()


func _judge_door() -> void:
	if guest or not active or _found.is_empty():
		return
	if _found.open and not _found.shared:
		door = Door.OPEN
	elif _meeting.is_open() and not _shifty and not _seen.is_empty():
		door = Door.MEET
	elif _found.shared:
		door = Door.SHARED
	elif _found.ip != "":
		door = Door.UNSURE
	else:
		door = Door.SHUT
	changed.emit()


## Host: somebody with the code stands at the meeting point. Tells them where we are, and calls them.
func _on_called(message: Dictionary) -> void:
	if guest or not active or message.get("host", false) or (_calling.size() >= MOST and not _calling.has(message.me)):
		return
	var at := Approach.sound(message.get("at"))
	if not _calling.has(message.me):
		_calling[message.me] = {"wait": TAP_WAIT}
	_calling[message.me].merge({"at": at, "left": TAP_TIME}, true)
	var mine := _seen.duplicate()
	for ip: String in [_found.wan, local_ip()]:       # for neighbours behind the same provider's router, or the same one at home
		if ip != "" and not mine.has("%s:%d" % [ip, port]):
			mine.append("%s:%d" % [ip, port])
	_meeting.say({"host": true, "at": mine})


## Host: calls whoever wants in, and keeps the router from forgetting the line in between.
func _keep_line_open(delta: float) -> void:
	var line := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).host
	_next_awake -= delta
	if _next_awake <= 0.0:
		_next_awake = AWAKE_EVERY
		for server: Array in Stun.known():
			line.socket_send(server[0], server[1], Stun.request(Crypto.new().generate_random_bytes(12)))
	_next_tap -= delta
	if _next_tap > 0.0:
		return
	_next_tap = Approach.TAP_EVERY
	for who: String in _calling.keys():
		_calling[who].wait -= Approach.TAP_EVERY
		if _calling[who].wait > 0.0:
			continue
		for address: String in _calling[who].at:
			var to := Approach.split(address)
			line.socket_send(to[0], to[1], Approach.TAP)
		_calling[who].left -= Approach.TAP_EVERY
		if _calling[who].left <= 0.0:
			_calling.erase(who)


## What the state of the router means, for people who don't want to know what a router is.
func door_text() -> String:
	match door:
		Door.CHECKING:
			return "Asking your router to let your friends in..."
		Door.OPEN:
			return "Your router is open. Send this code to your friends."
		Door.MEET:
			return "Ready. Your router stays shut, so your friends and you will meet halfway. Send them this code."
		Door.UNSURE:
			return "Your router didn't open the door by itself (UPnP). Friends may not get in. If they can't, switch UPnP on in the router, or let one of them host."
		Door.SHARED:
			return "Your router sits behind another one (often the internet provider's), so friends from outside may not reach you. If they can't get in, let one of them host. In the same house the code works."
		Door.RELAY:
			return "Relay code. Keep the playit.gg program running, with its UDP tunnel pointing at 127.0.0.1, port %d." % port
		Door.NO_RELAY:
			return "The name of that relay couldn't be looked up. Friends can type the address itself. The playit.gg tunnel (UDP) has to point at 127.0.0.1, port %d." % port
		Door.SHUT:
			return "No internet connection found. The code works for everybody in your house."
	return ""


static func local_ip() -> String:
	var best := ""
	for ip in IP.get_local_addresses():
		if JoinCode.ip_to_int(ip) < 0 or ip.begins_with("127.") or ip.begins_with("169.254."):
			continue
		if ip.begins_with("192.168."):
			return ip
		if best == "" or ip.begins_with("10."):
			best = ip
	return best if best != "" else "127.0.0.1"


# ---------------------------------------------------------------- joining

## Tries to get in with what somebody typed: a code, or an address.
func join(text: String) -> void:
	leave()
	_target = JoinCode.read(text)
	if _target.is_empty():
		join_failed.emit("That isn't a join code. It looks like K7QF-2M9X, or K7QF-2M9X-4TR through a relay." if text.strip_edges() != "" else "Type the code your friend sent you.")
		return
	_knocking = 0.0
	_lan.search()
	if _target.code == "" or _target.get("relay", false):              # an address needs no looking around
		_knock()


func join_lan(game: Dictionary) -> void:
	leave()
	_target = game
	_knocking = 0.0
	_knock()


func is_joining() -> bool:
	return _knocking >= 0.0


func look_around(on: bool) -> void:
	if on:
		_lan.search()
		Stun.look_up()
	elif not active:
		_lan.stop()


func _on_lan_found(game: Dictionary) -> void:
	if is_joining() and not active and _target.get("code", "") != "" and game.get("code") == _target.code:
		_forget_approach()
		_target = game
		_knock()
	lan_found.emit(game)


func _knock() -> void:
	_tried_for = 0.0
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(_target.ip, _target.port, 0, 0, 0, _target.get("local", 0)) != OK:
		_give_up("That address doesn't work.")
		return
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	active = true
	guest = true


func _forget_approach() -> void:
	if _approach:
		_approach.close()
		_approach = null


func _on_connected() -> void:
	_forget_approach()
	_be_patient(1)
	_hello.rpc_id(1, _version(), my_name(), Game.character)


func _give_up(why: String) -> void:
	leave()
	join_failed.emit(why)


# ---------------------------------------------------------------- coming and going

## Ends playing together, on either side. The run itself goes on for the host.
func leave() -> void:
	_knocking = -1.0
	_lan.stop()
	_forget_approach()
	_meeting.leave()
	_calling.clear()
	if _relay_lookup >= 0:
		IP.erase_resolve_item(_relay_lookup)
		_relay_lookup = -1
	if not active:
		return
	if not guest and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_goodbye.rpc("The host closed the game.")
		_linger(func() -> bool: return multiplayer.get_peers().is_empty())
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	_closing = false
	active = false
	guest = false
	if _opener:
		_opener.close()
		_opener = null
	door = Door.NONE
	code = ""
	roster.clear()
	changed.emit()


## The last word has to get through before the line is cut.
func _linger(done: Callable) -> void:
	_closing = true
	var end := Time.get_ticks_msec() + 400
	while active and Time.get_ticks_msec() < end and not done.call():
		if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
			return
		multiplayer.poll()
		OS.delay_msec(5)


func _kicked(why: String) -> void:
	if not active:
		return
	var in_menu := is_joining()
	leave()
	if in_menu:
		join_failed.emit(why)
	else:
		parting = why
		Game.to_menu()


func _on_gone(id: int) -> void:
	if guest or not roster.has(id):
		return
	var who := name_of(id)
	roster.erase(id)
	_share_roster()
	tell("left", [id, who])


func _process(delta: float) -> void:
	_watch_relay_lookup()
	if is_joining():
		_knocking += delta
		if _approach:
			_approach.poll(delta)
			_tried_for += delta
			if _knocking > MEET_TIME:
				_give_up(_why_not())
			elif not active and not _approach.way.is_empty():
				_target = _approach.way
				_knock()
			elif active and not _approach.sure and _tried_for > Approach.TRY:
				multiplayer.multiplayer_peer.close()
				_approach.next()
				_target = _approach.way
				_knock()
		elif not active and _knocking > LAN_TIME:
			_approach = Approach.new(_target, _meeting)
		elif _knocking > KNOCK_TIME and _target.get("relay", false):
			_give_up("Nobody answered through the relay. The host has to keep the playit.gg program running, with a UDP tunnel, and the game open.")
		elif _knocking > KNOCK_TIME:
			_give_up("Nobody answered. Is the code right and the game open? The host has to click \"Allow\" when Windows asks about the firewall. If it still fails, let somebody else host.")
	if not active:
		return
	if not guest:
		_keep_line_open(delta)


func _why_not() -> String:
	if _approach.met:
		return "Your friend's game answered, but your two internet connections won't let each other through. Let somebody else host."
	if _meeting.is_open():
		return "Nobody has a game open with that code. It changes every time, so ask your friend for the newest one."
	return "Nobody answered. Is the code right and the game open? The host has to click \"Allow\" when Windows asks about the firewall. If it still fails, let somebody else host."


## Loading the town takes a while on both ends; nobody is thrown out for that. And ENet mustn't take
## the pause for a bad line: it would throw most of what moves away for many seconds.
func _be_patient(id: int) -> void:
	var peer := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if peer and peer.get_peer(id):
		peer.get_peer(id).set_timeout(0, 30000, 60000)
		peer.get_peer(id).throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


@rpc("any_peer", "reliable")
func _hello(version: String, who: String, character: StringName) -> void:
	if guest or not active:
		return
	var id := multiplayer.get_remote_sender_id()
	if version != _version():
		_goodbye.rpc_id(id, "The host plays version %s, you have %s. Everybody needs the same one." % [_version(), version])
		return
	if not Data.CAST.has(character):
		character = &"rick"
	_be_patient(id)
	roster[id] = {"name": who.strip_edges().left(18), "character": character, "hat": "", "in_game": false}
	_share_roster()
	_welcome.rpc_id(id, Game.run, Game.level(), roster)


## The run and the level the host is in; the newcomer builds it and then says so (arrived).
@rpc("authority", "reliable")
func _welcome(run: Dictionary, level: Dictionary, who: Dictionary) -> void:
	roster = who
	if is_joining():
		_knocking = -1.0
		_lan.stop()
		joined.emit()
	Game.visit(run, level)


func _share_roster() -> void:
	if _closing:                         # nobody left to tell
		return
	_set_roster.rpc(roster)
	changed.emit()


@rpc("authority", "reliable")
func _set_roster(who: Dictionary) -> void:
	roster = who
	changed.emit()


@rpc("authority", "reliable")
func _goodbye(why: String) -> void:
	_kicked.call_deferred(why)


## Host: everybody goes to another level.
func move_all(level: Dictionary) -> void:
	if not active or guest:
		return
	for id: int in roster:
		roster[id].in_game = false
	_share_roster()
	_move.rpc(Game.run, level)


@rpc("authority", "reliable")
func _move(run: Dictionary, level: Dictionary) -> void:
	Game.visit(run, level)


## The own level stands: the host sends what has happened in it so far.
func arrive(serial: int) -> void:
	if not active:
		return
	if guest:
		_arrived.rpc_id(1, serial, Game.character, Game.hat_of(Game.character))
	else:
		roster[1].character = Game.character
		roster[1].hat = Game.hat_of(Game.character)
		roster[1].in_game = true
		_share_roster()
		for id: int in _early:                # whoever was quicker than the host
			_let_in(id, _early[id][0], _early[id][1])
		_early.clear()


@rpc("any_peer", "reliable")
func _arrived(serial: int, character: StringName, hat := "") -> void:
	var id := multiplayer.get_remote_sender_id()
	if guest or not roster.has(id) or not Data.CAST.has(character):
		return
	roster[id].hat = hat if Data.HATS.has(hat) else ""
	if Game.world == null or serial > Game.world.serial or not roster[1].in_game:
		_early[id] = [serial, character]
		return
	_let_in(id, serial, character)


func _let_in(id: int, serial: int, character: StringName) -> void:
	if not roster.has(id) or serial != Game.world.serial:
		return
	var again: bool = roster[id].in_game
	roster[id].character = character
	roster[id].in_game = true
	_share_roster()
	_snapshot.rpc_id(id, serial, Game.world.snapshot())
	if not again:
		tell("came", [id, name_of(id)])


@rpc("authority", "reliable")
func _snapshot(serial: int, state: Dictionary) -> void:
	if Game.world and Game.world.serial == serial:
		Game.world.catch_up(state)


func set_character(id: StringName) -> void:
	if active and guest:
		_arrived.rpc_id(1, Game.world.serial if Game.world else -1, id, Game.hat_of(id))
	elif active:
		roster[1].character = id
		roster[1].hat = Game.hat_of(id)
		_share_roster()


@rpc("authority", "reliable")
func _run(run: Dictionary) -> void:
	Game.take_run(run)


func share_run() -> void:
	if active and not guest and not _closing:
		_run.rpc(Game.run)

# ---------------------------------------------------------------- the world

func ask(what: String, args: Array = []) -> void:
	if Game.world == null:
		return
	if guest:
		_ask.rpc_id(1, Game.world.serial, what, args)
	else:
		Game.world.on_ask(my_id(), what, args)


@rpc("any_peer", "reliable")
func _ask(serial: int, what: String, args: Array) -> void:
	if not guest and active and Game.world and Game.world.serial == serial and roster.has(multiplayer.get_remote_sender_id()):
		Game.world.on_ask(multiplayer.get_remote_sender_id(), what, args)


func tell(what: String, args: Array = []) -> void:
	if guest or Game.world == null:
		return
	if active and not _closing:
		_tell.rpc(Game.world.serial, what, args)
	Game.world.on_tell(what, args)


func tell_to(id: int, what: String, args: Array = []) -> void:
	if Game.world == null:
		return
	if id == my_id():
		Game.world.on_tell(what, args)
	elif active and roster.has(id):
		_tell.rpc_id(id, Game.world.serial, what, args)


@rpc("authority", "reliable")
func _tell(serial: int, what: String, args: Array) -> void:
	if Game.world and Game.world.serial == serial and Game.world.caught_up:
		Game.world.on_tell(what, args)


func push(state: Array) -> void:
	if active and Game.world and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_push.rpc(Game.world.serial, state)


@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func _push(serial: int, state: Array) -> void:
	if Game.world and Game.world.serial == serial:
		Game.world.on_push(multiplayer.get_remote_sender_id(), state)


## Shots are drawn on every screen; whoever misses one misses nothing.
func shot(pid: int, gun: StringName, from: Vector3, ends: PackedVector3Array) -> void:
	if active and Game.world and roster.size() > 1:
		_shot.rpc(Game.world.serial, pid, gun, from, ends)


@rpc("any_peer", "unreliable", "call_remote", 3)
func _shot(serial: int, pid: int, gun: StringName, from: Vector3, ends: PackedVector3Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if Game.world and Game.world.serial == serial and (pid == id or id == 1 and pid < 0):
		Game.world.shot_fx(pid, gun, from, ends, true)


func push_horde(state: PackedByteArray) -> void:
	if active and Game.world and roster.size() > 1:
		_horde.rpc(Game.world.serial, state)


@rpc("authority", "unreliable_ordered", "call_remote", 2)
func _horde(serial: int, state: PackedByteArray) -> void:
	if Game.world and Game.world.serial == serial and Game.world.horde:
		Game.world.horde.take(state)


static func _version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))
