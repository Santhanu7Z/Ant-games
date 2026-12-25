extends Node3D
## Main quest state machine. All gameplay takes place in the same 3D yard.
const Player = preload("res://src/player.gd")
const Yard = preload("res://src/yard.gd")
const AntModel = preload("res://src/ant_model.gd")
const Cart = preload("res://src/cart.gd")
const Build = preload("res://src/build_design.gd")
const Race = preload("res://src/race.gd")
const Campaign = preload("res://src/progress.gd")
const Cinematic = preload("res://src/cinematic.gd")
const Hazard = preload("res://src/hazard.gd")
const HOME = Vector3(0,0,1.5)
const BENCH = Vector3(8,0,-5)
const GRID = Vector3(18,0,-8)
const JUNIPER = Vector3(2,0,-5)
const MOSS = Vector3(-4,0,-10)
const PARTS = [
	["Twig",Vector3(-9,0,-14),1],
	["Button",Vector3(11,0,-14),1],
	["Thread",Vector3(-3,0,-26),1],
	["Leaf",Vector3(-15,0,-26),1],
	["Cap",Vector3(13,0,-26),1],
	["Seed",Vector3(42,0,-15),4]
]
var pip
var trolley
var workshop_label: Label3D
var workshop_camera := Camera3D.new()
var race
var cinematic
var scorpion
var campaign = Campaign.new()
var inventory: Dictionary = {}
var design: Dictionary = Build.defaults()
var pickups: Array[Node3D] = []
var state: String = "intro"
var mission_started: bool = false
var built: bool = false
var message: String = ""
var message_time: float = 0.0
var dialogue: Label
var hud: Label
var prompt: Label
var building: PanelContainer
var title: Label
var objective: Label
var controls: Label
var build_details: Label
var gate_sign: Label3D
var goal_marker: Label3D
var last_legal_position: Vector3 = HOME
var test_mode: bool = false
var _interactables: Array[Dictionary] = []

func _ready() -> void:
	test_mode = "--ant-game-test" in OS.get_cmdline_user_args()
	if not test_mode:
		campaign.load_campaign()
	var yard = Yard.new()
	add_child(yard)
	pip = Player.new()
	pip.can_move = false
	add_child(pip)
	pip.position = HOME
	var juniper = _npc("juniper", "Juniper", JUNIPER)
	var moss = _npc("moss", "Moss", MOSS)
	juniper.rotation.y = PI*0.8
	moss.rotation.y = PI
	_interactables = [
		{"type":"juniper","name":"Juniper", "location":JUNIPER},
		{"type":"moss","name":"Moss", "location":MOSS},
		{"type":"bench","name":"Workshop", "location":BENCH},
		{"type":"race","name":"Race gate", "location":GRID}
	]
	trolley = Cart.new()
	trolley.follow_enabled = false
	add_child(trolley)
	trolley.position = JUNIPER + Vector3(2.0,0,1.4)
	_create_bench()
	add_child(workshop_camera)
	workshop_camera.fov = 39.0
	_flag(GRID + Vector3(2.8,0,0.0),"RACE START",Color("#efd290"))
	_flag(Vector3(33,0,-5),"CARPENTER BORDER",Color("#efe3c1"))
	gate_sign = _tag(self,"",Vector3(34,2.3,-15),Color("#fff0b9"))
	_spawn_parts()
	goal_marker = _tag(self,"◆",JUNIPER+Vector3.UP*2.65,Color("#ffdc6a"))
	goal_marker.font_size = 76
	race = Race.new()
	add_child(race)
	race.finished.connect(end_race)
	scorpion = Hazard.new()
	scorpion.origin = Vector3(45,0,-18)
	scorpion.target = pip
	add_child(scorpion)
	scorpion.position = scorpion.origin
	scorpion.caught.connect(_caught)
	_setup_hud()
	cinematic = Cinematic.new()
	add_child(cinematic)
	cinematic.completed.connect(_start_explore)
	if test_mode or "--skip-intro" in OS.get_cmdline_user_args():
		_start_explore()
	else:
		_set_hud_visible(false)
		goal_marker.hide()
		cinematic.begin()

func _npc(role: String, display_name: String, pos: Vector3) -> Node3D:
	var model = AntModel.new()
	model.role = role
	add_child(model)
	model.position = pos
	_tag(model,display_name,Vector3(0,1.9,0),Color("#ffe6a5"))
	return model

func _tag(parent: Node3D,value: String,pos: Vector3,tint: Color) -> Label3D:
	var label = Label3D.new()
	label.text = value
	label.font_size = 46
	label.pixel_size = 0.008
	label.outline_size = 10
	label.modulate = tint
	label.outline_modulate = Color("#18211a")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	parent.add_child(label)
	label.position = pos
	return label

func _box(pos: Vector3,size: Vector3,tint: Color) -> Node3D:
	var m = BoxMesh.new()
	m.size = size
	var mi = MeshInstance3D.new()
	mi.mesh = m
	var mat = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.95
	mi.material_override = mat
	add_child(mi)
	mi.position = pos
	return mi

func _flag(pos: Vector3,name_text: String,tint: Color) -> void:
	_box(pos+Vector3.UP*1.15,Vector3(0.10,2.3,0.1),Color("#7f5435"))
	_box(pos+Vector3(0.35,2.0,0),Vector3(0.8,0.46,0.06),tint)
	_tag(self,name_text,pos+Vector3.UP*2.72,tint)

func _create_bench() -> void:
	_box(BENCH+Vector3(0,0.54,0.0),Vector3(2.9,0.25,1.7),Color("#91704c"))
	for x in [-1.0,1.0]:
		for z in [-0.55,0.55]:
			_box(BENCH+Vector3(x,0.25,z),Vector3(0.18,0.5,0.18),Color("#5f432c"))
	workshop_label = _tag(self,"CLOVER WORKSHOP",BENCH+Vector3.UP*1.65,Color("#ffdd93"))

func _spawn_parts() -> void:
	for index in range(PARTS.size()):
		var entry = PARTS[index]
		var item = Cart.create_pickup(str(entry[0]))
		add_child(item)
		item.position = entry[1]
		item.set_meta("part",entry[0])
		item.set_meta("land_required",entry[2])
		_tag(item,entry[0],Vector3.UP*1.15,Color("#ffe09a"))
		pickups.append(item)

func _setup_hud() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	title = _label(layer,Vector2(24,17),30,Color("#ffe6a5"))
	title.text = "ANT GAMES"
	hud = _label(layer,Vector2(24,60),19,Color("#f4edd6"))
	objective = _label(layer,Vector2(24,110),22,Color("#fff3c1"))
	controls = _label(layer,Vector2(24,675),16,Color("#f2edd6"))
	controls.text = "WASD move   •   Mouse look   •   Shift run   •   Space jump   •   E interact   •   Esc release mouse"
	prompt = _label(layer,Vector2(24,612),22,Color("#ffdf68"))
	dialogue = _label(layer,Vector2(24,543),18,Color("#f9e6b9"))
	building = PanelContainer.new()
	building.position = Vector2(805,155)
	building.custom_minimum_size = Vector2(450,330)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#16271deb")
	style.border_color = Color("#d6b479")
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	building.add_theme_stylebox_override("panel",style)
	layer.add_child(building)
	build_details = Label.new()
	build_details.add_theme_font_size_override("font_size",21)
	building.add_child(build_details)
	building.hide()

func _label(parent: Node,pos: Vector2,font_size: int,tint: Color) -> Label:
	var result = Label.new()
	result.position = pos
	result.add_theme_font_size_override("font_size",font_size)
	result.add_theme_color_override("font_color",tint)
	result.add_theme_color_override("font_outline_color",Color("#111b13"))
	result.add_theme_constant_override("outline_size",7)
	parent.add_child(result)
	return result

func _set_hud_visible(value: bool) -> void:
	for label in [title,hud,objective,controls,prompt,dialogue]:
		label.visible = value

func _start_explore() -> void:
	state = "explore"
	pip.can_move = true
	pip.camera.make_current()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_set_hud_visible(true)
	_say("Find Juniper by the clover settlement. The first race is today.")

func _say(line: String) -> void:
	message = line
	message_time = 7.0

func start_mission() -> void:
	if mission_started:
		_say("Juniper: Choose materials that suit the course. We need one frame, a set of wheels and a drive.")
		return
	mission_started = true
	trolley.target = pip
	trolley.follow_enabled = true
	pip.cart_attached = true
	_say("Juniper: Take the trolley. Find a twig, buttons and thread. Leaf and cap parts offer other builds.")

func collect(item: Node3D) -> bool:
	if not mission_started or not is_instance_valid(item) or item not in pickups:
		return false
	if not campaign.region_open(int(item.get_meta("land_required"))):
		_say("That material lies in a rival colony's territory.")
		return false
	var kind = str(item.get_meta("part"))
	inventory[kind] = int(inventory.get(kind,0)) + 1
	trolley.add_cargo(kind)
	pickups.erase(item)
	item.queue_free()
	_say("%s loaded into the trolley." % kind)
	return true

func start_build() -> bool:
	if not mission_started or not _has_build():
		_say("Workshop: Bring one frame, a set of wheels and a drive part.")
		return false
	for slot in Build.SLOTS:
		if Build.count_part(inventory,str(design[slot])) == 0:
			for option in Build.options(slot):
				if Build.count_part(inventory,str(option)) > 0:
					design[slot] = option
					break
	state = "build"
	pip.can_move = false
	trolley.follow_enabled = false
	trolley.position = BENCH + Vector3(0,0.68,0)
	trolley.rotation.y = PI/2
	workshop_camera.position = trolley.position + Vector3(2.6,2.1,3.1)
	workshop_camera.look_at(trolley.position + Vector3(0.64,0.49,-0.54))
	workshop_camera.make_current()
	workshop_label.hide()
	pip.visible = false
	message_time = 0
	trolley.clear_cargo()
	trolley.set_design(design)
	building.show()
	return true

func _has_build() -> bool:
	for slot in Build.SLOTS:
		var found = false
		for option in Build.options(slot):
			found = found or Build.count_part(inventory,str(option)) > 0
		if not found:
			return false
	return true

func cycle_slot(slot_index: int) -> void:
	if state != "build" or slot_index < 0 or slot_index >= Build.SLOTS.size():
		return
	var slot = Build.SLOTS[slot_index]
	var options = Build.options(slot)
	var index = options.find(design[slot])
	for n in range(1,options.size()+1):
		var option = options[(index+n)%options.size()]
		if Build.count_part(inventory,str(option)) > 0:
			design[slot] = option
			break
	trolley.set_design(design)

func _leave_workshop() -> void:
	workshop_label.show()
	building.hide()
	pip.visible = true
	pip.camera.make_current()
	trolley.position = pip.position + pip.global_transform.basis.z * 2.0
	trolley.position.y = 0.0

func commit_build() -> bool:
	if state != "build" or not Build.validate(design,inventory):
		return false
	built = true
	state = "explore"
	_leave_workshop()
	pip.can_move = true
	pip.cart_attached = true
	trolley.follow_enabled = true
	_say("Cart assembled. Follow the dirt path to the race start.")
	return true

func start_race() -> bool:
	if not built or state != "explore":
		_say("Prepare your cart at Juniper's workshop first.")
		return false
	state = "race"
	pip.can_move = false
	pip.hide()
	trolley.hide()
	scorpion.set_physics_process(false)
	race.start(design)
	return true

func end_race(place: int,seconds: float) -> void:
	campaign.apply_result(place)
	if not test_mode:
		campaign.save_campaign()
	state = "explore"
	race.reset()
	pip.position = HOME
	pip.show()
	pip.can_move = true
	pip.camera.make_current()
	trolley.show()
	trolley.position = HOME + Vector3(0,0,2.3)
	last_legal_position = HOME
	scorpion.set_physics_process(true)
	_say("Finished %d of 5 in %.1fs. %s" % [place,seconds,"Clover claims land. New supplies lie beyond the east border." if place == 1 else "Clover cedes a plot. The home nest remains protected."])

func _caught() -> void:
	if state != "explore":
		return
	pip.position = HOME
	last_legal_position = HOME
	pip.velocity = Vector3.ZERO
	if trolley.follow_enabled:
		trolley.position = HOME + Vector3(0,0,2.3)
	_say("A scorpion drove Pip back to the nest. Avoid the hunter until you are stronger.")

func _nearest() -> Dictionary:
	var best: Dictionary = {}
	var distance: float = 2.15
	for item in pickups:
		var d = pip.position.distance_to(item.position)
		if d < distance:
			distance = d
			best = {"type":"pickup","name":str(item.get_meta("part")),"node":item}
	for entry in _interactables:
		var d = pip.position.distance_to(entry.location)
		if d < distance:
			distance = d
			best = entry
	return best

func _interact() -> void:
	var entry = _nearest()
	match str(entry.get("type","")):
		"pickup":
			collect(entry.node)
		"juniper":
			start_mission()
		"moss":
			_say("Moss: Search the crosspaths beneath the clover. The scorpion patrols east of the border.")
		"bench":
			start_build()
		"race":
			start_race()
		_:
			_say("Move closer to a character or object to interact.")

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if state == "explore":
		if key == KEY_E:
			_interact()
		elif key == KEY_F:
			if campaign.xp < 100:
				_say("Pip is too inexperienced to challenge the scorpion. Win races and return stronger.")
			elif scorpion.strike():
				_say("Pip strikes with his staff. Keep clear of the pincers.")
	elif state == "build":
		if key >= KEY_1 and key <= KEY_3:
			cycle_slot(key-KEY_1)
		elif key == KEY_ENTER:
			commit_build()
		elif key == KEY_ESCAPE:
			state = "explore"
			_leave_workshop()
			pip.can_move = true
			trolley.follow_enabled = true
			trolley.clear_cargo()
			for kind in inventory:
				for count in range(int(inventory[kind])):
					trolley.add_cargo(str(kind))
	get_viewport().set_input_as_handled()

# The house and garage paths are genuinely shared rights of way.
func _near_path(p: Vector2,a: Vector2,b: Vector2) -> bool:
	var edge = b-a
	return p.distance_to(a+edge*clampf((p-a).dot(edge)/edge.length_squared(),0.0,1.0)) <= 2.2

func _allowed(p: Vector3) -> bool:
	var expansion = maxi(0,campaign.land-3)
	var contraction = maxi(0,3-campaign.land)
	var east = minf(115,32.0 + 14.0*expansion)
	var north = maxf(-115,-38.0 - 11.0*expansion)
	var west = maxf(-115,-32.0 - 9.0*expansion + 3.0*contraction)
	var south = minf(115,24.0 + 9.0*expansion - 5.0*contraction)
	if p.x >= west and p.x <= east and p.z >= north and p.z <= south:
		return true
	var flat = Vector2(p.x,p.z)
	return _near_path(flat,Vector2(0,-37),Vector2(-29,-99)) or _near_path(flat,Vector2(31,-15),Vector2(42,-15)) or _near_path(flat,Vector2(42,-15),Vector2(34,-50)) or _near_path(flat,Vector2(34,-50),Vector2(31,-99))

func _physics_process(_dt: float) -> void:
	if state != "explore":
		return
	var p = pip.position
	if p.y < -4:
		pip.position = HOME
		pip.velocity = Vector3.ZERO
		last_legal_position = HOME
	elif _allowed(p):
		last_legal_position = p
	else:
		pip.position = Vector3(last_legal_position.x,p.y,last_legal_position.z)
		if message_time < 1:
			_say("Border patrol: stay on a neutral trail or win territory to pass.")

func _guide(pos: Vector3) -> String:
	goal_marker.position = pos + Vector3.UP * 2.65
	var delta = pos - pip.position
	var local_direction = delta.rotated(Vector3.UP,-pip.yaw)
	var angle = atan2(local_direction.x,-local_direction.z)
	var heading = "ahead"
	if absf(angle) > 2.35:
		heading = "behind"
	elif angle > 0.42:
		heading = "right"
	elif angle < -0.42:
		heading = "left"
	return "%.1fm • %s" % [delta.length(),heading]

func _process(dt: float) -> void:
	if state == "intro":
		return
	message_time = maxf(0,message_time-dt)
	dialogue.text = message if message_time>0 else ""
	gate_sign.text = "LOCKED • 4 PLOTS REQUIRED" if not campaign.region_open(4) else "EAST TRAIL OPEN • SCORPION"
	hud.text = "CLOVER COLONY   •   %d / 9 plots   •   %d victories   •   %d experience" % [campaign.land,campaign.wins,campaign.xp]
	goal_marker.visible = state == "explore"
	if state == "race":
		objective.text = race.status_text()
		prompt.text = ""
		controls.text = "W accelerate   •   A/D steer   •   S brake   •   Gold nectar boosts / pink gum slows"
		return
	controls.text = "WASD move   •   Mouse look   •   Shift run   •   Space jump   •   E interact   •   Esc release mouse"
	if state == "build":
		var turn := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		trolley.rotate_y(turn*dt*2.1)
		controls.text = "Hold A or D to rotate the cart"
		objective.text = "FIRST EVENT / Assemble your cart"
		prompt.text = "1–3 swap available parts   /   Enter assemble   /   Esc return"
		var stats = Build.stats(design)
		build_details.text = "CLOVER WORKBENCH\n\n1   Frame     %s\n2   Wheels   %s\n3   Drive      %s\n\nSpeed        %.1f\nAcceleration  %.1f\nHandling     %.1f\nWeight       %.2f\n\nEnter to assemble" % [design.chassis,design.wheels,design.propulsion,stats.speed,stats.acceleration,stats.handling,stats.weight]
		return
	var entry = _nearest()
	prompt.text = "E   %s" % entry.get("name","") if not entry.is_empty() else ""
	if not mission_started:
		objective.text = "Meet Juniper  •  " + _guide(JUNIPER)
	elif not built:
		var target = BENCH
		var best = INF
		for item in pickups:
			if campaign.region_open(int(item.get_meta("land_required"))):
				var d = pip.position.distance_to(item.position)
				if d < best:
					best = d
					target = item.position
		if _has_build():
			objective.text = "Return to the workshop  •  " + _guide(BENCH)
		else:
			objective.text = "Find a frame, wheels and drive  •  %d parts  •  " % inventory.size() + _guide(target)
	else:
		objective.text = "Enter the race gate  •  " + _guide(GRID)
