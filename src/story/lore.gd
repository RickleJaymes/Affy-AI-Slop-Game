## All there is to find and read, of every zone that has any. Kept for good in Game.run.lore.
class_name Lore

static var SETS := RowsLore.SETS.merged(FreightLore.SETS)
static var REWARD := RowsLore.REWARD.merged(FreightLore.REWARD)
static var PAGES := RowsLore.PAGES.merged(FreightLore.PAGES)


static func say(zone: int) -> Dictionary:
	return RowsLore.SAY if zone == 0 else FreightLore.SAY


static func falls(zone: int) -> Dictionary:
	return RowsLore.FALLS if zone == 0 else FreightLore.FALLS


static func of(set_: String) -> Array:
	return PAGES.keys().filter(func(k: String) -> bool: return k.begins_with(set_ + "-"))


static func has_all(set_: String, lore: Array) -> bool:
	return of(set_).all(func(k: String) -> bool: return k in lore)
