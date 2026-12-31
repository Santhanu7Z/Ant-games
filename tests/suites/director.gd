extends RefCounted
## Exercise real dialogue branches and camera ownership without drawing frames.
const Build = preload("res://src/build_design.gd")
const Beds = preload("res://src/environment/beds.gd")

func run(t, tree) -> void:
	var w = load("res://world.tscn").instantiate()
	tree.root.add_child(w)
	await tree.process_frame
	var s = w.story
	var c = s.camera
	var before: Array = Beds.openings
	w.pip.position = Vector3(1, 0, -2.8)
	var start: Transform3D = w.pip.camera.global_transform
	var moss: Vector3 = w.encounters.actor("moss").global_position
	w.yard.quality = 0
	s.begin("juniper_meet", "juniper")
	t.check(c.current and c.global_transform.is_equal_approx(start) and c.shot == "apron", "apron inherits the exact follow pose")
	c._process(0.24)
	t.check(not c.global_transform.is_equal_approx(start) and not c.global_transform.is_equal_approx(c._goal) and c.attributes == null, "partial glide with no low-tier lens")
	var lens := Vector3(0, 30, 4)
	var face := Vector3(0, 30, 0)
	var grip := Vector3(0, 29.7, 1)
	t.check(c.staff_blocks(face, lens, grip, grip + Vector3.UP), "staff intersects the speaker's eye line")
	t.check(not c.staff_blocks(face, lens, grip + Vector3.RIGHT, grip + Vector3.RIGHT + Vector3.UP), "staff clears the eye line to the side")
	var wheel := MeshInstance3D.new()
	wheel.mesh = BoxMesh.new()
	w.trolley.add_child(wheel)
	wheel.global_position = face.lerp(lens, 0.5)
	c._parts.append(wheel)
	t.check(c._blocked(face, lens), "non-colliding trolley geometry blocks a portrait")
	wheel.global_position += Vector3.LEFT * 3
	t.check(not c._blocked(face, lens), "clearance follows a moving trolley")
	var old_end: Transform3D = c._end
	var previous: Transform3D = c.global_transform
	wheel.global_position = old_end.origin
	c._rescout()
	t.check(not c._end.is_equal_approx(old_end) and c.global_transform.is_equal_approx(previous), "moving wheel schedules a glide without snapping")
	wheel.queue_free()
	s.dialogue.advance()
	t.check(c.shot == "bench" and w.trolley.visible, "bench insert has a physical trolley")
	s.dialogue.advance()
	t.check(c.shot == "reverse", "Pip reverse")
	w.menus.on_key(KEY_BACKSPACE)
	t.check(s.talking() and not s.dialogue.options.is_empty() and w.hud.dialogue.rows.size() > 0, "skip stops at a live decision")
	c._process(0.6)
	s.dialogue.stop()
	t.check(c.current and not w.trolley.visible and w.encounters.actor("moss").global_position.is_equal_approx(moss), "cancel restores the workshop marks and starts a return")
	c._process(0.5)
	t.check(w.pip.camera.current and w.pip.can_move and Beds.openings == before, "return restores gameplay and foliage")
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	w.add_child(wall)
	wall.position = Vector3(0, 32, 0)
	await tree.physics_frame
	await tree.physics_frame
	var focus := wall.position + Vector3.LEFT * 2
	var safe: Vector3 = c.cleared(focus, wall.position + Vector3.RIGHT)
	t.check(safe.x < -0.5 and safe.x > -2 and c._reach(focus, safe) == 1.0, "camera pulls in ahead of a solid prop")
	t.check(c.cleared(wall.position + Vector3.UP * 2, wall.position + Vector3.DOWN).y > 32.5, "ground plane clearance")
	wall.queue_free()
	w.quest.design = Build.starter()
	w.quest.built = true
	s.begin("confront")
	for i in 12:
		s.skip()
		if not s.talking():
			break
		s.dialogue.choose(0)
		if not s.talking():
			break
	t.check(c.grid_index == 0 and w.gamepad.place() == "talk" and not w.race.is_physics_processing(), "first grid holds countdown and accepts controller skip")
	t.check(w.race.drivers.all(func(cart): return cart.visible and cart.get_meta("faded", 0.0) == 0.0), "chase occlusion does not fade a grid portrait")
	for label in ["grid", "ember", "onyx", "mint", "straight"]:
		t.check(c.shot == label and c.current, "live starting grid " + label)
		c._process(2.0)
	c._process(0.5)
	t.check(w.race.camera.current and w.race.is_physics_processing(), "straight hands off to chase")
	c.grid(w)
	w.menus.on_key(KEY_ENTER)
	t.check(w.race.camera.current and c.grid_index == -1 and w.hud.race.visible, "grid skip returns HUD and chase")
	w.campaign.flags.pigeon_now = true
	w.end_race(2, 45.0)
	t.check(c.shot == "fall", "ambush aftermath opens low")
	for i in 4:
		s.dialogue.advance()
	t.check(c.shot == "oak", "settlement loss reveals the oak")
	s.dialogue.advance()
	t.check(c.shot == "close", "Juniper reacts")
	s.dialogue.stop()
	w.hud.result.hide()
	w.campaign.land = 3
	w.race_day.last_place = 1
	w.campaign.flags.erase("pigeon_now")
	w.trolley.show()
	s.begin("result")
	s.dialogue.advance()
	s.dialogue.advance()
	t.check(s.other == w.encounters.actor("ember") and not w.trolley.visible, "Pip addresses Ember without the returned cart in frame")
	t.check(c.shot == "appeal" and c._faces.size() == 2, "seven workers exchange protects both faces")
	t.check(not w.pip.visual._glow.visible, "Pip frees his staff hand for the appeal")
	s.dialogue.stop()
	t.check(w.trolley.visible and w.pip.visual._glow.visible, "result teardown restores the cart and staff")
	w.hud.result.hide()
	s.begin("act_one")
	t.check(c.shot == "party", "territory three group shot")
	s.skip()
	s.dialogue.choose(0)
	s.dialogue.advance()
	t.check(c.shot == "pond", "boat announcement pans to pond")
	s.dialogue.stop()
	w.hud.dialogue._tween.custom_step(1.0)
	t.check(not w.hud.dialogue.bars.visible and not s.talking(), "no bars stranded")
	w.queue_free()
	await tree.process_frame
