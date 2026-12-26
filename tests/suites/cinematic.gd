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
	t.check(is_equal_approx(film.duration, 150.0), "opening lasts 150 seconds")
	t.check(not pip.visible and not world.trolley.visible, "gameplay cast and trolley are off the set")
	_captions(t, film)
	var ok := true
	for i in range(film.shots.size()):
		film.seek(film.shot_start(i) + film.shots[i].len * 0.5)
		await tree.process_frame
		ok = ok and film.index == i and film.camera.current and film.camera.global_position.is_finite()
		for actor in film.stages[i].actors:
			ok = ok and actor.visible and actor.global_position.is_finite()
	t.check(ok, "every shot stages its cast")
	t.check(film.shots[-1].get("handover", false), "last shot is the handover")

	# Run up to the last frame: the picture must already be the player's own.
	# The follow camera eases out for a second or two after loading; the opening
	# gives it 150, so let it come to rest before comparing.
	for i in range(240):
		var held: Transform3D = pip.camera.global_transform
		await tree.physics_frame
		if i > 30 and held.origin.distance_to(pip.camera.global_transform.origin) < 0.00001:
			break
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
	for moment in [0.0, 9.2, 58.0, 84.0, 88.0, 112.4, 149.9]:
		film.begin()
		cleared = cleared and film.overlay._caption.text.is_empty() and is_zero_approx(film.overlay._caption.modulate.a)
		film.seek(moment)
		await tree.process_frame
		film.skip()
		clean = clean and not film.running and pip.camera.current and pip.visible and film.stages.is_empty()
		clean = clean and _look(world) == before and _visibility(world) == children and not film.overlay.visible
		await tree.process_frame
	t.check(cleared, "replays start with no stale caption")
	t.check(clean, "skipping at any time leaves nothing behind")
	t.check(ended[0] == 8, "each run completes exactly once")
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	film.begin()
	film._unhandled_input(key)
	t.check(not film.running, "Escape skips")
	world.queue_free()
	await tree.process_frame

func _timeline(t) -> void:
	var beats := {0.0: false, 16.0: false, 30.0: false, 62.0: false, 84.0: false, 88.0: false, 112.0: false, 125.0: false, 131.2: false, 134.0: false}
	var clock := 0.0
	for shot in Opening.shots():
		for beat in beats:
			if absf(clock - beat) < 0.01:
				beats[beat] = true
		clock += shot.len
	t.check(is_equal_approx(clock, 150.0), "shot lengths add up to 150 seconds")
	t.check(false not in beats.values(), "cuts fall on the shared beats")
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
		film.seek(cue[0] + cue[1] * 0.5)
		synced = synced and label.text == cue[2] and is_equal_approx(label.modulate.a, 1.0)
	t.check(synced, "all captions are visible immediately when seeking to mid-line")
	film.seek(4.0)
	film.subtitles = false
	film._process(0.01)
	t.check(label.text.is_empty() and is_zero_approx(label.modulate.a), "disabling subtitles clears the current line")
	film.subtitles = true
	film._process(0.01)
	t.check(label.text == Opening.LINES[0][2] and is_equal_approx(label.modulate.a, 1.0), "enabling subtitles restores the current line")
	film.seek(11.7)
	t.check(label.text.is_empty() and is_zero_approx(label.modulate.a), "seeking between lines leaves no previous caption")
	film.subtitles = enabled
