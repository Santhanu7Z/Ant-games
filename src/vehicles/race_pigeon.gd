extends Node3D
## The first race's pigeon: assets/models/vehicles/pigeon.glb, the owner's
## skinned bird prepared by tools/assets/vehicles/pigeon.py. This is the puppet;
## what it does and when is in src/vehicles/pigeon_stage.gd.
##
## The flap is the model's own animation, sought by hand; sweep, talons, neck and
## bill are bone offsets laid on top.
const Kit = preload("res://src/vehicles/part_kit.gd")
const STAND := 10.0          # body above the road when its feet are on it
const REACH := 6.8          # how far ahead of its feet the bill comes down
# Seconds into metarigAction_004: one full beat from the top, and two held poses.
const BEAT_FROM := 0.4
const BEAT_LENGTH := 1.4
const RAISED := 1.8
const LEVEL := 0.72
const BILL_TIP := Vector3(0.0, -0.0215, 0.0115)
const MODEL := "res://assets/models/vehicles/pigeon.glb"
const HINGE := Vector3(0.0, 0.0935, 0.0965)      # corner of the mouth in the rig, as in pigeon.py
const BIRD_LAYER := 1 << 10  # the ambush's fill light reaches only the bird

static var _feathers: Shader      # made once, so that it is ready when the bird lands

var sun := Vector3(0.35, 0.72, -0.6).normalized()    # towards the light
var _model: Node3D
var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _fill: DirectionalLight3D
var _meal: Node3D
var spread := 0.0       # how far the far wing is let down for the camera
var _marks: Array[Decal] = []      # the dark under each foot

## The bird is the heaviest model in the game and flies once. Read it in the background while the
## first race runs, so its arrival does not stutter, and let it go when the race is over.
static func fetch() -> void:
	if DisplayServer.get_name() != "headless":
		ResourceLoader.load_threaded_request(MODEL)

## True once, when the model has arrived.
static func arrived() -> bool:
	return _feathers == null and ResourceLoader.load_threaded_get_status(MODEL) == ResourceLoader.THREAD_LOAD_LOADED

static func release() -> void:
	_feathers = null
	if ResourceLoader.load_threaded_get_status(MODEL) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
		ResourceLoader.load_threaded_get(MODEL)
	Kit.drop("pigeon")

func _ready() -> void:
	_model = Kit.part("pigeon")
	add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	_player = _model.find_children("*", "AnimationPlayer", true, false)[0]
	_player.play(_player.get_animation_list()[0])
	_player.pause()
	_dress()
	visible = false
	for light in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		if light.shadow_enabled:
			sun = light.global_basis.z.normalized()
	# A soft warm fill from the camera's side, on the bird and nothing else.
	_fill = DirectionalLight3D.new()
	_fill.light_color = Color(1.0, 0.88, 0.74)
	_fill.light_energy = 1.9
	_fill.light_specular = 0.2
	_fill.light_cull_mask = BIRD_LAYER
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_fill)
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	soft.gradient.colors = PackedColorArray([Color(0.02, 0.015, 0.02, 0.92), Color(0.02, 0.015, 0.02, 0.85), Color(0.02, 0.015, 0.02, 0.0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	for foot in 2:
		var mark := Decal.new()
		mark.texture_albedo = soft
		mark.size = Vector3(6.4, 1.2, 7.6)
		mark.top_level = true
		mark.visible = false
		add_child(mark)
		_marks.append(mark)

## Swap the model's plain surfaces for the feather shader, by surface name.
func _dress() -> void:
	_feathers = load("res://shaders/pigeon.gdshader")
	const KINDS := {"body": 0, "wing": 0, "feeathers": 1, "Material_001": 3, "Material.001": 3}
	const MAPS := {0: "pigeon_body", 1: "pigeon_vane"}
	for mesh in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers |= BIRD_LAYER
		mesh.extra_cull_margin = 40.0
		for i in mesh.mesh.get_surface_count():
			var kind: int = KINDS.get(mesh.mesh.surface_get_name(i), 0)
			var material := ShaderMaterial.new()
			material.shader = _feathers
			material.set_shader_parameter("kind", kind)
			if MAPS.has(kind):
				material.set_shader_parameter("grain", load(Kit.DIR + MAPS[kind] + "_d.png"))
				material.set_shader_parameter("relief", load(Kit.DIR + MAPS[kind] + "_n.png"))
			mesh.set_surface_override_material(i, material)

## Turn a bone by `angle` about an axis of the rig (+x its left, +y up, +z
## ahead), on top of whatever the animation has set this frame.
func _turn(bone: String, axis: Vector3, angle: float) -> void:
	var i := _skeleton.find_bone(bone)
	if i < 0 or is_zero_approx(angle):
		return
	var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i)).basis.get_rotation_quaternion()
	var now := _skeleton.get_bone_global_pose(i).basis.get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(i, above.inverse() * Quaternion(axis, angle) * now)

## at: seconds into the animation. sweep: wings drawn back. neck: bowed.
## talons: legs thrown forward. gape: bill open. glance: head turned to its left.
func _pose(at: float, sweep: float, neck: float, talons: float, gape: float, glance: float = 0.0) -> void:
	# The importer drops tracks that never change (legs, neck, bill), so the
	# offsets below would pile up frame on frame without this.
	_skeleton.reset_bone_poses()
	_player.seek(at, true)
	var cam := get_viewport().get_camera_3d()
	var seen := 0.0 if cam == null else _skeleton.global_basis.x.normalized().dot((cam.global_position - global_position).normalized())
	for side in [["_L", 1.0], ["_R", -1.0]]:
		_turn("Wing" + side[0], Vector3.UP, side[1] * sweep * 0.65)
		# The wing on the far side is held lower, or the lens sees only its edge.
		var far := clampf(-seen * side[1] * 1.6, 0.0, 1.0) * spread
		_turn("Wing" + side[0], Vector3.BACK, -side[1] * far * 0.42)
		_turn("Wing" + side[0], Vector3.UP, side[1] * far * 0.35)
		_turn("Wing_001" + side[0], Vector3.UP, side[1] * sweep * 0.45)
		_turn("Wing_002" + side[0], Vector3.UP, side[1] * sweep * 0.35)
		_turn("thigh" + side[0], Vector3.RIGHT, -talons * 0.5)
		_turn("thigh" + side[0], Vector3.BACK, side[1] * talons * 0.10)      # clear of each other
		_turn("foot" + side[0], Vector3.RIGHT, -talons * 0.1)
		for toe in ["t_middle", "t_ring", "t_index"]:      # hooked to strike
			_turn(toe + "_002" + side[0], Vector3.RIGHT, talons * 0.35)
			_turn(toe + "_003" + side[0], Vector3.RIGHT, talons * 0.35)
	neck -= 0.45          # the rig rests with its head hung; a pigeon carries it high
	_turn("neck_001", Vector3.RIGHT, neck * 0.55)
	_turn("neck_002", Vector3.RIGHT, neck * 0.45)
	_turn("head", Vector3.RIGHT, neck * 0.2 - 0.30 * smoothstep(0.4, 0.9, neck))      # bowed low, it still looks ahead
	_turn("neck_002", Vector3.UP, glance * 0.5)
	_turn("head", Vector3.UP, glance * 0.5)
	_jaw(gape * 0.45)

## Open the bill. The rig's jaw bone sits well above the mouth, and turning about
## it would slide the jaw off the upper half, so it is moved to turn about HINGE.
func _jaw(angle: float) -> void:
	var i := _skeleton.find_bone("beak_001_B")
	var rest := _skeleton.get_bone_global_rest(i)
	var in_bone := rest.affine_inverse() * HINGE
	var before := _skeleton.get_bone_pose(i) * in_bone
	var head_turn := _skeleton.get_bone_global_pose(_skeleton.find_bone("head")).basis.orthonormalized() * _skeleton.get_bone_global_rest(_skeleton.find_bone("head")).basis.orthonormalized().inverse()
	_turn("beak_001_B", head_turn.x.normalized(), angle)
	_skeleton.set_bone_pose_position(i, _skeleton.get_bone_pose_position(i) + before - _skeleton.get_bone_pose(i) * in_bone)

## Feet flat on the road, whatever the body and legs above them do.
func _plant(weight: float) -> void:
	for bone in ["foot_L", "foot_R"]:
		var i := _skeleton.find_bone(bone)
		var turned := _skeleton.get_bone_global_pose(i).basis.orthonormalized() * _skeleton.get_bone_global_rest(i).basis.orthonormalized().inverse()
		var up := (_skeleton.global_basis.orthonormalized().inverse() * Vector3.UP).normalized()
		var fix := Quaternion((turned * Vector3.UP).normalized(), up)
		_turn(bone, fix.get_axis(), wrapf(fix.get_angle(), -PI, PI) * weight)

## The time of a point in the beat: 0 wings up, 0.5 wings down.
func _beat(beats: float) -> float:
	return BEAT_FROM + fposmod(beats, 1.0) * BEAT_LENGTH

func _at(bone: String) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)).origin

func bill() -> Vector3:
	# The bone sits half way along; BILL_TIP is from there to the point, at rest.
	var i := _skeleton.find_bone("beak_002_T")
	var now := _skeleton.get_bone_global_pose(i)
	var turned := now.basis.orthonormalized() * _skeleton.get_bone_global_rest(i).basis.orthonormalized().inverse()
	return _skeleton.global_transform * (now.origin + turned * BILL_TIP)

func head() -> Vector3:
	return _at("head")

## One frame of the performance. at: the body, or the ground under the feet once `stand` is 1.
## face: the way it looks along the ground. p: wings (seconds into the model's own beat),
## sweep, neck, talons, gape and glance as in _pose, and how far its weight is on its feet.
func perform(at: Vector3, face: Vector3, pitch: float, roll: float, p: Dictionary) -> void:
	visible = true
	var stand: float = p.get("stand", 0.0)
	var turn := atan2(-face.x, -face.z)
	global_position = at
	_pose(p.get("wings", RAISED), p.get("sweep", 0.0), p.get("neck", 0.0), p.get("talons", 0.0), p.get("gape", 0.0), p.get("glance", 0.0))
	global_basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	_step(p.get("stride", 0.0))
	if stand > 0.0:
		_plant(stand)
		# Its weight is on its feet: whatever the body does, the soles stay down.
		var sole := minf(_at("toe_L").y, _at("toe_R").y)
		global_position.y += (at.y + 0.30 - sole) * stand
	for foot in _marks.size():
		var toe := _at(["toe_L", "toe_R"][foot])
		_marks[foot].visible = stand > 0.1
		_marks[foot].modulate.a = stand * (1.0 - smoothstep(0.6, 5.0, toe.y - at.y))
		_marks[foot].global_transform = Transform3D(Basis(Vector3.UP, turn), Vector3(toe.x, at.y, toe.z))
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var from := (cam.global_position - global_position).normalized()
		_fill.look_at_from_position(global_position + from * 30.0 - Vector3.UP * 8.0, global_position)

## The legs pass each other: -1 left leg ahead, 1 right leg ahead.
func _step(stride: float) -> void:
	for side in [["_L", -1.0], ["_R", 1.0]]:
		_turn("thigh" + side[0], Vector3.RIGHT, -stride * side[1] * 0.42)

## Onyx goes from his seat to the bill. His cart is left where it stood.
func take(rider: Node3D) -> void:
	_meal = rider
	var size := rider.global_basis.get_scale()
	rider.reparent(self)
	rider.scale = size   # scale-ok: keeps the size he had in the cart
	for mesh in rider.find_children("*", "GeometryInstance3D", true, false):
		mesh.layers |= BIRD_LAYER      # the same light finds him in the bill
	rider.play_action(&"fall")

## Held across the bill, legs going. Less and less.
func hold(seconds: float) -> void:
	if _meal == null:
		return
	var fight := exp(-maxf(0.0, seconds - 1.2) * 0.9)
	var kick := sin(seconds * 24.0) * 0.18 * fight
	_meal.global_position = bill() - Vector3.UP * 0.7
	_meal.rotation = Vector3(0.3 + kick, 1.5, 1.35 + kick * 0.6)
