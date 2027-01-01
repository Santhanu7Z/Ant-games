extends RefCounted
## Contact sounds use existing floor contacts, never a second physics query.
const Layout = preload("res://src/environment/layout.gd")
const Ground = preload("res://src/environment/ground.gd")
const Audio = preload("res://src/audio/audio.gd")
# Course.Surface order. Soft mud splats, hard roots sound like the oak decks.
const ROAD := [&"step_dirt", &"mud", &"sand", &"step_moss", &"gravel",
	&"leaves", &"step_bark", &"step_stone", &"step_moss", &"roots"]
const TOOLS := [&"pickup", &"gum", &"burr", &"flint", &"pollen", &"honey", &"sap"]

static func ground(at: Vector3, floor_name: String = "") -> StringName:
	if floor_name.begins_with("Pad"):
		return &"step_moss"
	if floor_name.begins_with("Stair") or floor_name.begins_with("Decks") or floor_name.begins_with("Bark"):
		return &"step_bark"
	if floor_name.begins_with("Stone") or floor_name.begins_with("Brick"):
		return &"step_stone"
	match Ground.surface_at(at.x, at.z):
		&"water": return &"step_water"
		&"dirt":
			var p := Vector2(at.x, at.z)
			for i in range(Layout.NEUTRAL_FROM, Layout.TRAILS.size()):
				var path: Array = Layout.TRAILS[i]
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[0], path[1])) <= path[2]:
					return &"gravel"
			for soil: Vector4 in Layout.SOILS:
				if p.distance_to(Vector2(soil.x, soil.y)) < soil.z:
					match int(soil.w):
						2: return &"sand" # Loose sawdust
						3: return &"leaves"
			return &"step_dirt"
	return &"step_moss"

static func feet(body: CharacterBody3D, db: float, pitch: float) -> void:
	var floor_name := ""
	for i in body.get_slide_collision_count():
		var hit := body.get_slide_collision(i)
		if hit.get_normal().y > 0.6 and hit.get_collider() is Node:
			floor_name = "Pad" if hit.get_collider().is_in_group(&"spring_pad") else str(hit.get_collider().name)
			break
	Audio.sfx(ground(body.global_position, floor_name), body.global_position, db, pitch)
