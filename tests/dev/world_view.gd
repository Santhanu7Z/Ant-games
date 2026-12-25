extends Node3D
## Stages vehicles in the real yard light. set=mode:bench|corner
const Cart = preload("res://src/cart.gd")
const Build = preload("res://src/build_design.gd")
var mode := "bench"
var design: Dictionary = Build.defaults()

func _ready() -> void:
	add_child(preload("res://src/yard.gd").new())
	var cart := Cart.new()
	cart.follow_enabled = false
	cart.design = design
	add_child(cart)
	cart.position = Vector3(3.0, 0, -4.0)
	cart.rotation.y = 0.5
