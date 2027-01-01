extends RefCounted
## The pigeon incident as staged action: where every cart, driver and feather is at any moment.
## The cameras and the cutting are in pigeon_scene.gd, which may show a moment slowly or
## from two sides; here time simply runs, in seconds.
##
## Places are (distance, lane) as on the course, with the distance counted from the finish line.
const Course = preload("res://src/vehicles/race_course.gd")
const Pigeon = preload("res://src/vehicles/race_pigeon.gd")
const Seating = preload("res://src/vehicles/seating.gd")
const Dust = preload("res://src/vehicles/race_dust.gd")

const SHADE := 2.1          # the shadow reaches Pip
const GUST := 5.2           # the wings come down on him
const CRASH := 6.35         # and he hits the kerb
const LAND := 6.9
const STRIKE := 11.5
const GO := 15.2            # Ember's foot goes down
const LIFT := 16.45
const WON := 17.85          # she crosses the line
const END := 23.0
const PACE := 15.0          # cm a second, all of them, at the start

const FROM := -140.0        # Pip's place at 0
const PIP_LIES := Vector2(-52.0, 9.0)
const PIP_FALLS := Vector2(-54.5, 6.3)
const ONYX_STOPS := Vector2(-58.0, -1.2)
const EMBER_WAITS := Vector2(-86.0, -5.2)
const HIGH := 190.0
const HOVER := 19.0

var race: Node3D
var sim
var bird: Pigeon
var clock := 0.0
var goal := 0.0
var who := {}               # role -> racer
var _rng := RandomNumberGenerator.new()
var _done := {}             # things that happen once
var _pip: Node3D
var _onyx: Node3D
var _seat := Vector3.ZERO
var _rest := NAN
var _down: Array[Node3D] = []

func _init(new_race: Node3D) -> void:
	race = new_race
	sim = race.sim
	goal = sim.goal
	_rng.seed = 5
	for i in sim.bodies.size():
		who[sim.bodies[i].rider] = i
		race.camera._fade(race.drivers[i], 0.0)
	bird = Pigeon.new()
	race.add_child(bird)
	_pip = rider("pip")
	_onyx = rider("onyx")
	if _onyx != null:
		_seat = _onyx.position

func rider(role: String) -> Node3D:
	return race.drivers[who[role]].rider_mount().get_node_or_null("Rider") if who.has(role) else null

func cart(role: String) -> Node3D:
	return race.drivers[who[role]] if who.has(role) else null

func spot(distance: float, lane: float, up := 0.0) -> Vector3:
	return Course.point(goal + distance, lane) + Vector3.UP * up

func ahead() -> Vector3:
	return Course.tangent(goal - 50.0)

## A driver's head, for the lens and for others to look at.
func face(model: Node3D) -> Vector3:
	return model.skeleton.global_transform * (model.skeleton.get_bone_global_pose(model.skeleton.find_bone("head")).origin + Vector3(0, 0.18, 0))

func once(id: String, after: float) -> bool:
	if clock < after or _done.has(id):
		return false
	_done[id] = true
	return true

static func ramp(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

func run(dt: float) -> void:
	clock += dt
	_drive(dt)
	_fly()
	_act(dt)

# -- the carts ----------------------------------------------------------------
## Distance covered by something at PACE that starts to brake at `from` and has stopped by `to`.
func _brake(from: float, to: float) -> float:
	if clock <= from:
		return PACE * clock
	var t := minf(clock, to) - from
	return PACE * (from + t - t * t / (2.0 * (to - from)))

func _drive(dt: float) -> void:
	# Pip, until the gust has him.
	var u := clampf((clock - GUST) / (CRASH - GUST), 0.0, 1.0)
	var d := FROM + PACE * minf(clock, GUST)
	if u <= 0.0:
		_cart("pip", d, 0.6 * sin(clock * 0.9), 0.02 * cos(clock * 0.9), 0.0, 0.0, PACE, dt)
	else:
		var out := 1.0 - pow(1.0 - u, 1.6)
		var settle := exp(-(clock - CRASH) * 7.0) * sin((clock - CRASH) * 24.0) * 0.16 if u >= 1.0 else 0.0
		_cart("pip", lerpf(FROM + PACE * GUST, PIP_LIES.x, out), lerpf(0.0, PIP_LIES.y, out), -2.3 * u, -lerpf(0.0, 1.46 + TAU, pow(u, 1.15)) + settle,
			6.4 * sin(u * PI) * (1.0 - 0.25 * u) + _lying() * u, PACE * (1.0 - u), dt)
	# Onyx is right behind. He stands on his brakes and slides to a halt under the bird.
	var skid := ramp(GUST + 0.15, LAND + 0.3, clock)
	var back := 1.9 * ramp(10.35, 11.25, clock)
	var stopped := ONYX_STOPS.x - (FROM - 12.0 + _brake_sum(GUST + 0.1, LAND + 0.4))
	_cart("onyx", FROM - 12.0 + _brake(GUST + 0.1, LAND + 0.4) + stopped * ramp(0.0, GUST, clock) - back, lerpf(3.2, ONYX_STOPS.y, ramp(3.6, LAND, clock)),
		0.34 * skid * (1.0 - 0.7 * ramp(LAND, LAND + 0.5, clock)) + 0.05 * ramp(10.3, 11.2, clock), 0.0, 0.0, (PACE if clock < GUST else PACE * (1.0 - skid)) - 2.4 * sin(clampf((clock - 10.35) / 0.9, 0, 1) * PI), dt)
	# The rest pull up further back.
	for other in [["mint", -27.0, 4.6, 0.35], ["vale", -34.0, -1.0, 0.5]]:
		if who.has(other[0]):
			_cart(other[0], FROM + other[1] + _brake(GUST + other[3], LAND + other[3]), other[2], -0.12 * ramp(GUST, LAND, clock), 0.0, 0.0, PACE * (1.0 - ramp(GUST, LAND, clock)), dt)
	_ember(dt)

## How far to lift his cart for it to lie on its side on the road, whatever he has built.
func _lying() -> float:
	if is_nan(_rest):
		var flat := Basis(Vector3.BACK, -1.46)
		var node := cart("pip")
		var low := 0.0
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh == null or mesh.top_level or not mesh.is_visible_in_tree() or _pip.is_ancestor_of(mesh):
				continue
			var here: Transform3D = node.global_transform.affine_inverse() * mesh.global_transform
			var box: AABB = mesh.get_aabb()
			for corner in 8:
				var at: Vector3 = here * box.get_endpoint(corner)
				# The mast gives; wheels and body carry it.
				if at.y < 3.2:
					low = minf(low, (flat * at).y)
		_rest = -low - 1.0 + flat.y.y - 0.12
	return _rest

func _brake_sum(from: float, to: float) -> float:
	return PACE * (from + to) * 0.5

func _ember(dt: float) -> void:
	if not who.has("ember"):
		return
	var start := EMBER_WAITS.x - _brake_sum(GUST + 0.25, LAND + 0.3)
	var d := start + _brake(GUST + 0.25, LAND + 0.3)
	var lane := EMBER_WAITS.y
	var speed := PACE * (1.0 - ramp(GUST, LAND, clock))
	var t := clock - GO
	var yaw := 0.0
	var squat := 0.0
	if t > 0.0:
		# Under way in a second, past the cart nobody is in, under the wing, and home.
		d += charge(t)
		speed = (charge(t + 0.02) - charge(t)) / 0.02
		lane = lerpf(EMBER_WAITS.y, -6.1, ramp(0.5, 1.2, t))
		lane = lerpf(lane, -2.0, ramp(1.55, 2.4, t))
		yaw = 0.14 * sin(clampf(t / 1.1, 0.0, 1.0) * TAU) - 0.16 * sin(clampf((t - 1.5) / 0.9, 0.0, 1.0) * PI)
		squat = 0.10 * exp(-t * 1.6)
	var body = sim.bodies[who.ember]
	# Wheels already turning on the spot before they bite.
	body.spin_up = ramp(-0.75, -0.2, t) * (1.0 - ramp(0.1, 0.9, t))
	body.boost = 1.0 if t > -0.05 and clock < WON + 1.2 else 0.0
	_cart("ember", d, lane, yaw, 0.0, 0.0, speed, dt, squat)

static func charge(t: float) -> float:
	const TOP := 40.0
	const RISE := 1.1
	return TOP * (t * t / (2.0 * RISE) if t < RISE else t - RISE * 0.5)

## yaw: + turns right. tilt: over on its side about its own length.
func _cart(role: String, distance: float, lane: float, yaw: float, tilt: float, up: float, speed: float, dt: float, squat := 0.0) -> void:
	var i: int = who[role]
	var node := cart(role)
	var body = sim.bodies[i]
	var along := Course.tangent(goal + distance)
	var turned := Basis(Vector3.UP, atan2(-along.x, -along.z) - yaw) * Basis(Vector3.RIGHT, squat) * Basis(Vector3.BACK, tilt)
	var at := spot(distance, lane, up)
	if tilt != 0.0:      # about the middle of the cart and not its wheels
		at += Vector3.UP * 1.0 - turned.y * 1.0
	node.global_transform = Transform3D(turned, at)
	node.wheels_down = absf(tilt) < 0.1
	body.distance = goal + distance
	body.lane = lane
	body.speed = absf(speed)
	body.height = at.y
	body.airborne = absf(tilt) > 0.1
	var braking := 0.0
	if clock > GUST and clock < LAND + 0.4 and role != "pip" and speed > 0.5:
		braking = 1.0
	body.drifting = false
	body.surface = Course.Surface.DUST if braking > 0.0 or body.spin_up > 0.1 else Course.Surface.STONE
	var bob := sin(distance * 3.7 + i) * 0.010 * minf(absf(speed), 15.0) / 15.0
	node.race_pose(-yaw * 0.5, 0.0, -0.05 * braking, bob, speed, braking, dt, 1.0, 0.3)
	race._dust.follow(i, node.global_transform, -turned.z, body)

# -- the bird -----------------------------------------------------------------
func _fly() -> void:
	var forward := ahead()
	var right := forward.cross(Vector3.UP)
	var sun := Vector3(bird.sun.x, maxf(0.30, bird.sun.y), bird.sun.z).normalized()
	var feet := ONYX_STOPS.x + Pigeon.REACH
	var base := spot(feet + 9.0, ONYX_STOPS.y)
	if clock < GUST:
		# Its shadow runs down the road to Pip and stays on him, growing sharp.
		var near := ramp(0.6, SHADE, clock)
		var down := clampf((clock - 1.0) / (GUST - 1.0), 0.0, 1.0)
		var pip_d := FROM + PACE * clock
		var place := spot(pip_d + lerpf(95.0, lerpf(3.0, 12.0, ramp(3.6, GUST, clock)), near), 0.0)
		var up := HOVER + (HIGH - HOVER) * (1.0 - pow(down, 1.5))
		var flare := ramp(4.25, 5.0, clock)
		var at := (place + sun * up / sun.y).lerp(place + Vector3.UP * up, ramp(3.7, 4.9, clock))
		var beat: float = lerpf(Pigeon.LEVEL, Pigeon.RAISED, flare)
		bird.perform(at, -forward, lerpf(-0.75, 0.28, flare), 0.45 * sin(ramp(1.5, 4.4, clock) * PI),
			{"wings": beat, "sweep": 0.85 * ramp(2.2, 3.0, clock) * (1.0 - flare), "neck": 0.75 * flare, "talons": flare, "gape": 0.2 + 0.6 * flare})
		bird.visible = clock > 0.5
		return
	if clock < LIFT:
		var t := clock - GUST
		var down := ramp(0.55, LAND - GUST, t)
		var step := ramp(9.05, 9.45, clock) * 0.5 + ramp(9.75, 10.15, clock) * 0.5
		var stride := sin(ramp(9.05, 9.45, clock) * PI) - sin(ramp(9.75, 10.15, clock) * PI)
		var place := base.lerp(spot(feet, ONYX_STOPS.y), step)
		var hang := spot(FROM + PACE * GUST + 13.0, 0.0, HOVER).lerp(base + Vector3.UP * (Pigeon.STAND + 6.0), ramp(0.0, 0.9, t))
		var at := hang.lerp(place, down)
		# Two strokes: the one that throws Pip, and one to set itself down.
		var strokes := t * 1.9
		var wings := Pigeon.BEAT_FROM + fposmod(strokes, 1.0) * Pigeon.BEAT_LENGTH
		var fold := ramp(LAND - 0.1, LAND + 0.7, clock)
		if clock > LAND - 0.25:
			wings = lerpf(Pigeon.RAISED, Pigeon.LEVEL, fold)
		# It looks him over, first with one eye and then with the other.
		var glance := 0.85 * ramp(7.7, 7.95, clock) - 1.6 * ramp(8.55, 8.75, clock) + 0.75 * ramp(10.2, 10.45, clock)
		var aim := ramp(10.75, 11.1, clock)
		var rear := ramp(11.0, STRIKE - 0.16, clock) * (1.0 - ramp(STRIKE - 0.14, STRIKE, clock))
		var peck := ramp(STRIKE - 0.14, STRIKE, clock) * (1.0 - ramp(STRIKE + 0.12, STRIKE + 0.55, clock))
		var held := ramp(STRIKE + 0.3, STRIKE + 0.9, clock)
		var gulp := held * 0.10 * sin((clock - STRIKE) * 5.0) * (1.0 - ramp(13.2, 14.0, clock))
		var crouch := ramp(LIFT - 0.55, LIFT - 0.05, clock)
		var bow := 0.5 * (step * (1.0 - step) * 4.0) + 0.55 * aim * (1.0 - ramp(STRIKE, STRIKE + 0.5, clock))
		var gape := 0.75 * (1.0 - ramp(LAND, LAND + 0.3, clock)) + 1.15 * aim * (1.0 - ramp(STRIKE - 0.03, STRIKE, clock)) + 0.42 * ramp(STRIKE - 0.03, STRIKE, clock)
		if clock > LIFT - 0.5:
			wings = lerpf(Pigeon.LEVEL, Pigeon.RAISED, crouch)
			fold = 1.0 - crouch
		bird.perform(at, -forward, lerpf(0.28, 0.0, down) - peck * 0.42 + rear * 0.16 + gulp - crouch * 0.10, 0.0,
			{"wings": wings, "sweep": 1.15 * fold, "neck": lerpf(0.75, 0.12, down) + bow * (1.0 - peck) + peck * 1.15 - rear * 0.3 - held * 0.12, "talons": 1.0 - down,
			"gape": gape, "glance": glance * (1.0 - peck), "stand": ramp(LAND - 0.25, LAND, clock), "stride": stride})
		if clock >= STRIKE and not _done.has("taken") and is_instance_valid(_onyx):
			_done["taken"] = true
			bird.take(_onyx)
		bird.hold(clock - STRIKE)
		return
	# Away over the others, with him in its bill.
	var w := clock - LIFT
	var from := spot(feet, ONYX_STOPS.y, Pigeon.STAND + 0.4)
	var at := from - forward * (9.0 * w + 15.0 * w * w) + right * 5.0 * w * w + Vector3.UP * (17.0 * w + 7.0 * w * w)
	bird.perform(at, (-forward + right * 0.35 * ramp(0.3, 1.6, w)).normalized(), 0.45 * ramp(0.0, 0.3, w) - 0.2 * ramp(1.2, 2.5, w), -0.22 * ramp(0.5, 1.4, w),
		{"wings": Pigeon.BEAT_FROM + fposmod(w * 2.6, 1.0) * Pigeon.BEAT_LENGTH, "neck": -0.1, "gape": 0.42, "talons": 0.25 * (1.0 - ramp(0.2, 1.0, w))})
	bird.hold(clock - STRIKE)
	bird.visible = w < 5.0

# -- the drivers ----------------------------------------------------------------
func _act(dt: float) -> void:
	var eye := bird.head()
	if clock < SHADE:
		_mood("pip", &"happy", null)
		_mood("onyx", &"determined", spot(0, 0, 2))
		_mood("ember", &"angry", cart("pip").global_position)
	elif clock < GUST:
		_mood("pip", &"surprised" if clock < 3.35 else &"terrified", eye if clock > 2.9 else null)
		_mood("onyx", &"surprised" if clock > 3.4 else &"determined", eye if clock > 3.4 else null)
		_mood("ember", &"surprised" if clock > 3.6 else &"angry", eye if clock > 3.6 else null)
	elif clock < STRIKE:
		# It lands; he looks straight ahead at a pair of feet, and then slowly up.
		var fear := ramp(7.9, 8.5, clock)
		_mood("onyx", &"surprised" if clock < 7.95 else &"terrified", bird.global_position.lerp(eye, fear) - Vector3.UP * 7.0 * (1.0 - fear))
		if is_instance_valid(_onyx):
			_onyx.set_pupils(1.0 - 0.42 * fear)
			_onyx.position = _seat + Vector3(sin(clock * 57.0), sin(clock * 71.0), 0) * 0.011 * fear     # he shakes
		_mood("ember", &"afraid", eye)
	for role in ["mint", "vale"]:
		_mood(role, &"neutral" if clock < 3.8 else &"afraid", null if clock < 3.8 else eye)
	if once("recoil", LAND + 0.1):
		_upper("onyx", &"hurt")
	if once("arms", 10.55):
		_upper("onyx", &"hurt")
	# Ember: the bird, then the line with nobody on it, then her foot.
	if clock >= STRIKE:
		if clock < 13.95:
			_mood("ember", &"afraid", eye)
		elif clock < 14.65:
			_mood("ember", &"surprised", spot(20, 0, 4))
		elif clock < WON + 0.5:
			_mood("ember", &"determined", spot(40, -2, 1.5))
		else:
			_mood("ember", &"happy", null)
	_throw(dt)
	_debris(dt)

func _mood(role: String, mood: StringName, at: Variant) -> void:
	var model := _pip if role == "pip" else rider(role)
	if is_instance_valid(model) and model.has_method("set_expression"):
		model.set_expression(mood)
		model.look_at_point(at)

## Arms and face act while the legs stay in the seat.
func _upper(role: String, action: StringName) -> void:
	var model := rider(role)
	if is_instance_valid(model) and model.has_method("act_seated"):
		model.act_seated(action)

## Pip stays with his cart through the air, and comes out of it when it stops.
func _throw(_dt: float) -> void:
	if not is_instance_valid(_pip) or clock < CRASH:
		return
	var along := Basis(Vector3.UP, atan2(-ahead().x, -ahead().z))
	if once("out", CRASH):
		var size := _pip.global_basis.get_scale()
		_pip.reparent(race)
		_pip.scale = size   # scale-ok: keeps the size he had in the cart
		_pip.play_action(&"fall")
	var u := clampf((clock - CRASH) / 0.55, 0.0, 1.0)
	if clock < 11.3:
		var from := spot(PIP_LIES.x, PIP_LIES.y, 1.5)
		_pip.global_position = from.lerp(spot(PIP_FALLS.x, PIP_FALLS.y), u) + Vector3.UP * 1.6 * sin(u * PI)
		_pip.global_basis = along * Basis(Vector3.UP, 2.2 - u * 1.3) * Basis(Vector3.RIGHT, (1.0 - u) * -2.4)
	else:
		if once("up", 11.3):
			_pip.play_action(&"idle")
		var to := bird.global_position - _pip.global_position
		if clock > LIFT + 0.9:
			to = cart("onyx").global_position - _pip.global_position
		var want := Basis(Vector3.UP, atan2(-to.x, -to.z))
		_pip.global_basis = Basis(_pip.global_basis.orthonormalized().get_rotation_quaternion().slerp(want.get_rotation_quaternion(), minf(1.0, _dt * 3.0)))
		_pip.global_position = spot(PIP_FALLS.x, PIP_FALLS.y)
	if clock < 11.7:
		_mood("pip", &"terrified", null)
	elif clock < LIFT + 1.2:
		_mood("pip", &"terrified" if clock < 12.9 else &"sad", bird.bill())
	else:
		_mood("pip", &"sad", cart("onyx").global_position + Vector3.UP * 0.6)

# -- dust and down -----------------------------------------------------------
func _debris(dt: float) -> void:
	var forward := ahead()
	if once("gust", GUST + 0.08):
		race._dust.gust(bird.global_position, forward, 2.8)
	if once("crash dust", CRASH):
		race._dust.burst(spot(PIP_LIES.x, PIP_LIES.y), 1.4)
		race._dust.burst(spot(PIP_LIES.x - 1.5, PIP_LIES.y - 1.0), 1.0)
	if once("land dust", LAND - 0.02):
		for side in [-1.0, 1.0]:
			race._dust.burst(spot(ONYX_STOPS.x + Pigeon.REACH + 9.0, ONYX_STOPS.y + side * 2.6), 1.7)
	if once("launch dust", GO - 0.3):
		race._dust.burst(cart("ember").global_position - forward * 1.4, 0.4)
	if once("lift dust", LIFT + 0.05):
		race._dust.gust(bird.global_position, -forward, 1.8)
	if once("down", STRIKE + 0.1):
		for i in 7:
			_feather(bird.bill() + Vector3(_rng.randf_range(-3, 3), _rng.randf_range(2, 9), _rng.randf_range(-3, 3)), 1.2)
	if once("feather", 18.6):
		_feather(spot(ONYX_STOPS.x - 1.6, ONYX_STOPS.y - 0.3, 6.2), 1.9, 1.7)      # into the empty seat
	for i in _down.size():
		var bit := _down[i]
		if bit.position.y <= bit.get_meta("floor"):
			continue
		var t := clock * 2.1 + i * 1.7
		bit.position += Vector3(cos(t) * 1.5, -1.25 - 0.5 * sin(t * 2.0), sin(t * 0.8) * 0.8) * dt
		bit.rotation = Vector3(0.45 * sin(t), bit.rotation.y + dt * 0.5, 0.75 * cos(t))

func _feather(at: Vector3, length: float, above := 0.12) -> void:
	var bit := MeshInstance3D.new()
	bit.mesh = Dust._scrap()
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("#a9a8ab")
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	white.backlight_enabled = true
	white.backlight = Color(0.5, 0.46, 0.4)
	bit.material_override = white
	race.add_child(bit)
	bit.global_position = at
	bit.scale = Vector3.ONE * length   # scale-ok: down and breast feathers, 2 to 3 cm
	bit.set_meta("floor", spot(ONYX_STOPS.x, 0.0).y + above)
	_down.append(bit)

## Everybody where the scene leaves them, and the race theirs again.
func leave() -> void:
	if is_instance_valid(_pip) and _pip.get_parent() != race.drivers[0].rider_mount():
		_pip.reparent(race.drivers[0].rider_mount())
		_pip.transform = Transform3D.IDENTITY
		_pip.name = "Rider"
		Seating.settle(race.drivers[0], _pip)
	if is_instance_valid(_onyx) and not _done.has("taken"):
		_onyx.get_parent().remove_child(_onyx)
		_onyx.queue_free()
	for role in who:
		var model := rider(role)
		if is_instance_valid(model) and model.has_method("set_expression"):
			model.set_expression(&"sad" if role == "pip" else &"neutral")
			model.look_at_point(null)
	bird.queue_free()
	for bit in _down:
		bit.queue_free()
	_down.clear()
