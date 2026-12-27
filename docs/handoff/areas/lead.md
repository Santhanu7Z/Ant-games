# Lead

## Dropped gum · Owner approved

**DONE** — The owner explicitly accepted this version despite the blind review falling below the automatic threshold. The gum has a compressed skirt, tooth impressions, stretched strands, local wet highlights, embedded dirt and a torn wrapper. The 1440×810 Godot 4.3 Forward+ capture used yard quality 2 at fixed 60 fps. Scale passed for 185 models with 0 violations and 0 unlisted.

| Frame | Blind result | 1 Light | 2 Colour | 3 Materials | 4 Form | 5 Composition | 6 Density | 7 Cleanliness | 8 Appeal | 9 Wow | 10 Identity | 11 Design | 12 Craft |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| dropped_gum | FAIL | 8 | 8 | 7 | 7 | 8 | 7 | 7 | — | — | 8 | — | 8 |

**IN PROGRESS** — No further gum edits requested. The reviewer flagged angular grit, sparse foreground relief, wrapper bands and aliasing on rope fibres.

**NEXT STEP** — Retain this approved version. The override applies only to dropped gum.

## Pip · Blind review of idle and run

**DONE** — Both character stills passed. Pip now has matte wool wraps, interlocking stitches over a backed collar, curled fringe and two scarf tails with different arcs. The planted idle and forward stride separate the staff from the face and open the four-arm silhouette. Re-exported `pip.glb` and its cast metadata.

| Frame | Result | 1 Light | 2 Colour | 3 Materials | 4 Form | 5 Composition | 6 Density | 7 Cleanliness | 8 Appeal | 9 Wow | 10 Identity | 11 Design | 12 Craft |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pip_cloth_idle | PASS | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 9 | — | 9 | 9 | 8 |
| pip_cloth_run | PASS | 8 | 9 | 9 | 8 | 8 | 8 | 8 | 9 | — | 9 | 9 | 9 |

The final independent reviewer saw both current 1440×810 Godot 4.3 Forward+ captures at yard quality 2 and fixed 60 fps, the approved Pip image, style guide, art bible, character sheet and judge rubric. No prior scores were supplied. Earlier versions missed the threshold on the arm silhouette and exposed shoulder gaps. These scores cover visible design in the two stills. Criterion 9 is inapplicable to character studies.

Godot 4.3 passed 478 tests with 0 failures. The headless log includes the known dummy mesh cleanup diagnostic. Scale checked 185 models with 0 violations and 0 unlisted. The cloth probe measured 0.00% body penetration in idle, walk, run, stop and turn. The exporter reported 0.019 leg overreach in sprint, outside the two reviewed poses.

**IN PROGRESS** — No open failures for these two stills. The shorter idle tail overlaps the longer one near the collar, and the staff sits close to a lower arm. In run the front fist partly covers the toggle and pouch.

**NEXT STEP** — For a wider design review, check the rear silhouette, the cast lineup and the transition from idle to run in motion. Watch for overlap at the scarf roots and check whether the wrist clears the pouch through the stride.

## Items 17–21 · Independent 3D review at `bab6311`

**DONE** — On `claude/items-17-21`, `298ccd0` rebuilt Pip’s scarf with continuous yarn ribs and frayed ends, adjusted his stride and constrained both tails behind him. `bab6311` rounded the pigeon’s flight feathers, added camber and banked the dive so the sun casts the bird’s shadow across the carts. Both build on the gum (`61e880d`) and course (`f42165e`) changes.

Godot 4.3 reported 478 passes and 0 failures. The headless log includes the known dummy-renderer mesh cleanup diagnostic. Scale checked 185 models with 0 violations and 0 unlisted. The cloth probe sampled 0.00% penetration for idle, walk, run, stop and turn. Both pigeon views kept the beak, eyes and crown inside the 24-pixel margin. The full view held all 16 wing bounds corners. The swoop held 15 of 16, with both actual wing tips visible.

**IN PROGRESS** — The independent reviewer failed all seven frames. The scarf still sparkles, the flight feathers repeat too regularly, and the gravel hides the ruts. Menu and game over were excluded from this pass.

**NEXT STEP** — Start with yarn shading and idle drape. Separate the running tails and arms, then vary the flight feather shapes and review the dive from cart height. Recheck gum contact and road wear in the same light before another independent review.

### Current scores

The reviewer saw the seven 960×540 Forward+ captures at yard quality 2 with the approved Pip reference and written guides. This was a still-frame review without motion, extra angles or the lead silhouette lineup. Pip design scores are provisional. The course views were judged as gameplay and the pigeon views as cinematic. The older table below uses different applicability for criterion 9.

Scores follow `.claude/agents/visual-judge.md`. Each applicable score must reach 8, with 9 for Pip’s design. A dash indicates an inapplicable or unjudgeable criterion.

| Frame | Result | 1 Light | 2 Colour | 3 Materials | 4 Form | 5 Composition | 6 Density | 7 Cleanliness | 8 Appeal | 9 Wow | 10 Identity | 11 Design | 12 Craft |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| pip_cloth_idle | FAIL | 7 | 6 | 6 | 7 | 7 | 8 | 5 | 6 | — | 8 | 7 | 7 |
| pip_cloth_run | FAIL | 7 | 6 | 6 | 7 | 8 | 8 | 5 | 7 | — | 8 | 7 | 7 |
| pigeon_swoop | FAIL | 6 | 6 | 5 | 5 | 6 | 5 | 5 | 6 | 5 | 5 | — | 5 |
| pigeon_full | FAIL | 6 | 6 | 5 | 5 | 7 | 5 | 5 | 6 | 6 | 5 | — | 5 |
| course_mid | FAIL | 6 | 6 | 5 | 5 | 6 | 5 | 5 | — | — | 7 | — | 7 |
| course_hill | FAIL | 6 | 5 | 5 | 5 | 5 | 5 | 5 | — | — | 4 | — | 5 |
| dropped_gum | FAIL | 6 | 5 | 4 | 5 | 7 | 6 | 6 | — | — | 6 | — | 5 |

| Frame | First priority | Second | Third |
| --- | --- | --- | --- |
| pip_cloth_idle | Reduce orange-white glare on the wool and ankle wraps. Preserve shadows between plies. | Let the tails hang at different heights around the leaf. | Clear the bunting from the antennae and staff. Leave space below the feet. |
| pip_cloth_run | Filter sparkling fibres and soften highlights. | Separate the trailing arcs and torn tips. | Open the four-arm silhouette and move the staff clear of the jaw. |
| pigeon_swoop | Break up grass spikes and hedge clumps. Ground the loose foliage. | Lower the view toward the carts and frame the threatened racer fully. | Taper flight feathers, soften breast plumage and remove wing stippling. |
| pigeon_full | Vary shaft curvature, vane widths and overlap. Add fine edge barbs. | Turn the head toward a racer and separate the beak from the road. | Break up the lawn and paving with clover, worn joints and foliage shadows. |
| course_mid | Make wheel wear legible against darker compacted earth. | Curl the fern leaflets and vary kerb spacing. | Separate the sail from the house and add seams and a clearer emblem. |
| course_hill | Give the bend a stronger focal point with a lashed marker and pennants. | Deepen the visible grooves while retaining the long flower shadow. | Vary the fence boards and soften the stiff right-hand foliage. |
| dropped_gum | Add fine pull strands, shallow impressions and local wet highlights. | Taper the thick perimeter into embedded grit with a soft contact shadow. | Shift toward pink with sharply defined trapped debris and warm thin edges. |

### Capture settings

Run `godot --path . --fixed-fps 60 --script tests/dev/items_judge.gd -- --yard-quality=2 only=pip_cloth_idle,pip_cloth_run` with Godot 4.3. Repeat with `only=pigeon_swoop,pigeon_full` and `only=dropped_gum,course_mid,course_hill`. Fixed timing keeps the run at the same gait phase. Captures stay local.

---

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
