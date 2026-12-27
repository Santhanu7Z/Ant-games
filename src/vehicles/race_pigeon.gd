extends Node3D
const Kit = preload("res://src/vehicles/part_kit.gd")
const Atmosphere = preload("res://src/environment/atmosphere.gd")
const Gust = preload("res://src/vehicles/pigeon_gust.gd")
## The first race's pigeon: assets/models/vehicles/pigeon.glb, built by
## tools/assets/vehicles/pigeon.py. Times are seconds since the ambush.
const SWOOP := 0.8          # arrives over Pip
const GRAB := 1.8           # takes the rival
const GONE := 4.0

var victim := -1
var _wings: Array[Node3D] = []
var _from := Vector3.ZERO
var _dust: Node3D

func _ready() -> void:
	var model := Kit.part("pigeon")
	add_child(model)
	_dress(model)
	for id in ["wing_l", "wing_r"]:
		_wings.append(model.find_child(id, true, false))
	_dust = Gust.new()
	_dust.top_level = true
	add_child(_dust)
	visible = false

const FEATHERS := """
shader_type spatial;
render_mode cull_disabled;
uniform float glint = 0.0;
void fragment() {
	// Neck feathers swing from green to violet with the angle of view.
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 hue = mix(vec3(0.02, 0.30, 0.20), vec3(0.26, 0.05, 0.36), smoothstep(0.12, 0.62, edge));
	ALBEDO = mix(COLOR.rgb, hue + COLOR.rgb * 0.25, glint);
	ROUGHNESS = mix(0.62, 0.26, glint);
	METALLIC = 0.65 * glint;
	RIM = 0.35;
	RIM_TINT = 0.6;
}
"""

## Swap the two named surfaces for the feather shader.
func _dress(model: Node3D) -> void:
	var shader := Shader.new()
	shader.code = FEATHERS
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var source: Mesh = mesh.mesh
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("glint", 1.0 if _is_sheen(source, i) else 0.0)
			mesh.set_surface_override_material(i, material)

## The model's sheen feathers are its second surface on the body.
func _is_sheen(mesh: Mesh, surface: int) -> bool:
	return mesh.get_surface_count() > 1 and surface == 1

func fly(t: float, drivers: Array[Node3D]) -> void:
	visible = t < GONE
	if victim < 0 or victim >= drivers.size() or drivers.is_empty():
		return
	var pip := drivers[0].global_position
	var prey := drivers[victim]
	var to: Vector3
	if t < SWOOP:
		# Approach out of the sun. The actual feather shadows cross the
		# drivers as the bird pulls out of the steep descent.
		var remaining := 1.0 - t / SWOOP
		var sun := Atmosphere.SUN_TOWARD
		var approach := Vector3(sun.x, 0, sun.z) / sun.y
		var height := 14.0 + remaining * (20.0 + 45.0 * remaining)
		to = pip + Vector3.UP * height + approach * (remaining * 72.0)
	elif t < GRAB:
		to = (pip + Vector3(0, 14, 0)).lerp(prey.global_position + Vector3(0, 8, 0), (t - SWOOP) / (GRAB - SWOOP))
		_from = to
	else:
		to = _from.lerp(_from + Vector3(70, 60, -40), (t - GRAB) / (GONE - GRAB))
		prey.visible = false
	var way := to - global_position
	global_position = to
	if Vector2(way.x, way.z).length() > 0.01:
		rotation.y = atan2(-way.x, -way.z)
	# Nose down on the dive, flaring to seize, then climbing away, banked into it.
	var flare := smoothstep(SWOOP, GRAB, t)
	var bank := sin(PI * clampf(t / (GRAB + 0.6), 0.0, 1.0))
	rotation.x = lerpf(-0.94, 0.30, flare)
	rotation.z = 0.44 * bank
	# Wind and grit kicked off the road while it is low.
	var low := smoothstep(SWOOP * 0.6, SWOOP, t) * (1.0 - smoothstep(GRAB, GRAB + 0.9, t))
	var ground := prey.global_position if t < GRAB else _from - Vector3(0, 8, 0)
	_dust.blow(Vector3(to.x, ground.y, to.z), t, low)
	for i in range(_wings.size()):
		# Hold the wrists high through the dive, then beat to brake.
		var stroke := lerpf(0.29 + 0.12 * sin(t * 17.0), 0.60 * sin(t * 17.0), flare)
		_wings[i].rotation.z = stroke * (-1.0 if i == 0 else 1.0)
		# Pitched so the flight feathers show their faces, not their edges.
		_wings[i].rotation.x = 0.28 + 0.12 * cos(t * 17.0)
