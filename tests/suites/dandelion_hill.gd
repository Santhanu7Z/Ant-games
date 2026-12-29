extends RefCounted
## Keep each seed head legible in the fixed S4 view from VISUAL_CALIBRATION.md.
const Kit = preload("res://src/environment/kit.gd")
const Layout = preload("res://src/environment/layout.gd")
const CAMERA := Vector3(8.6, 1.2, 14.6)
const TARGET := Vector3(18, 5.4, 6.5)
# foliage.py dandelion(34, 6.4, True) curves towards +X and +Z.
const HEAD := Vector3(0.512, 6.4, 0.32)
const RADIUS := 1.12

func run(t, _tree) -> void:
	var kit := Kit.new()
	kit.bake_terrain()
	var view := Basis.looking_at(TARGET - CAMERA).inverse()
	var half_height := tan(deg_to_rad(30.0))
	var heads: Array[Vector3] = []
	var clear := true
	for f in Layout.SPECIMENS:
		if f[0] != "dandelion_puff" or f.size() < 5:
			continue
		var pose := Kit.at(f[1], f[2], f[4], f[3], kit.height(f[1], f[2]))
		var p := view * (pose * HEAD - CAMERA)
		var radius: float = RADIUS * f[3]
		if p.z >= -radius:
			clear = false
			continue
		var centre := Vector2(p.x, p.y) / -p.z
		var extent := radius / -p.z
		clear = clear and absf(centre.y) + extent < half_height
		clear = clear and absf(centre.x) + extent < half_height * 1.6
		for other in heads:
			if centre.distance_to(Vector2(other.x, other.y)) <= extent + other.z:
				clear = false
		heads.append(Vector3(centre.x, centre.y, extent))
	t.check(heads.size() == 6 and clear, "S4 frames six distinct dandelion heads at rest")
