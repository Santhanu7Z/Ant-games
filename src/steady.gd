extends Node
## Keeps the picture moving when the quality setting is Auto or Low. It watches how long the graphics
## card takes over a frame and draws at fewer pixels while that is too long, sharpening the
## result, then goes back up as soon as there is room. Medium and High are left alone:
## there the player has chosen a look, and gets exactly that, except on shared graphics,
## where a picture that takes too long can close the game. Low is chosen for speed.
const Settings = preload("res://src/ui/settings.gd")
const Report = preload("res://src/report.gd")
const WANTED := 14.5        # milliseconds of drawing a frame, a little inside 60 a second
const START := 1.0          # Auto begins at the screen's own size and earns the finer picture of High
const LEAST := 0.6          # of the screen's own height
const STEP := 0.05
const LOOK := 0.75          # seconds watched before each decision
const PATIENCE := 5.0       # seconds of room before the picture is sharpened again
const SMOOTH := 17.5        # milliseconds between pictures on a screen that keeps up with 60
const HASTE := 1.0          # the same, while the picture is still rising after loading
const FIRST := 8            # pictures after loading that the report names one by one
const NOTED := 20.0         # seconds between lines in the report beside the game
const NOTES := 45
const WORTH := 0.35         # share of the rest of the picture's time that its pixels may always take
var settings
var full := 1.0             # what the quality level asks for
var error := 2.0            # pixels a simpler shape may be off, at the screen's own size
var _sum := 0.0
var _frames := 0
var _time := 0.0
var _room := 0.0
var _notes := 0
var _rising := false
var _least := LEAST         # as small as is of any use here, learnt from what each change gained
var _was := Vector2.ZERO    # scale and milliseconds before the last change
var _named := 0
var _since := 0.0           # seconds, on the computer's clock
var _pictures := 0

func _ready() -> void:
	name = "Steady"
	process_mode = Node.PROCESS_MODE_ALWAYS
	full = get_viewport().scaling_3d_scale
	error = get_viewport().mesh_lod_threshold
	if settings.values.quality == Settings.AUTO and full > START:
		set_scale(START)
	# Shared graphics begin with the smallest picture and rise within seconds. Loading a save shows the
	# whole garden at once, and Windows closes a game whose picture takes the card too long.
	_rising = Settings.shared() and full > LEAST
	if _rising:
		set_scale(LEAST)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _process(delta: float) -> void:
	var view := get_viewport()
	_note()
	if _named < FIRST and OS.has_feature("template"):
		_named += 1
		Report.note("picture %d after loading" % _named)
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
	if took <= 0.0:
		took = guess(_time / _frames * 1000.0)
	if _was != Vector2.ZERO:
		_least = lerpf(_least, useful(_was, Vector2(view.scaling_3d_scale, took)), 0.5)
		_was = Vector2.ZERO
	_room = _room + _time if took < WANTED * 0.8 else 0.0
	var next := choose(view.scaling_3d_scale, took, full, _room + (PATIENCE - HASTE if _rising else 0.0), minf(_least, full))
	if next < view.scaling_3d_scale or next >= full:
		_rising = false
	_sum = 0.0
	_frames = 0
	_time = 0.0
	if not is_equal_approx(next, view.scaling_3d_scale):
		_room = 0.0
		_was = Vector2(view.scaling_3d_scale, took)
		set_scale(next)

static func watches(quality: int) -> bool:
	return quality in [Settings.AUTO, 0] or Settings.shared()

func set_scale(value: float) -> void:
	var view := get_viewport()
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if value < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.fsr_sharpness = 0.4
	view.scaling_3d_scale = value
	# The same error in the pixels really drawn: finer shapes than those cannot be seen.
	view.mesh_lod_threshold = error * maxf(1.0, minf(full, 1.0) / value)

## A line now and then on how fast the game runs here, for whoever reads the report.
func _note() -> void:
	# Real time: the engine's own stretches when the game is very slow.
	var now := Time.get_ticks_msec() / 1000.0
	if _pictures == 0:
		_since = now
	_pictures += 1
	if now - _since < NOTED or _notes >= NOTES:
		return
	var view := get_viewport()
	var rid := view.get_viewport_rid()
	Report.note("%s, %.0f pictures a second, card %.1f ms, processor %.1f + %.1f ms, scripts %.1f ms, %d draws, scale %.2f of %dx%d, quality %s" % [
		Report.DONE, (_pictures - 1) / (now - _since), RenderingServer.viewport_get_measured_render_time_gpu(rid), RenderingServer.viewport_get_measured_render_time_cpu(rid),
		RenderingServer.get_frame_setup_time_cpu(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		view.scaling_3d_scale, view.size.x, view.size.y, Settings.quality_name(settings.values.quality)])
	_notes += 1
	_pictures = 0

## The drawing time when the card does not say, from the time between pictures. That is held to the
## screen's own pace, so a smooth game tells nothing about how much room is left.
static func guess(between: float) -> float:
	return WANTED if between <= SMOOTH else between

## Part of a picture's time goes to its shapes and shadows, whatever its size. From two scales and
## their milliseconds: the smallest scale that still buys time worth having. Below it the picture
## only gets blurred for nothing.
static func useful(a: Vector2, b: Vector2) -> float:
	var step := a.x * a.x - b.x * b.x
	if absf(step) < 0.02:
		return LEAST
	var most := minf(a.y / (a.x * a.x), b.y / (b.x * b.x))
	var per := clampf((a.y - b.y) / step, 0.01, most)      # for all the pixels of a whole picture
	var fixed := maxf(0.0, b.y - per * b.x * b.x)
	return clampf(sqrt(fixed * WORTH / per), LEAST, 0.9)

## The scale to draw at next, from the present one and the milliseconds it took.
static func choose(now: float, took: float, most: float, room: float, least: float = LEAST) -> float:
	if took <= 0.0:              # the card does not say
		return now
	var fits := now * sqrt(WANTED / took)      # cost follows the number of pixels
	if now < minf(least, most) - STEP * 0.5:
		return minf(now + STEP, most)
	if took > WANTED * 1.1:
		return clampf(floorf(fits / STEP) * STEP, minf(least, now), now)
	if room >= PATIENCE and now < most:
		# Half of the way, so that it settles instead of swinging.
		return clampf(floorf(lerpf(now, fits * 0.95, 0.5) / STEP + 0.001) * STEP, now, most)
	return now
