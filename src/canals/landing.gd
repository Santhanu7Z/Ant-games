extends Control
## Overlay and controls for the isolated canal world.
const Current = preload("res://src/canals/current.gd")
const Look = preload("res://src/ui/look.gd")
const INK := Color("17302c")
const PAPER := Color("fff1c9")
const GOLD := Color("ffcd64")
var title_font := Look.serif()
var body_font := Look.sans(true)
var run: Current
var page := "dock"
var boat: Dictionary
var stage := 0
var factor := 0.84
var rival := "ember"
var lesson := false
var yard_view: Viewport
var was_disabled := false
var river := preload("res://src/canals/river.gd").new()

func setup(index: int, plan: Dictionary, difficulty: float, first: bool, guest: String) -> void:
	stage = index
	boat = plan.duplicate()
	factor = difficulty
	lesson = first
	rival = guest
	run = Current.new(stage, boat, factor, lesson)

	var screen := SubViewportContainer.new()
	screen.show_behind_parent = true
	screen.stretch = true
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := SubViewport.new()
	view.own_world_3d = true
	screen.add_child(view)
	yard_view = get_viewport()
	was_disabled = yard_view.disable_3d
	yard_view.disable_3d = true
	view.add_child(river)
	river.build(guest,boat,run)
	river.sync(run,page,0)

func _exit_tree() -> void:
	restore_yard()

func restore_yard() -> void:
	if yard_view:
		yard_view.disable_3d = was_disabled
		yard_view = null

func key(code: int) -> String:
	if code == KEY_ESCAPE:
		if page == "race":
			page = "pause"
		else:
			return "leave"
	elif code in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_KP_ENTER]:
		if page == "web":
			lesson = false
			page = "dock"
			run = Current.new(stage,boat,factor)
			return "rescue"
		if page == "dock":
			run = Current.new(stage,boat,factor,lesson)
			page = "race"
			return "launch"
		if page == "pause":
			page = "race"
	return ""

func tick(dt: float, steer: float, power: bool, brake: bool) -> int:
	if page != "pause":
		river.sync(run,page,dt)
	queue_redraw()
	if page != "race":
		return 0
	run.step(dt,steer,power,brake)
	if lesson and run.result == 1:
		page = "web"
		return 0
	return run.result

func label_at(p: Vector2, s: String, n := 19, c := PAPER) -> void:
	draw_string(title_font if n > 25 else body_font, p, s, HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func card(rect: Rect2) -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("122820ed")
	panel.set_corner_radius_all(14)
	panel.set_border_width_all(2)
	panel.border_color = Color("dcb065cc")
	panel.shadow_color = Color("25150257")
	panel.shadow_size = 5
	draw_style_box(panel,rect)

func _draw() -> void:
	if run == null:
		return
	var z := minf(size.x/1280,size.y/720)
	draw_set_transform((size-Vector2(1280,720)*z)*0.5,0,Vector2.ONE*z)
	if page != "race":
		_panel()
		return
	card(Rect2(26,26,303,100))
	label_at(Vector2(45,65),Current.REACHES[Current.stretch(run.distance)],28)
	label_at(Vector2(45,98),"%d / %d cm   ·   %.1f cm/s" % [run.distance,run.end,run.speed],19,GOLD)
	draw_rect(Rect2(39,116,275*run.distance/run.end,5),GOLD)
	card(Rect2(935,26,318,54))
	var leader := rival if run.rival>=run.second else ("mint" if rival!="mint" else "onyx")
	label_at(Vector2(955,61),"%d:%02d    " % [int(run.clock/60),int(run.clock)%60]+("Find Vesper" if lesson else "%s  %+.0f cm" % [leader.capitalize(),maxf(run.rival,run.second)-run.distance]),21)
	if run.clock<14:
		card(Rect2(305,657,670,45))
		label_at(Vector2(334,687),"Steer   A/D or stick      Paddle   W/A      Brake   S/B      Pause   Esc/Start",19)
	card(Rect2(520,74,240,48))
	var pulse := absf(run.beat-.36)>.255
	draw_rect(Rect2(536,82,208,5),INK)
	draw_rect(Rect2(536,82,208*run.beat/.72,5),GOLD if pulse else PAPER)
	label_at(Vector2(539,109),"Ride wake" if run.wake else ("Stroke!" if pulse else "Hold or tap on gold"),16,GOLD if pulse else PAPER)
	var cue := river.cue
	if run.ttl>0:
		cue = run.notice
	if run.waiting:
		cue = "Gate shut · steer wide"
	if cue != "":
		card(Rect2(484,22,312,45))
		label_at(Vector2(504,52),cue,21,GOLD)

func _panel() -> void:
	card(Rect2(30,35,435,310))
	var title := "Through the roots"
	var body := ["Juniper   ·   Remember our leaf boats?", "Past the fence, the stream never stops.", "Let's test your boat in the reeds.", "Brake wide, then paddle back in fast."]
	var action := "Enter / A    Launch together"
	if not lesson:
		title = ["Reed bank","Mill bank","River bank"][stage]
		body = ["Race %d    /    %s" % [stage+1,rival.capitalize()], "Watch for the fast fork cue.", "Time open gates or skirt the posts.", "Catch the wheel on the right."]
		if stage == 0 and rival == "ember":
			body[2] = "Ember   ·   Our home washed away."
			body[3] = "I won't let them see me fear the water."
		if stage == 2:
			body[3] = "Chain the drops. Watch for the heron."
		action = "Enter / A    Race"
	if page == "web":
		title = "A wing in the web"
		body = ["Pip   ·   A monarch! She's still alive.", "Juniper   ·   I'll steady the reed.", "Slip your fork under the silk.", "Careful of her wings."]
		action = "Enter / A    Cut Vesper free"
	elif page == "pause":
		title = "Race paused"
		body = ["Leave for the Oak to abandon this run."]
		action = "Enter / A    Resume"
	label_at(Vector2(56,85),title,31,GOLD)
	for i in body.size():
		label_at(Vector2(56,127+32*i),body[i],18)
	label_at(Vector2(56,282),action,21,GOLD)
	label_at(Vector2(56,316),"Esc / B    Return to the Oak",16)
	if page=="dock":
		card(Rect2(30,547,442,124))
		label_at(Vector2(54,595),boat.hull.capitalize(),29,GOLD)
		label_at(Vector2(54,638)," • ".join(boat.values().filter(func(id): return id!=boat.hull)).replace("_"," ") if boat.size()>1 else "Standard paddle",16)
