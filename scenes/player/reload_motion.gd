## Choreography of a magazine reload: where the gun, the left hand, the magazine and the bolt
## are at each moment. Played by SurvivorModel; the times are shares of the reload (0..1), so the
## moves always fit the weapon and the class.
class_name ReloadMotion

enum Mag { IN_GUN, IN_HAND, GONE }

## Offset from the held pose: [time, position, rotation (pitch, yaw, roll)] in chest space.
const RIFLE_GUN: Array = [
	[0.0, Vector3.ZERO, Vector3.ZERO],
	[0.1, Vector3(0.05, 0.07, 0.04), Vector3(0.42, 0.18, 0.5)],
	[0.155, Vector3(0.05, 0.06, 0.04), Vector3(0.36, 0.18, 0.55)],
	[0.2, Vector3(0.07, 0.13, 0.05), Vector3(0.7, 0.05, 0.25)],      # flick the empty magazine away
	[0.38, Vector3(0.05, 0.08, 0.05), Vector3(0.52, 0.2, 0.5)],
	[0.52, Vector3(0.05, 0.07, 0.05), Vector3(0.5, 0.2, 0.52)],
	[0.555, Vector3(0.05, 0.14, 0.03), Vector3(0.66, 0.16, 0.44)],   # slam it home
	[0.61, Vector3(0.05, 0.07, 0.04), Vector3(0.44, 0.2, 0.55)],
	[0.7, Vector3(0.05, 0.08, 0.02), Vector3(0.25, 0.3, 0.95)],      # roll the bolt up
	[0.785, Vector3(0.05, 0.05, 0.1), Vector3(0.4, 0.26, 1.0)],
	[0.82, Vector3(0.05, 0.09, -0.02), Vector3(0.16, 0.3, 0.8)],     # let it fly forward
	[0.9, Vector3(0.02, 0.03, 0.02), Vector3(0.12, 0.1, 0.2)],
	[1.0, Vector3.ZERO, Vector3.ZERO],
]
const PISTOL_GUN: Array = [
	[0.0, Vector3.ZERO, Vector3.ZERO],
	[0.09, Vector3(0.05, 0.08, 0.1), Vector3(0.5, 0.25, 0.35)],
	[0.16, Vector3(0.09, 0.12, 0.08), Vector3(0.75, -0.1, -0.5)],    # wrist flick, the magazine drops free
	[0.34, Vector3(0.05, 0.1, 0.12), Vector3(0.6, 0.35, 0.4)],
	[0.5, Vector3(0.05, 0.09, 0.12), Vector3(0.6, 0.35, 0.42)],
	[0.54, Vector3(0.05, 0.15, 0.1), Vector3(0.75, 0.3, 0.36)],
	[0.62, Vector3(0.04, 0.1, 0.11), Vector3(0.3, 0.35, 0.45)],
	[0.76, Vector3(0.04, 0.09, 0.07), Vector3(0.3, 0.4, 0.5)],
	[0.8, Vector3(0.03, 0.1, 0.0), Vector3(0.1, 0.25, 0.3)],
	[1.0, Vector3.ZERO, Vector3.ZERO],
]
## Left hand: [time, place, offset]. Places: the grip on the gun, a point on the gun, or the belt.
const RIFLE_HAND: Array = [
	[0.0, &"grip", Vector3.ZERO], [0.03, &"grip", Vector3.ZERO],
	[0.11, &"gun", Vector3(0.0, -0.2, -0.15)], [0.15, &"gun", Vector3(0.0, -0.2, -0.15)],
	[0.2, &"gun", Vector3(-0.13, -0.38, -0.2)],
	[0.32, &"belt", Vector3.ZERO], [0.37, &"belt", Vector3.ZERO],
	[0.5, &"gun", Vector3(-0.02, -0.31, -0.17)],
	[0.55, &"gun", Vector3(0.0, -0.2, -0.15)], [0.6, &"gun", Vector3(0.0, -0.2, -0.15)],
	[0.7, &"gun", Vector3(0.05, 0.045, 0.0)], [0.785, &"gun", Vector3(0.055, 0.045, 0.085)],
	[0.83, &"gun", Vector3(0.09, 0.1, 0.12)],
	[0.95, &"grip", Vector3.ZERO], [1.0, &"grip", Vector3.ZERO],
]
const PISTOL_HAND: Array = [
	[0.0, &"grip", Vector3.ZERO], [0.05, &"grip", Vector3.ZERO],
	[0.2, &"belt", Vector3.ZERO], [0.29, &"belt", Vector3.ZERO],
	[0.46, &"gun", Vector3(-0.01, -0.21, 0.03)],
	[0.535, &"gun", Vector3(0.0, -0.115, 0.02)], [0.58, &"gun", Vector3(0.0, -0.115, 0.02)],
	[0.67, &"gun", Vector3(-0.005, 0.05, -0.03)], [0.76, &"gun", Vector3(-0.005, 0.05, 0.02)],
	[0.81, &"gun", Vector3(-0.03, 0.07, 0.08)],
	[0.95, &"grip", Vector3.ZERO], [1.0, &"grip", Vector3.ZERO],
]
## Magazine pulled out, thrown away, a new one in the hand, and seated.
const RIFLE_MAG := [0.15, 0.2, 0.35, 0.55]
const PISTOL_MAG := [0.13, 0.13, 0.27, 0.535]
## Bolt or slide: starts back, fully back, home again; and how far it travels.
const RIFLE_BOLT := [0.71, 0.785, 0.81, 0.075]
const PISTOL_BOLT := [0.68, 0.76, 0.785, 0.042]
const BELT := Vector3(-0.2, -0.02, -0.13)          # magazine pouch, chest space


static func is_pistol(hold: WeaponData.Hold) -> bool:
	return hold == WeaponData.Hold.PISTOL


## [position, rotation] to add to the held pose.
static func gun_offset(hold: WeaponData.Hold, u: float) -> Array[Vector3]:
	var keys := PISTOL_GUN if is_pistol(hold) else RIFLE_GUN
	var i := _segment(keys, u)
	var t := _ease(keys, i, u)
	return [(keys[i][1] as Vector3).lerp(keys[i + 1][1], t), (keys[i][2] as Vector3).lerp(keys[i + 1][2], t)]


## Left palm in chest space, given where the gun is.
static func hand(hold: WeaponData.Hold, u: float, gun: Transform3D, grip: Vector3) -> Vector3:
	var keys := PISTOL_HAND if is_pistol(hold) else RIFLE_HAND
	var i := _segment(keys, u)
	return _place(keys[i], gun, grip).lerp(_place(keys[i + 1], gun, grip), _ease(keys, i, u))


static func mag_state(hold: WeaponData.Hold, u: float) -> Mag:
	var t: Array = PISTOL_MAG if is_pistol(hold) else RIFLE_MAG
	if u < t[0] or u >= t[3]:
		return Mag.IN_GUN
	return Mag.GONE if u >= t[1] and u < t[2] else Mag.IN_HAND


## Moment the old magazine leaves the hand.
static func drop_time(hold: WeaponData.Hold) -> float:
	return PISTOL_MAG[1] if is_pistol(hold) else RIFLE_MAG[1]


## Where the hand holds the magazine, in the gun's space.
static func mag_grip(hold: WeaponData.Hold) -> Vector3:
	return Vector3(0.0, -0.115, 0.02) if is_pistol(hold) else Vector3(0.0, -0.2, -0.15)


## How far back the bolt or slide is, metres.
static func bolt(hold: WeaponData.Hold, u: float) -> float:
	var t: Array = PISTOL_BOLT if is_pistol(hold) else RIFLE_BOLT
	if u < t[0] or u > t[2]:
		return 0.0
	return t[3] * (smoothstep(t[0], t[1], u) if u < t[1] else 1.0 - (u - t[1]) / (t[2] - t[1]))


## Times of the sounds: magazine out, magazine in, bolt back, bolt home.
static func sound_times(hold: WeaponData.Hold) -> Array[float]:
	if is_pistol(hold):
		return [PISTOL_MAG[0], PISTOL_MAG[3], PISTOL_BOLT[0], PISTOL_BOLT[1]]
	return [RIFLE_MAG[0], RIFLE_MAG[3], RIFLE_BOLT[0], RIFLE_BOLT[1]]


static func _place(key: Array, gun: Transform3D, grip: Vector3) -> Vector3:
	match key[1]:
		&"grip":
			return gun * grip
		&"gun":
			return gun * (key[2] as Vector3)
	return BELT + key[2]


static func _segment(keys: Array, u: float) -> int:
	for i in range(keys.size() - 2, -1, -1):
		if u >= keys[i][0]:
			return i
	return 0


static func _ease(keys: Array, i: int, u: float) -> float:
	return smoothstep(keys[i][0], keys[i + 1][0], u)
