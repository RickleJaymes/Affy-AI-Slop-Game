## Physics layer bit values (see project.godot [layer_names]).
class_name Layers

const WORLD := 1 << 0
const PLAYER := 1 << 1
const ZOMBIE := 1 << 2
const STRUCTURE := 1 << 3
const HITBOX := 1 << 4
const INTERACTABLE := 1 << 5
const TRAP := 1 << 8          ## built things that don't block movement: spikes, open doors
const FIREWALL := 1 << 9      ## stops the dead and nobody else
const FIREWALL_BIT := 10
const PANE := 1 << 10         ## whole windows: nobody walks through, sight and bullets do

## What bullets and melee traces can hit.
const SHOT_MASK := WORLD | STRUCTURE | HITBOX
