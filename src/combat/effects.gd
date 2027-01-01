extends RefCounted
## Short-lived fight effects: swing ribbon, shell chips, dust.
const LIFE := 0.24

static var _soft: GradientTexture2D

static func _host(near: Node) -> Node:
	return near.get_parent() if near.is_inside_tree() and DisplayServer.get_name() != "headless" else null

static func _soft_dot() -> GradientTexture2D:
	if _soft == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = ramp
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(0.5, 0.0)
		_soft.width = 64
		_soft.height = 64
	return _soft

## A thin, warm ribbon of air following the staff.
static func swing(body: Node3D, direction: Vector3, move: Dictionary) -> void:
	if _host(body) == null:
		return
	if move.get("arc", 0.0) == 180.0:
		return  # the full circle is drawn at impact
	var width := deg_to_rad(float(move.get("arc", 72.0)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(29):
		var u := i / 28.0
		var a := lerpf(-width, width, u) * float(move.side)
		var dir := Vector3(sin(a), 0, -cos(a))
		for edge in [0.0, 1.0]:
			tool.set_uv(Vector2(u, edge))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(dir * lerpf(1.45 - 0.35 * sin(PI * u), 1.75, edge))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/combat/swing.gdshader")
	mat.set_shader_parameter("power", clampf(float(move.power) / 2.0, 0.4, 1.2))
	node.material_override = mat
	body.add_child(node)
	node.position = Vector3.UP * (0.32 if width > 2.0 else 0.8)
	node.basis = Basis(Vector3.UP, atan2(-direction.x, -direction.z)) * Basis(Vector3.FORWARD, float(move.tilt))
	var tween := node.create_tween()
	tween.tween_interval(maxf(0.0, float(move.land) - 0.09))
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("sweep", v), 0.0, 1.6, LIFE)
	tween.tween_callback(node.queue_free)

static func _burst(near: Node, at: Vector3, amount: int, life: float) -> CPUParticles3D:
	var host := _host(near)
	if host == null:
		return null
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	host.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	return p

## Flakes of shell knocked loose, never blood.
static func chips(near: Node, at: Vector3, force: float) -> void:
	var p := _burst(near, at, int(12 * force), 0.6)
	if p == null:
		return
	var flake := PrismMesh.new()
	flake.size = Vector3(0.06, 0.05, 0.012)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#7a3a1c")
	mat.roughness = 0.35
	mat.rim_enabled = true
	flake.material = mat
	p.mesh = flake
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 1.5 * force
	p.initial_velocity_max = 4.0 * force
	p.angular_velocity_max = 700.0
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	p.particle_flag_rotate_y = true
	p.emitting = true
	var spark := _burst(near, at, 1, 0.12)
	spark.mesh = _puff(Color(1.0, 0.82, 0.5, 0.9), 0.7 * force, true)
	spark.gravity = Vector3.ZERO
	spark.initial_velocity_max = 0.0
	spark.emitting = true

static func dust(near: Node, at: Vector3, force: float) -> void:
	var p := _burst(near, at + Vector3.UP * 0.08, int(14 * force) + 4, 0.75)
	if p == null:
		return
	p.mesh = _puff(Color(0.62, 0.48, 0.32, 0.30), 0.55, false)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.direction = Vector3.UP
	p.spread = 88.0
	p.initial_velocity_min = 0.5 * force
	p.initial_velocity_max = 1.9 * force
	p.damping_min = 2.0
	p.damping_max = 3.0
	p.gravity = Vector3(0, 0.15, 0)
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.2))
	p.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	p.emitting = true

## The warning before a creature strikes: dust kicked at its feet and a pale
## ring that opens quickly along the ground.
static func tell(near: Node3D, at: Vector3, radius: float) -> void:
	if _host(near) == null:
		return
	dust(near, at, 0.6)
	ring(near, radius * 1.2, radius * 3.0, Color(1.0, 0.88, 0.45))

## A flat ring on the ground about near, opening or closing from one radius to
## the other as it fades.
static func ring(near: Node3D, from: float, to: float, tint: Color) -> void:
	if _host(near) == null:
		return
	var circle := MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = 0.88
	shape.outer_radius = 1.0
	circle.mesh = shape
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint, 0.95)
	circle.material_override = mat
	near.get_parent().add_child(circle)
	circle.global_position = near.global_position + Vector3.UP * 0.08
	circle.scale = Vector3.ONE * from  # scale-ok: an effect ring, not a model
	var tween := circle.create_tween()
	tween.tween_property(circle, "scale", Vector3.ONE * to, 0.3)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(circle.queue_free)

static func _puff(colour: Color, size: float, bright: bool) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.albedo_texture = _soft_dot()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.proximity_fade_enabled = true
	mat.proximity_fade_distance = 0.3
	if bright:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	quad.material = mat
	return quad

static func catch_staff(body: Node3D, direction: Vector3, perfect: bool) -> void:
	var spot := body.global_position + Vector3.UP * 0.85 + direction * 0.65
	preload("res://src/audio/audio.gd").sfx(&"deflect" if perfect else &"brace", spot, 0.0 if perfect else 3.0, 1.0 if perfect else 0.85)
	chips(body, spot, 1.7 if perfect else 0.65)
	if perfect:
		ring(body, 0.35, 1.3, Color(1.0, 0.72, 0.24))
