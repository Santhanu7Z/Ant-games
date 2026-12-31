extends RefCounted
## Rules for putting a vehicle together. No scenes, no interface: functions
## take a design (plain data, see docs/VEHICLES.md) and return new data; the
## design passed in is never changed.
##
## Each placed part has a key: its id, then id#2, id#3 for repeats, in list
## order. Mounts a part adds are called "<key>/<mount>", e.g. "pencil/top".
const Catalogue = preload("res://src/vehicles/catalogue/catalogue.gd")
const Balance = preload("res://src/vehicles/assembly_stats.gd")
const TURN := PI / 4.0
const MAX_PARTS := 24

static func empty(base: String = "spoon", lashing: String = "thread") -> Dictionary:
	return {"base": base, "lashing": lashing, "parts": []}

## Key of every part, in list order.
static func keys(design: Dictionary) -> Array[String]:
	var seen := {}
	var out: Array[String] = []
	for entry in design.get("parts", []):
		var id := str(entry.id)
		seen[id] = int(seen.get(id, 0)) + 1
		out.append(id if seen[id] == 1 else "%s#%d" % [id, seen[id]])
	return out

## Every mount, filled or not: {id, type, transform, side, part}. side is -1
## left, 1 right, 0 centre; part is the key of what is on it, or "".
static func mounts(design: Dictionary) -> Array[Dictionary]:
	return _survey(design)[0]

## Where everything sits, for models and statistics: [{key, id, mount, type,
## side, transform, use}] in vehicle space, in centimetres (axle height is y = 0, -Z forward).
static func layout(design: Dictionary) -> Array[Dictionary]:
	return _survey(design)[1]

static func _survey(design: Dictionary) -> Array:
	var found: Array[Dictionary] = []
	var here: Array[Dictionary] = []
	var base := Catalogue.part(str(design.get("base", "")))
	if base.get("kind", "") != "base":
		return [found, here]
	for id in base.mounts:
		found.append(_mount(id, base.mounts[id][0], Transform3D(Basis.IDENTITY, base.mounts[id][1]), base.mounts[id][2] if base.mounts[id].size() > 2 else 99.0))
	var names := keys(design)
	var waiting: Array = range(names.size())
	# A part may be listed before what it stands on, so sweep until settled.
	var again := true
	while again and not waiting.is_empty():
		again = false
		for i in waiting.duplicate():
			var entry: Dictionary = design.parts[i]
			for mount in found:
				if mount.id != str(entry.mount) or mount.part != "":
					continue
				var use := Catalogue.use(str(entry.id), mount.type)
				if use.is_empty():
					continue
				mount.part = names[i]
				var at := _placed(mount, entry, use)
				here.append({"key": names[i], "id": str(entry.id), "mount": mount.id, "type": mount.type, "side": mount.side, "transform": at, "use": use})
				for sub in use.get("mounts", {}):
					found.append(_mount(names[i] + "/" + sub, use.mounts[sub][0], at * Transform3D(Basis.IDENTITY, use.mounts[sub][1])))
				waiting.erase(i)
				again = true
				break
	return [found, here]

static func _mount(id: String, type: String, at: Transform3D, room: float = 99.0) -> Dictionary:
	var side := signf(at.origin.x) if absf(at.origin.x) > 0.05 else 0.0
	# Things on the left face left: turn them round so their +X points out.
	if type in ["axle", "side"]:
		at.basis = Basis(Vector3.UP, PI) if side < 0.0 else Basis.IDENTITY
	return {"id": id, "type": type, "transform": at, "side": int(side), "part": "", "room": room}

static func _placed(mount: Dictionary, entry: Dictionary, use: Dictionary) -> Transform3D:
	var type: Dictionary = Catalogue.MOUNT_TYPES[mount.type]
	var notch := clampi(int(entry.get("slide", 0)), -int(type.notches), int(type.notches))
	var at: Transform3D = mount.transform
	at.origin += Vector3(type.slide) * notch
	if use.get("level", false):
		at.origin.y = 0.0     # an outrigger bends down to axle height
	at.basis = at.basis * Basis(Vector3.UP, TURN * int(entry.get("turn", 0)))
	return at

## "" when the part can go there, otherwise the reason in plain words.
static func why_not(design: Dictionary, id: String, mount_id: String) -> String:
	var spec := Catalogue.part(id)
	if spec.is_empty() or spec.kind == "base":
		return "That is not something you can tie on."
	if design.get("parts", []).size() >= MAX_PARTS:
		return "There is no room for anything else."
	for mount in mounts(design):
		if mount.id == mount_id:
			if mount.part != "":
				return "Something is already tied there."
			if not mount.type in spec.fits:
				return "%s will not hold there." % spec.name
			if float(Catalogue.use(id, mount.type).get("radius", 0.0)) > mount.room:
				return "%s is too big to fit there." % spec.name
			return ""
	return "There is nothing there to tie it to."

static func can_attach(design: Dictionary, id: String, mount_id: String) -> bool:
	return why_not(design, id, mount_id) == ""

## Free mounts that would take this part.
static func places_for(design: Dictionary, id: String) -> Array[String]:
	var out: Array[String] = []
	var fits: Array = Catalogue.part(id).get("fits", [])
	for mount in mounts(design):
		if mount.part == "" and mount.type in fits and float(Catalogue.use(id, mount.type).get("radius", 0.0)) <= mount.room:
			out.append(mount.id)
	return out

## The design with the part added, or an unchanged copy if it cannot go there.
static func attach(design: Dictionary, id: String, mount_id: String, slide: int = 0, turn: int = 0) -> Dictionary:
	var out := design.duplicate(true)
	if can_attach(design, id, mount_id):
		out.parts.append({"id": id, "mount": mount_id, "slide": slide, "turn": posmod(turn, 8)})
	return out

## The design without that part and without anything standing on it.
static func detach(design: Dictionary, key: String) -> Dictionary:
	var names := keys(design)
	var gone := with_children(design, key)
	var out := design.duplicate(true)
	out.parts = []
	var kept: Array[String] = []
	for i in range(names.size()):
		if not names[i] in gone:
			out.parts.append(design.parts[i].duplicate(true))
			kept.append(names[i])
	# Repeats are renumbered, so mounts named after them must follow.
	var fresh := keys(out)
	for entry in out.parts:
		var bits := str(entry.mount).split("/")
		if bits.size() > 1:
			entry.mount = fresh[kept.find(bits[0])] + "/" + bits[1]
	return out

## A part and everything standing on it, itself first.
static func with_children(design: Dictionary, key: String) -> Array[String]:
	var names := keys(design)
	var out: Array[String] = [key]
	var i := 0
	while i < out.size():
		for j in range(names.size()):
			if str(design.parts[j].mount).begins_with(out[i] + "/") and not names[j] in out:
				out.append(names[j])
		i += 1
	return out

## Slide (notches) or turn (45-degree steps) a part where it stands.
static func adjust(design: Dictionary, key: String, slide: int, turn: int) -> Dictionary:
	var out := design.duplicate(true)
	var i := keys(design).find(key)
	if i >= 0:
		var limit := slide_limit(design, key)
		out.parts[i]["slide"] = clampi(slide, -limit, limit)
		out.parts[i]["turn"] = posmod(turn, 8)
	return out

static func slide_limit(design: Dictionary, key: String) -> int:
	for mount in mounts(design):
		if mount.part == key:
			return int(Catalogue.MOUNT_TYPES[mount.type].notches)
	return 0

## How many of each part the design uses up, base included, lashing not.
static func bill(design: Dictionary) -> Dictionary:
	var need := {str(design.get("base", "")): 1}
	for entry in design.get("parts", []):
		need[str(entry.id)] = int(need.get(str(entry.id), 0)) + 1
	return need

## Pairs of parts that are doing something together: [{id, title, note}].
static func reactions(design: Dictionary) -> Array[Dictionary]:
	return Balance.reactions(layout(design))

## What stops it racing, in plain words. Empty when it is fit to race. A build
## that is only odd or badly balanced still passes.
static func problems(design: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if Catalogue.part(str(design.get("base", ""))).get("kind", "") != "base":
		out.append("It needs something to build on.")
		return out
	if not Catalogue.LASHINGS.has(str(design.get("lashing", ""))):
		out.append("Nothing is holding it together. Choose a lashing.")
	var survey := _survey(design)
	var here: Array[Dictionary] = survey[1]
	if here.size() < design.get("parts", []).size():
		out.append("Some parts are not tied to anything.")
	if Balance.seat_of(survey[0]) == null:
		out.append("There is nowhere for Pip to sit.")
	if not here.any(func(p): return p.use.role in ["drive", "sail"]):
		out.append("Nothing makes it go.")
	var rest := Balance.rest(design, here, survey[0])
	if rest.contacts.size() < 3:
		out.append("It needs at least three wheels or runners.")
	elif rest.falls != "":
		out.append(rest.falls)
	if Balance.rubbing(rest.contacts):
		out.append("Two wheels rub together. Slide one along.")
	if out.is_empty() and Balance.stats(design, here, survey[0]).wind_speed < 2.5:
		out.append("It will not move, even with the wind behind it.")
	return out

## Things worth knowing that do not stop it racing. Same plain words.
static func warnings(design: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var s := stats(design)
	if s.is_empty() or s.ground_points.is_empty():
		return out
	if s.tip < 0.55:
		out.append("It will lift a wheel in the bends.")
	if absf(s.pull) > 0.10:
		out.append("It pulls to the %s." % ("right" if s.pull > 0.0 else "left"))
	if s.nose_down > 0.10:
		out.append("Nose down. It digs into soft ground.")
	elif s.nose_down < -0.10:
		out.append("Tail down. The front will wander.")
	if s.ground_points.any(func(p): return p.load < 0.01):
		out.append("One of the wheels is off the ground.")
	if s.loose > 0.80:
		out.append("The tail will swing round if you lift in a bend.")
	if s.drives.is_empty():
		out.append("No wind, no speed.")
	return out

static func is_legal(design: Dictionary) -> bool:
	return problems(design).is_empty()

## rider: pip, onyx, ember, mint or vale. Onyx is three times Pip's weight.
static func stats(design: Dictionary, rider: String = "pip") -> Dictionary:
	var survey := _survey(design)
	return Balance.stats(design, survey[1], survey[0], rider)

## A legal design made of anything in the catalogue; the same seed always
## gives the same one. owned limits it to an inventory {id: count}.
static func random(seed_value: int, up_to_set: int = 9, owned: Variant = null) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ties := Catalogue.LASHINGS.keys().filter(func(id):
		if owned == null and Catalogue.LASHINGS[id].get("reward", false):
			return false
		return Catalogue.LASHINGS[id].set <= up_to_set and (owned == null or id == "thread" or int(owned.get(id, 0)) > 0))
	if ties.is_empty():
		return {}
	for attempt in range(80):
		var bases := Catalogue.ids("base", up_to_set).filter(func(id): return owned == null or int(owned.get(id, 0)) > 0)
		if bases.is_empty():
			return {}
		var design := empty(bases[rng.randi() % bases.size()], ties[rng.randi() % ties.size()])
		var wish: Array[String] = []
		for kind in ["structure", "extra", "structure", "extra"]:
			if rng.randf() < 0.4:
				wish.append(kind)
		for i in range(rng.randi_range(3, 5)):
			wish.append("wheel" if rng.randf() < 0.85 else "skid")
		for i in range(rng.randi_range(1, 2)):
			wish.append("drive")
		for kind in wish:
			design = _add_any(design, kind, rng, up_to_set, owned)
		if is_legal(design):
			return design
	return {}

static func _add_any(design: Dictionary, kind: String, rng: RandomNumberGenerator, up_to_set: int, owned: Variant) -> Dictionary:
	var used := bill(design)
	# Reserve the tie before picking any fittings made from the same find.
	if design.lashing != "thread":
		used[design.lashing] = int(used.get(design.lashing, 0)) + 1
	var pool := Catalogue.ids(kind, up_to_set).filter(func(id): return owned == null or int(owned.get(id, 0)) > int(used.get(id, 0)))
	if pool.is_empty():
		return design
	var id: String = pool[rng.randi() % pool.size()]
	var spots := places_for(design, id)
	if kind in ["wheel", "skid"]:
		spots = spots.filter(func(m): return "axle" in m)
	if spots.is_empty():
		return design
	var turn: int = 0 if kind in ["wheel", "skid"] else [0, 0, 1, 7, 2][rng.randi() % 5]
	return attach(design, id, spots[rng.randi() % spots.size()], rng.randi_range(-2, 2), turn)
