extends Node3D
## Plants, stones and litter. Height steps up from bare trail to moss, low clover,
## then tall clover and grass, which keeps routes open and frames them.
const Layout = preload("res://src/environment/layout.gd")
const Scatter = preload("res://src/environment/scatter.gd")
## Apply this after the plant, angle and tint have been sampled. Skipping
## earlier advances the shared generator differently at every later site.
class PlantScatter extends Scatter:
	func add(shape: Mesh, at: Transform3D, tint: Color = Color.WHITE) -> void:
		var p := Vector2(at.origin.x, at.origin.z)
		if Layout.load_distance(p) > 0.0 and not (p.length_squared() > 10000.0 and Layout.on_course(p)):
			super.add(shape, at, tint)

const SEED := 17345
var kit
var rng := RandomNumberGenerator.new()
var patches := FastNoiseLite.new()
var density: float = 1.0
var instances: int = 0
var _carts: Array[Node3D] = []

func _ready() -> void:
	name = "Planting"
	get_tree().node_added.connect(_notice_cart)
	for node in get_parent().get_parent().get_children():
		_notice_cart(node)
	rng.seed = SEED
	patches.seed = SEED
	patches.frequency = 0.075
	density = [0.45, 0.75, 1.0][kit.quality]
	_carpet()
	_borders()
	_specimens()
	_stones()
	if kit.quality > 0:
		_crumbs()
		_near_ground()
	_lawn()
	_outer_meadow()
	if kit.quality > 0:
		_drifting_seeds()

func _m(name: String) -> Mesh:
	return kit.mesh(&"foliage", name)

func _pick(names: Array) -> Mesh:
	return _m(names[rng.randi() % names.size()])

func _spot(area: Rect2) -> Vector2:
	return Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))

func _tint(warm: float = 0.5) -> Color:
	var v := rng.randf_range(0.86, 1.06)
	var w := rng.randf() * warm
	return Color(v * lerpf(0.90, 1.08, w), v, v * lerpf(1.0, 0.82, w))

func _pose(p: Vector2, size: float, squash: float = 0.0, tilt: float = 0.06, hug: float = 0.0) -> Transform3D:
	## Stands a plant on the terrain; hug leans flat things onto the slope.
	var up := Vector3.UP
	if hug > 0.0:
		var e := 0.4
		up = Vector3(kit.height(p.x - e, p.y) - kit.height(p.x + e, p.y), e * 2.0, kit.height(p.x, p.y - e) - kit.height(p.x, p.y + e)).normalized()
		up = Vector3.UP.lerp(up, hug).normalized()
	var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-tilt, tilt))
	return Transform3D(b * Basis.from_scale(Vector3(size, size * (1.0 + rng.randf_range(-squash, squash)), size)), Vector3(p.x, kit.height(p.x, p.y), p.y))  # scale-ok: plants and stones vary

func _carpet() -> void:
	## Ankle-high cover, dense but only drawn nearby.
	var low := PlantScatter.new(12.0, 16.0 if kit.quality > 0 else 13.0, false)
	for i in int(11000 * density):
		var p := _spot(Layout.HERO)
		var d := Layout.planting_distance(p)
		if d < -1.4 or Layout.pond_distance(p) < 0.3 or Layout.on_big_leaf(p) or Layout.overlook(p) or Layout.in_puddle(p):
			continue
		var n := patches.get_noise_2d(p.x * 3.0, p.y * 3.0)
		# Stray cushions reach into the edge of the dirt.
		if d < 0.0 and (n < 0.12 or rng.randf() < 0.45):
			continue
		var roll := rng.randf()
		if roll < 0.62 or d < 0.0:
			low.add(_pick(["moss_a", "moss_b"]), _pose(p, rng.randf_range(0.7, 1.5) * (0.75 if d < 0.0 else 1.0), 0.3, 0.05, 1.0), _tint(0.9))
		elif roll < 0.93:
			low.add(_pick(["clover_low_a", "clover_low_b"]), _pose(p, rng.randf_range(0.8, 1.9), 0.2, 0.1, 0.5), _tint())
		else:
			low.add(_m("grass_c"), _pose(p, rng.randf_range(0.5, 1.2), 0.3), _tint(1.0))
	instances += low.flush(self)

func _borders() -> void:
	var mid := PlantScatter.new(20.0, 55.0, true)
	mid.detail = 4.0
	var tall := PlantScatter.new(24.0, 130.0, true)
	tall.detail = 4.0
	for i in int(2600 * density):
		var p := _spot(Layout.HERO)
		var d := Layout.planting_distance(p)
		if d < 0.35 or Layout.overlook(p):
			continue
		var n := patches.get_noise_2d(p.x, p.y)
		# Dandelion hill keeps a mown crown so the seed heads stand against the sky.
		var crown := p.distance_to(Vector2(18, 7.5)) < 6.5 or Layout.vista(p)
		if d < 1.9 or crown:
			if n > (0.40 if crown else 0.02):
				mid.add(_pick(["clover_mid_a", "clover_mid_b"]), _pose(p, rng.randf_range(0.55, 0.9) + (0.0 if crown else minf(d, 2.0) * 0.14), 0.15), _tint())
		elif n < -0.22:
			continue  # rests between the clusters: moss and light only
		elif rng.randf() < 0.66 + n * 0.8:
			var size := rng.randf_range(0.62, 0.95) + minf(d - 1.9, 5.0) * 0.07
			if p.y > 6.0:
				size *= 0.72
			tall.add(_pick(["clover_a", "clover_b", "clover_a", "clover_c"]), _pose(p, size, 0.15, 0.12), _tint())
		else:
			var size := rng.randf_range(0.6, 0.95) + minf(d - 1.9, 6.0) * 0.08
			tall.add(_pick(["grass_a", "grass_b"]), _pose(p, size, 0.15, 0.1), _tint(1.0))
	# Broad leaves break up the clover; plum rosettes and fungi gather in their own drifts.
	for i in int(520 * density):
		var p := _spot(Layout.HERO)
		var d := Layout.planting_distance(p)
		var open := Layout.vista(p)
		if d < 0.5 or d > 7.0 or Layout.overlook(p):
			continue
		var kind := patches.get_noise_2d(p.x * 0.8 + 500.0, p.y * 0.8)
		var size := rng.randf_range(0.65, 1.0) * (0.55 if open else 0.7 + minf(d, 3.0) * 0.12)
		if kind > 0.16:
			mid.add(_pick(["plum_a", "plum_b", "plum_b"]), _pose(p, size, 0.1), Color.WHITE)
		elif kind < -0.20 and rng.randf() < 0.45:
			mid.add(_pick(["shrooms_a", "shrooms_b", "shrooms_b"]), _pose(p, size * 0.9, 0.1), Color.WHITE)
		elif rng.randf() < 0.55:
			mid.add(_pick(["broad_a", "broad_b"]), _pose(p, size, 0.1), _tint())
	instances += mid.flush(self) + tall.flush(self)

func _specimens() -> void:
	var feature := PlantScatter.new(48.0, 0.0, true)
	# Keep the notched rims, overlapping petals and individual seed filaments.
	feature.detail = 8.0
	for f in Layout.SPECIMENS:
		# Keep the same random draws even when a specimen has an authored orientation.
		var pose := _pose(Vector2(f[1], f[2]), f[3], 0.05)
		if f.size() > 4:
			pose = kit.at(f[1], f[2], f[4], f[3], pose.origin.y)
		feature.add(_m(f[0]), pose, _tint())
	instances += feature.flush(self)
	var small := PlantScatter.new(24.0, 50.0, false)
	small.detail = 4.0
	for i in int(130 * density):
		var p := _spot(Layout.HERO)
		var d := Layout.planting_distance(p)
		if d > 0.5 and d < 3.0:
			small.add(_pick(["violet", "violet", "mushroom_b"]), _pose(p, rng.randf_range(0.6, 1.0)), Color.WHITE)
	instances += small.flush(self)

func _stones() -> void:
	var grit := Scatter.new(18.0, 26.0, false)
	var rock := PlantScatter.new(28.0, 80.0, true)
	var names := ["stone_a", "stone_b", "stone_c", "stone_d"]
	for i in int(2600 * density):
		var p := _spot(Layout.HERO)
		var d := Layout.planting_distance(p)
		if Layout.pond_distance(p) < 0.1 or Layout.on_big_leaf(p) or Layout.in_puddle(p):
			continue
		# Feet and wheels push pebbles to the sides of a trail.
		var edge := exp(-pow((d + 0.35) / 0.9, 2.0))
		if rng.randf() > 0.13 + edge * 0.8:
			continue
		var s := rng.randf_range(0.05, 0.14) if d < -0.7 else rng.randf_range(0.07, 0.30)
		grit.add(kit.mesh(&"rocks", ["grit_a", "grit_c"][rng.randi() % 2]), _pose(p, s, 0.25, 0.3), _stone_tint())
	for i in 260:
		var p := _spot(Layout.HERO)
		var d := Layout.planting_distance(p)
		if Layout.on_big_leaf(p):
			continue
		if d > -0.15 and d < 1.4 and rng.randf() < 0.55:
			rock.add(kit.mesh(&"rocks", names[rng.randi() % 4]), _pose(p, rng.randf_range(0.32, 0.85) * (0.6 if d < 0.25 else 1.0), 0.2, 0.2, 0.7), _stone_tint())
	for i in int(230 * density):
		var p := _spot(Layout.HERO)
		var d := Layout.planting_distance(p)
		if d > -0.3 and d < 4.0:
			var item: String = ["leaf_dry_a", "leaf_dry_b", "twig_a", "twig_b", "acorn", "husk"][rng.randi() % 6]
			var size := rng.randf_range(0.6, 1.1) * (0.5 if d < 0.4 else 1.0)
			# The acorn master is 1.7 cm. Keep whole nuts off the trail,
			# and within the 1.5–3.2 cm range from docs/scale.json.
			var pose := _pose(p, maxf(size, 0.9) if item == "acorn" else size, 0.0, 0.15, 1.0)
			var tint := _tint(1.0)
			if item != "acorn" or d > 1.0:
				rock.add(kit.mesh(&"rocks", item), pose, tint)
	# Fallen leaves placed by hand where the first path needs a shape to lead the eye.
	for l in Layout.BIG_LEAVES:
		var shape: Mesh = kit.mesh(&"rocks", l[0])
		var pose := _pose(Vector2(l[1], l[2]), l[3], 0.0, 0.12, 1.0)
		rock.add(shape, pose, Color.WHITE)
		var leaf := shape.create_trimesh_shape()
		leaf.backface_collision = true
		var body := kit.solid(self, leaf, pose) as StaticBody3D
		body.add_to_group(&"fallen_leaf")
	# Crushed leaf and twig trodden into the trails.
	for i in int(1500 * density):
		var p := _spot(Layout.HERO)
		var d := Layout.planting_distance(p)
		if d > 0.1 or Layout.pond_distance(p) < 0.3 or rng.randf() > exp(d * 0.55):
			continue
		grit.add(kit.mesh(&"rocks", ["leaf_dry_a", "twig_b"][rng.randi() % 2]), _pose(p, rng.randf_range(0.10, 0.28), 0.0, 0.2, 1.0), _tint(1.0))
	instances += grit.flush(self) + rock.flush(self)

func _stone_tint() -> Color:
	var v := rng.randf_range(0.72, 1.08)
	return Color(v * rng.randf_range(0.97, 1.06), v, v * rng.randf_range(0.9, 1.02))

func _crumbs() -> void:
	## Loose earth along the trails: real geometry, so the ground holds up at an ant's eye.
	var loose := Scatter.new(8.0, 9.0, false)
	loose.detail = 20.0
	for i in int(5200 * density):
		var p := _spot(Layout.HERO)
		var d := Layout.planting_distance(p)
		if d > 0.6 or Layout.pond_distance(p) < 0.2 or Layout.on_big_leaf(p) or Layout.in_puddle(p) or rng.randf() > 0.25 + exp(-absf(d + 0.3) * 1.4):
			continue
		var v := rng.randf_range(0.75, 1.15)
		loose.add(kit.mesh(&"rocks", ["crumbs_a", "crumbs_c"][rng.randi() % 2]), _pose(p, rng.randf_range(0.75, 1.25), 0.2, 0.0, 1.0), Color(v, v, v))
	instances += loose.flush(self)

func _near_ground() -> void:
	## Beside the trails the painted ground is covered by models: moss cushions where the
	## shader paints moss, crumb plates where it paints bare earth.
	var image: Image = kit.texture("noise").get_image()
	if image.is_compressed():
		image.decompress()
	var size := image.get_width()
	var paint := func(p: Vector2, scale: float) -> Color:
		return image.get_pixel(posmod(int(p.x * scale * size), size), posmod(int(p.y * scale * size), size))
	var mats := Scatter.new(6.0, 18.0, false)
	mats.detail = 5.0
	var earth := Scatter.new(6.0, 11.0, false)
	earth.detail = 6.0
	var gap := 0.62 / sqrt(density)
	var cells := Vector2i(Layout.HERO.size / gap)
	for j in cells.y:
		for i in cells.x:
			var p := Layout.HERO.position + Vector2(i + (j % 2) * 0.5 + rng.randf_range(-0.2, 0.2), j + rng.randf_range(-0.2, 0.2)) * gap
			var bare := Layout.planting_distance(p)
			if bare > 2.4 or Layout.pond_distance(p) < 0.4 or Layout.in_puddle(p, 0.5) or Layout.in_soil(p):
				continue
			var near: Color = paint.call(p, 0.17)
			var broad: Color = paint.call(p, 0.031)
			var d := Layout.planting_distance(p + Vector2(near.r - 0.5, near.b - 0.5) * 0.7)
			var islands := smoothstep(0.53, 0.70, broad.g * 0.6 + near.r * 0.5) * smoothstep(-3.8, -0.9, d) * 0.95
			var cover := maxf(smoothstep(-0.9, 0.7, d + (near.g - 0.5) * 2.2 + (broad.r - 0.5) * 1.3), islands)
			if cover > 0.5:
				mats.add(_m("moss_mat_a" if rng.randf() < 0.6 else "moss_mat_b"), _pose(p, rng.randf_range(0.85, 1.25), 0.25, 0.03, 1.0), _tint(0.9))
			else:
				# Trodden earth lies flat in the middle and breaks up toward the sides.
				var press := smoothstep(-2.6, -0.4, d)
				var pose := _pose(p, rng.randf_range(0.9, 1.15), 0.0, 0.02, 1.0)
				pose.basis.y *= lerpf(0.45, 1.0, press)
				pose.origin.y -= lerpf(0.013, 0.012, press)
				var v := rng.randf_range(0.84, 1.10) * lerpf(1.02, 0.88, press)
				earth.add(kit.mesh(&"rocks", "plates_a" if rng.randf() < 0.5 else "plates_b"), pose, Color(v, v, v))
	instances += mats.flush(self) + earth.flush(self)

func _drifting_seeds() -> void:
	## Seeds let go from the heads on dandelion hill and cross the settlement on the breeze.
	var p := GPUParticles3D.new()
	p.name = "Seeds"
	p.amount = 46
	p.lifetime = 26.0
	p.preprocess = 26.0
	p.position = Vector3(18, 9.0, 7.0)
	p.visibility_aabb = AABB(Vector3(-40, -10, -20), Vector3(60, 22, 50))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(5.5, 2.0, 4.5)
	process.direction = Vector3(-0.9, 0.12, 0.35)
	process.spread = 28.0
	process.initial_velocity_min = 0.25
	process.initial_velocity_max = 0.9
	process.gravity = Vector3(-0.012, -0.006, 0.004)
	process.angle_min = -25.0
	process.angle_max = 25.0
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.5
	process.turbulence_noise_scale = 5.0
	p.process_material = process
	p.draw_pass_1 = _m("parachute")
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

func _lawn() -> void:
	var far := PlantScatter.new(48.0, 0.0, false)
	var accents := PlantScatter.new(60.0, 190.0, false)
	var yard := Rect2(-110, -103, 220, 213)
	for i in int(9000 * density):
		var p := _spot(yard)
		if Layout.HERO.grow(-2.0).has_point(p):
			continue
		var d := Layout.planting_distance(p)
		if d < 0.8:
			continue
		var n := patches.get_noise_2d(p.x * 0.45, p.y * 0.45)
		var size := rng.randf_range(0.7, 1.25) * (1.0 + n * 0.5) * clampf(0.45 + d * 0.12, 0.45, 1.0)
		if n > 0.10 and rng.randf() < 0.72:
			far.add(_m("clover_far"), _pose(p, size, 0.2), _tint())
		else:
			far.add(_m("grass_far"), _pose(p, size, 0.3), _tint(1.0))
	# Beyond the original clearing, patches of clover flank a winding mown walk.
	for i in int(22000 * density):
		var p := _spot(Rect2(-378, -368, 756, 746))
		if yard.has_point(p) or absf(p.x - 80.0 * sin(p.y / 75.0)) < 7.0:
			continue
		far.add(_m("clover_far" if patches.get_noise_2d(p.x * 0.45, p.y * 0.45) > 0.12 else "grass_far"), _pose(p, rng.randf_range(1.0, 1.3), 0.2), _tint(1.0))
	for i in int(420 * density):
		var p := _spot(yard)
		if Layout.HERO.has_point(p) or Layout.planting_distance(p) < 2.0:
			continue
		var n := patches.get_noise_2d(p.x + 300.0, p.y)
		if n > 0.0 or rng.randf() < 0.3:
			accents.add(_pick(["daisy_b", "dandelion", "dandelion", "dandelion_puff"]), _pose(p, rng.randf_range(0.8, 1.3)), Color.WHITE)
	instances += far.flush(self) + accents.flush(self)

## Soft meadow cover is intentionally traversable, like the central grass.
## Layer low clover and grasses in irregular drifts instead of a uniform green plane.
func _outer_meadow() -> void:
	var distant := PlantScatter.new(64.0, 0.0, false)
	var foreground := PlantScatter.new(36.0, 65.0, true)
	foreground.detail = 2.0
	var blooms := PlantScatter.new(48.0, 125.0, true)
	blooms.detail = 3.0
	var area := Rect2(-369, -365, 738, 734)
	for i in int(21000 * density):
		var p := _spot(area)
		if Rect2(-116, -110, 232, 226).has_point(p) or Layout.on_course(p):
			continue
		var meadow := patches.get_noise_2d(p.x * 0.28, p.y * 0.28)
		if meadow < -0.24 and rng.randf() < 0.75:
			continue
		var size := rng.randf_range(0.72, 1.27)
		distant.add(_m("clover_far" if meadow > 0.06 else "grass_far"), _pose(p, size, 0.25), _tint(1.0))
		if rng.randf() < 0.36:
			foreground.add(_pick(["clover_low_a", "clover_low_b", "grass_c"]), _pose(p, size * 0.9, 0.2), _tint())
		if meadow > 0.18 and rng.randf() < 0.055:
			blooms.add(_pick(["daisy_b", "dandelion", "dandelion_puff"]), _pose(p, size, 0.1), Color.WHITE)
	instances += distant.flush(self) + foreground.flush(self) + blooms.flush(self)

## Cart has no group. Observe its public interface, including newly spawned
## racers, without loading any game or race scripts in standalone yards.
func _notice_cart(node: Node) -> void:
	if node is Node3D and node.has_method("race_pose") and node.has_method("load_mass"):
		_carts.append(node)

func _physics_process(dt: float) -> void:
	var view := get_viewport().get_camera_3d()
	var focus := view.global_position if view else global_position
	for player in get_tree().get_nodes_in_group(&"player"):
		if player is Node3D and player.is_visible_in_tree():
			focus = player.global_position
			kit.brush.update_actor(player.get_instance_id(), focus, 1.05)
			break
	var nearby: Array[Node3D] = []
	for i in range(_carts.size() - 1, -1, -1):
		var cart := _carts[i]
		if not is_instance_valid(cart) or not cart.is_inside_tree():
			_carts.remove_at(i)
		elif cart.is_visible_in_tree():
			nearby.append(cart)
	for creature in get_tree().get_nodes_in_group(&"creatures"):
		if creature is Node3D and creature.is_visible_in_tree():
			nearby.append(creature)
	nearby.sort_custom(func(a, b): return focus.distance_squared_to(a.global_position) < focus.distance_squared_to(b.global_position))
	for actor in nearby:
		if focus.distance_squared_to(actor.global_position) > 40.0 * 40.0:
			break
		var radius := 2.15 if actor in _carts else 1.25
		kit.brush.update_actor(actor.get_instance_id(), actor.global_position, radius)
	if kit.brush.advance(dt):
		kit.sync_brush()

func _exit_tree() -> void:
	if kit and kit.brush.count > 0:
		kit.sync_brush(true)
