## Everything anybody says. All of it is text; there are no voices in this game.
## Short and plain: one thought to a line, and words everybody uses.
## A line is [speaker, text]. Speakers: everybody in Data.CAST, gob, blank (nobody's name, nobody's face), dukes, scrappy.
class_name Lines

const NAMES := {"rick": "RICK", "affy": "AFFY", "gob": "GOB", "moist": "BIG MOIST", "bd": "BD", "bunny": "BIG BUNNY BAR", "tdog": "TDOG", "old_man": "THIS OLD MAN", "lapper": "LAPPER", "blank": "???", "dukes": "SHERIFF DUKES", "scrappy": "SCRAPPY'S CHALK"}

const OPENING := [
	["affy", "There's 48 marks on that door. Who wrote that?"],
	["rick", "You did. That's your handwriting."],
	["moist", "I went to bed at home with a burrito. Where the fuck is my burrito?"],
	["gob", "That wall wasn't here yesterday."],
	["blank", "good. you're up. there are five gates. each maze has a stolen clock in it."],
	["blank", "bring all five clocks back and the wall opens."],
	["lapper", "Who the hell is that? There's no signal out here."],
	["rick", "That phone ain't even got a battery in it."],
	["gob", "Scrappy went in first. Follow his chalk."],
	["moist", "And what's in the sack, Affy?"],
	["affy", "Laundry."],
]

## By how many clocks are home. Whoever isn't played by anybody stands in the Yard and says these.
const YARD := [
	{
		"rick": [["rick", "Zombies and no shower. I'm too pretty for this shit."], ["rick", "One zombie, fight it. Two, be careful. Three, run your ass off."], ["rick", "Two light hits, then back up. The third one just pisses 'em off."]],
		"affy": [["affy", "I paved half this county. I never saw a maze out here."], ["affy", "When you hear the horn, the walls are about to move. Get out the way."], ["affy", "It's laundry. Quit lookin' at it."]],
		"gob": [["gob", "Each maze has three puzzles. Solve all three and the vault opens."], ["gob", "The clues are notes. Look in the dead ends."], ["gob", "If one stands real still, don't turn your back on it."]],
		"moist": [["moist", "Bring me scrap and I'll fix the kitchen."], ["moist", "Throw a bottle. They go look at the bottle. Dumb fucks."], ["moist", "I want my bed, my burrito and my save file. In that order."]],
	},
	{
		"rick": [["rick", "One clock home. I got corn in my ass crack, but we got it."], ["rick", "Dead man in there tipped his hat at me. I almost did it back."]],
		"affy": [["affy", "Next one's the train yard. Watch the metal floors, they're loud."], ["affy", "Yeah, the sack moved. Laundry settles."]],
		"gob": [["gob", "I scrubbed that door last night. The 48 marks are back."], ["gob", "Scrappy wrote 'don't trust the polite one.' Who's he mean?"]],
		"moist": [["moist", "I made a taco. Don't ask what's in it."], ["moist", "Every time that horn goes off I shit a little."]],
	},
	{
		"rick": [["rick", "Something in there knew my full name. Only my mama uses my full name."], ["rick", "Two clocks home. Three to go."]],
		"affy": [["affy", "Main Street's next. Everybody there looks hungover."], ["affy", "Moist's truck is in there. He's gonna try and hug it."]],
		"gob": [["gob", "I counted boots by the door. Ten pairs. There's nine of us."], ["gob", "There's a painting of a judge on Main Street. He's got the Sheriff's nose."]],
		"moist": [["moist", "Some dead asshole is running MY taco truck."], ["moist", "I quit. I'm going AFK. Nah, I'm kidding. Gimme the axe."]],
	},
	{
		"rick": [["rick", "Sheriff Dukes is down in the Drains. You can't kill him. I tried."], ["rick", "He keeps askin' for bones. And he keeps lookin' at Affy."]],
		"affy": [["affy", "It's cold and dark down there. Keep movin'."], ["affy", "If Dukes asks what I'm carryin', you never met me."]],
		"gob": [["gob", "The one on the phone lied to me today."], ["gob", "It called the wall 'ours.' Twice."]],
		"moist": [["moist", "I asked the phone what it wants. It said 'company.' I hung up."], ["moist", "Bring a light. And clean pants."]],
	},
	{
		"rick": [["rick", "Four clocks home. The shadows are moving again."], ["rick", "One gate left. Whoever built this is behind it."]],
		"affy": [["affy", "If I don't make it, don't open the sack. Give it to Gob."], ["affy", "That last wall is my concrete. I'd know it anywhere."]],
		"gob": [["gob", "I figured out the marks. It's not days. It's how many times we tried this."], ["gob", "48 tries. Let's not make it 49."]],
		"moist": [["moist", "Final level. The sky went red and everything."], ["moist", "If I die, nobody touch my save file."]],
	},
	{
		"rick": [["rick", "Wall's open and we're still standin' here. We're idiots."], ["rick", "The gates still work. Wanna go again?"]],
		"affy": [["affy", "The clock's movin'. Prettiest damn thing I ever saw."], ["affy", "Laundry's done. Leave it."]],
		"gob": [["gob", "No marks on the door this morning. Not one."], ["gob", "The mazes still change. Somebody's still in there."]],
		"moist": [["moist", "Same maps, harder zombies, better loot. I'm good at this part."], ["moist", "Tacos are free. Shitting is your problem."]],
	},
]

## The same for the rest of them.
const YARD_TOO := [
	{
		"bd": [["bd", "(sign: STILL ME)"], ["bd", "(waves at the wall)"], ["bd", "(sign: CROUCH. THEY CAN'T HEAR IT.)"]],
		"bunny": [["bunny", "Twenty years I threw drunks out of a bar. This is the same job."], ["bunny", "If one grabs you, fight like hell till it lets go."], ["bunny", "If one puts its arms up, shove it. Then hit it."]],
		"tdog": [["tdog", "Eat before you go in."], ["tdog", "That fella's been dead since June. He smells like an old pork butt."], ["tdog", "Beans, greens, potato, tomato. That's the whole prayer."]],
		"old_man": [["old_man", "Have you met my wife? No. Of course you haven't."], ["old_man", "I'm 74 and I have to piss behind a wall."], ["old_man", "When one goes down, make sure. Some get back up."]],
		"lapper": [["lapper", "Status: alive. Barely."], ["lapper", "They try to get behind you. Keep a wall at your back."], ["lapper", "I have a chart about this. Nobody wants to see the chart."]],
	},
	{
		"bd": [["bd", "(sign: THE CORN TALKED. I DID NOT ANSWER.)"], ["bd", "(gives you a button. It's somebody else's button.)"]],
		"bunny": [["bunny", "One clock back. I feel older already."], ["bunny", "Found a dead guy who still owed me 41 dollars. I took his boots."]],
		"tdog": [["tdog", "All that corn and every bit of it rotten."], ["tdog", "If you find a can of anything in that train yard, bring it to me."]],
		"old_man": [["old_man", "I built that barn. They hung the door wrong."], ["old_man", "My hip says rain. My hip lies."]],
		"lapper": [["lapper", "One down, four to go."], ["lapper", "Whoever's on that phone types faster than me. I don't like it."]],
	},
	{
		"bd": [["bd", "(sign: IT KNOWS MY NAME. NOBODY KNOWS MY NAME.)"], ["bd", "(sits next to you. It helps a little.)"]],
		"bunny": [["bunny", "My bar's on Main Street. If a zombie drank my good whiskey, I'm killing him twice."], ["bunny", "My old regulars are in there. They still owe me money."]],
		"tdog": [["tdog", "Moist puts mayo in his guacamole. The zombies ain't even the worst part."], ["tdog", "Six in the morning all day long. That's all biscuits, and I got no flour."]],
		"old_man": [["old_man", "I put the windows in on that street."], ["old_man", "My wife would like the light in there."]],
		"lapper": [["lapper", "Two down. That's progress."], ["lapper", "The mayor's in there. He still owes me for a server."]],
	},
	{
		"bd": [["bd", "(sign: THE WATER IS LOOKING FOR SOMEBODY)"], ["bd", "(is wearing two life vests)"]],
		"bunny": [["bunny", "Dukes drank at my bar for ten years. Never tipped."], ["bunny", "You can't kill him. So don't try. Just move."]],
		"tdog": [["tdog", "Don't drink that water."], ["tdog", "Cold makes you stupid. Eat somethin' hot first."]],
		"old_man": [["old_man", "I helped dig those drains in '79. There was no door down there."], ["old_man", "If you hear humming down there, it's not me. Run."]],
		"lapper": [["lapper", "Dark, wet and one big angry sheriff."], ["lapper", "He's slow but he hears everything. So shut up down there."]],
	},
	{
		"bd": [["bd", "(sign: I SAW US ON THE OTHER SIDE)"], ["bd", "(sign: DON'T COUNT US AGAIN)"]],
		"bunny": [["bunny", "Last gate. Go pee first."], ["bunny", "When we get out, drinks are on me."]],
		"tdog": [["tdog", "I'm savin' one good meal for when we get out."], ["tdog", "Sky looks like a raw steak."]],
		"old_man": [["old_man", "Affy poured that wall and I built the frame. I know my own nails."], ["old_man", "My wife's waiting on the porch. She can wait a bit longer."]],
		"lapper": [["lapper", "48 tries and nobody remembers one. Somebody did that on purpose."], ["lapper", "Everybody say your name so I know you're here. BD, just wave."]],
	},
	{
		"bd": [["bd", "(sign: OUTSIDE IS VERY BIG)"], ["bd", "(smiles. It's worse.)"]],
		"bunny": [["bunny", "Bar's open. First two are free."], ["bunny", "I got a grey hair. I named it Dukes."]],
		"tdog": [["tdog", "Somebody found FLOUR. Get out my way."], ["tdog", "Nobody leaves hungry."]],
		"old_man": [["old_man", "Somebody has to take that wall down. Not me."], ["old_man", "I told my wife all about it. She laughed at the boot part."]],
		"lapper": [["lapper", "We did it. First time I ever finished a project."], ["lapper", "Somebody's still moving walls in there. That pisses me off."]],
	},
]

const ENTER := [
	[["affy", "Corn and concrete. Smells like a dead goat."], ["gob", "Three puzzles, then the vault. Check the dead ends for clues."]],
	[["moist", "It smells like a train took a shit in here."], ["gob", "Same deal. Three puzzles, then the vault."]],
	[["moist", "THAT'S MY TRUCK. That's my goddamn TRUCK."], ["gob", "Keep your voice down, Moist."]],
	[["rick", "This water's so cold my dick went back inside."], ["dukes", "Evenin'. Which one of y'all has my bones."]],
	[["affy", "That's my concrete. I built this. I fuckin' BUILT this."], ["blank", "you did good work. all 48 times."]],
]

const HOUR := [
	[["blank", "that's the first clock. now run."], ["rick", "They all woke up. Back to the gate!"]],
	[["moist", "Got it! Why is it WARM?"], ["blank", "they know. go back to the gate."]],
	[["gob", "Got the clock. Back to the gate, now."], ["blank", "leave the truck, moist."]],
	[["dukes", "Put that clock down, son."], ["affy", "Go go go GO!"]],
	[["blank", "that's the last one. run."], ["dukes", "Bones. NOW."]],
]

const BACK := [
	[["gob", "One clock home. Look at the door."], ["affy", "Still 48 marks. It didn't add one."]],
	[["rick", "Two clocks. My shadow moved. I swear."]],
	[["moist", "Three clocks and I didn't get to keep the truck."]],
	[["gob", "Four clocks. The last gate opened by itself."], ["blank", "you're welcome."]],
	[],
]

const SAY := {
	"piece": [["bunny", "Got it. And I didn't even have to hit anybody."], ["lapper", "That's one lock open. Next puzzle."], ["old_man", "There. That's how you do it."], ["bd", "(claps. Without a sound.)"], ["rick", "Look at us. Couple of geniuses."], ["gob", "That opened a lock on the vault."], ["affy", "Did we do that? We did that!"], ["moist", "Puzzle solved. I'm a genius."]],
	"last_piece": [["gob", "That's all three. Go to the vault."], ["rick", "That's three. Let's go get that clock."]],
	"wrong": [["tdog", "That's wrong. And now they heard us."], ["lapper", "Wrong answer. They're coming."], ["bunny", "Shit. That woke them up."], ["bd", "(sign: OH NO)"], ["rick", "Wrong. Now they all know we're here."], ["moist", "I did that on purpose. Shut up."], ["affy", "Well, that ain't it."], ["gob", "Wrong. Read the clues again."]],
	"shift": [["old_man", "The walls are moving. You can't just MOVE a wall!"], ["bunny", "Walls are moving! Get out the way!"], ["bd", "(is already on the other side)"], ["affy", "Walls are movin'!"], ["gob", "New walls. Check the map."], ["moist", "They changed the map AGAIN?"], ["rick", "I just learned this place, goddamn it."]],
	"dont_know": [["bd", "(sign: HE DOESN'T KNOW HE'S DEAD. LEAVE HIM.)"], ["old_man", "Leave that one alone. It won't bother you."], ["gob", "That one doesn't know it's dead. Don't touch it and it won't touch you."], ["moist", "He said 'excuse me.' He's got no jaw."]],
	"woke": [["affy", "Aw hell, now he knows he's dead."], ["rick", "Why would you hit that one?"]],
	"pretender": [["bunny", "That one's standing too still. Don't look away."], ["bd", "(sign: IT MOVES WHEN YOU DON'T LOOK)"], ["gob", "That one blocks. Shove it or hit it hard."], ["rick", "That one knows how to fight. Go heavy."]],
	"warm": [["tdog", "Big one. He just ate. Go around."], ["lapper", "If that one yells, get out of the way. It charges."], ["affy", "When he charges, let him hit a wall."], ["moist", "Why is that one RUNNING?"]],
	"low": [["bd", "(sign: I AM DYING A LITTLE)"], ["bunny", "I am NOT dying in here."], ["tdog", "I'm hurt bad. Need a bandage."], ["old_man", "Not yet, dear. Not yet."], ["lapper", "I'm almost dead over here."], ["rick", "I'm fine. That's mostly not my blood."], ["affy", "I'm bleedin' bad. Bandage!"], ["moist", "My screen's going red, y'all."], ["gob", "I need a bandage."]],
	"down": [["bunny", "Get 'em up! Nobody gets left!"], ["lapper", "Man down! Man down!"], ["affy", "Man down! Get 'em up!"], ["rick", "Get up. You still owe me money."]],
	"died": [["blank", "you died. that's all right. try again."], ["blank", "your scrap is where you dropped it."], ["blank", "you always go left."]],
	"lantern": [["old_man", "Good. If we die, we come back here."], ["tdog", "Leave it on. We might need it."], ["gob", "If it goes wrong, we wake up here."], ["affy", "Scrappy left these for us."]],
	"dukes": [["dukes", "I can hear you in my water."], ["dukes", "Give me the bones and you can go home."]],
	"dukes_gone": [["dukes", "I got all night."]],
	"pack": [["bunny", "Too many! Back up!"], ["lapper", "Too many. Fall back!"], ["tdog", "That's too many! Go!"], ["rick", "Nope. Too many. Walk away."], ["moist", "We can't fight all that!"]],
}

## Scrappy, in chalk: five per zone.
const MARKS := [
	["I went in first. Somebody had to. S.", "They come back after a while. Dont hang around. S.", "The hogs are fine. I dont know how the hogs are fine. S.", "Affy will come after me. I left him arrows. S.", "The wall moved while I was pissing on it. I lost a boot. S."],
	["I heard somebody humming in the red box. It was my song. S.", "The polite one told me to go left. There was a hole on the left. S.", "I counted the boxes twice. There was one more the second time. S.", "If a man under a lamp has no shadow, go the other way. S.", "I found my own chalk in here. I havent been here before. S."],
	["Its been six in the morning all week. S.", "The dead still open the shops. I bought gum. I got change. S.", "The mayor is in the painting. Hes in the street too. S.", "Dont eat at the truck. Fine, eat at the truck. Dont look at the hands. S.", "The polite one knows my mothers name. I never told it. S."],
	["Dukes is down here. Hes not mad. Thats worse. S.", "He wants bones. I asked whose. He just smiled. S.", "When the water goes up, hes close. S.", "Im not scared of the dark. Im scared of what likes it. S.", "I told him the only bones I got are mine. He looked at them. S."],
	["This is the last wall. We built it to keep him in. We got stuck in here too. S.", "47 tries. I keep count. Nobody else remembers. S.", "The polite one is lonely. Thats all it is. S.", "If I dont make it out, Affy carries me. He promised. S.", "I left the lanterns on for you. S."],
]

## At the end, in front of the open door.
const FINALE := [
	["gob", "It's open. That's outside. That's a real tree."],
	["blank", "you can all go. leave the sack and he stays here with me."],
	["dukes", "Somebody's got to stay, son. Them bones hold the door."],
	["rick", "Affy. What's in the sack?"],
	["affy", "I told him I'd carry it. So I'm carryin' it."],
]
const CHOICES := [["give", "Give the sack to Dukes"], ["leave", "Leave the sack with the voice on the phone"], ["carry", "Carry the sack out"], ["stay", "Shut the door and go again"]]
const ENDINGS := {
	"give": ["GIVE IT TO DUKES", "Affy held out the sack. Dukes took it, tipped his hat and said thank you.\n\nHe walked back into the water. The horn never went off again.\n\nNobody said a word till the county line. TDOG asked who was hungry, and Rick laughed so hard he had to sit down in the road."],
	"leave": ["COMPANY", "They set the sack down next to the dead phone.\n\n\"thank you,\" it said. \"i'll leave the lights on.\"\n\nAffy didn't look right for a month. Sometimes the phone in Gob's drawer lights up and says goodnight. It has no battery. She says it back."],
	"carry": ["LAUNDRY", "Affy put the sack on his shoulder. \"Move,\" he told the dead sheriff. And the sheriff moved.\n\nThe door slammed behind them and took the heel off Rick's good shoe. Rick bitched about it for eleven miles.\n\nHalfway home Moist swore the sack coughed. Nobody looked. Affy kept walking."],
	"stay": ["FORTY-NINE", "\"Hell with it,\" Rick said. \"Somebody's still moving those walls. I want his name.\"\n\nThey pulled the door shut from the inside. Gob made one more mark on it. Next to it she wrote a word, so this time they'd know.\n\nREMEMBER."],
}


static func pick(what: String, not_by := "") -> Array:
	var all: Array = SAY[what].filter(func(l: Array) -> bool: return l[0] != not_by)
	return all.pick_random() if not all.is_empty() else SAY[what][0]


## What one of them says in the Yard with so many hours home.
static func yard(who: String, stage: int) -> Array:
	return YARD[stage][who] if YARD[stage].has(who) else YARD_TOO[stage][who]
