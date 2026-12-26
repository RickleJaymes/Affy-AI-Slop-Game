#!/usr/bin/env python3
"""The campaign in one place: every step, every page and everything Nora and Walt say. Writes
resources/story/chapters/*.tres, resources/story/notes/*.tres and resources/story/radio.tres.
Afterwards: tools/art/radio.py (Nora on the radio) and tools/art/lines.py (Walt's tapes) speak it."""
import glob, os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "resources", "story")
READ, TAKE, HOLD, LEAVE, MAKE, QUIET, GATE, REST, CHOICE, FAREWELL = range(10)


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
    dict(id="wake", title="Still breathing", kind=READ, place="story_shelter_1", label="A LETTER", note="shelter_1",
         hint="Read what she left on the table", xp=60,
         calls=["If you can hear this, you woke up. Good. I wasn't sure about you.", "I'm Nora. I'm a night nurse. I found you in a ditch by the school bus and I dragged you as far as I could.", "Your bag was empty. I left you a bandage. It's what I had. Read the paper on the table, and keep your voice down."],
         done_calls=["I'm one wall ahead of you. My husband drives the train. He promised he'd hold it for me, and Walt has never once been late.", "If you can walk, come after me. There's room for more than two."],
         summary="Somebody dragged you out of a ditch. She is on her way to a train."),
    dict(id="edge", title="Something with a point", kind=MAKE, items=["&shiv", "&spear", "&club"],
         hint="Break up wood and scrap, make a shiv, a spear or a club", xp=80,
         calls=["You have nothing in your hands. I noticed. Take something apart. A chair, a pallet, a dead branch.", "Hold on to it and work slowly, and nobody hears you. Smash it, and they all do."],
         done_calls=["Good. It'll break on you sooner than you think. Everything does. Make two."],
         summary="You made something sharp. It won't last."),
    dict(id="yard", title="From behind", kind=QUIET, place="story_yard", label="THE BARN", count=2, sleepers=3,
         hint="Kill two of them quietly, from behind", xp=140, reward={"cloth": 2},
         calls=["There are some of them asleep by the barn, west of the lane. They sleep standing up. It's the worst thing about them.", "Crouch. Come from behind. One hand over the mouth. I was a nurse for nineteen years and now I'm telling you this."],
         done_calls=["You did it. Did you look at the face? Don't. I always look at the face."],
         summary="You learned how to do it without a sound."),
    dict(id="school", title="Roll call", kind=TAKE, place="story_school", label="THE SCHOOL", note="school", prompt="Take the gate handle", sleepers=4,
         hint="Find the gate handle in the school", xp=160, reward={"tape": 1},
         calls=["The State Guard cut the town in nine pieces with those walls. Then they went home. Every gate turns with the same iron handle.", "The janitor at the school kept one. He's still there. They all are. The evening class never got out."],
         done_calls=["You've got it? Then you saw the board. I couldn't wipe it off either."],
         summary="Twenty-six adults came to an evening class. You have the handle."),
    dict(id="gate_1", title="The first wall", kind=GATE, place="gate:0", label="GATE TO SECTOR 2", opens=2, prompt="Turn the gate handle",
         hint="Turn the handle at the gate. It is loud", xp=120,
         calls=["The first gate is on the ring road, east of the school. It screams when it opens. Have somewhere to go before you turn it."],
         done_calls=["I heard that from here. So did they. Get behind the steel door, right inside. I left it unlocked for you."],
         summary="One wall down. Eight sectors to go."),
    dict(id="clinic", title="Nineteen years of nights", kind=TAKE, place="story_clinic", label="THE CLINIC", note="clinic", prompt="Take her medical bag", sleepers=4,
         hint="Search the clinic where Nora worked", xp=170, reward={"antibiotics": 1, "bandage": 1}, answer=True,
         calls=["My clinic is south of the ring road. There's a bag behind the desk. I couldn't go back in for it.", "You'll see why. I knew everybody on that ward. I still do."],
         done_calls=["You read the chart, didn't you. All right. It's my left hand. Four days now.", "I'm telling you, because you'd want to know. I have a system. I say the names of the streets every morning, in order. The day I miss one, I'll stop talking to you."],
         summary="It was on her chart: Nora has been bitten."),
    dict(id="fuses", title="The night desk", kind=TAKE, place="story_dispatch", label="FIRE STATION", note="dispatch", prompt="Take the main fuse", sleepers=3, part="Main fuse",
         hint="Get the main fuse out of the fire station", xp=170,
         calls=["Walt called me on the last night the phones worked. The engine's stripped. People took parts of it for their generators. It needs six things.", "He read them to me like a shopping list. The main fuse went to the fire station. That's one."],
         done_calls=["That's one. Five to go. Keep it dry. Walt would say keep it dry twice."],
         summary="The first of six parts that the engine needs."),
    dict(id="gate_2", title="The second wall", kind=GATE, place="gate:1", label="GATE TO SECTOR 3", opens=3, prompt="Turn the gate handle",
         hint="Open the gate at the end of the runway", xp=120,
         calls=["The next gate is at the end of the runway, past the hangar. There's no cover out there. Go at night if you can. Or go very, very slowly."],
         done_calls=["The Guard flew people out from there. The first plane was full, so they said there'd be a second one."],
         summary="Out onto the airfield."),
    dict(id="strip", title="There was no second plane", kind=TAKE, place="story_strip", label="THE AIRFIELD", note="strip", prompt="Take the battery", sleepers=5, part="Starter battery",
         hint="Find a battery at the landing zone", xp=180, reward={"scrap": 3},
         calls=["They've got a radio table at the landing zone. It ran on a battery that's big enough to turn an engine over.", "Four hundred people waited there. Some of them are still in line."],
         done_calls=["Two. You're doing better than I did. I ran across. I lost a shoe and most of a hand."],
         summary="Four hundred people waited for a plane. You have the battery."),
    dict(id="power", title="The lights", kind=HOLD, place="story_power", label="SUBSTATION", prompt="Close the breakers", seconds=60.0, opens=4,
         hint="Switch the substation on and stay with it", hold_hint="Stay close until it holds", left_hint="Go back, or it trips",
         xp=240, reward={"nails": 8},
         calls=["The gate to Main Street has a motor. No handle fits it. It needs power from the substation, up north past the fence.", "It'll hum. You'll feel it in your teeth. So will they. Stay by it until the light goes green."],
         hold_calls=["Elm, Main, Center, Mill Road. I'm fine. I'm only saying them.", "There. The lamps are coming on. Oh, that's pretty. I forgot what it looked like."],
         done_calls=["The gate to Main Street is open. I can see the street lamps from here. Walt proposed under the third one."],
         summary="Every street lamp came on, and the gate to Main Street opened."),
    dict(id="police", title="Serve and protect", kind=TAKE, place="story_police", label="POLICE STATION", note="police", prompt="Take the driver's handle", sleepers=5, part="Reverser handle",
         hint="Get what the police took off Walt", xp=200, reward={"pistol_ammo": 6},
         calls=["The police took the handle off the engine, so that nobody would drive it. It'll be with the evidence.", "Don't use Main Street. Use the alleys. I counted sixty of them there, and then I stopped counting."],
         done_calls=["Three. That's his handle. It's got tape on the grip where he burned himself. I put that tape on.", "There's a pistol down there somewhere too, isn't there? Don't fall in love with it. It's the loudest thing in the world."],
         summary="Half of the parts. The grip has tape on it that she put there."),
    dict(id="pharmacy", title="The last dose", kind=TAKE, place="story_pharmacy", label="PHARMACY", note="pharmacy", prompt="Take the small box", sleepers=4,
         hint="Look for something against the infection", xp=180, reward={"antibiotics": 2}, answer=True,
         calls=["There were antibiotics in the pharmacy safe. They don't cure it. They hold it back a while. I've had what I'm going to have.", "Go and look. Third drawer. If somebody left the box, it's yours."],
         done_calls=["Yes. I left it there. Don't make a thing of it. I did the sums.", "Two boxes would give me a week. They could give you a life. I was never good with sums, but I could do that one."],
         summary="She had the medicine in her hand, and she left it for you."),
    dict(id="gate_4", title="The west gate", kind=GATE, place="gate:3", label="GATE TO SECTOR 5", opens=5, prompt="Turn the gate handle",
         hint="Open the gate at the west end of Main Street", xp=130,
         calls=["The gate's where Main Street ends in the west. Elm, Main, Center. And the other one. With the, with the mill."],
         done_calls=["Mill Road. It's Mill Road. I had it. I was only tired."],
         summary="She forgot the name of a street."),
    dict(id="motel", title="Room four", kind=TAKE, place="story_motel", label="THE MOTEL", note="motel", prompt="Take Walt's bag", sleepers=4, part="Governor spring",
         hint="Find out what Walt left at the motel", xp=190, reward={"cloth": 2},
         calls=["Walt kept a room at the motel for when his shift ended late. He'd have left the spring there. It's a small thing. It goes in the, in the governor.", "He'd have left a note for me as well. He always leaves notes. Read it to me when you find it."],
         done_calls=["What does it say? You've gone quiet. That's all right. Tell me tomorrow.", "Four. That's four of them. Get some sleep. You sound like I feel."],
         summary="Walt went back into town for her, on the first night."),
    dict(id="rest", title="Until morning", kind=REST, place="story_shelter_5", label="SHELTER",
         hint="Sleep behind a steel door", xp=120,
         calls=["Lie down somewhere with a door. I'll stay on. I'm good at nights.", "I used to sit with people who were afraid to sleep. You don't say anything clever. You say, I'm here. And then you are."],
         done_calls=["Good morning. I'm here.", "You talk in your sleep. I won't tell you what you said."],
         summary="She stayed on the radio all night, so that somebody would be there."),
    dict(id="gate_5", title="Going home", kind=GATE, place="gate:4", label="GATE TO SECTOR 6", opens=6, prompt="Turn the gate handle",
         hint="Open the gate to Elm Street", xp=130,
         calls=["Elm Street's behind that wall. We live at the end of it, on the south side. The one with the blue door. I think it's blue.", "I went past it on my way. I don't remember what I did there. Would you look? I've got dirt under my nails, and I don't know why."],
         done_calls=["Keep off the grass, will you. He's just seeded it."],
         summary="She was home, and she doesn't remember it."),
    dict(id="home", title="Dirt under her nails", kind=TAKE, place="story_home", label="NORA'S HOUSE", note="home", prompt="Read what she wrote", sleepers=3,
         hint="Find out what happened in Nora's house", xp=220, reward={"alcohol": 1}, answer=True,
         calls=["Is it blue? The door?"],
         done_calls=["You're very quiet. Did you find the house?", "Is he there? Did he leave me something?"],
         summary="She found Walt. She buried him in the garden, and then she forgot."),
    dict(id="tell", title="What do you say to her?", kind=CHOICE, place="story_home", label="THE RADIO",
         hint="Tell Nora the truth, or let her walk on", prompt="Tell her the truth", prompt_2="Tell her that he is waiting", xp=120,
         calls=["You can say it. Whatever it is. I've told hundreds of people hundreds of things, in the night, in that corridor. I know how it sounds when somebody's looking for the words."],
         done_calls=["He's at the train. Of course he is. I knew that. Thank you for looking.", "I'll walk a bit faster, then. He hates it when the coffee's cold."],
         told_done=["Oh.", "Oh. That's what the dirt is.", "Give me a minute. Don't switch off. Just, don't switch off.", "All right. Then we get you on that train. He'd want somebody to drive it."],
         summary="You answered her."),
    dict(id="gate_6", title="The fort", kind=GATE, place="gate:5", label="GATE TO SECTOR 7", opens=7, prompt="Turn the gate handle",
         hint="Open the gate to Fort Maybe", xp=140,
         calls=["The fort's next. East end of Elm. They had walls inside of walls, and it still, it still got in. Bring something quiet."],
         told_calls=["The fort's next. I'm all right. I'm better when I'm busy. Nineteen years of being better when I'm busy."],
         done_calls=["It's very bright today. Is it bright where you are?"],
         summary="Into Fort Maybe."),
    dict(id="fort", title="They left at four", kind=TAKE, place="story_fort", label="THE ARMOURY", note="fort", prompt="Take the fuel injector", sleepers=6, part="Fuel injector",
         hint="Get the injector out of the armoury tent", xp=230, reward={"shells": 4},
         calls=["The soldiers took the, the thing that sprays. For the truck. It's in the long tent. The gun one.", "They were so young when they put the walls up. Twenty, twenty-two. One of them asked me if I had a form for it."],
         done_calls=["That's five. I wrote it on my arm so I'd know. Five. It says Walt under it. It says Walt all the way down."],
         told_done=["That's five. I wrote it on my arm so I'd know. Under it I wrote, he's in the garden. So I don't have to find out twice."],
         summary="The fifth part. The soldiers left everything, and everybody."),
    dict(id="gate_7", title="North", kind=GATE, place="gate:6", label="GATE TO SECTOR 8", opens=8, prompt="Turn the gate handle",
         hint="Open the gate on the ring road, north of the fort", xp=140,
         calls=["Out the front, and left. North. North is up. I'm at the, the place with the saws. There's a big one in there. Don't let him, don't."],
         done_calls=["He was the foreman. Before. He signed my card when my mother died."],
         summary="Up onto the ridge."),
    dict(id="mill", title="The foreman", kind=TAKE, place="story_mill", label="THE SAWMILL", note="mill", prompt="Take the oil", sleepers=4, guard=True, part="Engine oil",
         hint="Get the oil. You don't have to fight him", xp=260, reward={"rope": 2},
         calls=["Oil. The last one is oil. They've got a drum of it. In the, where the saws are.", "You don't have to kill him. You can go round. He doesn't see so well. Nobody ever told him, because he'd have shouted."],
         done_calls=["Six. Six, six, six. That's all of it. Go to the train. Tell him I'm. Tell him."],
         told_done=["Six. That's all of it. That's everything he read to me on the phone.", "I'm at the platform. I'll wait for you there. Come soon, will you? I don't think I'm going to be very good company."],
         summary="All six parts, past the biggest of them all."),
    dict(id="gate_8", title="The last wall", kind=GATE, place="gate:7", label="GATE TO SECTOR 9", opens=9, prompt="Turn the gate handle",
         hint="Open the last gate, at the end of Center Street", xp=150,
         calls=["It's. The gate. It's the last one. I can hear the, Walt, I can hear it ticking. It ticks when it's warm."],
         told_calls=["It's the last gate. Elm. Main. Center. I can't find the other one. It doesn't matter. I know where I am."],
         done_calls=["Hello? Is that you? You sound like you're right here."],
         summary="The railway. The end of the line."),
    dict(id="nora", title="Nora", kind=FAREWELL, place="story_platform", label="NORA", answer=True,
         hint="She is out there, by the coaches. End it quietly", prompt="Sit with her",
         told_hint="She is waiting for you at the coaches", xp=320,
         calls=["Walt?", "Walt?"],
         told_calls=["I'm by the coaches. I've got my back to a wheel. I took the bullets out of my gun, so you don't have to worry about that.", "Will you sit with me for a bit? You don't have to say anything clever."],
         hold_calls=["It's a nice morning, isn't it.", "Elm. Main. Center. Mill Road.", "I got them all."],
         summary="She got to the train."),
    dict(id="engine", title="Six things on a list", kind=HOLD, place="story_engine", label="THE ENGINE", prompt="Fit the parts and start it", seconds=80.0,
         hint="Fit the six parts and start the engine", hold_hint="Hold them off while it builds up air", left_hint="Get back to the engine", xp=400, caller="Nora  (tape)",
         calls=["Walt. It's me. You never answer when you're driving, so I'm talking to this.", "I'm bringing somebody. I don't know them very well. I found them in a ditch. Be nice."],
         hold_calls=["If I'm not there, leave on time. I mean it. Somebody might be waiting at the other end."], done_calls=[],
         summary="It started. It must have been heard for miles."),
    dict(id="out", title="The 4:15", kind=LEAVE, place="story_engine", label="GET ON", prompt="Get on",
         hint="Everybody on board", xp=500, calls=[], done_calls=[],
         summary="The train left on time."),
]

NOTES = [
    # Nora's letters, one in every shelter
    dict(id="shelter_1", story=True, title="To whoever this is", place="On the table in the shelter",
         text="You were face down in a ditch and you were warm. I've been a nurse for nineteen years. Warm means I have to.\n\nThree things. They are blind to what's behind them. They hear everything. And they don't get tired, so don't run unless you know where to.\n\nLoot is gone. Take furniture apart. Boil the water. Bar the door.\n\nI'm going to the railway, right through the middle of all of it. My husband Walt is holding a train.\n\n- Nora Vance"),
    dict(id="shelter_2", story=True, title="Second door", place="On the table in the shelter",
         text="I sat here all night and listened to one of them walk round the hut. Round and round. It walked like a man waiting for a phone call.\n\nWhen it got light I saw that it was Mr. Dell from the bank. I wasn't sad. That worries me more than he did.\n\nIf you've been bitten, clean it, and count the hours. It starts with a fever. Then you get hungry in a way that food doesn't help with.\n\n- N."),
    dict(id="shelter_3", story=True, title="Third door", place="On the table in the shelter",
         text="Left hand, day four. Black to the wrist. No pain, which is how I know.\n\nI'm keeping a chart. I'd want somebody to keep one for me, and there's only me.\n\nStreets today: Elm, Main, Center, Mill Road, Ring Road, School Lane. All six.\n\nThe coffee in the tin is for you. It's mostly dust. So am I.\n\n- N."),
    dict(id="shelter_4", story=True, title="Fourth door", place="On the table in the shelter",
         text="I could see the lamp from here that Walt proposed under. He'd rehearsed it, and then a truck went by and he had to say it again, louder. Half the street clapped.\n\nThere's one of them standing under it now. It doesn't mean anything. They stand under things.\n\nDon't go down Main Street. If you have to, go after dark, and don't touch the cars.\n\n- N."),
    dict(id="shelter_5", story=True, title="Fifth door", place="On the table in the shelter",
         text="I found my own handwriting in my pocket and I didn't know it.\n\nStreets: Elm, Main, Center. There's another one. It has saws.\n\nI talked to you all the way here. I think you were asleep, or I hadn't switched it on.\n\nWALT IF YOU GET HERE BEFORE ME DON'T WAIT\n\nWait\n\n- N."),
    dict(id="shelter_6", story=True, title="Sixth door", place="On the table in the shelter",
         text="I live here. On this street. I can see the roof.\n\nI went in for something and when I came out it was getting dark and my hands were dirty.\n\nI feel like when you leave the house, and you know you left something on.\n\n- Nora"),
    dict(id="shelter_7", story=True, title="Seventh door", place="On the table in the shelter",
         text="dont go in the tents there is a soldier on the table with a form\n\nI signed it. I told him it was approved. he was so glad\n\nI am hungry\n\nnot for the can"),
    dict(id="shelter_8", story=True, title="Eighth door", place="On the table in the shelter",
         text="NORA VANCE\nthat is me\nnight nurse\nthat is a good thing to be\n\nif I am in here when you come in\nand I don't say hello\n\nplease"),
    dict(id="shelter_9", story=True, title="Ninth door", place="On the table in the shelter", paper="Color(0.7, 0.62, 0.55, 1)",
         text="walt\n\nwalt\n\nim here\n\nim on time"),
    # What the steps are about
    dict(id="school", story=True, title="Attendance", place="The blackboard, copied by hand",
         text="ENGLISH FOR GROWN-UPS, Tuesdays 7 to 9.\n\nPresent: 26.\n7:40 Mr. Osei went to see what the noise was.\n7:55 Mrs. Osei went to see where Mr. Osei was.\n8:10 We have pushed the desks against the door.\n8:30 Everybody has written a letter home. Everybody used the past tense correctly.\n\nPresent: 23.\nPresent: 19.\nPresent."),
    dict(id="clinic", story=True, title="Bed 11", place="A chart in the clinic, filled in by hand",
         text="NAME: Vance, Nora. AGE: 47. OCCUPATION: me.\n\nBite, left hand, between thumb and first finger. Patient was holding the hand of Bed 9 at the time. Patient had been told not to.\n\nPrognosis: patient has seen eleven of these. Longest was nine days.\n\nPlan: walk to the railway. Say goodbye to husband properly. After that, patient does not want to be resuscitated, and would be grateful if somebody made sure."),
    dict(id="dispatch", story=True, title="Last calls", place="The night desk at the fire station",
         text="02:10 Woman on Elm, husband won't stop walking into the door.\n02:12 Same woman. Told her to talk to him.\n02:14 Same woman, line open, no voice.\n02:31 Man, asks if it hurts. Told him no.\n02:40 Walt Vance, railway. Wants to know if anybody has seen his wife. Told him she's on shift at the clinic. Told him the clinic's gone.\n02:41 He says then he's going in to get her.\n02:55 I'm going to stop picking up now. I'm sorry."),
    dict(id="strip", story=True, title="Manifest 2", place="The radio table at the landing zone",
         text="FLIGHT 2. Seats: 180. Waiting: 412.\n\n06:00 delayed.\n09:00 delayed.\n12:00 They're asking me. I'm telling them it's in the air.\n15:00 A man offered me his seat. There are no seats. I thanked him.\n18:00 Command says there was never a second plane. Command says to keep the line orderly.\n\nI kept it orderly. God forgive me, they were still in line when it got dark."),
    dict(id="police", story=True, title="Evidence 88", place="The police station",
         text="ITEM 88: one handle, steel, tape on grip. Taken from W. VANCE, train driver, 51.\n\nSubject says he has room for six hundred people. Subject says he only needs an hour to fetch his wife. Orders are that nobody leaves.\n\nSubject did not resist. Subject cried a little, and asked us to look after the handle because it's hers, she fixed it.\n\nNote: let him out at 1:30 when it got bad. Didn't think of the handle. Six hundred people. I think of the handle now."),
    dict(id="pharmacy", story=True, title="Third drawer", place="The pharmacy",
         text="For the one behind me.\n\nTwo boxes. Don't take them all at once because you're scared. One when the fever starts. One when your hands shake.\n\nI stood here for a good while with these. I want you to know that I did stand here. I'm not a saint, I just can't count high enough to make it come out my way.\n\n- N."),
    dict(id="motel", group="story_motel", story=True, title="Room four", place="The motel, under the pillow",
         text="Nora,\n\nthey took the handle and they've shut the walls, but I know the culvert by the mill, so I'm coming in to fetch you. I tried the clinic first. I looked at every face. I've never been so glad not to find you.\n\nYou'll go home. You always go home first, to put the light on. So I'll be there.\n\nOne of them got me on the arm, it's nothing. I've tied it with your scarf.\n\nI'll have the coffee on.\n\nWalt"),
    dict(id="home", story=True, title="In case I forget", place="The kitchen table, in Nora's handwriting",
         text="Walt was at the table when I got home. He'd put the light on. He'd laid two cups.\n\nHe had tied himself to the chair with my scarf, so that he couldn't get up when I came in.\n\nI sat with him until it was over, and then I did it, and then I buried him under the pear tree. It took all afternoon. I said the words.\n\nI'm writing this down because I'm already losing it. I can feel it going, like water out of a sink.\n\nHe is not at the train. Nora, he is not at the train.\n\nMaybe it's better if you don't find this."),
    dict(id="fort", story=True, title="Form 9", place="The armoury tent at Fort Maybe",
         text="REQUEST TO REMAIN AT POST (cross out what does not apply)\n\nThe convoy leaves at 0400. There is room for the officers.\n\nI, Pvt. ______, request to remain with the wounded / the civilians / my brother.\n\nThere are forty-one of these in the box. All of them are signed. Not one of them is approved."),
    dict(id="mill", story=True, title="Shift report", place="The sawmill office",
         text="Nobody goes home. If you go home you take it with you. I locked the gates myself and I threw away the key in front of them, so they'd see that I meant me as well.\n\nDay 3. They hate me. Good. It keeps them busy.\nDay 5. Eleven left. We play cards.\nDay 6. I have it. I told them. Nobody would do it. I've been a hard bastard to these men for thirty years, and not one of them would do it.\n\n- R. Boone, foreman"),
    # Walt's tapes
    dict(id="tape_5", tape=True, title="For the drive", place="Under the highway, a pocket recorder",
         text="Hello, my love. It's Walt. You never answer at work, so I'm talking to this instead.\n\nI've got her fuelled, and I've swept out both coaches. I put your blanket in the front one, on the left, where the heater works.\n\nIt's quarter past four. I've never left late in my life, and I'm not leaving."),
    dict(id="tape_4", tape=True, title="Not a praying man", place="On a pew in the chapel",
         text="It's Walt again. I'm in the chapel. Don't laugh.\n\nThey let me out, and it's bad, Nora. It's people we know. The woman from the bakery held a door for me and I, well. I went through it, and I shut it.\n\nI asked for one thing. I didn't ask to get out. I asked that if it has to be one of us, it's not you that finds me."),
    dict(id="tape_2", tape=True, title="Room four, one a.m.", place="Outside the motel",
         text="My arm's hot. I've tied it up. It's your scarf, the yellow one. I'm sorry. I'll buy you another.\n\nI keep thinking about the lamp on Main Street. How you made me say it twice. You'd heard me the first time. You told me that on our tenth anniversary, and I pretended to be angry.\n\nI'm going home now. I'll put the light on."),
    dict(id="tape_1", tape=True, title="Instructions", place="On the table in the hunting lodge",
         text="If anybody finds this, and it isn't Nora. She pulls to the left when she's cold. Don't fight her. Fill the sand box, or you'll slide on the hill.\n\nIt wants the fuse, the battery, my handle, the spring, the injector and oil. In that order. If she coughs, wait. If she coughs twice, talk to her.\n\nAnd leave on time. Whoever you are. Somebody might be waiting at the other end."),
    # Everybody else
    dict(id="trailers", title="House rules", place="A trailer on the south side",
         text="1. We share.\n2. We share food.\n3. We share water.\n4. Dale does not decide who gets what.\n5. Dale is not in charge of the list.\n6. There is no list.\n7. Whoever took the list, put it back, we need to know who's left.\n\nThere are two of us. I'm the one writing this. I don't trust him either."),
    dict(id="fair", title="Guess your weight", place="The fairground",
         text="I guess people's weight for a living. I'm never more than three pounds off.\n\nOne of them came up to my counter today, stood there and waited, like they used to. I said a hundred and sixty. It stood there a bit longer. Then it went away.\n\nA hundred and forty. I'd have had to give her a bear."),
    dict(id="drive_in", title="Last picture", place="The projector at the drive-in",
         text="They stand and look at the screen, all night, all of them, as long as something moves on it. They don't bite each other and they don't come for me. They only look.\n\nI've got fuel for the projector until Thursday. I've got one film. It's a comedy.\n\nI know every line by now. I say them out loud. It feels like somebody laughs."),
    dict(id="highway", title="Lanes 1 to 4", place="Up on the highway",
         text="Tuesday: the cars stand still.\nWednesday: people turned their engines off.\nThursday: people started to talk to each other. Somebody had a guitar. It was nice.\nFriday: a woman five cars down stopped answering her husband, and he laughed and rolled down his window to ask what was wrong.\n\nFour lanes. Nobody could open their doors far enough."),
    dict(id="barn", title="Milk", place="On a bale of hay in the barn",
         text="Cows are quiet. That's what I noticed. Cows are never quiet.\n\nI've put the bell from the big one under my pillow, so I don't have to hear it out there.\n\nIf you need to sleep: the loft holds one. Pull the ladder up. Don't answer if it sounds like me."),
    dict(id="plane", title="Flight 214", place="Seat 14C",
         text="Ladies and gentlemen, if you find this: the captain didn't crash. I was in the cockpit when he said it. Somebody in row 30 had it, and then half of the back did. He said, I can land this at a city or I can not.\n\nHe asked me to go and sit with the passengers and to smile.\n\nI've never smiled so well in my life."),
    dict(id="grocery", title="Shopping list", place="The grocery store",
         text="Bread\nBatteries\nAnything\n\nThe man at the till still said have a nice day. Every shelf was empty and there was blood on the scanner, and he said have a nice day, and I said you too.\n\nI've thought about that more than about anything else."),
    dict(id="hardware", title="Closed", place="The hardware store",
         text="Sold out of nails, rope, axes, locks and boards.\n\nA man came in and asked for a single hinge. I asked what for. He said his wife was on the other side of the door, and it had come loose, and he couldn't bring himself to use nails.\n\nI gave it to him. No charge."),
    dict(id="gas", title="Pump 3", place="The gas station",
         text="Don't use the horn. Don't use the horn. Don't use the horn.\n\nMy brother locked himself out of the truck and leaned on the horn so I'd wake up. I woke up.\n\nThat's how I learned how fast they are."),
    dict(id="guns", title="Inventory", place="The gun store",
         text="Rifles: 0. Shotguns: 0. Pistols: 1, mine.\n\nEverybody bought a gun and nobody bought a holster, or listened when I told them what it does to be the loudest thing in the street.\n\nEight hundred guns sold in two days. I haven't heard a shot since Sunday."),
    dict(id="bar", title="Tabs", place="Behind the bar",
         text="I've crossed out everybody's tab. All of them. Twenty-two years.\n\nBig Joe owed me four thousand and he's standing outside right now with his hand on the glass, right where he always knocked.\n\nWe're closed, Joe."),
    dict(id="chapel", title="Sunday", place="The chapel",
         text="I told them to come here. I rang the bell so that they would find the way. I rang it for an hour.\n\nOf course they found it.\n\nThe door was locked from the outside by whoever was the last to leave, and I hope he lives with it better than I do."),
    dict(id="cell", title="Cell 2", place="Scratched into the wall",
         text="They forgot me in here. Best thing that ever happened to me. Nothing gets in.\n\nDay 9. Nothing gets in.\n\nDay 12. The deputy comes and looks at me through the bars. He's still got the keys on him. I can hear them when he moves. He doesn't know what they're for."),
    dict(id="taco", title="Kitchen", place="The taco shop",
         text="If you came for food: it's gone. I cooked everything on the first night, and I fed whoever came. A hundred and nine people. I counted plates.\n\nI've been a cook for thirty years and nobody ever thanked me like that.\n\nSome of them came back. They remember the door."),
    dict(id="cafe", title="Reserved", place="A table in the bunny bar",
         text="Table for two, seven o'clock.\n\nI came anyway. I put on the good shirt. I know, I know. But if he's walking around out there, and there's anything left in him, he'd come here.\n\nIt's half past seven. Somebody's at the door."),
    dict(id="bbq", title="Smoke", place="The barbecue",
         text="They don't come for the smell. We tested it. They come for the talking.\n\nSo we stopped talking. Four of us, eleven days, not a word. You'd think it would be hard. We got so good at it. Pete could say a whole sentence with his eyebrows.\n\nPete died in his sleep on Monday, and none of us noticed until Tuesday, because it was so quiet."),
    dict(id="sports", title="Lost and found", place="The sports store",
         text="Took: one bat, one helmet, two pairs of socks. Left: my watch. It's a good watch. I'm not a thief.\n\nIf I make it I'll come back and pay. Name's in the watch.\n\n(In another hand:) The watch is still here. So is he. He's by the canoes."),
    dict(id="freight", title="Do not open", place="The warehouse",
         text="CONTAINER 7. RELIEF GOODS, MEDICAL. TO BE HANDED OUT ON DAY ONE.\n\nHeld for a signature.\nHeld for a signature.\nHeld for a signature.\n\nDay 11: signature no longer needed. Contents: expired."),
    dict(id="lodge", title="Guest book", place="The hunting lodge",
         text="Lovely stay, the beds are soft.\nCaught two trout!\nWe'll be back next year.\n\nWe're back. There are nine of us. We've put the beds against the windows.\n\nThere are six of us.\n\nLovely stay."),
]

RADIO = dict(
    mornings=["Morning. Eat something, if you've got something.", "Good morning. You're still on my chart.", "It's light. They don't go away when it's light. They're only easier to count.",
              "Morning. I slept an hour. I dreamed about toast.", "Is it morning? It's morning. Good.", "I said the streets. I got most of them.", "Morning. Who is this? No, wait. I know. I know who you are."],
    nights=["It's getting dark. They walk more at night. You should walk less.", "Dark soon. Find a door, and stand behind it.", "This is my shift. Midnight to eight. You sleep, I'll listen.",
            "They sound different at night. More like people.", "It's dark in here. Is it dark there?", "I don't like the dark any more. It's got, it's got a smell."],
    wounded=["You're bleeding. Press on it. Harder than that.", "Get something round that wound. Anything clean. Anything.", "Don't you dare. I've written you down as a survivor.", "Breathe out slowly. And get away from there."],
    bitten=["Were you bitten? Say it. It's only a word. All right. Now we count. Keep it clean and find the drops.", "It isn't over because it's in you. I'm still talking, aren't I?"],
    quiet=["I had a man on the ward who whistled in his sleep. I hated it. I'd give a lot for it now.", "You don't have to answer. I like knowing that it's on.",
           "Do you know what I miss? Being bored. Three in the morning, bad coffee, nothing happening.", "I passed a bakery. The bread's all green. It still looked like bread.",
           "If you find a can without a label, that's a good can. Nobody else dared.", "Walt can't cook. He makes one thing. It's eggs. He makes it like he invented it.",
           "I washed my hair today. In a bucket. I felt like a person for an hour.", "My mother used to say, whoever's quiet hears more. She meant my father."],
    noise=["Whatever that was, they heard it. Move. Now.", "That was loud. Get out of the open."],
)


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
