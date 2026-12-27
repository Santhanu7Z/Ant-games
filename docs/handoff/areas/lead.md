# Lead

## 27 December · Claude · The owner's full story
- `docs/STORY.md` is the story and the authority. `docs/STORY_PLAN.md` has the order of work, conflicts, two open questions and draft script 5. Act I first; build nothing from later acts yet.
- The owner's bundle v4 (12a8665, on top of `claude/items-17-21` b18f162) goes into `agent/mission-designer`. It is not in integration: no judge PASS yet.

## First playable build, 26 December (Claude)
- The owner asked for a playable version so far, **Windows only for now**. All areas are merged here for it at 19b4047: all tests pass, and `tests/dev/play_mission.gd` plays the first mission to the end. Export with `godot --headless --path . --export-release "Windows Desktop"` (4.3 templates needed). It has not been run on a Windows machine.
- This merge was made for the build, so **it contains visuals without a judge PASS**: Pip's new jaws and crest, Juniper, Ember, Moss, the interface, race camera, workshop, dandelion hill, low ground, wide shot, spider death, centipede. The rule stands for every later merge: PASS first.
- The coordinated track move is complete; areas can be merged one at a time again.
- Not in the build: character-artist after c657a9b (first Onyx, new limbs for Juniper and Ember, unseen), combat a1f627b (death poses, unseen).
- Known faults: the bench card describes the wrong part while one is held; the bar at the bottom of the race screen has no symbol; Pip snags near (-3, -17).
- The owner updates the opening script after this build (DIRECTION 8).

## 26 December
- Owner requested visible hair on Pip. The character branch owns the tuft and its design sheet. Keep the existing antennae and brow shapes.
- Review the new silhouette from the front and behind in Forward+ before integration. Keep the approved garden detail and the three-way grid move in ARCHITECTURE.md.
- Reviewed front and reverse Forward+ Q2, pond and simulated water contact Q1. Visual gate FAIL. Foliage and reflections have black speckles, and the staff and lantern compete with Pip. A temporary Lambert pass without backlight or specular still gave 1.733% pure black in the pond. Discarded both experimental foliage changes. Recheck on hardware and isolate shadows and postprocessing separately.
- Branch tips e87bf44 and d92f496 carry the character and garden work. Combined six-area Godot 4.3 check passed 388 with no script errors. 92 scale entries passed, 84 unlisted. No visual merges yet. Preserve the coordinated grid move when approval comes.

## Astra · Live room and centimetre registry
- Run `python3 tools/command_room/live.py` in the lead worktree. The private Cloud preview on port 3000 polls the remote claims and six commits per area every minute. It does not read private sessions. The original Claude artifact still uses its own database.
- For live local reports write a short line to `build/room/<area>.txt` and copy review renders to `build/room/<area>-<shot>.png`. Reports expire after 15 minutes. Chromium verified all ten desks and the character detail panel.
- Registered all 42 unlisted character and environment meshes plus Moss and Pip's crown. Combined check with the existing vehicle branch rules gives 138 listed, zero violations and 42 vehicle meshes still unlisted. The vehicle owner must supply those dimensions. No visual branch merged.

## Astra · Scale coverage after first playable
- The playable build already contains the vehicle registry. Replaced stale Crown with the exported Hair node (0.1214 cm high including roots) and included Onyx's four individual mesh envelopes. No rescaling. Integration and environment each check 180 meshes, character checks 184, all zero violations and zero unlisted.
- Unlisted meshes now stop the checker so a rename cannot pass silently. Verified with an isolated renamed GLB. Use the shared lead checker on every area before integration.
