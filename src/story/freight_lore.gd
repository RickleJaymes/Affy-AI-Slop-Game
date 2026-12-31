## What there is to read in The Freight, apart from the clues. As in rows_lore.gd.
## Sets: "shift" (the night shift that is still on), "tries" (the crew's own earlier ones), "riders" (what is written inside sealed boxes).
class_name FreightLore

const SETS := {"shift": "The night shift", "tries": "More of us", "riders": "The riders"}
const REWARD := {"shift": "Odette's hard hat. It's by the mirror in the Yard.", "tries": "A railroad cap. It's by the mirror in the Yard.", "riders": "You know who's knocking now."}

const PAGES := {
	"shift-0": ["Crane log, clipboard", "8:40 PM. Crane locked out. Key's on my belt.\n8:52 PM. Crane moved.\n8:53 PM. Called up to the cab. Big Carl says it ain't him.\n8:55 PM. Big Carl's standing next to me.\n\nSo who the fuck did I just talk to.\n\nOdette, dispatch"],
	"shift-1": ["Dispatch, back of a coffee filter", "9:00 PM train is on time.\n9:00 PM train is on time.\nIt's been on time for eleven hours. It don't stop, it don't blow, it just goes by the back wall like a drunk looking for the bathroom.\n\nGood news, them things outside can't hear shit while it passes. That's when Pruitt goes out for smokes.\n\nThe board has my name on it. I ain't going anywhere."],
	"shift-2": ["Cold store, inventory", "Bags in at start of shift: 14\nBags at supper: 14\nBags now: 17\n\nAll zipped from the inside. I looked. There ain't no zipper on the inside.\n\nCompressor quit and nobody thawed. They just swung round to see who turned it off.\n\nPruitt"],
	"shift-3": ["Taped to the tank gauge", "Dale would've been 51 today. We put a candle in the coffee can.\n\nRemember it goes: red, blue, yellow. And when she blows off steam, get your ass IN the steam. Can't none of them see you in there. Dale lived two weeks off that.\n\nThen he forgot it was hot."],
	"shift-4": ["Weigh ticket, bay 9", "Bay 9 opens for two men on the scale. That's the rule. Company don't want nobody in there alone with the good shit.\n\nBig Carl's dead on the pad since Tuesday and I needed my galoshes. So I stood by him.\n\nDing.\n\nScale don't check for a pulse. Company never did either."],
	"tries-0": ["Clipboard, very neat", "TRY 12. Lost: one shoe, one friend, one bet.\n\nWalked on the steel like I had good sense. Every dead bastard in this yard came to see who was playing the drums.\n\nGo ROUND it or get on your knees. I told this to a grown man in a suit and he said he don't kneel."],
	"tries-1": ["Inside a boxcar, in grease pencil", "TRY 19. Plan was simple. Get on train. Train leaves. We're on it.\n\nThere ain't no train, Rick. I ran beside it for a minute and a half. I ran beside a NOISE."],
	"tries-2": ["Bar tab, front and back", "TRY 26. Heard somebody in a box say please. So I opened it. Honey, I have opened a lot of doors to a lot of men saying please.\n\nNever again. If it's got manners, it's got TEETH."],
	"tries-3": ["Ticket, status: closed", "TRY 33. Turned the power back on.\nExpected: lights.\nActual: lights, plus a guy.\n\nEvery lamp that came on, he was under it, one lamp closer. Reproduced it twice. I would not reproduce it a third time.\n\nClosing as won't fix. I won't. You fix it."],
	"tries-4": ["Pinned to the eighth chair", "TRY 44.\n\nWe sat down. That's all. It said NOW BOARDING and it had all our names and everybody was so goddamn tired.\n\nDon't sit down. I mean it. Not even to tie your shoe."],
	"riders-0": ["Scratched inside the lid", "One knock means help.\nTwo means hurry.\nThree means it ain't people anymore, it's just remembering what people did."],
	"riders-1": ["Scratched inside the lid", "They shut us in so nothing would get us. Forty of us, standing room, like a Greyhound out of hell.\n\nIt was in here already. It had a ticket."],
	"riders-2": ["Scratched inside the lid", "If you hear nothing at all, look at the floor before you open it.\n\nThe hungry ones scratch. The polite ones knock. The smart one holds his breath and forgets he ain't got none, and he leaks."],
}

const FALLS := {
	"rick": "His pocket square, folded on a crate, dry side up.\n\n\"They came for the shoes. I heard 'em discuss it.\"",
	"affy": "A cone. He put a cone out.\n\n\"MAN DOWN AHEAD. Merge left. Sack stays shut or I swear to God.\"",
	"bd": "A drawing of a floor. An arrow at the floor. \"(IT IS LOUD)\"\n\nThe feet are drawn very large.",
	"bunny": "A bottle cap collection in a perfect circle.\n\n\"Held the line till last call. Then six of 'em wanted one more. Tip your bouncer.\"",
	"tdog": "Beans, still in the can, with a spoon stood up in it.\n\n\"Somebody finish these. I ain't dyin' and wastin' food both.\"",
	"old_man": "A level, laid on the steel. The bubble's dead center.\n\n\"Well, the floor was true. Rest of it can kiss my ass.\"",
	"lapper": "\"Root cause: footwear. Contributing factor: confidence.\n\nBlast radius: me.\"",
	"moist": "\"Okay so CLIP that. No, clip it. Did nobody clip it? I died for NOTHING?\"",
}

const SAY := {
	"slip": [["blank", "last light. there it goes."], ["old_man", "Power's gone. Stand still till your eyes come in."], ["lapper", "Total outage. Everybody who was asleep just got paged."], ["bunny", "Lights out and nobody touched the switch. I hate this fuckin' bar."]],
	"dawn": [["tdog", "There they come. One at a time, like deacons."], ["affy", "See, that's a sequenced restart. That's somebody who KNOWS what he's doin'. That's worse."]],
	"plate": [["affy", "Steel plate! Go round it or get low. Sounds like a drunk fell in a drum kit."], ["old_man", "That'll wake the county. Walk the edge, damn it."], ["rick", "These shoes were not made for that. Neither are my ears."]],
	"caged": [["tdog", "He heard that. Good thing he's boxed up. The next one ain't."], ["bunny", "He's in the drunk tank. Leave him there. Now you know what the floor does."]],
	"crane": [["affy", "That crane ain't got power. I'm lookin' at the breaker. That crane has NOT got power."], ["moist", "Yo why is it MOVING. Who is DRIVING that."]],
	"surge": [["affy", "All five green! Oh. Oh shit. That's too green."], ["lapper", "Load spike. It's going to trip. It's going to- yep."]],
	"yardman": [["bd", "(is pointing. is pointing at a different lamp now.)"], ["rick", "There's a man under that light. ...Now there's a man under THAT light."], ["bunny", "Back it up, hard hat. We are CLOSED."]],
	"lifted": [["old_man", "Picked that wall up like a church lady pickin' up her skirt. Well. Go on through."], ["affy", "Shortcut! I called that! I didn't call that. But I would've."]],
	"train": [["tdog", "Train's goin' by. Can't hear a thing. That means THEY can't. Move your ass."], ["lapper", "That's noise cover. Twelve seconds, maybe. Go go go."], ["bd", "(is stomping. is enjoying it very much.)"]],
	"house": [["bunny", "Door, light, chair facing the door. Whoever sat here knew what she was doin'."], ["tdog", "Coffee's hot. Ain't nobody here and the coffee's hot. Don't drink it."], ["old_man", "Good latch on that door. Sit a minute."]],
	"home1": [["lapper", "That board had towns on it. Now it's got US on it."], ["rick", "They spelled it right. That's what bothers me."]],
	"home2": [["moist", "On time? I have never been on time in my LIFE."], ["affy", "On time for WHAT?"]],
	"home3": [["bunny", "Now boarding. No. Nope. Nobody boards."], ["bd", "(sign: NOT BOARDING)"]],
	"home4": [["tdog", "Somebody packed our bags. I ain't got a bag. That there's my bag."], ["blank", "you left. it was lovely. everyone waved."]],
	"home5": [["old_man", "Board's wiped. Just says YOU. Don't nobody turn around."]],
	"bang": [["old_man", "Knock all you want. That's steel in a true frame."], ["bunny", "Door policy's NO!"]],
	"fifth": [["moist", "There was a dude in a hard hat. He WAVED, bro."], ["blank", "he only wants to see your tickets."]],
	"box_loot": [["affy", "Ha! Told you. Always open the box."], ["tdog", "Somebody's whole trip, right there. Well. We'll use it for 'em."]],
	"box_dead": [["bunny", "OCCUPIED! Sorry! OCCUPIED!"], ["affy", "Never open the box! I've always said that!"], ["rick", "And that's why I let you go first."]],
	"box_page": [["rick", "Somebody wrote on the inside. With what, I'm not gonna ask."]],
	"bay": [["blank", "two. thank you. the scale doesn't mind."], ["affy", "It counted him! He's DEAD and it counted him! That's the most honest machine in this county."], ["tdog", "Two men on the pad. It never said what condition."]],
	"siding": [["rick", "Eight chairs. All facing the wall. I'm good standing."], ["lapper", "This siding isn't on any map. I checked the map. I AM the map."]],
	"cold": [["tdog", "They was facin' the other way. All of 'em was facin' the other way."], ["moist", "The bags TURNED. I saw it. The bags fuckin' TURNED."]],
	"steam": [["affy", "Get in the steam! Dale's rule! They can't see for shit in there!"], ["lapper", "Visibility zero. Works both ways. Use it."]],
	"tries-4": [["rick", "Try 44 and what finally got us was a chair."]],
}
