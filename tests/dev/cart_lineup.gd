extends Node3D
## Vehicle contact sheet for tools/shoot.sh.
## set=mode:carts|rear|pickups|one   one: set=design:'{"chassis":"Leaf",...}'
const Cart = preload("res://src/cart.gd")
const Build = preload("res://src/build_design.gd")
var mode := "carts"
var design: Dictionary = Build.defaults()

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#6f7f63")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8fb0cf")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssao_enabled = true
	env.glow_enabled = true
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-27, 128, 0)
	sun.light_color = Color("#ffd49a")
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 14.0
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	floor_mesh.mesh.size = Vector2(40, 40)
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color("#8a6644")
	earth.roughness = 1.0
	floor_mesh.material_override = earth
	add_child(floor_mesh)
	if mode == "pickups":
		var i := 0
		for slot in Build.SLOTS:
			for kind in Build.STOCK[slot]:
				var item := Cart.create_pickup(kind)
				add_child(item)
				item.position = Vector3((i % 3 - 1) * 1.6, 0, (floori(i / 3.0) - 1) * 1.6)
				i += 1
	elif mode == "one":
		_cart(design, 0.0, 0.0)
	else:
		for i in range(3):
			_cart({"chassis": Build.STOCK.chassis[i], "wheels": Build.STOCK.wheels[i], "propulsion": Build.STOCK.propulsion[i]}, (i - 1) * 2.7, PI if mode == "rear" else 0.0)

func _cart(value: Dictionary, x: float, yaw: float) -> void:
	var cart := Cart.new()
	cart.follow_enabled = false
	cart.design = value
	add_child(cart)
	cart.position.x = x
	cart.rotation.y = yaw
