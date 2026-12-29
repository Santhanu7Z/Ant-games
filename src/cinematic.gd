extends "res://src/cinematic/sequencer.gd"
## The 150-second opening. The world adds it, calls begin() and waits for
## `completed`; Enter, Esc, Space or a gamepad button skips it.
## Shots and narration: cinematic/opening.gd. Staging: cinematic/opening/.
const Opening = preload("res://src/cinematic/opening.gd")

func _init() -> void:
	shots = Opening.shots()
	lines = Opening.LINES
	# A checkout with only the 13 legacy files must never speak v4 over Bella v6.
	if ResourceLoader.exists("res://assets/audio/voice/opening_14.ogg"):
		voice_prefix = "opening_"
	music = &"opening"

func _ready() -> void:
	super()
	completed.connect(_resume_sound)

func _resume_sound() -> void:
	Audio.music(&"explore", 3.0)
	Audio.ambience(&"garden", 1.5)
