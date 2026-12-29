extends RefCounted
## Choreography. Every blow has somebody giving it and somebody taking it: the one closes to
## reach, the other parries, slips aside, is thrown back, or goes down and stays down.
##   var f = Fight.new(stage)
##   f.post(a, x, z); f.post(b, x, z)
##   f.strike(1.0, a, b, &"block"); f.strike(1.7, b, a, &"kill")
##   f.done()
## Blows must be laid down in the order they land. Times are when they land.
const Fx = preload("res://src/cinematic/fx.gd")
const WIND_UP := 0.20          # from the start of the thrust until it lands
## From the feet to the point of the weapon at full stretch, in heights.
const REACH := {"ember": 0.70, "commander": 0.84}
const PACE := 5.5              # cm a second when closing in
var stage
var _keys: Dictionary = {}     # actor -> [[t, Vector3], ...]
var _swings: Dictionary = {}
var _moves: Dictionary = {}    # actor -> [[t, clip, from, speed, blend], ...]
var _sparks: Array = []
var _dust: Array = []

func _init(on) -> void:
	stage = on

## Where a fighter starts. With a height it is held to it; without, it follows the ground.
func post(actor, x: float, z: float, y: float = INF) -> void:
	_keys[actor] = [[-1.0, Vector3(x, y, z)]]
	_swings[actor] = 0
	_moves[actor] = [_guard(-1.0)]
	actor.crisp = true

func post_at(actor, p: Vector3, held: bool = false) -> void:
	post(actor, p.x, p.z, p.y if held else INF)

func where(actor) -> Vector3:
	return _keys[actor][-1][1]

func _key(actor, t: float, p: Vector3) -> void:
	var keys: Array = _keys[actor]
	keys.append([maxf(t, keys[-1][0] + 0.01), p])

func _way(a: Vector3, b: Vector3) -> Vector3:
	var way := b - a
	if not is_finite(way.y):
		way.y = 0.0
	return way

## Move to a mark, leaving at `from` and there at `to`.
func go(actor, from: float, to: float, p: Vector3) -> void:
	var here := where(actor)
	if not is_finite(here.y):
		p.y = INF
	_key(actor, from, here)
	_key(actor, to, p)

func _guard(t: float) -> Array:
	return [t, &"attack2", 0.11, 0.0, 0.16]

## A move cuts off whatever was still to come of the one before.
func _move(actor, t: float, clip: StringName, from: float, speed: float, blend: float, then: float = INF) -> void:
	var moves: Array = _moves[actor]
	while moves.size() > 1 and moves[-1][0] >= t:
		moves.pop_back()
	moves.append([t, clip, from, speed, blend])
	if is_finite(then):
		moves.append(_guard(then))

## Out with the weapon, and leave it there long enough to be seen.
func _thrust(actor, t: float, held: float) -> void:
	_swings[actor] += 1
	var clip := &"attack" if _swings[actor] % 2 == 1 else &"attack2"
	_move(actor, t - WIND_UP, clip, 0.02, 0.9, 0.08)
	_move(actor, t, clip, 0.20, 0.16 / held, 0.0, t + held)

func strike(t: float, a, b, kind: StringName, push: float = 0.55) -> void:
	var pa := where(a)
	var pb := where(b)
	var gap := _way(pa, pb)
	var way := gap.normalized()
	var reach: float = REACH.get(a.role, 0.80) * a.height + 0.06 * b.height
	var goal := pb - way * reach
	var run := maxf(0.2, (gap.length() - reach) / PACE)
	_key(a, t - 0.04 - run, pa)
	_key(a, t - 0.04, goal)
	_key(a, t + (0.5 if kind == &"kill" else 0.2), goal + way * 0.12)
	_key(a, t + (0.75 if kind == &"kill" else 0.42), goal - way * 0.15)
	a.face(t - 0.04 - run, b)
	if kind != &"ambush":
		b.face(t - 0.5, a)
	_thrust(a, t, 0.62 if kind == &"kill" else 0.26)
	a.knock(t - 0.05, -0.10)
	stage.mood(maxf(0.0, t - WIND_UP), a, &"angry")
	var mid := Vector3.INF
	match kind:
		&"block":
			# The weapon comes up across the body, square in the way.
			_move(b, t - 0.13, &"attack2", 0.0, 0.08, 0.09, t + 0.24)
			b.knock(t, 0.10)
			a.knock(t, 0.08)
			_shove(b, t, pb, way * push * 0.3)
			_flash(t, a, b)
			stage.sound(t, &"clash", _mark(pa, pb), -2.0)
		&"dodge":
			_move(b, t - 0.2, &"dodge", 0.0, 1.0, 0.06, t + 0.24)
			var aside := way.cross(Vector3.UP) * (1.0 if _swings[b] % 2 == 0 else -1.0)
			_key(b, t - 0.16, pb)
			_key(b, t + 0.12, pb + aside * 0.75 + way * 0.15)
			stage.sound(t, &"staff_swing", _mark(pa, pb), -3.0)
		&"kill", &"ambush":
			_move(b, t, &"fall", 0.0, 1.0, 0.05)
			stage.mood(t, b, &"afraid")
			b.knock(t, 0.16)
			_shove(b, t, pb, way * (push + 0.35))
			b.face(t, atan2(way.x, way.z))
			_puff(t + 0.72, b)
			stage.sound(t, &"hit", _mark(pa, pb), 1.0)
			stage.sound(t + 0.72, &"land", _mark(pa, pb), -4.0)
		_:
			_move(b, t, &"hurt", 0.0, 1.0, 0.04, t + 0.46)
			b.knock(t, 0.30)
			_shove(b, t, pb, way * push)
			_puff(t, b)
			stage.sound(t, &"hit", _mark(pa, pb), -2.0)

func _shove(actor, t: float, from: Vector3, by: Vector3) -> void:
	_key(actor, t - 0.01, from)
	_key(actor, t + 0.16, from + by)

func _mark(a: Vector3, b: Vector3) -> Vector3:
	var p := (a + b) * 0.5
	if not is_finite(p.y):
		p.y = stage.footing().height(p.x, p.z)
	return p + Vector3.UP

## Blow for blow from `from` until `to`. With a `winner` the last one settles it.
func trade(a, b, from: float, to: float, seed_: int = 1, winner = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var one = a
	var other = b
	var t := from
	while t < to - 0.3:
		strike(t, one, other, [&"block", &"hit", &"block", &"dodge"][rng.randi() % 4], 0.45)
		t += rng.randf_range(0.52, 0.72)
		# Usually they take turns; now and then somebody presses home.
		if rng.randf() < 0.8:
			var keep = one
			one = other
			other = keep
	if winner != null:
		strike(maxf(t, to), winner, b if winner == a else a, &"kill")

## Hand every fighter its path.
func done() -> void:
	for actor in _keys:
		var path: Array = []
		for k in _keys[actor]:
			path.append([k[0], k[1].x, k[1].z] if not is_finite(k[1].y) else [k[0], k[1].x, k[1].y, k[1].z])
		actor.walk(path)
		actor.fight(_moves[actor])

# ---- sparks and dust ----------------------------------------------------------
func _pick(pool: Array, make: Callable) -> GPUParticles3D:
	# Three of each take turns; a stage keeps them between showings.
	var name := "spark" if pool == _sparks else "puff"
	if pool.is_empty():
		for i in 3:
			var p: GPUParticles3D = stage.get_node_or_null("%s%d" % [name, i])
			if p == null:
				p = make.call()
				p.name = "%s%d" % [name, i]
				stage.add_child(p)
			pool.append(p)
	var next: GPUParticles3D = pool.pop_front()
	pool.append(next)
	return next

func _small(p: GPUParticles3D, ring: float) -> GPUParticles3D:
	p.process_material.emission_ring_radius = ring
	p.process_material.emission_ring_inner_radius = 0.0
	return p

func _flash(t: float, a, b) -> void:
	var p := _pick(_sparks, func(): return _small(Fx.burst(Color(1.0, 0.76, 0.36, 1.0), 26, 4.6, 0.07, 0.4), 0.08))
	stage.cue(t, func():
		p.global_position = (a.global_position + b.global_position) * 0.5 + Vector3.UP * minf(a.height, b.height) * 0.68
		p.restart())

func _puff(t: float, b) -> void:
	var p := _pick(_dust, func(): return _small(Fx.burst(Color(0.80, 0.62, 0.44, 0.42), 22, 2.2, 0.8, 0.9), 0.5))
	stage.cue(t, func():
		p.global_position = b.global_position + Vector3.UP * 0.25
		p.restart())
