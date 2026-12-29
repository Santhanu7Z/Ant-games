extends SceneTree
## BEWARE: Godot counts a batch of copies (MultiMesh) once, so all plants are far under-counted here.
## The oak's 80 million leaf triangles showed as 0.07 M. For what a thing really costs, hide it and time a frame.
## What one frame of the yard costs: triangles and draw calls, split into picture and shadow,
## then by model. Counts do not depend on the graphics card.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --script tests/dev/profile_view.gd -- --ant-game-test --yard-quality=2 views=home,nest [course=1] [time=1] [top=14], add draws=1 to rank by draw calls, or mem=1 for memory alone
const Views = preload("res://tests/yard_views.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var opts := {}
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	root.size = Vector2i(1280, 720)
	var yard: Node = load("res://src/yard.gd").new()
	root.add_child(yard)
	if opts.has("course"):
		yard.add_child(load("res://src/vehicles/race_track.gd").new())
	# Triangles do not depend on the drawn resolution, so keep the frames cheap to make.
	await process_frame
	printerr("SETTINGS scale %s, lod %s" % [root.scaling_3d_scale, root.mesh_lod_threshold])
	var scale := root.scaling_3d_scale
	root.scaling_3d_scale = 0.25
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = 600.0
	root.add_child(cam)
	cam.make_current()
	# The pond's reflection is drawn once at the start, not every frame: leave it out of the count.
	await RenderingServer.frame_post_draw
	for probe in yard.find_children("*", "ReflectionProbe", true, false):
		if opts.has("mem"):
			for i in 3:
				await RenderingServer.frame_post_draw
			printerr("MEMORY video %d MB (textures %d, buffers %d), whole program at its peak %d MB" % [_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), _info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED), _resident()])
			quit()
			return
		probe.free()
	var groups := {}
	for node in yard.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = node.multimesh.mesh if node is MultiMeshInstance3D else (node.mesh if node is MeshInstance3D else null)
		var key := str(yard.get_path_to(node)).get_slice("/", 0) + ":" + (str(mesh.resource_name if mesh.resource_name != "" else mesh.resource_path.get_file()) if mesh else node.get_class())
		groups.get_or_add(key, []).append(node)
	for view in str(opts.get("views", "home,nest")).split(","):
		var v: Array = Views.VIEWS[view]
		cam.fov = v[2]
		cam.look_at_from_position(v[0], v[1])
		var base := await _count()
		printerr("VIEW %s: picture %.2f M tris %d draws | shadow %.2f M tris %d draws | all viewports %.2f M | video memory %d MB (textures %d, buffers %d)" % [view, base[0] / 1e6, base[1], base[2] / 1e6, base[3], base[4] / 1e6,
			_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED), _info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), _info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)])
		if opts.has("time"):
			# At the real resolution. Only for comparing two builds on the same machine.
			root.scaling_3d_scale = scale
			await RenderingServer.frame_post_draw
			var began := Time.get_ticks_msec()
			for i in 2:
				await RenderingServer.frame_post_draw
			printerr("TIME %s: %.1f s a frame, process memory %d MB" % [view, (Time.get_ticks_msec() - began) / 2000.0, _resident()])
			root.scaling_3d_scale = 0.25
		if not opts.has("top"):
			continue
		# Draw one model at a time: quick, and shadows are counted with their caster.
		var rows := []
		var shown := []
		for key in groups:
			for node in groups[key]:
				if node.visible:
					node.visible = false
					shown.append(node)
		var empty := await _count()
		for key in groups:
			var mine: Array = groups[key].filter(func(node): return node in shown)
			for node in mine:
				node.visible = true
			var now := await _count()
			for node in mine:
				node.visible = false
			rows.append([now[4] - empty[4], now[0] - empty[0], now[2] - empty[2], key, mine.size(), now[1] - empty[1], now[3] - empty[3]])
		for node in shown:
			node.visible = true
		rows.sort_custom(func(a, b): return a[0] > b[0] if not opts.has("draws") else a[5] + a[6] > b[5] + b[6])
		for row in rows.slice(0, int(opts.top)):
			printerr("   %-34s total %6.2f M  picture %6.2f  shadow %6.2f  nodes %d  draws %d + %d" % [row[3], row[0] / 1e6, row[1] / 1e6, row[2] / 1e6, row[4], row[5], row[6]])
	quit()

## Peak memory of the whole program (Linux).
func _resident() -> int:
	var status := FileAccess.open("/proc/self/status", FileAccess.READ)
	for i in 40:
		var line := status.get_line() if status else ""
		if line.begins_with("VmHWM"):
			return int(line.get_slice(":", 1)) >> 10
	return 0

func _info(what: RenderingServer.RenderingInfo) -> int:
	return RenderingServer.get_rendering_info(what) >> 20

func _count() -> Array:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var id := root.get_viewport_rid()
	var out := []
	for pass_type in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		out.append(RenderingServer.viewport_get_render_info(id, pass_type, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
		out.append(RenderingServer.viewport_get_render_info(id, pass_type, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	out.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	return out
