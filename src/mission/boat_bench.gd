extends Node
## The eighth paper tab uses the workshop shelf, notes and camera.
const Boats = preload("res://src/vehicles/catalogue/boats.gd")
const Audio = preload("res://src/audio/audio.gd")
var bench
var active := false
var dirty := false
var preview: Node3D
var before := {}

func swap() -> void:
	if active:
		if not bench.world.quest.can_build():
			bench.leave()
			return
		close_boat()
		bench._refresh()
		return
	bench._put_back()
	bench._undo.clear()
	bench.chosen = ""
	bench._on_cart = false
	active = true
	before = bench.world.quest.boat.duplicate()
	bench.world.trolley.hide()
	var panel = bench.panel
	panel.show()
	panel.carry("",Vector2.ZERO)
	panel.places = []
	panel.tether = []
	panel.shelf.selected = 0
	panel.shelf.group = 0
	panel.shelf.marine = true
	panel.show_keys("boat", [["A",""],["D","Walk round"],["Enter","Fit or remove"],["V","Cart"],["Esc","Leave"]])
	refresh()

func close_boat() -> void:
	active = false
	preview.queue_free()
	bench.world.trolley.show()
	bench.panel.shelf.marine = false
	bench.panel.notes.cart_mode()
	bench.camera.forget()

func refresh() -> void:
	var yaw := 0.
	if is_instance_valid(preview):
		yaw = preview.rotation.y
		preview.queue_free()
	var q = bench.world.quest
	preview = Boats.model(q.boat if q.seaworthy() else {})
	add_child(preview)
	preview.rotation.y = yaw
	preview.position = bench.world.trolley.position + Vector3.UP*.72
	var focus := preview.position + Vector3.UP*.21
	bench.camera.look_at_from_position(focus+Vector3(8.8,6.25,-5),focus)
	bench.panel.shelf.refresh(q)
	bench.panel.notes.water_test(q.boat,before)

func _process(delta: float) -> void:
	if active:
		var turn := float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
		preview.rotate_y(delta*turn*1.8)

func key(code: int) -> void:
	var q = bench.world.quest
	var shelf = bench.panel.shelf
	match code:
		KEY_ESCAPE: bench.leave()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			var id: String = shelf.current()
			match q.boat_status(id):
				"To find":
					bench.panel.say("Bring that one back on the trolley first.")
					return
				"On Cart":
					bench.panel.say("It's on the cart. Take it off there first.")
					return
			q.toggle_boat(id)
			Audio.sfx(&"ui_accept")
			dirty = true
			refresh()
		KEY_B:
			if q.seaworthy():
				bench.leave()
			else:
				bench.panel.say("Choose a hull first. The curled bark west of here will float us both.")
		KEY_UP: shelf.move(Vector2i.UP)
		KEY_DOWN: shelf.move(Vector2i.DOWN)
		KEY_LEFT: shelf.move(Vector2i.LEFT)
		KEY_RIGHT: shelf.move(Vector2i.RIGHT)
		KEY_PAGEUP, KEY_PAGEDOWN: swap()

func pointer(event: InputEventMouse) -> void:
	var shelf = bench.panel.shelf
	var card: int = shelf.card_at(event.position)
	if card>=0:
		shelf.selected = card
		shelf.show_note()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		if card>=0:
			key(KEY_ENTER)
		else:
			var tab: int = shelf.tab_at(event.position)
			if tab>=0 and tab<shelf.tabs.size() and bench.world.quest.can_build():
				swap()
				shelf.choose_group(tab)
