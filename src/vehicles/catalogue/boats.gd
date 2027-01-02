extends RefCounted
## One item per socket. The last three entries draw on cart stock.
const HULLS := ["willow_shell", "iris_fold", "rush_mat"]
const NEW := ["willow_shell","iris_fold","rush_mat","seed_skeg", "rush_float", "quill_foil"]
const SOCKET := {
	"willow_shell":"hull", "iris_fold":"hull", "rush_mat":"hull",
	"seed_skeg":"stern", "rush_float":"bow", "quill_foil":"stern",
	"cork_guard":"bow", "reed_brake":"stern", "zip_ratchet":"drive"
}
const EFFECT := {
	"willow_shell":"Tough • short recovery",
	"iris_fold":"Quick • delicate folds",
	"rush_mat":"Steady • soft landings",
	"seed_skeg":"Carves • resists crossflow",
	"rush_float":"Less roll • softer landings",
	"quill_foil":"Longer flights • faster jets",
	"cork_guard":"Absorbs impacts",
	"reed_brake":"Tightens braking turns",
	"zip_ratchet":"Stronger timed strokes"
}

static func clean(plan: Variant, owned: Dictionary, cart: Dictionary) -> Dictionary:
	var out := {}
	if plan is Dictionary:
		for key in plan:
			var id = plan[key]
			if id is String and SOCKET.has(id) and SOCKET[id] == key and int(owned.get(id,0)) > cart.get(id,0):
				out[key] = id
	return out

static func stats(plan: Dictionary) -> Dictionary:
	var i := HULLS.find(plan.hull)
	var parts := plan.values()
	var s := {"pull":[8.7,10.1,9.3][i], "turn":[12.,23.,17.][i],
		"stun":[.7,2.1,1.25][i], "stability":[.86,.68,1.][i],
		"grip":[4.,5.,4.6][i], "jet":7., "lift":1., "stroke":2.6, "drag":.24}
	if "seed_skeg" in parts:
		s.turn += 3.
		s.grip += 2.
	if "rush_float" in parts:
		s.stability += .32
		s.pull -= .12
	if "quill_foil" in parts:
		s.jet += 2.
		s.lift += .12
	if "cork_guard" in parts:
		s.stun *= .55
	if "reed_brake" in parts:
		s.drag = .13
		s.grip += 1.
	if "zip_ratchet" in parts:
		s.stroke += 2.
	return s

static func model(plan: Dictionary) -> Node3D:
	var root := Node3D.new()
	var mounts := {"hull":Vector3.ZERO, "bow":Vector3(0,.32,-2.04),
		"drive":Vector3(.71,.21,1.34), "stern":Vector3(0,.27,2.13)}
	for socket in plan:
		var id: String = plan[socket]
		var part := preload("res://src/vehicles/part_kit.gd").part("part_"+id)
		root.add_child(part)
		part.position = mounts[socket]
		if id == "seed_skeg":
			part.position.y = -.68
	return root
