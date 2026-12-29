extends RefCounted
## The surface a shot is played on when that is not the lawn: a bough, a mound, the race road.
## Answers the same questions as terrain.gd, so actors, props and crowds stand on it.
var AREA := Rect2()
## Crowds hang from this height; their texture holds what is above it.
var base := 0.0
var texture: ImageTexture
var _step := 0.5
var _wide := 0
var _deep := 0
var _heights := PackedFloat32Array()

## `sampler(x, z)` gives the height of each point.
static func survey(area: Rect2, sampler: Callable, step: float = 0.5, level: float = 0.0):
	var g = new()
	g.AREA = area
	g.base = level
	g._step = step
	g._wide = int(area.size.x / step) + 1
	g._deep = int(area.size.y / step) + 1
	g._heights.resize(g._wide * g._deep)
	for z in g._deep:
		for x in g._wide:
			g._heights[z * g._wide + x] = sampler.call(area.position.x + x * step, area.position.y + z * step)
	g._paint()
	return g

## What is modelled in `mesh`, standing at `at`, on top of the ground below it.
static func heap(below, area: Rect2, mesh: Mesh, at: Transform3D):
	var g = survey(area, below.height, 0.2)
	var faces := mesh.get_faces()
	for f in range(0, faces.size(), 3):
		var a := at * faces[f]
		var b := at * faces[f + 1]
		var c := at * faces[f + 2]
		var span := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
		if absf(span) < 0.00001:
			continue
		var low := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
		var high := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
		for z in range(maxi(0, ceili((low.y - area.position.y) / g._step)), mini(g._deep - 1, floori((high.y - area.position.y) / g._step)) + 1):
			for x in range(maxi(0, ceili((low.x - area.position.x) / g._step)), mini(g._wide - 1, floori((high.x - area.position.x) / g._step)) + 1):
				var px: float = area.position.x + x * g._step
				var pz: float = area.position.y + z * g._step
				var u := ((px - a.x) * (c.z - a.z) - (c.x - a.x) * (pz - a.z)) / span
				var v := ((b.x - a.x) * (pz - a.z) - (px - a.x) * (b.z - a.z)) / span
				if u >= -0.001 and v >= -0.001 and u + v <= 1.001:
					var i: int = z * g._wide + x
					g._heights[i] = maxf(g._heights[i], a.y + (b.y - a.y) * u + (c.y - a.y) * v)
	g._paint()
	return g

func _paint() -> void:
	var above := _heights.duplicate()
	for i in above.size():
		above[i] -= base
	texture = ImageTexture.create_from_image(Image.create_from_data(_wide, _deep, false, Image.FORMAT_RF, above.to_byte_array()))

func height(x: float, z: float) -> float:
	var at := (Vector2(x, z) - AREA.position) / _step
	at = at.clamp(Vector2.ZERO, Vector2(_wide - 1.001, _deep - 1.001))
	var i := int(at.y) * _wide + int(at.x)
	var u := at - at.floor()
	return lerpf(lerpf(_heights[i], _heights[i + 1], u.x), lerpf(_heights[i + _wide], _heights[i + _wide + 1], u.x), u.y)
