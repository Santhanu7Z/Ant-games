extends RefCounted
## The yard and the race course read the same cached meshes, so whichever loads
## second must not redress what the first one placed.
const Yard = preload("res://src/yard.gd")
const Course = preload("res://src/vehicles/race_track.gd")
const Kit = preload("res://src/environment/kit.gd")
const MODELS = {
	"moss_mat_a": "moss", "mound_a": "moss",
	"clover_a": "foliage", "clover_giant_a": "foliage", "clover_far": "foliage",
}

func run(t, tree: SceneTree) -> void:
	var yard = Yard.new()
	yard.quality = 0
	tree.root.add_child(yard)
	await tree.process_frame
	var kit = Kit.new()
	var before := _materials(kit)
	var course = Course.new()
	tree.root.add_child(course)
	await tree.process_frame
	# A fresh kit is how the course reads the garden's models.
	_materials(Kit.new())
	var after := _materials(kit)
	t.check(before == after, "the race course leaves the garden's materials alone")
	for name in MODELS:
		var shaders := []
		for m in after[name]:
			shaders.append(m.shader.resource_path.get_file().get_basename() if m is ShaderMaterial else "none")
		t.check(MODELS[name] in shaders and not "prop" in shaders, "%s keeps its own shader beside the course, has %s" % [name, shaders])
	course.queue_free()
	yard.queue_free()
	await tree.process_frame

func _materials(kit) -> Dictionary:
	var found := {}
	for name in MODELS:
		var mesh: Mesh = kit.mesh(&"foliage", name)
		found[name] = range(mesh.get_surface_count()).map(func(i): return mesh.surface_get_material(i))
	return found
