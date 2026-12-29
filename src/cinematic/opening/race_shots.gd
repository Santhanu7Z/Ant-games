extends RefCounted
## 120.2-126.8 s: what the colonies do instead of fighting. The real road, the real carts.
const Stage = preload("res://src/cinematic/stage.gd")
const Cart = preload("res://src/cart.gd")
const AntModel = preload("res://src/ant_model.gd")
const Builds = preload("res://src/vehicles/rival_builds.gd")
const Seating = preload("res://src/vehicles/seating.gd")
const Course = preload("res://src/vehicles/race_course.gd")

class Track extends Stage:
	const GRID := [["onyx", -3.4, -6.0], ["vale", -3.4, 2.2], ["mint", -7.6, -2.0], ["ember", -7.6, 6.3]]
	var carts: Array = []
	var crowds: Array = []
	var shown := false
	var _was: Array = []

	func line_up() -> void:
		ground = Places.road_ground()
		for place in GRID:
			var cart := Cart.new()
			cart.follow_enabled = false
			cart.racing = true
			cart.livery = Color(Builds.COLOURS[place[0]])
			add_child(cart)
			cart.set_design(Builds.design(place[0]))
			var rider := AntModel.new()
			rider.role = place[0]
			cart.rider_mount().add_child(rider)
			Seating.settle(cart, rider)
			rider.set_expression(&"determined")
			carts.append(cart)
			_was.append(Vector3.ZERO)

	## A colony on the bank beside the road, facing it.
	func fans(colony: String, from: float, side: float, files: int, ranks: int) -> void:
		var p := Places.road(from, 0, side * 11.6)
		var in_: Vector3 = Course.normal(from) * -side
		var block := Crowd.new().form(colony, files, ranks, 1.5, 0.28, 0.25, 7 + crowds.size())
		put(block, on(p), atan2(-in_.x, -in_.z))
		crowds.append(block)
		var flag := put(Props.banner(colony, 5.0, 1.2), on(Places.road(from, 0, side * 10.9)))
		flag.rotation.y = atan2(-in_.x, -in_.z) + PI * 0.5

	func open_road() -> void:
		cue(0.0, func():
			seq.get_parent().race.visible = true
			shown = true)

	func leave() -> void:
		if shown:
			seq.get_parent().race.visible = false
		shown = false

	func roll(i: int, d: float, lane: float, speed: float, t: float, dt: float) -> void:
		var ahead: Vector3 = Course.tangent(d)
		var at := Course.point(d, lane)
		carts[i].global_transform = Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.z)), at)
		carts[i].race_pose(0.0, 0.03 * sin(t * 7.0 + i * 2.0), -0.02 * minf(speed, 4.0), 0.012 * sin(t * 31.0 + i), speed, 0.0, dt, 1.0, 0.6)

## The start line, with every colony along the road.
class Games extends Track:
	func build() -> void:
		line_up()
		var who := ["fire", "leafcutter", "carpenter", "weaver", "trapjaw", "leafcutter"]
		for i in 6:
			fans(who[i], [-3.0, -4.0, 9.0, 8.0, -15.0, -16.0][i], -1.0 if i % 2 == 0 else 1.0, 7, 3)
		put(Fx.motes(Vector3(12, 3, 14), Color(1, 0.94, 0.75, 0.8), 90, 0.06, 0.05), Places.road(8, 3, 0))

	func staging() -> void:
		open_road()
		sound(0.0, &"crowd", null, -3.0)
		sound(0.6, &"horn", null, -7.0)
		focus(0.0, Places.road(-2, 1.4, 0))

	func update(t: float, dt: float) -> void:
		for i in 4:
			roll(i, GRID[i][1], GRID[i][2], 0.0, t, dt)
		for block in crowds:
			block.drive(t, 0.0, 0.0, 0.9)

## And they are off.
class Off extends Track:
	func build() -> void:
		line_up()
		fans("carpenter", 6.0, -1.0, 7, 3)
		fans("fire", 18.0, -1.0, 7, 3)
		put(Fx.dust(Vector3(8, 0.4, 5), 50, Color(0.80, 0.62, 0.42, 0.22), 2.2), Places.road(2, 0.5, 0))

	func staging() -> void:
		open_road()
		sound(0.0, &"go", null, -4.0)
		sound(0.0, &"cart_roll", Places.road(6, 0, 0), 2.0)
		sound(0.0, &"crowd", null, -5.0)
		shake(0.0, 0.35, 1.5)
		focus(0.0, carts[0])

	func update(t: float, dt: float) -> void:
		for i in 4:
			var go := t + 0.7
			var rate: float = [2.6, 2.9, 3.3, 3.1][i]
			roll(i, GRID[i][1] + rate * go * go, GRID[i][2], rate * 2.0 * go, t, dt)
		for block in crowds:
			block.drive(t, 0.0, 0.0, 1.0)
