extends RefCounted
## Relights the existing sky and sun by multiplying their own values, so any
## environment works and restore() returns the exact gameplay look.
const NEUTRAL := {"sun": 1.0, "tint": Color.WHITE, "ambient": 1.0, "cool": Color.WHITE,
	"fog": 1.00, "haze": Color.WHITE, "sky": 1.0, "sat": 1.0, "con": 1.0,
	"lo": Color(0, 0, 0), "mid": Color(0.5, 0.5, 0.5), "hi": Color(1, 1, 1)}
const LOOKS := {
	&"none": {},
	# Keep whites close to neutral. Lanterns and backlight carry the warm accents.
	&"dawn": {"lo": Color(0.014, 0.022, 0.043), "mid": Color(0.50, 0.50, 0.515), "hi": Color(1.0, 0.99, 0.96), "sun": 0.66, "tint": Color(1.0, 0.92, 0.82), "ambient": 0.91, "fog": 1.3, "sky": 0.82, "sat": 0.92},
	&"morning": {"sun": 0.96, "tint": Color(1.0, 1.01, 1.06), "ambient": 1.07, "sat": 0.98},
	&"memory": {"lo": Color(0.04, 0.035, 0.035), "mid": Color(0.51, 0.50, 0.49), "sun": 0.95, "fog": 1.32, "sat": 0.77},
	&"storm": {"lo": Color(0.01, 0.025, 0.045), "mid": Color(0.46, 0.50, 0.53), "hi": Color(0.94, 0.98, 1.0), "sun": 0.23, "tint": Color(0.72, 0.85, 1.1), "ambient": 0.82, "cool": Color(0.80, 0.93, 1.1), "fog": 2.38, "haze": Color(0.40, 0.52, 0.62), "sky": 0.32, "sat": 0.72, "con": 1.03},
	&"ember": {"lo": Color(0.016, 0.018, 0.032), "mid": Color(0.51, 0.49, 0.49), "sun": 0.87, "tint": Color(1.0, 0.83, 0.72), "ambient": 0.80, "cool": Color(0.84, 0.93, 1.05), "fog": 1.82, "haze": Color(0.79, 0.67, 0.62), "sky": 0.54, "sat": 0.88, "con": 1.04},
	&"secret": {"lo": Color(0.0, 0.01, 0.06), "mid": Color(0.42, 0.48, 0.62), "hi": Color(0.95, 0.98, 1.0), "sun": 0.22, "tint": Color(0.6, 0.72, 1.0), "ambient": 0.55, "cool": Color(0.62, 0.72, 1.2), "fog": 1.90, "haze": Color(0.22, 0.28, 0.42), "sky": 0.16, "sat": 0.75, "con": 1.06},
	&"war": {"lo": Color(0.01, 0.02, 0.04), "mid": Color(0.50, 0.50, 0.51), "hi": Color(1.0, 0.98, 0.93), "sun": 0.94, "tint": Color(1.0, 0.91, 0.83), "ambient": 0.82, "cool": Color(0.83, 0.94, 1.06), "fog": 1.92, "haze": Color(0.72, 0.72, 0.77), "sky": 0.66, "sat": 0.84, "con": 1.04},
	&"rain": {"lo": Color(0.01, 0.015, 0.035), "mid": Color(0.46, 0.50, 0.54), "hi": Color(0.95, 0.98, 1.0), "sun": 0.40, "tint": Color(0.72, 0.82, 1.0), "ambient": 1.15, "cool": Color(0.80, 0.90, 1.1), "fog": 2.58, "haze": Color(0.46, 0.52, 0.56), "sky": 0.40, "sat": 0.50, "con": 1.04},
	&"clearing": {"lo": Color(0.02, 0.005, 0.03), "mid": Color(0.52, 0.50, 0.50), "hi": Color(1.0, 0.98, 0.92), "sun": 0.85, "tint": Color(1.0, 0.97, 0.94), "ambient": 0.9, "cool": Color(0.92, 0.97, 1.05), "fog": 1.90, "haze": Color(0.88, 0.80, 0.68), "sky": 0.75, "sat": 0.80},
	&"warm": {"sun": 0.98, "tint": Color(1.0, 0.97, 0.93), "ambient": 1.0, "fog": 1.12, "sat": 0.95},
}
var _env: Environment
var _holder: WorldEnvironment
var _sun: DirectionalLight3D
var _base: Dictionary = {}
var _air: Node
var _return_hour := 8.0
## Per-channel curve: its colour at black, middle grey and white.
var _curve := Gradient.new()
var _film := GradientTexture1D.new()

func _init() -> void:
	_curve.add_point(0.5, Color(0.5, 0.5, 0.5))
	_film.gradient = _curve
	_film.width = 256

func capture(world: Node) -> void:
	# A replay from moonlight needs the same base exposure as a new game.
	if "yard" in world and "campaign" in world and "hour" in world.campaign:
		_air = world.yard.parts.get("atmosphere")
		if _air != null and _air.has_method("set_hour"):
			_return_hour = world.campaign.hour
			_air.set_hour(8.0)
	for node in world.find_children("*", "WorldEnvironment", true, false):
		_holder = node
		_env = node.environment
		break
	# The key light is the brightest visible directional light.
	for node in world.find_children("*", "DirectionalLight3D", true, false):
		if node.visible and (_sun == null or node.light_energy > _sun.light_energy):
			_sun = node
	if _env != null:
		_base["env"] = {}
		for p in ["ambient_light_energy", "ambient_light_color", "fog_enabled", "fog_density", "fog_light_color", "background_energy_multiplier", "volumetric_fog_density", "volumetric_fog_albedo", "adjustment_enabled", "adjustment_color_correction", "adjustment_saturation", "adjustment_contrast", "adjustment_brightness"]:
			_base.env[p] = _env.get(p)
	if _sun != null:
		_base["sun"] = {"light_energy": _sun.light_energy, "light_color": _sun.light_color, "rotation": _sun.rotation}

func sun() -> DirectionalLight3D:
	return _sun

func attributes() -> CameraAttributes:
	return _holder.camera_attributes if _holder != null else null

## Put the sun `aim` = [azimuth, elevation] degrees relative to a view direction,
## or back where the environment has it when `aim` is empty.
func aim_sun(aim: Array, view: Vector3) -> void:
	if _sun == null:
		return
	if aim.is_empty():
		_sun.rotation = _base.sun.rotation
		return
	var flat := Vector3(view.x, 0, view.z).normalized().rotated(Vector3.UP, -deg_to_rad(aim[0]))
	var lift := deg_to_rad(aim[1])
	var toward := flat * cos(lift) + Vector3.UP * sin(lift)
	_sun.global_basis = Basis.looking_at(-toward)

func blend(from: StringName, to: StringName, amount: float) -> void:
	var a: Dictionary = LOOKS[from]
	var b: Dictionary = LOOKS[to]
	var u := smoothstep(0.0, 1.0, amount)
	var v: Dictionary = {}
	for key in NEUTRAL:
		v[key] = lerp(a.get(key, NEUTRAL[key]), b.get(key, NEUTRAL[key]), u)
	if _sun != null:
		_sun.light_energy = _base.sun.light_energy * v.sun
		_sun.light_color = _base.sun.light_color * v.tint
	if _env != null:
		var e: Dictionary = _base.env
		_env.ambient_light_energy = e.ambient_light_energy * v.ambient
		_env.ambient_light_color = e.ambient_light_color * v.cool
		_env.background_energy_multiplier = e.background_energy_multiplier * v.sky
		if e.fog_enabled:
			_env.fog_density = e.fog_density * v.fog
			_env.fog_light_color = e.fog_light_color * v.haze
		_env.volumetric_fog_density = e.volumetric_fog_density * lerpf(1.0, v.fog, 0.4)
		_env.volumetric_fog_albedo = e.volumetric_fog_albedo * v.haze
		var toned: bool = not (is_equal_approx(v.sat, 1.0) and is_equal_approx(v.con, 1.0))
		_env.adjustment_enabled = e.adjustment_enabled or toned
		var had: bool = e.adjustment_enabled
		if toned:
			_curve.set_color(0, v.lo)
			_curve.set_color(1, v.mid)
			_curve.set_color(2, v.hi)
		_env.adjustment_color_correction = _film if toned else e.adjustment_color_correction
		_env.adjustment_saturation = v.sat * (e.adjustment_saturation if had else 1.0)
		_env.adjustment_contrast = v.con * (e.adjustment_contrast if had else 1.0)

func restore() -> void:
	if _env != null and _base.has("env"):
		for p in _base.env:
			_env.set(p, _base.env[p])
	if is_instance_valid(_sun) and _base.has("sun"):
		for p in _base.sun:
			_sun.set(p, _base.sun[p])
	if is_instance_valid(_air) and _air.has_method("set_hour") and _air.is_inside_tree():
		_air.set_hour(_return_hour)
