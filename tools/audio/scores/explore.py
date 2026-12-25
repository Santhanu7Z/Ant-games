"""Exploring the garden: Pip's theme at walking pace. 56 bars of 3 at 96 bpm."""
from orchestra import Score
from scores import themes

BARS, BPM = 56, 96
LOOP = BARS * 3 * 60 / BPM
MARKS = [(b * 3 * 60 / BPM, n) for b, n in ((0, "open"), (8, "theme"), (16, "second half"), (24, "shade"), (32, "strings"), (40, "echo"), (48, "coda"))]


def compose():
	s = Score(LOOP + 6, 21)
	q = s.section(0, BPM)
	at = lambda bar: bar * 3
	intro = "D:3 Dadd9:3 G/D:3 D:3 D:3 Bm7:3 G:3 A7sus4:3"
	shade = "Bm:3 F#m:3 G:3 D/F#:3 Em:3 Bm:3 C:3 A7sus4:3"
	coda = "G:3 D/F#:3 Em7:3 D:3 G:3 C:3 A7sus4:3 D:3"
	whole = " ".join([intro, themes.PIP_A_CHORDS, themes.PIP_B_CHORDS, shade, themes.PIP_A_CHORDS, themes.PIP_B_CHORDS, coda])

	# floor: held strings, breathing in four-bar waves
	q.pads("violins2", 0, whole, "A3", "F#5", 3, 46)
	q.bass("celli", 0, whole, "D3", 50)
	q.bass("basses", at(8), whole.split(" ", 8)[8], "D2", 46)
	for part, lo, hi in (("violins2", 58, 86), ("celli", 62, 88), ("basses", 60, 84)):
		q.dyn(part, *[(at(b), lo if b % 4 == 0 else hi) for b in range(0, 57, 2)])
	# moving parts
	q.arp("harp", 0, intro, "D3", "A5", .5, 56, "wave", 4)
	themes.waltz(q, at(8), themes.PIP_A_CHORDS + " " + themes.PIP_B_CHORDS, "pizz_low", "guitar", 66)
	q.arp("guitar", at(24), shade, "B2", "F#4", .5, 56, "wave", 3)
	themes.waltz(q, at(32), themes.PIP_A_CHORDS, "pizz_low", "pizz", 70)
	q.arp("harp", at(32), themes.PIP_A_CHORDS + " " + themes.PIP_B_CHORDS, "D3", "D6", .5, 52, "wave", 4)
	themes.waltz(q, at(40), themes.PIP_B_CHORDS, "pizz_low", "guitar", 62)
	q.arp("harp", at(48), coda, "D3", "A5", .5, 52, "wave", 4)
	# tunes
	q.mel("clarinet", at(2), "r:1 A4:1 D5:1 | E5:3 | r:3 | F#5:1 E5:.5 D5:.5 A4:1 | B4:3 | r:3", 60)
	q.mel("flute", at(8), themes.PIP_A, 76, shape=10)
	q.mel("oboe", at(16), themes.PIP_B, 74, shape=10)
	q.mel("clarinet", at(20), "B4:3 | C5:3 | G4:3 | F#4:3", 54)
	q.mel("horn_eng", at(24), "D5:1.5 C#5:.5 B4:1 | A4:2 F#4:1 | G4:1 A4:1 B4:1 | A4:3 | G4:1.5 A4:.5 B4:1 | D5:2 B4:1 | C5:1 E5:1 G5:1 | E5:3", 72, shape=10)
	q.mel("kalimba", at(24), "r:3 | C#6:1 A5:1 F#5:1 | r:3 | F#6:1 D6:1 A5:1 | r:3 | F#6:1 D6:1 B5:1 | r:3 | A5:1 B5:1 D6:1", 50)
	q.mel(["violins", "solo_cello"], at(32), themes.PIP_A, 76, up=-12 + 12, shape=12)
	q.mel("flute", at(33), "r:1 D6:1 B5:1 | r:3 | C#6:3 | r:3 | r:1 G5:1 B5:1 | r:3 | A5:3", 54)
	q.mel("horns", at(32), "F#3+A3:3 G3+B3:3 F#3+B3:3 E3+A3:3 G3+B3:3 G3+B3:3 G3+C4:3 F#3+A3:3", 48)
	q.mel(["clarinet", "flute"], at(40), themes.PIP_B, 70, shape=10)
	q.mel("glock", at(44), "D6:1 E6:.5 F#6:.5 A6:1 | r:3 | r:3 | D6:2", 42)
	q.mel("clarinet", at(48), "D5:2 B4:1 | A4:3 | r:1 B4:1 D5:1 | F#5:3 | r:3 | E5:1 D5:1 C5:1 | A4:3 | r:3", 60)
	q.mel("bassoon", at(48), "G2:3 F#2:3 E2:3 D3:3 G2:3 C3:3 A2:3 D3:2", 54)
	return s.render(decay=1.9)
