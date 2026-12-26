# Lead

## 26 December
- Owner requested visible hair on Pip. The character branch owns the tuft and its design sheet. Keep the existing antennae and brow shapes.
- Review the new silhouette from the front and behind in Forward+ before integration. Keep the approved garden detail and the three-way grid move in ARCHITECTURE.md.
- Reviewed front and reverse Forward+ Q2, pond and simulated water contact Q1. Visual gate FAIL. Foliage and reflections have black speckles, and the staff and lantern compete with Pip. A temporary Lambert pass without backlight or specular still gave 1.733% pure black in the pond. Discarded both experimental foliage changes. Recheck on hardware and isolate shadows and postprocessing separately.
- Branch tips e87bf44 and d92f496 carry the character and garden work. Combined six-area Godot 4.3 check passed 388 with no script errors. 92 scale entries passed, 84 unlisted. No visual merges yet. Preserve the coordinated grid move when approval comes.

## Astra · Live room and centimetre registry
- Run `python3 tools/command_room/live.py` in the lead worktree. The private Cloud preview on port 3000 polls the remote claims and six commits per area every minute. It does not read private sessions. The original Claude artifact still uses its own database.
- For live local reports write a short line to `build/room/<area>.txt` and copy review renders to `build/room/<area>-<shot>.png`. Reports expire after 15 minutes. Chromium verified all ten desks and the character detail panel.
- Registered all 42 unlisted character and environment meshes plus Moss and Pip's crown. Combined check with the existing vehicle branch rules gives 138 listed, zero violations and 42 vehicle meshes still unlisted. The vehicle owner must supply those dimensions. No visual branch merged.
