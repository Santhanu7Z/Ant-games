extends RefCounted
## The game built in steps behind the loading screen is the same game as built in one go, and
## no step holds the picture up for long.
const World = preload("res://src/world.gd")
const Loading = preload("res://src/ui/loading.gd")
const Report = preload("res://src/report.gd")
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
	DirAccess.remove_absolute(Report.path())
	Report.folder = ""
	var stepped := _tally(world)
	t.check(plain == stepped, "built in steps, the garden and course are the same (%s, %s)" % [plain, stepped])
	world.free()

## Kinds and numbers of everything that is drawn or stood on in the garden and on the course.
func _tally(world: Node) -> Dictionary:
	var out := {}
	for part: Node in [world.yard, world.race._track]:
		for kind in ["MeshInstance3D", "MultiMeshInstance3D", "CollisionShape3D", "Light3D"]:
			out[kind] = out.get(kind, 0) + part.find_children("*", kind, true, false).size()
		for many: MultiMeshInstance3D in part.find_children("*", "MultiMeshInstance3D", true, false):
			out["plants"] = out.get("plants", 0) + many.multimesh.instance_count
	return out
