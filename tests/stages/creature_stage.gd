extends Node3D
## Lit set for looking at creatures: low warm sun through leaves, damp earth, haze.
## tools/shoot.sh node=res://tests/stages/creature_stage.gd set=species:spider call=pose:strike,0.2 cam=... look=...
## With set=place:Vector3(x,0,z) it stands in the real yard instead; then use
## set=eye: and set=aim: (relative to the creature, -z ahead of it) and set=turn: degrees.
const CreatureModel = preload("res://src/combat/creature_model.gd")
const AntModel = preload("res://src/ant_model.gd")
@export var species: String = "scorpion"
@export var with_pip: bool = false
@export var sun_yaw: float = 128.0
@export var place: Vector3 = Vector3.INF
@export var turn: float = 0.0
@export var eye: Vector3 = Vector3(-3, 1.2, -5)
@export var aim: Vector3 = Vector3(0, 1, 0)
@export var lens: float = 44.0
var model

func _ready() -> void:
	var spot := Node3D.new()
	if place.is_finite():
		add_child(load("res://src/yard.gd").new())
		add_child(spot)
		spot.position = place
		spot.rotation_degrees.y = turn
		var camera := Camera3D.new()
		camera.fov = lens
		camera.near = 0.04
		spot.add_child(camera)
		camera.look_at_from_position(spot.to_global(eye), spot.to_global(aim))
		camera.make_current()
	else:
		_light()
		_ground()
		add_child(spot)
	model = CreatureModel.new()
	model.species = StringName(species)
	spot.add_child(model)
	if with_pip:
		var pip := AntModel.new()
		pip.role = "pip"
		spot.add_child(pip)
		pip.position = Vector3(1.3, 0, -4.6)
		pip.rotation.y = PI - 0.25

func pose(spec: String) -> void:
	model.pose(spec)

func _light() -> void:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#3f5f8c")
	sky_mat.sky_horizon_color = Color("#e9b98a")
	sky_mat.ground_horizon_color = Color("#8a6a4c")
	sky_mat.ground_bottom_color = Color("#2a2018")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 2.6
	env.ssil_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 1.2
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.035
	env.volumetric_fog_albedo = Color("#e8c9a0")
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 40.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-27, sun_yaw, 0)
	sun.light_color = Color("#ffc98a")
	sun.light_energy = 3.0
	sun.light_angular_distance = 0.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)
	# A cool bounce from the open side keeps the shaded shell readable.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, sun_yaw + 165.0, 0)
	fill.light_color = Color("#8fb0e0")
	fill.light_energy = 0.42
	add_child(fill)

func _ground() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(60, 60)
	mesh.subdivide_width = 300
	mesh.subdivide_depth = 300
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://tests/stages/earth.gdshader")
	node.material_override = mat
	add_child(node)
	# Out-of-focus stems behind, and a leaf canopy out of frame that dapples the light.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var leaf := SphereMesh.new()
	leaf.radius = 1.0
	leaf.height = 0.08
	var green := StandardMaterial3D.new()
	green.albedo_color = Color("#5f7f22")
	green.backlight_enabled = true
	green.backlight = Color("#7a9a20")
	green.roughness = 0.4
	for i in range(70):
		var a := rng.randf_range(0, TAU)
		var far := rng.randf_range(11.0, 26.0)
		var at := Vector3(cos(a) * far, 0, sin(a) * far)
		var high := rng.randf_range(2.0, 7.0)
		var stem := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.05
		tube.bottom_radius = 0.14
		tube.height = high
		stem.mesh = tube
		stem.material_override = green
		stem.position = at + Vector3.UP * high * 0.5
		stem.rotation = Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
		add_child(stem)
		for k in range(3):
			var blade := MeshInstance3D.new()
			blade.mesh = leaf
			blade.material_override = green
			add_child(blade)
			var b := a + k * TAU / 3.0
			blade.position = at + Vector3(cos(b) * 0.7, high, sin(b) * 0.7)
			blade.rotation = Vector3(rng.randf_range(-0.4, 0.4), b, rng.randf_range(-0.4, 0.4))
			blade.scale = Vector3(1.0, 1.0, 0.8) * rng.randf_range(0.7, 1.5)

