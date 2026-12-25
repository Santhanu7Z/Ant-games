extends RefCounted
## Finds that make it go. force: pull from rest. cut: speed at which it has
## nothing left. A sail has area and a centre of pressure, and needs wind.
const PARTS := {
	"band_drive": {"name": "Rubber band on a pencil stub", "set": 1, "place": "patio", "mass": 0.13, "com": Vector3(0, 0.14, 0), "strength": 34.0,
		"note": "Snaps you away from the line, then runs out of twist.",
		"as": {"deck": {"role": "drive", "force": 6.9, "cut": 9.0, "drag": 0.0012}, "tail": {"role": "drive", "force": 6.9, "cut": 9.0, "drag": 0.0008}}},
	"windup_motor": {"name": "Wind-up toy motor", "set": 1, "place": "toys", "mass": 0.27, "com": Vector3(0, 0.17, 0), "strength": 52.0,
		"note": "Heavy clockwork. Builds up and keeps pulling.",
		"as": {"deck": {"role": "drive", "force": 5.1, "cut": 11.8, "drag": 0.0016}, "tail": {"role": "drive", "force": 5.1, "cut": 11.8, "drag": 0.0010}}},
	"wrap_sail": {"name": "Plastic wrap", "set": 1, "place": "picnic", "mass": 0.055, "com": Vector3(0, -0.45, 0), "strength": 20.0,
		"note": "Free speed with the wind behind. Drop it before you turn into the wind.",
		"as": {"top": {"role": "sail", "sail": 1.0, "centre": Vector3(0, -0.52, -0.08), "drag": 0.0008}, "mast": {"role": "sail", "sail": 0.62, "centre": Vector3(0, 0.45, -0.08), "drag": 0.0008}}},
	"thread_reel": {"name": "Thread reel", "set": 2, "place": "patio", "mass": 0.16, "com": Vector3(0, 0.22, 0.10), "strength": 44.0,
		"note": "Wound up it gives a smooth, steady pull. Put it on an axle and it is a very wide wheel.",
		"as": {"deck": {"role": "drive", "force": 5.6, "cut": 10.4, "drag": 0.0020}, "tail": {"role": "drive", "force": 5.6, "cut": 10.4, "drag": 0.0014},
			"axle": {"role": "wheel", "radius": 0.24, "width": 0.60, "grip": 1.10, "bite": 0.74, "roll": 0.70, "drag": 0.0012}}},
	"seed_propeller": {"name": "Winged-seed propeller", "set": 2, "place": "trees", "mass": 0.11, "com": Vector3(0, 0.55, 0.05), "strength": 24.0,
		"note": "Pushes on air, so mud cannot slow it. Lazy off the line.",
		"as": {"tail": {"role": "drive", "force": 4.5, "cut": 12.8, "air": true, "drag": 0.0020}, "deck": {"role": "drive", "force": 4.1, "cut": 12.4, "air": true, "drag": 0.0026},
			"mast": {"role": "drive", "force": 4.4, "cut": 12.6, "air": true, "drag": 0.0022}, "top": {"role": "drive", "force": 4.8, "cut": 13.0, "air": true, "drag": 0.0018}}},
	"pen_spring": {"name": "Pen spring", "set": 2, "place": "shed", "mass": 0.16, "com": Vector3(0, 0.16, 0.10), "strength": 40.0,
		"note": "At the tail it kicks like a grasshopper and is out of breath by the first bend. Under the seat it saves your back.",
		"as": {"deck": {"role": "drive", "force": 8.7, "cut": 8.4, "drag": 0.0016}, "tail": {"role": "drive", "force": 8.7, "cut": 8.4, "drag": 0.0012},
			"seat": {"role": "suspension", "spring": 0.45, "drag": 0.0010, "seat": true, "mounts": {"seat": ["seat", Vector3(0, 0.30, 0)]}}}},
}
