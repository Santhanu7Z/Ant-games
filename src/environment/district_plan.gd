extends RefCounted
## Coordinates are ground-plane centimetres. These are homes, independent of campaign ownership.
const TOWNS := {
	"leafcutter": {"title": "Oak Commons", "at": Vector2(-210, -204), "shop": "The Cutting Table", "role": "worker_leafcutter", "dye": Color("#cfaf43")},
	"weaver": {"title": "High Hem", "at": Vector2(-500, -165), "shop": "The Selvedge", "role": "soldier_weaver", "dye": Color("#95bc55")},
	"carpenter": {"title": "Deckworks", "at": Vector2(500, -165), "shop": "The Dovetail", "role": "soldier_carpenter", "dye": Color("#cf985e")},
	"fire": {"title": "Highwater", "at": Vector2(-500, 205), "shop": "The Dry Store", "role": "soldier_fire", "dye": Color("#d76542")},
	"trapjaw": {"title": "Gravel Run", "at": Vector2(500, 205), "shop": "The Second Bell", "role": "soldier_trapjaw", "dye": Color("#76c1aa")},
	"bee": {"title": "Suncomb", "at": Vector2(0, 535), "shop": "The Wax Window", "role": "", "dye": Color("#efb938")},
}

static func square(id: String) -> Vector3:
	var p: Vector2 = TOWNS[id].at
	return Vector3(p.x, 0, p.y)

static func counter(id: String) -> Vector3:
	return square(id) + Vector3(0, 0, -7)

static func nearby(at: Vector3, reach: float) -> String:
	for id in TOWNS:
		if at.distance_squared_to(counter(id)) < reach * reach:
			return id
	return ""
