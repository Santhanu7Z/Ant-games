extends Node3D
## The course as the ants built it: trodden earth, pebble and matchstick
## kerbs, a lashed twig arch, strung bunting, nectar drops and gum.
const Course = preload("res://src/vehicles/race_course.gd")
const Kit = preload("res://src/vehicles/part_kit.gd")
const Decor = preload("res://src/vehicles/track_decor.gd")
const EDGE := 4.9
const LANES := 26
const STEPS := 360
const TILE := 69.25 / 28.0
var _prizes: Dictionary = {}     # gate -> Node3D
var _away: Dictionary = {}       # gate -> seconds
var _decor: Decor
var _clock := 0.0

func _ready() -> void:
	_lay_earth()
	_decor = Decor.new()
	add_child(_decor)
	for gate in range(1, Course.GATES + 1):
		var gum := Course.gate_is_gum(gate)
		var prize := Kit.part("track_gum" if gum else "track_nectar")
		add_child(prize)
		prize.position = Course.point(Course.gate_distance(gate), Course.gate_lane(gate))
		prize.rotation.y = gate * 1.9
		_prizes[gate] = prize

## Mesh over the whole width, sinking under the yard's own ground at the edge.
func _lay_earth() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(STEPS + 1):
		var d := Course.LENGTH * i / STEPS
		for j in range(LANES + 1):
			var lane := lerpf(-EDGE, EDGE, float(j) / LANES)
			var over := smoothstep(4.15, EDGE, absf(lane))
			var p := Course.flat_point(d, lane)
			p.y = lerpf(Course.height(d, lane), -0.10, over * over) + 0.012 * sin(d * 5.3 + lane * 3.1) * sin(lane * 4.7 - d * 2.2)
			# Two ruts worn along the usual line, wandering a little.
			var line := -0.9 * Course.bend(d) + 0.35 * sin(d * 0.31)
			var rut := maxf(_hump(lane - line - 1.05, 0.42), _hump(lane - line + 1.05, 0.42))
			p.y -= rut * 0.035
			var on := Course.surface(d, clampf(lane, -3.4, 3.4))
			st.set_color(Color(1.0 if on == Course.Surface.MUD else 0.0, 1.0 if on == Course.Surface.DUST else 0.0, rut, smoothstep(2.9, 4.0, absf(lane))))
			st.set_uv(Vector2(lane / TILE, d / TILE))
			st.add_vertex(p)
	for i in range(STEPS):
		for j in range(LANES):
			var a := i * (LANES + 1) + j
			var b := a + LANES + 1
			for v in [a, a + 1, b + 1, a, b + 1, b]:
				st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	var road := MeshInstance3D.new()
	road.name = "Earth"
	road.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/vehicles/track.gdshader")
	for id in ["dirt", "dirt_n", "noise"]:
		m.set_shader_parameter(id, load("res://assets/textures/%s.png" % id))
	for id in ["earth", "earth_n"]:
		m.set_shader_parameter(id, load(Kit.DIR + id + ".png"))
	road.material_override = m
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road)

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
	for gate in _prizes:
		_prizes[gate].visible = true
		_prizes[gate].scale = Vector3.ONE
