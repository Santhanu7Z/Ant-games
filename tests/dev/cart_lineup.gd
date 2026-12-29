extends Node3D
## Vehicle contact sheet for tools/shoot.sh. Everything at true size.
## set=mode:one|carts|rear|rivals|finds   one: set=who:starter|onyx|ember|mint|vale
## set=mode:outlines  the five builds in black on white, side on
## who:honey is the first cart with honeycomb on its front wheel and the two behind
## finds: set=only:pencil,honey shows just those
## set=pip:true seats Pip.   finds: set=page:0|1
const Cart = preload("res://src/cart.gd")
const Build = preload("res://src/build_design.gd")
const Kit = preload("res://src/vehicles/part_kit.gd")
const Rivals = preload("res://src/vehicles/rival_builds.gd")
const Visual = preload("res://src/vehicles/cart_visual.gd")
var mode := "one"
var who := "starter"
var pip := false
var page := 0
var only := ""

func _ready() -> void:
	_stage()
	if mode == "finds":
		var ids: Array = Build.Catalogue.all().keys() + ["rubber_band"]
		ids = ids.filter(func(id): return not Build.Catalogue.part(id).has("mounts")).slice(page * 12, page * 12 + 12)
		if only != "":
			ids = Array(only.split(","))
		for i in range(ids.size()):
			var item := Visual.lying(ids[i])
			add_child(item)
			item.position = Vector3((i % 4 - 1.5) * 3.6, 0, (floori(i / 4.0) - 1) * 3.6)
	elif mode == "outlines":
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color = Color.BLACK
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in range(5):
			_cart(_design(["starter", "onyx", "ember", "mint", "vale"][i]), (i - 2) * 8.4, 1.15)
		for mesh in find_children("*", "MeshInstance3D", true, false):
			if mesh.get_parent() == self:
				mesh.visible = false
			else:
				mesh.material_override = ink
		for env in find_children("*", "WorldEnvironment", true, false):
			env.environment = Environment.new()
			env.environment.background_mode = Environment.BG_COLOR
			env.environment.background_color = Color.WHITE
	elif mode == "one":
		_cart(_design(who), 0.0, 0.0)
	elif mode == "rivals":
		for i in range(4):
			_cart(_design(["onyx", "ember", "mint", "vale"][i]), (i - 1.5) * 4.6, 0.0)
	else:
		for i in range(3):
			_cart({"chassis": Build.STOCK.chassis[i], "wheels": Build.STOCK.wheels[i], "propulsion": Build.STOCK.propulsion[i]}, (i - 1) * 4.6, PI if mode == "rear" else 0.0)

func _design(id: String) -> Dictionary:
	if id == "honey":
		var coated := Build.starter()
		for key in ["button", "button#2", "button#3"]:
			coated.parts.append({"id": "honey", "mount": key + "/coat", "slide": 0, "turn": 0})
		return coated
	return Build.starter() if id == "starter" else Rivals.design(id)

func _cart(value: Dictionary, x: float, yaw: float) -> void:
	var cart := Cart.new()
	cart.follow_enabled = false
	cart.design = value
	add_child(cart)
	cart.position.x = x
	cart.rotation.y = yaw
	cart.visual().run_drive(0.0, 0.0, 0.0, 1.0, 0.75)
	if pip:
		var ant = load("res://src/ant_model.gd").new()
		cart.rider_mount().add_child(ant)
		preload("res://src/vehicles/seating.gd").settle(cart, ant)

## Late sun through leaves on trodden earth, with a dark garden behind.
func _stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#6f7a52")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a59cae")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 3.0
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color("#8b8a5e")
	env.fog_density = 0.008
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 128, 0)
	sun.light_color = Color("#ffdcae")
	sun.light_energy = 2.9
	sun.light_angular_distance = 0.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 2.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 18.0
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18, -70, 0)
	rim.light_color = Color("#b9a4d8")
	rim.light_energy = 0.9
	add_child(rim)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bump := FastNoiseLite.new()
	bump.frequency = 0.55
	for z in range(-60, 60):
		for x in range(-60, 60):
			for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := (Vector2(x, z) + c) * 0.26
				st.set_uv(p / 2.6)
				st.set_smooth_group(0)
				st.add_vertex(Vector3(p.x, bump.get_noise_2d(p.x, p.y) * 0.09 * smoothstep(3.0, 6.0, p.length()), p.y))
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var ground := MeshInstance3D.new()
	ground.mesh = st.commit()
	var earth: StandardMaterial3D = Kit.material("earth").duplicate()
	earth.vertex_color_use_as_albedo = false
	ground.material_override = earth
	add_child(ground)
	if ResourceLoader.exists("res://assets/models/vehicles/litter_leaf.glb"):
		for i in range(7):   # shadow casters, out of view
			var leaf := Kit.part("litter_leaf")
			add_child(leaf)
			leaf.scale = Vector3.ONE * (3.0 + i % 3)
			leaf.position = Vector3(-3.2 + 0.7 * (i % 4), 2.7 + 0.35 * (i % 3), 2.2 - 0.9 * floori(i / 2.0)) + sun.global_basis.z * 1.5
			leaf.rotation = Vector3(0.5 * i, i * 1.3, 0.3)
