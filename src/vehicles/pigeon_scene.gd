extends Node
## The pigeon incident, shot by shot. pigeon_stage.gd says what happens; this says from
## where it is seen, for how long and how fast. The race stands still until it is over.
##
## A shot: the moment it starts at, seconds on the screen, speed of time, and a function giving
## [eye, aim, lens, roll, and which way is up if it is not up] for its share 0..1. Times of neighbouring shots may overlap: the same moment
## from two sides.
const Stage = preload("res://src/vehicles/pigeon_stage.gd")
const Cues = preload("res://src/vehicles/pigeon_cues.gd")
const FADE := 0.7

signal done

var race: Node3D
var stage: Stage
var camera := Camera3D.new()
var shot := -1
var time := 0.0             # seconds on the screen, in this shot
var _shots: Array = []
var _lens := CameraAttributesPractical.new()
var _light := OmniLight3D.new()       # a soft bounce on the faces that the bird stands over
var _veil := ColorRect.new()
var _shake := 0.0
var _clock := 0.0
var _over := false

func begin(new_race: Node3D) -> void:
	race = new_race
	name = "PigeonScene"
	stage = Stage.new(race)
	camera.near = 0.06
	camera.far = 400.0
	camera.environment = race.camera.environment
	race.add_child(camera)
	_light.light_color = Color(1.0, 0.82, 0.62)
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	_light.light_specular = 0.3
	_light.shadow_enabled = false
	race.add_child(_light)
	var layer := CanvasLayer.new()
	layer.layer = 7
	add_child(layer)
	_veil.color = Color(0, 0, 0, 0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)
	_shots = [
		# id, from, seconds, speed, far blur from (0 none), function
		["lead", 0.0, 2.9, 0.9, 0.0, _lead],
		["shadow", 2.3, 1.7, 0.62, 0.0, _shadow],
		["pip looks up", 2.75, 1.6, 0.62, 9.0, _pip_looks],
		["stoop", 3.55, 2.5, 0.63, 0.0, _stoop],
		["gust", 5.08, 2.2, 0.30, 0.0, _gust],
		["in the air", 5.55, 2.6, 0.27, 12.0, _airborne],
		["crash", 6.18, 1.0, 0.75, 0.0, _crash],
		["landing", 6.55, 2.2, 0.65, 0.0, _landing],
		["onyx", 7.5, 2.6, 0.50, 9.0, _onyx_face],
		["the eye", 8.25, 1.9, 0.62, 30.0, _bird_eye],
		["nowhere to go", 9.0, 2.5, 0.84, 0.0, _profile],
		["onyx cowers", 10.35, 1.5, 0.52, 8.0, _cower],
		["the bill", 11.05, 1.1, 0.40, 0.0, _bill],
		["dark", 11.5, 0.5, 0.2, 0.0, _bill],
		["pip sees", 11.62, 2.2, 0.62, 9.0, _pip_sees],
		["taken", 12.3, 2.4, 0.75, 0.0, _taken],
		["ember", 13.45, 2.5, 0.62, 9.0, _ember_face],
		["foot down", 14.72, 1.1, 0.68, 0.0, _foot_down],
		["blitz", 15.5, 1.1, 0.72, 0.0, _blitz],
		["under the wing", 16.5, 2.5, 0.31, 0.0, _under],
		["line", 17.3, 1.9, 0.62, 0.0, _line],
		["away", 17.6, 1.9, 0.65, 0.0, _away],
		["empty cart", 18.9, 4.2, 0.95, 0.0, _empty],
	]
	if "--ant-game-test" in OS.get_cmdline_user_args():
		seed(3)
	_cut(0)

func length() -> float:
	return _shots.reduce(func(sum, s): return sum + s[2], 0.0)

## Headless tests and stills move it by hand.
func advance(real: float) -> void:
	if _over:
		return
	_clock += real
	time += real
	while time >= _shots[shot][2]:
		if shot == _shots.size() - 1:
			finish()
			return
		time -= _shots[shot][2]
		_cut(shot + 1)
	var s: Array = _shots[shot]
	# Small steps, so that what springs and falls does so alike at any picture rate.
	var to: float = s[1] + time * s[3]
	while stage.clock < to - 0.0001:
		stage.run(minf(1.0 / 60.0, to - stage.clock))
	Cues.play(stage)
	_look(time / s[2], real)
	# Ants, cloth and dust keep the same slow time as the bird.
	Engine.time_scale = s[3]

func _process(delta: float) -> void:
	advance(minf(delta / maxf(0.01, Engine.time_scale), 0.1))

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		Engine.time_scale = 1.0

func _cut(to: int) -> void:
	shot = to
	_shake = 0.0
	# A cut may go back a little. Everything but dust and springs is placed by the clock alone.
	stage.clock = minf(stage.clock, _shots[shot][1])
	if stage.clock < _shots[shot][1] - 1.5:
		stage.clock = _shots[shot][1] - 1.5
	while stage.clock < _shots[shot][1] - 0.0001:
		stage.run(minf(1.0 / 60.0, _shots[shot][1] - stage.clock))
	stage.run(0.0)
	var blur: float = _shots[shot][4]
	camera.attributes = _lens if blur > 0.0 and _fine() else null
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_far_distance = blur
	_lens.dof_blur_far_transition = blur * 3.0
	_lens.dof_blur_amount = 0.05
	_light.light_energy = 0.0
	_look(0.0, 0.0)
	camera.make_current()

func _fine() -> bool:
	return get_viewport() != null and get_viewport().msaa_3d != Viewport.MSAA_DISABLED

func _look(u: float, real: float) -> void:
	var v: Array = _shots[shot][5].call(u)
	var eye: Vector3 = v[0]
	eye.y = maxf(eye.y, stage.spot(-50, 0).y + 0.22)
	_shake = maxf(0.0, _shake - real * 1.7)
	for blow: Array in [[Stage.CRASH, 0.9], [Stage.LAND, 1.0], [Stage.GUST + 0.25, 0.8], [Stage.GO + 1.9, 0.5], [9.45, 0.5], [10.15, 0.6], [Stage.LIFT + 0.15, 0.7]]:
		if stage.clock >= blow[0] and stage.clock - real * _shots[shot][3] < blow[0]:
			_shake = maxf(_shake, blow[1])
	var far := eye.distance_to(v[1])
	var sway := Vector3(sin(_clock * 0.9) + sin(_clock * 1.7) * 0.4, sin(_clock * 1.1 + 2.0), 0) * 0.004
	var jar := Vector3(sin(_clock * 61.0), sin(_clock * 73.0 + 1.0), 0) * _shake * _shake * 0.022
	var aim: Vector3 = v[1]
	camera.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(aim, v[4] if v.size() > 4 else Vector3.UP)
	camera.global_basis = camera.global_basis * Basis(Vector3.BACK, v[3]) * Basis.from_euler(Vector3(sway.y + jar.y, sway.x + jar.x, jar.x * 0.5))
	camera.fov = v[2]
	if real >= 0.0 and far < 9.0 and _light.light_energy > 0.0:
		_light.global_position = eye.lerp(aim, 0.35) + Vector3.UP * 0.6
	var dark := 0.0
	if _shots[shot][0] == "dark":
		dark = 1.0
	elif shot == _shots.size() - 1:
		dark = smoothstep(1.0 - FADE / _shots[shot][2], 1.0, u)
	_veil.color.a = dark

func skip() -> void:
	finish()

func finish() -> void:
	if _over:
		return
	_over = true
	Engine.time_scale = 1.0
	stage.leave()
	camera.queue_free()
	_light.queue_free()
	done.emit()

# -- the shots ------------------------------------------------------------------
## distance from the finish, lane, height
func _p(d: float, lane: float, up: float) -> Vector3:
	return stage.spot(d, lane, up)

func _pip_d() -> float:
	return Stage.FROM + Stage.PACE * stage.clock

func _lead(u: float) -> Array:
	# He is winning. Everybody else is behind him, in the sun.
	var d := _pip_d()
	return [_p(d + lerpf(9.5, 4.6, smoothstep(0, 1, u)), lerpf(-4.6, -2.4, u), lerpf(1.1, 2.3, u)), _p(d - lerpf(1.2, 0.3, u), lerpf(0.7, 0.1, u), 1.9), lerpf(44.0, 38.0, u), 0.0]

func _shadow(u: float) -> Array:
	# From above: the shape on the road is larger than all of them.
	var d := _pip_d()
	return [_p(d - 30.0 + 6.0 * u, 13.0, 44.0 - 5.0 * u), _p(d + 1.0, 0.0, 0.0), 46.0, 0.06]

func _pip_looks(u: float) -> Array:
	_light.light_energy = 1.3
	var head := stage.face(stage._pip)
	var along := stage.ahead()
	var side := along.cross(Vector3.UP)
	return [head + along * lerpf(3.2, 2.2, smoothstep(0, 1, u)) - side * 1.35 - Vector3.UP * 0.1, head + Vector3.UP * 0.05, 34.0, 0.0]

func _stoop(u: float) -> Array:
	# Over his shoulder into the sun. It comes out of it.
	var d := _pip_d()
	var at := stage.bird.global_position
	var me := _p(d, 0.0, 2.0)
	var eye := _p(d - 6.5, 2.1, 1.3)
	var aim := eye + ((at - eye).normalized() * 0.72 + (me - eye).normalized() * 0.28).normalized() * 10.0
	return [eye, aim, lerpf(56.0, 72.0, smoothstep(0.35, 1.0, u)), 0.0]

func _gust(u: float) -> Array:
	# Low behind them on the left: it opens its wings over the road, and he is in front of it.
	return [_p(-70.5 + 1.5 * u, -4.6, 1.4), _p(-55.0, lerpf(0.5, 3.0, u), lerpf(8.0, 7.0, u)), 76.0, 0.03]

func _airborne(u: float) -> Array:
	# Fast to the cart, so that he stays and the garden goes round him.
	_light.light_energy = 1.0
	var frame := stage.cart("pip").global_basis.orthonormalized()
	var head := stage.face(stage._pip)
	return [head - frame.z * lerpf(2.7, 1.9, u) - frame.x * 1.25 + frame.y * 0.5, head + frame.y * 0.05, 52.0, 0.0, frame.y]

func _crash(_u: float) -> Array:
	return [_p(Stage.PIP_LIES.x - 8.0, 3.2, 0.9), _p(Stage.PIP_LIES.x - 0.5, 8.0, 1.5), 48.0, 0.05]

func _landing(u: float) -> Array:
	# The road behind Onyx, as he sees it: feet, and then all that is above them.
	var at := stage.cart("onyx").global_position
	var along := stage.ahead()
	var up := smoothstep(0.38, 0.95, u)
	return [_p(-71.5 + 1.0 * u, 1.4, 1.5), _p(-43.0, -1.2, lerpf(2.5, 13.5, up)).lerp(at + along * 8.0, 0.1), lerpf(48.0, 60.0, up), 0.0]

func _onyx_face(u: float) -> Array:
	_light.light_energy = 1.3
	var head := stage.face(stage._onyx)
	var along := stage.ahead()
	var side := along.cross(Vector3.UP)
	# His cowl is as high as his chin: look in over it, from where the bird is.
	return [head + along * lerpf(4.4, 2.3, smoothstep(0.0, 1.0, u)) - side * lerpf(1.5, 0.6, u) + Vector3.UP * lerpf(1.5, 0.95, u), head - Vector3.UP * 0.08, 33.0, 0.0]

func _bird_eye(u: float) -> Array:
	var head := stage.bird.head()
	var along := stage.ahead()
	return [head - along * 15.0 + Vector3.DOWN * 5.0 + along.cross(Vector3.UP) * lerpf(-2.0, 1.0, u), head - along * 1.0 - Vector3.UP * 0.4, 30.0 - 3.0 * u, 0.0]

func _profile(u: float) -> Array:
	# Side on and low: the whole of it, one step and another step nearer.
	return [_p(-69.0 + 2.0 * u, -10.4, 1.6), _p(-55.0, -1.2, 9.6), 70.0, 0.0]

func _cower(u: float) -> Array:
	_light.light_energy = 1.4
	var head := stage.face(stage._onyx)
	var along := stage.ahead()
	var side := along.cross(Vector3.UP)
	return [head + along * 2.5 + side * 0.8 + Vector3.UP * lerpf(0.35, 0.75, u), head - Vector3.UP * 0.05, 33.0 - 3.0 * u, 0.05]

func _bill(u: float) -> Array:
	# What he sees, last.
	var eye := stage.cart("onyx").global_position + Vector3.UP * 3.1 + stage.ahead() * 0.5
	if is_instance_valid(stage._onyx):
		stage._onyx.visible = false
	return [eye, stage.bird.head().lerp(stage.bird.bill(), 0.5), lerpf(58.0, 50.0, u), 0.0]

func _pip_sees(u: float) -> Array:
	_light.light_energy = 1.5
	if is_instance_valid(stage._onyx):
		stage._onyx.visible = true
	var head := stage.face(stage._pip)
	var to := (stage.bird.global_position - head) * Vector3(1, 0, 1)
	to = to.normalized()
	return [head + to * lerpf(2.5, 1.75, smoothstep(0, 1, u)) + to.cross(Vector3.UP) * 0.65 - Vector3.UP * 0.1, head, 33.0, 0.0]

func _taken(u: float) -> Array:
	# Past Pip: the bird lifts its head, and the seat is empty.
	return [_p(-71.5 + 1.0 * u, 8.0, 1.5), _p(-55.5, 1.2, lerpf(9.5, 13.0, smoothstep(0.1, 0.8, u))), 66.0, 0.0]

func _ember_face(u: float) -> Array:
	_light.light_energy = 0.9
	var head := stage.face(stage.rider("ember"))
	var along := stage.ahead()
	var side := along.cross(Vector3.UP)
	return [head + along * lerpf(4.0, 2.5, smoothstep(0, 1, u)) + side * lerpf(1.5, 0.6, u) - Vector3.UP * 0.2, head, 34.0, 0.0]

func _foot_down(u: float) -> Array:
	# At the back wheel. It bites and she is gone.
	return [_p(Stage.EMBER_WAITS.x - 2.6, Stage.EMBER_WAITS.y + 4.6, 0.7), _p(Stage.EMBER_WAITS.x + lerpf(0.0, 14.0, u * u), Stage.EMBER_WAITS.y + 0.2, 1.1), 56.0, -0.06]

func _blitz(u: float) -> Array:
	# Beside her, passing everybody who stopped.
	var at := stage.cart("ember").global_position
	var along := stage.ahead()
	var side := along.cross(Vector3.UP)
	return [at + along * lerpf(4.5, 1.0, u) - side * 4.6 + Vector3.UP * 1.0, at + along * lerpf(-0.5, 2.5, u) + Vector3.UP * 1.1, 66.0, 0.07]

func _under(u: float) -> Array:
	# It rises as she goes beneath its wing, and past the lens.
	var at := stage.cart("ember").global_position + Vector3.UP * 1.0
	var high := stage.bird.global_position
	return [_p(-31.0, -9.6, 1.1), at.lerp(high, 0.42 * (1.0 - smoothstep(0.45, 0.9, u))), lerpf(64.0, 58.0, u), 0.05 * u]

func _line(u: float) -> Array:
	# From the far side of the arch, and round with her.
	var at := stage.cart("ember").global_position + Vector3.UP * 1.0
	return [_p(8.0, 1.9, 0.9), at + Vector3.UP * 1.6 * (1.0 - smoothstep(0.2, 0.6, u)), lerpf(52.0, 60.0, u), 0.06 * sin(u * PI)]

func _away(u: float) -> Array:
	# Pip and the empty cart, and the bird going over them into the sky.
	var bird := stage.bird.global_position
	var eye := _p(-38.0, 8.0, 1.6)
	return [eye, _p(-58.0, 2.0, 3.0).lerp(bird, 0.62), 64.0 - 6.0 * u, 0.0]

func _empty(u: float) -> Array:
	# Nobody in it. Behind it, Pip.
	return [_p(-60.6 + 0.9 * u, -8.6 + 0.9 * u, 4.5), _p(-58.0, 1.4, 1.0), 42.0 - 4.0 * u, 0.0]
