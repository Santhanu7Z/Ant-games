extends Node3D
## The garden beyond the old clearing. Grasses and flowers grow in drifts, each with its own
## height and colour, with mossy, leaf-strewn gaps between; turf climbs the banks of the course.
const Layout = preload("res://src/environment/layout.gd")
const Scatter = preload("res://src/environment/scatter.gd")
const Course = Layout.Course
const Breath = preload("res://src/breath.gd")
const INNER := Rect2(-116, -110, 232, 226)
const AREA := Rect2(-372, -366, 744, 738)
const CHUNK := 26.0
## How far whole tufts are drawn before the simpler ones stand in.
const DETAIL := 62.0
const TURF := 11.0          # the kerb stones stand at 10.8
var kit
var density: float = 1.0
var instances: int = 0
var rng := RandomNumberGenerator.new()
var drifts := FastNoiseLite.new()
var cover := FastNoiseLite.new()
# Reject the final transform, after all random choices, to preserve nearby drifts.
class MeadowScatter extends Scatter:
	func add(shape: Mesh, at: Transform3D, tint: Color = Color.WHITE) -> void:
		# Keep the new oak forecourt clear without changing the scatter sequence.
		var point := Vector2(at.origin.x, at.origin.z)
		if point.distance_squared_to(Vector2(-210, -204)) < 22.0 * 22.0:
			return
		if Layout.find_distance(point) > 0.0:
			super.add(shape, at, tint)

var near := MeadowScatter.new(CHUNK, DETAIL, true)
var far := MeadowScatter.new(CHUNK, 0.0, false)
var tiny := MeadowScatter.new(CHUNK, 48.0, true)
var blooms := MeadowScatter.new(CHUNK, 150.0, true)

func _ready() -> void:
	Breath.begin()
	name = "Meadow"
	rng.seed = 90210
	drifts.seed = 71
	drifts.frequency = 0.017
	drifts.fractal_octaves = 2
	cover.seed = 72
	cover.frequency = 0.045
	cover.fractal_octaves = 3
	far.begin = DETAIL
	near.detail = 2.0
	tiny.detail = 2.0
	blooms.detail = 4.0
	# Dense High drifts otherwise create hundreds of small buffers at each film cut.
	# Keep both detail levels on the same grid, including the visibility crossover.
	if kit.quality == 2:
		near.chunk = 52.0
		far.chunk = near.chunk
		blooms.chunk = 64.0
		tiny.chunk = 40.0
	else:
		tiny.shadow = false
		near.reach = 44.0
		far.begin = near.reach
		blooms.reach = 110.0
	await _drifts()
	await _banks()
	for part in [near, far, tiny, blooms]:
		instances += part.flush(self)
		if Breath.due():
			await Breath.next(self)
	Breath.end()

func _m(name: String) -> Mesh:
	return kit.mesh(&"foliage" if name.begins_with("clover") or name.begins_with("daisy") or name.begins_with("dandelion") or name.begins_with("broad") or name.begins_with("violet") or name.begins_with("shrooms") or name.begins_with("fern") or name.begins_with("moss") or name.begins_with("mound") else &"meadow", name)

func _stand(p: Vector2, y: float, size: float, squash: float = 0.15, tilt: float = 0.08) -> Transform3D:
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-tilt, tilt))
	return Transform3D(b * Basis.from_scale(Vector3(size, size * rng.randf_range(1.0 - squash, 1.0 + squash), size)), Vector3(p.x, y, p.y))  # scale-ok: plants and stones vary

## Drier and yellower on one side of a drift, cool on the other.
func _hue(p: Vector2) -> Color:
	var warm := clampf(drifts.get_noise_2d(p.x * 2.1 + 90.0, p.y * 2.1) * 1.6 + 0.45, 0.0, 1.0) + rng.randf_range(-0.12, 0.12)
	var v := rng.randf_range(0.84, 1.08)
	return Color(v * lerpf(0.82, 1.18, warm), v * lerpf(0.98, 1.0, warm), v * lerpf(1.08, 0.72, warm))

func _tuft(names: Array, simple: String, p: Vector2, y: float, size: float) -> void:
	var at := _stand(p, y, size)
	var hue := _hue(p)
	near.add(_m(names[rng.randi() % names.size()]), at, hue)
	far.add(_m(simple), at, hue)

func _drifts() -> void:
	for i in int(52000 * density):
		if Breath.due():
			await Breath.next(self)
		var p := Vector2(rng.randf_range(AREA.position.x, AREA.end.x), rng.randf_range(AREA.position.y, AREA.end.y))
		if INNER.has_point(p) or p.distance_to(Vector2(Layout.TREE.x, Layout.TREE.y)) < Layout.TREE.z * rng.randf_range(0.72, 1.15):
			continue
		var clear := Layout.course_distance(p) - Layout.COURSE_CLEAR
		if clear < 0.0:
			continue
		var kind := drifts.get_noise_2d(p.x, p.y)
		var thick := cover.get_noise_2d(p.x, p.y)
		# Low along the road and round each gap, tall in the heart of a drift.
		var rise := smoothstep(-0.10, 0.30, thick) * lerpf(0.45, 1.0, smoothstep(0.0, 6.5, clear))
		if thick < -0.10:
			_gap(p, thick)
			continue
		var y: float = kit.height(p.x, p.y)
		if kind > 0.16:
			# Clover drift, in flower at its heart.
			var at := _stand(p, y, rng.randf_range(0.75, 1.25) * lerpf(0.7, 1.15, rise))
			near.add(_m(["clover_mid_a", "clover_mid_b", "clover_a"][rng.randi() % 3]), at, _hue(p))
			far.add(_m("clover_far"), at, _hue(p))
			if rng.randf() < 0.10 + 0.22 * rise:
				blooms.add(_m("bloom_red" if drifts.get_noise_2d(p.x + 700.0, p.y) > 0.12 else "bloom_white"), _stand(p, y, rng.randf_range(0.85, 1.2)))
		elif kind > -0.06:
			_tuft(["turf_a", "turf_b", "turf_b", "tall_b"], "meadow_far", p, y, rng.randf_range(0.8, 1.2) * lerpf(0.75, 1.2, rise))
			var r := rng.randf()
			if r < 0.05:
				blooms.add(_m("buttercup"), _stand(p, y, rng.randf_range(0.8, 1.2)))
			elif r < 0.085:
				blooms.add(_m("speedwell"), _stand(p, y, rng.randf_range(0.9, 1.25)))
			elif r < 0.105:
				blooms.add(_m(["daisy_a", "daisy_b", "daisy_b"][rng.randi() % 3]), _stand(p, y, rng.randf_range(0.8, 1.1)))
		else:
			_tuft(["tall_a", "tall_b", "tall_c", "tall_a"], "tall_far", p, y, rng.randf_range(0.75, 1.15) * lerpf(0.55, 1.1, rise))
			var r := rng.randf()
			if r < 0.13 * rise:
				blooms.add(_m("brush" if kind < -0.22 else "plume"), _stand(p, y, rng.randf_range(0.8, 1.15)), _hue(p))
			elif r < 0.15:
				blooms.add(_m("dandelion_puff" if rng.randf() < 0.6 else "dandelion"), _stand(p, y, rng.randf_range(0.9, 1.3)))

## Open floor between drifts: moss, a few low leaves, the odd fallen leaf, twig or mushroom.
func _gap(p: Vector2, thick: float) -> void:
	var r := rng.randf()
	var y: float = kit.height(p.x, p.y)
	if r < 0.30:
		tiny.add(_m(["clover_low_a", "clover_low_b", "moss_b", "moss_a"][rng.randi() % 4]), _stand(p, y, rng.randf_range(0.9, 1.6)), _hue(p))
	elif r < 0.42:
		near.add(_m("turf_a"), _stand(p, y, rng.randf_range(0.5, 0.8)), _hue(p))
	elif r < 0.445:
		near.add(_m(["mound_a", "mound_b", "mound_c"][rng.randi() % 3]), _stand(p, y - 0.1, rng.randf_range(0.8, 1.5)))
	elif r < 0.465:
		blooms.add(_m(["broad_a", "broad_b", "violet", "fern"][rng.randi() % 4]), _stand(p, y, rng.randf_range(0.8, 1.2)))
	elif r < 0.474 and thick < -0.2:
		blooms.add(_m(["shrooms_a", "shrooms_b"][rng.randi() % 2]), _stand(p, y, rng.randf_range(0.8, 1.2)))
	elif r < 0.52:
		blooms.add(kit.mesh(&"rocks", ["leaf_dry_a", "leaf_dry_b", "twig_a", "twig_b", "stone_a", "stone_c"][rng.randi() % 6]), _stand(p, y + 0.03, rng.randf_range(0.8, 1.3)))
	elif r < 0.60:
		tiny.add(kit.mesh(&"rocks", ["plates_a", "plates_b", "crumbs_a", "grit_b"][rng.randi() % 4]), _stand(p, y, rng.randf_range(0.9, 1.4), 0.1, 0.0))

## What grows on the banks and the strip beside them, by stretch. The road itself stays bare.
func _banks() -> void:
	var count := int(30000 * density)
	for i in count:
		if Breath.due():
			await Breath.next(self)
		var d := Course.LENGTH * (i + rng.randf()) / count
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var foot := Course.bank_foot(d, side)
		var lane := lerpf(TURF, Layout.COURSE_CLEAR + 1.5, rng.randf())
		var at := Course.flat_point(d, side * lane)
		var p := Vector2(at.x, at.z)
		# Another leg of the course, or the inside of a bend, may be nearer than this one.
		if Layout.course_distance(p) < lane - 0.8 or not AREA.has_point(p):
			continue
		var y := Course.bank_height(d, side * lane) - 0.03
		var thick := cover.get_noise_2d(p.x, p.y)
		var out := smoothstep(TURF, foot + 2.0, lane)
		match Course.stretch(d):
			Course.Surface.DUST:
				_sand(p, y, thick, out)
			Course.Surface.GRAVEL:
				_stony(p, y, thick, out)
			Course.Surface.LEAVES, Course.Surface.PLANK:
				_wooded(p, y, thick, out)
			Course.Surface.MUD:
				_marsh(p, y, thick, out)
			_:
				_turf(p, y, thick, out)

func _turf(p: Vector2, y: float, thick: float, out: float) -> void:
	if thick < -0.22 and rng.randf() < 0.7:
		tiny.add(_m(["moss_a", "moss_b", "clover_low_b"][rng.randi() % 3]), _stand(p, y, rng.randf_range(0.8, 1.4)), _hue(p))
		return
	var size := rng.randf_range(0.65, 1.1) * lerpf(0.42, 1.15, out)
	if thick > 0.12 and rng.randf() < 0.7:
		var at := _stand(p, y, size * 1.1)
		near.add(_m("clover_mid_a" if out > 0.4 else "clover_low_a"), at, _hue(p))
		if out > 0.4:
			far.add(_m("clover_far"), at, _hue(p))
	else:
		_tuft(["turf_a", "turf_b"], "meadow_far", p, y, size)
	if rng.randf() < 0.035 * (0.4 + out):
		blooms.add(_m(["bloom_white", "bloom_white", "daisy_b", "speedwell", "buttercup"][rng.randi() % 5]), _stand(p, y, rng.randf_range(0.65, 1.0)))

## Marram: stiff tussocks standing apart on blown sand.
func _sand(p: Vector2, y: float, thick: float, out: float) -> void:
	if thick > 0.02 and rng.randf() < 0.55 * out + 0.10:
		_tuft(["tall_b", "tall_c", "turf_b"], "tall_far", p, y, rng.randf_range(0.55, 1.0) * lerpf(0.55, 1.0, out))
		if rng.randf() < 0.12 * out:
			blooms.add(_m("brush"), _stand(p, y, rng.randf_range(0.7, 1.0)), Color(1.2, 1.05, 0.8))
	elif rng.randf() < 0.06:
		blooms.add(kit.mesh(&"rocks", ["stone_a", "stone_b", "stone_d", "twig_a", "husk"][rng.randi() % 5]), _stand(p, y, rng.randf_range(0.6, 1.2)))
	elif rng.randf() < 0.16:
		tiny.add(kit.mesh(&"rocks", ["grit_a", "grit_b", "grit_c"][rng.randi() % 3]), _stand(p, y, rng.randf_range(0.8, 1.3), 0.1, 0.0))

func _stony(p: Vector2, y: float, thick: float, out: float) -> void:
	var r := rng.randf()
	if thick > -0.05 and r < 0.55:
		_tuft(["turf_a", "turf_b", "tall_b"], "meadow_far", p, y, rng.randf_range(0.6, 1.0) * lerpf(0.5, 1.1, out))
	elif r < 0.66:
		blooms.add(kit.mesh(&"rocks", ["stone_a", "stone_b", "stone_c", "stone_d"][rng.randi() % 4]), _stand(p, y - 0.05, rng.randf_range(0.7, 1.7)))
	elif r < 0.86:
		tiny.add(kit.mesh(&"rocks", ["grit_a", "grit_b", "grit_c", "crumbs_b"][rng.randi() % 4]), _stand(p, y, rng.randf_range(0.8, 1.4), 0.1, 0.0))
	elif r < 0.875:
		blooms.add(_m("speedwell"), _stand(p, y, rng.randf_range(0.7, 1.1)))

func _wooded(p: Vector2, y: float, thick: float, out: float) -> void:
	var r := rng.randf()
	if r < 0.10:
		blooms.add(kit.mesh(&"rocks", ["leaf_dry_a", "leaf_dry_b", "leaf_dry_a", "twig_a", "twig_b", "acorn"][rng.randi() % 6]), _stand(p, y + 0.04, rng.randf_range(0.8, 1.3), 0.1, 0.25))
	elif r < 0.13:
		blooms.add(_m(["fern", "shrooms_a", "shrooms_b", "broad_a"][rng.randi() % 4]), _stand(p, y, rng.randf_range(0.7, 1.1)))
	elif r < 0.40:
		tiny.add(_m(["moss_a", "moss_b", "clover_low_a"][rng.randi() % 3]), _stand(p, y, rng.randf_range(0.8, 1.5)), _hue(p))
	elif thick > -0.02:
		_tuft(["turf_a", "turf_b", "tall_b"], "meadow_far", p, y, rng.randf_range(0.6, 1.0) * lerpf(0.45, 1.1, out))

func _marsh(p: Vector2, y: float, thick: float, out: float) -> void:
	var r := rng.randf()
	if r < 0.035:
		blooms.add(_m(["broad_a", "broad_b", "buttercup"][rng.randi() % 3]), _stand(p, y, rng.randf_range(0.8, 1.2)))
	elif thick > -0.08:
		_tuft(["tall_a", "turf_b", "tall_b"], "tall_far", p, y, rng.randf_range(0.6, 1.0) * lerpf(0.4, 1.0, out))
	elif r < 0.5:
		tiny.add(_m(["moss_a", "moss_b"][rng.randi() % 2]), _stand(p, y, rng.randf_range(0.9, 1.5)), _hue(p))
