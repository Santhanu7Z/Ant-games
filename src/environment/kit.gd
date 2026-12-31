extends RefCounted
## Loads the yard's models and materials once and places them, singly or as chunked MultiMeshes.
const MODELS := "res://assets/models/environment/%s.glb"
const TEX := "res://assets/textures/%s.png"
var quality: int = 2
var _meshes: Dictionary = {}
var _materials: Dictionary = {}
var _loaded: Dictionary = {}
const Contacts = preload("res://src/environment/yard_contacts.gd")
var contacts := Contacts.new()
var brush := preload("res://src/environment/foliage_brush.gd").new()
# The backdrop has its own distance fog. Keep per-yard uniforms local so
# a preview or a second viewport cannot relight another scene.
var _distant: Array[ShaderMaterial] = []
var _key := Vector3(0.5, 0.42, -0.75)
var _day := 1.0
var _leaves: Array[ShaderMaterial] = []

var heights := PackedFloat32Array()
var grid := Vector2i.ZERO
const Layout = preload("res://src/environment/layout.gd")
const STEP := 0.5

func bake_terrain() -> void:
	## Samples layout.relief once; the ground mesh, collision and planting all read this grid.
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	grid = Vector2i(Layout.HERO.size / STEP) + Vector2i.ONE
	heights.resize(grid.x * grid.y)
	for j in grid.y:
		for i in grid.x:
			var p := Layout.HERO.position + Vector2(i, j) * STEP
			var lump := noise.get_noise_2d(p.x * 45.0, p.y * 45.0) * 0.5 + 0.5
			var roll := noise.get_noise_2d(p.x * 7.0 + 900.0, p.y * 7.0) * 0.5 + 0.5
			heights[j * grid.x + i] = Layout.relief(p, lump, roll)

func height(x: float, z: float) -> float:
	var p := (Vector2(x, z) - Layout.HERO.position) / STEP
	if p.x < 0.0 or p.y < 0.0 or p.x >= grid.x - 1 or p.y >= grid.y - 1:
		return 0.0
	var i := int(p.x)
	var j := int(p.y)
	var f := Vector2(p.x - i, p.y - j)
	var k := j * grid.x + i
	# The mesh and HeightMapShape3D share the diagonal from (1, 0) to
	# (0, 1). Interpolate on the actual triangle under the query point.
	var right := heights[k + 1]
	var down := heights[k + grid.x]
	if f.x + f.y <= 1.0:
		var start := heights[k]
		return start + f.x * (right - start) + f.y * (down - start)
	var end := heights[k + grid.x + 1]
	return end + (1.0 - f.x) * (down - end) + (1.0 - f.y) * (right - end)

func mesh(file: StringName, name: StringName) -> Mesh:
	if not _loaded.has(file):
		_loaded[file] = true
		var scene: Node = load(MODELS % file).instantiate()
		for node in scene.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = node.mesh
			var contact := Contacts.kind(file, node.name)
			if contact:
				m.set_meta(&"yard_contact", contact)
			for i in m.get_surface_count():
				var source := m.surface_get_material(i)
				if source is ShaderMaterial:
					if (source.shader == preload("res://shaders/foliage.gdshader") or source.has_meta(&"brush_prop")) and not source in _leaves:
						_leaves.append(source)
					continue  # cached meshes are shared: another kit has dressed this one already
				var label := source.resource_name if source else "plant"
				if file == &"edging" and label == "stone":
					label = "paving"
				if file == &"meadow" and node.name.begins_with("bush"):
					label = "shrub"
				if file == &"great_tree":
					label = {"bark": "tree_bark", "wood": "tree_wood", "tread": "tree_wood", "thread": "tree_wood", "leafcloth": "tree_cloth", "glow": "tree_glow", "ember": "tree_ember", "plant": "oak_leaves", "cap": "tree_fungus"}.get(label, "tree_wood")
				if file == &"landmarks" and node.name == &"pot" and label == "soil":
					label = "soil_plain"
				if file == &"backdrop":
					label = "far_lit" if label in ["window", "glow"] else ("far_leaf" if label == "plant" else "far")
				if contact in [Contacts.PEBBLE, Contacts.FUNGUS]:
					var key_name := "brush_" + str(node.name)
					if not _materials.has(key_name):
						var moving := material(label).duplicate() as ShaderMaterial
						moving.set_meta(&"brush_prop", true)
						moving.set_shader_parameter("brush_kind", contact)
						moving.set_shader_parameter("model_height", m.get_aabb().end.y)
						_materials[key_name] = moving
						_leaves.append(moving)
					m.surface_set_material(i, _materials[key_name])
				else:
					m.surface_set_material(i, material(label))
			_meshes["%s/%s" % [file, node.name]] = m
		scene.free()
	var key := "%s/%s" % [file, name]
	assert(_meshes.has(key), "missing model " + key)
	return _meshes[key]

func texture(name: String) -> Texture2D:
	return load(TEX % name)

func material(name: String) -> Material:
	if _materials.has(name):
		return _materials[name]
	var m := _create(name)
	_materials[name] = m
	return m

func sunlight(direction: Vector3, daylight: float) -> void:
	_key = direction
	# The virtual canopy projection divides by the ray elevation.
	_key.y = maxf(_key.y, 0.12)
	_day = daylight
	for material in _distant:
		_light_material(material)

func _light_material(material: ShaderMaterial) -> void:
	material.set_shader_parameter("sun_dir", _key)
	material.set_shader_parameter("haze", Color("#26344e").lerp(Color("#aebccd"), _day))
	material.set_shader_parameter("sunward", Color("#425777").lerp(Color("#f5dabe"), _day))
	if material.shader.resource_path.ends_with("tree.gdshader"):
		material.set_shader_parameter("daylight", _day)

func shader(name: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name)
	for key in params:
		m.set_shader_parameter(key, params[key])
	if name in ["backdrop", "tree", "shrub"]:
		_distant.append(m)
		_light_material(m)
	return m

func _create(name: String) -> Material:
	match name:
		"plant":
			var leaves := shader("foliage", {"leaf_tex": texture("leaf"), "noise_tex": texture("noise")})
			_leaves.append(leaves)
			return leaves
		"tree_bark":
			return shader("tree", {"grain": texture("bark"), "grain_n": texture("bark_n"), "moss_tex": texture("moss"), "noise_tex": texture("noise"), "sculpt": 1.0, "moss_amount": 0.10})
		"tree_fungus":
			# Opaque bracket fungus has a porous underside, unlike the translucent leaf awnings.
			return shader("tree", {"grain": texture("pellets"), "grain_n": texture("pellets_n"), "noise_tex": texture("noise"), "moss_tex": texture("moss"), "uv_scale": 0.32, "normal_strength": 0.58, "sculpt": 0.65})
		"tree_wood":
			return shader("tree", {"grain": texture("wood"), "grain_n": texture("wood_n"), "moss_tex": texture("moss"), "noise_tex": texture("noise"), "uv_scale": 0.4, "normal_strength": 0.5})
		"tree_cloth":
			return shader("tree", {"grain": texture("leaf"), "noise_tex": texture("noise"), "cloth": 1.0, "glow": 0.48})
		"tree_glow":
			return shader("tree", {"grain": texture("leaf"), "noise_tex": texture("noise"), "cloth": 1.0, "glow": 5.5})
		"tree_ember":
			return shader("tree", {"grain": texture("leaf"), "noise_tex": texture("noise"), "cloth": 1.0, "glow": 1.6})
		"oak_leaves":
			return shader("shrub", {"leaf_tex": texture("leaf"), "noise_tex": texture("noise"), "oak": true})
		"shrub":
			return shader("shrub", {"leaf_tex": texture("leaf"), "noise_tex": texture("noise")})
		"moss":
			return shader("moss", {"moss_tex": texture("moss"), "grit": texture("pellets")})
		"water":
			return shader("water", {"ripple_n": texture("ripple_n"), "noise_tex": texture("noise")})
		"far", "far_lit":
			return shader("backdrop", {"lit": 3.2 if name == "far_lit" else 0.0, "dapple": 1.0, "noise_tex": texture("noise")})
		"far_leaf":
			return shader("backdrop", {"leafy": 1.0, "leaves": texture("litter")})
		"window":
			return shader("glow", {"noise_tex": texture("noise"), "energy": 7.0})
		"glowcap":
			return shader("glow", {"noise_tex": texture("noise"), "energy": 1.1, "cap": true})
		"glow":
			return shader("glow", {"noise_tex": texture("noise")})
	# Everything else shares one painted-prop shader with a different grain.
	var p := {"moss_tex": texture("moss"), "noise_tex": texture("noise")}
	var grain := "stone"
	match name:
		"bark":
			grain = "bark"
			p.merge({"roughness": 0.92, "normal_strength": 0.83, "contrast": 0.58, "sculpt": 0.72, "moss_amount": 0.33})
		"axle_bark":
			grain = "bark"
			p.merge({"roughness": 0.74, "normal_strength": 0.38, "contrast": 0.46, "sculpt": 0.29, "peeled": true})
		"wood":
			grain = "wood"
			p.merge({"roughness": 0.82, "normal_strength": 0.8, "end_grain": true})
		"bench_wood":
			grain = "wood"
			p.merge({"roughness": 0.82, "normal_strength": 0.66, "contrast": 0.64, "end_grain": true, "worktop": true})
		"wood_far":
			grain = "wood"
			p.merge({"roughness": 0.9, "normal_strength": 0.7, "uv_scale": 0.35, "moss_amount": 0.1})
		"thread":
			grain = "thread"
			p.merge({"roughness": 0.95, "normal_strength": 0.9, "contrast": 1.15, "uv_scale": 2.0, "subsurface": 0.15})
		"cap":
			p.merge({"roughness": 0.52, "normal_strength": 0.35, "triplanar": true, "uv_scale": 1.3, "contrast": 0.93, "subsurface": 0.32})
		"comb":
			grain = "pellets"
			p.merge({"roughness": 0.9, "normal_strength": 1.2, "triplanar": true, "uv_scale": 1.7, "contrast": 0.6, "sculpt": 0.75, "subsurface": 0.18})
		"soil_plain":
			grain = "pellets"
			p.merge({"roughness": 0.97, "normal_strength": 0.47, "triplanar": true, "uv_scale": 3.6, "contrast": 0.38, "sculpt": 0.32})
		"stone_plain":
			p.merge({"roughness": 0.95, "normal_strength": 0.4, "triplanar": true, "uv_scale": 2.5, "contrast": 0.8})
		"soil":
			grain = "pellets"
			p.merge({"roughness": 0.97, "normal_strength": 1.5, "triplanar": true, "uv_scale": 0.62, "contrast": 0.8, "sculpt": 0.9, "moss_amount": 0.42})
		"stone":
			p.merge({"roughness": 0.85, "normal_strength": 0.7, "triplanar": true, "uv_scale": 0.5, "moss_amount": 0.42})
		"paving":
			p.merge({"roughness": 0.9, "normal_strength": 0.95, "triplanar": true, "uv_scale": 0.52, "contrast": 0.65, "aggregate": true, "moss_amount": -0.05})
		"clay":
			p.merge({"terracotta": true, "roughness": 0.8, "normal_strength": 0.35, "triplanar": true, "uv_scale": 0.16, "contrast": 0.7, "moss_amount": 0.12})
		"cream":
			p.merge({"roughness": 0.42, "normal_strength": 0.2, "triplanar": true, "uv_scale": 0.4, "contrast": 0.22, "subsurface": 0.35})
		"wafer":
			p.merge({"roughness": 0.8, "normal_strength": 0.3, "triplanar": true, "uv_scale": 0.8, "contrast": 0.5})
		"paint":
			p.merge({"roughness": 0.36, "normal_strength": 0.08, "triplanar": true, "uv_scale": 0.2, "contrast": 0.3})
		"metal":
			p.merge({"roughness": 0.34, "metallic": 0.85, "normal_strength": 0.1, "triplanar": true, "uv_scale": 0.3, "contrast": 0.4})
		"steel":
			p.merge({"roughness": 0.46, "metallic": 0.81, "normal_strength": 0.06, "triplanar": true, "uv_scale": 0.3, "contrast": 0.18, "scratched": 0.39})
		"button":
			p.merge({"roughness": 0.40, "normal_strength": 0.08, "triplanar": true, "uv_scale": 0.5, "contrast": 0.35, "scratched": 0.32})
		"plaster":
			p.merge({"roughness": 0.9, "normal_strength": 0.4, "triplanar": true, "uv_scale": 0.12, "contrast": 0.5})
		"silk":
			p.merge({"roughness": 0.55, "normal_strength": 0.3, "triplanar": true, "uv_scale": 0.6, "contrast": 0.4, "subsurface": 0.5})
		_:
			p.merge({"roughness": 0.85, "normal_strength": 0.4, "triplanar": true, "uv_scale": 0.4})
	p["grain"] = texture(grain)
	p["grain_n"] = texture(grain + "_n")
	return shader("prop", p)

## A model cut into blocks on import (tools/import/lean_mesh.gd), so each camera and lamp
## draws only the blocks it can see. All blocks share the model's own space.
func place_cells(parent: Node3D, file: StringName, name: StringName, at: Transform3D, detail: float) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	while out.is_empty() or _meshes.has("%s/%s__%d" % [file, name, out.size()]):
		var node := place(parent, mesh(file, "%s__%d" % [name, out.size()]), at)
		node.lod_bias = detail
		out.append(node)
	return out

func place(parent: Node3D, shape: Mesh, at: Transform3D, reach: float = 0.0, shadow: bool = true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.transform = at
	if reach > 0.0:
		node.visibility_range_end = reach
		node.visibility_range_end_margin = reach * 0.06
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

## Shadows need less detail than the model that casts them: the shadow map blurs what the eye
## would see on the leaf itself. An unseen twin sharing the same model casts for it.
static func cast_simply(node: GeometryInstance3D, detail: float) -> void:
	if node.lod_bias <= detail or node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return
	var twin: GeometryInstance3D
	if node is MultiMeshInstance3D:
		twin = MultiMeshInstance3D.new()
		twin.multimesh = node.multimesh
	else:
		twin = MeshInstance3D.new()
		twin.mesh = node.mesh
	twin.name = "Caster"
	twin.lod_bias = detail
	twin.visibility_range_end = node.visibility_range_end
	twin.visibility_range_end_margin = node.visibility_range_end_margin
	twin.visibility_range_begin = node.visibility_range_begin
	twin.visibility_range_begin_margin = node.visibility_range_begin_margin
	twin.layers = node.layers
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(twin)

static func at(x: float, z: float, yaw: float = 0.0, size: float = 1.0, y: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(x, y, z))  # scale-ok: natural variation from the layout tables

static func solid(parent: Node3D, shape: Shape3D, where: Transform3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	var hit := CollisionShape3D.new()
	hit.shape = shape
	body.add_child(hit)
	body.transform = where
	parent.add_child(body)
	return body

static func pillar(parent: Node3D, x: float, z: float, radius: float, height: float) -> StaticBody3D:
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = height
	return solid(parent, c, Transform3D(Basis.IDENTITY, Vector3(x, height * 0.5, z)))

static func block(parent: Node3D, size: Vector3, where: Transform3D) -> StaticBody3D:
	var b := BoxShape3D.new()
	b.size = size
	return solid(parent, b, where)

## Cached glTF surfaces may already be wearing another kit's material.
func sync_brush(clear := false) -> void:
	for leaves in _leaves:
		leaves.set_shader_parameter("brush_count", 0 if clear else brush.count)
		if not clear and brush.count > 0:
			var b := brush.bounds
			leaves.set_shader_parameter("brush_bounds", Vector4(b.position.x, b.position.y, b.end.x, b.end.y))
			leaves.set_shader_parameter("brushes", brush.slots)
			leaves.set_shader_parameter("brush_y", brush.elevations)
