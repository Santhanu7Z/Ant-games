extends Node3D
## Shared centimetre geometry and surface construction for canal scenery and boats.
var mats := {}

var cube := BoxMesh.new()
var sphere := SphereMesh.new()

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
			if mat in ["edffff","c7e8f4"]:
				m.emission_enabled = true
				m.emission = Color(.72,.91,.98) if mat=="edffff" else Color(.12,.19,.23)
				m.rim_enabled = true
				m.rim = .72
				m.metallic_specular = .94
				m.roughness = .16
				if mat=="edffff":
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					m.albedo_color = Color(.7,.98,1.,.56)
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

# Cut branches, with uneven ends and a band of lighter wood under the bark.
func branch(parent: Node3D, a: Vector3, b: Vector3, radius: float, grain := "bark") -> Node3D:
	var axis := b-a
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height := axis.length()
	var seedling := a.x*1.55+a.z-.87*a.y
	var last := []
	for i in 25:
		var angle := TAU*i/24.
		var outward := Vector3(cos(angle),sin(angle),0)
		var row := []
		for j in 7:
			var f: float = [0.,0.,.045,.48,.94,1.,1.][j]
			var thick: float = [0.,.86,1.,.95,.91,.79,0.][j]
			var p := outward*radius*thick*(1.+.06*cos(5*angle+seedling)+.04*sin(3*angle+f))
			p.y += sin(PI*f)*radius*(.26+.24*cos(seedling))
			p.z = f*height+thick*radius*.17*sin(3*angle+seedling)
			row.append(p)
			if i>0 and j>0:
				var u := i/24.
				var v := j/6.
				quad(st,[last[j-1],last[j],row[j],row[j-1]],[Vector2(u-1./24,v-1./6),Vector2(u-1./24,v),Vector2(u,v),Vector2(u,v-1./6)])
		last = row
	st.generate_normals()
	var n := put(parent,st.commit(),a,"cut_"+grain if grain in ["wood","bark"] else grain)
	n.basis = Basis.looking_at(-axis,Vector3.RIGHT if absf(axis.normalized().y)>.98 else Vector3.UP)
	return n

func bind(parent: Node3D,p: Vector3,r: float) -> void:
	# Three smaller fibres wind around a common helix, ending in a crossed tuck.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strand in 3:
		var last := []
		for j in 145:
			var t := j/144.
			var phase := t*TAU*4.13
			var twist := phase*8.+strand*TAU/3.
			var axis := Vector3(cos(phase),0,sin(phase))
			var row := []
			for k in 6:
				var angle := k*TAU/5.
				var pos := axis*(1.08+.073*cos(twist)+.078*cos(angle))
				pos.y = (t-.5)*1.07+.073*sin(twist)+.078*sin(angle)
				row.append(pos*r)
				if j*k>0:
					var uv := Vector2(t,k*.2)
					quad(st,[last[k-1],last[k],row[k],row[k-1]],[uv-Vector2(.007,.2),uv-Vector2(.007,0),uv,uv-Vector2(0,.2)])
			last = row
	st.generate_normals()
	put(parent,st.commit(),p,"thread")
	for side in [-1,1]:
		rod(parent,p+Vector3(.32*side,-.56,1.09)*r,p+Vector3(-.37*side,.59,1.11)*r,r*.19,"thread")
		for f in 3:
			rod(parent,p+Vector3(.32*side,-.56,1.09)*r,p+Vector3((.45+.18*f)*side,-1.12+.16*f,1.32)*r,r*.047,"thread")

func spray(parent: Node3D,p: Vector3,width: float) -> void:
	var foam := CPUParticles3D.new()
	foam.amount = int(30*width)
	foam.lifetime = .68
	foam.preprocess = .7
	foam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	foam.emission_box_extents = Vector3(width*.5,.04,.16)
	foam.direction = Vector3(0,1,-1)
	foam.spread = 51
	foam.initial_velocity_min = 1.2
	foam.initial_velocity_max = 5.8
	foam.gravity = Vector3(0,-16,0)
	foam.scale_amount_min = .025
	foam.scale_amount_max = .097
	foam.scale_amount_curve = Curve.new()
	foam.scale_amount_curve.add_point(Vector2(0,.65))
	foam.scale_amount_curve.add_point(Vector2(.3,1))
	foam.scale_amount_curve.add_point(Vector2(1,0))
	var pearl := SphereMesh.new()
	pearl.radial_segments = 6
	pearl.rings = 3
	pearl.radius = .33
	pearl.height = 1.22
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("dbffffb3")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(.4,.7,.7)
	pearl.material = mat
	foam.mesh = pearl
	foam.position = p
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(foam)

func pennants(n: Node3D,h: float,span: float) -> void:
	var last := Vector3(-span,h,.84)
	for i in 15:
		var x := lerpf(-span,span,(i+1)/15.)
		var p := Vector3(x,h-.8*(1.-pow(x/span,2.)),.84)
		rod(n,last,p,.048,"thread")
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := last.lerp(p,.14)
		var b := last.lerp(p,.86)
		var tip := a.lerp(b,.5)+Vector3(.13,-.89+.15*cos(i),.17)
		var row := [a,b]
		for k in range(1,10):
			var t := k/9.
			var wind := Vector3(.22*t*t,.032*sin(t*5),.23*sin(t*5.+i)*t)
			var left := a.lerp(tip,t)+wind
			var right := b.lerp(tip,t)+wind+Vector3(0,0,.12*sin(PI*t))
			quad(st,[row[0],row[1],right,left],[Vector2(0,t-.111),Vector2(1,t-.111),Vector2(1,t),Vector2(0,t)])
			row = [left,right]
		st.generate_normals()
		var banner := put(n,st.commit(),Vector3.ZERO)
		var cloth := StandardMaterial3D.new()
		cloth.albedo_texture = load("res://assets/textures/thread.png")
		cloth.albedo_color = Color(["ef4823","ffc243","18b3a3","fff2c2"][i%4])
		cloth.emission_enabled = true
		cloth.emission = cloth.albedo_color*.27
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		banner.material_override = cloth
		last = p

func root_arc(st: SurfaceTool,a: Vector3,b: Vector3,r: float,curve: float) -> void:
	var line := (b-a).normalized()
	var across := line.cross(Vector3.BACK).normalized()
	var up := across.cross(line).normalized()
	var last := []
	for j in 10:
		var t := j/9.
		var center := a.lerp(b,t)+Vector3(.34*sin(curve*5+t*4),.62,.33*curve)*sin(t*PI)
		var row := []
		for i in 8:
			var u := i/7.
			var p := center+(across*cos(u*TAU)+up*sin(u*TAU))*r*(1.13-.78*t+.13*sin(j*2.+i*3.))
			row.append(p)
			if i*j>0:
				quad(st,[last[i-1],last[i],p,row[i-1]],[Vector2(u-.14,t-.11),Vector2(u,t-.11),Vector2(u,t),Vector2(u-.14,t)])
		last = row

func canopy(st: SurfaceTool,base: Vector3,axis: Vector3,length: float) -> void:
	var across := Vector3.UP.cross(axis).normalized()
	var last := []
	for j in 13:
		var t := j/12.
		var row := []
		for i in 7:
			var u := i/3.-1.
			var width := (.02+pow(sin(PI*t),.68))*.32*length
			var p := base+axis*length*t+across*width*u
			p.y += length*(sin(PI*t)*.22-t*t*.17)-absf(u)*width*(.19+.07*cos(t*33.))
			row.append(p)
			if i*j>0:
				var uv := Vector2(i/6.,t)
				quad(st,[last[i-1],last[i],p,row[i-1]],[uv-Vector2(1./6,1./12),uv-Vector2(0,1./12),uv,uv-Vector2(1./6,0)])
		last = row


func peg(n: Node3D,p: Vector3) -> void:
	block(n,p,Vector3.ONE*.245,"784026",true)
	block(n,p+Vector3.UP*.03,Vector3.ONE*.195,"c68741",true)

# Amber sap lamps wrapped with bent leaf ribs, lit through the shell.
func lantern(parent: Node3D,p: Vector3) -> void:
	if not mats.has("amber_globe"):
		var resin := StandardMaterial3D.new()
		resin.albedo_color = Color("ffaa26")
		resin.emission_enabled = true
		resin.emission = Color(1.7,.73,.085)
		resin.roughness = .21
		mats.amber_globe = resin
	branch(parent,p,p-Vector3.UP*.81,.052,"thread")
	var center := p-Vector3.UP*1.33
	block(parent,center,Vector3(.84,1.05,.84),"amber_globe",true)
	for i in 6:
		var axis := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)
		for j in range(-2,2):
			var a := j*PI/4
			var b := a+PI/4
			rod(parent,center+axis*cos(a)*.438+Vector3.UP*sin(a)*.55,center+axis*cos(b)*.438+Vector3.UP*sin(b)*.55,.053,"bark")
	for sign_y in [-1,1]:
		block(parent,center+Vector3.UP*sign_y*.49,Vector3(.62,.24,.62),"wood",true)

func water_lily() -> Mesh:
	# Rolled circumference and open radial slit, with an underside below the water.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := []
	for i in 81:
		var a := .14+(TAU-.28)*i/80.
		var row := []
		var coords := []
		for j in 11:
			var t: float = [0.,.22,.51,.74,.88,.95,.99,1.,.997,.94,.0][j]
			var curl := .09+.071*cos(a*3.)+.047*sin(7*a)
			var h := .012+.043*t+pow(t,6)*curl
			if j>6:
				h -= [.014,.058,.11,.18][j-7]
			var r := t*(1.81+.062*cos(3*a)+.035*cos(11*a))
			row.append(Vector3(r*cos(a),h,.9*r*sin(a)))
			coords.append(Vector2(i/80.,t))
			if i*j>0:
				var du := Vector2(.0125,0)
				quad(st,[prev[j-1],prev[j],row[j],row[j-1]],[coords[j-1]-du,coords[j]-du,coords[j],coords[j-1]])
		prev = row
	st.generate_normals()
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://src/canals/pad.gdshader")
	skin.set_shader_parameter("grain",load("res://assets/textures/noise.png"))
	st.set_material(skin)
	return st.commit()

func rim(root: Node3D,outline: Array,mat: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := []
	for i in outline.size():
		var side: Vector3 = (outline[(i+1)%64]-outline[posmod(i-1,64)]).normalized().cross(Vector3.UP)
		var row := []
		for j in 9:
			var angle := j*TAU/8
			row.append(outline[i]+.034*(side*cos(angle)+Vector3.UP*sin(angle)))
			if i*j>0:
				var uv := Vector2(i*.0625,j*.125)
				quad(st,[last[j-1],last[j],row[j],row[j-1]],[uv-Vector2(.0625,.125),uv-Vector2(.0625,0),uv,uv-Vector2(0,.125)])
		last = row
	st.generate_normals()
	put(root,st.commit(),Vector3.ZERO,mat)
