## Who there is and what they can do; campaigns; how hard it can be.
class_name Data

const ORDER: Array[StringName] = [&"rick", &"affy", &"moist", &"bd", &"bunny", &"tdog", &"lapper"]
const CAST := {
	&"rick": {"name": "Rick", "tag": "Best dressed man in hell.", "color": Color(0.98, 0.32, 0.6), "speed": 1.0, "health": 100,
		"ability": "Six Shot", "ability_text": "Six free revolver shots at whoever is in front. Each one drops a zombie.", "wait": 45.0,
		"passive": "Smooth Exit", "passive_text": "Dodge right before a hit lands and nearby zombies lose you for 3 seconds.",
		"team": "Style Points", "team_text": "Everybody's headshot kills put 1 round back in the gun."},
	&"affy": {"name": "Affy", "tag": "Can fix anything. Don't ask about the sack.", "color": Color(0.88, 0.44, 0.26), "speed": 0.98, "health": 105,
		"ability": "Noisemaker", "ability_text": "Throws something loud. Zombies pile onto it for 8 seconds.", "wait": 60.0,
		"passive": "Junk Eye", "passive_text": "Sees scrap shine from much further away.",
		"team": "Road Crew", "team_text": "Everybody fixes and starts machines 20% faster."},
	&"moist": {"name": "Big Moist", "tag": "Hates every second of this.", "color": Color(0.96, 0.62, 0.24), "speed": 0.95, "health": 125,
		"ability": "Game's Over", "ability_text": "8 seconds: double fire speed, half damage taken, and every zombie near you wants you.", "wait": 60.0,
		"passive": "Big Boy", "passive_text": "More health, and specials can't knock him down.",
		"team": "Loot Goblin", "team_text": "Everybody carries 15% more ammo."},
	&"bd": {"name": "BD", "tag": "...", "color": Color(0.62, 0.84, 0.5), "speed": 1.04, "health": 90,
		"ability": "One of Them", "ability_text": "Zombies ignore you for 12 seconds, until you shoot.", "wait": 60.0,
		"passive": "Forgettable", "passive_text": "Specials pick somebody else first.",
		"team": "Quiet Hands", "team_text": "Whoever gets picked up is ignored by zombies for 3 seconds."},
	&"bunny": {"name": "Big Bunny Bar", "tag": "Threw people out for a living. Still does.", "color": Color(0.8, 0.5, 0.86), "speed": 0.98, "health": 115,
		"ability": "Last Call", "ability_text": "Knocks down everything around you and frees whoever is grabbed.", "wait": 50.0,
		"passive": "Bouncer", "passive_text": "Her shove reaches further and throws them further.",
		"team": "House Rules", "team_text": "Everybody can shove one more time before getting tired."},
	&"tdog": {"name": "TDOG", "tag": "Nobody leaves hungry.", "color": Color(0.94, 0.33, 0.24), "speed": 0.98, "health": 110,
		"ability": "Order Up", "ability_text": "Puts down 4 plates of food. Each heals 30.", "wait": 70.0,
		"passive": "Cook Eats Too", "passive_text": "Healing a friend heals him half as much.",
		"team": "Good Kitchen", "team_text": "Everybody's medical items heal 10% more."},
	&"lapper": {"name": "Lapper", "tag": "Always knows where they are.", "color": Color(0.3, 0.9, 0.68), "speed": 1.0, "health": 100,
		"ability": "Ping", "ability_text": "Everybody sees zombies and items through walls for 8 seconds.", "wait": 45.0,
		"passive": "Gadget Guy", "passive_text": "His gadgets last 50% longer.",
		"team": "Heads Up", "team_text": "Specials get marked for everybody when they come close."},
}

## Who talks but isn't played.
const FRIENDS := {&"gob": "Gob", &"old_man": "This Old Man", &"doc": "Doc Hollis"}

## Later campaigns are in docs/CAMPAIGN_PLAN.md; the game shows only what can be played.
const CAMPAIGNS := [
	{"name": "Closed for Business", "text": "The old clinic in town still has its records, and maybe a vet who can read them.", "maps": [&"detour", &"main_street", &"aisle_nine", &"clinic"]},
]
const MAPS := {
	&"base": {"name": "The Yard", "sub": "You're safe here."},
	&"detour": {"name": "Detour", "sub": "Closed for Business, part 1"},
	&"main_street": {"name": "Main Street", "sub": "Closed for Business, part 2"},
	&"aisle_nine": {"name": "Aisle Nine", "sub": "Closed for Business, part 3"},
	&"clinic": {"name": "The Clinic", "sub": "Closed for Business, part 4"},
}

const LEVELS: Array[String] = ["Chill", "Rough", "Brutal", "No Pulse"]
const LEVELS_TEXT: Array[String] = ["Learn the map. Zombies hit softly.", "How it's meant to be played.", "Less to find, more to shoot, friendly fire hurts.", "You will die. Bring friends."]
## What the Director's file doesn't hold: how hard things hit. [Chill, Rough, Brutal, No Pulse]
const BITE: Array[float] = [3.0, 6.0, 10.0, 16.0]             ## health per blow of a common zombie
const SPECIAL_BITE: Array[float] = [0.6, 1.0, 1.5, 2.2]
const FRIENDLY: Array[float] = [0.0, 0.1, 0.3, 0.6]           ## share of a bullet that hurts a friend
const TOUGH: Array[float] = [0.85, 1.0, 1.15, 1.35]           ## health of specials and bosses
const SWIFT: Array[float] = [0.9, 1.0, 1.06, 1.12]            ## how fast they run
const PAY: Array[float] = [1.0, 1.25, 1.6, 2.2]               ## scrap and experience
## Bought at the mirror, worn by everybody one plays. Looks only.
const HATS := {"cap": ["Railroad Cap", 60], "straw": ["Straw Hat", 90], "hardhat": ["Hard Hat", 140], "taco": ["Taco Hat", 260], "tophat": ["Top Hat", 400],
	"duck": ["Duck", 0], "gnome": ["Gnome Hat", 0], "antlers": ["Antlers", 0]}                       ## price 0: won, see Growth.CHALLENGES
const DOWNS := 3                                              ## the third time down is the last

static func team_bonus(world_cast: Array, who: StringName) -> bool:
	return who in world_cast


static func name_of(who: StringName) -> String:
	return CAST[who].name if CAST.has(who) else FRIENDS.get(who, "")
