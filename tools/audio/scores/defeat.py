"""Defeat sting: the theme loses its footing, then finds one kind chord. About 13 s."""
from orchestra import Score
MARKS = []


def compose():
	s = Score(15, 71)
	q = s.section(.05, 72)
	q.mel("horn_eng", 0, "D5:1 E5:.5 F5:.5 A5:1.5 G5:.5 | F5:1 E5:.5 D5:.5 Bb4:2 | A4:1 C5:.5 D5:.5 E5:1 F#5:2.5", 80, shape=10)
	q.pads("violins2", 0, "Dm:4 Gm:2 Eb:2 Asus4:3 D:3", "D3", "D5", 4, 62)
	q.bass("celli", 0, "Dm:4 Gm:2 Eb:2 A:3 D:3", "D3", 66); q.bass("basses", 0, "Dm:4 Gm:2 Eb:2 A:3 D:3", "D2", 64)
	q.mel("horns", 4, "D4+Bb3:2 Bb3+G3:2 | r:3 A3+D4:3", 52)
	q.note("timpani", 0, 3, "D2", 78); q.note("timpani", .5, 2, "D2", 56); q.note("timpani", 8, 2, "A2", 48)
	q.arp("harp", 11, "D:2", "D3", "D6", .25, 50, "up", 6)
	q.dyn(["violins2", "celli", "basses", "horns"], (0, 96), (4, 84), (8, 74), (11, 86), (14, 50), (16, 0))
	return s.render(decay=2.4)
