extends RefCounted
## DIRECTION 18: the cross-country course, its ground, and what a build is worth on it.
const Sim = preload("res://src/vehicles/race_sim.gd")
const Body = preload("res://src/vehicles/cart_body.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
const Track = preload("res://src/vehicles/race_track.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const Build = preload("res://src/build_design.gd")
const Assembly = preload("res://src/vehicles/assembly.gd")
const Territory = preload("res://src/mission/territory.gd")
const Layout = preload("res://src/environment/layout.gd")
const DT := 1.0 / 60.0
const CENTRE_KEEP_OUT := 120.0
const ORIGINAL_EDGE := 380.0  # The course stays in its original footprint.

func run(t, tree) -> void:
	_shape(t)
	await _walkable(t, tree)
	_ground(t)
	_builds(t)
	_drift(t)
	_lap_time(t)

func _shape(t) -> void:
	var plan := FileAccess.get_file_as_string("res://tools/track_plan.py")
	var listed: Array = []
	var pair := RegEx.create_from_string("\\((-?\\d+), (-?\\d+)\\)")
	for found in pair.search_all(plan.get_slice("POINTS = [", 1).get_slice("]", 0)):
		listed.append(Vector2(found.get_string(1).to_float(), found.get_string(2).to_float()))
	t.check(listed == Array(Course.POINTS), "the game and tools/track_plan.py hold the same course")

	var length := 0.0
	var before := Course.spline(0, 0.0)
	for i in range(Course.POINTS.size()):
		for s in range(1, 401):
			var p := Course.spline(i, s / 400.0)
			length += p.distance_to(before)
			before = p
	t.check(absf(length - Course.LENGTH) < 0.5, "the stated lap length is the line's length (%.1f)" % length)

	var nearest := INF
	var furthest := 0.0
	var tightest := INF
	var spots: Array[Vector2] = []
	var d := 0.0
	while d < Course.LENGTH:
		var p := Course.flat_point(d, 0.0)
		spots.append(Vector2(p.x, p.z))
		nearest = minf(nearest, Vector2(p.x, p.z).length())
		furthest = maxf(furthest, maxf(absf(p.x), absf(p.z)))
		tightest = minf(tightest, 1.0 / maxf(0.0001, absf(Course.curvature(d))))
		d += 3.0
	t.check(nearest - Course.EDGE > CENTRE_KEEP_OUT, "the road stays clear of the old yard (%.0f)" % nearest)
	t.check(furthest + Course.EDGE < ORIGINAL_EDGE, "the road stays inside the yard's edge (%.0f)" % furthest)
	t.check(tightest > Course.EDGE + 3.0, "no bend folds the road over itself (%.1f)" % tightest)
	var crossed := false
	for i in range(spots.size()):
		for j in range(i + 30, spots.size()):
			if (spots.size() - (j - i)) * 3.0 > 90.0 and spots[i].distance_to(spots[j]) < Course.EDGE * 2.0:
				crossed = true
	t.check(not crossed, "no two stretches of road run into each other")
	t.check(Course.HALF_WIDTH * 2.0 >= 5.0 * 3.3, "five carts fit side by side")

	var track := Track.new()
	var arrays: Array = track._chunk(0.0, 60.0)
	var middle: int = (Track.LANES + 3) * 10 + Track.LANES / 2 + 1
	t.check(arrays[Mesh.ARRAY_NORMAL][middle].y > 0.9, "the road faces up, so it is drawn from above")
	track.free()

func _ground(t) -> void:
	var seen := {}
	var low := INF
	var high := -INF
	var d := 0.0
	while d < Course.LENGTH:
		seen[Course.surface(d, 0.0)] = true
		low = minf(low, Course.land(d))
		high = maxf(high, Course.land(d))
		d += 2.0
	for on in [Course.Surface.EARTH, Course.Surface.MUD, Course.Surface.STONE, Course.Surface.GRASS, Course.Surface.PLANK, Course.Surface.GRAVEL, Course.Surface.LEAVES, Course.Surface.DUST, Course.Surface.ROOTS]:
		t.check(seen.has(on), "the lap crosses " + Course.SURFACE_NAMES[on])
	t.check(high - low > 8.0, "the land rises and falls (%.1f cm)" % (high - low))
	t.check(absf(Course.land(Course.LENGTH - 0.01) - Course.land(0.01)) < 0.05, "the lap joins up in height")

static func _rig(base: String, wheel: String, drive: String = "windup_motor") -> Dictionary:
	var out := Assembly.empty(base, "thread")
	for mount in ["axle_fl", "axle_fr", "axle_rl", "axle_rr"]:
		out = Assembly.attach(out, wheel, mount)
	return Assembly.attach(out, drive, "deck_rear")

static func _body(design: Dictionary) -> Body:
	var body := Body.new()
	body.setup(design)
	return body

func _builds(t) -> void:
	var treads := _body(_rig("tin_lid", "tube_cap"))
	var sleek := _body(_rig("tin_lid", "button"))
	var S := Course.Surface
	t.check(treads.cruise(S.MUD) > sleek.cruise(S.MUD) * 1.08, "wide ribbed wheels are faster in mud (%.1f / %.1f)" % [treads.cruise(S.MUD), sleek.cruise(S.MUD)])
	t.check(treads.cruise(S.GRASS) > sleek.cruise(S.GRASS) * 1.04, "and in clover")
	t.check(sleek.cruise(S.STONE) > treads.cruise(S.STONE) * 1.04, "smooth wheels fly on patio stone (%.1f / %.1f)" % [sleek.cruise(S.STONE), treads.cruise(S.STONE)])
	t.check(sleek.cruise(S.PLANK) > treads.cruise(S.PLANK) * 1.02, "and on the bark bridge")
	t.check(treads.surface_grip(S.MUD) > sleek.surface_grip(S.MUD), "treads hold better on soft ground")
	var springy := _body(_rig("leaf_hull", "button"))
	var stiff := _body(_rig("match_frame", "button"))
	var lost_springy := springy.cruise(S.EARTH) - springy.cruise(S.ROOTS)
	var lost_stiff := stiff.cruise(S.EARTH) - stiff.cruise(S.ROOTS)
	t.check(lost_stiff > lost_springy + 0.2, "a springy chassis loses less on the roots (%.1f / %.1f)" % [lost_springy, lost_stiff])
	var motor := _body(_rig("tin_lid", "button", "band_drive"))
	t.check(sleek.cruise(S.EARTH) > motor.cruise(S.EARTH) + 1.0, "the drive sets the top speed")
	# Not just the figures: drive both through the mire.
	var times: Array = []
	for design in [treads.design, sleek.design]:
		var body := _body(design)
		body.distance = Course.MIRE
		body.lane = -7.0
		body.speed = 15.0
		var clock := 0.0
		while body.distance < Course.MIRE + 120.0 and clock < 60.0:
			var turn := clampf((-7.0 - body.lane) * 0.35 - body.heading * 3.0 - body.slip * 0.25, -1.0, 1.0)
			body.step(DT, turn, 0.0, 1.0)
			clock += DT
		times.append(clock)
	t.check(times[0] < times[1], "treads get through the mire sooner (%.1f / %.1f s)" % times)

func _drift(t) -> void:
	var body := _body(_rig("tin_lid", "button"))
	body.distance = 100.0
	body.speed = body.top * 0.8
	for i in range(60):
		body.step(DT, 0.8 if i % 30 < 15 else -0.8, 1.0, 1.0)
	t.check(body.drifting and body.drift_charge > Body.TURBO_AFTER, "brake and steer on the throttle drifts")
	body.step(DT, 0.0, 0.0, 1.0)
	t.check(body.boost > 0.0 and body.turbos == 1 and not body.drifting, "letting go of a long drift gives a turbo")
	body.boost = 0.0
	for i in range(30):
		body.step(DT, 0.0, 1.0, 1.0)
	t.check(not body.drifting and body.turbos == 1, "braking straight just brakes")

## The quickest builds found, driven cleanly at full throttle with no traffic.
func _lap_time(t) -> void:
	var twin := Assembly.empty("spoon", "rubber_band")
	for part in [["feather", "deck_rear"], ["cocktail_stick", "mast"], ["button", "axle_rr"], ["tube_cap", "axle_rl"], ["button", "axle_fl"],
			["seed_propeller", "cocktail_stick/half"], ["seed_propeller", "cocktail_stick/top"]]:
		twin = Assembly.attach(twin, part[0], part[1])
	for design in [twin, _rig("leaf_hull", "button", "seed_propeller"), _rig("leaf_hull", "button"), _rig("tin_lid", "button"), Build.starter()]:
		var sim := Sim.new(design, false)
		var pip := sim.bodies[0]
		var driver := Driver.new("steady")
		for i in range(60 * 400):
			driver.think(sim.bodies, 0, sim.elapsed, 1, sim.open_gates(), 1.0)
			sim.step(DT, driver.steering, 0.0, 1.0)
			if pip.finished_at >= 0.0:
				break
		t.check(pip.finished_at >= 120.0 and pip.finished_at < 260.0, "a clean full-throttle lap takes at least two minutes (%.0f s)" % pip.finished_at)

func _walkable(t, tree: SceneTree) -> void:
	var track := Track.new()
	tree.root.add_child(track)
	await tree.physics_frame
	await tree.physics_frame
	var space := track.get_world_3d().direct_space_state
	var walk := true
	var match_floor := true
	var exclusion := true
	for i in 144:
		var d := Course.LENGTH * i / 144.0
		for lane in [-8.0, 0.0, 8.0]:
			var p := Course.point(d, lane)
			walk = walk and Territory.walkable(p)
			exclusion = exclusion and Layout.on_course(Vector2(p.x, p.z))
			var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 12.0, p - Vector3.UP * 2.0)
			var hit := space.intersect_ray(query)
			if hit.is_empty() or absf(hit.position.y - p.y) > 0.18 or hit.normal.y < 0.64:
				match_floor = false
	t.check(walk, "full cross-country course is inside Pip's walking territory")
	for axis in [Vector3.LEFT, Vector3.RIGHT, Vector3.BACK]:
		t.check(Territory.walkable(axis * (ORIGINAL_EDGE + 1)) and Territory.walkable(axis * 610) and not Territory.walkable(axis * 621), "outer garden extends to its new fence " + str(axis))
	t.check(not Territory.walkable(Vector3.FORWARD * 381), "north edge stays at the patio")
	t.check(match_floor, "road collision matches the visible surface at 432 sampled points")
	t.check(exclusion, "meadow planting keeps the whole driven width clear")
	var worst := 0.0
	for i in 360:
		var d := Course.LENGTH * i / 360.0
		for side in [-1.0, 1.0]:
			var foot := Course.bank_foot(d, side)
			var p := Course.flat_point(d, side * lerpf(Course.EDGE, foot, 0.5))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 20.0, p - Vector3.UP))
			if hit.is_empty():
				worst = 90.0
			else:
				worst = maxf(worst, rad_to_deg(acos(clampf(hit.normal.y, -1, 1))))
	t.check(worst < 50.0, "bank approaches fit Pip's walking slope (%.2f degrees maximum)" % worst)
	track.queue_free()
	await tree.process_frame
