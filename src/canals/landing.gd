extends Control
## Separate illustrated river map. The boat stays low in frame to expose the next turn.
const Current = preload("res://src/canals/current.gd")
const Look = preload("res://src/ui/look.gd")
const INK := Color("17302c")
const PAPER := Color("fff1c9")
const GOLD := Color("ffcd64")
const FOAM := Color("cbf6df")
const ROUTE := [Vector2(0,0),Vector2(175,0),Vector2(194,14),Vector2(182,31),Vector2(24,49),Vector2(7,73),Vector2(29,95),Vector2(169,100),Vector2(201,121),Vector2(185,149),Vector2(5,173)]
var title_font := Look.serif()
var body_font := Look.sans(true)
var run: Current
var page := "dock"
var boat := 2
var stage := 0
var factor := 0.84
var rival := "ember"
var lesson := false
var water_time := 0.0

func setup(index: int, hull: int, difficulty: float, first: bool, guest: String) -> void:
	stage = index
	boat = hull
	factor = difficulty
	lesson = first
	rival = guest
	run = Current.new(stage, boat, factor, lesson)

func key(code: int) -> String:
	if code == KEY_ESCAPE:
		if page == "race":
			page = "pause"
		else:
			return "leave"
	elif page == "dock" and code in [KEY_LEFT,KEY_A,KEY_D,KEY_RIGHT]:
		boat = posmod(boat + (-1 if code in [KEY_LEFT,KEY_A] else 1), 3)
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
		water_time += dt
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

func dot(p: Vector2, r: float, c: Color) -> void:
	draw_circle(p,r,c,true,-1,true)

func pos(d: float, lane := 0.0) -> Vector2:
	return Vector2(555 + 13*(Current.bend(d)-Current.bend(run.distance)+lane), 503-(d-run.distance)*13)

func _draw() -> void:
	if run == null:
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("799543"))
	var z := minf(size.x/1280,size.y/720)
	draw_set_transform((size-Vector2(1280,720)*z)*0.5,0,Vector2.ONE*z)
	_fields()
	_channel()
	_obstacles()
	if not lesson and absf(run.rival-run.distance) < 43:
		_hull(pos(run.rival, -3.3+sin(run.clock)*1.7),1,true)
	_hull(pos(run.distance,run.lane),boat,false)
	_chart()
	if page != "race":
		_panel()
	else:
		draw_rect(Rect2(0,662,1280,58),INK)
		label_at(Vector2(45,699),"A / D   Steer       W / A button   Paddle       S / B   Brake       Esc / Start   Pause")
		label_at(Vector2(965,699),"%4.1f cm/s     %d:%02d" % [run.speed,int(run.clock/60),int(run.clock)%60],21,GOLD)
		if run.ttl > 0 or run.waiting:
			draw_rect(Rect2(25,540,320,50),INK)
			label_at(Vector2(45,572),"Gate shut   ·   Steer wide" if run.waiting else run.notice,20,GOLD)

func _fields() -> void:
	for i in range(-2,12):
		var y := i*78.0 + fposmod(run.distance*13,78)
		draw_line(Vector2(-30,y),Vector2(1310,y),Color("92ac50"),58)
		for j in 24:
			var p := Vector2(j*56+sin(j*13)*8,y+cos(j)*9)
			for k in [-1,1]:
				draw_line(p,p+Vector2(k*10,-19+sin(j)*5),Color("4d743c"),4,true)
			draw_line(p,p+Vector2(1,-25),Color("daD86a"),3,true)

func _channel() -> void:
	for band in [[18.0,"55743d"],[15.6,"996536"],[14.6,"dbac61"],[12.0,"96cfad"],[11.5,"56afa1"],[8.4,"369698"],[4.6,"277f8b"]]:
		var poly := PackedVector2Array()
		for side in [-1,1]:
			for i in 57:
				var d := run.distance + (i-19 if side == -1 else 37-i)*1.2
				poly.append(pos(d,side*(band[0]+0.24*sin(d*0.6))))
		draw_colored_polygon(poly,Color(band[1]))
	for i in 64:
		var x := sin(i*49.5)*10.7
		var d := run.distance+fposmod(i*27.3-run.distance-water_time*Current.flow(1200,x),57)-15
		var p := pos(d,x)
		draw_line(p,p+Vector2(-2,9+6*cos(i)),Color("c8fff579"),2,true)
	for i in range(-3,9):
		var d := floorf(run.distance/6)*6+i*6
		for side in [-1,1]:
			var p := pos(d,side*(12.7+sin(d)))
			if d < 840:
				dot(p+Vector2(0,6),32,Color("336f5b"))
				dot(p,31,Color("89b84f"))
				for k in 7:
					draw_line(p,p+Vector2.RIGHT.rotated(k*0.9)*29,Color("609444"),2)
				if int(d/6)%3 == side:
					for k in 6:
						dot(p+Vector2.RIGHT.rotated(k*PI/3)*9,8,Color("ffc2bc"))
					dot(p,6,GOLD)
			else:
				for k in range(-3,4):
					draw_line(p,p+Vector2(k*7,-35+14*cos(k+d)),Color("bccc55") if k%2 else Color("345e38"),5,true)
	if run.distance < 22:
		for i in 6:
			var p := pos(0,-12)+Vector2(-180,i*14-33)
			draw_rect(Rect2(p,Vector2(147,13)),Color("a86e43"))
			draw_line(p,p+Vector2(147,0),GOLD,1)

func _obstacles() -> void:
	for split in Current.FORKS:
		if absf(split-run.distance) > 48:
			continue
		var p := pos(split)
		draw_colored_polygon([p+Vector2(0,-76),p+Vector2(23,0),p+Vector2(0,74),p-Vector2(23,0)],Color("799543"))
		for i in 5:
			draw_line(p+Vector2(0,i*14-13),p+Vector2(i*8-16,i*14-49),Color("d0d45c"),5)
		label_at(p+Vector2(Current.fork_side(split)*68-16,10),"^^",26,GOLD)
	for g in Current.GATES:
		if absf(g-run.distance)>44:
			continue
		var p := pos(g)
		for side in [-1,1]:
			var post := p+Vector2(side*109,0)
			var tip := p+Vector2(side*108*run.gap(g),0)
			draw_line(post,tip,Color("643b29"),20)
			draw_line(post,tip,GOLD,4)
			dot(post,12,INK)
		dot(p+Vector2(0,-18),7,FOAM if run.gap(g)>=0.72 else Color("fc785c"))
	if absf(run.distance-Current.WHEEL)<46:
		var p := pos(Current.WHEEL,10)
		draw_arc(p,79,0,TAU,48,Color("693822"),11,true)
		for i in 8:
			var q := p+Vector2.RIGHT.rotated(i*PI/4+run.clock*TAU/2.4)*79
			draw_line(p,q,Color("924e2c"),9)
			dot(q,10,GOLD if run.wheel_ready() else INK)
		label_at(p-Vector2(125,95),"Catch right on gold",18)
	for lip in Current.DROPS:
		if absf(lip-run.distance)<43:
			for i in range(-12,13):
				dot(pos(lip,i),8+sin(i+run.clock*8)*3,FOAM)
	for e in run.events:
		var ahead: float = e.at-run.distance
		if ahead > 42:
			break
		if ahead < -12:
			continue
		var p := pos(e.at,e.x)
		var radius: float = e.radius*13
		draw_arc(p,radius,0,TAU,36,GOLD if ahead>12 else Color("ff7553"),4,true)
		draw_arc(p,radius+fposmod(run.clock*19,15),0,TAU,36,FOAM,1,true)
		if e.kind=="Silk":
			for i in 3:
				draw_arc(p,radius*(i+1)/3,0,TAU,6,FOAM,2)
		if e.kind=="Fish":
			draw_colored_polygon([p+Vector2(0,-9),p+Vector2(-13,-24),p+Vector2(13,-24)],GOLD)
		if e.kind=="Frog":
			for side in [-1,1]:
				dot(p+Vector2(side*12,-7),7,Color("699334"))
		var col := Color("92c84d") if e.kind=="Frog" else INK
		if e.kind=="Silk" or e.kind=="Strider":
			for i in 6:
				draw_line(p,p+Vector2.RIGHT.rotated(i*PI/3)*radius,FOAM if e.kind=="Silk" else INK,3)
		if e.kind=="Heron":
			draw_line(p+Vector2(175,-100),p,Color("e2e1ca"),21,true)
			draw_line(p,p+Vector2(-29,15),GOLD,8,true)
		if e.kind=="Silk":
			continue
		dot(p,13,col)
		for side in [-1,1]:
			dot(p+Vector2(side*8,5),5,PAPER)
			dot(p+Vector2(side*8,6),3,INK)
		draw_rect(Rect2(p-Vector2(38,65),Vector2(76,25)),INK)
		label_at(p-Vector2(27,47),e.kind,16)
	if run.end-run.distance<42:
		var p := pos(run.end)
		if lesson:
			p.y -= 100
			for i in 12:
				draw_line(p,p+Vector2.RIGHT.rotated(i*PI/6)*90,PAPER,1)
			for i in 4:
				draw_arc(p,18+i*15,0,TAU,12,PAPER,1)
			for s in [-1,1]:
				for i in 2:
					var wing := p+Vector2(s*(24-i*6),i*35-17)
					dot(wing,24-i*7,INK)
					dot(wing,19-i*7,Color("ed8436"))
			draw_line(p-Vector2(0,20),p+Vector2(0,27),INK,8)
		else:
			for i in range(-10,11):
				draw_rect(Rect2(p+Vector2(14*i,0),Vector2(14,14)),INK if i%2 else PAPER)

func _hull(p: Vector2, kind: int, other: bool) -> void:
	dot(p+Vector2(2,8),22,Color("155559"))
	if not other and run.air>0:
		p.y -= 36*sin(PI*run.air/0.9)
	for s in [-1,1]:
		draw_line(p+Vector2(s*16,8),p+Vector2(s*31,40),FOAM,2,true)
	if kind==1:
		draw_colored_polygon([p+Vector2(0,-41),p+Vector2(21,3),p+Vector2(0,34),p-Vector2(21,-3)],Color("c4da56"))
		draw_line(p+Vector2(0,-40),p+Vector2(0,31),INK,2)
	else:
		dot(p,24,Color("793d28") if kind==0 else Color("c94e35"))
		dot(p,20,Color("ce9551") if kind==0 else PAPER)
		if kind==2:
			for i in 18:
				dot(p+Vector2.RIGHT.rotated(i*TAU/18)*23,3,Color("fb8352"))
	for side in [-1,1]:
		draw_line(p,p+Vector2(side*38,10*sin(run.clock*9)),GOLD,5,true)
		draw_line(p,p+Vector2(side*11,-23),INK,2)
	dot(p+Vector2(0,8),10,INK)
	dot(p+Vector2(0,4),10,Color("fb5633") if other else GOLD)
	dot(p-Vector2(0,7),11,Color("83302a") if other else INK)
	for s in [-1,1]:
		dot(p+Vector2(s*6,-12),3,PAPER)

func _chart() -> void:
	draw_rect(Rect2(945,32,301,473),INK)
	label_at(Vector2(974,70),"PADDY CANALS    /    II",17,GOLD)
	label_at(Vector2(973,109),Current.REACHES[Current.stretch(run.distance)],26)
	var start := Vector2(992,156)
	for i in range(1,ROUTE.size()):
		draw_line(start+ROUTE[i-1],start+ROUTE[i],Color("65b6ad"),10,true)
	for d in [run.end,run.distance]:
		var anchors := [0,840,2120,3660,3980,4760,5620,6480]
		var points := [0.0,1.0,4.0,6.0,6.5,7.0,9.0,10.0]
		var j := 0
		while j < 6 and d > anchors[j+1]:
			j += 1
		var t := remap(d,anchors[j],anchors[j+1],points[j],points[j+1])
		var i := mini(9,int(t))
		dot(start+ROUTE[i].lerp(ROUTE[i+1],t-i),8,GOLD if d==run.distance else PAPER)
	label_at(Vector2(975,379),"%d / %d cm" % [run.distance,run.end],23)
	label_at(Vector2(975,416),"Find Vesper" if lesson else "%s    %+.0f cm" % [rival.capitalize(),run.rival-run.distance],19,GOLD)
	label_at(Vector2(975,470),Current.HULLS[boat],18)

func _panel() -> void:
	draw_rect(Rect2(30,35,435,310),INK)
	var title := "Through the roots"
	var body := ["Juniper   ·   Remember our leaf boats?", "Past the fence, the stream never stops.", "Build one and test it in the reeds.", "Fast middle. Quiet banks. Dodge rings."]
	var action := "Enter / A    Build & launch"
	if not lesson:
		title = ["Reed bank","Mill bank","River bank"][stage]
		body = ["Race %d    /    %s" % [stage+1,rival.capitalize()], "Follow gold through the reeds.", "Time green gates or skirt the posts.", "Take the wheel on gold for a lift."]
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
		draw_rect(Rect2(30,547,442,124),INK)
		label_at(Vector2(350,593),"A / D",16)
		label_at(Vector2(54,595),"‹    "+Current.HULLS[boat]+"    ›",29,GOLD)
		label_at(Vector2(54,638),["Tough shell, wide turns","Quick turns, delicate seams","Steady through the bends"][boat],19)
