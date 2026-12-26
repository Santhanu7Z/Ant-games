extends Node
## Small pictures of finds, photographed from the real models in a little
## studio of their own. Ask for one and it fills in a few frames later.
const Cart = preload("res://src/cart.gd")
const PIXELS := 192

var _made: Dictionary = {}
var _queue: Array[String] = []
var _studio: SubViewport
var _camera: Camera3D
var _subject: Node3D
var _wait: int = 0

func icon(id: String) -> Texture2D:
	if not _made.has(id):
		var blank := Image.create(PIXELS, PIXELS, true, Image.FORMAT_RGBA8)
		_made[id] = ImageTexture.create_from_image(blank)
		_queue.append(id)
	return _made[id]

func _build() -> void:
	_studio = SubViewport.new()
	_studio.size = Vector2i(PIXELS, PIXELS) * 2
	_studio.own_world_3d = true
	_studio.transparent_bg = true
	_studio.msaa_3d = Viewport.MSAA_4X
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_studio)
	_camera = Camera3D.new()
	_camera.fov = 24.0
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0, 0, 0, 0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("#ffe9cf")
	air.ambient_light_energy = 0.55
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_camera.environment = air
	_studio.add_child(_camera)
	for lamp in [[Vector3(-42, -38, 0), Color("#fff0d6"), 1.5], [Vector3(-18, 140, 0), Color("#ffc98a"), 0.8]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		_studio.add_child(light)

func _process(_delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _wait > 0:
		_wait -= 1
		if _wait == 0:
			_develop()
	elif not _queue.is_empty():
		_pose(_queue[0])

func _pose(id: String) -> void:
	if _studio == null:
		_build()
	_subject = Cart.create_pickup(id)
	_studio.add_child(_subject)
	var box := bounds(_subject)
	if box.size == Vector3.ZERO:
		# No model yet: leave the picture empty and move on.
		_queue.pop_front()
		_subject.queue_free()
		return
	var way := Vector3(0.62, 0.62, 0.9).normalized()
	_camera.position = box.get_center() + way * box.size.length() * 2.35
	_camera.look_at(box.get_center())
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	_wait = 3

func _develop() -> void:
	var id: String = _queue.pop_front()
	var image := _studio.get_texture().get_image()
	if image != null and not image.is_empty():
		image.convert(Image.FORMAT_RGBA8)
		var used := image.get_used_rect()
		if used.size.x > 4:
			var side := maxi(used.size.x, used.size.y) + 8
			var square := Image.create(side, side, false, Image.FORMAT_RGBA8)
			square.blit_rect(image, used, (Vector2i(side, side) - used.size) / 2)
			image = square
		image.resize(PIXELS, PIXELS, Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		_made[id].set_image(image)
	_subject.queue_free()

## Everything visible under a node, in that node's space.
static func bounds(root: Node3D) -> AABB:
	var box := AABB()
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var node: Node = mi
		while node != root:
			at = node.transform * at
			node = node.get_parent()
		var one: AABB = at * mi.get_aabb()
		box = one if box.size == Vector3.ZERO else box.merge(one)
	return box
