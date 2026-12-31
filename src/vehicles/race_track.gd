extends Node3D
## The course as the ants built it: trodden earth, pebble and matchstick
## kerbs, a lashed twig arch, strung bunting, nectar drops and gum.
const Course = preload("res://src/vehicles/race_course.gd")
const Kit = preload("res://src/vehicles/part_kit.gd")
const Decor = preload("res://src/vehicles/track_decor.gd")
const Breath = preload("res://src/breath.gd")
const EDGE := Course.EDGE
const LANES := 64
var _grid := PackedVector3Array()      # the points of the last piece, row by row; the mesh reorders its own
const CHUNK := 60.0        # cm of road in one mesh, so what is out of sight is not drawn
const ROW := 0.8           # cm between rows of vertices
const TILE := 2.5
var _prizes: Dictionary = {}     # gate -> Node3D
var _away: Dictionary = {}       # gate -> seconds
var _decor: Decor
var _clock := 0.0

func _ready() -> void:
	Breath.begin()
	await _lay_earth()
	_decor = Decor.new()
	add_child(_decor)
	Breath.end()

func start() -> void:
	if not _prizes.is_empty():
		return
	for gate in range(1, Course.GATES + 1):
		var gum := Course.gate_is_gum(gate)
		var prize := Kit.part("track_gum" if gum else "part_honey")
		add_child(prize)
		prize.position = Course.point(Course.gate_distance(gate), Course.gate_lane(gate))
		prize.rotation.y = gate * 1.9
		_prizes[gate] = prize

## Meshes over the whole width, on a bank down to the yard's own ground.
func _lay_earth() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/vehicles/track.gdshader")
	m.set_shader_parameter("stone_map", load(Kit.DIR + "paving.png"))
	m.set_shader_parameter("stone_n", load(Kit.DIR + "paving_n.png"))
	for id in ["dirt", "dirt_n", "noise", "moss"]:
		m.set_shader_parameter(id, load("res://assets/textures/%s.png" % id))
	m.set_shader_parameter("wood_map", load("res://assets/textures/wood.png"))
	for id in ["earth", "earth_n"]:
		m.set_shader_parameter(id, load(Kit.DIR + id + ".png"))
	var count := ceili(Course.LENGTH / CHUNK)
	for c in range(count):
		if Breath.due():      # not on other threads: tried, and the road came out with holes
			await Breath.next(self)
		var road := MeshInstance3D.new()
		road.name = "Earth%d" % c
		var mesh := ArrayMesh.new()
		var arrays := _chunk(Course.LENGTH * c / count, Course.LENGTH * (c + 1) / count)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		road.mesh = mesh
		road.material_override = m
		# At most two existing road chunks per jump. No additional surfaces.
		for k: Vector3 in Course.KICKS:
			if Course.LENGTH * c / count < k.x + 21 and Course.LENGTH * (c + 1) / count > k.x - 14:
				var painted := m.duplicate() as ShaderMaterial
				painted.set_shader_parameter("kick", k)
				road.material_override = painted
		road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(road)
		_solid(road, _grid)

## What supports Pip during free exploration: every second point of the same surface, a quarter of
## the triangles. Racing uses Course.height.
func _solid(road: Node3D, points: PackedVector3Array) -> void:
	var across := LANES + 3
	var rows := points.size() / across - 1
	var lanes: Array = [0]
	lanes.append_array(range(1, across - 1, 2))
	lanes.append(across - 1)
	# Each piece reaches a hair under the one before, so there is no line between them to fall through.
	for j in across:
		points[j] += (points[j] - points[j + across]) * 0.05
	var faces := PackedVector3Array()
	for i in range(0, rows, 2):
		var on := mini(i + 2, rows) * across
		for j in lanes.size() - 1:
			var a := points[i * across + lanes[j]]
			var b := points[on + lanes[j]]
			var c := points[on + lanes[j + 1]]
			faces.append_array([a, c, points[i * across + lanes[j + 1]], a, b, c])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.name = road.name + "_col"
	var holder := CollisionShape3D.new()
	holder.shape = shape
	body.add_child(holder)
	road.add_child(body)

func _chunk(from: float, to: float) -> Array:
	_grid.clear()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var rows := ceili((to - from) / ROW)
	# One extra strip each side carries the bank from the road's edge to the ground.
	var across := LANES + 3
	for i in range(rows + 1):
		var d := lerpf(from, to, float(i) / rows)
		for j in range(across):
			var outer := j == 0 or j == across - 1
			var lane := lerpf(-EDGE, EDGE, clampf(float(j - 1) / LANES, 0.0, 1.0))
			var inside := clampf(lane, -Course.HALF_WIDTH + 0.3, Course.HALF_WIDTH - 0.3)
			var h := Course.height(d, lane)
			var p: Vector3
			var tex_lane := lane
			if outer:
				var foot := signf(lane) * Course.bank_foot(d, signf(lane))
				tex_lane = foot
				p = Course.flat_point(d, foot)
				p.y = -0.1
			else:
				p = Course.flat_point(d, lane)
				p.y = h + 0.012 * sin(d * 5.3 + lane * 3.1) * sin(lane * 4.7 - d * 2.2)
			# Two ruts worn along the usual line, on the inside of each bend.
			var line := -4.0 * clampf(Course.curvature(d) * 40.0, -1.0, 1.0) + 0.6 * sin(d * 0.11)
			var rut := maxf(_hump(lane - line - 1.3, 0.7), _hump(lane - line + 1.3, 0.7))
			var on := Course.surface(d, inside)
			if on == Course.Surface.STONE or on == Course.Surface.PLANK:
				rut = 0.0
			if not outer:
				p.y += (0.055 * _hump(lane - line, 0.9) - rut * 0.07) if on != Course.Surface.STONE and on != Course.Surface.PLANK else 0.0
			var S := Course.Surface
			st.set_color(Color(float(on == S.MUD), float(on == S.DUST), rut, 1.0 if outer else smoothstep(Course.HALF_WIDTH - 1.0, Course.HALF_WIDTH + 0.4, absf(lane))))
			st.set_uv(Vector2(tex_lane / TILE, d / TILE))
			# Encode the two route markings above the ordinary stone range.
			var flag := float(on == S.STONE)
			if not outer and on == S.PLANK:
				if Course.fork(d) > 0.05:
					flag = 2.0
				elif Course.curl(d) * lane > 3.8:
					flag = 3.0
			st.set_uv2(Vector2(flag, float(on == S.PLANK)))
			st.set_custom(0, Color(float(on == S.GRAVEL), float(on == S.LEAVES), float(on == S.GRASS), float(on == S.ROOTS)))
			st.add_vertex(p)
			_grid.append(p)
	for i in range(rows):
		for j in range(across - 1):
			var a := i * across + j
			var b := a + across
			for v in [a, b + 1, a + 1, a, b, b + 1]:   # clockwise seen from above
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	return st.commit_to_arrays()

static func _hump(x: float, width: float) -> float:
	var t := clampf(1.0 - absf(x) / width, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func take(gate: int) -> void:
	if not Course.gate_is_gum(gate):
		_away[gate] = 0.0

func live(dt: float, sim) -> void:
	_clock += dt
	_decor.breathe(_clock)
	for gate in _prizes:
		var prize: Node3D = _prizes[gate]
		if Course.gate_is_gum(gate):
			continue
		var full: float = 1.0 - clampf(sim.refill[gate] / 4.0, 0.0, 1.0)
		var swell := smoothstep(0.55, 1.0, full)
		prize.visible = swell > 0.02
		var wobble := sin(_clock * 3.1 + gate * 2.0) * 0.035
		prize.scale = Vector3(swell * (1.0 - wobble), swell * (1.0 + wobble), swell * (1.0 - wobble))   # scale-ok: a drop swelling

func rest() -> void:
	for prize in _prizes.values():
		prize.hide()
		prize.queue_free()
	_prizes.clear()
	_away.clear()
