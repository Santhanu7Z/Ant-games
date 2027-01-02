extends RefCounted
const C = preload("res://src/canals/current.gd")

func build(i: int) -> Dictionary:
	return {"hull":C.Boats.HULLS[i]}

func run(t, _tree) -> void:
	t.check(C.flow(0,0)>C.flow(0,10) and C.flow(0,10)>0, "stream runs even at the edge")
	var times := []
	for boat in 3:
		for stage in 3:
			var r := C.new(stage,build(boat),1.0)
			t.check(r.end==6480,"full distance for bank %d" % stage)
			var close := 0
			var frames := 0
			for frame in 30000:
				frames += 1
				if minf(absf(r.rival-r.distance),absf(r.second-r.distance))<30.:
					close += 1
				var x := 0.0
				for e in r.events:
					if e.at > r.distance+16:
						break
					if e.at >= r.distance and absf(e.x)<4:
						x = -signf(e.x+0.01)*3.8
				for fork in C.FORKS:
					if fork >= r.distance and fork-r.distance<17:
						x = C.fork_side(fork)*4.5
				var dx := C.bend(r.distance+3)-C.bend(r.distance)
				var steer := clampf((x-r.lane+dx)*5/float(r.stats.turn),-1,1)
				r.step(1.0/60,steer,true,false)
				if r.result != 0:
					break
			t.check(close>frames*.75,"nearest rival within 30 cm for %.1f%%" % (100.*close/frames))
			t.check(r.result == 1, "%s stage %d hard %.1fs %d hits" % [C.Boats.HULLS[boat],stage,r.clock,r.strikes])
			if stage == 2:
				times.append(snappedf(r.clock,.1))
				t.check(r.clock>320 and r.clock<390,"full course close to six minutes")
	t.check(times[0]!=times[1] and times[1]!=times[2] and times[0]!=times[2],"three distinct full course times %s" % [times])
	var carved := C.new(1,{"hull":"rush_mat","stern":"seed_skeg","bow":"rush_float","drive":"zip_ratchet"},.84)
	var bare := C.new(1,build(2),.84)
	for frame in 15:
		for r in [carved,bare]:
			r.step(1./60.,1,true,false)
	t.check(carved.vx>bare.vx and carved.stats.stability>bare.stats.stability and carved.stats.stroke>bare.stats.stroke,"skeg bites earlier, float settles roll and ratchet powers strokes")
	carved.lane = 9.
	carved.step(1./60.,0,false,true)
	carved.step(1./60.,-1,true,false)
	t.check(carved.surge>1. and not carved.eddy_ready,"bank brake and carve out slingshot")
	var foil := C.new(2,{"hull":"iris_fold","stern":"quill_foil"},1.)
	foil.rival = 9.
	foil.lane = foil.rival_lane(0)
	foil.step(1./60.,0,true,false)
	t.check(foil.wake and foil.kick>0,"timed stroke in a rival wake")
	foil.launch(.8)
	t.check(foil.air>.8 and foil.stats.jet>bare.stats.jet,"foils extend air time and jet power")
	for frame in 55:
		foil.step(1./60.,0,true,false)
	t.check(foil.splash>0 and foil.chain==1 and foil.kick>0,"square landing retains momentum")
	var taps := C.new(0,build(2),.84,true)
	var replay := C.new(0,build(2),.84,true)
	var coast := C.new(0,build(2),.84,true)
	for frame in 210:
		for r in [taps,replay,coast]:
			r.step(1./60.,1.,frame%43==0 if r!=coast else true,false)
	t.check(taps.distance>coast.distance and taps.distance==replay.distance and taps.lane==replay.lane,"on-beat taps beat held paddle and replay exactly")
	t.check(absf(taps.lane)<=10.5 and taps.speed>0,"holding into bank keeps boat moving downstream")
	var game := C.new(2,build(2),0.84)
	game.distance = 2310
	game.cut[2310] = 1.5
	game.step(0.01,0,true,false)
	t.check(game.waiting,"rope closes the sluice")
	for i in 360:
		game.step(1.0/60,0,true,false)
		if game.surge>0:
			break
	t.check(game.surge>0,"opens into a surge")
	game.distance = C.WHEEL-0.01
	game.lane = 7
	game.clock = 0
	game.step(0.05,0,true,false)
	t.check(game.air>0 and game.surge>=8,"wheel lift")
	game.distance = C.DROPS[0]-0.01
	game.step(0.05,0,true,false)
	t.check(game.air==0.8,"terrace launches boat")
	var straight := C.new(2,build(2),0.84)
	for i in 27000:
		straight.step(1.0/60,0,true,false)
		if straight.result != 0:
			break
	t.check(straight.result == -1 and straight.strikes>0,"paddling straight cannot win the river on Medium")
	for side in [-1,1]:
		var split := C.new(0,build(1),0.84)
		split.distance = C.FORKS[0]-0.01
		split.lane = 5.0*side
		split.step(0.05,0,true,false)
		t.check(split.surge>0 if side==1 else split.stun>0,"reed channel choice %d" % side)
	var chase := C.new(2,build(0),0.84)
	chase.distance = 2300
	chase.rival = 2309.9
	chase.step(0.05,0,true,false)
	t.check(chase.cut.has(2310) and chase.gap(2310)==0,"leading rival drops the gate")
	chase.distance = 2309.99
	chase.lane = 10
	chase.step(0.05,0,true,false)
	t.check(not chase.waiting and chase.distance>2310,"slow bank bypasses a cut gate")
	var web := C.new(0,build(2),0.84,true)
	for i in 12000:
		web.step(1.0/60,0,true,false)
	t.check(web.distance==C.WEB and web.result==1 and web.rival<0,"test launch has no racing opponent")
	var map = load("res://src/canals/landing.tscn").instantiate()
	_tree.root.add_child(map)
	map.setup(2,build(0),0.84,false,"ember")
	var river = map.river
	t.check(_tree.root.disable_3d and river.cam.get_world_3d()!=_tree.root.world_3d and river.boats.size()==3,"separate 3D canal world with two rivals")
	map.key(KEY_RIGHT)
	map.tick(.02,0,false,false)
	t.check(map.boat == build(0) and river.frames[0].get_child_count()==1,"dock preserves bench assembly")
	map.key(KEY_ENTER)
	for d in [960,2310,C.WHEEL,4970,5805,6480]:
		map.run.distance = d-5
		river.sync(map.run,map.page,.016)
		t.check(river.chunks.size()==5 and river.props.has(d),"3D landmark streamed at %d cm" % d)
		if d==4970:
			t.check(river.props[d].get_child(0) is CPUParticles3D,"coincident fish cannot erase the terrace waterfall")
		if d==2310:
			t.check(is_equal_approx(river.props[d].get_child(0).position.y,.56+map.run.gap(d)*4),"sluice leaf follows the live opening")
	t.check(river.at(4980).y<river.at(4969).y,"drop lowers the downstream water surface")
	t.check(river.bed(2400,11.25)<0 and river.bed(2400,-19)>1,"both banks rise from a submerged edge")
	map.queue_free()
	await _tree.process_frame
	t.check(not _tree.root.disable_3d,"yard rendering restored after canal unload")
