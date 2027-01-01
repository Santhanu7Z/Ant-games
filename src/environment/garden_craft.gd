extends RefCounted
## A small collection of construction shapes batched by material and neighbourhood.
## Dimensions in cm. Never scale the collision nodes.
const Scatter = preload("res://src/environment/scatter.gd")
const Kit = preload("res://src/environment/kit.gd")
const WOOD := Color("#815036")
const CUT := Color("#d3a368")
const DARK := Color("#37251e")
const GOLD := Color("#ffbd49")
const LEAF := Color("#739333")
const BONE := Color("#f2ddac")
var root: Node3D
var kit: Kit
var pieces := Scatter.new(56.0, 115.0, true)
var plants := Scatter.new(42.0, 67.0, true)
var shapes := {}

func _init(parent: Node3D, library: Kit) -> void:
	root = parent
	kit = library
	for key in ["beam", "grain", "stone", "leaf", "fruit", "pole", "hex", "roof", "bell"]:
		var model: PrimitiveMesh
		if key in ["beam", "grain"]:
			model = BoxMesh.new()
		elif key in ["stone", "leaf", "fruit"]:
			var orb := SphereMesh.new()
			orb.radial_segments = 12
			orb.rings = 6
			model = orb
		else:
			var post := CylinderMesh.new()
			post.height = 1
			post.radial_segments = 6 if key == "hex" else 14
			post.rings = 1
			if key == "roof":
				post.top_radius = 0.065
			if key == "bell":
				post.top_radius = 0.37
			model = post
		var finish := "wood"
		if key in ["stone", "grain", "bell"]:
			finish = "stone_plain"
		elif key in ["leaf", "fruit", "hex"]:
			finish = "cream"
		model.material = kit.material(finish)
		shapes[key] = model

func part(key: String, p: Vector3, size: Vector3, color: Color, b := Basis.IDENTITY) -> void:
	var pose := Transform3D(b * Basis.from_scale(size), p) # scale-ok: unit primitive to cm
	pieces.add(shapes[key], pose, color)

func span(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var axis := (b - a).normalized()
	var across := axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	part("pole", (a + b) * 0.5, Vector3(width, a.distance_to(b), width), color, Basis(across, axis, across.cross(axis)))

func ring(p: Vector3, radius: float, sides: int, width: float, color: Color) -> void:
	for i in sides:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / sides)
		span(p + radius * a, p + radius * b, width, color)

func post(p: Vector3, height: float, width: float, color: Color) -> void:
	part("pole", p + Vector3.UP * height * 0.5, Vector3(width, height, width), color)
	Kit.pillar(root, p.x, p.z, width * 0.5, height).position.y += p.y

func block(p: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	part("beam", p, size, color, b)
	Kit.block(root, size, Transform3D(b, p))

func stone(p: Vector3, size: Vector3, color: Color) -> void:
	part("stone", p, size, color)
	Kit.pillar(root, p.x, p.z, minf(size.x, size.z) * 0.45, size.y * 0.8).position.y += p.y - size.y * 0.4

func canopy(p: Vector3, radius: float, count: int, dye: Color) -> void:
	for i in count:
		var b := Basis(Vector3.UP, i * TAU / count)
		var tip := p + b.z * radius - Vector3.UP * radius * 0.35
		part("leaf", p.lerp(tip, 0.5), Vector3(radius * 0.84, 0.18, radius * 1.18), dye.lightened(0.04 * (i % 3)), b * Basis(Vector3.RIGHT, 0.34))
		span(p + Vector3.UP * 0.09, tip + Vector3.UP * 0.09, 0.05, BONE)

func finish() -> void:
	pieces.flush(root)
	plants.flush(root)
