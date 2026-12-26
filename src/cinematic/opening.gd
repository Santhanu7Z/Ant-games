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

## Cue, window, text. Mirrors docs/NARRATION.md; voice files are numbered from 1.
const LINES := [
	[3.0, 8.4, "My name's Juniper. I'm a leafcutter. This garden's pretty much the whole world to us, and there are five colonies trying to live in it."],
	[12.2, 8.0, "We've been at war since before my grandmother was born. If you ask who started it, everyone'll tell you it was somebody else."],
	[31.0, 8.6, "When I was little it was mostly raids. They'd come for our food stores, and a few days later we'd go for theirs."],
	[41.4, 8.0, "Then it rained for a week, and the fire ants' nest flooded. They lost more than a thousand in one night."],
	[50.6, 9.6, "Ember got the rest of them out. After that she went looking for higher ground, and she didn't care who was already living on it."],
	[64.0, 9.0, "Last summer somebody dropped an ice cream by the path. That's food for a whole winter, so every colony sent everyone they had."],
	[90.4, 6.8, "I was carrying people back until it got dark. The next morning I couldn't close my hands."],
	[98.4, 12.6, "Nobody had enough soldiers left to do it again. So Thistle got the leaders to sit down together, and they agreed to race for land instead."],
	[112.6, 8.0, "The first race is today. If we lose it, we lose land we can't really spare. Our driver's Pip."],
	[120.8, 3.9, "He's my best friend. He's also about half the size he should be."],
	[124.8, 6.2, "That's Onyx, from the carpenters. Vale's a weaver, and Mint's with the trap-jaws."],
	[131.4, 2.4, "And that's Ember."],
	[135.8, 6.4, "I told Pip I'd build him something that could keep up with them. I haven't started yet."],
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
		# 30-41: "mostly raids". Cuts on the bar.
		{"id": "raid_asleep", "len": 3.5, "stage": Raids.Asleep, "grade": &"memory", "sun": [-24, 18], "gobo": [6.0, 1.3], "dissolve": 0.7, "clear": [[0, -6, 5.0], [1, -3, 3.5]], "handheld": 0.2, "dof": 0.06, "depth": 1.8,
			"cam": [[0, v(2.50, 0.75, -2.30), v(0.3, 1.27, -7.2), 38.0], [3.5, v(2.68, 0.70, -2.69), v(0.6, 1.21, -7.1), 35.0]]},
		{"id": "raid_payback", "len": 3.5, "stage": Raids.Payback, "grade": &"memory", "sun": [-20, 16], "clear": [[14, -13, 5.5], [14, -9, 4.0]], "handheld": 0.2, "dof": 0.06, "depth": 1.8,
			"cam": [[0, v(12.88, 0.95, -7.00), v(13.4, 2.07, -14), 40.0], [3.5, v(13.67, 0.95, -7.26), v(13.8, 2.07, -14), 38.0]]},
		{"id": "raid_crossroads", "len": 4.0, "stage": Raids.Crossroads, "grade": &"memory", "grade_to": &"war", "sun": [14, 13], "clear": [[0, -13, 6.0], [0, -8, 4.0]], "handheld": 0.3, "dof": 0.05, "depth": 2.5,
			"cam": [[0, v(0.41, 0.80, -5.37), v(0, 1.67, -13), 42.0], [2.2, v(0.41, 0.75, -6.05), v(0, 1.60, -13), 38.0], [4.0, v(1.08, 0.60, -8.37), v(0.8, 0.89, -13), 34.0]]},
		# 41-62: the fire ants' flood, and where it sent them.
		{"id": "drowned", "len": 5.0, "stage": Flood.Drowned, "grade": &"storm", "sun": [10, 22], "dissolve": 0.5, "clear": [[0, -30, 10.5], [0, -23, 6.0]], "handheld": 0.7, "dof": 0.03, "depth": 6.0,
			"cam": [[0, v(3.0, 1.9, -20.4), v(0, 1.7, -31), 46.0], [2.6, v(2.6, 2.1, -21.0), v(0, 2.2, -31), 42.0], [5.0, v(2.2, 2.6, -20.6), v(0, 2.0, -31), 44.0]]},
		{"id": "rescue", "len": 4.4, "stage": Flood.Rescue, "grade": &"storm", "sun": [-26, 20], "clear": [[0, -30, 10.5], [0, -23, 6.0]], "handheld": 0.8, "dof": 0.06, "depth": 1.5,
			"cam": [[0, v(2.10, 2.30, -23.79), v(0.6, 2.89, -30.6), 38.0], [2.2, v(1.94, 2.35, -24.16), v(0.3, 3.09, -30.7), 36.0], [4.4, v(1.70, 2.40, -25.11), v(0.2, 3.29, -30.7), 28.0]]},
		{"id": "higher_ground", "len": 4.6, "stage": Flood.HigherGround, "grade": &"ember", "sun": [6, 10], "dissolve": 0.6, "on": [18.4, 8.0], "clear": [[18.4, 8.2, 4.0], [17.0, 11.6, 3.0]], "handheld": 0.15, "dof": 0.04, "depth": 4.0,
			"cam": [[0, v(16.98, -0.20, 15.06), v(18.8, 1.31, 7.8), 42.0], [4.6, v(15.58, -0.10, 14.78), v(17.4, 1.36, 8.2), 38.0]]},
		{"id": "settled", "len": 3.6, "stage": Flood.Settled, "grade": &"ember", "sun": [5, 9], "clear": [[0, -30, 10.5], [-7, -23, 7.0], [7, -23, 6.0]], "handheld": 0.2, "dof": 0.05, "depth": 5.0,
			"cam": [[0, v(1.9, 0.8, -17.4), v(0, 2.7, -31), 46.0], [3.6, v(1.4, 0.95, -19.2), v(0.1, 3.0, -31), 41.0]]},
		{"id": "take", "len": 3.4, "stage": Flood.Take, "grade": &"ember", "sun": [-8, 9], "clear": [[0, -28, 10.0], [0, -22, 6.0]], "handheld": 0.12, "dof": 0.05, "depth": 3.0,
			"cam": [[0, v(-1.57, 0.55, -18.01), v(0.3, 2.72, -27), 40.0], [3.4, v(-0.82, 0.60, -20.26), v(0.3, 2.33, -26), 36.0]]},
		# 62-88: the ice cream (impact 64.75), everyone, and the battle without words.
		{"id": "scoop", "len": 5.4, "stage": War.Scoop, "grade": &"memory", "grade_to": &"war", "sun": [28, 24], "clear": FIELD, "handheld": 0.5, "dof": 0.04, "depth": 7.0,
			"cam": [[0, v(3.4, 0.8, -8.6), v(0.6, 1.8, -17), 46.0], [1.8, v(3.2, 0.8, -8.8), v(0.2, 6.2, -20), 50.0], [2.85, v(3.2, 0.8, -8.8), v(0, 2.6, -20), 50.0], [5.4, v(3.0, 1.1, -8.2), v(0, 2.0, -20), 44.0]]},
		{"id": "everyone", "len": 2.6, "stage": War.Everyone, "grade": &"war", "sun": [-20, 13], "gobo": [6.0, 1.3], "clear": [[0, -6, 6.0], [1.5, -1, 4.0]], "handheld": 0.6, "dof": 0.06, "depth": 1.8,
			"cam": [[0, v(4.51, 0.70, -10.31), v(1.9, 1.91, -3), 42.0], [2.6, v(4.38, 0.70, -11.49), v(1.9, 1.84, -6), 40.0]]},
		{"id": "armies", "len": 5.8, "stage": War.Armies, "grade": &"war", "sun": [-22, 14], "clear": FIELD + [[-18, -20, 6.0], [16, -17, 5.0]], "handheld": 0.2, "dof": 0.0,
			"cam": [[0, v(-3, 13.5, 4.5), v(0, 0.5, -20), 50.0], [5.8, v(2.5, 6.5, -3.0), v(0, 1.4, -20), 48.0]]},
		{"id": "charge", "len": 3.2, "stage": War.Charge, "grade": &"war", "sun": [-18, 11], "clear": FIELD, "handheld": 1.3, "dof": 0.05, "depth": 3.0,
			"cam": [[0, v(-7.57, 1.05, -7.76), v(-12.2, 1.76, -15.4), 42.0], [2, v(-2.97, 0.95, -7.53), v(-7.6, 1.82, -15.4), 40.0], [4, v(3.76, 0.90, -8.46), v(-1.8, 1.89, -15.4), 40.0]]},
		{"id": "clash", "len": 2.6, "stage": War.Clash, "grade": &"war", "sun": [12, 13], "clear": FIELD, "handheld": 1.4, "dof": 0.03, "depth": 6.0,
			"cam": [[0, v(1.85, 2.50, -6.35), v(0, 1.35, -17), 50.0], [1.0, v(1.50, 2.10, -7.51), v(0, 1.49, -17), 48.0], [2.6, v(0.49, 1.60, -9.36), v(-0.2, 1.62, -17), 46.0]]},
		{"id": "pip_and_ember", "len": 2.4, "stage": War.Duel, "grade": &"war", "sun": [18, 14], "clear": FIELD, "handheld": 1.6, "dof": 0.08, "depth": 1.6, "flash": [2.3, 0.55],
			"cam": [[0, v(2.53, 1.00, -11.14), v(0.6, 1.30, -15), 40.0], [2.4, v(1.73, 0.75, -11.48), v(-0.2, 1.56, -15), 38.0]]},
		{"id": "above_it_all", "len": 4.0, "stage": War.Above, "grade": &"war", "grade_to": &"rain", "sun": [-50, 26], "clear": FIELD, "handheld": 0.4, "dof": 0.0,
			"cam": [[0, v(0.6, 5.0, -10.5), v(0, 0.4, -15.4), 50.0], [4, v(-0.8, 16.5, -11.0), v(0, 0, -18.5), 56.0]]},
		# 88: the drums stop.
		{"id": "aftermath", "len": 4.0, "stage": War.Aftermath, "grade": &"rain", "sun": [20, 24], "clear": FIELD, "handheld": 0.25, "dof": 0.07, "depth": 2.2,
			"cam": [[0, v(-2.58, 1.00, -9.21), v(-0.8, 1.00, -15), 40.0], [4.0, v(0.38, 0.95, -9.88), v(0.6, 0.94, -15), 36.0]]},
		{"id": "carrying", "len": 3.2, "stage": Truce.Carrying, "grade": &"rain", "grade_to": &"ember", "sun": [18, 7], "dissolve": 0.7, "clear": [[0, -6, 5.5], [0.5, -2, 3.5]], "handheld": 0.35, "dof": 0.08, "depth": 1.1,
			"cam": [[0, v(1.71, 0.85, -1.37), v(-1.3, 1.35, -6), 36.0], [3.2, v(2.34, 0.85, -1.72), v(0.6, 1.35, -6), 32.0]]},
		{"id": "hands", "len": 3.2, "stage": Truce.Hands, "grade": &"clearing", "sun": [-32, 16], "gobo": [4.0, 0.9], "dissolve": 0.8, "clear": [[0.4, -5, 4.0], [0.4, -2.5, 2.5]], "handheld": 0.12, "dof": 0.09, "depth": 0.8,
			"cam": [[0, v(1.70, 1.25, -2.35), v(0.45, 1.38, -5.4), 32.0], [3.2, v(1.44, 1.25, -2.46), v(0.4, 1.38, -5.4), 30.0]]},
		{"id": "white_petal", "len": 4.2, "stage": Truce.WhitePetal, "grade": &"rain", "grade_to": &"clearing", "sun": [4, 12], "dissolve": 0.7, "clear": FIELD, "handheld": 0.15, "dof": 0.06, "depth": 2.6,
			"cam": [[0, v(1.45, 0.75, -6.76), v(0, 2.00, -21), 34.0], [4.2, v(0.78, 0.90, -9.21), v(0, 1.69, -17), 31.0]]},
		{"id": "sit_down", "len": 4.8, "stage": Truce.SitDown, "grade": &"clearing", "sun": [28, 15], "gobo": [5.0, 1.1], "clear": FIELD, "handheld": 0.15, "dof": 0.05, "depth": 2.0,
			"cam": [[0, v(2.87, 1.55, -11.33), v(0.2, 1.19, -17), 38.0], [2.4, v(1.60, 1.45, -11.33), v(-0.4, 1.31, -17), 34.0], [4.8, v(0.88, 1.35, -11.66), v(-0.9, 1.25, -17), 30.0]]},
		{"id": "truce", "len": 4.6, "stage": Truce.Law, "grade": &"clearing", "grade_to": &"morning", "sun": [-24, 16], "dissolve": 0.6, "clear": FIELD, "handheld": 0.15, "dof": 0.03, "depth": 6.0,
			"cam": [[0, v(1.6, 1.3, -9.4), v(0, 1.0, -17), 38.0], [4.6, v(3.0, 6.4, -5.0), v(0, 0.8, -18), 44.0]]},
		# 112-134: who will race.
		{"id": "stakes", "len": 4.4, "stage": Heroes.Stakes, "grade": &"warm", "sun": [-26, 17], "gobo": [6.0, 1.3], "dissolve": 1.0, "clear": [[0, -9, 5.5], [0.5, -5, 3.5]], "handheld": 0.2, "dof": 0.06, "depth": 1.6,
			"cam": [[0, v(-1.82, 0.65, -4.22), v(-0.6, 0.88, -9), 38.0], [2.2, v(-1.09, 0.70, -4.21), v(0.8, 1.31, -10), 38.0], [4.4, v(-0.71, 0.70, -4.59), v(1.4, 1.44, -10.6), 35.0]]},
		{"id": "pip_hero", "len": 4.2, "stage": Heroes.PipHero, "grade": &"none", "sun": [3, 15], "on": [18.8, 7.9], "clear": [[18.6, 8.4, 1.5], [16.6, 11.0, 2.2]], "handheld": 0.15, "dof": 0.05, "depth": 2.5,
			"cam": [[0, v(16.0, 0.15, 11.9), v(19.0, 1.35, 7.6), 40.0], [4.2, v(16.7, 0.25, 11.0), v(18.8, 1.15, 7.9), 33.0]]},
		{"id": "pip_tries", "len": 4.4, "stage": Heroes.PipTries, "grade": &"warm", "sun": [-24, 18], "gobo": [5.0, 1.1], "clear": PLAZA, "handheld": 0.25, "dof": 0.07, "depth": 1.5,
			"cam": [[0, v(2.7, 0.75, 0.4), v(0.3, 0.95, -4.2), 40.0], [1.8, v(2.9, 0.7, 0.2), v(1.0, 0.75, -4.2), 38.0], [4.4, v(4.1, 0.75, 0.2), v(1.9, 0.95, -4.3), 38.0]]},
		{"id": "rival_onyx", "len": 1.8, "stage": Heroes.Onyx, "grade": &"none", "sun": [30, 14], "clear": POND, "handheld": 0.3, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(-15.90, 0.45, -8.30), v(-18.6, 2.40, -13.2), 38.0], [1.8, v(-16.16, 0.42, -8.85), v(-18, 2.62, -12.4), 34.0]]},
		{"id": "rival_vale", "len": 2.2, "stage": Heroes.Vale, "grade": &"none", "sun": [-22, 20], "clear": [[-14, -19, 5.0], [-14, -14.5, 3.5]], "handheld": 0.12, "dof": 0.08, "depth": 1.2,
			"cam": [[0, v(-12.43, 2.60, -13.88), v(-14.1, 4.17, -19), 34.0], [2.2, v(-12.88, 3.10, -14.33), v(-14.1, 4.22, -19), 28.0]]},
		{"id": "rival_mint", "len": 2.2, "stage": Heroes.Mint, "grade": &"none", "sun": [42, 15], "clear": [[8, -26, 6.0], [6, -22, 4.0]], "handheld": 0.5, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(7.65, 0.75, -21.20), v(7, 1.20, -26), 32.0], [2.0, v(7.47, 0.80, -21.53), v(6.6, 1.26, -26), 32.0]]},
		{"id": "rival_ember", "len": 2.8, "stage": Heroes.Ember, "grade": &"ember", "sun": [-14, 9], "clear": [[0, -30, 10.0], [0, -23, 6.0]], "handheld": 0.4, "dof": 0.06, "depth": 1.6,
			"cam": [[0, v(1.69, 0.45, -20.12), v(0.1, 1.12, -26), 38.0], [3.0, v(0.98, 0.55, -21.34), v(0, 2.03, -26), 32.0]]},
		# 134-150: build, then hand the camera to the player.
		{"id": "workshop", "len": 8.6, "stage": Heroes.Workshop, "grade": &"warm", "sun": [26, 17], "gobo": [6.0, 1.4], "dissolve": 0.8, "clear": [[5.5, -1.5, 3.0], [8.5, -2.5, 2.5]], "handheld": 0.25, "dof": 0.06, "depth": 2.0,
			"cam": [[0, v(4.01, 0.75, 1.34), v(7.9, 1.19, -3), 38.0], [4.0, v(5.72, 0.95, 1.45), v(8.5, 1.19, -3), 36.0], [6.2, v(6.51, 1.00, 1.32), v(8.4, 1.00, -2.8), 35.0], [8.6, v(6.74, 1.00, 1.08), v(8.3, 0.90, -2.7), 31.0]]},
		{"id": "handover", "len": 7.4, "stage": Heroes.Handover, "grade": &"none", "dissolve": 1.0, "reveal": true, "handover": true, "handheld": 0.2, "dof": 0.07, "depth": 1.4,
			"cam": [[0, v(-1.5, 1.05, -1.6), v(0.05, 1.18, 1.5), 32.0], [2.2, v(-1.9, 1.12, -0.6), v(0.05, 1.16, 1.5), 34.0], [4.0, v(-2.3, 1.5, 2.6), v(0.1, 1.2, 0.2), 50.0], [5.5, v(-1.2, 1.75, 4.8), v(0, 1.2, -1.5), 62.0]]},
	]
