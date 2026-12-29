extends RefCounted
## 30-45.6 s: the storm, the fire ants' nest under the ground, and who is left of them.
const Stage = preload("res://src/cinematic/stage.gd")
const Burrow = preload("res://src/cinematic/opening/burrow.gd")

## The nest's mound on the lawn. Whoever is on it stands on its earth.
class Nest extends Stage:
	const TOP := Vector3(0, -0.1, -32)
	var water: Node3D

	func raise() -> void:
		var heap := put(Props.mound(6.2, 2.7), TOP) as MeshInstance3D
		ground = Ground.heap(seq.terrain, Rect2(-15, -44, 30, 26), heap.mesh, heap.transform)
		water = put(Fx.water(Vector2(40, 26), 0.10, 1.4), Vector3(0, 0, -29))

	func hill(x: float, z: float, above: float = 0.0) -> Vector3:
		return Vector3(x, ground.height(x, z) + above, z)

## Rain on the lawn, and everybody running for the door.
class Storm extends Nest:
	func build() -> void:
		raise()
		var door := Props.Sculpt.new(&"soil")
		var rim: Array = []
		for k in 25:
			rim.append(Vector3(cos(TAU * k / 24.0) * 1.05, sin(TAU * k / 24.0) * 1.05, 0))
		var thick: Array = []
		thick.resize(25)
		thick.fill(0.24)
		door.tube(rim, thick, Color("#8b5a37"), 8)
		door.use(&"bark")
		door.ball(Vector3(0, 0, -0.05), Vector3(0.95, 0.95, 0.06), Color("#120a06"), 24, 6)
		var hole := put(door.done(), hill(0.4, -28.2, 0.55))
		hole.rotation.x = -0.85
		put(Fx.rain(Vector3(11, 0.5, 10), 1300), Vector3(0, 9, -27))
		put(Fx.spatter(Vector3(10, 0.02, 5)), Vector3(0, 0.15, -25))
		var flag := put(Props.banner("fire", 3.0, 2.0), hill(-1.6, -31.0, -0.1))
		flag.rotation.z = 0.16
		lamp(hill(1.9, -26.4, 1.4), hill(0.4, -28.4), Color("#ff9a3c"), 6.0, 40.0)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"pond", 0.5))
		sound(0.0, &"rain")
		for i in 7:
			var one = cast("soldier_fire")
			cue(0.0, one.unarm)
			var x: float = [-4.6, 4.2, -2.4, 2.8, -6.4, 6.2, 0.4][i]
			var z: float = [-25.4, -25.0, -23.6, -23.0, -26.4, -26.6, -21.8][i]
			var to := Vector2(0.4 + 0.25 * signf(x) * (1 + i % 3), -27.0 + 0.2 * (i % 3))
			var from := Vector2(x, z)
			one.walk([[0.0, x, z], [3.4, lerpf(x, to.x, 0.60), lerpf(z, to.y, 0.60)]])
			mood(0.0, one, &"afraid")
			gaze(0.0, one, hill(0.4, -28.2, 0.6))
			if i % 2 == 0:
				act(0.0, one, &"carry")
				one.hold(Props.sack(Color("#8f4a34"), 0.7), Vector3(0, 0.78, -0.56))
			if from.x > 5.0:
				act(0.9, one, &"wave")
		sound(1.7, &"splash", Vector3(0, 0.5, -26), -2.0)
		focus(0.0, Vector3(0.4, 1.2, -27.5))

	func update(t: float, _dt: float) -> void:
		water.position.y = lerpf(0.72, 1.15, ramp(t, 0.0, length))
		Fx.wade(water, actors)

## Under the ground. The water comes down the shaft and there is nowhere for it to go.
class Under extends Stage:
	const HERE := Vector3(0, 300, 0)
	const DARK := [1.15, 2.05, 3.0]          # when each lantern goes out
	var water: Node3D
	var lights: Array = []
	var swimmers: Array = []
	var drift: Array = []
	var spray: GPUParticles3D

	func build() -> void:
		var room := Burrow.build()
		put(room, HERE)
		room.add_child(Burrow.fall(0.75))
		water = put(Fx.water(Vector2(27, 24), 0.14, 1.5), HERE)
		water.material_override.set_shader_parameter("deep", Color("#33291f"))
		water.material_override.set_shader_parameter("foam", Color("#8f8a7c"))
		for spot in [[-1.2, -5.6, 2.3], [5.6, -3.0, 2.0], [2.6, 0.6, 1.7]]:
			var one := put(Burrow.lantern(spot[2]), HERE + Vector3(spot[0], 0, spot[1]))
			lights.append(one)
		# Daylight, such as it is, comes down the shaft with the rain.
		lamp(HERE + Burrow.SHAFT + Vector3(0, 6.0, 0.6), HERE + Burrow.SHAFT + Vector3(0.8, 0, 1.6), Color("#d6dcd8"), 6.0, 42.0)
		var fill := OmniLight3D.new()
		fill.light_color = Color("#a9a294")
		fill.light_energy = 0.8
		fill.omni_range = 15.0
		put(fill, HERE + Vector3(1.0, 4.2, 2.0))
		spray = put(Fx.burst(Color(0.85, 0.92, 0.95, 0.5), 90, 3.2, 0.7, 1.0), HERE + Burrow.SHAFT + Vector3(0, 0.4, 0.4))
		spray.one_shot = false
		spray.explosiveness = 0.0
		spray.emitting = true
		for i in 5:
			drift.append(put(Props.sack(Color("#8f4a34"), 0.7) if i % 2 == 0 else Props.twig(Vector3(-0.8, 0, 0), Vector3(0.8, 0, 0), 0.05, Color("#8a6844"), 0.02), HERE))

	func level(t: float) -> float:
		return lerpf(1.35, 3.7, pow(clampf(t / length, 0.0, 1.0), 1.25))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"pond", 0.2))
		sound(0.0, &"splash", HERE, 3.0)
		sound(1.4, &"splash", HERE, 0.0)
		sound(2.6, &"splash", HERE, 2.0)
		swimmers.clear()
		var marks := [[-0.6, -1.6, 3.4, -1.0], [2.2, -3.4, 4.9, -2.0], [-2.8, -0.2, 0.6, 0.4], [0.8, -4.6, 2.6, -4.2], [4.4, 0.2, 5.8, -0.6], [-4.6, -1.8, -2.4, -0.8]]
		for i in marks.size():
			var one = cast("soldier_fire")
			cue(0.0, one.unarm)
			mood(0.0, one, &"afraid")
			act([0.9, 0.5, 1.2, 0.7, 1.0, 0.3][i], one, &"celebrate")
			swimmers.append([one, marks[i], i])
		shake(0.0, 0.3, 4.0)
		focus(0.0, HERE + Vector3(0, 1.4, -2.0))

	## Wading while they can, then swimming, and two of them no longer.
	func _where(who: Array, t: float) -> Vector3:
		var m: Array = who[1]
		var u := ramp(t, 0.0, 2.6)
		var swim: float = level(t) - who[0].height * 0.76 + 0.07 * sin(t * 4.0 + who[2] * 1.9)
		var gone: float = ramp(t, 2.2 + 0.5 * who[2], 3.6 + 0.5 * who[2]) * 2.4 if who[2] < 3 else 0.0
		return HERE + Vector3(lerpf(m[0], m[2], u), maxf(0.0, swim - gone), lerpf(m[1], m[3], u))

	func update(t: float, _dt: float) -> void:
		var top := level(t)
		water.position = HERE + Vector3(0, top, 0)
		spray.position.y = HERE.y + top + 0.2
		for who in swimmers:
			var one = who[0]
			one._grounded = false
			one._path = [[t - 0.3, _where(who, t - 0.3)], [t, _where(who, t)], [t + 0.3, _where(who, t + 0.3)]]
		Fx.wade(water, actors)
		for i in 3:
			var on_: float = 1.0 - ramp(t, DARK[i], DARK[i] + 0.12)
			lights[i].get_node("Light").light_energy = 5.0 * on_ * (0.9 + 0.1 * sin(t * 23.0 + i))
			lights[i].get_node("Bulb").visible = on_ > 0.3
		for i in drift.size():
			drift[i].position = HERE + Vector3(-1.6 + i * 1.5 + t * 0.35, top - 0.12 + 0.05 * sin(t * 3.0 + i), 1.2 - (i % 3) * 2.4)
			drift[i].rotation = Vector3(0.2 * sin(t * 2.0 + i), i + t * 0.4, 0.15 * sin(t * 2.6 + i))

## Ember is not a villain yet. She is pulling people out of the water.
class Rescue extends Nest:
	const FLOOD := 1.35
	var lost
	var spray: GPUParticles3D

	func build() -> void:
		raise()
		put(Fx.rain(Vector3(9, 0.5, 7), 700), Vector3(0, 9, -28))
		spray = put(Fx.burst(Color(0.85, 0.92, 0.95, 0.45), 40, 2.6, 0.4, 0.9), Vector3(1.9, FLOOD + 0.1, -29.6))
		lamp(Vector3(-2.4, 4.6, -28.6), Vector3(0.2, 2.6, -30.8), Color("#ff9a4a"), 7.0, 34.0)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"pond", 0.4))
		var ember = cast("ember")
		ember.at(0.7, -30.9, Vector3(2.6, 0, -29.2))
		cue(0.0, ember.unarm)
		mood(0.0, ember, &"determined")
		lost = cast("soldier_fire")
		cue(0.0, lost.unarm)
		act(0.0, lost, &"celebrate")
		mood(0.0, lost, &"afraid")
		lost.turn(-1.0, ember)
		act(0.4, ember, &"pull")
		act(1.9, lost, &"mourn")
		gaze(0.0, ember, lost)
		for i in 4:
			var one = cast("soldier_fire")
			cue(0.0, one.unarm)
			one.at([-0.6, -1.5, -0.3, -1.4][i], [-31.0, -31.6, -32.2, -32.75][i], Vector3(1.4, 0, -28))
			act(0.1 * i, one, &"mourn")
			mood(0.0, one, &"sad")
		# She counts who is on the hill, then looks back at the water.
		act(2.3, ember, &"idle")
		gaze(2.3, ember, Vector3(-1.8, 3.6, -31.6))
		gaze(3.2, ember, Vector3(2.4, 1.6, -24.5))
		mood(3.2, ember, &"sad")
		focus(0.0, ember)
		sound(0.2, &"rain", null, -4.0)
		sound(1.0, &"splash", Vector3(1, 1, -30), 0.0)
		cue(1.0, func(): spray.restart())

	func update(t: float, _dt: float) -> void:
		water.position.y = FLOOD + 0.04 * sin(t * 1.4)
		if lost != null:
			var up := ramp(t, 0.8, 1.9)
			var low := Vector3(3.0, FLOOD - 1.35 + 0.08 * sin(t * 3.2), -28.7)
			var high := hill(2.05, -29.9)
			var p := low.lerp(high, up)
			p.y = maxf(p.y, ground.height(p.x, p.z))
			lost.carry_to(p)
		Fx.wade(water, actors)

## What is left of a colony, in single file on a skyline, looking for somewhere dry.
class HigherGround extends Stage:
	func build() -> void:
		put(Fx.motes(Vector3(5, 2, 4), Color(1, 0.75, 0.5, 0.7), 60, 0.05, 0.05), Vector3(18, 6, 8))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 1.0))
		var ember = cast("ember")
		ember.walk([[0.0, 19.6, 7.6], [5.0, 16.4, 8.6]])
		mood(0.0, ember, &"determined")
		gaze(1.2, ember, Vector3(6, 5.0, 11))
		for i in range(6):
			var one = cast("soldier_fire")
			one.walk([[0.0, 21.3 + i * 1.35, 7.2 - i * 0.12], [5.0, 18.1 + i * 1.35, 8.1 - i * 0.12]])
			mood(0.0, one, &"sad")
			if i == 0:
				one.hold(Props.banner("fire", 3.0, 1.2), Vector3(0.36, 0.1, -0.30), Vector3(0.10, 0, 0))
				act(0.0, one, &"carry")
			elif i % 2 == 0:
				act(0.0, one, &"carry")
				one.hold(Props.sack(Color("#8f4a34"), 0.8), Vector3(0, 0.78, -0.58))
			elif i == 3:
				act(0.0, one, &"hurt")
		focus(0.0, ember)
		sound(0.5, &"footstep", Vector3(18, 4, 8), -10.0)
