extends RefCounted
## The old lawn ends at 380 cm. Leave gates at each end of the market roads.
const Craft = preload("res://src/environment/garden_craft.gd")
const Kit = preload("res://src/environment/kit.gd")
const Breath = preload("res://src/breath.gd")
var banks := {}
var c: Craft
var rng := RandomNumberGenerator.new()

func grow(builder: Craft) -> void:
	c = builder
	rng.seed = 817235
	# Trapezoidal earth bank with sloped shoulders and matching collision.
	var ridge := PrismMesh.new()
	ridge.size = Vector3(22, 2.4, 120)
	var bank := BoxMesh.new()
	bank.size = Vector3(3, 1.94, 119.8)
	for shape: PrimitiveMesh in [ridge, bank]:
		shape.material = c.kit.material("stone_plain")
		banks[shape] = shape.create_convex_shape()
	for row in 4:
		_radishes(-535 - row * 18)
		if Breath.due():
			await Breath.next(c.root)
	for x: float in [-540.0, -584.0]:
		_vine(x)
		if Breath.due():
			await Breath.next(c.root)
	_deck()
	for i in 54:
		var p := Vector3(rng.randf_range(535, 595), 0, rng.randf_range(138, 270))
		var r := rng.randf_range(1.5, 7.0)
		c.stone(p, Vector3(r, r * 1.3, r), Color("#867e72").lightened(rng.randf() * 0.25))
	var clover := c.kit.mesh(&"foliage", &"clover_mid_a")
	var bloom := c.kit.mesh(&"foliage", &"daisy_b")
	var low := c.kit.mesh(&"foliage", &"clover_low_b")
	for i in (28000 if c.kit.quality >= 2 else 14000):
		if Breath.due():
			await Breath.next(c.root)
		var x := rng.randf_range(-608, 608)
		var z := rng.randf_range(-365, 608)
		var u := absf(x)
		if maxf(u, z) < 382 or absf(u - 500) < 8 or absf(z - 535) < 8:
			continue
		if (z > 378 and u < 8) or (u < 505 and (absf(z) < 8 or absf(z + 165) < 8 or absf(z - 205) < 8)):
			continue
		if u > 474 and (absf(z + 165) < 72 or absf(z - 205) < 72):
			continue
		if u < 24 and absf(z - 535) < 24:
			continue
		var flower := z > 455 and u < 220 and rng.randf() < 0.68
		var mesh := bloom if flower else (low if i % 3 else clover)
		c.plants.add(mesh, Kit.at(x, z, rng.randf() * TAU), Color.WHITE)

func _radishes(x: float) -> void:
	for shape: PrimitiveMesh in banks:
		var pose := Transform3D(Basis.IDENTITY, Vector3(x, 0, 205))
		c.pieces.add(shape, pose, Color("#825331"))
		Kit.solid(c.root, banks[shape], pose)
	for j in 12:
		var p := Vector3(x, 1.55, 150 + j * 10)
		c.stone(p, Vector3(3.3, 3.2, 3.3), Color("#be3350"))
		c.canopy(p + Vector3.UP * 3.3, 5.8, 6, Color("#70922d"))
		c.span(p, p + Vector3.UP * 3.3, 0.3, Craft.LEAF)

func _vine(x: float) -> void:
	for j in 3:
		c.post(Vector3(x, 0, -225 + j * 60), 94, 4, Craft.WOOD)
	for h: int in [34, 63, 88]:
		c.span(Vector3(x, h, -225), Vector3(x, h, -105), 0.25, Craft.DARK)
		for i in 12:
			var p := Vector3(x, h, -220 + i * 10)
			c.canopy(p, 6, 5, Color("#567728"))
			if (i + h) % 3 != 0:
				continue
			c.span(p, p + Vector3.DOWN * 7, 0.22, Craft.LEAF)
			for layer in 5:
				var n := 6 - layer
				for k in n:
					var offset := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / n + layer) * (n * 0.32)
					c.part("fruit", p + offset + Vector3.DOWN * (3 + layer * 1.4), Vector3.ONE * 1.65, Color("#54395e").lightened(rng.randf() * 0.14))

func _deck() -> void:
	for z: int in [-226, -165, -104]:
		c.block(Vector3(566, 8, z), Vector3(76, 16, 5), Craft.DARK)
	for i in 6:
		var x := 535 + i * 12.4
		c.block(Vector3(x, 17.5, -165), Vector3(12, 3, 144), Craft.WOOD.lightened(i % 3 * 0.06))
		for z: int in [-226, -165, -104]:
			c.part("pole", Vector3(x, 19, z), Vector3(0.9, 0.14, 0.9), Craft.DARK)
			for j in 3:
				var p := Vector3(x + j - 1, 19.01, z)
				c.span(p, p + Vector3.BACK * (4 + j * 2), 0.06, Craft.DARK)
