extends MultiMeshInstance3D
## A single transparent batch. Each slot owns four motes for its entire lifetime.
const Audio = preload("res://src/audio/audio.gd")
const Ground = preload("res://src/environment/ground.gd")
const Wake = preload("res://src/environment/wake.gd")
const LIMIT := 24
const GRAINS := 4
const LIFE := 0.38
const FX_LAYER := 1 << 17
var yard: Node3D
var _origins := PackedVector3Array()
var _kick := PackedVector3Array()
var _ages := PackedFloat32Array()
var _tints := PackedColorArray()
var _next := 0
var active := 0
var _tracks: Dictionary = {}
var _scan := 0.0

class Track:
	var runner := false
	var wet_steps := 0
	var last := Vector3.INF
	var velocity := Vector3.ZERO
	var stride := 0.0
	var airborne := false
	var side := 1.0
	var cart := false

func _ready() -> void:
	hide()
	layers = FX_LAYER
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_origins.resize(LIMIT)
	_kick.resize(LIMIT)
	_ages.resize(LIMIT)
	_ages.fill(LIFE + 1.0)
	_tints.resize(LIMIT)
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void vertex() {
	MODELVIEW_MATRIX = mat4(vec4(length(MODEL_MATRIX[0].xyz),0.,0.,0.),
		vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
	NORMAL = vec3(0.,0.,1.);
}
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (1.0 - smoothstep(0.04, 1.0, dot(d,d)));
}
"""
	var quad := QuadMesh.new()
	quad.material = mat
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = quad
	multimesh.instance_count = LIMIT * GRAINS
	multimesh.visible_instance_count = 0

func emit_step(pos: Vector3, speed: float, surface_hint: StringName = &"") -> void:
	var kind := Ground.surface_at(pos.x, pos.z) if surface_hint == &"" else surface_hint
	if speed >= 0.3 and (kind == &"water" or (kind == &"dirt" and speed >= 4.0)):
		_emit(pos, kind, Vector3.ZERO, 0.65)

func emit_land(pos: Vector3, impact_speed: float) -> void:
	var kind := Ground.surface_at(pos.x, pos.z)
	if impact_speed >= (3.5 if kind == &"moss" else 1.5):
		_emit(pos, kind, Vector3.ZERO, clampf(impact_speed * 0.2, 0.6, 1.3))

func emit_skip(pos: Vector3, direction: Vector3, energy: float) -> void:
	var kind := Ground.surface_at(pos.x, pos.z)
	if kind == &"water":
		Audio.sfx(&"splash", pos, -10.0, 1.16 + energy * 0.16)
	var side := direction.cross(Vector3.UP).normalized()
	if side.is_zero_approx():
		side = Vector3.RIGHT
	for i in 5:
		var fan := side * (i - 2) * 0.095
		_emit(pos + fan, kind, fan * 18.0 - direction * 5.0, (1.25 + energy) * (0.8 + 0.2 * (i % 2)), true)

func emit_wheel(pos: Vector3, velocity: Vector3) -> void:
	var kind := Ground.surface_at(pos.x, pos.z)
	if velocity.length_squared() > 0.25 and kind != &"moss":
		_emit(pos, kind, -velocity, 0.5)

func _emit(pos: Vector3, kind: StringName, drift: Vector3, power: float, skip := false) -> void:
	var i := _next
	_next = (i + 1) % LIMIT
	if _ages[i] >= LIFE:
		active += 1
	_ages[i] = 0.0
	if not skip:
		pos.y = yard.ground_height(pos.x, pos.z)
	var tint := Color(0.65, 0.36, 0.14, 0.13)
	if kind == &"water":
		pos.y = maxf(pos.y, Wake.WATER_Y)
		tint = Color(0.45, 0.78, 0.93, 0.055)
		power *= 1.25
	elif kind == &"moss":
		tint = Color(1.0, 0.69, 0.12, 0.075) if skip else Color(0.32, 0.39, 0.09, 0.065)
	_origins[i] = pos
	_tints[i] = tint # alpha stores diameter in centimetres
	_kick[i] = Vector3(drift.x, 0, drift.z).limit_length(6.0) * 0.055 + Vector3.UP * power

static func opacity(age: float) -> float:
	return 0.49 * (1.0 - smoothstep(0.0, LIFE, age))

func _advance(dt: float) -> void:
	if active == 0:
		return
	var n := 0
	for i in LIMIT:
		if _ages[i] >= LIFE:
			continue
		_ages[i] += dt
		if _ages[i] >= LIFE:
			active -= 1
			continue
		var u := _ages[i] / LIFE
		var tint := _tints[i]
		var size := tint.a * (0.8 + u * 0.5)
		tint.a = opacity(_ages[i])
		for j in GRAINS:
			var angle := i * 2.4 + j * 1.57
			var offset := Vector3(cos(angle), 0, sin(angle)) * (0.025 + u * 0.19)
			offset += _kick[i] * (u * LIFE)
			offset.y = size * 0.5 + offset.y * (1.0 - u) * (1.4 + j * 0.42)
			multimesh.set_instance_transform(n, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), _origins[i] + offset))
			multimesh.set_instance_color(n, tint)
			n += 1
	multimesh.visible_instance_count = n
	visible = n > 0

func _physics_process(dt: float) -> void:
	_scan -= dt
	if _scan <= 0:
		_scan = 0.4
		for group in [&"player", &"creatures"]:
			for actor in get_tree().get_nodes_in_group(group):
				if actor is Node3D and actor.get_world_3d() == get_world_3d():
					_watch(actor, false)
		var world := yard.get_parent()
		if "trolley" in world and is_instance_valid(world.trolley):
			_watch(world.trolley, true)
	for actor in _tracks:
		_sample(actor, _tracks[actor], dt)
	_advance(dt)

func _watch(actor: Node3D, cart: bool) -> void:
	if not _tracks.has(actor):
		var track := Track.new()
		track.cart = cart
		track.runner = actor.has_signal("skipped")
		_tracks[actor] = track
		if track.runner and not actor.is_connected("skipped", emit_skip):
			actor.connect("skipped", emit_skip)
		actor.tree_exiting.connect(_forget.bind(actor), CONNECT_ONE_SHOT)

func _forget(actor: Node3D) -> void:
	_tracks.erase(actor)
	if actor.has_signal("skipped") and actor.is_connected("skipped", emit_skip):
		actor.disconnect("skipped", emit_skip)

# Two progressively smaller kicks of water after running out of a puddle.
func _footprint(track: Track, contact: Vector3, speed: float) -> void:
	var kind := Ground.surface_at(contact.x, contact.z)
	if kind == &"water":
		if track.wet_steps == 0:
			Audio.sfx(&"splash", contact, -13.0, 1.28)
		track.wet_steps = 2
	elif track.wet_steps > 0:
		_emit(contact, &"water", -track.velocity, 0.38 * track.wet_steps, true)
		track.wet_steps -= 1
	elif kind == &"moss" and speed > 3.0 and track.side > 0:
		_emit(contact, kind, -track.velocity, 0.76, true)
	emit_step(contact, speed, kind)

func _sample(actor: Node3D, track: Track, dt: float) -> void:
	if not actor.is_visible_in_tree() or (track.cart and (actor.racing or not (actor.follow_enabled or actor.driving))):
		track.wet_steps = 0
		track.last = Vector3.INF
		return
	var pos := actor.global_position
	var delta := pos - track.last
	track.last = pos
	if delta.length_squared() > 1.0:
		track.wet_steps = 0
		track.velocity = Vector3.ZERO
		track.stride = 0
		track.airborne = false
		return
	var previous := track.velocity
	track.velocity = delta / dt
	if delta == Vector3.ZERO and not track.airborne:
		return
	var gap: float = pos.y - yard.ground_height(pos.x, pos.z)
	if gap > 0.08:
		track.airborne = true
		return
	if track.airborne:
		track.airborne = false
		emit_land(pos, -minf(previous.y, track.velocity.y))
		track.stride = 0
		return
	delta.y = 0
	var speed := delta.length() / dt
	if speed < 0.3:
		return
	track.stride += delta.length()
	var turning := speed > 3.8 and previous.length_squared() > 9.0 and previous.normalized().dot(delta.normalized()) < 0.85
	if track.stride < (0.48 if track.cart else 0.78) and not (turning and track.stride > 0.25):
		return
	track.stride = 0
	track.side = -track.side
	var runner: bool = track.runner and actor.can_move and not actor.cart_attached and not actor.sneaking and not actor.staff.busy()
	var right := delta.normalized().cross(Vector3.UP) if runner else actor.global_basis.x
	var contact := pos + right * track.side * (1.163 if track.cart else 0.12)
	if runner:
		_footprint(track, contact, speed)
		return
	if track.cart:
		contact += actor.global_basis.z * 0.99
	if turning and Ground.surface_at(contact.x, contact.z) == &"moss":
		_emit(contact, &"moss", -track.velocity, 0.55)
	elif track.cart:
		emit_wheel(contact, track.velocity)
	else:
		emit_step(contact, speed)
