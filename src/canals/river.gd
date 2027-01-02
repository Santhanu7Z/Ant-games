extends "res://src/canals/landmarks.gd"
## The simulation measures distance downstream. One world unit is one centimetre.

const WATER_LAYER := 1 << 18
var mirror: Camera3D
var cam := Camera3D.new()
var water := ShaderMaterial.new()

var chunks := {}

var boats := []
var paddles := []
var stroke := 0.0
var pilot: Node3D
var june: Node3D
var frames := []
var pad: Mesh

func build(guest: String, plan: Dictionary, race: C) -> void:
	sphere.radial_segments = 24
	sphere.rings = 14
	for id in ["bark","wood","leaf","dirt","moss","thread"]:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/%s.png"%id)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if id in ["bark","wood","leaf"]:
			var grain: String = "cutwood" if id=="wood" else id
			m.albedo_texture = load("res://assets/models/vehicles/%s.png"%grain)
			m.normal_enabled = true
			m.normal_texture = load("res://assets/models/vehicles/%s_n.png"%grain)
		if id=="thread":
			m.albedo_color = Color("ebb36d")
			m.uv1_scale = Vector3(7,1,1)
		m.roughness = 0.84
		mats[id] = m
	for id in ["wood","bark"]:
		var timber := ShaderMaterial.new()
		timber.shader = preload("res://src/canals/timber.gdshader")
		timber.set_shader_parameter("timber",mats[id].albedo_texture)
		timber.set_shader_parameter("relief",mats[id].normal_texture)
		mats["cut_"+id] = timber
	var loam := ShaderMaterial.new()
	loam.shader = preload("res://src/canals/loam.gdshader")
	for id in ["dirt","moss"]:
		loam.set_shader_parameter(id,mats[id].albedo_texture)
	loam.set_shader_parameter("noise_tex",load("res://assets/textures/noise.png"))
	loam.set_shader_parameter("relief",load("res://assets/textures/dirt_n.png"))
	mats.dirt = loam
	rice = rice_clump()
	pad = water_lily()
	water.shader = preload("res://src/canals/flow.gdshader")
	water.set_shader_parameter("ripples",load("res://assets/textures/ripple_n.png"))
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b0d4ff")
	env.ambient_light_energy = 0.32
	env.fog_enabled = true
	env.fog_light_color = Color("a6bec8")
	env.fog_density = 0.0058
	env.fog_light_energy = .49
	env.fog_sun_scatter = .22
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.07
	env.ssao_enabled = kit.quality>0
	env.ssao_radius = 1.12
	env.ssao_intensity = 2.6
	env.glow_enabled = kit.quality>0
	env.glow_intensity = .26
	env.glow_bloom = .08
	env.glow_hdr_threshold = 1.22
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.91
	cam.environment = env
	cam.near = 0.08
	cam.far = 155
	add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34,149,0)
	sun.light_color = Color("ffe6be")
	sun.light_energy = 1.47
	sun.shadow_blur = 3.3
	sun.shadow_opacity = .94
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 46
	add_child(sun)
	if kit.quality==2 and DisplayServer.get_name()!="headless":
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		var focus := CameraAttributesPractical.new()
		focus.dof_blur_far_enabled = true
		focus.dof_blur_far_distance = 37
		focus.dof_blur_far_transition = 59
		focus.dof_blur_amount = .052
		cam.attributes = focus
		var reflection := SubViewport.new()
		reflection.size = Vector2i(544,306)
		reflection.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(reflection)
		mirror = Camera3D.new()
		mirror.environment = env.duplicate()
		mirror.environment.ssao_enabled = false
		mirror.environment.glow_enabled = false
		mirror.cull_mask = 1
		reflection.add_child(mirror)
		water.set_shader_parameter("planar",reflection.get_texture())
		water.set_shader_parameter("reflecting",true)
	for role in ["pip",guest,"mint" if guest!="mint" else "onyx"]:
		var boat := group(self,Vector3.ZERO)
		boats.append(boat)
		seat(boat,role,0.)
		if frames.is_empty():
			pilot = boat.get_child(0).get_child(0)
			june = seat(boat,"juniper",.91)
		var fitted := C.Boats.model(plan if frames.is_empty() else race.fleet[frames.size()-1])
		boat.add_child(fitted)
		frames.append(fitted)
		var oar := group(boat,Vector3(0,.48,-.61))
		paddles.append(oar)
		branch(oar,Vector3(-1.75,0,0),Vector3(1.75,0,0),.052,"bark")
		for side in [-1,1]:
			block(oar,Vector3(side*1.83,0,0),Vector3(.84,.36,.096),"wood",true)

func seat(boat: Node3D, role: String, z: float) -> Node3D:
	var perch := group(boat,Vector3(0,0,z))
	var rider := Ant.new()
	rider.role = role
	perch.add_child(rider)
	rider.position.y = .35
	rider.play_action(&"drive")
	rider.set_prop_visible(false)
	for plank in [-1,1]:
		branch(perch,Vector3(-.88,.205,plank*.145),Vector3(.88,.205,plank*.145),.145,"wood")
	return perch

func rice_clump() -> Mesh:
	# Curved blades and drooping heads of grain. Shared by the rows on both banks.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 14:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var across := axis.cross(Vector3.UP)
		var length := 16.0+11.0*sin(j*1.39)+j*1.6
		var old := Vector3.ZERO
		for i in 8:
			var t := (i+1)/8.
			var p := axis*(t*t*(3.+j*.29))+Vector3.UP*(length*(1.65*t-.65*t*t))
			var width := across*.26*(1.-t*.97)
			st.set_color(Color("3a681a").lerp(Color("cbdb50"),t*.83))
			quad(st,[old-width,old+width,p+width,p-width],[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
			old = p
		if j%4==0:
			for k in 12:
				var tip := old+axis*.24+Vector3.UP*(.11-k*.05)
				var seed := tip+across*(.35 if k%2 else -.35)-Vector3.UP*.39
				st.set_color(Color("dda544"))
				quad(st,[old,tip,seed,seed-axis*.18],[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
				old = tip
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()

func terrain(index: int) -> void:
	var root := group(self,Vector3.ZERO)
	chunks[index] = root
	var start := index*40
	for band in [0,-1,1]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var xs := [-15,15] if band==0 else [11.25,12,13,14,15,16,17,18,20,23,26,30,35,40,50,70]
		var last := []
		for i in 41:
			var d := start+i
			var row := []
			for j in xs.size():
				var x: float = xs[j]
				var y := 0.0
				if band!=0:
					x = band*x
					y = bed(d,x)
				row.append(at(d,x,y))
				if i>0 and j>0:
					var u: float = xs[j-1]
					var v: float = xs[j]
					quad(st,[last[j-1],last[j],row[j],row[j-1]],[Vector2(u,i-1),Vector2(v,i-1),Vector2(v,i),Vector2(u,i)] if band==0 else [Vector2(u,i-1)/6,Vector2(v,i-1)/6,Vector2(v,i)/6,Vector2(u,i)/6])
			last = row
		st.generate_normals()
		var mesh := put(root,st.commit(),Vector3.ZERO,"" if band==0 else "dirt")
		if band==0:
			mesh.material_override = water
			mesh.layers = WATER_LAYER
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng := RandomNumberGenerator.new()
	rng.seed = index+99
	var batches := {}
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for cluster in 5:
			var d := start+cluster*8+rng.randf()*5.
			var start_at := at(d,side*15.,bed(d,side*15.)-.25)
			for finger in 4:
				var spread := rng.randf_range(-2.6,2.6)
				var tip := at(d+spread,side*rng.randf_range(11.62,13.3),-.17)
				root_arc(bark,start_at,tip,.17+.19*rng.randf(),spread)
			if cluster%2==0:
				var stem := at(d,side*rng.randf_range(13.5,15.5),rng.randf_range(6.2,13.4))
				root_arc(bark,start_at,stem,.32,side*.44)
				for j in 6:
					var a := (j+.17*rng.randf())*TAU/6
					canopy(leaves,stem,Vector3(cos(a),rng.randf_range(-.22,.28),sin(a)),rng.randf_range(4.2,8.4))
	bark.generate_normals()
	put(root,bark.commit(),Vector3.ZERO,"bark")
	leaves.generate_normals()
	put(root,leaves.commit(),Vector3.ZERO,"leaf")
	for side in [-1,1]:
		for i in 40:
			var d := start+i
			if i%2==0:
				var bed: String = ["moss_mat_a","mound_a","mound_c","grass_a","broad_b","grass_c"][rng.randi()%6]
				bucket(batches,bed).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at(d,side*rng.randf_range(13.6,16.3),1.28)))
			for j in 4:
				var bx: float = side*rng.randf_range(14.3,23)
				var z := d+rng.randf()
				var grass: String = ["tall_a","tall_c","turf_a","turf_b","plume","buttercup"][rng.randi()%6]
				bucket(batches,grass).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at(z,bx,bed(z,bx)-.26)))
			if i%7==1:
				var shrub: String = "bloom_red" if rng.randf()<.23 else "brush"
				bucket(batches,shrub).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at(d,side*rng.randf_range(19.5,26),.61)))
			var patch := sin(d*.22+side*6.63)+.6*cos(d*.54+side)
			for x in [17,24,32,43,54]:
				if rng.randf()>.34:
					continue
				var p := at(d+rng.randf(),side*x+rng.randf_range(-2,2),.25)
				var stalk := Basis(Vector3.UP,rng.randf()*TAU).rotated(Vector3.BACK,rng.randf_range(-.37,.37))
				stalk = stalk.scaled(Vector3(1,.91+.21*sin(d*.18+side*1.54),1)) # scale-ok: variation in growing rice heights
				bucket(batches,"rice").append(Transform3D(stalk,p))
			var flora := ["clover_low_b","clover_mid_a","moss_a","moss_b","grass_c","broad_a","clover_c"]
			if patch>.32:
				flora = ["fern","reed_b","reed_a","broad_b","plum_a","clover_giant_a"] if d<2120 else ["fern","plum_b","grass_b","broad_b","clover_giant_c"]
			if rng.randf()<.97:
				var key: String = flora[rng.randi()%flora.size()]
				var p := at(d,side*rng.randf_range(13.4,15.8),.48)
				bucket(batches,key).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),p))
			if patch>.78 and rng.randf()<.6:
				var flowers := ["daisy_a","dandelion","violet","shrooms_a","dandelion_puff"]
				var key: String = flowers[posmod(floori(d/26)+side,flowers.size())]
				bucket(batches,key).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at(d,side*14.2,.88)))
			if i%2==0:
				for j in 3:
					var scatter: String = ["crumbs_a","moss_b","crumbs_c","leaf_dry_a","twig_a","moss_a"][rng.randi()%6]
					var lateral := rng.randf_range(12.4,14.2)
					var offset := d+rng.randf_range(-1.5,1.5)
					var dirt := lerpf(-.55,.53,clampf((lateral-11.5)/1.5,0,1)) + maxf(0.,lateral-13.)*.47
					bucket(batches,scatter).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at(offset,side*lateral,dirt)))
			if patch<-.8 and rng.randf()<.17:
				var key: String = ["stone_a","stone_b","stone_c","stone_d","grit_a","twig_b"][rng.randi()%6]
				bucket(batches,key).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at(d,side*rng.randf_range(12.3,13.9),rng.randf_range(-.49,-.12))))
			if rng.randf()<(.19 if d<840 else .075):
				var key := "lily_flower" if rng.randf()<.29 and d<2120 else "lily"
				bucket(batches,key).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at(d,side*rng.randf_range(10.45,12.5),.05)))
			if rng.randf()<.32:
				var key := "leaf_dry_b" if d<4760 and rng.randf()<.135 else ("grit_b" if patch<-.9 else "moss_b")
				bucket(batches,key).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at(d,side*rng.randf_range(11.9,13.8),.04)))
	for key in batches:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var bank := &"foliage"
		if key in ["brush","bloom_red","tall_a","tall_c","turf_a","turf_b","plume","buttercup"]:
			bank = &"meadow"
		elif key.get_slice("_",0) in ["stone","grit","twig","leaf","crumbs"]:
			bank = &"rocks"
		mm.mesh = rice if key=="rice" else (pad if key=="lily" else kit.mesh(bank,key))
		mm.instance_count = batches[key].size()
		for j in mm.instance_count:
			var transform_at: Transform3D = batches[key][j]
			var z := -transform_at.origin.z
			var x := transform_at.origin.x-at(z).x
			if absf(x)>11.5 and not key.begins_with("lily"):
				var bury := .44 if key.get_slice("_",0) in ["stone","rice","grit"] else (.018 if key.begins_with("crumbs") else .15)
				transform_at.origin.y = level(z)+bed(z,x)-bury
			mm.set_instance_transform(j,transform_at)
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		if key in ["rice","tall_a","tall_c","turf_a","turf_b"]:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(batch)

func bed(d: float,x: float) -> float:
	var u := absf(x)
	var side := signf(x)
	var shelf := smoothstep(11.3,17.,u)
	var lumps := sin(d*.37+side*7.1)+.55*cos(x*1.75+d*.8)+.3*sin(x*5.+d*1.6)
	return -.42+3.54*shelf+(.21+.79*shelf)*lumps+smoothstep(17.,33.,u)*2.2

func bucket(batches: Dictionary,key: String) -> Array:
	if not batches.has(key):
		batches[key] = []
	return batches[key]

func sync(r: C,page: String,dt: float) -> void:
	time += dt
	var d := r.distance
	var section := floori(d/40)
	for k in chunks.keys():
		if k<section-1 or k>section+3:
			chunks[k].queue_free()
			chunks.erase(k)
	for k in range(section-1,section+4):
		if not chunks.has(k):
			terrain(k)
	june.visible = r.trial
	var front := -.91 if r.trial else 0.
	boats[0].get_child(0).position.z = front
	paddles[0].position.z = front-.61
	var phase := r.air/maxf(.01,r.flight)
	var jump := sin(PI*phase)
	var p := at(d,r.lane+(.97 if page=="dock" else 0.),-.08+.03*sin(time*4)+jump*1.45+r.wave)
	# A hull in flight leaves from the upper terrace, independent of the
	# sharp water mesh step. Blend down to the lower pool on touchdown.
	if r.air>0:
		for lip in C.DROPS:
			if d>=lip and d-lip<35:
				p.y += level(lip)-level(d)+2.6*(smoothstep(0.,1.,phase)-1.)
	boats[0].position = p
	boats[0].rotation = Vector3(.13*sin(2*PI*r.air)+r.wave*.52,-r.vx*.013,r.heel+.029*sin(time*3))
	pilot.set_airflow(r.speed*.05)
	pilot.set_steer(r.vx/float(r.stats.turn))
	for i in 2:
		var other: float = r.rival if i==0 else r.second
		var craft: Node3D = boats[i+1]
		craft.visible = not r.trial and page!="dock" and other-d<88 and other-d> -5
		craft.position = at(other,r.rival_lane(i),-.08+.05*sin(time*4+i))
	paddles[0].position.x = 0
	stroke += dt*r.speed*.48
	for i in paddles.size():
		var angle := r.beat*TAU/.72 if i==0 else stroke+i
		var effort := .22 if i==0 and (not r.powered or r.air>0) else 1.
		paddles[i].rotation = Vector3(0,.42*sin(angle),.32*cos(angle))*effort

	for id in ["cut_wood","cut_bark"]:
		mats[id].set_shader_parameter("water_y",level(d))
	water.set_shader_parameter("clock",time)
	water.set_shader_parameter("wake",Vector2(p.x,p.z))
	cam.fov = 54+minf(r.speed*.24,7)
	var anchor := p
	anchor.y = (level(d-5)+level(d)+level(d+5))/3.+jump*.42
	var behind := at(d-6.4)
	var offset := clampf(p.x-behind.x,-9.0,9.0)
	cam.position = Vector3(behind.x+offset,anchor.y+3.55,behind.z)
	var aim := anchor+Vector3(clampf(at(d+13).x-p.x,-9,9)*.46,.48,-3.75)
	for lip in C.DROPS:
		var rise := 1.-smoothstep(3.,22.,absf(d-lip))
		cam.position.y += rise*2.45
		aim.y -= rise*.86
	if page=="dock":
		boats[1].visible = false
		cam.position = p+Vector3(4.9,2.32,-4.25)
		aim = p+Vector3(.88,.72,.87)
	elif page=="web":
		p = at(d,-.6)
		boats[0].position.x = p.x
		boats[0].position.z += .75
		paddles[0].rotation = Vector3(0,-1.42,0)
		paddles[0].position.x = -.72
		cam.position = p+Vector3(3.4,2.1,5.65)
		aim = at(d,-1.72,1.46)+Vector3(0,0,-1)
	var big_wheel := 1.-smoothstep(12.,43.,absf(C.WHEEL-14-d))
	if big_wheel>0:
		aim.y += big_wheel*1.16
		aim.x += big_wheel*.68
		cam.fov += big_wheel*11.
		cam.position.y += big_wheel*.83
	cam.look_at(aim)
	water.set_shader_parameter("second",Vector2(boats[1].position.x,boats[1].position.z) if boats[1].visible else Vector2(100,100))
	water.set_shader_parameter("third",Vector2(boats[2].position.x,boats[2].position.z) if boats[2].visible else Vector2(100,100))
	water.set_shader_parameter("splash",r.splash)
	water.set_shader_parameter("speed",r.speed)
	var fall := 99999.
	for lip in C.DROPS:
		if absf(lip-d)<absf(fall-d):
			fall = lip
	water.set_shader_parameter("fall",fall)
	water.set_shader_parameter("wheel",at(C.WHEEL,9.).x)
	if mirror:
		var pose := cam.global_transform
		pose.origin.y = 2*level(d)-pose.origin.y
		pose.basis = Basis(pose.basis.x.bounce(Vector3.UP),-pose.basis.y.bounce(Vector3.UP),pose.basis.z.bounce(Vector3.UP))
		mirror.global_transform = pose
		mirror.set_perspective(cam.fov,cam.near,cam.far)

	scenery(r)
