extends RefCounted
## The yard loads complete, its floor is solid, and nothing blocks the places play depends on.
const Yard = preload("res://src/yard.gd")
const Layout = preload("res://src/environment/layout.gd")
## Gameplay spots as (x, z).
const SPOTS = {
	"home": Vector2(0, 1.5), "Juniper": Vector2(2, -5), "Moss": Vector2(-4, -10), "workshop approach": Vector2(8, -3), "race grid": Vector2(20, -9.5),
	"twig": Vector2(-9, -14), "button": Vector2(11, -14), "thread": Vector2(-3, -26), "leaf": Vector2(-15, -26), "cap": Vector2(13, -26), "seed": Vector2(42, -15),
	"caps": Vector2(4.2, -28), "Rue": Vector2(5.6, -28.6), "matchstick": Vector2(-1.2, -32.6), "washers": Vector2(18.5, -30.6), "spring": Vector2(35.4, -15.4),
	"bridge peg": Vector2(-22.5, 9.5), "Tansy": Vector2(-10.5, -14.9), "Mint": Vector2(14, -17), "Lisle": Vector2(-4.4, -27.1), "nest mouth": Vector2(-6.4, -4),
}

func run(t, tree: SceneTree) -> void:
	var yard = Yard.new()
	yard.quality = 0
	tree.root.add_child(yard)
	await tree.physics_frame
	await tree.physics_frame
	for part in Yard.PARTS:
		t.check(yard.parts.has(part) and yard.parts[part].get_child_count() > 0, "yard builds its " + part)
	t.check(yard.quality == 0 and yard.workshop, "yard reports quality and its workbench")
	var space: PhysicsDirectSpaceState3D = yard.get_world_3d().direct_space_state

	var solid := true
	for x in range(-110, 111, 20):
		for z in range(-100, 111, 20):
			solid = solid and not _drop(space, Vector2(x, z)).is_empty()
	t.check(solid, "ground is solid across the yard")
	_check_floor(t, yard, space)

	var level := true
	for spot in SPOTS:
		var p: Vector2 = SPOTS[spot]
		if absf(yard.ground_height(p.x, p.y)) > 0.02 or _blocked(space, p):
			printerr("  obstructed: ", spot)
			level = false
	t.check(level, "every gameplay spot is flat and clear")

	var clear := true
	for trail in Layout.TRAILS:
		for i in 41:
			var p: Vector2 = trail[0].lerp(trail[1], i / 40.0)
			# The workshop trail starts at the bench itself.
			if p.distance_to(Vector2(8, -5)) < 2.6:
				continue
			if absf(yard.ground_height(p.x, p.y)) > 0.02 or _blocked(space, p):
				printerr("  trail blocked at ", p)
				clear = false
	for i in 72:
		for lane in [-4.1, 0.0, 4.1]:
			var a := i * TAU / 72.0
			var p := Layout.TRACK_CENTER + Vector2((Layout.TRACK_RADII.x + lane) * sin(a), (Layout.TRACK_RADII.y + lane) * cos(a))
			if absf(yard.ground_height(p.x, p.y)) > 0.02 or _blocked(space, p):
				printerr("  track blocked at ", p)
				clear = false
	t.check(clear, "trails and race track are flat and clear")

	var rooted := true
	for p in [Vector2(18, 7.5), Vector2(-15, 15), Vector2(26, 2)]:
		var hit := _drop(space, p)
		rooted = rooted and not hit.is_empty() and absf(hit.position.y - yard.ground_height(p.x, p.y)) < 0.15
	t.check(rooted and yard.ground_height(18, 7.5) > 3.0, "collision follows the hills")
	yard.queue_free()
	await tree.process_frame

func _check_floor(t, yard: Yard, space: PhysicsDirectSpaceState3D) -> void:
	# Sample both triangles of the same cell, including sloping pond banks.
	var matches := true
	for center in [Layout.POND_CENTER, Vector2(18, 7.5)]:
		for i in range(-12, 13):
			for j in range(-12, 13):
				for f in [Vector2(0.2, 0.35), Vector2(0.65, 0.8)]:
					var p: Vector2 = center + (Vector2(i, j) + f) * Yard.Kit.STEP
					var hit := _drop(space, p)
					if hit.is_empty() or absf(hit.position.y - yard.ground_height(p.x, p.y)) > 0.001:
						if matches:
							printerr("  first floor mismatch at ", p)
						matches = false
	t.check(matches, "physics and ground_height agree on pond and hill triangles")
	var bed := _drop(space, Layout.POND_CENTER)
	t.check(not bed.is_empty() and bed.position.y < -1.0, "the pond floor is below the water")

	var joined := true
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var edge: Vector2 = Layout.HERO.get_center() + side * Layout.HERO.size * 0.5
		for offset in [-0.01, 0.0, 0.01]:
			if _drop(space, edge + side * offset).is_empty():
				joined = false
	t.check(joined, "the lawn meets all four sides of the heightfield without gaps")

func _drop(space: PhysicsDirectSpaceState3D, p: Vector2) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 60, p.y), Vector3(p.x, -5, p.y)))

func _blocked(space: PhysicsDirectSpaceState3D, p: Vector2) -> bool:
	## True when Pip's capsule would touch anything but the floor.
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.35
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.78, p.y))
	return not space.intersect_shape(query, 1).is_empty()
