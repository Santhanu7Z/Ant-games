extends Node
## Keeps the picture moving when the quality setting is Auto or Low. It watches how long the graphics
## card takes over a frame and draws at fewer pixels while that is too long, sharpening the
## result, then goes back up as soon as there is room. Medium and High are left alone:
## there the player has chosen a look, and gets exactly that. Low is chosen for speed.
const Settings = preload("res://src/ui/settings.gd")
const WANTED := 14.5        # milliseconds of drawing a frame, a little inside 60 a second
const START := 1.0          # Auto begins at the screen's own size and earns the finer picture of High
const LEAST := 0.6          # of the screen's own height
const STEP := 0.05
const LOOK := 0.75          # seconds watched before each decision
const PATIENCE := 5.0       # seconds of room before the picture is sharpened again
var settings
var full := 1.0             # what the quality level asks for
var _sum := 0.0
var _frames := 0
var _time := 0.0
var _room := 0.0

func _ready() -> void:
	name = "Steady"
	process_mode = Node.PROCESS_MODE_ALWAYS
	full = get_viewport().scaling_3d_scale
	if settings.values.quality == Settings.AUTO and full > START:
		set_scale(START)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _process(delta: float) -> void:
	var view := get_viewport()
	if not watches(settings.values.quality):
		if view.scaling_3d_scale != full:
			set_scale(full)
		return
	_sum += RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid())
	_frames += 1
	_time += delta
	if _time < LOOK or _frames < 6:
		return
	var took := _sum / _frames
	_room = _room + _time if took < WANTED * 0.8 else 0.0
	var next := choose(view.scaling_3d_scale, took, full, _room)
	_sum = 0.0
	_frames = 0
	_time = 0.0
	if not is_equal_approx(next, view.scaling_3d_scale):
		_room = 0.0
		set_scale(next)

static func watches(quality: int) -> bool:
	return quality in [Settings.AUTO, 0]

func set_scale(value: float) -> void:
	var view := get_viewport()
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if value < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.fsr_sharpness = 0.4
	view.scaling_3d_scale = value

## The scale to draw at next, from the present one and the milliseconds it took.
static func choose(now: float, took: float, most: float, room: float) -> float:
	if took <= 0.0:              # the card does not say
		return now
	var fits := now * sqrt(WANTED / took)      # cost follows the number of pixels
	if took > WANTED * 1.1:
		return clampf(floorf(fits / STEP) * STEP, minf(LEAST, most), now)
	if room >= PATIENCE and now < most:
		# Half of the way, so that it settles instead of swinging.
		return clampf(floorf(lerpf(now, fits * 0.95, 0.5) / STEP + 0.001) * STEP, now, most)
	return now
