extends CharacterBody3D
## Pip: traversal, vitals and progression. The root is the foot position.
## Fighting lives in src/combat/staff.gd, the camera in src/combat/follow_camera.gd.
const Glide = preload("res://src/glide.gd")
const Contacts = preload("res://src/environment/yard_contacts.gd")
const AntModel = preload("res://src/ant_model.gd")
const Foley = preload("res://src/audio/foley.gd")
const Audio = preload("res://src/audio/audio.gd")
const Controls = preload("res://src/combat/controls.gd")
const Progression = preload("res://src/combat/progression.gd")
const FollowCamera = preload("res://src/combat/follow_camera.gd")
const Senses = preload("res://src/combat/senses.gd")
const Species = preload("res://src/combat/species.gd")
const Staff = preload("res://src/combat/staff.gd")
const Effects = preload("res://src/combat/effects.gd")

signal skipped(at: Vector3, direction: Vector3, energy: float)

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal defeated
signal levelled_up(level: int, abilities: Array[StringName])
signal landed(impact: float)  ## downward speed, cm/s, on touching the ground
## A feedback sound was asked for (id, loudness, pitch).
signal cued(id: StringName, volume_db: float, pitch: float)

const COYOTE := 0.12
const JUMP_BUFFER := 0.13
const TOW_JUMP := 0.85        # of a free jump, with the trolley on the rope
const REST_BEFORE_HEALING := 6.0
const HEAL_RATE := 2.2
const HEAL_RATE_HOME := 14.0
const LOCK_RANGE := 9.0
## Longer freezes make the physics lurch.
const MAX_HIT_STOP := 0.065
const SOFT_RANGE := 5.0
## Near the top of a held jump gravity eases, for a moment to aim the landing.
const BODY_RADIUS := 0.28
const BODY_HEIGHT := 1.35
const APEX_SPEED := 0.7
const APEX_PULL := 0.55
const DUST_FALL := 4.0        # landing speed that kicks up dust
const THUMP_FALL := 7.5       # beyond a jump on the flat: the camera dips
const FLICK_ON := 0.75        # right stick, to switch target
const FLICK_OFF := 0.35       # and back inside this before it can again
const WINDED_GAP := 0.45      # mashing with no breath left cues no faster than this

@export var speed: float = 3.6
@export var sprint_speed: float = 5.6
@export var sneak_speed: float = 1.7
@export var jump_speed: float = 5.6
@export var acceleration: float = 26.0
@export var friction: float = 32.0
@export var air_control: float = 9.0
@export var gravity: float = 13.5
## Highest kerb Pip runs up without jumping, cm.
@export var step_height: float = 0.22
## False for dialogue, cutscenes and the bench: nothing held or buffered survives.
@export var can_move: bool = true:
	set(value):
		can_move = value
		if not value:
			_halt()
@export var mouse_sensitivity: float = 0.003
@export var stick_sensitivity: float = 2.9

var stride := preload("res://src/traversal.gd").new()
var yaw: float = 0.0
var pitch: float = -0.16
var pivot: Node3D
var pitch_pivot: SpringArm3D
var camera: Camera3D
var visual
var staff: Staff
var cart_attached: bool = false
var max_health: float = 100.0
var health: float = 100.0
var max_stamina: float = 100.0
var stamina: float = 100.0
var level: int = 1
var abilities: Array[StringName] = []
var sneaking: bool = false
var sprinting: bool = false
var _to_cart := Vector3.ZERO
var _tow_drag := 0.0
var _coyote := 0.0
var _buffered := 0.0
var _grounded := true
var _fall_speed := 0.0
var _since_hurt := 99.0
var _since_effort := 99.0
var _down_for := 0.0
var _stride := 0.0
var _hold := 0.0
var _push := Vector3.ZERO
var _crouch := 0.0
var _lean := Vector2.ZERO
var _winded := false
var _watching: Node3D
var _squash := 0.0
var _model_size := Vector3.ZERO
var _lock: Node3D            # the creature locked on to, if any
var _jumping := false        # in the air because of a jump
var _flick_ready := true
var _step_ease := 0.0        # how far the model still trails a step up
var _winded_wait := 0.0
var _flash_id := 0           # a newer flash outlives an older one's timer

func _ready() -> void:
	Controls.register()
	add_to_group(&"player")
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	add_child(collider)
	collision_mask = 1 | 2 | Contacts.ROCK
	floor_snap_length = 0.32
	floor_constant_speed = true
	floor_max_angle = deg_to_rad(50.0)

	visual = AntModel.new()
	visual.role = "pip"
	add_child(visual)
	staff = Staff.new()
	staff.name = "Staff"
	staff.body = self
	add_child(staff)
	var pose := Staff.StaffPose.new()
	pose.staff = staff
	visual.skeleton.add_child(pose)
	staff.exhausted.connect(_on_exhausted)
	landed.connect(_on_landed)
	pivot = FollowCamera.new()
	add_child(pivot)
	pivot.setup(self)
	pitch_pivot = pivot.arm
	camera = pivot.camera
	camera.current = true
	Glide.over(self, [visual, pivot, pivot.arm, camera] as Array[Node3D])
	abilities = Progression.abilities_at(level)
	if can_move and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if not can_move:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(Vector2(event.relative.x, event.relative.y * 0.85) * mouse_sensitivity)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED  # this click only takes the mouse
	elif event.is_action_pressed(&"attack"):
		attack()
	elif event.is_action_pressed(&"dodge"):
		dodge()
	elif event.is_action_pressed(&"lock_on"):
		toggle_lock()
	elif locked_on() and event.is_action_pressed(&"lock_prev"):
		switch_lock(-1)
	elif locked_on() and event.is_action_pressed(&"lock_next"):
		switch_lock(1)
	elif event.is_action_pressed(&"jump"):
		_buffered = JUMP_BUFFER

func _look(by: Vector2) -> void:
	pivot.looked(by)
	yaw = wrapf(yaw - by.x, -PI, PI)
	pitch = clampf(pitch - by.y, -0.95, 0.28)

## Where the player is steering, in world space.
func wish_direction() -> Vector3:
	if not can_move:
		return Vector3.ZERO
	var axis := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	return Vector3(axis.x, 0.0, axis.y).rotated(Vector3.UP, yaw)

func facing() -> Vector3:
	return -visual.global_transform.basis.z.normalized() if visual.is_inside_tree() else Vector3.FORWARD

func face(direction: Vector3) -> void:
	if direction.length_squared() > 0.001:
		visual.rotation.y = atan2(-direction.x, -direction.z)

## Play a clip the character has, or the plainer one every character has.
func act_out(clip: StringName, fallback: StringName) -> void:
	if visual.has_clip(clip):
		visual.play_action(clip)
	elif fallback != &"":
		visual.play_action(fallback)
	else:
		visual.play_action(&"idle")

# --- target focus ---
func locked_on() -> bool:
	return is_instance_valid(_lock) and _lock.can_be_hit() and _lock.global_position.distance_to(global_position) < LOCK_RANGE

## Lock on to the nearest creature, or let go. With none in range, swing the
## camera round behind Pip instead.
func toggle_lock() -> bool:
	if locked_on():
		_lock = null
		return false
	_lock = _nearest(LOCK_RANGE, false)
	if _lock == null:
		pivot.recenter(visual.rotation.y)
	return _lock != null

## Move the lock to the next creature on screen: side +1 right, -1 left, going
## round past the end.
func switch_lock(side: int) -> bool:
	if not can_move or not locked_on() or side == 0:
		return false
	var current := _bearing(_lock)
	var best: Node3D = null
	var nearest := INF
	for creature in get_tree().get_nodes_in_group(&"creatures"):
		if creature == _lock or not creature.can_be_hit() or creature.global_position.distance_to(global_position) >= LOCK_RANGE:
			continue
		var turn := fposmod(wrapf(current - _bearing(creature), -PI, PI) * signi(side), TAU)
		if turn < nearest:
			nearest = turn
			best = creature
	if best == null:
		return false
	_lock = best
	return true

## The camera yaw that would look straight at a node.
func _bearing(node: Node3D) -> float:
	var gap := node.global_position - global_position
	return atan2(-gap.x, -gap.z)

## A crisp sideways flick of the right stick switches target.
func _flick() -> void:
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if absf(stick.x) < FLICK_OFF:
		_flick_ready = true
	elif _flick_ready and absf(stick.x) > FLICK_ON and absf(stick.x) > absf(stick.y) * 1.5:
		_flick_ready = false
		switch_lock(int(signf(stick.x)))

func _halt() -> void:
	stride.clear()
	if pivot:
		pivot.run_energy = 0.0
		pivot.run_bank = 0.0
	if visual:
		visual.set_airflow(0.0)
	_buffered = 0.0
	_coyote = 0.0
	_jumping = false
	sneaking = false
	sprinting = false
	_lock = null
	_flick_ready = false  # a stick still held over must be released first
	if pivot:
		pivot.cancel_recenter()
	if staff and staff.act in [Staff.Act.CHARGE, Staff.Act.BRACE]:
		staff.clear()  # or the held blow would loose itself mid-conversation

## The creature combat turns toward: the locked one, else the nearest hunter close by.
func focus_target() -> Node3D:
	return _lock if locked_on() else _nearest(SOFT_RANGE, true)

func threat_direction() -> Vector3:
	var creature := focus_target()
	if creature == null:
		return Vector3.ZERO
	var gap := creature.global_position - global_position
	gap.y = 0.0
	return gap.normalized()

func _nearest(within: float, hunting: bool) -> Node3D:
	var best: Node3D = null
	for creature in get_tree().get_nodes_in_group(&"creatures"):
		var gap: float = creature.global_position.distance_to(global_position)
		if creature.can_be_hit() and gap < within and (not hunting or creature.is_hunting()):
			within = gap
			best = creature
	return best

func push(impulse: Vector3) -> void:
	_push = impulse

func _physics_process(delta: float) -> void:
	_winded_wait = maxf(0.0, _winded_wait - delta)
	var heavy_pressed := can_move and Input.is_action_just_pressed(&"heavy")
	if _hold > 0.0:  # hit-stop: the body waits, the camera does not
		if heavy_pressed and staff.act == Staff.Act.SWING:
			staff.heavy()  # keep the follow-up through hit-stop, like Light
		_hold -= delta
		if _hold <= 0.0:
			visual.process_mode = Node.PROCESS_MODE_INHERIT
		pivot.follow(delta, 0.0, false)
		return
	if can_move:
		var look := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
		if locked_on():
			_flick()
			look.x = 0.0  # sideways belongs to target switching while locked
		_look(look * look.length() * Vector2(stick_sensitivity, stick_sensitivity * 0.7) * delta)
	# Trigger motion sends repeated events. Only a fresh crossing plants the fork.
	if can_move:
		if Input.is_action_just_pressed(&"brace"):
			staff.brace()
		elif heavy_pressed:
			staff.heavy()
	staff.tick(delta, can_move and Input.is_action_pressed(&"attack"), can_move and Input.is_action_pressed(&"heavy"))
	var hunter := _hunter()
	_move(delta, hunter != null)
	_animate(delta)
	_recover(delta)
	if can_move and locked_on():
		yaw = pivot.lock_yaw(yaw, global_position, _lock.global_position, delta)
	elif pivot.recentering():
		var view: Vector2 = pivot.recenter_step(yaw, pitch, delta)
		yaw = view.x
		pitch = view.y
	pivot.yaw = yaw
	pivot.pitch = pitch
	pivot.sneaking = sneaking
	pivot.fighting = hunter != null
	if hunter != _watching:
		_watching = hunter
		visual.set_expression(&"neutral" if hunter == null else (&"determined" if level >= int(hunter.data.threat) else &"afraid"))
		if hunter == null:
			visual.look_at_point(null)
	if hunter:
		visual.look_at_point(hunter.global_position + Vector3.UP * 0.8)
	pivot.follow(delta, Vector2(velocity.x, velocity.z).length(), sprinting)

func set_tow_drag(amount: float, direction: Vector3) -> void:
	_to_cart = direction
	_tow_drag = clampf(amount, 0.0, 1.0) if cart_attached else 0.0

# Only a supported foot can load a leaf. A coyote jump beside it stays ordinary.
func _on_lily() -> bool:
	if not is_on_floor():
		return false
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.1, global_position - Vector3.UP * 0.12, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and hit.collider.is_in_group(&"spring_pad")

func _move(delta: float, hunted := false) -> void:
	var wish := wish_direction()
	sneaking = can_move and has_ability(&"sneak") and Input.is_action_pressed(&"sneak") and not staff.busy()
	sprinting = can_move and wish.length() > 0.5 and Input.is_action_pressed(&"sprint") and not sneaking \
		and not staff.busy() and not _winded
	var top := sneak_speed if sneaking else (sprint_speed if sprinting else speed)
	if cart_attached:
		top *= 0.82 * (1.0 - 0.09 * _tow_drag)
	else:
		_tow_drag = 0.0
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var free := can_move and not cart_attached and not staff.busy() and not locked_on() and not sneaking and _push.is_zero_approx()
	free = free and not hunted and not is_on_wall()
	if not free:
		stride.clear()
	var incoming := flat
	flat = stride.steer(delta, flat, wish, free and sprinting and is_on_floor())
	if stride.plant == stride.PLANT_TIME:
		skipped.emit(global_position, incoming.normalized(), 0.55)
		_cue(&"footstep", -3.0, 0.72)
		_squash = 0.65
	var carving := flat != incoming
	var running := free and sprinting and stride.plant <= 0.0 and (carving or flat.dot(wish.normalized()) >= 4.2)
	stride.tick(delta, running, is_on_floor(), get_floor_normal() if is_on_floor() else Vector3.UP, wish)
	top += stride.bonus
	if staff.act == Staff.Act.DODGE:
		flat = staff.dodge_velocity()
	else:
		var goal := wish * top * staff.mobility()
		# When the puller meets a wall almost square on, favour the side
		# the drawbar is already on. Deliberate sideways input wins.
		if cart_attached and is_on_wall() and is_on_floor() and not staff.busy():
			var tangent := get_wall_normal().cross(Vector3.UP).normalized()
			var along := wish.dot(tangent)
			if wish.dot(get_wall_normal()) < -0.93 and absf(along) < 0.30:
				goal += tangent * (_to_cart.dot(tangent) * 0.52 - along) * top
		var rate := (acceleration if goal.length() > flat.length() * 0.9 else friction) if is_on_floor() else air_control
		if is_on_floor() and goal.length_squared() > 0.0:
			rate *= (1.0 - 0.22 * _tow_drag) * (1.0 + 0.18 * _squash)
		if stride.plant > 0.0:
			rate *= 1.6
		elif carving:
			# Steering already rotated the velocity. Change only its magnitude.
			goal = flat.normalized() * goal.length()
		flat = flat.move_toward(goal, rate * delta)
		if _push.length_squared() > 0.01:
			flat = _push
			_push = _push.move_toward(Vector3.ZERO, 26.0 * delta)
	velocity.x = flat.x
	velocity.z = flat.z

	_coyote = COYOTE if is_on_floor() else maxf(0.0, _coyote - delta)
	if not is_on_floor():
		# Falling is quicker than rising, and letting go early cuts the jump.
		var pull := gravity
		if velocity.y < 0.0:
			pull *= 1.35
		elif not Input.is_action_pressed(&"jump"):
			pull *= 1.9
		if _jumping and absf(velocity.y) < APEX_SPEED and Input.is_action_pressed(&"jump"):
			pull = gravity * APEX_PULL  # the same going over as coming down
		velocity.y -= pull * delta
	elif velocity.y <= 0.0:
		velocity.y = 0.0
	if _buffered > 0.0 and _coyote > 0.0 and can_move and staff.mobility() >= 1.0:
		_buffered = 0.0
		_coyote = 0.0
		var on_beat := running and stride.grace >= stride.WINDOW - 0.085
		stride.jump(running, free and _on_lily())
		if on_beat:
			restore_stamina(3.0)
		# The rope lets him hop, not leap: enough for a root, short of a skip.
		velocity.y = jump_speed * (TOW_JUMP if cart_attached else 1.0) + (0.85 if stride.spring else 0.0)
		_jumping = true
		if stride.airborne:
			if stride.turn_jump:
				velocity.x = wish.x * sprint_speed
				velocity.z = wish.z * sprint_speed
				velocity.y = maxf(velocity.y, jump_speed + 0.55)
			elif running:
				var carry := flat.normalized() * maxf(flat.length(), wish.length() * (sprint_speed + stride.bonus))
				velocity.x = carry.x
				velocity.z = carry.z
			skipped.emit(global_position, wish, stride.energy())
			_cue(&"jump", -1.0, 1.0 + 0.065 * stride.beat + (0.12 if stride.spring else (-0.12 if stride.turn_jump else 0.0)))
		else:
			Audio.sfx(&"jump", global_position, 0.0, 0.9 if cart_attached else 1.0)
			Foley.feet(self, -4.0, 1.15)
	_buffered = maxf(0.0, _buffered - delta)
	_fall_speed = -velocity.y
	_step_up(delta)
	move_and_slide()
	if is_on_floor():
		if not _grounded:
			if stride.airborne:
				skipped.emit(global_position, wish, stride.energy())
			stride.land()
		if not _grounded and _fall_speed > 2.5:
			_land(_fall_speed)
		if velocity.y <= 0.0:
			_jumping = false
	_grounded = is_on_floor()

func _land(impact: float) -> void:
	_squash = clampf(impact / 8.0, 0.0, 1.0)
	if impact > DUST_FALL and stride.grace <= 0.0 and not _on_lily():
		Effects.dust(self, global_position, clampf(impact / 9.0, 0.4, 1.3))
	if impact > THUMP_FALL:
		pivot.land((impact - THUMP_FALL) / 6.0)
	landed.emit(impact)

## A soft tap for an ordinary landing, a deeper thump after a big drop.
func _on_landed(impact: float) -> void:
	if impact >= THUMP_FALL:
		_cue(&"land", -1.0, 0.72)
	elif impact >= DUST_FALL:
		_cue(&"land", -10.0, 1.12)

## Pressed swing or dodge with no breath left: say so.
func _on_exhausted() -> void:
	if _winded_wait > 0.0:
		return
	_winded_wait = WINDED_GAP
	_cue(&"ui_back", -7.0, 0.7)
	Effects.dust(self, global_position + Vector3.UP * 0.9 + facing() * 0.25, 0.35)
	flash_cue(0.45, Color(0.45, 0.5, 0.62))

func _cue(id: StringName, volume_db: float, pitch: float) -> void:
	var sound := id
	if id == &"footstep":
		sound = &"scuff"
	elif id == &"ui_back":
		sound = &"winded"
	else:
		Foley.feet(self, volume_db + 3.0, pitch)
	Audio.sfx(sound, global_position, volume_db, pitch * (0.91 if cart_attached else 1.0))
	cued.emit(id, volume_db, pitch)

## Lift Pip onto a low kerb he is running into. It must fit under what is
## overhead, lead onto walkable ground no more than step_height up, and not be
## a creature.
func _step_up(delta: float) -> void:
	var run := Vector3(velocity.x, 0.0, velocity.z) * delta
	if step_height <= 0.0 or not is_on_floor() or velocity.y > 0.0 or run.length() < 0.004:
		return
	var here := global_transform
	var ahead := run.normalized() * maxf(run.length(), 0.03)
	var bump := KinematicCollision3D.new()
	if not test_move(here, ahead, bump) or bump.get_angle() <= floor_max_angle or _is_creature(bump.get_collider()):
		return
	# The top just past the edge must itself be low enough, or a taller wall
	# gets climbed in two hops off its corner.
	var beyond := bump.get_position() + run.normalized() * 0.03
	beyond.y = here.origin.y
	var probe := PhysicsRayQueryParameters3D.create(beyond + Vector3.UP * BODY_HEIGHT * 0.5, beyond + Vector3.DOWN * 0.1, 1 | Contacts.ROCK, [get_rid()])
	var top := get_world_3d().direct_space_state.intersect_ray(probe)
	if not top.is_empty() and top.position.y - here.origin.y > step_height + 0.005:
		return
	var lift := Vector3.UP * (step_height + 0.02)
	if test_move(here, lift):
		return  # no headroom
	var raised := here.translated(lift)
	for reach in [run.length(), 0.07, 0.11, 0.16]:
		var forward: Vector3 = run.normalized() * reach
		if test_move(raised, forward):
			return  # still in the way at full height: a wall
		var over := raised.translated(forward)
		var floor_hit := KinematicCollision3D.new()
		if not test_move(over, -lift - Vector3.UP * 0.03, floor_hit):
			continue
		var landing := over.origin + floor_hit.get_travel()
		var rise := landing.y - here.origin.y
		if floor_hit.get_angle() > floor_max_angle or rise < 0.01 or _is_creature(floor_hit.get_collider()):
			continue  # only the edge so far: look a little further in
		if rise <= step_height + 0.005:
			global_position = landing
			_step_ease = minf(step_height, _step_ease + rise)
		return

func _is_creature(thing: Object) -> bool:
	return thing is Node and (thing as Node).is_in_group(&"creatures")

func _animate(delta: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var pace := flat.length()
	var wish := wish_direction()
	var turn_to := wish
	if locked_on() and staff.act in [Staff.Act.FREE, Staff.Act.CHARGE] and not sprinting:
		turn_to = threat_direction()  # strafing: keep the foe in front
	if turn_to.length_squared() > 0.01 and staff.mobility() > 0.3:
		var goal := atan2(-turn_to.x, -turn_to.z)
		var before: float = visual.rotation.y
		visual.rotation.y = lerp_angle(before, goal, 1.0 - exp(-delta * 14.0))
		_lean.x = lerpf(_lean.x, clampf(angle_difference(before, goal), -1.0, 1.0) * pace * 0.022, 1.0 - exp(-delta * 8.0))
	else:
		_lean.x = lerpf(_lean.x, 0.0, 1.0 - exp(-delta * 10.0))
	_crouch = lerpf(_crouch, 1.0 if sneaking else 0.0, 1.0 - exp(-delta * 10.0))
	# The baked roll clips turn the body themselves; without them, tumble by hand.
	if staff.act == Staff.Act.DODGE:
		var baked: bool = visual.has_clip(staff.roll().clip)
		visual.set_roll(staff.roll_progress(), staff.rolling_back, not baked)
	else:
		visual.set_roll(-1.0)
	_squash = move_toward(_squash, 0.0, delta * 6.0)
	_lean.y = lerpf(_lean.y, -_crouch * 0.16 - (0.07 if sprinting else 0.0), 1.0 - exp(-delta * 10.0))
	var energy := stride.energy()
	var lift := clampf(velocity.y / jump_speed, -1.0, 1.0) if stride.airborne else 0.0
	visual.set_airflow(energy)
	pivot.run_energy = energy
	pivot.run_bank = lerpf(pivot.run_bank, _lean.x * 0.16 * energy + stride.bank * 0.018, 1.0 - exp(-delta * 7.0))
	visual.rotation.x = _lean.y + lift * energy * 0.19
	visual.rotation.z = _lean.x + stride.bank * 0.07
	visual.scale = _base_scale() * Vector3(1.0, 1.0 - _squash * 0.10, 1.0)  # scale-ok: landing squash
	visual.set_locomotion(pace, is_on_floor() or _coyote > 0.05)
	_step_ease = move_toward(_step_ease, 0.0, delta * 1.8)
	visual.position.y = -_step_ease  # the model glides up what the body hopped
	if is_on_floor() and pace > 0.4 and not staff.busy():
		_stride += pace * delta
		if _stride > (0.95 if sprinting else 0.72):
			_stride = 0.0
			var weight := (0.08 + _tow_drag * 0.14) if cart_attached else 0.0
			Foley.feet(self, -14.0 if sneaking else (2.0 if sprinting else -3.0), (1.13 if sprinting else 1.0) - weight)

func _base_scale() -> Vector3:
	if _model_size == Vector3.ZERO:
		_model_size = visual.scale  # whatever the character artist set
	return _model_size

func _recover(delta: float) -> void:
	_since_hurt += delta
	_since_effort += delta
	if staff.act == Staff.Act.DOWN:
		_down_for += delta
		if _down_for > 2.5:  # nobody took charge of the defeat
			reset_vitals()
		return
	var before := stamina
	if sprinting:
		stamina = maxf(0.0, stamina - 9.0 * delta)
		_since_effort = 0.0
		_winded = stamina <= 0.0
	elif _since_effort > 0.55:
		stamina = minf(max_stamina, stamina + (30.0 if not _winded else 20.0) * delta)
		_winded = _winded and stamina < max_stamina * 0.3
	if stamina != before:
		stamina_changed.emit(stamina, max_stamina)
	if health < max_health and _since_hurt > REST_BEFORE_HEALING:
		var rate := HEAL_RATE_HOME if Species.in_home(global_position) else HEAL_RATE
		health = minf(max_health, health + rate * delta)
		health_changed.emit(health, max_health)

## The nearest creature that is after somebody close by.
func _hunter() -> Node3D:
	var best: Node3D = null
	var reach := 9.0
	for creature in get_tree().get_nodes_in_group(&"creatures"):
		var gap: float = creature.global_position.distance_to(global_position)
		if creature.is_hunting() and gap < reach:
			reach = gap
			best = creature
	return best

func has_ability(ability: StringName) -> bool:
	return ability in abilities

func strike_damage() -> float:
	return float(Progression.row(level).damage)

func spend_stamina(amount: float) -> void:
	stamina = maxf(0.0, stamina - amount)
	_since_effort = 0.0
	stamina_changed.emit(stamina, max_stamina)

## Light swing; keep the button held afterwards to charge a heavy one.
func attack() -> bool:
	return can_move and staff.press(sprinting and is_on_floor())

func spring_off(impulse: Vector3, lift: float) -> void:
	push(impulse)
	velocity.y = lift
	_jumping = true
	_buffered = 0.0
	_coyote = 0.0

func intercept_staff(attacker: Node3D) -> bool:
	return can_move and staff.intercept(attacker)

func dodge(steer: Variant = null) -> bool:
	return can_move and is_on_floor() and staff.dodge(steer)

func restore_stamina(amount: float) -> void:
	stamina = minf(max_stamina, stamina + amount)
	_winded = _winded and stamina < max_stamina * 0.3
	stamina_changed.emit(stamina, max_stamina)

## A brief flash on Pip; pale unless told otherwise (a clean roll through).
func flash_cue(amount: float = 0.7, tint: Color = Color(0.75, 0.93, 1.0)) -> void:
	_flash_id += 1
	var id := _flash_id
	visual.set_flash(amount, tint)
	get_tree().create_timer(0.16, true, false, true).timeout.connect(func() -> void:
		if id == _flash_id and is_instance_valid(visual):
			visual.set_flash(0.0))

func is_invulnerable() -> bool:
	return staff.is_invulnerable()

## What creatures can see and hear of Pip right now.
func stance() -> Dictionary:
	var pace := Vector2(velocity.x, velocity.z).length()
	var noise := 1.2
	if pace > 0.3:
		noise = 2.0 if sneaking else (3.2 if has_ability(&"quiet_step") else 5.0)
		if sprinting:
			noise = 9.0
	if cart_attached and pace > 0.3:
		noise += 2.0
	if staff.act in [Staff.Act.SWING, Staff.Act.HEAVY]:
		noise = 9.0
	return {"speed": pace, "sneaking": sneaking, "noise": noise, "cover": Senses.cover_at(get_tree(), global_position)}

func take_damage(amount: float, from: Vector3 = Vector3.ZERO) -> void:
	if amount <= 0.0 or health <= 0.0 or is_invulnerable():
		return
	health = maxf(0.0, health - amount)
	_since_hurt = 0.0
	Audio.sfx(&"hurt", global_position)
	hit_stop(0.07)
	shake(0.5)
	var away := global_position - from
	away.y = 0.0
	_push = away.normalized() * 6.0 if away.length() > 0.05 else Vector3.ZERO
	if health <= 0.0:
		_down_for = 0.0
		staff.fall()
	else:
		staff.flinch(from)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		defeated.emit()

func hit_stop(seconds: float) -> void:
	_hold = maxf(_hold, minf(seconds, MAX_HIT_STOP))
	visual.process_mode = Node.PROCESS_MODE_DISABLED

func shake(amount: float) -> void:
	pivot.shake(amount)

func punch(amount: float) -> void:
	pivot.punch(amount)

func reset_vitals() -> void:
	stride.clear()
	health = max_health
	stamina = max_stamina
	_winded = false
	_push = Vector3.ZERO
	_since_hurt = 99.0
	if staff:
		staff.clear()
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)

## Give the campaign's total experience; sets level, vitals and abilities.
func apply_xp(total: int) -> void:
	var before := level
	level = Progression.level_for(total)
	var row := Progression.row(level)
	abilities = Progression.abilities_at(level)
	health = minf(float(row.health), health + maxf(0.0, float(row.health) - max_health))
	max_health = float(row.health)
	max_stamina = float(row.stamina)
	stamina = minf(stamina, max_stamina)
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)
	if level > before:
		levelled_up.emit(level, abilities)
