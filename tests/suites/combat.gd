extends RefCounted
## Fighting, creature behaviour and the home-safety rule, run in real physics.
const Player = preload("res://src/player.gd")
const Hazard = preload("res://src/hazard.gd")
const Species = preload("res://src/combat/species.gd")
const Senses = preload("res://src/combat/senses.gd")
const Progression = preload("res://src/combat/progression.gd")
const FIELD := Vector3(60, 0, 60)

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
	await _cancel_lunge()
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
		t.check(pip.dodge(), "level three can cancel a fresh %s swing" % label)
		var furthest := start
		for i in range(48):
			await tree.physics_frame
			furthest = maxf(furthest, pip.position.z)
		t.check(furthest > start + 1.0 and is_equal_approx(furthest, pip.position.z),
			"the cancelled %s lunge never pulls Pip back into danger after dodging" % label)
	pip.free()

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
			pip.dodge()  # roughly two in three are timed well
		elif beast.state in [Hazard.State.RECOVER, Hazard.State.STAGGER, Hazard.State.STALK]:
			if gap.length() - beast.body_radius() > 1.5:
				pip.push(gap.normalized() * 3.6)
			else:
				pip.attack()
		await tree.physics_frame
	var won: bool = over[0] == "won"
	beast.free()
	pip.free()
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
