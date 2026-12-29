extends SceneTree
## Plays Act I the way a player does, with keys only: walk to the
## goal the interface names, press E, answer, build, race, lose, rebuild, race again.
## Prints what happens and fails if it stalls. Runs in under a minute:
## godot --headless --fixed-fps 60 --path . --script tests/dev/play_mission.gd -- --ant-game-test [seed=3] [shots]
## `shots` needs a screen (xvfb-run) and saves pictures in build/play/.
const LIMIT := 2700.0   # seconds of play before giving up

var world
var rng := RandomNumberGenerator.new()
var shots := false
var clock := 0.0
var _held: Dictionary = {}
var _said := ""
var _goal := ""
var _from := Vector3.ZERO
var _still := 0.0
var _dodge := 0.0
var _side := 1.0
var _stuck: Dictionary = {}
var _count := 0
var _asked: Dictionary = {}

func _initialize() -> void:
	play.call_deferred()

func note(text: String) -> void:
	print("%5.0f s  %s" % [clock, text])

func hold(key: int, down: bool) -> void:
	if _held.get(key, false) == down:
		return
	_held[key] = down
	var event := InputEventKey.new()
	event.keycode = key as Key
	event.physical_keycode = key as Key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(key: int) -> void:
	hold(key, true)
	await wait(0.05)
	hold(key, false)
	await wait(0.05)

func wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		await physics_frame
		left -= 1.0 / 60.0
		clock += 1.0 / 60.0

func shoot(name: String) -> void:
	if shots:
		RenderingServer.render_loop_enabled = true
		for i in range(10):
			await process_frame
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/play"))
		root.get_texture().get_image().save_png("res://build/play/%02d_%s.png" % [_count, name])
		_count += 1
		RenderingServer.render_loop_enabled = false

func let_go() -> void:
	for key in _held:
		hold(key, false)

func play() -> void:
	rng.seed = 3
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("seed="):
			rng.seed = int(arg.trim_prefix("seed="))
		shots = shots or arg == "shots"
	root.size = Vector2i(1280, 720)
	RenderingServer.render_loop_enabled = not shots
	world = load("res://world.tscn").instantiate()
	root.add_child(world)
	await wait(1.0)
	var ended := false
	while clock < LIMIT and not ended:
		if world.mishaps.down:
			let_go()
			note("Pip is down")
			await wait(3.0)
		elif world.story.talking():
			await talk()
		elif world.hud.result.visible:
			let_go()
			note("Result: %s" % [world.hud.result.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)])
			await shoot("result")
			await tap(KEY_E)
		elif world.state == "build":
			await build()
		elif world.state == "race":
			await race()
		elif world.story.flag("act_one_told") or world.state == "over":
			ended = true
		else:
			await walk()
	let_go()
	note("Stood still at: %s" % [_stuck])
	note("Journal: %s" % [world.campaign.journal if "journal" in world.campaign else ""])
	print("PLAY: " + ("finished in %d s" % clock if ended else "STALLED at '%s', Pip at %s, state %s" % [_goal, world.pip.position, world.state]))
	quit(0 if ended else 1)

func talk() -> void:
	let_go()
	var box = world.hud.dialogue
	if box.rows.is_empty():
		var line: String = box.words.text
		if line != _said:
			_said = line
			note("  %s" % line)
		await tap(KEY_ENTER)
	else:
		var pick := rng.randi_range(0, box.rows.size() - 1)
		note("  > %s" % box.rows[pick].get_node("Text").text)
		await tap(KEY_1 + pick)
	await wait(0.1)

func walk() -> void:
	var goal: Vector3 = world.guide.goal_at
	if world.guide._goal_text != _goal:
		_goal = world.guide._goal_text
		note("GOAL %s (%d paces)" % [_goal, world._flat(world.pip.position, goal)])
		await shoot("goal")
	var here: Dictionary = world.guide.nearest()
	var near: float = world._flat(world.pip.position, goal)
	var wanted: bool = here.get("type", "") == "pickup" and here.node in world.quest.pickups and world.quest.cargo.size() < 6 and world.quest.need_of(str(here.node.get_meta("part"))) != "" and world.quest.started
	var there: bool = near < 2.6 and (here.get("type", "") != "pickup" or world._flat(here.node.position, goal) < 0.1)
	var asked: bool = _asked.has(here.get("prompt", ""))   # not twice in passing
	if not here.is_empty() and (there or (wanted and not asked)):
		_asked[here.prompt] = true
		let_go()
		note(here.prompt)
		var was: String = here.prompt
		await tap(KEY_E)
		await wait(0.3)
		if not world.story.talking() and world.state == "explore" and world.guide.nearest().get("prompt", "") == was:
			_dodge = 0.8
	var to: Vector3 = world.scent.heading(world.pip.position, goal)
	var line: Vector3 = to - world.pip.position
	var yaw := atan2(-line.x, -line.z)
	world.pip.yaw = lerp_angle(world.pip.yaw, yaw, 0.2)   # the mouse
	world.pip.pivot.rotation.y = world.pip.yaw
	hold(KEY_W, true)
	hold(KEY_SHIFT, true)
	hold(KEY_D, _dodge > 0.0 and _side > 0.0)
	hold(KEY_A, _dodge > 0.0 and _side < 0.0)
	await wait(1.0 / 60.0)
	_dodge -= 1.0 / 60.0
	_still += 1.0 / 60.0
	if _still > 1.5:
		_still = 0.0
		if world._flat(world.pip.position, _from) < 1.0 and world.state == "explore" and not world.story.talking():
			var spot := "%d,%d" % [roundi(world.pip.position.x), roundi(world.pip.position.z)]
			_stuck[spot] = _stuck.get(spot, 0) + 1
			_side = -_side
			_dodge = rng.randf_range(0.6, 1.8)
		_from = world.pip.position

func build() -> void:
	let_go()
	await shoot("bench_empty")
	await tap(KEY_H)
	note("Juniper starts: %s" % [world.design.parts.map(func(p): return p.id)])
	await wait(1.0)
	await shoot("bench")
	await tap(KEY_T)
	await wait(4.0)
	note("Juniper: %s" % world.hud.workshop.speech_text.text)
	await tap(KEY_B)
	await wait(0.3)
	note("Built: %s. %s" % [world.built, world.hud.bark_text.text])
	if world.state == "build":
		await tap(KEY_ESCAPE)

func race() -> void:
	let_go()
	note("Race")
	hold(KEY_W, true)
	var seen := 0.0
	var pictured := false
	while world.state == "race" and seen < 300.0:
		var me = world.race.sim.bodies[0]
		var steer: float = preload("res://src/vehicles/rival_driver.gd").hold(me, 0.0)
		hold(KEY_D, steer > 0.25)
		hold(KEY_A, steer < -0.25)
		await wait(1.0 / 60.0)
		seen += 1.0 / 60.0
		if seen > 20.0 and not pictured:
			pictured = true
			await shoot("race")
	let_go()
	note("Race over after %d s" % seen)
