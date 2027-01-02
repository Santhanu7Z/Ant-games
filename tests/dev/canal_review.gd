extends SceneTree
## Forward+ environment contact sheets. Pass -- out=/absolute/dir only=0,1120,2292,3963,4963
## Distances are downstream cm. Teleport the race state, leaving its live camera and HUD intact.
const Landing = preload("res://src/canals/landing.tscn")
const Current = preload("res://src/canals/current.gd")

func _initialize() -> void:
	review.call_deferred()

func review() -> void:
	var folder := "user://canal-review"
	var distances := "0,1120,2292,3963,4963"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			folder = arg.trim_prefix("out=")
		if arg.begins_with("only="):
			distances = arg.trim_prefix("only=")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	var scene = Landing.instantiate()
	root.add_child(scene)
	scene.setup(2,{"hull":"iris_fold","bow":"rush_float","stern":"quill_foil"},.84,false,"ember")
	for mark in distances.split(",",false):
		var d := clampi(int(mark),0,6480)
		scene.lesson = d==Current.WEB
		scene.run = Current.new(2,scene.boat,.84,scene.lesson)
		scene.run.distance = d
		scene.run.rival = d+5
		scene.run.speed = 17 if d else 0
		scene.run.clock = d/17.
		scene.page = "web" if scene.lesson else ("race" if d else "dock")
		scene.river.sync(scene.run,scene.page,.02)
		await process_frame
		scene.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var path := folder.path_join("canal-%d.png"%d)
		if root.get_texture().get_image().save_png(path)!=OK:
			quit(1)
			return
		print(ProjectSettings.globalize_path(path))
	quit()
