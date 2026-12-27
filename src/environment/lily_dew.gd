extends RefCounted
## Collect the lenses on all seven pads into one near-field draw.
const SIDES := 16
const ROWS := 6
var _count := 0
var _surface := SurfaceTool.new()

func _init() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func sprinkle(pad: Transform3D, seed_index: int) -> void:
	# The gap in foliage.py:lily is along +X. Keep the flower's centre clear.
	var angle := 2.3 + 0.49 * sin(seed_index * 5.7)
	var distance := 0.88 + 0.07 * cos(seed_index * 2.8)
	var radius := 0.079 + 0.018 * sin(seed_index * 4.3)
	_bead(pad, angle, distance, radius)
	_bead(pad, angle + 0.18, distance - 0.11, radius * 0.46)
	if seed_index % 3 != 1:
		_bead(pad, 4.1 + 0.15 * seed_index, 1.04, 0.045)

func _bead(pad: Transform3D, angle: float, distance: float, radius: float) -> void:
	# Anchor each rounded cap just inside the curved blade rather than on the water plane.
	var v := distance / 1.5
	var curl := (0.027 + 0.019 * sin(5 * angle) + 0.011 * cos(13 * angle)) * pow(v, 6)
	var skin := -0.016 + 0.013 * v + curl
	var centre := Vector3(cos(angle) * distance, skin + 0.18 * radius, -sin(angle) * distance)
	var start := _count
	_count += 1 + ROWS * SIDES
	for row in range(ROWS + 1):
		var theta := row * 1.92 / ROWS
		for side in SIDES:
			if row == 0 and side > 0:
				break
			var a := side * TAU / SIDES
			var n := Vector3(cos(a) * sin(theta), cos(theta), sin(a) * sin(theta))
			_surface.set_normal((pad.basis * n).normalized())
			_surface.add_vertex(pad * (centre + n * radius))
			if row == 0:
				continue
			var i := start + 1 + (row - 1) * SIDES + side
			var j := start + 1 + (row - 1) * SIDES + (side + 1) % SIDES
			_surface.add_index(start if row == 1 else i - SIDES)
			_surface.add_index(i)
			_surface.add_index(j)
			if row > 1:
				_surface.add_index(i - SIDES)
				_surface.add_index(j)
				_surface.add_index(j - SIDES)

func finish() -> ArrayMesh:
	return _surface.commit()
