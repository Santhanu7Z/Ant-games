extends RefCounted
## Small modelling kit for one-off set pieces: smooth vertex-coloured shapes
## collected in a single mesh. Call use() to change material as you go; materials
## come from the yard's own kit when it has one, so props belong to its world.
static var _paint: Dictionary = {}
static var kit = null
var st: SurfaceTool
var _parts: Dictionary = {}
var _filled: Dictionary = {}
var current: StringName

func _init(surface: StringName = &"bark") -> void:
	use(surface)

func use(surface: StringName) -> RefCounted:
	if not _parts.has(surface):
		_parts[surface] = SurfaceTool.new()
		_parts[surface].begin(Mesh.PRIMITIVE_TRIANGLES)
	st = _parts[surface]
	current = surface
	return self

func _tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, ca: Color, cb: Color, cc: Color, uv: Array) -> void:
	# Godot's front faces are clockwise, so flip whatever faces outward.
	if (b - a).cross(c - a).dot(out) > 0.0:
		var keep := b
		b = c
		c = keep
		var shade := cb
		cb = cc
		cc = shade
		uv = [uv[0], uv[2], uv[1]]
	if a.is_equal_approx(b) or b.is_equal_approx(c) or a.is_equal_approx(c):
		return
	_filled[current] = true
	for v in [[a, ca, uv[0]], [b, cb, uv[1]], [c, cc, uv[2]]]:
		st.set_color(v[1])
		st.set_uv(v[2])
		st.add_vertex(v[0])

## Skin a grid of rings; `middle` gives the inside point of each ring.
func skin(rings: Array, middle: Array, colours: Array, tags: Array = [], outward: float = 1.0) -> void:
	var run := 0.0
	for r in range(rings.size() - 1):
		var n: int = rings[r].size()
		var next: float = run + middle[r].distance_to(middle[r + 1]) * 0.7
		for i in range(n):
			var j := (i + 1) % n
			var a: Vector3 = rings[r][i]
			var b: Vector3 = rings[r][j]
			var c: Vector3 = rings[r + 1][i]
			var d: Vector3 = rings[r + 1][j]
			var out: Vector3 = ((a + b + c + d) * 0.25 - (middle[r] + middle[r + 1]) * 0.5) * outward
			var uv: Array = []
			if tags.is_empty():
				uv = [Vector2(float(i) / n, run), Vector2(float(i + 1) / n, run), Vector2(float(i) / n, next), Vector2(float(i + 1) / n, next)]
			else:
				uv = [tags[r], tags[r], tags[r + 1], tags[r + 1]]
			_tri(a, b, c, out, colours[r], colours[r], colours[r + 1], [uv[0], uv[1], uv[2]])
			_tri(b, d, c, out, colours[r], colours[r + 1], colours[r + 1], [uv[1], uv[3], uv[2]])
		run = next

func ball(centre: Vector3, radii: Vector3, colour: Color, sides: int = 12, stacks: int = 8, turn: Basis = Basis.IDENTITY, lumps: float = 0.0, tag: Vector2 = Vector2.ZERO) -> void:
	var rings: Array = []
	var middle: Array = []
	var colours: Array = []
	var tags: Array = []
	for r in range(stacks + 1):
		var a := PI * float(r) / stacks
		var ring: Array = []
		for i in range(sides):
			var b := TAU * float(i) / sides
			var n := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
			var swell := 1.0
			if lumps > 0.0:
				swell += lumps * (sin(n.x * 5.0 + centre.x * 3.0) * cos(n.z * 6.0 + centre.z) + 0.6 * sin(n.y * 8.0 + n.x * 7.0))
			ring.append(centre + turn * (n * radii * swell))
		rings.append(ring)
		middle.append(centre)
		colours.append(colour.lerp(colour.darkened(0.25), float(r) / stacks))
		tags.append(tag)
	skin(rings, middle, colours, tags)

func tube(points: Array, radii: Array, colour: Color, sides: int = 7, tags: Array = [], knots: float = 0.0) -> void:
	var rings: Array = []
	var colours: Array = []
	for r in range(points.size()):
		var ahead: Vector3 = points[mini(r + 1, points.size() - 1)] - points[maxi(r - 1, 0)]
		ahead = ahead.normalized()
		var side := ahead.cross(Vector3.UP if absf(ahead.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(ahead).normalized()
		var ring: Array = []
		for i in range(sides):
			var b := TAU * float(i) / sides
			var bump := 1.0 + knots * sin(b * 2.0 + r * 2.3) * cos(r * 1.7 + b)
			ring.append(points[r] + (side * cos(b) + up * sin(b)) * radii[r] * bump)
		rings.append(ring)
		colours.append(colour.lerp(colour.darkened(0.3), 0.5 + 0.5 * sin(r * 2.1)) if knots > 0.0 else colour)
	# Close both ends.
	var middle: Array = points.duplicate()
	var first: Array = []
	var last: Array = []
	for i in range(sides):
		first.append(points[0])
		last.append(points[-1])
	rings.push_front(first)
	rings.append(last)
	middle.push_front(points[1])
	middle.append(points[-2])
	colours.push_front(colours[0].lightened(0.15))
	colours.append(colours[-1].lightened(0.15))
	var marks: Array = tags.duplicate()
	if not marks.is_empty():
		marks.push_front(marks[0])
		marks.append(marks[-1])
	skin(rings, middle, colours, marks)

## Turn a profile of (radius, height) pairs around y.
func lathe(profile: Array, colour: Color, sides: int = 24, wobble: float = 0.0, outward: float = 1.0, shades: Array = []) -> void:
	var rings: Array = []
	var middle: Array = []
	var colours: Array = []
	for r in range(profile.size()):
		var ring: Array = []
		for i in range(sides):
			var b := TAU * float(i) / sides
			var w: float = 1.0 + wobble * (sin(b * 3.0 + r) * 0.6 + sin(b * 7.0 + r * 2.0) * 0.4)
			ring.append(Vector3(cos(b) * profile[r].x * w, profile[r].y, sin(b) * profile[r].x * w))
		rings.append(ring)
		middle.append(Vector3(0, profile[r].y, 0))
		colours.append(shades[r] if not shades.is_empty() else colour)
	# Flat or folded sections point up or down rather than out.
	for r in range(rings.size() - 1):
		var rise: float = profile[r + 1].y - profile[r].y
		var spread: float = profile[r + 1].x - profile[r].x
		for i in range(sides):
			var j := (i + 1) % sides
			var a: Vector3 = rings[r][i]
			var out := Vector3(a.x, 0, a.z).normalized() * rise - Vector3.UP * spread
			out *= outward
			_tri(a, rings[r][j], rings[r + 1][i], out, colours[r], colours[r], colours[r + 1], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
			_tri(rings[r][j], rings[r + 1][j], rings[r + 1][i], out, colours[r], colours[r + 1], colours[r + 1], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

## A curved leaf or petal in the xy plane, stem at the origin, tip up.
func leaf(length: float, width: float, curl: float, colour: Color, place: Transform3D = Transform3D.IDENTITY, blunt: float = 0.8) -> void:
	var rows := 9
	var grid: Array = []
	for r in range(rows):
		var v := float(r) / (rows - 1)
		var w := width * pow(sin(PI * pow(v, blunt)), 0.75) + 0.004
		var row: Array = []
		for c in range(5):
			var u := float(c) / 2.0 - 1.0
			row.append(place * Vector3(u * w, v * length, curl * v * v * length + absf(u) * w * 0.28 + sin(v * 9.0) * absf(u) * w * 0.05))
		grid.append(row)
	# Alpha is how much sun shines through; the leaf shader draws both sides.
	colour.a = 0.8
	var out: Vector3 = place.basis * Vector3(0, 0, 1)
	for r in range(rows - 1):
		for c in range(4):
			var at := func(row: int, col: int) -> Vector2: return Vector2(col / 4.0, 1.0 - float(row) / (rows - 1))
			_tri(grid[r][c], grid[r][c + 1], grid[r + 1][c], out, colour, colour, colour, [at.call(r, c), at.call(r, c + 1), at.call(r + 1, c)])
			_tri(grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c], out, colour, colour, colour, [at.call(r, c + 1), at.call(r + 1, c + 1), at.call(r + 1, c)])

## Three twisted plies along a path, with a few stray hairs.
func rope(points: Array, radius: float, colour: Color, twist: float = 0.0) -> void:
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i].distance_to(points[i - 1])
	var turns: float = twist if twist > 0.0 else length / (radius * 9.0)
	for ply in range(3):
		var path: Array = []
		var radii: Array = []
		var steps := clampi(int(turns * 7.0), points.size(), 90)
		for i in range(steps + 1):
			var u := float(i) / steps * (points.size() - 1)
			var k := mini(int(u), points.size() - 2)
			var here: Vector3 = points[k].lerp(points[k + 1], u - k)
			var ahead: Vector3 = (points[k + 1] - points[k]).normalized()
			var side := ahead.cross(Vector3.UP if absf(ahead.y) < 0.9 else Vector3.RIGHT).normalized()
			var up := side.cross(ahead)
			var a := TAU * (float(i) / steps * turns + ply / 3.0)
			path.append(here + (side * cos(a) + up * sin(a)) * radius * 0.52)
			radii.append(radius * 0.60)
		tube(path, radii, colour.darkened(0.09 * ply), 5)
	for i in range(int(length / 0.12)):
		var k := (i * 7) % (points.size() - 1)
		var base: Vector3 = points[k].lerp(points[k + 1], fposmod(i * 0.618, 1.0))
		var out := Vector3(sin(i * 2.4), cos(i * 3.7), sin(i * 5.1)).normalized()
		tube([base, base + out * radius * 1.5, base + out * radius * 2.2 + Vector3(0, -radius * 0.6, 0)], [radius * 0.09, radius * 0.07, radius * 0.03], colour.lightened(0.15), 3)

func mesh() -> ArrayMesh:
	var result := ArrayMesh.new()
	for surface in _filled:
		_parts[surface].generate_normals()
		_parts[surface].generate_tangents()
		_parts[surface].set_material(paint(surface))
		_parts[surface].commit(result)
	return result

## Mesh without materials, keeping UV tags for a custom shader.
func plain() -> ArrayMesh:
	st.generate_normals()
	return st.commit()

func done() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh()
	return node

static func paint(kind: StringName) -> Material:
	if _paint.has(kind):
		return _paint[kind]
	if kit != null:
		return kit.material(String(kind))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if kind == &"plant" else BaseMaterial3D.CULL_BACK
	m.roughness = 0.45 if kind == &"cream" else 0.85
	_paint[kind] = m
	return m
