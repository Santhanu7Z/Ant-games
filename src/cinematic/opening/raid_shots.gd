extends RefCounted
## 30-41 s: "mostly raids". Two of them are funny. The third stops being funny.
const Stage = preload("res://src/cinematic/stage.gd")

class Raid extends Stage:
	## A heap of sacks and berries; returns nothing, it is scenery.
	func stores(at: Vector3, cloth: Color, count: int = 6) -> void:
		for i in range(count):
			var a := i * 2.399
			var r := 0.32 * sqrt(float(i))
			put(Props.sack(cloth.lightened(0.08 * (i % 3))), at + Vector3(cos(a) * r * 1.6, 0, sin(a) * r), a, 0.9 + 0.12 * (i % 2))
		for i in range(5):
			put(Props.berry(0.17 + 0.03 * (i % 3), Color("#c8353f") if i % 2 else Color("#5a3f8c")), at + Vector3(-0.9 + i * 0.42, 0.0, 0.75 + 0.12 * sin(i * 2.0)))

## The guard is asleep against the food. Then there is less food to lean on.
class Asleep extends Raid:
	const PILE := Vector3(-0.6, 0, -7.2)
	var prop: Node3D

	func build() -> void:
		stores(PILE, Color("#c9a23a"), 5)
		prop = put(Props.sack(Color("#d8b04a")), PILE + Vector3(1.05, 0, 0.5), 0.4, 1.15)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 0.5))
		var guard = cast("worker_leafcutter")
		guard.at(PILE.x + 1.25, PILE.z + 0.95, PI - 0.25)
		act(0.0, guard, &"mourn")
		mood(0.0, guard, &"neutral")
		act(2.0, guard, &"fall")
		mood(2.3, guard, &"surprised")
		var thieves: Array = []
		for i in range(3):
			var one = cast("mint" if i == 0 else "soldier_trapjaw")
			var x: float = [2.35, -1.6, -0.3][i]
			var z: float = [0.35, -0.7, -1.0][i]
			var out: float = [6.5, 5.2, 5.6][i]
			var goes: float = [1.75, 1.0, 1.25][i]
			one.walk([[0.0, PILE.x + x + 0.6, PILE.z + z - 0.8], [0.7, PILE.x + x, PILE.z + z], [goes, PILE.x + x, PILE.z + z], [goes + 1.6, PILE.x + out, PILE.z - 2.6]]).turn(0.0, PILE + Vector3(0.6, 0, 0.3))
			act(0.5, one, &"point")
			act(goes, one, &"carry")
			gaze(0.0, one, guard)
			mood(0.0, one, &"happy")
			var loot = one.hold(Props.sack(Color("#d8b04a")), Vector3(0, 1.35, 0.0), Vector3(0, i, 0))
			loot.scale = Vector3.ONE * (1.15 if i == 0 else 0.9)
			loot.visible = false
			cue(goes, func(): loot.visible = true)
			thieves.append(one)
		cue(0.0, func(): prop.visible = true)
		cue(1.75, func(): prop.visible = false)
		gaze(1.6, thieves[0], Vector3(0.6, 0.8, -3))
		sound(0.9, &"chitter", PILE, -10.0)
		sound(2.35, &"land", PILE, -4.0)
		focus(0.0, guard)

## Our turn. The carpenter turns round; three loads of his food stand very still.
class Payback extends Raid:
	const PILE := Vector3(13.4, 0, -14.6)

	func build() -> void:
		stores(PILE + Vector3(0.6, 0, -0.8), Color("#8f8f86"), 6)

	func staging() -> void:
		var guard = cast("soldier_carpenter")
		guard.at(PILE.x - 1.6, PILE.z + 1.1, Vector3(9, 0, -9)).turn(1.35, Vector3(14.4, 0, -13.6)).turn(2.45, Vector3(9, 0, -9))
		mood(0.0, guard, &"neutral")
		gaze(1.35, guard, Vector3(14.6, 1.2, -13.4))
		mood(1.6, guard, &"determined")
		gaze(2.45, guard, null)
		for i in range(3):
			var one = cast("worker_leafcutter")
			var x := PILE.x + 0.1 + i * 1.05
			one.walk([[0.0, x - 0.7, -13.5 + 0.12 * i], [1.25, x + 0.2, -13.4 + 0.12 * i], [2.7, x + 0.2, -13.4 + 0.12 * i], [4.0, x + 3.4, -12.6 + 0.12 * i]])
			act(0.0, one, &"carry")
			mood(0.0, one, &"determined")
			mood(1.3, one, &"afraid")
			gaze(1.45, one, guard)
			gaze(2.75, one, null)
			for k in range(2 + i % 2):
				one.hold(Props.sack(Color("#8f8f86").lightened(0.07 * k)), Vector3(0.05 * sin(k * 3.0 + i), 1.35 + k * 0.62, 0.0), Vector3(0, k * 1.3, 0.08 * sin(k + i))).scale = Vector3.ONE * 0.85
		focus(0.0, Vector3(PILE.x + 1.0, 1.2, -13.4))
		focus(1.4, guard)
		focus(2.6, Vector3(PILE.x + 1.6, 1.2, -13.4))
		sound(1.3, &"footstep", PILE, -6.0)

## Fire ants and weavers, each carrying what the other had. They stop. They work it out.
class Crossroads extends Raid:
	const MID := Vector3(0, 0, -13)
	const HIT := 2.05
	var cloud: GPUParticles3D

	func build() -> void:
		cloud = put(Fx.burst(Color(0.80, 0.64, 0.46, 0.5), 80, 3.4, 1.6, 1.5), MID + Vector3(0, 0.5, 0))
		put(Props.sack(Color("#6c5a94")), MID + Vector3(0.9, 0, 1.5), 0.6)

	func staging() -> void:
		for side in range(2):
			var s := side * 2.0 - 1.0
			for i in range(3):
				var one = cast("soldier_fire" if side == 0 else "soldier_weaver")
				var z: float = MID.z + [0.1, -0.8, 0.9][i]
				var stop := s * (1.05 + i * 0.85)
				var down: bool = side == 1 and i == 0
				var after := s * (7.5 + i) if not down else s * 0.9
				one.walk([[0.0, s * (4.3 + i * 0.9), z], [1.05, stop, z], [1.75, stop, z], [HIT, s * 0.45, z], [2.6, s * 0.7, z], [4.0, lerpf(s * 0.7, after, 0.55), z]])
				if not down:
					one.turn(1.0, PI * 0.5 * s).turn(2.7, -PI * 0.5 * s)
				else:
					one.turn(1.0, PI * 0.5 * s)
				act(0.0, one, &"carry")
				act(1.55, one, &"attack")
				act(HIT + 0.2, one, &"fall" if down else &"attack")
				mood(1.0, one, &"surprised")
				mood(1.6, one, &"angry")
				mood(2.7, one, &"afraid")
				var loot = one.hold(Props.sack(Color("#6c5a94") if side == 0 else Color("#9c3a26")), Vector3(0, 1.35, 0))
				cue(0.0, func(): loot.visible = true)
				cue(1.55, func(): loot.visible = false)
		cue(HIT, func(): cloud.restart())
		sound(1.6, &"land", MID, -6.0)
		sound(HIT, &"clash", MID, 2.0)
		shake(HIT, 0.5, 0.3)
		focus(0.0, MID + Vector3(0, 1.1, 0))
