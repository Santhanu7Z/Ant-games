extends Node
## Owns every player. Created on first use by the Audio facade; do not add it to scenes.
const Mix = preload("res://src/audio/audio_mix.gd")
const FLAT_VOICES: int = 8
const WORLD_VOICES: int = 24
## The same effect twice within this many milliseconds is one sound, not two.
const REPEAT_MS: int = 35
const STINGS: Array[StringName] = [&"victory", &"defeat"]
const AFTER_STING: StringName = &"explore"
const SILENT_DB: float = -60.0
## Gain on each bus while a voice line sounds.
const DUCK_DB: Dictionary = {&"Music": -9.0, &"Ambience": -5.0, &"SFX": -3.0}
const DUCK_ATTACK: float = 0.25
const DUCK_RELEASE: float = 0.9
## Pitch spread per effect; anything not listed uses DEFAULT_PITCH.
const DEFAULT_PITCH: float = 0.05
const PITCH: Dictionary = {&"footstep": 0.1, &"chitter": 0.1, &"ui_accept": 0.0, &"ui_back": 0.0, &"ui_move": 0.02, &"countdown": 0.0, &"go": 0.0, &"horn": 0.0, &"rain": 0.02}
## Distance in world units at which an effect is at its recorded level.
const DEFAULT_REACH: float = 6.0
const REACH: Dictionary = {&"footstep": 4.0, &"horn": 18.0, &"crowd": 16.0, &"go": 18.0, &"countdown": 18.0, &"clash": 9.0, &"creature_hiss": 9.0, &"boost": 8.0,
	&"wing_beat": 26.0, &"wing_gust": 40.0, &"claw_land": 26.0, &"claw_step": 20.0, &"coo": 24.0, &"bill_snap": 24.0}

var silent: bool = false
var music_id: StringName = &""
var ambience_id: StringName = &""
var _queue: Array[Callable] = []
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _voice: AudioStreamPlayer
var _flat: Array[AudioStreamPlayer] = []
var _world: Array[AudioStreamPlayer3D] = []
var _last_time: Dictionary = {}
var _last_variant: Dictionary = {}
var _after_sting: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if silent:
		set_process(false)
		return
	_voice = _new_flat(&"Voice")
	for i in range(FLAT_VOICES):
		_flat.append(_new_flat(&"SFX"))
	for i in range(WORLD_VOICES):
		var player = AudioStreamPlayer3D.new()
		player.bus = &"SFX"
		add_child(player)
		_world.append(player)
	for call in _queue:
		call.call()
	_queue.clear()

func _exit_tree() -> void:
	Mix.clear_cache()

func _process(dt: float) -> void:
	var speaking = _voice.playing
	for bus in DUCK_DB:
		var depth: float = -DUCK_DB[bus]
		var time = DUCK_ATTACK if speaking else DUCK_RELEASE
		Mix.set_duck(bus, move_toward(Mix.get_duck(bus), -depth if speaking else 0.0, depth * dt / time))

## True when the call must not go further now: silent, or kept until the players exist.
func _hold(call: Callable) -> bool:
	if silent:
		return true
	if not is_node_ready():
		_queue.append(call)
		return true
	return false

func play_music(id: StringName, fade: float, from: float) -> void:
	if id == music_id:
		return
	var stream = Mix.stream("music", id)
	if stream == null:
		return
	if id == AFTER_STING and music_id in STINGS and not silent:
		_after_sting = true
		return
	music_id = id
	_after_sting = id in STINGS
	if not _hold(_start_music.bind(id, stream, fade, from)):
		_start_music(id, stream, fade, from)

func _start_music(id: StringName, stream: AudioStream, fade: float, from: float) -> void:
	if id != music_id:
		return
	_fade_out(_music, fade)
	# Stings and the opening are written to start on their first beat.
	_music = _fade_in(stream, &"Music", 0.0 if not stream.loop else fade, from)
	_music.finished.connect(_on_music_finished.bind(id))

func _on_music_finished(id: StringName) -> void:
	if id != music_id:
		return
	music_id = &""
	if _after_sting:
		play_music(AFTER_STING, 2.5, 0.0)

func stop_music(fade: float) -> void:
	music_id = &""
	_after_sting = false
	if not silent:
		_fade_out(_music, fade)
		_music = null

func play_ambience(id: StringName, fade: float) -> void:
	if id == ambience_id:
		return
	var stream = Mix.stream("ambience", id) if id != &"" else null
	if stream == null and id != &"":
		return
	ambience_id = id
	if not _hold(_start_ambience.bind(id, stream, fade)):
		_start_ambience(id, stream, fade)

func _start_ambience(id: StringName, stream: AudioStream, fade: float) -> void:
	if id != ambience_id:
		return
	_fade_out(_ambience, fade)
	_ambience = _fade_in(stream, &"Ambience", fade, randf() * stream.get_length()) if stream else null

func play_voice(stream: AudioStream) -> void:
	if not _hold(play_voice.bind(stream)):
		_voice.stream = stream
		_voice.play()

func stop_voice() -> void:
	if _voice:
		_voice.stop()

func play_sfx(id: StringName, at: Variant, volume_db: float, pitch: float = 1.0) -> void:
	if silent:
		return
	var options = Mix.variants(id)
	if options.is_empty():
		return
	var now = Time.get_ticks_msec()
	if now - _last_time.get(id, -REPEAT_MS) < REPEAT_MS:
		return
	_last_time[id] = now
	if not is_node_ready():
		_queue.append(_start_sfx.bind(id, options, at, volume_db, pitch))
	else:
		_start_sfx(id, options, at, volume_db, pitch)

func _start_sfx(id: StringName, options: Array[AudioStream], at: Variant, volume_db: float, pitch: float = 1.0) -> void:
	# Any variant except the one heard last.
	var pick = randi() % options.size()
	if options.size() > 1 and pick == _last_variant.get(id, -1):
		pick = (pick + 1 + randi() % (options.size() - 1)) % options.size()
	_last_variant[id] = pick
	var player: Node = _free_player(_world) if at is Vector3 else _free_player(_flat)
	if at is Vector3:
		player.position = at
		_set_reach(player, id)
	var spread: float = 0.0 if String(id).ends_with("_tell") else PITCH.get(id, DEFAULT_PITCH)
	player.stream = options[pick]
	player.volume_db = volume_db
	player.pitch_scale = pitch * (1.0 + randf_range(-spread, spread))
	player.play()

func loop_on(node: Node3D, id: StringName, volume_db: float) -> AudioStreamPlayer3D:
	var stream = Mix.stream("sfx", StringName(String(id) + "_loop"))
	if silent or stream == null or not is_instance_valid(node):
		return null
	var player = AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.autoplay = true
	_set_reach(player, id)
	node.add_child(player)
	return player

func _set_reach(player: AudioStreamPlayer3D, id: StringName) -> void:
	player.unit_size = 9.0 if String(id).ends_with("_tell") else REACH.get(id, DEFAULT_REACH)
	player.max_distance = player.unit_size * 10.0
	player.max_db = 3.0

## An idle player, or the one closest to its end.
func _free_player(pool: Array) -> Node:
	var best: Node = pool[0]
	var least: float = INF
	for player in pool:
		if not player.playing:
			return player
		var left: float = player.stream.get_length() - player.get_playback_position()
		if left < least:
			least = left
			best = player
	return best

func _new_flat(bus: StringName) -> AudioStreamPlayer:
	var player = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

func _fade_in(stream: AudioStream, bus: StringName, fade: float, from: float) -> AudioStreamPlayer:
	var player = _new_flat(bus)
	player.stream = stream
	player.play(from)
	if fade > 0.0:
		player.volume_db = linear_to_db(0.001)
		var tween = player.create_tween()
		tween.tween_method(_set_level.bind(player), 0.0, 1.0, fade)
		player.set_meta("fade", tween)
	return player

func _fade_out(player: AudioStreamPlayer, fade: float) -> void:
	if not is_instance_valid(player):
		return
	if fade <= 0.0:
		player.queue_free()
		return
	# A cue still fading in keeps its current level as the starting point.
	if player.has_meta("fade"):
		player.get_meta("fade").kill()
	var start = db_to_linear(player.volume_db)
	var tween = player.create_tween()
	tween.tween_method(_set_level.bind(player), pow(start, 2.0), 0.0, fade)
	tween.tween_callback(player.queue_free)

## Equal-power curve so a crossfade keeps its loudness.
func _set_level(x: float, player: AudioStreamPlayer) -> void:
	player.volume_db = maxf(linear_to_db(sqrt(maxf(x, 0.0))), SILENT_DB)
