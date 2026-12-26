extends RefCounted
## Every find by id. Adding one: an entry in a file beside this one and a model
## called part_<id>.glb, nothing else. Ids are saved in designs: never rename.
##
## A part does something different on each type of mount. `use(id, type)`
## returns the entry with that use folded in: role, mass, drag, mounts, ...
const Bases = preload("res://src/vehicles/catalogue/bases.gd")
const Wheels = preload("res://src/vehicles/catalogue/wheels.gd")
const Drives = preload("res://src/vehicles/catalogue/drives.gd")
const Fittings = preload("res://src/vehicles/catalogue/fittings.gd")
const LASHINGS := Fittings.LASHINGS
const REACTIONS := Fittings.REACTIONS
## Mount type -> slide per notch, and notches each way.
const MOUNT_TYPES := {
	"axle": {"name": "axle", "slide": Vector3(0, 0, 0.195), "notches": 2},
	"deck": {"name": "deck", "slide": Vector3(0, 0, 0.18), "notches": 2},
	"seat": {"name": "seat", "slide": Vector3(0, 0, 0.15), "notches": 1},
	"mast": {"name": "mast step", "slide": Vector3(0, 0, 0.18), "notches": 2},
	"top": {"name": "top of the mast", "slide": Vector3(0, 0.195, 0), "notches": 1},
	"nose": {"name": "nose", "slide": Vector3(0.21, 0, 0), "notches": 2},
	"tail": {"name": "tail", "slide": Vector3(0.21, 0, 0), "notches": 2},
	"side": {"name": "side", "slide": Vector3(0, 0, 0.24), "notches": 2},
	"coat": {"name": "smeared on", "slide": Vector3.ZERO, "notches": 0},
}
## Roles that can be smeared or dressed with a coating.
const COATED := ["wheel", "skid"]
const KIND_OF_ROLE := {"wheel": "wheel", "skid": "skid", "drive": "drive", "sail": "drive", "mast": "structure", "platform": "structure", "outrigger": "structure", "suspension": "structure"}
static var _all: Dictionary = {}
static var _uses: Dictionary = {}

static func all() -> Dictionary:
	if _all.is_empty():
		for source in [Bases.PARTS, Wheels.PARTS, Drives.PARTS, Fittings.PARTS]:
			for id in source:
				var part: Dictionary = source[id].duplicate(true)
				part["id"] = id
				var roles: Array = part.get("as", {}).values().map(func(u): return u.role)
				part["kind"] = "base" if source == Bases.PARTS else KIND_OF_ROLE.get(roles[0], "extra")
				part["roles"] = roles
				part["fits"] = part.get("as", {}).keys()
				part["com"] = part.get("com", Vector3.ZERO)
				_all[id] = part
	return _all

static func has(id: String) -> bool:
	return all().has(id)

static func part(id: String) -> Dictionary:
	return all().get(id, {})

## The part as used on one type of mount, or {} if it does not fit there.
static func use(id: String, type: String) -> Dictionary:
	var key := id + "@" + type
	if not _uses.has(key):
		var spec := part(id)
		var out := {}
		if spec.get("as", {}).has(type):
			out = spec.duplicate(true)
			out.merge(spec["as"][type], true)
			out.erase("as")
			if out.role in COATED:
				out["mounts"] = {"coat": ["coat", Vector3.ZERO]}
		_uses[key] = out
	return _uses[key]

## Ids whose main kind is base, wheel, skid, drive, structure or extra; "" for
## all of them. up_to_set 1 gives the first mission's parts.
static func ids(kind: String = "", up_to_set: int = 9) -> Array[String]:
	var found: Array[String] = []
	for id in all():
		if (kind == "" or _all[id].kind == kind) and int(_all[id].set) <= up_to_set:
			found.append(id)
	return found

## Ids found in one part of the yard: picnic, toys, shed, beds, trees, patio,
## pond, recycling, insects.
static func found_at(place: String) -> Array[String]:
	var found: Array[String] = []
	for id in all():
		if _all[id].place == place:
			found.append(id)
	return found

static func title(id: String) -> String:
	return str(LASHINGS[id].name) if LASHINGS.has(id) and not has(id) else str(part(id).get("name", id.capitalize()))
