#!/usr/bin/env python3
"""The eight survivors in one place: passives, skills and perks, the perks for everybody, the legends the
campaign gives, and the lessons people take from it. Writes resources/characters/, resources/perks/ and
resources/boons/. Numbers: fractions are changes (0.25 = 25% more), see PlayerRole.STATS."""
import glob, os
from campaign import ROOT as STORY, value

RES = os.path.join(STORY, "..")

# id, name, text, icon, numbers, perks needed before
CHARACTERS = {
    "affy": dict(name="AFFY", tagline="Takes it apart, tapes it up, makes it run.", passives=[
        ("road_crew", "Road Crew", "Takes things apart 40% faster and gets a third more out of them.", "recycle", dict(scrap_speed=.4, scrap_yield=.34)),
        ("makes_it_run", "Makes It Run", "What he fights with wears out 25% slower. Crafts 25% faster and repairs for a third less.", "wrench", dict(wear=-.25, craft_speed=.25, repair_cost=-.33)),
    ], skills=[
        ("noisemaker", "Noisemaker", "Throws a gadget that screams for 10 seconds. The dead go and see. He goes the other way.", "speaker", "decoy", 1, 80, dict(duration=10, reach=28)),
        ("gas_can", "It Ain't Got No Gas In It", "The last can. It bursts into flames where it lands. Everybody for blocks around will know.", "gas", "gas_can", 1, 170, dict(power=40, reach=3.6, shout=True, noise=45)),
        ("duct_tape", "Duct Tape It", "Gives what he holds 45% of its life back.", "reload", "tape", 4, 130, dict(power=.45)),
        ("work_boots", "Work Boots", "For 14 seconds he runs without getting tired, and quieter than you'd think.", "boot", "surge", 8, 120, dict(duration=14, modifiers=dict(sprint_cost=-1, move_speed=.1, noise=-.4))),
    ], perks=[
        ("salvage_eye", "Nothing's Trash", "Another quarter more out of what he takes apart.", "recycle", dict(scrap_yield=.25), 0),
        ("soft_hammer", "Rag on the Hammer", "30% less noise with everything he does.", "mute", dict(noise=-.3), 0),
        ("pack_mule", "Tool Bag", "Carry 9 kg more.", "backpack", dict(carry=9), 0),
        ("second_layer", "Second Layer of Tape", "Weapons wear out another 20% slower.", "reload", dict(wear=-.2), 0),
        ("thick_gloves", "Thick Gloves", "They get through to the skin a quarter less often.", "hand", dict(bleed_chance=-.25, infection=-.15), 0),
        ("long_reach", "Long Handle", "Reaches a little further with anything he swings.", "spikes", dict(melee_reach=.25), 0),
        ("offcuts", "Offcuts", "One time in six, making something costs nothing.", "dice", dict(free_craft=.17), 1),
        ("pry_bar", "Pry Bar", "Breaks free of a grip 40% faster.", "fist", dict(grab_strength=.4), 1),
        ("loud_one", "Loud One", "Noisemaker is heard 40% further away.", "speaker", dict(noisemaker_reach=.4), 1),
        ("second_gadget", "Spare in the Truck", "Throws two noisemakers at once.", "crate", dict(noisemaker_count=1), 3),
        ("half_full", "Half a Can Left", "It Ain't Got No Gas In It is ready 30% sooner.", "gas", dict(gas_can_rest=-.3), 3),
        ("rebar", "Rebar", "30% more damage with anything he swings.", "slam", dict(melee_damage=.3), 3),
        ("union_man", "Overtime", "40 more stamina, and it comes back 20% faster.", "bolt", dict(max_stamina=40, stamina_regen=.2), 5),
        ("last_nerve", "Last Nerve", "Once a day, a blow that would kill him doesn't.", "heart", dict(cheat_death=1), 6),
    ]),
    "moist": dict(name="BIG MOIST", tagline="Holds his breath, lines it up, hates every second.", passives=[
        ("aim_assist", "Aim Assist", "A quarter less spread and recoil. Hits to the head do 20% more.", "crosshead", dict(spread=-.25, recoil=-.25, headshot=.2)),
        ("saves_ammo", "Saves It for Later", "One shot in five costs no round and no arrow.", "bullet", dict(free_shots=.2)),
    ], skills=[
        ("line_up", "Line It Up", "For 8 seconds his hands don't shake. Hits to the head do 60% more, and spread is all but gone.", "target", "surge", 1, 95, dict(duration=8, modifiers=dict(spread=-.8, recoil=-.6, headshot=.6))),
        ("controller", "Controller Toss", "Something always gets thrown. It clatters into a corner for 5 seconds, and they go and see who's there.", "controller", "controller", 1, 60, dict(duration=5, reach=27)),
        ("afk", "I Am AFK", "Doesn't move a finger. For as long as 14 seconds he is furniture to them. The first step ends it.", "clock", "still", 4, 120, dict(duration=14, ends_on_attack=True, shout=False)),
        ("rage_quit", "Game's Over", "Loses it, out loud. 10 seconds of 60% more damage with his hands, and he hardly feels theirs. They all hear it.", "rage", "surge", 8, 170, dict(duration=10, shout=True, noise=40, modifiers=dict(melee_damage=.6, melee_speed=.25, damage_taken=-.35, grab_strength=.6))),
    ], perks=[
        ("steady", "Low Sensitivity", "20% less spread, 10% more damage to the head.", "crosshead", dict(spread=-.2, headshot=.1), 0),
        ("brass", "Picks Up Brass", "One shot in eight more costs nothing.", "bullet", dict(free_shots=.12), 0),
        ("headset", "Headset On", "They hear him 20% less, and see him 10% later.", "headset", dict(noise=-.2, visibility=-.1), 0),
        ("mountain", "Unmoved", "25 more health.", "shield", dict(max_health=25), 0),
        ("snacks", "Desk Snacks", "Gets hungry 30% slower.", "plate", dict(hunger=-.3), 0),
        ("quick_swap", "Quick Swap", "Draws 35% faster, and reloads 15% faster.", "reload", dict(draw_speed=.35, reload_speed=.15), 0),
        ("camper", "Camper", "Whoever has no idea he is there takes 35% more.", "eye", dict(ambush=.35), 1),
        ("patient", "Loading Screen", "Line It Up lasts half as long again.", "clock", dict(line_up_time=.5), 1),
        ("second_pad", "Second Controller", "Throws two.", "controller", dict(controller_count=1), 1),
        ("pull_it_back", "Pull It Out Again", "One arrow or round in three that hits a head comes back.", "recycle", dict(refund_rounds=1), 3),
        ("long_afk", "Bio Break", "I Am AFK lasts 40% longer, and is ready 20% sooner.", "moon", dict(afk_time=.4, afk_rest=-.2), 3),
        ("fat_finger", "Heavy Hand", "15% more damage with anything that shoots.", "bullet", dict(gun_damage=.15), 3),
        ("tilt", "On Tilt", "Below a third of his health he hits 40% harder.", "rage", dict(last_stand=.4), 5),
        ("one_more", "One More Life", "Once a day, a blow that would kill him doesn't.", "heart", dict(cheat_death=1), 6),
    ]),
    "old_man": dict(name="THIS OLD MAN", tagline="Built half this town. Boards it up now, one door at a time.", passives=[
        ("trade", "Fifty Years of Trade", "What he builds holds 40% more, and he builds and crafts 40% faster.", "wall", dict(structure_health=.4, craft_speed=.4)),
        ("measure_twice", "Measure Twice", "One time in five, making something costs nothing. Repairs cost half.", "wrench", dict(free_craft=.2, repair_cost=-.5)),
    ], skills=[
        ("snares", "Foot Snares", "Throws out two spring traps. Whoever steps in one is held for 8 seconds, and makes no noise about it.", "mine", "snare", 1, 90, dict(power=8, count=2)),
        ("shore_up", "Shore It Up", "Walls, doors and barricades within 8 metres get 40% of their strength back.", "wall", "mend", 1, 90, dict(reach=8)),
        ("wife", "Have You Met My Wife?", "He hums what she used to hum. For 7 seconds they can't find him, the bleeding stops, and the fever goes down a little.", "heart", "wife", 4, 190, dict(duration=7, cure=12, ends_on_attack=True)),
        ("one_more_shift", "One More Shift", "Grits his teeth. For 15 seconds he takes 45% less and nobody holds on to him.", "shield", "surge", 8, 160, dict(duration=15, modifiers=dict(damage_taken=-.45, grab_strength=1.0, grab_chance=-.5))),
    ], perks=[
        ("oak", "Oak, Not Pine", "What he builds holds another 30%.", "wall", dict(structure_health=.3), 0),
        ("quiet_shoes", "House Shoes", "30% quieter on his feet.", "boot", dict(noise=-.3), 0),
        ("early_riser", "Early Riser", "Searches and opens things 35% faster.", "clock", dict(interact_speed=.35), 0),
        ("tough_hide", "Leather", "They draw blood 30% less often.", "shield", dict(bleed_chance=-.3), 0),
        ("sharpen", "Whetstone", "Whatever he swings lasts 25% longer and hits 10% harder.", "dagger", dict(wear=-.25, melee_damage=.1), 0),
        ("lunch_box", "Lunch Box", "Food, drink and medicine do a quarter more.", "plate", dict(nourish=.25), 0),
        ("third_snare", "Third Snare", "Throws out one more.", "mine", dict(snares_count=1), 1),
        ("sharper_teeth", "Wider Teeth", "Snares hold 40% longer.", "spikes", dict(snares_power=.4), 1),
        ("bad_back", "Lifts With His Knees", "Carry 10 kg more.", "backpack", dict(carry=10), 1),
        ("nails_out", "Nails Facing Out", "Traps and spikes do 60% more and wear out 30% slower.", "spikes", dict(trap_damage=.6, trap_wear=-.3), 3),
        ("her_song", "The Second Verse", "Have You Met My Wife? lasts 40% longer.", "heart", dict(wife_time=.4), 3),
        ("off_the_books", "Knows the House", "Takes things apart 50% faster, with a fifth more to show for it.", "recycle", dict(scrap_speed=.5, scrap_yield=.2), 3),
        ("old_tricks", "Old Tricks", "Quiet kills are a third faster.", "dagger", dict(takedown_speed=.33), 5),
        ("too_stubborn", "Too Stubborn", "Once a day, a blow that would kill him doesn't.", "heart", dict(cheat_death=1), 6),
    ]),
    "bunny": dict(name="BIG BUNNY BAR", tagline="Threw people out for a living. Still does.", passives=[
        ("bouncer", "Bouncer", "Breaks free of a grip 70% faster. Her shove reaches further and hurts.", "fist", dict(grab_strength=.7, shove_reach=.5, shove_damage=30)),
        ("big_girl", "Doesn't Go Down", "40 more health.", "shield", dict(max_health=40)),
    ], skills=[
        ("bait_bunny", "Bait Bunny", "Sends out a rabbit. For 10 seconds they want to hold it more than they want her. The rabbit is fine.", "bunny", "bunny", 1, 100, dict(duration=10, reach=26)),
        ("flock", "Flock Cameras", "For 15 seconds everybody sees where the dead stand within 45 metres, walls or not.", "eye", "reveal", 1, 90, dict(duration=15, reach=45)),
        ("on_the_house", "On the House", "A round for everybody within 6 metres: 35 health, and the bleeding stops.", "coffee", "tend", 4, 180, dict(power=35, reach=6, cure=5)),
        ("last_call", "Last Call", "Tells them all to go home. Everybody within 7 metres stands still for 3.5 seconds. Everybody else comes to see.", "horn", "last_call", 8, 150, dict(reach=7, noise=35)),
    ], perks=[
        ("heavy_hands", "Heavy Hands", "20% more damage with anything she swings.", "fist", dict(melee_damage=.2), 0),
        ("wide_stance", "Wide Stance", "They get a hold of her 30% less often.", "shield", dict(grab_chance=-.3), 0),
        ("long_shift", "Double Shift", "45 more stamina.", "bolt", dict(max_stamina=45), 0),
        ("house_rules", "House Rules", "Shoves do 30 more damage and reach another half metre.", "hand", dict(shove_damage=30, shove_reach=.5), 0),
        ("clean_glass", "Clean Glass", "Infection takes 25% longer.", "drop", dict(infection=-.25), 0),
        ("big_apron", "Big Apron", "Carry 9 kg more.", "backpack", dict(carry=9), 0),
        ("two_rabbits", "They Multiply", "Two rabbits.", "bunny", dict(bait_bunny_count=1), 1),
        ("more_cameras", "More Cameras", "Flock Cameras reach 50% further and stay on 40% longer.", "eye", dict(flock_reach=.5, flock_time=.4), 1),
        ("swing_wide", "Clears the Bar", "Hits one more with every swing.", "slam", dict(cleave=1), 1),
        ("top_shelf", "Top Shelf", "On the House heals 60% more.", "coffee", dict(on_the_house_power=.6), 3),
        ("thick_arms", "Thick Arms", "Takes 12% less damage.", "shield", dict(damage_taken=-.12), 3),
        ("soft_steps", "Slippers", "Moves 25% quieter.", "boot", dict(noise=-.25), 3),
        ("keeps_the_change", "Keeps the Change", "One container in four holds something extra.", "clover", dict(loot_chance=.25), 5),
        ("house_always", "Last One Standing", "Once a day, a blow that would kill her doesn't.", "heart", dict(cheat_death=1), 6),
    ]),
    "tdog": dict(name="TDOG", tagline="Feeds everybody. Burns out what has to be burned out.", passives=[
        ("nose_to_tail", "Nose to Tail", "Food, drink and medicine do 40% more, and hunger takes 30% longer.", "plate", dict(nourish=.4, hunger=-.3)),
        ("clean_knife", "Clean Knife", "15% more damage with anything he swings. Infection takes a quarter longer.", "dagger", dict(melee_damage=.15, infection=-.25)),
    ], skills=[
        ("order_up", "Beans, Greens, Potato, Tomato", "Finds a meal where nobody else does: 25 health, and it fills the stomach. He can't keep quiet about it.", "plate", "order_up", 1, 260, dict(power=25, shout=True, noise=18)),
        ("cauterize", "Cauterize", "A hot iron. Closes the wound and burns out 30 infection. Costs 15 health and some dignity.", "flame", "tend", 1, 170, dict(cure=30, cost=15)),
        ("smoke_out", "Smoke Them Out", "Lights the smoker. For 12 seconds every one of them within 38 metres comes for the smell and stands in the coals.", "servers", "smoker", 4, 190, dict(duration=12, power=22, reach=2.6)),
        ("carve", "Carving Hand", "For 10 seconds the knife goes where the joints are: 50% more damage, and nothing wears out.", "knives", "surge", 8, 130, dict(duration=10, modifiers=dict(melee_damage=.5, wear=-1, melee_stamina=-.4))),
    ], perks=[
        ("seasoned", "Well Seasoned", "Food, drink and medicine do another quarter more.", "leaf", dict(nourish=.25), 0),
        ("cleaver", "Weight Behind It", "20% more damage with anything he swings.", "dagger", dict(melee_damage=.2), 0),
        ("cold_store", "Cold Storage", "Stacks are half as big again.", "crate", dict(stacks=.5), 0),
        ("burnt_fingers", "Burnt Fingers", "25 more health.", "heart", dict(max_health=25), 0),
        ("grease_rag", "Grease Rag", "What he holds wears out 20% slower.", "reload", dict(wear=-.2), 0),
        ("knows_smell", "Knows the Smell", "They notice him 15% later.", "mute", dict(noise=-.15, visibility=-.15), 0),
        ("scraps", "Good Scraps", "One container in four holds something extra.", "clover", dict(loot_chance=.25), 1),
        ("hotter_iron", "Hotter Iron", "Cauterize is ready 30% sooner.", "flame", dict(cauterize_rest=-.3), 1),
        ("slow_and_low", "Low and Slow", "The smoker burns 40% longer.", "clock", dict(smoke_out_time=.4), 1),
        ("blow_the_lid", "Blow the Lid", "When the smoker is done, it goes off.", "grenade", dict(smoker_blast=1), 3),
        ("second_helping", "Second Helping", "Beans, Greens, Potato, Tomato is ready 35% sooner.", "plate", dict(order_up_rest=-.35), 3),
        ("butcher", "Butcher", "Whoever is below a tenth of their health drops.", "skull", dict(execute=.1), 3),
        ("iron_stomach", "Iron Stomach", "Wounds close by themselves, very slowly.", "plus", dict(regen=.25), 5),
        ("kitchens_open", "Kitchen's Still Open", "Once a day, a blow that would kill him doesn't.", "heart", dict(cheat_death=1), 6),
    ]),
    "rick": dict(name="RICK", tagline="Best dressed man at the end of the world. Knows where folks hide things.", passives=[
        ("finders_keepers", "Finders Keepers", "Every second container holds something extra, and rare things turn up half again as often. He searches 40% faster.", "clover", dict(loot_chance=.5, loot_luck=.5, interact_speed=.4)),
        ("smooth_operator", "Smooth Operator", "Crouched he moves 60% faster. Nothing he opens makes a sound.", "boot", dict(crouch_speed=.6, open_noise=-1)),
    ], skills=[
        ("case_joint", "Cases the Joint", "For 14 seconds everybody sees what hasn't been searched within 35 metres, walls or not. Gold ones may hold a gun.", "eye", "case", 1, 40, dict(duration=14, reach=35)),
        ("soft_shoe", "Soft Shoe", "For 12 seconds none of his steps make a sound, not even on glass. Running still does.", "mute", "soft_shoe", 1, 20, dict(duration=12, modifiers=dict(step_noise=-1))),
        ("second_look", "Second Look", "Goes through a container that has been searched and finds what they missed. Works once on each.", "crate", "second_look", 4, 30, {}),
        ("slide", "Smooth Exit", "Slides 10 metres out of there. For 8 seconds they've lost him.", "rush", "dash", 8, 40, dict(reach=10, duration=8)),
    ], perks=[
        ("glint", "An Eye for It", "What nobody has searched catches the light, up to 20 metres away and in plain sight.", "star5", dict(loot_sight=20), 0),
        ("soles", "Leather Soles", "Another 20% quieter.", "boot", dict(noise=-.2), 0),
        ("light_fingers", "Light Fingers", "Searches and opens things another 30% faster.", "hand", dict(interact_speed=.3), 0),
        ("trunk_space", "Trunk Space", "Carry 9 kg more.", "backpack", dict(carry=9), 0),
        ("cardio_rick", "Doesn't Sweat", "Sprinting costs 25% less, and stamina comes back 15% faster.", "bolt", dict(sprint_cost=-.25, stamina_regen=.15), 0),
        ("pinky_ring", "Pinky Rings", "Draws 35% faster, and reloads 15% faster.", "ring", dict(draw_speed=.35, reload_speed=.15), 0),
        ("whole_block", "Knows the Whole Block", "Cases the Joint reaches 40% further and lasts 40% longer.", "eye", dict(case_joint_reach=.4, case_joint_time=.4), 1),
        ("deep_pockets", "By the Handful", "What he finds comes in bigger handfuls: a third more of everything that stacks.", "recycle", dict(haul=.34), 1),
        ("fitted", "Tailored", "They see him 15% later.", "suit", dict(visibility=-.15), 1),
        ("only_the_best", "Only the Best", "Rare things turn up another 50% more often.", "clover", dict(loot_luck=.5), 3),
        ("third_look", "Third Time's the Charm", "Second Look is ready 35% sooner.", "crate", dict(second_look_rest=-.35), 3),
        ("silk", "Silk Lining", "They get a hold of him 25% less often, and draw blood 25% less often.", "suit", dict(grab_chance=-.25, bleed_chance=-.25), 3),
        ("dance_floor", "Owns the Floor", "Soft Shoe lasts 60% longer.", "mute", dict(soft_shoe_time=.6), 5),
        ("not_like_this", "Not Like This", "Once a day, a blow that would kill him doesn't.", "heart", dict(cheat_death=1), 6),
    ]),
    "bd": dict(name="BD", tagline="...", passives=[
        ("not_there", "Not There", "They see him 30% later and hear him 30% less.", "hood", dict(visibility=-.3, noise=-.3)),
        ("knows_them", "Knows Them", "Quiet kills are 35% faster. Whoever has no idea takes 40% more.", "dagger", dict(takedown_speed=.35, ambush=.4)),
    ], skills=[
        ("stare", "Thousand-Yard Stare", "Whoever he looks at within 12 metres stands still for 5 seconds. Nobody knows why.", "eye", "stare", 1, 95, dict(duration=5, reach=12)),
        ("shadow_step", "Behind You", "Is somewhere else. 7 metres away, and unseen for 3 seconds.", "rush", "dash", 1, 65, dict(reach=7, duration=3, ends_on_attack=True)),
        ("knives", "Three Knives", "Throws three knives without a sound, through whoever is in the way.", "knives", "knives", 4, 85, dict(power=130, reach=16, count=3)),
        ("one_of_them", "One of Them", "For 15 seconds he walks among them. They make room. Hitting one ends it.", "moon", "vanish", 8, 210, dict(duration=15, ends_on_attack=True)),
    ], perks=[
        ("barefoot", "(barefoot)", "Another 20% quieter.", "boot", dict(noise=-.2), 0),
        ("cold_skin", "(cold skin)", "Infection takes 35% longer.", "drop", dict(infection=-.35), 0),
        ("button", "(keeps the button)", "One container in four holds something extra.", "clover", dict(loot_chance=.25), 0),
        ("doesnt_eat", "(doesn't eat)", "Gets hungry 40% slower.", "plate", dict(hunger=-.4), 0),
        ("long_arms", "(long arms)", "Reaches a little further with anything he swings.", "hand", dict(melee_reach=.25), 0),
        ("no_blink", "(doesn't blink)", "The Stare holds them 40% longer.", "eye", dict(stare_time=.4), 0),
        ("warm_hands", "(warm hands)", "A quiet kill gives back 10 health and 30 stamina.", "heart", dict(quiet_heal=10, quiet_stamina=30), 1),
        ("fourth_knife", "(two more)", "Throws five knives.", "knives", dict(knives_count=2), 1),
        ("third_tree", "(behind the third tree)", "Behind You is ready 35% sooner.", "rush", dict(shadow_step_rest=-.35), 1),
        ("folds", "(folds)", "Breaks free of a grip 50% faster.", "hood", dict(grab_strength=.5), 3),
        ("sharp", "(sharp)", "Whoever has no idea takes another 50% more.", "dagger", dict(ambush=.5), 3),
        ("night_eyes", "(better at night)", "At night: 20% more damage with anything he swings, and 15% faster.", "moon", dict(melee_damage=.2, move_speed=.05, melee_speed=.15), 3, True),
        ("stays", "(stays)", "One of Them lasts 50% longer.", "clock", dict(one_of_them_time=.5), 5),
        ("again", "(again)", "Once a day, a blow that would kill him doesn't.", "heart", dict(cheat_death=1), 6),
    ]),
    "lapper": dict(name="LAPPER", tagline="Knows where they are. Tells you before you ask.", passives=[
        ("team_lead", "Team Lead", "Friends within 20 metres are 15% quieter and break free 25% faster. So is he.", "headset", dict(noise=-.15, grab_strength=.25), dict(noise=-.15, grab_strength=.25)),
        ("sysadmin", "Sysadmin", "Searches and crafts 35% faster. Turrets and drones hit 30% harder.", "servers", dict(interact_speed=.35, craft_speed=.35, turret_damage=.3)),
    ], skills=[
        ("ping", "Ping", "For 12 seconds everybody sees where the dead stand within 40 metres, walls or not.", "terminal", "reveal", 1, 70, dict(duration=12, reach=40)),
        ("root_access", "Root Access", "The one closest to the crosshair works for him now, for 14 seconds. Then it crashes. Not for bosses.", "servers", "hijack", 1, 140, dict(duration=14, power=45, reach=22, count=1)),
        ("drone", "Help Desk", "A homemade drone over his shoulder shoots nails for 12 seconds.", "drone", "drone", 4, 170, dict(duration=12, power=26, reach=18, shout=True, noise=20)),
        ("ctrl_z", "Ctrl+Z", "Takes back his last 5 seconds: where he stood, how he felt, what he had loaded.", "undo", "undo", 8, 240, dict(reach=4)),
    ], perks=[
        ("fourth_coffee", "Fourth Coffee", "40 more stamina, and it comes back 20% faster.", "coffee", dict(max_stamina=40, stamina_regen=.2), 0),
        ("backups", "Backups", "25 more health.", "shield", dict(max_health=25), 0),
        ("cable_ties", "Cable Ties", "Crafts another 30% faster, and things last 15% longer.", "wrench", dict(craft_speed=.3, wear=-.15), 0),
        ("silent_mode", "Silent Mode", "Another 20% quieter.", "mute", dict(noise=-.2), 0),
        ("laptop_bag", "Laptop Bag", "Carry 8 kg more.", "backpack", dict(carry=8), 0),
        ("hotkeys", "Hotkeys", "Draws and reloads 25% faster.", "reload", dict(draw_speed=.25, reload_speed=.25), 0),
        ("more_range", "Better Antenna", "Ping reaches 50% further.", "terminal", dict(ping_reach=.5), 1),
        ("spare_battery", "Spare Battery", "Help Desk flies 50% longer.", "drone", dict(drone_time=.5), 1),
        ("documentation", "Read the Manual", "Learns 20% faster.", "book", dict(xp_gain=.2), 1),
        ("two_sessions", "Two Sessions", "Root Access works on two at once.", "servers", dict(root_access_count=1), 3),
        ("autosave", "Autosave", "Ctrl+Z is ready 30% sooner.", "undo", dict(ctrl_z_rest=-.3), 3),
        ("asset_recovery", "Asset Recovery", "Takes things apart 40% faster, with a fifth more to show for it.", "recycle", dict(scrap_speed=.4, scrap_yield=.2), 3),
        ("uptime", "Uptime", "All skills are ready 15% sooner.", "clock", dict(skill_rest=-.15), 5),
        ("failover", "Failover", "Once a day, a blow that would kill him doesn't.", "heart", dict(cheat_death=1), 6),
    ]),
}
BASICS = [
    ("light_feet", "Light Feet", "15% quieter.", "boot", dict(noise=-.15), 0),
    ("big_pockets", "Big Pockets", "Carry 7 kg more.", "backpack", dict(carry=7), 0),
    ("lungs", "Lungs", "35 more stamina.", "bolt", dict(max_stamina=35), 0),
    ("scar_tissue", "Scar Tissue", "15 more health.", "shield", dict(max_health=15), 0),
    ("small_portions", "Small Portions", "Hunger and thirst take 20% longer.", "plate", dict(hunger=-.2), 0),
    ("steady_hands", "Steady Hands", "Searches and takes things apart 20% faster.", "hand", dict(interact_speed=.2, scrap_speed=.2), 0),
    ("grown_careful", "Careful", "They notice you 10% later.", "eye", dict(visibility=-.1), 0),
    ("kept_edge", "Kept the Edge", "What you hold wears out 15% slower.", "dagger", dict(wear=-.15), 2),
    ("knows_the_spot", "Knows the Spot", "Quiet kills are 20% faster.", "dagger", dict(takedown_speed=.2), 2),
    ("wriggle", "Wriggle", "Break free 25% faster.", "fist", dict(grab_strength=.25), 2),
    ("clean_water", "Boiled Twice", "Infection takes 15% longer.", "drop", dict(infection=-.15), 2),
    ("sold_the_couch", "Down to the Studs", "15% more out of what you take apart.", "recycle", dict(scrap_yield=.15), 4),
    ("second_bag", "Second Bag", "Carry 12 kg more.", "backpack", dict(carry=12), 4),
    ("still_here", "Still Here", "Wounds close by themselves, very slowly.", "plus", dict(regen=.2), 6),
]
LEGENDS = [
    ("her_bandage", "They Were Friendly", "You do it with your eyes shut now. Medicine and food do 30% more.", "plus", dict(nourish=.3), "yard"),
    ("evening_class", "Signed In", "You know how to sit in the back. 20% quieter, and noticed 10% later.", "book", dict(noise=-.2, visibility=-.1), "school"),
    ("in_line", "Eyes on the Sky", "You learned to look up, and around. They get a hold of you 25% less often.", "hand", dict(grab_chance=-.25), "strip"),
    ("under_the_pear_tree", "You Didn't Eat It", "The food was warm, and you walked away. 20 more health, and quiet kills are 25% faster.", "leaf", dict(max_health=20, takedown_speed=.25), "home"),
    ("foremans_grip", "The Foreman's Grip", "25% more damage with anything you swing.", "fist", dict(melee_damage=.25), "mill"),
]
LEGEND_SKILLS = [
    ("nurses_hands", "Take One When Bitten", "You've signed for it forty-six times. 60 health, the bleeding stops, and it holds back 35 infection.", "plus", "tend", "pharmacy", 280, dict(power=60, cure=35)),
    ("walts_whistle", "Moist's Whistle", "He did it for his cats. The dead within 30 metres go where you point, and stay for 9 seconds.", "speaker", "whistle", "motel", 160, dict(power=9, reach=30)),
]
# What people take from it: id, name, text, icon, numbers, rarity, how often, things
LESSONS = [
    ("soft_soles", "Soft Soles", "You cut up a coat and tied it round your shoes. 15% quieter.", "boot", dict(noise=-.15), 0, 2, {}),
    ("counted_cans", "Counted Cans", "You know to the spoon how long it lasts. Hunger and thirst take 20% longer.", "plate", dict(hunger=-.2), 0, 2, {}),
    ("the_scar", "The Scar", "It healed crooked. 20 more health.", "shield", dict(max_health=20), 0, 3, {}),
    ("tight_straps", "Tight Straps", "Nothing rattles. Carry 7 kg more.", "backpack", dict(carry=7), 0, 3, {}),
    ("knots", "Knots", "What you tie stays tied. Weapons wear out 15% slower.", "reload", dict(wear=-.15), 0, 2, {}),
    ("second_breath", "Second Breath", "35 more stamina.", "bolt", dict(max_stamina=35), 0, 2, {}),
    ("eyes_adjusted", "Eyes Adjusted", "Search and take things apart 20% faster.", "eye", dict(interact_speed=.2, scrap_speed=.2), 0, 2, {}),
    ("found_a_box", "A Box Without a Label", "Two cans, a bottle of water and a roll of tape. Somebody hid it well.", "crate", {}, 0, 2, dict(canned_food=2, water=1, tape=1)),
    ("first_aid", "First-Aid Tin", "Two bandages and one dose. It rattles like a full one.", "plus", {}, 0, 2, dict(bandage=2, antibiotics=1)),
    ("where_it_goes_in", "Where It Goes In", "You've stopped looking away. Quiet kills are 25% faster.", "dagger", dict(takedown_speed=.25), 1, 1, {}),
    ("dont_let_go", "Don't Let Them Hold On", "Break free 35% faster.", "fist", dict(grab_strength=.35), 1, 2, {}),
    ("clean_cut", "Clean Cut", "They draw blood 20% less often, and infection takes 15% longer.", "drop", dict(bleed_chance=-.2, infection=-.15), 1, 2, {}),
    ("heavy_heart", "Heavy Heart", "You know their names now. Below a third of your health you hit 40% harder.", "heart", dict(last_stand=.4), 1, 1, {}),
    ("good_eye", "Good Eye", "One container in five holds something extra.", "clover", dict(loot_chance=.2), 1, 2, {}),
    ("steady_breath", "Hold It, and Now", "Hits to the head do 25% more.", "crosshead", dict(headshot=.25), 1, 2, {}),
    ("weight", "Put Your Weight Into It", "15% more damage with anything you swing.", "slam", dict(melee_damage=.15), 1, 2, {}),
    ("six_rounds", "Six Rounds", "Sewn into a coat. You'll know what for.", "bullet", {}, 1, 2, dict(pistol_ammo=6)),
    ("sleep_light", "Sleep Light", "All skills are ready 12% sooner.", "clock", dict(skill_rest=-.12), 1, 2, {}),
    ("they_walk_past", "They Walk Past", "They notice you 20% later. You've started to smell like them.", "hood", dict(visibility=-.2, noise=-.1), 2, 1, {}),
    ("not_today", "Not Today", "Once, and only once, you get up again.", "heart", dict(spare_life=1), 2, 1, {}),
    ("nothing_wasted", "Nothing Wasted", "One time in five, making something costs nothing.", "recycle", dict(free_craft=.2), 2, 1, {}),
    ("the_long_way", "The Long Way Round", "Move 6% faster, and sprinting costs 20% less.", "rush", dict(move_speed=.06, sprint_cost=-.2), 2, 1, {}),
    ("warm_hands_2", "Warm Hands", "A quiet kill gives back 12 health.", "hand", dict(quiet_heal=12), 2, 1, {}),
]


def nums(d):
    return "{%s}" % ", ".join('&"%s": %s' % (k, float(v)) for k, v in d.items())


def perk(p, needs=0, night=False, shared=None, deed=None):
    out = '[sub_resource type="Resource" id="%s"]\nscript = ExtResource("perk")\nid = &"%s"\ndisplay_name = %s\ndescription = %s\nicon = &"%s"\nmodifiers = %s\n' % (p[0], p[0], value(p[1]), value(p[2]), p[3], nums(p[4]))
    if shared:
        out += "shared = %s\n" % nums(shared)
    if night:
        out += "when = 1\n"
    if deed:
        out += 'deed = &"chapter:%s"\n' % deed
    if needs:
        out += "needs = %d\n" % needs
    return out


def skill(s, level=None, deed=None):
    id, name, text, icon, effect, _, rest, more = s
    out = '[sub_resource type="Resource" id="%s"]\nscript = ExtResource("skill")\nid = &"%s"\ndisplay_name = %s\ndescription = %s\nicon = &"%s"\neffect = ExtResource("e_%s")\ncooldown = %s\nfastest = %s\n' % (id, id, value(name), value(text), icon, effect, float(rest), float(rest) * .4)
    if level:
        out += "level = %d\n" % level
    if deed:
        out += 'deed = &"chapter:%s"\n' % deed
    for k, v in more.items():
        out += "%s = %s\n" % (k, nums(v) if isinstance(v, dict) else value(v) if isinstance(v, bool) or k == "count" else float(v))
    return out


def refs(kind, ids):
    return 'Array[ExtResource("%s")]([%s])' % (kind, ", ".join('SubResource("%s")' % i for i in ids))


def head(cls, scripts):
    return '[gd_resource type="Resource" script_class="%s" format=3]\n\n' % cls + "".join('[ext_resource type="%s" path="res://%s" id="%s"]\n' % s for s in scripts) + "\n"


def scripts_for(skills):
    return [("Script", "scenes/skills/%s_effect.gd" % e, "e_" + e) for e in sorted({s[4] for s in skills})]


def save(path, text):
    open(os.path.join(RES, path), "w", encoding="utf-8").write(text)


COLORS = {}
PARTS = [("Script", "scripts/resources/perk_data.gd", "perk"), ("Script", "scripts/resources/skill_data.gd", "skill")]

if __name__ == "__main__":
    import re
    for who, c in CHARACTERS.items():
        path = os.path.join(RES, "characters", who + ".tres")
        old = open(path, encoding="utf-8").read()
        keep = {k: re.search(r"^%s = (.*)$" % k, old[old.index("[resource]"):], re.M) for k in ("color", "order")}
        out = head("CharacterData", [("Script", "scripts/resources/character_data.gd", "character")] + PARTS + [("Resource", "resources/npcs/%s.tres" % who, "looks"),
                   ("Texture2D", "assets/ui/characters/%s.jpg" % who, "portrait")] + scripts_for(c["skills"]))
        for p in c["passives"]:
            out += perk(p, shared=p[5] if len(p) > 5 else None) + "\n"
        for s in c["skills"]:
            out += skill(s, level=s[5]) + "\n"
        for p in c["perks"]:
            out += perk(p, needs=p[5], night=len(p) > 6) + "\n"
        out += '[resource]\nscript = ExtResource("character")\nid = &"%s"\ndisplay_name = "%s"\ntagline = %s\n' % (who, c["name"], value(c["tagline"]))
        for k, m in keep.items():
            if m:
                out += "%s = %s\n" % (k, m[1])
        out += "passives = %s\nskills = %s\nperks = %s\nkit = {&\"bandage\": 1}\n" % (refs("perk", [p[0] for p in c["passives"]]), refs("skill", [s[0] for s in c["skills"]]), refs("perk", [p[0] for p in c["perks"]]))
        out += 'looks = ExtResource("looks")\nportrait = ExtResource("portrait")\n'
        save("characters/%s.tres" % who, out)
    book = [("Script", "scripts/resources/perk_book.gd", "book")] + PARTS
    save("perks/basics.tres", head("PerkBook", book) + "".join(perk(p, needs=p[5]) + "\n" for p in BASICS) + '[resource]\nscript = ExtResource("book")\nperks = %s\n' % refs("perk", [p[0] for p in BASICS]))
    save("perks/legends.tres", head("PerkBook", book + scripts_for(LEGEND_SKILLS)) + "".join(perk(p, deed=p[5]) + "\n" for p in LEGENDS) + "".join(skill(s, deed=s[5]) + "\n" for s in LEGEND_SKILLS)
         + '[resource]\nscript = ExtResource("book")\nperks = %s\nskills = %s\n' % (refs("perk", [p[0] for p in LEGENDS]), refs("skill", [s[0] for s in LEGEND_SKILLS])))
    for old in glob.glob(os.path.join(RES, "boons", "*.tres")):
        os.remove(old)
    for id, name, text, icon, mods, rarity, times, gifts in LESSONS:
        save("boons/%s.tres" % id, head("BoonData", [("Script", "scripts/resources/boon_data.gd", "1")]) + '[resource]\nscript = ExtResource("1")\nid = &"%s"\ndisplay_name = %s\ndescription = %s\nicon = &"%s"\nmodifiers = %s\nrarity = %d\nstacks = %d\ngifts = {%s}\n'
             % (id, value(name), value(text), icon, nums(mods), rarity, times, ", ".join('&"%s": %d' % g for g in gifts.items())))
    print("%d people, %d lessons" % (len(CHARACTERS), len(LESSONS)))
