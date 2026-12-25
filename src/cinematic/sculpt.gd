extends RefCounted
## Small modelling kit for one-off set pieces: smooth vertex-coloured shapes
## collected in a single mesh, finished with a shared painted surface.
var st := SurfaceTool.new()
static var _paint: Dictionary = {}

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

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
	for v in [[a, ca, uv[0]], [b, cb, uv[1]], [c, cc, uv[2]]]:
		st.set_color(v[1])
		st.set_uv(v[2])
		st.add_vertex(v[0])

## Skin a grid of rings; `middle` gives the inside point of each ring.
func skin(rings: Array, middle: Array, colours: Array, tags: Array = [], outward: float = 1.0) -> void:
	for r in range(rings.size() - 1):
		var n: int = rings[r].size()
		for i in range(n):
			var j := (i + 1) % n
			var a: Vector3 = rings[r][i]
			var b: Vector3 = rings[r][j]
			var c: Vector3 = rings[r + 1][i]
			var d: Vector3 = rings[r + 1][j]
			var out: Vector3 = ((a + b + c + d) * 0.25 - (middle[r] + middle[r + 1]) * 0.5) * outward
			var u0: Vector2 = tags[r] if not tags.is_empty() else Vector2.ZERO
			var u1: Vector2 = tags[r + 1] if not tags.is_empty() else Vector2.ZERO
			_tri(a, b, c, out, colours[r], colours[r], colours[r + 1], [u0, u0, u1])
			_tri(b, d, c, out, colours[r], colours[r + 1], colours[r + 1], [u0, u1, u1])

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
	for face in [1.0, -1.0]:
		var out: Vector3 = place.basis * Vector3(0, 0, face)
		var shade := colour if face > 0.0 else colour.darkened(0.15)
		for r in range(rows - 1):
			for c in range(4):
				var mid := shade.lightened(0.10) if c == 1 or c == 2 else shade
				_tri(grid[r][c] + out * 0.004, grid[r][c + 1] + out * 0.004, grid[r + 1][c] + out * 0.004, out, shade, mid, shade, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
				_tri(grid[r][c + 1] + out * 0.004, grid[r + 1][c + 1] + out * 0.004, grid[r + 1][c] + out * 0.004, out, mid, mid, shade, [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

func mesh() -> ArrayMesh:
	st.generate_normals()
	return st.commit()

func done(surface: StringName = &"matte") -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh()
	node.material_override = paint(surface)
	return node

static func paint(kind: StringName) -> StandardMaterial3D:
	if _paint.has(kind):
		return _paint[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = {&"matte": 0.88, &"wet": 0.32, &"cream": 0.5, &"leaf": 0.62}.get(kind, 0.88)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3.ONE * (0.35 if kind == &"cream" else 0.9)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.03
	noise.fractal_octaves = 4
	var grain := noise.get_seamless_image(128, 128)
	grain.convert(Image.FORMAT_RGB8)
	for y in range(128):
		for x in range(128):
			var g := 0.80 + 0.28 * grain.get_pixel(x, y).r
			grain.set_pixel(x, y, Color(minf(g, 1.0), minf(g, 1.0), minf(g, 1.0)))
	grain.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(grain)
	if kind == &"leaf":
		m.backlight_enabled = true
		m.backlight = Color(0.25, 0.3, 0.1)
	if kind == &"cream":
		m.rim_enabled = true
		m.rim = 0.35
	_paint[kind] = m
	return m
