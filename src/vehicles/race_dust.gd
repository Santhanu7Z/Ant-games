extends Node3D
## Dust off the wheels, clods in mud, and puffs where carts meet. Soft round
## puffs lit from behind by the low sun.
const Course = preload("res://src/vehicles/race_course.gd")
const TINTS := [Color(0.84, 0.70, 0.50, 0.70), Color(0.30, 0.20, 0.13, 0.75), Color(0.90, 0.74, 0.50, 0.55), Color(0.62, 0.66, 0.36, 0.30),
	Color(0.70, 0.66, 0.60, 0.50), Color(0.60, 0.42, 0.20, 0.55), Color(0.55, 0.40, 0.26, 0.20), Color(0.88, 0.80, 0.64, 0.62), Color(0.45, 0.62, 0.25, 0.45), Color(0.45, 0.32, 0.22, 0.35)]
var _sparks: Array[CPUParticles3D] = []
var _trails: Array[CPUParticles3D] = []
var _bursts: Array[CPUParticles3D] = []
var _gusts: Array[CPUParticles3D] = []
var _next := 0
static var _puff: Mesh

static func puff() -> Mesh:
	if _puff == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _wisp()
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.roughness = 1.0
		m.metallic_specular = 0.0
		m.backlight_enabled = true
		m.backlight = Color(0.84, 0.70, 0.46)
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.5
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		quad.material = m
		_puff = quad
	return _puff

## A torn wisp, not a disc: noise eats into a soft round fall-off.
static func _wisp() -> Texture2D:
	const PIXELS := 128
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.022
	noise.fractal_octaves = 4
	var image := Image.create(PIXELS, PIXELS, true, Image.FORMAT_RGBA8)
	for y in range(PIXELS):
		for x in range(PIXELS):
			var r := Vector2(x - PIXELS * 0.5, y - PIXELS * 0.5).length() / (PIXELS * 0.5)
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf((1.0 - r) * 1.5 - (1.0 - n) * 1.05 + 0.12, 0.0, 1.0) * (1.0 - smoothstep(0.7, 1.0, r))
			image.set_pixel(x, y, Color(1, 1, 1, a * 0.9))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _cloud(amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = puff()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.gravity = Vector3(0, 0.25, 0)
	p.damping_min = 0.8
	p.damping_max = 1.8
	p.angle_min = -180.0
	p.angle_max = 180.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(0.4, 0.75))
	grow.add_point(Vector2(1, 1))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	add_child(p)
	return p

func follow(who: int, at: Transform3D, way: Vector3, body) -> void:
	_flare(who, at, way, body)
	while _trails.size() <= who:
		var trail := _cloud(150, 0.95)
		trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		trail.emission_box_extents = Vector3(0.9, 0.05, 0.35)
		trail.spread = 28.0
		_trails.append(trail)
	var p := _trails[who]
	p.global_transform = Transform3D(at.basis.orthonormalized(), at.origin - way * 1.3 + Vector3.UP * 0.24)
	var work: float = clampf(body.speed / 15.0, 0.0, 1.0) * 0.45 + body.spin_up * 0.8 + (0.7 if body.sliding() or body.drifting else 0.0) + (0.5 if body.surface == Course.Surface.DUST else 0.0)
	p.emitting = work > 0.12 and not body.airborne
	var tint: Color = TINTS[body.surface]
	tint.a *= clampf(0.30 + work * 0.5, 0.0, 0.75)
	p.color = tint
	p.direction = Vector3(0, 0.42, 1)
	p.initial_velocity_min = 0.5 + work * 1.0
	p.initial_velocity_max = 1.6 + work * 2.4
	var size := 1.25 + 1.1 * minf(1.3, work)
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.3

## Blue sparks for a drift worth a push, orange for a long one; a hot tail
## while any push lasts.
func _flare(who: int, at: Transform3D, way: Vector3, body) -> void:
	while _sparks.size() <= who:
		var p := CPUParticles3D.new()
		var bead := SphereMesh.new()
		bead.radius = 0.04
		bead.height = 0.08
		bead.radial_segments = 6
		bead.rings = 3
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.vertex_color_use_as_albedo = true
		bead.material = glow
		p.mesh = bead
		p.amount = 56
		p.lifetime = 0.22
		p.local_coords = false
		p.emitting = false
		p.spread = 40.0
		p.gravity = Vector3(0, -12.0, 0)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(1.0, 0.1, 0.1)
		add_child(p)
		_sparks.append(p)
	var p := _sparks[who]
	var tier: int = body.drift_tier()
	p.emitting = tier > 0 or body.boost > 0.0
	if not p.emitting:
		return
	p.global_position = at.origin - way * 1.6 + Vector3.UP * 0.35
	p.direction = -way + Vector3.UP * (0.8 if tier > 0 else 0.1)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 9.0
	if tier > 0:
		p.color = Color("#ff9a1f") if tier == 2 else Color("#48b9ff")
	else:
		p.color = Color("#ff8a12")

const Tools = preload("res://src/vehicles/race_traps.gd")

func scatter(at: Vector3, kind: int, ahead: Vector3) -> void:
	var tint: Color = [Color.WHITE, Color("#ec7097"), Color("#ae833a"), Color("#ffe7a0"), Color("#ffcc40"), Color.WHITE, Color("#ffb347")][kind]
	burst(at, 0.8, tint)
	var p := _bursts[_next]
	if kind == Tools.SAP:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 2.0
		p.emission_ring_inner_radius = 1.6
		p.emission_ring_height = 0.2
		p.direction = -ahead
		p.spread = 150.0
	elif kind == Tools.GUM:
		p.direction = -ahead
		p.spread = 12.0
	elif kind == Tools.STONE:
		p.scale_amount_max = 0.14
		p.scale_amount_min = 0.05
		p.initial_velocity_max = 6.0

func burst(at: Vector3, strength: float, tint: Color = TINTS[2]) -> void:
	if _bursts.size() < 4:
		var made := _cloud(18, 0.9)
		made.one_shot = true
		made.explosiveness = 0.95
		made.spread = 80.0
		made.direction = Vector3.UP
		made.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		made.emission_sphere_radius = 0.25
		_bursts.append(made)
	_next = (_next + 1) % _bursts.size()
	var p := _bursts[_next]
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.global_position = at + Vector3.UP * 0.25
	p.direction = Vector3.UP
	p.spread = 80.0
	p.color = Color(tint, 0.78)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4 + strength * 2.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.45 + strength * 0.5
	p.restart()

## The pigeon's wing stroke: a sheet of dust thrown outward along the ground,
## with scraps of leaf and down in it.
func gust(at: Vector3, ahead: Vector3, thick := 1.0) -> void:
	for kind in range(2):
		var p := _cloud(230 if kind == 0 else 70, 1.5 if kind == 0 else 1.7)
		p.one_shot = true
		p.explosiveness = 0.86
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = 7.0
		p.emission_ring_inner_radius = 2.0
		p.emission_ring_height = 0.4
		p.direction = -ahead + Vector3.UP * (0.05 if kind == 0 else 0.10)      # low, under the bird's face
		p.spread = 62.0
		p.flatness = 0.9 if kind == 0 else 0.8
		p.initial_velocity_min = 12.0
		p.initial_velocity_max = 34.0
		p.damping_min = 14.0
		p.damping_max = 24.0
		p.scale_amount_min = 1.2
		p.scale_amount_max = 3.4
		if thick > 1.0:      # seen slowly and from close by: a wall of it
			p.lifetime *= 1.9
			p.speed_scale = 2.2
			p.scale_amount_max = 5.2
		p.color = Color(0.80, 0.76, 0.68, minf(0.6, 0.17 * thick))      # pale stone dust: the low sun warms it
		if kind == 1:
			p.mesh = _scrap()
			p.gravity = Vector3(0, -16.0, 0)
			p.damping_min = 6.0
			p.damping_max = 14.0
			p.scale_amount_curve = null
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.1
			p.angular_velocity_min = -500.0
			p.angular_velocity_max = 500.0
			p.particle_flag_rotate_y = true
			p.color = Color.WHITE
			var tones := Gradient.new()
			tones.offsets = PackedFloat32Array([0.0, 0.35, 0.36, 0.7, 0.71, 1.0])
			tones.colors = PackedColorArray([Color("#6f8b34"), Color("#8fae45"), Color("#b0793a"), Color("#8a5426"), Color("#8f8a80"), Color("#a39c8f")])
			p.color_initial_ramp = tones
		p.global_position = Vector3(at.x, 0.4 + Course.BASE, at.z)
		p.emitting = true
		_gusts.append(p)

static func _scrap() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A small curled leaf or down feather, soft edged and cupped.
	const ROWS := 12
	var at := func(i: int, k: int) -> Vector3:
		var t := float(i) / ROWS
		var wide := 0.17 * pow(sin(minf(1.0, t * 1.04 + 0.02) * PI), 0.7)
		var x := (k - 2) * 0.5
		return Vector3(x * wide, 0.30 * (t - 0.45) * (t - 0.45) + 0.09 * x * x * sin(t * PI), t - 0.5)
	st.set_smooth_group(0)
	for i in range(ROWS):
		for k in range(4):
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
				st.add_vertex(at.call(i + q.x, k + q.y))
	st.index()
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(0.4, 0.4, 0.3)
	m.roughness = 0.8
	st.set_material(m)
	return st.commit()

func clear() -> void:
	for p in _trails + _bursts + _gusts + _sparks:
		p.queue_free()
	_sparks.clear()
	_gusts.clear()
	_trails.clear()
	_bursts.clear()
