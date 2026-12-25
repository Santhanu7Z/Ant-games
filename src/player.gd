extends CharacterBody3D
## Third-person traversal. The character root is its foot position.
const AntModel = preload("res://src/ant_model.gd")

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal defeated

@export var speed: float = 3.6
@export var sprint_speed: float = 5.5
@export var jump_speed: float = 4.3
@export var acceleration: float = 14.0
@export var gravity: float = 13.0
@export var can_move: bool = true

var yaw: float = 0.0
var pitch: float = -0.16
var pivot: Node3D
var pitch_pivot: SpringArm3D
var camera: Camera3D
var visual
var cart_attached: bool = false
var max_health: float = 100.0
var health: float = 100.0
var max_stamina: float = 100.0
var stamina: float = 100.0
var level: int = 1
var abilities: Array[StringName] = []

func _ready() -> void:
	# A collision capsule uses the same foot origin as the visual model.
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.35
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	floor_snap_length = 0.25
	
	visual = AntModel.new()
	visual.role = "pip"
	add_child(visual)
	
	pivot = Node3D.new()
	pivot.name = "LookYaw"
	add_child(pivot)
	pivot.position.y = 1.17
	pivot.rotation.y = yaw
	pitch_pivot = SpringArm3D.new()
	pitch_pivot.name = "LookPitch"
	pivot.add_child(pitch_pivot)
	pitch_pivot.spring_length = 4.2
	pitch_pivot.margin = 0.12
	pitch_pivot.collision_mask = 1
	pitch_pivot.rotation.x = pitch
	pitch_pivot.add_excluded_object(get_rid())
	var cam_shape := SphereShape3D.new()
	cam_shape.radius = 0.13
	pitch_pivot.shape = cam_shape
	camera = Camera3D.new()
	camera.name = "FollowCamera"
	camera.fov = 68.0
	camera.near = 0.045
	camera.far = 400.0
	pitch_pivot.add_child(camera)
	camera.current = true
	if can_move and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if not can_move:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.0032
		pitch = clampf(pitch - event.relative.y * 0.0027, -0.95, 0.28)
		pivot.rotation.y = yaw
		pitch_pivot.rotation.x = pitch

func _physics_process(delta: float) -> void:
	var axis := Vector2.ZERO
	if can_move:
		axis = Vector2(
			float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		).limit_length(1.0)
	var direction := Vector3(axis.x, 0.0, axis.y).rotated(Vector3.UP, yaw)
	var max_speed := sprint_speed if Input.is_physical_key_pressed(KEY_SHIFT) and not cart_attached else speed
	if cart_attached:
		max_speed *= 0.82
	velocity.x = move_toward(velocity.x, direction.x * max_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * max_speed, acceleration * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif can_move and not cart_attached and Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = jump_speed
	else:
		velocity.y = 0.0
	move_and_slide()
	if direction.length_squared() > 0.001:
		var target_yaw := atan2(-direction.x, -direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, minf(delta * 12.0, 1.0))
	visual.set_locomotion(Vector2(velocity.x, velocity.z).length(), is_on_floor())

func attack() -> void:
	pass

func dodge() -> void:
	pass

func take_damage(amount: float, _from: Vector3 = Vector3.ZERO) -> void:
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		defeated.emit()

func reset_vitals() -> void:
	health = max_health
	stamina = max_stamina
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)
