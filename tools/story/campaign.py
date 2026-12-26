#!/usr/bin/env python3
"""The campaign in one place: every step, every page and everything the blank one says. Writes
resources/story/chapters/*.tres, resources/story/notes/*.tres and resources/story/radio.tres."""
import glob, os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "resources", "story")
READ, TAKE, HOLD, LEAVE, MAKE, QUIET, GATE, REST, CHOICE, LOOK, BUILD = range(11)


def esc(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


def value(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, str):
        return v if v.startswith(("&", "Color(")) else '"%s"' % esc(v)
    if isinstance(v, dict):
        return "{%s}" % ", ".join('&"%s": %s' % (k, value(x)) for k, x in v.items())
    if isinstance(v, list):
        kind = "StringName" if v and v[0].startswith("&") else "String"
        return "Array[%s]([%s])" % (kind, ", ".join(value(x) for x in v))
    raise TypeError(v)


def write(path, script, kind, fields, note=None):
    out = ['[gd_resource type="Resource" script_class="%s" format=3]' % kind, "", '[ext_resource type="Script" path="res://scripts/resources/%s.gd" id="1"]' % script]
    if note:
        out.append('[ext_resource type="Resource" path="res://resources/story/notes/%s.tres" id="2"]' % note)
    out += ["", "[resource]", 'script = ExtResource("1")']
    if note:
        out.append('note = ExtResource("2")')
    out += ["%s = %s" % (k, value(v)) for k, v in fields.items()]
    open(os.path.join(ROOT, path), "w", encoding="utf-8").write("\n".join(out) + "\n")


CHAPTERS = [
    # ------------------------------------------------ Main Street
    dict(id="wake", title="Day one", kind=LOOK, place="story_street", hint="Stay out of sight and look around. Crouch behind something", seconds=26.0, answer=True, xp=20,
         summary="You were standing on Main Street, and none of you remember how you got there. There is a wall around the town that wasn't there yesterday."),
    dict(id="crate", title="No plane", kind=TAKE, place="story_crate", label="THE CRATE", hint="A crate came down by the gas station. Sneak over and open it", prompt="Take what's in it", note="day_one",
         sleepers=3, answer=True, xp=80, reward={"water": 2, "shiv": 1, "bandage": 1},
         summary="A crate fell into the gas station lot. No plane, no sound until it hit. Two bottles of water, a knife, a bandage. Not enough for anybody."),
    dict(id="store", title="Find a roof", kind=TAKE, place="story_barricade", label="HARDWARE STORE", hint="Go to the hardware store and drag a shelf in front of the door", prompt="Drag the shelf in front of the door  ·  loud", loud=34.0,
         done_calls=[], xp=60, summary="The hardware store. The door doesn't lock, so you made it."),
    dict(id="tally", title="Somebody lived here", kind=TAKE, place="story_tally", label="THE BACK WALL", hint="Read the names on the back wall of the hardware store", prompt="Read the names", answer=True, xp=80,
         reward={"tape": 1, "scrap": 2}, summary="Tally marks, and every one of your names, each in your own handwriting. Nobody remembers writing it."),
    dict(id="edge", title="Four o'clock", kind=MAKE, items=["&spear", "&club"], hint="Break up furniture for wood, then craft a spear or a club (Tab)", answer=True, xp=100,
         summary="A broom handle, a busted saw blade and some tape. The phone still says 4:00 PM. The shadows haven't moved."),
    dict(id="drop", title="The one on the roof", kind=CHOICE, place="story_drop", label="THE CRATE", hint="A crate came through the roof of the store. Open it, or leave it alone",
         prompt="Pry it open  ·  loud", prompt_2="Leave it alone. Stay quiet", loud=75.0, calls=["Don't open that one."], when='&"drop"', alt_done=["They didn't make it. You will."], done_calls=["Good. You're learning."],
         alt_reward={"canned_food": 1, "bandage": 2, "water": 1, "bat": 1, "alcohol": 1}, xp=140, answer=True,
         summary="A crate came through the roof, and something that calls itself nothing at all told you not to open it.",),
    dict(id="taco", title="Find Big Moist", kind=TAKE, place="story_freezer", label="BIG MOIST'S TACOS", hint="Get to the freezer in the taco shop. Kyle is chained to it: kill him from behind, or lure him to the end of his chain", prompt="Open the freezer", answer=True, xp=160,
         reward={"canned_food": 1}, summary="The grill was on with nothing on it. Kyle was chained to the freezer by the neck. Somebody wanted you to deal with Kyle."),
    dict(id="save", title="Day 47", kind=TAKE, place="story_freezer", label="A CONSOLE", hint="Load the save file on the console in the freezer", prompt="Load save", note="save_47", answer=True, xp=180,
         done_calls=["If you're reading this, don't trust the blank one."], caller="Big Moist",
         summary="Moist's console, running off a car battery. One save file. He has worked out what it takes to get over the wall: six things, and a tower to put them on."),
    dict(id="gate_1", title="East", kind=GATE, place="gate:0", label="THE EAST GATE", hint="Open the east gate. The crank is loud, so clear the street first", prompt="Crank the gate open  ·  loud", opens=2, xp=120,
         calls=["He always did talk too much.", "Go to the airfield."], summary="The town is cut up with sheet metal, like somebody wanted you to go through it in order."),
    # ------------------------------------------------ The Airfield
    dict(id="strip", title="Where the old ones fell", kind=TAKE, place="story_strip", label="THE AIRFIELD", hint="Search the old crates on the airfield for a ladder", prompt="Take the ladder", note="strip", part="A ladder",
         sleepers=5, answer=True, xp=180, reward={"scrap": 3}, summary="The first of six: a boarding ladder. It has been cut down, extended and cut down again."),
    dict(id="up_1", title="Higher than last time", kind=BUILD, place="tower_site", label="THE TOWER", hint="Bring wood and scrap to the tower at the east end of Main Street", prompt="Put in what you have", needs={"wood": 6, "scrap": 2}, stage=2, seconds=28.0, answer=True, xp=220,
         hold_hint="Hammering. They can hear it. Stay close", left_hint="Nobody is hammering. Go back",
         calls=["There's a slab at the foot of it. You always build it in the same place."], hold_calls=["Everybody can hear that.", "Everybody."], done_calls=["Twelve metres.", "It's a big wall."],
         summary="The first stage of the tower: a boat ladder, six planks and whatever was lying about. It reaches an eighth of the way."),
    dict(id="power", title="Turn the lights on", kind=HOLD, place="story_power", label="SUBSTATION", hint="Throw the breakers at the substation, then stay close until it holds", prompt="Throw the breakers  ·  loud", seconds=60.0,
         hold_hint="Stay close until it holds", left_hint="Go back, it's dropping out",
         calls=["Turn the lights on. You'll want to see this."], hold_calls=["They can hear it hum from the church.", "You're doing very well.", "Rick was better at this part. Last time."],
         done_calls=["There.", "Now they can see you too."], xp=240, reward={"nails": 8}, summary="You turned the lights on because a voice with no face asked you to. It is still four in the afternoon. Nobody needed lights."),
    dict(id="gate_2", title="South", kind=GATE, place="gate:1", label="THE SOUTH GATE", hint="Open the south gate", prompt="Crank the gate open  ·  loud", opens=3, xp=120,
         calls=["There's nothing in the south.", "Don't go south."], summary="It said there was nothing in the south."),
    # ------------------------------------------------ South Side
    dict(id="clinic", title="All of them at once", kind=TAKE, place="story_clinic", label="THE CLINIC", hint="Search the clinic for medicine", prompt="Take the medicine", note="clinic", sleepers=4, answer=True, xp=170,
         calls=["The clinic has medicine.", "That one is true. I try to tell you one true thing a day."], reward={"antibiotics": 1, "bandage": 1},
         summary="Forty-six patient files. All of them yours."),
    dict(id="fuses", title="The night desk", kind=TAKE, place="story_dispatch", label="FIRE STATION", hint="Get the rope from the fire station", prompt="Take the rope", note="dispatch", sleepers=3, part="Sixty metres of rope", xp=170,
         summary="Every emergency call of that day came in at the same minute."),
    dict(id="up_2", title="Over the rooftops", kind=BUILD, place="tower_site", label="THE TOWER", hint="Bring wood and scrap to the tower. The rope goes up with it", prompt="Put in what you have", needs={"wood": 10, "scrap": 4}, stage=5, seconds=34.0, xp=240,
         hold_hint="Hammering. They can hear it. Stay close", left_hint="Nobody is hammering. Go back",
         hold_calls=["You could see the whole town from there.", "I wouldn't."], done_calls=["Thirty metres. That's where Gob fell."],
         summary="Thirty metres. From up there you can see all of the town, and that there is no way around."),
    dict(id="gate_3", title="West, along the wall", kind=GATE, place="gate:2", label="GATE TO THE FARMS", hint="Open the gate to the farms", prompt="Crank the gate open  ·  loud", opens=4, xp=130,
         calls=["You're going in circles.", "I like it when you go in circles."], summary="All the way around, with the wall on your left."),
    # ------------------------------------------------ The Farms
    dict(id="yard", title="They're friendly", kind=QUIET, place="story_barn", label="THE BARN", hint="Kill two of the dead by the barn from behind, without a sound", count=2, sleepers=4, part="Block and tackle", xp=180,
         calls=["There are people in the barn.", "They're friendly."], done_calls=["Were."], reward={"rope": 1}, summary="It said there were people in the barn, and that they were friendly. There was a block and tackle under the roof."),
    dict(id="school", title="Go to the school", kind=TAKE, place="story_school", label="THE SCHOOL", hint="Go to the school and look around", prompt="Take the sign-in sheet", note="school", sleepers=4, answer=True, xp=180,
         calls=["Go to the school."], reward={"tape": 1, "herbs": 2}, summary="A town meeting in the school hall. The same people signed in every day, and every day there was one less."),
    dict(id="gate_4", title="North by the road", kind=GATE, place="gate:3", label="GATE TO THE MOTEL", hint="Open the gate to the motel", prompt="Crank the gate open  ·  loud", opens=5, xp=130,
         calls=["Somebody checked in at the motel.", "Room four. They're expecting you."], summary="Somebody was expecting you at the motel."),
    # ------------------------------------------------ Motel and Swamp
    dict(id="motel", title="Room four", kind=TAKE, place="story_motel", label="THE MOTEL", hint="Search room four of the motel", prompt="Take the cable", note="motel", sleepers=4, part="Steel cable", xp=190, reward={"cloth": 2},
         summary="Room four was bricked up from the inside. Whoever did it wasn't in there."),
    dict(id="rest", title="I'll keep count", kind=REST, place="story_shelter_5", label="SHELTER", hint="Sleep in the shelter by the west gate", xp=120,
         calls=["You're tired. Lie down.", "I'll keep count."], done_calls=["One more."], summary="You slept. It was four o'clock when you lay down, and four o'clock when you got up."),
    dict(id="police", title="Look what I did with it", kind=TAKE, place="story_police", label="POLICE STATION", hint="Go back to Main Street and search the police station", prompt="Take what's left", note="police", sleepers=5, answer=True, xp=200,
         calls=["The west gate is open. Go home.", "Look what I did with the place."], reward={"pistol_ammo": 6, "pistol_parts": 1}, summary="Main Street, again. There are more walls in it than there were."),
    dict(id="pharmacy", title="In your own hand", kind=TAKE, place="story_pharmacy", label="PHARMACY", hint="Search the pharmacy for antibiotics", prompt="Take the last box", note="pharmacy", sleepers=4, xp=180, reward={"antibiotics": 2},
         summary="A prescription, made out to you, picked up forty-six times."),
    dict(id="tell", title="What the shelf wants", kind=CHOICE, place="blank_shelf", label="THE SHELF", hint="The shelf in the hardware store wants Moist's memory card. Leave it there, or keep it", prompt="Put Moist's card on the shelf", prompt_2="Keep it",
         calls=["Bring me something that isn't yours.", "The card. Leave it on the shelf. He won't need it."], when='&"tell"', alt_done=["Thank you.", "Look under the shelf. You've earned it."], done_calls=["Then carry him.", "It's heavier than it looks."],
         alt_reward={"pistol_ammo": 12, "powder": 2, "canned_food": 2}, answer=True, xp=160, summary="It asked for the only thing you have of his."),
    dict(id="up_3", title="Halfway", kind=BUILD, place="tower_site", label="THE TOWER", hint="Bring wood, scrap and nails to the tower", prompt="Put in what you have", needs={"wood": 14, "scrap": 6, "nails": 8}, stage=9, seconds=42.0, answer=True, xp=280,
         hold_hint="Hammering. They can hear it. Stay close", left_hint="Nobody is hammering. Go back",
         calls=["Fifty-four metres. That's as far as Zamlz got."], hold_calls=["He sat down up there and wouldn't come back down.", "I had to go and get him.", "Look at me when I'm talking to you."], done_calls=["More than half.", "I didn't think you'd get to more than half."],
         summary="More than half. The dead come up the stairs behind you now, slowly, one hand on the rail."),
    dict(id="gate_5", title="Elm Street", kind=GATE, place="gate:4", label="GATE TO ELM STREET", hint="Open the gate to Elm Street", prompt="Crank the gate open  ·  loud", opens=6, xp=130,
         calls=["One of these houses is yours.", "I won't say which."], summary="One of the houses on Elm Street is supposed to be yours."),
    # ------------------------------------------------ Elm Street
    dict(id="home", title="Laid for you", kind=TAKE, place="story_home", label="THE LAST HOUSE", hint="Go into the last house on Elm Street", prompt="Sit down for a second", note="home", sleepers=3, answer=True, xp=220, reward={"alcohol": 1, "canned_food": 1},
         summary="The table was laid. The food was warm. It was the first warm thing in this town, and nobody touched it."),
    dict(id="gate_6", title="The fort", kind=GATE, place="gate:5", label="GATE TO FORT MAYBE", hint="Open the gate to the fort", prompt="Crank the gate open  ·  loud", opens=7, xp=140,
         calls=["They had guns, and walls, and a plan.", "You'll like them. They're very quiet."], summary="The people in the fort had guns, walls and a plan."),
    # ------------------------------------------------ Fort Maybe
    dict(id="fort", title="They had a plan", kind=TAKE, place="story_fort", label="THE ARMOURY", hint="Find the winch in the armoury of the fort", prompt="Take the winch", note="fort", sleepers=6, part="A winch and its motor", answer=True, xp=230, reward={"shells": 4},
         done_calls=["That was the last crate, by the way.", "I'm all out."], summary="They had a winch and nothing to lift. And the crates have stopped."),
    dict(id="gate_7", title="North", kind=GATE, place="gate:6", label="GATE TO THE NORTH RIDGE", hint="Open the gate to the ridge", prompt="Crank the gate open  ·  loud", opens=8, xp=140,
         calls=["Nobody gets this far.", "Almost nobody."], summary="Almost nobody gets this far."),
    # ------------------------------------------------ The North Ridge
    dict(id="mill", title="The foreman", kind=TAKE, place="story_mill", label="THE SAWMILL", hint="Get the platform out of the sawmill. Boone, the foreman, walks his rounds there", prompt="Take the platform", note="mill", sleepers=4, guard=True, part="A platform", xp=260, reward={"rope": 2, "heavy_ammo": 3},
         calls=["Boone poured the wall.", "Ask him."], summary="Boone's crew poured the wall. In one night, with their own hands, and none of them knew why. He still makes his rounds."),
    dict(id="gate_8", title="The last gate", kind=GATE, place="gate:7", label="GATE TO THE RAILWAY", hint="Open the last gate", prompt="Crank the gate open  ·  loud", opens=9, xp=150,
         calls=["There's nothing on the other side.", "Put it all down and come and sit with me."], summary="It asked you to put it all down."),
    # ------------------------------------------------ The Railway
    dict(id="ladders", title="Forty-six ladders", kind=TAKE, place="story_ladders", label="THE LADDERS", hint="Look at the ladders others have left at the wall", prompt="Look closer", note="ladders", sleepers=5, answer=True, xp=240,
         summary="Forty-six ladders at the foot of the wall. Every one of them too short, in a different way."),
    dict(id="up_4", title="Nobody got this far", kind=BUILD, place="tower_site", label="THE TOWER", hint="Bring wood, scrap and nails to the tower. The back way through the last gate is open", prompt="Put in what you have", needs={"wood": 16, "scrap": 8, "nails": 12}, stage=13, seconds=50.0, xp=320,
         hold_hint="Hammering. They can hear it. Stay close", left_hint="Nobody is hammering. Go back",
         calls=["Forty-six ladders. And you go and build a house."], hold_calls=["Stop.", "I'll give you the day back. I can do that. I can make it five o'clock.", "Would you like it to be five o'clock?"], done_calls=["Seventy-eight metres.", "I don't remember this part."],
         summary="Seventy-eight metres. It doesn't remember this part."),
    dict(id="climb", title="A way over", kind=HOLD, place="tower_site", label="THE TOWER", stage=16, hint="Start the winch at the tower and keep the dead off until it is done", prompt="Start the winch  ·  very loud", seconds=85.0, hold_hint="Stay close. Keep them off it", left_hint="Go back, the winch is slipping",
         hold_calls=["You're early.", "No. Nobody is early.", "I counted forty-six of you. I was kind to every one.", "You won't like it up there.", "Please."], done_calls=["Good luck."], xp=400,
         summary="A ladder, rope, block and tackle, cable, a winch, and something to stand on."),
    dict(id="out", title="Over", kind=LEAVE, place="story_top", label="THE TOP", hint="Climb the tower to the top of the wall, and look over the edge", prompt="Look over the edge", xp=500, summary="Up.",
         hold_calls=["Don't look down. There's nothing down there you haven't seen.", "Stop there. That's a good place to stop.", "Everybody who ever loved you is down there.", "Every time. You do this every time.", "Please don't look."]),
]

PAPER_OLD = "Color(0.74, 0.69, 0.58, 1)"
CARDBOARD = "Color(0.6, 0.47, 0.33, 1)"
SCREEN = "Color(0.55, 0.68, 0.6, 1)"

NOTES_STORY = [
    dict(id="day_one", title="Taped inside the lid", place="In the first crate", story=True, paper=CARDBOARD,
         text="Day one. Good luck.\n\n(The word \"one\" is crossed out. Somebody wrote \"forty-seven\" over it, in different ink.)"),
    dict(id="save_47", title="Save file: DAY 47", place="On Big Moist's console, in the freezer", story=True, paper=SCREEN,
         text="If you're reading this, don't trust the blank one.\n\nIt's not always lying. That's the bad part. It's right just often enough.\n\nThe wall is ninety-six metres. Lapper measured it with a brick and a stopwatch. There's no gate in it. You can't dig, we tried. You have to build up.\n\nThere's a slab at the foot of it, where Main Street ends, past the east gate. Build the tower there. Wood, scrap, nails, doors, anything. And for the top you need:\n\na ladder\nrope\na block and tackle\nsteel cable\na winch\nsomething to stand on\n\nIt's all still out there where the old crates came down. It lets you have one at a time.\n\nI always die around here. If I'm not around: I went up."),
    dict(id="strip", title="On a crate lid", place="At the airfield", story=True, paper=CARDBOARD,
         text="We sat out here for three days and watched the sky with binoculars.\n\nThere is no plane. There is nothing. There's sky, and then there's a crate in it, already falling, and it doesn't make a sound until it does.\n\nJuicy says it comes from the wall. From the top of it. I say don't be stupid.\n\nJuicy says, then how come they only ever land on the inside?\n\nGob"),
    dict(id="clinic", title="Patient file, one of forty-six", place="At the clinic", story=True, paper=PAPER_OLD,
         text="Patient: see other files.\nTime of admission: 4:00 PM.\nComplaint: bite, left hand.\nPatient states this has not happened before.\n\nTime of death: 4:00 PM.\n\nNote for whoever has the next shift: don't tell them. We told them the first time and it didn't help. They like it better if you act surprised."),
    dict(id="dispatch", title="Call log", place="At the fire station", story=True, paper=PAPER_OLD,
         text="4:00 PM  Caller reports a wall at the end of her street.\n4:00 PM  Caller reports a wall.\n4:00 PM  Caller asks who ordered the concrete.\n4:00 PM  Caller asks what time it is.\n4:00 PM  Caller asks what time it is.\n4:00 PM  Caller says there's a man at the window with no face, and he's being very polite.\n4:00 PM  Caller asks for me by name. I don't know the voice. It says I'm doing a good job.\n4:00 PM  I'm going home now. I've been here for three weeks."),
    dict(id="school", title="Sign-in sheet", place="In the school hall", story=True, paper=PAPER_OLD,
         text="TOWN MEETING. EVERYBODY PLEASE SIGN.\n\nRick, TDOG, Affy, Big Bunny Bar, This Old Man, BD, Lapper, Zamlz, Juicy, Gob, Big Moist\n\nRick, TDOG, Affy, Big Bunny Bar, This Old Man, BD, Lapper, Zamlz, Juicy, Gob\n\nRick, TDOG, Affy, Big Bunny Bar, This Old Man, BD, Lapper, Zamlz, Juicy\n\n(It goes on like that down the page. The last line is only one name, and it's yours. Below it, in no handwriting at all:)\n\nThank you for coming."),
    dict(id="motel", group="story_motel", title="On the wall of room four", place="At the motel", story=True, paper=PAPER_OLD,
         text="Day 12. It took the back door. Just bricks, like there never was one.\nDay 13. It took the bathroom.\nDay 14. I slept in front of the last door with my hand on it. I didn't close my eyes. I'm sure I didn't close my eyes.\n\nDay 15. There was somebody in the wall. I heard him scratch. I took a hammer to it and he fell out and thanked me, and then he got hungry.\n\nI've had an idea. If I do the bricks myself, there's nothing left for it to take.\n\nZamlz"),
    dict(id="police", title="Statement", place="At the police station", story=True, paper=PAPER_OLD,
         text="Q: Who are you working for?\nA: Nobody.\nQ: Who told you to put the walls up?\nA: Nobody.\nQ: You're telling me you laid four hundred bricks in one night and nobody told you to.\nA: Yes. Nobody told me. He was standing right behind me.\nQ: Describe him.\nA: I just did."),
    dict(id="pharmacy", title="Prescription", place="At the pharmacy", story=True, paper=PAPER_OLD,
         text="For: you.\nTake one when bitten.\n\nPicked up. Picked up. Picked up. Picked up. Picked up. Picked up.\n(It goes on over the back. Forty-six times, and every signature is yours, and every one is a little shakier.)"),
    dict(id="home", title="Under the plate", place="In the last house on Elm Street", story=True, paper=PAPER_OLD,
         text="Welcome home.\n\nI wasn't sure what you like, so I made what you made the last time.\n\nYou don't have to go up there. You always go up there. There's a bed here, and the door locks, and I'd make sure that nothing ever knocks. All you have to do is stop counting.\n\nEat something. You look awful.\n\n(It isn't signed. Where the name should be, the paper is perfectly smooth.)"),
    dict(id="fort", title="The plan", place="In the armoury of Fort Maybe", story=True, paper=PAPER_OLD,
         text="1. Guns. Done.\n2. Walls. Done.\n3. Food for a year. Done.\n4. Nobody in, nobody out. Done.\n\n5. On Marked Day we found out what the walls are for. It said two words to us, all of us, at the same time. They know. And every one of them in town turned around and looked at the fort.\n\nThey can't climb. They don't have to. There were so many that the last ones walked in over the first ones.\n\n6. Somebody should have thought of a door on the other side."),
    dict(id="mill", title="Work order", place="At the sawmill", story=True, paper=PAPER_OLD,
         text="Forms for a pour. Sixteen hundred metres long, ninety-six high, five thick. Start: 4:00 PM. Done by: 4:00 PM.\n\nI asked who's paying. He said, you are.\nI asked which side the scaffold goes. He said, the inside, Boone. You'll be needing it.\n\nTook every man I've got, all night, and I don't remember a minute of it. My hands do. They were bleeding when I came to, and the lunch bell was going.\n\nIt's good work. God help me, it's the best work I ever did.\n\nBoone"),
    dict(id="ladders", title="Carved into the rungs", place="By the ladders", story=True, paper=CARDBOARD,
         text="One each, on the top rung of every ladder:\n\nTOO SHORT\nTOO LOUD\nWENT ALONE\nFORGOT THE ROPE\nLOOKED DOWN\nWE WAITED FOR MOIST\nWE DIDN'T WAIT FOR MOIST\nLISTENED TO IT\nDIDN'T LISTEN TO IT\n\nThe last one is new. The wood is still white where the knife went in. It's your handwriting.\n\nDON'T STOP AT THE TOP"),
]

NOTES_LOOSE = [
    dict(id="shelter_1", title="House rules", place="In a shelter on Main Street", story=True, paper=PAPER_OLD,
         text="1. Shut the door.\n2. Boil the water. Boil it twice.\n3. If you can see one, there are three.\n4. Behind them, low, and with your hand over the mouth.\n5. If the face pops up, thank it and do nothing.\n6. If it says THEY KNOW, stop reading and run.\n\nGob"),
    dict(id="shelter_2", title="Whose turn is it", place="In a shelter at the airfield", story=True, paper=PAPER_OLD,
         text="Water: Juicy\nWatch: Zamlz\nWater: Juicy\nWatch: Zamlz\nWater: Juicy, AGAIN, how come it's always Juicy\nWatch: Zamlz went to look at something by the wall\nWater: Juicy\nWatch: Juicy"),
    dict(id="shelter_3", title="What it asked for", place="In a shelter on the south side", story=True, paper=PAPER_OLD,
         text="Three cans. A bandage. Two bottles of water. Something with a blade.\n\nWe paid, and paid, and it was fine, it was really fine. Then it asked for Lapper's glasses, and he put them on the shelf before anybody could say a word, and he said, it's all right. I've read this one."),
    dict(id="shelter_4", title="An experiment", place="In a shelter by the farms", story=True, paper=PAPER_OLD,
         text="I put a stick in the ground and scratched a line where the shadow ends. Then I sat there. I've got patience, I've raised two dogs.\n\nI slept. I ate. I slept again. My beard's grown half an inch.\n\nThe shadow's on the line.\n\nT.O.M."),
    dict(id="shelter_5", title="On the back of a menu", place="In a shelter by the motel", story=True, paper=PAPER_OLD,
         text="My good knife was in my boot when I shut my eyes and the door was locked. This morning it was in a dead man's back pocket, outside, on the road, walking away from me.\n\nI want to know how it got out there. No. I don't. I want my knife.\n\nTDOG"),
    dict(id="shelter_6", title="Cardboard", place="In a shelter on Elm Street", story=True, paper=CARDBOARD,
         text="IT ASKED ME WHY I DON'T TALK\n\nI WROTE: WHY DON'T YOU HAVE A FACE\n\nIT LAUGHED\n\nIT WAS A NICE LAUGH\n\nTHAT WAS THE WORST PART"),
    dict(id="shelter_7", title="Inventory", place="In a shelter by the fort", story=True, paper=PAPER_OLD,
         text="Four of us. Nine cans. One pistol, two in it.\n\nThree of us. Eleven cans.\n\nI know how that looks, sugar. That isn't what happened. He gave me his share and walked out so the rest would last. He even shut the door behind him, nice and quiet, so it wouldn't draw them.\n\nBunny"),
    dict(id="shelter_8", title="Ticket #46", place="In a shelter on the ridge", story=True, paper=PAPER_OLD,
         text="Issue: Day repeats.\nSteps to reproduce: Die.\nExpected: Nothing.\nActual: Main Street, 4:00 PM, empty pockets.\n\nWorkaround: Leave notes. It never cleans up the notes. Either it can't, or it likes reading them.\n\nStatus: Open.\nAssigned to: Lapper"),
    dict(id="shelter_9", title="The last one before the wall", place="In a shelter by the railway", story=True, paper=PAPER_OLD,
         text="Heard a dog last night. Not one of ours. Other side.\n\nIt barked for an hour, the way a dog does when somebody finally comes home.\n\nI'm going up tomorrow. If you find my hat, I want you to have it.\n\nRick"),
    dict(id="shelter_10", title="Before you start", place="In the other shelter on Main Street", story=True, paper=PAPER_OLD,
         text="You're going to find your name on a wall in the hardware store. Don't let it get to you. Everybody cries the first time, and it's always the first time.\n\nThere's a can behind the stove. I left it for whoever's next. I guess that's me.\n\n(There is no can.)"),
    dict(id="tape_1", group="note_tape_1", title="Juicy, to nobody", place="At the lodge", paper=PAPER_OLD,
         text="I HAD a lighter. I had a lighter, and gum, and forty dollars, and a girlfriend in another town who's going to be so mad. Every day I wake up and check my pockets, and every day it's like getting robbed.\n\nZamlz says at least you've got your health.\n\nI'm going to kill Zamlz."),
    dict(id="tape_2", group="note_tape_2", title="Zamlz, on a motel pad", place="At the motel", paper=PAPER_OLD,
         text="Things I've seen bricked up so far:\na door\nanother door\nthe alley by the grocery\na bus\na bathtub, just the bathtub\n\nI used to lay brick. Two summers. I went and looked at the joints today. It's my work. I always leave the third course a little proud."),
    dict(id="tape_4", group="note_tape_4", title="Gob, on a hymn sheet", place="In the chapel", paper=PAPER_OLD,
         text="Somebody is watching us. Not the dead, they only look when you make them.\n\nI tested it. I sat in here on my own and thought a number. I didn't say it. I didn't write it down.\n\nNow I've written it down, haven't I. Hello."),
    dict(id="tape_5", group="note_tape_5", title="A page out of a game manual", place="Up on the highway", paper=PAPER_OLD,
         text="OK so it's a run. That's all it is. You get a map, you get garbage loot, you die, you start over, and the only thing you keep is what you know.\n\nI've got four thousand hours in games like this. You don't win by being good. You win by being bored of dying.\n\nI know where the edge of the map is. I'm going to go and stand on it.\n\nMoist"),
]

RADIO = dict(
    mornings=["Good morning. It's four o'clock.", "You talk in your sleep. I took notes.", "I moved something. You'll find out.", "Somebody died last night. It wasn't you. You're welcome.",
              "I counted you twice.", "You were smiling. I almost didn't wake you."],
    nights=["You should be tired by now.", "Go inside. I mean it. This is one of the times I mean it.", "They walk more when they think it's late. So do I.", "There's one right outside your door. Or there isn't. You decide."],
    wounded=["Don't. I just got used to you.", "It doesn't hurt for long. I've asked.", "Sit down behind something. Now."],
    bitten=["Oh.", "You've still got time. The clinic has pills. The pharmacy has pills. I'd hurry."],
    quiet=["You walk past it every time.", "There are fewer birds than yesterday. There were no birds yesterday.", "What do you think you did, to end up here?", "Behind you.", "I like your friends. I liked them last time, too.",
           "One of these cars still has somebody in it.", "The water's fine. Drink the water.", "Don't drink the water.", "You hum when you're scared. It's the same song every time.", "I used to have a face. I put it down somewhere.",
           "You're doing better than Tuesday.", "Ask me something. I might tell you."],
    noise=["Everybody heard that. I heard that, and I'm not even there.", "Run. That's not a trick."],
)

# What other people left behind
NOTES_TOWN = [
    dict(id='trailers', title='House rules', place='A trailer on the south side',
         text="1. We share.\n2. We share food.\n3. We share water.\n4. Dale does not decide who gets what.\n5. Dale is not in charge of the list.\n6. There is no list.\n7. Whoever took the list, put it back, we need to know who's left.\n\nThere are two of us. I'm the one writing this. I don't trust him either."),
    dict(id='fair', title='Guess your weight', place='The fairground',
         text="I guess people's weight for a living. I'm never more than three pounds off.\n\nOne of them came up to my counter today, stood there and waited, like they used to. I said a hundred and sixty. It stood there a bit longer. Then it went away.\n\nA hundred and forty. I'd have had to give her a bear."),
    dict(id='drive_in', title='Last picture', place='The projector at the drive-in',
         text="They stand and look at the screen, all night, all of them, as long as something moves on it. They don't bite each other and they don't come for me. They only look.\n\nI've got fuel for the projector until Thursday. I've got one film. It's a comedy.\n\nI know every line by now. I say them out loud. It feels like somebody laughs."),
    dict(id='highway', title='Lanes 1 to 4', place='Up on the highway',
         text="Tuesday: the cars stand still.\nWednesday: people turned their engines off.\nThursday: people started to talk to each other. Somebody had a guitar. It was nice.\nFriday: a woman five cars down stopped answering her husband, and he laughed and rolled down his window to ask what was wrong.\n\nFour lanes. Nobody could open their doors far enough."),
    dict(id='barn', title='Milk', place='On a bale of hay in the barn',
         text="Cows are quiet. That's what I noticed. Cows are never quiet.\n\nI've put the bell from the big one under my pillow, so I don't have to hear it out there.\n\nIf you need to sleep: the loft holds one. Pull the ladder up. Don't answer if it sounds like me."),
    dict(id='plane', title='Flight 214', place='Seat 14C',
         text="Ladies and gentlemen, if you find this: the captain didn't crash. I was in the cockpit when he said it. Somebody in row 30 had it, and then half of the back did. He said, I can land this at a city or I can not.\n\nHe asked me to go and sit with the passengers and to smile.\n\nI've never smiled so well in my life."),
    dict(id='grocery', title='Shopping list', place='The grocery store',
         text="Bread\nBatteries\nAnything\n\nThe man at the till still said have a nice day. Every shelf was empty and there was blood on the scanner, and he said have a nice day, and I said you too.\n\nI've thought about that more than about anything else."),
    dict(id='hardware', title='Closed', place='The hardware store',
         text="Sold out of nails, rope, axes, locks and boards.\n\nA man came in and asked for a single hinge. I asked what for. He said his wife was on the other side of the door, and it had come loose, and he couldn't bring himself to use nails.\n\nI gave it to him. No charge."),
    dict(id='gas', title='Pump 3', place='The gas station',
         text="Don't use the horn. Don't use the horn. Don't use the horn.\n\nMy brother locked himself out of the truck and leaned on the horn so I'd wake up. I woke up.\n\nThat's how I learned how fast they are."),
    dict(id='guns', title='Inventory', place='The gun store',
         text="Rifles: 0. Shotguns: 0. Pistols: 1, mine.\n\nEverybody bought a gun and nobody bought a holster, or listened when I told them what it does to be the loudest thing in the street.\n\nEight hundred guns sold in two days. I haven't heard a shot since Sunday."),
    dict(id='bar', title='Tabs', place='Behind the bar',
         text="I've crossed out everybody's tab. All of them. Twenty-two years.\n\nBig Joe owed me four thousand and he's standing outside right now with his hand on the glass, right where he always knocked.\n\nWe're closed, Joe."),
    dict(id='chapel', title='Sunday', place='The chapel',
         text="I told them to come here. I rang the bell so that they would find the way. I rang it for an hour.\n\nOf course they found it.\n\nThe door was locked from the outside by whoever was the last to leave, and I hope he lives with it better than I do."),
    dict(id='cell', title='Cell 2', place='Scratched into the wall',
         text="They forgot me in here. Best thing that ever happened to me. Nothing gets in.\n\nDay 9. Nothing gets in.\n\nDay 12. The deputy comes and looks at me through the bars. He's still got the keys on him. I can hear them when he moves. He doesn't know what they're for."),
    dict(id='taco', title='Kitchen', place='The taco shop',
         text="If you came for food: it's gone. I cooked everything on the first night, and I fed whoever came. A hundred and nine people. I counted plates.\n\nI've been a cook for thirty years and nobody ever thanked me like that.\n\nSome of them came back. They remember the door."),
    dict(id='cafe', title='Reserved', place='A table in the bunny bar',
         text="Table for two, seven o'clock.\n\nI came anyway. I put on the good shirt. I know, I know. But if he's walking around out there, and there's anything left in him, he'd come here.\n\nIt's half past seven. Somebody's at the door."),
    dict(id='bbq', title='Smoke', place='The barbecue',
         text="They don't come for the smell. We tested it. They come for the talking.\n\nSo we stopped talking. Four of us, eleven days, not a word. You'd think it would be hard. We got so good at it. Pete could say a whole sentence with his eyebrows.\n\nPete died in his sleep on Monday, and none of us noticed until Tuesday, because it was so quiet."),
    dict(id='sports', title='Lost and found', place='The sports store',
         text="Took: one bat, one helmet, two pairs of socks. Left: my watch. It's a good watch. I'm not a thief.\n\nIf I make it I'll come back and pay. Name's in the watch.\n\n(In another hand:) The watch is still here. So is he. He's by the canoes."),
    dict(id='freight', title='Do not open', place='The warehouse',
         text="CONTAINER 7. RELIEF GOODS, MEDICAL. TO BE HANDED OUT ON DAY ONE.\n\nHeld for a signature.\nHeld for a signature.\nHeld for a signature.\n\nDay 11: signature no longer needed. Contents: expired."),
    dict(id='lodge', title='Guest book', place='The hunting lodge',
         text="Lovely stay, the beds are soft.\nCaught two trout!\nWe'll be back next year.\n\nWe're back. There are nine of us. We've put the beds against the windows.\n\nThere are six of us.\n\nLovely stay."),
]

NOTES = NOTES_STORY + NOTES_LOOSE + NOTES_TOWN


if __name__ == "__main__":
    for folder in ("chapters", "notes"):
        os.makedirs(os.path.join(ROOT, folder), exist_ok=True)
        for old in glob.glob(os.path.join(ROOT, folder, "*.tres")):
            os.remove(old)
    names = {"seconds": "hold_seconds", "answer": "answers", "note": None}
    for n in NOTES:
        f = dict(n)
        f["id"] = '&"%s"' % f["id"]
        write("notes/%s.tres" % n["id"], "note_data", "NoteData", f)
    for c in CHAPTERS:
        f = {names.get(k, k): v for k, v in c.items() if names.get(k, k)}
        f["id"] = '&"%s"' % c["id"]
        if "items" in f:
            f["items"] = ['&"%s"' % i[1:] for i in f["items"]]
        write("chapters/%s.tres" % c["id"], "chapter_data", "ChapterData", {k: v for k, v in f.items() if v != []}, c.get("note"))
    write("radio.tres", "radio_data", "RadioData", RADIO)
    print("%d steps, %d pages" % (len(CHAPTERS), len(NOTES)))
    print("ORDER:", ", ".join('"%s"' % c["id"] for c in CHAPTERS))
    print("NOTES:", ", ".join('"%s"' % n["id"] for n in NOTES))
