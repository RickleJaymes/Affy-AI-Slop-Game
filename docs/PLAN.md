# NO PULSE, rebuilt: the plan

Everything of the old game stays on `main`. This branch starts from an empty folder. Kept: the connection layer (join codes, playit.gg relay,
router, local network), the settings and key files, our own sound effects and songs. Everything else is new.

## Story
Day 48. A truck yard in the middle of a wall nobody saw go up. Behind each gate lies a maze, and each maze is **stuck on its own hour**.
Rick, Affy, Gob and Moist wake up with 48 tally marks and no memory of making them. Scrappy went in first, on day one, with a pocket full of chalk.
His marks are all over the mazes. What came back is in the sack on Affy's shoulder, and Affy doesn't discuss the sack.
Somebody without a face keeps writing to them (**???**): four hours were taken out of the day, put them back and the wall opens.
Sheriff Dukes is down in the water under it all, and he wants the bones. The end leaves the crew a choice about the sack. What is in it is never said.

| Zone | Stuck at | Looks like | Puzzles (new answers every shift) | Landmark over the walls |
|---|---|---|---|---|
| 1 The Rows | 4:00 PM, gold | overgrown farm: hedges, corn, pines | scarecrows to turn, bells to ring in order, feed to weigh | windmill, silo, bell post |
| 2 The Freight | 9:00 PM, dusk | walls of stacked containers | breaker lamps, pressure valves, a manifest and a keypad | crane, tank, signal mast |
| 3 Main Street | 6:00 AM, mist | shop fronts, cars, wires | stopped clocks, a taco order, portraits of the founders | clock tower, taco sign, church |
| 4 The Drains | midnight | flooded concrete, pipes, lamps | sluices, a beam and mirrors, chalk symbols | light shafts |
| 5 The Wall | the hour that is left | concrete, scaffolds, searchlights | the four hours, then the climb with Dukes behind | the wall itself |

## Loop
Yard, pick a gate → sneak, map, find clues, solve three puzzles in any order → they open the vault → the hour → back in the Yard, spend, talk, next gate.
- The maze **shifts**: a horn, and some walls sink while others rise. The way stays open somewhere, always.
- The dead come back out of sight after a while. Nothing stays safe.
- Dying costs half the scrap you carry and the walk back, never a solved puzzle.
- Once cleared, a zone can be run again with new walls, new answers, a harder shift, and three medals to beat.

## Progression
- **Scrap** (found, shared at the bench) builds the Yard up: weapons, taco truck, watchtower, bunks. One can see it grow.
- **Nerve** (one per puzzle, per vault, per five chalk marks) buys traits for your own character.
- Each of the four plays differently: one passive, one ability.

## The dead
Slow. One is a real fight, two are a bad idea, three are a reason to leave.
Dummies just walk. Don't-Knows haven't noticed they're dead and leave you alone until you make them notice. Pretenders stand still and only move while nobody looks.
Warm ones have fed: tougher, quicker, and they hear better. Dukes can't be killed.

## How it is built
- A maze is a grid from a seed. Host and guests build the same one, so only changes travel over the net.
- The host runs the dead, the puzzles, the pickups and the shifts. Guests ask, the host answers.
- The dead find their way over the grid (one flow field per player), so moving walls need no navigation mesh.
- One low-poly look: faceted shapes with plain colours, made in code, one shader. Repeated things are drawn as instances.
- Tests play it: mazes from many seeds, every puzzle solved through the same calls the players use, a bot that walks a whole campaign, two and three copies over the net and through a pretend relay.
