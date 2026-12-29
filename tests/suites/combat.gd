extends RefCounted
## Fighting, creature behaviour and the home-safety rule, run in real physics.
const Player = preload("res://src/player.gd")
const Hazard = preload("res://src/hazard.gd")
const Species = preload("res://src/combat/species.gd")
const Senses = preload("res://src/combat/senses.gd")
const Progression = preload("res://src/combat/progression.gd")
const FIELD := Vector3(60, 0, 60)
const Staff = preload("res://src/combat/staff.gd")
const FAST := 8.0                    # the suite's clock: 1/60 game second a tick
const BACK := Vector3(0, 0, 1)      # Pip faces -z in these tests
const AHEAD := Vector3(0, 0, -1)

var t
var tree: SceneTree
var arena: Node3D

func run(suite, scene_tree) -> void:
	t = suite
	tree = scene_tree
	var ticks := Engine.physics_ticks_per_second
	var steps := Engine.max_physics_steps_per_frame
	# Eight times real speed with the same 1/60 s step.
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 16
	Engine.time_scale = 8.0
	arena = Node3D.new()
	tree.root.add_child(arena)
	var ground := StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(400, 1, 400)
	box.position.y = -0.5
	ground.add_child(box)
	arena.add_child(ground)
	_progression()
	_senses()
	await _staff()
	await _fork_moves()
	await _plant_windows()
	await _cancel_lunge()
	await _rolls()
	await _roll_attack()
	await _perfect_dodge()
	await _heavy_impact()
	await _lock_on()
	await _tumble()
	await _stagger_api()
	await _punish_window()
	await _tells()
	await _committed_aim()
	await _separation()
	await _time_restored()
	await _lock_camera()
	await _step_ups()
	await _apex()
	await _landing()
	await _recenter()
	await _switching()
	await _halting()
	await _landing_sounds()
	await _winded_cues()
	await _empower_cues()
	await _flash_safety()
	await _vitals()
	for species: StringName in Species.DATA:
		await _hunt(species)
		await _early_and_late(species)
	await _home_safety()
	await _older_contract()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = ticks
	Engine.max_physics_steps_per_frame = steps
	arena.queue_free()
	await tree.process_frame

func _pip(at: Vector3) -> CharacterBody3D:
	var pip := Player.new()
	pip.position = at
	arena.add_child(pip)
	return pip

func _creature(species: StringName, at: Vector3, target: Node3D) -> Node3D:
	var beast := Hazard.new()
	beast.species = species
	beast.origin = at
	beast.target = target
	beast.position = at
	arena.add_child(beast)
	return beast

func _wait(seconds: float) -> void:
	for i in range(int(seconds * 60.0)):
		await tree.physics_frame

func _until(test: Callable, limit: float) -> bool:
	for i in range(int(limit * 60.0)):
		if test.call():
			return true
		await tree.physics_frame
	return test.call()

func _progression() -> void:
	t.check(Progression.level_for(0) == 1 and Progression.level_for(100) == 3 and Progression.level_for(9999) == Progression.LEVELS.size(), "experience maps to levels")
	t.check(&"sneak" in Progression.abilities_at(1) and not &"charged_strike" in Progression.abilities_at(1), "Pip starts able to sneak, not to charge")
	t.check(&"dodge_cancel" in Progression.abilities_at(3), "dodge cancel arrives at level three")

func _senses() -> void:
	var data := Species.of(&"scorpion")
	var walking := {"speed": 3.6, "noise": 5.0}
	var sneaking := {"speed": 1.7, "noise": 2.0, "sneaking": true}
	var hidden := {"speed": 1.7, "noise": 2.0, "sneaking": true, "cover": 0.9}
	t.check(Senses.sight(8, 0, data, walking) > 0.0, "a walking ant ahead is seen")
	t.check(Senses.sight(8, 0, data, sneaking) == 0.0, "sneaking shortens sight")
	t.check(Senses.sight(4, 0, data, hidden) == 0.0 and Senses.sight(4, 0, data, sneaking) > 0.0, "tall grass hides a sneaking ant")
	t.check(Senses.sight(5, 170, data, walking) == 0.0, "nothing is seen behind")
	t.check(Senses.hearing(4, data, walking) > 0.0 and Senses.hearing(4, data, sneaking) == 0.0, "walking is heard, sneaking is not")

func _staff() -> void:
	var pip := _pip(FIELD)
	await _wait(0.3)
	var beast := _creature(&"spider", FIELD + Vector3(0, 0, -1.9), null)
	await _wait(0.05)
	pip.visual.rotation.y = 0.0
	var before: float = beast.health
	t.check(pip.attack(), "a light swing starts")
	t.check(beast.health == before, "the blow does not land on the first frame")
	await _wait(0.3)
	t.check(beast.health < before, "the staff connects")
	t.check(pip.stamina < pip.max_stamina, "swings cost stamina")
	await _wait(0.8)
	t.check(not pip.staff.busy(), "Pip recovers from the swing")
	before = pip.health
	t.check(pip.dodge(), "a dodge starts")
	await _wait(0.1)
	pip.take_damage(50.0, FIELD)
	t.check(pip.health == before, "the dodge is briefly invulnerable")
	await _wait(1.0)
	pip.take_damage(10.0, FIELD)
	t.check(is_equal_approx(pip.health, before - 10.0), "an exposed Pip is hurt")
	pip.take_damage(10.0, FIELD)
	t.check(is_equal_approx(pip.health, before - 10.0), "a flinch gives a moment of mercy")
	pip.stamina = 0.0
	await _wait(0.9)
	t.check(pip.stamina > 0.0, "stamina returns")
	beast.free()
	pip.free()

## A dodge replaces the whole attack, even on the input frame before physics
## has applied its first forward step. Check position, not just the act flag.
func _cancel_lunge() -> void:
	var pip := _pip(FIELD)
	await _wait(0.2)
	pip.face(Vector3.FORWARD)
	t.check(pip.attack() and not pip.dodge(), "a beginner cannot cancel a fresh swing")
	await _wait(0.7)
	t.check(pip.position.z < FIELD.z, "a rejected dodge keeps the swing's forward step")
	pip.apply_xp(100)
	for heavy in [false, true]:
		var label := "heavy" if heavy else "light"
		pip.reset_vitals()
		pip.face(Vector3.FORWARD)
		pip.attack()
		if heavy:
			pip.staff.tick(0.4, true)
			pip.staff.tick(0.6, true)
			pip.staff.tick(0.01, false)
			t.check(pip.staff.act == Player.Staff.Act.HEAVY, "the charged blow starts before cancellation")
		var start: float = pip.position.z
		t.check(pip.dodge(BACK), "level three can cancel a fresh %s swing" % label)
		var furthest := start
		for i in range(48):
			await tree.physics_frame
			furthest = maxf(furthest, pip.position.z)
		t.check(furthest > start + 1.0 and is_equal_approx(furthest, pip.position.z),
			"the cancelled %s lunge never pulls Pip back into danger after dodging" % label)
	# A forward roll discards the swing's impulse too: it travels no further
	# than the same roll from standing.
	var travelled := []
	for swinging in [false, true]:
		pip.reset_vitals()
		pip.position = FIELD
		pip.velocity = Vector3.ZERO
		pip.face(Vector3.FORWARD)
		await _wait(0.2)
		if swinging:
			pip.attack()
		var from: float = pip.position.z
		pip.dodge(AHEAD)
		await _wait(0.9)
		travelled.append(from - pip.position.z)
	t.check(absf(travelled[1] - travelled[0]) < 0.12, "a cancelled swing adds nothing to a forward roll (%.2f, %.2f)" % travelled)
	pip.free()

## A still creature posed for one test.
func _dummy(at: Vector3, facing_to: Vector3) -> Node3D:
	var beast := _creature(&"spider", at, null)
	beast.set_physics_process(false)
	beast.set("_heading", (facing_to - at).normalized())
	return beast

func _ready_pip(xp: int = 100) -> CharacterBody3D:
	var pip := _pip(FIELD)
	pip.apply_xp(xp)
	pip.reset_vitals()
	await _wait(0.2)
	pip.face(Vector3.FORWARD)
	return pip

func _rolls() -> void:
	var pip = await _ready_pip()
	var cases := [["forward", AHEAD, false, AHEAD, AHEAD], ["backward", BACK, true, BACK, AHEAD],
		["neutral", Vector3.ZERO, false, AHEAD, AHEAD], ["sideways", Vector3.RIGHT, false, Vector3.RIGHT, Vector3.RIGHT]]
	var reach := {}
	for c in cases:
		pip.reset_vitals()
		pip.position = FIELD
		pip.velocity = Vector3.ZERO
		pip.face(Vector3.FORWARD)
		await _wait(0.2)
		var from: Vector3 = pip.position
		t.check(pip.dodge(c[1]), "%s: the roll starts" % c[0])
		var fast: Vector3 = pip.staff.dodge_velocity()
		t.check(pip.staff.rolling_back == c[2] and fast.normalized().dot(c[3]) > 0.99, "%s: right roll, right way" % c[0])
		t.check(is_equal_approx(fast.length(), Staff.ROLLS[c[2]].speed), "%s: starts at its own speed" % c[0])
		await _wait(0.2)
		t.check(pip.facing().dot(c[4]) > 0.95, "%s: Pip faces %s" % [c[0], "the front he left" if c[2] else "the way he rolls"])
		await _wait(0.6)
		var moved: Vector3 = pip.position - from
		reach[c[0]] = moved.dot(c[3])
		t.check(reach[c[0]] > 1.5 and pip.staff.act == Staff.Act.FREE, "%s: covers ground and ends (%.2f)" % [c[0], reach[c[0]]])
	t.check(reach.forward > reach.backward, "the forward roll goes further than the backward one")
	for back in [false, true]:
		pip.reset_vitals()
		pip.face(Vector3.FORWARD)
		pip.dodge(BACK if back else AHEAD)
		var safe: Vector2 = Staff.ROLLS[back].safe
		var seen := []
		for at in [safe.x - 0.01, safe.x + 0.01, safe.y - 0.01, safe.y + 0.01]:
			pip.staff.clock = at
			seen.append(pip.is_invulnerable())
		t.check(seen == [false, true, true, false], "%s roll is safe only inside its window" % ("back" if back else "forward"))
		pip.staff.clear()
	pip.free()

func _roll_attack() -> void:
	for back in [false, true]:
		var label := "backward" if back else "forward"
		var pip = await _ready_pip()
		pip.dodge(BACK if back else AHEAD)
		var after_roll: float = pip.stamina
		t.check(not pip.attack() and pip.staff.act == Staff.Act.DODGE, "%s: an early press waits" % label)
		await _until(func() -> bool: return pip.staff.act == Staff.Act.SWING, 0.6)
		t.check(pip.staff.act == Staff.Act.SWING and pip.staff.get("_swing") == Staff.COUNTER, "%s: then the counter fires out of the roll" % label)
		t.check(is_equal_approx(pip.stamina, after_roll - Staff.COUNTER.cost) and Staff.COUNTER.cost < Staff.COMBO[0].cost, "%s: and it is cheap" % label)
		t.check(pip.facing().dot(AHEAD) > 0.95, "%s: aimed ahead" % label)
		var from: float = pip.position.z
		await _wait(0.2)
		t.check(from - pip.position.z > 0.25, "%s: it lunges forward" % label)
		pip.free()
	var late = await _ready_pip()
	late.dodge(AHEAD)
	late.staff.clock = Staff.ROLLS[false].time * 0.8
	t.check(late.attack() and late.staff.get("_swing") == Staff.COUNTER, "a press late in the roll counters at once")
	late.free()

func _perfect_dodge() -> void:
	var pip = await _ready_pip()
	var beast := _dummy(FIELD + Vector3(0, 0, -1.6), FIELD)
	var heard := []
	pip.staff.perfect_dodge.connect(func(c): heard.append(c))
	var speed_before := Engine.time_scale
	pip.dodge(BACK)
	var spent: float = pip.stamina
	beast.state = Hazard.State.STRIKE
	beast.clock = beast.data.impact
	pip.position.z += 2.0  # already clear of the blow when it lands
	pip.staff.tick(0.05, false)
	t.check(heard == [beast] and pip.staff.empowered > 0.0, "rolling through a strike is a perfect dodge")
	t.check(is_equal_approx(pip.stamina, spent + Staff.PERFECT_REFUND) and Staff.PERFECT_REFUND < Staff.DODGE_COST, "it refunds part of the cost")
	t.check(Engine.time_scale < speed_before, "with a moment of slow motion")
	pip.staff.tick(0.01, false)
	t.check(heard.size() == 1, "one strike rewards once")
	await tree.create_timer(Staff.SLOW_SECONDS + 0.1, true, false, true).timeout
	t.check(is_equal_approx(Engine.time_scale, speed_before), "time returns to what it was")
	# The empowered counter hits harder than a plain one, once.
	beast.state = Hazard.State.STALK
	var hits := []
	for empowered in [true, false]:
		pip.staff.clear()
		pip.stamina = pip.max_stamina
		pip.position = FIELD
		pip.face(Vector3.FORWARD)
		if empowered:
			pip.staff.empowered = 1.0
		pip.attack()
		var before: float = beast.health
		beast.set("_age", beast.get("_age") + 1.0)
		pip.staff.tick(Staff.COMBO[0].land + 0.01, false)
		hits.append(before - beast.health)
		pip.staff.set("step", 0)
	t.check(hits[0] > hits[1] and hits[1] > 0.0, "the counter-strike bonus adds damage and is used up (%.1f, %.1f)" % hits)
	# Nothing to dodge: no reward.
	pip.staff.clear()
	pip.position = FIELD + Vector3(0, 0, 8)
	pip.stamina = pip.max_stamina
	beast.state = Hazard.State.STRIKE
	beast.clock = beast.data.impact
	pip.dodge(BACK)
	pip.staff.tick(0.05, false)
	t.check(heard.size() == 1, "a strike that never threatened him earns nothing")
	beast.free()
	pip.free()
	# The real thing: a creature winds up and strikes by itself.
	pip = await _ready_pip()
	beast = _creature(&"scorpion", FIELD + Vector3(0, 0, -2.0), pip)
	beast.set("_heading", Vector3(0, 0, 1))
	var got := []
	pip.staff.perfect_dodge.connect(func(c): got.append(c))
	beast.call("_enter", Hazard.State.WINDUP)
	await _until(func() -> bool: return beast.state == Hazard.State.WINDUP and beast.clock >= beast.data.windup - 0.02, 3.0)
	var health: float = pip.health
	pip.dodge(BACK)
	await _wait(0.6)
	t.check(got.size() == 1 and pip.health == health, "a timed roll through a live strike is perfect and unhurt")
	beast.free()
	pip.free()
	Engine.time_scale = speed_before

func _heavy_impact() -> void:
	var pip = await _ready_pip()
	var beast := _dummy(FIELD + Vector3(0, 0, -1.9), FIELD)
	beast.state = Hazard.State.WINDUP
	pip.attack()
	pip.staff.tick(0.4, true)
	pip.staff.tick(0.6, true)
	pip.staff.tick(0.01, false)
	beast.set("_age", beast.get("_age") + 1.0)
	beast.state = Hazard.State.WINDUP
	beast.set("_poise", 0.0)
	pip.set("_hold", 0.0)
	pip.staff.tick(Staff.HEAVY.land + 0.01, false)
	var held: float = pip.get("_hold")
	t.check(held >= 0.04 and held <= 0.065, "a heavy blow freezes 40 to 65 ms (%.3f)" % held)
	t.check((beast.get("_push") as Vector3).length() >= 4.0, "and shoves the creature back")
	t.check(beast.state == Hazard.State.STAGGER, "and breaks off its wind-up into a stagger")
	pip.hit_stop(1.0)
	t.check(pip.get("_hold") <= 0.065, "no freeze is ever longer than the clamp")
	for i in 3:
		pip.staff.clear()
		pip.stamina = pip.max_stamina
		pip.set("_hold", 0.0)
		beast.health = beast.max_health
		pip.staff.set("step", i)
		pip.staff.set("_combo_window", 0.3)
		pip.attack()
		beast.set("_age", beast.get("_age") + 1.0)
		pip.staff.tick(Staff.COMBO[i].land + 0.01, false)
		var stop: float = pip.get("_hold")
		var want: float = Staff.STOP_FINISHER if i == 2 else Staff.STOP_LIGHT
		t.check(is_equal_approx(stop, want), "combo swing %d freezes %.3f" % [i + 1, stop])
	beast.free()
	pip.free()

func _lock_on() -> void:
	var pip = await _ready_pip()
	t.check(not pip.toggle_lock(), "nothing to lock on to")
	var far := _dummy(FIELD + Vector3(0, 0, 6.0), FIELD)
	var near := _dummy(FIELD + Vector3(3.0, 0, 0), FIELD)
	t.check(pip.toggle_lock() and pip.focus_target() == near, "lock-on takes the nearest")
	await _wait(0.5)
	t.check(pip.facing().dot(Vector3.RIGHT) > 0.95, "Pip keeps a locked foe in front")
	pip.dodge(Vector3.LEFT)
	t.check(pip.staff.rolling_back and pip.facing().dot(Vector3.RIGHT) > 0.95, "rolling away from it is a back roll, still facing it")
	await _wait(0.8)
	t.check(not pip.toggle_lock() and not pip.locked_on(), "a second press lets go")
	near.free()
	t.check(pip.focus_target() == null, "an idle creature is not focused without a lock")
	far.state = Hazard.State.STALK
	far.global_position = pip.global_position + Vector3(0, 0, 3.0)
	t.check(pip.focus_target() == far, "a hunter close by is")
	far.free()
	pip.free()

## The hand-posed roll used when a model has no roll clips.
func _tumble() -> void:
	var pip = await _ready_pip()
	var model = pip.visual
	model.animate = false
	var sk: Skeleton3D = model.skeleton
	var life = model.get("_life")
	var head := sk.find_bone("head")
	var hips := sk.find_bone("hips")
	var low := INF
	var inverted := 0
	var lead := {}
	for back in [false, true]:
		for i in 41:
			sk.reset_bone_poses()
			life.apply_tumble(sk, i / 40.0, back)
			low = minf(low, life.lowest_point(sk))
			if sk.get_bone_global_pose(head).origin.y < sk.get_bone_global_pose(hips).origin.y:
				inverted += 1
			for b in sk.get_bone_count():
				if not sk.get_bone_global_pose(b).is_finite():
					t.check(false, "degenerate pose on bone %d" % b)
			if i == 14:
				lead[back] = sk.get_bone_global_pose(head).origin.z - sk.get_bone_global_pose(hips).origin.z
	t.check(low >= -0.001, "no joint or staff end goes through the floor (%.3f)" % low)
	t.check(inverted >= 6, "the body really goes head over heels (%d samples)" % inverted)
	t.check(lead[false] < -0.05 and lead[true] > 0.05, "forward leads with the head ahead, backward with it behind (%.2f, %.2f)" % [lead[false], lead[true]])
	sk.reset_bone_poses()
	life.apply_tumble(sk, 1.0, false)
	var q := sk.get_bone_pose_rotation(sk.find_bone("root"))
	t.check(q.angle_to(sk.get_bone_rest(sk.find_bone("root")).basis.get_rotation_quaternion()) < 0.01, "and ends upright")
	model.set_roll(-1.0)
	pip.free()

func _stagger_api() -> void:
	var beast := _creature(&"spider", FIELD, null)
	await _wait(0.1)
	var from := beast.global_position
	t.check(beast.stagger(Vector3(4, 3, 0), 0.6) and beast.state == Hazard.State.STAGGER, "stagger() staggers")
	await _wait(0.3)
	var moved := beast.global_position - from
	t.check(moved.x > 0.25 and absf(moved.z) < 0.05 and absf(moved.y) < 0.2, "it slides along the flat impulse (%.2f)" % moved.x)
	t.check(beast.stagger(Vector3.ZERO, 0.1) and beast.get("_stagger_for") == 0.6, "a shorter one does not cut it short")
	t.check(beast.state == Hazard.State.STAGGER, "still open half way")
	await _wait(0.45)
	t.check(beast.state == Hazard.State.STALK, "then it recovers")
	beast.take_hit(9999.0, from)
	t.check(not beast.stagger(Vector3.ONE, 1.0) and beast.state == Hazard.State.DEAD, "the dead cannot be staggered")
	beast.free()

## Run one strike against Pip and return the creature, now recovering.
func _struck_at(pip: CharacterBody3D, offset: Vector3) -> Node3D:
	var beast := _creature(&"scorpion", FIELD + Vector3(0, 0, -2.0), pip)
	beast.set("_heading", Vector3(0, 0, 1))
	beast.awareness = 1.0
	beast.call("_enter", Hazard.State.STRIKE)
	pip.position = FIELD + offset
	await _until(func() -> bool: return beast.state == Hazard.State.RECOVER, 2.0)
	return beast

func _punish_window() -> void:
	var waits := {}
	for missed in [false, true]:
		var pip = await _ready_pip()
		var beast: Node3D = await _struck_at(pip, Vector3(0, 0, 6.0) if missed else Vector3.ZERO)
		waits[missed] = beast.get("_recover_for")
		if missed:
			await _wait(float(beast.data.recover) + 0.2)
			t.check(beast.state == Hazard.State.RECOVER, "after a miss it is still open past the usual recovery")
			await _wait(Hazard.MISS_OPENING)
			t.check(beast.state != Hazard.State.RECOVER, "and then it moves again")
		beast.free()
		pip.free()
	t.check(is_equal_approx(waits[true] - waits[false], Hazard.MISS_OPENING), "a missed strike leaves a longer opening than a hit (%.2f, %.2f)" % [waits[true], waits[false]])

func _tells() -> void:
	var pitches := {}
	for species in [&"spider", &"scorpion", &"centipede"]:
		pitches[species] = Species.of(species).voice
		for back in [false, true]:
			var pip = await _ready_pip()
			var beast := _creature(species, FIELD + Vector3(0, 0, -1.8), pip)
			beast.set("_heading", Vector3(0, 0, 1))
			beast.awareness = 1.0
			var told: Array = []
			beast.telegraph.connect(func() -> void:
				told.append(beast.data.windup - beast.clock + beast.data.impact))
			var perfect: Array = []
			pip.staff.perfect_dodge.connect(func(c): perfect.append(c))
			beast.call("_enter", Hazard.State.WINDUP)
			await _until(func() -> bool: return told.size() > 0, 3.0)
			var health: float = pip.health
			await _wait(0.24)  # an ordinary reaction to the tell
			pip.dodge(BACK if back else AHEAD)
			await _wait(0.6)
			var label := "%s, %s roll" % [species, "back" if back else "forward"]
			t.check(told.size() == 1 and absf(told[0] - Hazard.TELL_LEAD) < 0.035, "%s: one tell, %.2f s before the blow" % [label, told[0] if told else -1.0])
			t.check(pip.health == health and perfect.size() == 1, "%s: reacting to the tell is a perfect dodge" % label)
			beast.free()
			pip.free()
			Engine.time_scale = FAST  # leaving mid slow-motion resets it to 1
	t.check(pitches.spider > pitches.centipede and pitches.centipede > pitches.scorpion, "each species hisses at its own pitch")

func _committed_aim() -> void:
	for species in [&"spider", &"scorpion", &"centipede"]:
		var pip = await _ready_pip()
		var beast := _creature(species, FIELD + Vector3(0, 0, -2.0), pip)
		beast.set("_heading", Vector3(0, 0, 1))
		beast.awareness = 1.0
		beast.call("_enter", Hazard.State.WINDUP)
		var start: Vector3 = beast.get("_heading")
		pip.position = FIELD + Vector3(2.0, 0, -2.0)
		await _wait(beast.commit_time() * 0.5)
		t.check((beast.get("_heading") as Vector3).angle_to(start) > 0.2, "%s: early in the wind-up it still tracks" % species)
		await _until(func() -> bool: return beast.clock >= beast.commit_time() + 0.02, 2.0)
		var locked: Vector3 = beast.get("_heading")
		pip.position = beast.position + Vector3(0, 0, -2.5)  # behind it
		await _until(func() -> bool: return beast.state == Hazard.State.RECOVER, 2.0)
		t.check((beast.get("_heading") as Vector3).angle_to(locked) < 0.001, "%s: once committed it never turns, through the strike" % species)
		t.check(beast.commit_time() <= beast.tell_time(), "%s: the aim is fixed by the time of the tell" % species)
		beast.free()
		pip.free()

func _separation() -> void:
	var one := _creature(&"spider", FIELD, null)
	var two := _creature(&"scorpion", FIELD, null)
	await _wait(1.5)
	var gap := Vector2(one.global_position.x - two.global_position.x, one.global_position.z - two.global_position.z).length()
	t.check(gap >= (one.body_radius() + two.body_radius()) * 0.9 and one.global_position.is_finite(), "two creatures on one spot move apart (%.2f)" % gap)
	one.free()
	two.free()

func _time_restored() -> void:
	var pip = await _ready_pip()
	Engine.time_scale = 1.0  # as in the game
	pip.staff.call("_slow")
	t.check(Engine.time_scale < 1.0, "slow motion is running")
	pip.staff.clear()
	t.check(Engine.time_scale == 1.0, "clear() restores the clock at once")
	# The first slow's timer must not cut a newer one short.
	await tree.create_timer(Staff.SLOW_SECONDS * 0.7, true, false, true).timeout
	pip.staff.call("_slow")
	await tree.create_timer(Staff.SLOW_SECONDS * 0.6, true, false, true).timeout
	t.check(Engine.time_scale < 1.0, "a stale restore timer leaves a new slow alone")
	pip.free()
	t.check(Engine.time_scale == 1.0, "leaving the scene mid-slow restores the clock")
	Engine.time_scale = FAST

func _lock_camera() -> void:
	var pip = await _ready_pip()
	var beast := _dummy(FIELD + Vector3(4.0, 0, 0), FIELD)
	pip.toggle_lock()
	pip.yaw = 0.0
	await _wait(1.6)
	var bearing := atan2(-4.0, 0.0)
	var off := absf(wrapf(pip.yaw - bearing, -PI, PI))
	t.check(off <= 0.45 and off >= 0.1, "lock-on eases the view to the foe, off the shoulder (%.2f rad)" % off)
	var settled: float = pip.yaw
	await _wait(0.3)
	t.check(absf(wrapf(pip.yaw - settled, -PI, PI)) < 0.02, "and then holds still")
	pip.pivot.looked(Vector2(0.1, 0))
	pip.yaw = settled + 1.0
	await _wait(0.3)
	t.check(is_equal_approx(pip.yaw, settled + 1.0), "the player's own look overrides it")
	var one: float = pip.pivot.lock_yaw(PI, Vector3.ZERO, Vector3(0.3, 0, 0.3), 0.016)
	t.check(one == PI, "a foe underfoot does not whip the view")
	beast.free()
	pip.free()

func _block(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = at
	arena.add_child(body)
	return body

## Run Pip forward (-z) into a block whose near face is 1 cm ahead. Returns his
## position after a second.
func _run_at(height: float, ceiling: float = 0.0, assist: float = 0.22) -> Vector3:
	var pip = await _ready_pip()
	pip.step_height = assist
	var things := [_block(FIELD + Vector3(0, height * 0.5, -4.0), Vector3(4, height, 6.0))]
	if ceiling > 0.0:
		things.append(_block(FIELD + Vector3(0, ceiling + 0.25, -4.0), Vector3(4, 0.5, 6.0)))
	await _wait(0.1)
	Input.action_press(&"move_forward")
	await _wait(0.9)
	Input.action_release(&"move_forward")
	var at: Vector3 = pip.position - FIELD
	pip.free()
	for thing in things:
		thing.free()
	return at

func _step_ups() -> void:
	for height in [0.12, 0.18, 0.22]:
		var at := await _run_at(height)
		t.check(at.z < -1.8 and absf(at.y - height) < 0.04, "runs up a %.2f cm ledge (z %.2f, y %.2f)" % [height, at.z, at.y])
	var bare := await _run_at(0.18, 0.0, 0.0)
	t.check(bare.z > -1.1 and bare.y < 0.1, "without the assist that ledge stops him (z %.2f)" % bare.z)
	for height in [0.3, 0.45]:
		var at := await _run_at(height)
		t.check(at.z > -1.1 and at.y < 0.1, "a %.2f cm wall stops him (z %.2f, y %.2f)" % [height, at.z, at.y])
	var low := await _run_at(0.18, 1.45)
	t.check(low.z > -1.1 and low.y < 0.1, "no step without headroom (z %.2f, y %.2f)" % [low.z, low.y])
	var pip = await _ready_pip()
	var beast := _dummy(FIELD + Vector3(0, 0, -1.6), FIELD)
	Input.action_press(&"move_forward")
	var highest := 0.0
	for i in 60:
		await tree.physics_frame
		highest = maxf(highest, pip.position.y - FIELD.y)
	Input.action_release(&"move_forward")
	t.check(highest < 0.1, "he does not step up onto a creature (%.2f)" % highest)
	beast.free()
	pip.free()

## Jump and return the gravity felt while rising fast and near the top.
func _jump_pulls(hold: bool) -> Dictionary:
	var pip = await _ready_pip()
	Input.action_press(&"jump")
	pip.set("_buffered", 0.1)
	var seen := {}
	var was := 0.0
	for i in 90:
		await tree.physics_frame
		var now: float = pip.velocity.y
		if not hold and i == 1:
			Input.action_release(&"jump")
		if i > 2 and not pip.is_on_floor():
			var pull := (was - now) * 60.0
			if was > 2.0 and now > 2.0:
				seen.rise = pull
			elif absf(was) < 0.5 and absf(now) < 0.5:
				seen.apex = pull
		was = now
	Input.action_release(&"jump")
	pip.free()
	return seen

func _apex() -> void:
	var held := await _jump_pulls(true)
	t.check(held.has("apex") and held.apex < held.rise * 0.7, "a held jump floats at the top (%.1f against %.1f)" % [held.get("apex", -1.0), held.get("rise", -1.0)])
	var tapped := await _jump_pulls(false)
	t.check(tapped.has("apex") and tapped.apex > held.apex * 2.0, "a released one does not (%.1f)" % tapped.get("apex", -1.0))

func _landing() -> void:
	var impacts := {}
	var dips := {}
	for drop in [0.8, 4.0]:
		var pip = await _ready_pip()
		var heard: Array = []
		pip.landed.connect(func(speed): heard.append(speed))
		pip.position.y += drop
		await _until(func() -> bool: return heard.size() > 0, 2.0)
		impacts[drop] = heard[0] if heard else 0.0
		dips[drop] = pip.pivot.get("_dip")
		t.check(heard.size() == 1 and pip.get("_hold") <= 0.0, "a %.1f cm drop lands once, with no hit-stop" % drop)
		await _wait(0.8)
		t.check(pip.pivot.get("_dip") == 0.0 and absf(pip.camera.v_offset) < 0.001, "and the view settles")
		pip.free()
	t.check(impacts[4.0] > impacts[0.8], "a longer fall lands harder (%.1f, %.1f)" % [impacts[0.8], impacts[4.0]])
	t.check(dips[0.8] == 0.0 and dips[4.0] > 0.0, "only the big drop dips the camera")

func _recenter() -> void:
	var pip = await _ready_pip()
	pip.face(Vector3.RIGHT)
	pip.yaw = 2.0
	pip.pitch = -0.7
	t.check(not pip.toggle_lock() and not pip.locked_on(), "nothing to lock: no lock")
	await _wait(0.1)
	var part: float = absf(angle_difference(pip.yaw, pip.visual.rotation.y))
	t.check(part > 0.1, "the camera eases rather than cuts")
	await _wait(0.8)
	t.check(absf(angle_difference(pip.yaw, pip.visual.rotation.y)) < 0.02 and absf(pip.pitch + 0.16) < 0.02, "and ends behind Pip, level")
	pip.yaw = 2.0
	pip.toggle_lock()
	pip.call("_look", Vector2(0.05, 0.0))
	var mine: float = pip.yaw
	await _wait(0.3)
	t.check(is_equal_approx(pip.yaw, mine), "the player's look cancels it")
	pip.free()

func _switching() -> void:
	var pip = await _ready_pip()
	t.check(not pip.switch_lock(1), "no switching without a lock")
	var middle := _dummy(FIELD + Vector3(0, 0, -3.0), FIELD)
	pip.toggle_lock()
	t.check(not pip.switch_lock(1) and pip.focus_target() == middle, "one foe: the lock stays put")
	var right := _dummy(FIELD + Vector3(3.0, 0, -3.0), FIELD)
	var left := _dummy(FIELD + Vector3(-3.5, 0, -3.0), FIELD)
	var away := _dummy(FIELD + Vector3(0, 0, -20.0), FIELD)
	t.check(pip.switch_lock(1) and pip.focus_target() == right, "+1 takes the foe to the right")
	t.check(pip.switch_lock(-1) and pip.focus_target() == middle, "-1 comes back")
	t.check(pip.switch_lock(-1) and pip.focus_target() == left, "-1 again goes left")
	t.check(pip.switch_lock(-1) and pip.focus_target() == right, "and round past the end")
	t.check(pip.focus_target() != away and pip.locked_on(), "out of range is never picked")
	for pair in [[KEY_BRACKETRIGHT, left], [KEY_BRACKETLEFT, right]]:
		var key := InputEventKey.new()
		key.physical_keycode = pair[0]
		key.pressed = true
		pip.call("_unhandled_input", key)
		t.check(pip.focus_target() == pair[1], "bracket keys switch")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	pip.call("_unhandled_input", wheel)
	t.check(pip.focus_target() == left, "so does the wheel")
	pip.switch_lock(1)  # middle
	await _wait(0.1)
	Input.action_press(&"look_right", 1.0)
	await _wait(0.4)
	t.check(pip.focus_target() == right, "a stick flick switches once, however long it is held")
	Input.action_release(&"look_right")
	await _wait(0.1)
	Input.action_press(&"look_left", 1.0)
	await _wait(0.1)
	Input.action_release(&"look_left")
	t.check(pip.focus_target() == middle and pip.locked_on(), "released, it can flick again")
	for beast in [middle, right, left, away]:
		beast.free()
	pip.free()

func _halting() -> void:
	var pip = await _ready_pip()
	var beast := _dummy(FIELD + Vector3(0, 0, -3.0), FIELD)
	pip.toggle_lock()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _wait(0.2)
	t.check(pip.sprinting and pip.locked_on(), "running, locked on")
	pip.set("_buffered", 0.13)
	pip.sneaking = true
	pip.can_move = false
	t.check(pip.get("_buffered") == 0.0 and not pip.sprinting and not pip.sneaking and not pip.locked_on(), "losing control clears jump, sprint, sneak and lock at once")
	await _wait(0.2)
	pip.can_move = true
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _wait(0.1)
	t.check(pip.position.y - FIELD.y < 0.05 and not pip.locked_on(), "and nothing fires when control returns")
	pip.apply_xp(100)
	pip.staff.press()
	pip.staff.tick(0.4, true)
	t.check(pip.staff.act == Staff.Act.CHARGE, "charging a blow")
	pip.can_move = false
	t.check(pip.staff.act == Staff.Act.FREE, "a held charge is dropped, not loosed")
	beast.free()
	pip.free()

func _heard(pip: CharacterBody3D) -> Array:
	var cues: Array = []
	pip.cued.connect(func(id, volume, pitch): cues.append([id, volume, pitch]))
	return cues

func _landing_sounds() -> void:
	var pip = await _ready_pip()
	var cues := _heard(pip)
	pip.landed.emit(3.0)
	t.check(cues.is_empty(), "a tiny drop is silent")
	pip.landed.emit(4.0)
	pip.landed.emit(7.5)
	t.check(cues.size() == 2 and cues[0][0] == &"land" and cues[1][0] == &"land", "landings tap and thump with the landing sound")
	t.check(cues[1][1] > cues[0][1] and cues[1][2] < 1.0 and cues[0][2] > 1.0, "the heavy one is louder and lower")
	cues.clear()
	pip.position.y += 4.0
	await _wait(1.2)
	t.check(cues.size() == 1 and cues[0][2] < 1.0, "a real big drop thumps once")
	pip.free()

func _winded_cues() -> void:
	var pip = await _ready_pip()
	var cues := _heard(pip)
	pip.stamina = 1.0
	pip.set("_since_effort", -10.0)  # hold off recovery for the test
	t.check(not pip.attack() and cues.size() == 1, "a swing with no stamina says so")
	t.check(not pip.attack() and cues.size() == 1, "mashing does not repeat it at once")
	await _wait(Player.WINDED_GAP + 0.1)
	pip.stamina = 1.0
	t.check(not pip.dodge(AHEAD) and cues.size() == 2, "so does a dodge")
	await _wait(Player.WINDED_GAP + 0.1)
	pip.stamina = pip.max_stamina
	cues.clear()
	t.check(pip.attack() and cues.is_empty(), "with stamina there is no cue")
	t.check(not pip.dodge(AHEAD) or pip.staff.act == Staff.Act.DODGE, "a press refused for timing alone is not a stamina matter")
	t.check(cues.is_empty(), "and stays quiet")
	pip.free()

func _empower_cues() -> void:
	var pip = await _ready_pip()
	var gone: Array = []
	pip.staff.empower_expired.connect(func(): gone.append(true))
	pip.staff.empowered = Staff.EMPOWER_TIME
	await _wait(Staff.EMPOWER_TIME - 0.2)
	t.check(gone.is_empty() and pip.staff.empowered > 0.0, "the bonus is still up just before 1.4 s")
	await _wait(0.5)
	t.check(gone.size() == 1 and pip.staff.empowered == 0.0, "running out announces it, once")
	pip.staff.empowered = 1.0
	pip.attack()
	await _wait(1.3)
	t.check(gone.size() == 1, "a bonus spent on a swing does not")
	pip.staff.empowered = 1.0
	pip.staff.clear()
	await _wait(1.2)
	t.check(gone.size() == 1, "nor does one cleared by a reset")
	pip.free()

func _lit(beast: Node3D) -> float:
	var most := 0.0
	for mat in beast.model.get("_mats"):
		var value: Variant = mat.get_shader_parameter("flash")
		most = maxf(most, float(value) if value != null else 0.0)
	return most

func _flash_safety() -> void:
	var beast := _creature(&"spider", FIELD, null)
	await _wait(0.2)
	beast.model.process_mode = Node.PROCESS_MODE_DISABLED  # the fade itself stalls
	for case in ["telegraph", "stagger", "death"]:
		match case:
			"telegraph":
				beast.call("_tell")
			"stagger":
				beast.call("_tell")
				beast.stagger(Vector3.ZERO, 1.0)
			"death":
				beast.take_hit(9999.0, beast.position + Vector3.RIGHT)
		t.check(_lit(beast) > 0.0, "%s: the creature lights up" % case)
		await _wait(Hazard.FLASH_LIFE + 0.1)
		t.check(_lit(beast) == 0.0, "%s: and never stays lit" % case)
	beast.revive()
	beast.call("_tell")
	beast.revive()
	t.check(_lit(beast) == 0.0, "a reset mid-flash puts it out at once")
	beast.free()

func _vitals() -> void:
	var pip := _pip(FIELD)
	var falls := [0]
	pip.defeated.connect(func() -> void: falls[0] += 1)
	await _wait(0.1)
	pip.take_damage(40.0)
	await _wait(8.5)
	t.check(pip.health > 60.0 and pip.health < 100.0, "health recovers slowly after rest")
	pip.take_damage(999.0)
	pip.take_damage(999.0)
	t.check(falls[0] == 1, "defeat is announced once")
	pip.reset_vitals()
	t.check(pip.health == pip.max_health and not pip.staff.busy(), "reset restores Pip")
	pip.apply_xp(180)
	t.check(pip.level == 4 and pip.max_health == 160.0 and pip.health == 160.0, "levelling raises vitals")
	pip.free()

func _hunt(species: StringName) -> void:
	var pip := _pip(FIELD + Vector3(0, 0, -6))
	var beast := _creature(species, FIELD, pip)
	beast.set_physics_process(true)
	var seen := {}
	beast.state_changed.connect(func(s: int) -> void: seen[s] = seen.get(s, 0) + 1)
	var falls := [0]
	beast.caught.connect(func() -> void: falls[0] += 1)
	pip.defeated.connect(func() -> void:
		pip.position = Vector3(2, 0, -4)
		pip.reset_vitals())
	await _until(func() -> bool: return falls[0] > 0, 40.0)
	var S := Hazard.State
	t.check(seen.has(S.NOTICE) and seen.has(S.STALK), "%s notices, then stalks" % species)
	t.check(seen.get(S.WINDUP, 0) >= seen.get(S.STRIKE, 0) and seen.get(S.STRIKE, 0) > 0, "%s warns before each attack" % species)
	t.check(seen.has(S.RECOVER), "%s must recover after an attack" % species)
	t.check(falls[0] == 1, "%s brings down a Pip who stands still" % species)
	t.check(await _until(func() -> bool: return beast.state == S.PATROL, 30.0), "%s goes home afterwards" % species)
	beast.free()
	pip.free()

## Trade blows with sensible timing: swing while it is spent, dodge the strike.
func _duel(species: StringName, xp: int) -> bool:
	var pip := _pip(FIELD + Vector3(0, 0, -5))
	pip.apply_xp(xp)
	pip.reset_vitals()
	var beast := _creature(species, FIELD, pip)
	var over := [""]
	beast.slain.connect(func(_s: StringName) -> void: over[0] = "won")
	pip.defeated.connect(func() -> void: over[0] = "lost")
	await _wait(0.1)
	beast.awareness = 1.0
	for i in range(60 * 45):
		if over[0] != "":
			break
		var gap: Vector3 = beast.global_position - pip.global_position
		gap.y = 0.0
		if not pip.staff.busy():
			pip.face(gap)
		if beast.state == Hazard.State.WINDUP and beast.clock > beast.data.windup + beast.data.impact - 0.2 and i % 3 != 0:
			pip.dodge(-gap)  # roughly two in three are timed well, rolling away
		elif beast.state in [Hazard.State.RECOVER, Hazard.State.STAGGER, Hazard.State.STALK]:
			if gap.length() - beast.body_radius() > 1.5:
				pip.push(gap.normalized() * 3.6)
			else:
				pip.attack()
		await tree.physics_frame
	var won: bool = over[0] == "won"
	beast.free()
	pip.free()
	Engine.time_scale = FAST
	return won

func _early_and_late(species: StringName) -> void:
	var scale := 1.0 - float(Species.of(species).armour) / 8.0
	var blows: float = Species.of(species).health / maxf(Progression.row(1).damage * 0.2, Progression.row(1).damage * scale)
	t.check(blows > 12.0, "%s shrugs off a beginner (%d blows)" % [species, blows])
	t.check(await _duel(species, 400), "%s can be beaten by an experienced Pip" % species)

func _home_safety() -> void:
	for i in range(24):
		var a := i * TAU / 24.0
		var p := Species.keep_out_of_home(Species.HOME_CENTRE + Vector3(cos(a), 0, sin(a)) * i * 0.5, 1.0)
		if Species.in_home(p):
			t.check(false, "home rule pushes points outside")
	for place in [Vector3(0, 0, 1.5), Vector3(2, 0, -5), Vector3(-4, 0, -10), Vector3(8, 0, -5)]:
		t.check(Species.in_home(place), "settlement landmark %s is protected" % place)
	# Pip flees inside with each creature on his heels.
	for species: StringName in Species.DATA:
		var pip := _pip(Vector3(2, 0, 13))
		var beast := _creature(species, Vector3(2, 0, 18), pip)
		await _wait(0.1)
		beast.awareness = 1.0
		var entered := [false]
		for i in range(60 * 12):
			pip.velocity = Vector3.ZERO
			if pip.position.z > 2.0:
				pip.position.z -= 4.0 / 60.0
			entered[0] = entered[0] or Species.in_home(beast.global_position)
			await tree.physics_frame
		t.check(not entered[0], "%s never enters the settlement" % species)
		t.check(pip.health == pip.max_health and beast.state in [Hazard.State.RETURN, Hazard.State.PATROL], "%s gives up at the settlement edge" % species)
		beast.free()
		pip.free()

func _older_contract() -> void:
	var dummy := Node3D.new()
	arena.add_child(dummy)
	dummy.position = FIELD + Vector3(0, 0, -2)
	var beast := _creature(&"scorpion", FIELD, dummy)
	var fell := [&""]
	beast.slain.connect(func(s: StringName) -> void: fell[0] = s)
	t.check(beast.strike(), "strike() works in reach")
	beast.strike()
	beast.strike()
	t.check(fell[0] == &"scorpion", "three plain strikes slay, as before")
	dummy.position += Vector3(20, 0, 0)
	t.check(not beast.strike(), "a slain or distant creature cannot be struck")
	await tree.process_frame
	beast.free()
	dummy.free()

func _two_lights(pip) -> void:
	pip.attack()
	pip.staff.tick(0.22, false)
	pip.attack()
	pip.staff.tick(0.15, false)

func _fork_moves() -> void:
	var pip = await _ready_pip(0)
	var staff = pip.staff
	for action in [&"heavy", &"brace"]:
		var events := InputMap.action_get_events(action)
		t.check(events.any(func(e): return e is InputEventKey) and events.any(func(e): return e is InputEventJoypadMotion), "%s has key and trigger inputs" % action)
	staff.heavy()
	staff.tick(0.6, false, true)
	staff.tick(0.01, false)
	t.check(staff._swing == Staff.THRUST, "holding heavy cannot bypass level two")
	pip.apply_xp(40)
	pip.reset_vitals()
	staff.heavy()
	staff.tick(0.56, false, true)
	staff.tick(0.01, false)
	t.check(staff.act == Staff.Act.HEAVY, "direct heavy charges at level two")
	pip.reset_vitals()
	pip.attack()
	staff.tick(0.2, false)
	staff.heavy()
	staff.tick(0.17, false)
	t.check(staff._swing == Staff.VAULT and staff.step == 0, "L H buffers the vault and closes the string")
	await _wait(0.29)
	t.check(pip.position.y > 0.05 and pip.velocity.z > 0, "vault springs up and away in physics")
	pip.free()
	for delay in [0.44, 0.46, 0.56, 0.91]:
		pip = await _ready_pip()
		staff = pip.staff
		_two_lights(pip)
		staff.tick(minf(delay, 0.55), false)
		if delay > 0.55:
			staff.tick(delay - 0.55, false)
		pip.attack()
		staff.tick(0.02, false)
		var expected: Dictionary = Staff.COMBO[2] if delay < Staff.DELAY else (Staff.FLARE if delay < 0.9 else Staff.COMBO[0])
		t.check(staff._swing == expected, "third press at %.2f chooses by input time" % delay)
		pip.free()
	for flare in [false, true]:
		pip = await _ready_pip()
		staff = pip.staff
		_two_lights(pip)
		staff.tick(0.46 if flare else 0.2, false)
		if flare:
			pip.attack()
		else:
			staff.heavy()
		staff.tick(0.16, false)
		var left := _creature(&"spider", FIELD + Vector3.LEFT * 2, null)
		var right := _creature(&"spider", FIELD + Vector3.RIGHT * 2, null)
		var rear := _creature(&"spider", FIELD + BACK * 2, null)
		staff.tick(0.28, false)
		t.check(left.state == Hazard.State.STAGGER and right.state == Hazard.State.STAGGER, "both flanks stagger in %s" % ("flare" if flare else "trip"))
		t.check((rear.state == Hazard.State.STAGGER) == flare, "only the delayed spin covers the rear")
		for node in [left, right, rear, pip]:
			node.free()
	pip = await _ready_pip()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _wait(0.1)
	var start: Vector3 = pip.position
	var far := _creature(&"spider", start + AHEAD * 3.4, null)
	far.set_physics_process(false)
	pip.attack()
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	await _wait(0.24)
	t.check(pip.staff._swing == Staff.LUNGE and start.z - pip.position.z > 0.85 and far.health < far.max_health, "running poke closes a real gap before impact")
	far.free()
	pip.free()
	for contact in [false, true]:
		pip = _pip(FIELD + Vector3.UP * 1.4)
		var shell := _creature(&"spider", FIELD + AHEAD * (1.05 if contact else 1.9), null)
		shell.set_physics_process(false)
		pip.staff.heavy()
		await _wait(0.15)
		t.check((pip.velocity.y > 0) == contact and (shell.health < shell.max_health) == contact, "plunge lift requires contact beneath the fork, contact=%s" % contact)
		shell.free()
		pip.free()

	pip = await _ready_pip()
	var spider := _dummy(FIELD + AHEAD * 1.08, FIELD)
	Input.action_press(&"jump")
	pip._buffered = Player.JUMP_BUFFER
	await _wait(0.4)
	Input.action_press(&"heavy")
	await _wait(0.18)
	Input.action_release(&"heavy")
	Input.action_release(&"jump")
	t.check(pip.velocity.y > 2.5 and spider.health < spider.max_health, "a normal held jump reaches pogo height with Heavy")
	spider.free()
	pip.free()

func _plant_windows() -> void:
	for age in [0.0, 0.13, 0.131, 0.43]:
		var pip = await _ready_pip()
		var beast := _creature(&"scorpion", FIELD + AHEAD * 1.8, pip)
		beast._heading = BACK
		beast._enter(Hazard.State.STRIKE)
		beast._poise = 10.0
		t.check(pip.staff.brace() and not pip.staff.brace(), "a fresh plant cannot be refreshed")
		pip.staff.tick(age, false)
		beast.clock = beast.data.impact
		beast._strike()
		var clean: bool = age <= Staff.DEFLECT
		t.check((beast.state == Hazard.State.STAGGER) == clean and beast.health == beast.max_health, "deflect boundary %.3f is non-damaging" % age)
		t.check((pip.health == pip.max_health) == (age < Staff.PLANT), "brace expiry at %.3f" % age)
		if clean:
			t.check(beast._poise == 0.0 and beast._stagger_for == Hazard.BROKEN_STAGGER, "catch resets poise for a full break")
		elif age < Staff.PLANT:
			t.check(pip.stamina == pip.max_stamina - 22 and pip._push.z > 0, "early guard pays for recoil")
		beast.free()
		pip.free()
	var tired = await _ready_pip()
	tired.stamina = 7.0
	t.check(not tired.staff.brace(), "exhaustion refuses a plant")
	tired.stamina = 10.0
	tired.staff.brace()
	tired.staff.tick(0.2, false)
	var attacker := _creature(&"spider", FIELD + AHEAD * 1.7, tired)
	attacker._heading = BACK
	attacker._connect()
	t.check(tired.health < tired.max_health, "an early catch cannot absorb a blow without recoil stamina")
	attacker.free()
	tired.free()
	var guard = await _ready_pip()
	guard.staff.brace()
	var foe := _creature(&"spider", FIELD + AHEAD * 5, guard)
	foe._heading = BACK
	foe._connect()
	t.check(guard.staff.act == Staff.Act.BRACE, "an out-of-range strike does not consume brace")
	foe.position = FIELD + BACK * 1.6
	foe._heading = AHEAD
	foe._connect()
	t.check(guard.health < guard.max_health, "a rear strike bypasses the fork")
	foe.free()
	guard.free()
	# Drive the actual windup, committed advance and impact with the input map.
	for species in Species.DATA:
		var pip = await _ready_pip()
		var beast := _creature(species, FIELD + AHEAD * 1.8, pip)
		beast._heading = BACK
		beast.awareness = 1.0
		beast._enter(Hazard.State.WINDUP)
		await _until(func(): return beast._told, 1.2)
		await _wait(0.32)
		Input.action_press(&"brace")
		await _wait(0.21)
		Input.action_release(&"brace")
		t.check(beast.state == Hazard.State.STAGGER and pip.health == pip.max_health and beast.health == beast.max_health, "%s tell into LT breaks stance without harm" % species)
		beast.free()
		pip.free()
