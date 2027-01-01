extends Camera3D
## One live lens. Cuts are authored per dialogue beat, glides sample the moving
## gameplay lens each frame. Only scout locations when the mark changes.
const Beds = preload("res://src/environment/beds.gd")
const Layout = preload("res://src/environment/layout.gd")
const Places = preload("res://src/mission/places.gd")
const GRID := ["grid", "ember", "onyx", "mint", "straight"]
const TIMES := [1.9, 0.96, 0.96, 0.96, 1.5]
var world
var shot := ""
var grid_index := -1
var _ignored: Array[RID] = []
var _side := -1.0
var _start: Transform3D
var _from_fov: float
var _goal: Transform3D
var _end: Transform3D
var _clock := 0.0
var _duration := 0.0
var _opening := false
var _return: Camera3D
var _lens := CameraAttributesPractical.new()
var _saved: Array = []
var _owns := false
var _parts: Array[MeshInstance3D] = []
var _stowed := false
var _half_plane := Vector3.ZERO
var _faces: Array[Vector3] = []
var _next_check := 0.0

func _ready() -> void:
	near = 0.05
	far = 500.0
	set_process(false)

func open(owner_world) -> void:
	world = owner_world
	_ignored = [world.pip.get_rid()]
	_return = null
	var source := get_viewport().get_camera_3d()
	if source == null:
		source = world.pip.camera
	_start = source.global_transform
	_from_fov = source.fov
	if not _owns:
		_saved = Beds.openings
		_owns = true
	_parts.clear()
	_faces.clear()
	_opening = true
	shot = ""

func frame(pip: Node3D, other: Node3D, speaker: Node3D, step: Dictionary) -> void:
	_faces.clear()
	_next_check = 0.15
	if _parts.is_empty() and world.trolley.visible:
		for mesh in world.trolley.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh != null:
				_parts.append(mesh)
	var first := shot.is_empty()
	var a := pip.global_position + Vector3.UP * 1.16
	var b: Vector3 = other.global_position + Vector3.UP * other.height * 0.77 if other != null else a
	var line := (b - a) * Vector3(1, 0, 1)
	var gap := line.length()
	line = line.normalized() if gap > 0.01 else -pip.visual.global_basis.z.normalized()
	var across := line.cross(Vector3.UP).normalized()
	var mid := (a + b) * 0.5
	if first:
		_side = -1.0 if _reach(mid, mid - across * 4.0) >= _reach(mid, mid + across * 4.0) else 1.0
	across *= _side
	var preset := str(step.get("shot", ""))
	if preset in ["fall", "party"]:
		_side = 1.0
		across = line.cross(Vector3.UP).normalized()
	_half_plane = across
	var focus := a if speaker == pip else b
	var toward := line if speaker == pip else -line
	var low := str(step.get("who")) in ["ember", "onyx", "commander"]
	match preset:
		"bench":
			var centre: Vector3 = (Places.BENCH + world.trolley.position) * 0.5 + Vector3.UP
			_take(preset, centre + Vector3(-8, 4, 2), centre + Vector3.FORWARD, Vector3.BACK * 1.8, Vector3.BACK * 2)
		"oak":
			var trunk := Vector3(Layout.TREE.x, 0, Layout.TREE.y)
			_take(preset, trunk + Vector3(22, 5, 103), trunk + Vector3.UP * 21, Vector3.UP * 4, Vector3.UP * 34)
		"pond":
			var water := Vector3(Layout.POND_CENTER.x, 0, Layout.POND_CENTER.y)
			_take(preset, water + Vector3(-11, 10, 4), water, Vector3.FORWARD * 5, Vector3.RIGHT * 2)
		_:
			if (first or preset == "appeal") and gap > 0.1 and gap < 7.0:
				var wide := maxf(4.95 if preset in ["apron", "party"] else 4.2, gap * 1.35)
				var eye := mid + across * wide + Vector3.UP * (0.85 if preset == "party" else 0.25)
				if preset == "appeal":
					# Look past Pip's free shoulder and allow for Ember's crest.
					_side = -1.0
					across = -line.cross(Vector3.UP).normalized()
					_half_plane = across
					_stow()
					eye = mid + across * 6.15 - line * 0.35 + Vector3.UP * 0.45
				if preset == "fall":
					eye = mid + Vector3(-2.42, -0.32, 2.55)
				var aim := mid - Vector3.UP * (0.02 if preset == "fall" else 0.18)
				if preset == "appeal":
					aim = mid + Vector3.UP * 0.16
				# Preserve both marks. Scout nearby positions before cutting to a single.
				for angle in [0.0, 0.23, -0.23, 0.46, -0.46]:
					var trial := mid + (eye - mid).rotated(Vector3.UP, angle)
					if _visible_from(a, trial) and _visible_from(b, trial):
						_faces.assign([a, b])
						_take(preset if preset != "" else "two", trial, aim)
						return
				# In a packed group Pip can lower his staff for the exchange.
				if _visible_from(a, eye, false) and _visible_from(b, eye, false):
					_stow()
					_faces.assign([a, b])
					_take(preset if preset != "" else "two", eye, aim)
					return
			var tight: bool = preset == "close" or step.get("mood", "") in ["sad", "angry", "surprised"]
			var depth := (2.65 if low else 2.1) if tight else clampf(gap + 0.95, 2.75, 4.2)
			var eye := focus + toward * depth + across * (0.93 if tight else 1.35)
			eye.y = focus.y + (-0.39 if low else 0.12)
			if not _visible_from(focus, eye):
				for angle in [0.68, 1.05, 0.22, 1.38]:
					var trial: Vector3 = focus + (toward * cos(angle) + across * sin(angle)) * 2.36
					trial.y = eye.y
					if _visible_from(focus, trial):
						eye = trial
						break
			_faces.append(focus)
			_take("close" if tight else ("reverse" if speaker == pip else "shoulder"), eye, focus + Vector3.UP * (0.18 if low else -depth * 0.052) + toward * 0.23)

# The trolley is visual geometry, including wheels and custom sails. Test
# each part in its own axes so gaps between parts remain usable.
func _blocked(face: Vector3, eye: Vector3, include_staff := true) -> bool:
	if world.trolley.visible:
		for part in _parts:
			if not is_instance_valid(part) or not part.is_inside_tree() or not part.is_visible_in_tree():
				continue
			var pose := part.global_transform
			if absf(pose.basis.determinant()) < 0.000001:
				continue
			var local := pose.affine_inverse()
			var axes := pose.basis.get_scale().abs()
			var margin := 0.25 / maxf(0.01, axes[axes.min_axis_index()])
			if part.get_aabb().grow(margin).intersects_segment(local * face, local * eye) != null:
				return true
	var model = world.pip.visual
	if include_staff and model._glow != null and model._glow.is_visible_in_tree():
		var grip: Vector3 = model.hand().global_position
		var tip: Vector3 = model._glow.global_position
		return staff_blocks(face, eye, grip, tip)
	return false

static func staff_blocks(face: Vector3, eye: Vector3, grip: Vector3, tip: Vector3) -> bool:
	var axis := (tip - grip).normalized()
	var shaft := Geometry3D.get_closest_points_between_segments(face, eye, grip - axis * 1.1, tip + axis * 0.2)
	return shaft[0].distance_squared_to(shaft[1]) < 0.26 * 0.26

# Ant models have no physics body. Check their silhouette in plan as well
# as terrain, including the seated group and the gathered rival leaders.
func _visible_from(face: Vector3, eye: Vector3, include_staff := true) -> bool:
	if _reach(face, eye) < 1.0 or _blocked(face, eye, include_staff):
		return false
	var from := Vector2(face.x, face.z)
	var to := Vector2(eye.x, eye.z)
	var actors: Array = world.encounters.people.values()
	if world.encounters.gathered:
		actors.append_array(world.encounters.leaders.values())
	actors.append(world.pip)
	for actor in actors:
		if not actor.visible:
			continue
		var at := Vector2(actor.global_position.x, actor.global_position.z)
		if at.distance_squared_to(from) < 0.01:
			continue
		var nearest := Geometry2D.get_closest_point_to_segment(at, from, to)
		if nearest.distance_squared_to(at) < 0.42:
			return false
	return true

func _take(label: String, eye: Vector3, aim: Vector3, slide := Vector3.ZERO, pan := Vector3.ZERO) -> void:
	shot = label
	_clock = 0.0
	_duration = 0.52 if _opening else 0.0
	_opening = false
	var portrait := label in ["close", "shoulder", "reverse", "two", "fall", "party", "apron", "appeal", "ember", "onyx", "mint"]
	if portrait:
		eye = cleared(aim, eye)
		slide = (aim - eye).normalized() * 0.085
	_goal = Transform3D(Basis.IDENTITY, eye).looking_at(aim)
	_end = Transform3D(Basis.IDENTITY, eye + slide).looking_at(aim + pan)
	Beds.openings = [[eye.x, eye.z, 0.85]]
	if portrait:
		var centre := eye.lerp(aim, 0.5)
		Beds.openings.append([centre.x, centre.z, 0.6 + eye.distance_to(aim) * 0.25])
	attributes = null
	_lens.dof_blur_far_enabled = false
	_lens.exposure_multiplier = 1.0
	# Leave the yard clock and its lantern alone. Meter for the unlit
	# water and for Pip on the shadow side of the celebration.
	if label in ["pond", "party"]:
		_lens.exposure_multiplier = 18.0 if label == "pond" else 2.1
		attributes = _lens
	if portrait and "quality" in world.yard and world.yard.quality == 2:
		_lens.dof_blur_far_enabled = true
		_lens.dof_blur_far_distance = eye.distance_to(aim) + 1.3
		_lens.dof_blur_far_transition = 6.0
		_lens.dof_blur_amount = 0.055
		attributes = _lens
	make_current()
	set_process(true)
	_sample()

func cleared(aim: Vector3, eye: Vector3) -> Vector3:
	var side := (eye - aim).cross(Vector3.UP).normalized() * 0.19
	var limit := 1.0
	for offset in [Vector3.ZERO, side, -side, Vector3.UP * 0.23, Vector3.DOWN * 0.18]:
		limit = minf(limit, _reach(aim + offset, eye + offset))
	if limit < 1.0:
		var fraction := maxf(0.01, limit - 0.16 / maxf(0.01, aim.distance_to(eye)))
		return aim.lerp(eye, fraction)
	return eye

func grid(owner_world) -> void:
	open(owner_world)
	# The physical grid is across the yard from the conversation. Cut on
	# the driver's choice instead of flying through the entire course.
	_opening = false
	var race = world.race
	# Race.start already faded foreground rivals for the chase lens.
	# Restore their opaque materials while the grid is held.
	for cart in race.drivers:
		race.camera._fade(cart, 0.0)
	race.set_physics_process(false)
	race.set_process_unhandled_input(false)
	world.hud.race.hide()
	world.hud.dialogue.curtain(true)
	grid_index = -1
	_next_grid()

func _next_grid() -> void:
	grid_index += 1
	var race = world.race
	if grid_index == GRID.size():
		finish_grid()
		return
	var label: String = GRID[grid_index]
	var forward: Vector3 = race.tangent(0)
	var side := forward.cross(Vector3.UP)
	var mid := Vector3.ZERO
	for cart in race.drivers:
		mid += cart.global_position / race.drivers.size()
	match label:
		"grid":
			_take(label, mid + forward * 19 - side * 14 + Vector3.UP * 4.1, mid + Vector3.UP, side * 16 + Vector3.DOWN * 2.1)
		"straight":
			_take(label, race.point(4) + Vector3.UP * 2, race.point(35) + Vector3.UP, forward * 6)
		_:
			for i in race.drivers.size():
				if race.sim.bodies[i].rider == label:
					var rider = race.drivers[i].rider_mount().get_node("Rider")
					var face: Vector3 = rider.global_position + Vector3.UP * rider.height * 0.57
					_take(label, face + forward * 2.8 + side * 1.2 - Vector3.UP * 0.14, face)
					return
			_next_grid()

func finish_grid(skip := false) -> void:
	grid_index = -1
	world.race.set_physics_process(true)
	world.race.set_process_unhandled_input(true)
	world.hud.race.visible = world.race.active
	world.hud.dialogue.curtain(false, skip)
	close(world.race.camera if world.race.active else null, skip)

func close(target: Camera3D, skip := false) -> void:
	attributes = null
	_release()
	if target == null or skip or _clock == 0 or not (current or target.current):
		if target != null and current:
			target.make_current()
		_return = null
		set_process(false)
		return
	_return = target
	_start = global_transform
	_from_fov = fov
	_clock = 0.0
	_duration = 0.43
	make_current()

func _stow() -> void:
	if not _stowed and world.pip.visual._glow != null and world.pip.visual._glow.visible:
		world.pip.visual.set_prop_visible(false)
		_stowed = true

func _release() -> void:
	if _stowed and is_instance_valid(world.pip):
		world.pip.visual.set_prop_visible(true)
	_stowed = false
	_faces.clear()
	_parts.clear()
	if _owns:
		Beds.openings = _saved
		_owns = false

func _exit_tree() -> void:
	_release()

func _process(delta: float) -> void:
	if grid_index >= 0 and (not world.race.active or not current):
		finish_grid(true)
		return
	if not current:
		_release()
		set_process(false)
		return
	_clock += delta
	if not _faces.is_empty() and _clock >= _next_check and _clock >= _duration:
		_next_check = _clock + 0.15
		_rescout()
	if grid_index >= 0 and _clock >= TIMES[grid_index]:
		_next_grid()
		return
	_sample()

# Reframe only on obstruction. Keep the new angle until the next cut,
# rather than chasing a swaying fork back and forth every animation frame.
func _rescout() -> void:
	if not _faces.any(func(face): return _blocked(face, _end.origin)):
		return
	var centre := _faces[0] if _faces.size() == 1 else _faces[0].lerp(_faces[1], 0.5)
	var aim := _end.origin - _end.basis.z * _end.origin.distance_to(centre)
	for offset in [Vector2(0.21, 0.08), Vector2(-0.21, 0.08), Vector2(0, 0.35), Vector2(0.42, 0.2), Vector2(-0.42, 0.2)]:
		var eye := centre + (_end.origin - centre).rotated(Vector3.UP, offset.x)
		if (eye - centre).dot(_half_plane) <= 0.0:
			continue
		eye.y += offset.y * eye.distance_to(centre)
		if _faces.all(func(face): return _visible_from(face, eye)) and cleared(aim, eye).is_equal_approx(eye):
			_start = global_transform
			_from_fov = fov
			_end = Transform3D(Basis.IDENTITY, eye).looking_at(aim)
			_goal = _end
			_duration = 0.32
			_clock = 0.0
			_next_check = 0.85
			Beds.openings = [[eye.x, eye.z, 0.9], [aim.x, aim.z, 1.0]]
			return

	if _faces.all(func(face): return not _blocked(face, _end.origin, false)):
		_stow()

func _sample() -> void:
	var blend := smoothstep(0.0, _duration, _clock) if _duration > 0 else 1.0
	if is_instance_valid(_return):
		global_transform = _start.interpolate_with(_return.global_transform, blend)
		fov = lerpf(_from_fov, _return.fov, blend)
		if blend >= 1.0:
			_return.make_current()
			_return = null
			set_process(false)
		return
	var t: float = _clock / TIMES[grid_index] if grid_index >= 0 else 1.0 - exp(-0.62 * _clock)
	var pose := _goal.interpolate_with(_end, t)
	pose.origin.y += sin(_clock * 1.6) * 0.009
	global_transform = _start.interpolate_with(pose, blend)
	fov = lerpf(_from_fov, 36.0, blend)

func _reach(from: Vector3, to: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	ray.exclude = _ignored
	ray.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return 1.0 if hit.is_empty() else from.distance_to(hit.position) / maxf(0.01, from.distance_to(to))
