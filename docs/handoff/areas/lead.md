# Lead

## Astra · Items 17–21 continuation
- DONE: recovered all six Claude commits through d21e3b5, verified identical trees on the GitHub branch, and archived the original bundle on claude/items-17-21-bundle-backup.
- DONE (Step A): full-yard walking is independent of plot ownership; removed painted oval and matching terrain/planting exclusions; added collision from every real road chunk and layered outer meadow cover, with spatially indexed bank clearance. Course/environment suites pass (0 failures); 432 road raycasts match the mesh. Scale: 183 checked, zero violations/unlisted. Soft foliage is traversable; full visual gate deferred to Step C.
- DONE (Step B): rebuilt Pip with outward tail roots, later first spring joints and cape clearance; Cape and Scarf export separately on the unchanged bone names/rig. CPU cloth probe: 0.00% body penetration in idle, walk, run, stop and turn. Probe includes all dynamic scarf/cape links but no longer mislabels rigid scarf stitches as body; self-contact is not certified. Character suite passed, including per-instance tint/toggles and bone sockets. Scale: 185 meshes, zero violations/unlisted.
- DONE (Step C traversal correction): a 720-point bank-normal probe found 9 steep samples, maximum 52.70°. Expanded/capped bank aprons by curvature, corrected bank UV stretching and rooted verge plants on the bank surface. Retest max 47.03°, 0 failures in course/environment suites.
- IN PROGRESS: Step C — final combined tests and Forward+ review. Added `tests/dev/items_judge.gd`: actual menu, race state, gum and pigeon trigger, Game Over overlay fixture, Pip idle/run in yard. Run with `godot --path . --script tests/dev/items_judge.gd -- --yard-quality=2` (no --ant-game-test); optional `only=course_mid,pigeon_full`. Initial course/menu/gum/pigeon/Game Over FAIL on visual criteria; final corrected road and cloth captures underway. Distant shrubs/grass are faceted and meadow sparse.
- NEXT STEP: render course, pigeon, menu, Game Over, dropped gum and final Pip cloth; obtain independent judge verdict. Do not merge integration without PASS.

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

## 27 December · Claude · Items 17-21, first pass (delivered as a git bundle)
- No push access, so nothing was claimed; `claims.json` still shows astra. Work is on `claude/items-17-21`, based on 3823a29. It crosses mission and vehicle files.
- Done, headless tests only: trolley unhitch, main menu, Game Over, Race 1 pigeon, gum sabotage. `tests/dev/play_mission.gd` finishes (Pip came third, so no pigeon that run).
- **Do not merge into integration before a judge PASS**: menu, Game Over, pigeon (primitive stand-in), dropped gum, controls list.
- Open: cross-country course (plan in ARCHITECTURE.md), driving feel, terrain by build, Pip's cloth, appearance hooks, Forward+ collision and scale check. Astra's character and environment branches remain unmerged.
- Owner decisions applied (DIRECTION 22-24): save list, Onyx is eaten and stays dead (flag `onyx_dead`), first race one lap. Three new dialogue lines in `scenes_race.gd` need the owner's ear. Open: who leads or drives for the carpenters now (field is three rivals).
- One lap of the old oval lasts about 15 s. The long course is what makes it a real race.

## 27 December · Claude · Cross-country course (delivered as a git bundle)
- Done: items 18 and 25-26. New 3528 cm course with nine stretches and hills, terrain that depends on wheels, base and drive, faster steering, drift turbo, rubber band, pebble kerbs only. Tables are in ARCHITECTURE.md. `tests/suites/course.gd` covers it.
- The old road mesh was wound upside down and never drawn; what looked like the oval was the yard's ground shader. Fixed for the new road.
- Took only `boundary.gd` and `YARD_HALF` 390 from `agent/environment-artist`. Yard planting skips the course.
- **Lead decision to confirm:** every race is one lap until the owner sets later lap counts.
- **No judge PASS; do not merge into integration without one.** Rendered in software only, at stations along the lap. Not played by a person: rival strength, drift feel and camera need a real drive. The mission bot, which drives by keys, came fifth.
- Second commit: sculpted pigeon (body and two wings, vertex colour, registered in scale.json) replaces the spheres. Cloth no longer sinks inside its sculpted rest shape (`ant_life.gd`, shared by every character with cloth). `tests/dev/cloth_probe.gd`: Pip 4.40% of sampled cloth points inside before, 1.32% after. The rest is mostly the top links of the neckerchief ends at the chest, authored inside the body; fixing that means rebuilding `pip.glb`.
- Open for Astra: pigeon and cloth in the judge pass (pigeon seen only in a studio view, not mid-race), the neckerchief roots, Forward+ judge pass and frame rate on real hardware, the outer meadow's dressing, the old oval still painted in the yard, and Pip cannot walk the course (Territory stops at 115).
