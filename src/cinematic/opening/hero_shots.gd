extends RefCounted
## 121.4-150 s: what is at stake, Pip, the rivals, the missing cart, the handover.
const Stage = preload("res://src/cinematic/stage.gd")

## The land they cannot spare: a kitchen garden, and a red flag at its edge.
class Stakes extends Stage:
	const PLOT := Vector3(-0.4, 0, -9.0)
	var marker: Node3D

	func build() -> void:
		for i in range(27):
			var s := Props.Sculpt.new(&"plant")
			var tall := 0.38 + 0.10 * absf(sin(i * 2.7))
			s.tube([Vector3(0, -0.05, 0), Vector3(0.02, tall, 0)], [0.028, 0.018], Color("#9cbf55"), 6)
			for k in range(3):
				s.leaf(0.42, 0.13, -0.2, Color("#9fc648").lightened(0.05 * (i % 3)), Transform3D(Basis(Vector3.UP, k * 2.1 + i) * Basis(Vector3.RIGHT, 1.0), Vector3(0.02, tall, 0)))
			put(s.done(), PLOT + Vector3(-2.4 + (i % 9) * 0.6, 0, -0.9 + (i / 9) * 0.85), i)
		marker = put(Props.banner("fire", 3.0, 0.9), PLOT + Vector3(2.9, 0, -2.3), 0.1)
		put(Props.banner("fire", 2.8, 0.9), PLOT + Vector3(-1.4, 0, -3.6), 0.1)
		put(Fx.motes(Vector3(4, 1.5, 4), Color(1, 0.94, 0.75, 0.8), 70, 0.04, 0.04), PLOT + Vector3(0, 1.4, 0))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 0.8))
		var tending := [[-2.0, 0.2, 0.0], [-0.4, -0.45, 1.0], [1.1, 0.35, 0.4]]
		var there := PLOT + Vector3(2.9, 1.6, -2.3)
		var trooper = cast("soldier_fire")
		trooper.at(PLOT.x + 2.3, PLOT.z - 2.2, Vector3(2.6, 0, -11.3))
		act(1.1, trooper, &"attack")
		act(2.0, trooper, &"attack")
		gaze(3.0, trooper, PLOT + Vector3(0, 0.8, 0))
		for i in range(3):
			var one = cast("worker_leafcutter")
			one.at(PLOT.x + tending[i][0], PLOT.z + tending[i][1], PLOT + Vector3(tending[i][0] + 0.3, 0, 2))
			act(tending[i][2], one, &"mourn")
			act(1.5 + 0.15 * i, one, &"idle")
			gaze(1.4 + 0.15 * i, one, there)
			mood(1.6, one, &"afraid")
		for t in [1.45, 2.35]:
			sound(t, &"hit", there, -4.0)
		focus(0.0, actors[2])
		focus(1.7, there)

	func update(t: float, _dt: float) -> void:
		marker.position.y = seq.terrain.height(PLOT.x + 2.9, PLOT.z - 2.3) + 0.55 - 0.28 * ramp(t, 1.4, 1.5) - 0.27 * ramp(t, 2.3, 2.4)

## The poster: Pip comes over dandelion hill with the sun behind him.
class PipHero extends Stage:
	var seeds: Array = []

	func build() -> void:
		put(Fx.motes(Vector3(4, 2.5, 4), Color(1, 0.92, 0.7, 0.9), 90, 0.05, 0.05), Vector3(18, 6.0, 8))
		for i in range(14):
			seeds.append(put(Props.seed(), Vector3.ZERO))

	func staging() -> void:
		var pip = cast("pip")
		pip.walk([[0.0, 21.2, 5.6], [2.3, 18.8, 7.9]]).turn(2.3, Vector3(16.6, 0, 11.6))
		mood(0.0, pip, &"determined")
		gaze(1.8, pip, Vector3(10, 7.0, 13.0))
		gaze(3.3, pip, Vector3(16.1, 5.0, 11.4))
		act(2.6, pip, &"cheer")
		focus(0.0, pip)
		sound(2.6, &"staff_swing", null, -6.0)

	func update(t: float, _dt: float) -> void:
		var top: float = seq.terrain.height(18.6, 7.8)
		for i in range(seeds.size()):
			var u := t * (0.55 + 0.07 * (i % 4)) + i * 0.63
			seeds[i].position = Vector3(21.5 - fposmod(u * 1.6 + i, 7.0), top + 0.5 + fposmod(i * 0.83, 2.6) + 0.25 * sin(u * 2.0), 6.2 + fposmod(i * 1.37, 4.6))
			seeds[i].rotation = Vector3(0.3 * sin(u * 1.7), u, 0.35 * cos(u * 1.3))

## A nut twice his size. It wins the first round.
class PipTries extends Stage:
	var acorn: MeshInstance3D
	var girth: float = 0.9
	var pip
	var line: Node3D
	var puff: GPUParticles3D

	func build() -> void:
		var kit = Props.Sculpt.kit
		if kit != null:
			acorn = MeshInstance3D.new()
			acorn.mesh = kit.mesh(&"rocks", &"acorn")
		else:
			acorn = Props.rock(Vector3(0.8, 1.0, 0.8), Color("#a9743a"))
		var box := acorn.mesh.get_aabb()
		girth = maxf(box.size.x, box.size.z) * 0.5
		add_child(acorn)
		line = put(Props.rope(Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), 0.03, Color("#d9b46a")), Vector3.ZERO)
		puff = put(Fx.burst(Color(0.80, 0.64, 0.44, 0.4), 40, 2.4, 0.7, 1.1), Vector3(1.5, 0.1, -4.0))
		put(Fx.motes(Vector3(4, 1.5, 4), Color(1, 0.94, 0.75, 0.8), 60, 0.04, 0.04), Vector3(1, 1.8, -4))

	func staging() -> void:
		pip = cast("pip")
		pip.walk([[0.0, 0.7, -4.0], [1.4, 1.6, -4.0], [2.7, 1.6, -4.0], [4.6, 3.0, -4.0]]).turn(-1.0, PI * -0.5)
		mood(0.0, pip, &"determined")
		act(0.0, pip, &"pull")
		act(1.4, pip, &"fall")
		act(2.3, pip, &"pull")
		mood(1.4, pip, &"surprised")
		mood(2.2, pip, &"determined")
		var juniper = cast("juniper")
		juniper.walk([[0.0, 2.0, -5.5], [1.2, 2.8, -5.5], [2.9, 2.8, -5.5], [4.6, 4.0, -5.5]]).turn(1.2, pip)
		gaze(0.0, juniper, pip)
		mood(1.45, juniper, &"surprised")
		act(1.8, juniper, &"point")
		mood(2.7, juniper, &"happy")
		focus(0.0, pip)
		cue(1.75, func(): puff.restart())
		sound(1.75, &"land", Vector3(1.6, 0, -4), 0.0)
		shake(1.75, 0.2, 0.2)

	func update(t: float, _dt: float) -> void:
		if pip == null:
			return
		var x: float = pip.place(t).x - 2.4
		acorn.position = Vector3(x, seq.terrain.height(x, -4.0) + girth, -4.0)
		acorn.transform.basis = Basis(Vector3.BACK, -x / girth) * Basis(Vector3.RIGHT, PI * 0.5)
		var low := ramp(t, 1.4, 1.75) * (1.0 - ramp(t, 2.3, 2.7))
		var from := acorn.position + Vector3(girth * 0.8, 0.1, 0.0)
		var to: Vector3 = pip.place(t) + Vector3(-0.05, lerpf(0.95, 0.25, low), 0.0)
		var along := to - from
		line.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, along.normalized())) * Basis.from_scale(Vector3(along.length(), 1, 1)), (from + to) * 0.5) # scale-ok: a rope between two moving hands

## The ground answers his feet, and he stops with the sun behind his head.
class Onyx extends Stage:
	var grit: GPUParticles3D

	func build() -> void:
		put(Props.banner("carpenter", 4.6, 0.8), Vector3(-21.8, 0, -13.6), 0.2)
		grit = put(Fx.burst(Color("#80684a"), 34, 2.4, 0.045, 0.7, true), Vector3(-18.0, 0.05, -12.0))

	func staging() -> void:
		var onyx = cast("onyx")
		onyx.walk([[0.0, -19.4, -14.2], [1.25, -18.0, -12.4]]).turn(1.2, Vector3(-16.6, 0, -9.6))
		mood(0.0, onyx, &"determined")
		gaze(0.0, onyx, Vector3(-16.8, 1.0, -9.8))
		for t in [0.35, 0.85, 1.3]:
			sound(t, &"land", Vector3(-18, 0.5, -13), 2.0)
			shake(t, 0.38, 0.16)
			cue(t, func(): grit.restart())
		focus(0.0, onyx)

## Lowered on a single thread, in no hurry at all.
class Vale extends Stage:
	var thread: Node3D
	var vale

	func build() -> void:
		var s := Props.Sculpt.new(&"plant")
		s.leaf(5.4, 1.15, -0.16, Color("#7f9f3c"), Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.12), Vector3(-15.6, 5.6, -16.9)))
		put(s.done(), Vector3.ZERO)
		thread = Props.twig(Vector3.ZERO, Vector3(0, 9, 0), 0.012, Color("#f3e3b8"), 0.0)
		put(thread, Vector3.ZERO)
		put(Fx.motes(Vector3(3, 2, 3), Color(1, 0.92, 0.7, 0.8), 50, 0.04, 0.03), Vector3(-14, 3.6, -17))

	func staging() -> void:
		vale = cast("vale")
		vale.at(-14.1, -19.0, Vector3(-9, 0, -18), 4.0)
		gaze(0.0, vale, Vector3(-6, 2.5, -17))
		# Only the head moves. Vale already knew we were watching.
		gaze(0.95, vale, Vector3(-13.0, 3.3, -14.9))
		mood(1.3, vale, &"happy")
		focus(0.0, vale)

	func update(t: float, _dt: float) -> void:
		if vale == null:
			return
		var y := 4.4 - 1.35 * ramp(t, -0.8, 2.2)
		vale.carry_to(Vector3(-14.1, y, -19.0))
		thread.position = Vector3(-14.1, y + 1.5, -19.0)

## An empty trail; then Mint is simply there; then not.
class Mint extends Stage:
	var puff: GPUParticles3D

	func build() -> void:
		puff = put(Fx.burst(Color(0.78, 0.62, 0.42, 0.45), 40, 2.6, 0.8, 1.2), Vector3(6.9, 0.15, -26))
		put(Fx.dust(Vector3(4, 0.2, 2), 16, Color(0.75, 0.6, 0.42, 0.14), 1.6), Vector3(6, 0.3, -26.5))

	func staging() -> void:
		var mint = cast("mint")
		mint.walk([[0.0, 12.4, -26.2], [0.55, 7.0, -26.0], [2.55, 7.0, -26.0], [3.0, -1.2, -26.6]]).turn(0.6, Vector3(7.3, 0, -21.8))
		mood(0.0, mint, &"happy")
		gaze(0.7, mint, Vector3(7.5, 0.9, -21.8))
		act(0.85, mint, &"cheer")
		cue(0.5, func(): puff.restart())
		cue(2.55, func(): puff.restart())
		sound(0.8, &"chitter", Vector3(7, 1, -26))
		focus(0.0, Vector3(7, 1, -26))

## Ember does not move. A racing wheel rolls up, and does not roll away.
class Ember extends Stage:
	var wheel: Node3D
	var ranks
	var chips: GPUParticles3D

	func build() -> void:
		wheel = put(Node3D.new(), Vector3.ZERO)
		wheel.add_child(Props.button())
		ranks = put(Crowd.new().form("fire", 13, 5, 0.95, 0.12, 0.1, 71), Vector3(0, 0, -28.6), PI)
		for i in range(4):
			put(Props.banner("fire", 4.2, 1.1), Vector3(-4.6 + i * 3.0, 0, -29.6 - (i % 2)), 0.0)
		chips = put(Fx.burst(Color("#e9dcc0"), 30, 4.0, 0.06, 1.0, true), Vector3(0, 0.3, -25.3))
		put(Fx.motes(Vector3(5, 2, 5), Color(1.0, 0.46, 0.15, 0.9), 70, 0.05, 0.3), Vector3(0, 1, -26))

	func staging() -> void:
		var ember = cast("ember")
		ember.at(0.0, -26.0, PI)
		mood(0.0, ember, &"angry")
		gaze(0.0, ember, Vector3(0, 0.2, -25.2))
		act(1.25, ember, &"attack")
		gaze(1.9, ember, Vector3(0.8, 0.7, -22.2))
		cue(1.55, func(): chips.restart())
		sound(0.0, &"cart_roll", Vector3(0, 0, -25), -4.0)
		sound(1.55, &"hit", Vector3(0, 0.3, -25.2), 4.0)
		shake(1.55, 0.7, 0.25)
		focus(0.0, Vector3(0, 0.6, -25.2))
		focus(1.7, ember)

	func update(t: float, _dt: float) -> void:
		var roll := ramp(t, -0.6, 1.1)
		var flat := clampf((t - 1.55) / 0.12, 0.0, 1.0)
		wheel.position = Vector3(lerpf(3.2, 0.05, roll), 0.0, lerpf(-23.6, -25.25, roll))
		wheel.rotation = Vector3(-1.5 * flat, 0.6, 0)
		wheel.get_child(0).rotation.z = -wheel.position.x / 0.55
		ranks.drive(t, 0.0, 0.0, ramp(t, 2.0, 2.4) * 0.8)

## Juniper shows Pip his racing cart, feature by feature. There is no cart.
## There is one wheel, and it is leaving.
class Workshop extends Stage:
	const HUB := Vector3(8.35, 0.0, -2.9)
	## The loose wheel falls as Juniper asks for parts.
	const OFF := 2.6
	var wheel: Node3D

	func build() -> void:
		for x in [-0.8, 0.8]:
			var s := Props.Sculpt.new()
			for z in [-0.4, 0.4]:
				Props.add_twig(s, Vector3(-0.22, 0, z), Vector3(0.04, 0.72, z), 0.05)
				Props.add_twig(s, Vector3(0.22, 0, z), Vector3(-0.04, 0.72, z), 0.05)
			Props.add_twig(s, Vector3(0, 0.72, -0.6), Vector3(0, 0.72, 0.6), 0.06)
			Props.add_lash(s, Vector3(0, 0.7, 0.4), Vector3.BACK, 0.10)
			put(s.done(), HUB + Vector3(x, 0, -0.5))
		wheel = put(Node3D.new(), Vector3.ZERO)
		wheel.add_child(Props.button())
		put(Fx.motes(Vector3(4, 1.5, 4), Color(1, 0.92, 0.7, 0.9), 80, 0.04, 0.05), Vector3(8, 1.6, -3))

	func staging() -> void:
		var pip = cast("pip")
		pip.at(6.75, -3.1, HUB)
		var juniper = cast("juniper")
		juniper.walk([[0.0, 9.95, -2.6], [1.2, 9.95, -2.6], [1.45, 9.6, -3.9]]).turn(0.0, HUB).turn(1.45, HUB)
		var gap := HUB + Vector3(0, 0.75, -0.5)
		gaze(0.0, juniper, pip)
		mood(0.0, juniper, &"happy")
		act(0.205, juniper, &"talk")
		act(0.738, juniper, &"point")
		gaze(0.738, juniper, HUB + Vector3(-0.8, 0.7, -0.5))
		act(1.476, juniper, &"cheer")
		gaze(1.476, juniper, gap)
		gaze(1.968, juniper, pip)
		mood(2.009, juniper, &"neutral")
		# He looks for it. He looks under it.
		mood(0.0, pip, &"neutral")
		gaze(0.0, pip, juniper)
		gaze(0.779, pip, HUB + Vector3(-0.8, 0.7, -0.5))
		gaze(1.23, pip, gap)
		gaze(1.599, pip, HUB + Vector3(0, 0.1, -0.5))
		gaze(2.009, pip, juniper)
		for one in [pip, juniper]:
			gaze(OFF - 0.3, one, HUB + Vector3(-0.2, 0.1, 1.1))
			mood(OFF + 0.45, one, &"surprised")
		gaze(3.075, juniper, pip)
		mood(3.075, juniper, &"happy")
		gaze(3.198, pip, juniper)
		mood(3.28, pip, &"happy")
		sound(OFF - 0.9, &"cart_roll", HUB, -14.0)
		sound(OFF + 0.45, &"land", HUB, 0.0)
		focus(0.0, juniper)
		focus(1.23, pip)
		focus(1.968, juniper)
		focus(OFF - 0.3, HUB + Vector3(0, 0.3, 1.0))

	func update(t: float, _dt: float) -> void:
		# Propped up, it creeps, rolls, tips, and rattles flat like a coin.
		var roll := maxf(0.0, t - OFF + 1.1)
		var x := 1.15 - minf(roll * roll * 0.55, 1.35)
		var drop := clampf((t - OFF) / 0.45, 0.0, 1.0)
		var wobble := exp(-maxf(0.0, t - OFF - 0.45) * 2.6)
		var phase := pow(maxf(0.0, t - OFF), 1.5) * 22.0
		wheel.position = HUB + Vector3(x, 0.05, 0.9)
		wheel.rotation = Vector3(lerpf(0.10, PI * 0.5 - 0.40 * wobble, drop * drop), phase * 0.45 if drop >= 1.0 else 0.0, 0)
		wheel.get_child(0).rotation.z = -x / 0.55 if drop < 1.0 else 0.0

## The real cast, on their real marks: when the camera settles behind Pip the
## player already has the game, and nothing on screen changes.
class Handover extends Stage:
	var pip
	var others: Array = []

	func build() -> void:
		put(Fx.motes(Vector3(4, 1.5, 4), Color(1, 0.94, 0.75, 0.8), 60, 0.035, 0.04), Vector3(0, 1.8, 0))

	func staging() -> void:
		pip = seq.guard.resident("pip")
		others.clear()
		for role in ["juniper", "moss"]:
			var friend = seq.guard.resident(role)
			if friend != null:
				others.append(friend)
		for friend in others:
			cue(0.0, func(): friend.look_at_point(Vector3(0, 1.3, 1.5)))
		if pip != null:
			cue(0.0, func(): pip.look_at_point(Vector3(-1.0, 0.7, -2.0)))
			cue(0.576, func(): pip.look_at_point(Vector3(1.6, 1.4, -5.0)))
			cue(0.72, func(): pip.set_expression(&"determined"))
			cue(0.864, func(): pip.play_action(&"wave"))
			cue(1.44, func(): pip.look_at_point(null))
			cue(1.944, func(): pip.set_expression(&"neutral"))
			focus(0.0, pip)
		if not others.is_empty():
			cue(0.36, func(): others[0].play_action(&"wave"))
		if others.size() > 1:
			cue(1.584, func(): others[1].play_action(&"wave"))

	func leave() -> void:
		for one in others + [pip]:
			if is_instance_valid(one):
				one.look_at_point(null)
				one.set_expression(&"neutral")

class Wheel extends Stage:
	func build() -> void:
		put(Props.button(), Vector3(0, 0.55, -4), 0.35)
