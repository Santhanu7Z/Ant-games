extends Node3D
## The first race's pigeon: assets/models/vehicles/pigeon.glb, built by
## tools/assets/vehicles/pigeon.py. Times are seconds since the ambush.
##
## It stoops down the line of the sun, so its real shadow is on the road before
## anything can be seen of the bird. Then: flare and gust, landing on the road,
## one peck, and away with Onyx in its bill. The wings and neck bend in the
## vertex shader, so shadows bend with them.
const Kit = preload("res://src/vehicles/part_kit.gd")
const Ambush = preload("res://src/vehicles/race_ambush.gd")
const GUST: float = Ambush.GUST_AT
const TAKE: float = Ambush.TAKE_AT
const LIFT := 2.45          # legs push off
const GONE := 4.6
const HIGH := 170.0         # cm up the sun's ray when the shadow first shows
const STAND := 7.9          # body above the road when its feet are on it
const NECK := Vector3(0, 1.5, -5.0)     # the neck bends about here ...
const BILL := Vector3(0, 6.1, -14.7)    # ... and this is where it holds things
const WING_SPAN := 24.0

var victim := -1
var gusted := false
var sun := Vector3(0.35, 0.72, -0.6).normalized()    # towards the light
var _model: Node3D
var _wings: Array[Node3D] = []
var _skins: Array[ShaderMaterial] = []
var _meal: Node3D
var _perch := Vector3.ZERO
var _facing := 0.0
var _left := Vector3.ZERO       # where it took off
var _pitch := 0.0
var _neck := 0.0
## Which side of the road the camera takes: +1 or -1 along ahead x up.
var stage := 0.0
var stage_lane := 0.0      # Pip's lane when it struck

const FEATHERS := """
shader_type spatial;
render_mode cull_disabled;
uniform int kind = 0;         // 0 body skin, 1 single vane, 2 bill and legs, 3 eye
uniform bool neck_here = false;
uniform sampler2D grain : hint_default_white, filter_linear_mipmap_anisotropic;   // value, roughness
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform float bend = 0.0;     // the hand lags behind the arm, radians at the tip
uniform float fold = 0.0;     // the hand swept back at the wrist
uniform float neck = 0.0;     // bowed forward and down
uniform float flutter = 0.0;
varying vec3 at;
varying vec3 rest;
void vertex() {
	rest = VERTEX;
	float side = VERTEX.x < 0.0 ? -1.0 : 1.0;
	float out_ = abs(VERTEX.x);
	if (neck != 0.0) {
		float a = neck * smoothstep(-3.6, -9.0, VERTEX.z);
		vec2 q = VERTEX.yz - vec2(1.5, -5.0);
		VERTEX.yz = vec2(1.5, -5.0) + vec2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a));
		NORMAL.yz = vec2(NORMAL.y * cos(a) + NORMAL.z * sin(a), NORMAL.z * cos(a) - NORMAL.y * sin(a));
	}
	if (fold != 0.0) {
		float a = fold * smoothstep(7.0, 15.0, out_);
		vec2 q = vec2(out_ - 9.0, VERTEX.z);
		q = vec2(q.x * cos(a) - q.y * sin(a) * 0.4, q.y * cos(a) + max(q.x, 0.0) * sin(a));
		VERTEX.x = side * (q.x + 9.0);
		VERTEX.z = q.y;
		out_ = abs(VERTEX.x);
	}
	if (bend != 0.0 || flutter != 0.0) {
		float s = out_ / 24.0;
		float a = bend * s;
		VERTEX.y += out_ * sin(a) * 0.75;
		VERTEX.x *= mix(1.0, cos(a), 0.8);
		NORMAL.xy = vec2(NORMAL.x * cos(a) - side * NORMAL.y * sin(a), NORMAL.y * cos(a) + side * NORMAL.x * sin(a));
		// Air spills off the trailing edge feather by feather.
		VERTEX.y += flutter * smoothstep(2.0, 11.0, VERTEX.z) * s * sin(TIME * 46.0 + floor(VERTEX.x * 0.8) * 1.9);
	}
	at = VERTEX;
}
void fragment() {
	vec3 base = COLOR.rgb;
	float rough = 0.6;
	if (kind < 2) {
		vec2 g = texture(grain, UV).rg;
		base *= g.r * 1.18;
		rough = g.g;
		NORMAL_MAP = texture(relief, UV).rgb;
		NORMAL_MAP_DEPTH = kind == 0 ? 0.9 : 0.6;
	}
	float specular = 0.18;
	if (kind == 0 && neck_here) {
		// The collar: green low down, violet above, shifting with the view and
		// broken up feather by feather. It fades into the grey at both ends.
		float collar = smoothstep(-6.2, -8.0, rest.z) * (1.0 - smoothstep(-9.6, -11.0, rest.z));
		float edge = 1.0 - abs(dot(NORMAL, VIEW));
		float turn = smoothstep(2.5, 7.5, rest.y) + edge * 0.7 - 0.35;
		vec3 hue = mix(vec3(0.02, 0.17, 0.12), vec3(0.11, 0.045, 0.17), clamp(turn, 0.0, 1.0));
		float glint = collar * (0.55 + 0.45 * texture(grain, UV).r);
		base = mix(base, hue, glint * 0.82);
		rough = mix(rough, 0.42, glint);
		specular = mix(specular, 0.45, glint);
	}
	if (kind == 2) {
		rough = 0.55;
		specular = 0.3;
	}
	if (kind == 3) {
		rough = 0.07;
		specular = 0.6;
		EMISSION = COLOR.rgb * 0.16;
	}
	ALBEDO = base;
	// Sky and road bounce light back into the soft underside.
	if (kind != 3) {
		EMISSION = base * 0.09;
	}
	ROUGHNESS = rough;
	SPECULAR = specular;
	// Low sun shows through the flight feathers.
	if (kind == 1) {
		BACKLIGHT = base * vec3(0.45, 0.34, 0.26) * step(0.5, abs(at.x) / 9.0);
	}
}
"""

func _ready() -> void:
	_model = Kit.part("pigeon")
	add_child(_model)
	_dress(_model)
	for id in ["wing_l", "wing_r"]:
		_wings.append(_model.find_child(id, true, false))
	visible = false
	for light in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		if light.shadow_enabled:
			sun = light.global_basis.z.normalized()

## Swap the model's plain surfaces for the feather shader, by surface name.
## Wings and body have their own copies, because they bend differently.
func _dress(model: Node3D) -> void:
	var shader := Shader.new()
	shader.code = FEATHERS
	const KINDS := {"plumage": 0, "vane": 1, "bare": 2, "eye": 3}
	const MAPS := {0: "pigeon_body", 1: "pigeon_vane"}
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.extra_cull_margin = 30.0
		var wing: bool = str(mesh.name).begins_with("wing")
		for i in mesh.mesh.get_surface_count():
			var kind: int = KINDS.get(mesh.mesh.surface_get_name(i), 2)
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("kind", kind)
			material.set_shader_parameter("neck_here", not wing)
			if MAPS.has(kind):
				material.set_shader_parameter("grain", load(Kit.DIR + MAPS[kind] + "_d.png"))
				material.set_shader_parameter("relief", load(Kit.DIR + MAPS[kind] + "_n.png"))
			material.set_meta("wing", wing)
			mesh.set_surface_override_material(i, material)
			_skins.append(material)

## lift: shoulder angle. bend: how far the hand trails it. fold: 0 open.
func _pose(lift: float, bend: float, fold: float, sweep: float, flutter: float, neck: float) -> void:
	_neck = neck
	for i in range(_wings.size()):
		var side := -1.0 if i == 0 else 1.0
		_wings[i].rotation = Vector3(sweep * 0.25, -side * sweep, side * lift)
	for m in _skins:
		var wing: bool = m.get_meta("wing")
		m.set_shader_parameter("bend", bend if wing else 0.0)
		m.set_shader_parameter("fold", fold if wing else 0.0)
		m.set_shader_parameter("flutter", flutter if wing else 0.0)
		m.set_shader_parameter("neck", 0.0 if wing else neck)

func bill() -> Vector3:
	var q := BILL - NECK
	return global_transform * (NECK + Vector3(0, q.y * cos(_neck) + q.z * sin(_neck), q.z * cos(_neck) - q.y * sin(_neck)))

## Where it lands, or means to.
func perch() -> Vector3:
	return _perch

## Where the camera should look: the shadow first, then the bird itself.
func focus(t: float) -> Vector3:
	# The eye lifts to meet the bird as it comes out of the sun.
	return _perch.lerp(global_position, 0.5 * smoothstep(GUST * 0.4, GUST * 0.85, t))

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
	var face := (-ahead * cos(0.9) - right * stage * sin(0.9)).normalized()
	var swing := PI + wrapf(atan2(-face.x, -face.z) - atan2(ahead.x, ahead.z), -PI, PI)
	var roll := 0.0
	if t < GUST:
		# The shadow runs down the road to Pip and stays on him, growing sharp.
		var u := t / GUST
		var spot := pip.global_position + ahead * lerpf(85.0, 9.0, smoothstep(0.0, 0.62, u))
		var up := 15.0 + (HIGH - 15.0) * (1.0 - pow(u, 1.35)) * (1.0 - smoothstep(0.62, 0.92, u) * 0.72)
		_perch = spot
		_facing = turn
		turn += swing
		# Off the ray at the very end, to hang over the road in front of him.
		global_position = (spot + sun * up / maxf(0.2, sun.y)).lerp(spot + Vector3.UP * up, smoothstep(0.86, 1.0, u))
		var flare := smoothstep(0.80, 0.99, u)
		_pitch = lerpf(-0.65, 0.75, flare)
		roll = 0.55 * sin(smoothstep(0.05, 0.92, u) * PI)
		# Wings shut for the stoop, then thrown open and up.
		_pose(lerpf(0.25, 1.05, flare), lerpf(-0.1, 0.7, flare), lerpf(1.25, 0.0, flare), lerpf(0.55, -0.15, flare), 0.25 + 0.35 * flare, -0.35 * flare)
	elif t < LIFT:
		if t < TAKE:
			_perch = prey.global_position - face * 9.0
		var down := smoothstep(GUST, TAKE - 0.18, t)
		var from := pip.global_position + ahead * 9.0
		from = Vector3(from.x, 15.0 + prey.global_position.y, from.z)
		var land := _perch + Vector3.UP * STAND
		global_position = from.lerp(land, down) + Vector3.UP * sin(down * PI) * 1.5
		# It comes down turning, to face him.
		turn += swing
		roll = 0.35 * sin(down * PI)
		var beat := (t - GUST) * TAU * 4.4
		var beating := 1.0 - smoothstep(TAKE - 0.25, TAKE, t)
		var settle := 1.0 - beating
		var peck := smoothstep(TAKE - 0.16, TAKE, t) * (1.0 - smoothstep(TAKE + 0.06, TAKE + 0.42, t))
		var gulp := smoothstep(TAKE + 0.25, TAKE + 0.5, t)
		_pitch = lerpf(0.75, 0.0, down) - peck * 0.30 + gulp * 0.12
		# The first stroke is the gust; on the ground it keeps the wings raised.
		_pose(lerpf(0.95 * cos(beat), 0.62 + 0.08 * sin(t * 9.0), settle), lerpf(0.75 * sin(beat), 0.35, settle),
			0.55 * settle, 0.1 * settle, lerpf(0.6, 0.12, settle), lerpf(-0.35, 0.25, down) + peck * 0.72 - gulp * 0.45)
		_left = global_position
	else:
		var w := t - LIFT
		turn += swing
		var crouch := sin(clampf(w / 0.22, 0.0, 1.0) * PI) * 1.4
		var climb := maxf(0.0, w - 0.15)
		# Straight over the camera's shoulder and out: it leaves the way it faces.
		global_position = _left - Vector3.UP * crouch - ahead * (10.0 * climb + 16.0 * climb * climb) + Vector3.UP * (13.0 * climb + 11.0 * climb * climb)
		var beat := climb * TAU * 4.8
		var up := smoothstep(0.0, 0.25, climb)
		_pitch = lerpf(0.05, 0.45, up)
		roll = -0.25 * smoothstep(0.5, 1.4, climb)
		_pose(lerpf(0.65, 0.15 + 0.95 * cos(beat), up), lerpf(0.35, 0.8 * sin(beat), up), 0.45 * (1.0 - up), 0.0, 0.5 * up, -0.2)
	global_basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.BACK, roll)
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
		if _meal.has_method("play_action"):
			_meal.play_action(&"fall")
	# Held across the bill, legs going.
	var kick := sin(t * 31.0) * 0.18
	_meal.global_position = bill() - Vector3.UP * 0.9
	_meal.rotation = Vector3(0.3 + kick, 1.5, 1.35 + kick * 0.6)
