"""The opening, 0-150 s, written to the timeline in docs/ARCHITECTURE.md and the
narration cues in docs/NARRATION.md. It ends on a held D that `explore` picks up."""
import numpy as np
from orchestra import Score, SR
from scores import themes

LENGTH = 157.0
MARKS = [(0, "dawn"), (16, "descent"), (30, "history"), (58, "war"), (84, "climax"), (88, "drop"),
	(90, "petal"), (112, "Pip"), (125, "rivals"), (134, "resolve"), (150, "explore")]


def before_the_drop():
	s = Score(92.0, 11)

	# 0-16 dawn: held fifths, one flute with the shape of Pip's theme, far too slow to recognise
	a = s.section(0, 60)
	a.bass("basses", 0, "D:8 B:4 A:5", "D2", 50)
	a.mel("celli", 0, "D3+A3:4 D3+B3:4 F#3+B3:4 E3+A3:5", 50)
	a.mel("violins2", 1, "A5:7 F#5+B5:4 E5+A5:5", 40)
	a.dyn(["basses", "celli"], (0, 20), (3, 70), (7, 82), (8, 72), (12, 84), (15, 92), (16.8, 60))
	a.dyn("violins2", (0, 10), (5, 62), (9, 55), (13, 74), (16.5, 40))
	a.mel("flute", 1.5, "D5:1.5 E5:.5 F#5:1 A5:2 | B5:2.5 A5:1 | F#5:1.5 E5:.5 D5:1 E5:3", 74)
	a.dyn("flute", (0, 80), (4, 104), (7, 112), (9, 96), (12, 104), (15.5, 60))
	a.mel("clarinet", 9.5, "D4:1 F#4:1 A4:1.5 r:.5 G4:1 E4:2", 52)
	a.mel("celesta", 5, "A6:1 r:3 B6:1 r:2.5 A6:.5 E7:2", 40)
	a.arp("harp", 14, "A:2", "A3", "E6", .125, 50, "up", 6)

	# 16-30 descent: harp falls, violins climb, little feet appear underneath
	b = s.section(16, 120)
	ch = "D:4 A/C#:4 Bm:4 F#m/A:4 G:4 Bb:4 Asus4:2 A:2"
	for i, (c, lo, hi) in enumerate((("D", "D4", "D7"), ("A", "C#4", "C#7"), ("Bm", "B3", "B6"), ("F#m", "A3", "A6"),
			("G", "G3", "G6"), ("Bb", "F3", "F6"), ("A", "E3", "E6"))):
		b.arp("harp", i * 4, c + ":4", lo, hi, .25, 74 - i, "down", 5)
	b.mel("violins", 0, "F#4:4 A4:4 B4:4 C#5:4 D5:4 F5:4 E5:2 C#5:2", 68)
	b.mel("violins2", 0, "D4:4 E4:4 F#4:4 A4:4 B4:4 D5:4 D5:2 A4:2", 64)
	b.pads("violas", 0, ch, "A3", "F4", 2, 62)
	b.bass("celli", 0, ch, "D3", 68)
	b.bass("basses", 8, "Bm:4 F#m/A:4 G:4 Bb:4 A:4", "D2", 66)
	b.dyn(["violins", "violins2", "violas", "celli", "basses"], (0, 50), (8, 74), (16, 90), (22, 108), (26, 112), (28.6, 40))
	b.mel("flute", 0, "A5:3 B5:1 A5:3 F#5:1 D5:4", 62)
	b.mel("pizz", 16, "G4:.5 B4:.5 D5:.5 B4:.5 G4:.5 D5:.5 B4:.5 G4:.5 | F4:.5 Bb4:.5 D5:.5 Bb4:.5 F4:.5 D5:.5 Bb4:.5 F4:.5", 72, leg=.6)
	b.mel("bassoon", 16, "G2:1' D3:1' G2:1' B2:1' | Bb2:1' F3:1' Bb2:1' D3:1' | A2:3", 66)
	b.roll("kit", 25, 3, 49, 14, 52, .09)
	b.roll("timpani", 25.5, 2.5, "A2", 24, 66)

	# 30-58 a century of history: the head of the theme in the minor, low
	c = s.section(30, 240 / 3.5)
	ch = "Dm:4 Bb:4 Gm:4 A:4 Dm/F:4 Gm:4 Eb:4 A7:4"
	c.note("timpani", 0, 3, "D2", 70)
	c.note("bells", 0, 4, "D4", 54)
	lament = "D3:1.5 E3:.5 F3:1 A3:1 | Bb3:3 A3:1 | G3:1.5 A3:.5 Bb3:1 D4:1 | C#4:3 A3:1 | D4:1.5 C4:.5 A3:1 F3:1 | Bb3:2 G3:2 | G3:1 Bb3:1 Eb4:2 | D4:1 C#4:3"
	c.mel(["solo_cello", "celli"], 0, lament, 82, shape=12)
	c.bass("basses", 0, ch, "D2", 70)
	c.pads("violins2", 0, ch, "D3", "D4", 3, 48)
	c.pads("choir", 16, "Dm/F:4 Gm:4 Eb:4 A7:3.6", "D3", "F4", 3, 52)
	c.mel("violins", 16, "A4:3 G4:1 | D5:2 Bb4:2 | G4:2 Bb4:1 C5:1 | E5:1 C#5:2.6", 70, shape=10)
	c.mel("horn_eng", 8, "r:1 D5:1 C5:.5 Bb4:.5 A4:1 | G4:1 E4:3", 66)
	c.mel("horns", 24, "Eb3+Bb3:4 | E3+A3:3.7", 60)
	for bar in range(1, 8):
		c.mel("timpani", bar * 4, "D2:.4 D2:1", 44 + bar * 3)
		c.arp("harp", bar * 4, ["", "Bb", "Gm", "A", "Dm", "Gm", "Eb", "A"][bar] + ":2", "D3", "A4", .5, 44, "up", 4)
	c.dyn(["solo_cello", "celli"], (0, 70), (5, 96), (8, 84), (12, 100), (16, 88), (24, 102), (28, 118), (31.8, 110))
	c.dyn(["basses", "violins2", "violins", "choir"], (0, 50), (8, 66), (16, 74), (24, 88), (28, 106), (31.7, 118))
	c.roll("kit", 28, 3.9, 38, 14, 70, .06)
	c.roll("timpani", 28, 3.9, "A2", 26, 84)

	# 58-88 war: 60 beats. The scoop falls at 64.2 (12.4), full battle from 69.8 (24), climax at beat 52
	w = s.section(58, 120, .7)
	strings = ["celli", "violas"]
	ost = {"Dm": "D3 D3 F3 D3 Eb3 D3 C#3 D3", "Eb": "Eb3 Eb3 G3 Eb3 Bb3 G3 Eb3 D3", "Gm": "G3 G3 Bb3 G3 A3 G3 F#3 G3",
		"A": "A3 A3 C#4 A3 Bb3 A3 G3 E3", "Bb": "Bb3 Bb3 D4 Bb3 C4 Bb3 A3 F3", "Fm": "F3 F3 Ab3 F3 G3 F3 E3 F3",
		"G#dim": "G#3 G#3 B3 G#3 D4 B3 G#3 F3"}
	plan = ["Dm", "Dm", "Dm", "Eb", "Dm", "Bb", "Gm", "A", "Dm", "Fm", "G#dim", "A", "A"]
	for i, name in enumerate(plan):
		w.mel(strings, i * 4, " ".join(n + ":.5" + ("!" if k in (0, 3, 6) else "") for k, n in enumerate(ost[name].split())), 74 + i * 2, leg=.62, shape=0)
		w.bass("basses", i * 4, name + ":4", "D2", 88, [(0, 1.4, "r"), (1.5, 1.4, "r"), (3, .9, "r")])
		w.hits("taiko", i * 4, "X..g x.g. x.g. X.x." if i < 6 else "X.gx x.gx x.gx X.xx", "D3" if i % 2 else "C3", .25, 78 + i * 2)
		w.hits("toms", i * 4, "....x..g ....x.xx" if i < 6 else "g.x.x.xg g.x.xxxx", "A2", .25, 66 + i * 2)
	w.hits("timpani", 0, "X.....X. ....X...", "D2", .25, 80, 5)
	w.hits("timpani", 20, "X.....X. ..X.X.X.", "D2", .25, 88, 8)
	war = "D4:1.5 D4:.5 A4:2 | Bb4:1 A4:1 F4:2 | G4:1.5 F4:.5 Eb4:2 | D4:1 C#4:1 E4:2"
	w.mel("trombones", 4, "D3:1 Eb3:.5 D3:.5 Ab3:2! | r:4", 88)      # Ember's figure, half heard
	w.mel(["violins", "tremolo"], 8, "D5:2 Eb5:2 | G5:.4 F#5:.4 F5:.4 E5:.4 Eb5:.4 D5:.4 C#5:.4 C5:.4 B4:.4 Bb4:.4", 82)  # the scoop falls
	w.note("taiko", 13.5, 3, "C2", 122); w.note("kit", 13.5, 5, 57, 100); w.note("tuba", 13.5, 2.4, "Eb2", 104)
	w.mel("horns", 16, war, 96)
	w.mel("trombones", 16, "D3+A3:4 | Bb2+F3:4 | G2+D3:4 | A2+E3:4", 82)
	w.mel(["violins", "violins2"], 24, "r:.5 A5:.5' A5:.5' Bb5:.5' A5:1 F5:1 | r:.5 E5:.5' E5:.5' F5:.5' G5:1 C#5:1", 88)
	w.mel(["trumpets", "horns"], 32, "D5:1.5 D5:.5 A5:2 | C5:1.5 Db5:.5 Ab5:2 | B4:1 D5:1 F5:1 G#5:1 | A5:1.5 G5:.5 E5:1 C#5:1 | E5:.5 F5:.5 G5:.5 A5:.5 Bb5:1 C#6:1", 100, up=-5 + 5)
	w.mel(["trombones", "tuba"], 32, "D3:4 | F3:4 | G#2:4 | A2:4 | A2:2 A2:1 A2:1", 100)
	w.pads("choir", 32, "Dm:4 Fm:4 G#dim:4 A7:4 A7:4", "A3", "E5", 4, 88)
	runs = "D5 E5 F5 G5 A5 G5 F5 E5 | F5 G5 Ab5 Bb5 C6 Bb5 Ab5 G5 | G#5 A5 B5 C6 D6 C6 B5 A5 | A5 Bb5 C#6 D6 E6 D6 C#6 Bb5"
	for i, bar in enumerate(runs.split("|")):
		w.mel(["violins", "violins2"], 32 + i * 4, " ".join(n + ":.25" for n in bar.split() * 2), 84 + i * 3, shape=0)
	w.mel(["violins", "violins2"], 48, " ".join(n + ":.25" for n in "A5 Bb5 C#6 D6 E6 D6 E6 F6 G6 F6 G6 A6 Bb6 A6 Bb6 C#7".split()), 100, shape=0)
	w.roll("kit", 44, 8, 38, 26, 112, .055)
	w.roll("timpani", 48, 4, "A2", 60, 122, .06)
	for beat in (16, 32, 40):
		w.note("kit", beat, 5, 49, 92)
	# climax: Pip's theme turned to the minor by everyone at once, cut off mid-phrase
	for beat, p in ((52, 57), (52, 49), (56, 49)):
		w.note("kit", beat, 6, p, 118)
	w.note("bells", 52, 6, "D4", 110)
	w.mel(["trumpets", "horns", "violins"], 52, "D5:1! E5:.5! F5:.5! A5:2! | Bb5:2.5! A5:1.4!", 114)
	w.mel("violins2", 52, "D6:1 E6:.5 F6:.5 A6:2 | Bb6:2.5 A6:1.4", 108)
	w.mel(["trombones", "choir"], 52, "D3+A3+D4+F4:4 | G3+Bb3+D4+G4:2.5 A3+C#4+E4+A4:1.4", 112)
	w.mel(["tuba", "basses"], 52, "D2:4 | G2:2.5 A2:1.4", 112)
	w.mel(strings, 52, "D3:.5! A3:.5 D4:.5 A3:.5 D3:.5! A3:.5 D4:.5 A3:.5 | G3:.5! D4:.5 G4:.5 D4:.5 G3:.5! A3:.5 C#4:.5 E4:.4", 106, leg=.8)
	for beat in (52, 53.5, 55, 56, 57.5, 58.5, 59, 59.5):
		w.note("taiko", beat, 1.5, "C2", 120); w.note("timpani", beat, 1.2, "D2" if beat < 58 else "A2", 118)
	everyone = ["horns", "trombones", "tuba", "basses", "celli", "violas", "violins", "violins2"]
	w.dyn(everyone, (0, 74), (15, 88), (24, 94), (32, 104), (44, 108), (47, 98), (51.8, 122), (52, 127), (60, 127))
	w.dyn("choir", (31, 70), (44, 96), (52, 122), (60, 127))
	s.gain.update(choir=1.0, violins=1.0)
	return s


def after_the_drop():
	s = Score(LENGTH, 12)
	# 88-90: one high harmonic left ringing
	n = s.section(88, 60)
	n.note("violins2", .1, 3.2, "A6", 34)
	s.dyn["violins2"] = [(0, 0), (88, 0), (89, 42), (90.5, 30), (91.3, 0), (98.5, 0), (99.5, 50)]

	# 90-112 the white petal: 8 bars of 3. One oboe; strings come to it, and the third turns major
	p = s.section(90, 24 / 22 * 60)
	p.mel("musicbox", 0, "D5:3 r:3 A5:3 F5:3", 34)
	p.mel("oboe", .5, "A4:.5 D5:1 E5:1 | F5:2 E5:1 | C5:1.5 D5:.5 A4:1 | Bb4:2.6", 72)
	s.dyn["oboe"] = [(90, 70), (93, 98), (96, 106), (99, 88), (101, 70)]
	p.pads("violins2", 9.5, "Bb:2.5 Bbadd9:3 C:3 Dsus4:3 D:3.2", "F3", "D5", 4, 58)
	p.bass("celli", 9.5, "Bb:2.5 Bb:3 C/G:3 D:3 D:3.2", "D3", 60)
	p.bass("basses", 12, "Bb:3 C:3 D:6.2", "D2", 58)
	p.mel(["solo_violin", "violins"], 12, "D5:1 F5:1 G5:1 | E5:2 G5:1 | A5:2 G5:1 | F#5:3.3", 66, shape=12)
	p.mel("flute", 21, "r:.5 A5:.5 D6:2.2", 48)
	p.arp("harp", 12, "Bb:3 C:3 Dsus4:3 D:3", "D3", "D6", .5, 54, "wave", 4)
	for part in ("celli", "basses", "violins", "solo_violin"):
		s.dyn[part] = [(98, 40), (101, 62), (107, 98), (109.5, 104), (112, 70), (112.3, 96)]
	s.dyn["violins2"] += [(107, 88), (112, 60), (112.6, 90)]

	# 112-125 Pip's theme, whole for the first time. Juniper (glockenspiel, 119.2) and Moss (bassoon) join
	t = s.section(112, 24 / 13 * 60)
	t.mel("clarinet", 0, themes.PIP_A[:themes.HALF], 88)
	t.mel(["clarinet", "flute"], 12, themes.PIP_A[themes.HALF:], 86)
	t.mel("glock", 12, themes.PIP_A[themes.HALF:], 62, up=12)
	t.mel("bassoon", 12, "G2:1' D3:1' B2:1' | E3:1' G3:1' B3:1' | E3:1' C3:1' G3:1' | D3:1 A2:1 D3:.7", 80)
	themes.waltz(t, 0, themes.PIP_A_CHORDS, "pizz_low", "pizz", 74)
	t.arp("harp", 0, themes.PIP_A_CHORDS, "D4", "D6", .5, 48, "wave", 3)
	t.pads("violas", 12, "G:3 Em7:3 C:3 D:2.6", "D3", "B4", 3, 46)
	t.hits("woodblock", 0, "X...x.x.....", "C5", .25, 48, 8)

	# the rivals: Onyx 125.0, Vale 126.8, Mint 129.0, Ember 131.2
	themes.onyx(s.section(125.0, 133), 0)
	themes.vale(s.section(126.8, 120), 0)
	themes.mint(s.section(129.0, 150), 0)
	themes.ember(s.section(131.2, 128), 0)

	# 134-150 the theme with everyone behind it: 10 bars of 3
	f = s.section(134, 30 / 16 * 60)
	f.mel(["horns", "violins"], 0, themes.PIP_A, 92, shape=10)
	f.mel(["violins2", "flute"], 12, themes.PIP_A[themes.HALF:], 88, up=12)
	f.mel("trumpets", 12, "r:3 | G4+B4:3 | G4+C5:3 | F#4+A4:3", 74)
	f.pads("violas", 0, themes.PIP_A_CHORDS, "D3", "D5", 3, 74)
	f.pads("trombones", 0, themes.PIP_A_CHORDS, "D3", "D4", 3, 62)
	f.bass("basses", 0, themes.PIP_A_CHORDS, "D2", 86)
	f.bass("celli", 0, themes.PIP_A_CHORDS, "D3", 78, [(0, 1, "r"), (1, 1, "5"), (2, 1, "8")])
	f.arp("harp", 0, themes.PIP_A_CHORDS, "D3", "F#6", .25, 58, "wave", 5)
	f.hits("timpani", 0, "X.....x.x...", "D2", .25, 72, 7)
	f.hits("taiko", 0, "X...g.x.g.x.", "C3", .25, 60, 7)
	f.note("kit", 0, 5, 49, 84)
	f.roll("kit", 18, 3, 49, 12, 60, .08); f.roll("timpani", 19.5, 1.5, "A2", 40, 92, .07)
	f.note("kit", 21, 6, 57, 92); f.note("timpani", 21, 3, "D2", 104)
	# last chord thins to the open fifth that explore starts on
	f.mel(["violins", "violins2"], 24, "A5:3 F#5:3 | D5+A5:4", 58)
	f.mel("horns", 24, "D3+A3:6", 60)
	f.mel("violas", 24, "D4+F#4+A4:6 D4+A4:6", 60)
	f.mel(["celli", "basses"], 24, "D3:6 D3:8", 64)
	f.mel("clarinet", 24, "r:1 D5:.5 E5:.5 F#5:1 | A5:4", 58)
	f.arp("harp", 24, "D:3", "D3", "D6", .25, 50, "up", 8)
	for part in ("violins", "violins2", "violas", "celli", "basses"):
		s.dyn.setdefault(part, [])
		s.dyn[part] += [(133.8, 84), (138, 100), (143, 114), (145.2, 122), (147, 100), (150, 78), (153.5, 40), (156, 0)]
	s.dyn["horns"] = [(124, 110), (134, 96), (145, 116), (147, 90), (150, 50)]
	return s


def compose():
	first, second = before_the_drop().render(decay=2.2), after_the_drop().render(decay=2.2)
	# the abrupt drop: everything stops at 88 with only a short ring
	t = np.arange(len(first)) / SR
	first *= np.interp(t, (0, 87.98, 88.12, 88.5, 89.3), (1, 1, .22, .06, 0))[:, None]
	second[:len(first)] += first
	# fader ride: quiet beats lifted, loud beats held back wherever the narrator speaks
	points = ((0, 1.2), (16, 1.1), (24, 1.05), (25, .85), (30, 1.1), (50, 1.0), (51, .85), (58, .85), (69, .66), (74, .66), (80, .85), (84, 1),
		(88, 1), (90, 1.35), (105, 1.15), (112, 1.05), (124, 1), (125, .85), (131, .72), (134, .72), (141, .72), (142.2, .62), (146, .66), (148, .95), (150, 1), (156.5, .9))
	ride = np.interp(np.arange(len(second)) / SR, *zip(*points))
	second *= ride[:, None]
	n = int(.6 * SR)
	second[-n:] *= np.linspace(1, 0, n)[:, None]
	return second
