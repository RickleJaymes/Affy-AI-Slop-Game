## What there is to read in The Rows, apart from the clues. Short, and in the hand of whoever wrote it.
## id -> [title, text]. Sets: "pickards" (whose farm it was), "us" (the crew's own earlier tries), "polite" (chalk that isn't Scrappy's).
class_name RowsLore

const SETS := {"pickards": "The Pickards", "us": "Before us", "polite": "The polite one"}
const REWARD := {"pickards": "Dell's straw hat. It's by the mirror in the Yard.", "us": "A Pickard Feed cap. It's by the mirror in the Yard.", "polite": "You know its handwriting now."}

const PAGES := {
	"pickards-0": ["Pocket notebook, D. Pickard", "Planted the 9th. Ready the 10th. That ain't farming, that's something else using my dirt.\n\nCombine turned over by itself round four o'clock. Key was in my pocket. Battery was on the barn shelf.\n\nTold Ruthanne it was the heat."],
	"pickards-1": ["Supper list, off the icebox", "SUNDAY. Stew. Coy, Hatch, Lonnie, Wade, Dell.\nSUNDAY. Stew. Nobody ate. Everybody said thank you.\nSUNDAY. Stew. Lonnie said thank you with his jaw off.\n\nI quit cooking. They still come in when it strikes four.\n\nsalt, coffee, lamp oil\n\nyou forgot to lay a place for me."],
	"pickards-2": ["Written inside the feed ledger", "Hogs won't touch what the hands bring in. A hog will eat a boot. So that tells you.\n\nThey hush before one gets up. Every time. All three, like somebody shut a door on 'em.\n\nI trust them hogs over the radio, the preacher and my own damn brother."],
	"pickards-3": ["Nailed up by Coy", "Dell tied Wade up in the field with his own belt and I held the lamp. Wade said much obliged. Wade's been dead since Sunday.\n\nWhen it goes dark at four in the afternoon, don't you run. Lay down with 'em. They count who's standin'.\n\nThat's three belts. Dell's cuttin' two more posts and there ain't but me and him left."],
	"pickards-4": ["Last page, D. Pickard", "Four up. Coy went easy. Held his own hat for me.\n\nThey turn to look when I ain't lookin'.\n\nFifth post's mine. A man can't tie his own hands so I asked Ruthanne. She asked would I be in for supper.\n\nKey's in the combine. If it starts, let it finish the row."],
	"us-0": ["Carved into a cellar door, very straight", "TRY 9.\n\nHung this door true. If it's crooked when you read this, it wasn't my work. It was the wall, leaning on it.\n\nDon't sleep against the wall."],
	"us-1": ["Recipe card, grease on it", "TRY 17.\n\nDon't eat the hog. I don't care how long it's been. I had the knife out, I looked that hog in the face, and he looked like he was fixin' to ask me how my mama was.\n\nEat the beans. I left y'all the beans."],
	"us-2": ["Incident report", "TRY 22.\nSeverity: yes.\nRoot cause: corn.\n\nWhat went well: nothing.\nWhat went wrong: ran in the corn.\nAction item: do not run in the corn.\nOwner: whoever finds my body. Congrats on the promotion."],
	"us-3": ["Bar napkin", "TRY 31. OPEN TABS\n\nRick: 2 bucks and an apology\nMoist: 40 and a burrito\nAffy: an explanation\n\nIf I'm dead, collect. If you're ME, honey, check the left boot. We always put it in the left boot."],
	"us-4": ["Pinned inside a white jacket", "To me.\n\nYou're gonna see this and think somebody dressed a scarecrow up like you. Nope. That's you, motherfucker. Try 40.\n\nTake the shoes. The shoes are still good."],
	"polite-0": ["Chalk, by the wall", "safe here. sit down a while. s."],
	"polite-1": ["Chalk, by the wall", "scrappy says come this way. s."],
	"polite-2": ["Chalk, by the wall", "affy its me. im in the corn. come on out here. s."],
}

## What whoever died here last had to say about it.
const FALLS := {
	"rick": "It's a white jacket, folded, because he folded it.\n\n\"Tell Affy he was late. Tell him I looked good.\"",
	"affy": "Written on the back of a road sign.\n\n\"Had it handled right up till I didn't. DO NOT open the sack. I'll know.\"",
	"bd": "A drawing of the corridor. Seven of them, one of him.\n\nAn arrow at the one behind him. \"(did not hear that one)\"",
	"bunny": "Lipstick, on a board.\n\n\"One in front, one behind. I only ever watch the door. DUMBASS.\"",
	"tdog": "A lunch, wrapped, for whoever comes next.\n\n\"Ain't nothin' wrong with it. Ate mine first.\"",
	"old_man": "A pencil line on the wall, and a date, and another date.\n\n\"Knee went. Thirty years I told 'em about that knee.\"",
	"lapper": "\"Post-mortem. Ha. HA.\n\nIt was the stairs of three. I counted three and engaged anyway. Closing ticket.\"",
	"moist": "\"I want it on record I said LEFT. Everybody heard me say left. Game's rigged. Going again.\"",
}

const SAY := {
	"slip": [["blank", "it is 4:00 pm. it is 4:00 pm. it is"], ["bd", "(sign: NOBODY STAND UP)"], ["old_man", "That ain't weather. Get low."], ["lapper", "Clock's gone off its hook. Everything that was down is about to be up."]],
	"dawn": [["blank", "4:00 pm. there. all better."], ["tdog", "And there's the sun, like it never left. Don't you wink at me."]],
	"sleeper": [["bunny", "That one's passed out. Do NOT wake up a drunk."], ["tdog", "He's sleepin'. Step soft and leave him sleep."], ["bd", "(is on tiptoe. has always been on tiptoe.)"]],
	"feeding": [["tdog", "Man's got his back turned and his mouth full. Never gonna be a better time."], ["moist", "Oh that is NASTY. He didn't even cut it up first."]],
	"harvest": [["affy", "That combine ain't got a battery in it. I LOOKED."], ["bunny", "Who's drivin' that? WHO IS DRIVIN' THAT?"], ["rick", "Nope. Stand still. Let it want somebody else."]],
	"harvested": [["old_man", "Went through that wall like a wet fart through church. Well. There's a door there now."], ["affy", "Shortcut! See? Everything works if you hit it hard enough."]],
	"house": [["old_man", "Good house. Good door. Shut it."], ["bunny", "Finally. A place with a door policy."], ["tdog", "Table's set for five. Stew's still warm. Nobody touch that stew."]],
	"home1": [["rick", "Wasn't there five plates with food on 'em?"], ["lapper", "Something ate. We were gone two minutes and something sat down and ATE."]],
	"home2": [["affy", "Did we put that scarecrow in the yard?"], ["bd", "(sign: NO.)"]],
	"home3": [["bunny", "He's on the porch steps now. I'm not carding him."], ["moist", "It MOVED. Don't tell me it didn't move, I got EYES."]],
	"home4": [["old_man", "Well. He found his chair."], ["blank", "he only wanted to come in for supper."]],
	"home5": [["tdog", "Everybody ate. Chair's empty. Now where'd he go?"]],
	"bang": [["old_man", "It'll hold. I know a door that'll hold."], ["bunny", "We're CLOSED!"]],
	"fooled": [["affy", "That ain't his S. Scrappy makes a big one. Like it owes him money."], ["bd", "(sign: SCRAPPY DOES NOT SAY PLEASE)"], ["blank", "you read it, though. you always read it."]],
	"rubbed": [["blank", "that was rude."], ["affy", "Little s. Nice try, whoever the fuck you are."]],
	"night": [["lapper", "That wall wasn't a wall a minute ago."], ["rick", "Somebody left a light on. In a wall."]],
	"try40": [["rick", "That's my suit. ...That's my size."]],
	"silo": [["affy", "Takes two. Or one with no sense and good knees."], ["bunny", "And we're in. Told you. Everybody opens for me."]],
	"fifth": [["blank", "don't mind dell. he's just counting."], ["moist", "There was a guy. In a hat. THERE WAS A GUY."]],
	"hush": [["tdog", "Hogs quit talkin'. That's bad. That's real bad."]],
}


static func of(set_: String) -> Array:
	return PAGES.keys().filter(func(k: String) -> bool: return k.begins_with(set_ + "-"))


static func has_all(set_: String, lore: Array) -> bool:
	return of(set_).all(func(k: String) -> bool: return k in lore)
