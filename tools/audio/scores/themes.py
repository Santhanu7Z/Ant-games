"""Motifs shared by every cue."""

# Pip: 8 bars of 3 in D. Rises through a pentatonic step pattern, reaches for the sixth,
# comes home through C natural: small, stubborn and a little rustic.
PIP_A = ("D5:1 E5:.5 F#5:.5 A5:1 | B5:2 A5:1 | F#5:1.5 E5:.5 D5:1 | E5:3 | "
	"D5:1 E5:.5 F#5:.5 A5:1 | D6:2 B5:1 | A5:1 G5:.5 F#5:.5 E5:1 | D5:3")
HALF = PIP_A.index("E5:3 | ") + 7
PIP_A_CHORDS = "D:3 G:3 Bm:3 A:3 G:3 Em7:3 C:3 D:3"
PIP_B = ("F#5:1 G5:1 A5:1 | B5:1.5 A5:.5 G5:1 | A5:1.5 F#5:.5 D5:1 | E5:2 A4:1 | "
	"D5:1 E5:.5 F#5:.5 A5:1 | D6:2 C6:1 | B5:1 A5:1 E5:1 | D5:3")
PIP_B_CHORDS = "D/F#:3 G:3 Bm:3 A:3 G:3 C:3 Em:3 D:3"


def waltz(sec, beat, chords, low, high, vel):
	"""Plucked accompaniment: bass on one, light chords on two and three."""
	sec.bass(low, beat, chords, "D3", vel, [(0, .9, "r")])
	from orchestra import voicing, pitch
	prev = None
	for tok in chords.split():
		sym, d = tok.split(":")
		prev = voicing(sym, prev, pitch("A3"), pitch("A4"), 2)
		for off in range(1, int(float(d))):
			for p in prev:
				sec.note(high, beat + off, .5, p, vel - 16)
		beat += float(d)


def onyx(s, b, vel=104):
	"""Weight: a falling fifth nobody argues with. 4 beats."""
	s.mel(["tuba", "trombones"], b, "D3:1! A2:1! Bb2:.5 A2:1.3!", vel)
	s.mel(["basses", "celli"], b, "D2:1! A1:1! Bb1:.5 A1:1.3!", vel)
	for off in (0, 1, 2.5):
		s.note("taiko", b + off, 1.5, "C2", vel); s.note("timpani", b + off, 1, "D2" if not off else "A1", vel - 4)


def vale(s, b, vel=84):
	"""Silk: sliding semitones over a whole-tone shimmer. 4.4 beats."""
	s.mel("horn_eng", b, "A4:.75 Bb4:.25 G#4:.5 E5:1 Eb5:.5 C#5:1.2", vel)
	s.arp("harp", b, "Aaug:4", "A3", "C#6", .25, vel - 22, "wave", 3)
	s.mel("tremolo", b, "A3+C#4+F4:4.2", vel - 26)
	s.mel("vibes", b + 2, "G5:.5 Eb5:.5 C#5:1", vel - 24)


def mint(s, b, vel=94):
	"""Snapping mandibles: fast, dry, off balance. 5.5 beats."""
	riff = "D5:.25! D5:.25 Ab5:.25! D5:.25 | G5:.25 F5:.25 r:.25 Ab5:.25!"
	for i in range(2):
		s.mel(["xylophone", "pizz"], b + i * 2, riff, vel, leg=.6)
	s.mel(["xylophone", "pizz"], b + 4, "D5:.25! F5:.25 Ab5:.25 B5:.25 D6:.5!", vel, leg=.6)
	s.hits("woodblock", b, "X.xX.x.X X.xX.x.X X...X", "E5", .25, vel - 14)
	s.mel("pizz_low", b, "D3:.75' G#2:.75' D3:.5' D3:.75' G#2:.75' D3:.5' D3:1'", vel - 6)


def ember(s, b, vel=104):
	"""Threat: a snarled semitone and a tritone in brass. 6 beats."""
	s.mel(["trombones", "horns"], b, "D3:1! Eb3:.5 D3:.5 Ab3:1.5! G3:.5 Eb3:1.6", vel)
	s.mel("trumpets", b + 2, "D4+Ab4:1.5! C#4+G4:2", vel - 12)
	s.mel("tremolo", b, "D3+A3+Eb4:5.4", vel - 24)
	s.hits("taiko", b, "X..x..X. X.x.X.xx X", "C3", .25, vel - 8)
	s.roll("kit", b + 2.5, 3, 49, 14, 74, .08)
