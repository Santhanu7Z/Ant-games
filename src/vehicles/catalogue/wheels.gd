extends RefCounted
## Finds whose first use is touching the ground. Lengths in centimetres.
## "as" says what a part does on each type of mount; the parts of the entry
## outside "as" are always true. grip: hold on packed earth. bite: how much of
## it survives on mud, dust and moss (0..1). roll: resistance per unit of load.
const PARTS := {
	"button": {"name": "Shirt button", "set": 1, "place": "patio", "mass": 0.045, "strength": 30.0,
		"note": "Runs true and rolls easily.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.51, "width": 0.20, "grip": 1.00, "bite": 0.50, "roll": 0.42, "drag": 0.0006},
			"side": {"role": "shield", "armour": 8.0, "drag": 0.0006}}},
	"tube_cap": {"name": "Toothpaste cap", "set": 1, "place": "patio", "mass": 0.075, "strength": 40.0,
		"note": "Ribbed all round and as wide as it is tall. Digs in anywhere, and drags a little everywhere.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.63, "width": 0.84, "grip": 1.10, "bite": 0.95, "roll": 0.64, "drag": 0.0012},
			"nose": {"role": "bumper", "armour": 12.0, "spring": 0.04, "drag": 0.0022}}},
	"toy_wheel": {"name": "Toy car wheel", "set": 1, "place": "toys", "mass": 0.090, "strength": 46.0,
		"note": "Small, fat and rubbery. Sticks to hard ground and sits low. Tie one on the front as a bumper.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.42, "width": 0.38, "grip": 1.16, "bite": 0.62, "roll": 0.55, "drag": 0.0006},
			"nose": {"role": "bumper", "armour": 12.0, "spring": 0.12, "drag": 0.0018}, "side": {"role": "bumper", "armour": 9.0, "spring": 0.05, "drag": 0.0010}}},
	"bottle_cap": {"name": "Bottle cap", "set": 1, "place": "picnic", "mass": 0.150, "strength": 60.0,
		"note": "Twice as tall as Pip. One of them behind rolls over anything. On the nose it hides the whole cart, and right way up you can sit in it.",
		"as": {
			"axle": {"role": "wheel", "radius": 1.50, "width": 0.60, "grip": 1.12, "bite": 0.92, "roll": 0.40, "drag": 0.0022},
			"seat": {"role": "platform", "drag": 0.0030, "seat": true, "armour": 14.0, "com": Vector3(0, 0.30, 0), "mounts": {"seat": ["seat", Vector3(0, 0.30, 0)]}},
			"nose": {"role": "shield", "armour": 40.0, "drag": 0.0052}, "side": {"role": "shield", "armour": 26.0, "drag": 0.0022}, "tail": {"role": "shield", "armour": 20.0, "drag": 0.0010}}},
	"coin": {"name": "Lost penny", "set": 1, "place": "patio", "mass": 0.240, "strength": 95.0,
		"note": "Fast and slippery as a wheel, stubborn as a shield, and dead weight anywhere else, which is sometimes what you want.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.95, "width": 0.15, "grip": 0.86, "bite": 0.20, "roll": 0.18, "drag": 0.0008},
			"nose": {"role": "shield", "armour": 48.0, "drag": 0.0036}, "side": {"role": "shield", "armour": 34.0, "drag": 0.0016},
			"deck": {"role": "ballast", "drag": 0.0}, "tail": {"role": "shield", "armour": 26.0, "drag": 0.0010}}},
	"washer": {"name": "Rusty washer", "set": 2, "place": "shed", "mass": 0.170, "strength": 60.0,
		"note": "Heavy, tough and quick. Skates on anything loose.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.80, "width": 0.16, "grip": 0.91, "bite": 0.28, "roll": 0.24, "drag": 0.0006},
			"deck": {"role": "ballast", "drag": 0.0}, "side": {"role": "shield", "armour": 20.0, "drag": 0.0010}}},
	"paperclip": {"name": "Paperclip", "set": 1, "place": "patio", "mass": 0.035, "strength": 34.0,
		"note": "Bent double it is a runner that slides over mud and moss. Pulled straight it holds a wheel out to the side.",
		"as": {
			"axle": {"role": "skid", "radius": 0.43, "width": 0.10, "grip": 0.74, "bite": 0.92, "roll": 0.92, "drag": 0.0002},
			"side": {"role": "outrigger", "drag": 0.0008, "level": true, "com": Vector3(0.45, -0.15, 0), "mounts": {"axle": ["axle", Vector3(1.10, 0.0, 0.0)]}}}},
}
