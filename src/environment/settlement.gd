extends Node3D
## The leafcutter settlement: nest, workshop, huts, lanterns, bunting and salvage,
## plus the clover canopy over the first steps and the branches that dapple the light.
const Layout = preload("res://src/environment/layout.gd")
const Atmosphere = preload("res://src/environment/atmosphere.gd")
## model, x, z, yaw, scale
const PIECES = [
	["nest", -11.6, -3.4, -0.08, 1.0],
	["workshop", 8.0, -5.0, 0.0, 1.0],
	["hut_a", 14.0, 16.5, -1.25, 1.0],
	["hut_b", -19.0, 18.0, 1.2, 1.0],
	["rack", 11.0, 18.5, 1.45, 1.0],
	["goods", -16.0, 20.0, 0.9, 1.0],
	["seat", -16.0, 16.0, 1.5, 1.0],
	["lamp", -7.0, -0.6, 1.12, 1.0],
	["lamp", 11.7, -2.6, 2.7, 1.05],
	["lamp", 4.1, -11.6, 2.9, 0.95],
	["lamp", -4.2, -11.4, 0.2, 0.9],
	["lamp", -13.0, 18.0, -0.2, 1.0],
	["fence", -12.0, 21.0, 1.35, 1.0],
	["fence", 8.7, 16.5, 1.68, 1.0],
	["fence", -12.0, 16.5, 1.5, 1.0],
	["fence", 16.0, 18.5, 0.25, 0.9],
]
## Bunting spans: ends in world space.
const LINES = [
	[Vector3(-10.95, 3.74, -1.94), Vector3(4.85, 3.60, -3.05)],
]
## Canopy clover: model, x, z, yaw, scale
const CANOPY = [
	["clover_rim_a", -8.05, 7.24, 1.06, 0.89], ["clover_giant_c", -8.15, 8.15, -0.35, 0.80], ["clover_giant_b", -8.85, 7.25, -0.2, 0.95],
	["clover_rim_a", 7.9, 7.6, 3.86, 1.04], ["clover_rim", 8.7, 6.3, 2.8, 0.85], ["clover_giant_c", 8.9, 7.3, 2.9, 0.9],
	["clover_rim_c", -16.4, 0.6, 0.9, 0.95], ["clover_rim_c", -6.25, -7.35, 1.35, 0.75], ["clover_giant_b", 5.6, -11.5, 2.6, 0.75],
]
## Off-screen branches: where their leaf shadow lands (x, z), height, yaw, scale.
const GOBOS = [
	[8.68, -3.32, 6.3, 0.97, 0.49],
	[2.8, 0.2, 7.2, 1.3, 0.68], [-3.0, 3.8, 7.0, 1.75, 0.86],
	[-5.4, -7.6, 9.0, 0.5, 0.9], [-3.6, 5.0, 8.0, 2.4, 0.7], [-10.9, 0.0, 8.0, 0.8, 0.75], [5.8, 5.6, 9.5, 2.2, 0.8], [-8.0, -1.0, 9.0, 1.4, 0.9], [7.5, -10.0, 10.0, 0.2, 1.0],
	[-2.6, -15.0, 10.0, 2.7, 1.0], [-14.0, -14.0, 9.0, 1.0, 1.0], [15.0, -8.0, 10.0, 1.9, 1.0], [-1.0, -20.5, 10.0, 0.4, 1.1],
	[27.0, -13.0, 10.0, 0.9, 1.1], [1.0, 12.5, 9.0, 1.2, 1.0],
]
## Detail of the shadows; the pieces themselves keep far more.
const CASTER := 2.0
var kit
var sails: MeshInstance3D

func _process(delta: float) -> void:
	sails.rotate_object_local(Vector3.BACK, delta * 0.36)

func _windmill() -> void:
	# The thread spool stands on the verge, outside both crossing paths.
	var base: Transform3D = kit.at(-4.55, -9.3, 0.38, 1.0, kit.height(-4.55, -9.3))
	kit.place(self, kit.mesh(&"commons", &"tower"), base, 90.0)
	kit.pillar(self, -4.55, -9.3, 0.59, 1.56)
	kit.pillar(self, -4.55, -9.3, 0.14, 5.2)
	sails = kit.place(self, kit.mesh(&"commons", &"sails"), base.translated_local(Vector3(0, 4.8, 0.6)), 90.0)


func _ready() -> void:
	name = "Settlement"
	_windmill()
	for p in PIECES:
		var piece: MeshInstance3D = kit.place(self, kit.mesh(&"settlement", p[0]), kit.at(p[1], p[2], p[3], p[4], kit.height(p[1], p[2])), 140.0)
		if p[0] == "nest":
			kit.place(self, kit.mesh(&"commons", &"lintel"), piece.transform, 140.0)
		if p[0] in ["workshop", "nest"]:
			# Keep the thimble dimples and mushroom gills visible on approach.
			piece.lod_bias = 2.0
			kit.cast_simply(piece, CASTER)
		if p[0] == "workshop" and kit.quality == 2:
			_workshop_contacts(piece)
		if p[0] in ["fence", "lamp", "rack"]:
			piece.create_trimesh_collision()
			piece.get_child(0).add_to_group(StringName("settlement_" + str(p[0])))
		if p[0] == "lamp" and kit.quality > 0:
			var b := Basis(Vector3.UP, p[3])
			_light(Vector3(p[1], 0, p[2]) + b * Vector3(0.68, 1.5, 0.05) * p[4], Color("#ff9d3c"), 1.3, 4.0)
	for l in LINES:
		var along: Vector3 = l[1] - l[0]
		# Keep gravity down even for spans strung from right to left.
		var x := along.normalized()
		var z := x.cross(Vector3.UP).normalized()
		var b := Basis(x, z.cross(x), z)
		kit.place(self, kit.mesh(&"commons", &"garland"), Transform3D(b * Basis.from_scale(Vector3(along.length() / 15.8, 1, 1)), (l[0] + l[1]) * 0.5), 90.0)  # scale-ok: thread stretched to its span
	var clover_shapes := {}
	for c in CANOPY:
		var mesh: Mesh = kit.mesh(&"commons" if c[0].begins_with("clover_rim") else &"foliage", c[0])
		var pose: Transform3D = kit.at(c[1], c[2], c[3], c[4], kit.height(c[1], c[2]))
		var clover: MeshInstance3D = kit.place(self, mesh, pose, 160.0)
		clover.lod_bias = 2.0
		kit.cast_simply(clover, CASTER)
		if not clover_shapes.has(c[0]):
			var shape := mesh.create_trimesh_shape()
			shape.backface_collision = true
			clover_shapes[c[0]] = shape
		var body := kit.solid(self, clover_shapes[c[0]], pose) as StaticBody3D
		body.add_to_group(&"canopy_clover")
	# A break in the canopy over the supply road catches the driver and scarf.
	var bounce := _light(Vector3(2.1, 3.7, 5.0), Color("#ffcf92"), 3.1, 6.5)
	bounce.light_cull_mask = 2
	bounce.light_specular = 0.0
	_gobos()
	_nest_light()
	_light(Vector3(6.3, 2.1, -5.4), Color("#ffa044"), 1.6, 5.0)
	_light(Vector3(9.65, 2.3, -5.9), Color("#ffa044"), 1.4, 4.5)
	_light(Vector3(12.9, 1.3, 16.8), Color("#ff9438"), 1.2, 4.0)
	if kit.quality == 2:
		# Light leaking through the gap in the leaf canopy falls on the axle.
		var pool := SpotLight3D.new()
		add_child(pool)
		pool.look_at_from_position(Vector3(8.9, 3.0, -5.6), Vector3(7.69, 0.98, -4.87))
		pool.light_color = Color("#ffdf9b")
		pool.light_energy = 7.1
		pool.spot_angle = 24.0
		pool.spot_range = 3.7
		pool.shadow_enabled = true
		# The underside of the amber leaf reflects a narrow sliver onto the lashings.
		var rim := SpotLight3D.new()
		add_child(rim)
		rim.look_at_from_position(Vector3(7.26, 1.96, -4.28), Vector3(7.73, 1.0, -4.87))
		rim.light_color = Color("#ffd693")
		rim.light_energy = 1.1
		rim.spot_angle = 16.0
		rim.spot_range = 1.65
		var axis := -pool.transform.basis.z
		var side := axis.cross(Vector3.UP).normalized()
		var beam := QuadMesh.new()
		beam.material = kit.shader("shaft", {"noise_tex": kit.texture("noise"), "strength": 0.21})
		var frame := Basis(side * 1.08, axis * 2.24, side.cross(axis))
		kit.place(self, beam, Transform3D(frame, pool.position + axis * 1.08), 18.0, false)
		_spores(Transform3D(Basis.IDENTITY, pool.position + axis * 1.90), true)
	_collision()

func _workshop_contacts(bench: MeshInstance3D) -> void:
	# Soft occlusion under the broad rims, projected onto both the soil
	# and raised moss. Local coordinates match settlement.py's workshop.
	var shade := GradientTexture2D.new()
	shade.width = 128
	shade.height = 128
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.5)
	shade.fill_to = Vector2(1.0, 0.5)
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0.0, 0.63, 0.81, 1.0])
	shade.gradient.colors = PackedColorArray([Color("180d08ed"), Color("180d08da"), Color("210e0840"), Color("210e0800")])
	for foot: Vector3 in [Vector3(-2.63, 0.56, 0.55), Vector3(2.62, 1.32, -1.28), Vector3(2.95, 0.43, -0.42)]:
		var contact := Decal.new()
		contact.texture_albedo = shade
		contact.size = Vector3(foot.y * 2.0, 0.34, foot.y * 2.0)
		contact.position = Vector3(foot.x, 0.02, foot.z)
		contact.distance_fade_enabled = true
		contact.distance_fade_begin = 12.0
		bench.add_child(contact)

func _gobos() -> void:
	## Branches that only cast shadow. They hang on the line between the sun and the spot they shade.
	if kit.quality == 0:
		return
	var toward: Vector3 = Atmosphere.SUN_TOWARD
	for g in GOBOS:
		var from: Vector3 = Vector3(g[0], 0, g[1]) + toward * (g[2] / toward.y)
		var node: MeshInstance3D = kit.place(self, kit.mesh(&"foliage", &"gobo"), Transform3D(Basis(Vector3.UP, g[3]).scaled(Vector3.ONE * g[4]), from))  # scale-ok: shadow-only branch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _nest_light() -> void:
	var m := Transform3D(Basis(Vector3.UP, -0.08), Vector3(-11.6, 0, -3.4))
	var warm := _light(m * Vector3(1.45, 1.5, 0.2), Color("#ffad52"), 1.55, 4.25)
	warm.shadow_enabled = kit.quality == 2
	# Cool spill around the bend separates the shelves from the rear wall.
	if kit.quality > 0:
		_light(m * Vector3(-1.65, 0.7, -0.65), Color("#448eb9"), 1.15, 2.35)
	_light(m * Vector3(2.0, 0.7, -0.5), Color("#39b9d3"), 2.4, 3.25)
	_light(m * Vector3(3.3, 2.2, 0.75), Color("#ffa044"), 2.05, 4.4)
	if kit.quality > 0:
		# Cool light from the paired caps grazes the board edges.
		for side in [-1.0, 1.0]:
			_light(m * Vector3(2.32, 0.60, side), Color("#57bfdf"), 2.55, 3.85)
		_spores(m * Transform3D(Basis.IDENTITY, Vector3(1.2, 1.1, 0)))

func _spores(at: Transform3D, sawdust := false) -> void:
	var p := GPUParticles3D.new()
	p.amount = 33 if sawdust else 30
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.transform = at
	p.visibility_aabb = AABB(Vector3(-3, -2, -4), Vector3(9, 6, 8))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.36, 0.59, 0.44) if sawdust else Vector3(0.8, 0.9, 1.0)
	process.direction = Vector3(1, 0.35, 0)
	process.spread = 35.0
	process.initial_velocity_min = 0.12
	process.initial_velocity_max = 0.17 if sawdust else 0.45
	process.gravity = Vector3(0, 0.012, 0)
	process.scale_min = 0.35
	process.scale_max = 1.25
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.4
	process.turbulence_noise_scale = 3.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color("#ffc46a"))
	ramp.set_color(1, Color("#ffe6b8") if sawdust else Color("#6ff0dc"))
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	process.color_initial_ramp = ramp_tex
	p.process_material = process
	p.draw_pass_1 = Atmosphere.mote(0.034 if sawdust else 0.055, Color.WHITE, 1.6)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

func _light(at: Vector3, tint: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = tint
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.3
	l.light_specular = 0.4
	l.light_volumetric_fog_energy = 0.6
	l.distance_fade_enabled = true
	l.distance_fade_begin = 34.0
	l.distance_fade_length = 8.0
	add_child(l)
	l.position = at
	return l

func _collision() -> void:
	kit.pillar(self, -12.3, -3.4, 3.3, 6.0)
	kit.pillar(self, -8.9, -1.0, 0.9, 4.0)
	kit.pillar(self, -8.7, -6.0, 0.9, 4.0)
	kit.pillar(self, 14.0, 16.5, 1.45, 4.0)
	kit.pillar(self, -19.0, 18.0, 1.2, 3.5)
	# Workbench, corner posts and the woven back wall.
	kit.block(self, Vector3(3.2, 0.68, 1.8), Transform3D(Basis.IDENTITY, Vector3(8, 0.34, -5)))
	kit.block(self, Vector3(4.9, 2.6, 0.25), Transform3D(Basis.IDENTITY, Vector3(7.65, 1.3, -7.15)))
	kit.pillar(self, 10.55, -6.2, 0.6, 1.7)
	kit.pillar(self, -18.6, 16.0, 1.3, 0.6)
	for p in [Vector2(5.1, -3.25), Vector2(11.86, -3.8)]:
		kit.pillar(self, p.x, p.y, 0.18, 3.5)
