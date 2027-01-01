## All there is to find and read, of every zone that has any. Kept for good in Game.run.lore.
class_name Lore

static var SETS := RowsLore.SETS.merged(FreightLore.SETS).merged(MainLore.SETS)
static var REWARD := RowsLore.REWARD.merged(FreightLore.REWARD).merged(MainLore.REWARD)
static var PAGES := RowsLore.PAGES.merged(FreightLore.PAGES).merged(MainLore.PAGES)


static func say(zone: int) -> Dictionary:
	return [RowsLore.SAY, FreightLore.SAY, MainLore.SAY][zone]


static func falls(zone: int) -> Dictionary:
	return [RowsLore.FALLS, FreightLore.FALLS, MainLore.FALLS][zone]


static func of(set_: String) -> Array:
	return PAGES.keys().filter(func(k: String) -> bool: return k.begins_with(set_ + "-"))


static func has_all(set_: String, lore: Array) -> bool:
	return of(set_).all(func(k: String) -> bool: return k in lore)
