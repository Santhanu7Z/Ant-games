extends RefCounted
## The game built in steps behind the loading screen is the same game as built in one go, and
## no step holds the picture up for long.
const World = preload("res://src/world.gd")
const Loading = preload("res://src/ui/loading.gd")
const Report = preload("res://src/report.gd")
const Driver = preload("res://src/driver.gd")
const Settings = preload("res://src/ui/settings.gd")
const Breath = preload("res://src/breath.gd")

func run(t, tree: SceneTree) -> void:
	var at_once: Node = load("res://world.tscn").instantiate()
	tree.root.add_child(at_once)
	t.check(at_once.prepared, "without a loading screen the world is ready at once")
	var plain := _tally(at_once)
	at_once.free()
	Report.folder = ProjectSettings.globalize_path("user://")
	World.boot = "new"
	Loading.enter(tree, "res://world.tscn")
	var longest := 0
	var before := Time.get_ticks_msec()
	var begun := before
	while tree.root.has_node("Loading") and before - begun < 120000:
		await tree.process_frame
		longest = maxi(longest, Time.get_ticks_msec() - before)
		before = Time.get_ticks_msec()
	var world: Node = tree.current_scene
	t.check(world != null and world.prepared and not Breath.on and not tree.paused, "the loading screen hands over a running game")
	t.check(Breath._open == 0, "every part that started building finished")
	# Windows calls a program hung after five seconds.
	t.check(longest < 2500, "no step holds the picture for long (%d ms)" % longest)
	var written := FileAccess.get_file_as_string(Report.path())
	t.check(written.contains(": garden") and written.strip_edges().ends_with(Report.DONE), "the report says how far the start came")
	Report.start()
	t.check(not Report.ended_in(Report.REHEARSAL), "a start that worked is rehearsed again")
	Report.note(Report.REHEARSAL + " of the film")
	Report.start()
	t.check(Report.ended_in(Report.REHEARSAL), "a start that ended in the rehearsal is remembered")
	t.check(Report.failed(), "and the next one is careful")
	t.check(RenderingServer.render_loop_enabled, "drawing is on again after loading")
	t.check(Report.last() == "vulkan" or Report.last() == "d3d12", "the driver of a failed start is known")
	t.check(not Report.last_high(), "and that it was not on High")
	Report.note(Report.HIGH)
	t.check(Report.last_high(), "a start that failed on High is known")
	_drivers(t)
	DirAccess.remove_absolute(Report.path())
	Report.folder = ""
	var stepped := _tally(world)
	t.check(plain == stepped, "built in steps, the garden and course are the same (%s, %s)" % [plain, stepped])
	world.free()

func _drivers(t) -> void:
	for name in ["AMD Radeon (TM) Graphics", "AMD Radeon(TM) Vega 8 Graphics", "AMD Radeon 780M Graphics", "Intel(R) UHD Graphics 620", "Intel(R) Iris(R) Xe Graphics", "Intel(R) Arc(TM) Graphics"]:
		t.check(Settings.built_in(name), name + " shares the computer's memory")
	for name in ["AMD Radeon RX 6600", "NVIDIA GeForce RTX 4060 Laptop GPU", "Intel(R) Arc(TM) A770 Graphics", "Radeon RX 580 Series"]:
		t.check(not Settings.built_in(name), name + " has its own")
	var amd := "Advanced Micro Devices, Inc."
	t.check(Driver.choose("", "vulkan", "", true, amd, "1.3.217") == "d3d12", "an old driver of built-in AMD graphics gets DirectX")
	t.check(Driver.choose("", "vulkan", "", true, amd, "1.3.280") == "vulkan" and Driver.choose("", "vulkan", "", false, amd, "1.3.217") == "vulkan", "newer drivers and separate cards keep Vulkan")
	t.check(Driver.choose("", "vulkan", "vulkan", false, "NVIDIA", "1.3.280") == "d3d12", "a start that failed is tried the other way")
	t.check(Driver.choose("d3d12", "vulkan", "d3d12", true, amd, "1.3.217") == "vulkan", "and back, if that fails too")
	t.check(Driver.choose("d3d12 works", "vulkan", "d3d12", true, amd, "1.3.217") == "d3d12 works", "what has worked is kept")

## Kinds and numbers of everything that is drawn or stood on in the garden and on the course.
func _tally(world: Node) -> Dictionary:
	var out := {}
	for part: Node in [world.yard, world.race._track]:
		for kind in ["MeshInstance3D", "MultiMeshInstance3D", "CollisionShape3D", "Light3D"]:
			out[kind] = out.get(kind, 0) + part.find_children("*", kind, true, false).size()
		for many: MultiMeshInstance3D in part.find_children("*", "MultiMeshInstance3D", true, false):
			out["plants"] = out.get("plants", 0) + many.multimesh.instance_count
	return out
