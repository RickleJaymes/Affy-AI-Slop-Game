## What there is to read in The Rows, apart from the clues. Short and plain, in the hand of whoever wrote it.
## id -> [title, text]. Sets: "pickards" (whose farm it was), "us" (the crew's own earlier tries), "polite" (chalk that isn't Scrappy's).
class_name RowsLore

const SETS := {"pickards": "The Pickard farm", "us": "Our old tries", "polite": "The polite one"}
const REWARD := {"pickards": "New hat: Dell's straw hat", "us": "New hat: Pickard Feed cap", "polite": "Now you know its handwriting"}

const PAGES := {
	"pickards-0": ["Dell's notebook", "I planted corn on the 9th. It was ready on the 10th. Corn doesn't do that.\n\nAt 4 o'clock the combine started by itself. I had the key in my pocket.\n\nI told my wife it was the heat."],
	"pickards-1": ["Ruthanne's supper list", "SUNDAY: Stew for Coy, Hatch, Lonnie, Wade and Dell.\n\nSUNDAY again: Stew. Nobody ate. Everybody said thank you.\n\nSUNDAY again: Lonnie said thank you. His jaw was gone.\n\nI quit cooking. They still come in at 4 o'clock."],
	"pickards-2": ["Note in the barn", "The hogs go quiet right before a dead one gets up. Every time.\n\nI trust those hogs more than my own brother."],
	"pickards-3": ["Coy's note", "Wade died Sunday. We tied him to a post in the field. He said thank you.\n\nWhen it gets dark at 4 o'clock, DON'T RUN. Get low. They go after whoever is standing."],
	"pickards-4": ["Dell's last page", "All four of my guys are on posts now. They turn their heads when I'm not looking.\n\nThe last post is mine. I asked Ruthanne to tie me up. She asked if I'd be in for supper."],
	"us-0": ["Carved in the cellar door", "TRY 9.\n\nI built this door straight. If it's crooked now, the wall did that.\n\nDon't sleep next to the wall."],
	"us-1": ["Recipe card", "TRY 17.\n\nDon't eat the hog. I had the knife out and that hog looked at me like he knew my name.\n\nEat the beans. I left you beans."],
	"us-2": ["Report", "TRY 22.\n\nWhat went wrong: I ran in the corn.\nWhat to do next time: Don't run in the corn."],
	"us-3": ["Bar napkin", "TRY 31. WHO OWES ME\n\nRick: 2 dollars\nMoist: 40 dollars and a burrito\nAffy: an explanation\n\nIf you're ME reading this: check your left boot."],
	"us-4": ["Pinned in a white jacket", "TRY 40.\n\nThat's not a scarecrow. That's you, motherfucker.\n\nTake the shoes. The shoes are still good."],
	"polite-0": ["Chalk on the wall", "it's safe here. sit down. s."],
	"polite-1": ["Chalk on the wall", "scrappy says come this way. s."],
	"polite-2": ["Chalk on the wall", "affy it's me. i'm in the corn. come here. s."],
}

## What whoever died here last had to say about it.
const FALLS := {
	"rick": "A white jacket, folded nice.\n\n\"Tell everybody I looked good.\"",
	"affy": "Written on a road sign.\n\n\"I almost had it. DON'T open the sack.\"",
	"bd": "A drawing of seven zombies and one BD.\n\nThere's an arrow at the one behind him.",
	"bunny": "Lipstick on a board.\n\n\"One in front, one behind me. I didn't look behind me. DUMBASS.\"",
	"tdog": "A wrapped lunch.\n\n\"Somebody eat this. Don't waste it.\"",
	"old_man": "Pencil on the wall.\n\n\"My knee gave out. I told them about that knee.\"",
	"lapper": "\"There were three of them. I counted three and fought anyway. Stupid.\"",
	"moist": "\"I SAID go left. Everybody heard me. Going again.\"",
}

const SAY := {
	"slip": [["blank", "it is 4:00 pm. it is 4:00 pm. it is"], ["bd", "(sign: GET DOWN)"], ["old_man", "It's going dark. Get low."], ["lapper", "Lights out. The ones on the ground are getting up."]],
	"dawn": [["blank", "4:00 pm. all better."], ["tdog", "There's the sun again. Like nothin' happened."]],
	"sleeper": [["bunny", "That one's asleep. Do NOT wake it up."], ["tdog", "He's sleepin'. Crouch and go past."], ["bd", "(is on tiptoe)"]],
	"feeding": [["tdog", "He's eating. Get him from behind."], ["moist", "Oh, that is NASTY."]],
	"harvest": [["affy", "That combine ain't got a battery in it!"], ["bunny", "Who's driving that? WHO IS DRIVING THAT?"], ["rick", "Nope. Get out of its way."]],
	"harvested": [["old_man", "It went right through the wall. That's a door now."], ["affy", "Shortcut!"]],
	"house": [["old_man", "Good door. They can't get in here."], ["bunny", "Finally, a safe place."], ["tdog", "There's warm stew on the table. Nobody touch that stew."]],
	"home1": [["rick", "Didn't all five plates have food on 'em?"], ["lapper", "Something ate while we were gone."]],
	"home2": [["affy", "Did we put that scarecrow in the yard?"], ["bd", "(sign: NO.)"]],
	"home3": [["bunny", "Now it's on the porch."], ["moist", "It MOVED. I saw it move."]],
	"home4": [["old_man", "Well. He's in the chair now."], ["blank", "he only wanted supper."]],
	"home5": [["tdog", "Chair's empty. Where'd he go?"]],
	"bang": [["old_man", "That door will hold."], ["bunny", "We're CLOSED!"]],
	"fooled": [["affy", "That ain't Scrappy's writing. His S is bigger."], ["bd", "(sign: NOT SCRAPPY)"], ["blank", "you read it, though."]],
	"rubbed": [["blank", "that was rude."], ["affy", "Small s. Nice try, asshole."]],
	"night": [["lapper", "That wall wasn't open before."], ["rick", "There's a light on in there."]],
	"us-4": [["rick", "That's my suit. That's my SIZE."]],
	"silo": [["affy", "It needs two people."], ["bunny", "And it's open."]],
	"fifth": [["blank", "don't mind dell."], ["moist", "There was a guy in a hat. THERE WAS A GUY."]],
	"hush": [["tdog", "The hogs got quiet. That's bad."]],
}
