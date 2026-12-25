#!/usr/bin/env python3
"""Render music: compose.py [id ...]   (see README comment in build.sh)"""
import importlib, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mastering as m

# id: (loudness target, loops)
CUES = {"opening": (-18, False), "explore": (-20, True), "workshop": (-20, True), "race": (-16, True),
	"danger": (-17, True), "victory": (-15, False), "defeat": (-18, False)}


def main():
	os.makedirs(os.path.join(m.ROOT, "build/audio"), exist_ok=True)
	for name in sys.argv[1:] or CUES:
		target, loop = CUES[name]
		mod = importlib.import_module("scores." + name)
		x = mod.compose()
		if loop:
			x = m.fold(x, mod.LOOP)
		if not np.isfinite(x).all():
			raise SystemExit(name + ": bad samples")
		x = m.master(x, target, wrap=loop)
		path = m.export(x, "music/%s.ogg" % name, 4, loop)
		m.picture(path, os.path.join(m.ROOT, "build/audio/%s.png" % name), "Ant Games: " + name, getattr(mod, "MARKS", ()))


main()
