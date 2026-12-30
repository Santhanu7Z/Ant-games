extends RefCounted
## Turns a layout into numbers: how it stands, how it balances, how it goes.
## Everything comes from where parts are, not from which parts they are.
const Catalogue = preload("res://src/vehicles/catalogue/catalogue.gd")
## Lengths are centimetres (docs/SCALE.md); masses are relative.
## Who is driving: mass, and height standing.
const RIDERS := {"pip": [0.30, 1.5], "mint": [0.34, 1.8], "vale": [0.46, 2.6], "ember": [0.56, 2.7], "onyx": [0.90, 3.0]}
const GRAVITY := 9.8
const LEGS := 1.5            # Pip can always scoot it along a little
const LEGS_CUT := 4.2
const PEGGED := 2.2          # wheels sit on an axle between two pegs, not in a knot
const FAIR_WIND := 13.0      # following wind on the breezy side of the course
const SAIL := 0.070          # force of one sheet of wrap per (m/s of wind)^2
const LUFF := 0.30           # share of that when the wind is on the wrong side
const BARELY := 0.03         # less than this between the feet and it falls

## Pip's seat: the highest free seat, or null.
static func seat_of(mounts: Array) -> Variant:
	var best: Variant = null
	for mount in mounts:
		if mount.type == "seat" and mount.part == "" and (best == null or mount.transform.origin.y > best.y):
			best = mount.transform.origin
	return best

static func _masses(design: Dictionary, here: Array, mounts: Array, rider: String) -> Array:
	var base := Catalogue.part(str(design.base))
	var out := [[float(base.mass) + float(Catalogue.LASHINGS.get(str(design.get("lashing", "")), {}).get("mass", 0.0)), Vector3(base.com)]]
	for p in here:
		out.append([float(p.use.mass), p.transform * Vector3(p.use.com)])
	var seat: Variant = seat_of(mounts)
	out.append([RIDERS[rider][0], (seat if seat != null else Vector3(0, 0.45, 0)) + Vector3(0, RIDERS[rider][1] * 0.45, 0)])
	return out

static func _centre(masses: Array) -> Array:
	var total := 0.0
	var sum := Vector3.ZERO
	for m in masses:
		total += m[0]
		sum += m[1] * m[0]
	return [total, sum / maxf(total, 0.001)]

## How it settles on flat ground: {contacts, slope, height, falls}. Each
## contact is {position, load (share of the weight), radius, use, key, side}.
## slope is ground height per metre in x and z, in vehicle space.
static func rest(design: Dictionary, here: Array, mounts: Array, rider: String = "pip") -> Dictionary:
	var feet: Array[Dictionary] = []
	for p in here:
		if p.use.role in ["wheel", "skid"]:
			var hub: Vector3 = p.transform.origin + p.transform.basis.x * (float(p.use.width) * 0.5 if p.side != 0 else 0.0)
			feet.append({"position": hub - Vector3(0, p.use.radius, 0), "load": 0.0, "radius": float(p.use.radius), "use": p.use, "key": p.key, "side": p.side, "toe": _toe(p.transform.basis), "coat": _coat(here, p.key)})
	var out := {"contacts": feet, "slope": Vector2.ZERO, "height": 0.51, "falls": ""}
	var centre: Vector3 = _centre(_masses(design, here, mounts, rider))[1]
	if feet.size() < 3:
		return out
	# It stands on three feet with the others clear of the ground and the
	# centre of gravity between them.
	var best := -INF
	for i in range(feet.size()):
		for j in range(i + 1, feet.size()):
			for k in range(j + 1, feet.size()):
				var a: Vector3 = feet[i].position
				var b: Vector3 = feet[j].position
				var c: Vector3 = feet[k].position
				var area := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
				if absf(area) < 0.05:
					continue
				var sx := ((b.y - a.y) * (c.z - a.z) - (c.y - a.y) * (b.z - a.z)) / area
				var sz := ((b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)) / area
				var h := a.y - sx * a.x - sz * a.z
				if feet.any(func(f): return f.position.y < h + sx * f.position.x + sz * f.position.z - 0.004):
					continue
				var wa := ((b.x - centre.x) * (c.z - centre.z) - (c.x - centre.x) * (b.z - centre.z)) / area
				var wb := ((c.x - centre.x) * (a.z - centre.z) - (a.x - centre.x) * (c.z - centre.z)) / area
				var inside := minf(wa, minf(wb, 1.0 - wa - wb))
				if inside > best:
					best = inside
					out.slope = Vector2(sx, sz)
					out.height = -h
	if best == -INF:
		out.falls = "The wheels are all in a line. It falls over."
		return out
	var touching := feet.filter(func(f): return f.position.y < -out.height + out.slope.x * f.position.x + out.slope.y * f.position.z + 0.02)
	if best < BARELY:
		var middle := Vector3.ZERO
		for f in touching:
			middle += f.position / touching.size()
		var off := centre - middle
		if absf(off.x) > absf(off.z):
			out.falls = "Too much weight on the %s. It topples over." % ("right" if off.x > 0.0 else "left")
		else:
			out.falls = "It tips onto its %s." % ("tail" if off.z > 0.0 else "nose")
	_share_load(touching, centre)
	return out

## Shares the weight between feet so that it balances about the centre.
static func _share_load(feet: Array, centre: Vector3) -> void:
	var live := feet.duplicate()
	for attempt in range(4):
		# Smallest loads that add to 1 with no turning moment.
		var n := float(live.size())
		var mx := 0.0; var mz := 0.0
		for f in live:
			mx += (f.position.x - centre.x) / n
			mz += (f.position.z - centre.z) / n
		var xx := 0.0001; var zz := 0.0001; var xz := 0.0
		for f in live:
			var x: float = f.position.x - centre.x - mx
			var z: float = f.position.z - centre.z - mz
			xx += x * x; zz += z * z; xz += x * z
		var det := xx * zz - xz * xz
		var p := (-mx * zz + mz * xz) / det
		var q := (-mz * xx + mx * xz) / det
		var lifted: Array = []
		for f in live:
			f.load = 1.0 / n + p * (f.position.x - centre.x - mx) + q * (f.position.z - centre.z - mz)
			if f.load < 0.0:
				lifted.append(f)
		if lifted.is_empty() or live.size() - lifted.size() < 3:
			break
		for f in lifted:
			f.load = 0.0
			live.erase(f)
	for f in feet:
		f.load = maxf(0.0, f.load)

## True when two wheels on one side are run so close that they rub.
static func rubbing(contacts: Array) -> bool:
	for i in range(contacts.size()):
		for j in range(i + 1, contacts.size()):
			var a: Dictionary = contacts[i]
			var b: Dictionary = contacts[j]
			var apart: Vector3 = a.position - b.position
			if absf(apart.x) < (float(a.use.width) + float(b.use.width)) * 0.5 and absf(apart.z) < (a.radius + b.radius) * 0.92:
				return true
	return false

## How far a wheel is turned off straight: 0 rolls, 1 is dragged sideways.
static func _toe(basis: Basis) -> float:
	return absf(basis.x.z)

static func _coat(here: Array, key: String) -> Dictionary:
	for p in here:
		if p.mount == key + "/coat":
			return p.use
	return {}

static func reactions(here: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rule in Catalogue.REACTIONS:
		for a in here:
			if a.id != rule.a or (rule.get("nose", false) and a.type != "nose"):
				continue
			var met := here.any(func(b): return b.id == rule.b and (not rule.get("deck", false) or b.type == "deck") and a.transform.origin.distance_to(b.transform.origin) <= rule.near)
			if met:
				out.append(rule)
				break
	return out

static func stats(design: Dictionary, here: Array, mounts: Array, rider: String = "pip") -> Dictionary:
	var base := Catalogue.part(str(design.get("base", "")))
	if base.is_empty():
		return {}
	var tie: Dictionary = Catalogue.LASHINGS.get(str(design.get("lashing", "")), Catalogue.LASHINGS.thread)
	var weighed := _centre(_masses(design, here, mounts, rider))
	var mass: float = weighed[0]
	var centre: Vector3 = weighed[1]
	var stance := rest(design, here, mounts, rider)
	var bonus := {}
	for rule in reactions(here):
		for key in rule.add:
			bonus[key] = float(bonus.get(key, 0.0)) + float(rule.add[key])

	# -- feet ---------------------------------------------------------------
	var grip := 0.0; var bite := 0.0; var roll := 0.0; var used := 0.0; var toe := 0.0; var pull := 0.0
	var front := 0.0; var front_grip := 0.0; var sink := 0.0; var digs := 0.0
	var low := Vector3(INF, 0, INF); var high := Vector3(-INF, 0, -INF)
	var points: Array[Dictionary] = []
	for f in stance.contacts:
		var share: float = f.load
		var g: float = f.use.grip + float(f.coat.get("grip", 0.0))
		var r: float = f.use.roll + float(f.coat.get("roll", 0.0)) + f.toe * 3.2
		# Each wheel gives a little less the more it is asked to carry.
		grip += share * g * (1.0 - 0.22 * maxf(0.0, share - 0.25)) * (1.0 - 0.35 * f.toe)
		bite += share * clampf(f.use.bite + float(f.coat.get("bite", 0.0)), 0.0, 1.0)
		roll += share * r
		used += share
		toe += share * f.toe
		pull += r * share * f.position.x / 1.5
		# Narrow, small and heavily loaded wheels dig in.
		sink += share * share * mass * 0.245 / (sqrt(float(f.use.radius)) * (0.25 + float(f.use.width) * 1.6))
		if f.position.z < centre.z:
			front += share
			front_grip += share * g
			digs += share * maxf(0.0, 0.48 - float(f.use.radius)) / 1.5
		if share > 0.0:
			low = Vector3(minf(low.x, f.position.x), 0, minf(low.z, f.position.z))
			high = Vector3(maxf(high.x, f.position.x), 0, maxf(high.z, f.position.z))
		points.append({"position": f.position, "load": share, "radius": f.radius, "key": f.key, "side": f.side, "grip": g})
	if used > 0.0:
		grip /= used; bite /= used; roll /= used; toe /= used
	else:
		grip = 0.4; roll = 3.0; low = Vector3(-0.6, 0, -0.6); high = Vector3(0.6, 0, 0.6)
	bite = clampf(bite + float(bonus.get("bite", 0.0)), 0.0, 1.0)
	# Skinny contact in total means less hold; extra wheels add some.
	var feet_down := points.filter(func(p): return p.load > 0.02).size()
	grip *= [0.6, 0.7, 0.8, 0.93, 1.0, 1.03, 1.05][mini(feet_down, 6)]
	roll *= [1.0, 1.0, 1.0, 0.88, 1.0, 1.10, 1.18][mini(feet_down, 6)]
	var wheelbase := maxf(0.6, high.z - low.z)
	var track := maxf(0.45, high.x - low.x)

	# -- balance ------------------------------------------------------------
	var height := maxf(0.25, centre.y + stance.height)
	var rear := clampf((centre.z - (low.z + high.z) * 0.5) / wheelbase, -0.5, 0.5)
	var lean := centre.x / (track * 0.5)
	var tip_in := _tip_edge(points, centre, -1.0) / height   # g to go over left
	var tip_out := _tip_edge(points, centre, 1.0) / height   # g to go over right
	var tip := minf(tip_in, tip_out)
	var nose_down := clampf(-stance.slope.y, -0.4, 0.4)

	# -- pull, air and strength ---------------------------------------------
	var drag: float = float(base.drag) + 0.0034         # the rider counts too
	var drives: Array[Dictionary] = []
	var sails: Array[Dictionary] = []
	var sail_area := 0.0
	var steady := 0.0; var armour := 0.0; var ram := 0.0; var snag := 0.0; var push_at := 0.0; var force := 0.0
	var spring: float = float(tie.spring) + float(base.flex) * 0.6
	var strength: float = float(base.strength)
	var bits: Array[Dictionary] = []
	# A second pawl on the same shaft cannot double the reduction.
	var clutch := 0.0
	var cushion := 0.0
	var bristles := 0.0
	for p in here:
		var at: Vector3 = p.transform.origin
		drag += float(p.use.get("drag", 0.0))
		steady += float(p.use.get("steady", 0.0)) * clampf((at.z - centre.z) * 0.6 + 0.2, -0.4, 1.3)
		armour += float(p.use.get("armour", 0.0))
		clutch = maxf(clutch, p.use.get("clutch", 0.0))
		cushion = maxf(cushion, p.use.get("cushion", 0.0))
		bristles = maxf(bristles, p.use.get("bristles", 0.0))
		ram += float(p.use.get("ram", 0.0))
		snag += float(p.use.get("snag", 0.0))
		spring += float(p.use.get("spring", 0.0))
		if p.use.has("force"):
			drives.append({"key": p.key, "force": float(p.use.force), "cut": float(p.use.cut), "air": bool(p.use.get("air", false))})
			force += p.use.force
			push_at += p.use.force * (at.z - centre.z)
			pull -= p.use.force * 0.107 * at.x
		if p.use.has("sail"):
			var facing: Vector3 = p.transform.basis * Vector3.FORWARD
			var middle: Vector3 = p.transform * Vector3(p.use.centre)
			sails.append({"key": p.key, "area": float(p.use.sail) * (1.0 + float(bonus.get("sail_bonus", 0.0))), "facing": Vector2(-facing.z, facing.x), "height": middle.y + stance.height, "ahead": centre.z - middle.z})
			sail_area += sails[-1].area
		var glued := 1.0
		var coat := _coat(here, p.key)
		if not coat.is_empty():
			glued += float(coat.get("hold", 0.0)) * 0.3
		if p.type != "coat":
			bits.append({"key": p.key, "support": p.use.role in ["wheel", "skid"], "hold": float(p.use.strength) * float(tie.firm) * glued * (PEGGED if p.type == "axle" else 1.0), "position": at, "armour": float(p.use.get("armour", 0.0))})
	# A bluff body behind a low nose slips along better than a square one.
	drag *= 1.0 - 0.35 * maxf(0.0, nose_down)
	for i in range(drives.size()):
		drives[i].force += float(bonus.get("force", 0.0)) / drives.size()
		drives[i].cut += float(bonus.get("cut", 0.0)) / drives.size()
	force += float(bonus.get("force", 0.0)) if not drives.is_empty() else 0.0
	push_at = push_at / force if force > 0.0 else 0.0
	ram += float(bonus.get("ram", 0.0))
	spring = clampf(spring, 0.0, 1.0)
	pull = clampf(pull * 0.5 + lean * 0.35, -1.0, 1.0)

	# -- what the driver feels ----------------------------------------------
	var nimble := 2.42 * pow(1.98 / wheelbase, 0.42) * pow(1.0 / mass, 0.24)
	nimble *= 0.72 + 0.28 * clampf(front_grip / maxf(front, 0.05), 0.4, 1.5) * clampf(front / 0.48, 0.45, 1.25)
	nimble *= pow(2.3 / maxf(track, 1.2), 0.15) * (1.0 - 0.16 * spring) * (1.0 - 0.4 * toe)
	var out := {
		"handling": clampf(nimble, 0.6, 4.2),
		"clutch": clutch + float(bonus.get("clutch", 0.0)),
		"cushion": cushion + float(bonus.get("cushion", 0.0)),
		"bristles": bristles,
		"weight": mass,
		"durability": strength * float(tie.firm) + armour + 22.0,
		"traction": clampf(grip, 0.3, 1.6),
		"stability": clampf(tip / 0.98 * (1.0 + 0.25 * steady), 0.25, 1.9),
		"drag": drag, "sail_area": sail_area, "balance": Vector3(centre.x, height, centre.z), "ground_points": points, "pull": pull,
		"roll": roll, "bite": bite, "sink": sink + digs * 1.2, "spring": spring, "steady": steady,
		"loose": clampf(0.30 + push_at * 0.28 - steady, 0.0, 1.0), "tip": tip, "tip_in": tip_in, "tip_out": tip_out, "lean": lean, "nose_down": nose_down,
		"ram": ram, "snag": snag, "armour": armour, "rear_bias": rear, "transfer": clampf(height * 2.5 / wheelbase, 0.45, 1.8),
		"wheelbase": wheelbase, "track": track,
		"length": float(base.size.z), "width": maxf(float(base.size.x), track + 0.24), "ride_height": stance.height, "slope": stance.slope,
		"drives": drives, "sails": sails, "bits": bits,
	}
	# With an engine: still air, sail down. With nothing but a sail: a fair wind.
	var wind := Vector2.ZERO if not drives.is_empty() else Vector2(FAIR_WIND, 0.0)
	out["speed"] = top_speed(out, wind.x, drives.is_empty())
	out["wind_speed"] = top_speed(out, FAIR_WIND, true)
	out["acceleration"] = minf(thrust(out, 0.0, wind, drives.is_empty()) - roll * mass, GRAVITY * grip * 0.80 * mass) / mass
	return out

## Sideways distance from the centre to the edge of its footprint on one side:
## how far it can lean that way before it goes over.
static func _tip_edge(points: Array, centre: Vector3, side: float) -> float:
	var reach := 0.02
	var down := points.filter(func(p): return p.load > 0.005)
	for i in range(down.size()):
		for j in range(down.size()):
			var a: Vector3 = down[i].position
			var b: Vector3 = down[j].position
			if (a.z - centre.z) * (b.z - centre.z) <= 0.0:
				var t := 0.5 if absf(a.z - b.z) < 0.001 else (centre.z - a.z) / (b.z - a.z)
				reach = maxf(reach, side * (lerpf(a.x, b.x, t) - centre.x))
	return reach

## Forward force at a speed, with wind given as (along, across to the right).
static func thrust(stats: Dictionary, speed: float, wind: Vector2, sail_up: bool, throttle: float = 1.0) -> float:
	var total := maxf(0.0, LEGS * (1.0 - speed / LEGS_CUT)) * throttle
	for d in stats.drives:
		total += d.force * maxf(0.0, 1.0 - pow(speed / d.cut, 3.0)) * throttle
	for s in stats.sails:
		total += sail_force(s, speed, wind, sail_up).x
	return total

## (forward, rightward) force of one sail. facing points where a square sail
## would push; a sail turned 45 degrees also works in a cross wind.
static func sail_force(sail: Dictionary, speed: float, wind: Vector2, up: bool) -> Vector2:
	var facing: Vector2 = sail.facing
	var flow := (wind - Vector2(speed, 0.0)).dot(facing)
	return facing * (SAIL * sail.area * (1.0 if up else 0.04) * flow * absf(flow) * (1.0 if flow > 0.0 else LUFF))

## Speed where drive and resistance meet on level earth.
static func top_speed(stats: Dictionary, wind: float, sail_up: bool) -> float:
	var low := 0.0
	var high := 24.0
	for i in range(24):
		var mid := (low + high) * 0.5
		var left: float = thrust(stats, mid, Vector2(wind, 0.0), sail_up) - stats.roll * stats.weight - stats.drag * mid * mid
		if left > 0.0:
			low = mid
		else:
			high = mid
	return low
