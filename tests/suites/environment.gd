extends RefCounted
## The yard loads complete, its floor is solid, and nothing blocks the places play depends on.
const Yard = preload("res://src/yard.gd")
const Layout = preload("res://src/environment/layout.gd")
## Gameplay spots as (x, z).
const SPOTS = {
	"home": Vector2(0.85, 7), "Juniper": Vector2(2, -5), "Moss": Vector2(-4, -10), "workshop approach": Vector2(8, -3), "race grid": Vector2(20, -9.5),
	"twig": Vector2(-9, -14), "button": Vector2(11, -14), "thread": Vector2(-3, -26), "leaf": Vector2(-15, -26), "cap": Vector2(13, -26), "seed": Vector2(42, -15),
	"caps": Vector2(4.2, -28), "Rue": Vector2(5.6, -28.6), "matchstick": Vector2(-1.2, -32.6), "washers": Vector2(18.5, -30.6), "spring": Vector2(35.4, -15.4),
	"bridge peg": Vector2(-22.5, 9.5), "Tansy": Vector2(-10.5, -14.9), "Mint": Vector2(14, -17), "Lisle": Vector2(-4.4, -27.1), "nest mouth": Vector2(-6.4, -4),
}

# Shared mission coordinates, also exercised on a standalone yard checkout.
const LOADS = {
	"twig_frame": Vector2(-9, -14),
	"feather": Vector2(-2.4, -20.5),
	"button": Vector2(15.2, -16.2),
	"rubber_band": Vector2(6.2, -9.8),
	"band_drive": Vector2(2.8, -17.4),
	"wrap_sail": Vector2(-3, -26),
	"match_frame": Vector2(-1.2, -32.6),
	"paperclip": Vector2(1.4, -29.6),
	"bottle_cap": Vector2(4.2, -28),
	"spoon": Vector2(-15, -26),
	"cocktail_stick": Vector2(-12.6, -27.8),
	"tube_cap": Vector2(-2.4, -42),
	"washer": Vector2(22, -36),
	"burr": Vector2(8.4, -31.6),
	"toy_wheel": Vector2(30, 8),
	"toy_brick": Vector2(28.4, 9.6),
	"pencil": Vector2(-16.6, 3.8),
	"coin": Vector2(-13.4, 6.2),
	"tin_lid": Vector2(-20.0, 6.6),
	"honey": Vector2(25.4, -4.9),
	"windup_motor": Vector2(37.4, -15.2),
	"seed_propeller": Vector2(42, -15),
}

const GridLeaves = preload("res://tools/import/grid_leaves.gd")
const LeanMesh = preload("res://tools/import/lean_mesh.gd")

func run(t, tree: SceneTree) -> void:
	_check_brush(t)
	if RenderingServer.get_rendering_device() != null:
		await _gpu_bend(t, tree)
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
	_check_outer_lawn(t, space, yard)
	const Markets = preload("res://src/environment/district_plan.gd")
	const Guide = preload("res://src/mission/guide.gd")
	for id in Markets.TOWNS:
		var stand := Markets.counter(id)
		var visit := stand + Vector3.BACK * 1.9
		var clear: bool = Markets.nearby(visit, Guide.REACH) == id
		for step in 24:
			var foot := Markets.square(id).lerp(visit, step / 23.0)
			clear = clear and not _blocked(space, Vector2(foot.x, foot.z))
		t.check(clear and _blocked(space, Vector2(stand.x, stand.z)), "Pip reaches a solid counter in " + id)
	_check_tree(t, yard, space)
	_check_props(t, tree, space)
	_check_floor(t, yard, space)
	_check_loads(t, yard, space)
	_check_pads(t, yard)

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
	t.check(clear, "settlement trails are flat and clear")

	var rooted := true
	for p in [Vector2(18, 7.5), Vector2(-15, 15), Vector2(26, 2)]:
		var hit := _drop(space, p)
		rooted = rooted and not hit.is_empty() and absf(hit.position.y - yard.ground_height(p.x, p.y)) < 0.15
	t.check(rooted and yard.ground_height(18, 7.5) > 3.0, "collision follows the hills")
	await _contacts(t, tree, yard)
	await _wheel_contacts(t, tree, yard)
	# The rendered FX probe registers a player and leaves a grass trail.
	# Run it after the contact probe has checked the pristine yard.
	await _check_surface_fx(t, tree, yard)
	var air = yard.parts.atmosphere
	air.set_hour(8.0)
	var east: Vector3 = air.sun.basis.z
	air.set_hour(12.0)
	var power: float = air.sun.light_energy
	var high: float = air.sun.basis.z.y
	air.set_hour(16.0)
	t.check(east.dot(air.sun.basis.z) < 0 and high > east.y, "sun arc changes shadow direction and length")
	air.set_hour(0.0)
	var moon: Vector3 = air.sun.basis.z
	t.check(air.sun.light_energy > 0 and air.sun.light_energy < power and air.environment.sky.sky_material.get_shader_parameter("daylight") == 0.0, "night has moonlight and a dark sky")
	air.set_hour(24.0)
	t.check(air.sun.basis.z.is_equal_approx(moon), "midnight wraps continuously")
	yard.queue_free()
	await tree.process_frame

func _check_outer_lawn(t, space: PhysicsDirectSpaceState3D, yard: Yard) -> void:
	var supported := true
	for x in range(-350, 351, 50):
		for z in range(-350, 351, 50):
			if abs(x) < 120 and abs(z) < 120 or Vector2(x, z).distance_to(Vector2(Layout.TREE.x, Layout.TREE.y)) < 70.0:
				continue
			# A tall prop covers (-50, -150). Probe the lawn below props and
			# require the actual ground collider at every sample.
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 0.1, z), Vector3(x, -5, z)))
			if hit.is_empty() or hit.collider.name != &"YardGround" or absf(hit.position.y) > 0.02:
				supported = false
	t.check(supported, "outer lawn supports travel across all four quadrants")

## The leafcutters' oak stands clear of the course, and its broad branch is level enough to fight on.
func _check_tree(t, yard: Yard, space: PhysicsDirectSpaceState3D) -> void:
	var tree: Node3D = yard.parts.great_tree
	var foot := Vector2(Layout.TREE.x, Layout.TREE.y)
	t.check(Layout.course_distance(foot) > 31.9, "the oak stands well inside the loop of the course")
	var level := true
	var from: Vector3 = tree.BROAD[0]
	var to: Vector3 = tree.BROAD[1]
	for i in 9:
		for side in [-7.0, 0.0, 7.0]:
			var at := tree.to_global(from.lerp(to, i / 8.0) + Vector3(side, 0, 0))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 8.0, at + Vector3.DOWN * 8.0))
			level = level and not hit.is_empty() and absf(hit.position.y - 172.5) < 3.0
	t.check(level, "the broad branch is solid and level, 14 cm across for its whole length")

func _check_props(t, tree: SceneTree, space: PhysicsDirectSpaceState3D) -> void:
	var counts := {"settlement_fence": 4, "settlement_lamp": 5, "settlement_rack": 1, "fallen_leaf": Layout.BIG_LEAVES.size(), "canopy_clover": 9}
	for group in counts:
		var bodies := tree.get_nodes_in_group(group)
		var responsive: bool = bodies.size() == counts[group]
		for body: StaticBody3D in bodies:
			if not _touches_visible_surface(body, space, group in ["fallen_leaf", "canopy_clover"]):
				responsive = false
		t.check(responsive, "%s surfaces respond to physics probes" % group)
	for group in ["settlement_fence", "settlement_lamp"]:
		var blocks_pip := true
		var post_x := -1.7 if group == "settlement_fence" else 0.0
		for body: StaticBody3D in tree.get_nodes_in_group(group):
			var capsule := CapsuleShape3D.new()
			capsule.radius = 0.28
			capsule.height = 1.35
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.transform.origin = body.to_global(Vector3(post_x, 0.85, -0.8))
			query.motion = body.global_basis * Vector3(0, 0, 1.6)
			var fractions := space.cast_motion(query)
			if fractions[0] >= 1.0:
				blocks_pip = false
				continue
			query.transform.origin += query.motion * minf(fractions[1] + 0.015, 1.0)
			query.motion = Vector3.ZERO
			var contacts := space.intersect_shape(query)
			if not contacts.any(func(contact): return contact.collider == body):
				blocks_pip = false
		t.check(blocks_pip, "Pip's walking capsule stops at each %s upright" % group)

func _touches_visible_surface(body: StaticBody3D, space: PhysicsDirectSpaceState3D, both_sides: bool) -> bool:
	var hit_shape := body.get_child(0) as CollisionShape3D
	var mesh := hit_shape.shape as ConcavePolygonShape3D
	var vertices := mesh.get_faces()
	for i in range(0, vertices.size(), 3):
		var a := hit_shape.to_global(vertices[i])
		var b := hit_shape.to_global(vertices[i + 1])
		var c := hit_shape.to_global(vertices[i + 2])
		var cross_product := (b - a).cross(c - a)
		if cross_product.length_squared() < 0.000001:
			continue
		var center := (a + b + c) / 3.0
		var offset := cross_product.normalized() * 0.015
		var front := space.intersect_ray(PhysicsRayQueryParameters3D.create(center - offset, center + offset))
		if front.get("collider") != body:
			continue
		if both_sides:
			var back := space.intersect_ray(PhysicsRayQueryParameters3D.create(center + offset, center - offset))
			if back.get("collider") != body:
				continue
		return true
	return false

func _check_floor(t, yard: Yard, space: PhysicsDirectSpaceState3D) -> void:
	# Sample both triangles of the same cell, including sloping pond banks.
	var matches := true
	for center in [Layout.POND_CENTER, Vector2(18, 7.5)]:
		for i in range(-12, 13):
			for j in range(-12, 13):
				for f in [Vector2(0.2, 0.35), Vector2(0.65, 0.8)]:
					var p: Vector2 = center + (Vector2(i, j) + f) * Yard.Kit.STEP
					if yard.parts.pond.PADS.any(func(pad): return p.distance_to(Vector2(pad.x, pad.y)) < 1.6 * pad.z):
						continue      # a leaf bears weight there
					# The terrain below shoreline stones is still sampled at every point.
					var hit := _drop(space, p, 1)
					if hit.is_empty() or absf(hit.position.y - yard.ground_height(p.x, p.y)) > 0.001:
						if matches:
							printerr("  first floor mismatch at ", p)
						matches = false
	t.check(matches, "physics and ground_height agree on pond and hill triangles")
	_owner_finds(t, yard, space)
	var bed := _drop(space, Layout.POND_CENTER)
	t.check(not bed.is_empty() and bed.position.y < -1.0, "the pond floor is below the water")

	var joined := true
	for side in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var edge: Vector2 = Layout.HERO.get_center() + side * Layout.HERO.size * 0.5
		for offset in [-0.01, 0.0, 0.01]:
			if _drop(space, edge + side * offset).is_empty():
				joined = false
	t.check(joined, "the lawn meets all four sides of the heightfield without gaps")

func _drop(space: PhysicsDirectSpaceState3D, p: Vector2, mask := 0xffffffff) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 60, p.y), Vector3(p.x, -5, p.y), mask))

func _blocked(space: PhysicsDirectSpaceState3D, p: Vector2) -> bool:
	## True when Pip's capsule would touch anything but the floor.
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.35
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.78, p.y))
	return not space.intersect_shape(query, 1).is_empty()

# Sweep a cart-width volume out of the load, including its starting overlap.
func _tow_access(space: PhysicsDirectSpaceState3D, p: Vector2) -> bool:
	var shape := CylinderShape3D.new()
	shape.radius = 1.4
	shape.height = 1.1
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.83, p.y))
	if not space.intersect_shape(query, 1).is_empty():
		return false
	for i in 16:
		var dir := Vector2.from_angle(i * TAU / 16.0)
		query.motion = Vector3(dir.x, 0, dir.y) * 6.0
		if space.cast_motion(query)[0] < 1.0:
			continue
		var open := true
		for step in 7:
			var at := query.transform.origin + query.motion * (step / 6.0)
			var ray := PhysicsRayQueryParameters3D.create(at, at - Vector3.UP * 1.1)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y < 0.8 or absf(hit.position.y) > 0.25 or not preload("res://src/mission/territory.gd").walkable(at):
				open = false
				break
		if open:
			return true
	return false

func _check_loads(t, yard: Yard, space: PhysicsDirectSpaceState3D) -> void:
	var loads := LOADS.duplicate()
	if ResourceLoader.exists("res://src/mission/places.gd"):
		for part in load("res://src/mission/places.gd").PARTS:
			loads[part.id] = Vector2(part.at.x, part.at.z)
	var fail := []
	for id in loads:
		var p: Vector2 = loads[id]
		t.check(not Layout.on_course(p), "%s stays clear of race banks" % id)
		t.check(_tow_access(space, p), "%s has a cart-width approach" % id)
		if Layout.trail_distance(p) > -1.599 or _blocked(space, p):
			fail.append(id)
			continue
		for i in 12:
			var q := p + Vector2.from_angle(i * TAU / 12.0) * 1.3
			if absf(yard.ground_height(q.x, q.y)) > 0.02:
				fail.append(id)
				break
	t.check(fail.is_empty(), "all loads have flat 1.6 cm clearings, failures %s" % [fail])

func _check_pads(t, yard: Yard) -> void:
	var pads: Array = yard.parts.pond.PADS
	var sizes_ok := true
	var separate := true
	var afloat := true
	# foliage.py builds 1.5 cm pads with a three percent ripple at the rim.
	const RADIUS := 1.545
	for i in pads.size():
		var pad: Vector3 = pads[i]
		sizes_ok = sizes_ok and pad.z >= 0.75 and pad.z <= 1.3
		var p := Vector2(pad.x, pad.y)
		for j in i:
			var other: Vector3 = pads[j]
			if p.distance_to(Vector2(other.x, other.y)) < RADIUS * (pad.z + other.z):
				separate = false
		for j in 24:
			var edge := p + Vector2.from_angle(j * TAU / 24.0) * RADIUS * pad.z
			if yard.ground_height(edge.x, edge.y) >= -0.05:
				afloat = false
	t.check(pads.size() == 7 and sizes_ok, "seven lily pads grow at natural sizes")
	t.check(separate and afloat, "floating lily rims clear each other and the banks")

const Brush = preload("res://src/environment/foliage_brush.gd")
const Leaves = preload("res://shaders/foliage.gdshader")

func _check_brush(t) -> void:
	var uniforms := Leaves.get_shader_uniform_list().map(func(u): return u.name)
	t.check("brushes" in uniforms and "brush_y" in uniforms and "brush_count" in uniforms and "wind" in uniforms, "foliage shader compiles with contact and wind inputs")
	var brush := Brush.new()
	t.check(not brush.advance(0.1) and brush.count == 0, "idle brush leaves ambient wind alone")
	for frame in 12:
		for id in 20:
			brush.update_actor(id, Vector3(frame, 1, id), 1.0, 4.0)
		brush.advance(0.05)
	t.check(brush.count == Brush.LIMIT and brush.slots.size() == Brush.LIMIT and brush.slots[4].x == 11 and brush.slots[5].x == 10, "live actors keep priority over bounded trailing points")
	brush.advance(0.01)
	var bounded := true
	var rebounds := false
	for tick in 49:
		brush.advance(1.0 / 60.0)
		for slot in brush.slots:
			bounded = bounded and slot.is_finite() and absf(slot.w) <= 1.0
			rebounds = rebounds or slot.w < 0.0
	t.check(bounded and rebounds and brush.count == 0 and brush.slots.count(Vector4.ZERO) == Brush.LIMIT, "spring overshoots gently and all slots clear in 0.8 s")

class CartProbe extends Node3D:
	func race_pose() -> void:
		pass

	func load_mass() -> float:
		return 1.0

func _contacts(t, tree: SceneTree, yard: Yard) -> void:
	var brush = yard.kit.brush
	t.check(brush.count == 0, "standalone yard has no contacts")
	var pip := Node3D.new()
	var creature := Node3D.new()
	var cart := CartProbe.new()
	yard.add_child(cart)
	cart.position = Vector3(3, 0, 0)
	yard.add_child(pip)
	yard.add_child(creature)
	pip.add_to_group(&"player")
	creature.add_to_group(&"creatures")
	creature.position = Vector3(2, 0, 1)
	await tree.physics_frame
	await tree.physics_frame
	var leaf := yard.kit.mesh(&"foliage", &"clover_a") as Mesh
	var uploaded := false
	for i in leaf.get_surface_count():
		var material := leaf.surface_get_material(i)
		if material is ShaderMaterial and material.shader == Leaves:
			uploaded = material.get_shader_parameter("brush_count") == 3
	t.check(uploaded and brush.slots[1].x == 2 and brush.slots[2].x == 3, "player, creature and cart reach the existing clover material")
	cart.queue_free()
	pip.queue_free()
	creature.queue_free()
	await tree.process_frame
	var runner := preload("res://src/player.gd").new()
	yard.add_child(runner)
	runner.set_physics_process(false)
	runner.stride.bonus = runner.stride.MAX_BONUS
	await tree.physics_frame
	await tree.physics_frame
	t.check(brush.slots[0].z > 1.3, "a fast skip parts a wider strip of clover")
	runner.queue_free()
	await tree.process_frame

## Probe the production shader function on Forward+ in a tiny test-only target.
## Encode signed offsets as colour so a failed compile cannot pass as zero.
func _gpu_bend(t, tree: SceneTree) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(8, 2)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(view)
	var rect := ColorRect.new()
	rect.size = view.size
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	var start := Leaves.code.find("uniform vec4 brushes")
	var end := Leaves.code.find("void vertex()")
	mat.shader.code = "shader_type canvas_item;\n" + Leaves.code.substr(start, end - start) + """
void fragment() {
	float x = floor(UV.x * 8.0);
	float h = 1.0;
	if (x == 0.0) h = 0.0;
	vec3 point = vec3(0.25, 0.0, 0.0);
	if (x == 2.0) point.x = -0.25;
	if (x == 3.0) point.x = 3.0;
	if (x == 4.0) point.x = 0.0;
	if (x == 5.0) point.y = 4.0;
	if (x == 6.0) h = 0.5;
	COLOR = vec4(0.5 + brush_offset(point, h) * 0.5, 1.0);
}"""
	rect.material = mat
	view.add_child(rect)
	await RenderingServer.frame_post_draw
	var idle := view.get_texture().get_image().get_pixel(1, 0)
	var hits := PackedVector4Array()
	hits.resize(Brush.LIMIT)
	hits.fill(Vector4(0, 0, 1, 1))
	mat.set_shader_parameter("brushes", hits)
	mat.set_shader_parameter("brush_count", Brush.LIMIT)
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	var right := image.get_pixel(1, 0)
	var left := image.get_pixel(2, 0)
	var half_height := image.get_pixel(6, 0)
	var fixed := absf(idle.r - 0.5) < 0.01 and absf(idle.g - 0.5) < 0.01
	for i in [0, 3, 4, 5]:
		fixed = fixed and image.get_pixel(i, 0) == idle
	t.check(fixed, "no bend when idle, at roots, on axis, above or beyond contact")
	t.check(right.r > 0.7 and right.r <= 0.905 and absf(left.r + right.r - 1.0) < 0.01 and right.g >= 0.295 and right.g < 0.5 and absf(half_height.r - (right.r + 0.5) * 0.5) < 0.01, "eight overlapping contacts bend radially and down within the arc, proportional to height")
	var props := preload("res://shaders/prop.gdshader").code
	start = props.find("uniform int brush_kind")
	end = props.find("void vertex()")
	mat.shader.code = "shader_type canvas_item;\n" + props.substr(start, end - start) + """
void fragment() {
	float x = floor(UV.x * 8.0);
	float h = 0.0;
	if (x > 0.0) h = 1.0;
	float size_y = 0.2;
	if (x > 1.0) size_y = 1.5;
	COLOR = vec4(0.5 + 0.5 * displace_prop(vec3(0.25, 0.0, 0.0), h, size_y), 1.0);
}"""
	mat.set_shader_parameter("brush_kind", 2)
	mat.set_shader_parameter("brushes", hits)
	mat.set_shader_parameter("brush_count", 1)
	await RenderingServer.frame_post_draw
	var gravel := view.get_texture().get_image()
	t.check(gravel.get_pixel(0, 0).r > 0.55 and gravel.get_pixel(0, 0) == gravel.get_pixel(1, 0) and gravel.get_pixel(2, 0) == idle, "loose pebbles shift rigidly and solid rocks stay fixed")
	mat.set_shader_parameter("brush_kind", 3)
	await RenderingServer.frame_post_draw
	var caps := view.get_texture().get_image()
	t.check(caps.get_pixel(0, 0) == idle and caps.get_pixel(2, 0).r > 0.65, "mushroom cap sways while its foot stays planted")
	view.queue_free()

class TowProbe extends Node3D:
	var racing := false
	var follow_enabled := true
	var driving := false

func _check_surface_fx(t, tree: SceneTree, yard: Yard) -> void:
	var fx := yard.surface_fx
	var ground = yard.parts.ground
	t.check(ground.surface_at(0, 1.5) == &"dirt" and ground.surface_at(100, 110) == &"moss", "trail and open lawn use different contacts")
	t.check(ground.surface_at(-25, -17) == &"water" and ground.surface_at(1.55, -1.1) == &"water", "pond and trail puddle override earth")
	var actor := Node3D.new()
	actor.add_to_group(&"player")
	tree.root.add_child(actor)
	actor.position = Vector3(0, 0, 1.5)
	for tick in 60:
		fx._physics_process(1.0 / 60.0)
	t.check(fx.active == 0 and not fx.visible and fx.multimesh.visible_instance_count == 0, "stationary player submits no particles")
	if DisplayServer.get_name() != "headless":
		await _idle_pixels(t, tree, fx)
	for tick in 10:
		actor.position.z -= 0.09
		fx._physics_process(1.0 / 60.0)
	t.check(fx.active == 1, "a sprint stride emits once")
	actor.hide()
	actor.position.z += 0.9
	fx._physics_process(1.0 / 60.0)
	actor.free()
	t.check(fx.active == 1 and fx._tracks.is_empty(), "hidden actors stop kicking and removed actors leave no tracks")
	fx._advance(1.0)
	var cart := TowProbe.new()
	tree.root.add_child(cart)
	fx._watch(cart, true)
	fx._physics_process(0.1)
	cart.position.z -= 0.55
	fx._physics_process(0.1)
	cart.racing = true
	cart.position.z -= 0.55
	fx._physics_process(0.1)
	t.check(fx.active == 1, "towing leaves a wheel kick and racing disables tracking")
	cart.free()
	fx._advance(1.0)
	var creature := Node3D.new()
	creature.add_to_group(&"creatures")
	tree.root.add_child(creature)
	creature.position = Vector3(100, 1, 110)
	fx._physics_process(0.5)
	creature.position.y = 0.5
	fx._physics_process(0.1)
	creature.position.y = 0
	fx._physics_process(0.1)
	t.check(fx.active == 1, "creature landing on moss emits once")
	creature.free()
	fx._advance(1.0)
	fx.emit_step(Vector3.ZERO, 1.0)
	fx.emit_land(Vector3(100, 0, 110), 2.0)
	t.check(fx.active == 0, "slow dry steps and light moss contacts stay quiet")
	fx.emit_step(Vector3(-25, -2, -17), 1.0)
	fx.emit_land(Vector3(100, 0, 110), 5.0)
	fx.emit_wheel(Vector3.ZERO, Vector3.RIGHT * 3)
	fx._advance(0.03)
	t.check(fx.active == 3 and fx.multimesh.visible_instance_count == 3 * fx.GRAINS, "wading, moss landing and wheel kick share one batch")
	var alpha := fx.opacity(0.03)
	fx._advance(0.19)
	var faded := fx.opacity(0.22)
	t.check(faded > 0 and faded < alpha and fx.opacity(fx.LIFE) == 0, "motes fade before expiry")
	for i in 1000:
		fx.emit_land(Vector3.ZERO, 6.0)
	fx._advance(0.01)
	t.check(fx.active == fx.LIMIT and fx.multimesh.instance_count == fx.LIMIT * fx.GRAINS and fx.multimesh.visible_instance_count == fx.multimesh.instance_count, "burst recycles a fixed particle budget")
	fx._advance(0.5)
	t.check(fx.active == 0 and not fx.visible and fx.multimesh.visible_instance_count == 0, "expired batch returns to idle")

# Simultaneous cameras share the same wind, lighting and shader clock.
func _idle_pixels(t, tree: SceneTree, fx) -> void:
	var views := []
	for i in 2:
		var view := SubViewport.new()
		view.size = Vector2i(320, 180)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tree.root.add_child(view)
		var eye := Camera3D.new()
		view.add_child(eye)
		eye.set_cull_mask_value(18, i == 1)
		views.append(view)
	for key in ["home", "nest"]:
		var pose: Array = preload("res://tests/yard_views.gd").VIEWS[key]
		for view in views:
			var eye: Camera3D = view.get_child(0)
			eye.fov = pose[2]
			eye.look_at_from_position(pose[0], pose[1])
		await RenderingServer.frame_post_draw
		var a: Image = views[0].get_texture().get_image()
		var b: Image = views[1].get_texture().get_image()
		t.check(not a.is_empty() and a.get_data() == b.get_data() and fx.active == 0, key + " idle matches FX-excluded pixels")
	# Positive control ensures the cameras see actual particles when active.
	for view in views:
		view.get_child(0).look_at_from_position(Vector3(0, 0.7, 1.3), Vector3(0, 0.1, 0))
	fx.set_physics_process(false)
	fx.emit_land(Vector3.ZERO, 6.0)
	fx._advance(0.1)
	await RenderingServer.frame_post_draw
	t.check(views[0].get_texture().get_image().get_data() != views[1].get_texture().get_image().get_data(), "landing is visible on FX layer")
	fx._advance(1.0)
	fx.set_physics_process(true)
	for view in views:
		view.queue_free()

## Faults the owner met while playing, 29 December.
func _owner_finds(t, yard: Yard, space: PhysicsDirectSpaceState3D) -> void:
	var firm := true
	for pad: Vector3 in yard.parts.pond.PADS:
		var hit := _drop(space, Vector2(pad.x, pad.y))
		firm = firm and not hit.is_empty() and hit.collider.is_in_group(&"spring_pad") and absf(hit.position.y - (-0.05)) < 0.12
	t.check(firm, "every lily pad bears an ant at the water's face")
	var oak: Node3D = yard.parts.great_tree
	var climb: Array = load(oak.LEAVES).data.climb
	t.check(climb[0][1] < 0.1, "the oak's stair starts on the lawn")
	var walk := true
	for i in range(0, climb.size(), 6):
		var row: Array = climb[i]
		var p: Vector3 = oak.to_global(Vector3(row[0], row[1], row[2]).lerp(Vector3(row[3], row[4], row[5]), 0.6))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.3, p + Vector3.DOWN * 0.5))
		walk = walk and not hit.is_empty() and hit.normal.y > 0.7
	t.check(walk, "and every tread of it can be stood on")
	# Wherever the house side stops Pip, something can be seen there.
	var stands: bool = yard.parts.boundary.PATIO.x < -100.0
	for x in [-370.0, -250.0, -140.0, 130.0, 250.0, 370.0]:
		stands = stands and _seen(yard.parts.boundary, Vector3(x, 4.0, -380.0))
	t.check(stands, "bricks stand along the whole house side")
	_far_leaves(t, yard)

## The oak wears tens of thousands of sprigs: far off, each has to be nearly free.
func _far_leaves(t, yard: Node3D) -> void:
	var levels: Dictionary = GridLeaves.levels(yard.kit.mesh(&"great_tree", &"sprig_a"), LeanMesh.OAK, yard.kit.mesh(&"great_tree", &"sprig_a").surface_get_arrays(0))
	var errors: Array = levels.keys()
	var sizes: Array = levels.values().map(func(corners): return corners.size() / 3)
	var falling := true
	for i in range(1, errors.size()):
		falling = falling and errors[i] > errors[i - 1] and sizes[i] < sizes[i - 1]
	t.check(falling and sizes[-1] <= 80 and errors[-1] < 1.0, "oak sprigs simplify to %d triangles within %.2f cm" % [sizes[-1], errors[-1]])
	var biggest := 0.0
	for block: MultiMeshInstance3D in yard.parts.great_tree.find_children("*", "MultiMeshInstance3D", true, false):
		if block.multimesh.mesh.resource_name.contains("sprig"):
			var low := Vector3.INF
			var high := -Vector3.INF
			for i in block.multimesh.instance_count:
				low = low.min(block.multimesh.get_instance_transform(i).origin)
				high = high.max(block.multimesh.get_instance_transform(i).origin)
			biggest = maxf(biggest, (high - low)[(high - low).max_axis_index()])
	t.check(biggest <= 64.0, "and hang in blocks small enough to simplify apart (%.0f cm)" % biggest)

func _seen(boundary: Node3D, p: Vector3) -> bool:
	for rows in boundary.find_children("*", "MultiMeshInstance3D", true, false):
		var gap: Vector3 = rows.global_position - p      # the middle of a 60 cm square of bricks
		if absf(gap.x) < 45.0 and absf(gap.z) < 45.0:
			return true
	return false

func _wheel_contacts(t, tree, yard) -> void:
	var kit = yard.kit
	var contacts = kit.contacts
	t.check(not contacts.cells.is_empty() and not tree.get_nodes_in_group(&"yard_obstacles").is_empty(), "visible scatter placements register yard contacts")
	var cart := preload("res://src/cart.gd").new()
	cart.contacts = contacts
	cart.driving = true
	yard.add_child(cart)
	var pip := preload("res://src/player.gd").new()
	yard.add_child(pip)
	pip.set_physics_process(false)
	cart.target = pip
	# Above the real yard, only these fixtures can affect the sweeps.
	var base := Vector3(0, 180, 0)
	for item in [["rocks", "stone_a"], ["foliage", "mushroom_a"], ["foliage", "grass_a"]]:
		contacts.register(yard, kit.mesh(item[0], item[1]), [Transform3D(Basis.IDENTITY, base)])
		base.x += 10.0
	contacts.register(yard, kit.mesh("rocks", "grit_a"), [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.2), base)])
	pip.hide()
	cart.position = Vector3(0, 180, 4)
	await tree.physics_frame
	await tree.physics_frame
	var slots: PackedVector4Array = kit.brush.slots
	t.check(is_equal_approx(slots[1].y - slots[0].y, cart.WHEELBASE), "both driven axles part grass even with Pip hidden")
	for pair in [["rocks", "grit_a"], ["foliage", "mushroom_a"]]:
		var mat: ShaderMaterial = kit.mesh(pair[0], pair[1]).surface_get_material(0)
		t.check(mat.get_shader_parameter("brush_count") >= 2, "%s receives live contacts" % pair[1])
	for x in [0, 10]:
		cart.position = Vector3(x, 180, 4)
		cart._speed = 15.0
		for frame in 30:
			cart.drive(1.0 / 60, Vector2.UP)
		t.check(cart.position.z > 1.4 and cart.position.z < 3 and cart._speed < 5, "driven wheels stop at obstacle %d" % x)
		pip.position = Vector3(x, 180, 4)
		t.check(pip.test_move(pip.global_transform, Vector3.FORWARD * 8) == (x == 0), "Pip collides with rock but brushes through stalk %d" % x)
	cart.position = Vector3(20, 180, 0)
	cart._speed = 15
	cart.drive(1.0 / 60, Vector2.UP)
	t.check(cart.position.z < 0 and cart._speed < 15, "grass resists the wheels without blocking them")
	cart.position = Vector3(30.96, 180, 0.99)
	cart._bounce_velocity = 0
	cart._brush_ground(Vector3.FORWARD, 1.0 / 60)
	t.check(cart._bounce_velocity > 0.1, "a wheel kicks up over loose gravel")
	cart.queue_free()
	pip.queue_free()
	await tree.process_frame
