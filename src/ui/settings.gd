extends RefCounted
## Player settings, kept apart from the campaign so a new game does not reset them.
const PATH := "user://ant_games_settings.json"
const DEFAULTS := {"volume": 0.8, "sensitivity": 1.0, "quality": 2, "subtitles": true}
const QUALITY_NAMES := ["Low", "Medium", "High"]
var values: Dictionary = DEFAULTS.duplicate()
signal changed

func load_settings(path: String = PATH) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		values.volume = clampf(float(data.get("volume", 0.8)), 0.0, 1.0)
		values.sensitivity = clampf(float(data.get("sensitivity", 1.0)), 0.25, 2.5)
		values.quality = clampi(int(data.get("quality", 2)), 0, 2)
		values.subtitles = bool(data.get("subtitles", true))

func save_settings(path: String = PATH) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(values))

func put(name: String, value: Variant) -> void:
	values[name] = value
	changed.emit()

## Push the values into whatever the current build supports.
func apply(player: Node, yard: Node, cinematic: Node) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, values.volume)))
	AudioServer.set_bus_mute(0, values.volume <= 0.001)
	if player != null and "mouse_sensitivity" in player:
		player.mouse_sensitivity = values.sensitivity
	if yard != null and "quality" in yard and int(yard.quality) != int(values.quality):
		yard.quality = values.quality
	if cinematic != null and "subtitles" in cinematic:
		cinematic.subtitles = values.subtitles
