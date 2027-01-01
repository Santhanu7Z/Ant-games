extends Node3D
## The simulation measures distance downstream. One world unit is one centimetre.
const C = preload("res://src/canals/current.gd")
const Ant = preload("res://src/ant_model.gd")
var kit := preload("res://src/environment/kit.gd").new()
var cam := Camera3D.new()
var water := ShaderMaterial.new()
var mats := {}
var chunks := {}
var props := {}
var boats := []
var paddles := []
var stroke := 0.0
var hulls := []
var rice: Mesh
var cue := ""
var time := 0.0
var cube := BoxMesh.new()
var sphere := SphereMesh.new()

func build(guest: String) -> void:
	sphere.radial_segments = 16
	sphere.rings = 8
	for id in ["bark","wood","leaf","dirt","moss","thread"]:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/%s.png"%id)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if id in ["bark","wood","leaf"]:
			var grain: String = "cutwood" if id=="wood" else id
			m.albedo_texture = load("res://assets/models/vehicles/%s.png"%grain)
			m.normal_enabled = true
			m.normal_texture = load("res://assets/models/vehicles/%s_n.png"%grain)
		m.roughness = 0.84
		mats[id] = m
	rice = rice_clump()
	water.shader = preload("res://src/canals/flow.gdshader")
	water.set_shader_parameter("ripples",load("res://assets/textures/ripple_n.png"))
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6f4ff")
	env.ambient_light_energy = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color("adc8be")
	env.fog_density = 0.006
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.91
	cam.environment = env
	cam.near = 0.08
	cam.far = 135
	add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42,-38,0)
	sun.light_color = Color("ffe6be")
	sun.light_energy = 1.18
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 46
	add_child(sun)
	for role in ["pip",guest]:
		var boat := group(self,Vector3.ZERO)
		boats.append(boat)
		var rider := Ant.new()
		rider.role = role
		boat.add_child(rider)
		rider.position.y = 0.31
		rider.play_action(&"drive")
		rider.set_prop_visible(false)
		block(boat,Vector3(0,.23,0),Vector3(1.68,.15,.6),"wood")
		var oar := group(boat,Vector3(0,.48,-.61))
		paddles.append(oar)
		rod(oar,Vector3(-1.75,0,0),Vector3(1.75,0,0),.07,"wood")
		for side in [-1,1]:
			block(oar,Vector3(side*1.83,0,0),Vector3(.65,.31,.07),"wood")
		if role=="pip":
			for kind in 3:
				hulls.append(hull(boat,kind))
		else:
			hull(boat,1)

func group(parent: Node, p: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

func put(parent: Node, mesh: Mesh, p: Vector3, mat := "") -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.position = p
	if mat!="":
		if not mats.has(mat):
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(mat)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mats[mat] = m
		n.material_override = mats[mat]
	parent.add_child(n)
	return n

func block(parent: Node,p: Vector3,dims: Vector3,mat: String,round_shape := false) -> Node3D:
	var n := put(parent,sphere if round_shape else cube,p,mat)
	n.scale = dims # scale-ok: procedural dimensions in cm
	return n

func rod(parent: Node,a: Vector3,b: Vector3,w: float,mat: String) -> Node3D:
	var n := block(parent,(a+b)*.5,Vector3(w,w,a.distance_to(b)),mat)
	n.basis = Basis.looking_at(b-a,Vector3.RIGHT if absf((b-a).normalized().y)>.98 else Vector3.UP) * Basis.from_scale(n.scale) # scale-ok: align rod along its measured endpoints
	return n

func quad(st: SurfaceTool, points: Array, uv: Array) -> void:
	for i in [0,1,2,0,2,3]:
		st.set_uv(uv[i])
		st.add_vertex(points[i])

func hull(parent: Node,kind: int) -> Node3D:
	var root := group(parent,Vector3.ZERO)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := []
	for i in 65:
		var a := i*TAU/64
		var x := cos(a)
		var z := sin(a)
		var edge := Vector3(x*1.25,.39,z*1.52)
		if kind==1:
			edge = Vector3(x*(1.23-.65*z*z),.34+pow(z,4)*.58,z*2.12)
		elif kind==2:
			edge = Vector3(x,.38,z)*(1.31+.06*cos(a*32))
		var foot := Vector3(edge.x,-.24,edge.z)
		var ring := [Vector3(0,-.28,0),foot*(.96 if kind==2 else .55),edge,edge*.94,foot*.5,Vector3(0,-.17,0)]
		if i>0:
			for j in 5:
				var u := i/16.0
				var v := j*.3
				quad(st,[previous[j],previous[j+1],ring[j+1],ring[j]],[Vector2(u-.0625,v),Vector2(u-.0625,v+.3),Vector2(u,v+.3),Vector2(u,v)])
			if kind!=2:
				rod(root,previous[2],edge,.063,"efd29c" if kind==0 else "c6cd53")
		previous = ring
	st.generate_normals()
	put(root,st.commit(),Vector3.ZERO,["bark","leaf","ba4225"][kind])
	return root

func meander(d: float) -> float:
	return 15*sin(.024*d)+9*sin(.011*d)

func level(d: float) -> float:
	var y := 0.0
	for lip in C.DROPS:
		y -= 2.6*smoothstep(lip,lip+2.,d)
	return y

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

func at(d: float,x := 0.0,h := 0.0) -> Vector3:
	return Vector3(C.bend(d)+x+meander(d),level(d)+h,-d)

func terrain(index: int) -> void:
	var root := group(self,Vector3.ZERO)
	chunks[index] = root
	var start := index*40
	for band in [0,-1,1]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var xs := [-13,13] if band==0 else [11.5,13,15,20,70]
		var last := []
		for i in 41:
			var d := start+i
			var row := []
			for j in xs.size():
				var x: float = xs[j]
				var y := 0.0
				if band!=0:
					x = band*(x+.42*sin(d*.9))
					y = [-.52,.39,1.1,.43,.42][j]+.18*sin(d*.54+j)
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
	var rng := RandomNumberGenerator.new()
	rng.seed = index+99
	var batches := {}
	for side in [-1,1]:
		for i in 40:
			var d := start+i
			for x in [15,21,28,36,45,56]:
				if i%3!=0 and x>15:
					continue
				var key := "rice"
				if x==15 and d<2120:
					key = "reed_a" if rng.randf()<.5 else "reed_b"
				if x==15:
					var flower := "daisy_b" if i%11==0 else "clover_mid_a"
					bucket(batches,flower).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),at(d,13.4*side,.52)))
				var p := at(d,side*x+rng.randf_range(-1,1),.25)
				bucket(batches,key).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),p))
			if i%3==0:
				var key := "stone_a" if i%2 else "stone_b"
				var p := at(d,side*12.6,-.13)
				bucket(batches,key).append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU),p))
			if d<840 and i%7==0:
				var key := "lily_flower" if i%3==0 else "lily"
				bucket(batches,key).append(Transform3D(Basis.IDENTITY,at(d,side*10.6,.08)))
	for key in batches:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = rice if key=="rice" else kit.mesh(&"rocks" if key.begins_with("stone") else &"foliage",key)
		mm.instance_count = batches[key].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,batches[key][j])
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		root.add_child(batch)

func bucket(batches: Dictionary,key: String) -> Array:
	if not batches.has(key):
		batches[key] = []
	return batches[key]

func sync(r: C,page: String,boat: int,dt: float) -> void:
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
	for i in 3:
		hulls[i].visible = i==boat
	var jump := sin(PI*r.air/.91)
	var p := at(d,r.lane,.03*sin(time*4)+jump*1.45)
	boats[0].position = p
	boats[0].rotation = Vector3(.09*sin(2*PI*r.air),-r.vx*.013,-r.vx*.009+.029*sin(time*3))
	boats[0].get_child(0).set_airflow(r.speed*.05)
	boats[1].visible = not r.trial and r.rival-d<88 and r.rival-d> -5
	boats[1].position = at(r.rival,3.3+sin(r.clock)*1.7)
	stroke += dt*r.speed*.48
	for i in 2:
		paddles[i].rotation = Vector3(0,.42*sin(stroke+i),.32*cos(stroke+i))

	water.set_shader_parameter("clock",time)
	water.set_shader_parameter("wake",Vector2(p.x,p.z))
	cam.fov = 59+minf(r.speed*.24,7)
	var anchor := p
	anchor.y = (level(d-5)+level(d)+level(d+5))/3.+jump*.42
	var behind := at(d-7)
	var offset := clampf(p.x-behind.x,-9.0,9.0)
	cam.position = Vector3(behind.x+offset,anchor.y+4.15,behind.z)
	var aim := anchor+Vector3(clampf(at(d+15).x-p.x,-5,5)*.44,.52,-4.2)
	if page=="dock":
		boats[1].visible = false
		cam.position = p+Vector3(4.2,2.15,-4.5)
		aim = p+Vector3(1.06,.72,.94)
	elif page=="web":
		boats[0].position.x = at(d).x
		cam.position = p+Vector3(3.4,2.1,5)
		aim = at(d,-1.65,1.16)+Vector3(0,0,-1)
	cam.look_at(aim)
	scenery(r)

func scenery(r: C) -> void:
	cue = ""
	var marks := {0:"Dock"}
	for g in C.GATES:
		marks[g] = "Gate"
	for f in C.FORKS:
		marks[f] = "Island"
	for lip in C.DROPS:
		marks[lip] = "Fall"
	marks[C.WHEEL] = "Wheel"
	marks[int(r.end)] = "Monarch" if r.trial else "Finish"
	for key in props.keys():
		if absf(key-r.distance)>96 or key-r.distance < -8 or (key==C.WEB and not r.trial):
			props[key].queue_free()
			props.erase(key)
	for e in r.events:
		if e.at>r.distance+75:
			break
		if e.at>=r.distance-4:
			marks[e.at] = e.kind
	for d in marks:
		var ahead: float = d-r.distance
		if ahead < -5 or ahead>80 or d>r.end:
			continue
		var kind: String = marks[d]
		if not props.has(d):
			var node := group(self,at(d))
			props[d] = node
			make_mark(node,kind,d,r)
		var prop: Node3D = props[d]
		match kind:
			"Gate":
				var open := r.gap(d)
				for i in 2:
					prop.get_child(i).position.y = .56+open*4
				prop.visible = ahead> -1.2
				if ahead>0 and ahead<34:
					cue = "Open · ride the surge" if open>=.72 else "Closed · use the banks"
			"Wheel":
				prop.get_child(0).rotation.x = r.clock*TAU/2.4
				if ahead>0 and ahead<38:
					cue = "Catch the right paddle" if r.wheel_ready() else "Keep left or brake"
			"Island":
				if ahead>0 and ahead<32:
					cue = "Fast fork · right" if C.fork_side(d)>0 else "Fast fork · left"
			"Monarch","Finish","Fall","Dock":
				pass
			_:
				var strike := 1.-smoothstep(0.,9.,absf(ahead))
				prop.get_child(0).position.y = .06
				prop.get_child(0).rotation.y = time*2
				prop.visible = ahead> -1.5
				if kind!="Silk":
					prop.get_child(1).position.y = lerpf(5.,0.,strike) if kind=="Heron" else .12+strike*.65
				if ahead>0 and ahead<25:
					cue = kind+" · avoid the ring"

func make_mark(n: Node3D,kind: String,d: int,r: C) -> void:
	match kind:
		"Dock":
			for i in 16:
				block(n,Vector3(-8,.32,(i-8)*.61),Vector3(10,.26,.59),"wood")
			for i in [-4,0,4]:
				block(n,Vector3(-3.25,.38,i),Vector3(.45,2,.45),"bark")
			var june := Ant.new()
			june.role = "juniper"
			n.add_child(june)
			june.position = Vector3(-3.84,.46,-1.6)
			june.rotation.y = -1.2
		"Gate":
			for side in [-1,1]:
				var leaf := group(n,Vector3(side*4.2,0,0))
				for j in 4:
					block(leaf,Vector3(0,j*.52-.8,0),Vector3(8.4,.51,.44),"wood")
				rod(leaf,Vector3(-4,-.8,.29),Vector3(4,.8,.29),.24,"bark")
			for side in [-1,1]:
				block(n,Vector3(side*8.44,3,0),Vector3(.6,7,.8),"bark")
				block(n,Vector3(side*7,4,0),Vector3(.12,4,.12),"thread")
			block(n,Vector3(0,6,0),Vector3(18,.62,.75),"wood")

		"Island":
			block(n,Vector3(0,-.4,0),Vector3(3.6,2,9),"moss",true)
			for i in range(-3,4):
				put(n,kit.mesh(&"foliage","reed_a"),Vector3(sin(i),0,i))
		"Fall":
			for i in range(-12,13):
				block(n,Vector3(i,0,.14*sin(i)),Vector3(1.6,.24,.65),"dcf8e8",true)
		"Wheel":
			var wheel := group(n,Vector3(9,5,0))
			for i in 12:
				var spoke := group(wheel,Vector3.ZERO)
				spoke.rotation.x = i*TAU/12
				block(spoke,Vector3(0,5.45,0),Vector3(5.5,1.3,.23),"wood")
				for side in [-1,1]:
					block(spoke,Vector3(side*2.5,2.65,0),Vector3(.27,5.3,.31),"bark")
					block(spoke,Vector3(side*2.5,5.05,0),Vector3(.35,.38,2.82),"wood")
			block(n,Vector3(11,5,0),Vector3(11,.8,.8),"bark")
			block(n,Vector3(14,2.6,0),Vector3(.86,6,.86),"wood")
		"Finish":
			for side in [-1,1]:
				block(n,Vector3(side*12,3,0),Vector3(.32,7,.32),"wood")
			for i in range(-12,12):
				block(n,Vector3(i+.5,5.6,0),Vector3(1,.85,.1),"ffcf50" if i%2 else "903122")
		"Monarch":
			n.position.z -= 2
			web(n)
			block(n,Vector3(0,1.7,0),Vector3(.22,1.65,.26),"281519",true)
			for side in [-1,1]:
				for j in 2:
					var p := Vector3(side*(1.22-j*.33),2.24-j*1.32,.1)
					var dims := Vector3(2.45-j*.6,1.56,.17)
					for k in 2:
						block(n,p+Vector3(0,0,.055*k),dims-Vector3(.32,.32,0)*k,"231b23" if k==0 else "f78919",true).rotation.z = side*.42
					for l in 4:
						rod(n,Vector3(0,1.65,.28),p+Vector3(side*.72,l*.24-.3,.18),.038,"211c15")
				rod(n,Vector3(0,2.25,.1),Vector3(side*.44,3.13,.1),.036,"251711")
		_:
			for e in r.events:
				if e.at==d:
					n.position.x += e.x
					animal(n,kind,e.radius)
					break

func web(n: Node3D) -> void:
	for side in [-1,1]:
		put(n,kit.mesh(&"foliage","reed_b"),Vector3(side*3,0,0))
	var center := Vector3(0,1.8,0)
	for i in 10:
		var a := Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/10)
		var b := Vector3.RIGHT.rotated(Vector3.BACK,(i+1)*TAU/10)
		rod(n,center,center+a*3,.02,"ffffff")
		for j in 4:
			rod(n,center+a*(j+1)*.65,center+b*(j+1)*.65,.015,"ffffff")

func animal(n: Node3D,kind: String,radius: float) -> void:
	var ring := group(n,Vector3.ZERO)
	for i in 16:
		var seg := group(ring,Vector3.ZERO)
		seg.rotation.y = i*TAU/16
		block(seg,Vector3(radius,0,0),Vector3(.1,.07,.57),"ffca59")
	var body := group(n,Vector3.ZERO)
	if kind=="Silk":
		web(body)
		return
	if kind=="Heron":
		rod(body,Vector3(13,11,0),Vector3(3,3,0),1.6,"bac6c3")
		block(body,Vector3(3,3,0),Vector3(4,2,2),"d2d7ca",true)
		rod(body,Vector3(2,3,0),Vector3(0,.2,0),.54,"e9a440")
		block(body,Vector3(2.4,3.3,.9),Vector3.ONE*.41,"231a13",true)
		return
	var color := "7caa35" if kind=="Frog" else ("b55d24" if kind=="Fish" else "33251d")
	block(body,Vector3.ZERO,Vector3(1.55,.95,2) if kind!="Strider" else Vector3(.41,.4,1.55),color,true)
	for side in [-1,1]:
		var p := Vector3(side*.47,.35,.56)
		if kind=="Strider":
			for j in range(-1,2):
				rod(body,Vector3.ZERO,Vector3(side*1.77,-.13,j),.065,color)
		else:
			block(body,p,Vector3.ONE*.46,"eec467",true)
			block(body,p+Vector3(0,0,.14),Vector3.ONE*.31,"150f0b",true)
			block(body,Vector3(side*.81,0,-.44),Vector3(.61,.58,1.12),color,true).rotation.y = side*.6
