extends RefCounted
## Static audio facade. Safe to call from anywhere and at any time: before the tree
## is ready, in headless runs (silent) and with ids whose files are missing (ignored).
## Ids are listed in docs/ARCHITECTURE.md. The work happens in audio_director.gd.
const Director = preload("res://src/audio/audio_director.gd")
const Mix = preload("res://src/audio/audio_mix.gd")

static var _director: Node = null
## Tests and offline capture may force real playback in a headless run.
static var play_when_headless: bool = false

## Crossfade to a cue. The current cue keeps playing if it is asked for again.
## Victory and defeat lead back into `explore` by themselves; asking for `explore`
## while one is sounding waits for it to finish. `from` starts part-way in, in seconds.
static func music(id: StringName, fade: float = 1.5, from: float = 0.0) -> void:
	var node = _get_director()
	if node:
		node.play_music(id, fade, from)

static func stop_music(fade: float = 1.5) -> void:
	var node = _get_director()
	if node:
		node.stop_music(fade)

## Crossfade to a looping bed. An empty id fades to silence.
static func ambience(id: StringName, fade: float = 2.0) -> void:
	var node = _get_director()
	if node:
		node.play_ambience(id, fade)

## Play a one-shot; pass a world position (Vector3) for positional sound.
static func sfx(id: StringName, at: Variant = null, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var node = _get_director()
	if node:
		node.play_sfx(id, at, volume_db, pitch)

## Attach a looping effect (`cart_roll`) to a Node3D. Returns the player so its owner can
## drive `volume_db` and `pitch_scale`, or null when silent. It is freed with its parent.
static func loop_on(node: Node3D, id: StringName, volume_db: float = 0.0) -> AudioStreamPlayer3D:
	var director = _get_director()
	return director.loop_on(node, id, volume_db) if director else null

## Speak a line, e.g. voice(&"opening_1"). Cuts off the previous line and ducks the
## music while it sounds. Returns its length in seconds, or 0 if there is no recording.
static func voice(id: StringName) -> float:
	var stream = Mix.stream("voice", id)
	if stream == null:
		return 0.0
	var node = _get_director()
	if node:
		node.play_voice(stream)
	return stream.get_length()

static func stop_voice() -> void:
	if is_instance_valid(_director):
		_director.stop_voice()

## bus: Master, Music, Ambience, SFX or Voice. linear: 0 (mute) to 1 (as mixed).
static func set_bus_volume(bus: StringName, linear: float) -> void:
	Mix.set_volume(bus, linear)

static func get_bus_volume(bus: StringName) -> float:
	return Mix.get_volume(bus)

## The music cue asked for most recently, or an empty name.
static func current_music() -> StringName:
	return _director.music_id if is_instance_valid(_director) else &""

static func current_ambience() -> StringName:
	return _director.ambience_id if is_instance_valid(_director) else &""

static func _get_director() -> Node:
	if is_instance_valid(_director):
		return null if _director.is_queued_for_deletion() else _director
	var tree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	Mix.setup()
	_director = Director.new()
	_director.name = "AudioDirector"
	_director.silent = DisplayServer.get_name() == "headless" and not play_when_headless
	# Deferred: the root may be busy adding the scene that is calling us.
	tree.root.add_child.call_deferred(_director)
	return _director
