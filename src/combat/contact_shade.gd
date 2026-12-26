extends Node3D
## Soft dark contact where a beaten creature lies on the ground. The body rests in
## its own shade there, so the sun's shadow alone leaves it looking afloat.
## points: [bone, distance along the bone, width]. Set amount from 0 to 1.
var skeleton: Skeleton3D
var points: Array = []
var amount := 0.0:
	set(value):
		amount = value
		visible = value > 0.01
var _decals: Array[Decal] = []

func _ready() -> void:
	var fade := Gradient.new()
	fade.offsets = [0.0, 0.45, 1.0]
	fade.colors = [Color(0.03, 0.015, 0.01, 0.9), Color(0.03, 0.015, 0.01, 0.62), Color(0.03, 0.015, 0.01, 0.0)]
	var spot := GradientTexture2D.new()
	spot.gradient = fade
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	spot.width = 128
	spot.height = 128
	for point: Array in points:
		var decal := Decal.new()
		decal.texture_albedo = spot
		decal.size = Vector3(point[2], 0.36, point[2])  # shallow, so only the soil is darkened
		decal.upper_fade = 0.6
		decal.lower_fade = 0.6
		add_child(decal)
		_decals.append(decal)
	visible = false

func _process(_delta: float) -> void:
	if not visible:
		return
	var turn := Basis(Vector3.UP, global_rotation.y)
	for i in _decals.size():
		var bone := skeleton.find_bone(points[i][0])
		var pose := skeleton.global_transform * skeleton.get_bone_global_pose(bone)
		var at: Vector3 = pose.origin + pose.basis.y.normalized() * points[i][1]
		at.y = global_position.y
		_decals[i].global_transform = Transform3D(turn, at)
		_decals[i].modulate.a = amount
