extends RefCounted
## Loads and caches character scenes, their metadata and the shared materials.

const FOLDER := "res://assets/models/characters/"
const FALLBACK := "worker_leafcutter"
const ALIASES := {"thistle": "elder"}

## How each lead's base material takes the light. Maps are made by tools/assets/characters/textures.py.
const SKINS := {
	"chestnut": {"skin_scale": 1.5, "skin_rough": 0.44, "skin_bump": 0.85, "skin_cavity": 0.85, "skin_coat": 0.25, "skin_sheen": Color(0.80, 0.45, 0.25, 0.25)},
	"juniper": {"juniper": true, "skin_scale": 1.25, "skin_rough": 0.61, "skin_bump": 0.14, "skin_cavity": 0.20, "skin_coat": 0.045, "skin_sheen": Color(0.80, 0.45, 0.25, 0.16)},
	"copper": {"ember": true, "skin_scale": 1.6, "skin_rough": 0.52, "skin_bump": 0.30, "skin_cavity": 0.42, "skin_metal": 0.46, "skin_coat": 0.0, "resin_glow": 3.2, "skin_sheen": Color(1.0, 0.36, 0.16, 0.40)},
	"lacquer": {"lacquer": true, "skin_scale": 1.3, "skin_rough": 0.44, "skin_bump": 0.21, "skin_cavity": 0.28, "skin_coat": 0.24, "skin_dust": Color(0.46, 0.38, 0.28, 0.35), "skin_sheen": Color(0.55, 0.52, 0.50, 0.30)},
	"amber": {"weaver": true, "skin_scale": 1.2, "skin_rough": 0.37, "skin_bump": 0.09, "skin_cavity": 0.08, "skin_coat": 0.25, "skin_through": Color(0.80, 0.40, 0.08, 0.45), "skin_sheen": Color(1.0, 0.78, 0.36, 0.40)},
	"tin": {"skin_scale": 1.8, "skin_rough": 0.30, "skin_bump": 0.45, "skin_cavity": 0.55, "skin_metal": 0.25, "skin_coat": 0.6, "skin_dust": Color(0.35, 0.28, 0.20, 0.30), "skin_sheen": Color(0.30, 0.80, 0.62, 0.30)},
	"terracotta": {"skin_scale": 1.9, "skin_rough": 0.62, "skin_bump": 1.0, "skin_cavity": 0.55, "skin_coat": 0.0, "skin_dust": Color(0.55, 0.40, 0.26, 0.40), "skin_sheen": Color(0.95, 0.52, 0.28, 0.35)},
	"scout": {"scout": true, "felt": true, "skin_scale": 2.9, "skin_rough": 0.88, "skin_bump": 0.48, "skin_cavity": 0.54, "skin_coat": 0.0, "skin_dust": Color(0.50, 0.30, 0.15, 0.23), "skin_sheen": Color(0.93, 0.51, 0.24, 0.25)},
	"commander": {"commander": true, "skin_scale": 1.65, "skin_rough": 0.64, "skin_bump": 0.26, "skin_cavity": 0.29, "skin_coat": 0.03, "skin_dust": Color(0.57, 0.46, 0.38, 0.34), "skin_sheen": Color(0.66, 0.61, 0.78, 0.30)},
	"bone": {"thistle": true, "skin_scale": 1.35, "skin_rough": 0.63, "skin_bump": 0.15, "skin_cavity": 0.22, "skin_coat": 0.10, "skin_dust": Color(0.62, 0.55, 0.42, 0.30), "skin_sheen": Color(0.85, 0.74, 0.52, 0.30)},
	"walnut": {"skin_scale": 1.6, "skin_rough": 0.40, "skin_bump": 0.6, "skin_cavity": 0.70, "skin_coat": 0.35, "skin_sheen": Color(0.75, 0.48, 0.26, 0.25)},
	"yarn": {"felt": true, "skin_scale": 3.4, "skin_rough": 0.93, "skin_bump": 0.7, "skin_cavity": 0.65, "skin_coat": 0.0, "skin_sheen": Color(0.93, 0.59, 0.27, 0.45)},
	"clay": {"skin_scale": 2.0, "gem": true, "skin_rough": 0.56, "skin_bump": 1.0, "skin_cavity": 0.40, "skin_coat": 0.0, "skin_dust": Color(0.42, 0.36, 0.31, 0.55), "skin_sheen": Color(0.52, 0.52, 0.62, 0.50)},
	"clay_knit": {"matte_wool": true, "skin_scale": 2.0, "gem": true, "skin_rough": 0.56, "skin_bump": 1.0, "skin_cavity": 0.40, "skin_coat": 0.0, "skin_dust": Color(0.42, 0.36, 0.31, 0.55), "skin_sheen": Color(0.52, 0.52, 0.62, 0.50)},
	# Rank and file: each colony's own shell, plainer and more weathered than its lead's.
	"sorrel": {"skin_scale": 1.25, "skin_rough": 0.69, "skin_bump": 0.22, "skin_cavity": 0.34, "skin_coat": 0.025, "skin_sheen": Color(0.80, 0.48, 0.28, 0.14)},
	"rank_leafcutter": {"skin_scale": 1.6, "skin_rough": 0.50, "skin_bump": 0.8, "skin_cavity": 0.80, "skin_coat": 0.12, "skin_dust": Color(0.45, 0.33, 0.22, 0.35), "skin_sheen": Color(0.80, 0.48, 0.28, 0.30)},
	"rank_fire": {"skin_scale": 1.8, "skin_rough": 0.46, "skin_bump": 0.8, "skin_cavity": 0.65, "skin_coat": 0.20, "skin_dust": Color(0.20, 0.10, 0.07, 0.45), "skin_sheen": Color(1.0, 0.42, 0.20, 0.35)},
	"rank_carpenter": {"skin_scale": 1.4, "skin_rough": 0.46, "skin_bump": 0.6, "skin_cavity": 0.55, "skin_coat": 0.22, "skin_dust": Color(0.46, 0.38, 0.28, 0.40), "skin_sheen": Color(0.58, 0.56, 0.58, 0.38)},
	"rank_weaver": {"skin_scale": 1.3, "skin_rough": 0.38, "skin_bump": 0.4, "skin_cavity": 0.35, "skin_coat": 0.30, "skin_through": Color(0.80, 0.42, 0.10, 0.22), "skin_sheen": Color(1.0, 0.80, 0.42, 0.35)},
	"rank_trapjaw": {"skin_scale": 1.8, "skin_rough": 0.40, "skin_bump": 0.6, "skin_cavity": 0.55, "skin_coat": 0.35, "skin_dust": Color(0.35, 0.30, 0.22, 0.35), "skin_sheen": Color(0.34, 0.72, 0.58, 0.34)},
}

## Skins that borrow another skin's detail texture.
const MAPS := {"scout": "clay", "commander": "clay", "clay_knit": "clay", "juniper": "chestnut", "lacquer": "chestnut", "amber": "chestnut", "tin": "copper", "terracotta": "clay", "bone": "clay", "walnut": "chestnut",
	"sorrel": "chestnut", "rank_leafcutter": "chestnut", "rank_fire": "copper", "rank_carpenter": "chestnut", "rank_weaver": "chestnut", "rank_trapjaw": "copper"}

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
			mat.set_shader_parameter("skin_map", _detail(MAPS.get(skin, skin)))
			var look: Dictionary = SKINS.get(skin, {})
			for param in look:
				mat.set_shader_parameter(param, look[param])
		_materials[key] = mat
	return _materials[key]

static var _contact: GradientTexture2D

## A soft dark spot for feet resting on the ground.
static func contact() -> Texture2D:
	if _contact == null:
		_contact = GradientTexture2D.new()
		_contact.fill = GradientTexture2D.FILL_RADIAL
		_contact.fill_from = Vector2(0.5, 0.5)
		_contact.fill_to = Vector2(1.0, 0.5)
		_contact.width = 64
		_contact.height = 64
		var fade := Gradient.new()
		fade.set_color(0, Color(0.03, 0.02, 0.02, 0.95))
		fade.set_color(1, Color(0.03, 0.02, 0.02, 0.0))
		_contact.gradient = fade
	return _contact

static func _detail(map: String) -> Texture2D:
	return load("res://assets/textures/characters/%s_detail.png" % map)
