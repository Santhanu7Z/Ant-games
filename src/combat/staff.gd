extends Node
## Pip's fighting: a three-swing combo, a held heavy blow, forward and backward
## dodge rolls with brief invulnerability, a counter out of a roll, a perfect-
## dodge reward and flinching. The player script moves the body; this
## decides what the body is doing and when a blow lands.
const Audio = preload("res://src/audio/audio.gd")
const Effects = preload("res://src/combat/effects.gd")

enum Act { FREE, SWING, CHARGE, HEAVY, DODGE, HURT, DOWN }

## time: whole swing. land: when it connects. next: when the following press takes over.
## land matches the frame where the staff crosses in the character's own clips.
const COMBO := [
	{"clip": &"attack", "time": 0.56, "land": 0.23, "next": 0.36, "power": 1.0, "step": 2.6, "cost": 9.0, "tilt": 0.55, "side": -1.0},
	{"clip": &"attack2", "time": 0.54, "land": 0.21, "next": 0.35, "power": 1.1, "step": 2.6, "cost": 9.0, "tilt": -0.1, "side": 1.0},
	{"clip": &"attack", "time": 0.66, "land": 0.24, "next": 0.52, "power": 1.7, "step": 3.6, "cost": 13.0, "tilt": 0.9, "side": -1.0},
]
const HEAVY := {"clip": &"attack", "time": 0.68, "land": 0.24, "next": 0.56, "power": 2.6, "step": 4.4, "cost": 24.0, "tilt": 1.2, "side": -1.0}
const CHARGE_TIME := 0.55
## The staff is 2.1 long and gripped a third of the way up: an arm (0.4) plus the
## 1.4 beyond the hand. Measured from Pip's centre to the creature's body.
const REACH := 1.8
const ARC := 80.0
## The two rolls. safe: invulnerable window. speed: at the start, easing off.
const ROLLS := {
	false: {"clip": &"roll_forward", "time": 0.50, "safe": Vector2(0.04, 0.34), "speed": 8.6},
	true: {"clip": &"roll_back", "time": 0.46, "safe": Vector2(0.02, 0.28), "speed": 7.4},
}
const DODGE_COST := 22.0
## Attack pressed during a roll fires from this share of it onward.
const COUNTER_FROM := 0.64
const COUNTER := {"clip": &"attack2", "time": 0.44, "land": 0.13, "next": 0.30, "power": 1.35, "step": 5.4, "cost": 5.0, "tilt": -0.1, "side": 1.0}
const PERFECT_REFUND := 16.0
const EMPOWER_TIME := 1.4
const EMPOWER_POWER := 1.6
const SLOW_FACTOR := 0.35
const SLOW_SECONDS := 0.14      # real time, not game time
## Hit-stop seconds; the body clamps anything longer.
const STOP_LIGHT := 0.04
const STOP_FINISHER := 0.055
const STOP_HEAVY := 0.065
## A charged blow that lands leaves the creature open this long.
const HEAVY_STAGGER := 1.0
const HEAVY_SHOVE := 5.0
const HURT_TIME := 0.38
const HURT_SAFE := 0.75

signal act_changed(act: int)
signal blow_landed(creature: Node3D, amount: float)
signal perfect_dodge(creature: Node3D)
signal empower_expired  ## the bonus ran out unused
signal exhausted        ## a swing or dodge was refused for lack of stamina

var body: CharacterBody3D
var act: int = Act.FREE
var clock := 0.0
var step := 0
var charge := 0.0
var safe_for := 0.0
var direction := Vector3.FORWARD
var _swing: Dictionary = {}
var _landed := false
var _queued := 0.0
var _combo_window := 0.0
var rolling_back := false
var empowered := 0.0            # seconds left of the perfect-dodge bonus
var _boost := 1.0               # carried by the swing in progress
var _threats: Array = []        # creatures that could reach Pip when the roll began
var _rewarded := false
var _slowed := false
var _slow_id := 0          # tells a stale restore timer from the live one

func _change(next: int) -> void:
	act = next
	clock = 0.0
	act_changed.emit(act)

func is_invulnerable() -> bool:
	return safe_for > 0.0 or act == Act.DOWN or (act == Act.DODGE and _in_safe_window())

func roll() -> Dictionary:
	return ROLLS[rolling_back]

## 0..1 through the current roll.
func roll_progress() -> float:
	return clampf(clock / float(roll().time), 0.0, 1.0) if act == Act.DODGE else 0.0

func _in_safe_window() -> bool:
	var safe: Vector2 = roll().safe
	return clock >= safe.x and clock <= safe.y

func busy() -> bool:
	return act != Act.FREE

## How much of normal steering the body keeps.
func mobility() -> float:
	match act:
		Act.FREE: return 1.0
		Act.CHARGE: return 0.35
		Act.SWING: return 0.25 if clock > float(_swing.land) else 0.12
		_: return 0.0

func press() -> bool:
	if act == Act.FREE:
		return _begin(COMBO[step if _combo_window > 0.0 else 0], Act.SWING)
	if act == Act.DODGE:
		_queued = float(roll().time)  # remembered until the counter window opens
	elif act == Act.SWING or act == Act.HEAVY:
		_queued = 0.25
	if act == Act.DODGE and roll_progress() >= COUNTER_FROM:
		return _counter()
	return false

func _counter() -> bool:
	_queued = 0.0
	return _begin(COUNTER, Act.SWING, true)

## countering: aim at the threat, whatever the stick says (it may still say back).
func _begin(swing: Dictionary, kind: int, countering := false) -> bool:
	if body.stamina < 4.0:
		exhausted.emit()
		return false
	body.spend_stamina(swing.cost)
	if kind == Act.SWING:
		step = (COMBO.find(swing) + 1) % COMBO.size()
	_swing = swing
	_landed = false
	_queued = 0.0
	_boost = EMPOWER_POWER if empowered > 0.0 else 1.0
	empowered = 0.0
	direction = _aim(countering)
	body.face(direction)
	body.push(direction * float(swing.step))
	_change(kind)
	body.act_out(swing.clip, &"attack")
	Audio.sfx(&"staff_swing", body.global_position)
	Effects.swing(body, direction, swing)
	return true

## Swings bend toward a creature that is close and roughly ahead.
func _aim(ignore_wish := false) -> Vector3:
	var wish: Vector3 = Vector3.ZERO if ignore_wish else body.wish_direction()
	var held: Node3D = body.focus_target()
	if held != null:
		var to := held.global_position - body.global_position
		to.y = 0.0
		if to.length() < 4.2 and to.length() > 0.05 and (body.locked_on() or wish.length() <= 0.1):
			return to.normalized()
	var ahead: Vector3 = wish if wish.length() > 0.1 else body.facing()
	var best := ahead
	var score := 0.35
	for creature in get_tree().get_nodes_in_group(&"creatures"):
		var gap: Vector3 = creature.global_position - body.global_position
		gap.y = 0.0
		if creature.can_be_hit() and gap.length() < 4.2 and gap.length() > 0.05:
			var match_up := ahead.dot(gap.normalized()) - gap.length() * 0.08
			if match_up > score:
				score = match_up
				best = gap.normalized()
	return best.normalized()

## Which way a roll would go. Holding away from the threat (or from where Pip
## faces) rolls backward and keeps him facing it; anything else rolls forward.
func plan_roll(steer: Vector3) -> Dictionary:
	var facing: Vector3 = body.facing()
	var threat: Vector3 = body.threat_direction()
	var front := threat if threat.length() > 0.1 else facing
	steer.y = 0.0
	if steer.length() > 0.1:
		var way := steer.normalized()
		if way.dot(front) < -0.5:
			return {"back": true, "direction": way, "face": front}
		return {"back": false, "direction": way, "face": way}
	var ahead := front if body.locked_on() else facing
	return {"back": false, "direction": ahead, "face": ahead}

## steer: the stick in world space; the player's own input when left out.
func dodge(steer: Variant = null) -> bool:
	var cancel: bool = act in [Act.SWING, Act.CHARGE, Act.HEAVY] and body.has_ability(&"dodge_cancel")
	var late: bool = act == Act.SWING and clock > float(_swing.next)
	if not (act == Act.FREE or cancel or late or act == Act.CHARGE):
		return false
	if body.stamina < DODGE_COST * 0.5:
		exhausted.emit()
		return false
	var plan := plan_roll(steer if steer is Vector3 else body.wish_direction())
	# Dodge bypasses normal movement. Discard any remaining attack impulse
	# so it cannot resume when the dodge ends.
	body.push(Vector3.ZERO)
	body.spend_stamina(DODGE_COST)
	rolling_back = plan.back
	direction = plan.direction
	body.face(plan.face)
	charge = 0.0
	_queued = 0.0
	_combo_window = 0.0
	_rewarded = false
	_threats = get_tree().get_nodes_in_group(&"creatures").filter(_could_reach)
	_change(Act.DODGE)
	body.act_out(roll().clip, &"")
	Audio.sfx(&"jump", body.global_position, -4.0)
	Effects.dust(body, body.global_position, 0.7)
	return true

## Whether a creature's strike would land on Pip where he stands now.
func _could_reach(creature: Node3D) -> bool:
	if not creature.can_be_hit():
		return false
	var gap: Vector3 = body.global_position - creature.global_position
	if absf(gap.y) > 1.5:
		return false
	gap.y = 0.0
	var data: Dictionary = creature.data
	var heading: Vector3 = creature.get("_heading")
	return gap.length() <= float(data.reach) and (gap.length() <= float(data.radius) or rad_to_deg(heading.angle_to(gap)) <= float(data.arc) * 0.5)

## A strike that lands inside the safe window on a creature that had Pip in its
## sights: he rolled clean through it, whether or not he is still in reach.
func _watch_for_strikes() -> void:
	if _rewarded or not _in_safe_window():
		return
	for creature in get_tree().get_nodes_in_group(&"creatures"):
		if not creature.can_be_hit() or creature.state != creature.State.STRIKE:
			continue
		var impact: float = creature.data.impact
		# Within a tick or two of the blow, whichever of the two ran first.
		if creature.clock < impact - 0.02 or creature.clock > impact + 0.05:
			continue
		if creature in _threats or _could_reach(creature):
			_rewarded = true
			empowered = EMPOWER_TIME
			body.restore_stamina(PERFECT_REFUND)
			body.flash_cue()
			Effects.ring(body, 0.5, 1.7, Color(0.72, 0.93, 1.0))
			Audio.sfx(&"pickup", body.global_position, -4.0, 1.45)
			_slow()
			perfect_dodge.emit(creature)
			return

func _slow() -> void:
	if _slowed:
		return
	_slowed = true
	_slow_id += 1
	var id := _slow_id
	var before := Engine.time_scale
	var slow := before * SLOW_FACTOR
	Engine.time_scale = slow
	body.get_tree().create_timer(SLOW_SECONDS, true, false, true).timeout.connect(func() -> void:
		if _slowed and id == _slow_id:
			_slowed = false
			if is_equal_approx(Engine.time_scale, slow):
				Engine.time_scale = before)

## Cut the slow motion short: the fight is being reset or the scene left, and
## the restore timer may never reach a staff that is gone.
func _end_slow() -> void:
	if _slowed:
		_slowed = false
		Engine.time_scale = 1.0

func _exit_tree() -> void:
	_end_slow()

func flinch(from: Vector3) -> void:
	charge = 0.0
	_queued = 0.0
	safe_for = HURT_SAFE
	direction = body.global_position - from
	direction.y = 0.0
	_change(Act.HURT)
	body.visual.play_action(&"hurt")

func fall() -> void:
	_change(Act.DOWN)
	body.visual.play_action(&"fall")

func clear() -> void:
	_end_slow()
	charge = 0.0
	empowered = 0.0
	_boost = 1.0
	_queued = 0.0
	step = 0
	safe_for = 0.0
	var was := act
	_change(Act.FREE)
	if was == Act.DOWN:
		body.visual.play_action(&"idle")

func tick(delta: float, holding: bool) -> void:
	clock += delta
	safe_for = maxf(0.0, safe_for - delta)
	_queued = maxf(0.0, _queued - delta)
	_combo_window = maxf(0.0, _combo_window - delta)
	if empowered > 0.0:
		empowered = maxf(0.0, empowered - delta)
		if empowered <= 0.0:  # spent bonuses are zeroed elsewhere and stay quiet
			Effects.ring(body, 1.1, 0.35, Color(0.55, 0.66, 0.85))
			Audio.sfx(&"pickup", body.global_position, -12.0, 1.15)
			empower_expired.emit()
	match act:
		Act.SWING, Act.HEAVY:
			if not _landed and clock >= float(_swing.land):
				_landed = true
				_connect()
			if clock >= float(_swing.next):
				if _queued > 0.0:
					_begin(COMBO[step] if act == Act.SWING else COMBO[0], Act.SWING)
				elif act == Act.SWING and holding and body.has_ability(&"charged_strike"):
					charge = 0.0
					_change(Act.CHARGE)
				elif clock >= float(_swing.time):
					_combo_window = 0.35 if act == Act.SWING else 0.0
					_change(Act.FREE)
		Act.CHARGE:
			charge = minf(1.0, charge + delta / CHARGE_TIME)
			direction = _aim()
			body.face(direction)
			if not holding:
				if charge >= 1.0:
					charge = 0.0
					_begin(HEAVY, Act.HEAVY)
				else:
					charge = 0.0
					_change(Act.FREE)
		Act.DODGE:
			_watch_for_strikes()
			if _queued > 0.0 and roll_progress() >= COUNTER_FROM:
				_counter()
			elif clock >= float(roll().time):
				_change(Act.FREE)
		Act.HURT:
			if clock >= HURT_TIME:
				_change(Act.FREE)

func dodge_velocity() -> Vector3:
	var ease_out := 1.0 - pow(roll_progress(), 2.0)
	return direction * float(roll().speed) * maxf(ease_out, 0.0) * (0.75 if body.cart_attached else 1.0)

func _connect() -> void:
	var heavy := act == Act.HEAVY
	var hit := false
	for creature in get_tree().get_nodes_in_group(&"creatures"):
		if not creature.can_be_hit():
			continue
		var gap: Vector3 = creature.global_position - body.global_position
		if absf(gap.y) > 1.6:
			continue
		gap.y = 0.0
		var distance := maxf(0.0, gap.length() - float(creature.body_radius()))
		if distance > REACH or (gap.length() > 0.3 and rad_to_deg(direction.angle_to(gap)) > ARC):
			continue
		var amount: float = body.strike_damage() * float(_swing.power) * _boost
		var dealt: float = creature.take_hit(amount, body.global_position, heavy)
		if dealt <= 0.0:
			continue
		hit = true
		blow_landed.emit(creature, dealt)
		if heavy:
			_stagger(creature)
		var spot: Vector3 = body.global_position + gap.normalized() * minf(gap.length(), REACH) + Vector3.UP * 0.8
		Effects.chips(body, spot, 1.6 if heavy else 1.0)
	if hit:
		var finisher: bool = _swing == COMBO[2]
		body.hit_stop(STOP_HEAVY if heavy else (STOP_FINISHER if finisher else STOP_LIGHT))
		body.shake(0.42 if heavy else (0.32 if finisher else 0.18))
		if heavy or finisher:
			body.punch(1.0 if heavy else 0.6)

## A charged blow shoves a living creature back and leaves it open.
func _stagger(creature: Node3D) -> void:
	var away: Vector3 = creature.global_position - body.global_position
	away.y = 0.0
	creature.stagger(away.normalized() * HEAVY_SHOVE, HEAVY_STAGGER)
