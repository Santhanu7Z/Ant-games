extends Node3D
## Plays a list of shots in the live world. Reusable: subclass it, fill `shots`
## and `lines`, then call begin(). See opening.gd for the data format.
##
## Everything is evaluated from `elapsed`, so seek() can show any moment.
const Stage = preload("res://src/cinematic/stage.gd")
const Actor = preload("res://src/cinematic/actor.gd")
const Rig = preload("res://src/cinematic/camera_rig.gd")
const Overlay = preload("res://src/cinematic/overlay.gd")
const Grade = preload("res://src/cinematic/grade.gd")
const Guard = preload("res://src/cinematic/scene_guard.gd")
const Terrain = preload("res://src/cinematic/terrain.gd")
const Audio = preload("res://src/audio/audio.gd")
const Beds = preload("res://src/environment/beds.gd")

const Breath = preload("res://src/breath.gd")

signal completed

## Shot: {id, len, stage, cam, [grade, grade_to, sun, clear, cut, handheld, dof, depth, reveal, handover, indoors]}
var shots: Array = []
## Narration: [cue, window, text]
var lines: Array = []
## Voice ids are "<voice_prefix><n>", n from 1; missing recordings are fine.
var voice_prefix: String = ""
var music: StringName = &""

## Player setting: show the narration as text.
var subtitles: bool = true

var elapsed: float = 0.0
var running: bool = false
var camera: Camera3D
var index: int = -1
var duration: float = 0.0

var overlay
var grade
var guard
var rig
var terrain
var stages: Array = []
var silent: bool = false
var _starts: Array[float] = []
var _pool: Dictionary = {}
var _taken: Dictionary = {}
var _line: int = -1
var _handover: Camera3D
var _settle: int = 0
var _gobo: Node3D
var _msaa: Viewport.MSAA = Viewport.MSAA_DISABLED

func _ready() -> void:
	rig = Rig.new()
	add_child(rig)
	camera = rig.camera
	overlay = Overlay.new()
	add_child(overlay)

func begin() -> void:
	if running:
		return
	running = true
	Beds.film = true
	elapsed = 0.0
	index = -1
	_line = -1
	_settle = 3
	_starts.clear()
	duration = 0.0
	for shot in shots:
		_starts.append(duration)
		# Keep decimal cut points exact when seeking by timecode.
		duration = roundf((duration + float(shot.len)) * 1000.0) / 1000.0
	var current := get_viewport().get_camera_3d()
	_handover = current if current != camera else null
	terrain = Terrain.new(get_parent())
	guard = Guard.new()
	guard.take(get_parent(), self, _handover)
	guard.survey(shots)
	grade = Grade.new()
	grade.capture(get_parent())
	rig.adopt(_handover, grade.attributes())
	# Build every set and cast every part now, so no shot stalls on loading.
	silent = true
	for shot in shots:
		var stage: Node3D = shot.stage.new()
		stage.seq = self
		stage.length = float(shot.len)
		stage.visible = false
		stage.process_mode = Node.PROCESS_MODE_DISABLED
		add_child(stage)
		stage.build()
		stage.enter()
		stages.append(stage)
		release_cast()
		Breath.reach(0.80 + 0.06 * stages.size() / shots.size())
		if Breath.due():
			await Breath.next(self)
	silent = Breath.on
	camera.make_current()
	# Godot 4.3 blurs the whole picture when depth of field meets MSAA.
	_msaa = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	overlay.start()
	_build_gobo()
	if Breath.on:
		_evaluate(0.0, true)
	else:
		roll()

## From the first moment, with sound. After begin() behind a loading screen, call it when that goes.
func roll() -> void:
	seek(0.0)
	index = -1
	_line = -1
	_settle = 3
	if music != &"":
		Audio.music(music, 0.0)
	_evaluate(0.0, true)

## Show the moment `t`. Sounds between here and there are not played.
func seek(t: float) -> void:
	if not running:
		return
	silent = true
	if index >= 0:
		stages[index].leave()
	index = -1
	overlay.clear_picture()
	if voice_prefix != "":
		Audio.stop_voice()
	elapsed = clampf(t, 0.0, duration - 0.001)
	_evaluate(0.0, true)
	silent = false

func skip() -> void:
	if not running:
		return
	running = false
	Beds.film = false
	if index >= 0:
		stages[index].leave()
	index = -1
	Audio.stop_voice()
	overlay.finish()
	for stage in stages:
		stage.queue_free()
	stages.clear()
	for role in _pool:
		for actor in _pool[role]:
			actor.queue_free()
	_pool.clear()
	_taken.clear()
	_gobo.queue_free()
	grade.restore()
	guard.restore()
	get_viewport().msaa_3d = _msaa
	if is_instance_valid(_handover):
		_handover.make_current()
	completed.emit()

func shot_at(t: float) -> int:
	for i in range(shots.size() - 1, -1, -1):
		if t >= _starts[i]:
			return i
	return 0

func shot_start(i: int) -> float:
	return _starts[i]

func _exit_tree() -> void:
	Beds.film = false
	# The environment resource may outlive this scene; never leave it graded.
	if running and grade != null:
		grade.restore()
		get_viewport().msaa_3d = _msaa

func _process(dt: float) -> void:
	if not running:
		return
	# The first frames after loading report the loading time as their length.
	if _settle > 0:
		_settle -= 1
		dt = minf(dt, 0.05)
	elapsed += dt
	if elapsed >= duration:
		skip()
		return
	_evaluate(dt, false)

func _evaluate(dt: float, snap: bool) -> void:
	var i := shot_at(elapsed)
	if i != index:
		_cut(i, snap)
		snap = true
	var shot: Dictionary = shots[index]
	var t := elapsed - _starts[index]
	var stage = stages[index]
	stage.advance(t, dt, snap)
	if shot.has("sun_end"):
		# Absolute time keeps the reveal identical after a seek.
		var u := smoothstep(0.0, float(shot.len), t)
		grade.aim_sun([lerpf(shot.sun[0], shot.sun_end[0], u), lerpf(shot.sun[1], shot.sun_end[1], u)], shot.cam[0][2] - shot.cam[0][1])
	grade.blend(shot.get("grade", &"none"), shot.get("grade_to", shot.get("grade", &"none")), t / float(shot.len))
	rig.frame(shot, stage, t, elapsed, dt, snap, _handover, terrain)
	overlay.frame(t, float(shot.len), shot)
	_narrate()

func _cut(i: int, snap: bool) -> void:
	var shot: Dictionary = shots[i]
	if index >= 0:
		stages[index].leave()
		if not snap and shot.has("dissolve"):
			overlay.hold_picture(get_viewport(), float(shot.dissolve))
	release_cast()
	for n in range(stages.size()):
		stages[n].visible = n == i
		stages[n].process_mode = Node.PROCESS_MODE_INHERIT if n == i else Node.PROCESS_MODE_DISABLED
	guard.clear_for(i)
	guard.shut(shot.get("indoors", false))
	if shot.get("reveal", false):
		guard.reveal()
	else:
		guard.conceal()
	grade.aim_sun(shot.get("sun", []), shot.cam[0][2] - shot.cam[0][1])
	_hang_gobo(shot)
	index = i
	stages[i].enter()

# ---- shaped shadow -----------------------------------------------------------
## `gobo` = [distance, size]: unseen foliage hung between the sun and what the
## camera first looks at, to lay a big leaf shadow across the set.
func _build_gobo() -> void:
	_gobo = Node3D.new()
	add_child(_gobo)
	for i in range(9):
		var leaf := Stage.Props.leaf_load(1.0 + 0.4 * sin(i * 2.3))
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		_gobo.add_child(leaf)
		var a := i * 2.4
		leaf.position = Vector3(cos(a), sin(a), 0) * (0.55 + 0.23 * i)
		leaf.rotation = Vector3(0.2 * sin(i), 0.3 * cos(i * 2.0), a - PI * 0.5)

func _hang_gobo(shot: Dictionary) -> void:
	_gobo.visible = shot.has("gobo") and grade.sun() != null
	if not _gobo.visible:
		return
	var toward: Vector3 = grade.sun().global_basis.z
	var at: Vector3 = shot.cam[-1][2]
	if shot.has("on"):
		at.y += terrain.height(shot.on[0], shot.on[1])
	_gobo.global_position = at + toward * shot.gobo[0] + toward.cross(Vector3.UP).normalized() * shot.gobo[1] * 1.1
	_gobo.look_at(at)
	_gobo.scale = Vector3.ONE * shot.gobo[1] # scale-ok: an unseen shadow card

# ---- cast -------------------------------------------------------------------
func cast(role: String) -> Node3D:
	if not _pool.has(role):
		_pool[role] = []
		_taken[role] = 0
	var n: int = _taken[role]
	if n >= _pool[role].size():
		var actor = Actor.new()
		actor.terrain = terrain
		actor.setup(role)
		add_child(actor)
		_pool[role].append(actor)
	_taken[role] = n + 1
	var chosen = _pool[role][n]
	chosen.reset()
	return chosen

func release_cast() -> void:
	for role in _pool:
		_taken[role] = 0
		for actor in _pool[role]:
			actor.retire()

# ---- sound ------------------------------------------------------------------
func sfx(id: StringName, at: Variant = null, volume_db: float = 0.0) -> void:
	if not silent:
		Audio.sfx(id, at, volume_db)

func ambience(id: StringName, fade: float = 2.0) -> void:
	if not silent:
		Audio.ambience(id, fade)

func _narrate() -> void:
	var now := -1
	for n in range(lines.size()):
		if elapsed >= lines[n][0] and elapsed < roundf((lines[n][0] + lines[n][1]) * 1000.0) / 1000.0:
			now = n
	# The voice fires once on entry. Caption opacity follows film time so a
	# seek or a settings change never has to restart the recording.
	if now >= 0 and now != _line and not silent and voice_prefix != "":
		Audio.voice(StringName("%s%d" % [voice_prefix, now + 1]))
	_line = now
	if now < 0 or not subtitles:
		overlay.say("")
		return
	var age: float = elapsed - lines[now][0]
	var remaining: float = lines[now][1] - age
	overlay.say(lines[now][2], smoothstep(0.0, 0.2, minf(age, remaining)))

func _unhandled_input(event: InputEvent) -> void:
	if not running:
		return
	var wants := false
	if event is InputEventKey and event.pressed and not event.echo:
		wants = event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	elif event is InputEventJoypadButton and event.pressed:
		wants = event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]
	if wants:
		get_viewport().set_input_as_handled()
		skip()
