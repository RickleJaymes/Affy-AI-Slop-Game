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
	["Hey, uh. Purple shirt. You. Is that gate still crooked?", "That cow doctor stuck me four times. I've bought trucks with less paperwork.", "I know you. Don't tell me. You're... you owe me a ladder.", "Slow, Doc says. I've been married forty years, I know slow.", "I had a name for every one of you this morning. I wrote 'em on my hand. Then I washed my hand."],
]
## The Yard after each step towards the cure.
const AFTER := [{
	&"rick": ["A cow vet. We crossed a whole dead town and came home with a cow vet. Best trade I ever made.", "I jumped off a roof onto a barbecue truck in white shoes. Somebody put that on a plaque.", "He called me Dennis this morning. I answered. What was I gonna do?"],
	&"affy": ["Doc asked what's in the sack. I said laundry. Doc said laundry don't drip.", "I built Doc a table out of a door. The Old Man says it's crooked. Good. He's still in there.", "So he's slow-dead. I've worked for the county with slow-dead guys. They got pensions."],
	&"moist": ["Doc checked me over. Said I'm \"prize weight.\" PRIZE. WEIGHT.", "I ain't never jumpin' off nothin' ever again. Unless it's on fire. Or there's food.", "They got my blood pressure with a thing made for a BULL."],
	&"bd": ["He asked me my name twice. I told him twice.", "Slow. That's good. Slow is time.", "..."],
	&"bunny": ["He forgot I was number six. That's all right. I didn't.", "Doc's rude, Doc's tired and Doc don't scare. I'd have hired Doc on the spot.", "You brought somebody home alive. Don't let it go to your head."],
	&"tdog": ["My truck's got a dent the shape of Big Moist. I'm keepin' it.", "Doc eats standin' up. I don't trust it, but I respect it.", "He asked what I do for a living. I was handin' him a plate."],
	&"lapper": ["Doc drew a picture of what's in his blood. I've seen nicer things in a gas station sink.", "I'm listenin' for anybody else who knows medicine. So far I got a guy who sells vitamins.", "Town's quieter since you came through. Not better. Quieter."],
	&"gob": ["That's one pin out. Good work. Don't get cute about it.", "We know what he has. Next we find out how it works. Doc's reading, I'm waiting, you're cleaning your gun.", "I waxed that truck. I want that remembered."],
	&"doc": ["I delivered four hundred calves. Not one of them tried to bite me. People are worse.", "He's got what they've got. It's just taking the scenic route. I want to know why.", "You want better bandages? I can make better bandages. They're for horses. Don't be a baby."],
}]


static func pick(who: StringName, n: int) -> String:
	var k := Game.steps()
	var l: Array = OLD_MAN[mini(k, OLD_MAN.size() - 1)] if who == &"old_man" else AFTER[mini(k, AFTER.size()) - 1].get(who, ["..."]) if k > 0 else YARD.get(who, ["..."])
	return l[n % l.size()]
