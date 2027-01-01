## What they say to each other, in a box at the edge of the picture. Short, and never in the middle of a fight.
class_name Lines

## These may be said while it's loud: they are warnings or about somebody in trouble.
const URGENT := {"grabbed": true, "down": true, "dead": true, "horde": true, "carl": true, "watchman": true, "hang": true, "lost_plates": true}
## Seconds until the same kind of thing is said again.
const PAUSE := {"reload": 70.0, "relax": 50.0, "horde": 60.0, "grabbed": 14.0, "down": 10.0, "dead": 5.0, "special_down": 30.0, "scrap": 90.0, "kill": 60.0, "friendly": 25.0, "revived": 15.0, "hang": 10.0, "alarm": 30.0, "main_wait": 40.0}

## what happened -> who says it -> lines. {n}: the one it is about. Who it is about doesn't say these; "self" lines they do.
const SAY := {
	"go": {
		&"rick": ["I wore the good suit for this. Nobody bleed on it.", "Door's open. Try to look like you've been somewhere before."],
		&"affy": ["I closed this road myself in '09. Did a shit job of it, too.", "Alright. Nobody touch my sack, and we'll be back by supper."],
		&"moist": ["I want it on record that I voted for staying in bed.", "How far is this clinic? Don't tell me in miles. Tell me in snacks."],
		&"bd": ["Let's go.", "Quiet feet."],
		&"bunny": ["Stay behind me, and keep your hands where I can see 'em.", "Alright, closin' time. Everybody out."],
		&"tdog": ["I left brisket on for this. Ten hours. Nobody die before it's done.", "Everybody eat? I don't rescue on an empty stomach."],
		&"lapper": ["Battery's full. I got ears on the whole block.", "There's a lot of 'em. Just so nobody's surprised."],
	},
	"relax": {
		&"rick": ["See? Like a bad date. Just keep sayin' no till it leaves.", "Everybody good? Nobody answer that honestly.", "My hair didn't even move."],
		&"affy": ["I ain't been that scared since my brother-in-law got a crane license.", "I need a minute. And a beer. And new drawers.", "Anybody else's ass still clenched, or is that just me?"],
		&"moist": ["I'm sweatin' like a gas station burrito under a heat lamp.", "My knees just filed for divorce.", "If I lay down right here, y'all would come back for me. Right?"],
		&"bd": ["Breathe.", "That's all of them. For now.", "Reload."],
		&"bunny": ["I've had wedding receptions worse than that.", "Anybody hurt? Anybody lyin' about it?"],
		&"tdog": ["Y'all look like something that fell off the grill.", "Drink some water. That's not a suggestion."],
		&"lapper": ["It's quiet on every channel. I hate that.", "Okay. Nothing close. I'd still not stand here."],
	},
	"horde": {
		&"rick": ["Here comes the whole damn family reunion.", "Company! And nobody brought a dish."],
		&"affy": ["Oh, that's a LOT of 'em. That's a whole-ass parade.", "Get your backs to somethin'! Anything!"],
		&"moist": ["Nope. Nope. Nope. Fuck every single bit of this.", "They're comin' like it's two-for-one at the buffet!"],
		&"bd": ["Lots of them.", "Get ready."],
		&"bunny": ["Line up, motherfuckers! One at a time!", "Here they come. Nobody runs off on me."],
		&"tdog": ["Dinner rush! Everybody on the line!", "They're comin' hungry!"],
		&"lapper": ["Big group, movin' fast! Movin' REAL fast!", "I got more dots than screen here!"],
	},
	"grabbed": {
		&"rick": ["Somebody get that off {n}!"],
		&"affy": ["It's got {n}! Shoot the damn thing!"],
		&"moist": ["It got {n}! Do something! I'm doin' something!"],
		&"bd": ["{n}. Help {n}."],
		&"bunny": ["Hands off {n}, you ugly son of a bitch!"],
		&"tdog": ["{n}'s caught! Get in there!"],
		&"lapper": ["It's got {n}! Get it off!"],
	},
	"down": {
		&"rick": ["{n}'s down. Somebody who isn't wearin' silk, pick 'em up!"],
		&"affy": ["{n}'s down! I'm comin', hold your shit together!"],
		&"moist": ["Oh God, {n}'s down! Get up! You still owe me twenty bucks!"],
		&"bd": ["{n} is down."],
		&"bunny": ["{n}'s on the floor! Cover me!"],
		&"tdog": ["{n}'s down! Keep 'em off while I get there!"],
		&"lapper": ["{n}'s down! Right there! Go!"],
	},
	"hang": {
		&"rick": ["{n}'s hangin' off the edge like wash day. Somebody pull!"],
		&"affy": ["Grab {n}! Don't look down, just grab!"],
		&"moist": ["{n}'s hangin' there! I'm not strong enough! I'm just big!"],
		&"bd": ["{n}. Edge."],
		&"bunny": ["Hold on, {n}. I've dragged bigger out of smaller."],
		&"tdog": ["Somebody get {n} up from there!"],
		&"lapper": ["{n}'s on the ledge! Pull 'em up!"],
	},
	"dead": {
		&"rick": ["...Shit, {n}."],
		&"affy": ["Aw no. No, no, no. Goddammit, {n}."],
		&"moist": ["{n}? Come on. That's not funny. {n}?"],
		&"bd": ["They'll be back. They always are."],
		&"bunny": ["I told 'em to stay behind me. I told 'em."],
		&"tdog": ["I'm settin' a plate for {n} anyway."],
		&"lapper": ["{n}'s dot's gone. Wait. No. Give it a while."],
	},
	"revived": {
		&"rick": ["Walk it off, {n}. Looks like shit, but it's your shit."],
		&"affy": ["There ya go. Ugly as ever."],
		&"moist": ["Don't you ever do that to me again, {n}."],
		&"bd": ["Up. Good."],
		&"bunny": ["On your feet, sweetheart. Bar's still open."],
		&"tdog": ["Up you get. You're not done till I say you're done."],
		&"lapper": ["{n}'s back on. Good signal and everything."],
	},
	"jumped": {
		&"affy": ["I'll be damned. Car battery works on people too."],
		&"lapper": ["We have a pulse! Kind of ruins the brand."],
		&"rick": ["Welcome back, {n}. You missed nothing."],
		&"moist": ["{n}! Did you see anything? Was there food?"],
	},
	"let_out": {
		&"rick": ["How'd you get in there, {n}? Actually, don't tell me."],
		&"affy": ["Well, look what was in the closet! Hey, {n}."],
		&"moist": ["{n}! I already divided up your stuff in my head!"],
		&"bd": ["Found one."],
		&"bunny": ["{n}. Out. We got places to be."],
		&"tdog": ["I knew that plate was gonna get eaten. Hey, {n}."],
		&"lapper": ["Told you the dot would come back."],
	},
	"special_down": {
		&"rick": ["Nice one, {n}. Ugly bastard had it comin'."],
		&"affy": ["Good shootin', {n}! That thing smelled like a Porta-John at a chili cook-off."],
		&"moist": ["Is it dead? Shoot it again. Shoot it till it's soup."],
		&"bd": ["One less."],
		&"bunny": ["And stay out."],
		&"tdog": ["Stick a fork in that one."],
		&"lapper": ["Big dot's gone. Thanks, {n}."],
	},
	"kill": {
		&"rick": ["He had my tailor. Shame."],
		&"affy": ["That was Dale from the county office! Never did sign my timesheet."],
		&"moist": ["I think I went to school with that one. Still an asshole."],
		&"bunny": ["I've thrown that one out before."],
		&"tdog": ["That's a regular. Two sides and never tipped."],
	},
	"heal_friend": {
		&"rick": ["You're gettin' blood on the good bandages, {n}."],
		&"affy": ["Hold still, {n}. I did this on a dog once. Dog lived."],
		&"tdog": ["There. Now go eat somethin', {n}."],
	},
	"friendly": {
		&"rick": ["Hey! That's MY side you're shootin' at!"],
		&"affy": ["Ow! Goddammit! I'm the one with the pulse!"],
		&"moist": ["I'm a big target, I KNOW, but come ON!"],
		&"bunny": ["Shoot me again and I'll put that gun where you can't holster it."],
		&"tdog": ["Watch it! I'm the one who handles your food!"],
		&"lapper": ["Friendly! Friendly dot! That was me!"],
		&"bd": ["Don't."],
	},
	"reload": {
		&"rick": ["Reloading. Talk amongst yourselves."],
		&"affy": ["Loadin'! Somebody look mean for a second!"],
		&"moist": ["Reloading! Nobody tell 'em!"],
		&"bd": ["Loading."],
		&"bunny": ["Loadin' up!"],
		&"tdog": ["Reloading! Watch the door!"],
		&"lapper": ["Loading! Cover me!"],
	},
	"scrap": {
		&"affy": ["Ooh, that's good scrap. I can hear it beggin' to be a handrail."],
		&"moist": ["Mine. Ours. Mostly mine."],
		&"rick": ["We're rich. In garbage."],
	},
	"alarm": {
		&"rick": ["Who shot the car? WHO shot the damn car?"],
		&"affy": ["Well, shit. That's gonna bring everybody and their cousin."],
		&"moist": ["Turn it off! TURN IT OFF!"],
		&"bunny": ["Great. Now the whole town knows where the party is."],
		&"bd": ["Loud."],
	},
	"carl": {
		&"affy": ["That's Big Carl! Carl from paving! He used to lift the mixer for FUN!"],
		&"rick": ["Oh, hell no. That's not a man, that's a building."],
		&"moist": ["Everybody spread out! I'll be over there! WAY over there!"],
		&"tdog": ["He's soft in the back! Get round behind him!"],
		&"bunny": ["Big boy! Hey! Over here!"],
	},
	"watchman": {
		&"rick": ["You had ONE job, {n}. Don't touch the man with the flashlight."],
		&"affy": ["{n} woke him up! Run, {n}, you dumb son of a bitch!"],
		&"bd": ["Run, {n}."],
		&"moist": ["Oh good, he wants {n}. I mean, oh no."],
	},
	"boss_down": {
		&"rick": ["Timber."],
		&"affy": ["Rest easy, you big ugly bastard."],
		&"moist": ["I did that. Did everybody see me do that?"],
		&"bunny": ["Somebody call that man a cab."],
		&"tdog": ["That'll feed nobody."],
	},
	# Detour
	"detour_bridge": {
		&"affy": ["All these cars, and not one of 'em used a turn signal. You can tell."],
		&"rick": ["Ten miles of cars, and everybody just... left the doors open."],
		&"moist": ["There's a cooler in that truck. I'm just sayin'. There's a cooler."],
	},
	"detour_motel": {
		&"rick": ["The Sleepy Possum. I've been thrown out of better."],
		&"bunny": ["I know this place. Rents by the hour and smells like it."],
		&"affy": ["I stayed here once. Woke up with more bites than I got skin."],
		&"tdog": ["Don't eat anything from that vending machine. That was true before, too."],
	},
	"detour_laundry": {
		&"moist": ["Somebody's drawers are still in the dryer. Been spinnin' for a month."],
		&"affy": ["Lost a good pair of overalls in this place. If a dead guy's got 'em on, I'm takin' 'em back."],
		&"lapper": ["Tight in here. They're in the walls. Well, behind 'em."],
	},
	"detour_water": {
		&"affy": ["Don't put your face in that. I know what the county put in that."],
		&"moist": ["It's in my shoes. It's in my SOCKS. It's warm, why is it WARM?"],
		&"bd": ["Somebody's been standing in there a long time."],
	},
	"detour_gate": {
		&"rick": ["A gate with no power and an alarm with plenty. Naturally."],
		&"affy": ["That's county work, that gate. Three switches and a prayer. Give it juice and it'll roll."],
		&"lapper": ["Soon as that thing's runnin', everything in four blocks hears it."],
	},
	"detour_loud": {
		&"affy": ["She's rollin'! Slow as my uncle's divorce, but she's rollin'!"],
		&"moist": ["Could it BE any louder? I can't hear myself cryin'!"],
	},
	"detour_diner": {
		&"tdog": ["Dot's. Her gravy was a crime, and I said so to her face."],
		&"rick": ["Down the hatch. Ladies, gentlemen, and Moist first."],
		&"bunny": ["Cellar's got a real door on it. Move your asses."],
	},
	"main_yard": {
		&"tdog": ["Dot's back lot. I've parked a smoker here. I've been ASKED to unpark a smoker here."],
		&"rick": ["Through the barber's. Nobody say a word about the hair."],
		&"moist": ["Smells like wet dog and gravy. Could be one thing. Could be two."],
	},
	"main_cage": {
		&"affy": ["You broke the one thing in town that still works!"],
		&"bunny": ["Grab it fast. That bell just bought everybody dinner."],
		&"lapper": ["Well, now they ALL know where we shop."],
	},
	"main_street": {
		&"rick": ["Main Street. I had my first drink here and my last three fights."],
		&"affy": ["I painted every line on this road. Look at that. Straight as a preacher on a Sunday."],
		&"bd": ["They're sitting in the Palace. All of them. Facing front."],
		&"bunny": ["I've thrown folks out of half these doors."],
	},
	"main_scanner": {
		&"lapper": ["Well, THAT'S behind us. Square's up ahead, and it is crowded as hell."],
		&"moist": ["Checks for a pulse. I been runnin' ten minutes, it can hear mine from the parkin' lot."],
		&"rick": ["Never met a door that wanted my heart rate before."],
	},
	"main_square": {
		&"affy": ["Aw, hell. They had the whole parade set up. I was gonna drive the sweeper."],
		&"tdog": ["I had the corner booth for Founders' Day. Paid in advance. I want that money back."],
		&"bunny": ["Keys are on the big shot in the hat. They're always on the big shot in the hat."],
		&"bd": ["Listen. One of them jingles."],
	},
	"main_float": {
		&"rick": ["I'm gonna be killed next to a ham in a crown. Put something else on the stone."],
		&"moist": ["She's beautiful. Nobody let anything happen to her."],
		&"affy": ["Two miles an hour, boys! Hang on to your asses!"],
		&"tdog": ["That is the best lookin' ham I ever walked behind."],
	},
	"main_wait": {
		&"affy": ["She's stopped! Somebody get back on the damn ham!"],
		&"lapper": ["Float's stopped. It wants company. Same as everybody."],
		&"bunny": ["Get back to the float. I ain't pushin' it."],
	},
	"main_end": {
		&"moist": ["Best parade I ever been to. Nobody threw candy, but still."],
		&"rick": ["Jeweler's on the left. Keep your hands where I can see 'em, Moist."],
		&"affy": ["There's the Big Deal. I still got a coupon."],
	},
	"aisle_lot": {
		&"affy": ["Don't shoot the cars. Half of 'em still got the alarm on, and every one of 'em's mad."],
		&"rick": ["Somebody strapped a truck to a ramp and pointed it at the store. I'd have liked that man."],
		&"moist": ["I ain't been to the Big Deal since they banned me. Long story. Short ham."],
		&"lapper": ["Little red lights on the dashboards mean they holler. Aim somewhere else."],
	},
	"aisle_strap": {
		&"affy": ["Brakes are for quitters! Go, baby, GO!"],
		&"bunny": ["That's one way to knock."],
		&"rick": ["And that's why I don't lend people things."],
	},
	"aisle_store": {
		&"moist": ["Aisle four's chips. I'm not goin'. I'm just sayin' where it is."],
		&"tdog": ["I wouldn't feed that meat counter to a dog. I wouldn't feed the DOG."],
		&"bd": ["The lights are still on. Nobody asked them to be."],
		&"bunny": ["Service desk's on the right. Radio's on. Somebody's breathin' on it."],
	},
	"aisle_good": {
		&"moist": ["Shoppin' with a list. My mama would cry."],
		&"rick": ["Got it. If the doc wants a receipt, the doc can come down here."],
		&"affy": ["Check it off! We're doin' great! Don't look behind us!"],
		&"tdog": ["I know exactly what that's for and I'm not tellin' a soul."],
	},
	"aisle_run": {
		&"affy": ["MOVE! MOVE! I ain't dyin' next to the frozen peas!"],
		&"rick": ["Run now, look cool later!"],
		&"moist": ["I don't run! I DON'T RUN! I'm RUNNIN'!"],
		&"bunny": ["Anybody who stops gets carried out by the ear!"],
	},
	"aisle_wash": {
		&"moist": ["I'm gettin' the deluxe! Wax and EVERYTHING!"],
		&"lapper": ["Green light, back of the car wash! That's the door!"],
		&"affy": ["Keep your arms in, them brushes don't know you from a Buick!"],
	},
	"clinic_hill": {
		&"affy": ["Clinic's up top. I graded this hill myself. Badly."],
		&"rick": ["A funeral home right under a clinic. Somebody was honest about their odds."],
		&"moist": ["A HILL? After the RUNNIN'? There's a hill?"],
	},
	"clinic_lawn": {
		&"bunny": ["They put sick folks in TENTS. In the RAIN. Who was runnin' this?"],
		&"bd": ["The beds have straps. Not all of the straps worked."],
		&"tdog": ["Smells like a hospital cafeteria. I mean that as an insult."],
		&"lapper": ["Lot of movement in them tents. None of it's breathin'."],
	},
	"clinic_in": {
		&"rick": ["Doc! Rick, from the radio! Don't shoot, I'm wearin' white!"],
		&"affy": ["I hate clinics. Went in with a cough once, came out with a bill and a different cough."],
		&"moist": ["If there's a scale in here, nobody look at me."],
	},
	"clinic_file": {
		&"rick": ["Got his file. Thick as a phone book and half of it's complaints."],
		&"affy": ["This him? Says here, \"patient bit thermometer.\" That's him!"],
		&"tdog": ["Allergies: \"opinions.\" Yep. That's our guy."],
	},
	"clinic_power": {
		&"affy": ["LET THERE BE LIGHT, bitches!"],
		&"lapper": ["Well, they can see us from the moon now."],
		&"bunny": ["Every dead thing in town just looked up. Move."],
	},
	"clinic_both": {
		&"rick": ["That's both. Back to the lab. Doc better be quick."],
		&"bunny": ["Doc's got what Doc wanted. Let's go hear the bad news."],
		&"moist": ["Can we go back to the nice doctor now? The MEAN one? Whatever!"],
	},
	"clinic_doc": {
		&"moist": ["A cow vet. He's gonna be so mad."],
		&"bunny": ["Keep the doc breathin'. I don't care what it costs."],
		&"bd": ["Slow is good. I'm slow."],
	},
	"clinic_truck": {
		&"affy": ["There she is! Jump! Aim for the roof and keep your knees soft!"],
		&"moist": ["I ain't jumpin'! I AIN'T JUM- okay, I'm jumpin'!"],
		&"rick": ["That's our ride. Everybody off my roof."],
		&"tdog": ["Watch the PAINT when you land!"],
	},
}


## [who says it, the line]; empty when nobody here has anything to say about it.
static func find(key: String, about: int, people: Dictionary, _map: StringName) -> Array:
	var all: Dictionary = SAY.get(key, {})
	var can := []
	for pid: int in people:
		var p: Survivor = people[pid]
		if pid == about and key not in ["reload", "friendly", "scrap", "kill"] or key in ["reload", "friendly", "scrap"] and pid != about or not p.in_play() or not all.has(p.who):
			continue
		can.append(pid)
	if can.is_empty():
		return []
	var pid: int = can[randi() % can.size()]
	var lines: Array = all[people[pid].who]
	var text: String = lines[randi() % lines.size()]
	if text.contains("{n}"):
		if not people.has(about):
			return []
		text = text.replace("{n}", Data.CAST[people[about].who].name)
	return [people[pid].who, text]
