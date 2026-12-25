extends RefCounted
## Loads Blender-built parts and gives them shared materials. The .glb files
## only name their materials; textures live once in assets/models/vehicles.
const DIR := "res://assets/models/vehicles/"
## name: [texture, roughness, metallic, normal strength, options]
## A texture set is <t>.png, <t>_n.png (normal) and <t>_r.png (roughness).
const MATERIALS := {
	"bark": ["bark", 1.0, 0.0, 1.0],
	"cutwood": ["cutwood", 1.0, 0.0, 0.8],
	"thread": ["thread", 1.0, 0.0, 1.0],
	"paint": ["paint", 1.0, 0.0, 0.6],
	"fuzz": ["", 0.9, 0.0, 0.0, "leaf"],
	"leaf": ["leaf", 1.0, 0.0, 0.8, "leaf"],
	"leafvein": ["", 0.5, 0.0, 0.0, "leaf"],
	"matchwood": ["matchwood", 1.0, 0.0, 0.8],
	"matchhead": ["stone", 0.95, 0.0, 1.2],
	"button": ["painted", 0.62, 0.0, 0.6],
	"cappaint": ["cappaint", 0.9, 0.0, 0.8],
	"steel": ["steel", 1.0, 1.0, 0.7],
	"samara": ["samara", 1.0, 0.0, 0.8, "leaf"],
	"earth": ["earth", 1.0, 0.0, 1.0],
	"stone": ["stone", 1.0, 0.0, 1.0],
	"cloth": ["painted", 0.95, 0.0, 0.3, "leaf"],
	"dew": ["", 0.05, 0.0, 0.0, "glass:#dff2f0:0.35"],
	"nectar": ["", 0.06, 0.0, 0.0, "glow:#ffae1a:0.75"],
	"gum": ["", 0.24, 0.0, 0.0, "tint:#ee7fae"],
}
static var _materials: Dictionary = {}
static var _scenes: Dictionary = {}

static func material(kind: String) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var spec: Array = MATERIALS.get(kind, ["", 0.8, 0.0, 0.0])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = spec[1]
	m.metallic = spec[2]
	if spec[0] != "":
		m.albedo_texture = load(DIR + spec[0] + ".png")
		m.normal_enabled = true
		m.normal_texture = load(DIR + spec[0] + "_n.png")
		m.normal_scale = spec[3]
		m.roughness_texture = load(DIR + spec[0] + "_r.png")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		if spec[2] > 0.0:   # rust is not metallic: the green channel masks it
			m.metallic_texture = m.roughness_texture
			m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var option: PackedStringArray = str(spec[4] if spec.size() > 4 else "").split(":")
	match option[0]:
		"leaf":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = Color(0.42, 0.50, 0.14) if kind.begins_with("leaf") else Color(0.42, 0.30, 0.14)
		"tint":
			m.albedo_color = Color(option[1])
			m.rim_enabled = true
			m.rim = 0.3
			m.subsurf_scatter_enabled = true
			m.subsurf_scatter_strength = 0.4
		"glass", "glow":
			m.albedo_color = Color(Color(option[1]), float(option[2]))
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.rim_enabled = true
			m.rim = 0.8
			if option[0] == "glow":
				m.emission_enabled = true
				m.emission = Color("#e27a08")
				m.emission_energy_multiplier = 0.55
	_materials[kind] = m
	return m

## A fresh instance of `assets/models/vehicles/<id>.glb`.
static func part(id: String) -> Node3D:
	if not ResourceLoader.exists(DIR + id + ".glb"):
		push_warning("Vehicle part missing: " + id)
		return Node3D.new()
	if not _scenes.has(id):
		var scene: PackedScene = load(DIR + id + ".glb")
		var probe: Node = scene.instantiate()
		for mi in probe.find_children("*", "MeshInstance3D", true, false):
			for s in range(mi.mesh.get_surface_count()):
				var given: Material = mi.mesh.surface_get_material(s)
				mi.mesh.surface_set_material(s, material(given.resource_name if given else ""))
		probe.free()
		_scenes[id] = scene
	return _scenes[id].instantiate()

static func mesh(id: String, node_name: String = "") -> Mesh:
	var probe := part(id)
	var found: Mesh = null
	for mi in probe.find_children("*", "MeshInstance3D", true, false):
		if node_name == "" or mi.name == node_name:
			found = mi.mesh
			break
	probe.free()
	return found

## Recolour every surface that uses `kind`, on this instance only.
static func tint(root: Node, kind: String, color: Color) -> void:
	var source := material(kind)
	var key := kind + color.to_html()
	if not _materials.has(key):
		var copy: StandardMaterial3D = source.duplicate()
		copy.albedo_color = color
		_materials[key] = copy
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		for s in range(mi.mesh.get_surface_count()):
			if mi.mesh.surface_get_material(s) == source:
				mi.set_surface_override_material(s, _materials[key])
