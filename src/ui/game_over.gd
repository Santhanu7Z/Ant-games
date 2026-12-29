extends Control
## Shown when the colony has lost its last plot. The one way on is the menu.
const Look = preload("res://src/ui/look.gd")
const Title = preload("res://src/ui/title.gd")
const Backdrop = preload("res://src/ui/backdrop.gd")
const PAPER := Vector2(520, 388)
signal leave

var button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var garden := Backdrop.new()
	garden.dusk = 1.0
	add_child(garden)
	var centre := CenterContainer.new()
	add_child(centre)
	centre.anchor_left = 0.03
	centre.anchor_right = 0.51
	centre.anchor_bottom = 1.0
	var paper := Control.new()
	paper.custom_minimum_size = PAPER
	centre.add_child(paper)
	var sheet := Look.picture(paper, "panel_result", PAPER.x)
	sheet.size = PAPER
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	paper.add_child(column)
	Look.put(column, 60, 44, PAPER.x - 120, PAPER.y - 88)
	var heading := Look.label(column, Look.serif(800), 64, Look.INK)
	heading.text = "Game Over"
	var rule := Look.picture(column, "divider", 360.0)
	rule.size_flags_horizontal = SIZE_SHRINK_CENTER
	var line := Look.label(column, Look.sans(), 23, Look.INK)
	line.text = "The colony has no ground left to stand on."
	# Nine plots, every one withered.
	var plots := HBoxContainer.new()
	plots.alignment = BoxContainer.ALIGNMENT_CENTER
	plots.add_theme_constant_override("separation", 6)
	column.add_child(plots)
	for i in 9:
		var clover := Look.picture(plots, "plot", 38.0)
		clover.modulate = Color(0.62, 0.45, 0.30, 0.55)
	for label in [heading, line]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	column.add_child(gap)
	button = Title.button(column, "Main menu", func(): leave.emit(), 60.0, 400.0)
	button.size_flags_horizontal = SIZE_SHRINK_CENTER
	button.grab_focus()

func _exit_tree() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
