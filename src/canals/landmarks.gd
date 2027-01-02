extends "res://src/canals/craft.gd"
## Place canal landmarks using the same distances and timing as the race.
const C = preload("res://src/canals/current.gd")
const Ant = preload("res://src/ant_model.gd")
var kit := preload("res://src/environment/kit.gd").new()

var props := {}
var rice: Mesh

var cue := ""
var time := 0.0

func meander(d: float) -> float:
	return 29*sin(.024*d)+12*sin(.014*d)

func level(d: float) -> float:
	var y := 0.0
	for lip in C.DROPS:
		y -= 2.6*smoothstep(lip,lip+2.,d)
	return y

func at(d: float,x := 0.0,h := 0.0) -> Vector3:
	return Vector3(C.bend(d)+x+meander(d),level(d)+h,-d)

func scenery(r: C) -> void:
	cue = ""
	var marks := {0:"Dock",5805:"Bridge"}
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
		if e.at>=r.distance-4 and not marks.has(e.at):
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
			"Monarch","Finish","Fall","Dock","Bridge":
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
		"Bridge":
			bridge(n,Vector3.ZERO)
			for x in [-8,8]:
				lantern(n,Vector3(x,5.,2.4))
		"Dock":
			bridge(n,at(-24))
			for i in 31:
				var pos := at(-31-i%7,i*1.23-18.,.71)
				put(n,kit.mesh(&"foliage","reed_b" if i%3==0 else "broad_a"),pos).rotation.y = i*1.37
			for i in 39:
				put(n,rice,Vector3(22-i*1.45,0,37+i%4)).rotation.y = i*.91
			for x in [-8,8]:
				lantern(n,at(-24)+Vector3(x,5.,2.4))
			branch(n,Vector3(-4.62,.4,-3.45),Vector3(-4.75,4.06,-3.48),.14)
			branch(n,Vector3(-5.12,3.83,-3.5),Vector3(-3.04,3.78,-3.5),.12)
			bind(n,Vector3(-4.75,3.86,-3.5),.16)
			lantern(n,Vector3(-3.33,3.78,-3.5))
			for i in 16:
				var z := (i-8)*.56
				branch(n,Vector3(-13,.17,z),Vector3(-3+.26*sin(i*9.72),.17,z+.12*cos(i)),.31,"wood")
			for i in [-4,0,4]:
				branch(n,Vector3(-3.25,-.6,i),Vector3(-3.32,1.68+.2*sin(i),i),.29)
				bind(n,Vector3(-3.3,1.22,i),.28)
				for j in 7:
					var knot := Vector3(-3.33,.62+j*.084,i)
					rod(n,knot,knot+Vector3(.1*sin(j),-.024,.36),.039,"thread")
			for i in 14:
				block(n,Vector3(-3.51,.47,i*.56-3.9),Vector3(.105,.087,.105),"bark",true)
			var june := Ant.new()
			june.role = "juniper"
			n.add_child(june)
			june.position = Vector3(-4.12,.47,-1.14)
			june.rotation.y = -1.2
		"Gate":
			for side in [-1,1]:
				var leaf := group(n,Vector3(side*4.2,0,0))
				for j in 4:
					branch(leaf,Vector3(-4.21,j*.55-.8,0),Vector3(4.23,j*.55-.82,.04*sin(j)),.315,"wood")
				branch(leaf,Vector3(-4,-.8*side,.29),Vector3(4,.8*side,.29),.156)
				for x in [-3.6,3.6]:
					branch(leaf,Vector3(x,-1.18,.32),Vector3(x,1.18,.32),.14)
					for y in [-.84,.81]:
						bind(leaf,Vector3(x,y,.32),.155)
						peg(leaf,Vector3(x,y,.55))
			for side in [-1,1]:
				branch(n,Vector3(side*8.44,-1,0),Vector3(side*8.58,7.2,0),.54)
				for h in [1.,5.55,6.59]:
					bind(n,Vector3(side*8.53,h,0),.52)
				for i in 3:
					block(n,Vector3(side*7,6,.23*i),Vector3(1.5,1.5,.29),"wood" if i!=1 else "bark",true)
				for x in [-.55,.55]:
					branch(n,Vector3(side*7+x,1,.26),Vector3(side*7+x,6,.26),.069,"thread")
			branch(n,Vector3(-10,6,0),Vector3(10,6,0),.42)
			pennants(n,6.45,8.3)
			for side in [-1,1]:
				for x in [-.55,.55]:
					bind(n,Vector3(side*7+x,1.12,.26),.1)
					peg(n,Vector3(side*7+x,1.,.26))
				lantern(n,Vector3(side*9.56,6.,.06))

		"Island":
			block(n,Vector3(0,-.4,0),Vector3(3.6,2,9),"moss",true)
			for i in range(-3,4):
				put(n,kit.mesh(&"foliage","reed_a"),Vector3(sin(i),0,i))
		"Fall":
			spray(n,Vector3.ZERO,23)
			spray(n,Vector3(0,-2.38,-2.2),23)
			var marker := group(n,at(d+16)-at(d))
			for side in [-1,1]:
				branch(marker,Vector3(11.6*side,-.3,0),Vector3(side*11.9,6.25,0),.24)
				bind(marker,Vector3(side*11.9,5.8,0),.25)
			pennants(marker,5.86,11.85)
			for side in [-1,1]:
				lantern(marker,Vector3(side*10.8,5.87,.82))
		"Wheel":
			var wheel := group(n,Vector3(9,5,0))
			for i in 12:
				var spoke := group(wheel,Vector3.ZERO)
				spoke.rotation.x = i*TAU/12
				for j in 3:
					var y := 5.04+j*.43
					var blade := branch(spoke,Vector3(-2.81,y,.08*j*j),Vector3(2.75+.13*sin(i+j),y,.08*j*j),.251,"wood")
					blade.scale.x = .52 # scale-ok: split timber half-round cross section
				for side in [-1,1]:
					branch(spoke,Vector3(side*2.5,0,0),Vector3(side*2.5,5.5,0),.188)
					bind(spoke,Vector3(side*2.5,4.65,0),.19)
					branch(spoke,Vector3(side*2.5,5.05,-1.38),Vector3(side*2.5,5.05,1.38),.206,"wood")
					peg(spoke,Vector3(side*2.71,5.04,.02))

			branch(n,Vector3(3.74,5,0),Vector3(16,5,0),.46)
			for x in [6.5,11.5]:
				branch(n,Vector3(x-.71,5,0),Vector3(x+.71,5,0),1.13,"wood")
				for j in 8:
					var angle := j*TAU/8
					peg(wheel,Vector3(x-9.72,.84*sin(angle),.84*cos(angle)))
			for x in [5.14,13.]:
				for side in [-1,1]:
					branch(n,Vector3(x,-.46,side*3.8),Vector3(x,5.28,0),.41)
				bind(n,Vector3(x,4.77,0),.52)
			lantern(n,Vector3(4.28,5.,0))
			spray(n,Vector3(9,.39,2.69),5.65)
			spray(n,Vector3(6.4,.37,2.21),2.74)
			spray(n,Vector3(8,.2,-1.84),5.6)
		"Finish":
			for side in [-1,1]:
				block(n,Vector3(side*12,3,0),Vector3(.32,7,.32),"wood")
			for i in range(-12,12):
				block(n,Vector3(i+.5,5.6,0),Vector3(1,.85,.1),"ffcf50" if i%2 else "903122")
		"Monarch":
			n.position.z -= 2
			web(n)
			var insect := group(n,Vector3(0,2.04,.15))
			insect.rotation = Vector3(.09,.28,-.17)
			block(insect,Vector3.ZERO,Vector3(.22,1.51,.26),"281519",true)
			block(insect,Vector3(0,.64,.1),Vector3(.36,.37,.33),"20151a",true)
			for side in [-1,1]:
				wing(insect,side,true)
				wing(insect,side,false)
				for j in 7:
					block(insect,Vector3(side*.066,.37-j*.108,.114),Vector3.ONE*.043,"fff2d2",true)
				rod(insect,Vector3(0,.7,.1),Vector3(side*.44,1.18,.1),.024,"251711")
				block(insect,Vector3(side*.44,1.18,.1),Vector3(.061,.121,.065),"24151a",true)

		_:
			for e in r.events:
				if e.at==d:
					n.position.x += e.x
					animal(n,kind,e.radius)
					break

func wing(insect: Node3D,side: int,fore: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := []
	for i in 49:
		var t := i/48.
		var angle := lerpf(-.18,1.39,t) if fore else lerpf(-1.58,.18,t)
		var span := 1.99+.93*sin(t*3.9) if fore else 1.42+.62*sin(t*PI)
		span *= .75+.25*pow(sin(PI*t),.3)
		var row := []
		for j in 13:
			var r := j/12.
			var p := Vector3(side*cos(angle),sin(angle),.22)*span*(.045+.955*r)
			p.z += (.23 if fore else -.08)+.125*sin(r*PI)+.018*cos(t*48.)
			p.y += .15 if fore else -.1
			row.append(p)
			if i>0 and j>0:
				quad(st,[last[j-1],last[j],row[j],row[j-1]],[Vector2(r-1./12,t-1./48),Vector2(r,t-1./48),Vector2(r,t),Vector2(r-1./12,t)])
		last = row
	st.generate_normals()
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://src/canals/monarch.gdshader")
	surface.set_shader_parameter("dust",load("res://assets/textures/noise.png"))
	put(insect,st.commit(),Vector3.ZERO).material_override = surface

func bridge(n: Node3D,p: Vector3) -> void:
	var frame := group(n,p)
	pennants(frame,7.16,7.9)
	for side in [-1,1]:
		for x in range(-12,13,4):
			branch(frame,Vector3(x,-.8,side*1.7),Vector3(x,7.5-.018*x*x,side*1.7),.25)
			bind(frame,Vector3(x,7.08-.018*x*x,side*1.7),.24)
			if x<12:
				branch(frame,Vector3(x,6.83-.018*x*x,side*1.7),Vector3(x+4,6.83-.018*(x+4)*(x+4),side*1.7),.12,"thread")
	for i in range(-24,25):
		branch(frame,Vector3(i*.5,5.-.0045*i*i,-2),Vector3(i*.5,5.-.0045*i*i,2),.27,"wood")

func web(n: Node3D) -> void:
	for side in [-1,1]:
		put(n,kit.mesh(&"foliage","broad_a"),Vector3(side*3,0,0))
		var stem := Vector3(3.69*side,0,0)
		branch(n,stem-Vector3.UP*.33,stem+Vector3.UP*6.75,.057,"leaf")
		block(n,stem+Vector3.UP*5.65,Vector3(.49,2.1,.47),"bark",true)
		for j in 34:
			var a := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var b := stem+Vector3.UP*(4.88+j*.046)
			rod(n,b+.13*a,b+.25*a+Vector3.UP*.093,.036,"thread")
		for j in 4:
			put(n,kit.mesh(&"foliage","broad_b"),Vector3(side*(3+j*.44),-.18,-.7-j*.85)).rotation.y = j*1.9
	var center := Vector3(0,2.24,0)
	for i in 10:
		var a := Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/10)
		var b := Vector3.RIGHT.rotated(Vector3.BACK,(i+1)*TAU/10)
		var anchor := Vector3(3.69*signf(a.x),clampf(2.24+a.y*2.42,.85,5.1),0.)
		a.y *= .69 if a.y<0. else 1.
		b.y *= .69 if b.y<0. else 1.
		silk(n,center,center+a*2.6)
		silk(n,center+a*2.6,anchor)
		for j in 4:
			var v := center+a*(j+1)*.65
			var w := center+b*(j+1)*.65
			var mid := (v+w)*.5-Vector3.UP*.039*(j+1)
			silk(n,v,mid)
			silk(n,mid,w)
			if (i+j)%3==0:
				var bead := .051+.039*cos(i*j+1.)*.7
				block(n,mid,Vector3(bead,bead*1.32,bead),"edffff",true)
				block(n,mid+Vector3(-.2,.28,.3)*bead,Vector3.ONE*bead*.35,"ffffff",true)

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
	if kind=="Fish":
		body.rotation.y = -.85
		var koi := block(body,Vector3.ZERO,Vector3(1.14,1.13,2.85),"bd4416",true)
		var scales := ShaderMaterial.new()
		scales.shader = preload("res://src/canals/scales.gdshader")
		koi.material_override = scales
		for side in [-1,1]:
			var eye := Vector3(side*.386,.21,.75)
			block(body,eye,Vector3.ONE*.28,"efa73b",true)
			block(body,eye+Vector3(side*.065,0,.054),Vector3.ONE*.22,"181328",true)
			block(body,eye+Vector3(side*.124,.056,.095),Vector3.ONE*.051,"fffce5",true)
			block(body,Vector3(side*.54,-.04,-.16),Vector3(.19,.51,1.01),"ff9618",true).rotation.y = -side*.65
			block(body,Vector3(0,side*.23,-1.55),Vector3(.15,.41,1.17),"eb751d",true).rotation.x = side*.55
		block(body,Vector3(0,.5,-.29),Vector3(.12,.54,1.37),"eb751d",true)
		return
	if kind=="Heron":
		# Long S-shaped neck, dark crown plumes and a split lance-like bill.
		for j in 12:
			var t := j/11.
			var pos := Vector3(3.7+10.*t,3.+7.*t-1.56*sin(TAU*t),0)
			block(body,pos,Vector3(2.7,2.+t*.55,1.8),"b5bfc4",true).rotation.z = .7
		block(body,Vector3(3.1,3.,0),Vector3(4.12,2.68,2.1),"dedfce",true)
		block(body,Vector3(3.2,3.83,0),Vector3(3.84,1.23,2.14),"26364a",true)
		for side in [-1,1]:
			var eye := Vector3(2.22,3.34,side*.97)
			block(body,eye,Vector3.ONE*.62,"f39927",true)
			block(body,eye+Vector3(-.09,-.04,.2*side),Vector3.ONE*.36,"142031",true)
			block(body,eye+Vector3(-.17,.018,.34*side),Vector3.ONE*.11,"ffffff",true)
			for j in 4:
				block(body,Vector3(5.18,4.16-j*.14,side*.58),Vector3(3.6,.21,.31),"293b52",true).rotation.z = .27-j*.043
		for j in 2:
			var bill := CylinderMesh.new()
			bill.top_radius = .48-j*.11
			bill.bottom_radius = .022
			bill.height = 3.6
			var beak := put(body,bill,Vector3(.99,1.47+j*.2,0),"ed9122" if j else "ac5419")
			beak.rotation.z = -.64+j*.068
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

func silk(n: Node3D,a: Vector3,b: Vector3) -> void:
	var last := a
	for j in range(1,5):
		var t := j*.25
		var p := a.lerp(b,t)-Vector3.UP*sin(t*PI)*.041
		rod(n,last,p,.019-.005*sin(t*PI),"c7e8f4")
		last = p
