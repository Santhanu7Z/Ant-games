extends RefCounted
## Finds whose first use is touching the ground. "as" says what a part does on
## each type of mount; the parts of the entry outside "as" are always true.
## grip: hold on packed earth. bite: how much of it survives on mud, dust and
## moss (0..1). roll: resistance per unit of load.
const PARTS := {
	"button": {"name": "Button", "set": 1, "place": "patio", "mass": 0.045, "strength": 30.0,
		"note": "Runs true and rolls easily.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.34, "width": 0.13, "grip": 1.00, "bite": 0.50, "roll": 0.42, "drag": 0.0006},
			"side": {"role": "shield", "armour": 8.0, "drag": 0.0006}}},
	"bottle_cap": {"name": "Bottle cap", "set": 1, "place": "picnic", "mass": 0.075, "strength": 42.0,
		"note": "On an axle the crimped edge digs in anywhere. On the nose it takes the knock for you.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.36, "width": 0.18, "grip": 1.09, "bite": 0.95, "roll": 0.64, "drag": 0.0008},
			"nose": {"role": "shield", "armour": 26.0, "drag": 0.0022}, "side": {"role": "shield", "armour": 18.0, "drag": 0.0012}, "tail": {"role": "shield", "armour": 14.0, "drag": 0.0006}}},
	"toy_wheel": {"name": "Toy car wheel", "set": 1, "place": "toys", "mass": 0.090, "strength": 46.0,
		"note": "Small, fat and rubbery. Sticks to hard ground and sits low. Tie one on the front as a bumper.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.27, "width": 0.24, "grip": 1.16, "bite": 0.62, "roll": 0.55, "drag": 0.0006},
			"nose": {"role": "bumper", "armour": 12.0, "spring": 0.12, "drag": 0.0018}, "side": {"role": "bumper", "armour": 9.0, "spring": 0.05, "drag": 0.0010}}},
	"coin": {"name": "Lost penny", "set": 1, "place": "patio", "mass": 0.200, "strength": 95.0,
		"note": "Fast and slippery as a wheel, stubborn as a shield, and dead weight anywhere else, which is sometimes what you want.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.42, "width": 0.07, "grip": 0.86, "bite": 0.22, "roll": 0.20, "drag": 0.0005},
			"nose": {"role": "shield", "armour": 48.0, "drag": 0.0030}, "side": {"role": "shield", "armour": 34.0, "drag": 0.0014},
			"deck": {"role": "ballast", "drag": 0.0}, "tail": {"role": "shield", "armour": 26.0, "drag": 0.0010}}},
	"washer": {"name": "Rusty washer", "set": 2, "place": "shed", "mass": 0.125, "strength": 60.0,
		"note": "Heavy, tough and quick. Skates on anything loose.",
		"as": {
			"axle": {"role": "wheel", "radius": 0.35, "width": 0.10, "grip": 0.91, "bite": 0.28, "roll": 0.26, "drag": 0.0004},
			"deck": {"role": "ballast", "drag": 0.0}, "side": {"role": "shield", "armour": 20.0, "drag": 0.0010}}},
	"paperclip": {"name": "Paperclip", "set": 1, "place": "patio", "mass": 0.035, "strength": 34.0,
		"note": "Bent double it is a runner that slides over mud and moss. Pulled straight it holds a wheel out to the side.",
		"as": {
			"axle": {"role": "skid", "radius": 0.24, "width": 0.06, "grip": 0.74, "bite": 0.92, "roll": 0.92, "drag": 0.0002},
			"side": {"role": "outrigger", "drag": 0.0008, "level": true, "com": Vector3(0.30, -0.10, 0), "mounts": {"axle": ["axle", Vector3(0.62, 0.0, 0.0)]}}}},
}
