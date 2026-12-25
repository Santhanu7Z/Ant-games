extends Node3D
## Low-level predator. It patrols and pursues, but never attacks inside the nest.
## Species: scorpion, spider, centipede.
@export var species: StringName = &"scorpion"
var target: Node3D
var origin: Vector3
var health: int = 3
var cooldown: float = 0.0
var time: float = 0.0
var shell_mat: StandardMaterial3D
var tip_mat: StandardMaterial3D
signal caught
signal slain(species: StringName)

func _ready() -> void:
	shell_mat = StandardMaterial3D.new()
	shell_mat.albedo_color = Color("#735343")
	shell_mat.roughness = 0.63
	tip_mat = StandardMaterial3D.new()
	tip_mat.albedo_color = Color("#46362b")
	_ellipsoid(Vector3(0,0.7,0),Vector3(0.8,0.45,1.3),shell_mat)
	_ellipsoid(Vector3(0,0.7,-1),Vector3(0.69,0.34,0.65),tip_mat)
	for side in [-1,1]:
		for j in range(4):
			var z = -0.9 + j * 0.51
			var a = Vector3(side*0.45,0.7,z)
			var b = Vector3(side*1.07,1.0,z-0.12)
			var c = Vector3(side*1.38,0.08,z-0.43)
			_link(a,b,0.10,shell_mat)
			_link(b,c,0.075,tip_mat)
		_link(Vector3(side*0.45,0.68,-1.0),Vector3(side*1.03,0.62,-1.9),0.18,shell_mat)
		_ellipsoid(Vector3(side*1.05,0.63,-2.0),Vector3(0.34,0.24,0.5),tip_mat)
		_link(Vector3(side*1.02,0.68,-2.1),Vector3(side*0.93,0.54,-2.72),0.12,shell_mat)
		_link(Vector3(side*1.2,0.68,-2.1),Vector3(side*1.36,0.54,-2.65),0.12,shell_mat)
		_ellipsoid(Vector3(side*0.21,0.94,-1.47),Vector3(0.09,0.08,0.09),tip_mat)
	var previous = Vector3(0,0.7,1.0)
	for i in range(1,7):
		var p = Vector3(0,0.7+i*0.3,1.0+sin(i*0.46)*1.2)
		_link(previous,p,0.24-i*0.016,shell_mat)
		previous = p
	_link(previous,previous + Vector3(0,-0.42,-0.46),0.11,tip_mat)

func _ellipsoid(pos: Vector3,radii: Vector3,mat: Material) -> void:
	var mesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	add_child(node)
	node.position = pos
	node.scale = radii

func _link(a: Vector3,b: Vector3,r: float,mat: Material) -> void:
	var mesh = CylinderMesh.new()
	mesh.top_radius = r*0.72
	mesh.bottom_radius = r
	mesh.height = a.distance_to(b)
	mesh.radial_segments = 10
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	add_child(node)
	node.position = (a+b)*0.5
	node.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func _physics_process(dt: float) -> void:
	if not is_instance_valid(target) or not visible:
		return
	time += dt
	cooldown = maxf(0,cooldown-dt)
	var desired = origin + Vector3(sin(time*0.3)*4.0,0,cos(time*0.3)*4.0)
	var chase = target.global_position.distance_to(global_position) < 10.0 and target.global_position.distance_to(origin) < 14.0
	if chase:
		desired = target.global_position
	var dir = desired-global_position
	dir.y = 0
	if dir.length() > 0.3:
		global_position += dir.normalized() * minf(dir.length(),dt*(3.8 if chase else 1.35))
		rotation.y = lerp_angle(rotation.y,atan2(-dir.x,-dir.z),minf(1,dt*5))
	if chase and global_position.distance_to(target.global_position) < 1.4 and cooldown <= 0:
		cooldown = 3.0
		caught.emit()

func strike() -> bool:
	if not is_instance_valid(target) or not visible or target.global_position.distance_to(global_position)>3.0:
		return false
	health -= 1
	if health <= 0:
		visible = false
		slain.emit(species)
	return true
