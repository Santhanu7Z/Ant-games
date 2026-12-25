extends CharacterBody3D

@export var speed: float = 4.0
var yaw: float = 0.0
var pitch: float = -0.25
var pivot: Node3D

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.003
		pitch = clampf(pitch - event.relative.y * 0.003, -1.1, 0.3)
		pivot.rotation = Vector3(pitch, yaw, 0)
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta):
	var axis = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var direction = Vector3(axis.x, 0, axis.y).rotated(Vector3.UP, yaw).normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= 12.0 * delta
	elif Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = 5.0
	move_and_slide()
