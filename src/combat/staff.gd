extends Node
## Pip's fighting: a three-swing combo, a held heavy blow, a dodge with brief
## invulnerability, and flinching. The player script moves the body; this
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
const DODGE_TIME := 0.42
const DODGE_SAFE := Vector2(0.03, 0.30)
const DODGE_COST := 22.0
const DODGE_SPEED := 8.6
const HURT_TIME := 0.38
const HURT_SAFE := 0.75

signal act_changed(act: int)
signal blow_landed(creature: Node3D, amount: float)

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

func _change(next: int) -> void:
	act = next
	clock = 0.0
	act_changed.emit(act)

func is_invulnerable() -> bool:
	return safe_for > 0.0 or act == Act.DOWN or (act == Act.DODGE and clock >= DODGE_SAFE.x and clock <= DODGE_SAFE.y)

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
	if act == Act.SWING or act == Act.HEAVY or act == Act.DODGE:
		_queued = 0.25
	return false

func _begin(swing: Dictionary, kind: int) -> bool:
	if body.stamina < 4.0:
		return false
	body.spend_stamina(swing.cost)
	if kind == Act.SWING:
		step = (COMBO.find(swing) + 1) % COMBO.size()
	_swing = swing
	_landed = false
	_queued = 0.0
	direction = _aim()
	body.face(direction)
	body.push(direction * float(swing.step))
	_change(kind)
	body.act_out(swing.clip, &"attack")
	Audio.sfx(&"staff_swing", body.global_position)
	Effects.swing(body, direction, swing)
	return true

## Swings bend toward a creature that is close and roughly ahead.
func _aim() -> Vector3:
	var wish: Vector3 = body.wish_direction()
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

func dodge() -> bool:
	var cancel: bool = act in [Act.SWING, Act.CHARGE, Act.HEAVY] and body.has_ability(&"dodge_cancel")
	var late: bool = act == Act.SWING and clock > float(_swing.next)
	if not (act == Act.FREE or cancel or late or act == Act.CHARGE) or body.stamina < DODGE_COST * 0.5:
		return false
	# Dodge bypasses normal movement. Discard any remaining attack impulse
	# so it cannot resume when the dodge ends.
	body.push(Vector3.ZERO)
	body.spend_stamina(DODGE_COST)
	var wish: Vector3 = body.wish_direction()
	direction = wish.normalized() if wish.length() > 0.1 else -body.facing()
	charge = 0.0
	_combo_window = 0.0
	_change(Act.DODGE)
	body.act_out(&"dodge", &"")
	Audio.sfx(&"jump", body.global_position, -4.0)
	Effects.dust(body, body.global_position, 0.7)
	return true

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
	charge = 0.0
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
			if clock >= DODGE_TIME:
				_change(Act.FREE)
				if _queued > 0.0:
					press()
		Act.HURT:
			if clock >= HURT_TIME:
				_change(Act.FREE)

func dodge_velocity() -> Vector3:
	var ease_out := 1.0 - pow(clock / DODGE_TIME, 2.0)
	return direction * DODGE_SPEED * maxf(ease_out, 0.0) * (0.75 if body.cart_attached else 1.0)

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
		var amount: float = body.strike_damage() * float(_swing.power)
		var dealt: float = creature.take_hit(amount, body.global_position, heavy)
		if dealt <= 0.0:
			continue
		hit = true
		blow_landed.emit(creature, dealt)
		var spot: Vector3 = body.global_position + gap.normalized() * minf(gap.length(), REACH) + Vector3.UP * 0.8
		Effects.chips(body, spot, 1.6 if heavy else 1.0)
	if hit:
		body.hit_stop(0.11 if heavy else 0.06)
		body.shake(0.42 if heavy else 0.24)
