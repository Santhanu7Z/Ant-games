extends RefCounted
## Motion between the game's steps: even, never seen by the game, and out of the way of anyone else.
const Glide = preload("res://src/glide.gd")

func run(t, tree) -> void:
	var stage := Node3D.new()
	tree.root.add_child(stage)
	var cart := Node3D.new()
	var lens := Node3D.new()
	stage.add_child(cart)
	cart.add_child(lens)
	lens.position = Vector3(0, 1, 3)
	var glide := Glide.over(stage, [cart, lens] as Array[Node3D])
	glide.note()
	cart.position.x = 0.3
	glide.note()
	glide.show_at(0.5)
	t.check(is_equal_approx(cart.position.x, 0.15), "shown half way between two steps")
	t.check(lens.global_position.is_equal_approx(Vector3(0.15, 1, 3)), "what it carries is carried once")
	glide.show_at(0.75)
	t.check(is_equal_approx(cart.position.x, 0.225), "a second picture in the same step goes on from there")
	glide._put_back()
	t.check(is_equal_approx(cart.position.x, 0.3) and lens.position.is_equal_approx(Vector3(0, 1, 3)), "the next step starts from the true place")
	cart.position.x = 40.0
	glide.note()
	glide.show_at(0.1)
	t.check(is_equal_approx(cart.position.x, 40.0), "a jump is not swept through")
	cart.position.x = 41.0          # somebody moves it between two steps
	glide.show_at(0.6)
	glide._put_back()
	t.check(is_equal_approx(cart.position.x, 41.0), "a place given by hand is kept")
	stage.free()
