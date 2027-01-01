extends RefCounted
## What is heard in the pigeon scene, and when on its clock: id, time, effect, level, pitch and from whom.
## The music stops as the shadow comes, and the rest is wings, claws and wheels.
const Stage = preload("res://src/vehicles/pigeon_stage.gd")
const Audio = preload("res://src/audio/audio.gd")
const CUES := [
	["hush", 1.5, &"", 0.0, 1.0, "bird"],
	["pass", 2.0, &"flyby", 4.0, 0.55, "bird"],
	["w1", 2.95, &"wing_beat", -6.0, 0.9, "bird"],
	["w2", 3.75, &"wing_beat", -2.0, 0.85, "bird"],
	["w3", 4.45, &"wing_beat", 2.0, 0.75, "bird"],
	["gust", Stage.GUST + 0.02, &"wing_gust", 4.0, 1.0, "bird"],
	["wreck", Stage.CRASH, &"wreck", 3.0, 0.9, "pip"],
	["tip", Stage.CRASH + 0.25, &"tip_over", 0.0, 1.0, "pip"],
	["brakes", Stage.GUST + 0.5, &"brake", 2.0, 0.9, "onyx"],
	["land", Stage.LAND - 0.03, &"claw_land", 4.0, 1.0, "bird"],
	["coo", 7.85, &"coo", 2.0, 0.85, "bird"],
	["s1", 9.4, &"claw_step", 3.0, 1.0, "bird"],
	["s2", 10.1, &"claw_step", 4.0, 0.9, "bird"],
	["coo2", 10.35, &"coo", 2.0, 0.72, "bird"],
	["roll", 10.4, &"cart_roll", -2.0, 0.8, "onyx"],
	["snap", Stage.STRIKE - 0.02, &"bill_snap", 4.0, 1.0, "bird"],
	["rev", Stage.GO - 0.55, &"charge", 4.0, 0.9, "ember"],
	["rush", Stage.GO, &"boost", 5.0, 0.9, "ember"],
	["skid", Stage.GO + 0.02, &"drift", 2.0, 1.0, "ember"],
	["up", Stage.LIFT - 0.05, &"wing_gust", 1.0, 1.15, "bird"],
	["u2", Stage.LIFT + 0.42, &"wing_beat", 2.0, 1.0, "bird"],
	["u3", Stage.LIFT + 0.80, &"wing_beat", 0.0, 1.0, "bird"],
	["u4", Stage.LIFT + 1.19, &"wing_beat", -3.0, 1.0, "bird"],
	["u5", Stage.LIFT + 1.6, &"wing_beat", -6.0, 1.0, "bird"],
	["whoosh", Stage.GO + 1.95, &"flyby", 6.0, 1.2, "ember"],
]

static func play(stage: Stage) -> void:
	for cue: Array in CUES:
		if not stage.once("hear " + cue[0], cue[1]):
			continue
		if cue[2] == &"":
			Audio.stop_music(1.2)
			continue
		var from: Node3D = stage.bird if cue[5] == "bird" else stage.cart(cue[5])
		if from != null:
			Audio.sfx(cue[2], from.global_position, cue[3], cue[4])
