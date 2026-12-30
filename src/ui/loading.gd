extends CanvasLayer
## The screen between the menu and the game. It stands over the game while the world is built in
## steps (src/breath.gd) and while everything is drawn once unseen (src/rehearsal.gd), so
## neither the start of the film nor the first race stops for it.
const Breath = preload("res://src/breath.gd")
const Look = preload("res://src/ui/look.gd")
const Yarn = preload("res://src/ui/yarn.gd")
const Backdrop = preload("res://src/ui/backdrop.gd")
const Settings = preload("res://src/ui/settings.gd")
const Driver = preload("res://src/driver.gd")
const Report = preload("res://src/report.gd")
const Audio = preload("res://src/audio/audio.gd")
## Heavy files, read on another thread while the bar already moves.
const AHEAD := ["environment/foliage", "environment/great_tree", "environment/settlement", "environment/commons", "environment/meadow", "environment/rocks",
	"characters/pip", "characters/juniper", "characters/moss", "characters/elder", "characters/mint", "characters/ember", "characters/vale", "characters/onyx"]
const FILES := 0.12          # share of the bar for them
const LONG := 262.0
static var careful := false
var _line: Label
var _yarn: Yarn
var _shown := 0.0
var _held: Array[Resource] = []

static func enter(tree: SceneTree, scene: String) -> void:
	var screen := new()
	tree.root.add_child(screen)
	screen.go(scene)

func _ready() -> void:
	name = "Loading"
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var all := Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(all)
	all.add_child(Backdrop.new())
	var corner := Control.new()
	corner.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	all.add_child(corner)
	_line = Look.label(corner, Look.serif(), 34, Look.CREAM, true)
	_line.text = "Getting the garden ready"
	_line.position = Vector2(84, -158)
	var frame := Look.picture(corner, "bar_frame", 300)
	frame.position = Vector2(80, -96)
	_yarn = Yarn.make(frame, "stamina", 37.0)
	_yarn.position = Vector2(25, 3)
	_yarn.size.x = 0.0

func _process(delta: float) -> void:
	_shown = lerpf(_shown, Breath.share, minf(1.0, delta * 5.0))
	_yarn.size.x = LONG * clampf(_shown, 0.0, 1.0)

## Closed by the player, who may not want to wait: not a start that failed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Report.note(Report.DONE + " was not reached: closed by the player")

func go(scene: String) -> void:
	var tree := get_tree()
	Breath.start()
	var settings := Settings.new()
	settings.load_settings()
	if settings.values.quality == 2 and Settings.shared() and Report.last_high():
		settings.values.quality = Settings.AUTO
		settings.save_settings()
	Report.start()
	Report.note("picture " + Settings.quality_name(settings.values.quality))
	# Shared graphics, or a start that failed: prepare only the first picture, step by step,
	# which asks for much less at once.
	careful = Settings.resolved(Settings.AUTO) != 2 or Report.failed()
	if "--rehearse" in OS.get_cmdline_user_args():
		careful = false
	if careful:
		Report.note(Report.CAREFUL)
		_line.text = "Getting the garden ready. This takes a minute or two."
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	tree.paused = true
	for i in 4:
		await tree.process_frame
	Report.note("files")
	var paths := [scene] + AHEAD.map(func(id): return "res://assets/models/%s.glb" % id)
	for i in paths.size():
		if careful:
			_held.append(load(paths[i]))
			await tree.process_frame
		else:
			ResourceLoader.load_threaded_request(paths[i])
			while ResourceLoader.load_threaded_get_status(paths[i]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await tree.process_frame
			_held.append(ResourceLoader.load_threaded_get(paths[i]))
		Breath.reach(FILES * (i + 1) / paths.size())
	Report.note("garden")
	# Nothing of the half-built world is drawn, but the screen is: with every picture what was built
	# goes to the card, instead of all of it with the first view of the garden.
	tree.root.disable_3d = true
	tree.change_scene_to_packed(_held[0])
	while tree.current_scene == null or not tree.current_scene.get("prepared"):
		await tree.process_frame
	Breath.on = false
	tree.paused = false
	Report.note("first picture")
	tree.current_scene.open()
	_held.clear()
	var fade := create_tween()
	fade.tween_property(get_child(0), "modulate:a", 0.0, 0.45)
	await fade.finished
	Report.note(Report.DONE)
	Driver.worked()
	queue_free()
