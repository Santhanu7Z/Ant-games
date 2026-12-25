extends RefCounted
## Loads and caches character scenes, their metadata and the shared materials.

const FOLDER := "res://assets/models/characters/"
const FALLBACK := "worker_leafcutter"
const ALIASES := {"thistle": "elder"}

## How each lead's base material takes the light. Maps are made by tools/assets/characters/textures.py.
const SKINS := {
	"chestnut": {"skin_scale": 1.5, "skin_rough": 0.44, "skin_bump": 0.85, "skin_cavity": 0.85, "skin_coat": 0.25, "skin_sheen": Color(0.80, 0.45, 0.25, 0.25)},
	"copper": {"skin_scale": 1.6, "skin_rough": 0.40, "skin_bump": 0.9, "skin_cavity": 0.80, "skin_metal": 0.75, "skin_coat": 0.0, "resin_glow": 3.2, "skin_sheen": Color(1.0, 0.36, 0.16, 0.40)},
	"clay": {"skin_scale": 2.0, "skin_rough": 0.52, "skin_bump": 0.55, "skin_cavity": 0.16, "skin_coat": 0.0, "skin_sheen": Color(0.66, 0.64, 0.80, 0.75)},
}

static var _cast: Dictionary = {}
static var _materials: Dictionary = {}

static func table() -> Dictionary:
	if _cast.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "cast.json"))
		_cast = parsed if parsed is Dictionary else {}
	return _cast

## The role that will actually be shown for a requested one.
static func resolve(role: String) -> String:
	var name: String = ALIASES.get(role, role)
	if table().has(name):
		return name
	return FALLBACK if table().has(FALLBACK) else str(table().keys()[0])

static func scene(role: String) -> PackedScene:
	return load(FOLDER + role + ".glb")

static func material(kind: String, skin: String = "") -> ShaderMaterial:
	var key := kind + skin
	if not _materials.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://src/characters/%s.gdshader" % kind)
		if kind == "ant":
			for map in ["weave", "yarn", "bark"]:
				mat.set_shader_parameter(map + "_map", _detail(map))
			mat.set_shader_parameter("skin_map", _detail(skin))
			var look: Dictionary = SKINS.get(skin, {})
			for param in look:
				mat.set_shader_parameter(param, look[param])
		_materials[key] = mat
	return _materials[key]

static func _detail(map: String) -> Texture2D:
	return load("res://assets/textures/characters/%s_detail.png" % map)
