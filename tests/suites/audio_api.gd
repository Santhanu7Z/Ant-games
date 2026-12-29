extends RefCounted
## Audio ids, import flags, the facade, and real playback logic on the dummy driver.
const Audio = preload("res://src/audio/audio.gd")
const Mix = preload("res://src/audio/audio_mix.gd")
const MUSIC: Dictionary = {"opening": false, "explore": true, "workshop": true, "race": true, "danger": true, "victory": false, "defeat": false}
const AMBIENCE: Array = ["garden", "pond", "battle"]
const SFX: Array = ["footstep", "jump", "land", "staff_swing", "hit", "hurt", "pickup", "craft", "ui_move", "ui_accept", "cart_roll", "boost",
	"sticky", "countdown", "go", "horn", "clash", "rain", "splash", "crowd", "chitter", "creature_hiss", "creature_hit"]
const REPEATED: Array = ["footstep", "staff_swing", "hit", "hurt", "clash", "chitter", "creature_hiss", "creature_hit"]
## Seconds from each narration line to the next (CUES in tools/audio/narration.py).
const LINE_WINDOWS: Array = [24.4, 12.2, 15.8, 10.0, 8.8, 12.4, 5.7, 12.6, 8.5, 8.4, 7.6, 7.2, 4.3, 6.1]

func run(t, tree) -> void:
	_check_files(t)
	_check_facade(t)
	await _check_playback(t, tree)

func _check_files(t) -> void:
	var wrong: Array = []
	for id in MUSIC:
		var stream = Mix.stream("music", id)
		if stream == null or stream.loop != MUSIC[id]:
			wrong.append(id)
	t.check(wrong.is_empty(), "every music cue exists with the right loop flag %s" % [wrong])
	var opening = Mix.stream("music", &"opening")
	t.check(opening != null and opening.get_length() >= 150.0, "opening covers the 150 second timeline")
	wrong.clear()
	for id in AMBIENCE:
		var stream = Mix.stream("ambience", id)
		if stream == null or not stream.loop:
			wrong.append(id)
	t.check(wrong.is_empty(), "every ambience exists and loops %s" % [wrong])
	wrong.clear()
	for id in SFX:
		var found = Mix.variants(id)
		if found.size() < (3 if id in REPEATED else 1) or found.any(func(s): return s.loop):
			wrong.append(id)
	t.check(wrong.is_empty(), "every effect exists, unlooped, with variants where repeated %s" % [wrong])
	var rolling = Mix.stream("sfx", &"cart_roll_loop")
	t.check(rolling != null and rolling.loop, "rolling loop exists")
	wrong.clear()
	for i in range(LINE_WINDOWS.size()):
		var line = Mix.stream("voice", StringName("opening_%d" % (i + 1)))
		if line == null or line.loop or line.get_length() > LINE_WINDOWS[i]:
			wrong.append(i + 1)
	t.check(wrong.is_empty(), "every narration line is recorded and fits its cue %s" % [wrong])
	t.check(Mix.stream("voice", StringName("opening_%d" % (LINE_WINDOWS.size() + 1))) == null, "no recordings left over from older scripts")

func _check_facade(t) -> void:
	Audio.sfx(&"does_not_exist")
	Audio.sfx(&"does_not_exist", Vector3.ONE)
	var before = Audio.current_music()
	Audio.music(&"does_not_exist")
	Audio.ambience(&"does_not_exist")
	t.check(Audio.current_music() == before, "unknown ids are ignored")
	t.check(Audio.voice(&"does_not_exist") == 0.0, "a missing voice line has no length")
	Audio.stop_music(0.0)
	Audio.music(&"race", 0.0)
	t.check(Audio.current_music() == &"race", "music cue is remembered in silent runs")
	Audio.stop_music(0.0)
	t.check(Audio.current_music() == &"", "music stops")
	var kept = Audio.get_bus_volume(&"Music")
	Audio.set_bus_volume(&"Music", 0.5)
	var index = AudioServer.get_bus_index(&"Music")
	t.check(is_equal_approx(Audio.get_bus_volume(&"Music"), 0.5) and absf(AudioServer.get_bus_volume_db(index) + 6.02) < 0.1, "bus volume is linear and reads back")
	Audio.set_bus_volume(&"Music", 0.0)
	t.check(AudioServer.is_bus_mute(index), "zero volume mutes")
	Audio.set_bus_volume(&"Music", kept)
	var present = true
	for bus in [&"Master", &"Music", &"Ambience", &"SFX", &"Voice"]:
		present = present and AudioServer.get_bus_index(bus) >= 0
	t.check(present, "all five buses exist")

func _check_playback(t, tree) -> void:
	await tree.process_frame         # let the silent director finish joining the tree
	_drop_director()
	Audio.play_when_headless = true
	Audio.music(&"race", 0.1)        # before the director is in the tree
	Audio.sfx(&"hit", Vector3(1, 0, 2))
	await tree.process_frame
	await tree.process_frame
	var node = Audio._director
	t.check(node._music != null and node._music.playing, "a cue asked for early starts once the tree is ready")
	t.check(node._world.any(func(p): return p.playing and p.position == Vector3(1, 0, 2)), "positional effect plays at its place")
	for i in range(60):
		node._last_time.clear()
		Audio.sfx(&"footstep", Vector3.ZERO)
	t.check(node._world.size() == node.WORLD_VOICES, "effects reuse a fixed pool")
	Audio.music(&"danger", 0.1)
	Audio.music(&"explore", 0.1)
	Audio.music(&"victory", 0.1)
	await tree.create_timer(0.4).timeout
	var sounding = node.get_children().filter(func(p): return p.bus == &"Music" and not p.is_queued_for_deletion())
	t.check(sounding.size() == 1 and Audio.current_music() == &"victory", "rapid changes leave one cue playing")
	Audio.music(&"explore")
	t.check(Audio.current_music() == &"victory", "explore waits for the sting to end")
	node._on_music_finished(&"victory")
	t.check(Audio.current_music() == &"explore", "the sting leads back to explore")
	node.play_voice(Mix.stream("sfx", &"crowd_1"))
	await tree.create_timer(0.5).timeout
	t.check(Mix.get_duck(&"Music") < -5.0, "music ducks under a voice")
	Audio.stop_voice()
	await tree.create_timer(1.2).timeout
	t.check(is_zero_approx(Mix.get_duck(&"Music")), "music recovers after the voice")
	var holder = Node3D.new()
	tree.root.add_child(holder)
	var rolling = Audio.loop_on(holder, &"cart_roll")
	t.check(rolling != null and rolling.playing, "rolling loop follows its owner")
	holder.free()
	Audio.play_when_headless = false
	_drop_director()
	await tree.create_timer(0.1).timeout

func _drop_director() -> void:
	if is_instance_valid(Audio._director):
		Audio._director.free()
	Audio._director = null
