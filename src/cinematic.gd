extends Node3D
## A 144-second in-engine storyboard. Camera moves and staged ants act
## between twelve narrative beats. Skip leaves the player at the settlement.
const AntModel = preload("res://src/ant_model.gd")
const Cart = preload("res://src/cart.gd")
const SHOT_LENGTH: float = 12.0
const SHOTS = [
	["A CENTURY OF WAR", "For a hundred years, five colonies have fought for the ground beneath this garden. Every border is written in the memories of the dead.", Vector3(-4,3,7), Vector3(0,1,-7)],
	["THE LEAFCUTTERS", "Our tiny workers bring leaves to the fungus garden. Without a safe trail, the young go hungry.", Vector3(-7,2,-3), Vector3(2,1,-6)],
	["A BRIDGE SHARED", "For a time, our workers and the black carpenters built a crossing together. The promise was simple: anyone who mends it may cross.", Vector3(-17,4.0,-7), Vector3(-24,0.7,-17)],
	["THE BROKEN PROMISE", "A flood swept through the canyon. Onyx saved his own workers and claimed the surviving route. Those who opposed him were driven from their homes.", Vector3(-18,3.4,-10), Vector3(-25,0.8,-17)],
	["OLD DEBTS", "Ember's mound ants fought Mint over the gravel paths. Vale sold secrets to both sides. Prisoners were forced to carry supplies. No colony was safe.", Vector3(-12,3,-15), Vector3(-3,1,-15)],
	["THE ACORN FERRY", "Moss rescued Ember from the water. Juniper repaired the raft with thread. One act of mercy changed an alliance.", Vector3(-17,3.7,-12), Vector3(-25,0.6,-17)],
	["THE LAST LEAF", "Our fungus garden was failing. Pip took up his forked staff and led a small band toward the picnic clearing.", Vector3(-4,2.5,-3), Vector3(0,1,-7)],
	["THE CRUMB WAR", "A scoop fell from the sky. Five armies converged. Pip fought for the leaves trapped beneath it; Onyx fought to keep the crossing.", Vector3(-8,2,-13), Vector3(0,1,-17)],
	["THE COST", "Shields broke. Workers fell. The survivors dragged the injured away. Yet the armies kept advancing.", Vector3(5,2.0,-13), Vector3(0,1,-16)],
	["THE WHITE PETAL", "Elder Thistle stepped between the columns. Look at your homes, he said. Look at what this war has taken from you.", Vector3(-1,2.4,-11), Vector3(0,1,-16)],
	["THE AGREEMENT", "Let games decide our borders. The victors shall earn land. Captives return home. No nest shall be destroyed. Onyx challenged the smallest worker first.", Vector3(-4,2,-10), Vector3(0,1,-16)],
	["ANT GAMES", "Pip looked at Juniper and Moss. We cannot run as fast as the largest ants. But we can build something that rolls. It is time to gather our supplies.", Vector3(-3,2,-1), Vector3(1,1,-5)]
]
signal completed
var camera: Camera3D
var elapsed: float = 0.0
var running: bool = false
var stage: Node3D
var actors: Array[Node3D] = []
var bridge: Node3D
var boards: Array[Node3D] = []
var raft: Node3D
var scraps: Node3D
var leaf_bundles: Array[Node3D] = []
var title: Label
var caption: Label
var instruction: Label
var layer: CanvasLayer

func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 60
	add_child(camera)
	stage = Node3D.new()
	add_child(stage)
	stage.visible = false
	layer = CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	title = Label.new()
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 35
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 29)
	title.add_theme_color_override("font_color",Color("#ffdd80"))
	title.add_theme_constant_override("outline_size", 7)
	title.add_theme_color_override("font_outline_color", Color("#172018"))
	layer.add_child(title)
	var panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 42
	panel.offset_right = -42
	panel.offset_top = -182
	panel.offset_bottom = -45
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#17251be8")
	style.corner_radius_top_left = 14
	style.corner_radius_top_right = 14
	style.corner_radius_bottom_left = 14
	style.corner_radius_bottom_right = 14
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel",style)
	layer.add_child(panel)
	caption = Label.new()
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size",23)
	panel.add_child(caption)
	instruction = Label.new()
	instruction.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	instruction.offset_top = -34
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	instruction.add_theme_font_size_override("font_size",16)
	layer.add_child(instruction)
	layer.visible = false

func begin() -> void:
	if running:
		return
	elapsed = 0
	running = true
	camera.make_current()
	stage.visible = true
	layer.visible = true
	var roles = ["onyx","onyx","onyx","onyx","ember","ember","ember","ember","elder","pip","juniper","moss","mint","vale"]
	for i in range(roles.size()):
		var ant = AntModel.new()
		ant.role = roles[i]
		stage.add_child(ant)
		ant.scale *= 0.9
		actors.append(ant)
	_create_props()
	_update_shot()

func skip() -> void:
	if not running:
		return
	running = false
	layer.visible = false
	stage.visible = false
	for actor in actors:
		actor.queue_free()
	actors.clear()
	for prop in [bridge,raft,scraps]:
		if is_instance_valid(prop):
			prop.queue_free()
	boards.clear()
	leaf_bundles.clear()
	completed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if running and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER:
			skip()
			get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not running:
		return
	elapsed += dt
	if elapsed >= SHOTS.size()*SHOT_LENGTH:
		skip()
		return
	_update_shot()

func _update_shot() -> void:
	var index = mini(SHOTS.size()-1,int(elapsed/SHOT_LENGTH))
	var p = fposmod(elapsed,SHOT_LENGTH)/SHOT_LENGTH
	var shot = SHOTS[index]
	camera.position = shot[2] + Vector3(sin(p*PI)*2.2,0.45*p,-p*1.25)
	camera.look_at(shot[3] + Vector3(0.4*p,0,0))
	title.text = shot[0]
	caption.text = shot[1]
	instruction.text = "%d:%02d / 2:24   •   Enter or Esc to skip" % [int(elapsed)/60,int(elapsed)%60]
	# Staging takes place in the real yard. Every shot has moving actors.
	bridge.visible = index == 2 or index == 3
	raft.visible = index == 5
	scraps.visible = index == 1 or index == 6 or index == 11
	for i in range(actors.size()):
		actors[i].visible = false
		actors[i].rotation.z = 0
		actors[i].set_locomotion(0.0,true)
	for board_index in range(boards.size()):
		var plank = boards[board_index]
		var drop = maxf(0.0,p-0.34-board_index*0.035)
		plank.position = Vector3(-25+board_index*1.05,0.18,-17)
		plank.rotation.z = 0.0
		if index == 3:
			plank.position.z += drop*4.8
			plank.position.y -= 0.6*drop
			plank.rotation.y = drop*(board_index+1)*0.8
	if index == 0 or index == 7 or index == 8 or index == 9 or index == 10:
		var center = Vector3(0,0,-7 if index == 0 else -16)
		var convergence = 1.35 + (1.0-p)*2.0
		if index == 8:
			convergence = 0.75+0.4*absf(sin(p*10))
		if index >= 9:
			convergence = 2.1+p*1.8
		for i in range(8):
			var side = -1.0 if i < 4 else 1.0
			var row = i%4
			var position = center + Vector3(side*(convergence+row*0.75),0,-row*0.65)
			_place(i,position,-side*PI/2,2.5 if index <= 8 else 0.12)
			if index == 8 and i in [2,6] and p > 0.45:
				actors[i].rotation.z = side*minf(PI/2,(p-0.45)*6)
		if index in [9,10]:
			_place(8,center+Vector3(0,0,-2.5+2.0*p),PI,1.25)
		if index == 10:
			_place(9,center+Vector3(-0.6,0,1.0-p),0.4,0.35)
	elif index == 1 or index == 6 or index == 11:
		scraps.position = Vector3(1.5,0,-6.5 if index != 11 else -5.5)
		for i in range(3):
			_place(9+i,Vector3(-1.5+i*1.4,0,-7+p*2.8 if index != 11 else -5.4),PI,1.7 if index != 11 else 0.0)
		if index == 1:
			leaf_bundles[0].visible = true
			leaf_bundles[0].position = Vector3(-1.1,0.65,-7+p*2.8)-scraps.position
		else:
			leaf_bundles[0].visible = false
	elif index == 2 or index == 3:
		_place(9,Vector3(-19-p*1.8,0,-17),PI/2,1.8)
		_place(10,Vector3(-20,0,-16.0+p*1.5),PI/2,1.4)
		_place(0,Vector3(-25+(p*4 if index == 3 else -p*2),0.34,-17),-PI/2,2.0)
		_place(1,Vector3(-26+(p*4 if index == 3 else 0),0.34,-17.1),-PI/2,2.0)
	elif index == 4:
		_place(4,Vector3(-4,0,-15),PI/2,0.2)
		_place(12,Vector3(-5-p*2,0,-14.5),PI/2,1.1)
		_place(13,Vector3(-2-p*3,0,-16),PI/2,1.5)
		_place(0,Vector3(-3-p*3,0,-16),PI/2,2.1)
	elif index == 5:
		var course = Vector3(-25+5.0*absf(p*2-1),0.1,-17)
		raft.position = course
		raft.rotation.y = sin(p*PI*2)*0.2
		_place(11,course+Vector3(0,0.26,0),PI/2,0.25)
		_place(10,Vector3(-19.4,0,-16.8),PI/2,0.2)
		if p < 0.5:
			_place(4,Vector3(-25,0.08,-17),-PI/2,0.1)
		else:
			_place(4,course+Vector3(0,0.26,-0.55),-PI/2,0.1)

func _place(i: int,pos: Vector3,yaw: float,motion: float) -> void:
	var actor = actors[i]
	actor.visible = true
	actor.position = pos
	actor.rotation.y = yaw
	actor.set_locomotion(motion,true)

func _create_props() -> void:
	bridge = Node3D.new()
	stage.add_child(bridge)
	for i in range(11):
		var mesh = BoxMesh.new()
		mesh.size = Vector3(0.95,0.16,1.35)
		var material = StandardMaterial3D.new()
		material.albedo_color = Color("#956742")
		material.roughness = 1.0
		var plank = MeshInstance3D.new()
		plank.mesh = mesh
		plank.material_override = material
		bridge.add_child(plank)
		boards.append(plank)
	raft = Node3D.new()
	stage.add_child(raft)
	var hull = SphereMesh.new()
	hull.radius = 1.0
	hull.height = 2.0
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("#9d7742")
	mat.roughness = 0.9
	var boat = MeshInstance3D.new()
	boat.mesh = hull
	boat.material_override = mat
	raft.add_child(boat)
	boat.scale = Vector3(1.08,0.23,0.68)
	scraps = Node3D.new()
	stage.add_child(scraps)
	for i in range(4):
		var item = Cart.create_pickup(["Leaf","Twig","Button","Thread"][i])
		scraps.add_child(item)
		item.position = Vector3(i*0.65-1.1,0,0.4)
		if i == 0:
			leaf_bundles.append(item)
