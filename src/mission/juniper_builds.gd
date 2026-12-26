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
		["runners", int(wheels.get("paperclip", 0)) >= 2 and wheels.size() == 1, "So it hasn't got any wheels. I'm not saying it won't work. I'd like to be there when it does."],
		["many", ground >= 6, "That's %d wheels. I counted twice. You'll be fine in the mud, but they all have to turn." % ground],
		["three", ground == 3, "Three wheels. Lean in when you turn, or it'll go over."],
		["sail_only", engines == 0 and sails > 0, "There's no engine. If the wind drops you'll just be sitting there."],
		["two_sails", sails >= 2, "Two sails. Hold on to something when you get out past the grass, it's windy there."],
		["two_engines", engines >= 2, "Two engines pulling at once. I haven't got enough thread to hold that together, so I've used all of it."],
		["odd", wheels.size() >= 3, "None of the wheels match. I had to file the axles down one at a time."],
		["penny_nose", on.call("coin", "nose"), "You've put a penny on the front. Is that for Ember?"],
		["penny_wheels", int(wheels.get("coin", 0)) >= 2, "Pennies for wheels. Please don't brake on the moss."],
		["lance", on.call("pencil", "nose"), "Pip, that's a lance. Thistle's going to ask me about it."],
		["burr_nose", on.call("burr", "nose") or on.call("burr", "side"), "Somebody's going to get stuck to that. Don't let it be you."],
		["honey", bill.has("honey"), "I got honey on the hammer, and the hammer's stuck to the bench. Your wheels should grip, anyway."],
		["brick_seat", on.call("toy_brick", "seat"), "You're very high up. Can you still reach everything?"],
		["bands", design.get("lashing", "") == "rubber_band", "It all moves when I push it. That's the rubber bands. It's supposed to do that."],
		["pull", absf(float(stats.get("pull", 0.0))) > 0.1, "It pulls to the %s. I could put something heavy on the other side." % ("right" if float(stats.get("pull", 0.0)) > 0.0 else "left")],
		["tippy", float(stats.get("tip", 1.0)) < 0.55, "It's top heavy. Slow down before the bends, please."],
		["heavy", float(stats.get("weight", 1.0)) > 1.7, "I couldn't lift the back end. It'll take you a while to get going."],
		["light", float(stats.get("weight", 1.0)) < 0.7, "I can pick it up with one hand. Try not to get hit."],
		["plain", true, "It's a bit stiff on the left, but it rolls. I'll bring the hammer with me."],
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
	"gale_rig": ["Look at that, they're both pulling now.", "Juniper: The feather goes well with the plastic wrap. The wrap stops flapping about and they both pull harder."],
	"catapult_seat": ["That's wound twice. Please hold on to something.", "Juniper: The rubber band winds the spring up as well. It goes off like a grasshopper."],
	"lance": ["With that penny behind it, it's going to hurt.", "Juniper: A pencil on the front with a penny behind it will move another cart. I've told Pip to be careful with it."],
	"sticky_burr": ["Oh, the honey keeps the hooks in. I'd never have tried that.", "Juniper: Honey stops the burr's hooks pulling out. It grips a lot better, and it's horrible to clean."],
	"flywheel": ["It's slower to wind up, but listen, it keeps going.", "Juniper: A penny next to the wind-up motor keeps it turning after the spring's run down. It takes longer to get going."],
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
		return "It rolls. I can't blow on it hard enough to test the sail."
	if float(s.acceleration) > 6.5:
		return "Whoa. All right. It wants to go."
	if float(s.weight) > 1.6:
		return "I had to put my back into that. It rolls, though."
	return "It rolls straight. That's all I wanted to know."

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
