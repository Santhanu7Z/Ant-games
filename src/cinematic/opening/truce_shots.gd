extends RefCounted
## 95-112 s: the white petal, four faces, and the law.
const War = preload("res://src/cinematic/opening/war_shots.gd")

## Two lines facing each other across the lane Thistle walks down.
class Lane extends War.Field:
	func raise_lane(gap: float, ranks: int = 5) -> void:
		set_field()
		for i in range(2):
			var west := Crowd.new().form("fire" if i == 0 else "weaver", 7, ranks, 0.95, 0.12, 0.12, 30 + i)
			put(west, Vector3(-gap, 0, -17.6 - i * 6.6), -PI * 0.5)
			left.append(west)
			var east := Crowd.new().form("carpenter" if i == 0 else "trapjaw", 6, ranks, 1.1, 0.12, 0.12, 34 + i)
			put(east, Vector3(gap, 0, -17.6 - i * 6.8), PI * 0.5)
			right.append(east)
		put(Props.banner("fire", 3.8, 0.45), Vector3(-gap - 1.2, 0, -15.6), PI)
		put(Props.banner("weaver", 3.8, 0.45), Vector3(-gap - 1.6, 0, -23.0), PI)
		put(Props.banner("carpenter", 4.4, 0.45), Vector3(gap + 1.2, 0, -16.6))
		put(Props.banner("trapjaw", 3.6, 0.45), Vector3(gap + 1.6, 0, -23.4))

	func stand(t: float, bow: float = 0.0) -> void:
		for block in left + right:
			block.drive(t * 0.7, 0.0, 0.0, 0.0, bow)

class WhitePetal extends Lane:
	var petals: Array = []

	func build() -> void:
		raise_lane(2.4)
		put(Fx.rain(Vector3(9, 0.5, 9), 350), Vector3(0, 9, -14))
		put(Fx.motes(Vector3(3, 2, 6), Color(1, 0.95, 0.85, 0.7), 60, 0.05, 0.05), Vector3(0, 2, -14))
		for i in range(5):
			petals.append(put(Props.petal(0.42), Vector3.ZERO))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 1.5))
		var elder = cast("elder")
		elder.walk([[-1.0, 0.0, -22.6], [6.1, 0.05, -15.4]]).turn(6.1, PI)
		mood(0.0, elder, &"sad")
		mood(3.0, elder, &"determined")
		focus(0.0, elder)
		# Front-rank guards turn their heads as he passes, then lower their eyes.
		var roles := ["soldier_fire", "soldier_carpenter", "soldier_fire", "soldier_carpenter"]
		for i in range(4):
			var guard = cast(roles[i])
			var side := -1.0 if i % 2 == 0 else 1.0
			guard.at(side * 1.65, -13.4 - (i / 2) * 1.6 - (0.6 if side > 0 else 0.0), side * PI * 0.5)
			mood(0.0, guard, &"angry")
			gaze(1.2 + 0.3 * i, guard, elder)
			mood(3.6 + 0.3 * i, guard, &"surprised")
			act(4.6 + 0.25 * i, guard, &"mourn")
		sound(0.4, &"footstep", Vector3(0, 0, -16), -6.0)

	func update(t: float, _dt: float) -> void:
		stand(t, ramp(t, 3.0, 5.5) * 0.7)
		for i in range(petals.size()):
			var u := t + i * 1.7
			petals[i].position = Vector3(sin(u * 0.9 + i * 2.0) * 1.3, 4.3 - fposmod(u * 0.55 + i * 0.7, 4.2), -13.6 - i * 1.1 + cos(u * 0.7) * 0.4)
			petals[i].rotation = Vector3(u * 1.1, u * 0.7, sin(u) * 0.9)

class OnyxListens extends Lane:
	func build() -> void:
		raise_lane(5.2, 4)

	func staging() -> void:
		var elder = cast("elder")
		elder.at(1.15, -15.7, Vector3(3.9, 0, -17.3))
		act(0.0, elder, &"talk")
		var onyx = cast("onyx")
		onyx.at(3.9, -17.3, elder)
		gaze(0.0, onyx, elder)
		mood(0.0, onyx, &"angry")
		mood(0.5, onyx, &"sad")
		# He does what he is told: he looks back.
		gaze(0.75, onyx, Vector3(8.5, 0.6, -20))
		act(1.2, onyx, &"mourn")
		focus(0.0, onyx)

	func update(t: float, _dt: float) -> void:
		stand(t, 0.4)

class ValeAndMint extends Lane:
	func build() -> void:
		raise_lane(5.6, 4)

	func staging() -> void:
		var vale = cast("vale")
		vale.at(2.7, -20.9, Vector3(-1, 0, -16.5))
		var mint = cast("mint")
		mint.at(4.1, -20.2, Vector3(-1, 0, -16.5))
		mood(0.0, mint, &"determined")
		gaze(0.0, vale, Vector3(0, 1.3, -15.5))
		gaze(0.0, mint, Vector3(0, 1.3, -15.5))
		gaze(0.6, mint, vale)
		mood(0.8, mint, &"sad")
		gaze(1.0, vale, Vector3(1.2, 0.0, -18.5))
		mood(1.0, vale, &"sad")
		focus(0.0, vale)

	func update(t: float, _dt: float) -> void:
		stand(t, 0.4)

class EmberRefuses extends Lane:
	func build() -> void:
		raise_lane(5.0, 4)

	func staging() -> void:
		var ember = cast("ember")
		ember.at(-3.6, -17.0, Vector3(-0.6, 0, -14.0)).turn(1.0, Vector3(-9, 0, -18.6))
		ember.scale = Vector3.ONE * 1.1
		mood(0.0, ember, &"angry")
		gaze(0.0, ember, Vector3(-0.6, 1.3, -14.2))
		gaze(1.0, ember, Vector3(-9, 1.0, -18.6))
		for i in range(2):
			var trooper = cast("soldier_fire")
			trooper.at(-5.1 - i * 0.9, -16.2 - i * 1.9, Vector3(0, 0, -15))
			mood(0.0, trooper, &"sad")
			gaze(0.5, trooper, ember)
		focus(0.0, ember)

	func update(t: float, _dt: float) -> void:
		stand(t, 0.4)

class Law extends Lane:
	func build() -> void:
		raise_lane(7.4, 4)
		# The petal is planted where the lines met.
		var pole := Node3D.new()
		put(pole, Vector3(0, 0, -17))
		pole.add_child(Props.twig(Vector3.ZERO, Vector3(0.05, 1.5, 0), 0.05))
		var petal := Props.petal(0.95)
		pole.add_child(petal)
		petal.position = Vector3(0.15, 1.85, 0)
		petal.rotation.z = -0.35
		put(Fx.motes(Vector3(7, 3, 7), Color(1, 0.94, 0.75, 0.8), 90, 0.06, 0.06), Vector3(0, 2.5, -15))

	func staging() -> void:
		sound(1.8, &"crowd", null, -8.0)
		var middle := Vector3(0, 0, -17)
		var ring := [["elder", 0.0, -18.8], ["onyx", 2.5, -18.0], ["vale", 1.5, -19.6], ["mint", 2.7, -15.8], ["ember", -3.2, -18.2], ["moss", -1.7, -19.3]]
		var leaders: Array = []
		for part in ring:
			var who = cast(part[0])
			who.at(part[1], part[2], middle)
			gaze(0.0, who, Vector3(0, 1.8, -17))
			leaders.append(who)
		act(0.2, leaders[0], &"talk")
		act(1.6, leaders[1], &"wave")
		act(2.0, leaders[3], &"wave")
		mood(0.0, leaders[4], &"angry")
		leaders[4].turn(2.4, Vector3(-12, 0, -20))
		gaze(2.4, leaders[4], null)
		# Captives come home: untied, they run the gap between the lines.
		for i in range(3):
			var freed = cast("worker_leafcutter")
			freed.walk([[0.0, -5.6 - i * 0.8, -13.0 - i * 0.5], [0.5 + i * 0.2, -5.6 - i * 0.8, -13.0 - i * 0.5], [2.7 + i * 0.3, 0.7 + i * 0.6, -12.6 - i * 0.7]]).turn(3.0, Vector3(3, 0, -12.8))
			mood(0.0, freed, &"happy")
			act(3.0 + i * 0.3, freed, &"celebrate")
		var pip = cast("pip")
		pip.walk([[0.0, 4.2, -12.8], [1.0, 4.2, -12.8], [2.4, 2.4, -12.7]]).turn(0.0, PI * 0.5)
		act(2.7, pip, &"cheer")
		mood(0.5, pip, &"happy")
		var juniper = cast("juniper")
		juniper.walk([[0.0, 4.9, -13.9], [1.3, 4.9, -13.9], [2.8, 3.2, -13.8]]).turn(0.0, PI * 0.5)
		act(3.0, juniper, &"celebrate")
		focus(0.0, Vector3(0, 1.8, -17))

	func update(t: float, _dt: float) -> void:
		for block in left:
			block.drive(t, 0.0, 0.0, ramp(t, 1.6, 2.4) * 0.25)
		for block in right:
			block.drive(t, 0.0, 0.0, ramp(t, 1.6, 2.4) * 0.9)
