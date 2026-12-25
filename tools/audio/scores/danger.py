"""Danger: something larger than you has noticed. 40 bars of 4 at 132 bpm, D phrygian."""
from orchestra import Score

BARS, BPM = 40, 132
LOOP = BARS * 4 * 60 / BPM
MARKS = [(b * 4 * 60 / BPM, n) for b, n in ((0, "stalk"), (8, "strike"), (24, "hide"), (32, "close in"))]


def compose():
	s = Score(LOOP + 5, 51)
	q = s.section(0, BPM, .7)
	at = lambda bar: bar * 4
	riff = {"D": "D3 D3 Eb3 D3 r F3 Eb3 D3", "Eb": "Eb3 Eb3 G3 Eb3 r Bb3 G3 Eb3", "Bb": "Bb2 Bb2 D3 Bb2 r F3 D3 Bb2",
		"G": "G2 G2 Bb2 G2 r D3 Bb2 G2", "Ab": "Ab2 Ab2 C3 Ab2 r Eb3 C3 Ab2", "A": "A2 A2 Bb2 A2 r E3 C#3 A2"}
	plan = "D D D Eb D D Eb D  D D Eb Eb D D Bb A  G G D D Eb Ab A A  D D D D Eb Eb D D  D Eb D Ab G Bb Eb A".split()
	assert len(plan) == BARS
	names = {"D": "Dm", "Eb": "Eb", "Bb": "Bb", "G": "Gm", "Ab": "Ab", "A": "A"}
	form = " ".join(names[p] + ":4" for p in plan)
	for i, p in enumerate(plan):
		hide = 24 <= i < 32
		line = " ".join("%s:.5%s" % (n, "" if n == "r" else "'" if hide else "") for n in riff[p].split())
		q.mel("pizz_low" if hide else "celli", at(i), line, 78 if hide else 84, leg=.7, shape=0)
		if not hide:
			q.hits("taiko", at(i), "X..x..x. ..x.X..." if i % 4 < 3 else "X..x..x. X.xxX.xx", "C3", .25, 80 if i >= 8 else 66)
			q.hits("kit", at(i), "g.gxg.gx g.gxg.xx", 37, .25, 50)
		else:
			q.hits("timpani", at(i), "x..g............", "D2", .25, 62)      # a heartbeat
		if i in (8, 16, 32):
			q.note("kit", at(i), 5, 49, 98)
		if i in (7, 23, 31, 39):
			q.roll("kit", at(i), 4, 38, 14, 84, .07); q.roll("timpani", at(i), 4, "A2", 30, 100)
	q.bass("basses", 0, form, "D2", 78, [(0, 3.6, "r")])
	q.pads("tremolo", 0, form, "A3", "F5", 3, 60)
	q.dyn("tremolo", *[(at(b), v) for b, v in ((0, 40), (3, 90), (4, 50), (7, 104), (8, 84), (15, 108), (23, 116), (24, 40), (28, 74), (31, 110), (32, 88), (39, 118), (40, 60))])
	# calls and answers
	q.mel("bassoon", at(2), "r:2 Ab3:1 G3:1 | Eb3:4", 72)
	q.mel("horn_eng", at(5), "r:1 D5:1 Eb5:2 | Db5:2 Bb4:2", 66)
	threat = "D4:1.5! Eb4:.5 D4:1 A4:1 | Ab4:3 G4:1 | Eb4:1.5 G4:.5 Bb4:1 G4:1 | Eb4:4 | D4:1.5! Eb4:.5 D4:1 A4:1 | C5:2 A4:1 F4:1 | D4:2 F4:2 | E4:2 C#4:2"
	q.mel(["horns", "trombones"], at(8), threat, 94)
	q.mel(["horns", "trumpets"], at(16), "D5:2! Bb4:1 G4:1 | A4:1 Bb4:1 D5:2 | F5:2 D5:1 A4:1 | D5:4 | G5:2 Eb5:1 Bb4:1 | C5:1 Eb5:1 Ab5:2 | A5:2 G5:1 E5:1 | C#5:4", 94)
	q.mel("violins", at(16), "G5:.25 A5:.25 Bb5:.25 A5:.25 G5:.5' G5:.5' Bb5:.25 A5:.25 G5:.25 F#5:.25 G5:1 | " * 2 + "D5:.25 E5:.25 F5:.25 E5:.25 D5:.5' D5:.5' F5:.25 E5:.25 D5:.25 C#5:.25 D5:1 | " * 2
		+ "Eb5:.25 F5:.25 G5:.25 F5:.25 Eb5:.5' Eb5:.5' G5:1 Bb5:1 | Ab5:.25 Bb5:.25 C6:.25 Bb5:.25 Ab5:.5' Ab5:.5' C6:1 Eb6:1 | C#6:1 E6:1 G6:1 E6:1 | C#6:4", 84, shape=0)
	q.pads("trombones", at(16), " ".join(form.split()[16:24]), "D3", "D4", 3, 80)
	# hiding: Pip's theme in the minor, half a breath
	q.mel("clarinet", at(24), "r:1 D5:1 E5:.5 F5:.5 A5:1 | Bb5:3 A5:1 | F5:2 E5:1 D5:1 | A4:4 | r:4 | r:1 G5:1 Bb5:1 G5:1 | F5:2 E5:1 F5:1 | D5:4", 70)
	q.mel("xylophone", at(25), "r:3 D6:.25 D6:.25 r:.5 | r:4 | r:2 Ab5:.25 D6:.25 r:1.5 | r:4 | r:3 Eb6:.25 Eb6:.25 Bb5:.5", 50)
	q.mel(["horns", "trumpets", "trombones"], at(32), "D4:1! Eb4:.5 D4:.5 A4:2! | G4:1! Bb4:.5 G4:.5 Eb4:2! | D4:1! F4:.5 A4:.5 D5:2! | C5:1! Ab4:.5 C5:.5 Eb5:2! | D5:2! Bb4:2 | D5:1 F5:1 Bb4:2 | G4:2! Bb4:2 | A4:2! C#5:2!", 100)
	q.pads("choir", at(32), " ".join(form.split()[32:]), "A3", "F5", 3, 74)
	return s.render(decay=1.7)
