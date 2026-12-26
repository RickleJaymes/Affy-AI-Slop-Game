## Where the nine sectors, their gates and shelters are. Only numbers: the map builder reads them as well.
class_name SectorMap

const GATE_WIDTH := 8.0
const NAMES: Array[String] = ["The Farms", "South Side", "The Airfield", "Main Street", "Motel and Swamp", "Elm Street", "Fort Maybe", "The North Ridge", "The Railway"]
## The first one that a place is in counts: [number, x, z, width, depth]
const AREAS := [[1, -210, 48, 200, 170], [2, -10, 48, 220, 170], [3, 146, -124, 70, 172], [7, 88, -76, 58, 56], [6, -92, -76, 180, 49], [4, -92, -27, 238, 75], [5, -210, -76, 118, 124], [8, -210, -170, 356, 94], [9, -210, -230, 420, 106]]
## x, z, degrees: +Z of a gate looks into the sector behind it
const GATES := [[-10, 132, 90], [174, 48, 180], [146, 0, -90], [-92, 0, -90], [-92, -50, 90], [88, -46, 90], [140, -76, 180], [0, -170, 180]]
## x, z, degrees: the way out of the door
const SHELTERS := [[-180, 88, 90], [12, 147, 180], [154, 38, 90], [124, 13, 180], [-101, 11, 180], [-85, -62, 90], [100, -71, -90], [130, -84, 90], [12, -176, -90]]
const SHELTER_WORDS: Array[String] = ["YOU ARE NOT DEAD\nSTAY QUIET  - N.", "SLEEP HERE\nBAR THE DOOR  - N.", "WATER IN THE WING\nBOIL IT  - N.", "NEVER RUN ON\nMAIN STREET  - N.", "WALT, IF YOU READ\nTHIS: I'M LATE", "I USED TO LIVE\nON THIS STREET", "THEY LEFT\nWITHOUT US  - N.", "I HAD SOMETHING\nTO TELL YOU", "WALT WALT WALT\nWALT"]
