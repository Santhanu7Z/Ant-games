extends RefCounted
## What Pip's side knows about the finds: names in running speech, what
## Juniper says about each, and how the bench groups them. The rules are the
## vehicle catalogue's; anything it adds later works here without an entry.
const Catalogue = preload("res://src/vehicles/catalogue/catalogue.gd")
const Build = preload("res://src/build_design.gd")

## id: [one, several, Juniper's note]
const Boats = preload("res://src/vehicles/catalogue/boats.gd")
const WORDS := {
	"willow_shell": ["willow bark canoe", "willow bark canoes", Boats.EFFECT["willow_shell"]],
	"iris_fold": ["folded iris blade", "folded iris blades", Boats.EFFECT["iris_fold"]],
	"rush_mat": ["rush raft", "rush rafts", Boats.EFFECT["rush_mat"]],
	"seed_skeg": ["wing seed skeg", "wing seed skegs", Boats.EFFECT["seed_skeg"]],
	"rush_float": ["rush float", "rush floats", Boats.EFFECT["rush_float"]],
	"quill_foil": ["quill foil", "quill foils", Boats.EFFECT["quill_foil"]],
	"cork_guard": ["cork bar", "cork bars", "Tie it across the nose. Something has to give, and I'd rather it wasn't you."],
	"reed_brake": ["bristle brake", "bristle brakes", "Brake later with a broom on the tail. Sweep the corners."],
	"zip_ratchet": ["zip-tie ratchet", "zip-tie ratchets", "A little tooth on the deck that won't give back an inch uphill."],
	"twist_tie": ["twist tie", "twist ties", "Stiff garden wire. You'll feel every pebble."],
	"spider_silk": ["silk coil", "silk coils", "Strong as wire. Light as a secret."],
	"gum": ["wad of gum", "wads of gum", "Heavy, but it holds tight. Ask my shoes."],
	"spoon": ["plastic spoon", "plastic spoons", "You sit in the bowl. The handle bends a lot, so I wouldn't hit anything head on."],
	"twig_frame": ["twig frame", "twig frames", "I know how to build with this. It's heavy, but it won't let us down."],
	"tin_lid": ["tin lid", "tin lids", "There's room for everything on it. You'll feel the weight when you set off."],
	"leaf_hull": ["rolled leaf", "rolled leaves", "Hardly weighs anything. It'll tear if someone hits you."],
	"match_frame": ["matchstick", "matchsticks", "Stiff, so it's good at speed. Keep the red end off the ground."],
	"button": ["button", "buttons", "They roll easily. You could tie one on the side as well, for a bit of cover."],
	"bottle_cap": ["bottle cap", "bottle caps", "The edge digs in, so they're good in mud. One on the front would take a knock."],
	"tube_cap": ["tube cap", "tube caps", "They came off toothpaste. The ridges dig in, so they're good in mud."],
	"toy_wheel": ["toy wheel", "toy wheels", "Real rubber. They grip on hard ground and they keep you low."],
	"coin": ["penny", "pennies", "It's fast as a wheel but it slides. It's heavy, so think about where you put it."],
	"washer": ["washer", "washers", "Quick and hard to break. They slide on anything loose."],
	"paperclip": ["paperclip", "paperclips", "Bend it and it's a runner. Straighten it out and it'll hold a wheel out to the side."],
	"band_drive": ["rubber band winder", "rubber band winders", "You'll get away quickly. After that it's run out of twist."],
	"windup_motor": ["wind-up motor", "wind-up motors", "It takes a while to get going, but it doesn't stop. It's the heaviest thing here."],
	"wrap_sail": ["sheet of plastic wrap", "sheets of plastic wrap", "It'll pull if the wind's behind you. It needs something tall to hang from."],
	"thread_reel": ["reel of thread", "reels of thread", "Pulls evenly all the way. I suppose it'd roll, if you put it on an axle."],
	"seed_propeller": ["winged seed", "winged seeds", "It pushes on the air, so mud won't slow it. It's slow to start."],
	"pen_spring": ["spring", "springs", "One big push at the start. Or put it under your seat, if the bumps are hurting you."],
	"pencil": ["pencil stub", "pencil stubs", "It'll do for a mast. I've seen Ember's lot use one pointing forwards."],
	"cocktail_stick": ["cocktail stick", "cocktail sticks", "Thin and straight. It'd do for a mast, and it hardly weighs anything."],
	"toy_brick": ["toy brick", "toy bricks", "You can sit up on it, or build on top of it. It's a lot to hit on the front."],
	"feather": ["feather", "feathers", "On the back it stops the tail swinging about. It'll catch some wind if it's up high."],
	"honey": ["dab of honey", "dabs of honey", "Put it on a wheel and it'll grip. It'll slow you down as well."],
	"burr": ["burr", "burrs", "It hooks onto things. On a wheel that's grip. On the front it's going to annoy somebody."],
	"thread": ["thread", "thread", "I've got plenty of thread. It holds everything where you put it."],
	"rubber_band": ["rubber band", "rubber bands", "Everything gets a bit bouncy. It's easier on the bumps."],
}
## Tabs at the bench: what a find can do. A find can be under several.
const GROUPS := [
	{"id": "all", "name": "All"}, {"id": "base", "name": "Bases"}, {"id": "rolls", "name": "Rolls"}, {"id": "goes", "name": "Pulls"},
	{"id": "holds", "name": "Holds"}, {"id": "extra", "name": "Extras"}, {"id": "ties", "name": "Ties"},
]
const ROLE_GROUP := {"wheel": "rolls", "skid": "rolls", "drive": "goes", "sail": "goes", "mast": "holds", "platform": "holds", "outrigger": "holds", "suspension": "holds"}

static func known(id: String) -> bool:
	return id in Boats.NEW or Catalogue.has(id) or Catalogue.LASHINGS.has(id)

static func is_lashing(id: String) -> bool:
	return Catalogue.LASHINGS.has(id)

static func say(id: String, several: bool = false) -> String:
	if WORDS.has(id):
		return WORDS[id][1 if several else 0]
	return Catalogue.title(id).to_lower()

## A whole load as it lies in the yard: "buttons" when there are several.
static func load_name(id: String) -> String:
	return say(id, int(load("res://src/mission/places.gd").part(id).get("count", 1)) > 1)

static func title(id: String) -> String:
	var words := say(id)
	return words.left(1).to_upper() + words.substr(1)

static func note(id: String) -> String:
	if WORDS.has(id):
		return WORDS[id][2]
	return str((Catalogue.LASHINGS[id] if is_lashing(id) else Catalogue.part(id)).get("note", ""))

static func groups_of(id: String) -> Array:
	if id in Boats.NEW:
		return ["boat"]
	if is_lashing(id):
		return ["ties"]
	var spec := Catalogue.part(id)
	if spec.get("kind", "") == "base":
		return ["base"]
	var out: Array = []
	for role in spec.get("roles", []):
		var group: String = ROLE_GROUP.get(role, "extra")
		if group not in out:
			out.append(group)
	return out

static func is_base(id: String) -> bool:
	return Catalogue.part(id).get("kind", "") == "base"
