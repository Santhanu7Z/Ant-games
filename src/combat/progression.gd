extends RefCounted
## What experience buys. One row per level; edit the numbers, not the code.

const LEVELS := [
	{"xp": 0,   "health": 100.0, "damage": 8.0,  "stamina": 100.0, "abilities": [&"sneak"]},
	{"xp": 40,  "health": 115.0, "damage": 13.0, "stamina": 110.0, "abilities": [&"charged_strike"]},
	{"xp": 100, "health": 135.0, "damage": 18.0, "stamina": 120.0, "abilities": [&"dodge_cancel"]},
	{"xp": 180, "health": 160.0, "damage": 24.0, "stamina": 130.0, "abilities": [&"quiet_step"]},
	{"xp": 280, "health": 190.0, "damage": 31.0, "stamina": 140.0, "abilities": []},
	{"xp": 400, "health": 220.0, "damage": 38.0, "stamina": 150.0, "abilities": []},
]

## For menus and tutorials.
const ABILITIES := {
	&"sneak": {"title": "Sneak", "hint": "Hold Ctrl or C to move quietly and low"},
	&"charged_strike": {"title": "Charged strike", "hint": "Hold attack, then release a heavy blow that breaks a creature's stance"},
	&"dodge_cancel": {"title": "Dodge cancel", "hint": "Dodge out of the middle of a swing"},
	&"quiet_step": {"title": "Quiet step", "hint": "Walking makes far less noise"},
}

static func level_for(xp: int) -> int:
	var level := 1
	for i in range(LEVELS.size()):
		if xp >= int(LEVELS[i].xp):
			level = i + 1
	return level

static func row(level: int) -> Dictionary:
	return LEVELS[clampi(level, 1, LEVELS.size()) - 1]

static func abilities_at(level: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in range(clampi(level, 1, LEVELS.size())):
		for ability in LEVELS[i].abilities:
			out.append(ability)
	return out

## Experience needed for the next level, or -1 at the top.
static func next_at(level: int) -> int:
	return int(LEVELS[level].xp) if level < LEVELS.size() else -1
