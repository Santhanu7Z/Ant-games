extends RefCounted
## The opening: timeline, staging of every shot, skipping, and the handover.
const Opening = preload("res://src/cinematic/opening.gd")

func run(t, tree) -> void:
	_timeline(t)
	var world = load("res://world.tscn").instantiate()
	tree.root.add_child(world)
	await tree.process_frame
	world.set_process(false)
	var film = world.cinematic
	var pip = world.pip
	var before := _look(world)
	var children := _visibility(world)

	film.begin()
	t.check(film.running and film.camera.current, "opening takes the camera")
	t.check(film.duration == 150.0, "opening lasts 150 seconds")
	t.check(not pip.visible and not world.trolley.visible, "gameplay cast and trolley are off the set")
	var bella := ResourceLoader.exists("res://assets/audio/voice/opening_14.ogg")
	var matched: bool = film.voice_prefix == ("opening_" if bella else "")
	if bella:
		for i in Opening.LINES.size():
			var clip := load("res://assets/audio/voice/opening_%d.ogg" % (i + 1)) as AudioStream
			matched = matched and clip != null and absf(clip.get_length() - Opening.LINES[i][1]) < 0.01
	t.check(matched, "Bella recordings match cue durations or legacy voice is muted")
	_captions(t, film)
	var ok := true
	var lowest := INF
	for i in range(film.shots.size()):
		film.seek(film.shot_start(i) + film.shots[i].len * 0.5)
		await tree.process_frame
		ok = ok and film.index == i and film.camera.current and film.camera.global_position.is_finite()
		# Sample the final interpolated transform, including handheld impacts.
		for tick in range(roundi(film.shots[i].len * 60)):
			var at := tick / 60.0
			film.rig.frame(film.shots[i], film.stages[i], at, film.shot_start(i) + at, 0.0, true, pip.camera, film.terrain)
			var eye: Vector3 = film.camera.global_position
			lowest = minf(lowest, eye.y - film.stages[i].footing().height(eye.x, eye.z))
		for actor in film.stages[i].actors:
			ok = ok and actor.visible and actor.global_position.is_finite()
	t.check(ok, "every shot stages its cast")
	await _footing(t, film, tree)
	t.check(_moves(), "the crowd's clips are really different poses")
	t.check(lowest >= 1.0, "camera clears terrain throughout the cut (minimum %.3f)" % lowest)
	t.check(film.shots[-1].get("handover", false), "last shot is the handover")

	# Run up to the last frame: the picture must already be the player's own.
	# The follow camera eases out for a second or two after loading; the opening
	# gives it 150, so let it come to rest before comparing. The film waits: the
	# last shot is shorter than that and would run out.
	film.set_process(false)
	for i in range(240):
		var held: Transform3D = pip.camera.global_transform
		await tree.physics_frame
		if i > 30 and held.origin.distance_to(pip.camera.global_transform.origin) < 0.00001:
			break
	film.set_process(true)
	film.seek(film.duration - 0.1)
	await tree.process_frame
	var mine: Transform3D = film.camera.global_transform
	var theirs: Transform3D = pip.camera.global_transform
	t.check(mine.origin.distance_to(theirs.origin) < 0.001 and mine.basis.is_equal_approx(theirs.basis), "opening ends exactly on the gameplay camera")
	t.check(is_equal_approx(film.camera.fov, pip.camera.fov), "opening ends on the gameplay lens")
	t.check(pip.visible, "the real Pip is on screen for the handover")
	var ended := [0]
	film.completed.connect(func(): ended[0] += 1)
	film.set_process(false)
	film.elapsed = film.duration
	film._process(0.01)
	film.set_process(true)
	t.check(ended[0] == 1 and not film.running and pip.camera.current, "opening completes once and returns control")
	t.check(_look(world) == before, "light and weather are restored")
	t.check(_visibility(world) == children, "gameplay objects are restored")

	# Skip at awkward moments: first frame, mid-dissolve, war, last instant.
	var clean := true
	var cleared := true
	var shown := func() -> Array: return world.yard.get_children().map(func(part): return part is Node3D and part.visible)
	var garden: Array = shown.call()
	var under: float = film.shot_start(film.shots.find(film.shots.filter(func(shot): return shot.id == "burrow")[0])) + 1.0
	for moment in [0.0, 9.2, under, 58.0, 84.0, 88.0, 112.4, 149.9]:
		film.begin()
		cleared = cleared and film.overlay._caption.text.is_empty() and is_zero_approx(film.overlay._caption.modulate.a)
		film.seek(moment)
		await tree.process_frame
		film.skip()
		clean = clean and not film.running and pip.camera.current and pip.visible and film.stages.is_empty()
		clean = clean and _look(world) == before and _visibility(world) == children and not film.overlay.visible
		await tree.process_frame
	t.check(cleared, "replays start with no stale caption")
	t.check(shown.call() == garden, "the garden is back after the closed set")
	t.check(clean, "skipping at any time leaves nothing behind")
	t.check(ended[0] == 9, "each run completes exactly once")
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	film.begin()
	film._unhandled_input(key)
	t.check(not film.running, "Escape skips")
	world.queue_free()
	await tree.process_frame

## Nobody hangs in the air, sinks into the ground or stands inside somebody else. The exceptions
## are on purpose: whoever is swimming, sitting, on a stair or being carried.
const HELD := {"burrow": 9, "rescue": 1, "hands": 2, "carrying": 1, "oak_stair": 9, "on_the_stair": 12, "handover": 9}
func _footing(t, film, tree) -> void:
	var loose: Array[String] = []
	var inside: Array[String] = []
	for i in film.shots.size():
		var shot: Dictionary = film.shots[i]
		for part in [0.05, 0.35, 0.65, 0.95]:
			film.seek(film.shot_start(i) + shot.len * part)
			await tree.process_frame
			var off := 0
			var cast: Array = film.stages[i].actors
			for one in cast:
				var p: Vector3 = one.global_position
				if absf(p.y - film.stages[i].footing().height(p.x, p.z)) > 0.12:
					off += 1
			if off > HELD.get(shot.id, 0):
				loose.append("%s@%.2f (%d)" % [shot.id, part, off])
			for a in cast.size():
				for b in range(a + 1, cast.size()):
					if cast[a].model.current_action() == &"fall" or cast[b].model.current_action() == &"fall":
						continue
					var gap: float = cast[a].global_position.distance_to(cast[b].global_position)
					if gap < 0.19 * (cast[a].height + cast[b].height):
						inside.append("%s@%.2f %s/%s %.2f" % [shot.id, part, cast[a].role, cast[b].role, gap])
	t.check(loose.is_empty(), "everybody stands on the ground %s" % [loose])
	t.check(inside.is_empty(), "nobody stands inside anybody %s" % [inside])

## Baking once gave every clip the same standing pose, and whole armies stood about in the battle.
func _moves() -> bool:
	var Crowd = load("res://src/cinematic/crowd.gd")
	var poses: Image = Crowd.kit("fire").materials[0].get_shader_parameter("poses").get_image()
	var rows := {}
	for clip in Crowd.CLIPS.size():
		var row: int = clip * (Crowd.FRAMES + 1) + Crowd.FRAMES / 2
		rows[str(poses.get_region(Rect2i(0, row, poses.get_width(), 1)).get_data().hex_encode().hash())] = true
	return rows.size() == Crowd.CLIPS.size()

func _timeline(t) -> void:
	var beats := {0.0: false, 16.0: false, 30.0: false, 62.0: false, 84.0: false, 88.0: false, 112.0: false, 125.0: false, 131.2: false, 134.0: false}
	var cuts := {"above_it_all": 84.0, "aftermath": 88.0, "rival_onyx": 132.4, "rival_vale": 134.0, "rival_mint": 136.6, "rival_ember": 139.6}
	var clock := 0.0
	for shot in Opening.shots():
		if shot.id == "the_fallen":
			t.check(is_equal_approx(clock + Opening.War.Fallen.HIT, 64.75), "the standard falls on the score")
		if cuts.has(shot.id) and is_equal_approx(clock, cuts[shot.id]):
			cuts.erase(shot.id)
		for beat in beats:
			if absf(clock - beat) < 0.01:
				beats[beat] = true
		clock += shot.len
	t.check(is_equal_approx(clock, 150.0), "shot lengths add up to 150 seconds")
	t.check(cuts.is_empty(), "battle and rival reveals on their marks")
	t.check(false not in beats.values(), "cuts fall on the shared beats")
	var starts := [6.0, 30.4, 42.6, 58.4, 68.4, 77.2, 89.6, 95.3, 107.9, 116.4, 124.8, 132.4, 139.6, 143.9]
	var ends := [14.12, 37.96, 48.91, 65.26, 74.71, 83.88, 94.05, 106.82, 115.33, 123.74, 131.51, 138.71, 142.85, 147.45]
	var exact := Opening.LINES.size() == starts.size()
	var words := PackedStringArray()
	for i in Opening.LINES.size():
		var cue: Array = Opening.LINES[i]
		exact = exact and cue[0] == starts[i] and is_equal_approx(cue[0] + cue[1], ends[i])
		words.append(cue[2])
	t.check(exact, "all Bella v6 start and end times")
	# UTF-8 lines joined with LF, from audio-composer 2b353f0 docs/NARRATION.md.
	t.check("\n".join(words).sha256_text() == "0c3cd7eacc0cfbd6e970a61bbf9cf96bf163b4ecdca16790f77525b5491c95b7", "approved Bella v6 text verbatim")
	var tidy := true
	var free := 0.0
	for line in Opening.LINES:
		tidy = tidy and line[0] >= free and line[2].length() / line[1] < 21.0
		free = line[0] + line[1]
	t.check(tidy and free <= 150.0, "narration never overlaps and can be read in time")

func _look(world) -> Array:
	var seen: Array = []
	for holder in world.find_children("*", "WorldEnvironment", true, false):
		var e: Environment = holder.environment
		seen.append([e.ambient_light_energy, e.ambient_light_color, e.fog_density, e.fog_light_color, e.background_energy_multiplier, e.adjustment_enabled, e.adjustment_saturation, e.adjustment_contrast, e.adjustment_color_correction])
	for sun in world.find_children("*", "DirectionalLight3D", true, false):
		seen.append([sun.light_energy, sun.light_color, sun.rotation])
	return seen

func _visibility(world) -> Array:
	var seen: Array = []
	for child in world.get_children():
		if child != world.cinematic and child is Node3D:
			seen.append([child.name, child.visible, child.process_mode])
	return seen

func _captions(t, film) -> void:
	var enabled: bool = film.subtitles
	film.subtitles = true
	var label: Label = film.overlay._caption
	var synced := true
	for cue in Opening.LINES:
		film.seek(cue[0] - 0.01)
		synced = synced and label.text.is_empty()
		film.seek(roundf((cue[0] + cue[1]) * 100.0) / 100.0)
		synced = synced and label.text.is_empty()
		film.seek(cue[0] + cue[1] * 0.5)
		synced = synced and label.text == cue[2] and is_equal_approx(label.modulate.a, 1.0)
	t.check(synced, "all captions are visible immediately when seeking to mid-line")
	film.seek(8.0)
	film.subtitles = false
	film._process(0.01)
	t.check(label.text.is_empty() and is_zero_approx(label.modulate.a), "disabling subtitles clears the current line")
	film.subtitles = true
	film._process(0.01)
	t.check(label.text == Opening.LINES[0][2] and is_equal_approx(label.modulate.a, 1.0), "enabling subtitles restores the current line")
	film.seek(14.2)
	t.check(label.text.is_empty() and is_zero_approx(label.modulate.a), "seeking between lines leaves no previous caption")
	film.subtitles = enabled
