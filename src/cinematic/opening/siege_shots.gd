extends RefCounted
## 45.6-56.6 s and 70-75.8 s: the fire ants choose the oak, storm it, and are held at the stair.
## At the oak's foot Ember's side comes from the left of the picture, the leafcutters hold the right.
const Stage = preload("res://src/cinematic/stage.gd")

## Marks at the oak's foot are the tree's own x and z, on the lawn.
class Foot extends Stage:
	func at_foot() -> void:
		ground = Places.foot_ground(seq.terrain)

	func mark(x: float, z: float) -> Vector3:
		return on(Places.tree(x, 0, z))

	func file(colony: String, files: int, ranks: int, seed_: int) -> Node3D:
		return put(Crowd.new().form(colony, files, ranks, 1.35, 0.3, 0.2, seed_), mark(0, 100))

	## Bring a block's front rank to a mark, facing along `way`.
	func bring(block: Node3D, p: Vector3, way: Vector3, t: float, march: float, fight: float = 0.0, cheer: float = 0.0) -> void:
		block.position = Vector3(p.x, block.position.y, p.z)
		block.rotation.y = atan2(-way.x, -way.z)
		block.drive(t, march, fight, cheer)

## They look up, and there it is: a home no water could ever reach.
class Choose extends Foot:
	func build() -> void:
		at_foot()
		put(Fx.motes(Vector3(12, 5, 12), Color(1, 0.75, 0.5, 0.7), 70, 0.07, 0.05), mark(14, 146) + Vector3(0, 3, 0))

	func staging() -> void:
		var ember = cast("ember")
		var up := Places.tree(0, 95, 20)
		ember.at(mark(12.5, 150).x, mark(12.5, 150).z, up)
		mood(0.0, ember, &"determined")
		gaze(0.0, ember, up)
		act(0.45, ember, &"point")
		for i in 9:
			var one = cast("soldier_fire")
			var p := mark([15.6, 9.6, 18.0, 7.0, 13.6, 20.6, 4.4, 10.4, 16.8][i], [148.6, 148.8, 146.4, 146.0, 145.4, 149.4, 148.2, 143.6, 143.0][i])
			one.at(p.x, p.z, up)
			gaze(0.1 + 0.05 * i, one, up)
			mood(0.0, one, &"surprised")
			act(0.9 + 0.07 * i, one, &"cheer")
		focus(0.0, ember)
		sound(0.6, &"horn", null, -6.0)

## The rush across the grass to the foot of the stair.
class Storming extends Foot:
	var hosts: Array = []
	var line: Array = []

	func build() -> void:
		at_foot()
		for i in 3:
			hosts.append(file("fire", 5, 9, 21 + i))
		line.append(put(Crowd.new().form("leafcutter", 7, 2, 1.7, 0.25, 0.2, 31), mark(38, 58)))
		put(Fx.dust(Vector3(12, 0.5, 14), 60, Color(0.80, 0.60, 0.40, 0.18), 3.0), mark(22, 74) + Vector3(0, 0.6, 0))
		for k in 3:
			var flag := Props.banner("fire", 3.8, 1.6)
			hosts[k].add_child(flag)
			flag.set_meta("grounded", true)
			flag.position = Vector3(0.7, 0, 2.0)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"battle", 0.4))
		sound(0.0, &"horn", null, -2.0)
		sound(0.1, &"crowd", null, -4.0)
		shake(0.0, 0.25, 5.0)
		var goal := mark(37, 58)
		for i in 7:
			var one = cast("soldier_fire")
			var a := mark(20.0 + (i * 5) % 9, 88.0 - i * 1.7)
			one.walk(route([[0.0, a], [2.8, a + (goal - a).normalized() * 11.5]]))
			mood(0.0, one, &"angry")
			act(1.7 + 0.13 * i, one, &"attack")
		focus(0.0, actors[2])

	func update(t: float, _dt: float) -> void:
		var way := (mark(37, 58) - mark(14, 86)).normalized()
		for i in 3:
			var from := mark([9.0, 17.0, 27.0][i], [80.0, 92.0, 97.0][i])
			bring(hosts[i], from + way * t * 4.0, way, t + i, 1.0)
		bring(line[0], mark(33, 61), -way, t, 0.0, ramp(t, 1.8, 2.6))

## Hand to hand at the bottom step.
class Bottom extends Foot:
	var fray: Array = []

	func build() -> void:
		at_foot()
		fray = melee("fire", "leafcutter", mark(24, 62), Vector2(44, 13), 0.693, 22, 41, [[mark(36, 63), 6.5], [mark(41, 72), 7.0]])
		lamp(mark(40, 76) + Vector3(0, 6, 0), mark(35.5, 62) + Vector3(0, 1, 0), Color("#ffb27a"), 14.0, 44.0)
		put(Fx.dust(Vector3(9, 0.5, 6), 40, Color(0.80, 0.60, 0.40, 0.18), 2.6), mark(34, 60) + Vector3(0, 0.6, 0))

	func staging() -> void:
		var f := Fight.new(self)
		var marks := [[34.6, 64.6, 31], [38.6, 62.0, 5], [31.6, 60.6, 12], [37.0, 58.4, 9]]
		for i in 4:
			var a = cast("soldier_fire")
			var b = cast("soldier_leafcutter")
			f.post_at(a, mark(marks[i][0] - 1.4, marks[i][1] + 0.5))
			f.post_at(b, mark(marks[i][0] + 0.9, marks[i][1]))
			f.trade(a, b, 0.25 + 0.13 * i, [1.3, 1.9, 2.4, 2.2][i], marks[i][2], [b, a, b, null][i])
		f.done()
		focus(0.0, actors[0])
		sound(0.0, &"crowd", null, -5.0)

	func update(t: float, _dt: float) -> void:
		for block in fray:
			block.drive(t, 0.0, 2.0)

## Up the stair they come, two abreast at most, and every step has to be fought for.
class Steps extends Stage:
	const HOLD := 268.0         # the tread the defenders will not leave

	func build() -> void:
		put(Fx.motes(Vector3(8, 6, 8), Color(1.0, 0.55, 0.2, 0.8), 60, 0.05, 0.3), Places.stair(HOLD) + Vector3(0, 1, 0))
		lamp(Places.tree(2, 104, 52), Places.stair(HOLD - 3.0), Color("#ffb880"), 9.0, 40.0)

	func staging() -> void:
		var f := Fight.new(self)
		var one = cast("soldier_leafcutter")
		var first = cast("soldier_fire")
		var second = cast("soldier_fire")
		f.post_at(one, Places.stair(HOLD, 0.5), true)
		f.post_at(first, Places.stair(HOLD - 5.5, 0.5), true)
		f.strike(0.35, first, one, &"block", 0.2)
		f.strike(0.95, one, first, &"hit", 0.35)
		f.strike(1.5, one, first, &"kill", 0.3)
		f.post_at(second, Places.stair(HOLD - 11.0, 0.55), true)
		f.go(second, 1.3, 2.2, Places.stair(HOLD - 6.5, 0.62))
		f.strike(2.55, second, one, &"block", 0.2)
		f.strike(3.1, one, second, &"block", 0.2)
		f.strike(3.7, second, one, &"hit", 0.35)
		f.done()
		# More behind on both sides, climbing or bracing.
		for i in 6:
			var foe = cast("soldier_fire")
			var marks: Array = []
			for k in 5:
				marks.append([k * 1.0, Places.stair(HOLD - 25.0 - i * 4.6 + minf(k * 2.6, 9.0), 0.35 + 0.3 * (i % 2))])
			foe.walk(climb(marks))
			mood(0.0, foe, &"angry")
			act(0.5 + 0.3 * i, foe, &"attack")
		for i in 3:
			var ours = cast("soldier_leafcutter")
			var p := Places.stair(HOLD + 5.0 + i * 3.6, 0.5)
			ours.at(p.x, p.z, first, p.y)
			mood(0.0, ours, &"determined")
			act(0.6 + 0.5 * i, ours, &"attack")
			act(2.2 + 0.4 * i, ours, &"attack2")
		focus(0.0, one)
		sound(0.0, &"crowd", null, -7.0)

## Pip's father before the stair. He gives no ground and three of them find out why.
class Commander extends Foot:
	var fray: Array = []
	var line: Node3D

	func build() -> void:
		at_foot()
		lamp(mark(40, 76) + Vector3(0, 6, 0), mark(35.5, 62) + Vector3(0, 1, 0), Color("#ffb27a"), 14.0, 44.0)
		put(Props.banner("leafcutter", 4.0, 1.2), mark(40.4, 56.4), 0.6)
		line = put(Crowd.new().form("leafcutter", 6, 2, 1.7, 0.25, 0.2, 77), mark(40.5, 54.5), 0.693 + PI * 0.75)
		fray = melee("fire", "leafcutter", mark(20, 58), Vector2(34, 12), 0.693, 18, 43, [[mark(36, 62), 7.5], [mark(43, 73), 8.0]])
		put(Fx.dust(Vector3(9, 0.5, 6), 40, Color(0.80, 0.60, 0.40, 0.18), 2.6), mark(30, 60) + Vector3(0, 0.6, 0))

	func staging() -> void:
		var f := Fight.new(self)
		var father = cast("commander")
		f.post_at(father, mark(37.2, 61.8))
		var foes: Array = []
		for i in 3:
			foes.append(cast("soldier_fire"))
		f.post_at(foes[0], mark(33.4, 63.6))
		f.post_at(foes[1], mark(30.0, 59.0))
		f.post_at(foes[2], mark(28.4, 67.0))
		f.strike(0.7, foes[0], father, &"block", 0.3)
		f.strike(1.35, father, foes[0], &"kill")
		f.strike(2.35, foes[1], father, &"block", 0.3)
		f.strike(2.95, father, foes[1], &"hit")
		f.strike(3.6, father, foes[1], &"kill")
		f.strike(4.45, foes[2], father, &"dodge", 0.3)
		f.strike(5.0, father, foes[2], &"kill")
		var a = cast("soldier_fire")
		var b = cast("soldier_leafcutter")
		f.post_at(a, mark(31.6, 56.0))
		f.post_at(b, mark(34.0, 55.4))
		f.trade(a, b, 0.5, 4.2, 8, b)
		var c = cast("soldier_leafcutter")
		var d = cast("soldier_fire")
		f.post_at(c, mark(41.6, 60.0))
		f.post_at(d, mark(40.4, 64.2))
		f.trade(d, c, 0.9, 5.2, 3)
		f.done()
		mood(0.0, father, &"determined")
		act(5.45, father, &"point")
		focus(0.0, father)
		sound(0.0, &"crowd", null, -6.0)

	func update(t: float, _dt: float) -> void:
		line.drive(t, 0.0, 0.0, 0.5)
		for block in fray:
			block.drive(t, 0.0, 2.0)
