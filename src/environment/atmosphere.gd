extends Node3D
## Solar clock. The yard opens in low eastern light, with a cool sky fill.
## A single shadow caster hands off to the moon when both are at the horizon.
const Settings = preload("res://src/ui/settings.gd")
const FOG := 0.0052
const SUN_TOWARD := Vector3(0.52, 0.45, -0.79)
## How far shadows reach at Low, Medium and High.
const SHADOW_REACH := [24.0, 45.0, 60.0]
var kit
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var gap: SpotLight3D
var shafts: Array[MeshInstance3D] = []
var feet: Array[Vector3] = []
var sizes: Array[Vector2] = []
var environment: Environment
var focus: CameraAttributesPractical

func _ready() -> void:
	name = "Atmosphere"
	var q: int = kit.quality
	_smooth_edges(q)
	_make_sun(q)
	_make_backdrop_fill()
	_make_environment(q)
	if q > 0:
		_add_motes()
		_add_shafts()
	set_hour(8.0)

func _process(_delta: float) -> void:
	## Seen from above, as in the opening flight, shadows must reach further and the
	## ground haze thins, or the whole yard goes flat.
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# Keep the lanterns readable from the supply road. Preserve the authored
	# bloom for the film, dialogue, race and all cameras outside the clearing.
	var home := 0.0
	if cam.is_in_group(&"yard_travel"):
		home = 1.0 - smoothstep(17.0, 30.0, Vector2(cam.global_position.x, cam.global_position.z).length())
	environment.glow_intensity = lerpf(0.38, 0.025, home)
	# Above the clover the eye focuses at infinity. A camera with authored
	# attributes (including the opening film) overrides this world default.
	if focus:
		var low := 1.0 - smoothstep(2.4, 6.5, cam.global_position.y)
		# Lift focus toward the horizon above the roofline.
		low *= 1.0 - 0.80 * smoothstep(2.25, 2.66, cam.global_position.y) * smoothstep(0.17, 0.30, -cam.global_basis.z.y)
		# Pull focus toward the axle when the viewer leans into the bench.
		# Keep the tabletop and adjacent tools in the sharp band.
		var to_bench := Vector3(7.8, 1.02, -5.0) - cam.global_position
		var distance := to_bench.length()
		var facing := -cam.global_basis.z.dot(to_bench.normalized())
		var close := (1.0 - smoothstep(5.4, 8.5, distance)) * smoothstep(0.82, 0.97, facing)
		# Looking up at nearby blooms, let the grass below the lens fall
		# out of focus while keeping the seed heads against the sky.
		var hill := Vector3(17.0, 6.0, 7.0) - cam.global_position
		var flowers := smoothstep(0.84, 0.96, -cam.global_basis.z.dot(hill.normalized())) * (1.0 - smoothstep(13.0, 18.0, hill.length())) * smoothstep(0.11, 0.30, -cam.global_basis.z.y)
		# At soil level keep the path in focus beyond the nearest moss lip.
		var macro := 1.0 - smoothstep(0.38, 0.85, cam.global_position.y)
		focus.dof_blur_near_enabled = maxf(macro, maxf(close, flowers)) > 0.01
		focus.dof_blur_near_distance = maxf(maxf(0.1, distance - 1.75) * close, maxf(flowers * 3.35, macro * 1.35))
		focus.dof_blur_near_transition = lerpf(1.45, 2.6, flowers)
		# The garden stays sharp to the far fence. Blurred, on a picture already drawn small for a
		# weak card, the trees and the house turned to smears. Only the bench is seen as through a lens.
		focus.dof_blur_far_enabled = low * close > 0.01
		focus.dof_blur_far_distance = lerpf(19.0, distance + lerpf(0.32, 1.04, smoothstep(3.5, 5.3, distance)), close)
		focus.dof_blur_far_transition = lerpf(36.0, 2.9, close)
		focus.dof_blur_amount = lerpf(0.085, 0.14, close) * low * maxf(close, maxf(macro, flowers))
		# Rack focus across the market as the camera turns towards the counter.
		# Keep the whole walkable approach sharp, including nearby passers-by.
		const Markets = preload("res://src/environment/district_plan.gd")
		var shop := Markets.counter("leafcutter") + Vector3(0.3, 1.35, -0.8) - cam.global_position
		var range_cm := shop.length()
		var market := low * (1.0 - smoothstep(25.0, 34.0, range_cm)) * smoothstep(0.64, 0.93, -cam.global_basis.z.dot(shop.normalized()))
		if market > 0.01:
			focus.dof_blur_far_enabled = true
			focus.dof_blur_far_distance = maxf(3.8, range_cm + 0.38)
			focus.dof_blur_far_transition = lerpf(3.6, 15.0, smoothstep(6.0, 22.0, range_cm))
			focus.dof_blur_amount = 0.19 * market
		# Compensate for open sky above the canopy. Authored camera attributes
		# still take precedence over the world camera.
		focus.exposure_multiplier = lerpf(0.64, 1.0, low)
	var rise := smoothstep(6.0, 40.0, cam.global_position.y)
	sun.directional_shadow_max_distance = lerpf(SHADOW_REACH[kit.quality], 220.0, rise)
	environment.fog_density = lerpf(FOG, FOG * 0.36, rise)

func _smooth_edges(q: int) -> void:
	## MSAA leaves shaders an empty depth buffer in our renderer, which kills pond
	## reflections and blurs depth of field. Supersampling plus FXAA replaces it.
	var view := get_viewport()
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	view.mesh_lod_threshold = [4.0, 3.0, 2.0][q]
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = [0.85, 1.0, 1.0 if Settings.shared() else 2.0][q]

func _make_sun(q: int) -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.basis = Basis.looking_at(-SUN_TOWARD.normalized())
	sun.light_color = Color("#ffe6c2")
	sun.light_energy = 3.3
	sun.light_specular = 0.9
	sun.light_angular_distance = 0.0  # a wider sun dithers and leaves a woven speckle on smooth shapes
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 2.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = SHADOW_REACH[q]
	sun.directional_shadow_split_1 = 0.24
	sun.directional_shadow_blend_splits = q == 2
	sun.light_volumetric_fog_energy = 1.0
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	add_child(sun)
	var small := q < 2 or Settings.shared()
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096 if small else 8192][q], small)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])

func _make_backdrop_fill() -> void:
	## The house and fence face away from the sun; sky bounce alone leaves them flat.
	## This light touches only render layer 2, which the backdrop uses.
	fill = DirectionalLight3D.new()
	fill.name = "BackdropFill"
	fill.basis = Basis.looking_at(Vector3(0.55, -0.45, -0.7))
	fill.light_color = Color("#f6e7d8")
	fill.light_energy = 0.95
	fill.light_specular = 0.2
	fill.light_cull_mask = 2
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)

func _make_environment(q: int) -> void:
	var sky := Sky.new()
	sky.sky_material = kit.shader("sky", {"noise_tex": kit.texture("noise")})
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	var env := Environment.new()
	environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# Cool blue-violet fill against the warm key.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("#b7c7da")
	env.ambient_light_sky_contribution = 0.4
	env.ambient_light_energy = 0.80
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.72
	env.tonemap_white = 7.0
	env.fog_enabled = true
	env.fog_light_color = Color("#b1bfd1")
	env.fog_light_energy = 0.56
	env.fog_sun_scatter = 0.14
	env.fog_density = FOG
	env.fog_aerial_perspective = 0.15
	env.fog_sky_affect = 0.0
	# Haze pools low over the lawn, so each hedge fades before the one behind it.
	env.fog_height = 2.5
	env.fog_height_density = 0.02
	env.glow_enabled = q > 0
	env.glow_intensity = 0.38
	env.glow_strength = 1.05
	env.glow_bloom = 0.018 if q == 2 else 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 1.5
	env.glow_hdr_scale = 1.5
	env.glow_hdr_luminance_cap = 3.5
	for level in [[0, 0.0], [1, 0.5], [2, 0.6], [3, 0.8], [4, 0.8], [5, 0.8], [6, 0.6]]:
		env.set_glow_level(level[0], level[1])
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.97
	env.adjustment_contrast = 1.01
	if q == 2:
		env.ssao_enabled = true
		env.ssao_radius = 0.8
		env.ssao_intensity = 2.6
		env.ssao_power = 1.6
		env.ssao_light_affect = 0.23
	if q == 2:
		# Shafts between leaves and pickets.
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.0016
		env.volumetric_fog_albedo = Color("#eee9da")
		env.volumetric_fog_anisotropy = 0.45
		env.volumetric_fog_length = 80.0
		env.volumetric_fog_ambient_inject = 0.0
		env.volumetric_fog_sky_affect = 0.0
	var holder := WorldEnvironment.new()
	holder.environment = env
	if q == 2:
		focus = CameraAttributesPractical.new()
		focus.dof_blur_far_distance = 19.0
		focus.dof_blur_far_transition = 36.0
		holder.camera_attributes = focus
	add_child(holder)

func _add_motes() -> void:
	## Drifting pollen catches the light around the settlement.
	var p := GPUParticles3D.new()
	p.name = "Pollen"
	p.amount = 420
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.position = Vector3(0, 4, -8)
	p.visibility_aabb = AABB(Vector3(-32, -6, -28), Vector3(64, 14, 56))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(26, 4, 22)
	process.direction = Vector3(-1, 0.1, 0.4)
	process.spread = 60.0
	process.initial_velocity_min = 0.05
	process.initial_velocity_max = 0.3
	process.gravity = Vector3(-0.01, 0.004, 0.006)
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.25
	process.turbulence_noise_scale = 6.0
	process.scale_min = 0.5
	process.scale_max = 1.5
	var fade := Curve.new()
	for point in [Vector2(0, 0), Vector2(0.15, 1), Vector2(0.85, 1), Vector2(1, 0)]:
		fade.add_point(point)
	var fade_tex := CurveTexture.new()
	fade_tex.curve = fade
	process.scale_curve = fade_tex
	p.process_material = process
	p.draw_pass_1 = mote(0.05, Color(1.0, 0.72, 0.38), 1.5)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

static func mote(size: float, tint: Color, energy: float) -> QuadMesh:
	## A soft round speck that fades out near the lens and never feeds the glow.
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.30, Color(1, 1, 1, 0.38))
	ramp.add_point(0.65, Color(1, 1, 1, 0.08))
	var disc := GradientTexture2D.new()
	disc.gradient = ramp
	disc.width = 32
	disc.height = 32
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_texture = disc
	m.albedo_color = Color(tint.r * energy, tint.g * energy, tint.b * energy, 0.8)
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.6
	m.distance_fade_max_distance = 2.2
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = m
	return quad

func _add_shafts() -> void:
	## Beams through the canopy that land on the path in front of the Clover Commons sign.
	var quad := QuadMesh.new()
	quad.material = kit.shader("shaft", {"noise_tex": kit.texture("noise"), "strength": 0.32})
	gap = SpotLight3D.new()
	add_child(gap)
	var target := Vector3(0.55, 0.0, -8.4)
	gap.look_at_from_position(target + SUN_TOWARD * 7.0, target)
	gap.spot_range = 10.5
	gap.spot_angle = 12.0
	gap.light_color = Color("#ffde93")
	gap.light_energy = 38.0
	var axis := SUN_TOWARD.normalized()
	for b in [[Vector2(1.1, -8.4), 2.6, 13.0], [Vector2(-0.6, -9.8), 1.5, 12.0], [Vector2(2.7, -10.6), 1.7, 14.0], [Vector2(-9.2, -4.6), 1.8, 10.0]]:
		var across := axis.cross(Vector3.UP).normalized()
		var beam := Basis(across * b[1], axis * b[2], across.cross(axis))
		var foot := Vector3(b[0].x, 0.0, b[0].y)
		feet.append(foot)
		sizes.append(Vector2(b[1], b[2]))
		shafts.append(kit.place(self, quad, Transform3D(beam, foot + axis * b[2] * 0.42), 70.0, false))  # scale-ok: a beam of light

## Equinox arc, latitude 32 degrees. Rotate east to give the trail a rim at 08:00.
func set_hour(hour: float) -> void:
	var angle := (hour - 6.0) * TAU / 24.0
	var latitude := deg_to_rad(32.0)
	var orbit := Vector3(cos(angle), sin(angle) * cos(latitude), -sin(angle) * sin(latitude)).rotated(Vector3.UP, 0.68)
	var daylight := smoothstep(-0.19, 0.27, orbit.y)
	var disk := smoothstep(0.0, 0.13, absf(orbit.y))
	var warmth := 1.0 - smoothstep(0.06, 0.58, orbit.y)
	var axis := orbit if orbit.y >= 0.0 else -orbit
	kit.sunlight(axis, daylight)
	sun.basis = Basis.looking_at(-axis)
	sun.light_color = Color("#9ebeff").lerp(Color("#fff8ed").lerp(Color("#ffbc80"), warmth), daylight)
	sun.light_energy = disk * (lerpf(1.6, 3.25, smoothstep(0.0, 0.46, orbit.y)) if orbit.y >= 0 else 0.58)
	fill.light_energy = lerpf(0.12, 0.78, daylight)
	var sky: ShaderMaterial = environment.sky.sky_material
	sky.set_shader_parameter("daylight", daylight)
	sky.set_shader_parameter("disk", disk)
	sky.set_shader_parameter("warmth", warmth)
	environment.ambient_light_color = Color("#94adda").lerp(Color("#bbcde1"), daylight)
	environment.ambient_light_energy = lerpf(0.54, 0.84, daylight)
	environment.ambient_light_sky_contribution = lerpf(0.12, 0.40, daylight)
	environment.fog_light_color = Color("#465987").lerp(Color("#b1bfd1").lerp(Color("#d7b59e"), warmth), daylight)
	environment.fog_light_energy = lerpf(0.23, 0.54, daylight)
	environment.volumetric_fog_albedo = Color("#657cb0").lerp(Color("#eee9da"), daylight)
	if gap == null:
		return
	var beam_light := smoothstep(0.12, 0.4, orbit.y) * (1.0 - smoothstep(0.54, 0.84, orbit.y))
	var target := Vector3(0.55, 0.0, -8.4)
	gap.look_at_from_position(target + axis * 7.0, target)
	gap.light_energy = 21.0 * beam_light
	var across := axis.cross(Vector3.UP).normalized()
	for i in shafts.size():
		var beam := Basis(across * sizes[i].x, axis * sizes[i].y, across.cross(axis))
		shafts[i].transform = Transform3D(beam, feet[i] + axis * sizes[i].y * 0.42)
		shafts[i].visible = beam_light > 0.001
	shafts[0].mesh.material.set_shader_parameter("strength", 0.23 * beam_light)
