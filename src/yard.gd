extends Node3D
## Seeded outdoor scenery. All interactable objects and territory rules live in the
## world controller. Distances are measured in the same small units as Pip.
const YARD_HALF := 120.0
const GRASS_SEED := 17345
# The starter trail is linked to an east crossing and two long neutral routes.
const TRAILS = [
	[Vector2(0,20),Vector2(0,-37),3.4],
	[Vector2(-18,-13),Vector2(16,-13),2.55],
	[Vector2(-17,-26),Vector2(14,-26),2.35],
	[Vector2(-14,-12),Vector2(-14,-26),1.7],
	[Vector2(8,-5),Vector2(18,-8),2.4],
	[Vector2(28,-15),Vector2(48,-15),2.5],
	[Vector2(42,-15),Vector2(34,-50),2.0],
	[Vector2(34,-50),Vector2(31,-99),2.0],
	[Vector2(0,-37),Vector2(-29,-99),2.0]
]
const PICKUP_CLEARINGS = [
	Vector2(-9,-14),Vector2(11,-14),Vector2(-3,-26),
	Vector2(-15,-26),Vector2(13,-26),Vector2(42,-15)
]
const SIGN_LOCATIONS = [Vector2(-4.8,0),Vector2(-17.2,-12),Vector2(13.1,-3.8),Vector2(35,-11.5),Vector2(1.4,-35),Vector2(33.7,-51)]
var rng := RandomNumberGenerator.new()
var bark := Color("#8c623f")
var wood_light := Color("#c7a373")

func _ready() -> void:
	rng.seed = GRASS_SEED
	_make_lighting()
	_make_ground()
	_make_horizon()
	_make_vegetation()
	_make_landmarks()
	_make_signposts()

func _make_lighting() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#6095c6")
	sky_material.sky_horizon_color = Color("#d0e5d5")
	sky_material.ground_bottom_color = Color("#66704c")
	sky_material.ground_horizon_color = Color("#d0e5d5")
	sky_material.sun_angle_max = 14.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b6c9ad")
	env.ambient_light_energy = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color("#cadbc1")
	env.fog_density = 0.0028
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-49, -37, 0)
	sun.light_color = Color("#ffe0a6")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)

func _material(col: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

func _mesh(parent: Node3D, shape: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	parent.add_child(node)
	node.position = pos
	return node

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, solid: bool = false) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var model := _mesh(parent, shape, mat, pos)
	if solid:
		var body := StaticBody3D.new()
		model.add_child(body)
		var collision := CollisionShape3D.new()
		var hitbox := BoxShape3D.new()
		hitbox.size = size
		collision.shape = hitbox
		body.add_child(collision)
	return model

func _ball(parent: Node3D, dimensions: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 24
	shape.rings = 12
	var model := _mesh(parent, shape, mat, pos)
	model.scale = dimensions
	return model

func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material, tip: float = -1.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius if tip < 0.0 else tip
	shape.height = a.distance_to(b)
	shape.radial_segments = 10
	var model := _mesh(parent, shape, mat, (a + b) * 0.5)
	var direction := (b - a).normalized()
	model.quaternion = Quaternion(Vector3.UP, direction)
	return model

func _cylinder_hit(parent: Node3D, pos: Vector3, radius: float, length: float) -> void:
	var body := StaticBody3D.new()
	parent.add_child(body)
	body.position = pos
	var collider := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = length
	collider.shape = shape
	body.add_child(collider)

func _box_hit(pos: Vector3, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = pos
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collider.shape = shape
	body.add_child(collider)

func _make_ground() -> void:
	# Fine moss, grit and softly edged desire paths are all evaluated in world
	# coordinates, so the terrain is seamless without a huge texture.
	var ground_shader := Shader.new()
	ground_shader.code = """
shader_type spatial;
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f*f*(3.0-2.0*f);
	return mix(mix(hash(i), hash(i+vec2(1,0)), u.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1)), u.x), u.y);
}
float segment_dist(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b-a;
	return length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0));
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p = world_pos.xz;
	float broad = noise(p*.14);
	float moss = noise(p*1.9);
	float grain = noise(p*18.0);
	float flecks = step(.81, noise(p*35.0));
	float d = segment_dist(p, vec2(0,20), vec2(0,-37))-3.4;
	d = min(d, length(p-vec2(0,-5))-5.8);
	d = min(d, length(p-vec2(8,-5))-4.5);
	d = min(d, segment_dist(p, vec2(-18,-13), vec2(16,-13))-2.55);
	d = min(d, segment_dist(p, vec2(-17,-26), vec2(14,-26))-2.35);
	d = min(d, segment_dist(p, vec2(-14,-12), vec2(-14,-26))-1.7);
	d = min(d, segment_dist(p, vec2(8,-5), vec2(18,-8))-2.4);
	d = min(d, segment_dist(p, vec2(28,-15), vec2(48,-15))-2.5);
	float neutral_d = segment_dist(p,vec2(42,-15),vec2(34,-50))-2.0;
	neutral_d = min(neutral_d,segment_dist(p,vec2(34,-50),vec2(31,-99))-2.0);
	neutral_d = min(neutral_d,segment_dist(p,vec2(0,-37),vec2(-29,-99))-2.0);
	d = min(d, neutral_d);
	float path = 1.0-smoothstep(-.5,.9,d+(moss-.5)*1.0);
	vec3 meadow = mix(vec3(.18,.27,.075),vec3(.37,.47,.16),broad*.65+moss*.35);
	vec3 trail = mix(vec3(.40,.25,.12),vec3(.62,.46,.27),broad*.55+moss*.45);
	vec3 neutral = mix(vec3(.37,.32,.21), vec3(.63,.56,.39), moss*.35+broad*.65);
	trail = mix(trail,neutral,1.0-smoothstep(-.5,1.0,neutral_d));
	vec3 ground_col = mix(meadow, trail, path);
	ALBEDO = ground_col * (.89+.22*grain) + flecks * .065;
	ROUGHNESS = .98;
}
"""
	var material := ShaderMaterial.new()
	material.shader = ground_shader
	var ground := StaticBody3D.new()
	ground.name = "YardGround"
	add_child(ground)
	var plane := PlaneMesh.new()
	plane.size = Vector2(YARD_HALF * 2.0, YARD_HALF * 2.0)
	_mesh(ground, plane, material, Vector3.ZERO)
	var collision := CollisionShape3D.new()
	var hitbox := BoxShape3D.new()
	hitbox.size = Vector3(YARD_HALF * 2.0, 1.0, YARD_HALF * 2.0)
	collision.shape = hitbox
	collision.position.y = -0.5
	ground.add_child(collision)

func _path_clear(x: float, z: float, margin: float = 0.0) -> bool:
	var p := Vector2(x, z)
	# Keep the pool, its banks and the approach to the ferry in view.
	if Vector2((x+25.0)/6.6,(z+17.0)/8.2).length() < 1.0:
		return true
	if absf(x+19.5) < 5.0 and absf(z+13.0) < 6.0:
		return true
	for trail in TRAILS:
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(p, trail[0], trail[1])
		if p.distance_to(nearest) < float(trail[2])+1.0+margin:
			return true
	if absf(x-32.5) < 1.5+margin and z > -35.0 and z < 2.0:
		return true
	if p.distance_to(Vector2(0,-5)) < 6.3 + margin or p.distance_to(Vector2(8,-5)) < 5.0 + margin:
		return true
	for pickup in PICKUP_CLEARINGS:
		if p.distance_to(pickup) < 3.2 + margin:
			return true
	for sign in SIGN_LOCATIONS:
		if p.distance_to(sign) < 2.5 + margin:
			return true
	# The race strip is 5.6 wide. Margin lets curved tips stay off every lane.
	var ellipse_radius := Vector2((x-18.0)/12.0, (z+18.0)/10.0).length()
	if absf(ellipse_radius-1.0) < 0.40 + margin*0.1:
		return true
	return false

func _blade() -> ArrayMesh:
	# Two faceted surfaces meet at a shallow raised central rib.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := 0.25
	var levels := [0.0, 0.32, 0.63, 0.84, 1.0]
	for i in range(4):
		var t0: float = levels[i]
		var t1: float = levels[i+1]
		for side in [-1.0, 1.0]:
			var a := Vector3(side*edge*(1.0-t0), t0, 0.44*t0*t0)
			var b := Vector3(side*edge*(1.0-t1), t1, 0.44*t1*t1)
			var rib0 := Vector3(0, t0, 0.44*t0*t0-0.035*(1.0-t0))
			var rib1 := Vector3(0, t1, 0.44*t1*t1-0.035*(1.0-t1))
			var verts: Array[Vector3] = [a, b, rib0]
			if i < 3:
				verts.append_array([rib0, b, rib1])
			if side < 0.0:
				verts.reverse()
			for v in verts:
				var color := Color("#526e21").lerp(Color("#aade54"), pow(v.y,0.55))
				if absf(v.x) < 0.005:
					color = color.lightened(0.06)
				tool.set_color(color)
				tool.add_vertex(v)
	tool.generate_normals()
	return tool.commit()

func _grass_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float wave = sin(TIME*1.7+MODEL_MATRIX[3].x*.29+MODEL_MATRIX[3].z*.21);
	VERTEX.x += wave * VERTEX.y*VERTEX.y*.08;
	VERTEX.z += sin(TIME*1.2+MODEL_MATRIX[3].z*.24)*VERTEX.y*VERTEX.y*.04;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .78;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _instances(shape: Mesh, mat: Material, transforms: Array[Transform3D], colors: Array[Color], shadow: bool) -> void:
	if transforms.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = shape
	batch.instance_count = transforms.size()
	for i in range(transforms.size()):
		batch.set_instance_transform(i, transforms[i])
		batch.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = mat
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _grass_batch(center: Vector2, dimensions: Vector2, number: int, near: bool, shape: Mesh, material: Material) -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for _i in range(number):
		var p := center + Vector2(rng.randf_range(-dimensions.x/2.0, dimensions.x/2.0), rng.randf_range(-dimensions.y/2.0, dimensions.y/2.0))
		if _path_clear(p.x, p.y):
			continue
		if not near and p.x > -36 and p.x < 36 and p.y > -43 and p.y < 27:
			continue
		var height := rng.randf_range(1.7,4.8) if near else rng.randf_range(3.4,8.5)
		var ellipse_radius := Vector2((p.x-18.0)/12.0,(p.y+18.0)/10.0).length()
		if ellipse_radius < 0.6 or absf(ellipse_radius-1.0) < 0.65:
			height = minf(height,2.6)
		var width := rng.randf_range(0.65,1.8) if near else rng.randf_range(1.5,3.2)
		var b := Basis(Vector3.UP, rng.randf_range(0,TAU)).scaled(Vector3(width,height,width))
		transforms.append(Transform3D(b, Vector3(p.x, 0, p.y)))
		colors.append(Color(rng.randf_range(0.64,1.0),rng.randf_range(0.83,1.0),rng.randf_range(0.6,0.9)))
	_instances(shape, material, transforms, colors, near)

func _make_vegetation() -> void:
	var grass := _blade()
	var grass_mat := _grass_material()
	# Chunked batches let Godot cull most of the distant greenery.
	for z in range(-40, 25, 16):
		for x in range(-32, 33, 16):
			_grass_batch(Vector2(x+8,z+8),Vector2(16,16),260,true,grass,grass_mat)
	for z in range(-100, 101, 28):
		for x in range(-100, 101, 28):
			_grass_batch(Vector2(x,z),Vector2(28,28),150,false,grass,grass_mat)
	_make_clover()
	_make_pebbles()
	for p in [Vector3(-8,0,4), Vector3(13,0,2), Vector3(-19,0,-18), Vector3(-6,0,-33), Vector3(30,0,-34), Vector3(36,0,2), Vector3(-33,0,-8)]:
		_flower(p, rng.randf_range(5.5,9.5))

func _make_clover() -> void:
	var leaf := SphereMesh.new()
	leaf.radius = 0.5
	leaf.height = 1.0
	leaf.radial_segments = 12
	leaf.rings = 6
	var leaf_mat := _material(Color.WHITE)
	leaf_mat.vertex_color_use_as_albedo = true
	var stem := CylinderMesh.new()
	stem.top_radius = 0.08
	stem.bottom_radius = 0.1
	stem.height = 1.0
	stem.radial_segments = 5
	var stem_mat := _material(Color("#5c8a36"))
	var leaves: Array[Transform3D] = []
	var leaf_colors: Array[Color] = []
	var stems: Array[Transform3D] = []
	var stem_colors: Array[Color] = []
	for _i in range(220):
		var x := rng.randf_range(-40,40)
		var z := rng.randf_range(-44,30)
		if _path_clear(x,z,0.8):
			continue
		var h := rng.randf_range(1.2,3.8)
		var center := Vector3(x,h,z)
		stems.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1,h,1)), center-Vector3.UP*h*0.5))
		stem_colors.append(Color.WHITE)
		var offset := rng.randf_range(0,TAU)
		for j in range(3):
			var a := offset+float(j)*TAU/3.0
			var radial := Vector3(cos(a),0,sin(a))
			var w := rng.randf_range(0.9,1.55)
			var b := Basis(Vector3.UP,-a).scaled(Vector3(w,0.13,w*0.82))
			leaves.append(Transform3D(b,center+radial*w*0.35))
			leaf_colors.append(Color("#64963c").lerp(Color("#9fc65c"),rng.randf()))
	_instances(stem,stem_mat,stems,stem_colors,false)
	_instances(leaf,leaf_mat,leaves,leaf_colors,true)

func _make_pebbles() -> void:
	var pebble := SphereMesh.new()
	pebble.radius = 0.5
	pebble.height = 1.0
	pebble.radial_segments = 7
	pebble.rings = 4
	var mat := _material(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for _i in range(1000):
		var p := Vector3(rng.randf_range(-40,40),0.035,rng.randf_range(-45,30))
		var radius := rng.randf_range(0.05,0.26)
		var b := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(radius, radius*0.45, radius*0.75))
		transforms.append(Transform3D(b,p))
		colors.append(Color("#786044").lerp(Color("#c3af89"),rng.randf()))
	_instances(pebble,mat,transforms,colors,false)

func _flower(pos: Vector3, height: float) -> void:
	var plant := Node3D.new()
	add_child(plant)
	plant.position = pos
	var green := _material(Color("#538638"))
	var tip := Vector3(0.7,height,0)
	_rod(plant,Vector3.ZERO,Vector3(0.15,height*0.5,0),0.14,green,0.1)
	_rod(plant,Vector3(0.15,height*0.5,0),tip,0.1,green,0.08)
	_ball(plant,Vector3(2.0,0.25,0.85),Vector3(0.7,height*0.38,0),green).rotation.z = 0.30
	var white := _material(Color("#fff4d8"))
	var gold := _material(Color("#e5b33c"))
	for i in range(10):
		var a := i*TAU/10.0
		var petal := _ball(plant,Vector3(1.6,0.30,0.67),tip+Vector3(cos(a)*1.3,0.02,sin(a)*1.3),white)
		petal.rotation.y = -a
	_ball(plant,Vector3(1.35,0.55,1.35),tip+Vector3.UP*0.13,gold)

func _make_horizon() -> void:
	# Wooden fence and the house are several dozen ant-heights away.
	var fence_dark := _material(Color("#715740"))
	for side in [-1,1]:
		_box_hit(Vector3(side*112.0,10.0,0),Vector3(1.3,20.0,224.0))
		_box(self,Vector3(2.5,2.0,224),Vector3(side*113,5.5,0),fence_dark)
		_box(self,Vector3(2.5,2.0,224),Vector3(side*113,13,0),fence_dark)
		for i in range(33):
			var col := Color("#ae8258").lerp(Color("#d2ae7a"),rng.randf())
			var plank := _box(self,Vector3(1.1,rng.randf_range(18,21),6.6),Vector3(side*112.0,9.3,-108.0+i*6.6),_material(col))
			plank.rotation.x = rng.randf_range(-0.014,0.014)
	_box_hit(Vector3(0,10.0,112.0),Vector3(224.0,20.0,1.3))
	for i in range(34):
		var x: float = -110.0+i*6.6
		var plank := _box(self,Vector3(6.5,rng.randf_range(18,22),1.1),Vector3(x,9.5,112),_material(Color("#b28a5f").lerp(Color("#d9bf87"),rng.randf())))
		plank.rotation.z = rng.randf_range(-0.014,0.014)
	var plaster := _material(Color("#ddd1a8"))
	_box(self,Vector3(116,42,13),Vector3(0,21,-112),plaster,true)
	_box(self,Vector3(118,1.5,15),Vector3(0,41.7,-110),_material(Color("#795a42")))
	# Wood trim and deep shadow define a garage door and a larger house entry.
	var dark := _material(Color("#5c5246"))
	var cream := _material(Color("#eae0c7"))
	_box(self,Vector3(36,24,0.55),Vector3(31,12,-105),dark)
	for i in range(12):
		_box(self,Vector3(35.6,0.18,0.7),Vector3(31,i*2.0+0.85,-104.7),cream)
	_box(self,Vector3(16,30,0.55),Vector3(-29,15,-105),_material(Color("#786d56")))
	_box(self,Vector3(17,0.8,1.2),Vector3(-29,30.5,-104.9),cream)
	for x in [-48.0,-8.0]:
		_box(self,Vector3(11,11,0.45),Vector3(x,29,-105),_material(Color("#809caa")))
		_box(self,Vector3(0.6,11,0.6),Vector3(x,29,-104.7),cream)
		_box(self,Vector3(11,0.6,0.6),Vector3(x,29,-104.7),cream)

func _make_landmarks() -> void:
	# Scenery stays clear of the race ellipse and the starter paths.
	var clay := _material(Color("#b87044"))
	var rim := _material(Color("#d18a57"))
	var dirt := _material(Color("#5c4830"))
	var pot := Node3D.new()
	add_child(pot)
	pot.position = Vector3(-39,0,10)
	_cylinder_hit(pot,Vector3.UP*6.5,9.0,13.0)
	var vase := CylinderMesh.new()
	vase.bottom_radius = 7.0
	vase.top_radius = 10.0
	vase.height = 13.0
	vase.radial_segments = 32
	_mesh(pot,vase,clay,Vector3.UP*6.5)
	var lip := CylinderMesh.new()
	lip.bottom_radius = 10.1
	lip.top_radius = 10.25
	lip.height = 1.6
	lip.radial_segments = 32
	_mesh(pot,lip,rim,Vector3.UP*12.3)
	var soil := CylinderMesh.new()
	soil.top_radius = 9.4
	soil.bottom_radius = 9.4
	soil.height = 0.15
	soil.radial_segments = 32
	_mesh(pot,soil,dirt,Vector3.UP*13.15)
	# Puddle, rim and a few smooth stones sell the tiny scale.
	var puddle := CylinderMesh.new()
	puddle.top_radius = 1.0
	puddle.bottom_radius = 1.0
	puddle.height = 0.025
	puddle.radial_segments = 48
	var water := _mesh(self,puddle,_material(Color("#789e9a"),0.20),Vector3(-25,0.025,-17))
	water.scale = Vector3(5.2,1.0,7.0)
	var stone_mat := _material(Color("#a39480"))
	for i in range(7):
		var angle := float(i)*TAU/7.0
		_ball(self,Vector3(1.2,0.45,0.8),Vector3(-25+cos(angle)*5.2,0.18,-17+sin(angle)*7.0),stone_mat)
	_icecream()
	_soda_can()

func _icecream() -> void:
	var cone := Node3D.new()
	add_child(cone)
	cone.position = Vector3(-25,3.4,-34)
	cone.rotation_degrees = Vector3(0,22,73)
	_cylinder_hit(cone,Vector3.ZERO,2.25,10.0)
	_cylinder_hit(cone,Vector3.UP*5.25,3.4,3.5)
	var shape := CylinderMesh.new()
	shape.top_radius = 3.4
	shape.bottom_radius = 0.10
	shape.height = 10.0
	shape.radial_segments = 28
	var mat := _material(Color("#c8914f"))
	_mesh(cone,shape,mat,Vector3.ZERO)
	# Rounded crossed ridges give the waffle cone a readable hand-built texture.
	var toasted := _material(Color("#9b633c"))
	for side in [-1,1]:
		for j in range(7):
			for i in range(8):
				var f0: float = i/8.0
				var f1: float = (i+1)/8.0
				var a0: float = j*TAU/7.0+float(side)*f0*TAU*0.6
				var a1: float = j*TAU/7.0+float(side)*f1*TAU*0.6
				var r0 := 0.15+3.25*f0
				var r1 := 0.15+3.25*f1
				_rod(cone,Vector3(cos(a0)*r0,-5+f0*10,sin(a0)*r0),Vector3(cos(a1)*r1,-5+f1*10,sin(a1)*r1),0.065,toasted)
	var pink := _material(Color("#dd8e8c"),0.72)
	_ball(cone,Vector3(7.5,6.5,7.0),Vector3.UP*5.4,pink)
	_ball(cone,Vector3(6.2,2.9,6.4),Vector3.UP*3.6,pink)

func _soda_can() -> void:
	var can := Node3D.new()
	add_child(can)
	can.position = Vector3(29,4.6,-37)
	can.rotation_degrees = Vector3(2,17,82)
	_cylinder_hit(can,Vector3.ZERO,3.65,12.0)
	var red := _material(Color("#b95039"),0.35)
	var metal := _material(Color("#c9c5b5"),0.32)
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 3.6
	cylinder.bottom_radius = 3.6
	cylinder.height = 12
	cylinder.radial_segments = 32
	_mesh(can,cylinder,red,Vector3.ZERO)
	for side in [-1,1]:
		var end := CylinderMesh.new()
		end.top_radius = 3.7
		end.bottom_radius = 3.7
		end.height = 0.35
		end.radial_segments = 32
		_mesh(can,end,metal,Vector3(0,side*5.88,0))
	# Decorative cream outlines, no borrowed product marks.
	var paint := _material(Color("#f5d4a1"),0.45)
	for i in range(8):
		var stripe := 0.6*float(i)-2.1
		_rod(can,Vector3(-2.25,stripe,2.83),Vector3(2.3,stripe+1.7,2.83),0.085,paint)


func _make_signposts() -> void:
	# Small route markers work from the low player camera, and do not collide
	# with ant characters or the cart. White trail stones identify neutral paths.
	_signpost(SIGN_LOCATIONS[0], "CLOVER\nCOMMONS", 0.30, Color("#e1bd65"))
	_signpost(SIGN_LOCATIONS[1], "PICNIC\nTRAIL", 0.12, Color("#e7c47d"))
	_signpost(SIGN_LOCATIONS[2], "RACE\nGROUNDS", 0.25, Color("#efcf75"))
	_signpost(SIGN_LOCATIONS[3], "EAST TRAIL\nTO GARAGE", -0.65, Color("#d0e4d6"))
	_signpost(SIGN_LOCATIONS[4], "NEUTRAL PATH\nHOUSE", 0.08, Color("#d0e4d6"))
	_signpost(SIGN_LOCATIONS[5], "NEUTRAL PATH\nGARAGE", 0.0, Color("#d0e4d6"))
	var chalk := _material(Color("#ddd6b4"))
	for i in range(8):
		# The initial eastern border has a gap at the trail entrance.
		var z := -32.0+float(i)*5.1
		if z > -20.0 and z < -10.0:
			continue
		_ball(self,Vector3(0.72,0.46,0.63),Vector3(32.5,0.14,z),chalk)
	for j in range(6,9):
		var start: Vector2 = TRAILS[j][0]
		var finish: Vector2 = TRAILS[j][1]
		var perpendicular := (finish-start).normalized().orthogonal()*1.7
		for i in range(1,13):
			var p := start.lerp(finish,float(i)/13.0)
			for side in [-1,1]:
				var point: Vector2 = p+perpendicular*float(side)
				_ball(self,Vector3(0.4,0.2,0.36),Vector3(point.x,0.09,point.y),chalk)

func _signpost(pos: Vector2, text: String, yaw: float, trim: Color) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(pos.x,0,pos.y)
	root.rotation.y = yaw
	_box(root,Vector3(0.22,2.45,0.22),Vector3(0,1.225,-0.09),_material(Color("#886344")))
	_box(root,Vector3(2.65,1.02,0.17),Vector3(0,2.10,0),_material(trim))
	_box(root,Vector3(2.54,0.91,0.20),Vector3(0,2.10,0.018),_material(Color("#654936")))
	for side in [-1.0,1.0]:
		var label := Label3D.new()
		label.text = text
		label.font_size = 46
		label.pixel_size = 0.0075
		label.modulate = Color("#fff0c6")
		label.outline_size = 3
		label.outline_modulate = Color("#392b20")
		root.add_child(label)
		label.position = Vector3(0,2.1,0.135*side)
		label.rotation.y = 0.0 if side>0 else PI
