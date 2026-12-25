## One passive ability or perk: a set of changes to the player's numbers.
class_name PerkData
extends Resource

enum When { ALWAYS, NIGHT }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon := &"bolt"               ## picture in assets/ui/glyphs/
## Stat -> change, see PlayerRole.STATS. Fractions: 0.25 means 25% more, -0.2 means 20% less.
@export var modifiers := {}
@export var habit: GDScript               ## a passive that does something by itself: extends RoleHabit
@export var shared := {}                 ## like modifiers: what friends nearby get out of it
@export var when := When.ALWAYS
@export var deed: StringName              ## a legend: nobody can buy it, see Deed
@export var needs := 0                    ## perks that must be owned before this one
