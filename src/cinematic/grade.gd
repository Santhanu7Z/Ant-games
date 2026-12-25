extends RefCounted
## Relights the existing sky and sun by multiplying their own values, so any
## environment works and restore() returns the exact gameplay look.
const NEUTRAL := {"sun": 1.0, "tint": Color.WHITE, "ambient": 1.0, "cool": Color.WHITE,
	"fog": 1.00, "haze": Color.WHITE, "sky": 1.0, "sat": 1.0, "con": 1.0,
	"lo": Color(0, 0, 0), "mid": Color(0.5, 0.5, 0.5), "hi": Color(1, 1, 1)}
const LOOKS := {
	&"none": {},
	&"dawn": {"lo": Color(0.02, 0.0, 0.05), "mid": Color(0.51, 0.48, 0.52), "hi": Color(1.0, 0.97, 0.90), "sun": 0.8, "tint": Color(1.0, 0.80, 0.64), "ambient": 0.75, "cool": Color(0.85, 0.92, 1.1), "fog": 1.54, "haze": Color(1.0, 0.86, 0.76), "sky": 0.8, "sat": 0.95},
	&"morning": {"sun": 1.05, "tint": Color(1.0, 0.93, 0.80), "fog": 1.09},
	&"memory": {"lo": Color(0.05, 0.025, 0.015), "mid": Color(0.54, 0.50, 0.43), "hi": Color(1.0, 0.96, 0.84), "sun": 1.05, "tint": Color(1.0, 0.88, 0.68), "ambient": 0.85, "fog": 1.36, "haze": Color(1.0, 0.92, 0.75), "sat": 0.72, "con": 1.04},
	&"storm": {"lo": Color(0.0, 0.015, 0.05), "mid": Color(0.42, 0.50, 0.56), "hi": Color(0.90, 0.97, 1.0), "sun": 0.18, "tint": Color(0.62, 0.74, 1.0), "ambient": 0.62, "cool": Color(0.68, 0.85, 1.15), "fog": 2.80, "haze": Color(0.38, 0.47, 0.55), "sky": 0.26, "sat": 0.60, "con": 1.08},
	&"ember": {"lo": Color(0.035, 0.0, 0.025), "mid": Color(0.55, 0.45, 0.44), "hi": Color(1.0, 0.90, 0.72), "sun": 1.0, "tint": Color(1.0, 0.68, 0.50), "ambient": 0.45, "cool": Color(0.9, 0.62, 0.66), "fog": 2.35, "haze": Color(0.80, 0.52, 0.42), "sky": 0.42, "sat": 0.80, "con": 1.12},
	&"secret": {"lo": Color(0.0, 0.01, 0.06), "mid": Color(0.42, 0.48, 0.62), "hi": Color(0.95, 0.98, 1.0), "sun": 0.22, "tint": Color(0.6, 0.72, 1.0), "ambient": 0.55, "cool": Color(0.62, 0.72, 1.2), "fog": 1.90, "haze": Color(0.22, 0.28, 0.42), "sky": 0.16, "sat": 0.75, "con": 1.06},
	&"war": {"lo": Color(0.03, 0.0, 0.035), "mid": Color(0.53, 0.48, 0.46), "hi": Color(1.0, 0.94, 0.80), "sun": 0.95, "tint": Color(1.0, 0.74, 0.50), "ambient": 0.62, "cool": Color(0.92, 0.86, 0.86), "fog": 2.58, "haze": Color(0.78, 0.60, 0.44), "sky": 0.6, "sat": 0.74, "con": 1.12},
	&"rain": {"lo": Color(0.01, 0.015, 0.035), "mid": Color(0.46, 0.50, 0.54), "hi": Color(0.95, 0.98, 1.0), "sun": 0.40, "tint": Color(0.72, 0.82, 1.0), "ambient": 1.15, "cool": Color(0.80, 0.90, 1.1), "fog": 2.58, "haze": Color(0.46, 0.52, 0.56), "sky": 0.40, "sat": 0.50, "con": 1.04},
	&"clearing": {"lo": Color(0.02, 0.005, 0.03), "mid": Color(0.52, 0.50, 0.50), "hi": Color(1.0, 0.98, 0.92), "sun": 0.85, "tint": Color(1.0, 0.86, 0.68), "ambient": 0.9, "cool": Color(0.92, 0.97, 1.05), "fog": 1.90, "haze": Color(0.88, 0.80, 0.68), "sky": 0.75, "sat": 0.80},
	&"warm": {"sun": 1.1, "tint": Color(1.0, 0.92, 0.80), "ambient": 1.0, "fog": 1.23, "sat": 1.0},
}
var _env: Environment
var _holder: WorldEnvironment
var _sun: DirectionalLight3D
var _base: Dictionary = {}
## Per-channel curve: its colour at black, middle grey and white.
var _curve := Gradient.new()
var _film := GradientTexture1D.new()

func _init() -> void:
	_curve.add_point(0.5, Color(0.5, 0.5, 0.5))
	_film.gradient = _curve
	_film.width = 256

func capture(world: Node) -> void:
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
