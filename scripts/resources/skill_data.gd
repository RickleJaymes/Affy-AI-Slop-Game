## An active skill: what it does is an effect script, how strong it is lives here.
class_name SkillData
extends Resource

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""
@export var icon := &"bolt"
@export var level := 1                     ## level that unlocks it
@export var deed: StringName              ## unlocked by this instead, see Deed
@export var effect: GDScript              ## extends SkillEffect; empty = only the modifiers below
@export var cooldown := 90.0
@export var fastest := 20.0                ## never ready sooner than this, whatever perks and finds say
@export var duration := 0.0               ## 0 = happens at once
@export var modifiers := {}               ## like PerkData, while the skill is active
@export var power := 0.0                  ## damage
@export var reach := 0.0                  ## metres
@export var count := 1                    ## how many of whatever it throws, hits or lays
@export var cure := 0.0                   ## infection it takes away
@export var cost := 0.0                   ## health it takes
@export var noise := 0.0                  ## metres it can be heard
@export var ends_on_attack := false
@export var shout := false                ## said out loud: the character's line
