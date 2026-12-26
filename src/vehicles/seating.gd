extends RefCounted
## Puts a driver on a cart at true size, with a bar in reach of the hands.

static func settle(cart: Node3D, model: Node3D) -> void:
	model.position = cart.seat()
	if model.has_method("play_action"):
		model.play_action(&"drive")
	if model.has_method("set_prop_visible"):
		model.set_prop_visible(false)
	cart.visual().add_controls(model.seat_points() if model.has_method("seat_points") else {})

## value: -1 hard left .. 1 hard right.
static func steer(model: Node, value: float) -> void:
	if model and model.has_method("set_steer"):
		model.set_steer(value)
