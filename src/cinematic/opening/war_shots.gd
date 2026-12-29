extends RefCounted
## 56.6-92 s: the armies, the standards, the clash, and what it cost.
## Screen direction: Ember's side holds the left and moves right, always.
const Stage = preload("res://src/cinematic/stage.gd")

## The battlefield: a mossy knoll with toadstools at the back and massed columns either side.
class Field extends Stage:
	var left: Array = []
	var right: Array = []

	func set_field() -> void:
		plant(&"mound_b", Vector3(0.6, -0.1, -27.0), 0.6)
		plant(&"mound_a", Vector3(-3.2, -0.1, -27.6), 2.1)
		plant(&"mound_a", Vector3(4.6, -0.1, -27.8), 3.4)
		for spot in [[-1.9, -25.2, 0.3], [2.7, -25.0, 2.2], [-4.6, -26.0, 4.0], [5.4, -26.2, 5.1]]:
			plant(&"shrooms_a", Vector3(spot[0], 0.0, spot[1]), spot[2])
		plant(&"fern", Vector3(-1.4, 0.0, -30.0), 1.2)
		plant(&"fern", Vector3(4.0, 0.0, -30.4), 4.4)

	## One of the garden's own plants, at its true size.
	func plant(id: StringName, at: Vector3, yaw: float) -> void:
		var one := MeshInstance3D.new()
		one.mesh = seq.get_parent().yard.kit.mesh(&"foliage", id)
		put(one, at, yaw)

	## Columns are [colony, z, files, ranks, distance behind the front].
	func raise_armies(west: Array, east: Array) -> void:
		for n in range(west.size() + east.size()):
			var is_west := n < west.size()
			var c: Array = west[n] if is_west else east[n - west.size()]
			var facing := -PI * 0.5 if is_west else PI * 0.5
			var block := Crowd.new().form(c[0], c[2], c[3], 0.92 if c[0] != "carpenter" else 1.2, 0.2, 0.16, 11 + n * 7)
			put(block, Vector3(0, 0, c[1]), facing)
			block.set_meta("back", float(c[4]))
			(left if is_west else right).append(block)
			for k in range(2):
				var flag := Props.banner(c[0], 3.6 + 0.4 * k, 1.5)
				block.add_child(flag)
				flag.set_meta("grounded", true)
				flag.position = Vector3((k * 2 - 1) * c[2] * 0.33, 0, 1.2 + k * 3.4)
				flag.rotation.y = -facing + (PI if is_west else 0.0)

	## `gap` is the distance of each front line from the middle.
	func close(gap: float, t: float, march: float, fight: float, cheer: float = 0.0) -> void:
		for block in left:
			block.position.x = -gap - block.get_meta("back")
			block.drive(t, march, fight, cheer)
		for block in right:
			block.position.x = gap + block.get_meta("back")
			block.drive(t + 3.0, march, fight, cheer)

	## Two fighters trading blows around x; the second may go down.
	func spar(a, b, at: float, x: float, z: float, falls: bool = false) -> void:
		a.walk([[0.0, x - 1.4, z], [at, x - 0.75, z], [at + 0.35, x - 0.95, z], [at + 0.8, x - 0.6, z]]).turn(-1.0, b)
		if falls:
			b.walk([[0.0, x + 0.7, z], [at + 0.1, x + 0.55, z], [at + 0.5, x + 1.35, z + 0.2]]).turn(-1.0, a)
		else:
			b.walk([[0.0, x + 0.9, z], [at, x + 0.55, z], [at + 0.3, x + 0.85, z], [at + 0.8, x + 0.55, z]]).turn(-1.0, a)
		mood(0.0, a, &"angry")
		mood(0.0, b, &"determined" if not falls else &"afraid")
		act(maxf(0.0, at - 0.25), a, &"attack")
		act(at + 0.05, b, &"fall" if falls else &"hurt")
		act(at + 0.75, a, &"attack")
		if not falls:
			act(at + 0.7, b, &"attack")
		sound(at, &"clash", Vector3(x, 1, z), -3.0)

## The other three colonies join in. Each one's standard is driven into the
## ground in turn, with its soldiers coming up behind it.
class Joined extends Field:
	## The score lands its blow here, as the first pole hits the ground.
	const HIT := 2.75
	const SIDES := [["carpenter", 0.3, -14.6, HIT], ["weaver", -3.3, -15.4, HIT + 0.75], ["trapjaw", 3.7, -15.8, HIT + 1.4]]
	const FROM := 5.5      # how far each column marches in
	var poles: Array = []
	var bearers: Array = []
	var grit: Array = []

	func build() -> void:
		for side in SIDES:
			var block := Crowd.new().form(side[0], 4, 8, 0.95 if side[0] != "carpenter" else 1.15, 0.2, 0.14, 91 + poles.size() * 5)
			put(block, Vector3(side[1], 0, side[2]), PI)
			left.append(block)
			poles.append(put(Props.banner(side[0], 3.9, 1.0), Vector3(side[1], 0, side[2])))
			grit.append(put(Fx.burst(Color("#6d4a2c"), 50, 5.0, 0.08, 1.2, true), Vector3(side[1] + 0.7, 0.2, side[2])))
			grit.append(put(Fx.burst(Color(0.80, 0.62, 0.44, 0.45), 40, 4.0, 1.6, 1.8), Vector3(side[1] + 0.7, 0.4, side[2])))
		put(Fx.dust(Vector3(9, 0.5, 5), 50, Color(0.80, 0.60, 0.40, 0.16), 3.0), Vector3(0, 0.7, -18))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"battle", 0.8))
		for i in range(3):
			var side: Array = SIDES[i]
			var hit: float = side[3]
			var who = cast("soldier_" + side[0])
			bearers.append(who)
			who.walk([[0.0, side[1], side[2] - FROM], [hit - 0.45, side[1], side[2]], [length, side[1], side[2] + 0.02]]).turn(hit - 0.4, PI)
			mood(0.0, who, &"angry")
			act(hit - 0.3, who, &"attack")
			act(hit + 1.0, who, &"cheer")
			cue(hit, func():
				grit[i * 2].restart()
				grit[i * 2 + 1].restart())
			sound(hit, &"land", Vector3(side[1], 0.5, side[2]), 6.0 if i == 0 else 2.0)
			shake(hit, 1.3 if i == 0 else 0.6, 0.4)
		focus(0.0, bearers[0])
		sound(0.2, &"horn", null, -5.0)
		sound(0.6, &"crowd", null, -8.0)

	func update(t: float, _dt: float) -> void:
		for i in range(3):
			var side: Array = SIDES[i]
			var hit: float = side[3]
			var u := clampf(t / (hit - 0.45), 0.0, 1.0)
			var z: float = side[2] - FROM * (1.0 - u)
			left[i].position = Vector3(side[1], left[i].position.y, z - 1.7)
			left[i].drive(t + i * 1.3, 1.0 - ramp(t, hit - 0.5, hit - 0.2), 0.0, ramp(t, hit + 0.8, hit + 1.3))
			# Carried leaning back, lifted, then rammed home.
			var lift := 0.5 * ramp(t, hit - 0.5, hit - 0.16) * (1.0 - ramp(t, hit - 0.10, hit))
			var x: float = side[1] + 0.7
			var ground: float = maxf(0.0, seq.terrain.height(x, z))
			poles[i].position = Vector3(x, ground + (0.35 if t < hit - 0.1 else 0.35 * (1.0 - ramp(t, hit - 0.10, hit)) - 0.12) + lift, z)
			var ring := maxf(0.0, t - hit)
			poles[i].rotation = Vector3(-0.22 * (1.0 - ramp(t, hit - 0.35, hit)), 0, 0.09 * exp(-ring * 4.0) * sin(ring * 26.0))

## Pip as a child and the father he had: the Commander stops for him while the soldiers
## go by to the front.
class Everyone extends Field:
	var column

	func build() -> void:
		column = put(Crowd.new().form("leafcutter", 3, 14, 1.2, 0.16, 0.10, 51), Vector3.ZERO)
		for k in range(3):
			var flag := Props.banner("leafcutter", 3.8 + 0.2 * k, 1.2)
			column.add_child(flag)
			flag.position = Vector3(-1.9 + k * 1.9, 0, 2.5 + k * 3.0)
		put(Fx.dust(Vector3(4, 0.3, 8), 40, Color(0.80, 0.62, 0.42, 0.16), 2.2), Vector3(-1, 0.4, -7))
		lamp(Vector3(4.2, 3.4, -10.5), Vector3(2.1, 1.0, -5.4), Color("#ffc890"), 9.0, 30.0)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"battle", 1.2))
		var father = cast("commander")
		var child = cast("child")
		father.at(1.45, -5.0, Vector3(2.7, 0, -6.6))
		child.at(2.75, -5.75, Vector3(1.8, 0, -6.2))
		mood(0.0, father, &"happy")
		gaze(0.0, father, child)
		act(0.5, father, &"talk")
		act(2.0, father, &"idle")
		# The scarf is his father's until the day he dies.
		cue(0.0, func(): child.wear("Scarf", false))
		mood(0.0, child, &"happy")
		gaze(0.0, child, father)
		act(0.9, child, &"cheer")
		focus(0.0, child)
		sound(0.0, &"horn", null, -9.0)
		sound(0.2, &"crowd", null, -11.0)

	func update(t: float, _dt: float) -> void:
		column.position = Vector3(-1.9, 0, -3.0 - t * 1.75)
		column.drive(t, 1.0)

class Armies extends Field:
	func build() -> void:
		raise_armies(
			[["fire", -14.0, 6, 16, 0.0], ["fire", -21.0, 6, 16, 1.5], ["weaver", -27.0, 4, 12, 3.0]],
			[["carpenter", -21.0, 5, 11, 1.0], ["leafcutter", -14.4, 6, 14, 0.0], ["trapjaw", -27.4, 5, 12, 2.5]])
		put(Fx.dust(Vector3(17, 0.5, 9), 80, Color(0.78, 0.60, 0.40, 0.16), 5.0), Vector3(0, 0.8, -19.5))
		put(Fx.motes(Vector3(12, 4, 12), Color(1, 0.85, 0.6, 0.6), 80, 0.07, 0.1), Vector3(0, 4, -10))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"battle", 0.6))
		sound(0.4, &"horn", null, -2.0)
		sound(3.2, &"horn", null, -6.0)
		sound(1.0, &"crowd", null, -8.0)

	func update(t: float, _dt: float) -> void:
		close(lerpf(9.5, 3.8, t / length), t, 0.9, 0.0)

class Charge extends Field:
	func build() -> void:
		raise_armies([["fire", -17.6, 7, 15, 1.2], ["fire", -24.0, 6, 12, 2.0]], [])
		put(Fx.dust(Vector3(10, 0.4, 4), 70, Color(0.80, 0.60, 0.40, 0.20), 2.8), Vector3(-5, 0.5, -16))

	func staging() -> void:
		# Ember walks in a dead straight line; everyone else has to run to keep up.
		var ember = cast("ember")
		ember.walk([[0.0, -11.6, -15.2], [4.0, 1.0, -15.2]])
		mood(0.0, ember, &"angry")
		act(0.0, ember, &"point")
		act(2.3, ember, &"attack")
		focus(0.0, ember)
		for i in range(5):
			var trooper = cast("soldier_fire")
			var x := -13.1 - (i % 3) * 1.1
			trooper.walk([[0.0, x, -14.2 - i * 0.75], [4.0, x + 12.4, -14.2 - i * 0.75]])
			mood(0.0, trooper, &"angry")
			act(1.8 + i * 0.12, trooper, &"attack")
		sound(0.1, &"horn", null, -3.0)
		sound(0.3, &"crowd", null, -3.0)
		shake(0.0, 0.25, 6.0)

	func update(t: float, _dt: float) -> void:
		close(12.6 - t * 3.1, t, 1.0, ramp(t, 2.0, 3.2) * 0.6)

class Clash extends Field:
	var dust: GPUParticles3D
	var grit: GPUParticles3D

	func build() -> void:
		set_field()
		raise_armies(
			[["fire", -17.0, 9, 12, 0.6], ["weaver", -25.2, 5, 9, 1.0]],
			[["carpenter", -18.6, 6, 9, 0.9], ["leafcutter", -13.4, 5, 10, 1.4], ["trapjaw", -26.0, 5, 9, 1.0]])
		put(Fx.dust(Vector3(8, 0.5, 7), 60, Color(0.80, 0.60, 0.40, 0.18), 3.6), Vector3(0, 0.7, -18))
		dust = put(Fx.burst(Color(0.82, 0.64, 0.45, 0.5), 80, 5.0, 2.2, 2.0), Vector3(0, 0.5, -16))
		grit = put(Fx.burst(Color("#6d4a2c"), 60, 6.0, 0.07, 1.2, true), Vector3(0, 0.6, -15))

	func staging() -> void:
		var onyx = cast("onyx")
		onyx.walk([[0.0, 5.6, -15.0], [0.95, 0.9, -15.0], [1.3, 0.55, -15.0]]).turn(1.0, PI * 0.5)
		mood(0.0, onyx, &"angry")
		act(0.7, onyx, &"attack")
		act(1.7, onyx, &"attack")
		for i in range(4):
			var foe = cast("soldier_fire")
			var z := -13.8 - i * 0.95
			foe.walk([[0.0, -4.8 - 0.4 * i, z], [0.95, -0.75, z], [1.2, -0.7 if i != 1 else -1.7, z], [2.6, -0.4 if i != 1 else -2.0, z]]).turn(1.0, PI * -0.5)
			mood(0.0, foe, &"angry")
			act(0.75 + 0.06 * i, foe, &"attack")
			act(1.15 + 0.1 * i, foe, &"fall" if i == 1 else &"attack")
		for i in range(2):
			var ally = cast("soldier_carpenter" if i == 0 else "soldier_trapjaw")
			var z := -13.6 - i * 2.8
			ally.walk([[0.0, 5.0, z], [0.95, 0.75, z], [2.6, 0.45, z]]).turn(1.0, PI * 0.5)
			act(0.8, ally, &"attack")
			act(1.8, ally, &"attack")
		cue(1.0, func():
			dust.restart()
			grit.restart())
		sound(1.0, &"clash", Vector3(0, 1, -15), 5.0)
		sound(1.5, &"clash", Vector3(1, 1, -17), 2.0)
		sound(0.0, &"crowd", null, -2.0)
		shake(1.0, 1.4, 0.5)

	func update(t: float, _dt: float) -> void:
		close(lerpf(4.6, 0.5, minf(1.0, t)), t, 1.0 - 0.6 * ramp(t, 0.9, 1.3), ramp(t, 0.7, 1.1))

class Branch extends Field:
	func bough() -> void:
		put(Props.twig(Vector3(-6, 0, 0), Vector3(6, 0, 0), 0.85, Color("#74432a"), 0.0), Vector3(0, 1.35, -15))
		put(Props.twig(Vector3.ZERO, Vector3(-3, 2, -3), 0.38), Vector3(-2, 1.35, -15))
		put(Props.banner("leafcutter", 3.6), Vector3(2.6, 2.2, -15.3))

class Duel extends Branch:
	var spark: GPUParticles3D

	func build() -> void:
		bough()
		raise_armies([["fire", -20.5, 6, 8, 0.4]], [["leafcutter", -20.0, 5, 8, 0.8]])
		put(Fx.dust(Vector3(5, 0.5, 4), 50, Color(0.80, 0.60, 0.40, 0.22), 2.4), Vector3(0, 0.7, -17))
		spark = put(Fx.burst(Color(1.0, 0.75, 0.35, 0.9), 40, 5.0, 0.10, 0.6), Vector3(0.2, 3.5, -14.8))

	func staging() -> void:
		var father = cast("commander")
		var ember = cast("ember")
		father.lift = 2.2
		ember.lift = 2.2
		var goon = cast("soldier_fire")
		goon.lift = 2.2
		# The commander turns one blow, and finds the warlord behind it.
		goon.walk([[0.0, -0.5, -15.2], [0.5, -0.1, -15.1], [0.9, -1.6, -15.8]]).turn(-1.0, father)
		act(0.05, goon, &"attack")
		act(0.65, goon, &"fall")
		father.walk([[0.0, 1.4, -15.0], [0.45, 0.75, -15.0], [1.2, 0.85, -15.0], [2.2, 1.0, -14.9], [2.4, 1.35, -14.8]]).turn(-1.0, Vector3(-2, 0, -15))
		mood(0.0, father, &"determined")
		act(0.35, father, &"attack")
		mood(1.35, father, &"afraid")
		act(2.25, father, &"hurt")
		ember.walk([[0.0, -3.6, -15.1], [0.8, -3.0, -15.1], [2.0, -0.55, -15.0]]).turn(-1.0, father)
		mood(0.0, ember, &"angry")
		act(1.95, ember, &"attack")
		gaze(0.0, father, goon)
		gaze(1.1, father, ember)
		gaze(0.0, ember, father)
		focus(0.0, father)
		spar(cast("soldier_fire"), cast("soldier_carpenter"), 0.7, 3.4, -17.6)
		cue(2.28, func(): spark.restart())
		sound(0.55, &"staff_swing", Vector3(0.6, 1, -15))
		sound(0.65, &"hit", Vector3(0, 1, -15))
		sound(2.28, &"clash", Vector3(0.4, 1, -15), 6.0)
		shake(0.65, 0.4, 0.2)
		shake(2.28, 2.0, 0.4)

	func update(t: float, _dt: float) -> void:
		close(1.6, t, 0.3, 0.9)

class Above extends Branch:
	func build() -> void:
		bough()
		set_field()
		raise_armies(
			[["fire", -14.6, 7, 14, 0.4], ["fire", -21.2, 6, 14, 0.5], ["weaver", -27.0, 4, 10, 2.6]],
			[["carpenter", -21.4, 5, 10, 0.7], ["leafcutter", -14.6, 7, 13, 0.4], ["trapjaw", -27.4, 4, 10, 2.6]])
		put(Fx.dust(Vector3(9, 0.4, 7), 60, Color(0.72, 0.58, 0.45, 0.14), 4.0), Vector3(0, 0.8, -18))
		put(Fx.rain(Vector3(12, 0.5, 10), 1100), Vector3(0, 9, -15))

	func staging() -> void:
		# The commander is down in the middle of it; Ember steps over him and on.
		var father = cast("commander")
		father.at(0.6, -14.9, Vector3(-3, 0, -15))
		act(0.0, father, &"fall")
		var ember = cast("ember")
		father.lift = 2.2
		ember.lift = 2.2
		ember.walk([[0.0, -0.5, -15.0], [0.5, -0.5, -15.0], [4.0, 3.4, -15.0]]).turn(0.0, father)
		act(0.6, ember, &"point")
		spar(cast("soldier_fire"), cast("soldier_carpenter"), 0.8, -2.2, -12.8, true)
		spar(cast("soldier_fire"), cast("soldier_leafcutter"), 1.2, 2.6, -12.6)
		sound(0.0, &"crowd", null, -4.0)
		sound(0.9, &"clash", null, -4.0)
		sound(2.0, &"rain", null, -2.0)

	func update(t: float, _dt: float) -> void:
		close(0.9, t, 0.35, 1.0)

class Aftermath extends Field:
	var bearers: Array = []
	var bed: Node3D

	func build() -> void:
		set_field()
		# What is left of the lines, standing with heads down, and the fallen.
		for i in range(3):
			var c: Array = [["fire", -6.8, -21.5, 6, 3], ["carpenter", 5.4, -22.5, 4, 2], ["leafcutter", 6.6, -18.5, 4, 2]][i]
			var stand := Crowd.new().form(c[0], c[3], c[4], 1.5, 0.45, 0.5, 60 + i)
			put(stand, Vector3(c[1], 0, c[2]), -PI * 0.5 if i == 0 else PI * 0.5)
			left.append(stand)
		for i in range(4):
			var lost := Crowd.new().form(["fire", "carpenter", "leafcutter", "weaver"][i], 5, 2, 2.6, 1.1, 2.0, 80 + i, 1.0)
			put(lost, Vector3(-3.6 + i * 2.2, 0, -19.4 - (i % 2) * 2.2), i * 1.1)
			right.append(lost)
		put(Props.banner("fire", 3.2, 0.25), Vector3(-2.6, 0, -16.8), 0.4).rotation.z = 0.5
		put(Props.banner("leafcutter", 3.2, 0.25), Vector3(3.0, 0, -18.4), 2.6).rotation.z = 0.35
		for i in range(9):
			var spear := Props.twig(Vector3.ZERO, Vector3(0.1, 1.7, 0), 0.035, Color("#8a6844"), 0.03)
			put(spear, Vector3(-5.0 + i * 1.25, 0, -14.6 - 2.4 * absf(sin(i * 2.7))), i).rotation.z = 0.35 * sin(i * 1.9)
		put(Props.puddle(1.3, Color("#4a4d48")), Vector3(-2.4, -0.05, -12.6))
		put(Props.puddle(0.9, Color("#4a4d48")), Vector3(1.6, -0.04, -12.2))
		put(Fx.rain(Vector3(9, 0.5, 8), 900), Vector3(-1, 9, -13.5))
		put(Fx.spatter(Vector3(7, 0.02, 4)), Vector3(-1, 0.05, -13.5))
		bed = put(Props.stretcher(), Vector3.ZERO)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 0.8))
		sound(0.0, &"rain", null, -3.0)
		# The wounded go home, whoever carries them: a fire ant and one of ours.
		bearers = [cast("worker_leafcutter"), cast("soldier_fire")]
		for i in range(2):
			bearers[i].walk([[0.0, -3.2 - i * 2.9, -16.4], [7.0, 3.6 - i * 2.9, -16.2]])
			act(0.0, bearers[i], &"carry")
			mood(0.0, bearers[i], &"sad")
		for one in bearers:
			cue(0.0, one.unarm)
		var hurt = cast("soldier_carpenter")
		hurt.walk([[0.0, 5.4, -17.8], [7.0, 2.0, -17.6]])
		act(0.0, hurt, &"hurt")
		mood(0.0, hurt, &"sad")
		var crutch = cast("soldier_weaver")
		crutch.walk([[0.0, 6.1, -18.1], [7.0, 2.7, -17.9]])
		mood(0.0, crutch, &"sad")
		# Pip was a child. He has his father's scarf; Juniper's father comes and takes him home.
		var pip = cast("child")
		var father = cast("commander")
		father.at(-0.25, -14.2, 1.9)
		cue(0.0, func(): father.wear("Scarf", false))
		act(0.0, father, &"fall")
		pip.at(0.95, -13.75, father)
		mood(0.0, pip, &"sad")
		gaze(0.0, pip, Vector3(-0.2, 0.2, -14.0))
		var carver = cast("carver")
		carver.walk([[0.0, 3.6, -14.9], [1.7, 1.95, -14.2]]).turn(1.7, pip)
		mood(0.0, carver, &"sad")
		gaze(0.0, carver, pip)
		act(2.0, carver, &"point")
		gaze(2.2, pip, carver)
		pip.turn(2.4, carver)
		focus(0.0, pip)

	func update(t: float, _dt: float) -> void:
		for block in left:
			block.drive(t * 0.4, 0.0, 0.0, 0.0, 1.0)
		for block in right:
			block.drive(0.0)
		if bearers.size() == 2:
			bed.position = (bearers[0].place(t) + bearers[1].place(t)) * 0.5 + Vector3(0, 1.22 + 0.02 * sin(t * 6.0), 0)
			bed.rotation.y = PI * 0.5

## Pip's father at the head of his soldiers. He and the standard carry through to the duel.
class Commander extends Stage:
	func build() -> void:
		put(Props.banner("leafcutter", 3.6), Vector3(-1.6, 0, -16))

	func staging() -> void:
		var father = cast("commander")
		father.walk([[0, -0.6, -16], [2, 0, -15]]).turn(2, Vector3(3, 0, -10))
		mood(0, father, &"determined")
		act(2.4, father, &"point")
		act(4.3, father, &"attack")
		focus(0, father)
		for i in 6:
			var scout = cast("soldier_leafcutter")
			scout.walk([[0, i - 3, -21], [5.8, i - 3, -17]])
