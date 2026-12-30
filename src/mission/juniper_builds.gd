extends RefCounted
## Juniper as an engineer: the plain cart she would build, and what she says
## about the one Pip has built.
const Build = preload("res://src/build_design.gd")
const Assembly = Build.Assembly
const Finds = preload("res://src/mission/finds.gd")
const WHEELS := ["button", "toy_wheel", "tube_cap", "washer", "coin", "thread_reel", "paperclip"]
const ENGINES := ["band_drive", "windup_motor", "thread_reel", "pen_spring", "seed_propeller"]
const BASES := ["spoon", "twig_frame", "tin_lid", "match_frame", "leaf_hull"]
const CORNERS := ["axle_rl", "axle_rr", "axle_fl", "axle_fr", "axle_nose", "axle_ml", "axle_mr"]

## A legal, sensible cart from these finds, or {} when there is none.
static func lay_out(owned: Dictionary) -> Dictionary:
	for base in _first(BASES, owned, "base"):
		var design := Assembly.empty(base)
		var corners := 0
		for wheel in _first(WHEELS, owned, "rolls"):
			var here := int(owned[wheel])
			for corner in CORNERS:
				# Pairs only, so it runs straight: the nose takes a single wheel.
				if corners >= 4 or here < 1 or (corner == "axle_nose" and corners != 2):
					continue
				if Assembly.can_attach(design, wheel, corner):
					design = Assembly.attach(design, wheel, corner)
					corners += 1
					here -= 1
		var pulled := false
		for engine in _first(ENGINES, owned, "goes"):
			for spot in ["tail", "deck_rear", "deck_front"]:
				if not pulled and int(owned[engine]) > int(Assembly.bill(design).get(engine, 0)) and Assembly.can_attach(design, engine, spot):
					design = Assembly.attach(design, engine, spot)
					pulled = true
		if int(owned.get("wrap_sail", 0)) > 0:
			var poles := ["cocktail_stick", "pencil"].filter(func(id): return int(owned.get(id, 0)) > 0)
			if not poles.is_empty():
				design = Assembly.attach(design, poles[0], "mast")
				design = Assembly.attach(design, "wrap_sail", poles[0] + "/top")
			else:
				design = Assembly.attach(design, "wrap_sail", "mast")
		if Assembly.is_legal(design):
			return design
	return Assembly.random(7, 9, owned)

static func _first(order: Array, owned: Dictionary, group: String) -> Array:
	var out := order.filter(func(id): return int(owned.get(id, 0)) > 0)
	for id in owned:
		if id not in out and group in Finds.groups_of(id):
			out.append(id)
	return out

## One thing she notices, the oddest first. said: ids already used, so that she
## does not repeat herself.
static func remark(design: Dictionary, said: Array = []) -> Dictionary:
	var stats := Assembly.stats(design)
	var bill := Assembly.bill(design)
	var layout := Assembly.layout(design)
	var wheels := {}
	var ground := 0
	var engines := 0
	var sails := 0
	for part in layout:
		match str(part.use.role):
			"wheel", "skid":
				ground += 1
				wheels[part.id] = int(wheels.get(part.id, 0)) + 1
			"drive": engines += 1
			"sail": sails += 1
	var on := func(id: String, mount: String) -> bool: return layout.any(func(p): return p.id == id and p.type == mount)
	var lines := [
		["cork_guard", bill.has("cork_guard"), "A soft nose. Now try to keep it out of trouble."],
		["reed_brake", bill.has("reed_brake"), "Half a broom and twice the nerve. Try braking just before the bend."],
		["zip_ratchet", bill.has("zip_ratchet"), "Hear that click? That's the hill losing an argument."],
		["runners", int(wheels.get("paperclip", 0)) >= 2 and wheels.size() == 1, "This cart hasn't got any wheels, so it'll slide along like a sledge. I've never seen anyone race like that."],
		["many", ground >= 6, "That's %d wheels. They'll grip well in mud, but they'll slow you down on hard ground." % ground],
		["three", ground == 3, "Three wheels. Lean in when you turn, or it'll go over."],
		["sail_only", engines == 0 and sails > 0, "There's no engine, only the sail. If the wind drops, the cart will stop."],
		["two_sails", sails >= 2, "Two sails. You'll be very fast when the wind's behind you, but hold on tight."],
		["two_engines", engines >= 2, "Two engines pulling at once. It'll be fast, but the frame might not hold together."],
		["odd", wheels.size() >= 3, "The wheels are all different sizes, so it won't drive as smoothly."],
		["penny_nose", on.call("coin", "nose"), "That penny on the front will protect you if you crash into someone."],
		["penny_wheels", int(wheels.get("coin", 0)) >= 2, "Pennies for wheels. Please don't brake on the moss."],
		["lance", on.call("pencil", "nose"), "That pencil sticks out of the front. If you hit another cart with it, you'll damage it."],
		["burr_nose", on.call("burr", "nose") or on.call("burr", "side"), "That burr will catch on any cart that touches you."],
		["honey", bill.has("honey"), "The honey will help the wheels grip, but it'll slow you down a little."],
		["brick_seat", on.call("toy_brick", "seat"), "You'll be sitting very high up. The cart could tip over in the corners."],
		["bands", design.get("lashing", "") == "rubber_band", "The rubber bands make it bouncy, so it'll be softer over the bumps."],
		["pull", absf(float(stats.get("pull", 0.0))) > 0.1, "It pulls to the %s. I could put something heavy on the other side." % ("right" if float(stats.get("pull", 0.0)) > 0.0 else "left")],
		["tippy", float(stats.get("tip", 1.0)) < 0.55, "It's top heavy. Slow down before the bends, please."],
		["heavy", float(stats.get("weight", 1.0)) > 1.7, "It's very heavy, so it'll take a while to reach full speed."],
		["light", float(stats.get("weight", 1.0)) < 0.7, "It's very light, so it'll be quick, but other carts can push you around."],
		["plain", true, "It's a good, simple cart. I think it'll do well."],
	]
	var fallback := {}
	for line in lines:
		if line[1]:
			if line[0] not in said:
				return {"id": line[0], "say": line[2]}
			fallback = {"id": line[0], "say": line[2]}
	return fallback

## What she says, and what she writes in the journal, when two finds turn out
## to do something together. [spoken, written]
const PAIRS := {
	"spring_back": ["The cork squashes first, then the spring takes the rest.", "Juniper: A cork and a spring. A second chance for your nose."],
	"click_pull": ["The ratchet saves each twist on the climb.", "Juniper: Even when you slip uphill, that band won't unwind backwards."],
	"gale_rig": ["The feather holds the sail steady, so they both pull harder now.", "Juniper: The feather goes well with the plastic wrap. The wrap stops flapping about and they both pull harder."],
	"catapult_seat": ["The rubber band winds up the spring as well, so you'll shoot off the starting line.", "Juniper: The rubber band winds the spring up as well. It gives a much stronger start."],
	"lance": ["With that penny behind it, the pencil will hit much harder.", "Juniper: A pencil on the front with a penny behind it will move another cart. I've told Pip to be careful with it."],
	"sticky_burr": ["The honey stops the burr's hooks from slipping. That's a clever idea.", "Juniper: Honey stops the burr's hooks pulling out. It grips a lot better, but it's hard to clean."],
	"flywheel": ["It takes longer to wind up, but it keeps going for longer too.", "Juniper: A penny next to the wind-up motor keeps it turning after the spring's run down. It takes longer to get going."],
}

static func pair_words(reaction: Dictionary) -> Array:
	return PAIRS.get(reaction.id, ["Those two work together. I didn't know that.", "Juniper: %s. %s" % [reaction.title, reaction.note]])

## After a push along the bench.
static func push_words(design: Dictionary) -> String:
	var s := Assembly.stats(design)
	if float(s.tip) < 0.55:
		return "It wants to go over. Put something heavy down low, or make it wider."
	if absf(float(s.pull)) > 0.1:
		return "It goes to the %s. Something heavy on the other side would fix that." % ("right" if float(s.pull) > 0.0 else "left")
	if float(s.nose_down) > 0.1:
		return "Its nose is right down. It'll dig in if the ground's soft."
	if float(s.nose_down) < -0.1:
		return "There's not much weight on the front. It might not turn when you ask it to."
	if s.drives.is_empty():
		return "It rolls well. We can't test the sail until there's some wind."
	if float(s.acceleration) > 6.5:
		return "It starts off really fast!"
	if float(s.weight) > 1.6:
		return "It's heavy and hard to push, but it rolls."
	return "It rolls straight. It's ready to race."

## The same cart with the next base, set of wheels or drive that is in hand.
static func swap(design: Dictionary, owned: Dictionary, group: String) -> Dictionary:
	if design.get("parts", []).is_empty():
		return lay_out(owned)
	var have := owned.keys().filter(func(id): return int(owned[id]) > 0 and group in Finds.groups_of(id))
	if group == "base":
		var next: String = have[(have.find(design.base) + 1) % have.size()]
		var moved: Dictionary = load("res://src/mission/quest.gd").with_base(design, next)
		return moved if Assembly.is_legal(moved) else {}
	var roles := ["wheel", "skid"] if group == "rolls" else ["drive"]
	var here := Assembly.layout(design).filter(func(p): return p.use.role in roles)
	if here.is_empty():
		return {}
	var start := have.find(here[0].id)
	for step in range(1, have.size()):
		var id: String = have[(start + step) % have.size()]
		if int(owned[id]) < here.size():
			continue
		var out := design.duplicate(true)
		for i in range(out.parts.size()):
			if here.any(func(p): return p.key == Assembly.keys(design)[i]):
				out.parts[i].id = id
		if Assembly.is_legal(out):
			return out
	return {}
