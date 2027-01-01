## Everything that can be carried: guns, things to hit with, what heals, what gets put down.
class_name Arsenal

## damage per bullet; rate = shots a second; spread and aim in degrees; bloom = added per shot; kick = how far up, in radians;
## near/far = metres between which damage falls to `least`; push = how hard it hits what it hits (1 staggers, 2 knocks down);
## through = how many of them one bullet goes through.
const GUNS := {
	&"rattler": {"name": "Rattler", "kind": "Submachine gun", "slot": 0, "text": "Sprays fast. Great up close, runs dry quick.", "damage": 21.0, "rate": 14.0, "auto": true, "mag": 32, "spare": 480, "reload": 1.9, "clip": &"magazine",
		"spread": 2.6, "aim": 1.3, "bloom": 0.34, "kick": 0.009, "side": 0.006, "near": 14.0, "far": 38.0, "least": 0.5, "push": 0.3, "through": 1, "sound": "gun_smg", "pitch": 1.06, "casing": 0},
	&"stitcher": {"name": "Sewing Machine", "kind": "Submachine gun", "slot": 0, "text": "Slower and steadier. Hits harder than it looks.", "damage": 31.0, "rate": 9.5, "auto": true, "mag": 30, "spare": 400, "reload": 2.2, "clip": &"stick",
		"spread": 2.1, "aim": 1.0, "bloom": 0.3, "kick": 0.012, "side": 0.004, "near": 17.0, "far": 42.0, "least": 0.55, "push": 0.45, "through": 1, "sound": "gun_smg", "pitch": 0.78, "casing": 0},
	&"pump": {"name": "Farm Pump", "kind": "Shotgun", "slot": 0, "text": "One shot, one hole in the crowd.", "damage": 17.0, "pellets": 11, "rate": 1.25, "auto": false, "mag": 8, "spare": 72, "reload": 0.5, "clip": &"shells", "cycle": &"pump",
		"spread": 3.4, "aim": 2.7, "bloom": 0.0, "kick": 0.055, "side": 0.01, "near": 8.0, "far": 24.0, "least": 0.25, "push": 2.0, "through": 2, "sound": "gun_shotgun", "pitch": 1.0, "casing": 2},
	&"yardsale": {"name": "Yard Sale", "kind": "Auto shotgun", "slot": 0, "text": "Everything must go. Empties a doorway and itself.", "damage": 12.0, "pellets": 9, "rate": 3.6, "auto": true, "mag": 10, "spare": 90, "reload": 2.7, "clip": &"magazine",
		"spread": 4.4, "aim": 3.7, "bloom": 0.5, "kick": 0.036, "side": 0.012, "near": 7.0, "far": 21.0, "least": 0.25, "push": 1.4, "through": 2, "sound": "gun_aa12", "pitch": 1.0, "casing": 2},
	&"deputy": {"name": "Deputy", "kind": "Assault rifle", "slot": 0, "text": "Does everything well. Keep it on full auto.", "damage": 34.0, "rate": 10.0, "auto": true, "mag": 30, "spare": 330, "reload": 2.2, "clip": &"magazine",
		"spread": 2.0, "aim": 0.55, "bloom": 0.36, "kick": 0.014, "side": 0.006, "near": 30.0, "far": 70.0, "least": 0.65, "push": 0.6, "through": 1, "sound": "gun_m4", "pitch": 1.0, "casing": 1},
	&"threepiece": {"name": "Three Piece", "kind": "Burst rifle", "slot": 0, "text": "Three at a time, all in the same spot.", "damage": 38.0, "rate": 15.0, "auto": false, "burst": 3, "gap": 0.2, "mag": 36, "spare": 324, "reload": 2.0, "clip": &"magazine",
		"spread": 1.7, "aim": 0.35, "bloom": 0.24, "kick": 0.011, "side": 0.003, "near": 36.0, "far": 80.0, "least": 0.7, "push": 0.6, "through": 1, "sound": "gun_m4", "pitch": 1.14, "casing": 1},
	&"lever": {"name": "Old Lever", "kind": "Marksman rifle", "slot": 0, "text": "Quick hands, big holes. Goes through two.", "damage": 95.0, "rate": 1.9, "auto": false, "mag": 9, "spare": 90, "reload": 0.46, "clip": &"shells", "cycle": &"lever",
		"spread": 1.9, "aim": 0.15, "bloom": 1.0, "kick": 0.034, "side": 0.006, "near": 50.0, "far": 110.0, "least": 0.8, "push": 1.3, "through": 3, "sound": "gun_rifle", "pitch": 1.0, "casing": 1},
	&"goodbye": {"name": "Long Goodbye", "kind": "Marksman rifle", "slot": 0, "text": "Bolt action. Goes through a whole line of them.", "damage": 210.0, "rate": 0.95, "auto": false, "mag": 5, "spare": 50, "reload": 2.9, "clip": &"sniper", "cycle": &"bolt_action", "zoom": 0.5,
		"spread": 2.6, "aim": 0.04, "bloom": 1.6, "kick": 0.06, "side": 0.01, "near": 80.0, "far": 160.0, "least": 0.9, "push": 2.0, "through": 6, "sound": "gun_sniper", "pitch": 1.0, "casing": 1},
	&"baler": {"name": "Hay Baler", "kind": "Machine gun", "slot": 0, "text": "A hundred rounds. Heavy, slow to reload, holds a street.", "damage": 40.0, "rate": 11.5, "auto": true, "mag": 100, "spare": 300, "reload": 4.6, "clip": &"box", "heavy": 0.84,
		"spread": 3.4, "aim": 1.5, "bloom": 0.12, "kick": 0.013, "side": 0.009, "near": 30.0, "far": 70.0, "least": 0.65, "push": 0.8, "through": 2, "sound": "gun_lmg", "pitch": 1.0, "casing": 1},
	&"potato": {"name": "Potato Gun", "kind": "Grenade tube", "slot": 0, "text": "It doesn't shoot potatoes. Stand back.", "damage": 260.0, "rate": 1.0, "auto": false, "mag": 1, "spare": 24, "reload": 2.1, "clip": &"tube", "blast": 4.6, "heavy": 0.93,
		"spread": 1.2, "aim": 0.4, "bloom": 0.0, "kick": 0.05, "side": 0.0, "near": 99.0, "far": 100.0, "least": 1.0, "push": 2.5, "through": 1, "sound": "gun_spas", "pitch": 0.6, "casing": -1},
	&"sixer": {"name": "Six Shooter", "kind": "Revolver", "slot": 1, "text": "Six rounds. Each one means it.", "damage": 70.0, "rate": 2.9, "auto": false, "mag": 6, "spare": -1, "reload": 2.1, "clip": &"cylinder",
		"spread": 1.9, "aim": 0.5, "bloom": 1.3, "kick": 0.034, "side": 0.006, "near": 24.0, "far": 55.0, "least": 0.6, "push": 1.2, "through": 2, "sound": "gun_revolver", "pitch": 1.0, "casing": -1, "small": true},
	&"nine": {"name": "Nine", "kind": "Pistol", "slot": 1, "text": "Fifteen rounds, as fast as you can click.", "damage": 30.0, "rate": 7.0, "auto": false, "mag": 15, "spare": -1, "reload": 1.5, "clip": &"pistol",
		"spread": 1.6, "aim": 0.6, "bloom": 0.55, "kick": 0.014, "side": 0.005, "near": 20.0, "far": 45.0, "least": 0.6, "push": 0.5, "through": 1, "sound": "pistol_shot", "pitch": 1.0, "casing": 0, "small": true},
	&"mounted": {"name": "Mounted Gun", "kind": "Mounted gun", "slot": -1, "text": "Never runs dry. Gets hot.", "damage": 48.0, "rate": 13.0, "auto": true, "mag": 1, "spare": 0, "reload": 1.0, "clip": &"box",
		"spread": 1.5, "aim": 0.9, "bloom": 0.05, "kick": 0.006, "side": 0.004, "near": 40.0, "far": 90.0, "least": 0.7, "push": 1.1, "through": 2, "sound": "gun_lmg", "pitch": 0.9, "casing": 1},
}
## Carried instead of a pistol. time = one swing in seconds; wide = how many one swing catches.
const MELEE := {
	&"pipe": {"name": "Pipe", "kind": "Melee", "slot": 1, "text": "Knocks them flat. Needs no bullets.", "damage": 75.0, "time": 0.6, "reach": 2.3, "wide": 4, "push": 2.0},
	&"machete": {"name": "Machete", "kind": "Melee", "slot": 1, "text": "Quick. Takes things off people.", "damage": 110.0, "time": 0.48, "reach": 2.2, "wide": 3, "push": 1.0},
	&"axe": {"name": "Fire Axe", "kind": "Melee", "slot": 1, "text": "Slow, wide, and nobody gets up again.", "damage": 210.0, "time": 0.72, "reach": 2.5, "wide": 5, "push": 2.0},
}
const PRIMARIES: Array[StringName] = [&"rattler", &"stitcher", &"pump", &"yardsale", &"deputy", &"threepiece", &"lever", &"goodbye", &"baler", &"potato"]
const SECONDARIES: Array[StringName] = [&"nine", &"sixer", &"pipe", &"machete", &"axe"]

## time = seconds to use it on oneself
const MEDICAL := {
	&"medkit": {"name": "Medkit", "text": "Heals most of what's missing. Also works on friends.", "time": 3.2, "model": "medkit"},
	&"pills": {"name": "Painkillers", "text": "50 health right now. It wears off slowly.", "time": 0.9, "model": "pills"},
	&"shot": {"name": "Adrenaline", "text": "Fast legs and fast hands for 18 seconds, and 25 health.", "time": 0.7, "model": "shot"},
	&"paddles": {"name": "Jump Pack", "text": "Brings a dead friend back where they fell.", "time": 2.4, "model": "paddles"},
}
const GADGETS := {
	&"lure": {"name": "Noisemaker", "text": "Throw it. Zombies run to it, then it blows.", "count": 2, "model": "noisemaker"},
	&"boards": {"name": "Barricade", "text": "Blocks a doorway until they break it.", "count": 2, "model": "boards"},
	&"turret": {"name": "Lawn Ornament", "text": "A gun on a tripod that shoots by itself.", "count": 1, "model": "turret"},
	&"wire": {"name": "Tripwire", "text": "Knocks down and cuts up the first bunch through it.", "count": 2, "model": "wire"},
	&"ammobag": {"name": "Ammo Bag", "text": "Put it down. Everybody fills up once.", "count": 1, "model": "ammobag"},
}


## How much of a jolt one shot is, 0 to 1: the camera, the arms, the flash and a controller all go by it.
static func weight(id: StringName) -> float:
	return clampf(float(GUNS[id].kick) * 18.0, 0.16, 1.0) if GUNS.has(id) else 0.3


static func is_gun(id: StringName) -> bool:
	return GUNS.has(id)


static func of(id: StringName) -> Dictionary:
	return GUNS.get(id, MELEE.get(id, MEDICAL.get(id, GADGETS.get(id, {}))))


static func title(id: StringName) -> String:
	return of(id).get("name", String(id))


## What a loadout may be; anything odd in a file or from a friend is put right.
static func fix(l: Dictionary) -> Dictionary:
	return {
		"primary": StringName(l.get("primary", "")) if StringName(l.get("primary", "")) in PRIMARIES else &"deputy",
		"secondary": StringName(l.get("secondary", "")) if StringName(l.get("secondary", "")) in SECONDARIES else &"nine",
		"medical": StringName(l.get("medical", "")) if MEDICAL.has(StringName(l.get("medical", ""))) else &"medkit",
		"gadget": StringName(l.get("gadget", "")) if GADGETS.has(StringName(l.get("gadget", ""))) else &"lure",
		"barrel": _part(l, "barrel"), "sight": _part(l, "sight"), "clip": _part(l, "clip"),
	}


static func _part(l: Dictionary, slot: String) -> StringName:
	var id := StringName(l.get(slot, ""))
	return id if Growth.PARTS.has(id) and Growth.PARTS[id].slot == slot else &""


static func parts_of(l: Dictionary) -> Array:
	return ["barrel", "sight", "clip"].map(func(s: String) -> StringName: return l.get(s, &"")).filter(func(id: StringName) -> bool: return id != &"")
