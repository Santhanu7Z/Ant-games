extends RefCounted
## 30-64 s: the shared bridge, the flood, the ferry, Ember, Vale and Mint.
const Stage = preload("res://src/cinematic/stage.gd")
const Z := -17.0

## The crossing both colonies built. Shared by the two pond shots.
class Crossing extends Stage:
	const DECK := 0.62
	var planks: Array = []
	var homes: Array = []

	func raise_bridge() -> void:
		for i in range(13):
			var s := Props.Sculpt.new()
			Props.add_twig(s, Vector3(0, 0, -0.85), Vector3(0.05 * sin(i * 3.0), 0, 0.85), 0.27, Color("#8a6240").lightened(0.10 * sin(i * 2.1)), 0.02)
			var plank := s.done()
			put(plank, Vector3(-30.6 + i * 0.93, DECK - 0.2, Z), 0.06 * sin(i * 5.0))
			planks.append(plank)
			homes.append(plank.transform)
		for side in [-0.78, 0.78]:
			for x in [-30.8, -27.0, -23.2, -19.4]:
				var s := Props.Sculpt.new()
				Props.add_twig(s, Vector3.ZERO, Vector3(0.05, 1.75, 0), 0.10)
				Props.add_lash(s, Vector3(0.03, 1.3, 0), Vector3.UP, 0.13)
				put(s.done(), Vector3(x, -0.1, Z + side))
			for k in range(3):
				put(Props.rope(Vector3(-30.8 + k * 3.8, 1.3, Z + side), Vector3(-27.0 + k * 3.8, 1.3, Z + side), 0.22, Color("#d9a838")), Vector3.ZERO)

class Bridge extends Crossing:
	func build() -> void:
		raise_bridge()
		put(Fx.motes(Vector3(7, 2, 6), Color(1, 0.9, 0.65, 0.7), 70, 0.05, 0.05), Vector3(-23, 2, -14))
		put(Props.banner("carpenter", 3.0, 0.5), Vector3(-29.6, 0.3, Z - 1.6))
		put(Props.banner("leafcutter", 3.0, 0.5), Vector3(-20.2, 0, Z - 1.7))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"pond", 1.5))
		var onyx = cast("onyx")
		onyx.walk([[0.0, -27.6, DECK, Z], [2.4, -25.6, DECK, Z]]).turn(2.4, PI * -0.5)
		var elder = cast("elder")
		elder.walk([[0.0, -21.0, DECK, Z], [2.6, -23.3, DECK, Z]]).turn(2.6, PI * 0.5)
		gaze(1.0, onyx, elder)
		gaze(1.0, elder, onyx)
		mood(0.5, onyx, &"happy")
		mood(0.5, elder, &"happy")
		act(3.7, onyx, &"wave")
		act(4.2, elder, &"wave")
		for i in range(2):
			var hauler = cast("worker_leafcutter")
			hauler.walk([[0.0, -17.4 - i * 1.3, -13.0 - i * 0.5], [6.5, -19.6 - i * 1.0, -14.8 - i * 0.1]]).turn(6.5, Vector3(-24, 0, Z))
			hauler.hold(Props.twig(Vector3(-0.9, 1.72, 0), Vector3(0.9, 1.75, 0), 0.10), Vector3.ZERO)
			act(0.0, hauler, &"carry")
		var mason = cast("soldier_carpenter")
		mason.at(-28.8, Z + 0.1, onyx, DECK)
		act(0.2, mason, &"attack")
		act(4.4, mason, &"cheer")
		var binder = cast("juniper")
		binder.at(-21.9, Z + 0.55, Vector3(-23.5, 0, Z + 0.6), DECK)
		act(0.0, binder, &"sit")
		act(4.4, binder, &"cheer")
		focus(0.0, elder)
		sound(3.05, &"craft", Vector3(-24.6, 0.6, Z))
		sound(4.6, &"crowd", null, -14.0)
		shake(3.05, 0.10, 0.2)

	func update(t: float, _dt: float) -> void:
		# The last log drops into the gap between the two builders.
		var drop := clampf((t - 2.6) / 0.45, 0.0, 1.0)
		var last: Node3D = planks[6]
		last.transform = homes[6]
		last.position.y += 1.5 * (1.0 - drop * drop)
		last.rotation.x = 0.35 * (1.0 - drop)

class Flood extends Crossing:
	var water: Node3D
	var wave: Node3D
	var spray: GPUParticles3D

	func build() -> void:
		raise_bridge()
		water = put(Fx.water(Vector2(19, 30), 0.30, 1.6), Vector3(-25, 0, Z))
		wave = Node3D.new()
		add_child(wave)
		for i in range(3):
			var crest := Fx.water(Vector2(17, 5.5 - i), 0.42, 2.0)
			crest.rotation.x = 0.35 + 0.2 * i
			crest.position = Vector3(0, 0.3 * i, -1.1 * i)
			wave.add_child(crest)
		put(Fx.rain(), Vector3(-22, 9, -15))
		spray = put(Fx.burst(Color(0.85, 0.92, 0.95, 0.5), 160, 6.0, 0.8, 1.6), Vector3(-24.5, 0.6, Z))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"pond", 0.4))
		sound(0.0, &"rain")
		sound(1.4, &"splash", Vector3(-25, 0, Z), 4.0)
		shake(1.5, 0.75, 0.8)
		shake(3.1, 0.35, 0.6)
		cue(1.45, func(): spray.restart())
		# Onyx shoves the last of his people ashore, then turns and bars the way.
		var onyx = cast("onyx")
		onyx.walk([[0.0, -27.0, DECK, Z], [2.1, -30.4, 0.55, Z]]).turn(2.6, PI * -0.5)
		act(0.2, onyx, &"point")
		mood(0.0, onyx, &"afraid")
		mood(3.0, onyx, &"determined")
		act(4.6, onyx, &"point")
		for i in range(3):
			var guard = cast("soldier_carpenter")
			guard.walk([[0.0, -28.3 - i * 0.9, DECK, Z + 0.4 - i * 0.4], [1.8 + i * 0.2, -30.9 - (i % 2) * 0.6, 0.45, Z - 1.5 + i * 1.5]]).turn(2.6 + i * 0.2, PI * -0.5)
			act(4.8 + i * 0.15, guard, &"attack")
		# Ours are left on the near bank.
		for i in range(3):
			var left = cast(["worker_leafcutter", "worker_leafcutter", "juniper"][i])
			left.walk([[0.0, -16.6 + i * 0.4, -16.2 - i * 0.95], [2.0, -18.3 + i * 0.3, -15.7 - i * 0.95], [2.3, -18.3 + i * 0.3, -15.7 - i * 0.95], [3.3, -17.7 + i * 0.3, -15.7 - i * 0.95]]).turn(3.3, Vector3(-30, 0, Z))
			mood(1.4, left, &"afraid")
			gaze(3.4, left, onyx)
			act([4.0, 4.9, 3.7][i], left, [&"wave", &"mourn", &"point"][i])
		focus(3.4, onyx)

	func update(t: float, _dt: float) -> void:
		water.position.y = lerpf(0.05, 0.5, ramp(t, 0.6, 2.6))
		wave.position = Vector3(-25, lerpf(0.9, 0.2, ramp(t, 1.4, 3.0)), Z - 15.0 + 13.5 * ramp(t, 0.0, 1.7) + 9.0 * ramp(t, 1.7, 3.8))
		wave.scale = Vector3.ONE * (1.0 - 0.75 * ramp(t, 2.2, 3.8))
		for i in range(planks.size()):
			var plank: Node3D = planks[i]
			plank.transform = homes[i]
			var loose := maxf(0.0, t - 1.45 - 0.12 * absf(i - 6))
			if i < 2 or i > 11 or loose <= 0.0:
				continue
			plank.position += Vector3(0.5 * sin(i * 4.0) * loose, minf(0.9, loose * 2.4) - loose * loose * 0.8, loose * (3.0 + 0.8 * sin(i * 2.0)))
			plank.position.y = maxf(plank.position.y, water.position.y - 0.08 + 0.12 * sin(t * 5.0 + i))
			plank.rotation += Vector3(0.5 * sin(i), 1.1 * cos(i * 3.0), 0.7 * sin(i * 2.0)) * loose

class Ferry extends Stage:
	var boat: Node3D
	var moss
	var ember

	func build() -> void:
		put(Fx.water(Vector2(19, 30), 0.26, 1.3), Vector3(-25, 0.32, Z))
		boat = put(Props.acorn_boat(), Vector3.ZERO)
		put(Fx.rain(Vector3(9, 0.5, 9), 700), Vector3(-23, 9, -14))
		put(Props.twig(Vector3(-1.4, 0, 0), Vector3(1.4, 0.1, 0.3), 0.18), Vector3(-27.6, 0.42, -17.6))
		put(Props.leaf_load(1.2), Vector3(-21.0, 0.40, -18.4)).rotation = Vector3(-PI * 0.5, 0.4, 0)

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"pond", 0.4))
		sound(0.0, &"rain", null, -4.0)
		moss = cast("moss")
		moss.at(-27, -16.2, Vector3(-22, 0, -16))
		ember = cast("ember")
		ember.at(-23.4, -16.0, Vector3(-27, 0, -16.2), -0.7)
		gaze(0.0, moss, ember)
		gaze(0.0, ember, moss)
		mood(0.0, moss, &"determined")
		mood(0.0, ember, &"afraid")
		act(0.0, ember, &"wave")
		act(0.2, moss, &"attack")
		act(2.6, moss, &"point")
		act(3.5, ember, &"sit")
		act(4.6, moss, &"talk")
		mood(4.6, moss, &"happy")
		# Rescued, and already ashamed of it.
		mood(5.0, ember, &"angry")
		sound(3.2, &"splash", Vector3(-24, 0.4, -16), 0.0)
		focus(0.0, moss)
		focus(5.0, ember)
		shake(3.2, 0.12, 0.3)

	func update(t: float, _dt: float) -> void:
		var x := lerpf(-28.2, -24.9, ramp(t, -1.0, 2.8)) + 0.5 * ramp(t, 3.4, 7.0)
		var y := 0.62 + 0.10 * sin(t * 2.2)
		var tip := 0.10 * sin(t * 1.7) - 0.20 * ramp(t, 2.7, 3.2) * (1.0 - ramp(t, 3.5, 4.1))
		boat.position = Vector3(x, y, -16.2)
		boat.rotation = Vector3(0.05 * sin(t * 2.0), 0.3 * sin(t * 0.7), tip)
		var up := ramp(t, 2.9, 3.7)
		moss.carry_to(Vector3(x - 0.32 + 0.15 * ramp(t, 2.6, 3.0) * (1.0 - up), y - 0.08, -16.25))
		ember.carry_to(Vector3(lerpf(-23.7, x + 0.50, up), lerpf(-0.52 + 0.14 * sin(t * 3.4), y - 0.08, up) + 0.35 * sin(up * PI), lerpf(-15.9, -16.1, up)))

class EmberRises extends Stage:
	var ranks: Array = []

	func build() -> void:
		put(Props.mound(6.2, 2.7), Vector3(0, -0.1, -32))
		for side in [-1, 1]:
			# Crowds face -Z, so turned by PI they face us and recede behind.
			var block := Crowd.new().form("fire", 5, 9, 0.95, 0.12, 0.12, 3 + side)
			put(block, Vector3(side * 5.6, 0, -25.1), PI + side * -0.25)
			ranks.append(block)
			for k in range(3):
				put(Props.banner("fire", 4.0 + 0.4 * k, 1.0), Vector3(side * (3.1 + k * 1.5), 0.7 - k * 0.3, -29.8 + k * 1.2), 0.0 if side > 0 else PI)
		put(Fx.motes(Vector3(9, 3, 8), Color(1.0, 0.46, 0.15, 0.9), 110, 0.07, 0.35), Vector3(0, 2, -27))
		put(Fx.dust(Vector3(9, 0.4, 5), 26, Color(0.55, 0.28, 0.18, 0.14), 3.5), Vector3(0, 0.6, -26))

	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"battle", 1.0))
		sound(0.6, &"horn", null, -5.0)
		sound(4.3, &"crowd", null, -4.0)
		var ember = cast("ember")
		ember.walk([[0.0, 0.0, 2.2, -33.6], [2.2, 0.0, 2.72, -31.4]]).turn(2.0, PI)
		ember.scale = Vector3.ONE * 1.12
		mood(0.0, ember, &"angry")
		act(3.9, ember, &"point")
		act(5.2, ember, &"cheer")
		focus(0.0, Vector3(0, 2, -24))
		focus(1.4, ember)
		# Captives of the raids cross below, roped neck to neck, under guard.
		for i in range(4):
			var held = cast("worker_leafcutter" if i % 2 == 0 else "soldier_carpenter")
			held.walk([[0.0, -3.4 - i * 1.25, -22.7], [8.0, 4.4 - i * 1.25, -23.6]])
			mood(0.0, held, &"sad")
			act(0.0, held, &"carry")
			held.hold(Props.sack(), Vector3(0, 1.45, 0.16))
			if i < 3:
				held.hold(Props.rope(Vector3(0, 1.05, 0.1), Vector3(0, 1.05, 1.18), 0.22), Vector3.ZERO)
			if i == 2:
				gaze(3.0, held, ember)
		for i in range(2):
			var guard = cast("soldier_fire")
			guard.walk([[0.0, -2.0 - i * 5.4, -21.7], [8.0, 5.8 - i * 5.4, -22.6]])
			mood(0.0, guard, &"angry")

	func update(t: float, _dt: float) -> void:
		for block in ranks:
			block.drive(t, 0.0, 0.0, ramp(t, 4.2, 4.8))

class ValeSells extends Stage:
	func build() -> void:
		put(Props.leaf_load(2.6, Color("#3f5a2a")), Vector3(-16.6, 0.4, -17.2), 0.5).rotation.z = -0.5
		put(Props.leaf_load(3.0, Color("#4a6a30")), Vector3(-11.2, 0.3, -20.6), -0.3).rotation.z = 0.5
		put(Props.rock(Vector3(1.3, 0.8, 0.9), Color("#5d5a55")), Vector3(-16.6, 0, -20.6))

	func staging() -> void:
		var vale = cast("vale")
		vale.at(-14, -19, Vector3(-16, 0, -18.7)).turn(1.75, Vector3(-12, 0, -18.7))
		var buyer = cast("soldier_fire")
		buyer.walk([[0.0, -15.5, -18.6], [1.5, -15.5, -18.6], [3.4, -18.6, -19.2]]).turn(0.0, vale)
		var rival = cast("soldier_carpenter")
		rival.walk([[0.0, -10.6, -19.3], [1.9, -12.3, -18.7]]).turn(1.9, vale)
		# One rolled leaf for each customer.
		for customer in [buyer, rival]:
			customer.hold(Props.twig(Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0), 0.05, Color("#d9c98d")), Vector3(0.0, 0.95, -0.36))
		act(0.2, vale, &"talk")
		act(1.8, vale, &"point")
		gaze(0.0, vale, buyer)
		gaze(1.6, vale, rival)
		mood(0.0, buyer, &"determined")
		focus(0.0, vale)
		sound(0.3, &"chitter", Vector3(-14, 1, -19), -8.0)

class MintRaids extends Stage:
	var puff: GPUParticles3D

	func build() -> void:
		for i in range(3):
			put(Props.sack(), Vector3(5.4 + i * 0.7, 0, -26.8 - 0.4 * (i % 2)), i)
		puff = put(Fx.burst(Color(0.72, 0.58, 0.40, 0.35), 50, 3.0, 1.2), Vector3(5.6, 0.2, -25.8))
		put(Fx.dust(Vector3(5, 0.3, 1.5), 24, Color(0.72, 0.58, 0.4, 0.18), 1.8), Vector3(8, 0.4, -26))

	func staging() -> void:
		var mint = cast("mint")
		mint.walk([[0.0, 13.4, -26.6], [1.25, 6.6, -25.6], [2.8, -1.8, -25.0]])
		mood(0.0, mint, &"happy")
		var loot = mint.hold(Props.sack(), Vector3(0.0, 1.4, 0.1))
		loot.visible = false
		cue(1.25, func(): loot.visible = true)
		act(1.05, mint, &"attack")
		act(1.4, mint, &"carry")
		for i in range(3):
			var raider = cast("soldier_trapjaw")
			raider.walk([[0.0, 15.2 + i * 0.9, -27.4 + i * 0.9], [2.8, 1.4 + i * 1.3, -26.4 + i * 1.0]])
		var victim = cast("worker_leafcutter")
		victim.walk([[0.0, 5.5, -26.0], [1.2, 5.6, -26.0], [1.7, 4.8, -26.8]]).turn(0.0, Vector3(9, 0, -26))
		gaze(0.0, victim, mint)
		mood(0.3, victim, &"afraid")
		act(1.2, victim, &"fall")
		var witness = cast("worker_leafcutter")
		witness.walk([[0.0, 7.0, -27.3], [0.5, 7.0, -27.3], [2.6, 5.4, -30.4]]).turn(0.0, Vector3(11, 0, -27))
		mood(0.0, witness, &"afraid")
		cue(1.2, func(): puff.restart())
		sound(1.2, &"hit", Vector3(6, 1, -26))
		sound(0.1, &"chitter", Vector3(10, 1, -26))
		shake(1.2, 0.3, 0.25)
		focus(0.0, mint)
