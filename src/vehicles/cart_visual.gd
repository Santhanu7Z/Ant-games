extends Node3D
## The vehicle you see, put together from Assembly.layout(). Local space of
## `body()` is the space mounts are given in: axle height y = 0, -Z forward.
##
## Models are assets/models/vehicles/part_<id>.glb, with part_<id>_<type>.glb
## for a part that looks different on some mount. Objects inside a model that
## are called spin_x, spin_z, coil or sail move by themselves.
const Kit = preload("res://src/vehicles/part_kit.gd")
const Assembly = preload("res://src/vehicles/assembly.gd")
const Build = preload("res://src/build_design.gd")
const BUTTONS := [Color("#5b8fb0"), Color("#f3e6c8"), Color("#e2b04e"), Color("#c0503c")]
## Models from before mounts existed: file, and what to move them by.
const OLDER := {
	"twig_frame": ["chassis_twig", Vector3(0, -0.51, 0)], "leaf_hull": ["chassis_leaf", Vector3(0, -0.51, 0)], "match_frame": ["chassis_matchstick", Vector3(0, -0.51, 0)],
	"button": ["wheel_button", Vector3.ZERO], "bottle_cap": ["wheel_cap", Vector3.ZERO], "washer": ["wheel_washer", Vector3.ZERO],
	"thread_reel": ["drive_thread", Vector3(0, -0.84, -1.38)], "seed_propeller": ["drive_seed", Vector3(0, -0.78, -1.41)], "pen_spring": ["drive_spring", Vector3(0, -0.90, -1.50)],
}
## Which way a wheel's face looks when it is used as something else.
const FACING := {"nose": Vector3.FORWARD, "tail": Vector3.BACK, "deck": Vector3.UP, "seat": Vector3.UP}

var design: Dictionary = {}
var livery: Variant = null
var stats: Dictionary = {}
static var _pinch: GradientTexture2D      # shared by every wheel's contact shadow
var _rest: Node3D            # stands the vehicle on its wheels
var _body: Node3D
var _parts: Dictionary = {}  # key -> Node3D
var _wheels: Array = []      # [spinner, radius, steers]
var _movers: Array = []      # [node, name, phase]
var _tiller: Node3D
var _sails: Array[Node3D] = []
var _sheets: Array[Node3D] = []
var _loose: Dictionary = {}
var _clock := 0.0

func build(value: Dictionary) -> void:
	design = Build.modern(value)
	stats = Assembly.stats(design)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_parts.clear()
	_wheels.clear()
	_movers.clear()
	_sails.clear()
	_sheets.clear()
	_loose.clear()
	_rest = Node3D.new()
	_rest.name = "Rest"
	add_child(_rest)
	_body = Node3D.new()
	_body.name = "Body"
	_rest.add_child(_body)
	if stats.is_empty():
		return
	_stand()
	_body.add_child(_model(str(design.base), ""))
	var here := Assembly.layout(design)
	_fit_axles(here)
	var painted := 0
	for p in here:
		var holder := Node3D.new()
		holder.name = str(p.key).replace("#", "_")
		_parts[p.key] = holder
		if p.type == "coat":
			var wheel: String = str(p.mount).get_slice("/", 0)
			var on := _wheels.filter(func(w): return w[3] == wheel)
			if not on.is_empty():
				on[0][0].add_child(holder)
				_smear(holder, p.id, on[0][1], on[0][4])
			continue
		var model := _model(p.id, p.type)
		# The twig frame has a raised crossbar above its deck slats.
		if p.id == "zip_ratchet" and design.base == "twig_frame":
			model.position.y = 0.20
		if p.use.role in ["wheel", "skid"]:
			_rest.add_child(holder)
			holder.transform = p.transform
			var spinner := Node3D.new()
			holder.add_child(spinner)
			spinner.add_child(model)
			if p.use.role == "wheel":
				spinner.rotation.x = _wheels.size() * 0.9 + 0.4
			_wheels.append([spinner, float(p.use.radius) if p.use.role == "wheel" else 0.0, p.transform.origin.z < stats.balance.z - 0.38, p.key, float(p.use.width), holder, p.transform.basis, holder.position.y])
			if p.id == "button":
				Kit.tint(model, "button", BUTTONS[painted % BUTTONS.size()])
				painted += 1
		else:
			_body.add_child(holder)
			holder.transform = p.transform
			holder.add_child(model)
			if FACING.has(p.type) and is_wheel(p.id):
				model.basis = Basis(Quaternion(Vector3.RIGHT, FACING[p.type]))
			elif p.type == "nose" and p.id in ["pencil", "cocktail_stick"]:
				model.basis = Basis(Quaternion(Vector3.UP, Vector3.FORWARD))
				model.position.z = 0.9     # tied along the frame, point out in front
				model.position.y = 0.09     # resting on the deck, not sunk in it
			elif p.type == "tail" and p.id == "feather":
				model.rotation.y = 0.9     # turned, so its blade shows from the side too
		for node in model.find_children("*", "", true, false):
			if str(node.name).begins_with("sheets"):
				_sheets.append(node)
			for moving in ["spin", "coil", "sail"]:
				if str(node.name).begins_with(moving):
					_movers.append([node, _motion(str(node.name), p.id), p.key])
					if moving == "sail":
						_sails.append(node)
	_ground_wheels()
	if design.has("finish"):
		Kit.dress(self, str(design.finish))
	if livery != null:
		var flag := Kit.part("pennon")
		flag.position = Vector3(-0.66, 0.45, float(Assembly.Catalogue.part(design.base).size.z) * 0.46)   # behind the driver, never across him
		flag.rotation.z = 0.12
		Kit.tint(flag, "cloth", livery)
		_body.add_child(flag)

static func _motion(node_name: String, id: String) -> String:
	if node_name == "spin":
		return "spin_z" if id == "seed_propeller" else "spin_x"
	return node_name.get_slice(".", 0)

static func _model(id: String, type: String) -> Node3D:
	if Kit.has("part_" + id + "_" + type):
		return Kit.part("part_" + id + "_" + type)
	if not Kit.has("part_" + id) and OLDER.has(id):
		var holder := Node3D.new()
		var model := Kit.part(OLDER[id][0])
		model.position = OLDER[id][1]
		holder.add_child(model)
		return holder
	return Kit.part("part_" + id)

static func is_wheel(id: String) -> bool:
	return Assembly.Catalogue.use(id, "axle").get("role", "") == "wheel"

## A coating goes all the way round. Honey spreads to fit the wheel; burrs are
## burrs, so a bigger wheel simply takes more of them.
func _smear(holder: Node3D, id: String, radius: float, width: float) -> void:
	if id != "burr":
		# Whole rows of cells side by side, as many as the wheel is wide; never stretched.
		var rows := maxi(1, roundi(width / 0.34))
		for i in rows:
			var row := _model(id, "coat")
			holder.add_child(row)
			row.position.x = (i - (rows - 1) * 0.5) * 0.34
			row.rotation.x = i * (PI / 9.0 + TAU / 3.0)      # the next row sits in the gaps of the last
		holder.scale = Vector3(1.0, radius / 0.51, radius / 0.51)   # scale-ok: pressed round this wheel
		return
	var count := maxi(4, int(TAU * radius / 0.62))
	for i in range(count):
		var one := _model(id, "")
		one.position = Vector3(0.05 * sin(i * 2.7), cos(TAU * i / count) * (radius + 0.10), sin(TAU * i / count) * (radius + 0.10))
		one.rotation = Vector3(i * 1.7, i * 2.3, 0)
		holder.add_child(one)

## The dark pinch where each wheel meets the road.
func _ground_wheels() -> void:
	if _pinch == null:
		_pinch = GradientTexture2D.new()
		_pinch.gradient = Gradient.new()
		_pinch.gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		_pinch.gradient.colors = PackedColorArray([Color(0.03, 0.02, 0.02, 0.9), Color(0.03, 0.02, 0.02, 0.7), Color(0.03, 0.02, 0.02, 0.0)])
		_pinch.fill = GradientTexture2D.FILL_RADIAL
		_pinch.fill_from = Vector2(0.5, 0.5)
		_pinch.fill_to = Vector2(1.0, 0.5)
	for w in _wheels:
		var middle: Vector3 = _rest.transform * w[5].position
		if w[1] <= 0.0 or middle.y > w[1] * 1.25:      # a wheel used as a tail rides clear of the road
			continue
		var mark := Decal.new()
		mark.texture_albedo = _pinch
		mark.size = Vector3(w[4] * 1.9 + 0.12, 0.30, w[1] * 1.5)
		mark.normal_fade = 0.6                          # on the road, not up the side of the wheel
		mark.position = Vector3(middle.x, 0.0, middle.z)
		add_child(mark)

## Tilts and lifts the vehicle so its lowest wheels touch flat ground.
func _stand() -> void:
	var up := Vector3(-stats.slope.x, 1.0, -stats.slope.y).normalized()
	if up.distance_to(Vector3.UP) > 0.0005:
		_rest.basis = Basis(Quaternion(up, Vector3.UP))
	_rest.position.y = (_rest.basis * Vector3(0, stats.ride_height, 0)).y

## The stick a pair of wheels turns on is only there when it is used. A base
## with axles of its own has no fit_ model for them.
func _fit_axles(here: Array) -> void:
	var rows := {}
	for p in here:
		if p.type == "axle" and not "/" in p.mount:
			var row: String = p.mount.substr(5) if p.transform.origin.x == 0.0 else p.mount.substr(5, 1)
			if not rows.has(row):
				rows[row] = p.transform.origin
	for row in rows:
		var id := "fit_%s_%s" % [design.base, row]
		if row == "tail":
			var fork := Kit.part("fit_tail")
			fork.position = rows[row]
			_body.add_child(fork)
		elif Kit.has(id):
			_body.add_child(Kit.part(id))
		elif row == "m" and Kit.has("fit_middle"):
			_body.add_child(Kit.part("fit_middle"))

## Something to hold and somewhere to put the feet. points: what
## AntModel.seat_points() gives, so that a tall driver's bar is higher up.
func add_controls(points: Dictionary) -> void:
	var grip: Vector3 = points.get("grip", Vector3(0.147, 0.280, -0.333))
	var sole: Vector3 = points.get("sole", Vector3(0.125, 0.130, -0.542))
	_tiller = Kit.part("fit_tiller")
	_tiller.position = seat() + Vector3(0, grip.y, grip.z)
	_body.add_child(_tiller)
	if design.base != "spoon":   # the bowl of a spoon curves up to meet the feet
		var rest := Kit.part("fit_footrest")
		rest.position = seat() + Vector3(0, sole.y, sole.z)
		_body.add_child(rest)

	var holds := grips(points)
	for hand in ["rest_r", "rest_l"]:
		var grab := Kit.part("fit_grab")
		grab.position = seat() + holds[hand]
		grab.scale.x = -1.0 if hand == "rest_l" else 1.0   # scale-ok: mirrored for the left hand, same size
		_body.add_child(grab)

## Where each of a driver's hands holds on, from the seat (the driver faces -Z,
## +X is the right): the steering bar for the upper pair, a peg for the pair below.
static func grips(points: Dictionary = {}) -> Dictionary:
	var bar: Vector3 = points.get("grip", Vector3(0.147, 0.280, -0.333))
	var rest: Vector3 = points.get("rest", Vector3(0.300, 0.200, -0.130) * (bar.y / 0.280))
	var out := {}
	for side in [["r", 1.0], ["l", -1.0]]:
		out["bar_" + side[0]] = Vector3(absf(bar.x) * side[1], bar.y, bar.z)
		out["rest_" + side[0]] = Vector3(absf(rest.x) * side[1], rest.y, rest.z)
	return out

# -- what others may ask ----------------------------------------------------
func body() -> Node3D:
	return _body

## Where a rider's feet go, in body() space.
func seat() -> Vector3:
	var at: Variant = Assembly.Balance.seat_of(Assembly.mounts(design))
	return at if at != null else Vector3(0, 0.33, 0)

func part_node(key: String) -> Node3D:
	return _parts.get(key)

## Front of the bed, for a tow rope, in this node's space.
func hitch() -> Vector3:
	for mount in Assembly.mounts(design):
		if mount.id == "nose":
			return _rest.transform * mount.transform.origin
	return Vector3(0, 0.69, -1.5)

## A find lying on the ground, by catalogue or lashing id.
static func lying(id: String) -> Node3D:
	if id == "thread":
		return preload("res://src/vehicles/thread_hank.gd").make()
	id = Build.Catalogue.LASHINGS.get(id, {}).get("model", id)
	return Kit.pickup(id, _model(id, ""), is_wheel(id))

# -- movement ---------------------------------------------------------------
func roll_wheels(distance: float) -> void:
	for w in _wheels:
		if w[1] > 0.0 and is_instance_valid(w[0]):
			w[0].rotate_x(-distance / w[1] * (1.0 if w[6].x.x > 0.0 else -1.0))

func pose(steer: float, roll: float, pitch: float, heave: float) -> void:
	for w in _wheels:
		if w[2]:
			w[5].basis = Basis(Vector3.UP, steer) * w[6]
	if is_instance_valid(_tiller):
		_tiller.rotation.y = steer * 0.95
	_body.rotation = Vector3(pitch, 0.0, roll)
	_body.position.y = heave

## How far a part has worked loose, 0..1: it rattles more and more.
func set_loose(key: String, amount: float) -> void:
	_loose[key] = amount

## Turn the drives. speed in metres/second, effort 0..1; sail_set 0..1, and
## sail_fill -1..1 as in cart_body.gd.
func run_drive(speed: float, effort: float, dt: float, sail_set: float = 1.0, sail_fill: float = 0.0) -> void:
	_clock += dt
	_race_motion(dt)
	for m in _movers:
		var node: Node3D = m[0]
		if not is_instance_valid(node):
			continue
		match m[1]:
			"spin_x":
				node.rotate_x(-speed * dt * 1.6)
			"spin_z":
				node.rotate_z((2.0 + speed * 2.6) * dt)
			"coil":
				node.scale.z = 1.0 - (0.10 + 0.22 * effort) * (0.5 + 0.5 * sin(_clock * maxf(2.0, speed * 1.9))) * clampf(speed, 0.0, 1.0)
	for sail in _sails:
		if is_instance_valid(sail):
			var flap := sin(_clock * 19.0) * 0.5 + sin(_clock * 31.0) * 0.3
			var slack := 1.0 - minf(1.0, absf(sail_fill) * 2.5)
			var belly := lerpf(0.25, 1.15, clampf(absf(sail_fill), 0.0, 1.0)) * (1.0 if sail_fill >= -0.02 else -0.6)
			sail.scale = Vector3(1.0, lerpf(0.14, 1.0, sail_set), lerpf(1.6, belly + flap * 0.16 * slack, sail_set))   # scale-ok: furling and filling
			sail.rotation.x = flap * (0.015 + slack * 0.09) * sail_set
	for sheet in _sheets:
		if is_instance_valid(sheet):
			sheet.visible = sail_set > 0.8
	for key in _loose:
		var node: Node3D = _parts.get(key)
		if is_instance_valid(node) and node.get_child_count() > 0:
			var shake: float = maxf(0.0, _loose[key] - 0.35) * maxf(_loose[key] * 0.8, minf(1.0, speed / 5.0))
			node.get_child(0).rotation.z = sin(_clock * 37.0 + node.get_index()) * shake * 0.28

## The race owns both arrays in grid order. Read only, never advance the sim.
## Cart already rolls the wheels by distance travelled, so add only wheelspin.
func _race_motion(dt: float) -> void:
	var cart := get_parent()
	if cart == null or cart.get("racing") != true:
		return
	var race := cart.get_parent()
	if race == null or race.get("sim") == null:
		return
	var index: int = race.drivers.find(cart)
	if index < 0:
		return
	var state = race.sim.bodies[index]
	roll_wheels(state.spin_up * state.top * 0.55 * dt)
	_body.position.y -= state.compression
	var drop := 0.13 if state.airborne else 0.0
	for w in _wheels:
		w[5].position.y = move_toward(w[5].position.y, w[7] - drop, dt * 1.8)
	for bit in state.stats.bits:
		set_loose(bit.key, state.looseness(bit.key))
