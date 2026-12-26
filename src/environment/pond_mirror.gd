extends SubViewport
## Reflect the active camera in the pond plane. No second world or duplicate yard.
const WATER_LAYER := 1 << 18
const LEVEL := -0.05
var mirror := Camera3D.new()
var water: ShaderMaterial
var centre: Vector3

func setup(parent: Node3D, material: ShaderMaterial, at: Vector3) -> void:
	water = material
	centre = at
	process_priority = 100
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	parent.add_child(self)
	add_child(mirror)
	mirror.current = true

func _process(_dt: float) -> void:
	var main := get_parent().get_viewport()
	var eye := main.get_camera_3d()
	var active := eye != null and eye.global_position.y > LEVEL and eye.global_position.distance_to(centre) < 26.0
	if not active:
		render_target_update_mode = SubViewport.UPDATE_DISABLED
		water.set_shader_parameter("use_planar", false)
		return
	var dims := Vector2i(main.get_visible_rect().size)
	if dims.x < 2 or dims.y < 2:
		return
	if size != dims:
		size = dims
	mirror.cull_mask = eye.cull_mask & ~WATER_LAYER
	mirror.keep_aspect = eye.keep_aspect
	mirror.set_perspective(eye.fov, eye.near, eye.far)
	var pose := eye.get_camera_transform()
	pose.origin.y = 2.0 * LEVEL - pose.origin.y
	# Invert the reflected up axis to keep a right-handed camera. Undo in the sampler.
	pose.basis = Basis(pose.basis.x.bounce(Vector3.UP), -pose.basis.y.bounce(Vector3.UP), pose.basis.z.bounce(Vector3.UP))
	mirror.global_transform = pose
	water.set_shader_parameter("planar", get_texture())
	water.set_shader_parameter("use_planar", true)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
