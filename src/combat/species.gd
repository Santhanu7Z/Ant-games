extends RefCounted
## Creature data and the home-safety rule. Distances in game units, times in seconds.

## The settlement. No creature may enter it, whatever it is chasing.
const HOME_CENTRE := Vector3(2, 0, -4)
const HOME_RADIUS := 14.0

## threat: the Pip level at which a fair fight begins.
## walk_ref / run_ref: ground speed at which each gait clip plays at normal rate.
const DATA := {
	&"scorpion": {
		"title": "Scorpion", "voice": 0.72, "model": "res://assets/models/creatures/scorpion.glb", "threat": 4, "xp": 90,
		"health": 150.0, "armour": 6.0, "poise": 40.0, "damage": 58.0, "knock": 6.5,
		"radius": 0.95, "walk": 1.5, "stalk": 1.9, "chase": 4.5, "turn": 3.2,
		"sight": 12.0, "fov": 150.0, "hearing": 1.0, "leash": 18.0, "patrol": 4.5,
		"reach": 2.9, "arc": 70.0, "commit": 2.7, "advance": 0.8,
		"windup": 0.85, "strike": 0.55, "impact": 0.13, "recover": 1.25, "pause": 1.1,
		"walk_ref": 1.61, "run_ref": 4.75, "gloss": 0.45,
	},
	&"spider": {
		"title": "Wolf spider", "voice": 1.35, "model": "res://assets/models/creatures/spider.glb", "threat": 2, "xp": 45,
		"health": 80.0, "armour": 2.0, "poise": 22.0, "damage": 34.0, "knock": 5.0,
		"radius": 0.8, "walk": 1.7, "stalk": 1.3, "chase": 4.9, "turn": 5.0,
		"sight": 14.0, "fov": 220.0, "hearing": 0.7, "leash": 20.0, "patrol": 5.5,
		"reach": 1.9, "arc": 80.0, "commit": 4.6, "advance": 4.4,
		"windup": 0.75, "strike": 0.55, "impact": 0.34, "recover": 1.0, "pause": 1.5,
		"walk_ref": 1.88, "run_ref": 5.6, "gloss": 0.05, "fur": 0.075, "fur_density": 640.0,
		"rests": [["abdomen", 0.75, 2.5], ["abdomen", 0.3, 2.0], ["front", 0.5, 2.3], ["legL0b", 0.0, 1.1], ["legL3b", 0.0, 1.1], ["legR3c", 0.2, 0.9]],
		"dead_eye": 1.0,
	},
	&"centipede": {
		"title": "Centipede", "voice": 1.0, "model": "res://assets/models/creatures/centipede.glb", "threat": 3, "xp": 65,
		"health": 105.0, "armour": 4.0, "poise": 30.0, "damage": 42.0, "knock": 5.5,
		"radius": 0.7, "walk": 1.6, "stalk": 2.4, "chase": 4.8, "turn": 3.6,
		"sight": 7.5, "fov": 120.0, "hearing": 1.6, "leash": 18.0, "patrol": 6.0,
		"reach": 2.1, "arc": 60.0, "commit": 3.3, "advance": 1.9,
		"windup": 0.7, "strike": 0.5, "impact": 0.17, "recover": 1.15, "pause": 0.8,
		"walk_ref": 0.92, "run_ref": 3.08, "gloss": 0.45, "chain": "seg",
		"dead_eye": 1.0, "rests": [["head", 0.35, 1.2], ["seg0", 0.2, 1.4], ["seg3", 0.0, 1.4], ["seg5", 0.0, 1.4], ["seg7", 0.0, 1.4], ["seg9", 0.0, 1.4], ["seg11", 0.0, 1.4], ["seg13", 0.0, 1.4], ["seg15", 0.0, 1.2]],
	},
}

static func of(species: StringName) -> Dictionary:
	return DATA.get(species, DATA[&"scorpion"])

static func in_home(point: Vector3, margin: float = 0.0) -> bool:
	return Vector2(point.x - HOME_CENTRE.x, point.z - HOME_CENTRE.z).length() < HOME_RADIUS + margin

## Nearest allowed ground position, with room for the creature's body.
static func keep_out_of_home(point: Vector3, margin: float = 1.5) -> Vector3:
	if not in_home(point, margin):
		return point
	var away := Vector3(point.x - HOME_CENTRE.x, 0, point.z - HOME_CENTRE.z)
	away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
	var edge := HOME_CENTRE + away * (HOME_RADIUS + margin)
	return Vector3(edge.x, point.y, edge.z)
