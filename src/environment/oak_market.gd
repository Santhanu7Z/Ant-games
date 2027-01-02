extends Node3D
## Oak Commons uses world-space centimetres and shares the district scatter batches.
const Plan = preload("res://src/environment/district_plan.gd")
const Craft = preload("res://src/environment/garden_craft.gd")
const Kit = preload("res://src/environment/kit.gd")
var kit: Kit
var c: Craft
var vanes: MeshInstance3D

func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye and vanes and eye.global_position.distance_squared_to(vanes.global_position) < 95 * 95:
		vanes.rotate_object_local(Vector3.BACK, 0.36 * delta)

func _sign(id: String, centre: Vector3) -> void:
	var sign := Label3D.new()
	sign.text = Plan.TOWNS[id].shop
	sign.font = preload("res://src/ui/look.gd").serif()
	sign.font_size = 84
	sign.pixel_size = 0.003
	sign.outline_size = 20
	sign.modulate = Craft.BONE
	sign.position = centre
	sign.visibility_range_end = 22
	add_child(sign)
	_carve(centre)

func _pool(at: Vector3, tint: Color, energy: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = radius
	light.light_specular = 0.35
	light.light_volumetric_fog_energy = 0.25
	light.distance_fade_enabled = true
	light.distance_fade_begin = 30
	light.distance_fade_length = 10
	add_child(light)
	return light

func build(library: Kit, craft: Craft) -> void:
	name = "OakCommons"
	kit = library
	c = craft
	var p := Plan.square("leafcutter")
	var table := Plan.counter("leafcutter")
	_root_bridge(p)
	_fair_gate(p + Vector3(0,0,8.4))
	# Light through a gap in the canopy at the gate.
	var sun_patch := _pool(p + Vector3(0.45, 3.6, 8.6), Color("#ffd58c"), 6.7, 7.5)
	sun_patch.light_specular = 0.06
	sun_patch.light_cull_mask = 1
	# Local contact under the wheel, spindle, button, reels and thimble.
	# Keep the projector shallow so its shadow never reaches the shelf.
	for mark in [Vector4(-0.42,0.68,0.03,0.62), Vector4(0.92,0.68,-0.22,0.9),
			Vector4(-1.29,0.68,0.24,0.56), Vector4(0.24,0.68,0.52,0.19),
			Vector4(2.62,0,-1.28,2.64), Vector4(2.95,0,-0.42,0.86),
			Vector4(-2.63,0,0.55,1.12), Vector4(-1.3,0,0.69,0.58),
			Vector4(1.3,0,0.69,0.58), Vector4(0,0,0,3.45)]:
		var shadow := Decal.new()
		shadow.texture_albedo = preload("res://src/characters/ant_library.gd").contact()
		shadow.cull_mask = 1
		shadow.size = Vector3(mark.w, 0.34 if mark.y == 0 else 0.12, mark.w)
		shadow.position = table + Vector3(mark.x,mark.y,mark.z)
		shadow.distance_fade_enabled = true
		shadow.distance_fade_begin = 13
		shadow.distance_fade_length = 5
		add_child(shadow)
	var bench := kit.place(self, kit.mesh("settlement", "workshop"), Transform3D(Basis.IDENTITY, table), 95)
	bench.lod_bias = 2.0
	Kit.cast_simply(bench, 1.0)
	Kit.block(self, Vector3(3.3, 0.68, 1.8), Transform3D(Basis.IDENTITY, table + Vector3.UP * 0.34))
	for post in [Vector2(-2.9, 1.75), Vector2(3.86, 1.2), Vector2(-2.7, -2), Vector2(2.5, -2.25)]:
		Kit.pillar(self, table.x + post.x, table.z + post.y, 0.17, 3.5)
	var mill := Transform3D(Basis(Vector3.UP, -0.35), p + Vector3(4.6, 0, -8.7))
	kit.place(self, kit.mesh("commons", "tower"), mill, 90)
	Kit.pillar(self, mill.origin.x, mill.origin.z, 0.59, 1.56)
	Kit.pillar(self, mill.origin.x, mill.origin.z, 0.14, 5.2)
	vanes = kit.place(self, kit.mesh("commons", "sails"), mill.translated_local(Vector3(0, 4.8, 0.6)), 90)
	_drape(table + Vector3.RIGHT * 0.44)
	_sign("leafcutter", table + Vector3(0.87, 2.89, 1.58))
	var key := _pool(table + Vector3(-0.92, 2.33, 0.59), Color("#ffdfac"), 2.55, 4.1)
	key.light_specular = 0.23
	# A low pool under the awning, with the top edge below the rafters.
	var beam := SpotLight3D.new()
	add_child(beam)
	beam.position = table + Vector3(-2.2, 2.77, 3.2)
	beam.look_at(table + Vector3(0.22, 1.05, -0.35))
	beam.spot_range = 8.8
	beam.spot_angle = 37.0
	beam.spot_angle_attenuation = 1.5
	beam.light_color = Color("#ffe2ad")
	beam.light_energy = 14.0
	beam.shadow_enabled = kit.quality == 2
	beam.shadow_blur = 1.5
	beam.shadow_bias = 0.025
	# Characters use layer 2. Their eyes and lacquer catch the nearby lantern
	# lights already, so reserve the shaft for the wood and ground.
	beam.light_cull_mask = 1
	beam.light_specular = 0.12
	beam.light_volumetric_fog_energy = 0.16
	beam.distance_fade_enabled = true
	beam.distance_fade_begin = 30
	beam.distance_fade_length = 9
	_pool(table + Vector3(1.6, 1.9, 0.6), Color("#ffe1b0"), 1.6, 3.5)
	var rim := _pool(p + Vector3(-5.4, 2.6, -2.8), Color("#a5caff"), 4.0, 7.4)
	rim.light_cull_mask = 2
	rim.light_specular = 0.24
	_pool(p + Vector3(0, 6, -12), Color("#94aeff"), 4.4, 15)
	if kit.quality > 0:
		var toward := preload("res://src/environment/atmosphere.gd").SUN_TOWARD
		for j in 13:
			var d := 5.7 + 0.6 * sin(j * 2.1)
			var patch := Vector3(1.3 * sin(j * 2.0), 0, 3.0 + j * 2.9) if j < 5 else Vector3(5.9 * (-1 if j % 2 else 1), 0, (j - 5) * 2.3)
			var origin := p + patch + toward * (d / toward.y)
			var leaf := kit.place(self, kit.mesh("foliage", "gobo"), Transform3D(Basis(Vector3.UP, j * 2.3), origin), 70)
			leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_pool(table + Vector3(0.95, 1.65, -1.28), Color("#ffcd78"), 1.15, 1.65)
	for row in [["hut_a",-8,-5,0.9], ["hut_b",8,-2,-1.2], ["hut_b",-6,-13,0.6], ["hut_a",5,-11,-0.35],
			["hut_b",-9,4,1.55], ["hut_a",11,9,-2.4], ["rack",-11,-4,1.2],
			["seat",-6,2.8,1.8], ["fence",7,4,-1.3], ["lamp",-5.9,-3.2,0.45], ["lamp",5,4,3.1],
			["lamp",-6.6,6.2,0.25], ["lamp",5.7,-3.5,2.7], ["lamp",-7,-2,0.4]]:
		var pos := p + Vector3(row[1], 0, row[2])
		var pose := Transform3D(Basis(Vector3.UP, row[3]), pos)
		kit.place(self, kit.mesh("settlement", row[0]), pose, 95)
		if row[0] == "hut_a" and row[1] != 5:
			# Moss growing in the seams of rain-facing acorn caps.
			for j in 8:
				var angle := j * 0.51 - 1.8
				var radius := 0.67 + 0.14 * sin(4.5*j)
				var seat := Vector3(radius*cos(angle), 3.18 - radius*radius*0.37, radius*sin(angle))
				var tilt := Basis(Vector3.BACK, 0.105) * Basis(Vector3.RIGHT, -0.087)
				var bed := pose * Transform3D(tilt * Basis(Vector3.UP, angle), tilt * seat)
				c.plants.add(kit.mesh("foliage","moss_mat_b"),bed)
				if j % 3 == 0:
					c.plants.add(kit.mesh("foliage","clover_low_a"),bed)
		if row[0] == "lamp":
			_pool(pose * Vector3(0.68, 1.5, 0.05), Color("#ffbe78"), 0.91, 5.3)
		Kit.pillar(self, pos.x, pos.z, 1.9 if row[0].begins_with("hut") else 0.19, 2.9)
	_pool(p + Vector3(-2, 3.5, 2), Color("#ffbd89"), 2.05, 6.5)
	_pool(p + Vector3(5.3, 3.6, -1), Color("#a89bff"), 2.2, 8)
	var edge_light := _pool(p + Vector3(-5.3, 1.8, -1.1), Color("#94c5ff"), 2.7, 5.5)
	edge_light.light_cull_mask = 3
	edge_light.light_specular = 0.08
	var spill := _pool(p + Vector3(0.35, 2.6, -3.4), Color("#ffbc6f"), 3.4, 6.3)
	spill.light_cull_mask = 1
	spill.light_specular = 0.08
	var rng := RandomNumberGenerator.new()
	rng.seed = 720
	for j in 10:
		var verge := p + Vector3(12.7 + 1.9 * sin(j * 2.1), 0, 1.4 + j * 1.24)
		c.plants.add(kit.mesh("foliage", "clover_giant_b"), Transform3D(Basis(Vector3.UP, j * 1.76), verge))
	for j in 18:
		var at := p + Vector3(rng.randf_range(-10, 9), 0, rng.randf_range(-20, -14))
		var lean := Basis(Vector3.UP, j * 1.94) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
		c.plants.add(kit.mesh("foliage", "clover_giant_b" if j % 3 else "dandelion"), Transform3D(lean, at), Color(0.62,0.72,0.65))
	for i in 172:
		var z := rng.randf_range(-14, 14)
		var x := rng.randf_range(6.3, 14) * (-1 if i % 2 else 1)
		if absf(z) < 2 or absf(z - 7) < 2 and absf(x) > 9:
			continue
		var t := Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)), p + Vector3(x, 0, z))
		var kind: String = ["daisy_b", "clover_low_a", "moss_mat_a", "moss_mat_b", "clover_low_b", "clover_giant_c", "dandelion", "grass_c", "clover_low_b", "moss_a"][rng.randi_range(0, 9)]
		t.basis *= Basis(Vector3.RIGHT, rng.randf_range(-0.32, 0.32))
		c.plants.add(kit.mesh("foliage", kind), t, Color(0.81, 0.86, 0.72))

	# Crumbs collect at the edges of the worn lane.
	for i in 106:
		var z := rng.randf_range(-4.6, 15)
		var x := sin(z * 0.43) * 1.2 + rng.randf_range(1.45, 3.9) * (-1 if i % 2 else 1)
		c.plants.add(kit.mesh("rocks", "crumbs_a"), Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)), p + Vector3(x, 0, z)))

	for i in 255:
		var z := rng.randf_range(-5, 17)
		var x := rng.randf_range(-6, 6)
		var edge := absf(x - sin(z * 0.43) * 1.2) + rng.randf_range(-0.55, 0.55)
		var pose := Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)), p + Vector3(x, -0.01, z))
		if edge > 2.1 and Vector2(x, z + 3).length() > 4:
			c.plants.add(kit.mesh("foliage", "moss_mat_a"), pose, Color(0.69, 0.59, 0.55))
			if i % 4 == 0:
				pose.basis *= Basis.from_scale(Vector3.ONE * 0.22) # scale-ok: fresh grass shoots
				c.plants.add(kit.mesh("foliage", "grass_c"), pose)
		elif edge > 1.0 or i % 3 == 0:
			c.plants.add(kit.mesh("rocks", "plates_a" if i % 3 else "plates_b"), pose)

	for i in 112:
		var z := rng.randf_range(-4.7, 16)
		var x := rng.randf_range(1.18, 4.4) * (-1 if i % 2 else 1)
		var size := rng.randf_range(0.13, 0.32)
		var scrap := Kit.at(p.x + x, p.z + z, rng.randf_range(-PI,PI), size, 0.024) # scale-ok: broken leaf scraps
		c.plants.add(kit.mesh("rocks", "leaf_dry_a" if i % 3 else "twig_b"), scrap)

	for j in 94:
		var z := rng.randf_range(6.4, 16.0)
		var x := 1.2 * sin(z * 0.43) + (-1 if j%2 else 1) * rng.randf_range(1.4, 3.9)
		var chips := Kit.at(p.x+x,p.z+z,rng.randf_range(0,TAU),1.0,0.025)
		c.plants.add(kit.mesh("rocks", "crumbs_c"), chips)
		if j % 3 == 0:
			chips.basis *= Basis.from_scale(Vector3.ONE * 0.18) # scale-ok: fresh grass shoots
			c.plants.add(kit.mesh("foliage", "grass_c"), chips)

func _carve(centre: Vector3) -> void:
	# A split shaving with torn ends, two brass pins and twisted fibre hangers.
	var carving := preload("res://src/cinematic/sculpt.gd").new(&"wood")
	var rings := []
	var centres := []
	var shades := []
	for j in 49:
		var x := (j - 24) * 0.063
		var ring := []
		var mid := Vector3(x, 0.014 * sin(x * 5), -0.115)
		var end := smoothstep(1.34, 1.51, absf(x))
		for k in 24:
			var a := k * TAU / 24
			var y := signf(cos(a)) * pow(absf(cos(a)), 0.34)
			var z := signf(sin(a)) * pow(absf(sin(a)), 0.34)
			var chip := end * (0.047 * sin(k * 11) - 0.05)
			ring.append(mid + Vector3(signf(x) * chip, y * (0.287 + 0.013 * sin(23*x) + chip), z * 0.085))
		rings.append(ring)
		centres.append(mid)
		shades.append(Color("#643619").lerp(Color("#bc7941"), end))
	carving.skin(rings, centres, shades)
	carving.use(&"thread")
	for side in [-1, 1]:
		var x: float = side * 1.27
		carving.ball(Vector3(side * 1.425, 0, -0.115), Vector3(0.057, 0.244, 0.075), Color("#97562d"))
		carving.ball(Vector3(side*1.398, 0, -0.041), Vector3(0.038, 0.038, 0.029), Craft.GOLD)
		carving.rope([Vector3(x, 0.19, -0.1), Vector3(x, 1.04, -0.08)], 0.034, Craft.BONE)
		for j in 3:
			var turn := x + (j-1)*0.043
			carving.rope([Vector3(turn,-0.275,-0.12), Vector3(turn,-0.283,-0.045),
				Vector3(turn,-0.25,-0.009), Vector3(turn,0.255,-0.009),
				Vector3(turn,0.286,-0.045), Vector3(turn,0.283,-0.12)], 0.017, Craft.GOLD)
	var board := carving.mesh()
	board.surface_set_material(0, kit.material("wood"))
	board.surface_set_material(1, kit.material("thread"))
	kit.place(self, board, Transform3D(Basis.IDENTITY, centre), 60)

func _drape(table: Vector3) -> void:
	# Dark green apron behind Sorrel. The two hems follow the folded surface.
	var cloth := preload("res://src/cinematic/sculpt.gd").new(&"thread")
	var folds := []
	var axis := []
	var dyes := []
	for j in 49:
		var x := (j - 24) * 0.032
		var z := -1.56 + 0.026 * cos(12*x) + 0.005 * sin(22*x)
		var top := 2.96 - 0.075 * (1.0 - x*x)
		var bottom := 0.44 + 0.032 * sin(x*15)
		axis.append(Vector3(x, (top + bottom) * 0.5, z))
		folds.append([Vector3(x, bottom, z), Vector3(x, top, z), Vector3(x, top, z-0.02), Vector3(x, bottom, z-0.02)])
		dyes.append(Color("#192d2c").lerp(Color("#26413f"), 0.5 + 0.5*cos(24*x)))
	cloth.skin(folds, axis, dyes)
	for i in range(0, 48, 2):
		cloth.tube([folds[i][1] + Vector3(0,-0.06,0.01), folds[i+1][1] + Vector3(0,-0.06,0.01)], [0.009,0.009], Craft.GOLD)
	cloth.use(&"wood")
	cloth.tube([Vector3(-0.92,2.95,-1.56), Vector3(0,2.905,-1.56), Vector3(0.92,2.95,-1.56)], [0.05,0.06,0.045], Color("#9e6238"))
	for x in [-0.69,0.69]:
		cloth.rope([Vector3(x,2.92,-1.56), Vector3(x,3.67,-1.56)], 0.018, Craft.BONE)
	var mesh := cloth.mesh()
	mesh.surface_set_material(0, kit.material("thread"))
	mesh.surface_set_material(1, kit.material("wood"))
	kit.place(self, mesh, Transform3D(Basis.IDENTITY, table), 50)

# A fork of the oak rises above the back lane. Braided ridges run along
# the grain, with a string of seed lamps hung from the exposed underside.
func _root_bridge(p: Vector3) -> void:
	var root := preload("res://src/cinematic/sculpt.gd").new(&"tree_bark")
	var spine := [Vector3(-15,-4,-12), Vector3(-12,0,-13), Vector3(-9,5,-14),
		Vector3(-5,8,-15), Vector3(1,8.9,-17), Vector3(6,11,-21),
		Vector3(9,17,-30), Vector3(10,21,-40)]
	var path := []
	var widths := []
	for i in 61:
		var j := 1 + mini(4, i / 12)
		var t := i / 12.0 - j + 1
		path.append(spine[j].cubic_interpolate(spine[j+1], spine[j-1], spine[j+2], t))
		widths.append(1.23 + 0.33 * cos(i*0.12) + 0.018*i)
	root.tube(path, widths, Color("#775039"), 32, [], 0.06)
	for ridge in 10:
		var edge := []
		var sizes := []
		for i in path.size():
			var axis: Vector3 = (path[mini(i+1,60)] - path[maxi(0,i-1)]).normalized()
			var phase := ridge * TAU / 10 + sin(i * 0.14) * 0.23 + i * 0.037
			var radial := axis.cross(Vector3.UP).normalized().rotated(axis, phase)
			edge.append(path[i] + radial * widths[i] * 0.94)
			sizes.append(widths[i] * (0.12 + 0.07 * sin(i * 0.27 + ridge)))
		root.tube(edge, sizes, Color("#936748") if ridge % 3 else Color("#634432"), 10, [], 0.12)
	var arch := root.mesh()
	arch.surface_set_material(0, kit.material("tree_bark"))
	var wood := kit.place(self, arch, Transform3D(Basis.IDENTITY, p), 96)
	wood.create_trimesh_collision()
	var string := preload("res://src/cinematic/sculpt.gd").new(&"thread")
	var points := []
	for i in 41:
		var u := i / 40.0
		points.append(Vector3(-9+14*u, 6.0 + 3.5*u - 6.2*u*(1-u), -13.8-4.2*u+2.3*sin(PI*u)))
	string.rope(points, 0.042, Craft.BONE)
	for i in range(4,40,4):
		var at: Vector3 = points[i]
		var drop := 0.23 + 0.21 * (i%8) / 4
		string.use(&"thread")
		string.tube([at,at + Vector3.DOWN * drop], [0.026,0.02], Craft.BONE)
		string.ball(at + Vector3.DOWN * drop, Vector3(0.21,0.11,0.21), Color("#936336"))
		string.use(&"glow")
		string.ball(at + Vector3.DOWN * (drop+0.16), Vector3(0.19,0.25,0.19), Color("#ffcf73"))
	var lights := string.mesh()
	lights.surface_set_material(0, kit.material("thread"))
	lights.surface_set_material(1, kit.material("glow"))
	kit.place(self, lights, Transform3D(Basis.IDENTITY, p), 72)

func _fair_gate(at: Vector3) -> void:
	var poles := preload("res://src/cinematic/sculpt.gd").new(&"bark")
	for side: float in [-1.0, 1.0]:
		var x := 4.55 * side
		var fork := Vector3(side * 3.75, 5.5, 0)
		poles.use(&"bark")
		poles.tube([Vector3(x,-0.12,0),Vector3(x,1.6,0.07),Vector3(x-0.2*side,3.4,0.03),fork,fork+Vector3(-side*0.16,0.53,0.04)], [0.22,0.19,0.17,0.14,0.11], Color("#995735"), 16, [], 0.12)
		poles.tube([Vector3(x-0.2*side,3.35,0.03),Vector3(x+0.32*side,3.93,0.18),Vector3(x+0.57*side,4.55,0.13)], [0.15,0.11,0.065], Color("#a16a45"), 14)
		Kit.pillar(self, at.x+x, at.z, 0.22, 3.2)
		poles.use(&"thread")
		for y in [0.51,1.83,5.5]:
			var cord := []
			for i in 61:
				var angle := i * PI / 6
				var r := 0.165 if y > 5 else 0.218
				cord.append(Vector3(fork.x if y > 5 else x,y-0.13+0.0043*i,0.0 if y > 5 else 0.05)+Vector3(cos(angle),0,sin(angle))*r)
			poles.rope(cord,0.035,Craft.BONE)
		var hook := Vector3(x+0.5*side,4.38,0.14)
		poles.rope([hook,hook+Vector3.DOWN*0.61],0.03,Craft.GOLD)
		# Each finial holds a loose dyed tassel. Split ends catch the sun.
		var knot := hook + Vector3.DOWN * 0.61
		poles.ball(knot, Vector3(0.13,0.11,0.13), Craft.GOLD)
		for j in 11:
			var axis := Vector3(cos(j*TAU/11),0,sin(j*TAU/11))
			var end := knot + Vector3.DOWN*(0.69 + 0.12*sin(j*4)) + axis*0.17
			poles.rope([knot+axis*0.054,knot+Vector3.DOWN*0.3+axis*0.09,end],0.031, Color("#ad4426") if j % 3 else Craft.GOLD)
	var gate := poles.mesh()
	gate.surface_set_material(0, kit.material("bark"))
	gate.surface_set_material(1, kit.material("thread"))
	kit.place(self,gate,Transform3D(Basis.IDENTITY,at),75)
	kit.place(self,kit.mesh("settlement","bunting"),Transform3D(Basis.IDENTITY,at+Vector3.UP*5.5),75)
