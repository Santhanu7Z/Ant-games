extends MultiMeshInstance3D
## Hundreds of rank-and-file ants in one draw call: the same models, clips and materials
## as the soldiers who act in front of them, skinned in the vertex shader from baked poses.
## Move this node to march the whole block; it faces its own -Z. The gait follows the
## distance it covers, so nobody slides.
const Library = preload("res://src/characters/ant_library.gd")
const COLONY := ["fire", "carpenter", "leafcutter", "weaver", "trapjaw"]
## "worker" is a leafcutter at work: no spear, arms raised under a load.
const LOAD_BONES := ["arm", "hand", "fing", "thumb", "low"]
const ROOM := 1.2
## Clips baked for a crowd, in the order the shader reads them.
const CLIPS := [&"idle", &"walk", &"run", &"attack", &"celebrate", &"mourn", &"fall", &"hurt"]
const FRAMES := 24
const SKIN := """
uniform sampler2D poses : filter_nearest, repeat_disable;
uniform vec4 spans[8]; // seconds per clip
uniform sampler2D ground : filter_linear, repeat_disable;
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);
instance uniform vec4 crowd_a = vec4(0.0); // clock, march, fight, cheer
instance uniform vec4 crowd_b = vec4(0.0); // bow, strides walked, strides run, how much of a run

void crowd_bone(int bone, int row, float w, inout vec4 a, inout vec4 b, inout vec4 c) {
	a += texelFetch(poses, ivec2(bone * 3, row), 0) * w;
	b += texelFetch(poses, ivec2(bone * 3 + 1, row), 0) * w;
	c += texelFetch(poses, ivec2(bone * 3 + 2, row), 0) * w;
}

void crowd_clip(int clip, float phase, float share, vec4 bones, vec4 weights, inout vec4 a, inout vec4 b, inout vec4 c) {
	if (share < 0.01) {
		return;
	}
	float at = clamp(phase, 0.0, 1.0) * float(FRAMES_LAST);
	int row = min(int(at), FRAMES_LAST - 1);
	float mid = at - float(row);
	row += clip * (FRAMES_LAST + 1);
	for (int i = 0; i < 4; i++) {
		if (weights[i] > 0.004) {
			int bone = int(bones[i] + 0.5);
			crowd_bone(bone, row, share * weights[i] * (1.0 - mid), a, b, c);
			crowd_bone(bone, row + 1, share * weights[i] * mid, a, b, c);
		}
	}
}

void crowd_pose(inout vec3 v, inout vec3 n, vec4 bones, vec4 weights, vec4 who, mat4 model) {
	float t = crowd_a.x;
	// who.w: 0 stands, 0.5 and over lies there from the start, between falls at its own moment.
	float since = t - who.w * 40.0;
	float down = who.w >= 0.5 ? 1.0 : (who.w > 0.001 ? smoothstep(0.0, 0.12, since) : 0.0);
	float going = who.w >= 0.5 ? 1.0 : clamp(since / spans[6].x, 0.0, 1.0);
	float cheer = min(1.0, crowd_a.w * 1.4), bow = min(1.0, crowd_b.x);
	// Each ant makes up its own mind when to strike, and how hard to join in.
	float still = 1.0 - down;
	// Below 0 is the one who wins at that moment: he has nobody left to hit.
	float won = who.w < -0.001 ? smoothstep(0.7, 1.1, t + who.w * 40.0) : 0.0;
	cheer = max(cheer, won * min(1.0, crowd_a.z));
	float w_fight = min(1.0, crowd_a.z) * still * (1.0 - won);
	still -= w_fight;
	float w_cheer = cheer * still * max(won, step(0.12, who.y));
	still -= w_cheer;
	float w_bow = bow * still;
	still -= w_bow;
	float w_move = crowd_a.y * still;
	still -= w_move;
	vec4 a = vec4(0.0), b = vec4(0.0), c = vec4(0.0);
	float pace = 0.92 + 0.16 * who.y;
	float lean = 0.0, step_z = 0.0;
	float swing = fract(t / (spans[3].x * (1.15 + 0.7 * who.y)) + who.x) * (1.15 + 0.7 * who.y);
	crowd_clip(0, fract(t * pace / spans[0].x + who.x), still, bones, weights, a, b, c);
	crowd_clip(1, fract(crowd_b.y + who.x), w_move * (1.0 - crowd_b.w), bones, weights, a, b, c);
	crowd_clip(2, fract(crowd_b.z + who.x), w_move * crowd_b.w, bones, weights, a, b, c);
	// Hand to hand (fight over 1) they take turns: one strikes while the other reels.
	if (crowd_a.z > 1.0) {
		float beat = fract(t / 1.25 + who.x) * 1.25;
		float struck = smoothstep(0.66, 0.74, beat) * (1.0 - smoothstep(1.02, 1.22, beat));
		// The weapon is never put up: on guard, out with it and held out, back on guard.
		float thrust = mix(0.10, 0.20, smoothstep(0.12, 0.24, beat)) + 0.17 * smoothstep(0.24, 0.55, beat);
		thrust = mix(thrust, 0.10, smoothstep(0.55, 0.72, beat));
		crowd_clip(3, thrust / spans[3].x, w_fight * (1.0 - struck), bones, weights, a, b, c);
		crowd_clip(7, (beat - 0.66) / spans[7].x, w_fight * struck, bones, weights, a, b, c);
		// In with the blow, back from the answer. Local -z is forward.
		float reel = smoothstep(0.80, 0.92, beat) * (1.0 - smoothstep(1.0, 1.25, beat));
		lean = w_fight * 0.34 * reel;
		step_z = w_fight * (0.42 * reel - 0.45 * smoothstep(0.10, 0.28, beat) * (1.0 - smoothstep(0.42, 0.70, beat)));
	} else {
		crowd_clip(3, swing, w_fight, bones, weights, a, b, c);
	}
	crowd_clip(4, fract(t * pace / spans[4].x + who.x), w_cheer, bones, weights, a, b, c);
	crowd_clip(5, fract(t * pace / spans[5].x + who.x), w_bow, bones, weights, a, b, c);
	crowd_clip(6, going, down, bones, weights, a, b, c);
	vec4 p = vec4(v, 1.0);
	v = vec3(dot(a, p), dot(b, p), dot(c, p));
	n = normalize(vec3(dot(a.xyz, n), dot(b.xyz, n), dot(c.xyz, n)));
	if (lean > 0.0 || step_z != 0.0) {
		mat2 back = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean)));
		v.yz = back * v.yz;
		n.yz = back * n.yz;
		v.z += step_z;
	}
	float rise = texture(ground, (model[3].xz - area.xy) / area.zw).r;
	v += inverse(mat3(model)) * vec3(0.0, rise, 0.0);
}
"""
static var _kits: Dictionary = {}      # colony -> {mesh, stride, run, materials}
static var _shaders: Dictionary = {}
static var _slots: Array[String] = []
var _terrain
var _kit: Dictionary
var _last := Vector3.INF
var _then := 0.0
var _walked := 0.0
var _ran := 0.0
var _pace := 0.0

## One of the character shaders, taught to pose itself.
static func _shader(source: Shader) -> Shader:
	if not _shaders.has(source):
		var code := source.code
		var call := "\tcrowd_pose(VERTEX, NORMAL, CUSTOM1, CUSTOM2, INSTANCE_CUSTOM, MODEL_MATRIX);\n"
		var skin := SKIN.replace("FRAMES_LAST", str(FRAMES))
		if code.contains("void vertex() {"):
			code = code.replace("void vertex() {", skin + "\nvoid vertex() {\n" + call)
		else:
			code = code.replace("void fragment() {", skin + "\nvoid vertex() {\n" + call + "}\n\nvoid fragment() {")
		# One node draws all these shaders, so each per-instance value needs one slot in all of them.
		var find := RegEx.create_from_string("instance uniform (\\w+) (\\w+)( : ([^=;]+?))? =")
		for hit in find.search_all(code):
			var name := hit.get_string(2)
			if name not in _slots:
				_slots.append(name)
			var hint := (hit.get_string(4) + ", ") if hit.get_string(4) != "" else ""
			code = code.replace(hit.get_string(), "instance uniform %s %s : %sinstance_index(%d) =" % [hit.get_string(1), name, hint, _slots.find(name)])
		var made := Shader.new()
		made.code = code
		_shaders[source] = made
	return _shaders[source]

static func kit(colony: String) -> Dictionary:
	if _kits.has(colony):
		return _kits[colony]
	var role := "soldier_" + colony if colony != "worker" else "worker_leafcutter"
	var info: Dictionary = Library.table()[role]
	var body: Node3D = Library.scene(role).instantiate()
	var bones: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	var parts: Array = body.find_children("*", "MeshInstance3D", true, false)
	var spans: Array[Vector4] = []
	var poses := _bake(bones, player, parts[0].skin, spans, colony == "worker")
	var mesh := ArrayMesh.new()
	var materials: Array[ShaderMaterial] = []
	for part: MeshInstance3D in parts:
		var plain: ShaderMaterial
		match str(part.name):
			"Eyes": plain = Library.material("ant_eye")
			"Mouth": plain = Library.material("ant_mouth")
			_: plain = Library.material("ant", info.skin)
		var mat: ShaderMaterial = plain.duplicate()
		mat.shader = _shader(plain.shader)
		mat.set_shader_parameter("poses", poses)
		mat.set_shader_parameter("spans", spans)
		materials.append(mat)
		_copy(part.mesh, mesh, mat)
	body.free()
	_kits[colony] = {"mesh": mesh, "stride": float(info.stride[0]), "run": float(info.stride[1]), "materials": materials, "eye": info.get("eye", {}), "iris": info.iris}
	return _kits[colony]

## Every clip as rows of 3x4 bone matrices.
static func _bake(bones: Skeleton3D, player: AnimationPlayer, skin: Skin, spans: Array[Vector4], loaded: bool) -> ImageTexture:
	var count := skin.get_bind_count()
	var image := Image.create(count * 3, CLIPS.size() * (FRAMES + 1), false, Image.FORMAT_RGBAF)
	for c in CLIPS.size():
		var clip := player.get_animation(CLIPS[c])
		spans.append(Vector4(clip.length, 0, 0, 0))
		for f in range(FRAMES + 1):
			var t := clip.length * f / FRAMES
			bones.reset_bone_poses()
			_strike(bones, clip, t, false)
			if loaded and c < 3:
				var carry := player.get_animation(&"carry")
				_strike(bones, carry, carry.length * f / FRAMES, true)
			# The skeleton is not in the scene, where Godot 4.3 never refreshes its global poses:
			# asking for those gives the first pose for every frame of every clip.
			var whole: Array[Transform3D] = []
			for bone in bones.get_bone_count():
				var up := bones.get_bone_parent(bone)
				var here := bones.get_bone_pose(bone)
				whole.append(whole[up] * here if up >= 0 else here)
			for i in count:
				var bone := skin.get_bind_bone(i)
				if bone < 0:
					bone = bones.find_bone(skin.get_bind_name(i))
				var m := whole[bone] * skin.get_bind_pose(i)
				for r in 3:
					image.set_pixel(i * 3 + r, c * (FRAMES + 1) + f, Color(m.basis.x[r], m.basis.y[r], m.basis.z[r], m.origin[r]))
	return ImageTexture.create_from_image(image)

static func _strike(bones: Skeleton3D, clip: Animation, t: float, arms_only: bool) -> void:
	for k in clip.get_track_count():
		var name := clip.track_get_path(k).get_concatenated_subnames()
		var bone := bones.find_bone(name)
		if bone < 0 or (arms_only and not LOAD_BONES.any(func(part): return name.begins_with(part))):
			continue
		match clip.track_get_type(k):
			Animation.TYPE_ROTATION_3D: bones.set_bone_pose_rotation(bone, clip.rotation_track_interpolate(k, t))
			Animation.TYPE_POSITION_3D: bones.set_bone_pose_position(bone, clip.position_track_interpolate(k, t))

## The model's surface with its bones moved to custom channels, detail levels included.
static func _copy(from: ArrayMesh, to: ArrayMesh, mat: Material) -> void:
	for i in from.get_surface_count():
		var arrays := from.surface_get_arrays(i)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var points: int = arrays[Mesh.ARRAY_VERTEX].size()
		var which := PackedFloat32Array(Array(arrays[Mesh.ARRAY_BONES]))
		var share: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		arrays[Mesh.ARRAY_BONES] = null
		arrays[Mesh.ARRAY_WEIGHTS] = null
		arrays[Mesh.ARRAY_CUSTOM1] = which
		arrays[Mesh.ARRAY_CUSTOM2] = share
		var flags := from.surface_get_format(i) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
		var lods := {}
		var stored: Array = from.get("_surfaces")[i].get("lods", [])
		for k in range(0, stored.size(), 2):
			lods[stored[k]] = _corners(stored[k + 1], points > 65536)
		to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lods, flags)
		to.surface_set_material(to.get_surface_count() - 1, mat)

static func _corners(bytes: PackedByteArray, wide: bool) -> PackedInt32Array:
	if wide:
		return bytes.to_int32_array()
	var out := PackedInt32Array()
	out.resize(bytes.size() / 2)
	for k in out.size():
		out[k] = bytes.decode_u16(k * 2)
	return out

## A block of columns x ranks. `loose` scatters them; `lying` drops that fraction.
func form(colony: String, columns: int, ranks: int, spacing: float = 0.85, loose: float = 0.12, chaos: float = 0.06, seed_: int = 1, lying: float = 0.0) -> MultiMeshInstance3D:
	# Shoulder room. The block keeps its footprint; fewer ants fill it.
	if spacing < ROOM:
		columns = maxi(2, roundi(columns * spacing / ROOM))
		ranks = maxi(2, roundi(ranks * spacing / ROOM))
		spacing = ROOM
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	_kit = kit(colony)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _kit.mesh
	mm.instance_count = columns * ranks
	for i in range(mm.instance_count):
		var place := Vector3((i % columns - (columns - 1) * 0.5) * spacing, 0, (i / columns) * spacing)
		place += Vector3(rng.randf_range(-loose, loose), 0, rng.randf_range(-loose, loose))
		var size := rng.randf_range(0.95, 1.05)
		var turn := Basis(Vector3.UP, rng.randf_range(-chaos, chaos))
		var down := rng.randf() < lying
		if down:
			turn = Basis(Vector3.UP, rng.randf_range(0, TAU))
		mm.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * size), place)) # scale-ok: no two ants are quite the same height
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), 1.0 if down else 0.0))
	_dress(mm, AABB(Vector3(-columns * spacing, -1, -3), Vector3(columns * spacing * 2.0, 5, ranks * spacing + 6)))
	return self

## One side of a melee: `spots` are [place, yaw, phase, when one of them falls or 0, whether it is the second].
func duels(colony: String, spots: Array, second: bool, seed_: int = 1) -> MultiMeshInstance3D:
	_kit = kit(colony)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _kit.mesh
	mm.instance_count = spots.size()
	var box := AABB()
	for i in spots.size():
		var spot: Array = spots[i]
		var turn := Basis(Vector3.UP, spot[1] + (PI if second else 0.0))
		var place: Vector3 = spot[0] + turn.z * 1.05
		var falls: bool = spot[3] > 0.0 and spot[4] == second
		mm.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * rng.randf_range(0.95, 1.05)), place)) # scale-ok: no two ants are quite the same height
		mm.set_instance_custom_data(i, Color(fposmod(spot[2] + (0.5 if second else 0.0), 1.0), rng.randf(), rng.randf(), (spot[3] if falls else -spot[3]) / 40.0))
		box = box.expand(place) if i > 0 else AABB(place, Vector3.ZERO)
	_dress(mm, box.grow(5.0))
	return self

func _dress(mm: MultiMesh, box: AABB) -> void:
	multimesh = mm
	set_instance_shader_parameter(&"iris_size", _kit.iris)
	if _kit.eye.has("r"):
		var e: Dictionary = _kit.eye
		set_instance_shader_parameter(&"lids", Vector4(e.up, e.slant, e.dn, e.slant))
		set_instance_shader_parameter(&"socket", Vector4(e.r, e.side, 0.0, 0.0))
	custom_aabb = box

## Stand every ant on the terrain, wherever the block goes.
func follow(terrain) -> void:
	var level: Variant = terrain.get("base")
	position.y = level if level != null else 0.0
	_terrain = terrain
	_stand()

## The materials are shared by every block of a colony, and the shot being shown has the say.
func _stand() -> void:
	if _kit.get("stands") == _terrain:
		return
	_kit["stands"] = _terrain
	var a: Rect2 = _terrain.AREA
	for mat: ShaderMaterial in _kit.materials:
		mat.set_shader_parameter("ground", _terrain.texture)
		mat.set_shader_parameter("area", Vector4(a.position.x, a.position.y, a.size.x, a.size.y))

func drive(clock: float, march: float = 0.0, fight: float = 0.0, cheer: float = 0.0, bow: float = 0.0) -> void:
	if _terrain != null:
		_stand()
	for child in get_children():
		if _terrain != null and child is Node3D and child.has_meta("grounded"):
			var p: Vector3 = child.global_position
			child.position.y = _terrain.height(p.x, p.z) - position.y
	# Feet keep to the ground the block has really covered.
	var gone := position.distance_to(_last) if _last != Vector3.INF else 0.0
	var dt := clock - _then
	if gone < 1.0 and dt > 0.0:
		_walked += gone / _kit.stride
		_ran += gone / _kit.run
		_pace = lerpf(_pace, gone / dt, minf(1.0, dt * 6.0))
	_last = position
	_then = clock
	var running := smoothstep(1.5, 2.3, _pace / _kit.stride)
	set_instance_shader_parameter(&"crowd_a", Vector4(clock, march, fight, cheer))
	set_instance_shader_parameter(&"crowd_b", Vector4(bow, fposmod(_walked, 1.0), fposmod(_ran, 1.0), running))
