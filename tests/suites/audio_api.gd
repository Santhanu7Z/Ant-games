extends RefCounted
const Audio = preload("res://src/audio/audio.gd")

func run(t, _tree) -> void:
	Audio.sfx(&"does_not_exist")
	Audio.sfx(&"does_not_exist", Vector3.ONE)
	Audio.stop_music(0.0)
	t.check(true, "audio facade tolerates unknown ids")
