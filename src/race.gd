extends Node3D
## Runs a race: input, the simulation (src/vehicles/race_sim.gd), and the
## carts, riders, dust, sound and camera that show it. Interface code reads
## `get_telemetry()`; nothing here draws text.
const Glide = preload("res://src/glide.gd")
const Cart = preload("res://src/cart.gd")
const Seating = preload("res://src/vehicles/seating.gd")
const AntModel = preload("res://src/ant_model.gd")
const Sim = preload("res://src/vehicles/race_sim.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Rivals = preload("res://src/vehicles/rival_builds.gd")
const Track = preload("res://src/vehicles/race_track.gd")
const Chase = preload("res://src/vehicles/race_camera.gd")
const Dust = preload("res://src/vehicles/race_dust.gd")
const Litter = preload("res://src/vehicles/race_litter.gd")
const WarmUp = preload("res://src/warm_up.gd")
const Pigeon = preload("res://src/vehicles/race_pigeon.gd")
const PigeonScene = preload("res://src/vehicles/pigeon_scene.gd")
const Kit = preload("res://src/vehicles/part_kit.gd")
const Build = preload("res://src/build_design.gd")
const Foley = preload("res://src/audio/foley.gd")
const Audio = preload("res://src/audio/audio.gd")
const Breath = preload("res://src/breath.gd")
const LAPS: int = Sim.LAPS
const LENGTH: float = Course.LENGTH
const RACER_ROLES = ["pip", "onyx", "ember", "mint", "vale"]
const COUNT := 3.0
signal finished(rank: int, seconds: float)
## The pigeon scene begins (true) and ends (false).
signal staged(on: bool)

var camera: Camera3D
var drivers: Array[Node3D] = []
var positions: Array[float] = []
var finish_times: Array[float] = []
var active: bool = false
var countdown: float = COUNT
var elapsed: float = 0.0
var speed: float = 0.0
var lateral: float = 0.0
var rank: int = 5
var stats: Dictionary = {}
var message: String = ""
var message_timer: float = 0.0
## What came off Pip's vehicle, as {id: count}, for collecting afterwards.
var lost_parts: Dictionary = {}
var sim: Sim
## Set before start() for the first race: the pigeon may come.
var pigeon_due: bool = false
## Also set before start().
var laps: int = LAPS
var absent: Array = []
var scene: PigeonScene       # while the pigeon has the stage
var _track: Track
var _dust: Dust
var _litter: Litter
var _said_count := 4
var _road_delay := 0.0
var _skid := 0.0
const LAUNCH_WINDOW := 0.9
const LAUNCH_BOOST := 1.3
var _revving := 0.0
var _lines := preload("res://src/ui/speed_lines.gd").new()
var _turbos := 0
const Tools = preload("res://src/vehicles/race_traps.gd")
const Forage = preload("res://src/vehicles/forage_view.gd")
var _forage: Forage
var _warning := ""

static func point(distance: float, lane: float = 0.0) -> Vector3:
	return Course.point(distance, lane)

static func tangent(distance: float) -> Vector3:
	return Course.tangent(distance)

func _ready() -> void:
	_lines.hide()
	add_child(_lines)
	Breath.begin()
	_track = Track.new()
	await Breath.add(self, _track)
	_dust = Dust.new()
	add_child(_dust)
	_litter = Litter.new()
	add_child(_litter)
	Breath.end()

func start(design: Dictionary) -> void:
	if active:
		return
	_track.start()
	sim = Sim.new(design, true, absent)
	sim.set_laps(laps)
	sim.clash.connect(_on_clash)
	sim.debris.bounced.connect(_on_debris)
	sim.took_gate.connect(_on_gate)
	sim.shed.connect(_on_shed)
	sim.spilled.connect(_on_spill)
	sim.fell.connect(_on_fall)
	sim.ambush.armed = pigeon_due
	if pigeon_due:
		Pigeon.fetch()
	sim.ambush.struck.connect(_on_pigeon)
	_forage = Forage.new()
	add_child(_forage)
	_warning = ""
	sim.traps.fired.connect(_on_fire)
	sim.traps.impact.connect(_on_impact)
	sim.traps.found.connect(_on_found)
	stats = Build.stats(design)
	active = true
	countdown = COUNT
	_said_count = 4
	elapsed = 0.0
	message = ""
	message_timer = 0.0
	lost_parts = {}
	_revving = 0.0
	_turbos = 0
	finish_times = []
	finish_times.resize(sim.bodies.size())
	finish_times.fill(-1.0)
	for i in range(sim.bodies.size()):
		var role: String = sim.bodies[i].rider
		var cart := Cart.new()
		cart.follow_enabled = false
		cart.racing = true
		cart.livery = Color("#c8402c") if i == 0 else Color(Rivals.COLOURS[role])
		add_child(cart)
		cart.set_design(sim.bodies[i].design)
		var model := AntModel.new()
		model.role = role
		cart.rider_mount().add_child(model)
		model.name = "Rider"
		Seating.settle(cart, model)
		drivers.append(cart)
	camera = Chase.new()
	add_child(camera)
	camera.current = true
	Glide.over(camera, [camera] as Array[Node3D])
	_read()
	_show(1.0 / 60.0, true)

## The bird once in a hidden picture, long before it lands.
func _rehearse(stage: Node3D) -> void:
	var bird := Pigeon.new()
	stage.add_child(bird)
	bird.visible = true

func _physics_process(dt: float) -> void:
	if not active:
		return
	if sim.ambush.armed and Pigeon.arrived():
		WarmUp.show(self, _rehearse)
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
	var steering := float(right) - float(left)
	var braking := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var throttle := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	if Input.get_connected_joypads().size() > 0:
		var stick := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(stick) > 0.15:
			steering = clampf(steering + stick, -1.0, 1.0)
		throttle = throttle or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.3
		braking = braking or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.3
	step(dt, steering, braking, throttle)

func _unhandled_input(event: InputEvent) -> void:
	if not active or event.is_echo() or not event.is_pressed():
		return
	if scene != null:
		if (event is InputEventKey and event.physical_keycode == KEY_BACKSPACE) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B):
			get_viewport().set_input_as_handled()
			scene.skip()
		return
	if (event is InputEventKey and event.physical_keycode == KEY_SPACE) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_X):
		toggle_sail()
	if (event is InputEventKey and event.physical_keycode == KEY_F) or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B):
		sabotage(Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER))

func sabotage(rear := false) -> bool:
	if not active or scene != null or countdown > 0 or not sim.traps.use(sim, 0, rear):
		return false
	_forage.show_course(sim)
	return true

## Drop or raise Pip's sail. Does nothing on a cart without one.
func toggle_sail() -> void:
	if active and not sim.bodies[0].stats.sails.is_empty():
		sim.bodies[0].sail_up = not sim.bodies[0].sail_up
		Audio.sfx(&"sail", drivers[0].global_position, -1.0, 1.05 if sim.bodies[0].sail_up else 0.8)

## Only the last uninterrupted press counts, including the partial GO frame.
func _launch(dt: float, pressed: bool) -> bool:
	_revving = _revving + minf(dt, countdown) if pressed else 0.0
	countdown = maxf(0.0, countdown - dt)
	return countdown <= 0.0 and _revving > 0.050001 and _revving <= LAUNCH_WINDOW + 0.000001

func step(dt: float, steering: float, braking: bool, throttle: bool = true) -> void:
	if not active or scene != null:
		return
	if countdown > 0.0:
		if _launch(dt, throttle and not braking):
			sim.bodies[0].boost = LAUNCH_BOOST
			Audio.sfx(&"boost")
			_say("Rocket start!")
		if ceili(countdown) < _said_count:
			_said_count = ceili(countdown)
			Audio.sfx(&"countdown" if _said_count > 0 else &"go")
		_show(dt)
		return
	elapsed += dt
	message_timer = maxf(0.0, message_timer - dt)
	var pip := sim.bodies[0]
	var in_air := pip.airborne
	var rolling := pip.trick > 0.0
	var exits := pip.wall_exits
	var cuts := pip.cuts
	var flips := pip.tricks
	var jumps := pip.launches
	var passes := pip.slingshots
	var rewards := pip.slingshots + pip.clean_landings
	sim.step(dt, steering, 1.0 if braking else 0.0, 1.0 if throttle else 0.0)
	if scene != null:
		return
	_read()
	_show(dt)
	var at := drivers[0].global_position
	drivers[0].pedals(throttle, braking, pip.speed)
	if not rolling and pip.trick > 0.0:
		Audio.sfx(&"barrel", at, 3.0)
	if in_air and not pip.airborne and not pip.fouled and not pip.down():
		Audio.sfx(&"touchdown", at)
	_road_delay -= dt
	if _road_delay <= 0.0 and pip.speed > 3.0 and not pip.airborne and not pip.down():
		if pip.wall_charge > 0.0:
			Audio.sfx(&"wall_ride", at, 3.0)
			_road_delay = 0.4
		else:
			Audio.sfx(Foley.ROAD[pip.surface], at, 0.0, 0.7)
			_road_delay = clampf(5.0 / pip.speed, 0.21, 0.42)
	if exits != pip.wall_exits or cuts != pip.cuts:
		Audio.sfx(&"boost", at, -2, 1.3)
		_dust.burst(at, 0.85, Color("#ffbe46"))
		_say("Wall launch!" if exits != pip.wall_exits else "Hairpin cut!")
	elif pip.fouled:
		var wet := pip.fouled == Course.WATER
		_dust.burst(at, 0.95, Color("#9ce5f2") if wet else Color("#ec9327"))
		Audio.sfx(&"splash" if wet else &"sap", at, 0.0, 0.84 if wet else 1.0)
		_say("Splosh!" if wet else "Stuck in sap!")
	elif jumps != pip.launches:
		Audio.sfx(&"ramp", at, 2.0)
		if pip.can_roll():
			_say("Tap brake to roll!")
	elif rewards != pip.slingshots + pip.clean_landings:
		Audio.sfx(&"boost", at, -2, 1.14)
		_dust.burst(at, 0.7, Color("#ffe981"))
		if flips != pip.tricks:
			_say("Barrel roll! Double boost!")
		else:
			_say("Slingshot!" if passes != pip.slingshots else "Stuck the landing!")
	var rush := clampf((pip.speed / maxf(pip.top, 0.01) - 0.8) / 0.5, 0.0, 1.0)
	_lines.feed(dt, maxf(rush, maxf(pip.boost, pip.draft / 0.55)), finish_times[0] >= 0.0 or pip.down())
	if finish_times[0] >= 0.0:
		active = false
		Audio.sfx(&"crowd")
		finished.emit(rank, finish_times[0])

func _read() -> void:
	positions.clear()
	for i in range(sim.bodies.size()):
		var body := sim.bodies[i]
		positions.append(body.distance)
		finish_times[i] = body.finished_at
	speed = sim.bodies[0].speed
	lateral = sim.bodies[0].lane
	rank = sim.rank_of(0)

func _show(dt: float, snap: bool = false) -> void:
	for i in range(drivers.size()):
		var body := sim.bodies[i]
		var cart := drivers[i]
		var at := Course.flat_point(body.distance, body.lane)
		at.y = body.height
		var ahead := Course.tangent(body.distance)
		var turned := Basis(Vector3.UP, atan2(-ahead.x, -ahead.z) + body.yaw_offset())
		var way := -turned.z
		# Sit on the ground's own slope; the body moves on top of it.
		turned = turned * Basis(Vector3.RIGHT, body.pitch) * Basis(Vector3.BACK, Course.bank_slope(body.distance) * 0.8 + atan(Course.wall_slope(body.distance, body.lane)))
		if body.trick > 0 and body.trick < body.ROLL_TIME:
			# Rotate about the cockpit. A wheel-level pivot buries the sail.
			var pivot := turned.y * 1.55
			var angle := TAU * smoothstep(0, body.ROLL_TIME, body.trick)
			turned *= Basis(Vector3.BACK, body.trick_side * angle)
			at += pivot - turned.y * 1.55
		var over: float = body.tilt * body.tilt * (1.35 if body.down() else 0.35)
		if over > 0.001:
			turned = turned * Basis(Vector3.BACK, -over * (body.side_off if body.fallen > 0.0 else 1.0))
			at.y += sin(over) * 1.0
		cart.global_transform = Transform3D(turned, at)
		cart.wheels_down = not body.airborne and not body.down()
		cart.race_mass = body.mass
		var bob := sin(body.distance * 3.7 + i) * 0.010 * minf(body.speed, 15.0) / 15.0 - (body.load - 1.0) * 0.05
		cart.race_pose(-body.steer * 0.42, -body.roll, body.dive * 0.05, bob, body.speed, maxf(0.0, body.dive), dt, body.sail_set, body.sail_fill)
		Seating.steer(cart.rider_mount().get_node_or_null("Rider"), body.steer)
		if Engine.get_physics_frames() % 12 == i:
			for bit in body.stats.bits:
				cart.visual().set_loose(bit.key, body.looseness(bit.key))
		_dust.follow(i, cart.global_transform, way, body)
	_forage.show_course(sim)
	var alert := sim.traps.warning(sim.bodies[0], 0)
	if alert != "" and alert != _warning:
		Audio.sfx(&"horn", drivers[0].global_position, -4.0, 1.35)
	_warning = alert
	_litter.move(dt, sim)
	_track.live(dt, sim)
	if is_instance_valid(camera):
		camera.chase(dt, sim.bodies[0], countdown, snap)
		camera.clear_view(drivers, dt)
	_skid = maxf(0.0, _skid - dt)
	if sim.bodies[0].turbos != _turbos:
		_turbos = sim.bodies[0].turbos
		Audio.sfx(&"boost", drivers[0].global_position)
		_dust.burst(drivers[0].global_position, 0.6)
		_say("Turbo!")
	if (sim.bodies[0].sliding() or sim.bodies[0].drifting) and _skid <= 0.0 and speed > 3.0:
		_skid = 0.35
		Audio.sfx(&"drift", drivers[0].global_position)

# -- things that happen -----------------------------------------------------
func _say(text: String) -> void:
	message = text
	message_timer = 1.4

func _on_debris(along: float, lane: float, closing: float) -> void:
	Audio.sfx(&"debris", Course.point(along, lane), clampf(closing - 10.0, -8.0, 1.0))

func _on_clash(a: int, b: int, strength: float) -> void:
	var at := (drivers[a].global_position + drivers[b].global_position) * 0.5
	if strength > 1.0:
		Audio.sfx(&"wreck" if strength > 4.0 else &"clash", at, linear_to_db(clampf(strength / 4.0, 0.2, 1.0)))
	_dust.burst(at, clampf(strength * 0.25, 0.2, 1.0))

func _on_gate(who: int, gate: int, gum: bool) -> void:
	_track.take(gate)
	if who != 0:
		return
	Audio.sfx(&"gum" if gum else &"honey", drivers[0].global_position)
	_say("Gum on the wheels" if gum else "Honey!")

func _on_shed(who: int, keys: Array, before: Dictionary) -> void:
	var cart = drivers[who]
	_litter.drop(cart, keys, sim.debris.pieces)
	Audio.sfx(&"cargo", cart.global_position, 8.0)
	if who == 0:
		var names := Build.Assembly.keys(before)
		for key in keys:
			var id := str(before.parts[names.find(key)].id)
			lost_parts[id] = int(lost_parts.get(id, 0)) + 1
		_say("%s came off!" % Build.Catalogue.title(str(keys[0]).get_slice("#", 0)))
	var rider: Node = cart.rider_mount().get_node_or_null("Rider")
	if rider:
		rider.get_parent().remove_child(rider)
	cart.set_design(sim.bodies[who].design)
	if rider:
		cart.rider_mount().add_child(rider)
		Seating.settle(cart, rider)

func _on_pigeon(_victim: int) -> void:
	_lines.feed(0.0, 0.0, true)
	_forage.hide()
	message_timer = 0.0
	scene = PigeonScene.new()
	add_child(scene)
	scene.done.connect(_after_pigeon)
	scene.begin(self)
	staged.emit(true)

func _after_pigeon() -> void:
	scene.queue_free()
	scene = null
	sim.ambush.settle(sim)
	_read()
	camera.make_current()
	_show(1.0 / 60.0, true)
	staged.emit(false)

func _on_found(who: int, kind: int) -> void:
	if who == 0:
		Audio.sfx(&"pickup", drivers[0].global_position, -5.0)
		Audio.sfx(Foley.TOOLS[kind], drivers[0].global_position, -3.0, 1.3)
		_say(Tools.NAMES[kind])

func _on_fire(h: Dictionary) -> void:
	var at := drivers[h.owner].global_position
	var gain := 0.0 if h.owner == 0 else -8.0
	Audio.sfx(&"boost" if h.kind == Tools.NECTAR else &"thrust", at, gain)
	Audio.sfx(Foley.TOOLS[h.kind], at, gain - 4.0, 1.12)
	if h.kind == Tools.NECTAR:
		_dust.burst(at, 0.9, Color("#ffb929"))
	if h.owner == 0:
		_say(Tools.NAMES[h.kind] + (" away!" if h.kind != Tools.NECTAR else " surge!"))

func _on_impact(kind: int, who: int, d: float, lane: float) -> void:
	var at := Course.point(d, lane)
	if who >= 0:
		at = drivers[who].global_position
	Audio.sfx(Foley.TOOLS[kind], at, 2.0 if who == 0 else -4.0, 0.86)
	if kind != Tools.SAP or who < 0:
		_dust.scatter(at, kind, Course.tangent(d))
	if who == 0:
		_say(Tools.NAMES[kind] + " hit!")

func _on_spill(who: int) -> void:
	_dust.burst(drivers[who].global_position, 1.0)
	Audio.sfx(&"tip_over", drivers[who].global_position, 0.0 if who == 0 else -8.0)
	if who == 0:
		_say("Over it goes!")

func _on_fall(who: int) -> void:
	_dust.burst(drivers[who].global_position, 1.0)
	Audio.sfx(&"wreck", drivers[who].global_position, 0.0 if who == 0 else -8.0)
	if who == 0:
		_say("Off the track!")

func reset() -> void:
	_lines.feed(0.0, 0.0, true)
	_road_delay = 0.0
	_skid = 0.0
	active = false
	if scene != null:
		scene.finish()
	for driver in drivers:
		driver.queue_free()
	drivers.clear()
	positions.clear()
	finish_times.clear()
	_dust.clear()
	_litter.clear()
	if is_instance_valid(_forage):
		_forage.hide()
		_forage.queue_free()
	_forage = null
	if sim != null and sim.ambush.armed:
		Pigeon.release()
	_track.rest()
	if is_instance_valid(camera):
		camera.queue_free()
	camera = null

# -- for the interface ------------------------------------------------------
## Keys agreed with the mission: place, racers, lap, laps, time, speed,
## top_speed, progress (0..1), countdown, message, off_track, order (roles,
## leader first). Extras: durability, sail (-1 none, 0 down, 1 up), wind (from
## behind, towards the outside), surface, boost, tilt, lost.
func get_telemetry() -> Dictionary:
	if sim == null or drivers.is_empty():
		return {}
	var me := sim.bodies[0]
	var order: Array = range(sim.bodies.size())
	var places: Array = order.map(func(i): return sim.rank_of(i))
	order.sort_custom(func(a, b): return places[a] < places[b])
	return {
		"place": rank, "racers": sim.bodies.size(), "lap": clampi(1 + int(maxf(0.0, me.distance) / LENGTH), 1, sim.laps), "laps": sim.laps,
		"time": elapsed, "speed": me.speed, "top_speed": maxf(me.top, me.stats.wind_speed), "progress": clampf(me.distance / sim.goal, 0.0, 1.0),
		"countdown": countdown, "message": message if message_timer > 0.0 else "", "off_track": me.surface == Course.Surface.MOSS,
		"order": order.map(func(i): return sim.bodies[i].rider),
		"durability": me.condition(), "sail": -1 if me.stats.sails.is_empty() else int(me.sail_up), "wind": me.wind, "surface": Course.SURFACE_NAMES[me.surface],
		"boost": me.boost, "drifting": me.drifting, "item": me.item, "warning": _warning, "haze": me.haze, "ready": maxf(0, me.ready_at - sim.elapsed), "armor": me.armor, "tilt": me.tilt, "lost": lost_parts.duplicate(),
	}

func status_text() -> String:
	if countdown > 0.0:
		return "Race starts in %d" % ceili(countdown)
	var t := get_telemetry()
	if t.is_empty():
		return ""
	return "PLACE %d / %d   •   LAP %d / %d    •   %.1f s    %s" % [t.place, t.racers, t.lap, t.laps, t.time, t.message]
