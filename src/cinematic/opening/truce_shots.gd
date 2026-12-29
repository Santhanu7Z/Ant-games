extends RefCounted
## 92-121.4 s: friends, refusal, carrying, trust, the white petal and truce.
const Stage = preload("res://src/cinematic/stage.gd")
const War = preload("res://src/cinematic/opening/war_shots.gd")

## Dusk. Juniper has the front of a stretcher, and has had it all day.
class Carrying extends Stage:
	var pair: Array = []
	var bed: Node3D
	var load_: Node3D

	func build() -> void:
		bed = put(Props.stretcher(), Vector3.ZERO)
		for i in range(5):
			put(Props.stretcher(), Vector3(-3.4 + i * 1.5, 0.12, -9.4 - 0.3 * (i % 2)), 0.15 * sin(i * 2.0))
		put(Props.puddle(1.1, Color("#4a4d48")), Vector3(1.8, -0.04, -4.6))
		put(Fx.motes(Vector3(4, 1.5, 4), Color(1, 0.72, 0.42, 0.7), 50, 0.04, 0.04), Vector3(0, 1.4, -6))
		lamp(Vector3(-3.4, 1.9, -5.0), Vector3(0.0, 0.8, -6.2), Color("#ff9d3c"), 6.0, 40.0, true)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 0.8))
		pair = [cast("juniper"), cast("worker_leafcutter")]
		for i in range(2):
			pair[i].walk([[0.0, -1.7 - i * 2.7, -6.0], [1.35, -0.2 - i * 2.7, -6.0], [1.95, -0.2 - i * 2.7, -6.0], [3.6, 1.5 - i * 2.7, -6.0]])
			act(0.0, pair[i], &"carry")
			mood(0.0, pair[i], &"sad")
		# Her grip goes. She stops, gets it back, and carries on.
		act(1.35, pair[0], &"hurt")
		act(1.95, pair[0], &"carry")
		gaze(1.4, pair[0], Vector3(0.1, 0.7, -5.4))
		mood(1.95, pair[0], &"determined")
		var hurt = cast("soldier_carpenter")
		hurt.walk([[0.0, 4.4, -7.8], [3.2, 2.6, -7.8]])
		act(0.0, hurt, &"hurt")
		mood(0.0, hurt, &"sad")
		load_ = cast("worker_leafcutter")
		act(0.0, load_, &"fall")
		load_.at(-3, -6, PI * -0.5, 0.9)
		focus(0.0, pair[0])

	func update(t: float, _dt: float) -> void:
		if pair.size() != 2:
			return
		var mid: Vector3 = (pair[0].place(t) + pair[1].place(t)) * 0.5
		var dip := ramp(t, 1.3, 1.5) * (1.0 - ramp(t, 1.75, 1.95))
		bed.position = mid + Vector3(0, 1.22 + 0.02 * sin(t * 6.0) - 0.16 * dip, 0)
		bed.rotation = Vector3(0, PI * 0.5, 0)
		load_.carry_to(bed.position + Vector3(0.5, 0.04, 0))

## Years later. They grew up together, and they still share a seat.
class Hands extends Stage:
	const SEAT := Vector3(0.5, 0, -5.4)

	func build() -> void:
		put(Props.twig(Vector3(-1.5, 0.27, 0), Vector3(1.5, 0.30, 0.1), 0.27, Color("#8a6240"), 0.02), SEAT)
		put(Fx.motes(Vector3(3, 1.5, 3), Color(1, 0.94, 0.75, 0.8), 60, 0.035, 0.04), SEAT + Vector3(0, 1.4, 0))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 0.8))
		var top: float = seq.terrain.height(SEAT.x, SEAT.z) + 0.52
		var juniper = cast("juniper")
		juniper.at(SEAT.x + 0.35, SEAT.z, PI + 0.35, top)
		act(0.0, juniper, &"sit")
		mood(0.0, juniper, &"happy")
		gaze(0.0, juniper, SEAT + Vector3(0.35, 0.75, 0.75))
		var pip = cast("pip")
		pip.at(SEAT.x - 0.62, SEAT.z, PI - 0.3, top)
		act(0.0, pip, &"sit")
		gaze(0.0, pip, juniper)
		mood(0.0, pip, &"neutral")
		gaze(1.1, pip, SEAT + Vector3(0.3, 0.7, 0.7))
		gaze(1.8, juniper, pip)
		gaze(2.3, pip, juniper)
		mood(2.4, pip, &"happy")
		focus(0.0, juniper)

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
		elder.walk([[-1.0, 0.0, -21.4], [6.0, 0.05, -14.4]])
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
			gaze(0.5 + 0.2 * i, guard, elder)
			mood(1.9 + 0.2 * i, guard, &"surprised")
			act(2.6 + 0.25 * i, guard, &"mourn")
		sound(0.4, &"footstep", Vector3(0, 0, -16), -6.0)

	func update(t: float, _dt: float) -> void:
		stand(t, ramp(t, 1.6, 3.8) * 0.7)
		for i in range(petals.size()):
			var u := t + i * 1.7
			petals[i].position = Vector3(sin(u * 0.9 + i * 2.0) * 1.3, 4.3 - fposmod(u * 0.55 + i * 0.7, 4.2), -13.6 - i * 1.1 + cos(u * 0.7) * 0.4)
			petals[i].rotation = Vector3(u * 1.1, u * 0.7, sin(u) * 0.9)

## The five Queens at one stone. Thistle holds the petal down while each of them presses
## her colony's colour into it. The fire ants' Queen is the last to sign.
class Signing extends Lane:
	const MID := Vector3(0, 0, -17)
	## role, where she stands about the stone, when she signs, her colony's colour
	const QUEENS := [["queen", 0.0, -2.55, 0.7, "#e0a21c"], ["queen_weaver", -2.05, -1.75, 1.3, "#6c5a94"], ["queen_carpenter", 2.05, -1.75, 1.9, "#3a2f28"],
		["queen_trapjaw", 2.75, 0.15, 2.5, "#2f9f7a"], ["queen_fire", -2.75, 0.15, 3.6, "#b0301a"]]
	var marks: Array = []

	func build() -> void:
		raise_lane(7.6, 4)
		put(Props.rock(Vector3(0.95, 0.62, 0.80), Color("#a39a86")), MID)
		var petal := put(Props.petal(1.25), MID + Vector3(0.0, 1.17, 0.50))
		petal.rotation = Vector3(-PI * 0.5 + 0.12, 0, 0)
		for i in range(5):
			var s := Props.Sculpt.new()
			s.ball(Vector3.ZERO, Vector3(0.085, 0.012, 0.085), Color(QUEENS[i][4]), 14, 6)
			marks.append(put(s.done(), MID + Vector3(QUEENS[i][1] * 0.11, 1.20, 0.05 + QUEENS[i][2] * 0.13)))
		put(Fx.motes(Vector3(4, 2, 4), Color(1, 0.94, 0.75, 0.8), 70, 0.045, 0.05), MID + Vector3(0, 1.8, 0))

	func staging() -> void:
		var elder = cast("elder")
		elder.at(1.05, -15.35, MID)
		gaze(0.0, elder, MID + Vector3(0, 1.1, 0))
		mood(0.0, elder, &"determined")
		var fire
		for part in QUEENS:
			var one = cast(part[0])
			one.at(part[1], MID.z + part[2], MID)
			gaze(0.0, one, MID + Vector3(0, 1.0, 0))
			mood(0.0, one, &"sad")
			act(part[3] - 0.45, one, &"point")
			sound(part[3], &"land", MID, -16.0)
			fire = one
		mood(0.0, fire, &"angry")
		gaze(1.0, elder, fire)
		gaze(2.7, fire, elder)
		gaze(3.2, fire, MID + Vector3(0, 1.0, 0))
		mood(3.9, fire, &"sad")
		mood(4.0, elder, &"happy")
		focus(0.0, MID + Vector3(0, 1.4, 0))

	func update(t: float, _dt: float) -> void:
		stand(t, 0.4)
		for i in marks.size():
			marks[i].visible = t >= QUEENS[i][3]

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

## An offered staff stays with the soldiers when Pip turns away.
class Refusal extends Stage:
	func build() -> void:
		put(Props.banner("leafcutter", 3.4), Vector3(-2, 0, -5))

	func staging() -> void:
		var pip = cast("pip")
		var guard = cast("soldier_leafcutter")
		guard.at(-1, -4.5, pip)
		guard.hold(Props.twig(Vector3.ZERO, Vector3(0.6, 1.6, 0), 0.04), Vector3(0.3, 0.4, 0))
		pip.walk([[0, 0.4, -4], [2.4, 0.4, -4], [5, 1.7, -3.4]]).turn(0, guard).turn(2.1, PI)
		gaze(0, pip, guard)
		mood(0, pip, &"sad")
		act(1, guard, &"point")
		gaze(2, pip, Vector3(1.4, 0, -2))
		mood(3, guard, &"angry")
		focus(0, pip)

class Trust extends Stage:
	func build() -> void:
		put(Props.banner("leafcutter", 3.2), Vector3(-1.6, 0, -5.2))

	func staging() -> void:
		var queen = cast("queen")
		var pip = cast("pip")
		queen.at(-1.1, -1.9, pip)
		pip.at(0.8, -1.5, queen)
		mood(0, pip, &"sad")
		gaze(0, queen, pip)
		act(0.4, queen, &"talk")
		gaze(1.3, pip, queen)
		mood(2.1, pip, &"determined")
		focus(0, queen)
		focus(1.5, pip)
