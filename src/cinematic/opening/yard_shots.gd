extends RefCounted
## 0-9 s: the back garden, and Juniper.
const Stage = preload("res://src/cinematic/stage.gd")

class Morning extends Stage:
	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 3.0))
		var juniper = cast("juniper")
		juniper.walk([[0, 2.4, -6.5], [5.5, 1.6, -5]]).turn(5.5, Vector3(0, 1.6, 3))
		gaze(5.5, juniper, Vector3(0, 1.6, 3))
		act(6.0, juniper, &"talk")
		focus(0.0, juniper)
