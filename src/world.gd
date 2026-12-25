extends Node3D

const Player = preload("res://src/player.gd")
var pip: CharacterBody3D
var inventory: Dictionary = {}
var pickups: Array[Node3D] = []
var hud: Label
var held: bool = false

func mesh_at(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color) -> MeshInstance3D:
	var obj = MeshInstance3D.new()
	obj.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	obj.material_override = mat
	parent.add_child(obj)
	obj.position = pos
	return obj

func box_at(parent: Node3D, size: Vector3, pos: Vector3, color: Color):
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh_at(parent, mesh, pos, color)

func _ready():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.58, 0.73, 0.83)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.65)
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1, 0.88, 0.68)
	sun.shadow_enabled = true
	add_child(sun)
	var ground = StaticBody3D.new()
	add_child(ground)
	box_at(ground, Vector3(240, 1, 240), Vector3(0,-0.5,0), Color(0.32,0.39,0.15))
	var floor_shape = CollisionShape3D.new()
	floor_shape.shape = BoxShape3D.new()
	floor_shape.shape.size = Vector3(240,1,240)
	floor_shape.position.y = -0.5
	ground.add_child(floor_shape)
	pip = Player.new()
	add_child(pip)
	pip.position = Vector3(0,1,0)
	var collider = CollisionShape3D.new()
	collider.shape = CapsuleShape3D.new()
	collider.shape.radius = 0.3
	collider.shape.height = 1.2
	pip.add_child(collider)
	for p in [Vector3(0,0.4,0),Vector3(0,0,0),Vector3(0,-0.25,0.35)]:
		var sphere = SphereMesh.new()
		sphere.radius = 0.29
		sphere.height = 0.58
		mesh_at(pip,sphere,p,Color(0.17,0.11,0.08))
	box_at(pip,Vector3(0.55,0.12,0.5),Vector3(0,0.18,0),Color(0.95,0.65,0.12))
	box_at(pip,Vector3(0.07,1.5,0.07),Vector3(0.48,0.1,0),Color(0.45,0.25,0.12))
	pip.pivot = Node3D.new()
	pip.add_child(pip.pivot)
	pip.pivot.position.y = 0.7
	var camera = Camera3D.new()
	pip.pivot.add_child(camera)
	camera.position = Vector3(0,0.5,4.5)
	camera.current = true
	var rng = RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(900):
		var pos = Vector3(rng.randf_range(-115,115),0,rng.randf_range(-115,115))
		if pos.length() < 8: continue
		var height = rng.randf_range(2,9)
		var blade = box_at(self,Vector3(0.18,height,0.45),pos+Vector3.UP*height/2,Color(0.25,0.48,0.13))
		blade.rotation.z = rng.randf_range(-0.25,0.25)
	for i in range(3):
		var item = box_at(self,Vector3(0.7,0.3,0.7),Vector3(3+i*3,0.2,-4-i*3),Color(0.9,0.65,0.22))
		item.set_meta("part", ["Twig","Button","Thread"][i])
		pickups.append(item)
	var layer = CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	layer.add_child(hud)
	hud.position = Vector2(20,20)
	hud.text = "Ant Games | Find three scrap parts | WASD / Mouse / Space / E"

func _process(_delta):
	var pressed = Input.is_physical_key_pressed(KEY_E)
	if pressed and not held:
		for item in pickups.duplicate():
			if pip.position.distance_to(item.position) < 2.0:
				var part = item.get_meta("part")
				inventory[part] = true
				pickups.erase(item)
				item.queue_free()
				break
		hud.text = "Ant Games | Scrap collected: %d / 3" % inventory.size()
		if inventory.size() == 3:
			hud.text += " | Scavenging complete"
	held = pressed
