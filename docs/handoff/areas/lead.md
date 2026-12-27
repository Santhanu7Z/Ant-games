# Lead

## Items 17–21 · Gum and course follow-up from cd186f4

**DONE** — Pushed the v5 fast-forward, then 61e880d (gum) and f42165e (course) on `claude/items-17-21`. Gum now has two roughness levels, warm transmission and broken soil patches. The course uses shallow shader relief along the wheel paths, scattered verge litter, ferns and a dandelion landmark. Collision and raycast logic are unchanged.

**IN PROGRESS** — No edits outstanding. Godot 4.3 Forward+ at yard quality 2 saved all three fixtures successfully. The hill has a clear cross-road shadow and foreground foliage. Wheel channels are subtler in the mid view. The full 4.3 suite reported 0 failures and scale passed for 185 models with 0 unlisted. The earlier 4.7.2 run hit four mission reload failures that passed on CI’s 4.3.

**NEXT STEP** — Independently rejudge `dropped_gum`, `course_mid` and `course_hill`, especially rut visibility against gravel. The scores below predate these changes.

## 27 December · Claude · Judge items, steps 1-4 (bundle v5, from b18f162)

**Independent judge: every frame still FAILS.** Nothing here is mergeable as visual work without another round. Criteria numbers are those of `.claude/agents/visual-judge.md`; the judge saw only the nine fixture frames (no own angles, no character line-up).

| Frame | Scores (criterion:score) | Judge's most valuable fix |
| --- | --- | --- |
| main_menu | 1:9 2:9 3:8 4:9 5:9 6:8 7:8 8:9 9:9 10:8 11:7 12:7 | art has no tuft, cape or pauldron: it is not the game's Pip |
| game_over | 1:8 2:7 3:8 4:9 5:8 6:8 7:7 8:5 9:7 10:8 11:7 12:7 | Pip still smiles; needs a defeated pose (new art) |
| pip_cloth_idle | 1:8 2:7 3:6 4:7 5:8 6:7 7:6 8:5 10:8 11:6 12:6 | scarf reads as corn kernels, not yarn |
| pip_cloth_run | 1:8 2:7 3:6 4:7 5:8 6:7 7:5 8:4 10:8 11:6 12:6 | run pose does not read; one scarf tail flips over the head |
| course_mid | 1:7 2:6 3:6 4:6 5:7 6:5 7:7 9:5 10:7 12:6 | path too flat and even: ruts, humps, litter, cast shadow |
| course_hill | 1:6 2:6 3:5 4:5 5:4 6:4 7:6 9:3 10:5 12:4 | no landmark or near layer; half the frame is bare path |
| dropped_gum | 1:7 2:6 3:6 4:7 5:5 6:5 7:6 10:7 12:7 | vinyl shine; the dark rim reads as an outline |
| pigeon_swoop | 1:6 2:6 3:5 4:5 5:7 6:6 7:6 8:6 9:5 10:7 12:5 | hovers upright; needs a true dive and a big shadow |
| pigeon_full | 1:7 2:7 3:5 4:5 5:8 6:6 7:6 8:5 9:6 10:7 12:5 | raised wing is a flat stair-edged triangle |

### DONE
- Pigeon: whole head in the swoop fixture (the harness now checks it), bowed layered wings, banked and pitched flight, road dust (`src/vehicles/pigeon_gust.gd`). Fixture camera moved to a front three-quarter view.
- Gum: loose strands removed, peaks lowered, contact rim and grit.
- Course: meadow drifts (`src/vehicles/track_meadow.gd`), mossy banks, pebbled earth, the woven tile gone from gravel, leafier shrubs.
- Pip: the white ground glare was rim light on `shaders/moss.gdshader` (removed, yard-wide). The judge fixture now frames Pip low with a soft background; **that framing and depth of field are in the fixture only, not in play.**
- Menu and Game Over: light lettering with a dark edge on the chosen button, Load Game rows checked; Game Over has a red last light, darker ground and falling dead clover.
- Checks: 0 test failures, scale 185 models / 0 problems / 0 unlisted, cloth probe 0.00%.

### IN PROGRESS
- Nothing uncommitted.

### NEXT STEP
1. Course hill view: a landmark and near-layer objects, road ruts and litter.
2. Pip: yarn scarf sculpt and a readable run cycle.
3. Pigeon: a real dive pose with rounded layered wing feathers.
4. Owner's call: menu and Game Over use the approved concept picture, which differs from the game's Pip and smiles on defeat.

## 27 December · Claude · Judge fixes, clusters 1-2 (bundle v4, from b18f162)
**Scores below are Claude's own look at the captures, not an independent judge. Nothing here has a PASS.**

| Frame | Judge before (range) | Claude's own estimate | Still weak |
|---|---|---|---|
| Main menu | 2-8 | 8 | picture is 1672x941, so slightly soft at 1080p and above |
| Game Over | 3-8 | 8 | |
| Pigeon swoop | 4-6 | 7 | head cut off by the fixture framing; wings stiff |
| Pigeon full | 4-6 | 7 | wings read as flat fans |
| Dropped gum | 3-6 | 7 | colour still bright in low sun; strand roots show a notch |

- DONE: menu and Game Over use the owner's picture (`assets/ui/menu_backdrop.webp`), hide-scrap buttons, birch notice; save flow unchanged. Pigeon rebuilt; gum is now `tools/assets/vehicles/gum.py`. 478 checks, 0 failures; scale 185, 0 problems, 0 unlisted.
- The painted Pip has no crown tuft and no cape, unlike the game model (owner asked for the tuft). Owner to decide whether that matters.
- Captured in software with `compress/high_quality=false` set locally (BC7 import does not finish on one core); not committed. Recheck on hardware.
- IN PROGRESS: nothing half-edited.
- NEXT STEP: independent judge on these five frames; then cluster 3 (outer meadow) and cluster 4 (Pip cloth shots), both untouched.

## Astra · Items 17–21 continuation
- DONE: recovered all six Claude commits through d21e3b5, verified identical trees on the GitHub branch, and archived the original bundle on claude/items-17-21-bundle-backup.
- DONE (Step A): full-yard walking is independent of plot ownership; removed painted oval and matching terrain/planting exclusions; added collision from every real road chunk and layered outer meadow cover, with spatially indexed bank clearance. Course/environment suites pass (0 failures); 432 road raycasts match the mesh. Scale: 183 checked, zero violations/unlisted. Soft foliage is traversable; full visual gate deferred to Step C.
- DONE (Step B): rebuilt Pip with outward tail roots, later first spring joints and cape clearance; Cape and Scarf export separately on the unchanged bone names/rig. CPU cloth probe: 0.00% body penetration in idle, walk, run, stop and turn. Probe includes all dynamic scarf/cape links but no longer mislabels rigid scarf stitches as body; self-contact is not certified. Character suite passed, including per-instance tint/toggles and bone sockets. Scale: 185 meshes, zero violations/unlisted.
- DONE (Step C traversal correction): a 720-point bank-normal probe found 9 steep samples, maximum 52.70°. Expanded/capped bank aprons by curvature, corrected bank UV stretching and rooted verge plants on the bank surface. Retest max 47.03°, 0 failures in course/environment suites.
- DONE (Step C test verification): final full suite 478 passing checks, 0 failures, 0 SCRIPT ERROR; scale 185 models, 0 problems and 0 unlisted. Headless dummy renderer emits 2,143 mesh_get_surface_count null-mesh messages (engine diagnostics, not test failures).
- IN PROGRESS: Step C — visual acceptance remains unresolved. Added `tests/dev/items_judge.gd`: actual menu, race state, gum and pigeon trigger, Game Over overlay fixture, Pip idle/run in yard. Run with `godot --path . --script tests/dev/items_judge.gd -- --yard-quality=2` (no --ant-game-test); optional `only=course_mid,pigeon_full`. Course/menu/gum/pigeon/Game Over FAIL on visual criteria; all nine captures saved, including corrected road and moving cloth. Distant shrubs/grass are faceted and meadow sparse.
- NEXT STEP: correct the independent visual gate failures. Keep this branch isolated and preserve Claude’s recovered features. Do not merge integration without PASS.


### Step C visual gate — independent judge, 27 December
Forward+ at quality 2, 960×540, software Vulkan (llvmpipe). Capture script is committed; rendered images are not source assets. A score below 8 fails, Pip character design needs 9. — = not applicable/insufficient evidence.
 
| Frame | Light | Colour | Material | Form | Depth | Density | Clean | Character | Wow | Identity | Design | Craft | Gate |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Main menu | — | 4 | 2 | 4 | 4 | 3 | 8 | — | 2 | 3 | — | 2 | FAIL |
| Course mid (corrected bank) | 5 | 5 | 5 | 5 | 6 | 4 | 6 | 5 | 4 | 6 | — | 6 | FAIL |
| Course hill | 5 | 5 | 4 | 4 | 5 | 3 | 7 | — | 3 | 4 | — | 4 | FAIL |
| Dropped gum | 6 | 5 | 5 | 3 | 5 | 6 | 5 | — | 4 | 4 | — | 6 | FAIL |
| Pigeon swoop | 6 | 5 | 4 | 4 | 6 | 5 | 4 | 4 | 5 | 5 | — | 5 | FAIL |
| Pigeon full | 6 | 5 | 4 | 5 | 6 | 4 | 6 | 5 | 5 | 5 | — | 5 | FAIL |
| Game Over | 5 | 5 | 3 | 4 | 5 | — | 8 | — | 3 | 4 | — | 3 | FAIL |
| Pip cloth idle | 6 | 6 | 7 | 7 | 6 | 7 | 5 | 7 | 5 | 7 | 7 | 7 | FAIL |
| Pip cloth run | 6 | 6 | 7 | 7 | 6 | 7 | 5 | 7 | 5 | 7 | 7 | 7 | FAIL |

Judge priorities: irregular sculpted meadow drifts with shaded gaps and richer material detail; contrast and cleaner banks; crafted menu/defeat treatments without changing save flow; gum a continuous irregular sticky wad rather than pink plastic lobes; pigeon layered feathers/iridescence and scaled feet; clear background behind Pip, less bright ground. Character idle shows attached scarf and cape but the right tail overlaps the staff in projection, not proof of physical contact. Moving frame shows both anchored tails streaming right without obvious shell penetration, but tuft blends into greens and staff overlaps scarf in projection; rear views cannot establish 100 px front silhouette. Bright patches are not literal pixel clipping (idle pure black/white both 0%). Game Over capture is an overlay fixture, actual lost-territory transition is exercised by the campaign suite. No hardware frame-rate or Windows playtest has been certified.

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
