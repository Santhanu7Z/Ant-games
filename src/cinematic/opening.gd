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
const History = preload("res://src/cinematic/opening/history_shots.gd")
const War = preload("res://src/cinematic/opening/war_shots.gd")
const Truce = preload("res://src/cinematic/opening/truce_shots.gd")
const Heroes = preload("res://src/cinematic/opening/hero_shots.gd")

const BLACK := Color(0, 0, 0)
const FIELD := [[0, -19.5, 11.5], [-9, -19, 8.5], [9, -19, 6.5]]
const POND := [[-25, -17, 9.0], [-18, -12, 6.5]]
const PLAZA := [[0, -4, 7.5], [5, -4, 5.0]]

## Cue, window, text. Mirrors docs/NARRATION.md; voice files are numbered from 1.
const LINES := [
	[3.0, 5.0, "To you, it is a back garden. To us, it is the world."],
	[9.4, 6.4, "Five colonies live beneath this grass. Every path was fought for. Every border is a grave."],
	[17.0, 7.0, "Come closer. Down here a puddle is an ocean, and a dropped crumb can feed a city."],
	[25.0, 4.6, "These are the leafcutters. The smallest of the five."],
	[30.6, 6.2, "Once, we shared. Leafcutter and carpenter built a bridge together. Whoever mended it could cross."],
	[37.6, 6.2, "Then the flood came. Onyx saved his own people, and closed the last crossing to ours."],
	[44.6, 6.0, "Moss went back in an acorn cap, and pulled one drowning stranger from the water."],
	[51.3, 6.2, "That stranger was Ember, of the fire ants. Ember never forgave us for the kindness."],
	[58.3, 5.2, "Vale sold secrets to every side. Mint raided anything that moved."],
	[64.2, 2.6, "Then a scoop fell from the sky."],
	[69.8, 4.8, "Five armies came for it. We called it the Crumb War."],
	[89.4, 4.4, "No one won. We only counted who was missing."],
	[95.0, 5.6, "Then old Thistle walked out between the spears, carrying one white petal."],
	[101.6, 5.0, "“Look behind you,” he said. “Who is left to win it for?”"],
	[107.2, 4.8, "So we made a law. No more armies. Land is won in the games."],
	[113.0, 5.6, "This is Pip. The smallest worker we have, and the first to raise his hand."],
	[118.9, 5.9, "Juniper can build anything that rolls. Moss knows every trail, and never runs on one."],
	[125.0, 5.6, "Onyx is stronger. Vale is cleverer. Mint is faster."],
	[131.2, 2.7, "And Ember does not intend to play."],
	[135.0, 5.2, "We cannot outrun them. So we will build something that can."],
	[142.2, 4.0, "Go on, Pip. The first race is today."],
]

static func v(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)

static func shots() -> Array:
	return [
		# 0-16: the whole yard, at the height of a person.
		{"id": "yard", "len": 9.0, "stage": Yard.Morning, "grade": &"dawn", "grade_to": &"morning", "sun": [-34, 13], "fade_in": [2.6, BLACK], "handheld": 0.10, "dof": 0.0,
			"cam": [[0, v(46, 30, 96), v(4, 7, -70), 44.0], [9, v(22, 25, 78), v(-2, 5, -70), 41.0]]},
		{"id": "over_the_grass", "len": 7.0, "stage": Yard.Quiet, "grade": &"morning", "sun": [16, 12], "dissolve": 1.2, "handheld": 0.15, "dof": 0.03, "depth": 26.0,
			"cam": [[0, v(-10, 13, 44), v(-22, 2, -34), 38.0], [7, v(-7, 9.5, 22), v(-24, 2.5, -36), 36.0]]},
		# 16-30: one unbroken dive to the ground.
		{"id": "descent", "len": 14.0, "stage": Yard.Descent, "grade": &"morning", "grade_to": &"warm", "sun": [-20, 17], "dissolve": 1.0, "handheld": 0.22, "dof": 0.05, "clear": [[0, 1, 5.0], [0, 8, 4.5], [2, 14, 3.5], [0, -5, 7.0]],
			"cam": [[0, v(12, 24, 36), v(0, 0, -10), 48.0], [4, v(6, 13, 22), v(0, 0, -8), 50.0], [7.5, v(2.4, 4.4, 9.5), v(-0.4, 0.8, -4), 50.0], [10, v(1.7, 1.15, 3.6), v(-0.6, 1.0, -4), 44.0], [14, v(1.35, 0.95, 1.9), v(-0.7, 1.05, -2.6), 36.0, true]]},
		# 30-58: a century, in four memories.
		{"id": "bridge", "len": 7.0, "stage": History.Bridge, "grade": &"memory", "sun": [28, 16], "gobo": [7.0, 1.6], "dissolve": 1.0, "clear": POND, "dof": 0.05, "depth": 4.0,
			"cam": [[0, v(-16.6, 2.3, -9.6), v(-23.2, 1.2, -17), 40.0], [7, v(-19.4, 1.7, -10.8), v(-24.6, 1.4, -17), 36.0]]},
		{"id": "flood", "len": 7.0, "stage": History.Flood, "grade": &"storm", "sun": [30, 30], "clear": POND, "handheld": 0.8, "dof": 0.05, "depth": 6.0,
			"cam": [[0, v(-16.0, 1.9, -13.6), v(-24, 1.2, -17), 46.0], [3.4, v(-16.4, 1.9, -14.3), v(-26, 1.3, -17), 40.0], [7, v(-17.0, 1.85, -14.9), v(-29, 1.6, -17), 27.0]]},
		{"id": "ferry", "len": 7.0, "stage": History.Ferry, "grade": &"storm", "grade_to": &"clearing", "sun": [24, 14], "dissolve": 0.7, "clear": POND, "handheld": 0.7, "dof": 0.06, "depth": 2.5,
			"cam": [[0, v(-21.2, 1.9, -10.6), v(-25.2, 0.8, -16.2), 44.0], [3.2, v(-21.8, 1.35, -11.9), v(-24.6, 0.9, -16.2), 38.0], [7, v(-22.0, 1.30, -12.6), v(-23.9, 1.15, -16.2), 34.0]]},
		{"id": "ember_rises", "len": 7.0, "stage": History.EmberRises, "grade": &"ember", "sun": [5, 9], "dissolve": 0.8, "clear": [[0, -30, 10.5], [-7, -23, 7.0], [7, -23, 6.0]], "handheld": 0.2, "dof": 0.05, "depth": 5.0,
			"cam": [[0, v(2.6, 0.75, -17.6), v(0.4, 2.0, -31), 44.0], [7, v(0.7, 1.0, -22.4), v(0, 3.5, -31), 33.0]]},
		# 58-90: war.
		{"id": "vale_sells", "len": 3.2, "stage": History.ValeSells, "grade": &"secret", "sun": [-35, 28], "gobo": [4.0, 1.2], "clear": [[-14, -19, 5.5], [-14, -14, 4.0]], "dof": 0.08, "depth": 1.3,
			"cam": [[0, v(-13.1, 1.25, -14.5), v(-14, 1.25, -19), 33.0], [3.2, v(-14.6, 1.25, -14.7), v(-13.9, 1.25, -19), 31.0]]},
		{"id": "mint_raids", "len": 2.8, "stage": History.MintRaids, "grade": &"war", "sun": [50, 20], "clear": [[8, -26, 7.0], [4, -22, 4.0], [12, -26, 5.0]], "handheld": 1.2, "dof": 0.05, "depth": 3.0,
			"cam": [[0, v(5.6, 1.0, -20.8), v(11.5, 1.0, -26.5), 40.0], [1.3, v(5.6, 1.0, -20.8), v(7.2, 1.0, -26), 38.0], [2.8, v(5.4, 1.05, -20.8), v(2.0, 1.0, -25.4), 40.0]]},
		{"id": "scoop", "len": 5.0, "stage": War.Scoop, "grade": &"memory", "grade_to": &"war", "sun": [28, 24], "clear": FIELD, "handheld": 0.5, "dof": 0.04, "depth": 7.0,
			"cam": [[0, v(3.4, 0.8, -8.6), v(0.6, 1.8, -17), 46.0], [1.5, v(3.2, 0.8, -8.8), v(0.2, 6.2, -20), 50.0], [2.5, v(3.2, 0.8, -8.8), v(0, 2.6, -20), 50.0], [5, v(3.0, 1.1, -8.2), v(0, 2.4, -20), 46.0]]},
		{"id": "armies", "len": 6.0, "stage": War.Armies, "grade": &"war", "sun": [-22, 14], "dissolve": 0.8, "clear": FIELD + [[-18, -20, 6.0], [16, -17, 5.0]], "handheld": 0.2, "dof": 0.0,
			"cam": [[0, v(-3, 13.5, 4.5), v(0, 0.5, -20), 50.0], [6, v(2.5, 6.5, -3.0), v(0, 1.4, -20), 48.0]]},
		{"id": "charge", "len": 4.0, "stage": War.Charge, "grade": &"war", "sun": [-18, 11], "clear": FIELD, "handheld": 1.3, "dof": 0.05, "depth": 3.0,
			"cam": [[0, v(-8.2, 1.05, -8.8), v(-12.2, 1.3, -15.4), 42.0], [2, v(-3.6, 0.95, -8.6), v(-7.6, 1.35, -15.4), 40.0], [4, v(3.0, 0.9, -9.4), v(-1.8, 1.4, -15.4), 40.0]]},
		{"id": "clash", "len": 2.6, "stage": War.Clash, "grade": &"war", "sun": [12, 13], "clear": FIELD, "handheld": 1.4, "dof": 0.03, "depth": 6.0,
			"cam": [[0, v(1.6, 2.5, -7.8), v(0, 1.0, -17), 50.0], [1.0, v(1.3, 2.1, -8.8), v(0, 1.1, -17), 48.0], [2.6, v(0.4, 1.6, -10.4), v(-0.2, 1.2, -17), 46.0]]},
		{"id": "pip_and_ember", "len": 2.4, "stage": War.Duel, "grade": &"war", "sun": [18, 14], "clear": FIELD, "handheld": 1.6, "dof": 0.08, "depth": 1.6, "flash": [2.3, 0.55],
			"cam": [[0, v(2.3, 1.0, -11.6), v(0.6, 1.0, -15), 40.0], [2.4, v(1.5, 0.75, -11.9), v(-0.2, 1.2, -15), 38.0]]},
		{"id": "above_it_all", "len": 4.0, "stage": War.Above, "grade": &"war", "grade_to": &"rain", "sun": [-50, 26], "clear": FIELD, "handheld": 0.4, "dof": 0.0,
			"cam": [[0, v(0.6, 5.0, -10.5), v(0, 0.4, -15.4), 50.0], [4, v(-0.8, 16.5, -11.0), v(0, 0, -18.5), 56.0]]},
		# 88: the drums stop.
		{"id": "aftermath", "len": 7.0, "stage": War.Aftermath, "grade": &"rain", "sun": [20, 24], "clear": FIELD, "handheld": 0.25, "dof": 0.07, "depth": 2.2,
			"cam": [[0, v(-3.4, 1.0, -9.8), v(-1.4, 0.8, -15), 40.0], [7, v(0.6, 0.95, -10.4), v(0.7, 0.8, -15), 36.0]]},
		{"id": "white_petal", "len": 6.6, "stage": Truce.WhitePetal, "grade": &"rain", "grade_to": &"clearing", "sun": [4, 12], "dissolve": 1.2, "clear": FIELD, "handheld": 0.15, "dof": 0.06, "depth": 2.6,
			"cam": [[0, v(1.3, 0.75, -8.2), v(0, 1.6, -21), 34.0], [6.6, v(0.7, 0.95, -10.2), v(0, 1.35, -17), 30.0]]},
		{"id": "onyx_listens", "len": 1.8, "stage": Truce.OnyxListens, "grade": &"clearing", "sun": [-55, 16], "gobo": [4.0, 0.9], "clear": FIELD, "handheld": 0.3, "dof": 0.09, "depth": 0.9,
			"cam": [[0, v(1.1, 1.55, -14.6), v(3.9, 1.75, -17.3), 32.0], [1.8, v(1.3, 1.55, -14.8), v(3.9, 1.7, -17.3), 30.0]]},
		{"id": "vale_and_mint", "len": 1.9, "stage": Truce.ValeAndMint, "grade": &"clearing", "sun": [-50, 16], "gobo": [4.0, 1.0], "clear": FIELD, "handheld": 0.3, "dof": 0.09, "depth": 1.2,
			"cam": [[0, v(-0.7, 1.35, -17.0), v(3.4, 1.35, -20.6), 30.0], [1.9, v(-0.5, 1.35, -17.2), v(3.4, 1.3, -20.6), 29.0]]},
		{"id": "ember_refuses", "len": 1.8, "stage": Truce.EmberRefuses, "grade": &"clearing", "sun": [48, 14], "gobo": [4.0, 0.9], "clear": FIELD, "handheld": 0.3, "dof": 0.09, "depth": 0.9,
			"cam": [[0, v(-0.9, 1.25, -14.5), v(-3.6, 1.35, -17.0), 30.0], [1.8, v(-1.3, 1.25, -14.8), v(-3.6, 1.38, -17.0), 25.0]]},
		{"id": "truce", "len": 4.9, "stage": Truce.Law, "grade": &"clearing", "grade_to": &"morning", "sun": [-24, 16], "dissolve": 0.6, "clear": FIELD, "handheld": 0.15, "dof": 0.03, "depth": 6.0,
			"cam": [[0, v(1.6, 1.3, -9.4), v(0, 1.0, -17), 38.0], [4.9, v(3.0, 6.4, -5.0), v(0, 0.8, -18), 44.0]]},
		# 112-134: who will race.
		{"id": "pip", "len": 3.7, "stage": Heroes.PipSteps, "grade": &"warm", "sun": [46, 18], "gobo": [5.0, 1.1], "dissolve": 1.0, "clear": PLAZA + [[-5.5, -4, 3.0]], "handheld": 0.2, "dof": 0.08, "depth": 1.0,
			"cam": [[0, v(1.0, 1.75, -4.6), v(-5.6, 1.35, -4.0), 34.0], [3.7, v(-1.2, 1.25, -4.4), v(-5.4, 1.2, -4.1), 29.0]]},
		{"id": "pip_hero", "len": 3.3, "stage": Heroes.PipHero, "grade": &"none", "sun": [3, 15], "on": [18.8, 7.9], "clear": [[18.6, 8.4, 1.5], [16.6, 11.0, 2.2]], "handheld": 0.15, "dof": 0.05, "depth": 2.5,
			"cam": [[0, v(16.0, 0.15, 11.9), v(19.0, 1.35, 7.6), 40.0], [3.3, v(16.7, 0.25, 11.0), v(18.8, 1.15, 7.9), 33.0]]},
		{"id": "friends", "len": 6.0, "stage": Heroes.Friends, "grade": &"warm", "sun": [-42, 18], "gobo": [5.0, 1.2], "clear": PLAZA, "handheld": 0.3, "dof": 0.08, "depth": 1.1,
			"cam": [[0, v(2.3, 1.05, -0.9), v(3.0, 0.95, -5), 36.0], [2.7, v(3.0, 1.10, -0.8), v(3.4, 1.0, -5), 34.0], [4.0, v(3.7, 1.25, -0.8), v(6.2, 1.1, -5.6), 32.0], [6, v(4.0, 1.25, -1.2), v(6.4, 1.1, -5.6), 29.0]]},
		{"id": "rival_onyx", "len": 1.8, "stage": Heroes.Onyx, "grade": &"none", "sun": [30, 14], "clear": POND, "handheld": 0.3, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(-16.4, 0.45, -9.2), v(-18.6, 1.6, -13.2), 38.0], [1.8, v(-16.5, 0.42, -9.5), v(-18.0, 1.75, -12.4), 34.0]]},
		{"id": "rival_vale", "len": 2.2, "stage": Heroes.Vale, "grade": &"none", "sun": [-22, 20], "clear": [[-14, -19, 5.0], [-14, -14.5, 3.5]], "handheld": 0.12, "dof": 0.08, "depth": 1.2,
			"cam": [[0, v(-12.6, 2.6, -14.4), v(-14.1, 4.0, -19), 34.0], [2.2, v(-13.0, 3.1, -14.8), v(-14.1, 4.05, -19), 28.0]]},
		{"id": "rival_mint", "len": 2.0, "stage": Heroes.Mint, "grade": &"none", "sun": [42, 15], "clear": [[8, -26, 6.0], [6, -22, 4.0]], "handheld": 0.5, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(7.6, 0.75, -21.6), v(7.0, 1.0, -26), 32.0], [2.0, v(7.4, 0.8, -21.9), v(6.6, 1.05, -26), 32.0]]},
		{"id": "rival_ember", "len": 3.0, "stage": Heroes.Ember, "grade": &"ember", "sun": [-14, 9], "clear": [[0, -30, 10.0], [0, -23, 6.0]], "handheld": 0.4, "dof": 0.06, "depth": 1.6,
			"cam": [[0, v(1.4, 0.45, -21.2), v(0.1, 0.75, -26), 38.0], [3.0, v(0.8, 0.55, -22.2), v(0, 1.35, -26), 32.0]]},
		# 134-150: build, then hand the camera to the player.
		{"id": "workshop", "len": 7.0, "stage": Heroes.Workshop, "grade": &"warm", "sun": [26, 17], "gobo": [6.0, 1.4], "dissolve": 0.8, "clear": [[5.5, -1.5, 3.0], [8.5, -2.5, 2.5]], "handheld": 0.25, "dof": 0.06, "depth": 2.0,
			"cam": [[0, v(4.4, 0.75, 0.9), v(7.9, 0.95, -3.0), 38.0], [3.0, v(6.0, 0.95, 1.0), v(8.5, 0.95, -3.0), 36.0], [4.6, v(6.7, 1.0, 0.9), v(8.4, 0.8, -2.8), 35.0], [7, v(6.9, 1.0, 0.7), v(8.3, 0.72, -2.7), 31.0]]},
		{"id": "handover", "len": 9.0, "stage": Heroes.Handover, "grade": &"none", "dissolve": 1.0, "reveal": true, "handover": true, "handheld": 0.2, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(-1.5, 1.05, -1.6), v(0.05, 1.18, 1.5), 32.0], [3.0, v(-1.9, 1.12, -0.6), v(0.05, 1.16, 1.5), 34.0], [5.4, v(-2.3, 1.5, 2.6), v(0.1, 1.2, 0.2), 50.0], [7.0, v(-1.2, 1.75, 4.8), v(0, 1.2, -1.5), 62.0]]},
	]
