## What the credits page says: who made what, and the licenses the engine asks every game to show.
class_name CreditsText

const GAME := """AFFY AI SLOP is an original game. The town, the people, the infected, the weapons, the pictures, the sounds and the background music were made for it; nothing was taken from other games.

STARRING
Affy   ·   BD   ·   This Old Man   ·   Big Moist   ·   Big Bunny Bar   ·   TDOG   ·   Rick   ·   Lapper
Kyle, on the chain
??? as themselves
14 bunny rabbits and 38 flock cameras

ON THE JUKEBOXES
"BBB"   ·   "WHER TF IS MY BBB"   ·   "AFFA"

MADE WITH
Godot Engine
Blender, and the MakeHuman base mesh (CC0) for the bodies
Flite speech synthesizer (Carnegie Mellon University) and SoX for the voices
Open Sans, the engine's font (SIL Open Font License 1.1)"""


static func full() -> String:
	var out := GAME + "\n\n\nGODOT ENGINE\nThis game uses Godot Engine, available under the following license:\n\n" + Engine.get_license_text()
	out += "\n\nTHIRD-PARTY PARTS OF THE ENGINE\n"
	for part: Dictionary in Engine.get_copyright_info():
		out += "\n" + part.name
		for piece: Dictionary in part.parts:
			for line: String in piece.copyright:
				out += "\n    (c) " + line
			out += "\n    License: " + piece.license
		out += "\n"
	var licenses := Engine.get_license_info()
	for id: String in licenses:
		out += "\n\n" + id.to_upper() + "\n\n" + licenses[id] + "\n"
	return out
