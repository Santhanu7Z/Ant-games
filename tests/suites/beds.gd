extends RefCounted
## Plants made only while they can be seen are the same plants, and stay within what a small
## graphics chip can hold.
const Beds = preload("res://src/environment/beds.gd")
const Yard = preload("res://src/yard.gd")
const Districts = preload("res://src/environment/district_plan.gd")
const Course = preload("res://src/vehicles/race_course.gd")
const MOST := 3600          # of the 4096 pieces of graphics memory such a chip allows
const GAP := [[-6.0, 10.0, 6.0]]

func run(t, tree: SceneTree) -> void:
	var was := Beds.whole
	Beds.whole = true
	var full: Node3D = _yard(tree)
	Beds.whole = false
	var lean: Node3D = _yard(tree)
	Beds.whole = was
	Beds.also.clear()          # the pond has had its look round
	var eye := Camera3D.new()
	tree.root.add_child(eye)
	eye.make_current()
	print("Unstreamed blocks ", _count(full))
	# High combines denser plantings into larger cells. Check coverage as well
	# as the unstreamed pressure, without requiring redundant GPU buffers.
	var pressure := _count(full) > 12000
	if full.quality == 2:
		pressure = _count(full) > 2 * 4096 and _seen(full, Vector3(0, 2, 8))[0] > 90000
	t.check(pressure and lean.find_children("Beds*", "", true, false).size() > 10, "the garden is far more than a small chip can hold at once")
	var places := [Vector3(0, 2, 8), Vector3(-93.6, 6.1, -134.7), Vector3(20, 60, 20)]
	for i in 4:
		places.append(Course.point(Course.LENGTH * i / 4.0) + Vector3.UP * 2.5)
	for id in Districts.TOWNS:
		places.append(Districts.square(id) + Vector3(0, 2, 5))
	for place: Vector3 in places:
		eye.position = place
		for i in 2:
			await tree.process_frame
		t.check(_count(lean) < MOST, "from %s it holds few enough blocks (%d)" % [place, _count(lean)])
		var a := _seen(full, place)
		var b := _seen(lean, place)
		t.check(a[0] == b[0] and a[1].distance_to(b[1]) < 1.0 + a[1].length() * 0.0001, "from %s the same plants are drawn (%s, %s)" % [place, a, b])
	eye.position = Vector3(0, 2, 8)
	await tree.process_frame
	var before: Array = _seen(lean, eye.position)
	Beds.openings = GAP
	await tree.process_frame
	t.check(_standing(lean, GAP[0]) == 0, "an opening for a shot is clear of plants")
	Beds.openings = []
	await tree.process_frame
	t.check(_seen(lean, eye.position) == before and _standing(lean, GAP[0]) > 0, "and grows back exactly")
	# Storm, hidden burrow and rescue. Retain exterior buffers across the raised set.
	var was_film := Beds.film
	Beds.film = true
	eye.position = Vector3(4, 3, -20)
	await tree.process_frame
	var held := _count(lean)
	lean.hide()
	eye.position = Vector3(4, 304, 2)
	await tree.process_frame
	t.check(_count(lean) == held, "hidden burrow keeps the last exterior batches")
	lean.show()
	eye.position = Vector3(3, 3, -24)
	await tree.process_frame
	t.check(_seen(full, eye.position)[0] == _seen(lean, eye.position)[0], "rescue restores every visible plant")
	Beds.film = was_film
	eye.free()
	full.free()
	lean.free()

func _yard(tree: SceneTree) -> Node3D:
	var yard: Node3D = Yard.new()
	yard.quality = 1
	tree.root.add_child(yard)
	return yard

func _count(yard: Node) -> int:
	# A plant and its shadow share one piece of memory.
	var held := {}
	for node: MultiMeshInstance3D in yard.find_children("*", "MultiMeshInstance3D", true, false):
		if not node.is_queued_for_deletion():
			held[node.multimesh] = true
	return held.size()

## How many plants the camera there is shown, and where they stand, summed. Without a screen
## the engine does not keep where they stand, and only the number counts.
func _seen(yard: Node, from: Vector3) -> Array:
	var many := 0
	var where := Vector3.ZERO
	for node: MultiMeshInstance3D in yard.find_children("*", "MultiMeshInstance3D", true, false):
		if not node.is_visible_in_tree() or node.is_queued_for_deletion():
			continue
		var d := (node.global_transform * node.multimesh.get_aabb()).get_center().distance_to(from)
		if (node.visibility_range_end > 0.0 and d > node.visibility_range_end) or d < node.visibility_range_begin:
			continue
		var shown := node.multimesh.visible_instance_count
		if shown < 0:
			shown = node.multimesh.instance_count
		many += shown
		for i in shown if _screen() else 0:
			where += node.global_transform * node.multimesh.get_instance_transform(i).origin
	return [many, where]

func _screen() -> bool:
	return DisplayServer.get_name() != "headless"

## Plants of the blocks held now that stand in a zone, from what is handed to the graphics card.
func _standing(yard: Node, zone: Array) -> int:
	var many := 0
	for beds in yard.find_children("Beds*", "", true, false):
		for i: int in beds._live:
			var data: PackedFloat32Array = beds._opened(i)
			for k in range(0, data.size(), Beds.STRIDE):
				if data[k + 7] > -40.0 and Vector2(beds._origin[i].x + data[k + 3] - zone[0], beds._origin[i].z + data[k + 11] - zone[1]).length() < zone[2]:
					many += 1
	return many
