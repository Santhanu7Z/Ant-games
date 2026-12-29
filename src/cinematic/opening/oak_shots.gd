extends RefCounted
## 9-30 s and 131.2 s: five colonies, and the oak the leafcutters live in.
const Stage = preload("res://src/cinematic/stage.gd")
const GREENS := ["#8fb544", "#74a03a", "#a0bd55", "#9cc24b"]

## One of each, side by side in the sun: the five colonies of this yard, before anything went wrong.
class Five extends Stage:
	const COLONIES := ["fire", "weaver", "leafcutter", "carpenter", "trapjaw"]

	func build() -> void:
		for i in 5:
			put(Props.banner(COLONIES[i], 3.4, 0.7), Vector3(-5.1 + i * 2.35, 0, -3.9 + 0.4 * absf(i - 2.0)))
		put(Fx.motes(Vector3(8, 2, 4), Color(1, 0.94, 0.75, 0.8), 80, 0.04, 0.04), Vector3(0, 1.8, -4))

	func staging() -> void:
		for i in 5:
			var one = cast("soldier_" + COLONIES[i])
			one.at(-4.5 + i * 2.35, -2.9 + 0.4 * absf(i - 2.0), Vector3(0, 0, 8))
			cue(0.0, one.unarm)
			mood(0.0, one, &"happy")
			act(0.15 + 0.4 * i, one, &"wave")
		focus(0.0, Vector3(0, 1.5, -2.6))

## The whole tree: it has to be seen once from root to crown.
class Oak extends Stage:
	func build() -> void:
		ground = Places.foot_ground(seq.terrain)
		put(Fx.motes(Vector3(20, 8, 20), Color(1, 0.94, 0.75, 0.6), 80, 0.12, 0.05), on(Places.tree(8, 0, 165)) + Vector3(0, 7, 0))

	func staging() -> void:
		# Workers on their way home give it its size.
		for i in 7:
			var one = cast("worker_leafcutter")
			one.walk(route([[0.0, Places.tree(4.0 + (i % 2) * 2.2, 0, 168.0 - i * 3.2)], [8.0, Places.tree(3.0 + (i % 2) * 2.0, 0, 156.0 - i * 3.2)]]))
			act(0.0, one, &"carry")
			if i % 3 != 2:
				one.hold(Props.leaf_load(0.9 + 0.1 * (i % 3), Color(GREENS[i % 4])), Vector3(0.05, 1.62, 0.05), Vector3(-0.45, 0.2, 0.3))
		focus(0.0, Places.tree(0, 60, 40))

## Up the stair with the day's leaves, past the houses.
class Stair extends Stage:
	const FROM := 264.0
	const CLIMB := 2.3          # treads a second

	func build() -> void:
		put(Fx.motes(Vector3(14, 8, 10), Color(1, 0.93, 0.72, 0.6), 60, 0.06, 0.04), Places.tree(-4, 96, 42))
		lamp(Places.tree(2, 104, 52), Places.tree(-6, 95, 36), Color("#ffe2b8"), 8.0, 40.0)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 1.0))
		for i in 7:
			var one = cast("worker_leafcutter")
			var start := FROM - i * 6.5
			var marks: Array = []
			for k in 9:
				marks.append([k * 1.0 - 0.2, Places.stair(start + CLIMB * (k - 0.2), 0.45 + 0.08 * (i % 2))])
			one.walk(climb(marks))
			act(0.0, one, &"carry")
			mood(0.0, one, &"happy")
			if i % 4 != 3:
				one.hold(Props.leaf_load([1.05, 0.9, 1.15][i % 3], Color(GREENS[i % 4])), Vector3(0.05, 1.62, 0.05), Vector3(-0.45, 0.3 - (i % 3) * 0.3, 0.3))
		focus(0.0, Places.tree(-5, 95, 37))
		sound(0.5, &"footstep", Places.stair(FROM), -10.0)

## Out on the broad bough: work, and a soldier with his small son. Remember the place.
class Bough extends Stage:
	func build() -> void:
		ground = Places.bough_ground(get_world_3d())
		put(Fx.motes(Vector3(10, 3, 10), Color(1, 0.93, 0.72, 0.6), 80, 0.05, 0.04), Places.bough(28, 2.5, 0))
		lamp(Places.bough(16, 7.0, -8.0), Places.bough(25, 1.2, 0), Color("#ffe2b8"), 9.0, 44.0)

	func staging() -> void:
		for i in 6:
			var one = cast("worker_leafcutter")
			var side := 5.0 if i % 2 == 0 else -6.5
			var from := 40.0 + i * 3.4
			one.walk(route([[0.0, Places.bough(from, 0, side)], [8.0, Places.bough(from - 13.0, 0, side + 0.4)]]))
			act(0.0, one, &"carry")
			mood(0.0, one, &"happy")
			one.hold(Props.leaf_load([1.05, 0.9, 1.15][i % 3], Color(GREENS[i % 4])), Vector3(0.05, 1.62, 0.05), Vector3(-0.45, 0.3 - (i % 3) * 0.3, 0.3))
		var father = cast("commander")
		var child = cast("child")
		cue(0.0, func(): child.wear("Scarf", false))
		father.at(Places.bough(25.4, 0, -0.6).x, Places.bough(25.4, 0, -0.6).z, child)
		child.walk(route([[0.0, Places.bough(27.0, 0, 4.4)], [2.6, Places.bough(22.7, 0, 0.9)]])).turn(2.6, father)
		mood(0.0, father, &"happy")
		mood(0.0, child, &"happy")
		gaze(0.0, father, child)
		gaze(0.0, child, father)
		act(2.9, child, &"cheer")
		act(3.6, father, &"talk")
		act(5.0, child, &"wave")
		focus(0.0, father)

## 131.2: what they stand to lose.
class Home extends Stage:
	func build() -> void:
		put(Fx.motes(Vector3(14, 8, 10), Color(1, 0.93, 0.72, 0.6), 60, 0.10, 0.04), Places.tree(0, 100, 70))

	func staging() -> void:
		focus(0.0, Places.tree(0, 100, 34))
