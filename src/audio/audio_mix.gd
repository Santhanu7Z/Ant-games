extends RefCounted
## Buses, user volumes and stream lookup.
const ROOT: String = "res://assets/audio/"
const BUSES: Array[StringName] = [&"Music", &"Ambience", &"SFX", &"Voice"]
## Bus trims applied under the player's own volume setting.
const TRIM_DB: Dictionary = {&"Master": 0.0, &"Music": 0.0, &"Ambience": 0.0, &"SFX": 0.0, &"Voice": 0.0}
const MAX_VARIANTS: int = 8

static var _volumes: Dictionary = {}
static var _ducks: Dictionary = {}
static var _cache: Dictionary = {}

static func setup() -> void:
	if not _ducks.is_empty():
		return
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	# Ducking has its own gain stage so it never disturbs the volume setting.
	for bus in [&"Music", &"Ambience", &"SFX"]:
		var gain = AudioEffectAmplify.new()
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), gain)
		_ducks[bus] = gain
	var limiter = AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)

static func set_volume(bus: StringName, linear: float) -> void:
	setup()
	var index = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	linear = clampf(linear, 0.0, 1.0)
	_volumes[bus] = linear
	AudioServer.set_bus_mute(index, linear <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)) + TRIM_DB.get(bus, 0.0))

static func get_volume(bus: StringName) -> float:
	return _volumes.get(bus, 1.0)

static func set_duck(bus: StringName, db: float) -> void:
	if _ducks.has(bus):
		_ducks[bus].volume_db = db

static func get_duck(bus: StringName) -> float:
	return _ducks[bus].volume_db if _ducks.has(bus) else 0.0

## One stream, or null if the file does not exist.
static func stream(folder: String, id: StringName) -> AudioStream:
	var path = ROOT + folder + "/" + String(id) + ".ogg"
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]

## All recordings of an effect: `<id>.ogg`, or `<id>_1.ogg`, `<id>_2.ogg` and so on.
static func variants(id: StringName) -> Array[AudioStream]:
	var key = "sfx:" + String(id)
	if not _cache.has(key):
		var found: Array[AudioStream] = []
		var single = stream("sfx", id)
		if single:
			found.append(single)
		for i in range(1, MAX_VARIANTS + 1):
			var one = stream("sfx", StringName("%s_%d" % [id, i]))
			if one == null:
				break
			found.append(one)
		_cache[key] = found
	return _cache[key]

## Streams hold engine resources; drop them before shutdown.
static func clear_cache() -> void:
	_cache.clear()
