extends RefCounted
## Building rules and computed statistics. See docs/VEHICLES.md.
const Build = preload("res://src/build_design.gd")
const Assembly = preload("res://src/vehicles/assembly.gd")
const Catalogue = preload("res://src/vehicles/catalogue/catalogue.gd")

func run(t, _tree) -> void:
	_catalogue(t)
	_yard_finds(t)
	_yard_driving(t, _tree)
	_editing(t)
	_problems(t)
	_trade_offs(t)
	_random_builds(t)

func _catalogue(t) -> void:
	var wrong: Array = []
	for id in Catalogue.all():
		var spec := Catalogue.part(id)
		if spec.name == "" or spec.note == "" or spec.mass <= 0.0 or spec.strength <= 0.0:
			wrong.append(id)
		for type in spec.fits:
			if not Catalogue.MOUNT_TYPES.has(type) or Catalogue.use(id, type).role == "":
				wrong.append(id)
		# Every find must be good for something in a legal vehicle.
		if not _usable(id):
			wrong.append(id + " unusable")
	t.check(wrong.is_empty(), "every find is described and usable in a legal build %s" % [wrong])
	for rule in Catalogue.REACTIONS:
		t.check(Catalogue.has(rule.a) and Catalogue.has(rule.b), "reaction %s names real finds" % rule.id)

func _usable(id: String) -> bool:
	if Catalogue.part(id).kind == "base":
		return Assembly.is_legal(_rolling(id))
	for base in Catalogue.ids("base"):
		for start in [_rolling(base), Assembly.attach(_rolling(base), "pencil", "mast")]:
			for mount in Assembly.places_for(start, id):
				if Assembly.is_legal(Assembly.attach(start, id, mount)):
					return true
			# Wheels may need an empty axle.
			for key in Assembly.keys(start):
				var fewer := Assembly.detach(start, key)
				for mount in Assembly.places_for(fewer, id):
					if Assembly.is_legal(Assembly.attach(fewer, id, mount)):
						return true
	return false

func _rolling(base: String) -> Dictionary:
	var design := Assembly.empty(base)
	for mount in ["axle_fl", "axle_fr", "axle_rl", "axle_rr"]:
		design = Assembly.attach(design, "button", mount)
	return Assembly.attach(design, "band_drive", "deck_rear")

func _editing(t) -> void:
	var start := Build.starter()
	var before := JSON.stringify(start)
	t.check(Assembly.is_legal(start), "the first spoon cart is legal %s" % [Assembly.problems(start)])
	t.check("cocktail_stick/top" in Assembly.mounts(start).map(func(m): return m.id), "a mast adds a mount")
	t.check(not Assembly.can_attach(start, "wrap_sail", "seat"), "a sail does not fit the seat")
	t.check(not Assembly.can_attach(start, "button", "axle_rl"), "a full mount takes nothing more")
	var bare := Assembly.detach(start, "cocktail_stick")
	t.check(bare.parts.size() == start.parts.size() - 2, "taking the mast takes the sail with it")
	var fewer := Assembly.detach(Assembly.attach(start, "honey", "button#3/coat"), "button")
	t.check(Assembly.layout(fewer).size() == fewer.parts.size() and fewer.parts[-1].mount == "button#2/coat", "repeats keep what is on them after a removal")
	t.check(JSON.stringify(start) == before, "editing never changes the design passed in")
	var saved = JSON.parse_string(JSON.stringify(start))
	t.check(is_equal_approx(Assembly.stats(saved).speed, Assembly.stats(start).speed), "a design survives being saved")
	var coated := Assembly.stats(Assembly.attach(start, "honey", "button/coat"))
	t.check(coated.traction > Assembly.stats(start).traction and coated.speed < Assembly.stats(start).speed, "honey on a wheel grips and slows")
	t.check(Assembly.reactions(Assembly.attach(start, "pen_spring", "tail")).any(func(r): return r.id == "catapult_seat"), "band and spring react")

func _problems(t) -> void:
	t.check(Assembly.problems({}).size() == 1, "nothing at all needs a base")
	t.check(Assembly.problems(Assembly.empty()).size() == 2, "a bare spoon needs wheels and a drive")
	var two := Assembly.detach(Build.starter(), "button#3")
	t.check(not Assembly.is_legal(two), "two wheels are not enough")
	var lopsided := Assembly.empty("twig_frame")
	for mount in ["axle_fl", "axle_ml", "axle_rl"]:
		lopsided = Assembly.attach(lopsided, "button", mount)
	t.check(not Assembly.is_legal(Assembly.attach(lopsided, "band_drive", "tail")), "wheels down one side fall over")
	for slot in Build.SLOTS:
		for kind in Build.STOCK[slot]:
			var old := Build.defaults()
			old[slot] = kind
			t.check(Assembly.is_legal(Build.modern(old)), "old %s design still races" % kind)
	var bag := {"spoon": 1, "button": 3, "cocktail_stick": 1, "wrap_sail": 1, "band_drive": 1}
	t.check(Build.validate(Build.starter(), bag), "the spoon cart can be built from its own parts")
	bag.button = 2
	t.check(Build.missing(Build.starter(), bag) == {"button": 1}, "missing parts are counted")

func _trade_offs(t) -> void:
	var plain := _rolling("twig_frame")
	var s := Build.stats(plain)
	var tall := Assembly.attach(Assembly.attach(plain, "toy_brick", "seat"), "coin", "deck_front")
	t.check(Build.stats(tall).balance.y > s.balance.y, "sitting higher raises the balance")
	var lean := Build.stats(Assembly.attach(plain, "coin", "side_l"))
	t.check(lean.balance.x < -0.05 and lean.pull < -0.02, "weight on the left pulls left")
	t.check(lean.durability > s.durability, "a penny on the side is armour")
	var tied := plain.duplicate(true)
	tied.lashing = "rubber_band"
	var soft := Build.stats(tied)
	t.check(soft.spring > s.spring and soft.handling < s.handling and soft.durability < s.durability, "rubber lashing is smoother, vaguer and weaker")
	var pushed := Build.stats(Assembly.attach(Assembly.detach(plain, "band_drive"), "band_drive", "tail"))
	var pulled := Build.stats(Assembly.attach(Assembly.detach(plain, "band_drive"), "band_drive", "deck_front"))
	t.check(pushed.loose > pulled.loose, "a drive at the back loosens the tail")
	var sail := Build.stats(Build.starter())
	t.check(sail.wind_speed > sail.speed + 0.5, "a sail is faster down wind")
	t.check(Assembly.Balance.thrust(sail, 6.0, Vector2(-8, 0), true) < Assembly.Balance.thrust(sail, 6.0, Vector2(-8, 0), false), "a raised sail is a brake into the wind")

func _random_builds(t) -> void:
	var bag := {"twig_frame": 1, "wrap_sail": 1, "button": 4}
	var suggestion := Assembly.random(7, 9, bag)
	t.check(Build.validate(suggestion, bag), "Juniper can tie a cart using only the finds in the bag and free thread")
	t.check(Assembly.random(7, 0, bag).is_empty(), "no suggestion without an available lashing")
	var bad: Array = []
	var kinds := {}
	for i in range(300):
		var design := Assembly.random(i)
		if design.is_empty():
			bad.append("none for %d" % i)
			continue
		kinds[JSON.stringify(Assembly.bill(design))] = true
		var s := Build.stats(design)
		for key in ["speed", "acceleration", "handling", "weight", "durability", "traction", "stability", "drag", "roll", "tip"]:
			if not is_finite(s[key]) or s[key] <= 0.0:
				bad.append("%d %s %s" % [i, key, s[key]])
		if s.speed > 14.0 or s.wind_speed > 16.0 or s.wind_speed < 2.5:
			bad.append("%d speed %.1f / %.1f" % [i, s.speed, s.wind_speed])
	t.check(bad.is_empty(), "300 random builds have sane statistics %s" % [bad.slice(0, 6)])
	t.check(kinds.size() > 280, "random builds really differ (%d)" % kinds.size())

func _yard_finds(t) -> void:
	const Places = preload("res://src/mission/places.gd")
	const Campaign = preload("res://src/progress.gd")
	const Quest = preload("res://src/mission/quest.gd")
	const Body = preload("res://src/vehicles/cart_body.gd")
	var ids := Places.PARTS.map(func(p): return p.id)
	var expected := Catalogue.all().keys() + Catalogue.LASHINGS.keys().filter(func(id): return not Catalogue.LASHINGS[id].get("reward", false))
	expected.append_array(preload("res://src/vehicles/catalogue/boats.gd").NEW)
	expected.erase("thread") # Juniper supplies this one.
	t.check(ids.size() == expected.size() and expected.all(func(id): return ids.count(id) == 1), "every scavenged catalogue item has exactly one load")
	var design := _rolling("twig_frame")
	for pair in [["cork_guard", "nose"], ["reed_brake", "tail"], ["zip_ratchet", "deck_front"]]:
		design = Assembly.attach(design, pair[0], pair[1])
	t.check(Assembly.is_legal(design), "all three fittings can race on the same cart")
	var q := Quest.new()
	q.design = design.duplicate(true)
	q.inventory = Assembly.bill(design)
	q.toggle_boat("cork_guard")
	t.check(q.boat_status("cork_guard")=="On Cart" and q.boat.is_empty(),"single bumper locked on cart")
	q.design = Assembly.detach(q.design,Assembly.keys(q.design)[q.design.parts.map(func(p): return p.id).find("cork_guard")])
	q.toggle_boat("cork_guard")
	t.check(q.boat.get("bow")=="cork_guard" and q.left("cork_guard")==0 and not Build.validate(design,q.cart_stock()),"removal releases bumper and boat reserves it")
	q.inventory.cork_guard = 2
	t.check(q.left("cork_guard")==1 and Build.validate(design,q.cart_stock()),"second bumper can be fitted independently")
	q.free()
	var stats := Assembly.stats(design)
	t.check(is_equal_approx(stats.cushion, 0.35) and is_equal_approx(stats.bristles, 0.38), "bumper and brake are live")
	t.check(is_equal_approx(stats.clutch, 0.70), "band drive engages the ratchet bonus")
	var sprung := Assembly.attach(design, "pen_spring", "seat")
	t.check(Assembly.is_legal(sprung) and is_equal_approx(Assembly.stats(sprung).cushion, 0.55), "spring and cork absorb a second stage of a nose hit")
	var body := Body.new()
	body.setup(design)
	body.hurt(4.0, Vector3.FORWARD)
	t.check(is_equal_approx(body.damage, 2.6), "cork absorbs a frontal hit")
	body.hurt(4.0, Vector3.RIGHT)
	t.check(is_equal_approx(body.damage, 6.6), "side hits bypass the cork")
	# Disable only the mechanism on an otherwise identical cart to isolate its effect.
	for test in [["bristles", 0.0, 1.0, 0.0], ["clutch", 860.0, 0.0, 1.0]]:
		var speeds := []
		for enabled in [false, true]:
			var racer := Body.new()
			racer.distance = test[1]
			racer.setup(design)
			if not enabled:
				racer.stats[test[0]] = 0.0
			racer.speed = 12.0
			racer.step(1.0 / 60.0, 0.0, test[2], test[3])
			speeds.append(racer.speed)
		t.check(speeds[1] < speeds[0] if test[0] == "bristles" else speeds[1] > speeds[0], "%s changes actual race speed" % test[0])
	const PATH := "user://test_yard_finds.json"
	for tie in ["gum", "twist_tie", "spider_silk"]:
		design.lashing = tie
		var owned := Assembly.bill(design)
		owned[tie] = 1
		var campaign := Campaign.new()
		campaign.mission = {"started": true, "built": true, "inventory": owned, "design": design, "cargo": ["zip_ratchet"]}
		var restored := Campaign.new()
		t.check(campaign.save_campaign(PATH) and restored.load_campaign(PATH), "campaign stores the %s build" % tie)
		var data := Quest.modernise(restored.mission)
		t.check(data.design == design and data.cargo == ["zip_ratchet"] and Build.validate(data.design, data.inventory), "fittings, cargo and %s survive a save round trip" % tie)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

func _yard_driving(t, tree) -> void:
	const Cart = preload("res://src/cart.gd")
	var design := _rolling("twig_frame")
	for pair in [["cork_guard", "nose"], ["reed_brake", "tail"], ["zip_ratchet", "deck_front"]]:
		design = Assembly.attach(design, pair[0], pair[1])
	var cart := Cart.new()
	cart.driving = true
	cart.design = design
	tree.root.add_child(cart)
	var size := Cart.Kit.bounds(cart.visual()).size
	t.check(size.z >= 3.0 and size.z <= 6.0 and size.x >= 2.0 and size.x <= 3.0, "fully fitted twig cart stays in scale %s" % size)
	cart._pitch = 0.16
	cart.drive(0.05, Vector2.UP)
	t.check(cart._speed > 14.0 * 0.05, "ratchet picks up faster on a yard climb")
	cart._speed = 10.0
	cart.drive(0.05, Vector2.DOWN)
	t.check(cart._speed < 10.0 - 28.0 * 0.05, "bristles stop the yard cart sooner")
	cart.free()
