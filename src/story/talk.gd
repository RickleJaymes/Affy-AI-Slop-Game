## What people say in the Yard when one walks up to them. This Old Man's words change with what the group has found out so far.
class_name Talk

const YARD := {
	&"rick": ["I ironed a shirt for the end of the world. Somebody had to.", "You see what that quarantine tape does to a suit? It's a crime.", "This Old Man told me my shoes were stupid. He's right. They're also gorgeous."],
	&"affy": ["Overpass is jammed solid. I told the county one lane wasn't enough. I told 'em in writing.", "Don't touch the sack. Don't look at the sack. What sack?", "I can fix a generator, a pump and a toilet. I can't fix him. That pisses me off."],
	&"moist": ["I volunteered to guard the taco truck. From inside the taco truck.", "How come nobody ever has to go get a cure from a buffet?", "I lost two pounds last week. I'm holding everybody here responsible."],
	&"bd": ["...", "They walked past me this morning. Eleven of them.", "He hums at night. This Old Man. It helps."],
	&"bunny": ["I've thrown out men twice your size. Go practice on the targets.", "He held that door for nine people. I counted. I was number six.", "You come back with all your fingers, you hear me?"],
	&"tdog": ["He ate half a plate today. Yesterday it was a whole one.", "Sit. Eat. Then go shoot somebody.", "Beans are on. Don't ask what the meat is, ask how it tastes."],
	&"lapper": ["Something on the clinic's line still has power. Been blinking for a month.", "If you hear a bell out there, shoot whoever's ringing it.", "I've got forty dots between here and town. I had ten on Monday."],
	&"gob": ["Town's three miles. Take the overpass, drop down at the motel, and don't stop for souvenirs.", "The clinic has his records, or it has nothing. Either way we'll know.", "I move the pins. You move your ass."],
}
## By how many steps towards the cure have been made.
const OLD_MAN := [
	["Who hung that gate? It's crooked. I've been bit by a dead man and THAT'S what's killing me.", "Don't look at me like that. I've had worse from a belt sander.", "A door's only as good as the fella holding it. I held it fine. He just had good teeth.", "If I start moaning, check my wallet first. Might just be the prices.", "Everybody's whispering. I'm bit, not deaf. Well. A little deaf."],
]


static func pick(who: StringName, n: int) -> String:
	var l: Array = OLD_MAN[0] if who == &"old_man" else YARD.get(who, ["..."])
	return l[n % l.size()]
