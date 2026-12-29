extends RefCounted
## 56.6-70 s: three more colonies are pulled in, what the years cost, and Pip with his father.
## Screen direction: Ember's side holds the left and moves right, always.
const Stage = preload("res://src/cinematic/stage.gd")

## The battlefield: a mossy knoll with toadstools at the back.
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

## Carpenters, weavers and trap-jaws run in from the right, and nobody is only watching any more.
class PulledIn extends Field:
	const LANES := [["carpenter", -12.6, 0.0], ["weaver", -15.9, 0.55], ["trapjaw", -19.2, 1.1]]
	var fray: Array = []
	var hosts: Array = []

	func build() -> void:
		set_field()
		var free := [[Vector3(-0.5, 0, -12.8), 3.2], [Vector3(-0.5, 0, -16.0), 3.4], [Vector3(-0.5, 0, -19.4), 3.4], [Vector3(6, 0, -16), 5.5]]
		fray = melee("fire", "leafcutter", Vector3(-7, 0, -18), Vector2(17, 17), 0.0, 22, 5, free)
		for i in 3:
			var block := Crowd.new().form(LANES[i][0], 3, 9, 1.4, 0.3, 0.16, 91 + i * 5)
			hosts.append(put(block, Vector3(16, 0, LANES[i][1] - 0.6), PI * 0.5))
			var flag := Props.banner(LANES[i][0], 4.2, 1.6)
			block.add_child(flag)
			flag.set_meta("grounded", true)
			flag.position = Vector3(0.7, 0, 0.7)
		put(Fx.dust(Vector3(10, 0.5, 7), 60, Color(0.80, 0.60, 0.40, 0.16), 3.2), Vector3(0, 0.7, -17))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"battle", 0.6))
		var f := Fight.new(self)
		for i in 3:
			var z: float = LANES[i][1]
			var late: float = LANES[i][2]
			for k in 2:
				var foe = cast("soldier_fire")
				var ours = cast("soldier_" + LANES[i][0])
				var x := -1.6 - 3.6 * k
				var row := z + 1.6 * k # past the first pair, not through it
				f.post(foe, x - 0.6, row)
				f.post(ours, x + 11.0, row)
				f.go(ours, 0.1 + late, 2.0 + late + 0.4 * k, Vector3(x + 2.4, 0, row))
				f.strike(2.35 + late + 0.4 * k, ours, foe, &"kill" if k == 1 else &"hit")
				if k == 0:
					f.trade(foe, ours, 2.95 + late, 4.9, 7 + i, ours if i != 1 else null)
			sound(0.2 + late, &"horn", Vector3(8, 1, z), -5.0)
			shake(2.35 + late, 0.7, 0.3)
		f.done()
		focus(0.0, actors[1])
		focus(3.0, actors[5])
		sound(0.4, &"crowd", null, -6.0)

	func update(t: float, _dt: float) -> void:
		for block in fray:
			block.drive(t, 0.0, 2.0)
		for i in 3:
			var on_way := ramp(t, 0.0, 3.6)
			hosts[i].position.x = 15.0 - 9.6 * minf(1.0, maxf(0.0, t - LANES[i][2] * 0.5) / 3.4)
			hosts[i].drive(t + i, 1.0 - ramp(t, 3.3 + LANES[i][2] * 0.5, 3.6 + LANES[i][2] * 0.5), 0.0, ramp(t, 3.8, 4.4) * on_way)

## Year after year, until there were more of them on the ground than standing.
class Fallen extends Field:
	## The score lands its blow here, as the standard comes down.
	const HIT := 2.75
	const POLE := Vector3(1.4, 0, -14.6)
	var flag: Node3D
	var bearer
	var fray: Array = []
	var grit: Array = []

	func build() -> void:
		set_field()
		for i in 5:
			var lost := Crowd.new().form(["fire", "carpenter", "leafcutter", "weaver", "trapjaw"][i], 5, 4, 2.7, 1.0, 2.0, 80 + i, 1.0)
			put(lost, Vector3(-7.6 + i * 3.7, 0, -20.6 + 1.3 * (i % 2)), 0.0)
			right.append(lost)
		fray = melee("fire", "carpenter", Vector3(-5, 0, -28), Vector2(24, 7), 0.0, 9, 15, [], 0.8)
		fray.append_array(melee("weaver", "leafcutter", Vector3(8, 0, -26), Vector2(12, 9), 0.0, 6, 19, [], 0.8))
		for i in 16:
			var spear := Props.twig(Vector3.ZERO, Vector3(0.1, 1.9, 0), 0.035, Color("#8a6844"), 0.03)
			put(spear, Vector3(-7.4 + i * 1.02, 0, -13.4 - 6.0 * absf(sin(i * 2.7))), i).rotation.z = 0.45 * sin(i * 1.9)
		put(Props.banner("carpenter", 3.4, 0.4), Vector3(-4.6, 0, -17.8), 0.4).rotation.z = 0.5
		put(Props.banner("weaver", 3.4, 0.4), Vector3(5.6, 0, -18.6), 2.6).rotation.z = 0.4
		flag = put(Props.banner("leafcutter", 3.9, 0.8), POLE)
		for part in [Fx.burst(Color("#6d4a2c"), 50, 4.0, 0.08, 1.2, true), Fx.burst(Color(0.80, 0.62, 0.44, 0.45), 40, 3.4, 1.4, 1.8)]:
			grit.append(put(part, POLE + Vector3(-2.2, 0.2, 0)))
		put(Fx.dust(Vector3(10, 0.5, 7), 60, Color(0.80, 0.60, 0.40, 0.16), 3.4), Vector3(0, 0.7, -18))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"battle", 0.8))
		# The last of them on his feet holds the standard up as long as he can.
		bearer = cast("soldier_leafcutter")
		cue(0.0, bearer.unarm)
		bearer.at(POLE.x + 0.55, POLE.z + 0.1, PI * 0.5)
		mood(0.0, bearer, &"sad")
		act(0.0, bearer, &"mourn")
		act(1.55, bearer, &"fall")
		sound(HIT, &"land", POLE, 6.0)
		shake(HIT, 1.2, 0.4)
		cue(HIT, func():
			for part in grit:
				part.restart())
		focus(0.0, bearer)
		sound(0.3, &"crowd", null, -12.0)

	func update(t: float, _dt: float) -> void:
		for block in right:
			block.drive(0.0)
		for block in fray:
			block.drive(t, 0.0, 2.0)
		var over := clampf((t - 1.75) / (HIT - 1.75), 0.0, 1.0)
		var bounce := 0.05 * exp(-maxf(0.0, t - HIT) * 7.0) * absf(sin(maxf(0.0, t - HIT) * 18.0))
		flag.rotation.z = 0.04 * sin(t * 2.0) * (1.0 - over) + (PI * 0.5 - 0.06) * over * over - bounce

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
