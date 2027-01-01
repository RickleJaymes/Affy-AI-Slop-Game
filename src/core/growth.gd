## What one earns: perks for every level, parts for the main gun, better gear, things for the Yard, and challenges.
## Perks change how somebody plays; none of them makes a bullet hit harder.
class_name Growth

const MOST := 10
## Level -> the two one can pick from. Level 5 is each character's own, see OWN.
const PERKS := {
	1: [&"hands", &"pockets"], 2: [&"slippery", &"planted"], 3: [&"lastword", &"stubborn"], 4: [&"topup", &"fiddle"], 5: [],
	6: [&"doorman", &"cardio"], 7: [&"medic", &"secondwind"], 8: [&"scav", &"hungry"], 9: [&"nottoday", &"grudge"], 10: [&"payback", &"encore"],
}
const OWN := {
	&"rick": [&"eight", &"coolhead"], &"affy": [&"longtape", &"boom"], &"moist": [&"overtime", &"seconds"], &"bd": [&"ghost", &"cover"],
	&"bunny": [&"wide", &"chaser"], &"tdog": [&"platter", &"spicy"], &"lapper": [&"longping", &"jam"],
}
const TEXT := {
	&"hands": ["Quick Hands", "You pick up and free friends a third faster."],
	&"pockets": ["Deep Pockets", "You start with 1 more of your gadget."],
	&"slippery": ["Slippery", "You can dodge again almost twice as soon."],
	&"planted": ["Planted", "Crouched, your gun kicks half as much and shoots straighter."],
	&"lastword": ["Last Word", "On the ground, your pistol reloads twice as fast and shoots straight."],
	&"stubborn": ["Stubborn", "You last half again as long on the ground."],
	&"topup": ["Top Up", "Reloading before you run dry is 30% faster."],
	&"fiddle": ["Second Fiddle", "You switch weapons twice as fast."],
	&"doorman": ["Doorman", "Your shove reaches further and keeps them down longer."],
	&"cardio": ["Cardio", "You get your breath back from shoving twice as fast."],
	&"medic": ["Steady Hands", "You heal yourself and friends a third faster."],
	&"secondwind": ["Second Wind", "Below 40 health you slowly heal back to 40 once nothing has hit you for 8 seconds."],
	&"scav": ["Scavenger", "Every 25 kills put 1 gadget back in your pocket."],
	&"hungry": ["Trophy", "Killing a special fills your magazine."],
	&"nottoday": ["Not Today", "Once per map, the hit that would put you down leaves you standing."],
	&"grudge": ["Grudge", "When you're picked up you run and reload like on adrenaline for 8 seconds."],
	&"payback": ["Payback", "When you get loose from a grab, everything around you goes down."],
	&"encore": ["Encore", "Every special you kill makes your ability ready 8 seconds sooner."],
	&"eight": ["Eight Shot", "Six Shot has two more shots."],
	&"coolhead": ["Cool Head", "Headshot kills make Six Shot ready 1 second sooner."],
	&"longtape": ["Long Tape", "Your Noisemaker runs for 12 seconds."],
	&"boom": ["Goes Out Loud", "Your Noisemaker blows up at the end."],
	&"overtime": ["Overtime", "Game's Over lasts 12 seconds."],
	&"seconds": ["Second Helping", "Every kill during Game's Over heals you 3."],
	&"ghost": ["Long Gone", "One of Them lasts 18 seconds."],
	&"cover": ["Stay Close", "Friends near you are ignored too, for 6 seconds."],
	&"wide": ["Whole Bar", "Last Call reaches half again as far."],
	&"chaser": ["Chaser", "Last Call heals friends near you by 25."],
	&"platter": ["Big Order", "Order Up puts down 6 plates."],
	&"spicy": ["Spicy", "Whoever eats your food runs like on adrenaline for 8 seconds."],
	&"longping": ["Long Ping", "Ping lasts 14 seconds."],
	&"jam": ["Feedback", "Ping knocks down everything close to you."],
}
## For the main gun: one of each kind at a time. Bought once, fits every main gun.
const PARTS := {
	&"long": {"name": "Long Barrel", "slot": "barrel", "price": 90, "text": "Keeps its damage 40% further out."},
	&"choke": {"name": "Tight Choke", "slot": "barrel", "price": 90, "text": "A third less spread from the hip."},
	&"brake": {"name": "Muzzle Brake", "slot": "barrel", "price": 110, "text": "Kicks about half as much."},
	&"dot": {"name": "Red Dot", "slot": "sight", "price": 80, "text": "You aim quicker, and straighter."},
	&"scope": {"name": "Deer Scope", "slot": "sight", "price": 110, "text": "Zooms in and shoots very straight, but you aim slower."},
	&"big": {"name": "Fat Magazine", "slot": "clip", "price": 130, "text": "Half again as many rounds, reloads a little slower."},
	&"pull": {"name": "Pull Tab", "slot": "clip", "price": 110, "text": "Reloads 25% faster."},
}
const SLOTS := {"barrel": "Barrel", "sight": "Sight", "clip": "Magazine"}
## Bought once, always on. where: the bench (gadgets), Doc's clinic (medicine) or the Yard itself.
const GEAR := {
	&"lures": {"name": "Third Noisemaker", "where": "bench", "price": 80, "text": "You carry 3 instead of 2."},
	&"thick": {"name": "Thick Boards", "where": "bench", "price": 80, "text": "Your barricades hold almost twice as long."},
	&"belt": {"name": "Second Belt", "where": "bench", "price": 130, "text": "Your Lawn Ornament has 80% more rounds."},
	&"reel": {"name": "Full Reel", "where": "bench", "price": 80, "text": "You carry 3 tripwires instead of 2."},
	&"bags": {"name": "Double Bag", "where": "bench", "price": 130, "text": "Everybody can fill up twice from your ammo bag."},
	&"gauze": {"name": "Clean Gauze", "where": "doc", "price": 100, "text": "Medkits heal all of it, and go on faster."},
	&"slow": {"name": "Slow Release", "where": "doc", "price": 90, "text": "Painkillers wear off half as fast."},
	&"cow": {"name": "Cow Dose", "where": "doc", "price": 100, "text": "Adrenaline lasts 30 seconds."},
	&"charge": {"name": "Full Charge", "where": "doc", "price": 120, "text": "Your Jump Pack brings friends back with full health."},
	&"press": {"name": "Ammo Press", "where": "yard", "price": 120, "text": "You start every run with all the ammo you can carry."},
	&"stove": {"name": "Hot Breakfast", "where": "yard", "price": 100, "text": "You start every run with 30 extra health that wears off slowly."},
	&"antenna": {"name": "Antenna", "where": "yard", "price": 150, "text": "Lapper tells you at the start of a map if something big is waiting in it."},
}
## [what, text, counted as, how many, scrap, hat]
const CHALLENGES := [
	[&"heads", "Get 150 headshot kills", "heads", 150, 60, ""],
	[&"specials", "Kill 40 specials", "specials", 40, 60, ""],
	[&"bosses", "Kill 3 bosses", "bosses", 3, 80, ""],
	[&"saves", "Pick up or free 15 friends", "saves", 15, 60, ""],
	[&"healed", "Patch up 8 friends", "healed", 8, 40, ""],
	[&"gifts", "Give away 5 things", "gifts", 5, 40, ""],
	[&"clean", "Finish a map without going down", "clean", 1, 60, ""],
	[&"brutal", "Finish a map on Brutal or worse", "brutal", 1, 120, ""],
	[&"eggs", "Shoot every hidden thing on 2 maps", "eggs", 2, 80, "duck"],
	[&"secrets", "Find 4 secret rooms", "secrets", 4, 100, "gnome"],
	[&"closed", "Finish Closed for Business", "closed", 1, 150, "antlers"],
]


## Every perk and piece of gear has a fixed place, so that what somebody has fits into one number.
static func order() -> Array:
	var out := TEXT.keys() + GEAR.keys()
	return out


static func packed(has: Dictionary) -> int:
	var n := 0
	var all := order()
	for i in all.size():
		if has.has(all[i]):
			n |= 1 << i
	return n


static func unpacked(n: int) -> Dictionary:
	var out := {}
	if n != 0:
		var all := order()
		for i in all.size():
			if n & (1 << i):
				out[all[i]] = true
	return out


static func choices(who: StringName, level: int) -> Array:
	return OWN.get(who, []) if level == 5 else PERKS.get(level, [])


## The gun with what is screwed onto it.
static func fitted(id: StringName, parts: Array) -> Dictionary:
	var g: Dictionary = Arsenal.of(id)
	if parts.is_empty() or not Arsenal.GUNS.has(id):
		return g
	g = g.duplicate()
	for p: StringName in parts:
		match p:
			&"long":
				g.near *= 1.4
				g.far *= 1.4
			&"choke":
				g.spread *= 0.66
			&"brake":
				g.kick *= 0.52
				g.side *= 0.6
			&"dot":
				g.aim *= 0.65
				g.raise = 1.5
			&"scope":
				g.aim *= 0.35
				g.zoom = minf(g.get("zoom", 0.74), 0.5)
				g.raise = 0.72
			&"big":
				g.mag = ceili(g.mag * 1.5)
				g.reload *= 1.12
			&"pull":
				g.reload *= 0.75
	return g
