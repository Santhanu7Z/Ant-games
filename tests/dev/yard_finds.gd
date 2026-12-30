extends SceneTree
## godot --resolution 1440x810 --fixed-fps 60 --script tests/dev/yard_finds.gd -- --ant-game-test --yard-quality=2
## Capture both sides of the same assembly and all six loose models at unit scale.
const Assembly = preload("res://src/vehicles/assembly.gd")
const Cart = preload("res://src/cart.gd")
var camera := Camera3D.new()

func _initialize() -> void:
	RenderingServer.render_loop_enabled = false
	run.call_deferred()

func shot(label: String, eye: Vector3, focus: Vector3) -> void:
	camera.look_at_from_position(eye, focus)
	for i in 4:
		await process_frame
	RenderingServer.force_draw()
	var im = root.get_texture().get_image()
	var path := "user://yard_" + label + ".png"
	if im.save_png(path) != OK:
		quit(1)
	print(ProjectSettings.globalize_path(path), im.get_size())

func run() -> void:
	var yard = preload("res://src/yard.gd").new()
	root.add_child(yard)
	root.scaling_3d_scale = 1
	camera.fov = 38
	camera.near = 0.04
	camera.far = 45
	root.add_child(camera)
	var pip = preload("res://src/ant_model.gd").new()
	root.add_child(pip)
	pip.rotation.y = PI - 0.45
	pip.position = Vector3(-1.89, 0, 4.2)
	pip.set_prop_visible(false)
	var parts = Node3D.new()
	root.add_child(parts)
	var loose := {
		"cork_guard": Vector3(-0.58, 0, 5.13),
		"reed_brake": Vector3(1.79, 0, 4.76),
		"zip_ratchet": Vector3(0.87, 0, 4.91),
		"gum": Vector3(-0.6, 0, 3.45),
		"twist_tie": Vector3(0.64, 0, 3.53),
		"spider_silk": Vector3(1.85, 0, 3.5),
	}
	for id in loose:
		var obj := Cart.create_pickup(id)
		parts.add_child(obj)
		obj.position = loose[id]
		if id == "zip_ratchet":
			obj.rotation.y = 1.12
	await shot("loose", Vector3(0.1, 3.42, 9.05), Vector3(0, 0.52, 4.34))
	parts.free()
	pip.free()
	var design = Assembly.empty("twig_frame")
	for m in ["axle_fl", "axle_fr", "axle_rl", "axle_rr"]:
		design = Assembly.attach(design, "button", m)
	for pair in [["band_drive", "deck_rear"], ["zip_ratchet", "deck_front"], ["reed_brake", "tail"], ["cork_guard", "nose"]]:
		design = Assembly.attach(design, pair[0], pair[1])
	var cart = Cart.new()
	cart.follow_enabled = false
	cart.design = design
	root.add_child(cart)
	cart.position.z = 4
	await shot("mounted", Vector3(4.05, 3.8, 1.1), Vector3(0, 0.76, 4))
	await shot("brake", Vector3(-3.72, 3.5, 7.45), Vector3(0, 0.76, 4))
	quit()
