extends Node3D
## The first race's pigeon: assets/models/vehicles/pigeon.glb, the owner's
## skinned bird prepared by tools/assets/vehicles/pigeon.py. Times are seconds
## since the ambush.
##
## It stoops down the line of the sun, so its real shadow is on the road before
## much can be seen of the bird. Then: flare and gust, landing on the road, one
## peck, and away with Onyx in its bill. The flap is the model's own animation,
## sought by hand; sweep, talons, neck and bill are bone offsets laid on top.
const Kit = preload("res://src/vehicles/part_kit.gd")
const Ambush = preload("res://src/vehicles/race_ambush.gd")
const GUST: float = Ambush.GUST_AT
const TAKE: float = Ambush.TAKE_AT
const LIFT := 2.45          # legs push off
const GONE := 4.6
const HIGH := 170.0         # cm up the sun's ray when the shadow first shows
const HOVER := 19.0         # cm up when its wings open, the tail clear of the road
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

var victim := -1
var gusted := false
var sun := Vector3(0.35, 0.72, -0.6).normalized()    # towards the light
## Which side of the road the camera takes: +1 or -1 along ahead x up.
var stage := 0.0
var stage_lane := 0.0      # Pip's lane when it struck
var _model: Node3D
var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _fill: DirectionalLight3D
var _meal: Node3D
var _perch := Vector3.ZERO
var _facing := 0.0
var _left := Vector3.ZERO       # where it took off
var _pitch := 0.0
var spread := 1.0       # how far the far wing is let down for the camera
var _marks: Array[Decal] = []      # the dark under each foot

const FEATHERS := """
shader_type spatial;
render_mode cull_disabled, fog_disabled;      // close enough that no haze lies between
uniform int kind = 0;         // 0 body and arm skin, 1 flight and contour feathers, 3 eye
uniform sampler2D grain : hint_default_white, filter_linear_mipmap_anisotropic;   // value, roughness
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;

void fragment() {
	vec3 base = COLOR.rgb;
	float rough = 0.7;
	float specular = 0.18;
	bool bare = UV2.x > 0.5;
	float sheen = 0.0;
	if (kind < 2 && !bare) {
		if (kind == 1 && !FRONT_FACING) {
			base = mix(base, vec3(0.36, 0.39, 0.45), UV2.y < -1.5 ? 0.9 : max(UV2.y, 0.0));      // a rock dove is white under the wing
		}
		vec3 g = texture(grain, UV).rgb;
		bool contour = kind == 1 && UV2.x > 0.02;      // body feathers carry their own number
		if (contour) {
			g.b = 0.48 + (UV2.x - 0.24) * 1.1;
		}
		base *= g.r * 1.2;
		rough = g.g;
		NORMAL_MAP = texture(relief, UV).rgb;
		NORMAL_MAP_DEPTH = (kind == 0 ? 0.8 : 0.55) * (contour ? 1.0 - 0.7 * COLOR.a : 1.0);
		// The collar: green low down, violet above, shifting with the view and
		// broken up feather by feather.
		float edge = 1.0 - abs(dot(NORMAL, VIEW));
		float turn = smoothstep(0.25, 0.85, COLOR.a) * 0.4 + edge * 0.9 - 0.1 + (g.b - 0.5) * (contour ? 0.75 : 0.75);      // each feather catches it at its own angle
		vec3 hue = mix(vec3(0.02, 0.17, 0.11), vec3(0.15, 0.035, 0.17), clamp(turn, 0.0, 1.0));
		float glint = COLOR.a * smoothstep(0.0, 0.5, COLOR.a + (g.r - 0.75) * 0.9) * (0.35 + 0.65 * smoothstep(0.55, 1.0, g.r + (g.b - 0.5) * 0.5));
		// Each feather keeps its own shade under the colour: dark at the root, bright at the rim.
		hue *= contour ? 1.35 * clamp(pow(COLOR.g / 0.16, 1.4), 0.30, 2.0) * (0.88 + g.b * 0.24) : 1.0;
		base *= mix(1.0, 0.80, smoothstep(0.35, 1.0, 0.5 - 0.5 * dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)) * (contour || kind == 0 ? 1.0 : 0.0));      // the belly keeps its own shade
		base *= kind == 0 ? 0.90 : 1.0;      // down between feathers lies in their shade
		if (kind == 0) {      // bare skin between the feathers stays dark
			hue = vec3(0.045, 0.05, 0.06);
		}
		base = mix(base, hue, min(1.0, glint * 1.35));
		rough = mix(rough, 0.66, glint);
		specular = mix(specular, 0.14, glint);
	} else if (kind == 3) {
		// Orange iris, black pupil, a pale ring of bare lid and one catch of sky.
		vec2 p = (UV - 0.5) * 2.0;
		float r = length(p);
		float fleck = 0.85 + 0.3 * fract(sin(atan(p.y, p.x) * 41.0) * 93.7);
		base = mix(vec3(0.82, 0.19, 0.004) * fleck, vec3(0.34, 0.03, 0.002), smoothstep(0.45, 0.72, r));
		base = mix(vec3(0.004), base, smoothstep(0.38, 0.43, r));
		base = mix(base, vec3(0.012), smoothstep(0.67, 0.72, r));
		base = mix(base, vec3(1.0), 1.0 - smoothstep(0.09, 0.13, length(p - vec2(0.17, 0.24))));
		// A heavy lid, lower toward the bill, and the shadow under it.
		float lid = p.y - (0.58 - 0.16 * p.x);
		base *= mix(0.35, 1.0, smoothstep(0.0, -0.45, lid));
		base = mix(base, vec3(0.020, 0.021, 0.026), smoothstep(-0.02, 0.03, lid));
		rough = r < 0.74 && lid < 0.0 ? 0.05 : 0.6;
		specular = 0.5;
		// Seen edge-on, past the curve of the head, the feathers round it close over it.
		float turned = smoothstep(0.22, 0.45, abs(dot(NORMAL, VIEW)));
		base = mix(vec3(0.060, 0.064, 0.082), base, turned);
		specular *= turned;
		rough = mix(0.8, rough, turned);
	} else {
		rough = 0.34;      // satin horn and scale
		specular = 0.55;
	}
	ALBEDO = base;
	ROUGHNESS = rough;
	SPECULAR = specular;
	// Warm light bounced off the sunlit road and lawn: strongest on what faces
	// down, so the shaded side keeps its form instead of going flat and blue.
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float below = 0.5 - 0.5 * dot(NORMAL, up);
	EMISSION = base * (kind == 3 || bare ? vec3(kind == 3 ? 0.22 : 0.03) : mix(0.07, 0.40, below * below) * vec3(1.25, 1.0, 0.76));
	// Low sun shows through the flight feathers.
	if (kind == 1 && UV2.x < 0.02) {
		BACKLIGHT = base * 1.25 * vec3(1.0, 0.80, 0.58) * (0.25 + 0.75 * UV.y) * clamp(1.0 + UV2.y, 0.0, 1.0);
	}
}
"""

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
	if _feathers == null:
		_feathers = Shader.new()
		_feathers.code = FEATHERS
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

## Where it lands, or means to.
func perch() -> Vector3:
	return _perch

## Where the camera should look: the shadow first, then the bird itself.
func focus(t: float) -> Vector3:
	# The eye lifts to meet the bird as it comes out of the sun.
	return _perch.lerp(global_position, 0.5 * smoothstep(GUST * 0.25, GUST * 0.7, t))

func fly(t: float, drivers: Array[Node3D]) -> void:
	visible = t < GONE
	if victim < 0 or victim >= drivers.size() or drivers.is_empty():
		return
	var pip := drivers[0]
	var prey := drivers[victim]
	var ahead := -pip.global_basis.z if t < GUST else Vector3(sin(_facing + PI), 0, cos(_facing + PI))
	ahead = Vector3(ahead.x, 0, ahead.z).normalized()
	var turn := atan2(-ahead.x, -ahead.z)
	var right := ahead.cross(Vector3.UP)
	if stage == 0.0:
		stage = 1.0 if stage_lane <= 0.0 else -1.0
	# It lands three-quarters on to the camera, so the eye and bill are in view.
	var aside := lerpf(0.62, 0.95, smoothstep(GUST, TAKE - 0.18, t))
	var face := (-ahead * cos(aside) + right * stage * sin(aside)).normalized()
	var swing := PI + wrapf(atan2(-face.x, -face.z) - atan2(ahead.x, ahead.z), -PI, PI)
	var roll := 0.0
	if t < GUST:
		# The shadow runs down the road to Pip and stays on him, growing sharp.
		var u := t / GUST
		var spot := pip.global_position + ahead * lerpf(85.0, 9.0, smoothstep(0.0, 0.62, u))
		var up := HOVER + (HIGH - HOVER) * (1.0 - pow(u, 1.35)) * (1.0 - smoothstep(0.62, 0.92, u) * 0.72)
		_perch = spot
		_facing = turn
		turn += swing
		# Off the ray at the very end, to hang over the road in front of him.
		global_position = (spot + sun * up / maxf(0.2, sun.y)).lerp(spot + Vector3.UP * up, smoothstep(0.70, 1.0, u))
		var flare := smoothstep(0.80, 0.99, u)
		_pitch = lerpf(-0.65, 0.12, flare)
		roll = 0.55 * sin(smoothstep(0.05, 0.92, u) * PI) - stage * 0.34 * flare
		# Wings drawn back for the stoop, then thrown up and open, talons first.
		_pose(lerpf(LEVEL, RAISED, flare), lerpf(1.0, 0.0, flare), 0.75 * flare, flare, 0.4 + 0.75 * flare, stage * 0.8 * flare)
	elif t < LIFT:
		if t < TAKE:
			_perch = prey.global_position - face * REACH
		var down := smoothstep(GUST, TAKE - 0.18, t)
		var from := pip.global_position + ahead * 9.0
		from = Vector3(from.x, HOVER + prey.global_position.y, from.z)
		var land := _perch + Vector3.UP * STAND
		global_position = from.lerp(land, down) + Vector3.UP * sin(down * PI) * 1.5
		# It comes down turning, to face him.
		turn += swing
		roll = 0.35 * sin(down * PI) - stage * 0.34 * (1.0 - down)
		var beating := 1.0 - smoothstep(TAKE - 0.25, TAKE, t)
		var peck := smoothstep(TAKE - 0.20, TAKE - 0.02, t) * (1.0 - smoothstep(TAKE - 0.02, TAKE + 0.13, t))
		var gulp := smoothstep(TAKE + 0.25, TAKE + 0.5, t)
		_pitch = lerpf(0.12, 0.0, down) - peck * 0.42 + gulp * 0.12
		# The first stroke is the gust; on the ground it keeps the wings raised.
		var wings := _beat((t - GUST) * 3.6) if beating > 0.5 else RAISED + 0.05 * sin(t * 9.0)
		# The bill gapes on the way down and shuts on him.
		var gape := 1.15 * (1.0 - smoothstep(TAKE - 0.04, TAKE, t)) + 0.42 * smoothstep(TAKE - 0.04, TAKE, t)
		_pose(wings, 0.0, lerpf(0.75, 0.15, down) + peck * 1.15 - gulp * 0.2, 1.0 - down, gape, stage * (0.8 * (1.0 - down) - 0.55 * smoothstep(TAKE - 0.05, TAKE + 0.2, t)))
		_left = global_position
	else:
		var w := t - LIFT
		turn += swing
		var crouch := sin(clampf(w / 0.22, 0.0, 1.0) * PI) * 1.4
		var climb := maxf(0.0, w - 0.15)
		# Straight over the camera's shoulder and out: it leaves the way it faces.
		global_position = _left - Vector3.UP * crouch - ahead * (10.0 * climb + 16.0 * climb * climb) + Vector3.UP * (13.0 * climb + 11.0 * climb * climb)
		var up := smoothstep(0.0, 0.25, climb)
		_pitch = lerpf(0.05, 0.45, up)
		roll = -0.25 * smoothstep(0.5, 1.4, climb)
		_pose(RAISED if climb <= 0.0 else _beat(climb * 3.8), 0.0, -0.1, 0.0, 0.3)
	global_basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, roll)
	if t >= GUST and t < LIFT:
		_plant(smoothstep(GUST + 0.2, TAKE - 0.18, t))
	if t >= TAKE - 0.18 and t < LIFT:
		# Its weight is on its feet: whatever the body does, the soles stay down.
		var sole := minf(_at("toe_L").y, _at("toe_R").y)
		global_position.y += (_perch.y + 0.30 - sole) * smoothstep(TAKE - 0.18, TAKE, t)
		_left = global_position
	for foot in _marks.size():
		var toe := _at(["toe_L", "toe_R"][foot])
		_marks[foot].visible = t > GUST and t < LIFT + 0.2
		_marks[foot].modulate.a = 1.0 - smoothstep(0.6, 5.0, toe.y - _perch.y)
		_marks[foot].global_transform = Transform3D(Basis(Vector3.UP, turn), Vector3(toe.x, _perch.y, toe.z))
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var from := cam.global_position - global_position
		_fill.look_at_from_position(global_position + from.normalized() * 30.0 - Vector3.UP * 8.0, global_position)
	_carry(t, prey)

## Onyx goes from his seat to the bill. His cart is left where it stood.
func _carry(t: float, prey: Node3D) -> void:
	if t < TAKE:
		return
	if _meal == null:
		_meal = prey.rider_mount().get_node_or_null("Rider")
		if _meal == null:
			return
		var scale_now := _meal.global_basis.get_scale()
		_meal.reparent(self)
		_meal.scale = scale_now   # scale-ok: keeps the size he had in the cart
		for mesh in _meal.find_children("*", "GeometryInstance3D", true, false):
			mesh.layers |= BIRD_LAYER      # the same light finds him in the bill
		if _meal.has_method("play_action"):
			_meal.play_action(&"fall")
	# Held across the bill, legs going.
	var kick := sin(t * 31.0) * 0.18
	_meal.global_position = bill() - Vector3.UP * 0.7
	_meal.rotation = Vector3(0.3 + kick, 1.5, 1.35 + kick * 0.6)
