extends CharacterBody3D
## A hunting creature. Set species, origin and target, then add it to the tree.
## It patrols around origin, notices the target by sight and sound, stalks it,
## warns before every attack, tires afterwards and goes home when it loses track.
## It never enters the home settlement (Species.in_home).
const Species = preload("res://src/combat/species.gd")
const Senses = preload("res://src/combat/senses.gd")
const CreatureModel = preload("res://src/combat/creature_model.gd")
const Effects = preload("res://src/combat/effects.gd")
const Audio = preload("res://src/audio/audio.gd")

enum State { PATROL, NOTICE, STALK, WINDUP, STRIKE, RECOVER, STAGGER, RETURN, DEAD }

signal caught  ## this creature brought the target down
signal slain(species: StringName)
signal state_changed(state: int)
signal telegraph  ## the blow lands TELL_LEAD seconds from now

## Every species gives its tell this long before the blow: a reaction of about
## 0.15 to 0.35 s then puts a roll's safe window over the impact.
const TELL_LEAD := 0.42
const BROKEN_STAGGER := 1.4    ## seconds, when poise breaks
const MISS_OPENING := 0.6      ## extra recovery after a strike that hit nothing
const SETTLE_TIME := 0.45      ## turning eases back in after a blow or a stagger
const SEPARATION := 5.0        ## how hard two creatures push apart, per unit of overlap
const SEPARATION_SPEED := 3.0
const FLASH_LIFE := 0.25        ## no flash outlasts this, whatever happens

@export var species: StringName = &"scorpion"
var origin: Vector3
var target: Node3D
var state: int = State.PATROL
var health: float = 1.0
var max_health: float = 1.0
var awareness: float = 0.0  ## 0 unaware, 1 hunting; for a HUD indicator
var model: CreatureModel
var data: Dictionary
var clock: float = 0.0
var _speed := 0.0
var _heading := Vector3.FORWARD
var _goal := Vector3.ZERO
var _wait := 0.0
var _cooldown := 0.0
var _last_seen := Vector3.ZERO
var _lost := 0.0
var _poise := 0.0
var _struck := false
var _hold := 0.0
var _push := Vector3.ZERO
var _circle := 1.0
var _felled := false
var _told := false
var _missed := false
var _recover_for := 0.0
var _stagger_for := 0.0
var _settling := 0.0
var _flash_left := 0.0
var _legacy := -1.0
var _age := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	data = Species.of(species)
	add_to_group(&"creatures")
	_rng.seed = hash(species) + int(origin.x * 13.0 + origin.z * 7.0)
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := SphereShape3D.new()
	shape.radius = data.radius * 0.8
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.radius + 0.12
	add_child(collider)
	model = CreatureModel.new()
	model.species = species
	add_child(model)
	max_health = data.health
	health = max_health
	_heading = -global_transform.basis.z
	origin = Species.keep_out_of_home(origin, data.radius + 1.0)
	_goal = origin

# --- queries ---
func can_be_hit() -> bool:
	return visible and state != State.DEAD

func is_hunting() -> bool:
	return visible and state in [State.STALK, State.WINDUP, State.STRIKE, State.RECOVER, State.STAGGER]

func body_radius() -> float:
	return data.radius

func _target_active() -> bool:
	return is_instance_valid(target) and target.is_inside_tree() and target.visible \
		and target.get("can_move") != false and not Species.in_home(target.global_position) \
		and not (target.get("health") is float and target.get("health") <= 0.0)

func _to_target() -> Vector3:
	var gap := target.global_position - global_position
	gap.y = 0.0
	return gap

# --- main loop ---
func _physics_process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			model.flash(0.0)
	if not visible:
		return
	_age += delta
	if _hold > 0.0:
		_hold -= delta
		return
	clock += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_settling = maxf(0.0, _settling - delta)
	_poise = maxf(0.0, _poise - delta * data.poise * 0.25)
	if state in [State.PATROL, State.NOTICE, State.STALK, State.RETURN]:
		_sense(delta)
	var wish := 0.0
	match state:
		State.PATROL: wish = _patrol(delta)
		State.NOTICE: _notice()
		State.STALK: wish = _stalk(delta)
		State.WINDUP: _windup()
		State.STRIKE: wish = _strike()
		State.RECOVER:
			if clock >= _recover_for:
				_settling = SETTLE_TIME
				_enter(State.STALK)
		State.STAGGER:
			if clock >= _stagger_for:
				_settling = SETTLE_TIME
				_enter(State.STALK)
		State.RETURN: wish = _return()
		State.DEAD:
			if clock > 4.0:
				model.position.y -= delta * 0.5
				if clock > 6.0:
					visible = false
			return
	_travel(wish, delta)

func _enter(next: int) -> void:
	state = next
	clock = 0.0
	match next:
		State.NOTICE:
			model.play(&"threat", 0.0, 1.0, 0.25)
			Audio.sfx(&"chitter", global_position)
		State.STALK:
			_lost = 0.0
			_circle = 1.0 if _rng.randf() > 0.5 else -1.0
		State.WINDUP:
			_told = false
			model.play(&"windup", data.windup, 1.0, 0.12)
			Audio.sfx(&"creature_hiss", global_position, -8.0, data.voice)
		State.STRIKE:
			_struck = false
			_missed = true
			model.play(&"strike", data.strike, 1.0, 0.04)
		State.RECOVER:
			_recover_for = data.recover + (MISS_OPENING if _missed else 0.0)
			_cooldown = data.pause
			model.play(&"recover", _recover_for, 1.0, 0.08)
		State.STAGGER:
			Audio.sfx(&"stagger", global_position, -2.0, data.voice)
			model.play(&"stagger", _stagger_for, 1.0, 0.06)
		State.RETURN:
			_goal = origin
		State.PATROL:
			_wait = 1.0
			_goal = global_position
		State.DEAD:
			model.play(&"death", 0.0, 1.0, 0.08)
	state_changed.emit(next)

# --- senses ---
func _sense(delta: float) -> void:
	if not _target_active():
		awareness = maxf(0.0, awareness - delta * 0.8)
		_lost += delta
		return
	var gap := _to_target()
	var stance: Dictionary = target.stance() if target.has_method("stance") else {"speed": 3.6, "noise": 5.0}
	var angle := rad_to_deg(_heading.angle_to(gap)) if gap.length() > 0.05 else 0.0
	var gain := Senses.sight(gap.length(), angle, data, stance)
	if gain > 0.0:
		var skip: Array[RID] = [get_rid()]
		if target is CollisionObject3D:
			skip.append(target.get_rid())
		if not Senses.line_clear(get_world_3d(), global_position + Vector3.UP * 0.7, target.global_position + Vector3.UP * 0.9, skip):
			gain = 0.0
	gain += Senses.hearing(gap.length() - data.radius, data, stance)
	if gain > 0.02:
		awareness = minf(1.0, awareness + gain * delta)
		_last_seen = target.global_position
		_lost = 0.0
	else:
		_lost += delta
		awareness = maxf(0.0, awareness - delta * (0.16 if state == State.STALK else 0.35))

# --- behaviours; each returns the wanted ground speed toward _goal ---
func _patrol(delta: float) -> float:
	if awareness > 0.35:
		_enter(State.NOTICE)
		return 0.0
	_wait -= delta
	if _wait > 0.0:
		return 0.0
	if _flat(_goal - global_position).length() < 0.4 or _wait < -9.0:
		var a := _rng.randf() * TAU
		_goal = Species.keep_out_of_home(origin + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.4, 1.0) * data.patrol, data.radius + 1.0)
		_wait = _rng.randf_range(0.8, 2.4)
		return 0.0
	return data.walk

func _notice() -> void:
	_face(_last_seen - global_position)
	if awareness >= 1.0 and clock > 0.55:
		_enter(State.STALK)
	elif awareness <= 0.05 and clock > 1.5:
		_enter(State.PATROL)

func _stalk(delta: float) -> float:
	if _should_give_up():
		_enter(State.RETURN)
		return 0.0
	_goal = _last_seen
	var gap := _flat(_last_seen - global_position)
	var distance := gap.length()
	_face(gap)
	if not _target_active():
		return data.stalk if distance > 1.0 else 0.0
	var facing_it := rad_to_deg(_heading.angle_to(gap)) < 22.0
	if distance < data.commit + data.radius * 0.5 and _cooldown <= 0.0 and _lost < 0.4:
		if facing_it:
			_enter(State.WINDUP)
		return 0.0
	if _cooldown > 0.0 and distance < data.commit + 2.0:
		# Between attacks it circles at the edge of reach, watching.
		var side := gap.normalized().cross(Vector3.UP) * _circle
		var spread: float = data.commit + 1.0 - distance
		_goal = global_position + (side - gap.normalized() * clampf(spread, -1.0, 1.0)) * 2.0
		return data.stalk * 0.8
	return data.chase if distance > data.commit + 1.6 else lerpf(data.stalk, data.chase, 0.5)

func _should_give_up() -> bool:
	var out: float = _flat(global_position - origin).length()
	return awareness <= 0.0 or _lost > 5.0 or out > data.leash \
		or (is_instance_valid(target) and Species.in_home(target.global_position))

## Seconds into the wind-up after which the aim cannot change: never later than the tell.
func commit_time() -> float:
	return minf(data.windup * 0.7, tell_time())

func tell_time() -> float:
	return maxf(0.0, data.windup + data.impact - TELL_LEAD)

func _windup() -> void:
	var committed := commit_time()
	if _target_active() and clock < committed:
		# The aim slows as it settles, so a late sidestep is not snapped after.
		_face(_to_target(), clampf((committed - clock) / 0.2, 0.3, 1.0))
	if not _told and clock >= tell_time():
		_tell()
	if clock >= data.windup:
		_enter(State.STRIKE)

func _flash(amount: float) -> void:
	_flash_left = FLASH_LIFE
	model.flash(amount)

## The warning a player can dodge by: a sharper hiss, a pale flash, kicked dust.
func _tell() -> void:
	_told = true
	Audio.sfx(StringName(str(species) + "_tell"), global_position)
	_flash(0.55)
	Effects.tell(self, global_position + _heading * data.radius, data.radius)
	telegraph.emit()

func _strike() -> float:
	if not _struck and clock >= data.impact:
		_struck = true
		_connect()
		if state != State.STRIKE:
			return 0.0
	if clock >= data.strike:
		_enter(State.RECOVER)
		return 0.0
	_goal = global_position + _heading * 3.0
	return data.advance / data.impact if clock < data.impact else 0.0

func _connect() -> void:
	Audio.sfx(StringName(str(species) + "_strike"), global_position)
	Effects.dust(self, global_position + _heading * data.reach * 0.7, 1.0)
	if not _target_active():
		return
	var gap := _to_target()
	if gap.length() > data.reach or (gap.length() > data.radius and rad_to_deg(_heading.angle_to(gap)) > data.arc * 0.5):
		return
	if absf(target.global_position.y - global_position.y) > 1.5:
		return
	if not target.has_method("take_damage"):
		_missed = false
		caught.emit()
		return
	if target.has_method("intercept_staff") and target.intercept_staff(self):
		_missed = false
		hold(0.07)
		return
	_felled = false
	if target.has_signal("defeated"):
		target.connect("defeated", _on_felled, CONNECT_ONE_SHOT)
	var before: Variant = target.get("health")
	target.take_damage(data.damage, global_position - _heading * 0.5)
	# A roll through the blow takes no harm, and counts as a miss.
	_missed = before is float and float(target.get("health")) >= float(before)
	if target.has_signal("defeated") and target.is_connected("defeated", _on_felled):
		target.disconnect("defeated", _on_felled)
	hold(0.07)
	if _felled:
		awareness = 0.0
		_enter(State.RETURN)
		caught.emit()

func deflected() -> void:
	_poise = 0.0
	stagger(-_heading * 3.0, BROKEN_STAGGER)

func _on_felled() -> void:
	_felled = true

func _return() -> float:
	_goal = origin
	if awareness >= 1.0 and _flat(global_position - origin).length() < data.leash * 0.6:
		_enter(State.STALK)
		return 0.0
	if _flat(origin - global_position).length() < 0.8:
		health = max_health  # rested at the lair
		_enter(State.PATROL)
		return 0.0
	return data.walk * 1.5

# --- movement ---
func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

func _face(direction: Vector3, scale_turn: float = 1.0) -> void:
	direction = _flat(direction)
	if direction.length() < 0.05:
		return
	var settled := 1.0 - 0.75 * (_settling / SETTLE_TIME)
	var step: float = data.turn * scale_turn * settled * get_physics_process_delta_time()
	var angle := _heading.signed_angle_to(direction, Vector3.UP)
	_heading = _heading.rotated(Vector3.UP, clampf(angle, -step, step)).normalized()

func _travel(wish: float, delta: float) -> void:
	var to_goal := _flat(_goal - global_position)
	var move := Vector3.ZERO
	if state == State.STRIKE:
		move = _heading * wish
		_speed = 0.0
	else:
		_speed = move_toward(_speed, wish if to_goal.length() > 0.15 else 0.0, delta * 9.0)
		if _speed > 0.01 and to_goal.length() > 0.01:
			var circling: bool = state == State.STALK and _cooldown > 0.0
			if not circling and state != State.STALK:
				_face(to_goal)
			move = (to_goal.normalized() if circling else _heading) * _speed
	move += _push
	if state != State.STRIKE:  # a committed lunge keeps its line
		move += _apart()
	_push = _push.move_toward(Vector3.ZERO, delta * 18.0)
	if move.length_squared() > 0.0001:
		var before := global_position
		var hit := move_and_collide(move * delta)
		if hit:
			move_and_collide(_flat(hit.get_remainder().slide(hit.get_normal())))
			if state == State.PATROL and global_position.distance_to(before) < delta * 0.2:
				_goal = global_position  # blocked: choose somewhere else
	global_position = Species.keep_out_of_home(global_position, data.radius + 0.5)
	_settle(delta)
	if state in [State.PATROL, State.STALK, State.RETURN]:
		model.locomote(_speed)

## Push out of any other living creature, so two never stand in one spot.
func _apart() -> Vector3:
	var away := Vector3.ZERO
	for other in get_tree().get_nodes_in_group(&"creatures"):
		if other == self or not other.can_be_hit():
			continue
		var gap := _flat(global_position - other.global_position)
		var room: float = data.radius + other.body_radius()
		var overlap := room - gap.length()
		if overlap <= 0.0:
			continue
		if gap.length() < 0.01:  # exactly on top: the two go opposite ways
			gap = Vector3.RIGHT if get_instance_id() > other.get_instance_id() else Vector3.LEFT
		away += gap.normalized() * overlap * SEPARATION
	return away.limit_length(SEPARATION_SPEED)

## Rest on the ground and lean with its slope.
func _settle(delta: float) -> void:
	var up := Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 4.0, 1, [get_rid()])
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not floor_hit.is_empty():
		global_position.y = lerpf(global_position.y, floor_hit.position.y, 1.0 - exp(-delta * 14.0))
		up = floor_hit.normal if floor_hit.normal.y > 0.7 else Vector3.UP
	var ahead := (_heading - up * _heading.dot(up)).normalized()
	var want := Basis.looking_at(ahead, up)
	global_basis = Basis(global_basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), 1.0 - exp(-delta * 16.0)))

# --- being hit ---
## Knock it off balance: it slides by impulse and can do nothing for duration
## seconds. A shorter stagger never cuts a longer one short.
func stagger(impulse: Vector3, duration: float) -> bool:
	if not can_be_hit() or duration <= 0.0:
		return false
	_push = _flat(impulse)
	awareness = 1.0
	if state == State.STAGGER and _stagger_for - clock >= duration:
		return true
	_stagger_for = duration
	_enter(State.STAGGER)
	return true

## Returns the damage dealt. Armour blunts weak blows; heavy ones break stance.
func take_hit(amount: float, from: Vector3, heavy: bool = false) -> float:
	if not can_be_hit() or _age - _legacy < 0.25:
		return 0.0
	var dealt := maxf(amount * 0.2, amount - data.armour)
	health -= dealt
	awareness = 1.0
	_last_seen = from
	_lost = 0.0
	_flash(1.0 if heavy else 0.7)
	hold(0.11 if heavy else 0.06)
	Audio.sfx(&"creature_hit", global_position, 1.5 if heavy else 0.0, 0.76 if heavy else 1.0)
	_push = _flat(global_position - from).normalized() * (3.0 if heavy else 1.2)
	if health <= 0.0:
		health = 0.0
		collision_layer = 0
		_enter(State.DEAD)
		slain.emit(species)
		return dealt
	_poise += dealt * (3.0 if heavy else 1.0)
	if _poise >= data.poise and state != State.STAGGER:
		_poise = 0.0
		stagger(_push, BROKEN_STAGGER)
	elif state in [State.PATROL, State.NOTICE, State.RETURN]:
		_enter(State.STALK)
	elif state == State.STALK and dealt > amount * 0.5:
		model.play(&"hurt", 0.35, 1.0, 0.05)
	return dealt

## Older contract: one staff blow if the target is within reach.
func strike() -> bool:
	if not is_instance_valid(target) or not can_be_hit() or target.global_position.distance_to(global_position) > 3.0:
		return false
	_legacy = -1.0
	var amount: float = target.strike_damage() if target.has_method("strike_damage") else max_health / 3.0 + data.armour
	take_hit(amount, target.global_position)
	_legacy = _age  # a swing of the player's own that lands now would count twice
	return true

func hold(seconds: float) -> void:
	_hold = maxf(_hold, seconds)
	model.hold(seconds)

## Bring it back at its lair, healthy.
func revive() -> void:
	health = max_health
	awareness = 0.0
	_settling = 0.0
	_push = Vector3.ZERO
	collision_layer = 2
	_flash_left = 0.0
	model.flash(0.0)
	global_position = origin
	model.position = Vector3.ZERO
	visible = true
	_enter(State.PATROL)
