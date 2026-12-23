## Something free on a shop's counter, eaten or drunk on the spot. The next one takes a while.
class_name Serving
extends Node3D

var spot: Interactable
var seconds := 20.0            ## until the next one is ready

var _item: ItemData
var _offer := ""
var _busy := ""
var _wait := 0.0


## `at` = map marker on the counter.
static func create(at: Node3D, item: ItemData, offer: String, busy: String, p_seconds: float) -> Serving:
	var s := Serving.new()
	s._item = item
	s._offer = offer
	s._busy = busy
	s.seconds = p_seconds
	s.spot = Interactable.create(Vector3(0.7, 0.6, 0.7), at.global_position + Vector3.UP * 0.25, offer)
	s.spot.interacted.connect(s._serve)
	s.add_child(s.spot)
	s.set_physics_process(false)
	return s


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		spot.prompt = _offer
		set_physics_process(false)


func _serve(player: Player) -> void:
	if _wait > 0.0:
		Events.notice.emit(_busy, Events.NOTICE_INFO)
		return
	_wait = seconds
	spot.prompt = _busy
	set_physics_process(true)
	player.item_use.serve(_item)
