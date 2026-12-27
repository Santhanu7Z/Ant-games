extends Node3D
## The wash under the swooping pigeon: soft dust billows rolling outwards and
## flung grit and grass. Placed from the ambush time alone, so a still is
## repeatable and nothing needs to warm up.
const PUFFS := 70
const BITS := 70

const DUST := """
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix, shadows_disabled;
varying float fade;
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)),
		dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + vec2(1, 1), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
void vertex() {
	fade = INSTANCE_CUSTOM.r;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float ragged = n(UV * 5.0 + fade * 17.0) * 0.6 + n(UV * 11.0) * 0.4;
	ALPHA = smoothstep(1.0, 0.15, length(p) + (ragged - 0.5) * 0.9) * fade;
	ALBEDO = mix(vec3(0.30, 0.19, 0.11), vec3(0.72, 0.56, 0.38), UV.y * -0.8 + 0.9 + (ragged - 0.5) * 0.5);
}
"""

var _puffs: MultiMeshInstance3D
var _bits: MultiMeshInstance3D

func _ready() -> void:
	var shader := Shader.new()
	shader.code = DUST
	var soft := ShaderMaterial.new()
	soft.shader = shader
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = soft
	_puffs = _many(quad, PUFFS, true)
	var chip := PrismMesh.new()   # grit and torn grass tips
	chip.size = Vector3(0.22, 0.55, 0.12)
	var matte := StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo = true
	matte.roughness = 0.9
	chip.material = matte
	_bits = _many(chip, BITS, false)

func _many(mesh: Mesh, count: int, custom: bool) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not custom
	many.use_custom_data = custom
	many.mesh = mesh
	many.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

static func _odd(i: int, salt: float) -> float:
	return fposmod(sin(i * 12.9898 + salt) * 43758.5453, 1.0)

## `at` is the road under the bird; `strength` is 0 to 1.
func blow(at: Vector3, t: float, strength: float) -> void:
	visible = strength > 0.01
	if not visible:
		return
	global_position = at
	for i in PUFFS:
		var age := fposmod(t * 1.6 + _odd(i, 1.0), 1.0)
		var turn := TAU * (i + _odd(i, 2.0)) / PUFFS
		var out := 3.0 + age * (7.0 + 5.0 * _odd(i, 3.0))
		var size := (2.4 + 6.0 * age) * (0.7 + 0.6 * _odd(i, 4.0))
		var where := Vector3(cos(turn) * out, size * 0.28 + age * 2.2 * _odd(i, 5.0), sin(turn) * out)
		_puffs.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size, size * 0.7, size)), where))
		_puffs.multimesh.set_instance_custom_data(i, Color(strength * 0.92 * sin(PI * clampf(age * 0.9 + 0.08, 0.0, 1.0)), 0, 0))
	for i in BITS:
		var age := fposmod(t * 1.3 + _odd(i, 6.0), 1.0)
		var turn := TAU * _odd(i, 7.0)
		var out := 3.0 + age * 15.0
		var where := Vector3(cos(turn) * out, 0.3 + sin(PI * age) * (1.5 + 6.0 * _odd(i, 8.0)), sin(turn) * out)
		var spin := Basis.from_euler(Vector3(t * 9.0 + i, i * 2.4, t * 6.0 * _odd(i, 9.0)))
		_bits.multimesh.set_instance_transform(i, Transform3D(spin.scaled(Vector3.ONE * strength), where))
		_bits.multimesh.set_instance_color(i, Color("#6f8f2f") if i % 3 == 0 else Color("#6a4630"))
