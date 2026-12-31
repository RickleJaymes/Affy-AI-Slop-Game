## Numbers and names: who there is, what can be learned, what can be built.
class_name Data

const ORDER: Array[StringName] = [&"rick", &"affy", &"bd", &"bunny", &"tdog", &"old_man", &"lapper", &"moist"]
const CAST := {
	&"rick": {"name": "Rick", "tag": "Best dressed man at the end of the world.", "color": Color(0.98, 0.32, 0.6), "speed": 1.0, "health": 100,
		"passive": "Smooth Operator", "passive_text": "Sneaks 60% faster. One box in three holds something extra for him.",
		"ability": "Smooth Exit", "ability_text": "Slides 10 meters out of there. For 8 seconds they've lost him.", "wait": 40.0},
	&"affy": {"name": "Affy", "tag": "Takes it apart, tapes it up, makes it run. Don't ask about the sack.", "color": Color(0.88, 0.44, 0.26), "speed": 0.97, "health": 110,
		"passive": "Road Crew", "passive_text": "Gets a third more scrap out of everything.",
		"ability": "Noisemaker", "ability_text": "Throws a gadget that screams for 10 seconds. The dead go and see. He goes the other way.", "wait": 40.0},
	&"bd": {"name": "BD", "tag": "...", "color": Color(0.62, 0.84, 0.5), "speed": 1.04, "health": 85,
		"passive": "Not There", "passive_text": "They see him later and hear him a third less.",
		"ability": "One of Them", "ability_text": "For 15 seconds he walks among them and they make room. Hitting one ends it.", "wait": 50.0},
	&"bunny": {"name": "Big Bunny Bar", "tag": "Threw people out for a living. Still does.", "color": Color(0.8, 0.5, 0.86), "speed": 0.98, "health": 140,
		"passive": "Bouncer", "passive_text": "40 more health, and her shoves throw them much further.",
		"ability": "Last Call", "ability_text": "Tells them all to go home. Everybody within 7 meters stands there for 3.5 seconds.", "wait": 45.0},
	&"tdog": {"name": "TDOG", "tag": "Feeds everybody. Beans, greens, potato, tomato.", "color": Color(0.94, 0.33, 0.24), "speed": 0.97, "health": 110,
		"passive": "Nose to Tail", "passive_text": "Food and bandages do 40% more for him.",
		"ability": "Order Up", "ability_text": "Puts down three plates. Each heals 35 for whoever eats it.", "wait": 60.0},
	&"old_man": {"name": "This Old Man", "tag": "Built half this town. Boards it up now, one door at a time.", "color": Color(0.4, 0.74, 0.9), "speed": 0.93, "health": 95,
		"passive": "Built Half This Town", "passive_text": "His map draws the corridors around him before he has walked them.",
		"ability": "Shore It Up", "ability_text": "Boards up the corridor in front of him for 20 seconds. Nothing gets through.", "wait": 40.0},
	&"lapper": {"name": "Lapper", "tag": "Knows where they are. Tells you before you ask.", "color": Color(0.3, 0.9, 0.68), "speed": 1.0, "health": 100,
		"passive": "Team Lead", "passive_text": "He and everybody within 20 meters of him make a fifth less noise.",
		"ability": "Ping", "ability_text": "For 8 seconds everybody sees the dead, clues and boxes through the walls, 30 meters around him.", "wait": 40.0},
	&"moist": {"name": "Big Moist", "tag": "Holds his breath, lines it up, hates every second.", "color": Color(0.96, 0.62, 0.24), "speed": 0.94, "health": 130,
		"passive": "Saves It for Later", "passive_text": "30 more health. One shot in five costs him no round.",
		"ability": "Game's Over", "ability_text": "Loses it, out loud. They all come, and for 8 seconds he hits half again as hard and takes half the damage.", "wait": 45.0},
}

## id -> [name, text, price in nerve]
const TRAITS := {
	"tough": ["Thick Skin", "25 more health.", 2],
	"wind": ["Long Wind", "Everything costs a quarter less stamina.", 2],
	"soft": ["Soft Shoes", "A third less noise.", 2],
	"pockets": ["Deep Pockets", "Room for two more bandages and bottles, and six more rounds.", 1],
	"hands": ["Quick Hands", "Boxes, bandages and getting friends up go 40% faster.", 1],
	"silk": ["Silk", "Smooth Exit hides him for 12 seconds.", 2],
	"soles": ["Leather Soles", "Another fifth quieter.", 2],
	"heavy": ["Pinky Ring", "Heavy blows hit a third harder.", 3],
	"loud": ["The Loud One", "The Noisemaker screams for 16 seconds.", 2],
	"offcuts": ["Offcuts", "Another third more scrap.", 2],
	"overtime": ["Overtime", "The Noisemaker comes back a third sooner.", 3],
	"knife": ["(no sound)", "Quiet kills take half as long and make no sound.", 3],
	"barefoot": ["(barefoot)", "Another fifth quieter.", 2],
	"stays": ["(stays)", "One of Them lasts 22 seconds.", 2],
	"muscle": ["Heavy Hands", "20% more damage with anything she swings.", 3],
	"round": ["One More Round", "Last Call reaches 10 meters and lasts 5 seconds.", 2],
	"stance": ["Wide Stance", "Shoves cost her half the stamina.", 2],
	"feast": ["Second Helping", "Order Up puts down five plates.", 2],
	"grease": ["Well Seasoned", "Bandages heal 20 more.", 2],
	"cleaver": ["Weight Behind It", "20% more damage with anything he swings.", 3],
	"spare": ["Off the Books", "Two barricades can stand at once.", 2],
	"oak": ["Oak, Not Pine", "What he boards up holds for 32 seconds.", 2],
	"stubborn": ["Too Stubborn", "Takes a fifth less damage.", 3],
	"stare": ["More Range", "Ping lasts 14 seconds and reaches 45 meters.", 2],
	"uptime": ["Uptime", "Stamina comes back a third faster.", 2],
	"nose": ["Documentation", "The map marks walls that move with the next shift.", 2],
	"encore": ["Tilt", "Game's Over lasts 12 seconds.", 2],
	"crowd": ["One More", "Every kill during Game's Over gives 10 health back.", 3],
	"afk": ["I Am AFK", "Stand still for two seconds and the dead can't see him.", 3],
}
const COMMON := ["tough", "wind", "soft", "pockets", "hands"]
const OWN := {&"rick": ["silk", "soles", "heavy"], &"affy": ["loud", "offcuts", "overtime"], &"bd": ["knife", "barefoot", "stays"], &"bunny": ["muscle", "round", "stance"],
	&"tdog": ["feast", "grease", "cleaver"], &"old_man": ["spare", "oak", "stubborn"], &"lapper": ["stare", "uptime", "nose"], &"moist": ["encore", "crowd", "afk"]}

## id -> name, then [price, what it does] per level
const YARD := {
	"bench": ["Workbench", [50, "Pipes for everybody. Hits harder than a board."], [150, "Machetes. Faster, and they bite."], [320, "Fire axes. One good heavy blow and it's over."]],
	"locker": ["Gun locker", [80, "A revolver each, six rounds at the start of every zone. It is loud."], [200, "Six more rounds at the start, and the first bullet of a zone never misses its nerve: headshots always kill."]],
	"kitchen": ["Moist's kitchen", [40, "Two bandages at the start of every zone."], [140, "A hot meal: 20 more health for everybody."]],
	"tower": ["Watchtower", [70, "Puzzle rooms and lanterns are on the map from the start."], [180, "The vault is, too, and the horn sounds 10 seconds sooner."]],
	"bunks": ["Bunks", [60, "Dying costs a quarter of the scrap instead of half."], [170, "Second wind: once per zone everybody gets up again without help."]],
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
const HATS := {"straw": ["Dell's straw hat", "pickards"], "cap": ["Pickard Feed cap", "us"], "hardhat": ["Odette's hard hat", "shift"], "engineer": ["Railroad cap", "tries"]}
## What is worn or held from then on: [name, what it does].
const GEAR := {"corn_knife": ["Corn knife", "Dell's. Everybody gets one like it from now on."], "galoshes": ["Big Carl's galoshes", "Steel hardly rings under any of you from now on."]}

const ZONES := ["The Rows", "The Freight", "Main Street", "The Drains", "The Wall"]
const PAR := [1080, 1080, 1080, 1140, 1320]               ## seconds for the medal

## One per visit. [what the card says, counter, most (or least when negative)]
const DARES := [
	["Not one shot fired.", "shots", 0],
	["Get it right the first time. Every puzzle.", "wrong", 0],
	["Nobody goes down.", "downs", 0],
	["Leave them alone. Three kills, no more.", "kills", 3],
	["Open five boxes.", "boxes", -5],
	["Put six of them down quietly.", "quiet", -6],
	["Be out before the fourth shift.", "shifts", 3],
]

## Only The Rows ask for these.
const ROWS_DARES := [
	["Don't wake a single sleeper.", "woken", 0],
	["Never set foot in the farmhouse.", "house", 0],
	["Believe nothing that isn't signed right.", "fooled", 0],
]


## And only The Freight for these.
const FREIGHT_DARES := [
	["Leave every last box sealed.", "opened", 0],
	["Ring the steel five times, no more.", "rang", 5],
	["Never set foot in dispatch.", "house", 0],
]


static func dares(zone: int) -> Array:
	return DARES + ([ROWS_DARES, FREIGHT_DARES][zone] if zone < 2 else [])


static func dare_done(zone: int, i: int, count: Dictionary) -> bool:
	var d: Array = dares(zone)[i]
	var n := int(count.get(d[1], 0))
	return n >= -int(d[2]) if int(d[2]) < 0 else n <= int(d[2])
