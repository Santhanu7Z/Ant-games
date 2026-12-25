extends RefCounted
## 112-150 s: Pip, his friends, the rivals, the cart, and the handover.
const Stage = preload("res://src/cinematic/stage.gd")
const Cart = preload("res://src/cart.gd")

## Outside the nest: Thistle asks for a racer. Everyone studies the ground.
class PipSteps extends Stage:
	func build() -> void:
		put(Fx.motes(Vector3(4, 1.5, 4), Color(1, 0.94, 0.75, 0.8), 60, 0.04, 0.04), Vector3(-4, 1.8, -4))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 1.0))
		var elder = cast("elder")
		elder.at(-7.4, -2.6, Vector3(-3, 0, -4.2))
		act(0.0, elder, &"talk")
		var roles := ["worker_leafcutter", "worker_leafcutter", "worker_leafcutter", "worker_leafcutter"]
		for i in range(4):
			var x: float = [-3.0, -3.2, -3.9, -3.7][i]
			var z: float = [-3.5, -4.75, -2.3, -5.9][i]
			var out: float = [0.9, -0.9, 0.5, -0.5][i]
			var starts: float = [1.5, 1.7, 1.9, 1.9][i]
			var one = cast(roles[i])
			one.walk([[0.0, x, z], [starts, x, z], [starts + 0.8, x + 0.1, z + out]]).turn(0.0, elder).turn(starts + 0.7, Vector3(-5.5, 0, -4.1))
			gaze(0.2 + i * 0.15, one, Vector3(x - 1.5, 0.0, z + signf(out) * 2.0))
			gaze(starts - 0.3, one, Vector3(-5.5, 1.0, -4.1))
			mood(starts - 0.2, one, &"surprised")
		var pip = cast("pip")
		pip.walk([[0.0, -5.6, -4.1], [2.4, -5.6, -4.1], [3.6, -4.5, -4.1]]).turn(-1.0, -PI * 0.5)
		act(1.0, pip, &"wave")
		mood(0.0, pip, &"determined")
		gaze(0.0, pip, elder)
		gaze(2.2, pip, Vector3(0.0, 1.3, -4.3))
		focus(0.0, Vector3(-3.1, 1.2, -4.1))
		focus(1.1, pip)

## The poster: Pip comes over dandelion hill with the sun behind him.
class PipHero extends Stage:
	var seeds: Array = []

	func build() -> void:
		put(Fx.motes(Vector3(4, 2.5, 4), Color(1, 0.92, 0.7, 0.9), 90, 0.05, 0.05), Vector3(18, 6.0, 8))
		for i in range(14):
			seeds.append(put(Props.seed(), Vector3.ZERO))

	func staging() -> void:
		var pip = cast("pip")
		pip.walk([[0.0, 20.6, 6.0], [1.5, 18.8, 7.9]]).turn(1.5, Vector3(16.6, 0, 11.6))
		mood(0.0, pip, &"determined")
		gaze(1.2, pip, Vector3(10, 7.0, 13.0))
		gaze(2.3, pip, Vector3(16.1, 5.0, 11.4))
		act(1.7, pip, &"cheer")
		focus(0.0, pip)
		sound(1.5, &"staff_swing", null, -6.0)

	func update(t: float, _dt: float) -> void:
		var top: float = seq.terrain.height(18.6, 7.8)
		for i in range(seeds.size()):
			var u := t * (0.55 + 0.07 * (i % 4)) + i * 0.63
			seeds[i].position = Vector3(21.5 - fposmod(u * 1.6 + i, 7.0), top + 0.5 + fposmod(i * 0.83, 2.6) + 0.25 * sin(u * 2.0), 6.2 + fposmod(i * 1.37, 4.6))
			seeds[i].rotation = Vector3(0.3 * sin(u * 1.7), u, 0.35 * cos(u * 1.3))

class Friends extends Stage:
	var cart
	var chips: GPUParticles3D

	func build() -> void:
		cart = Cart.new()
		cart.follow_enabled = false
		put(cart, Vector3(3.4, 0, -5.4), 2.2)
		for i in range(4):
			put(Cart.create_pickup(["Button", "Twig", "Thread", "Cap"][i]), Vector3(1.2 + i * 0.55, 0, -6.6 - 0.3 * (i % 2)), i)
		put(Props.rock(Vector3(0.75, 0.42, 0.6), Color("#8a8f6a")), Vector3(6.6, 0, -5.7))
		chips = put(Fx.burst(Color("#e0b878"), 40, 3.2, 0.03, 0.9, true), Vector3(2.8, 0.7, -5.0))

	func staging() -> void:
		var juniper = cast("juniper")
		juniper.at(2.2, -4.7, Vector3(3.4, 0, -5.4))
		mood(0.0, juniper, &"determined")
		gaze(0.0, juniper, Vector3(3.2, 0.5, -5.2))
		for t in [0.0, 0.9, 1.7]:
			act(t, juniper, &"attack")
			cue(t + 0.3, func(): chips.restart())
			sound(t + 0.3, &"craft", Vector3(3, 0.6, -5), -t)
		gaze(2.3, juniper, Vector3(6.4, 1.2, -5.5))
		var moss = cast("moss")
		moss.at(6.6, -5.55, Vector3(4.2, 0, -2.4)).lift = 0.55
		act(0.0, moss, &"sit")
		gaze(0.0, moss, Vector3(7.5, 5, -9))
		gaze(4.2, moss, juniper)
		mood(4.4, moss, &"happy")
		act(4.7, moss, &"wave")
		focus(0.0, juniper)
		focus(3.0, moss)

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
		mint.walk([[0.0, 12.4, -26.2], [0.55, 7.0, -26.0], [1.5, 7.0, -26.0], [2.1, -1.2, -26.6]]).turn(0.6, Vector3(7.3, 0, -21.8))
		mood(0.0, mint, &"happy")
		gaze(0.7, mint, Vector3(7.5, 0.9, -21.8))
		act(0.85, mint, &"cheer")
		cue(0.5, func(): puff.restart())
		cue(1.45, func(): puff.restart())
		sound(0.8, &"chitter", Vector3(7, 1, -26))
		focus(0.0, Vector3(7, 1, -26))

## Ember does not move. A racing wheel rolls up, and does not roll away.
class Ember extends Stage:
	var wheel: Node3D
	var ranks
	var chips: GPUParticles3D

	func build() -> void:
		wheel = put(Cart.create_pickup("Button"), Vector3.ZERO)
		ranks = put(Crowd.new().form("fire", 13, 5, 0.95, 0.12, 0.1, 71), Vector3(0, 0, -28.6), PI)
		for i in range(4):
			put(Props.banner("fire", 4.2, 1.1), Vector3(-4.6 + i * 3.0, 0, -29.6 - (i % 2)), 0.0)
		chips = put(Fx.burst(Color("#e9dcc0"), 30, 4.0, 0.06, 1.0, true), Vector3(0, 0.3, -25.3))
		put(Fx.motes(Vector3(5, 2, 5), Color(1.0, 0.46, 0.15, 0.9), 70, 0.05, 0.3), Vector3(0, 1, -26))

	func staging() -> void:
		var ember = cast("ember")
		ember.at(0.0, -26.0, PI)
		ember.scale = Vector3.ONE * 1.12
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
		wheel.scale = Vector3(1.0, 1.0 - 0.72 * flat, 1.0 + 0.1 * flat)
		wheel.rotation = Vector3(0, 0.6, 0)
		ranks.drive(t, 0.0, 0.0, ramp(t, 2.0, 2.4) * 0.8)

## The first wheel goes on beautifully. For about two seconds.
class Workshop extends Stage:
	const HUB := Vector3(8.35, 0.0, -3.0)
	var cart
	var wheel: Node3D
	var pip

	func build() -> void:
		cart = Cart.new()
		cart.follow_enabled = false
		put(cart, Vector3(9.4, 0, -3.3), 1.2)
		wheel = Node3D.new()
		var button := Cart.create_pickup("Button")
		wheel.add_child(button)
		put(wheel, Vector3.ZERO)
		put(Fx.motes(Vector3(4, 1.5, 4), Color(1, 0.92, 0.7, 0.9), 80, 0.04, 0.05), Vector3(8, 1.6, -3))

	func staging() -> void:
		pip = cast("pip")
		pip.walk([[0.0, 4.6, -1.2], [2.8, 7.5, -2.5]]).turn(2.8, HUB)
		mood(0.0, pip, &"determined")
		act(0.0, pip, &"carry")
		act(2.9, pip, &"attack")
		act(3.7, pip, &"cheer")
		mood(3.6, pip, &"happy")
		var juniper = cast("juniper")
		juniper.at(9.9, -1.75, Vector3(9.2, 0, -3.2))
		act(0.2, juniper, &"attack")
		act(1.4, juniper, &"attack")
		act(2.6, juniper, &"point")
		act(3.8, juniper, &"cheer")
		mood(3.6, juniper, &"happy")
		var moss = cast("moss")
		moss.at(7.2, -4.3, HUB)
		mood(0.0, moss, &"neutral")
		act(3.9, moss, &"wave")
		# It falls off. Nobody says anything.
		var fallen := HUB + Vector3(-0.35, 0.05, 0.75)
		for one in [pip, juniper, moss]:
			gaze(0.4, one, HUB + Vector3.UP * 0.4)
			act(4.75, one, &"idle")
			mood(4.8, one, &"surprised")
			gaze(4.7, one, fallen)
		gaze(5.7, juniper, pip)
		gaze(5.9, moss, pip)
		mood(5.8, juniper, &"neutral")
		gaze(6.3, pip, juniper)
		mood(6.3, pip, &"happy")
		sound(0.5, &"craft", HUB, -2.0)
		sound(1.7, &"craft", HUB, -2.0)
		sound(3.2, &"craft", HUB, 0.0)
		sound(4.95, &"land", HUB, 0.0)
		focus(0.0, pip)
		focus(4.6, fallen)

	func update(t: float, _dt: float) -> void:
		if pip == null:
			return
		var hand: Vector3 = pip.place(minf(t, 2.8)) + Vector3(0.55, 0, 0.1)
		var on := ramp(t, 2.8, 3.2)
		var drop := clampf((t - 4.55) / 0.4, 0.0, 1.0)
		wheel.position = hand.lerp(HUB + Vector3(0, 0.06, 0), on) + Vector3(-0.35, 0, 0.75) * drop
		# Rolls along on its rim, then tips and rattles flat like a dropped coin.
		var wobble := exp(-maxf(0.0, t - 4.95) * 2.6)
		var phase := pow(maxf(0.0, t - 4.55), 1.5) * 24.0
		var tip := lerpf(0.0, PI * 0.5 - 0.42 * wobble, drop * drop)
		wheel.rotation = Vector3(0, lerpf(0.4, 1.57, on) + (phase * 0.5 if drop >= 1.0 else 0.0), tip)
		wheel.get_child(0).rotation.x = -hand.x / 0.34 if t < 2.8 else 0.0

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
			cue(1.6, func(): pip.look_at_point(Vector3(1.6, 1.4, -5.0)))
			cue(2.0, func(): pip.set_expression(&"determined"))
			cue(2.4, func(): pip.play_action(&"wave"))
			cue(5.0, func(): pip.look_at_point(null))
			cue(6.6, func(): pip.set_expression(&"neutral"))
			focus(0.0, pip)
		if not others.is_empty():
			cue(1.0, func(): others[0].play_action(&"wave"))
		if others.size() > 1:
			cue(5.6, func(): others[1].play_action(&"wave"))

	func leave() -> void:
		for one in others + [pip]:
			if is_instance_valid(one):
				one.look_at_point(null)
				one.set_expression(&"neutral")
