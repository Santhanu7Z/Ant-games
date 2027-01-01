extends Node3D
## Town centres are independent of the ten campaign flags. All face the public forecourt.
const Plan = preload("res://src/environment/district_plan.gd")
const Craft = preload("res://src/environment/garden_craft.gd")
const Farms = preload("res://src/environment/kitchen_garden.gd")
const Breath = preload("res://src/breath.gd")
const Kit = preload("res://src/environment/kit.gd")
var kit: Kit
var c: Craft
var flyers: Array[Node3D] = []
var clock := 0.0

func _ready() -> void:
	Breath.begin()
	name = "Districts"
	c = Craft.new(self, kit)
	for id in Plan.TOWNS:
		var p := Plan.square(id)
		var dye: Color = Plan.TOWNS[id].dye
		_square(id, p, dye)
		_counter(id, Plan.counter(id), dye)
		if Breath.due():
			await Breath.next(self)
	var farms := Farms.new()
	await farms.grow(c)
	c.finish()
	Breath.end()

func _square(id: String, p: Vector3, dye: Color) -> void:
	# Keep three spoke roads open. The northern spoke ends at the shop.
	var sides := 6 if id == "bee" else 32
	c.ring(p + Vector3.UP * 0.035, 5.6, sides, 0.13, dye)
	c.ring(p + Vector3.UP * 0.032, 5.92, sides, 0.09, Craft.BONE)
	for i in 6:
		var angle: float = [0.54, 0.96, 2.18, 2.60, 3.86, 5.56][i]
		var at := p + Vector3(cos(angle), 0, sin(angle)) * (13.5 if i % 2 else 11.0)
		var b := Basis.looking_at(at - p, Vector3.UP)
		match id:
			"leafcutter":
				# Shared fungus pots beneath overlapping leaf shingles.
				_home("settlement", "hut_a" if i % 2 else "hut_b", at, b, 1.95, 3.1)
				c.canopy(at + Vector3.UP * 4.9, 3.5, 7, Craft.LEAF)
				var basket := at + b.z * 2.65
				c.part("bell", basket + Vector3.UP * 0.35, Vector3(1.4, 0.7, 1.4), Craft.WOOD)
				for j in 5:
					c.part("fruit", basket + Vector3(0.27 * cos(j * 1.3), 0.69, 0.27 * sin(j * 1.3)), Vector3(0.5, 0.42, 0.5), Craft.BONE)
			"fire":
				# Flood marks climb up the posts. Each house has its own refuge platform.
				_home("colonies", "fire_b", at + Vector3.UP * 1.6, b, 2.75, 4.1)
				c.part("beam", at + Vector3.UP * 1.48, Vector3(6, 0.32, 6), Craft.WOOD, b)
				for side: int in [-1, 1]:
					var leg := at + b * Vector3(2.5 * side, 0, 2.5)
					c.post(leg, 3.4, 0.42, Craft.WOOD)
					for h: float in [0.64, 1.14, 2.0]:
						c.part("pole", leg + Vector3.UP * h, Vector3(0.48, 0.18, 0.48), dye if h < 2 else Craft.BONE)
				for j in 8:
					c.part("beam", at + b * Vector3(0, 0.1 + j * 0.2, 5.9 - j * 0.38), Vector3(2.2, 0.2, 0.42), Craft.CUT, b)
				Kit.block(self, Vector3(2.2, 0.12, 3.65), Transform3D(b * Basis(Vector3.RIGHT, 0.485), at + b * Vector3(0, 0.88, 4.52)))
			"carpenter":
				_joinery(at, b, i)
			"weaver":
				_home("colonies", "weaver", at, b, 1.1, 12.0)
				c.canopy(at + Vector3.UP * 5.6, 3.6, 6, dye)
				for side: int in [-1, 1]:
					c.span(at + Vector3.UP * 5.3, at + b * Vector3(side * 2, 1.3, 1.3), 0.09, Craft.BONE)
				c.part("leaf", at + b * Vector3(0, 1.4, 1.3), Vector3(4.6, 1.35, 2), dye, b)
			"trapjaw":
				_home("colonies", "trapjaw", at, b, 3.4, 3.1)
				for j in 3:
					c.part("grain", at + b * Vector3(0, 0.25 + j * 0.38, 4.1 - j * 0.55), Vector3(4.2, 0.44, 0.72), Color("#89786b"), b)
			"bee":
				_comb(at, b, i)
	match id:
		"trapjaw":
			# Four empty stones for Mint's sisters. The central sand is left bare.
			for i in 4:
				var marker := p + Vector3(5.4, 0.4, -3.9 + i * 0.88)
				c.stone(marker, Vector3(0.7, 1, 0.68), Craft.DARK)
				c.part("leaf", marker + Vector3.UP * 0.52, Vector3(0.42, 0.09, 0.34), dye)
			c.ring(p + Vector3.UP * 0.04, 3.65, 32, 0.13, Craft.BONE)
		"carpenter":
			for i in 11:
				c.part("beam", p + Vector3(i - 5, 0.017, 0), Vector3(0.97, 0.05, 10.9), Craft.CUT.darkened(0.05 * (i % 3)))
		"weaver":
			for z: int in [-4, 4]:
				_cord(p + Vector3(-9, 6, z), p + Vector3(9, 6, z), dye)
		"bee":
			_apiary(p)

func _home(file: String, model: String, at: Vector3, b: Basis, radius: float, height: float) -> void:
	kit.place(self, kit.mesh(file, model), Transform3D(b, at), 155.0)
	Kit.pillar(self, at.x, at.z, radius, height).position.y += at.y

func _joinery(at: Vector3, b: Basis, i: int) -> void:
	var h := 4.0 + (i % 3)
	c.block(at + Vector3.UP * h * 0.5, Vector3(4.8, h, 4.1), Craft.WOOD, b.get_euler().y)
	for j in 7:
		c.part("beam", at + b * Vector3(0, (j + 0.5) * h / 7, 2.1), Vector3(5.15, h / 7 - 0.045, 0.24), Craft.CUT.darkened((j % 3) * 0.12), b)
	c.part("beam", at + b * Vector3(0, h, 0), Vector3(6.4, 0.6, 5.6), Craft.WOOD, b)
	for side: int in [-1, 1]:
		c.part("pole", at + b * Vector3(side * 2, h + 0.36, 1.9), Vector3(0.66, 0.14, 0.66), Color("#635e55"))
	c.part("beam", at + b * Vector3(0, 1.2, 2.3), Vector3(1.5, 2.4, 0.1), Craft.DARK, b)
	c.part("beam", at + b * Vector3(0, 2.55, 2.5), Vector3(2.8, 0.36, 0.7), Craft.BONE, b)

func _cord(a: Vector3, b: Vector3, dye: Color) -> void:
	var last := a
	for i in range(1, 13):
		var t := i / 12.0
		var knot := a.lerp(b, t) - Vector3.UP * sin(t * PI) * 1.25
		c.span(last, knot, 0.07, Craft.BONE)
		c.part("leaf", knot + Vector3.DOWN * 0.35, Vector3(0.62, 0.92, 0.09), dye if i % 2 else Craft.GOLD)
		last = knot

func _counter(id: String, at: Vector3, dye: Color) -> void:
	# Two clear centimetres in front for Pip. The return wings face the square.
	var w := 2.7 if id == "carpenter" else 2.15
	c.block(at + Vector3.UP * 0.45, Vector3(w * 2, 0.9, 0.7), Craft.WOOD)
	c.part("beam", at + Vector3.UP * 0.94, Vector3(w * 2 + 0.3, 0.13, 1), Craft.CUT)
	for side: int in [-1, 1]:
		var leg := at + Vector3(side * w, 0, -0.9)
		c.post(leg, 4.3, 0.24, Craft.WOOD)
		c.part("fruit", leg + Vector3.UP * 4.35, Vector3.ONE * 0.49, dye)
		if id in ["fire", "carpenter", "trapjaw"]:
			c.block(leg + Vector3(0, 0.42, -0.67), Vector3(0.65, 0.84, 2.6), Craft.CUT)
	var crown := at + Vector3(0, 4.0, -0.85)
	match id:
		"leafcutter":
			c.part("pole", at + Vector3(0, 0.95, 0.2), Vector3(2.45, 0.19, 2.45), Craft.CUT)
			Kit.pillar(self, at.x, at.z + 0.2, 1.18, 1.02)
			c.canopy(crown, 3.8, 9, Craft.LEAF)
		"weaver":
			for j in 3:
				var spool := at + Vector3(1.55, 1.26 + j * 0.47, 0)
				c.part("pole", spool, Vector3(0.6, 0.45, 0.6), Craft.CUT)
				c.part("pole", spool, Vector3(0.67, 0.32, 0.67), Craft.BONE)
			c.canopy(crown + Vector3.UP * 0.8, 3.65, 8, dye)
			_cord(crown - Vector3.RIGHT * w, crown + Vector3.RIGHT * w, dye)
		"fire":
			c.part("roof", crown, Vector3(7, 2.3, 6), dye)
			for i in 3:
				c.ring(crown + Vector3.UP * (i * 0.56 - 0.94), 3.2 - i * 0.74, 14, 0.09, Craft.BONE)
		"bee":
			c.part("hex", crown, Vector3(6.5, 0.4, 6.5), dye)
			_comb(at + Vector3.FORWARD * 2.2, Basis.IDENTITY, 0)
		"trapjaw":
			for side: int in [-1, 1]:
				c.span(crown + Vector3(side * w, 0, 0), crown + Vector3(0, 2.1, 0), 0.39, Craft.BONE)
			c.part("bell", crown, Vector3(1.1, 1.2, 1.1), dye)
		"carpenter":
			for j in 6:
				c.part("beam", crown + Vector3(0, j * 0.11, j * 0.63 - 1.5), Vector3(7.2, 0.25, 0.61), Craft.CUT.darkened((j % 2) * 0.16))
	c.part("beam", at + Vector3(0, 0.55, 0.37), Vector3(w * 1.8, 0.25, 0.06), dye)
	var sign := Label3D.new()
	sign.text = Plan.TOWNS[id].shop
	sign.font = preload("res://src/ui/look.gd").serif()
	sign.font_size = 42
	sign.pixel_size = 0.006
	sign.outline_size = 10
	sign.modulate = Craft.BONE
	sign.position = at + Vector3(0, 3.13, 0.64)
	sign.visibility_range_end = 22
	add_child(sign)
	c.part("beam", sign.position + Vector3.FORWARD * 0.09, Vector3(4, 0.63, 0.12), Craft.DARK)

func _comb(at: Vector3, b: Basis, index: int) -> void:
	var face := b * Basis(Vector3.RIGHT, PI / 2)
	for row in 6:
		for j in 5:
			var cell := at + b * Vector3((j - 2 + 0.5 * (row % 2)) * 0.93, 0.55 + row * 0.81, 0)
			c.part("hex", cell, Vector3(1.05, 0.86, 1.05), Craft.GOLD, face)
			c.part("hex", cell + b.z * 0.44, Vector3(0.79, 0.04, 0.79), Craft.CUT if (index + j + row) % 4 else Craft.DARK, face)
	Kit.block(self, Vector3(4.7, 5, 0.84), Transform3D(b, at + Vector3.UP * 2.5))
	c.part("beam", at + Vector3.UP * 5.12, Vector3(6, 0.5, 1.6), Craft.WOOD, b)

func _apiary(p: Vector3) -> void:
	for i in 9:
		var bee := Node3D.new()
		add_child(bee)
		flyers.append(bee)
		for j in 6:
			var section := SphereMesh.new()
			section.radial_segments = 10
			section.rings = 5
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Craft.BONE if j > 3 else (Craft.DARK if j % 2 == 0 else Craft.GOLD)
			section.material = mat
			var offset := Vector3(0, 0, 0.24 * j - 0.4)
			var size := Vector3(0.52, 0.52, 0.43)
			if j > 3:
				size = Vector3(0.89, 0.06, 0.36)
				offset = Vector3(-0.54 if j == 4 else 0.54, 0.25, 0)
			kit.place(bee, section, Transform3D(Basis.from_scale(size), offset), 52.0) # scale-ok: bee body and wings in cm
		bee.position = p + Vector3(i, 5, 0)

func _process(delta: float) -> void:
	if flyers.is_empty():
		return
	var eye := get_viewport().get_camera_3d()
	var p := Plan.square("bee")
	if not eye or eye.global_position.distance_squared_to(p) > 70 * 70:
		return
	clock += delta
	for i in flyers.size():
		var a := clock * (0.48 + 0.04 * i) + i * 2.4
		var r := 4.0 + i * 0.67
		flyers[i].position = p + Vector3(r * cos(a), 5.9 + 1.25 * sin(2.0 * a), r * sin(a))
		flyers[i].rotation.y = -a + PI
		for wing in [4, 5]:
			flyers[i].get_child(wing).rotation.z = sin(clock * 38 + i) * (0.62 if wing == 4 else -0.62)
