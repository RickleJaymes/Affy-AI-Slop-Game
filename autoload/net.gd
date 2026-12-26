## Playing with friends. One of them hosts: their game runs the horde, the clock and the story, and
## everybody else's shows it. This node makes the connection (join code, router, local network), knows
## who is there and lets newcomers in; its children keep players, horde, town and story the same.
##
## A single player is in charge of everything as well, so the rest of the game only ever asks
## `Net.guest` ("somebody else runs the world") and `Net.active` ("there may be others").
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
## True while something only looks as if it happened: a friend's grenade, shown here, hurts nobody.
var ghost := false
var ghost_at := Vector3.ZERO         ## where its sounds come from
## True while a kill somebody else made is being announced.
var others_kill := false

var door := Door.NONE
var code := ""                       ## to be passed on to friends, "" until known
var port := 0
var roster := {}                     ## peer id -> {"name", "character", "in_game"}
var guests := {}                     ## host: guest token -> what their character was like, for the save
var parting := ""                    ## why the last game with friends ended, shown on the title screen

var crew := NetCrew.new()
var horde := NetHorde.new()
var town := NetTown.new()
var plot := NetPlot.new()
var loot := NetLoot.new()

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
var _tokens := {}                    # peer id -> guest token
var _waiting: Array[int] = []        # want in, and get in as soon as the run is up
var _knocking := -1.0                # seconds since the first try to get in, below 0 = not trying
var _target := {}
var _keep := 0.0
var _closing := false             # saying goodbye
var _kept := false                   # the host has the character as it is now


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for part: Array in [["Crew", crew], ["Horde", horde], ["Town", town], ["Plot", plot], ["Loot", loot], ["Lan", _lan], ["Meeting", _meeting]]:
		part[1].name = part[0]
		add_child(part[1])
	_lan.found.connect(_on_lan_found)
	_meeting.opened.connect(_judge_door)
	_meeting.heard.connect(_on_called)
	multiplayer.peer_disconnected.connect(_on_gone)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: _give_up("Nobody answered there."))
	multiplayer.server_disconnected.connect(func() -> void:
		if guest:
			_kicked("The connection to the host is gone."))


func my_id() -> int:
	return multiplayer.get_unique_id() if active else 1


func my_name() -> String:
	return Settings.get_value("player_name")


func name_of(id: int) -> String:
	if not roster.has(id):
		return "Somebody"
	if roster[id].name != "":
		return roster[id].name
	var who := CharacterData.find(roster[id].character)
	return who.display_name if who else "Somebody"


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


## Runs something with `ghost` on or off, and puts it back afterwards.
func as_ghost(on: bool, at: Vector3, what: Callable) -> void:
	var before := ghost
	ghost = on or before
	if ghost:
		ghost_at = at
	what.call()
	ghost = before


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
	roster = {1: {"name": my_name(), "character": _own_character(), "in_game": _game() != null}}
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
	if App.is_frozen(get_tree()):         # nobody waits behind a menu any more
		App.freeze(get_tree(), true)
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
	var token: String = Settings.get_value("guest_token")
	if token == "":
		token = Crypto.new().generate_random_bytes(8).hex_encode()
		Settings.set_value("guest_token", token)
	_hello.rpc_id(1, _version(), my_name(), token)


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
	elif guest:
		_kept = false
		if keep_character():
			_linger(func() -> bool: return _kept)
	crew.clear()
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
	_tokens.clear()
	_waiting.clear()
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
	get_tree().paused = not in_menu
	leave()
	if in_menu:
		join_failed.emit(why)
	else:
		parting = why
		App.to_menu(get_tree())


func _on_gone(id: int) -> void:
	if guest or not roster.has(id):
		return
	Events.notice.emit("%s left" % name_of(id), Events.NOTICE_WARN)
	roster.erase(id)
	_waiting.erase(id)
	_tokens.erase(id)
	crew.remove(id)
	loot.gone(id)
	_share_roster()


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
	if guest:
		_keep += delta
		if _keep > KEEP_EVERY:
			_keep = 0.0
			keep_character()
		return
	_keep_line_open(delta)
	if not _waiting.is_empty() and _game() and RunState.is_up(_game()):
		_let_in(_waiting.pop_front())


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
func _hello(version: String, who: String, token: String) -> void:
	if guest or not active:
		return
	var id := multiplayer.get_remote_sender_id()
	if version != _version():
		_goodbye.rpc_id(id, "The host plays version %s, you have %s. Everybody needs the same one." % [_version(), version])
		return
	_be_patient(id)
	roster[id] = {"name": who.strip_edges().left(18), "character": &"", "in_game": false}
	_tokens[id] = token.left(32)
	_waiting.append(id)
	Events.notice.emit("%s is joining" % name_of(id), Events.NOTICE_INFO)
	_share_roster()


## The world as it is now goes to the newcomer, who loads it like a saved run.
func _let_in(id: int) -> void:
	if not roster.has(id):
		return
	var state := RunState.capture_world(_game())
	state.meet_at = crew.spot_near_host()
	if guests.has(_tokens[id]):
		state.player = guests[_tokens[id]].player
	_welcome.rpc_id(id, var_to_bytes(state).compress(FileAccess.COMPRESSION_DEFLATE), roster)


@rpc("authority", "reliable")
func _welcome(packed: PackedByteArray, who: Dictionary) -> void:
	roster = who
	var state: Variant = bytes_to_var(packed.decompress_dynamic(64_000_000, FileAccess.COMPRESSION_DEFLATE))
	if not state is Dictionary:
		_kicked("The host sent something unreadable.")
		return
	if is_joining():
		_knocking = -1.0
		_lan.stop()
		joined.emit()
	crew.clear()
	while App.is_changing():
		await get_tree().process_frame
	if active:
		App.continue_run(get_tree(), state)


## The own character stands in the town: everybody may see it.
func enter(character: StringName) -> void:
	if not active:
		return
	if guest:
		_entered.rpc_id(1, character)
	else:
		roster[1].character = character
		roster[1].in_game = true
		_share_roster()


@rpc("any_peer", "reliable")
func _entered(character: StringName) -> void:
	var id := multiplayer.get_remote_sender_id()
	if guest or not roster.has(id):
		return
	roster[id].character = character
	roster[id].in_game = true
	Events.notice.emit("%s is here as %s" % [name_of(id), CharacterData.find(character).display_name], Events.NOTICE_ITEM)
	_share_roster()
	town.greet(id)
	loot.greet(id)
	plot.greet(id)


func _share_roster() -> void:
	if _closing:                         # nobody left to tell
		return
	_set_roster.rpc(roster)
	crew.match_roster()
	changed.emit()


@rpc("authority", "reliable")
func _set_roster(who: Dictionary) -> void:
	for id: int in who:
		if id != my_id() and who[id].in_game and not (roster.has(id) and roster[id].in_game) and _game() and GameState.running:
			Events.notice.emit("%s is here" % (who[id].name if who[id].name != "" else "Somebody"), Events.NOTICE_ITEM)
	for id: int in roster:
		if not who.has(id):
			Events.notice.emit("%s left" % name_of(id), Events.NOTICE_WARN)
	roster = who
	crew.match_roster()
	changed.emit()


@rpc("authority", "reliable")
func _goodbye(why: String) -> void:
	_kicked.call_deferred(why)


## Host: the game scene starts over (new run, or back to this morning). Everybody comes along.
func start_over() -> void:
	if not active or guest:
		return
	crew.clear()
	_waiting.clear()
	for id: int in roster:
		roster[id].in_game = false
		roster[id].character = &""
		if id != 1:
			_waiting.append(id)
	_set_roster.rpc(roster)


## Guests' characters travel with the host's save, so they can go on next time.
func keep_character() -> bool:
	var game := _game()
	var up := multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
	if not (guest and up and game and RunState.can_capture_player(game)):
		return false
	_take_character.rpc_id(1, RunState.capture_guest(game))
	return true


@rpc("any_peer", "reliable")
func _take_character(state: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not guest and _tokens.has(id):
		guests[_tokens[id]] = state
		_got_character.rpc_id(id)


@rpc("authority", "reliable")
func _got_character() -> void:
	_kept = true


func _own_character() -> StringName:
	var game := _game()
	return game.player.role.data.id if game and game.player.role.data else &""


func _game() -> Game:
	return get_tree().current_scene as Game


static func _version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))
