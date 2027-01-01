## What there is to read on Main Street, apart from the clues. As in rows_lore.gd.
## Sets: "mayor" (the town that opens every morning), "again" (the crew's own earlier tries), "gum" (receipts from the dead cashiers).
class_name MainLore

const SETS := {"mayor": "The mayor's town", "again": "Even more old tries", "gum": "Receipts"}
const REWARD := {"mayor": "New hat: The mayor's hat", "again": "New hat: Taco hat", "gum": "Now you know who shops here"}

const PAGES := {
	"mayor-0": ["Note in a shop window", "6:00 AM. I opened the store.\n6:00 AM. I opened the store.\n6:00 AM. I opened the store.\n\nWho the hell keeps CLOSING it?"],
	"mayor-1": ["The mayor's bar tab", "He owes 212 dollars.\n\nHe said the town will pay.\nI said the town is DEAD.\nHe said good, then nobody will complain."],
	"mayor-2": ["Town meeting", "1. We bought 12 mannequins. We have 19.\n2. Real ones stand on a round plate. Check the feet.\n3. Nobody look away from the other ones.\n4. Jerry looked away.\n5. We need a new Jerry."],
	"mayor-3": ["Sign behind the truck", "The cashiers don't know they're dead.\n\nPay them. Say thank you.\n\nDo NOT tell them. Do NOT hit them. They'll figure it out."],
	"mayor-4": ["The mayor's last page", "Every morning I open a new store. It's always the same store.\n\nToday I saw myself in the window. I was standing very still.\n\nThere was no plate under my feet."],
	"again-0": ["Receipt with writing on it", "TRY 14.\n\nI bought shoes from a dead man. Best service I ever had.\n\nThen I asked for a bigger size and he bit me."],
	"again-1": ["Photo with writing on it", "TRY 21.\n\nThe store wants two people in the picture. I was alone. So I dragged a mannequin over.\n\nIt worked. But there's THREE of us in this photo."],
	"again-2": ["Bar napkin", "TRY 28.\n\nI poured everybody a drink and went outside for one minute.\n\nI came back. All the glasses were empty. All the stools were warm."],
	"again-3": ["Truck review", "TRY 36.\n\nTwo stars. The cook is dead and it's MY truck.\n\nThe tacos are still good. That pisses me off the most."],
	"again-4": ["Written on a shutter", "TRY 46.\n\nThe bell rang six times. Then every shop opened.\n\nWe ran into a shop to hide. That's where they KEEP them, dumbass."],
	"gum-0": ["Receipt", "1 GUM.\nTHANK YOU, SCRAPPY.\n\nOn the back: \"Hes very nice. Hes very dead. Dont tell him. S.\""],
	"gum-1": ["Receipt", "4 BOXES OF BANDAGES.\nNAME: HE WOULDN'T SAY.\n\n\"Very polite. He asked about everybody by name.\""],
	"gum-2": ["Order slip", "1 TACO, NO LIME.\nFOR: THE SHERIFF.\nBRING IT TO: THE DRAINS.\n\nNobody picked it up. The paper is soaking wet."],
}

const FALLS := {
	"rick": "A shoe box, empty.\n\n\"They had my size. It was a TRAP.\"",
	"affy": "Written on a parking ticket.\n\n\"The dummy bit me. Don't tell Rick. And don't open the sack.\"",
	"bd": "A drawing of ten people standing still.\n\nOne of them has no plate. He circled it. Too late.",
	"bunny": "A bar napkin.\n\n\"I died forty feet from my own bar. Sober.\"",
	"tdog": "Half a biscuit.\n\n\"Needs more flour. I'll be back.\"",
	"old_man": "Pencil on a shop door.\n\n\"I put these doors in. I should have put them in LOCKED.\"",
	"lapper": "\"I looked at my notes for two seconds. TWO.\"",
	"moist": "\"I went back for the truck. I'd do it again.\"",
}

const SAY := {
	"slip": [["blank", "five fifty-nine. almost."], ["old_man", "It's going dark. Stand still till you can see."], ["lapper", "One minute before six. Everything on the ground is getting up."], ["bunny", "It was just morning! What the hell?"]],
	"dawn": [["blank", "six o'clock. good morning."], ["tdog", "And it's mornin' again. Same mornin'."]],
	"window": [["bd", "(sign: THAT ONE HAS NO PLATE)"], ["bunny", "Look at the feet. No plate. That one's not a mannequin."], ["gob", "It moved when you looked away. They all do that in here."]],
	"doll": [["rick", "Mannequins. Great. I hate this already."], ["lapper", "Check the feet. Plate means fake. No plate means run."], ["affy", "Which one of these is gonna bite me?"]],
	"stare": [["moist", "Did they all just turn around?"], ["bd", "(sign: THEY ARE LOOKING AT US)"], ["bunny", "Those were facing the other way. I SWEAR they were."]],
	"tower": [["old_man", "That clock's been stuck on six for a week."], ["affy", "Go to the tower. You can see it from everywhere."]],
	"bell": [["old_man", "Who's ringing that? There's no rope on that bell."], ["lapper", "Six bells. What happens at six?"], ["moist", "Yo. There's FEET behind the shutters."]],
	"shops": [["bunny", "They're ALL opening!"], ["rick", "We're just looking! WE'RE JUST LOOKING!"], ["tdog", "Mornin' rush. Get ready."]],
	"opened": [["affy", "One of 'em has a back door! Shortcut!"], ["gob", "That shop goes straight through. Use it."]],
	"clerk": [["tdog", "He's dead and he's still workin'. Just buy somethin'."], ["rick", "He doesn't know he's dead. Don't be the one to tell him."]],
	"bought": [["affy", "I paid a dead man. He gave me change."], ["bunny", "Better service than my place."]],
	"ate": [["tdog", "Needs salt. And a cook with a pulse."], ["moist", "Okay, who taught him my recipe?"]],
	"pissed": [["rick", "You hit the CASHIER?"], ["lapper", "Well, that store's closed."]],
	"alone": [["lapper", "It wants two people. Use the mannequin."], ["rick", "Group photo. I don't have a group."]],
	"store": [["rick", "Why's there an extra guy in the picture?"], ["bunny", "I count one too many in that photo."], ["blank", "i look nice in this one."]],
	"lost": [["affy", "That's my left boot. I've been lookin' for that boot."], ["lapper", "This shop wasn't here a minute ago."]],
	"hall": [["old_man", "That judge has the Sheriff's nose."], ["gob", "Look at the painting. That's the Sheriff's nose."]],
	"house": [["bunny", "Welcome to my bar. Nobody touch the good whiskey."], ["tdog", "Good door. Sit down a minute."], ["moist", "Finally. Is the kitchen open?"]],
	"home1": [["bunny", "I didn't pour those. Who poured those?"], ["rick", "One for each of us. That's not creepy at all."]],
	"home2": [["lapper", "We have a tab now. I haven't even HAD anything."], ["bunny", "That's not my handwriting."]],
	"home3": [["moist", "There's a mannequin at the bar. Nobody look away."], ["bd", "(sign: HE HAS A PLATE. I CHECKED.)"]],
	"home4": [["rick", "That one's wearing my suit. MY suit."], ["affy", "They dressed 'em up like us."]],
	"home5": [["blank", "last call."], ["old_man", "Now they're all facing the door. Like they're waiting for us to leave."]],
	"bang": [["bunny", "We're CLOSED, asshole!"], ["old_man", "Knock all you want. I hung that door myself."]],
	"fifth": [["moist", "Who was the guy in the big hat?"], ["blank", "he only wants your vote."]],
	"juke": [["bunny", "My jukebox still works! Something in this town does."]],
	"again-3": [["moist", "TWO stars? I wrote that? I'm right, though."]],
}
