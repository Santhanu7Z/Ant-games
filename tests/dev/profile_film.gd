extends SceneTree
## BEWARE: Godot counts a batch of copies (MultiMesh) once, so all plants are far under-counted here.
## The oak's 80 million leaf triangles showed as 0.07 M. For what a thing really costs, hide it and time a frame.
## What each shot of the opening costs: triangles and draw calls for picture and shadow, the
## processor's share of a frame, and how much of it is crowd. Counts do not depend on the card.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --path . --fixed-fps 20 --script tests/dev/profile_film.gd -- --ant-game-test --yard-quality=0 [shots=yard,storming] [at=0.5]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var opts := {"at": "0.5", "shots": ""}
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	root.size = Vector2i(1280, 720) # detail levels follow the window, not the drawn scale
	var world = load("res://world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	root.scaling_3d_scale = 0.25
	var scene := root.get_viewport_rid()
	await _show(3)
	printerr("PLAY  %s" % _line(scene, 0.0))
	world.state = "intro"
	world.pip.can_move = false
	world._set_hud_visible(false)
	var film = world.cinematic
	var before := Time.get_ticks_msec()
	film.begin()
	printerr("BEGIN %d ms" % (Time.get_ticks_msec() - before))
	var wanted: PackedStringArray = opts.shots.split(",", false)
	for i in film.shots.size():
		if not wanted.is_empty() and film.shots[i].id not in wanted:
			continue
		RenderingServer.render_loop_enabled = false
		film.seek(film.shot_start(i) + film.shots[i].len * float(opts.at))
		var began := Time.get_ticks_usec()
		for n in 10:
			await process_frame
		var cpu := (Time.get_ticks_usec() - began) / 10000.0
		RenderingServer.render_loop_enabled = true
		await _show(1)
		var many := 0
		var tris := 0
		var actors := 0
		for node in film.stages[i].find_children("*", "MultiMeshInstance3D", true, false):
			if node.is_visible_in_tree():
				many += node.multimesh.instance_count
				tris += node.multimesh.instance_count * _tris(node.multimesh.mesh)
		for one in film.stages[i].actors:
			actors += 1
		if opts.has("top"):
			await _rank(world, scene, int(opts.top))
		printerr("SHOT %-16s %s | crowd %d of %.2f M full | cast %d" % [film.shots[i].id, _line(scene, cpu), many, tris / 1e6, actors])
	quit()

## Hide one kind of model at a time and see what is saved.
func _rank(world: Node, view: RID, top: int) -> void:
	var groups := {}
	for node in world.find_children("*", "GeometryInstance3D", true, false):
		if not node.is_visible_in_tree():
			continue
		var mesh: Mesh = node.multimesh.mesh if node is MultiMeshInstance3D and node.multimesh else (node.mesh if node is MeshInstance3D else null)
		var key: String = node.get_class()
		if mesh:
			key = mesh.resource_name if mesh.resource_name != "" else mesh.resource_path.get_file()
			if key == "":
				key = "%s/%s" % [node.get_parent().name, node.name]
		var up := node.get_parent()
		while up and not "role" in up:
			up = up.get_parent()
		if up:
			key = "CAST " + str(up.role)
		groups.get_or_add(key, []).append(node)
	var all := _sum(view)
	var rows := []
	for key in groups:
		for node in groups[key]:
			node.visible = false
		await _show(1)
		var now := _sum(view)
		rows.append([all[0] - now[0], all[1] - now[1], key, groups[key].size()])
		for node in groups[key]:
			node.visible = true
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for row in rows.slice(0, top):
		printerr("   %-36s %6.2f M  %4d draws  %d nodes" % [row[2], row[0] / 1e6, row[1], row[3]])

func _sum(view: RID) -> Array:
	var out := [0, 0]
	for kind in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		out[0] += RenderingServer.viewport_get_render_info(view, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		out[1] += RenderingServer.viewport_get_render_info(view, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	return out

func _show(frames: int) -> void:
	for n in frames:
		await RenderingServer.frame_post_draw

func _tris(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		n += (arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] else arrays[Mesh.ARRAY_VERTEX].size()) / 3
	return n

func _line(view: RID, cpu: float) -> String:
	var get := func(kind, what): return RenderingServer.viewport_get_render_info(view, kind, what)
	var V := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE
	var S := RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW
	var P := RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME
	var D := RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME
	return "picture %5.2f M %4d draws | shadow %5.2f M %4d draws | cpu %5.1f ms" % [get.call(V, P) / 1e6, get.call(V, D), get.call(S, P) / 1e6, get.call(S, D), cpu]
