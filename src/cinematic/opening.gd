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
const Oak = preload("res://src/cinematic/opening/oak_shots.gd")
const Siege = preload("res://src/cinematic/opening/siege_shots.gd")
const Bough = preload("res://src/cinematic/opening/duel_shots.gd")
const Race = preload("res://src/cinematic/opening/race_shots.gd")
const Places = preload("res://src/cinematic/places.gd")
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

## On the oak's bough: out along it, above the bark, across it.
static func b(u: float, h: float, w: float) -> Vector3:
	return Places.bough(u, h, w)

## In the oak's own space, +z toward the yard.
static func o(x: float, y: float, z: float) -> Vector3:
	return Places.tree(x, y, z)

static func gap(x: float, z: float, radius: float) -> Array:
	return Places.gap(Places.tree(x, 0, z), radius)

static func shots() -> Array:
	var foot := [gap(36, 62, 10), gap(24, 64, 10), gap(46, 74, 9), gap(30, 78, 9), gap(14, 68, 9)]
	var stands := []
	for d in [-18, -8, 2, 12]:
		for side in [-13.5, 13.5]:
			stands.append(Places.gap(Places.road(d, 0, side), 6.5))
	return [
		# 0s · Juniper and home
		{"id": "yard", "len": 9.0, "stage": Yard.Morning, "grade": &"dawn", "grade_to": &"morning", "sun": [-34, 13], "sun_end": [-31, 19], "fade_in": [2.6, BLACK], "handheld": 0.06, "dof": 0.025, "depth": 1.7,
			"cam": [[0, v(-0.5, 2.3, 5.5), v(0.1, 1.7, -9.2), 55.0], [5.5, v(0.35, 1.72, 0.4), v(0.98, 1.14, -5.2), 34.0], [9.0, v(0.65, 1.62, -0.4), v(1.14, 1.14, -5), 31.0]]},
		{"id": "five_colonies", "len": 2.4, "stage": Oak.Five, "grade": &"morning", "sun": [-60, 30], "clear": [[-4, -5, 5.0], [4, -5, 5.0], [0, 0, 4.0]], "handheld": 0.12, "dof": 0.03, "depth": 5.0,
			"cam": [[0, v(-0.6, 1.9, 4.0), v(-0.2, 1.45, -3), 52.0], [2.4, v(0.6, 1.9, 3.6), v(0.2, 1.45, -3), 52.0]]},
		{"id": "the_oak", "len": 4.6, "stage": Oak.Oak, "grade": &"morning", "sun": [62, 30], "clear": [gap(10, 176, 13), gap(8, 158, 12)], "handheld": 0.10, "dof": 0.0,
			"cam": [[0, o(13, 3.2, 184), o(2, 46, 0), 57.0], [4.6, o(15, 9.0, 178), o(0, 99, 0), 59.0]]},
		{"id": "oak_stair", "len": 7.0, "stage": Oak.Stair, "grade": &"morning", "sun": [70, 34], "dissolve": 0.8, "handheld": 0.14, "dof": 0.02, "depth": 12.0,
			"cam": [[0, o(1.5, 99.2, 47.5), o(-6.5, 94.8, 36), 40.0], [7.0, o(-0.5, 99.0, 45.5), o(-4.0, 96.6, 36), 40.0]]},
		{"id": "oak_bough", "len": 7.0, "stage": Oak.Bough, "grade": &"morning", "grade_to": &"warm", "sun": [48, 28], "dissolve": 0.8, "handheld": 0.14, "dof": 0.03, "depth": 6.0,
			"cam": [[0, b(14, 3.6, -4.0), b(27, 1.4, 0), 48.0], [7.0, b(17.4, 1.7, -4.4), b(24.6, 1.25, 0.4), 38.0]]},
		# 30s · Flood, displacement and invasion
		{"id": "storm", "len": 3.2, "stage": Flood.Storm, "grade": &"storm", "sun": [10, 22], "dissolve": 0.5, "clear": [[0, -30, 11.5], [0, -22, 8.0]], "handheld": 0.7, "dof": 0.03, "depth": 7.0,
			"cam": [[0, v(4.4, 3.4, -15.6), v(0, 1.5, -29), 50.0], [3.2, v(2.6, 2.4, -18.6), v(0.3, 1.2, -28.4), 46.0]]},
		{"id": "burrow", "len": 4.2, "stage": Flood.Under, "indoors": true, "grade": &"storm", "sun": [10, 40], "clear": [], "handheld": 0.6, "dof": 0.0,
			"cam": [[0, v(3.9, 303.3, 3.6), v(0.0, 301.7, -2.6), 54.0], [4.2, v(3.3, 305.0, 3.6), v(0.8, 303.1, -2.2), 52.0]]},
		{"id": "rescue", "len": 4.6, "stage": Flood.Rescue, "grade": &"storm", "sun": [-26, 20], "clear": [[0, -30, 11.5], [0, -23, 6.0]], "handheld": 0.6, "dof": 0.05, "depth": 2.5,
			"cam": [[0, v(4.4, 3.0, -23.0), v(0.9, 2.7, -30.6), 44.0], [4.6, v(3.0, 3.3, -24.4), v(0.4, 3.5, -30.9), 36.0]]},
		{"id": "higher_ground", "len": 3.6, "stage": Flood.HigherGround, "grade": &"ember", "sun": [6, 10], "dissolve": 0.5, "on": [18.4, 8.0], "clear": [[18.4, 8.2, 4.0], [17.0, 11.6, 3.0]], "handheld": 0.15, "dof": 0.04, "depth": 4.0,
			"cam": [[0, v(16.98, 1.25, 15.06), v(18.8, 1.31, 7.8), 42.0], [3.6, v(15.9, 1.25, 14.84), v(17.7, 1.36, 8.1), 39.0]]},
		{"id": "they_chose", "len": 1.8, "stage": Siege.Choose, "grade": &"ember", "sun": [-50, 16], "clear": [gap(12, 150, 13), gap(6, 134, 10)], "handheld": 0.15, "dof": 0.0,
			"cam": [[0, o(17.6, 2.4, 158.6), o(6, 26, 40), 62.0], [1.8, o(16.6, 2.1, 157.4), o(5, 34, 40), 62.0]]},
		{"id": "storming", "len": 2.6, "stage": Siege.Storming, "grade": &"ember", "grade_to": &"war", "sun": [84, 28], "clear": foot + [gap(22, 92, 11)], "handheld": 0.8, "dof": 0.0,
			"cam": [[0, o(22, 3.6, 104), o(33, 8, 58), 56.0], [2.6, o(24.5, 2.9, 96), o(34.5, 6.5, 58), 52.0]]},
		{"id": "bottom_step", "len": 2.6, "stage": Siege.Bottom, "grade": &"war", "sun": [100, 28], "clear": foot, "handheld": 1.0, "dof": 0.03, "depth": 5.0,
			"cam": [[0, o(41.0, 2.4, 70.4), o(35.4, 1.5, 61.6), 46.0], [2.6, o(39.4, 1.9, 69.6), o(35.4, 1.4, 61.6), 42.0]]},
		{"id": "on_the_stair", "len": 4.0, "stage": Siege.Steps, "grade": &"war", "sun": [70, 30], "clear": [], "handheld": 0.7, "dof": 0.03, "depth": 6.0,
			"cam": [[0, o(1.8, 99.0, 47.6), o(-5.4, 96.4, 36), 31.0], [4.0, o(0.0, 98.6, 45.8), o(-4.6, 96.9, 36), 30.0]]},
		{"id": "pulled_in", "len": 5.4, "stage": War.PulledIn, "grade": &"war", "sun": [28, 18], "clear": FIELD + [[-12, -20, 8.0], [14, -16, 6.0]], "handheld": 0.8, "dof": 0.0,
			"cam": [[0, v(3.6, 2.8, -7.0), v(1.0, 1.2, -14), 50.0], [2.4, v(2.4, 2.4, -7.2), v(-0.8, 1.3, -13.6), 48.0], [5.4, v(0.8, 2.1, -7.6), v(-1.6, 1.2, -13.6), 44.0]]},
		# 62s · What the years cost, then Pip's father and the fight in the branches
		{"id": "the_fallen", "len": 5.4, "stage": War.Fallen, "grade": &"war", "grade_to": &"rain", "sun": [28, 14], "dissolve": 0.5, "clear": FIELD + [[-8, -22, 7.0], [9, -22, 7.0]], "handheld": 0.3, "dof": 0.03, "depth": 8.0,
			"cam": [[0, v(-5.4, 2.6, -8.6), v(-1.0, 0.9, -18), 48.0], [2.75, v(-1.8, 2.3, -7.2), v(0.6, 1.0, -16.6), 48.0], [5.4, v(0.4, 5.2, -6.4), v(0.6, 0.4, -18), 54.0]]},
		{"id": "everyone", "len": 2.6, "stage": War.Everyone, "grade": &"warm", "grade_to": &"war", "sun": [-20, 13], "gobo": [6.0, 1.3], "clear": [[0, -6, 6.0], [1.5, -1, 4.0]], "handheld": 0.4, "dof": 0.06, "depth": 1.8,
			"cam": [[0, v(4.9, 1.5, -10.0), v(2.2, 1.55, -5.5), 46.0], [2.6, v(4.6, 1.45, -9.5), v(2.2, 1.5, -5.5), 44.0]]},
		{"id": "commander", "len": 5.8, "stage": Siege.Commander, "grade": &"war", "sun": [100, 28], "clear": foot, "handheld": 0.8, "dof": 0.03, "depth": 5.0,
			"cam": [[0, o(41.0, 2.4, 69.6), o(35.6, 1.7, 62.2), 42.0], [3.0, o(39.6, 2.1, 69.0), o(35.2, 1.6, 61.8), 42.0], [5.8, o(38.8, 1.8, 68.4), o(35.4, 1.6, 61.8), 40.0]]},
		{"id": "ember_leads", "len": 4.2, "stage": Bough.Leads, "grade": &"war", "sun": [48, 24], "handheld": 1.0, "dof": 0.02, "depth": 8.0,
			"cam": [[0, b(25.0, 2.2, -5.4), b(32.6, 1.4, 0.4), 44.0], [1.1, b(23.4, 2.0, -5.4), b(29.6, 1.4, 0.4), 42.0], [2.4, b(18.8, 1.9, -5.4), b(24.6, 1.4, -0.4), 42.0], [4.2, b(15.6, 1.8, -5.0), b(20.8, 1.3, 0.3), 42.0]]},
		{"id": "father_and_ember", "len": 2.0, "stage": Bough.Duel, "grade": &"war", "sun": [55, 24], "handheld": 1.1, "dof": 0.03, "depth": 5.0,
			"cam": [[0, b(22.6, 2.2, -8.8), b(24.0, 1.4, 0), 36.0], [2.0, b(21.4, 1.9, -7.8), b(23.0, 1.4, 0), 35.0]]},
		{"id": "the_blow", "len": 2.0, "stage": Bough.Blow, "grade": &"war", "sun": [55, 22], "handheld": 1.2, "dof": 0.05, "depth": 3.0, "flash": [1.42, 0.5],
			"cam": [[0, b(20.6, 2.1, -7.6), b(24.4, 1.5, -0.2), 44.0], [1.4, b(20.6, 1.8, -6.8), b(24.0, 1.4, -0.3), 42.0], [2.0, b(20.6, 1.6, -6.6), b(23.4, 1.0, -0.4), 42.0]]},
		{"id": "above_it_all", "len": 4.0, "stage": Bough.Above, "grade": &"war", "grade_to": &"rain", "sun": [-60, 34], "handheld": 0.3, "dof": 0.0,
			"cam": [[0, b(19.5, 6.0, -2.0), b(24.2, 0.4, -0.2), 46.0], [4.0, b(15.5, 15.5, -5.0), b(27, 0.0, 0), 56.0]]},
		# 88s · Loss, a new home, friendship and refusal
		{"id": "aftermath", "len": 4.0, "stage": Bough.Aftermath, "grade": &"rain", "sun": [30, 24], "handheld": 0.2, "dof": 0.05, "depth": 3.0,
			"cam": [[0, b(16.8, 1.5, -5.6), b(23.4, 0.8, -1.6), 44.0], [4.0, b(18.0, 1.35, -5.8), b(23.6, 0.9, -2.4), 38.0]]},
		{"id": "hands", "len": 3.2, "stage": Truce.Hands, "grade": &"clearing", "sun": [-32, 16], "gobo": [4.0, 0.9], "dissolve": 0.8, "clear": [[0.4, -5, 4.0], [0.4, -2.5, 2.5]], "handheld": 0.12, "dof": 0.09, "depth": 0.8,
			"cam": [[0, v(1.70, 1.35, -1.75), v(0.45, 1.50, -5.4), 36.0], [3.2, v(1.44, 1.35, -1.9), v(0.4, 1.50, -5.4), 34.0]]},
		{"id": "refusal", "len": 5.0, "stage": Truce.Refusal, "grade": &"warm", "sun": [-24, 17], "clear": PLAZA, "handheld": 0.15, "dof": 0.04, "depth": 2.0,
			"cam": [[0, v(-1, 1.8, 2), v(0, 1.0, -4), 38.0], [5.0, v(1.8, 1.45, 1), v(0, 1.1, -4), 34.0]]},
		{"id": "carrying", "len": 2.4, "stage": Truce.Carrying, "grade": &"rain", "sun": [18, 7], "dissolve": 0.5, "clear": [[0, -6, 5.5], [0.5, -2, 3.5]], "handheld": 0.35, "dof": 0.06, "depth": 1.8,
			"cam": [[0, v(2.4, 1.6, 0.2), v(-1.5, 1.2, -6), 40.0], [2.4, v(2.2, 1.5, -0.4), v(-0.6, 1.2, -6), 37.0]]},
		{"id": "coward", "len": 1.8, "stage": Truce.Coward, "grade": &"warm", "sun": [-24, 17], "clear": PLAZA, "handheld": 0.15, "dof": 0.04, "depth": 2.5,
			"cam": [[0, v(0.9, 1.6, 0.6), v(0.2, 1.1, -5.4), 44.0], [1.8, v(0.8, 1.5, 0.9), v(0.3, 1.0, -4.4), 42.0]]},
		{"id": "trust", "len": 3.4, "stage": Truce.Trust, "grade": &"warm", "sun": [-24, 17], "clear": PLAZA, "handheld": 0.15, "dof": 0.04, "depth": 2.0,
			"cam": [[0, v(3.2, 1.5, 3.4), v(-0.2, 1.92, -1.7), 44.0], [3.4, v(2.0, 1.4, 3.4), v(-0.2, 1.95, -1.7), 43.0]]},
		# 107.8s · Thistle and the truce
		{"id": "white_petal", "len": 4.2, "stage": Truce.WhitePetal, "grade": &"rain", "grade_to": &"clearing", "sun": [4, 12], "dissolve": 0.7, "clear": FIELD, "handheld": 0.15, "dof": 0.06, "depth": 2.6,
			"cam": [[0, v(1.45, 1.25, -6.76), v(0, 2.00, -21), 34.0], [4.2, v(0.78, 1.25, -9.21), v(0, 1.69, -17), 31.0]]},
		{"id": "signing", "len": 4.8, "stage": Truce.Signing, "grade": &"clearing", "sun": [28, 15], "gobo": [5.0, 1.1], "clear": FIELD, "handheld": 0.15, "dof": 0.05, "depth": 2.0,
			"cam": [[0, v(1.9, 3.3, -9.0), v(0.0, 1.9, -17.4), 42.0], [2.6, v(0.6, 3.0, -9.9), v(0.0, 1.9, -17.4), 40.0], [4.8, v(-0.5, 2.7, -10.7), v(-0.6, 1.85, -17.2), 37.0]]},
		{"id": "truce", "len": 3.4, "stage": Truce.Law, "grade": &"clearing", "grade_to": &"morning", "sun": [-24, 16], "clear": FIELD, "handheld": 0.15, "dof": 0.03, "depth": 6.0,
			"cam": [[0, v(1.6, 2.6, -9.6), v(0, 1.2, -17), 44.0], [3.4, v(2.4, 4.4, -8.8), v(0, 0.9, -17.4), 46.0]]},
		{"id": "ant_games", "len": 4.8, "stage": Race.Games, "clear": stands, "grade": &"morning", "sun": [40, 26], "dissolve": 0.6, "handheld": 0.15, "dof": 0.0,
			"cam": [[0, Places.road(30, 10.0, -4.0), Places.road(0, 2.4, 0), 54.0], [4.8, Places.road(17, 4.4, 1.0), Places.road(-6, 2.0, 0), 50.0]]},
		# 125s · The motifs anticipate the field while Pip weighs the stakes
		{"id": "cart_race", "len": 1.8, "stage": Race.Off, "clear": stands, "grade": &"morning", "sun": [40, 24], "handheld": 0.5, "dof": 0.0,
			"cam": [[0, Places.road(13.0, 1.6, 8.0), Places.road(-3, 1.2, 1.0), 52.0], [1.8, Places.road(16.0, 1.6, 8.4), Places.road(8.0, 1.2, 1.0), 56.0]]},
		{"id": "pip_hero", "len": 2.2, "stage": Heroes.PipHero, "grade": &"none", "sun": [3, 15], "on": [18.8, 7.9], "clear": [[18.6, 8.4, 5.0], [16.6, 11.0, 2.2]], "handheld": 0.15, "dof": 0.05, "depth": 2.5,
			"cam": [[0, v(16.0, 2.6, 11.9), v(19.0, 1.35, 7.6), 40.0], [2.2, v(16.4, 2.3, 11.4), v(18.8, 1.2, 7.9), 36.0]]},
		{"id": "stakes", "len": 2.2, "stage": Heroes.Stakes, "grade": &"warm", "sun": [-26, 17], "gobo": [6.0, 1.3], "clear": [[0, -9, 5.5], [0.5, -5, 3.5]], "handheld": 0.2, "dof": 0.04, "depth": 2.8,
			"cam": [[0, v(-1.2, 1.35, -4.2), v(0.6, 1.2, -10), 42.0], [2.2, v(-0.5, 1.35, -4.6), v(1.6, 1.4, -10.8), 38.0]]},
		{"id": "home", "len": 1.2, "stage": Oak.Home, "grade": &"morning", "sun": [55, 28], "handheld": 0.12, "dof": 0.0,
			"cam": [[0, o(12, 78, 118), o(0, 98, 20), 52.0], [1.2, o(10.6, 79.4, 112.5), o(0, 99, 20), 52.0]]},
		# 132.4s · Portraits follow the names, with the theme opening on Vale
		{"id": "rival_onyx", "len": 1.6, "stage": Heroes.Onyx, "grade": &"none", "sun": [30, 14], "clear": POND, "handheld": 0.3, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(-15.90, 1.25, -8.30), v(-18.6, 1.9, -13.2), 38.0], [1.6, v(-16.16, 1.25, -8.85), v(-18, 1.85, -12.4), 34.0]]},
		{"id": "rival_vale", "len": 2.6, "stage": Heroes.Vale, "grade": &"none", "sun": [-22, 20], "clear": [[-14, -19, 5.0], [-14, -14.5, 3.5]], "handheld": 0.12, "dof": 0.06, "depth": 1.8,
			"cam": [[0, v(-12.43, 1.9, -12.9), v(-14.1, 3.2, -19), 42.0], [2.6, v(-12.88, 2.3, -13.5), v(-14.1, 3.35, -19), 38.0]]},
		{"id": "rival_mint", "len": 3.0, "stage": Heroes.Mint, "grade": &"none", "sun": [42, 15], "clear": [[8, -26, 6.0], [6, -22, 4.0]], "handheld": 0.5, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(7.65, 1.25, -21.20), v(7, 1.20, -26), 32.0], [2.0, v(7.47, 1.25, -21.53), v(6.6, 1.26, -26), 32.0]]},
		{"id": "rival_ember", "len": 4.3, "stage": Heroes.Ember, "grade": &"ember", "sun": [-14, 9], "clear": [[0, -30, 10.0], [0, -23, 6.0]], "handheld": 0.4, "dof": 0.06, "depth": 1.6,
			"cam": [[0, v(1.69, 1.25, -20.12), v(0.1, 1.12, -26), 38.0], [3.0, v(0.98, 1.25, -21.34), v(0, 2.03, -26), 32.0]]},
		# 143.9s · An empty bench, then control passes to the player
		{"id": "workshop", "len": 3.6, "stage": Heroes.Workshop, "grade": &"warm", "sun": [26, 17], "gobo": [6.0, 1.4], "dissolve": 0.35, "clear": [[5.5, -1.5, 3.0], [8.5, -2.5, 2.5], [6.2, 1.4, 2.6]], "handheld": 0.25, "dof": 0.06, "depth": 2.0,
			"cam": [[0, v(5.2, 1.8, 2.2), v(8.5, 1.2, -3), 42.0], [3.6, v(7.7, 1.45, 1.7), v(8.4, 1.0, -2.8), 40.0]]},
		{"id": "handover", "len": 2.5, "stage": Heroes.Handover, "grade": &"none", "dissolve": 0.35, "reveal": true, "handover": true, "handheld": 0.2, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(-2.3, 1.6, 2.6), v(0.1, 1.2, 0.2), 50.0], [1.3, v(-1.2, 1.9, 4.8), v(0, 1.2, -1.5), 62.0]]},
	]
