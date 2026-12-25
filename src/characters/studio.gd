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
var look := ""
var prop := true
var plain := false
var black := false
var ants: Array = []

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#5d6b45") if not black else Color.WHITE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fb8d0")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 0.25
	env.ssao_intensity = 2.0
	env.glow_enabled = true
	env.glow_intensity = 0.35
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_sun(Vector3(-28, -150 + 0, 0), Color("#ffc98a"), 3.2, true)
	_sun(Vector3(-35, 40, 0), Color("#ffdcb0"), 1.1, false)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(60, 60)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#7f6a45") if not black else Color.WHITE
	mat.roughness = 1.0
	if black:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.material_override = mat
	add_child(ground)
	var list := roles.split(",")
	for i in list.size():
		var ant = AntModel.new()
		ant.role = list[i]
		add_child(ant)
		ant.position.x = (i - (list.size() - 1) * 0.5) * spacing
		ant.rotation_degrees.y = turn
		ant.set_locomotion(speed)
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
