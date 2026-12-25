"""The workshop: ticking, tapping, thinking. 32 bars of 4 at 104 bpm in G."""
from orchestra import Score

BARS, BPM = 32, 104
LOOP = BARS * 4 * 60 / BPM
MARKS = [(b * 4 * 60 / BPM, n) for b, n in ((0, "bench"), (8, "tune"), (16, "idea"), (24, "together"))]


def compose():
	s = Score(LOOP + 5, 31)
	q = s.section(0, BPM)
	at = lambda bar: bar * 4
	a = "G:4 Em:4 C:4 D7:4 G:4 E7:4 Am7:2 D7:2 G:4"
	b = "Em:4 A7:4 Dm7:4 G7:4 C:4 Cm6:4 G/D:2 D7:2 G:4"
	form = " ".join([a, a, b, a])
	# bench rhythm: wood, tin and a slow clock
	for bar in range(BARS):
		q.hits("woodblock", at(bar), "x.g.x.gg x.g.xg.g", "C5" if bar % 2 else "E5", .25, 46)
		q.hits("kit", at(bar), "....g.......x...", 37, .25, 52)
		if bar % 4 == 3:
			q.hits("kit", at(bar), "..........x.x.X.", 81, .25, 44)
	q.bass("pizz_low", 0, form, "G2", 82, [(0, .8, "r"), (1.5, .4, "5"), (2, .8, "8"), (3, .5, "5")])
	for n in range(0, 32, 8):
		q.arp("marimba", at(n), b if n == 16 else a, "D4", "D5", .5, 60, [0, 2, 1, 3, 2, 1, 3, 1], .8)
	# clarinet and bassoon trade a tune made of Pip's rising steps
	tune = ("G4:.5' A4:.5' B4:.5 D5:1 E5:.5 D5:1 | B4:.5 G4:.5 E4:1 r:.5 F#4:.5 G4:.5 A4:.5 | G4:.5 E4:.5 C5:1 B4:.5 A4:.5 G4:1 | A4:2.5 r:.5 D4:.5' D4:.5' | "
		"G4:.5' A4:.5' B4:.5 D5:1 E5:.5 D5:1 | G#4:.5 B4:.5 E5:1 r:.5 D5:.5 C5:.5 B4:.5 | A4:.5 C5:.5 E5:.5 G5:.5 F#5:.5 D5:.5 C5:.5 A4:.5 | G4:1' D5:.5' B4:.5' G4:1' r:1")
	q.mel("clarinet", at(8), tune, 78)
	q.mel("bassoon", at(8), "r:4 | r:2 E3:.5' G3:.5' B3:1 | r:4 | F#3:.5' A3:.5' C4:.5' A3:.5' D3:1 r:1 | r:4 | r:2 E3:.5' G#3:.5' B3:1 | r:4 | G3:1' D3:1' G2:1' r:1", 74)
	q.mel("oboe", at(16), "B4:1.5 C5:.5 B4:1 G4:1 | A4:1 C#5:1 E5:2 | F5:1.5 E5:.5 D5:1 A4:1 | B4:1 D5:1 F5:2 | E5:1.5 D5:.5 C5:1 E5:1 | Eb5:1.5 D5:.5 C5:1 A4:1 | B4:1 D5:1 C5:1 A4:1 | G4:3 r:1", 74, shape=10)
	q.pads("violas", at(16), b, "E3", "C5", 3, 50)
	q.mel("vibes", at(16), "r:3 E5:1 | r:3 G5:1 | r:3 A5:1 | r:3 F5:1 | r:3 G5:1 | r:3 G5:1 | r:4 | B5:1 D6:1 G5:2", 46)
	q.mel(["pizz", "marimba"], at(24), tune, 78, leg=.7)
	q.mel("flute", at(24), tune, 66, up=12, leg=.7)
	q.pads("violins2", at(24), a, "G3", "G5", 3, 46)
	q.mel("glock", at(24), "r:3 D6:.5' G6:.5' | r:4 | r:3 E6:.5' C6:.5' | r:4 | r:3 D6:.5' G6:.5' | r:4 | r:4 | r:2 G6:1", 44)
	q.mel("celesta", at(0), "r:2 D6:.5 B5:.5 G5:1 | r:4 | r:2 E6:.5 C6:.5 G5:1 | r:4 | r:2 D6:.5 B5:.5 G5:1 | r:4 | r:4 | G5:.5 B5:.5 D6:1 r:2", 44)
	q.dyn(["violas", "violins2"], (0, 80), (at(16), 62), (at(20), 90), (at(24), 70), (at(29), 92), (at(32), 60))
	return s.render(room=.65, decay=1.1)
