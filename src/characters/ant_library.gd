extends RefCounted
## Loads and caches character scenes, their metadata and the shared materials.

const FOLDER := "res://assets/models/characters/"
const FALLBACK := "worker_leafcutter"
const ALIASES := {"thistle": "elder"}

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
	return name if table().has(name) else FALLBACK

static func scene(role: String) -> PackedScene:
	return load(FOLDER + role + ".glb")

static func material(kind: String) -> ShaderMaterial:
	if not _materials.has(kind):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://src/characters/%s.gdshader" % kind)
		if kind == "ant":
			for map in ["shell", "weave", "bark"]:
				mat.set_shader_parameter(map + "_map", load("res://assets/textures/characters/%s_detail.png" % map))
		_materials[kind] = mat
	return _materials[kind]
