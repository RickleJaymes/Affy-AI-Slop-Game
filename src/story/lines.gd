## Everything anybody says. All of it is text; there are no voices in this game.
## A line is [speaker, text]. Speakers: everybody in Data.CAST, gob, blank (nobody's name, nobody's face), dukes, scrappy.
class_name Lines

const NAMES := {"rick": "RICK", "affy": "AFFY", "gob": "GOB", "moist": "BIG MOIST", "bd": "BD", "bunny": "BIG BUNNY BAR", "tdog": "TDOG", "old_man": "THIS OLD MAN", "lapper": "LAPPER", "blank": "???", "dukes": "SHERIFF DUKES", "scrappy": "SCRAPPY'S CHALK"}

const OPENING := [
	["affy", "Forty-eight marks on that door. Whose handwriting is that?"],
	["rick", "Yours. You make a four like you're drawing a chair."],
	["moist", "I went to bed in my own damn apartment. I had a burrito on the nightstand. Where the fuck is my burrito?"],
	["bunny", "I count nine of us, no exits and one bucket. I've had worse Fridays, but I got paid for those."],
	["tdog", "Anybody eat? You wake up in hell, first you eat."],
	["gob", "There wasn't a wall here yesterday. And the concrete's rough on our side. Whoever poured it was standing right where we are."],
	["old_man", "It's plumb, too. Whoever built it knew what the hell he was doing."],
	["rick", "So we built it."],
	["bd", "(sign: SOMEBODY WITH OUR HANDS DID)"],
	["blank", "good. you're up. there are five gates. behind each one is an hour somebody took. bring them back and the wall opens."],
	["lapper", "Who is that? There's no signal out here. There's no anything out here. Who's typing?"],
	["affy", "Rick, are you typing?"],
	["rick", "That's a dead phone. It ain't even got a battery in it."],
	["gob", "Scrappy went in first. That's his chalk by the gate. We follow the chalk."],
	["moist", "And what's in the sack, Affy?"],
	["affy", "Laundry."],
]

## By how many hours are home. Whoever isn't played by anybody stands in the Yard and says these.
const YARD := [
	{
		"rick": [["rick", "White suit, four o'clock sun, no women, and the only water smells like a catfish's ass. I'm in hell, and I'm overdressed for it."], ["rick", "One of them at a time, you can take. Two, you leave. Three, you leave and you don't stop to look cool."], ["rick", "Heavy swing puts 'em on their heels. Light ones just piss 'em off."]],
		"affy": [["affy", "I paved half this county and I never once saw a corn maze with forty foot of concrete round it. I'd remember. I'd have charged double."], ["affy", "When that horn goes, get off the lines. Walls come up faster than you'd think. Took a boot off me."], ["affy", "It's laundry. Quit lookin' at it."]],
		"gob": [["gob", "Read everything. Whoever did this can't help leaving notes. It's like being hunted by somebody's aunt."], ["gob", "Some of them don't know yet. They just walk around being late for work. Leave those alone and they'll leave you alone."], ["gob", "If one's standing dead still and looks almost right, don't turn your back on it."]],
		"moist": [["moist", "Four thousand hours in one save file, and it's on the other side of that wall. I will fight God."], ["moist", "Bring me scrap and I'll get the kitchen going. Bring me a tortilla and I'll cry on you."], ["moist", "Throw a bottle and they go look at the bottle. Dumbest shit I ever saw. Works every time."]],
	},
	{
		"rick": [["rick", "One hour home, and I got corn in places corn's got no business. Next gate."], ["rick", "Dead man in there tipped his hat at me. Out of habit. I damn near tipped mine back."]],
		"affy": [["affy", "The Freight's all railroad boxes. I know a fella died in one. I know two fellas died in one, but that was a different kind of Friday."], ["affy", "Yeah, it moved. The laundry. It settles. Laundry settles, Rick."]],
		"gob": [["gob", "Forty-eight marks on the door this morning. I scrubbed it last night. I scrubbed it with bleach."], ["gob", "Scrappy's chalk says 'don't trust the polite one.' None of us is polite. So who's he talking about?"]],
		"moist": [["moist", "I made a taco out of stuff I found. I'm not telling you what stuff. Eat it fast and think about your mother."], ["moist", "Shift horn goes and I shit a little. Every time. I'm down to my last good pants."]],
	},
	{
		"rick": [["rick", "Something down there called me by my whole name. My WHOLE name. Only my mama and the county do that."], ["rick", "Two hours in the bag. I mean the other bag. Affy, stop makin' that face."]],
		"affy": [["affy", "Main Street, stuck at six in the morning. Everybody hungover forever. That's about how I remember it."], ["affy", "Moist's truck's in there. If he sees it he's gonna hug it, and I can't carry him AND the laundry."]],
		"gob": [["gob", "I counted our boots by the door. Ten pairs. There's nine of us."], ["gob", "The founders on Main Street, look at the painting of the judge. That's the Sheriff's nose."]],
		"moist": [["moist", "My truck. My sign. My recipe. Some dead asshole's been workin' my window for a month and he's got better reviews than me."], ["moist", "GAMES OVER, I QUIT, I AM AFK. Nah, I'm kidding. Gimme the axe."]],
	},
	{
		"rick": [["rick", "The Drains. Dukes is in the water down there. You can't kill him. I shot him in the badge and he said 'son.'"], ["rick", "He wants the bones. Kept sayin' it. 'Bring me the bones.' Why's he lookin' at Affy when he says it?"]],
		"affy": [["affy", "It's cold down there, so keep movin'. And if a big wet son of a bitch in a hat asks what I'm carryin', you never met me."], ["affy", "...I said I'd carry it, so I'm carryin' it. That's all there is to it."]],
		"gob": [["gob", "The blank one lied to me today. Said the left way was clear. It wanted to see what I'd do."], ["gob", "Whoever it is knows how each of us walks. It called the wall 'ours.' Twice."]],
		"moist": [["moist", "I asked the blank one what it wants. It said 'company.' I closed the phone. The phone has no battery. I closed it anyway."], ["moist", "Midnight down there. All midnight, all the time. Bring a light and a second pair of everything."]],
	},
	{
		"rick": [["rick", "Four hours home and the shadow on that pole moved an inch. I about cried. I'm fine. Shut up."], ["rick", "One gate left. Whatever's behind it built the thing. Wear somethin' nice."]],
		"affy": [["affy", "Rick, if I go down in there, don't you open this sack. You hand it to Gob. She won't ask."], ["affy", "I poured concrete twenty-two years. That last wall's my mix. I'd know it anywhere. I put too much sand in."]],
		"gob": [["gob", "I figured out the marks. It's not days we've been here. It's times we've tried."], ["gob", "Forty-eight. Let's not make it forty-nine."]],
		"moist": [["moist", "Final level. You can tell 'cause the sky went red and nobody restocked the shop."], ["moist", "If I don't make it, my save file goes to nobody. Bury the card with me. I'm serious."]],
	},
	{
		"rick": [["rick", "Wall's open and we're still standin' in the yard like a bunch of cows. Freedom's a hell of a thing."], ["rick", "The gates still work. I say we go again. I left a good shoe in there."]],
		"affy": [["affy", "Clock's movin'. Five-oh-six. Most beautiful goddamn thing I ever saw."], ["affy", "Laundry's done. Leave it."]],
		"gob": [["gob", "I scrubbed the door again. No marks this morning. Not one."], ["gob", "The mazes keep changing. Somebody's still in there playing with them."]],
		"moist": [["moist", "Now it's the endgame. Same maps, harder, better numbers. This is the part I'm good at."], ["moist", "Open for business. Tacos are free. Regret's extra."]],
	},
]

## The same for the rest of them.
const YARD_TOO := [
	{
		"bd": [["bd", "(sign: STILL ME)"], ["bd", "(looks at the wall for a long time. Waves at it.)"], ["bd", "(sign: WALK SLOW. THEY ONLY HEAR SHOES.)"]],
		"bunny": [["bunny", "Twenty years I threw drunks out of a bar. Same walk, same smell, same hands. At least these don't ask for my number."], ["bunny", "Shove 'em first. Then hit 'em. A man off balance can't do shit, dead or alive."], ["bunny", "I had forty-two rabbits. I let every one of 'em out. Best thing I did all year, and one of 'em bit me on the ass for it."]],
		"tdog": [["tdog", "Beans, greens, potato, tomato. I say it like other people pray."], ["tdog", "That man over there's been cookin' in his own shirt since June. Smells like a pork butt somebody left in a Buick."], ["tdog", "Eat before you go in. You don't wanna meet Jesus on an empty stomach, he'll think I raised you wrong."]],
		"old_man": [["old_man", "Have you met my wife? No. No, of course you haven't."], ["old_man", "Seventy-four years old, and I've got to piss behind a wall I don't remember building."], ["old_man", "Listen to the wood, son. It creaks before it moves. So do I."]],
		"lapper": [["lapper", "Status: alive. That's the whole report, and I had to fudge it."], ["lapper", "There's always a pattern. They drift, they stop, they stare. It's a Monday stand-up with teeth."], ["lapper", "Never go through a corner with two of them behind it. I have a chart. Nobody wants to see the chart."]],
	},
	{
		"bd": [["bd", "(sign: THE CORN WAS TALKING. I DID NOT ANSWER.)"], ["bd", "(gives you a button. It is somebody else's button.)"]],
		"bunny": [["bunny", "One hour back and I already feel older. That's how you know it's real."], ["bunny", "Found a fella in the corn still holdin' his tab from my bar. Forty-one dollars. I took his boots and called it square."]],
		"tdog": [["tdog", "All that corn and every ear of it black as a coal miner's nuts. I nearly wept."], ["tdog", "Freight next. If there's a can of anything in them boxes, you bring it to me and don't you shake it."]],
		"old_man": [["old_man", "That barn in there was mine. I'd have hung the door the other way. I told them so at the time."], ["old_man", "My hip says rain. My hip's a damn liar, but it's the only weatherman we've got."]],
		"lapper": [["lapper", "One ticket closed, four open, and the customer's screaming. It's like I never left work."], ["lapper", "The blank one types faster than me. I don't like that. I've got a trophy for that."]],
	},
	{
		"bd": [["bd", "(sign: IT KNOWS MY NAME. NOBODY KNOWS MY NAME.)"], ["bd", "(sits next to you. Doesn't say anything. It helps, a little.)"]],
		"bunny": [["bunny", "Main Street. My bar's two doors down from that taco sign. If some dead bastard's been in my good whiskey, I'm gonna kill him some more."], ["bunny", "The regulars get me. They still walk like they owe me money."]],
		"tdog": [["tdog", "Moist's truck? That boy puts mayonnaise in his guacamole. The dead ain't the worst thing ever happened to that window."], ["tdog", "Six in the mornin' all day. You know what that is? That's biscuits. That's nothin' BUT biscuits, and I got no damn flour."]],
		"old_man": [["old_man", "I put the windows in on that street. Every pane. Some son of a bitch has gone and moved the street."], ["old_man", "She'd have liked the light in there. She was up at six her whole life, singing at a coffee pot."]],
		"lapper": [["lapper", "Two down. I'd call it progress if I knew who was writing the project plan."], ["lapper", "The mayor still owes me for a server. He's still running on it, by the look of him."]],
	},
	{
		"bd": [["bd", "(sign: THE WATER IS LOOKING FOR SOMEBODY)"], ["bd", "(is wearing two life vests)"]],
		"bunny": [["bunny", "Dukes drank at my bar for ten years and tipped in advice. Now he's wet and he's got more of it."], ["bunny", "Stay out of the deep end. That man was handsy with a flashlight when he was alive."]],
		"tdog": [["tdog", "I don't eat nothin' out of that water, and I once ate a gas station egg on a bet."], ["tdog", "Cold makes you stupid. Put somethin' hot in you before you go. I got beans. I always got beans."]],
		"old_man": [["old_man", "I helped dig those drains in 'seventy-nine. We never put a door down there. There's a door down there now."], ["old_man", "If you hear humming, that's me. If you hear it and I'm up here, run like hell."]],
		"lapper": [["lapper", "Water, darkness and one very large hostile. In my line of work we'd call that a server room in August."], ["lapper", "He's slow and he hears everything. So nobody speaks until I do, and I'm not going to."]],
	},
	{
		"bd": [["bd", "(sign: I SAW US ON THE OTHER SIDE)"], ["bd", "(sign: DON'T COUNT US AGAIN)"]],
		"bunny": [["bunny", "Last gate, babies. Pee now, hug whoever you need to hug, and tie your damn shoes."], ["bunny", "When we get out, drinks are on me. For life. So don't any of you assholes make it cheap."]],
		"tdog": [["tdog", "I got one good meal left in this pot, and I'm savin' it for the other side. So y'all better come hungry."], ["tdog", "Red sky. Looks like the inside of a rare steak. I'd send that sky back."]],
		"old_man": [["old_man", "Affy mixed that wall and I framed it. I know my own nails when I see them. God help us both."], ["old_man", "She's waiting on the porch. She can wait a bit longer. She always said I'd be late to my own funeral."]],
		"lapper": [["lapper", "Forty-eight tries. I'd like to see the logs. Nobody deletes that many logs by accident."], ["lapper", "Roll call before we go. Say your name, so I can hear it. BD, you just wave."]],
	},
	{
		"bd": [["bd", "(sign: OUTSIDE IS VERY BIG)"], ["bd", "(smiles. It is worse, somehow.)"]],
		"bunny": [["bunny", "Bar's open. First one's free, second one's free, and if you throw up on my floor, I still know how to throw people."], ["bunny", "Clock's movin' and I've got a grey hair. I named it after Dukes."]],
		"tdog": [["tdog", "FLOUR. Somebody found FLOUR. Get out my way, I'm about to change your life."], ["tdog", "Nobody leaves hungry. Not one, in twenty-two years, and a goddamn apocalypse."]],
		"old_man": [["old_man", "Somebody's got to take that wall down, and it won't be me. I'll sit here and tell you you're doing it wrong."], ["old_man", "I told her all about it. She laughed at the part with the boot."]],
		"lapper": [["lapper", "Ticket closed. TICKET CLOSED! Eleven years I've said that, and it's the first time it's been true."], ["lapper", "Somebody's still moving walls in there. I've got root on nothing and I'm furious about it."]],
	},
]

const ENTER := [
	[["affy", "Corn, hedges and forty foot of wall. Smells like a goat died doin' somethin' it loved."], ["blank", "three locks. three answers. the clues are where the paths end."], ["gob", "Then we check the dead ends. Everybody else in here already did."]],
	[["rick", "Sun's been goin' down in here for a month and a half. Make up your damn mind."], ["moist", "It smells like a train shit itself."], ["blank", "three pieces open the vault. mind the ones who stand still."]],
	[["moist", "THAT'S MY SIGN. That's my goddamn SIGN."], ["gob", "Low voice, Moist."], ["moist", "...that's my goddamn sign."]],
	[["rick", "Water's cold enough to send my dick back to 1997."], ["gob", "Quiet. Something else is walking down here, and it's in no hurry."], ["dukes", "Evenin'. Which one of y'all has my bones."]],
	[["affy", "That's my mix. Too much sand. I poured this. I fuckin' POURED this."], ["blank", "you did good work. all forty-eight times."], ["gob", "There it is. Three locks, one vault, and then we find out who's typing."]],
]

const HOUR := [
	[["blank", "that's four o'clock. now run."], ["rick", "'Now run'? What kind of a sign-off is 'now run'?"]],
	[["moist", "Got it! Why is it warm? Why's it got a PULSE?"], ["blank", "they know. go."]],
	[["gob", "Six in the morning, in my hand. The birds just stopped. Move."], ["blank", "leave the truck, moist."]],
	[["dukes", "That hour's evidence. Put it down, son."], ["affy", "Go go go go GO!"]],
	[["blank", "that's the last one. i lied about one thing. he's not in the water anymore."], ["dukes", "Bones. NOW."]],
]

const BACK := [
	[["gob", "One hour home. Look at the door."], ["affy", "Forty-eight. Still forty-eight. It didn't add one."]],
	[["rick", "Two. My shadow moved. I'm tellin' you, it moved."]],
	[["moist", "Three hours and I didn't get to keep the truck. Put that on my headstone."]],
	[["gob", "Four. One gate left. It opened by itself while you were down there."], ["blank", "i held the door. you're welcome."]],
	[],
]

const SAY := {
	"piece": [["bunny", "Look at that, it opened. And I didn't even have to put anybody's head through it."], ["lapper", "One of three. Don't celebrate. Celebrating is how you get two of three."], ["old_man", "There. You see? You put your glasses on, and you read the damn thing."], ["bd", "(claps. Without a sound.)"], ["rick", "That's one piece. Look at us. Couple of geniuses in a county full of dead people."], ["gob", "Something in the vault door just moved over."], ["affy", "Did we do that? We did that. Write it down, somebody."], ["moist", "Puzzle solved. Where's my little jingle?"]],
	"last_piece": [["gob", "That's all three. The vault. Go."], ["rick", "Three for three. Now let's go rob a clock."]],
	"wrong": [["tdog", "That's the dinner bell. And guess who's dinner."], ["lapper", "Wrong password. And this one doesn't send you a reset link."], ["bunny", "Oh, that woke the neighbors."], ["bd", "(sign: OH NO)"], ["rick", "Wrong. And now everybody knows we're here. Smooth."], ["moist", "I pressed it on purpose. To see. Don't look at me like that."], ["affy", "Well, that horn wasn't there to congratulate us."], ["gob", "Wrong. We read it again, and we read it quietly."]],
	"shift": [["old_man", "That's a load-bearing wall! You can't just MOVE a load-bearing wall!"], ["bunny", "Move your asses! It's comin' up!"], ["bd", "(is already on the other side)"], ["affy", "She's movin'! Get off the lines!"], ["gob", "New walls. Don't trust the way you came."], ["moist", "They patched the map again. Mid-match. Unbelievable."], ["rick", "I just learned this place, you concrete son of a bitch."]],
	"dont_know": [["bd", "(sign: HE IS LATE FOR WORK. LET HIM BE LATE.)"], ["old_man", "I hung that one's front door. Leave him be."], ["gob", "That one's still going to work. It doesn't know. Let it walk."], ["moist", "He said 'excuse me.' He's got no jaw and he said excuse me."]],
	"woke": [["affy", "Aw hell, now he knows. Nothin' screams like a man who just found out."], ["rick", "You TOLD him? Who tells a man that?"]],
	"pretender": [["bunny", "That one's too polite. I've barred men for bein' that polite."], ["bd", "(sign: THAT IS NOT A PERSON. IT IS PRACTICING.)"], ["gob", "The one standing still. It was further back a second ago."], ["rick", "That fella's been checkin' his watch for ten minutes. He ain't got a watch. He ain't got a wrist."]],
	"warm": [["tdog", "That one's been fed, and it wasn't me that fed him. Go around."], ["lapper", "Unknown type, running hot. We do not touch the hot one."], ["affy", "That one's pink. That one's EATEN. Go around."], ["moist", "Why's he warm? Who's he warm WITH?"]],
	"low": [["bd", "(sign: IT IS GETTING FAR AWAY)"], ["bunny", "I am NOT dyin' in a goddamn alley. I had an alley. Mine was nicer."], ["tdog", "I'm done on one side. Somebody don't let me get done on the other."], ["old_man", "Not yet, my dear. Not just yet."], ["lapper", "I'm about to go offline, and there is no backup. There is NO backup."], ["rick", "I'm fine. That's not even my blood. That's mostly not my blood."], ["affy", "I'm leakin' like a church roof. Bandage. Bandage!"], ["moist", "I'm at one heart, y'all. The screen's doin' the red thing."], ["gob", "I need a wall behind me and ten seconds."]],
	"down": [["bunny", "Up! Get 'em up! Nobody gets left on my floor!"], ["lapper", "Man down, man down! That's an actual priority one!"], ["affy", "Man down! Get 'em up before somethin' gets 'em open!"], ["rick", "Get up. You owe me money. Get UP."]],
	"died": [["blank", "that's all right. everybody dies in there. come back and do it better."], ["blank", "the bag is where you dropped it. they don't want scrap. they want you."], ["blank", "you turned left. you always turn left."]],
	"lantern": [["old_man", "Good lamp. Good wick. Boy did one thing right."], ["tdog", "Leave it burnin'. Man ought to be able to find his way back to the kitchen."], ["gob", "Scrappy's lantern. If it goes wrong, we wake up here."], ["affy", "He hung 'em all the way through. Scared of the dark and he still went in first."]],
	"dukes": [["dukes", "I can hear you walkin' in my water."], ["dukes", "Bring me the bones and the rest of y'all can go on home."]],
	"dukes_gone": [["dukes", "I got all midnight."]],
	"pack": [["bunny", "That's a full house and nobody's payin'. Out the back!"], ["lapper", "We can't process that many. Fall back. FALL BACK."], ["tdog", "Too many mouths! Too many mouths!"], ["rick", "Too many. Bad idea. Walk away, walk away, walk AWAY."], ["moist", "That's a whole raid out there. We are not geared for that."]],
}

## Scrappy, in chalk: five per zone.
const MARKS := [
	["Day 1. Went in first cause nobody else would shut up about it. S.", "Corn grows back in a night. So do they. Dont stand still to celebrate. S.", "Hogs are fine. I dont want to talk about how the hogs are fine. S.", "Affys gonna follow me. Hes got a good heart and a head like a cinder block. Left him an arrow. S.", "Wall moved while I was pissing on it. Lost a good boot and my dignity. S."],
	["Somebody lives in the red box. Heard humming. It was my song. S.", "The polite one says turn left. I turned right. There was a hole on the left. S.", "Counted the boxes twice. Theres one more every time. S.", "If a man stands real still under a lamp and has no shadow hes not waiting on a train. S.", "Found my own chalk in here. I havent been here yet. S."],
	["Six in the morning. Been six all week. My mouth tastes like a penny in a boot. S.", "They still open the shops. Nobody told them. I bought gum off a dead woman and she gave me change. S.", "Mayors in the painting. Mayors in the street too. Hes shorter in person. S.", "Dont eat at the truck. Fine. Eat at the truck. Dont look at the hands. S.", "The polite one knows my mothers name. I never said it. I never even think it. S."],
	["Dukes is down here. Hes not mad. Thats worse. S.", "He asked for bones. I said whose. He said Ill know em when I see em. S.", "Water goes up when hes close. Watch the walls for the wet line. S.", "I aint scared of the dark. Im scared of whats comfortable in it. S.", "Told him I got no bones on me but the ones Im using. He laughed. Then he looked at em. S."],
	["This is the last wall. Its ours. We built it to keep him in, and then we were in it too. S.", "Forty seven times. I keep the count now cause nobody else remembers. S.", "The polite one is lonesome. Thats all it is. Thats the worst part. S.", "If I dont come out, Affy carries me out. He said hed do it. He always says hed do it. S.", "Next ones yours. I left the lanterns lit. S."],
]

## At the end, in front of the open door.
const FINALE := [
	["gob", "It's open. That's outside. That's an actual tree."],
	["blank", "you can go. all of you. leave the sack and he stays in here with me."],
	["dukes", "Them bones are what holds that door, son. Always was. Somebody's got to stay."],
	["rick", "Affy. What's in the sack."],
	["affy", "...I told him I'd carry it. Nobody ever asked me what it weighs."],
]
const CHOICES := [["give", "Give Dukes the bones"], ["leave", "Leave the sack with the blank one"], ["carry", "Carry it out"], ["stay", "Shut the door. One more time"]]
const ENDINGS := {
	"give": ["HE TIPPED HIS HAT", "Affy held it out with both arms. Dukes took it like you'd take somebody's coat at a funeral, and said thank you, and he meant it.\n\nHe walked back into the water with it. The horn never blew again.\n\nNobody talked till the county line. Then TDOG said he could cook something, and Rick laughed so hard he had to sit down on the road."],
	"leave": ["COMPANY", "They set it down by the dead phone, easy, like it was asleep.\n\n\"thank you,\" it said. \"i'll keep the lanterns lit.\"\n\nAffy walked out lighter and didn't look right for a month. Sometimes the phone in Gob's drawer lights up. It has no battery. It says goodnight. She says it back."],
	"carry": ["LAUNDRY", "Affy put it back on his shoulder. \"Get out of my way,\" he told a dead sheriff and a voice with no face, and by God, they did.\n\nThe door came down behind them and took the heel off Rick's good shoe. Rick bitched about it for eleven miles.\n\nHalfway there Moist swore the sack coughed. Nobody looked. Affy just hitched it up and kept walking."],
	"stay": ["FORTY-NINE", "\"Hell with it,\" Rick said. \"Somebody's still in there movin' them walls. I want his name.\"\n\nThey pulled the door shut from the inside. Gob found a clean spot and made a mark. Then she stopped, and wrote a word next to it instead, so they'd know this time.\n\nIt said: REMEMBER."],
}


static func pick(what: String, not_by := "") -> Array:
	var all: Array = SAY[what].filter(func(l: Array) -> bool: return l[0] != not_by)
	return all.pick_random() if not all.is_empty() else SAY[what][0]


## What one of them says in the Yard with so many hours home.
static func yard(who: String, stage: int) -> Array:
	return YARD[stage][who] if YARD[stage].has(who) else YARD_TOO[stage][who]
