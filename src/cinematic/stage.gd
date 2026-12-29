extends Node3D
## Base for one shot's staging. Override build() for props that last the whole
## show, enter() to cast actors and lay down cues, update() for bespoke motion.
## Times are seconds from the start of the shot.
const Props = preload("res://src/cinematic/props.gd")
const Crowd = preload("res://src/cinematic/crowd.gd")
const Fx = preload("res://src/cinematic/fx.gd")
const Fight = preload("res://src/cinematic/fight.gd")
const Ground = preload("res://src/cinematic/ground.gd")
const Places = preload("res://src/cinematic/places.gd")

var seq
var length: float = 0.0
## What this shot is played on when that is not the lawn (see ground.gd).
var ground = null
var actors: Array = []
var shakes: Array = []
var _cues: Array = []
var _next: int = 0
var _focus: Array = []

func build() -> void:
	pass

func staging() -> void:
	pass

func update(_t: float, _dt: float) -> void:
	pass

func leave() -> void:
	pass

func enter() -> void:
	actors.clear()
	_cues.clear()
	_focus.clear()
	shakes.clear()
	_next = 0
	staging()
	_cues.sort_custom(func(a, b): return a[0] < b[0])

func advance(t: float, dt: float, snap: bool) -> void:
	while _next < _cues.size() and _cues[_next][0] <= t:
		_cues[_next][1].call()
		_next += 1
	update(t, dt)
	for actor in actors:
		if is_instance_valid(actor):
			actor.pose(t, dt, snap)

# ---- vocabulary -------------------------------------------------------------
func footing():
	return ground if ground != null else seq.terrain

func cast(role: String) -> Node3D:
	var actor = seq.cast(role)
	actor.terrain = footing()
	actors.append(actor)
	return actor

func cue(t: float, action: Callable) -> void:
	_cues.append([t, action])

func act(t: float, actor, gesture: StringName) -> void:
	cue(t, func(): actor.gesture(gesture))

func mood(t: float, actor, face: StringName) -> void:
	cue(t, func(): actor.mood(face))

func gaze(t: float, actor, target: Variant) -> void:
	cue(t, func(): actor.gaze = target)

func sound(t: float, id: StringName, at: Variant = null, volume_db: float = 0.0) -> void:
	cue(t, func(): seq.sfx(id, at, volume_db))

func shake(t: float, strength: float, decay: float = 0.5) -> void:
	shakes.append([t, strength, decay])

## Pull focus to a node or point from time t.
func focus(t: float, target: Variant) -> void:
	_focus.append([t, target])

func focus_target(t: float) -> Variant:
	var found: Variant = null
	for entry in _focus:
		if entry[0] <= t:
			found = entry[1]
	if found is Node3D:
		return found.global_position + Vector3.UP * found.get("height") * 0.75 if found.get("height") != null else found.global_position
	return found

## A shaped light for this set: a pool on the subject, a rim, a glow. No shadow
## unless `hard`; the sun owns the big ones.
func lamp(from: Vector3, at: Vector3, colour: Color, energy: float, angle: float = 35.0, hard: bool = false) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.light_color = colour
	light.light_energy = energy
	light.spot_range = from.distance_to(at) * 2.0
	light.spot_angle = angle
	light.spot_angle_attenuation = 0.6
	light.shadow_enabled = hard
	add_child(light)
	light.look_at_from_position(from, at)
	return light

func put(node: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	if node.get_parent() == null:
		add_child(node)
	node.position = pos
	# Things set down on the ground follow it; things placed in the air do not.
	if absf(pos.y) < 0.35 and node.get_parent() == self:
		node.position.y += maxf(0.0, footing().height(pos.x, pos.z))
	if node is Crowd:
		node.follow(footing())
	node.rotation.y = yaw
	return node

## A mark on the set, whatever its height: put() finds the ground there.
static func on(p: Vector3, above: float = 0.0) -> Vector3:
	return Vector3(p.x, above, p.z)

## Walk keys from marks: [[t, point], ...].
static func route(marks: Array) -> Array:
	return marks.map(func(m): return [m[0], m[1].x, m[1].z])

## The same at the marks' own heights, for stairs and seats.
static func climb(marks: Array) -> Array:
	return marks.map(func(m): return [m[0], m[1].x, m[1].y, m[1].z])

## Two colonies hand to hand all over a patch of ground, `lost` of them falling as it goes on.
## `free` keeps places open for the leads: [[point, radius], ...].
func melee(ones: String, others: String, centre: Vector3, size: Vector2, yaw: float, pairs: int, seed_: int, free: Array = [], lost: float = 0.35) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var turned := Basis(Vector3.UP, yaw)
	var spots: Array = []
	var tries := 0
	while spots.size() < pairs and tries < pairs * 60:
		tries += 1
		var p := turned * Vector3(rng.randf_range(-0.5, 0.5) * size.x, 0, rng.randf_range(-0.5, 0.5) * size.y)
		if spots.any(func(s): return s[0].distance_to(p) < 3.3) or free.any(func(f): return on(f[0] - centre).distance_to(p) < f[1]):
			continue
		spots.append([p, rng.randf() * TAU, rng.randf(), rng.randf_range(0.3, maxf(length, 1.0)) if rng.randf() < lost else 0.0, rng.randf() < 0.5])
	var blocks: Array = []
	for side in 2:
		var block := Crowd.new().duels(ones if side == 0 else others, spots, side == 1, seed_ + side)
		blocks.append(put(block, on(centre)))
	return blocks

static func ramp(t: float, a: float, b: float) -> float:
	return smoothstep(a, b, t)
