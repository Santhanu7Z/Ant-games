extends Node3D
const Kit = preload("res://src/vehicles/part_kit.gd")
## The first race's pigeon: assets/models/vehicles/pigeon.glb, built by
## tools/assets/vehicles/pigeon.py. Times are seconds since the ambush.
const SWOOP := 0.8          # arrives over Pip
const GRAB := 1.8           # takes the rival
const GONE := 4.0

var victim := -1
var _wings: Array[Node3D] = []
var _from := Vector3.ZERO

func _ready() -> void:
	var model := Kit.part("pigeon")
	add_child(model)
	_dress(model)
	for id in ["wing_l", "wing_r"]:
		_wings.append(model.find_child(id, true, false))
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
		to = (pip + Vector3(-60, 45, 20)).lerp(pip + Vector3(0, 14, 0), t / SWOOP)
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
	for i in range(_wings.size()):
		_wings[i].rotation.z = sin(t * 17.0) * 0.6 * (-1.0 if i == 0 else 1.0)
		# Pitched so the flight feathers show their faces, not their edges.
		_wings[i].rotation.x = 0.28 + 0.12 * cos(t * 17.0)
