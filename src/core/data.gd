## Numbers and names: who there is, what can be learned, what can be built.
class_name Data

const ORDER: Array[StringName] = [&"rick", &"affy", &"gob", &"moist"]
const CAST := {
	&"rick": {"name": "Rick", "tag": "Best-dressed man in a dead county.", "color": Color(0.96, 0.36, 0.62), "speed": 1.0, "health": 100,
		"passive": "Smooth", "passive_text": "Heavy blows cost a third less stamina.",
		"ability": "Showtime", "ability_text": "Every one of the dead nearby comes for Rick. For 8 seconds he takes half the damage and hits half again as hard.", "wait": 45.0},
	&"affy": {"name": "Affy", "tag": "Road crew. Knows every culvert. Don't ask about the sack.", "color": Color(0.42, 0.62, 0.92), "speed": 0.97, "health": 110,
		"passive": "Road crew", "passive_text": "His map draws the corridors around him before he has walked them.",
		"ability": "Road Plate", "ability_text": "Jams a steel plate across the corridor for 20 seconds. Nothing gets through.", "wait": 40.0},
	&"gob": {"name": "Gob", "tag": "Notices things. Has noticed you.", "color": Color(0.95, 0.72, 0.25), "speed": 1.05, "health": 90,
		"passive": "Light feet", "passive_text": "Makes a third less noise and is seen later.",
		"ability": "Look Twice", "ability_text": "For 8 seconds everybody sees the dead, clues and boxes through the walls, 30 meters around her.", "wait": 40.0},
	&"moist": {"name": "Big Moist", "tag": "Big Moist's Tacos. 4,000 hours in one save file.", "color": Color(0.98, 0.55, 0.25), "speed": 0.94, "health": 130,
		"passive": "Built like a freezer", "passive_text": "More health, and shoves push the dead further.",
		"ability": "Order Up", "ability_text": "Puts down three tacos. Each heals 35 for whoever eats it.", "wait": 60.0},
}

## id -> [name, text, price in nerve]
const TRAITS := {
	"tough": ["Thick Skin", "25 more health.", 2],
	"wind": ["Long Wind", "Everything costs a quarter less stamina.", 2],
	"soft": ["Soft Shoes", "A third less noise.", 2],
	"pockets": ["Deep Pockets", "Room for two more bandages and bottles, and six more rounds.", 1],
	"hands": ["Quick Hands", "Boxes, bandages and getting friends up go 40% faster.", 1],
	"encore": ["Encore", "Showtime lasts 12 seconds.", 2],
	"heavy": ["Heavy Rings", "Heavy blows hit a third harder.", 3],
	"crowd": ["Crowd Work", "Every kill during Showtime gives 10 health back.", 3],
	"spare": ["Spare Plate", "Two plates can stand at once.", 2],
	"nose": ["Nose for Concrete", "The map marks walls that move with the next shift.", 2],
	"overtime": ["Overtime", "Road Plate comes back a third sooner.", 3],
	"stare": ["Long Stare", "Look Twice lasts 14 seconds and reaches 45 meters.", 2],
	"creep": ["Creep", "30% faster while crouching.", 2],
	"knife": ["No Goodbyes", "Quiet kills take half as long and make no sound.", 3],
	"feast": ["Family Size", "Order Up puts down five tacos.", 2],
	"grease": ["Extra Grease", "Bandages heal 20 more.", 2],
	"afk": ["AFK", "Stand still for two seconds and the dead can't see him.", 3],
}
const COMMON := ["tough", "wind", "soft", "pockets", "hands"]
const OWN := {&"rick": ["encore", "heavy", "crowd"], &"affy": ["spare", "nose", "overtime"], &"gob": ["stare", "creep", "knife"], &"moist": ["feast", "grease", "afk"]}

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

const ZONES := ["The Rows", "The Freight", "Main Street", "The Drains", "The Wall"]
const PAR := [900, 1020, 1080, 1140, 1320]               ## seconds for the medal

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


static func dare_done(i: int, count: Dictionary) -> bool:
	var d: Array = DARES[i]
	var n := int(count.get(d[1], 0))
	return n >= -int(d[2]) if int(d[2]) < 0 else n <= int(d[2])
