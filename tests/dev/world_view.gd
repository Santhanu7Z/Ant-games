extends Node3D
## A vehicle in the real yard light. set=who:starter|onyx|ember|mint|vale
## set=shadows:false turns the sun's shadow off (to find the cause of speckle).
## set=at:Vector3(3,0,-4)  set=yaw:0.5  set=pip:true
const Cart = preload("res://src/cart.gd")
const Build = preload("res://src/build_design.gd")
const Rivals = preload("res://src/vehicles/rival_builds.gd")
const Seating = preload("res://src/vehicles/seating.gd")
var who := "starter"
var at := Vector3(3.0, 0, -4.0)
var yaw := 0.5
var pip := false
var shadows := true

func _ready() -> void:
	add_child(preload("res://src/yard.gd").new())
	if not shadows:
		for light in find_children("*", "DirectionalLight3D", true, false):
			light.shadow_enabled = false
	var cart := Cart.new()
	cart.follow_enabled = false
	cart.design = Build.starter() if who == "starter" else Rivals.design(who)
	add_child(cart)
	cart.position = at
	cart.rotation.y = yaw
	cart.visual().run_drive(0.0, 0.0, 0.0, 1.0, 0.75)
	if pip:
		var ant = preload("res://src/ant_model.gd").new()
		cart.rider_mount().add_child(ant)
		Seating.settle(cart, ant)
