extends RefCounted
## 75.8-92 s: the fight in the branches. All of it is on the oak's own broad bough, a hundred and
## seventy centimetres above the lawn, where Pip and his father stood in the morning.
## Marks are (out along the bough, across it). Ember comes in from the far end.
const Stage = preload("res://src/cinematic/stage.gd")
## Where the commander falls, for the three shots that share it.
const LAST := [22.6, -0.5]

class Branches extends Stage:
	var fray: Array = []

	func on_bough() -> void:
		ground = Places.bough_ground(get_world_3d())

	func mark(u: float, w: float) -> Vector3:
		return on(Places.bough(u, 0, w))

	## Yaw of somebody looking out along the bough.
	func outward() -> float:
		var way := Places.bough(1, 0, 0) - Places.bough(0, 0, 0)
		return atan2(-way.x, -way.z)

	func battle(u: float, long: float, pairs: int, seed_: int, free: Array, lost: float = 0.35) -> void:
		fray.append_array(melee("fire", "leafcutter", mark(u, 0), Vector2(15.0, long), outward(), pairs, seed_, free, lost))

	## The low sun is behind the fighters; this is what it throws back off the trunk.
	func bounce(u: float, energy: float = 5.0) -> void:
		lamp(Places.bough(u - 9.0, 7.0, -8.0), Places.bough(u, 1.2, 0), Color("#ffe0bf"), energy, 40.0)

	func fallen(actor) -> void:
		var p := mark(LAST[0], LAST[1])
		actor.at(p.x, p.z, outward())
		cue(0.0, actor.lie)

	func update(t: float, _dt: float) -> void:
		for block in fray:
			block.drive(t, 0.0, 2.0)

## Ember comes down the bough at a run and nobody in front of her stays standing.
class Leads extends Branches:
	func build() -> void:
		on_bough()
		battle(40, 22, 16, 5, [[mark(31, 0), 4.5]])
		bounce(24, 16.0)
		put(Fx.motes(Vector3(8, 3, 14), Color(1.0, 0.5, 0.18, 0.9), 90, 0.05, 0.35), Places.bough(26, 2, 0))

	func staging() -> void:
		var f := Fight.new(self)
		var ember = cast("ember")
		f.post_at(ember, mark(36, 0.4))
		var ours: Array = []
		for i in 3:
			ours.append(cast("soldier_leafcutter"))
		f.post_at(ours[0], mark(28.6, 1.0))
		f.post_at(ours[1], mark(23.6, -1.0))
		f.post_at(ours[2], mark(20.0, 0.8))
		f.strike(1.05, ember, ours[0], &"kill")
		f.strike(1.85, ours[1], ember, &"block", 0.2)
		f.strike(2.35, ember, ours[1], &"kill")
		f.strike(3.25, ember, ours[2], &"hit", 0.9)
		f.strike(3.85, ember, ours[2], &"kill")
		var sides := [[27.0, 6.4, 3], [28.4, -6.6, 6], [22.0, 6.2, 11]]
		for i in 3:
			var a = cast("soldier_fire")
			var b = cast("soldier_leafcutter")
			f.post_at(a, mark(sides[i][0] + 1.4, sides[i][1]))
			f.post_at(b, mark(sides[i][0] - 0.9, sides[i][1] + 0.3))
			f.trade(a, b, 0.3 + 0.2 * i, 3.4, sides[i][2], a if i != 1 else null)
		f.done()
		mood(0.0, ember, &"angry")
		focus(0.0, ember)
		sound(0.0, &"crowd", null, -4.0)
		shake(1.05, 0.5, 0.25)
		shake(2.35, 0.5, 0.25)
		shake(3.85, 0.6, 0.25)

## The commander is waiting for her.
class Duel extends Branches:
	func build() -> void:
		on_bough()
		battle(36, 24, 14, 9, [[mark(25, 0), 5.5]])
		bounce(25, 14.0)
		put(Fx.motes(Vector3(8, 3, 14), Color(1.0, 0.5, 0.18, 0.9), 80, 0.05, 0.35), Places.bough(28, 2, 0))

	func staging() -> void:
		var f := Fight.new(self)
		var father = cast("commander")
		var ember = cast("ember")
		f.post_at(father, mark(22.4, 0.0))
		f.post_at(ember, mark(26.6, 0.3))
		f.strike(0.35, ember, father, &"block", 0.6)
		f.strike(0.85, father, ember, &"block", 0.3)
		f.strike(1.30, father, ember, &"hit", 0.6)
		f.strike(1.85, ember, father, &"block", 0.9)
		f.done()
		focus(0.0, father)
		for t in [0.35, 1.3, 1.85]:
			shake(t, 0.7, 0.2)

## Three more blows. The last one is hers.
class Blow extends Branches:
	func build() -> void:
		on_bough()
		battle(38, 22, 14, 13, [[mark(26, 0), 5.0]])
		bounce(25, 14.0)
		put(Fx.motes(Vector3(8, 3, 14), Color(1.0, 0.5, 0.18, 0.9), 80, 0.05, 0.35), Places.bough(28, 2, 0))

	func staging() -> void:
		var f := Fight.new(self)
		var father = cast("commander")
		var ember = cast("ember")
		f.post_at(father, mark(LAST[0] + 1.2, LAST[1]))
		f.post_at(ember, mark(LAST[0] + 4.0, 0.0))
		f.strike(0.30, father, ember, &"block", 0.3)
		f.strike(0.85, ember, father, &"hit", 0.35)
		f.strike(1.42, ember, father, &"kill", 0.5)
		f.done()
		mood(0.95, father, &"afraid")
		focus(0.0, father)
		shake(0.30, 0.6, 0.2)
		shake(0.85, 0.9, 0.2)
		shake(1.42, 2.0, 0.4)

## The fighting stops around them. The camera backs away until there is only the tree.
class Above extends Branches:
	func build() -> void:
		on_bough()
		battle(38, 22, 15, 13, [[mark(26, 0), 6.0]], 0.6)
		put(Fx.rain(Vector3(12, 0.5, 12), 900), Places.bough(24, 9, 0))

	func staging() -> void:
		var father = cast("commander")
		fallen(father)
		cue(0.0, father.unarm)
		var ember = cast("ember")
		var p := mark(LAST[0] + 3.4, 0.2)
		ember.at(p.x, p.z, father)
		gaze(0.0, ember, father)
		mood(0.0, ember, &"sad")
		for i in 6:
			var one = cast("soldier_leafcutter" if i < 3 else "soldier_fire")
			var q := mark([18.6, 17.6, 19.6, 30.0, 31.2, 29.4][i], [2.4, -1.2, -4.2, 3.0, -0.6, -4.0][i])
			one.at(q.x, q.z, father)
			gaze(0.0, one, father)
			mood(0.0, one, &"sad")
			act(0.5 + 0.2 * i, one, &"mourn")
		sound(0.0, &"crowd", null, -10.0)
		sound(1.0, &"rain", null, -2.0)

	func update(t: float, _dt: float) -> void:
		for block in fray:
			block.drive(t, 0.0, 2.0 * (1.0 - ramp(t, 0.2, 1.2)), 0.0, ramp(t, 0.8, 2.0))

## Pip was a child. He has his father's scarf. Juniper's father comes, and takes him home.
class Aftermath extends Branches:
	var stand: Array = []

	func build() -> void:
		on_bough()
		put(Fx.rain(Vector3(9, 0.5, 9), 800), Places.bough(24, 9, 0))
		put(Fx.spatter(Vector3(7, 0.02, 7)), Places.bough(24, 0.15, 0))
		lamp(Places.bough(16, 6.5, -9.0), Places.bough(23, 0.6, -2.0), Color("#a8bdd6"), 6.0, 42.0)
		stand = [put(Crowd.new().form("leafcutter", 6, 2, 2.0, 0.4, 0.5, 60), mark(31, 0), outward() + PI)]
		stand[0].position = Vector3(mark(29.6, 0).x, stand[0].position.y, mark(29.6, 0).z)
		stand[0].rotation.y = outward()
		for i in 6:
			var spear := Props.twig(Vector3.ZERO, Vector3(0.1, 1.9, 0), 0.035, Color("#8a6844"), 0.03)
			put(spear, mark(26.5 + i * 1.3, -6.0 + 2.6 * (i % 5)), i).rotation.z = 0.35 * sin(i * 1.9)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 0.8))
		sound(0.0, &"rain", null, -3.0)
		var father = cast("commander")
		fallen(father)
		cue(0.0, func(): father.wear("Scarf", false))
		cue(0.0, father.unarm)
		var pip = cast("child")
		var p := mark(LAST[0] + 0.6, -2.7)
		pip.at(p.x, p.z, mark(LAST[0] + 0.4, LAST[1]))
		mood(0.0, pip, &"sad")
		gaze(0.0, pip, Places.bough(LAST[0] + 0.4, 0.3, LAST[1]))
		var carver = cast("carver")
		carver.walk(route([[0.0, mark(27.4, -5.6)], [1.8, mark(24.6, -3.6)]])).turn(1.8, pip)
		mood(0.0, carver, &"sad")
		gaze(0.0, carver, pip)
		act(2.1, carver, &"point")
		gaze(2.4, pip, carver)
		pip.turn(2.5, carver)
		focus(0.0, pip)

	func update(t: float, _dt: float) -> void:
		for block in stand:
			block.drive(t * 0.4, 0.0, 0.0, 0.0, 1.0)
