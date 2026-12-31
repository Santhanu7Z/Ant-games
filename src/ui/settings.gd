extends RefCounted
## Player settings, kept apart from the campaign so a new game does not reset them.
const PATH := "user://ant_games_settings.json"
const Audio = preload("res://src/audio/audio.gd")
const BUSES := ["Master", "Music", "Ambience", "SFX", "Voice"]
## Picture quality until the player picks one: High on a graphics card of its own, Medium on a
## laptop chip that shares its memory with the rest of the machine.
const AUTO := -1
const DEFAULTS := {"Master": 0.8, "Music": 1.0, "Ambience": 1.0, "SFX": 1.0, "Voice": 1.0, "sensitivity": 1.0, "quality": AUTO, "subtitles": true, "fullscreen": false, "minimap": true}
const QUALITY_NAMES := ["Low", "Medium", "High"]
## The player's own mouse speed, as built; the setting multiplies it.
var _mouse_base: float = 0.0
var values: Dictionary = DEFAULTS.duplicate()
signal changed

## Full screen belongs to the window, not to a copy of these values: F11 changes it from anywhere.
static func fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

static func set_fullscreen(on: bool) -> void:
	if on != fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

## Graphics that share the computer's memory. High there is the same garden and light, at the screen's
## own size: four times its pixels closed the game on the owner's laptop.
static func shared() -> bool:
	return RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or built_in(RenderingServer.get_video_adapter_name())

## By name, because through DirectX 12 the engine calls every chip a card of its own.
static func built_in(name: String) -> bool:
	var plain := name.replace("(TM)", "").replace("(R)", "")
	var numbered := RegEx.create_from_string("Arc +(Pro +)?[AB]\\d")
	if plain.contains("Intel"):
		return numbered.search(plain) == null
	return plain.contains("Radeon") and plain.strip_edges().ends_with("Graphics")

static func resolved(quality: int) -> int:
	if quality != AUTO:
		return quality
	return 1 if shared() or RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_CPU else 2

static func quality_name(quality: int) -> String:
	return QUALITY_NAMES[quality] if quality != AUTO else "Auto: " + QUALITY_NAMES[resolved(quality)]

func load_settings(path: String = PATH) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		for bus in BUSES:
			values[bus] = clampf(float(data.get(bus, DEFAULTS[bus])), 0.0, 1.0)
		values.sensitivity = clampf(float(data.get("sensitivity", 1.0)), 0.25, 2.5)
		values.quality = clampi(int(data.get("quality", AUTO)), AUTO, 2)
		# Before Auto existed, High was written for everybody, chosen or not.
		if values.quality == 2 and not data.has("auto"):
			values.quality = AUTO
		# High from before it was made to fit shared graphics: such a game may not have opened again.
		if values.quality == 2 and not data.has("fits") and shared():
			values.quality = AUTO
		values.fullscreen = bool(data.get("fullscreen", false))
		values.subtitles = bool(data.get("subtitles", true))
		values.minimap = bool(data.get("minimap", true))

func save_settings(path: String = PATH) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(values.merged({"auto": true, "fits": true, "fullscreen": fullscreen()}, true)))

func put(name: String, value: Variant) -> void:
	values[name] = value
	changed.emit()

## Push the values into whatever the current build supports.
func apply(player: Node, yard: Node, cinematic: Node) -> void:
	for bus in BUSES:
		Audio.set_bus_volume(StringName(bus), values[bus])
	if player != null and "mouse_sensitivity" in player:
		if _mouse_base == 0.0:
			_mouse_base = player.mouse_sensitivity
		player.mouse_sensitivity = _mouse_base * values.sensitivity
	if yard != null and "quality" in yard and int(yard.quality) != resolved(values.quality):
		yard.quality = resolved(values.quality)
	if cinematic != null and "subtitles" in cinematic:
		cinematic.subtitles = values.subtitles
