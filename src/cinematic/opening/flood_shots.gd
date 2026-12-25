extends RefCounted
## 41-62 s: the fire ants lose their home, and take someone else's.
const Stage = preload("res://src/cinematic/stage.gd")

class Water extends Stage:
	var water: Node3D

	func flood() -> void:
		put(Props.mound(6.2, 2.7), Vector3(0, -0.1, -32))
		water = put(Fx.water(Vector2(34, 22), 0.32, 1.8), Vector3(0, 0, -29))

## The whole nest, and then the wave.
class Drowned extends Water:
	const HIT := 2.6
	var crest: Node3D
	var spray: GPUParticles3D

	func build() -> void:
		flood()
		crest = Node3D.new()
		add_child(crest)
		for i in range(3):
			var sheet := Fx.water(Vector2(26, 5.0 - i), 0.42, 2.2)
			sheet.rotation.x = 0.35 + 0.2 * i
			sheet.position = Vector3(0, 0.3 * i, -1.1 * i)
			crest.add_child(sheet)
		put(Fx.rain(Vector3(10, 0.5, 8), 800), Vector3(0, 9, -28))
		spray = put(Fx.burst(Color(0.85, 0.92, 0.95, 0.45), 160, 6.5, 0.8, 1.6), Vector3(0, 1.2, -30.5))
		put(Props.banner("fire", 2.6, 1.6), Vector3(-1.9, 1.5, -31.2)).rotation.z = 0.2
		# Lit doorways, going out one at a time.
		for i in range(4):
			lamp(Vector3(-2.4 + i * 1.6, 1.3, -27.6), Vector3(-2.2 + i * 1.5, 0.8, -29.6), Color("#ff9a3c"), 5.0, 26.0).set_meta("out", 1.2 + i * 0.45)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"pond", 0.5))
		sound(0.0, &"rain")
		for i in range(6):
			var one = cast("soldier_fire")
			var x: float = [-2.8, 2.6, -1.4, 1.5, -3.6, 3.4][i]
			one.walk([[0.0, x, -28.2 - 0.2 * i], [HIT + 0.2, x * 0.55, -29.9], [5.0, x * 0.3, -30.9]])
			mood(0.0, one, &"afraid")
			if i == 2:
				act(1.8, one, &"fall")
			if i == 3:
				act(0.8, one, &"point")
		sound(HIT - 0.2, &"splash", Vector3(0, 1, -31), 5.0)
		cue(HIT, func(): spray.restart())
		shake(HIT, 0.9, 0.8)
		focus(0.0, Vector3(0, 1.2, -29.5))

	func update(t: float, _dt: float) -> void:
		water.position.y = lerpf(0.05, 1.25, ramp(t, 0.4, 4.6))
		crest.position = Vector3(0, lerpf(1.5, 0.7, ramp(t, HIT - 0.4, 4.4)), lerpf(-46.0, -26.5, ramp(t, 0.4, 4.8)))
		crest.scale = Vector3.ONE * (1.0 - 0.7 * ramp(t, HIT + 0.4, 4.8))
		for child in get_children():
			if child is SpotLight3D:
				child.light_energy = 5.0 * (1.0 - ramp(t, child.get_meta("out"), child.get_meta("out") + 0.15))

## Ember is not a villain yet. She is pulling people out of the water.
class Rescue extends Water:
	var lost
	var spray: GPUParticles3D

	func build() -> void:
		flood()
		put(Fx.rain(Vector3(9, 0.5, 7), 700), Vector3(0, 9, -28))
		spray = put(Fx.burst(Color(0.85, 0.92, 0.95, 0.45), 40, 2.6, 0.4, 0.9), Vector3(1.0, 1.4, -29.9))
		lamp(Vector3(-2.4, 4.2, -29.0), Vector3(0.2, 2.0, -30.6), Color("#ff9a4a"), 7.0, 34.0)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"pond", 0.4))
		var ember = cast("ember")
		ember.scale = Vector3.ONE * 1.12
		ember.at(0.15, -30.7, Vector3(1.6, 0, -29.4), 1.55)
		mood(0.0, ember, &"determined")
		lost = cast("soldier_fire")
		lost.at(1.9, -29.4, ember, 0.4)
		act(0.0, lost, &"wave")
		mood(0.0, lost, &"afraid")
		act(0.5, ember, &"pull")
		act(1.9, lost, &"mourn")
		gaze(0.0, ember, Vector3(1.8, 1.3, -29.4))
		for i in range(3):
			var one = cast("soldier_fire")
			one.at(-1.1 - 0.7 * i, -31.5 - 0.3 * i, Vector3(0.4, 0, -30), 2.0 + 0.1 * i)
			act(0.0, one, &"mourn")
			mood(0.0, one, &"sad")
		# She counts who is on the hill, then looks back at the water.
		act(2.3, ember, &"idle")
		gaze(2.3, ember, Vector3(-1.8, 2.8, -31.6))
		gaze(3.2, ember, Vector3(2.4, 1.2, -25.5))
		mood(3.2, ember, &"sad")
		focus(0.0, ember)
		sound(0.2, &"rain", null, -4.0)
		sound(1.1, &"splash", Vector3(1, 1, -30), 0.0)
		cue(1.1, func(): spray.restart())

	func update(t: float, _dt: float) -> void:
		water.position.y = 1.25 + 0.05 * sin(t * 1.4)
		if lost != null:
			var up := ramp(t, 0.8, 1.8)
			lost.carry_to(Vector3(2.0, 0.42 + 0.1 * sin(t * 3.2), -29.4).lerp(Vector3(0.95, 1.6, -30.1), up) + Vector3(0, 0.3 * sin(up * PI), 0))

## What is left of a colony, in single file on a skyline.
class HigherGround extends Stage:
	func build() -> void:
		put(Fx.motes(Vector3(5, 2, 4), Color(1, 0.75, 0.5, 0.7), 60, 0.05, 0.05), Vector3(18, 6, 8))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 1.0))
		var ember = cast("ember")
		ember.scale = Vector3.ONE * 1.12
		ember.walk([[0.0, 19.6, 7.6], [5.0, 16.4, 8.6]])
		mood(0.0, ember, &"determined")
		gaze(1.2, ember, Vector3(6, 5.0, 11))
		for i in range(6):
			var one = cast("soldier_fire")
			one.walk([[0.0, 20.9 + i * 1.0, 7.3 - i * 0.12], [5.0, 17.7 + i * 1.0, 8.2 - i * 0.12]])
			mood(0.0, one, &"sad")
			act(0.0, one, &"carry" if i % 2 == 0 else (&"hurt" if i == 3 else &"idle"))
			if i % 2 == 0:
				one.hold(Props.sack(Color("#8f4a34")), Vector3(0, 1.35, 0.05)).scale = Vector3.ONE * 0.8
		var flag := Props.banner("fire", 2.6, 1.2)
		ember.hold(flag, Vector3(0.38, 0.1, 0.05), Vector3(0.12, 0, 0))
		focus(0.0, ember)
		sound(0.5, &"footstep", Vector3(18, 4, 8), -10.0)

## They found it. It belonged to somebody.
class Settled extends Stage:
	var ranks: Array = []

	func build() -> void:
		put(Props.mound(6.2, 2.7), Vector3(0, -0.1, -32))
		for side in [-1, 1]:
			var block := Crowd.new().form("fire", 5, 9, 0.95, 0.12, 0.12, 3 + side)
			put(block, Vector3(side * 5.6, 0, -25.1), PI + side * -0.25)
			ranks.append(block)
			for k in range(3):
				put(Props.banner("fire", 4.0 + 0.4 * k, 1.0), Vector3(side * (3.1 + k * 1.5), 0.7 - k * 0.3, -29.8 + k * 1.2), 0.0 if side > 0 else PI)
		put(Fx.motes(Vector3(9, 3, 8), Color(1.0, 0.46, 0.15, 0.9), 110, 0.07, 0.35), Vector3(0, 2, -27))
		put(Fx.dust(Vector3(9, 0.4, 5), 26, Color(0.55, 0.28, 0.18, 0.14), 3.5), Vector3(0, 0.6, -26))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"battle", 1.0))
		sound(0.4, &"horn", null, -7.0)
		var ember = cast("ember")
		ember.walk([[0.0, 0.0, 2.5, -32.4], [0.9, 0.0, 2.72, -31.4]]).turn(0.8, PI)
		ember.scale = Vector3.ONE * 1.12
		mood(0.0, ember, &"angry")
		act(1.9, ember, &"point")
		focus(0.0, Vector3(0, 2, -26))
		focus(0.8, ember)
		# The people who lived here leave past her, with what they can carry.
		for i in range(5):
			var out = cast("worker_leafcutter" if i % 2 == 0 else "soldier_weaver")
			out.walk([[0.0, -2.6 - i * 1.15, -25.9], [8.0, 6.2 - i * 1.15, -24.9]])
			mood(0.0, out, &"sad")
			act(0.0, out, &"carry")
			if i % 2 == 0:
				out.hold(Props.sack(), Vector3(0, 1.35, 0.05)).scale = Vector3.ONE * 0.75
			if i == 2:
				gaze(0.8, out, ember)

	func update(t: float, _dt: float) -> void:
		for block in ranks:
			block.drive(t, 0.0, 0.0, ramp(t, 2.1, 2.5) * 0.8)

## One still figure, one flag, one hand.
class Take extends Stage:
	const HIT := 1.55
	const POLE := Vector3(0.75, 0, -25.6)
	var flag: Node3D
	var ranks: Array = []

	func build() -> void:
		flag = put(Props.banner("leafcutter", 3.6, 0.7), POLE, 0.15)
		for side in [-1, 1]:
			var block := Crowd.new().form("fire", 9, 6, 0.95, 0.10, 0.08, 90 + side)
			ranks.append(put(block, Vector3(side * 5.8, 0, -29.0), PI))
		put(Fx.motes(Vector3(8, 3, 6), Color(1.0, 0.46, 0.15, 0.9), 110, 0.06, 0.35), Vector3(0, 2, -26))
		put(Fx.dust(Vector3(9, 0.4, 4), 26, Color(0.55, 0.28, 0.18, 0.14), 3.5), Vector3(0, 0.6, -27))

	func staging() -> void:
		var ember = cast("ember")
		ember.scale = Vector3.ONE * 1.12
		ember.walk([[0.0, -0.1, -27.6], [1.2, 0.05, -25.7]]).turn(1.2, PI + 0.1)
		mood(0.0, ember, &"angry")
		gaze(0.0, ember, POLE + Vector3(0, 2.6, 0))
		act(HIT - 0.35, ember, &"attack")
		gaze(2.3, ember, Vector3(0.3, 1.0, -20))
		focus(0.0, ember)
		sound(HIT, &"hit", POLE, 5.0)
		sound(HIT + 0.55, &"land", POLE, -2.0)
		shake(HIT, 0.7, 0.3)

	func update(t: float, _dt: float) -> void:
		for block in ranks:
			block.drive(t, 0.0, 0.0, 0.0)
		# The pole snaps at the grip and the yellow goes down into the dust.
		var fall := clampf((t - HIT) / 0.75, 0.0, 1.0)
		flag.rotation = Vector3(0.0, 0.15, -1.45 * fall * fall)
