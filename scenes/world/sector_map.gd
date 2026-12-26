## Where the nine parts of the town, their gates and shelters are. Only numbers: the map builder reads them as well.
class_name SectorMap

const GATE_WIDTH := 8.0
const WALL := 199.0                   ## how far the big wall is from the middle of town, on all four sides
const WALL_HEIGHT := 96.0             ## what has to be built up to
## The tower goes up against the wall at the far end of Main Street: this many stages, each in two halves.
const STAGES := 8
const STAGE_HEIGHT := 12.0
const TOWER := Vector3(198.9, 0, 0)
const NAMES: Array[String] = ["Main Street", "The Airfield", "South Side", "The Farms", "Motel and Swamp", "Elm Street", "Fort Maybe", "The North Ridge", "The Railway"]
## The first one that a place is in counts: [number, x, z, width, depth]
const AREAS := [[4, -210, 48, 200, 170], [3, -10, 48, 220, 170], [2, 146, -124, 70, 172], [7, 88, -76, 58, 56], [6, -92, -76, 180, 49], [1, -92, -27, 238, 75], [5, -210, -76, 118, 124], [8, -210, -170, 356, 94], [9, -210, -230, 420, 106]]
## x, z, degrees: +Z of a gate looks into the part behind it. The last one is the short way back to Main
## Street: it opens together with the fourth, once somebody has been all the way around.
const GATES := [[146, 0, 90], [174, 48, 0], [-10, 132, -90], [-140, 48, 180], [-92, -50, 90], [88, -46, 90], [140, -76, 180], [0, -170, 180], [-92, 0, -90], [174, -124, 180]]
const SHORTCUT := 8
const SHORTCUT_OPENS := 5
const BACK_WAY := 9                   ## from the railway down to the tower
## x, z, degrees: the way out of the door. One for every part of town, and a second one on Main Street.
const SHELTERS := [[-84, 34, 90], [154, 38, 90], [12, 147, 180], [-180, 88, 90], [-101, 11, 180], [-85, -62, 90], [100, -71, -90], [130, -84, 90], [12, -176, -90], [124, 13, 180]]
const SHELTER_WORDS: Array[String] = ["SHUT THE DOOR\nSHUT YOUR MOUTH", "NO PLANES\nWE LOOKED UP ALL DAY", "HE SAID DON'T PAY IT\nWE DIDN'T PAY IT", "STILL FOUR\nSTILL FOUR\nSTILL FOUR", "BOIL THE WATER\nBOIL IT TWICE",
		"THEY BRICKED THE\nBATHROOM. I WAS IN IT", "ELEVEN OF US\nNINE OF US\nWHO'S COUNTING", "THE FACE LIES\nEXCEPT WHEN\nIT DOESN'T", "ALMOST\nALMOST\nALMOST", "THIS IS NOT\nTHE FIRST TIME"]


## The number of the last part that has to be open for this gate to be.
static func gate_opens(index: int) -> int:
	return SHORTCUT_OPENS if index == SHORTCUT else 9 if index == BACK_WAY else index + 2


## The two parts on either side of a gate: [in front, behind].
static func gate_sides(index: int) -> Array[int]:
	var sides: Array[int] = [1, SHORTCUT_OPENS]
	if index == BACK_WAY:
		sides = [2, 9]
	elif index != SHORTCUT:
		sides = [index + 1, index + 2]
	return sides
