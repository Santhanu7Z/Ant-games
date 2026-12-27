extends SceneTree
## How much of Pip's cloth is inside his body while he moves (the body is
## sampled, so read it as a comparison). Skins the real
## mesh on the CPU. Separate cape/scarf surfaces from the solid body: a fixed
## stitch at the scarf knot is not body geometry. godot --headless --fixed-fps 60 --path . --script tests/dev/cloth_probe.gd
const AntModel = preload("res://src/ant_model.gd")
const CELL := 0.03
const DEEP := 0.004          # cm inside before it counts

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var pip := AntModel.new()
	pip.role = "pip"
	root.add_child(pip)
	await process_frame
	var sk: Skeleton3D = pip.skeleton
	var chain_bones := {}
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.begins_with("cape") or n.begins_with("tail") or n.begins_with("scarf") or n.begins_with("back"):
			chain_bones[i] = n
	var cloth := []
	var body := []
	for mi: MeshInstance3D in pip.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or str(mi.name) not in ["Body", "Cape", "Scarf"]:
			continue
		var bind_bone := []
		for b in mi.skin.get_bind_count():
			var idx := mi.skin.get_bind_bone(b)
			bind_bone.append(idx if idx >= 0 else sk.find_bone(mi.skin.get_bind_name(b)))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / v.size()
			for i in v.size():
				var infl := []
				var hung := 0.0
				var core := 0.0
				for k in per:
					var weight := w[i * per + k]
					if weight <= 0.0:
						continue
					var bone: int = bind_bone[bones[i * per + k]]
					infl.append([bones[i * per + k], bone, weight])
					if chain_bones.has(bone):
						hung += weight
					var name := sk.get_bone_name(bone)
					if name in ["hips", "chest", "abdomen"] or name.begins_with("thigh") or name.begins_with("shin") or name.begins_with("leg"):
						core += weight
				if hung > 0.6 and i % 3 == 0:
					cloth.append([v[i], nrm[i], infl, mi.skin])
				elif core > 0.85 and i % 2 == 0 and mi.name == "Body":
					body.append([v[i], nrm[i], infl, mi.skin])
	print("bones: ", range(sk.get_bone_count()).map(func(i): return sk.get_bone_name(i)))
	print("cloth verts ", cloth.size(), " body verts ", body.size())
	var total_in := 0
	var posed := {}
	pip._life.modification_processed.connect(func():
		for i in sk.get_bone_count():
			posed[i] = sk.get_bone_global_pose(i))
	var by := {}
	var total := 0
	for run in [["idle", 0.0], ["walk", 1.1], ["run", 2.6], ["stop", 0.0], ["turn", 2.0]]:
		var inside := 0
		var seen := 0
		var worst := 0.0
		for f in 180:
			pip.set_locomotion(run[1])
			pip.position += -pip.global_transform.basis.z * run[1] / 60.0
			if run[0] == "turn":
				pip.rotate_y(3.0 / 60.0)
			await process_frame
			if f % 12 != 11:
				continue
			var mats := {}
			var skin: Skin = cloth[0][3]
			for b in skin.get_bind_count():
				var idx := skin.get_bind_bone(b)
				if idx < 0:
					idx = sk.find_bone(skin.get_bind_name(b))
				mats[b] = posed[idx] * skin.get_bind_pose(b)
			var grid := {}
			for p in body:
				var at := Vector3.ZERO
				var n := Vector3.ZERO
				for i in p[2]:
					at += (mats[i[0]] * p[0]) * i[2]
					n += (mats[i[0]].basis * p[1]) * i[2]
				var key := Vector3i((at / CELL).floor())
				if not grid.has(key):
					grid[key] = []
				var top: Array = p[2].duplicate()
				top.sort_custom(func(a, b): return a[2] > b[2])
				grid[key].append([at, n.normalized(), sk.get_bone_name(top[0][1])])
			for p in cloth:
				var at := Vector3.ZERO
				for i in p[2]:
					at += (mats[i[0]] * p[0]) * i[2]
				var key := Vector3i((at / CELL).floor())
				var best := CELL * CELL
				var depth := 0.0
				var hit := ""
				for dx in [-1, 0, 1]:
					for dy in [-1, 0, 1]:
						for dz in [-1, 0, 1]:
							for q in grid.get(key + Vector3i(dx, dy, dz), []):
								var d: float = at.distance_squared_to(q[0])
								if d < best:
									best = d
									depth = -(at - q[0]).dot(q[1])
									hit = q[2]
				seen += 1
				if depth > DEEP:
					var top: Array = p[2].duplicate()
					top.sort_custom(func(a, b): return a[2] > b[2])
					var who := sk.get_bone_name(top[0][1])
					who += ">" + hit
					by[who] = by.get(who, 0) + 1
					inside += 1
					worst = maxf(worst, depth)
		print("%-5s %.2f%% inside, deepest %.3f cm" % [run[0], 100.0 * inside / seen, worst])
		total_in += inside
		total += seen
	print(by)
	print("TOTAL %.2f%%" % (100.0 * total_in / total))
	quit()
