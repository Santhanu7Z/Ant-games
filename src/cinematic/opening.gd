extends RefCounted
## The edit of the opening: every shot in order, and the narration.
##
## Shot keys (times are seconds within the shot):
##   id, len, stage   name, length, staging class
##   cam              [[t, eye, look, fov], ...] followed as one smooth curve
##   grade, grade_to  look at the start and end of the shot (see grade.gd)
##   sun              [azimuth, elevation] in degrees; azimuth is measured from
##                    the lens axis, so 0 is behind the subject and 90 is right
##   on               [x, z]: camera heights count from the ground at this point
##   gobo             [distance, size]: a leaf shadow thrown across the set
##   clear            [[x, z, radius], ...] foliage taken out for this shot
##   dissolve         seconds of cross-dissolve from the previous shot
##   fade_in/fade_out [seconds, colour];  flash [t, strength]
##   dof, depth       blur amount, half-width of the sharp zone
##   handheld, roll   operator sway (degrees-ish), fixed tilt (radians)
##   reveal           bring back the gameplay cast;  handover: end on its camera
const Yard = preload("res://src/cinematic/opening/yard_shots.gd")
const Raids = preload("res://src/cinematic/opening/raid_shots.gd")
const Flood = preload("res://src/cinematic/opening/flood_shots.gd")
const War = preload("res://src/cinematic/opening/war_shots.gd")
const Truce = preload("res://src/cinematic/opening/truce_shots.gd")
const Heroes = preload("res://src/cinematic/opening/hero_shots.gd")

const BLACK := Color(0, 0, 0)
const FIELD := [[0, -19.5, 11.5], [-9, -19, 8.5], [9, -19, 6.5]]
const POND := [[-25, -17, 9.0], [-18, -12, 6.5]]
const PLAZA := [[0, -4, 7.5], [5, -4, 5.0]]

## Cue, window, text. Bella v6, docs/NARRATION.md at audio-composer 2b353f0; voice files are numbered from 1.
const LINES := [
	[6.0, 8.12, "My name is Juniper, and I'm a leafcutter ant. Five ant colonies live in this backyard. Our home is the big tree at the edge."],
	[30.4, 7.56, "A few years ago there was a huge storm. The fire ants live underground, so their nest flooded, and most of them drowned."],
	[42.6, 6.31, "The survivors wanted a home that could never flood again. They chose our tree, and they attacked us to get it."],
	[58.4, 6.86, "The other three colonies were pulled into the fighting too. The war lasted for years, and thousands of ants died."],
	[68.4, 6.31, "Pip is my best friend. His father was the commander of our soldiers, and he led the defense of our tree."],
	[77.2, 6.68, "The fire ants were led by a warrior named Ember. She fought Pip's father in the branches, and she killed him."],
	[89.6, 4.45, "Pip had no family left, so my father took him in, and we grew up together."],
	[95.3, 11.52, "Everyone expected Pip to become a soldier like his father. He refused, because he hates what the war did to us. Most of the colony calls him a coward, but our Queen believes in him."],
	[107.9, 7.43, "When all five colonies were close to being wiped out, an old ant named Thistle convinced the five Queens to sign a truce."],
	[116.4, 7.34, "Under the truce, nobody is allowed to fight over land. Colonies have to win it in a competition called the Ant Games."],
	[124.8, 6.71, "The first event is a cart race, and Pip is going to drive for us. If we lose all our land, we lose our home."],
	[132.4, 6.31, "He'll be racing Onyx from the carpenter ants, Vale from the weaver ants, and Mint from the trap-jaw ants."],
	[139.6, 3.25, "He'll also be racing Ember, the ant who killed his father."],
	[143.9, 3.55, "I'm going to build his cart, but first we need to find the parts."],
]

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)

static func shots() -> Array:
	return [
		# 0s · Juniper and home
		{"id": "yard", "len": 9.0, "stage": Yard.Morning, "grade": &"dawn", "grade_to": &"morning", "sun": [-34, 13], "fade_in": [2.6, BLACK], "handheld": 0.10, "dof": 0.0,
			"cam": [[0, v(0, 2.4, 6), v(0, 1.6, -10), 64.0], [9.0, v(0.7, 1.9, 2), v(1.6, 1.5, -5), 36.0]]},
		{"id": "over_the_grass", "len": 7.0, "stage": Yard.Quiet, "grade": &"morning", "sun": [16, 12], "dissolve": 1.2, "handheld": 0.15, "dof": 0.03, "depth": 26.0,
			"cam": [[0, v(-3.6, 1.8, -2.6), v(-11, 1.6, -5), 58.0], [7.0, v(-5.8, 1.45, -2.2), v(-11, 1.8, -4), 46.0]]},
		{"id": "descent", "len": 14.0, "stage": Yard.Descent, "grade": &"morning", "grade_to": &"warm", "sun": [-20, 17], "dissolve": 1.0, "handheld": 0.22, "dof": 0.05, "clear": [[0, 1, 5.0], [0, 8, 4.5], [2, 14, 3.5], [0, -5, 7.0]],
			"cam": [[0, v(3, 7, 10), v(0, 1, -8), 50.0], [5, v(2, 4, 6), v(0, 1, -7), 48.0], [10, v(1.7, 1.8, 3.6), v(-0.6, 1.0, -4), 44.0], [14.0, v(1.35, 1.4, 1.9), v(-0.7, 1.05, -2.6), 36.0, true]]},
		# 30s · Flood, displacement and invasion
		{"id": "drowned", "len": 5.6, "stage": Flood.Drowned, "grade": &"storm", "sun": [10, 22], "dissolve": 0.5, "clear": [[0, -30, 10.5], [0, -23, 6.0]], "handheld": 0.7, "dof": 0.03, "depth": 6.0,
			"cam": [[0, v(3.0, 1.9, -20.4), v(0, 1.7, -31), 46.0], [2.6, v(2.6, 2.1, -21.0), v(0, 2.2, -31), 42.0], [5.6, v(2.2, 2.6, -20.6), v(0, 2.0, -31), 44.0]]},
		{"id": "rescue", "len": 5.4, "stage": Flood.Rescue, "grade": &"storm", "sun": [-26, 20], "clear": [[0, -30, 10.5], [0, -23, 6.0]], "handheld": 0.8, "dof": 0.06, "depth": 1.5,
			"cam": [[0, v(2.10, 2.30, -23.79), v(0.6, 2.89, -30.6), 38.0], [2.2, v(1.94, 2.35, -24.16), v(0.3, 3.09, -30.7), 36.0], [5.4, v(1.70, 2.40, -25.11), v(0.2, 3.29, -30.7), 28.0]]},
		{"id": "higher_ground", "len": 4.6, "stage": Flood.HigherGround, "grade": &"ember", "sun": [6, 10], "dissolve": 0.6, "on": [18.4, 8.0], "clear": [[18.4, 8.2, 4.0], [17.0, 11.6, 3.0]], "handheld": 0.15, "dof": 0.04, "depth": 4.0,
			"cam": [[0, v(16.98, 1.25, 15.06), v(18.8, 1.31, 7.8), 42.0], [4.6, v(15.58, 1.25, 14.78), v(17.4, 1.36, 8.2), 38.0]]},
		{"id": "settled", "len": 3.6, "stage": Flood.Settled, "grade": &"ember", "sun": [5, 9], "clear": [[0, -30, 10.5], [-7, -23, 7.0], [7, -23, 6.0]], "handheld": 0.2, "dof": 0.05, "depth": 5.0,
			"cam": [[0, v(1.9, 1.25, -17.4), v(0, 2.7, -31), 46.0], [3.6, v(1.4, 1.25, -19.2), v(0.1, 3.0, -31), 41.0]]},
		{"id": "take", "len": 3.4, "stage": Flood.Take, "grade": &"ember", "sun": [-8, 9], "clear": [[0, -28, 10.0], [0, -22, 6.0]], "handheld": 0.12, "dof": 0.05, "depth": 3.0,
			"cam": [[0, v(-1.57, 1.25, -18.01), v(0.3, 2.72, -27), 40.0], [3.4, v(-0.82, 1.25, -20.26), v(0.3, 2.33, -26), 36.0]]},
		{"id": "raid_crossroads", "len": 4.0, "stage": Raids.Crossroads, "grade": &"memory", "grade_to": &"war", "sun": [14, 13], "clear": [[0, -13, 6.0], [0, -8, 4.0]], "handheld": 0.3, "dof": 0.05, "depth": 2.5,
			"cam": [[0, v(0.41, 1.25, -5.37), v(0, 1.67, -13), 42.0], [2.2, v(0.41, 1.25, -6.05), v(0, 1.60, -13), 38.0], [4.0, v(1.08, 1.25, -8.37), v(0.8, 0.89, -13), 34.0]]},
		{"id": "armies", "len": 5.4, "stage": War.Armies, "grade": &"war", "sun": [-22, 14], "clear": FIELD + [[-18, -20, 6.0], [16, -17, 5.0]], "handheld": 0.2, "dof": 0.0,
			"cam": [[0, v(-3, 13.5, 4.5), v(0, 0.5, -20), 50.0], [5.4, v(2.5, 6.5, -3.0), v(0, 1.4, -20), 48.0]]},
		# 62s · Three more colonies, then the battle for the tree
		{"id": "joined", "len": 5.4, "stage": War.Joined, "grade": &"war", "sun": [28, 18], "clear": FIELD, "handheld": 0.4, "dof": 0.03, "depth": 5.0,
			"cam": [[0, v(2.4, 1.3, -9.4), v(0.4, 1.7, -17), 44.0], [2.6, v(1.8, 1.25, -8.6), v(0.3, 2.15, -15), 46.0], [5.4, v(0.8, 1.6, -7.2), v(0.2, 1.8, -15.4), 50.0]]},
		{"id": "everyone", "len": 2.6, "stage": War.Everyone, "grade": &"warm", "grade_to": &"war", "sun": [-20, 13], "gobo": [6.0, 1.3], "clear": [[0, -6, 6.0], [1.5, -1, 4.0]], "handheld": 0.6, "dof": 0.06, "depth": 1.8,
			"cam": [[0, v(4.8, 1.30, -9.6), v(2.15, 1.72, -5.4), 48.0], [2.6, v(4.6, 1.25, -9.2), v(2.1, 1.66, -5.4), 47.0]]},
		{"id": "commander", "len": 5.8, "stage": War.Commander, "grade": &"war", "sun": [-24, 17], "clear": FIELD, "handheld": 0.15, "dof": 0.04, "depth": 2.0,
			"cam": [[0, v(4, 2.1, -9), v(0, 1.9, -15), 42.0], [5.8, v(1.7, 1.8, -10.6), v(0, 2.1, -15), 36.0]]},
		{"id": "charge", "len": 3.2, "stage": War.Charge, "grade": &"war", "sun": [-18, 11], "clear": FIELD, "handheld": 1.3, "dof": 0.05, "depth": 3.0,
			"cam": [[0, v(-7.57, 1.25, -7.76), v(-12.2, 1.76, -15.4), 42.0], [2, v(-2.97, 1.25, -7.53), v(-7.6, 1.82, -15.4), 40.0], [4, v(3.76, 1.25, -8.46), v(-1.8, 1.89, -15.4), 40.0]]},
		{"id": "clash", "len": 2.6, "stage": War.Clash, "grade": &"war", "sun": [12, 13], "clear": FIELD, "handheld": 1.4, "dof": 0.03, "depth": 6.0,
			"cam": [[0, v(1.85, 2.50, -6.35), v(0, 1.35, -17), 50.0], [1.0, v(1.50, 2.10, -7.51), v(0, 1.49, -17), 48.0], [2.6, v(0.49, 1.60, -9.36), v(-0.2, 1.62, -17), 46.0]]},
		{"id": "father_and_ember", "len": 2.4, "stage": War.Duel, "grade": &"war", "sun": [18, 14], "clear": FIELD, "handheld": 1.6, "dof": 0.08, "depth": 1.6, "flash": [2.3, 0.55],
			"cam": [[0, v(2.53, 3.45, -9.7), v(0, 3.7, -15), 44.0], [2.4, v(1.73, 3.3, -10.6), v(0, 3.95, -15), 42.0]]},
		{"id": "above_it_all", "len": 4.0, "stage": War.Above, "grade": &"war", "grade_to": &"rain", "sun": [-50, 26], "clear": FIELD, "handheld": 0.4, "dof": 0.0,
			"cam": [[0, v(0.6, 6.8, -10.5), v(0, 2.3, -15), 50.0], [4.0, v(-0.8, 16.5, -11.0), v(0, 1.8, -17), 56.0]]},
		# 88s · Loss, a new home, friendship and refusal
		{"id": "aftermath", "len": 4.0, "stage": War.Aftermath, "grade": &"rain", "sun": [20, 24], "clear": FIELD, "handheld": 0.25, "dof": 0.07, "depth": 2.2,
			"cam": [[0, v(-1.4, 1.35, -8.4), v(0.7, 1.05, -14.4), 40.0], [4.0, v(0.4, 1.30, -8.8), v(0.9, 0.95, -14.2), 36.0]]},
		{"id": "hands", "len": 3.2, "stage": Truce.Hands, "grade": &"clearing", "sun": [-32, 16], "gobo": [4.0, 0.9], "dissolve": 0.8, "clear": [[0.4, -5, 4.0], [0.4, -2.5, 2.5]], "handheld": 0.12, "dof": 0.09, "depth": 0.8,
			"cam": [[0, v(1.70, 1.25, -2.35), v(0.45, 1.38, -5.4), 32.0], [3.2, v(1.44, 1.25, -2.46), v(0.4, 1.38, -5.4), 30.0]]},
		{"id": "refusal", "len": 5.0, "stage": Truce.Refusal, "grade": &"warm", "sun": [-24, 17], "clear": PLAZA, "handheld": 0.15, "dof": 0.04, "depth": 2.0,
			"cam": [[0, v(-1, 1.8, 2), v(0, 1.0, -4), 38.0], [5.0, v(1.8, 1.45, 1), v(0, 1.1, -4), 34.0]]},
		{"id": "carrying", "len": 4.2, "stage": Truce.Carrying, "grade": &"rain", "grade_to": &"ember", "sun": [18, 7], "dissolve": 0.7, "clear": [[0, -6, 5.5], [0.5, -2, 3.5]], "handheld": 0.35, "dof": 0.08, "depth": 1.1,
			"cam": [[0, v(1.71, 1.25, -1.37), v(-1.3, 1.35, -6), 36.0], [4.2, v(2.34, 1.25, -1.72), v(0.6, 1.35, -6), 32.0]]},
		{"id": "trust", "len": 3.4, "stage": Truce.Trust, "grade": &"warm", "sun": [-24, 17], "clear": PLAZA, "handheld": 0.15, "dof": 0.04, "depth": 2.0,
			"cam": [[0, v(3.2, 1.5, 3.4), v(-0.2, 1.92, -1.7), 44.0], [3.4, v(2.0, 1.4, 3.4), v(-0.2, 1.95, -1.7), 43.0]]},
		# 107.8s · Thistle and the truce
		{"id": "white_petal", "len": 4.2, "stage": Truce.WhitePetal, "grade": &"rain", "grade_to": &"clearing", "sun": [4, 12], "dissolve": 0.7, "clear": FIELD, "handheld": 0.15, "dof": 0.06, "depth": 2.6,
			"cam": [[0, v(1.45, 1.25, -6.76), v(0, 2.00, -21), 34.0], [4.2, v(0.78, 1.25, -9.21), v(0, 1.69, -17), 31.0]]},
		{"id": "signing", "len": 4.8, "stage": Truce.Signing, "grade": &"clearing", "sun": [28, 15], "gobo": [5.0, 1.1], "clear": FIELD, "handheld": 0.15, "dof": 0.05, "depth": 2.0,
			"cam": [[0, v(1.9, 3.3, -9.0), v(0.0, 1.9, -17.4), 42.0], [2.6, v(0.6, 3.0, -9.9), v(0.0, 1.9, -17.4), 40.0], [4.8, v(-0.5, 2.7, -10.7), v(-0.6, 1.85, -17.2), 37.0]]},
		{"id": "truce", "len": 4.6, "stage": Truce.Law, "grade": &"clearing", "grade_to": &"morning", "sun": [-24, 16], "dissolve": 0.6, "clear": FIELD, "handheld": 0.15, "dof": 0.03, "depth": 6.0,
			"cam": [[0, v(1.6, 1.3, -9.4), v(0, 1.0, -17), 38.0], [4.6, v(3.0, 6.4, -5.0), v(0, 0.8, -18), 44.0]]},
		{"id": "stakes", "len": 3.6, "stage": Heroes.Stakes, "grade": &"warm", "sun": [-26, 17], "gobo": [6.0, 1.3], "dissolve": 1.0, "clear": [[0, -9, 5.5], [0.5, -5, 3.5]], "handheld": 0.2, "dof": 0.06, "depth": 1.6,
			"cam": [[0, v(-1.82, 1.25, -4.22), v(-0.6, 0.88, -9), 38.0], [2.2, v(-1.09, 1.25, -4.21), v(0.8, 1.31, -10), 38.0], [3.6, v(-0.71, 1.25, -4.59), v(1.4, 1.44, -10.6), 35.0]]},
		# 125s · The motifs anticipate the field while Pip weighs the stakes
		{"id": "wheel", "len": 1.8, "stage": Heroes.Wheel, "grade": &"warm", "sun": [-24, 17], "clear": PLAZA, "handheld": 0.15, "dof": 0.04, "depth": 2.0,
			"cam": [[0, v(1.5, 1.6, -0.5), v(0, 0.55, -4), 32.0], [1.8, v(0.4, 1.3, -1), v(0, 0.55, -4), 32.0]]},
		{"id": "pip_hero", "len": 4.4, "stage": Heroes.PipHero, "grade": &"none", "sun": [3, 15], "on": [18.8, 7.9], "clear": [[18.6, 8.4, 5.0], [16.6, 11.0, 2.2]], "handheld": 0.15, "dof": 0.05, "depth": 2.5,
			"cam": [[0, v(16.0, 2.6, 11.9), v(19.0, 1.35, 7.6), 40.0], [4.4, v(16.7, 2.1, 11.0), v(18.8, 1.15, 7.9), 33.0]]},
		{"id": "home", "len": 1.2, "stage": Yard.Quiet, "grade": &"morning", "sun": [-24, 17], "clear": [], "handheld": 0.15, "dof": 0.04, "depth": 2.0,
			"cam": [[0, v(-4, 1.6, -2.6), v(-11, 1.6, -5), 48.0], [1.2, v(-4.4, 1.6, -2.6), v(-11, 1.6, -5), 48.0]]},
		# 132.4s · Portraits follow the names, with the theme opening on Vale
		{"id": "rival_onyx", "len": 1.6, "stage": Heroes.Onyx, "grade": &"none", "sun": [30, 14], "clear": POND, "handheld": 0.3, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(-15.90, 1.25, -8.30), v(-18.6, 1.9, -13.2), 38.0], [1.6, v(-16.16, 1.25, -8.85), v(-18, 1.85, -12.4), 34.0]]},
		{"id": "rival_vale", "len": 2.6, "stage": Heroes.Vale, "grade": &"none", "sun": [-22, 20], "clear": [[-14, -19, 5.0], [-14, -14.5, 3.5]], "handheld": 0.12, "dof": 0.08, "depth": 1.2,
			"cam": [[0, v(-12.43, 2.60, -13.88), v(-14.1, 5.55, -19), 40.0], [2.6, v(-12.88, 3.10, -14.33), v(-14.1, 4.55, -19), 38.0]]},
		{"id": "rival_mint", "len": 3.0, "stage": Heroes.Mint, "grade": &"none", "sun": [42, 15], "clear": [[8, -26, 6.0], [6, -22, 4.0]], "handheld": 0.5, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(7.65, 1.25, -21.20), v(7, 1.20, -26), 32.0], [2.0, v(7.47, 1.25, -21.53), v(6.6, 1.26, -26), 32.0]]},
		{"id": "rival_ember", "len": 4.3, "stage": Heroes.Ember, "grade": &"ember", "sun": [-14, 9], "clear": [[0, -30, 10.0], [0, -23, 6.0]], "handheld": 0.4, "dof": 0.06, "depth": 1.6,
			"cam": [[0, v(1.69, 1.25, -20.12), v(0.1, 1.12, -26), 38.0], [3.0, v(0.98, 1.25, -21.34), v(0, 2.03, -26), 32.0]]},
		# 143.9s · An empty bench, then control passes to the player
		{"id": "workshop", "len": 3.6, "stage": Heroes.Workshop, "grade": &"warm", "sun": [26, 17], "gobo": [6.0, 1.4], "dissolve": 0.35, "clear": [[5.5, -1.5, 3.0], [8.5, -2.5, 2.5]], "handheld": 0.25, "dof": 0.06, "depth": 2.0,
			"cam": [[0, v(5.2, 1.8, 2.2), v(8.5, 1.2, -3), 42.0], [3.6, v(7.7, 1.45, 1.7), v(8.4, 1.0, -2.8), 40.0]]},
		{"id": "handover", "len": 2.5, "stage": Heroes.Handover, "grade": &"none", "dissolve": 0.35, "reveal": true, "handover": true, "handheld": 0.2, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(-2.3, 1.6, 2.6), v(0.1, 1.2, 0.2), 50.0], [1.3, v(-1.2, 1.9, 4.8), v(0, 1.2, -1.5), 62.0]]},
	]
