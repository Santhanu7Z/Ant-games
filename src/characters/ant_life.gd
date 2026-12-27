extends SkeletonModifier3D
## Runs after the clips: gaze, blinking, expressions, and springs for cloth and antennae.

const MOODS := {
	# lid: 0 open, 1 shut. slant: + pulls the inner corners down. low: lower lid. brow: height, brow_r extra lift for one side.
	&"neutral": {"lid": 0.10, "slant": 0.02, "low": 0.0, "brow": 0.0, "tilt": 0.0, "cock": 0.0, "mouth": {}},
	&"happy": {"lid": 0.06, "slant": -0.06, "low": 0.42, "brow": 0.012, "tilt": -0.10, "cock": 0.0, "mouth": {"smile": 1.0, "open": 0.35}},
	&"sad": {"lid": 0.30, "slant": -0.26, "low": 0.05, "brow": 0.006, "tilt": -0.42, "cock": 0.0, "mouth": {"frown": 0.9}},
	&"angry": {"lid": 0.24, "slant": 0.36, "low": 0.24, "brow": -0.016, "tilt": 0.42, "cock": 0.0, "mouth": {"grit": 1.0}},
	&"determined": {"lid": 0.24, "slant": 0.22, "low": 0.16, "brow": -0.010, "tilt": 0.26, "cock": 0.006, "mouth": {"frown": 0.25}},
	&"surprised": {"lid": -0.12, "slant": -0.05, "low": -0.10, "brow": 0.026, "tilt": -0.12, "cock": 0.0, "mouth": {"ooh": 1.0}},
	&"afraid": {"lid": -0.08, "slant": -0.20, "low": 0.0, "brow": 0.018, "tilt": -0.38, "cock": 0.0, "mouth": {"frown": 0.7, "open": 0.4}},
}
const CLEAR := 0.025   # cm kept outside the sculpted shape
const SHAPES := ["smile", "frown", "open", "ooh", "grit"]

var info: Dictionary
var mouth: MeshInstance3D
var eyes: MeshInstance3D
var mood: StringName = &"neutral"
var talking := false
var focused := false ## no blinking, during a strike or a dodge
var target: Variant = null
var ground_speed := 0.0
var step := 0.0 ## seconds to advance, fed by AntModel each frame
var resting := 0.0 ## 1 closes the eyes (sleep, death)

var _face := {"lid": 0.1, "slant": 0.0, "low": 0.0, "brow": 0.0, "tilt": 0.0, "cock": 0.0}
var _shape_now := {}
var _shape_id := {}
var _blink := 0.0
var _next_blink := 1.0
var _clock := randf() * 20.0
var _look := Vector2.ZERO
var _eye_turn := Vector2.ZERO
var _dart := Vector2.ZERO
var _next_dart := 1.0
var _bones := {}
var _chains: Array = []
var _balls: Array = []
var _settle := true

func prepare(skeleton: Skeleton3D, data: Dictionary, mouth_mesh: MeshInstance3D) -> void:
	info = data
	mouth = mouth_mesh
	for i in skeleton.get_bone_count():
		_bones[skeleton.get_bone_name(i)] = i
	if mouth:
		for shape in SHAPES:
			_shape_id[shape] = mouth.find_blend_shape_by_name(shape)
			_shape_now[shape] = 0.0
	for c in data.get("chains", []):
		var links := []
		var names: Array = c.bones
		for i in names.size():
			var bone: int = _bones[names[i]]
			var tip := Vector3(c.tip[0], c.tip[1], c.tip[2])
			if i + 1 < names.size():
				tip = skeleton.get_bone_rest(_bones[names[i + 1]]).origin
			links.append({"bone": bone, "tip": tip, "len": tip.length(), "pos": Vector3.ZERO, "old": Vector3.ZERO})
		var tail := -1 if names[0] == "tail1_1" else (1 if names[0] == "tail2_1" else 0)
		_chains.append({"links": links, "tail": tail, "stiff": c.stiff, "drag": c.drag, "weight": c.weight, "flutter": c.get("flutter", 0.0), "phase": randf() * 9.0, "solid": c.get("solid", true)})
	for b in data.get("balls", []):
		_balls.append({"bone": _bones[b.bone], "at": Vector3(b.at[0], b.at[1], b.at[2]), "r": b.r})
	_settle = true

var steer := 0.0 ## -1 hard left to 1 hard right, while seated in a cart
var _lean := 0.0

func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or info.is_empty():
		return
	var delta := clampf(step, 0.0, 0.05)
	step = 0.0
	_clock += delta
	_steer(skeleton, delta)
	if not info.rank:
		_gaze(skeleton, delta)
		_emote(skeleton, delta)
	if not _chains.is_empty():
		_swing(skeleton, delta)

## Leans into a corner from the waist while the head stays level and looks where he is going.
func _steer(sk: Skeleton3D, delta: float) -> void:
	_lean = lerpf(_lean, steer, 1.0 - exp(-delta * 7.0))
	if absf(_lean) < 0.002:
		return
	var chest: int = _bones.chest
	var head: int = _bones.head
	sk.set_bone_pose_rotation(chest, Quaternion(Vector3.BACK, -0.24 * _lean) * sk.get_bone_pose_rotation(chest))
	sk.set_bone_pose_rotation(head, Quaternion(Vector3.UP, -0.38 * _lean) * Quaternion(Vector3.BACK, 0.15 * _lean) * sk.get_bone_pose_rotation(head))

func _gaze(sk: Skeleton3D, delta: float) -> void:
	var want := Vector2.ZERO
	var head: int = _bones.head
	var pose := sk.get_bone_global_pose(head)
	if target is Vector3:
		var to := (sk.global_transform * pose).affine_inverse() * (target as Vector3) - Vector3(0, info.eye_height, 0)
		if to.length() > 0.05:
			var d := to.normalized()
			want = Vector2(clampf(atan2(-d.x, -d.z), -1.25, 1.25), clampf(asin(clampf(d.y, -1, 1)), -0.6, 0.6))
	_look = _look.lerp(want, 1.0 - exp(-delta * 7.0))
	var turn := Vector2(clampf(_look.x * 0.72, -0.95, 0.95), clampf(_look.y * 0.65, -0.4, 0.4))
	var q := Quaternion(Vector3.UP, turn.x) * Quaternion(Vector3.RIGHT, turn.y)
	sk.set_bone_pose_rotation(head, sk.get_bone_pose_rotation(head) * q)
	# Small darts of the eyes keep the face awake between looks.
	_next_dart -= delta
	if _next_dart < 0.0:
		_next_dart = randf_range(0.7, 2.6)
		_dart = Vector2(randf_range(-0.09, 0.09), randf_range(-0.04, 0.05)) if randf() < 0.7 else Vector2.ZERO
	var rest := (want - turn) + _dart
	rest = Vector2(clampf(rest.x, -0.24, 0.24), clampf(rest.y, -0.13, 0.13))
	_eye_turn = _eye_turn.lerp(rest, 1.0 - exp(-delta * 28.0))
	var eq := Quaternion(Vector3.UP, rest.x) * Quaternion(Vector3.RIGHT, rest.y)
	for side in ["_r", "_l"]:
		var id: int = _bones["eye" + side]
		sk.set_bone_pose_rotation(id, sk.get_bone_pose_rotation(id).slerp(eq, 1.0 - exp(-delta * 28.0)))

func _emote(sk: Skeleton3D, delta: float) -> void:
	var m: Dictionary = MOODS.get(mood, MOODS[&"neutral"])
	var k := 1.0 - exp(-delta * 11.0)
	for key in _face:
		_face[key] = lerpf(_face[key], m[key] + (info.get(key, 0.0) as float), k)
	_next_blink -= delta
	if _next_blink < 0.0:
		_next_blink = randf_range(1.8, 5.5) if randf() > 0.18 else 0.22
		_blink = 1.0
	if focused:
		# Eyes stay open through a blow.
		_next_blink = maxf(_next_blink, 0.25)
		_blink = minf(_blink, 0.0)
	_blink = maxf(0.0, _blink - delta / 0.17)
	var shut := maxf(sin(_blink * PI), resting)
	var lid: float = lerpf(_face.lid, 1.0, shut)
	var travel: float = info.lid_travel
	for side in ["_r", "_l"]:
		var sx := 1.0 if side == "_r" else -1.0
		var frame := Basis(Vector3.UP, -info.eye_yaw * sx) * Basis(Vector3.RIGHT, info.eye_pitch)
		var slant: float = _face.slant * (1.0 - shut)
		var up := Quaternion(frame.z, slant * sx) * Quaternion(frame.x, -lid * travel)
		sk.set_bone_pose_rotation(_bones["lid_u" + side], up)
		sk.set_bone_pose_rotation(_bones["lid_d" + side], Quaternion(frame.x, (_face.low * 0.5 + shut * 0.10) * travel))
		var id: int = _bones["brow" + side]
		var lift: float = _face.brow + (_face.cock if side == "_l" else 0.0) - shut * 0.004
		sk.set_bone_pose_position(id, sk.get_bone_rest(id).origin + Vector3(0, lift, lift * 0.5))
		sk.set_bone_pose_rotation(id, Quaternion(Vector3.FORWARD, -_face.tilt * sx))
	if eyes and info.has("eye"):
		var e: Dictionary = info.eye
		eyes.set_instance_shader_parameter(&"lids", Vector4(e.up - lid * travel, e.slant + _face.slant * (1.0 - shut), e.dn + (_face.low * 0.5 + shut * 0.10) * travel, e.slant))
		eyes.set_instance_shader_parameter(&"socket", Vector4(e.r, e.side, -_eye_turn.x, _eye_turn.y))
	if mouth:
		var talk := maxf(0.0, sin(_clock * 13.0) * 0.6 + sin(_clock * 21.0 + 1.0) * 0.4) if talking else 0.0
		for shape in SHAPES:
			var goal: float = m.mouth.get(shape, 0.0)
			if talking:
				goal = goal * 0.5 + (talk * 0.75 if shape == "open" else (0.35 * maxf(0.0, sin(_clock * 7.0)) if shape == "ooh" else 0.0))
			_shape_now[shape] = lerpf(_shape_now[shape], goal, 1.0 - exp(-delta * (24.0 if talking else 12.0)))
			mouth.set_blend_shape_value(_shape_id[shape], _shape_now[shape])
		mouth.set_instance_shader_parameter(&"gape", maxf(maxf(_shape_now.open, _shape_now.ooh), _shape_now.grit * 0.6))

## Verlet springs in world space, so running, turning and stopping all drag the cloth.
func _swing(sk: Skeleton3D, delta: float) -> void:
	var xf := sk.global_transform
	var size := xf.basis.get_scale().x
	var balls := []
	for b in _balls:
		balls.append([xf * (sk.get_bone_global_pose(b.bone) * (b.at as Vector3)), b.r * size])
	for c in _chains:
		var links: Array = c.links
		var parent := sk.get_bone_parent(links[0].bone)
		var frame := sk.get_bone_global_pose(parent)
		var n := 0
		for l in links:
			var local := sk.get_bone_pose(l.bone)
			var joint := frame * Transform3D(local.basis.orthonormalized(), sk.get_bone_rest(l.bone).origin)
			var goal: Vector3 = xf * (joint * (l.tip as Vector3))
			var hinge := xf * joint.origin
			if _settle or goal.distance_squared_to(l.pos) > 4.0 * size * size:
				l.pos = goal
				l.old = goal
			var drift: Vector3 = (l.pos - l.old) * exp(-c.drag * delta)
			l.old = l.pos
			var speed := drift.length() / maxf(delta, 0.001)
			var wind: float = c.flutter * (0.25 + minf(speed, 5.0) * 0.5)
			var side := (xf.basis * joint.basis.x).normalized()
			var up := (xf.basis * joint.basis.z).normalized()
			var t: float = _clock * (4.0 + minf(speed, 6.0) * 2.2) - n * 1.4 + c.phase
			var push := side * sin(t) * wind + up * sin(t * 0.73 + 1.0) * wind * 0.7
			var p: Vector3 = l.pos + drift + (Vector3.DOWN * c.weight + push) * delta * delta * size
			p = p.lerp(goal, 1.0 - exp(-c.stiff * delta))
			var reach: float = l.len * size
			p = hinge + (p - hinge).normalized() * reach
			if c.solid:
				p = _outside(p, goal, balls, CLEAR * size)
				p = hinge + (p - hinge).normalized() * reach
				for b in balls:
					var away: Vector3 = p - b[0]
					if away.length_squared() < b[1] * b[1]:
						p = b[0] + away.normalized() * b[1]
				p = hinge + (p - hinge).normalized() * reach
			if c.tail != 0:
				# Bound every link in the runner's frame, independent of the
				# previous link's swing. Positive Z trails the direction of travel.
				var axes := xf.basis.orthonormalized()
				var trail := axes.inverse() * (p - hinge) / reach
				var pace := smoothstep(0.55, 2.0, ground_speed)
				var u := float(n) / (links.size() - 1)
				var wave := sin(_clock * 8.0 - u * 5.0 + c.phase)
				# The short end fans out over
				# the cape. The heavier end curls down beside it.
				var long_end: bool = c.tail < 0
				var outward := 2.9 * (1.0 - u) if long_end else 4.1 - 3.4 * u
				var hang := Vector3(-outward, -0.48 - u if long_end else 0.38 - 1.6 * u, 0.24)
				# Lift the short end over the longer, heavier one. Both move
				# across the cape while the travelling wave reaches the torn tips.
				var rise := 0.05 + 0.17 * cos(u * PI) if long_end else 0.72 - 0.36 * u
				var stream := Vector3(-0.12 if long_end else 0.12, rise + wave * 0.13, 1.0)
				trail = trail.lerp(hang.normalized().lerp(stream, pace), lerpf(0.76, 0.88, pace))
				trail.z = maxf(trail.z, lerpf(0.02, 0.8, pace))
				trail.y = minf(trail.y, 0.76 * trail.z)
				p = hinge + axes * trail.normalized() * reach
			l.pos = p
			var basis_w := (xf.basis * joint.basis).orthonormalized()
			var dir := (basis_w.inverse() * (p - hinge)).normalized()
			var turn := Quaternion((l.tip as Vector3).normalized(), dir)
			var q := local.basis.get_rotation_quaternion() * turn
			sk.set_bone_pose_rotation(l.bone, q)
			frame = frame * Transform3D(Basis(q), sk.get_bone_rest(l.bone).origin)
			n += 1
	_settle = false

## Cloth may swing away from the body but never sinks inside the shape it was
## sculpted in, which clears the body. The balls alone are smaller than it.
func _outside(p: Vector3, goal: Vector3, balls: Array, clear: float) -> Vector3:
	if balls.is_empty():
		return p
	var near: Array = balls[0]
	for b in balls:
		if goal.distance_squared_to(b[0]) - b[1] * b[1] < goal.distance_squared_to(near[0]) - near[1] * near[1]:
			near = b
	var out: Vector3 = (goal - near[0]).normalized()
	var short: float = clear - (p - goal).dot(out)
	return p + out * short if short > 0.0 else p
