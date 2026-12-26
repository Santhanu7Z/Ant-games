extends RefCounted
## Building rules and computed statistics. See docs/VEHICLES.md.
const Build = preload("res://src/build_design.gd")
const Assembly = preload("res://src/vehicles/assembly.gd")
const Catalogue = preload("res://src/vehicles/catalogue/catalogue.gd")

func run(t, _tree) -> void:
	_catalogue(t)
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
