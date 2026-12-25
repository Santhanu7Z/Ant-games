"""Victory sting: the first four notes of Pip's theme, shouted. About 11 s, ends in D."""
from orchestra import Score
MARKS = []


def compose():
	s = Score(12.5, 61)
	q = s.section(.05, 126)
	ch = "D:4 G:4 C:2 A7:2 D:6"
	q.mel(["trumpets", "horns", "violins"], 0, "D5:1! E5:.5! F#5:.5! A5:2! | B5:1.5! A5:.5 G5:1 B5:1 | C6:1! B5:.5 A5:.5 G5:1 E5:1 | D5:.5 F#5:.5 A5:.5 D6:4", 100)
	q.mel(["piccolo", "violins2"], 4, "D6:.25 E6:.25 F#6:.25 G6:.25 A6:1 B6:.5 A6:.5 G6:1 | E6:1 G6:1 C#6:1 E6:1 | F#6:5", 78)
	q.pads("trombones", 0, ch, "D3", "D4", 3, 92); q.pads("violas", 0, ch, "F#3", "D5", 3, 84)
	q.bass("tuba", 0, ch, "D2", 94); q.bass("basses", 0, ch, "D2", 90); q.bass("celli", 0, ch, "D3", 88)
	q.pads("choir", 8, "C:2 A7:2 D:5.5", "D4", "F#5", 3, 80)
	q.hits("timpani", 0, "X...x.x.X.......X...x.x.X...", "D2", .25, 96); q.roll("timpani", 10, 2, "A2", 60, 112); q.note("timpani", 12, 3, "D2", 118)
	q.hits("taiko", 0, "X..x..x.X.x.x.xx X..x..x.X.x.x.xx X.x.X.x.X.xxXxxx X", "D3", .25, 88)
	q.note("kit", 0, 4, 49, 104); q.note("kit", 4, 4, 57, 84); q.roll("kit", 10, 2, 49, 14, 80); q.note("kit", 12, 7, 49, 116); q.note("kit", 12, 7, 57, 108)
	q.arp("harp", 12, "D:4", "D3", "D7", .125, 76, "up", 8); q.mel("glock", 12, "D6:.5 F#6:.5 A6:.5 D7:3", 66)
	q.dyn(["trumpets", "horns", "violins", "violins2", "trombones", "violas", "tuba", "basses", "celli", "choir"], (0, 112), (11.5, 118), (12.5, 106), (17, 122), (18.5, 70), (20, 0))
	return s.render(decay=2.2)
