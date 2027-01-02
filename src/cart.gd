extends Node3D
## Handmade cart: models, cargo and towing. In a race the race controller moves
## it; otherwise it is a loaded wagon pulled on a rope by `target`.
const Contacts = preload("res://src/environment/yard_contacts.gd")
const Territory = preload("res://src/mission/territory.gd")
const Build = preload("res://src/build_design.gd")
const Kit = preload("res://src/vehicles/part_kit.gd")
const Visual = preload("res://src/vehicles/cart_visual.gd")
const Foley = preload("res://src/audio/foley.gd")
const Audio = preload("res://src/audio/audio.gd")
const Glide = preload("res://src/glide.gd")
## Slack length. Long enough for the follow camera to stand between Pip and
## the cart, because a loaded cart would hide him.
const ROPE := 5.0
const WHEELBASE := 1.98
const ROPE_BITS := 9
const BED := 0.87             # top of the slats, above the ground

var contacts: Contacts
var _stone_lift := 0.0
var target: Node3D
var follow_enabled: bool = true
var racing: bool = false
var driving := false
var design: Dictionary = Build.defaults()
var livery: Variant = null
var _visual: Visual
var _cargo: Node3D
var _rope: Array[MeshInstance3D] = []
var _cargo_kinds: Array[String] = []
var _pile: Dictionary = {}
var _last_position: Vector3
var _has_position: bool = false
var _hitch := 1.55           # front of the bed, from the centre
var _tow_position := Vector3.INF
var _payload := 0.0
var _bank := 0.0
var _sag := 0.0
var _clearance := CylinderShape3D.new()
var _speed := 0.0
var _steer := 0.0
var _pitch := 0.0
var _bounce := 0.0
var _bounce_velocity := 0.0
var _roll := 0.0
var _rolling: AudioStreamPlayer3D
var _heard_speed := 0.0
var wheels_down := true
var race_mass := 1.0
var _drive_state := 0
var _rope_ready := true
var _impact_delay := 0.0
var _rattle_distance := 0.0

func pedals(throttle: bool, braking: bool, speed: float) -> void:
	var state := 0
	if wheels_down:
		if braking and speed > 2.0:
			state = -1
		elif throttle and not braking:
			state = 1
	if state != _drive_state and state != 0:
		Audio.sfx(&"brake" if state < 0 else &"axle", global_position, 0.0, clampf(0.88 + speed * 0.02, 0.88, 1.26))
	_drive_state = state

func _ready() -> void:
	_clearance.radius = 1.38
	_clearance.height = 0.8
	_visual = Visual.new()
	_visual.name = "CartFrame"
	_visual.livery = livery
	add_child(_visual)
	_visual.build(design)
	Glide.over(self, [self] as Array[Node3D])
	_hitch = -_visual.hitch().z
	_cargo = Node3D.new()
	_cargo.name = "Cargo"
	add_child(_cargo)
	for i in range(_cargo_kinds.size()):
		_add_cargo_mesh(_cargo_kinds[i], i)

func _physics_process(delta: float) -> void:
	if racing or driving:
		return
	if follow_enabled and is_instance_valid(target):
		if global_position.distance_to(_tow_position) > 0.6:
			_speed = 0.0
			_steer = 0.0
			_bounce_velocity = 0.0
		_tow(minf(delta, 0.05))
		_tow_position = global_position
	else:
		_speed = 0.0
		_steer = 0.0

func _process(delta: float) -> void:
	if follow_enabled and is_instance_valid(target) and not racing:
		_draw_rope()
	else:
		for bit in _rope:
			bit.visible = false
	if _has_position:
		var travel := global_position - _last_position
		var rolled := travel.dot(-global_transform.basis.z)
		if absf(rolled) < 3.0:
			_visual.roll_wheels(rolled)
			if not racing:
				_visual.run_drive(minf(absf(rolled) / maxf(delta, 0.001), 9.0), 0.2, delta)
		_sound(travel.length() / maxf(delta, 0.001) if travel.length() < 3.0 else 0.0, delta)
	_last_position = global_position
	_has_position = true

func _sound(speed: float, delta: float) -> void:
	_impact_delay = maxf(0.0, _impact_delay - delta)
	if not wheels_down or not is_visible_in_tree():
		_heard_speed = 0.0
		if _rolling:
			_rolling.volume_db = -80.0
		return
	var mass := clampf(race_mass, 0.65, 2.6) if racing else load_mass()
	if not racing and speed > 0.4:
		_rattle_distance += speed * delta
		if _rattle_distance >= 2.4:
			_rattle_distance = 0.0
			Audio.sfx(Foley.ground(global_position), global_position, -1.0, 0.74)
			if _payload > 0.0:
				Audio.sfx(&"cargo", global_position, (mass - 1.0) * 4.0, 1.0 / sqrt(mass))
	_heard_speed = lerpf(_heard_speed, speed, minf(1.0, delta * 8.0))
	if _rolling == null and _heard_speed > 0.4:
		_rolling = Audio.loop_on(self, &"cart_roll", -60.0)
	if _rolling:
		var pace := clampf(_heard_speed / (24.0 if racing else 9.0), 0.0, 1.2)
		_rolling.volume_db = lerpf(-22.0, -3.0, sqrt(pace)) if _heard_speed > 0.15 else -80.0
		_rolling.pitch_scale = lerpf(0.75, 1.35, pace) / sqrt(mass)

# -- towing -----------------------------------------------------------------
func load_mass() -> float:
	return 1.0 + 1.6 * _payload / (1.6 + _payload)

func _tow(dt: float) -> void:
	var forward := -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var pull := target.global_position - (global_position + forward * _hitch)
	pull.y = 0.0
	var distance := pull.length()
	var direction := pull / maxf(distance, 0.001)
	var stretch := maxf(0.0, distance - ROPE)
	var angle := forward.signed_angle_to(direction, Vector3.UP)
	# The rope is a stiff spring; a loaded bed takes longer to get going and
	# to stop. Wheels only roll forwards, so the pull is resolved along them.
	var mass := load_mass()
	var taut := smoothstep(0.0, 0.16, stretch)
	var closing := _target_speed(direction) - _speed * cos(angle)
	var tension := clampf(32.0 * stretch + 7.0 * closing * taut, 0.0, 36.0)
	# Hysteresis keeps the rope from creaking every spring oscillation.
	if distance < ROPE - 0.28:
		_rope_ready = true
	elif _rope_ready and tension > 6.0:
		_rope_ready = false
		Audio.sfx(&"rope", global_position + forward * _hitch, (mass - 1.0) * 3.0, 1.0 / sqrt(mass))
	var push := tension * maxf(cos(angle), 0.22) / mass
	var grade := sin(_pitch)
	var hill := 13.5 * grade * (mass if grade > 0.0 else 1.0)
	_speed += (push - hill) * dt
	_speed = move_toward(_speed, 0.0, dt * (0.45 + 1.15 / mass))
	if target.has_method("set_tow_drag"):
		target.set_tow_drag((mass - 1.0) * taut * (0.7 + maxf(grade, 0.0) * 2.0), -direction)
	_speed = move_toward(_speed, 0.0, dt * 18.0 * (1.0 - smoothstep(1.4, 3.8, distance)))
	_speed = clampf(_speed, 0.0, 9.0)
	# The drawbar steers the front axle; the rear wheels cut the corner.
	var wanted := clampf(angle, -0.95, 0.95) if stretch > 0.0 else 0.0
	_steer = lerpf(_steer, wanted, minf(1.0, dt * 9.0))
	var turn := _speed * tan(_steer) / WHEELBASE
	if absf(angle) > 1.3 and stretch > 0.0:
		turn = signf(angle) * maxf(absf(turn), 2.2)
	rotation.y += turn * dt
	var gap := (global_position - target.global_position) * Vector3(1, 0, 1)
	var away := gap.normalized() if gap.length() > 0.01 else -forward
	var separate := away * clampf((_hitch + 1.3 - gap.length()) * 5.0, 0.0, 4.0)
	_brush_ground(forward, dt)
	_slide((forward * _speed + separate) * dt)
	_follow_ground(forward, dt)
	_ride(turn, push, dt)

func _brush_ground(forward: Vector3, dt: float) -> void:
	if contacts == null or racing:
		return
	var contact := contacts.sample(global_position, forward)
	_speed /= 1.0 + contact.x * dt
	_bounce_velocity += (contact.y - _stone_lift) * minf(absf(_speed) * 0.09, 0.85)
	_stone_lift = contact.y

## Sweep the wheel track before moving, then spend the remaining travel
## along the obstacle. A round footprint also clears the bed as it pivots.
func _slide(motion: Vector3) -> void:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _clearance
	if target is CollisionObject3D:
		query.exclude = [target.get_rid()]
	for pass_index in range(3):
		if motion.length_squared() < 0.0000001:
			break
		# Keep the bottom parallel to the hill so the uphill rim clears it.
		var bed := global_basis * Basis.from_euler(Vector3(_pitch, 0, _bank))
		query.transform = Transform3D(bed, global_position + Vector3.UP * 0.92)
		query.motion = motion
		query.collision_mask = 1
		var fraction := space.cast_motion(query)
		# A second, lower sweep catches rocks at wheel height without
		# snagging the uphill rim on the ground itself.
		if contacts != null:
			var raised := query.transform
			query.transform.origin.y -= 0.42
			query.collision_mask = Contacts.ROCK | (Contacts.STEM if driving else 0)
			var low := space.cast_motion(query)
			if low[0] < fraction[0]:
				fraction = low
			else:
				query.transform = raised
				query.collision_mask = 1
		if fraction[0] >= 1.0:
			global_position += motion
			break
		var safe := maxf(0.0, fraction[0] - 0.002 / motion.length())
		global_position += motion * safe
		query.transform.origin += motion * fraction[1] + motion.normalized() * 0.005
		query.motion = Vector3.ZERO
		var hit := space.get_rest_info(query)
		if hit.is_empty():
			break
		var normal: Vector3 = hit.normal * Vector3(1, 0, 1)
		if normal.length_squared() < 0.001:
			break
		normal = normal.normalized()
		var impact := absf(normal.dot(-global_basis.z)) * _heard_speed
		if impact > 2.5 and _impact_delay <= 0.0:
			_impact_delay = 0.48
			Audio.sfx(&"wreck" if impact > 8.0 else &"clash", global_position, clampf(impact - 10.0, -9.0, 0.0))
		var remaining := motion * (1.0 - safe)
		motion = remaining.slide(normal)
		if pass_index == 0:
			# A square hit has no tangent. Let the rope choose a side of
			# the post, keeping a small sideways creep even dead centre.
			if motion.length() < remaining.length() * 0.25 and not driving and is_instance_valid(target):
				var tangent := normal.cross(Vector3.UP)
				var side := tangent.dot(target.global_position - global_position)
				motion = tangent * remaining.length() * (0.25 if side >= 0 else -0.25)
			var cushion := float(_visual.stats.get("cushion", 0.0)) if driving and _speed > 0.0 else 0.0
			_speed *= lerpf(0.85 + 0.15 * cushion, 1.0, absf(normal.dot(global_basis.x)))

## Yard driving uses the same swept bed, suspension and wheel travel as towing.
func drive(dt: float, axis: Vector2) -> void:
	var before := global_position
	var old_speed := _speed
	var limit := 15.0 if axis.y < 0.0 else 6.0
	var braking := axis.y * _speed > 0.0
	pedals(absf(axis.y) > 0.1, braking, absf(_speed))
	var rate := 14.0
	if braking:
		rate = 28.0 * (1.0 + float(_visual.stats.get("bristles", 0.0)))
	elif axis.y < 0.0:
		rate += float(_visual.stats.get("clutch", 0.0)) * 10.0 * smoothstep(0.0, 0.16, _pitch)
	_speed = move_toward(_speed, -axis.y * limit, rate * dt)
	_steer = move_toward(_steer, axis.x, 6.0 * dt)
	var turn := -_steer * clampf(_speed / 3.0, -1.0, 1.0) * 2.0
	rotate_y(turn * dt)
	var forward := -global_basis.z
	_brush_ground(forward, dt)
	_slide(forward * _speed * dt)
	_follow_ground(forward, dt)
	if not Territory.walkable(global_position) or absf(global_position.y - before.y) > 0.45:
		global_position = before
		_speed = 0.0
	_ride(turn, (_speed - old_speed) / maxf(dt, 0.001), dt)

func _target_speed(direction: Vector3) -> float:
	if target is CharacterBody3D:
		return maxf(0.0, target.velocity.dot(direction))
	return _speed

func _ground(at: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.3, at + Vector3.DOWN * 3.0, 1)
	if target is CollisionObject3D:
		query.exclude = [target.get_rid()]
	var hit := space.intersect_ray(query) if space else {}
	return hit.position.y if not hit.is_empty() and hit.collider is StaticBody3D and hit.normal.y > 0.5 else at.y

func _follow_ground(forward: Vector3, dt: float) -> void:
	var right := forward.cross(Vector3.UP)
	var bank := atan2(_ground(global_position + right) - _ground(global_position - right), 2.0)
	_bank = lerpf(_bank, bank, minf(1.0, dt * 10.0))
	var front := _ground(global_position + forward * WHEELBASE * 0.5)
	var rear := _ground(global_position - forward * WHEELBASE * 0.5)
	var bump := (front + rear) * 0.5 - global_position.y
	_bounce_velocity += clampf(bump, -0.2, 0.2) * dt * 32.0 / load_mass()
	global_position.y = lerpf(global_position.y, (front + rear) * 0.5, minf(1.0, dt * 14.0))
	_pitch = lerpf(_pitch, atan2(front - rear, WHEELBASE), minf(1.0, dt * 12.0))

## Bed and cargo bounce over grit and lean out of turns.
func _ride(turn: float, push: float, dt: float) -> void:
	var grit := sin(global_position.x * 5.1 + global_position.z * 3.7) * sin(global_position.z * 6.3 - global_position.x * 2.2)
	_bounce_velocity += (-_bounce * 240.0 - _bounce_velocity * 13.0 + grit * _speed * 1.7) * dt
	_bounce = clampf(_bounce + _bounce_velocity * dt, -0.03, 0.05)
	_roll = lerpf(_roll, clampf(-_speed * turn * 0.012, -0.09, 0.09) + grit * minf(_speed, 4.0) * 0.004, minf(1.0, dt * 8.0))
	_visual.rotation = Vector3(_pitch, 0, _bank)
	_visual.pose(_steer, _roll, clampf(push * 0.0016, 0.0, 0.05), _bounce)
	_cargo.position.y = _bounce * 1.8 + _bounce_velocity * 0.024
	_cargo.rotation = Vector3(_pitch, 0.0, _bank + _roll * 1.3)

func _draw_rope() -> void:
	if _rope.is_empty():
		var shape := CylinderMesh.new()
		shape.top_radius = 0.03
		shape.bottom_radius = 0.03
		shape.height = 1.0
		shape.radial_segments = 8
		shape.rings = 1
		var twine: StandardMaterial3D = Kit.material("thread").duplicate()
		twine.uv1_scale = Vector3(1, 2, 1)
		for i in range(ROPE_BITS):
			var bit := MeshInstance3D.new()
			bit.mesh = shape
			bit.material_override = twine
			bit.top_level = true
			add_child(bit)
			_rope.append(bit)
	var a := _visual.global_transform * _visual.hitch()
	var b := target.global_position + Vector3(0.0, 0.62, 0.0)
	var slack := maxf(0.0, ROPE - a.distance_to(b))
	_sag = 0.025 + sqrt(slack * ROPE * 0.375)
	var curve := 0.6 + minf(slack, 1.8)
	var previous := a
	for i in range(ROPE_BITS):
		var t := float(i + 1) / ROPE_BITS
		var p := a.lerp(b, t)
		var drop := (cosh(curve) - cosh(curve * (2.0 * t - 1.0))) / (cosh(curve) - 1.0)
		p.y = maxf(p.y - drop * _sag, lerpf(global_position.y, target.global_position.y, t) + 0.03)
		var d := p - previous
		if d.length() > 0.001:
			var bit := _rope[i]
			bit.visible = is_visible_in_tree()
			bit.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length() * 1.04, 1)), (p + previous) * 0.5)   # scale-ok: length of rope
		previous = p

# -- racing -----------------------------------------------------------------
## Pose set by the race each step: steer/roll/pitch in radians, heave in metres.
func race_pose(steer: float, roll: float, pitch: float, heave: float, speed: float, effort: float, dt: float, sail_set: float = 1.0, sail_fill: float = 0.0) -> void:
	if is_instance_valid(_visual):
		_visual.pose(steer, roll, pitch, heave)
		_visual.run_drive(speed, effort, dt, sail_set, sail_fill)

func visual() -> Visual:
	return _visual

## Node whose local space is the one mounts are given in (Assembly.mounts).
func build_space() -> Node3D:
	return _visual.body()

## Node a rider can be parented to so it leans with the bed.
func rider_mount() -> Node3D:
	return _visual.body()

func seat() -> Vector3:
	return _visual.seat()

# -- contract ---------------------------------------------------------------
func add_cargo(kind: String) -> void:
	if kind in preload("res://src/vehicles/catalogue/boats.gd").NEW or Build.Catalogue.has(Build.id_of(kind)) or Build.Catalogue.LASHINGS.has(kind):
		var id := Build.id_of(kind)
		var part: Dictionary = Build.Catalogue.LASHINGS.get(id, Build.Catalogue.part(id))
		_payload += 0.08 + float(part.get("mass", 0.0))
		_cargo_kinds.append(kind)
		if is_instance_valid(_cargo):
			_add_cargo_mesh(kind, _cargo_kinds.size() - 1)

func clear_cargo() -> void:
	_cargo_kinds.clear()
	_payload = 0.0
	if is_instance_valid(_cargo):
		for child in _cargo.get_children():
			_cargo.remove_child(child)
			child.queue_free()

func set_design(value: Dictionary) -> void:
	design = value.duplicate(true)
	if is_instance_valid(_visual):
		_visual.build(design)
		_hitch = -_visual.hitch().z

## Stacks finds on the bed at their real size, each where the pile is lowest.
func _add_cargo_mesh(kind: String, index: int) -> void:
	if index == 0:
		_pile.clear()
	var item := create_pickup(kind)
	_cargo.add_child(item)
	var size: Vector3 = item.get_meta("size", Vector3.ONE)
	var turned := size.x > size.z
	var half := Vector2(size.z if turned else size.x, size.x if turned else size.z) * 0.5
	var best := INF
	var spot := Vector2.ZERO
	for ix in range(-2, 3):
		for iz in range(-4, 5):
			var at := Vector2(ix * 0.24, iz * 0.28)
			var spill := maxf(0.0, absf(at.x) + half.x - 0.72) + maxf(0.0, absf(at.y) + half.y - 1.35) * 0.7
			var top := _top(at, half) + spill + at.length() * 0.02
			if top < best:
				best = top
				spot = at
	var y := _top(spot, half)
	item.position = Vector3(spot.x, BED + y, spot.y)
	item.rotation.y = (PI * 0.5 if turned else 0.0) + 0.10 * sin(index * 2.1)
	for x in range(-6, 7):
		for z in range(-10, 11):
			if absf(x * 0.15 - spot.x) < half.x and absf(z * 0.15 - spot.y) < half.y:
				_pile[Vector2i(x, z)] = y + size.y * 0.92

func _top(at: Vector2, half: Vector2) -> float:
	var high := 0.0
	for cell: Vector2i in _pile:
		if absf(cell.x * 0.15 - at.x) < half.x and absf(cell.y * 0.15 - at.y) < half.y:
			high = maxf(high, _pile[cell])
	return high

## A small standalone find with no collider, standing on y = 0. Takes a
## catalogue id, a lashing id or one of the old names.
static func create_pickup(kind: String) -> Node3D:
	return Visual.lying(Build.id_of(kind))
