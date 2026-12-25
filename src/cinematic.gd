extends Node3D
## A 144-second in-engine storyboard. Camera moves and staged ants act
## between twelve narrative beats. Skip leaves the player at the settlement.
const AntModel = preload("res://src/ant_model.gd")
const SHOT_LENGTH: float = 12.0
const SHOTS = [
	["A CENTURY OF WAR", "For a hundred years, five colonies have fought for the ground beneath this garden. Every border is written in the memories of the dead.", Vector3(-4,3,7), Vector3(0,1,-7)],
	["THE LEAFCUTTERS", "Our tiny workers bring leaves to the fungus garden. Without a safe trail, the young go hungry.", Vector3(-7,2,-3), Vector3(2,1,-6)],
	["A BRIDGE SHARED", "For a time, our workers and the black carpenters built a crossing together. The promise was simple: anyone who mends it may cross.", Vector3(6,2,-4), Vector3(-4,1,-10)],
	["THE BROKEN PROMISE", "A flood swept through the canyon. Onyx saved his own workers and claimed the surviving route. Those who opposed him were driven from their homes.", Vector3(11,3,-6), Vector3(2,1,-12)],
	["OLD DEBTS", "Ember's mound ants fought Mint over the gravel paths. Vale sold secrets to both sides. Prisoners were forced to carry supplies. No colony was safe.", Vector3(-12,3,-15), Vector3(-3,1,-15)],
	["THE ACORN FERRY", "Moss rescued Ember from the water. Juniper repaired the raft with thread. One act of mercy changed an alliance.", Vector3(3,2,-22), Vector3(-7,1,-19)],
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
	for i in range(9):
		var ant = AntModel.new()
		ant.role = "onyx" if i < 4 else ("ember" if i < 8 else "elder")
		stage.add_child(ant)
		var s = 0.9 if i < 4 else 0.68
		ant.scale = Vector3.ONE*s
		actors.append(ant)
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
	var conflict = index >= 7 and index <= 10
	for i in range(actors.size()):
		var actor = actors[i]
		actor.visible = conflict
		var side = -1.0 if i < 4 else 1.0
		var row = i%4
		var convergence = 1.3 + (1.0-p)*2.0
		if index == 8:
			convergence = 0.8 + 0.36*absf(sin(p*10))
		if index >= 9:
			convergence = 2.1 + p*1.8
		actor.position = Vector3(side*(convergence+row*0.83),0,-15.5-row*0.76)
		actor.rotation.y = -side*PI/2
		actor.set_locomotion(2.5 if index <= 8 else 0.15, true)
		if i == 8:
			actor.visible = index >= 9 and index <= 10
			actor.position = Vector3(0,0,-16.7+2.4*p)
			actor.rotation.y = PI
		elif index == 8 and i in [2,6] and p > 0.45:
			actor.rotation.z = side*0.9
		else:
			actor.rotation.z = 0
