extends Control
## Shown when the colony has lost its last plot. The one way on is the menu.
const Look = preload("res://src/ui/look.gd")
const Title = preload("res://src/ui/title.gd")
signal leave

var button: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.01, 0.88)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_CENTER)
	column.grow_horizontal = GROW_DIRECTION_BOTH
	column.grow_vertical = GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 22)
	add_child(column)
	var heading := Look.label(column, Look.serif(), 72, Look.CREAM, true)
	heading.text = "Game Over"
	var line := Look.label(column, Look.sans(), 24, Look.CREAM, true)
	line.text = "The colony has no ground left to stand on."
	for label in [heading, line]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button = Title.button(column, "Main menu", func(): leave.emit())
	button.grab_focus()
