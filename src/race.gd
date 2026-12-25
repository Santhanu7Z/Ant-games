extends Node3D
## A continuous loop through the yard. All five carts share world coordinates.
const Cart = preload("res://src/cart.gd")
const AntModel = preload("res://src/ant_model.gd")
const BuildDesign = preload("res://src/build_design.gd")
const CENTER = Vector3(18, 0, -18)
const RX: float = 12.0
const RZ: float = 10.0
const LAPS: int = 2
const LENGTH: float = 69.25
const TRACK_WIDTH: float = 5.6
const RACER_ROLES = ["pip", "onyx", "ember", "mint", "vale"]
const PACES = [0.0, 8.55, 8.3, 8.1, 7.95]
const LANES = [0.0, -1.6, 1.6, -0.65, 0.65]
signal finished(rank: int, seconds: float)
var camera: Camera3D
var drivers: Array[Node3D] = []
var positions: Array[float] = []
var finish_times: Array[float] = []
var active: bool = false
var countdown: float = 3.0
var elapsed: float = 0.0
var speed: float = 0.0
var lateral: float = 0.0
var rank: int = 5
var stats: Dictionary = {}
var message: String = ""
var message_timer: float = 0.0
var last_gate: int = -1

static func point(distance: float, lane: float = 0.0) -> Vector3:
	var a: float = distance / LENGTH * TAU
	return CENTER + Vector3((RX + lane) * sin(a), 0.0, (RZ + lane) * cos(a))

static func tangent(distance: float) -> Vector3:
	return (point(distance + 0.1) - point(distance - 0.1)).normalized()

func _ready() -> void:
	_build_track()

func _build_track() -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(160):
		var d = i * LENGTH / 160.0
		var e = (i + 1) * LENGTH / 160.0
		var a = point(d, -TRACK_WIDTH / 2) + Vector3.UP * 0.035
		var b = point(d, TRACK_WIDTH / 2) + Vector3.UP * 0.035
		var c = point(e, TRACK_WIDTH / 2) + Vector3.UP * 0.035
		var f = point(e, -TRACK_WIDTH / 2) + Vector3.UP * 0.035
		var color = Color("#9c7850").lerp(Color("#cda16c"), 0.25 + 0.12 * sin(i * 1.17))
		for v in [a,b,c,a,c,f]:
			st.set_color(color)
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var mi = MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)
	# Rounded curb markers and checkered start line.
	for i in range(48):
		for edge in [-1,1]:
			var p = point(i * LENGTH / 48.0, edge * TRACK_WIDTH / 2)
			_marker(p + Vector3.UP * 0.07, Vector3(0.24,0.12,0.35), Color("#fff2cd") if i % 2 == 0 else Color("#ad4e30"))
	for i in range(12):
		_marker(point(-0.12, -2.6 + i * 0.47) + Vector3.UP * 0.07, Vector3(0.3,0.1,0.48), Color("#f4e8cd") if i % 2 == 0 else Color("#29251f"))
	for i in range(1, 8):
		var d = i * 9.0
		var lane = pickup_lane(i)
		_marker(point(d,lane)+Vector3.UP * 0.09, Vector3(0.45,0.13,0.65), Color("#ffd451") if i % 3 != 0 else Color("#dc638c"))

func _marker(p: Vector3, size: Vector3, tint: Color) -> void:
	var box = BoxMesh.new()
	box.size = size
	var mi = MeshInstance3D.new()
	mi.mesh = box
	var mat = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.85
	mi.material_override = mat
	add_child(mi)
	mi.position = p

static func pickup_lane(gate: int) -> float:
	return sin(gate * 2.31) * 1.7

func start(design: Dictionary) -> void:
	if active:
		return
	stats = BuildDesign.stats(design)
	active = true
	countdown = 3.0
	elapsed = 0.0
	speed = 0.0
	lateral = 0.0
	rank = 5
	message = ""
	last_gate = -1
	positions = [0.0, 1.6, 1.6, 3.2, 3.2]
	finish_times = [-1.0,-1.0,-1.0,-1.0,-1.0]
	for i in range(5):
		var cart = Cart.new()
		cart.follow_enabled = false
		cart.racing = true
		add_child(cart)
		cart.set_design(design if i == 0 else BuildDesign.defaults())
		var model = AntModel.new()
		model.role = RACER_ROLES[i]
		cart.add_child(model)
		model.position = Vector3(0, 0.48, 0.05)
		model.scale = Vector3.ONE * (0.65 if i == 0 else (1.20 if i == 1 else 0.78))
		drivers.append(cart)
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 70
	camera.current = true
	_draw_positions(1.0)

func _draw_positions(blend: float) -> void:
	for i in range(drivers.size()):
		var lane = lateral if i == 0 else LANES[i]
		var distance = positions[i]
		var p = point(distance,lane)
		drivers[i].global_position = p
		var direction = tangent(distance)
		drivers[i].rotation.y = atan2(-direction.x,-direction.z)
	if is_instance_valid(camera):
		var p = drivers[0].global_position
		var dir = tangent(positions[0])
		camera.global_position = camera.global_position.lerp(p - dir * 5.7 + Vector3.UP * 3.15, blend)
		camera.look_at(p + dir * 2.0 + Vector3.UP * 0.75)

func _physics_process(dt: float) -> void:
	if not active:
		return
	var steering = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var braking = Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	step(dt, steering, braking, Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))

func step(dt: float, steering: float, braking: bool, throttle: bool = true) -> void:
	if not active:
		return
	if countdown > 0:
		countdown = maxf(0.0, countdown - dt)
		return
	elapsed += dt
	message_timer = maxf(0.0, message_timer - dt)
	var handling = clampf(float(stats.get("handling", 1.0)), 0.4, 3.5)
	var pace = 1.12 * float(stats.get("speed", 8.0))
	var acceleration = float(stats.get("acceleration", 5.0))
	var target_speed = (pace if throttle else 0.0) * (0.46 if braking else (0.64 if absf(lateral) > 2.3 else 1.0))
	speed = move_toward(speed,target_speed, dt * maxf(2.0,acceleration))
	lateral = clampf(lateral + steering * dt * (1.9 + handling * 0.7), -3.2, 3.2)
	var old = positions[0]
	var limit = LENGTH * LAPS
	positions[0] += speed * dt
	for i in range(1,5):
		if finish_times[i] >= 0:
			continue
		var before = positions[i]
		positions[i] += dt * (PACES[i] + 0.38 * sin(elapsed * 1.1 + i))
		if positions[i] >= limit:
			finish_times[i] = elapsed-dt+dt*(limit-before)/maxf(0.001,positions[i]-before)
			positions[i] = limit
			continue
		if absf(positions[i] - positions[0]) < 1.1 and absf(LANES[i] - lateral) < 0.46:
			speed *= 0.75
			lateral = clampf(lateral + (0.15 if lateral >= LANES[i] else -0.15),-3.2,3.2)
	for lap in range(LAPS):
		for local_gate in range(1,8):
			var gate_distance = lap * LENGTH + local_gate*9.0
			if old < gate_distance and positions[0] >= gate_distance and absf(lateral-pickup_lane(local_gate)) < 0.65:
				if local_gate % 3 != 0:
					speed += 3.1
					message = "NECTAR BOOST"
				else:
					speed *= 0.5
					message = "STICKY GUM"
				message_timer = 1.0
	rank = 1
	for i in range(1,5):
		if finish_times[i] >= 0 or positions[i] > positions[0]:
			rank += 1
	_draw_positions(minf(1.0,dt * 7.0))
	if positions[0] >= limit:
		finish_times[0] = elapsed-dt+dt*(limit-old)/maxf(0.001,positions[0]-old)
		rank = 1
		for i in range(1,5):
			if finish_times[i] >= 0 and finish_times[i] < finish_times[0]:
				rank += 1
		active = false
		finished.emit(rank, finish_times[0])

func reset() -> void:
	active = false
	for driver in drivers:
		driver.queue_free()
	drivers.clear()
	positions.clear()
	finish_times.clear()
	if is_instance_valid(camera):
		camera.queue_free()
	camera = null

func status_text() -> String:
	if countdown > 0.0:
		return "Race starts in %d" % ceili(countdown)
	var lap = mini(LAPS, 1 + int(positions[0] / LENGTH))
	return "PLACE %d / 5   •   LAP %d / %d    •   %.1f s    %s" % [rank,lap,LAPS,elapsed,message if message_timer > 0 else ""]
