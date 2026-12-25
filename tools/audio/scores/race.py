"""The race: garden-folk orchestra at full tilt. 64 bars of 4 at 152 bpm, D mixolydian.
Each rival's figure rides through once, answered by Pip's theme in long notes."""
from orchestra import Score

BARS, BPM = 64, 152
LOOP = BARS * 4 * 60 / BPM
MARKS = [(b * 4 * 60 / BPM, n) for b, n in ((0, "off"), (8, "reel"), (24, "Pip"), (40, "rivals"), (48, "climb"), (56, "last lap"))]


def compose():
	s = Score(LOOP + 5, 41)
	q = s.section(0, BPM, .6)
	at = lambda bar: bar * 4
	vamp = "D:4 D:4 C:4 G/B:4 "
	reel_ch = "D:4 D:4 G:4 A:4 D:4 Bm:4 C:4 D:4 "
	pip_ch = "D:4 D:4 G:4 G:4 Bm:4 Bm:4 A:4 A:4 G:4 G:4 Em7:4 Em7:4 C:4 C:4 D:4 D:4 "
	rival_ch = "Dm:4 Dm:4 Bb:4 A:4 Gm:4 Dm:4 Eb:4 A7:4 "
	climb = "Bm:4 G:4 A:4 F#m:4 G:4 Em:4 A7sus4:4 A7:4 "
	last = "D:4 G:4 Bm:4 A:4 G:4 Em7:4 C:4 A7:4 "
	form = vamp * 2 + reel_ch * 2 + pip_ch + rival_ch + climb + last
	assert len(form.split()) == BARS
	# engine room
	for bar in range(BARS):
		big = bar >= 8
		fill = bar % 8 == 7
		q.hits("taiko", at(bar), "X..x..x. X.x..x.." if not fill else "X..x..x. X.xxX.xx", "D3", .25, 84 if big else 74)
		q.hits("toms", at(bar), "..x...x. ..x...xg" if not fill else "..x...xx xxxxX.X.", "D4", .25, 60)
		q.hits("kit", at(bar), "....x..g ....x.gg", 38 if big else 37, .25, 58)
		q.hits("kit", at(bar), "x.g.x.g. x.g.x.gg", 54, .25, 44)
		if bar in (8, 24, 40, 48, 56):
			q.note("kit", at(bar), 5, 49, 96)
		if fill:
			q.roll("kit", at(bar) + 2, 2, 49, 10, 54, .08)
	q.bass("pizz_low", 0, form, "D3", 92, [(0, .7, "r"), (1.5, .5, "r"), (2, .7, "5"), (3, .5, "8"), (3.5, .5, "5")])
	q.bass("basses", at(8), " ".join(form.split()[8:]), "D2", 78, [(0, 1.4, "r"), (1.5, 1.4, "r"), (3, 1, "5")])
	q.arp("banjo", 0, " ".join(form.split()[:40]), "D4", "A5", .25, 62, [0, 2, 3, 1, 2, 4, 3, 2], .9)
	q.arp("violas", at(8), " ".join(form.split()[8:]), "A3", "A4", .25, 62, [0, 1, 0, 2, 1, 0, 2, 1], .7)
	# the reel
	reel = ("D5:.5 F#5:.25 A5:.25 F#5:.5 D5:.5 E5:.5 F#5:.25 G5:.25 A5:1 | B5:.5 A5:.25 F#5:.25 A5:.5 F#5:.5 E5:.5 D5:.5 E5:1 | "
		"G5:.5 B5:.25 A5:.25 G5:.5 F#5:.5 G5:.5 A5:.25 B5:.25 D6:1 | C#6:.5 A5:.5 E5:.5 A5:.5 C#6:.5 B5:.25 A5:.25 E5:1 | "
		"D5:.5 F#5:.25 A5:.25 F#5:.5 D5:.5 E5:.5 F#5:.25 G5:.25 A5:1 | B5:.5 D6:.5 C#6:.25 B5:.25 F#5:.5 B5:.5 A5:.25 F#5:.25 D5:1 | "
		"E5:.5 G5:.25 C6:.25 G5:.5 E5:.5 C5:.5 E5:.5 G5:1 | F#5:.5 A5:.25 F#5:.25 E5:.5 C5:.5 D5:1! D5:1!")
	q.mel(["fiddle", "solo_violin"], at(8), reel, 88, shape=4)
	q.mel(["violins", "piccolo", "fiddle"], at(16), reel, 86, shape=4)
	stabs = "r:1.5 F#4+A4:.5! r:1 F#4+A4:.5! r:.5 | r:4 | r:1.5 G4+B4:.5! r:1 G4+B4:.5! r:.5 | r:2 E4+A4:1! E4+A4:1! | r:1.5 F#4+A4:.5! r:1 F#4+A4:.5! r:.5 | r:4 | E4+G4:2 G4+C5:2 | F#4+A4:1 r:1 F#4+A4:1! F#4+A4:1!"
	q.mel("horns", at(16), stabs, 82)
	q.mel("horns", at(4), "D4:3 A3:1 | D4:2 E4:1 F#4:1 | E4:3 C4:1 | D4:3 r:1", 80)
	# Pip's theme, augmented over the gallop
	wide = ("D5:2 E5:1 F#5:1 | A5:4 | B5:4 | A5:4 | F#5:3 E5:1 | D5:4 | E5:4 | r:4 | D5:2 E5:1 F#5:1 | A5:4 | D6:4 | B5:4 | A5:2 G5:1 F#5:1 | E5:4 | D5:6 r:2")
	q.mel(["horns", "violins"], at(24), wide, 90, shape=8)
	q.mel("trumpets", at(32), wide[wide.index("r:4 |") + 6:], 74)
	q.pads("trombones", at(24), pip_ch, "D3", "D4", 3, 58)
	q.mel("piccolo", at(24), "r:4 | r:2 A6:.25 F#6:.25 D6:.25 F#6:.25 A6:1 | r:4 | r:2 B6:.25 G6:.25 D6:.25 G6:.25 B6:1 | r:4 | r:2 F#6:.25 D6:.25 B5:.25 D6:.25 F#6:1 | r:4 | C#6:.5 E6:.5 A6:1 r:2", 58)
	# rivals: Onyx, Vale, Mint, Ember, two bars each
	q.mel(["tuba", "trombones"], at(40), "D3:1.5! A2:1.5! Bb2:1 | A2:3 r:1", 104)
	q.mel(["horn_eng", "violins2"], at(42), "F5:1.5 E5:.5 D5:1 Bb4:1 | C#5:1 E5:.5 Eb5:.5 C#5:2", 86)
	q.mel(["xylophone", "pizz"], at(44), "D5:.25! D5:.25 G5:.25! D5:.25 Bb5:.25 A5:.25 r:.25 G5:.25! D5:.25! D5:.25 G5:.25! D5:.25 Bb5:.5 D6:.5 | A5:.25! D5:.25 F5:.25! D5:.25 A5:.25 G5:.25 r:.25 F5:.25! D5:.25! F5:.25 A5:.25! D6:.25 F6:.5 D6:.5", 94, leg=.7)
	q.mel(["trombones", "trumpets"], at(46), "Eb4:1! D4:.5 Eb4:.5 Bb4:2! | A4:1! G4:.5 E4:.5 C#4:2!", 104)
	q.pads("tremolo", at(40), rival_ch, "D3", "F4", 3, 62)
	# climb: sequence upward, then the last lap with everybody
	q.mel(["violins", "solo_violin"], at(48), "B4:.5 C#5:.5 D5:.5 F#5:.5 B5:2 | B5:.5 A5:.5 G5:.5 D5:.5 B4:2 | C#5:.5 D5:.5 E5:.5 A5:.5 C#6:2 | C#6:.5 B5:.5 A5:.5 F#5:.5 C#5:2 | D5:.5 E5:.5 G5:.5 B5:.5 D6:2 | E5:.5 F#5:.5 G5:.5 B5:.5 E6:2 | D6:1 E6:1 D6:1 A5:1 | C#6:1 D6:1 E6:2", 88)
	q.pads("horns", at(48), climb, "A3", "E5", 3, 70)
	q.pads("trombones", at(48), climb + last, "D3", "D4", 3, 70)
	pip_fast = "D5:1.5 E5:.5 F#5:.5 A5:1.5 | B5:3 A5:1 | F#5:2 E5:1 D5:1 | E5:4 | D5:1.5 E5:.5 F#5:.5 A5:1.5 | D6:3 B5:1 | A5:1 G5:1 F#5:1 E5:1 | E5:2 C#5:2"
	q.mel(["horns", "trumpets", "violins"], at(56), pip_fast, 94, shape=8)
	q.mel(["piccolo", "fiddle"], at(56), pip_fast, 74, up=12)
	q.hits("timpani", at(56), "X.....x. X...x.x.", "D2", .25, 88, 2)
	q.hits("timpani", at(62), "X.....x. X.x.x.xx", "A2", .25, 92, 2)
	q.dyn("violins", (0, 100), (at(48), 88), (at(55), 118), (at(64), 118))
	s.gain.update(violas=-2, banjo=-2, trombones=-1)
	return s.render(room=.7, decay=1.4)
