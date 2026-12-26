extends Node3D
## Golden-hour turntable for judging characters by eye (used with tools/shoot.sh, never in the game).
##   tools/shoot.sh node=res://src/characters/studio.gd set=roles:pip,moss set=turn:180 cam=0,1,3 look=0,.8,0
const AntModel = preload("res://src/ant_model.gd")

var roles := "pip"
var turn := 0.0
var spacing := 1.5
var action := ""
var mood := ""
var speed := 0.0
var steer := 0.0
var look := ""
var prop := true
var plain := false
var black := false
var bare := false ## no lights or floor, for use inside the yard
var ants: Array = []

func _ready() -> void:
	if not bare:
		_set_stage()
	_cast()

func _set_stage() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#2b3026") if not black else Color.WHITE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9a4c0")
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.18
	env.ssao_intensity = 2.5
	env.ssao_light_affect = 0.15
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 1.2
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	# Low warm key from the front quarter, strong rim from behind, as on the garden path.
	_sun(Vector3(-30, 142, 0), Color("#ffcf9c"), 1.25, true)
	_sun(Vector3(-24, -38, 0), Color("#ffbd80"), 1.3, false)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(60, 60)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#4a3a28") if not black else Color.WHITE
	mat.roughness = 1.0
	if black:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.material_override = mat
	add_child(ground)

func _cast() -> void:
	var list := roles.split(",")
	for i in list.size():
		var ant = AntModel.new()
		ant.role = list[i]
		add_child(ant)
		ant.position.x = (i - (list.size() - 1) * 0.5) * spacing
		ant.rotation_degrees.y = turn
		ant.set_locomotion(speed)
		ant.set_steer(steer)
		if action:
			ant.play_action(action)
		if mood:
			ant.set_expression(mood)
		if look:
			var p := look.split_floats(";")
			ant.look_at_point(Vector3(p[0], p[1], p[2]))
		if not prop:
			ant.set_prop_visible(false)
		if black:
			for mesh in ant.find_children("*", "MeshInstance3D", true, false):
				var ink := StandardMaterial3D.new()
				ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				ink.albedo_color = Color.BLACK
				mesh.material_override = ink
		ants.append(ant)

func _sun(angles: Vector3, tint: Color, energy: float, shadow: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = angles
	sun.light_color = tint
	sun.light_energy = energy
	sun.shadow_enabled = shadow
	sun.directional_shadow_max_distance = 12.0
	add_child(sun)
