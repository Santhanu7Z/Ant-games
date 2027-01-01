extends Node
const Audio = preload("res://src/audio/audio.gd")
## Use the actual assembled trolley, without starting a race or touching its lap state.
const Ant = preload("res://src/ant_model.gd")
const Glide = preload("res://src/glide.gd")
const Seating = preload("res://src/vehicles/seating.gd")
var world
var camera := Camera3D.new()
var rider: Node3D
var cart
var pip

func setup(owner_world) -> void:
	world = owner_world
	cart = world.trolley
	pip = world.pip
	pip.camera.add_to_group(&"yard_travel")
	camera.add_to_group(&"yard_travel")
	camera.near = 0.05
	camera.fov = 60.0
	add_child(camera)
	Glide.over(camera, [camera] as Array[Node3D])
	set_physics_process(false)

func mount() -> bool:
	if world.state != "explore" or not world.quest.built or not world.trolley_in_reach() or world.story.talking() or world.mishaps.down:
		return false
	world.state = "drive"
	cart.follow_enabled = false
	cart.driving = true
	Audio.sfx(&"hitch", cart.global_position)
	cart.target = pip
	cart._speed = 0.0
	pip.can_move = false
	pip.velocity = Vector3.ZERO
	pip.set_physics_process(false)
	pip.hide()
	pip.position = cart.position
	rider = Ant.new()
	rider.role = "pip"
	cart.rider_mount().add_child(rider)
	Seating.settle(cart, rider)
	world.hud.trolley.hide()
	world.hud.set_prompt("Get out of the cart")
	_follow()
	camera.make_current()
	set_physics_process(true)
	return true

func _physics_process(delta: float) -> void:
	var axis := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	cart.drive(delta, axis)
	Seating.steer(rider, cart._steer)
	pip.position = cart.position
	pip.yaw = cart.rotation.y
	world.guide.point()
	_follow()

func _follow() -> void:
	var focus: Vector3 = cart.global_position + Vector3.UP * 2.05
	var eye: Vector3 = focus + cart.global_basis.z * 6.25 + cart.global_basis.x * 1.45 + Vector3.UP * 2.55
	var ray := PhysicsRayQueryParameters3D.create(focus, eye, 1, [pip.get_rid()])
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		eye = hit.position.lerp(focus, 0.05)
	camera.look_at_from_position(eye, focus)

func _exit_point() -> Vector3:
	var space := camera.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = pip.BODY_RADIUS
	shape.height = pip.BODY_HEIGHT
	body.shape = shape
	body.exclude = [pip.get_rid()]
	for offset in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var at: Vector3 = cart.global_position + cart.global_basis * offset * (2.2 if offset.x else 3.2)
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 1.5, 1, body.exclude)
		var floor_hit := space.intersect_ray(ray)
		if floor_hit.is_empty() or floor_hit.normal.y < 0.7 or not world._allowed(floor_hit.position):
			continue
		body.transform.origin = floor_hit.position + Vector3.UP * (shape.height * 0.5 + 0.08)
		if space.intersect_shape(body, 1).is_empty():
			return floor_hit.position + Vector3.UP * 0.04
	return Vector3.INF

func dismount() -> bool:
	if world.state != "drive":
		return false
	var at := _exit_point()
	if not at.is_finite():
		world.hud.say("Pip", "I need a little more room to get out.")
		return false
	set_physics_process(false)
	cart.driving = false
	Audio.sfx(&"hitch", cart.global_position, -2.0, 0.75)
	cart._speed = 0.0
	cart._steer = 0.0
	cart.set_design(world.quest.design)
	cart.follow_enabled = world.quest.hitched
	if not world.quest.hitched:
		world.quest.parked = [cart.position.x, cart.position.z]
	world.state = "explore"
	pip.position = at
	world.last_legal_position = at
	pip.show()
	pip.set_physics_process(true)
	pip.can_move = true
	pip.camera.make_current()
	world._save()
	return true
