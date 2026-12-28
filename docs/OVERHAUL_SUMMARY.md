# The overhaul: 4.1.1 to 4.7.0

Ten milestones. Details, findings and measurements of each: [`OVERHAUL_PLAN.md`](OVERHAUL_PLAN.md).

## What changed

| | Milestone | In short |
|---|---|---|
| 1 | Cars and broken items | Nobody drives; the 13 cars are wrecks. Things one could walk through: 449 before, 8 now. A search from 17,161 places finds nowhere to get stuck, except one seat nobody can reach |
| 2 | Zombies as a threat | They lunge faster than a sprint, grab, and a lost grab kills. Swings commit and cost breath. One can be beaten, two are a coin toss, three win. Low things aren't safe any more, only two roofs with a ladder |
| 3 | Stealth as a skill | Light, cover, posture and speed decide how far off one is seen; the ground decides how loud one is; walls muffle. Two gauges. Quiet kills need the right place and a second press at the right moment |
| 4 | Pace and map | Streets and fields are broken up, always with two ways on, some loud, some only for those who crouch. Open ground with a long straight run: Main Street 67% before, 6% now. A scene in every building, about 130 places that make sounds |
| 5 | Rick | The scavenger: better finds, 60% faster crouched, opens without a sound. New skills and 14 perks. Cooldowns 40, 20, 30 and 40 s |
| 6 | Camera | Right shoulder, left shoulder or centred, one key to swap, remembered |
| 7 | Light | No more orange. Low pale sun, broken cloud, cool shade, one thin haze, softer shadows |
| 8 | Materials | Rust, rain and wear where they belong, a weathered wall with ivy and watchtowers, weeds and leaves, labelled goods |
| 9 | Picture and speed | High and Ultra without what cost most, calmer edges, every effect its own setting, a benchmark. No phone ringing, no crow calls, no constant music |
| 10 | Bugs, balance, handling | See below |

### Milestone 10

**Fixed**
- Bleeding and hunger could be "dodged" and said so on the screen over and over.
- Getting well after a fever gave health for nothing. Health above the lowered maximum stayed there.
- The quick heal key used a dirty rag although a clean bandage was there, and nothing against an infection at full health.
- The poultice could only be made after chapter 4, long after one needs it.
- With friends: whoever was given up until morning came back bleeding and starving, and was down again at once.
- Hunger and thirst went on after death.
- Memory: every friend who joined left pieces behind that were never freed (the "two render instances" known since 4.0), and so did the health page.

**Better to use**
- Prompts: "HOLD" before a key that has to be held, "too heavy" or "no room" before one picks something up, "loud" before one opens something that
  carries far, how to stop while eating or bandaging, and which key eats or drinks when it gets urgent.
- Backpack: the mouse over something is enough to read about it. A number puts it on that key, the throw key drops it (with Shift just one). "Drop one" button, weight of the
  stack, larger help text, and the keys shown are the ones that are really set.
- Health page: "Eat" and "Drink" take what wastes least, clean before dirty.
- Settings: a line at the bottom tells what each row does and what it costs.
- The end says what it was that killed.

**What kills how fast**

| What | How fast it kills or costs |
|---|---|
| One blow | walker 16, fresh one 16, runner 13, hardcase 26, of 100. Two in five open a wound |
| Losing a grab | dead at once (with friends: down) |
| Bleeding, untreated | 0.7 a second, 143 s from full health |
| Infection | a bite brings 40%, about 12.5 minutes to live. A small one (below 10%, no bite) **now heals itself** if one has eaten and drunk; before, any scratch killed in about 28 minutes |
| Hunger, full to empty | 38 min (a run starts with 23.5 min), running x1.6; after that 200 s |
| Thirst, full to empty | 27 min (a run starts with 15 min), running x1.6; after that 200 s |
| Dirty water, dirty rag | 40% and 30% risk of 4% infection |
| Healing by itself | 0.12 a second, 25 s after the last blow, food and water above half |
| To be found in the whole town | food for 269 min (was 272), **clean water for 102 min (was 43)**, dirty for 181 (185), medicine for 182 health |

## Before and after

Same places, same camera, High, 1600 x 900.

| | Before | After |
|---|---|---|
| Main Street | ![before](screenshots/before/1_main_street.png) | ![after](screenshots/after/1_main_street.png) |
| Gas station | ![before](screenshots/before/2_gas_station.png) | ![after](screenshots/after/2_gas_station.png) |
| Elm Street | ![before](screenshots/before/3_elm_street.png) | ![after](screenshots/after/3_elm_street.png) |
| Hardware store | ![before](screenshots/before/4_hardware_store.png) | ![after](screenshots/after/4_hardware_store.png) |
| The wall | ![before](screenshots/before/5_big_wall.png) | ![after](screenshots/after/5_big_wall.png) |
| Farm | ![before](screenshots/before/6_farm.png) | ![after](screenshots/after/6_farm.png) |

## Performance

| Draw calls (High, 1600 x 900) | Main Street | Gas station | Elm Street | Hardware store | The wall | Farm |
|---|---|---|---|---|---|---|
| Before the graphics milestones | 490 | 477 | 549 | 195 | 93 | 302 |
| Now | 597 | 528 | 625 | 226 | 126 | 366 |

| Drawing Main Street, 960 x 540, no graphics card (only good for comparing) | ms |
|---|---|
| All that Ultra used to switch on | 1,749 |
| High now | about 600 |

- The game itself, without drawing, with ten of the dead: below 7 ms a frame on a 2.3 GHz server processor.
- **Not known: frames per second on a real graphics card.** The goal is 60 at 1920 x 1080. Settings > Graphics > MEASURE FRAME RATE on the title screen
  measures it and says which quality keeps 60.

## What to playtest first

1. MEASURE FRAME RATE, then half an hour in the quality it recommends.
2. Fights: does one feel fair and two feel like a mistake? Is losing a grab being the end too hard?
3. Stealth: do the two gauges explain why one was seen or heard? Is the moment for the quiet kill too short?
4. Food and water over an hour: hungry often enough to go looking, never without a chance?
5. A scratch, then a bite: is it clear which one heals and which one needs medicine?
6. Backpack with the mouse and the new keys; the prompts at lockers and heavy things.
7. Rick against another character: does he find too much?
8. With a friend: joining, being helped up, being given up until morning.
