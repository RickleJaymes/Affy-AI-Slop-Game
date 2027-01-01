## Numbers and names: who there is, what can be learned, what can be built.
class_name Data

const ORDER: Array[StringName] = [&"rick", &"affy", &"bd", &"bunny", &"tdog", &"old_man", &"lapper", &"moist"]
const CAST := {
	&"rick": {"name": "Rick", "tag": "Best dressed man in hell.", "color": Color(0.98, 0.32, 0.6), "speed": 1.0, "health": 100,
		"passive": "Smooth Exit", "passive_text": "Roll right before a hit lands. Zombies lose you for 3 seconds and your next hit does double.",
		"passive2": "His Own Gun", "passive2_text": "Always has a revolver. Reloads twice as fast.",
		"ability": "Six Shot", "ability_text": "6 free shots at zombies in front. Every shot stuns. Works while grabbed.", "wait": 30.0},
	&"affy": {"name": "Affy", "tag": "Can fix anything. Don't ask about the sack.", "color": Color(0.88, 0.44, 0.26), "speed": 0.97, "health": 110,
		"passive": "Road Crew", "passive_text": "Gets 33% more scrap.",
		"ability": "Noisemaker", "ability_text": "Throw a noisy gadget. Zombies go to it for 10 seconds.", "wait": 40.0},
	&"bd": {"name": "BD", "tag": "...", "color": Color(0.62, 0.84, 0.5), "speed": 1.04, "health": 85,
		"passive": "Quiet", "passive_text": "Zombies see and hear him less.",
		"ability": "One of Them", "ability_text": "Zombies ignore you for 15 seconds. Ends if you attack.", "wait": 50.0},
	&"bunny": {"name": "Big Bunny Bar", "tag": "Threw people out for a living. Still does.", "color": Color(0.8, 0.5, 0.86), "speed": 0.98, "health": 140,
		"passive": "Bouncer", "passive_text": "40 more health. Her shoves push zombies much further.",
		"ability": "Last Call", "ability_text": "Stuns every zombie close to you for 3.5 seconds.", "wait": 45.0},
	&"tdog": {"name": "TDOG", "tag": "Nobody leaves hungry.", "color": Color(0.94, 0.33, 0.24), "speed": 0.97, "health": 110,
		"passive": "Good Eater", "passive_text": "Food and bandages heal him 40% more.",
		"ability": "Order Up", "ability_text": "Put down 3 plates of food. Each heals 35.", "wait": 60.0},
	&"old_man": {"name": "This Old Man", "tag": "Built half this town.", "color": Color(0.4, 0.74, 0.9), "speed": 0.93, "health": 95,
		"passive": "Knows the Way", "passive_text": "His map shows nearby hallways before he walks them.",
		"ability": "Board It Up", "ability_text": "Block the hallway in front of you for 20 seconds.", "wait": 40.0},
	&"lapper": {"name": "Lapper", "tag": "Always knows where they are.", "color": Color(0.3, 0.9, 0.68), "speed": 1.0, "health": 100,
		"passive": "Team Lead", "passive_text": "He and friends near him make 20% less noise.",
		"ability": "Ping", "ability_text": "Everybody sees zombies, clues and boxes through walls for 8 seconds.", "wait": 40.0},
	&"moist": {"name": "Big Moist", "tag": "Hates every second of this.", "color": Color(0.96, 0.62, 0.24), "speed": 0.94, "health": 130,
		"passive": "Big Boy", "passive_text": "30 more health. 1 in 5 shots uses no ammo.",
		"ability": "Game's Over", "ability_text": "For 8 seconds: 50% more damage and you take half. Every zombie nearby comes for you.", "wait": 45.0},
}

## id -> [name, text, price in skill points]
const TRAITS := {
	"tough": ["Thick Skin", "25 more health.", 2],
	"wind": ["Long Wind", "Everything uses 25% less stamina.", 2],
	"soft": ["Soft Shoes", "33% less noise.", 2],
	"pockets": ["Deep Pockets", "Carry 2 more bandages, 2 more bottles and 6 more rounds.", 1],
	"hands": ["Quick Hands", "Open boxes, heal and revive 40% faster.", 1],
	"silk": ["Long Gone", "Smooth Exit: zombies lose you for 6 seconds, not 3.", 2],
	"soles": ["Quick Draw", "Six Shot is ready in 20 seconds, not 30.", 2],
	"heavy": ["Hollow Points", "Six Shot does 50% more damage.", 3],
	"loud": ["Big Battery", "Noisemaker lasts 16 seconds.", 2],
	"offcuts": ["Scrapper", "Another 33% more scrap.", 2],
	"overtime": ["Overtime", "Noisemaker is ready 33% sooner.", 3],
	"knife": ["Silent Knife", "Stealth kills are twice as fast and make no sound.", 3],
	"barefoot": ["Barefoot", "20% less noise.", 2],
	"stays": ["Stay Dead", "One of Them lasts 22 seconds.", 2],
	"muscle": ["Heavy Hands", "20% more melee damage.", 3],
	"round": ["One More Round", "Last Call reaches further and lasts 5 seconds.", 2],
	"stance": ["Wide Stance", "Shoves use half the stamina.", 2],
	"feast": ["Second Helping", "Order Up puts down 5 plates.", 2],
	"grease": ["Good Bandages", "Bandages heal 20 more.", 2],
	"cleaver": ["Cleaver Arm", "20% more melee damage.", 3],
	"spare": ["Extra Boards", "Have 2 barricades at once.", 2],
	"oak": ["Strong Boards", "Barricades last 32 seconds.", 2],
	"stubborn": ["Too Stubborn", "Take 20% less damage.", 3],
	"stare": ["Long Range", "Ping lasts 14 seconds and reaches further.", 2],
	"uptime": ["Fresh Legs", "Stamina comes back 33% faster.", 2],
	"nose": ["Wall Plan", "The map shows which walls move next.", 2],
	"encore": ["Still Mad", "Game's Over lasts 12 seconds.", 2],
	"crowd": ["Blood Sugar", "Kills during Game's Over heal you 10.", 3],
	"afk": ["AFK", "Stand still for 2 seconds and zombies can't see you.", 3],
}
const COMMON := ["tough", "wind", "soft", "pockets", "hands"]
const OWN := {&"rick": ["silk", "soles", "heavy"], &"affy": ["loud", "offcuts", "overtime"], &"bd": ["knife", "barefoot", "stays"], &"bunny": ["muscle", "round", "stance"],
	&"tdog": ["feast", "grease", "cleaver"], &"old_man": ["spare", "oak", "stubborn"], &"lapper": ["stare", "uptime", "nose"], &"moist": ["encore", "crowd", "afk"]}

## id -> name, then [price, what it does] per level
const YARD := {
	"bench": ["Workbench", [50, "Everybody gets a pipe."], [150, "Everybody gets a machete."], [320, "Everybody gets a fire axe."]],
	"locker": ["Gun locker", [80, "Everybody gets a revolver with 6 rounds."], [200, "6 more rounds. Every headshot kills."]],
	"kitchen": ["Kitchen", [40, "Start with 2 more bandages."], [140, "Everybody gets 20 more health."]],
	"tower": ["Watchtower", [70, "The map shows all puzzles and checkpoints."], [180, "The map shows the vault. Earlier warning before walls move."]],
	"bunks": ["Bunks", [60, "Lose less scrap when you die."], [170, "Get back up by yourself once per run."]],
}

const WEAPONS := [
	{"model": "board", "name": "Board with nails", "light": 26.0, "heavy": 52.0, "time": 0.6, "reach": 2.45},
	{"model": "pipe", "name": "Pipe", "light": 34.0, "heavy": 72.0, "time": 0.6, "reach": 2.55},
	{"model": "machete", "name": "Machete", "light": 46.0, "heavy": 88.0, "time": 0.52, "reach": 2.55},
	{"model": "axe", "name": "Fire axe", "light": 56.0, "heavy": 130.0, "time": 0.68, "reach": 2.75},
]

## Found, not built. Better than anything short of an axe, and quick.
const CORN_KNIFE := {"model": "corn_knife", "name": "Corn knife", "light": 50.0, "heavy": 92.0, "time": 0.48, "reach": 2.6}
## What can be worn, and what has to be complete for it.
const HATS := {"straw": ["Dell's straw hat", "pickards"], "cap": ["Pickard Feed cap", "us"], "hardhat": ["Odette's hard hat", "shift"], "engineer": ["Railroad cap", "tries"],
	"tophat": ["The mayor's hat", "mayor"], "taco": ["Taco hat", "again"]}
## What is worn or held from then on: [name, what it does].
const GEAR := {"corn_knife": ["Corn knife", "New weapon for everybody. You keep it."], "galoshes": ["Big Carl's boots", "Metal floors are much quieter for everybody. You keep them."],
	"flour": ["TDOG's flour", "He bakes biscuits now. Bandages heal 15 more for everybody. You keep it."]}

const ZONES := ["The Rows", "The Freight", "Main Street", "The Drains", "The Wall"]
const PAR := [1080, 1080, 1080, 1140, 1320]               ## seconds for the medal

## One per visit. [what the card says, counter, most (or least when negative)]
const DARES := [
	["Don't fire a gun.", "shots", 0],
	["No wrong answers on puzzles.", "wrong", 0],
	["Nobody gets knocked down.", "downs", 0],
	["Kill 3 zombies or less.", "kills", 3],
	["Open 5 loot boxes.", "boxes", -5],
	["Get 6 stealth kills.", "quiet", -6],
	["Get out before the walls move 4 times.", "shifts", 3],
]

## Only The Rows ask for these.
const ROWS_DARES := [
	["Don't wake any sleeping zombie.", "woken", 0],
	["Don't go in the farmhouse.", "house", 0],
	["Don't read any fake chalk message.", "fooled", 0],
]


## And only The Freight for these.
const FREIGHT_DARES := [
	["Don't open any sealed container.", "opened", 0],
	["Step on metal floors 5 times or less.", "rang", 5],
	["Don't go in the office.", "house", 0],
]

## Main Street.
const MAIN_DARES := [
	["Buy 3 things from the dead cashiers.", "bought", -3],
	["Don't hit a cashier.", "cashier", 0],
	["Don't go in the bar.", "house", 0],
]


static func dares(zone: int) -> Array:
	return DARES + ([ROWS_DARES, FREIGHT_DARES, MAIN_DARES][zone] if zone < 3 else [])


static func dare_done(zone: int, i: int, count: Dictionary) -> bool:
	var d: Array = dares(zone)[i]
	var n := int(count.get(d[1], 0))
	return n >= -int(d[2]) if int(d[2]) < 0 else n <= int(d[2])
