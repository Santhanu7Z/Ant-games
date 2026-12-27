extends RefCounted
## Loads Blender-built parts and gives them shared materials. The .glb files
## only name their materials; textures live once in assets/models/vehicles.
const DIR := "res://assets/models/vehicles/"
## name: [texture, roughness, metallic, normal strength, options]
## A texture set is <t>.png, <t>_n.png (normal) and <t>_r.png (roughness).
const MATERIALS := {
	"bark": ["bark", 1.0, 0.0, 1.0],
	"cutwood": ["cutwood", 1.0, 0.0, 0.8],
	"thread": ["thread", 1.0, 0.0, 1.0, "shade:#d9dfe6"],
	"paint": ["paint", 1.0, 0.0, 0.6],
	"fuzz": ["", 0.9, 0.0, 0.0, "leaf"],
	"leaf": ["leaf", 1.0, 0.0, 0.8, "leaf"],
	"leafvein": ["", 0.5, 0.0, 0.0, "leaf"],
	"matchwood": ["matchwood", 1.0, 0.0, 0.8],
	"matchhead": ["stone", 0.95, 0.0, 1.2],
	"button": ["moulded", 0.9, 0.0, 0.6, "gloss"],
	"cappaint": ["cappaint", 1.0, 0.85, 0.9],
	"brightedge": ["", 0.32, 0.45, 0.0],
	"steel": ["steel", 1.1, 0.6, 0.7],
	"samara": ["samara", 1.0, 0.0, 0.8, "leaf"],
	"wingskin": ["wingskin", 1.0, 0.0, 0.6, "leaf"],
	"cedar": ["cedar", 1.0, 0.0, 0.8],
	"graphite": ["moulded", 1.1, 0.0, 0.8, "metal"],
	"foil": ["", 0.5, 0.0, 0.0],
	"earth": ["earth", 1.0, 0.0, 1.0],
	"stone": ["stone", 1.0, 0.0, 1.0],
	"cloth": ["painted", 0.95, 0.0, 0.3, "leaf"],
	"plastic": ["moulded", 1.0, 0.0, 0.5, "plastic:#6b5a40"],
	"spoonplastic": ["moulded", 0.9, 0.0, 0.5, "plastic:#5fae9f"],
	"wrap": ["wrap", 1.0, 0.0, 1.0, "film"],
	"rubber": ["painted", 1.25, 0.0, 0.5],
	"pencil": ["moulded", 1.05, 0.0, 0.7, "gloss"],
	"tin": ["tin", 1.0, 0.7, 0.6],
	"frill": ["", 0.18, 0.0, 0.0, "leaf"],
	"turned": ["moulded", 1.7, 0.0, 0.6],
	"penny": ["tin", 1.1, 0.6, 0.6],
	"feather": ["", 0.75, 0.0, 0.0, "leaf"],
	"dew": ["", 0.05, 0.0, 0.0, "glass:#dff2f0:0.35"],
	"nectar": ["", 0.06, 0.0, 0.0, "glow:#ffae1a:0.75"],
	"honey": ["", 0.04, 0.0, 0.0, "honey:#ffffff:0.86"],
	"gum_clover": ["", 0.72, 0.0, 0.0, "leaf"],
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
			m.backlight = Color(0.42, 0.50, 0.14) if kind.begins_with("leaf") else (Color(0.8, 0.62, 0.34) if kind == "wingskin" else Color(0.8, 0.45, 0.25) if kind == "frill" else Color(0.42, 0.30, 0.14))
		"plastic":   # thin moulded plastic: light comes through it
			m.backlight_enabled = true
			m.backlight = Color(option[1])
			m.subsurf_scatter_enabled = true
			m.subsurf_scatter_strength = 0.25
			m.clearcoat_enabled = true
			m.clearcoat = 0.25
			m.clearcoat_roughness = 0.35
		"gloss":     # polished button: a hard sheen over a soft body
			m.clearcoat_enabled = true
			m.clearcoat = 0.7
			m.clearcoat_roughness = 0.16
			m.rim_enabled = true
			m.rim = 0.06
		"film":      # cling film: nearly clear, with bright creases
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = Color(0.75, 0.78, 0.72)
			m.rim_enabled = true
			m.rim = 1.0
			m.rim_tint = 0.0
			m.metallic_specular = 0.9
		"shade":
			m.albedo_color = Color(option[1])
		"tint":
			m.albedo_color = Color(option[1])
			m.rim_enabled = true
			m.rim = 0.3
			m.subsurf_scatter_enabled = true
			m.subsurf_scatter_strength = 0.4
		"metal":
			m.metallic = 0.8
			m.metallic_specular = 0.7
		"honey":     # light goes in and comes out again
			m.albedo_color = Color(Color(option[1]), float(option[2]))
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			m.backlight_enabled = true
			m.backlight = Color(0.65, 0.28, 0.02)
			m.emission_enabled = true
			m.emission = Color("#e0760a")
			m.emission_energy_multiplier = 0.14
			m.metallic_specular = 0.8
			m.clearcoat_enabled = true
			m.clearcoat = 1.0
			m.clearcoat_roughness = 0.03
			m.rim_enabled = true
			m.rim = 0.35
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

static func _gum_material(kind: String) -> ShaderMaterial:
	if not _materials.has("track_" + kind):
		var gum := ShaderMaterial.new()
		if kind == "gum_wrapper":
			gum.shader = preload("res://src/vehicles/gum_wrapper.gdshader")
		else:
			gum.shader = preload("res://src/vehicles/gum.gdshader")
			gum.set_shader_parameter("mineral", kind == "gum_grit")
		gum.set_shader_parameter("grain", preload("res://assets/textures/noise.png"))
		_materials["track_" + kind] = gum
	return _materials["track_" + kind]

# Project a soft occlusion patch onto the actual road, including its small
# shader displacements. The upper fade leaves the raised folds untouched.
static var _contact: GradientTexture2D

static func _gum_contact() -> Decal:
	if not _contact:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.62, 0.85, 1.0])
		ramp.colors = PackedColorArray([Color(0.12, 0.045, 0.03, 0.85), Color(0.15, 0.05, 0.03, 0.88), Color(0.16, 0.07, 0.04, 0.29), Color(0.16, 0.07, 0.04, 0.0)])
		_contact = GradientTexture2D.new()
		_contact.gradient = ramp
		_contact.fill = GradientTexture2D.FILL_RADIAL
		_contact.fill_from = Vector2(0.5, 0.5)
		_contact.fill_to = Vector2(1.0, 0.5)
	var patch := Decal.new()
	patch.size = Vector3(2.55, 0.25, 2.04)
	patch.position.y = -0.018
	patch.texture_albedo = _contact
	patch.upper_fade = 1.6
	patch.lower_fade = 0.5
	patch.distance_fade_enabled = true
	patch.distance_fade_begin = 28.0
	return patch

static func has(id: String) -> bool:
	return ResourceLoader.exists(DIR + id + ".glb")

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
				var kind := given.resource_name if given else ""
				if id == "track_gum" and kind in ["gum", "gum_grit", "gum_wrapper"]:
					mi.mesh.surface_set_material(s, _gum_material(kind))
				else:
					mi.mesh.surface_set_material(s, material(kind))
		probe.free()
		_scenes[id] = scene
	var instance: Node3D = _scenes[id].instantiate()
	if id == "track_gum":
		instance.add_child(_gum_contact())
	return instance

## How a find lies when it is put down: wheels flat, long things on their side.
const LYING := {"pencil": Vector3.FORWARD, "cocktail_stick": Vector3.FORWARD, "feather": Vector3.FORWARD, "wrap_sail": Vector3.BACK}

## A find lying on the ground: the same model that goes on the cart, at the
## same size, set down on y = 0. Its extent is in the "size" meta value.
static func pickup(id: String, model: Node3D, flat: bool) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(model)
	if flat:
		model.basis = Basis(Quaternion(Vector3.RIGHT, Vector3.UP))
	elif LYING.has(id):
		model.basis = Basis(Quaternion(Vector3.UP, LYING[id]))
	var box := bounds(model)
	model.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	holder.set_meta("size", box.size)
	return holder

## Box round every mesh under a node, in the node's parent's space.
static func bounds(model: Node3D) -> AABB:
	var box := AABB()
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var node: Node = mi
		while node != model:
			at = node.transform * at
			node = node.get_parent()
		var one: AABB = model.transform * at * mi.mesh.get_aabb()
		box = one if box.size == Vector3.ZERO else box.merge(one)
	return box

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
		mi.lod_bias = 2.5   # carts are looked at closely; keep the painted detail
		for s in range(mi.mesh.get_surface_count()):
			if mi.mesh.surface_get_material(s) == source:
				mi.set_surface_override_material(s, _materials[key])
