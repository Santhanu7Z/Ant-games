extends Control
## The reckoning after a race: place, clock, ground, and who thinks what now.
const Look = preload("res://src/ui/look.gd")
const Colonies = preload("res://src/mission/colonies.gd")

var paper: TextureRect
var body: Control

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	paper = Look.picture(self, "panel_result")
	paper.position = Vector2(330, 120)
	body = Control.new()
	paper.add_child(body)
	hide()

## before: relations of the leafcutters as they were on the grid.
func open(place: int, seconds: float, best: bool, land: int, change: int, colonies, before: Dictionary, news: String) -> void:
	for child in body.get_children():
		child.queue_free()
	var title := Look.label(body, Look.serif(800), 50, Look.INK)
	title.text = Look.ordinal(place).capitalize() + " place"
	title.position = Vector2(50, 38)
	var time := Look.label(body, Look.sans(), 23, Look.INK_DIM)
	time.text = Look.clock(seconds) + (", your best yet" if best else "")
	time.position = Vector2(53, 98)
	for i in range(9):
		var leaf := Look.picture(body, "plot", 50)
		leaf.position = Vector2(46 + i * 46, 134)
		var held := i < land
		leaf.modulate = Color.WHITE if held else Color(0.3, 0.2, 0.1, 0.2)
		if (change > 0 and i >= land - change and i < land) or (change < 0 and i >= land and i < land - change):
			leaf.pivot_offset = Vector2(25, 25)
			leaf.modulate = Color.WHITE if change < 0 else Color(0.3, 0.2, 0.1, 0.2)
			var tween := leaf.create_tween().set_parallel()
			tween.tween_property(leaf, "modulate", Color.WHITE if change > 0 else Color(0.62, 0.2, 0.1, 0.35), 0.5).set_delay(0.5)
			tween.tween_property(leaf, "scale", Vector2.ONE, 0.5).from(Vector2.ONE * (1.5 if change > 0 else 1.0)).set_delay(0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var ground := Look.label(body, Look.sans(), 20, Look.INK)
	ground.text = "We hold %d of the nine plots.%s" % [land, " Our tree stands on it." if land == 1 else ""]
	ground.position = Vector2(53, 186)
	for i in range(Colonies.RIVALS.size()):
		var id: String = Colonies.RIVALS[i]
		var now: int = colonies.relation("leafcutter", id)
		var x := 50.0 + i * 134.0
		Look.picture(body, "crest_" + id, 50).position = Vector2(x, 224)
		var mood := Look.label(body, Look.sans(true), 18, Look.INK)
		mood.text = Colonies.mood(now)
		mood.position = Vector2(x + 54, 228)
		var shift := now - int(before.get(id, now))
		var moved := Look.label(body, Look.sans(), 17, Look.INK_DIM if shift == 0 else (Look.GOOD if shift > 0 else Look.BAD))
		moved.text = "no change" if shift == 0 else ("warmer" if shift > 0 else "colder")
		moved.position = Vector2(x + 54, 248)
	var elsewhere := Look.label(body, Look.sans(), 20, Look.INK)
	Look.put(elsewhere, 53, 290, 520, 74)
	elsewhere.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elsewhere.text = news
	Look.key_row(body, [["E", "Carry on"]], 446, 364)
	Look.enter(self)

## The end of the cart races, on the same card.
func close_act(land: int) -> void:
	for child in body.get_children():
		child.queue_free()
	var title := Look.label(body, Look.serif(800), 50, Look.INK)
	title.text = "The end of Act I"
	title.position = Vector2(50, 38)
	for i in range(9):
		var leaf := Look.picture(body, "plot", 50)
		leaf.position = Vector2(46 + i * 46, 116)
		leaf.modulate = Color.WHITE if i < land else Color(0.3, 0.2, 0.1, 0.2)
	var words := Look.label(body, Look.sans(), 23, Look.INK)
	Look.put(words, 53, 186, 514, 160)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.text = "Pip has beaten Ember, and the leafcutters hold three plots again. The next races will be in boats, on the pond.\n\nThat part of the story isn't built yet. Until then you can explore the garden, change your cart and race for fun."
	Look.key_row(body, [["E", "Carry on"]], 446, 364)
	Look.enter(self)
