extends Node3D
## Handmade cart: models, cargo and towing. In a race the race controller moves
## it; otherwise it is a loaded wagon pulled on a rope by `target`.
const Build = preload("res://src/build_design.gd")
const Kit = preload("res://src/vehicles/part_kit.gd")
const Visual = preload("res://src/vehicles/cart_visual.gd")
const Audio = preload("res://src/audio/audio.gd")
## Slack length. Long enough for the follow camera to stand between Pip and
## the cart, because a loaded cart would hide him.
const ROPE := 5.0
const WHEELBASE := 1.98
const ROPE_BITS := 9
const BED := 0.87             # top of the slats, above the ground

var target: Node3D
var follow_enabled: bool = true
var racing: bool = false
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
var _speed := 0.0
var _steer := 0.0
var _pitch := 0.0
var _bounce := 0.0
var _bounce_velocity := 0.0
var _roll := 0.0
var _rolling: AudioStreamPlayer3D
var _heard_speed := 0.0

func _ready() -> void:
	_visual = Visual.new()
	_visual.name = "CartFrame"
	_visual.livery = livery
	add_child(_visual)
	_visual.build(design)
	_hitch = -_visual.hitch().z
	_cargo = Node3D.new()
	_cargo.name = "Cargo"
	add_child(_cargo)
	for i in range(_cargo_kinds.size()):
		_add_cargo_mesh(_cargo_kinds[i], i)

func _process(delta: float) -> void:
	var towing := follow_enabled and is_instance_valid(target) and not racing
	if towing:
		if _has_position and global_position.distance_to(_last_position) > 0.6:
			_speed = 0.0   # placed somewhere else by the mission
		_tow(minf(delta, 0.05))
		_draw_rope()
	else:
		_speed = 0.0
		if not racing:
			_visual.rotation.x = 0.0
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
	_heard_speed = lerpf(_heard_speed, speed, minf(1.0, delta * 8.0))
	if _rolling == null and _heard_speed > 0.4:
		_rolling = Audio.loop_on(self, &"cart_roll", -60.0)
	if _rolling:
		var pace := clampf(_heard_speed / 9.0, 0.0, 1.2)
		_rolling.volume_db = lerpf(-22.0, -3.0, sqrt(pace)) if _heard_speed > 0.15 else -80.0
		_rolling.pitch_scale = lerpf(0.75, 1.35, pace) / sqrt(load_mass())

# -- towing -----------------------------------------------------------------
func load_mass() -> float:
	return 1.0 + 0.14 * _cargo_kinds.size()

func _tow(dt: float) -> void:
	if global_position.distance_to(target.global_position) > 12.0:
		var behind := target.global_transform.basis.z
		global_position = target.global_position + Vector3(behind.x, 0, behind.z).normalized() * (_hitch + ROPE)
		_speed = 0.0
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
	var push := stretch * 34.0 * maxf(cos(angle), 0.22) / mass
	_speed += push * dt
	if stretch > 0.0:
		_speed -= maxf(0.0, _speed - _target_speed(direction) - stretch * 5.0) * minf(1.0, dt * 7.0 / mass)
	_speed = move_toward(_speed, 0.0, dt * (0.9 + 1.6 / mass))
	if distance < ROPE - 0.9:   # do not run over the ant's heels
		_speed = move_toward(_speed, 0.0, dt * 14.0)
	_speed = clampf(_speed, 0.0, 9.0)
	# The drawbar steers the front axle; the rear wheels cut the corner.
	var wanted := clampf(angle, -0.95, 0.95) if stretch > 0.0 else 0.0
	_steer = lerpf(_steer, wanted, minf(1.0, dt * 9.0))
	var turn := _speed * tan(_steer) / WHEELBASE
	if absf(angle) > 1.3 and stretch > 0.0:
		turn = signf(angle) * maxf(absf(turn), 2.2)
	rotation.y += turn * dt
	global_position += forward * _speed * dt
	# Stay out of the puller.
	var gap := global_position - target.global_position
	gap.y = 0.0
	var room := _hitch + ROPE - 0.5
	if gap.length() < room and gap.length() > 0.01:
		global_position += gap.normalized() * (room - gap.length()) * minf(1.0, dt * 10.0)
	_follow_ground(forward, dt)
	_ride(turn, push, dt)

func _target_speed(direction: Vector3) -> float:
	if target is CharacterBody3D:
		return maxf(0.0, target.velocity.dot(direction))
	return _speed

func _ground(at: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.3, at + Vector3.DOWN * 3.0)
	if target is CollisionObject3D:
		query.exclude = [target.get_rid()]
	var hit := space.intersect_ray(query) if space else {}
	return hit.position.y if not hit.is_empty() and hit.collider is StaticBody3D and hit.normal.y > 0.5 else at.y

func _follow_ground(forward: Vector3, dt: float) -> void:
	var front := _ground(global_position + forward * WHEELBASE * 0.5)
	var rear := _ground(global_position - forward * WHEELBASE * 0.5)
	global_position.y = lerpf(global_position.y, (front + rear) * 0.5, minf(1.0, dt * 14.0))
	_pitch = lerpf(_pitch, atan2(front - rear, WHEELBASE), minf(1.0, dt * 12.0))

## Bed and cargo bounce over grit and lean out of turns.
func _ride(turn: float, push: float, dt: float) -> void:
	var grit := sin(global_position.x * 5.1 + global_position.z * 3.7) * sin(global_position.z * 6.3 - global_position.x * 2.2)
	_bounce_velocity += (-_bounce * 240.0 - _bounce_velocity * 13.0 + grit * _speed * 1.7) * dt
	_bounce = clampf(_bounce + _bounce_velocity * dt, -0.03, 0.05)
	_roll = lerpf(_roll, clampf(-_speed * turn * 0.012, -0.09, 0.09) + grit * minf(_speed, 4.0) * 0.004, minf(1.0, dt * 8.0))
	_visual.rotation.x = _pitch
	_visual.pose(_steer, _roll, clampf(push * 0.0016, 0.0, 0.05), _bounce)
	_cargo.position.y = _bounce * 1.8
	_cargo.rotation = Vector3(_pitch, 0.0, _roll * 1.3)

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
	var slack := maxf(0.0, ROPE + 0.1 - a.distance_to(b))
	var previous := a
	for i in range(ROPE_BITS):
		var t := float(i + 1) / ROPE_BITS
		var p := a.lerp(b, t)
		p.y = maxf(p.y - sin(t * PI) * (0.03 + slack * 0.55), minf(global_position.y, target.global_position.y) + 0.03)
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
	if Build.Catalogue.has(Build.id_of(kind)) or Build.Catalogue.LASHINGS.has(kind):
		_cargo_kinds.append(kind)
		if is_instance_valid(_cargo):
			_add_cargo_mesh(kind, _cargo_kinds.size() - 1)

func clear_cargo() -> void:
	_cargo_kinds.clear()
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
