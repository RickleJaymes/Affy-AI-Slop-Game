## What there is to read in The Freight, apart from the clues. As in rows_lore.gd.
## Sets: "shift" (the night shift that is still on), "tries" (the crew's own earlier ones), "riders" (what is written inside sealed boxes).
class_name FreightLore

const SETS := {"shift": "The night crew", "tries": "More old tries", "riders": "The people in the boxes"}
const REWARD := {"shift": "New hat: Odette's hard hat", "tries": "New hat: Railroad cap", "riders": "Now you know who's knocking"}

const PAGES := {
	"shift-0": ["Odette's crane log", "8:40 PM. Crane is locked. I have the key.\n8:52 PM. Crane moved.\n8:53 PM. I called the cab. Big Carl answered.\n8:55 PM. Big Carl is standing next to me.\n\nSo who the fuck did I talk to?"],
	"shift-1": ["Odette's note", "The 9 o'clock train has been passing for eleven hours. It never stops.\n\nGood news: while it passes, the dead can't hear a thing. That's when you move.\n\nThe board has my name on it. I'm not going."],
	"shift-2": ["Pruitt's cold store list", "Bags at the start: 14\nBags at supper: 14\nBags now: 17\n\nI turned the cooler off. All the bags turned around to look at me."],
	"shift-3": ["Note on a tank", "Dale would be 51 today.\n\nDale's rule: when the steam comes out, get IN the steam. They can't see you in there.\n\nIt worked for two weeks. Then Dale forgot steam is hot."],
	"shift-4": ["Pruitt's note", "Bay 9 only opens with two people on the scale.\n\nI was alone. But Big Carl was lying there dead. So I stood next to him.\n\nIt opened. The scale doesn't care if you're dead."],
	"tries-0": ["Clipboard", "TRY 12.\n\nI walked on the metal floor. Every zombie in the yard heard it.\n\nGo AROUND the metal, or crouch."],
	"tries-1": ["Written in a boxcar", "TRY 19.\n\nPlan: jump on the train and leave.\n\nThere is no train. I ran next to it. It's just a NOISE."],
	"tries-2": ["Bar tab", "TRY 26.\n\nSomebody in a box said please. So I opened it.\n\nNever again. If it has manners, it has TEETH."],
	"tries-3": ["Lapper's note", "TRY 33. I turned the power back on.\n\nEvery lamp that came on had a man under it. Every time, one lamp closer.\n\nI'm not doing that again. You do it."],
	"tries-4": ["Pinned to a chair", "TRY 44.\n\nWe were tired. The board had our names on it. So we sat down.\n\nThat's how we died. DON'T SIT DOWN."],
	"riders-0": ["Scratched in the lid", "One knock: help.\nTwo knocks: hurry.\nThree knocks: that's not a person anymore."],
	"riders-1": ["Scratched in the lid", "They locked forty of us in here to keep us safe.\n\nOne of them was already in here with us."],
	"riders-2": ["Scratched in the lid", "No sound at all? Look at the ground first.\n\nIf there's blood, one is in there. It's just being quiet."],
}

const FALLS := {
	"rick": "His pocket square, folded.\n\n\"They wanted the shoes. I said no.\"",
	"affy": "A traffic cone.\n\n\"MAN DOWN. Go around. And don't open the sack.\"",
	"bd": "A drawing of a metal floor.\n\n\"(IT IS LOUD)\"",
	"bunny": "A circle of bottle caps.\n\n\"I had five of them. Number six came from behind.\"",
	"tdog": "A can of beans with a spoon in it.\n\n\"Somebody finish these.\"",
	"old_man": "A level on the floor.\n\n\"The floor was straight. Everything else went to shit.\"",
	"lapper": "\"Cause of death: loud shoes.\"",
	"moist": "\"Did anybody clip that? NOBODY clipped it?\"",
}

const SAY := {
	"slip": [["blank", "last light. there it goes."], ["old_man", "Power's out. Stand still till you can see."], ["lapper", "Lights out. Everything that was asleep just woke up."], ["bunny", "Who turned the lights off? I hate this fuckin' place."]],
	"dawn": [["tdog", "Lights are comin' back. One at a time."], ["affy", "Somebody's turning those on. It ain't us."]],
	"plate": [["affy", "Metal floor! Go around it, or crouch!"], ["old_man", "That metal is loud. Walk around it."], ["rick", "Loud-ass floor. Everybody heard that."]],
	"caged": [["tdog", "He heard you step on that metal. Good thing he's locked up."], ["bunny", "He's in a cage. Leave him. But now you know: metal is loud."]],
	"crane": [["affy", "That crane ain't got power. So why's it movin'?"], ["moist", "Yo, who is DRIVING that?"]],
	"surge": [["affy", "All five green! Oh. Oh shit."], ["lapper", "That's too much power. It's going to blow."]],
	"yardman": [["bd", "(points at a lamp. points at a closer lamp.)"], ["rick", "There's a man under that light. Now he's under THAT one."], ["bunny", "Back up, hard hat."]],
	"lifted": [["old_man", "It picked up the whole wall."], ["affy", "Shortcut!"]],
	"train": [["tdog", "Train's goin' by. They can't hear us. Move!"], ["lapper", "Loud train. We have about twelve seconds. Go."], ["bd", "(is stomping. is having fun.)"]],
	"house": [["bunny", "Good door. We're safe in here."], ["tdog", "The coffee's hot and there's nobody here. Don't drink it."], ["old_man", "That door locks. Sit a minute."]],
	"home1": [["lapper", "That board had towns on it. Now it has OUR names on it."], ["rick", "How does it know my name?"]],
	"home2": [["moist", "On time? I've never been on time in my life."], ["affy", "On time for WHAT?"]],
	"home3": [["bunny", "Now boarding? No. Nobody boards."], ["bd", "(sign: NOT BOARDING)"]],
	"home4": [["tdog", "Somebody packed our bags."], ["blank", "you left. it was lovely. everyone waved."]],
	"home5": [["old_man", "Now the board just says YOU. Nobody turn around."]],
	"bang": [["old_man", "Knock all you want. That's a steel door."], ["bunny", "We're CLOSED!"]],
	"fifth": [["moist", "There was a dude in a hard hat. He WAVED."], ["blank", "he only wants to see your tickets."]],
	"box_loot": [["affy", "Ha! Always open the box."], ["tdog", "Good stuff. We'll take it."]],
	"box_dead": [["bunny", "Shit! Somebody's in there!"], ["affy", "Never open the box!"], ["rick", "And that's why you go first."]],
	"box_page": [["rick", "Somebody wrote on the inside."]],
	"bay": [["blank", "two. thank you."], ["affy", "He's DEAD and it counted him!"], ["tdog", "Two on the scale. It never said alive."]],
	"siding": [["rick", "Eight chairs. I'll stand."], ["lapper", "This place isn't on the map."]],
	"cold": [["tdog", "Them bags was facin' the other way."], ["moist", "The bags TURNED. I saw it."]],
	"steam": [["affy", "Get in the steam! They can't see in there!"], ["lapper", "They can't see us in the steam. Use it."]],
	"tries-4": [["rick", "44 tries and we got killed by a chair."]],
}
