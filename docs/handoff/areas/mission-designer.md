# mission-designer

## Paddy canal environment · astra/paddy-canals

**Course.** The dock now looks upstream to a footbridge. A second crossing marks the run to the river. Rice and clover overhang sloped mud and moss banks. Roots, scattered pebbles and fallen leaves give way to denser reed clusters. Sap lamps mark the dock, timber gates, wheel and stepped falls. The first jump shares a distance with a fish event, so the terrace takes visual priority at that lip. The existing simulation handles the jump before checking animal hits.

**Rendering.** `river.gd` streams the banks and tracks the hull. `landmarks.gd` handles the moving gates, water wheel, animal warnings and web. `craft.gd` builds branch ends, fibre lashings, lanterns, plant shapes and spray. The water shader mixes two moving normals with hull contact, churn and spillway foam. High quality adds 544 × 306 planar reflections, depth of field, ambient occlusion and antialiasing. Yard quality carries across from the Games board. The software Vulkan renderer is suitable for inspection only. Hardware performance hasn't been profiled.

**Reproduce.** Use Godot 4.3 Forward+ at 1152 × 648 with `--script tests/dev/canal_review.gd -- out=/tmp/river`. Add `only=5775` for a custom downstream distance. The probe sets a distance, speed and rival offset, then renders the regular camera and HUD. The five default views cover Lotus Landing, the Reed Maze rescue, the gate approach, the wheel and the Long Drop. Keep captures outside the repository.

**Final blind environment PASS.** Two 7s across all six frames, within the owner’s allowance. All other applicable scores are at least 8. The 3,184 cm closed gate was independently selected and rendered. Character criteria were outside scope. Wow applies to signature views. The remaining 7s are for fine web aliasing at the rescue and stretched grain on the closed gate.

| cm | Light | Colour | Materials | Form | Depth | Density | Clean | Wow | Identity | Craft |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 | 9 | 9 | 8 | 8 | 9 | 8 | 8 | 8 | 9 | 9 |
| 1120 | 8 | 9 | 8 | 8 | 8 | 9 | 7 | 8 | 8 | 8 |
| 2292 | 8 | 8 | 8 | 8 | 9 | 8 | 8 | — | 8 | 8 |
| 3184 | 8 | 8 | 7 | 8 | 8 | 8 | 8 | — | 8 | 8 |
| 3963 | 8 | 8 | 8 | 8 | 9 | 9 | 8 | 8 | 9 | 8 |
| 4963 | 8 | 8 | 8 | 8 | 9 | 8 | 8 | 8 | 8 | 8 |

**Final polish.** Rolled lily pads use filtered vein lines. A continuous rounded strip follows each natural hull rim. Wet timber highlights are softer. The heron has a curved neck, eyes, crown and pointed bill. Keep the original FXAA configuration. The MSAA trial blurred the entire 3D image on software Vulkan.

**Verification.** Godot 4.3 canals and games suites passed 73 checks with no script errors. Headless dummy renderer null-mesh diagnostics remain. Forward+ captures rendered without errors. Scale checked 307 registered models with no violations or missing entries.

## Beyond the Fence · astra/paddy-canals · based on 3886223

**Done.** Act I closes with Thistle’s neutral-water announcement. At 3–5 holdings the L marker at Oak Commons opens the root passage once the celebration ends and Pip has no active job. The Games board also opens the trip. The canal scene uses a separate 3D world. Yard rendering stops for the crossing and resumes on exit. No backyard geometry changes. Choose a shell, leaf or cap, test it to 1,120 cm, then cut Vesper free for +4 friendship. Her save flag prevents repeat awards. Competitive wins claim Reed bank, Mill bank and River bank. Friends use the furthest unlocked route with no land or rescue reward.

**Play.** Left/right or A/D selects a hull. Enter or controller A confirms. Steer with A/D or stick, paddle with W or controller A, brake with S or B. Escape or Start pauses. Resume with Enter/A or leave with Escape/B. Watch for the faster fork cue. Time the wooden gates or slip outside the posts. Catch the right paddle when prompted, then link the terrace jumps.

**Implementation.** `src/canals/current.gd` advances in centimetres along the route and across the flow. Branches and the wheel use lateral checkpoints, recovery time and surges on a common distance axis. Rival position uses a pace curve, with timed rope cuts. The tunnel is a travel interaction and boat building is a hull choice. `landing.gd` handles controls, prompts and the viewport lifecycle. `river.gd` keeps five 40 cm chunks around Pip, batches shore foliage and rice, and streams 3D hazards. The seated character rig and yard assets share the game’s existing resources. `flow.gdshader` animates the current and wake. The yard stays resident for return. The old Contest boat simulation is bypassed in live play.

**Next.** Human playtest the gate and wheel timing with a controller. The animals and Vesper use procedural geometry. Refine their animation and test the chase camera at the outer banks on hardware. A walkable tunnel and modular boat workshop remain outside this version.

**3D checks.** Godot 4.3 canals and games suites passed 69 checks with no script errors. Scale passed for all 307 registered models. Reviewed Forward+ frames at the dock, web rescue, sluice gates, water wheel and Long Drop on software Vulkan. Hardware frame rate remains unmeasured.

**Earlier gameplay checks.** Godot 4.3 headless canals, games, yard map and mission suites passed 238 checks, including 60 randomized playthroughs. Expanded canals suite passed 23/23 separately (8 added checks). No script errors. Headless yard teardown emits dummy renderer null-mesh diagnostics. Scale passed for all 307 models. Inspected Compatibility captures at the dock, rescue, gates, wheel and drops. Guided Hard timings for the full run were 5:28 leaf, 5:42 cap and 5:58 coconut.

## Mission chain · astra/mission-jobs · based on 9aa9363

| Mission | Opens | Task | Reward |
|---|---|---|---|
| First Wheels | Meet Juniper | Haul parts to the bench and assemble a race cart | Cart and grid access |
| Hold Three Plots | Assemble the first cart | Recover the settlement after the ambush and take the pond bank | Pond bank and boat races |
| Due Yesterday | Moss invites Pip at his first competitive win | Collect the overdue clothing and leaf crafts at Oak Commons, get guard Ezra’s receipt at Suncomb, return to Moss | 25 marks, Moss +5 and scout braid |
| Seal the Deal | Return the receipt to Moss | Bring Ezra’s wax to Juniper and return the waterproof cuff | 35 marks and Juniper +5 |
| Water Marks | Meet Dock and secure three plots | Inspect the pond path and report back | 15 marks and Dock +5 |

Map selection only routes Pip. Talk to the giver and accept to start. The ongoing territory goal waits between races while a job is accepted. Both maps show that job alone until failure or payment. M follows the delivery, E opens only after the return to Moss. Death clears a job without payment, or sends a story retry to Juniper without erasing owned parts or plots. The standard cargo loss on defeat still applies.

The campaign stores marks and job flags. Deliveries are quest state, separate from salvage slots and build inventory. Marks are displayed on the chart and have no spending mechanic yet. Old winners get the Oak invitation on load. The original patrol is retired, earned lashings remain usable. Ezra is a procedural guard at the Wax Window.

Godot 4.3 headless at 60 Hz passed 282 checks across mission, campaign, Games, yard map and save slots, including 60 randomized story playthroughs. No script errors. Dummy rendering logged null mesh diagnostics. Scale passed across 307 registered models. The new guard and map layout still need a rendered art review.

## Save browser

Pause → Save / Load opens the manual files. Title → Load Game opens the automatic recovery page when present. Manual and quick files are independent of New Game and automatic checkpoints. Use F5 on foot or the Quick save button. Manual saves and quicksaves require Pip to be grounded and free to move. They restore his position, facing, health, stamina and hitched trolley alongside the campaign. This is a campaign snapshot, so transient actors and physics are rebuilt.

- Manual has nine pages of six files. Replacing, deleting and leaving a live game to load require confirmation.
- Auto retains the existing latest save, legacy fallback and five pre-race checkpoints. These are recovery files and remain read-only in the browser.
- Quick has six rotating files. Locks protect manual and quick files. When every quicksave is locked, saving fails safely.
- Saves use the existing verified temporary-file write. Optional JPEG previews live inside the save. A leaf crest stands in for files without pictures. The slot browser and title use the same stitched button art.
- Godot 4.3 checks cover save rotation, locking, legacy recovery and confirmations in `tests/suites/save_slots.gd` and `campaign.gd`. Inspected all three tabs in Forward+ with isolated sample files.

## State
Pause displays the saved yard time. The active-play clock holds through authored sunset scenes, and resumes when the conversation closes.
The chase camera uses a separate environment. Synchronize its color and time while retaining racing visibility, local exposure and AO. Godot 4.3 fixed-step Games checks cover the saved clock and pace.
- Owner update. Hard is now the original Normal baseline. Medium uses 84%, Easy 68%, with inverse timing for attack windows. Preserve saved difficulty slots. A saved yard hour starts at 08:00, advances one hour per minute in explore, drive or race and holds during pauses and story. Dialogue uses a calmer push-in and looks into the space between speakers.
- Verified 47e201d with Godot 4.3 headless --fixed-fps 60, tests/run_tests.gd (969 passes, 0 failures, no script errors, dummy renderer mesh_get_surface_count errors). Scale check clean across 301 models. Inspected staged Forward+ renders of difficulty, pause, Games and events. Independent art review remains open before integration. The first mixed-revision run had a garden replay mismatch and a stale glider script. Replay passed both isolated and in the clean run.
- Saved glider workshop choices now cover wing, tail and rubber-band tension. Difficulty also changes patrol sight, speed and rests. Vesper can join after the rescue. The previous src/rules.gd territory helper is unused by the campaign and belongs to vehicles.
- B or right stick opens the Games. A friendship score of five accepts a friendly match. Conversations, picnics and playing together build points. Friendly carts reuse the 3D grid with one guest. Boats, gliders and boxing use illustrated courses, an oak launch and timed guard/counter. Ten holdings open an interactive story ending. Full 3D later chapters remain future work.
- Campaign v3 verifies the flushed temporary file before replacement and prunes checkpoints only after success. Load Game skips corrupt saves and discards unsafe part data.
- Godot 4.3 mission suite passed 96 checks with zero failures or script errors, including v1/v2 migration and 60 playthroughs.
- Astra, yard-tow-physics from 58abf06. Fixed-step towing uses cargo count and catalogue mass, tension damping, grade, coasting and a sagging 5.0 rope. Swept clearance slides along solids. Ground samples drive bed tilt and pile bounce. Pip feels loaded tension and follows the drawbar around square wall contacts. Floor snap, landing recovery and jump buffering changed without changing the jump windows.
- Godot 4.3 at 60 Hz, mission suite 98 checks, 0 failures, no script errors. The default play_mission.gd run exited 0 after 555 simulated seconds with no stalls or script errors. It reached Game Over after two fifth places. The driver accepts either ending. Only the suite verified the winning homecoming and closing card. Both runs logged dummy renderer mesh_get_surface_count errors.
Act I plays start to finish as in `docs/STORY.md`: find parts, build, lose the first race, rebuild in the evening, beat Ember, closing scene and card. Dialogue follows the clarity-first rules in `docs/LORE.md` (DIRECTION 31).

- **Land (owner update)** Great Oak and settlement start at 2 of 10. The opening loss costs the settlement, then two wins reach boats. Current holdings select carts, boats (3), gliding (6), boxing (8) and story (10). Peak unlocks, individual bonds and Easy/Normal/Hard persist in v3. Normal retains base creature and rival values. Integration lead to carry these decisions into shared story notes.
- **First race:** `src/vehicles/race_ambush.gd`. Ember always wins. She and Onyx are pushed up behind the leader in the second half; if Pip leads in the last 45 cm the pigeon takes Onyx and everyone but Ember stops. Nobody may cross before her.
- **Act flags:** `rebuild` (due, done), `evening_told`, `carts_won`, `act_one_told`, `onyx_dead`. Scenes at the bench are in `scenes_home.gd`; `evening.gd` borrows the yard's sun and sky and restores them.
- **After Onyx dies** Burl stands in his place at the grid and the west patrol is gone.
- The winged seed needs four plots, so it cannot be reached in Act I. Nothing else is locked.

- **Finds:** `src/mission/places.gd` lists every load, its place, its count and Pip's line. `src/mission/finds.gd` holds names for running speech, Juniper's note on each, and the bench groups. A find that is only in the vehicle catalogue still works, with the catalogue's words.
- **Inventory:** `{id: count}` in `src/mission/quest.gd`. `Quest.modernise` reads saves from the three-slot workshop.
- **Bench:** `src/mission/workshop.gd` has the rules and the hand, `bench_camera.gd` the view: it fits the whole cart and moves its near plane so posts and leaves in front never cover it. Carts are built on the open ground west of the workshop (`STAND`), because at true size they are longer than the bench and taller than its roof. Juniper steps aside and a lamp comes on while the bench is open. `bench_picker.gd` finds what is under the pointer. `src/ui/bench_panel.gd`, `bench_shelf.gd` and `bench_notes.gd` draw it. `src/ui/find_icons.gd` photographs the real models for the shelf and the trolley.
- **Juniper's opinions:** `src/mission/juniper_builds.gd`: the cart she starts off, remarks on odd builds, words after a test push, and pairs of finds, which go into the journal.
- **Controller:** `src/mission/gamepad.gd` turns buttons and sticks into the keys they stand for, by what is on the screen, and swaps the key names drawn on screen. When `Player` registers its own actions (`src/combat/controls.gd`), it reads the sticks, jump, dodge and strike itself and the translator leaves those alone. The scent is on G, because C is Sneak. The race reads its own sticks and triggers. Not tried with a real controller.
- `cycle_slot(0..2)` steps through bases, wheels and drives, for tests and captures only.

- **Places moved with the track:** its centre is now (20, -19.5), so `GRID` is (20, 0, -9.5) and the grid side, the leaders, Juniper's spot and Thistle moved with it. Mint and her buttons stand inside the loop, the washers at (22, -36). Nothing lies on the road. This branch, vehicle-engineer and environment-artist must be merged together.
- **Towing:** `ROPE` in `src/cart.gd` is 5 long so the follow camera stands between Pip and the cart; a true-size loaded cart hides him from any view behind it.
- `tests/dev/play_mission.gd` plays the whole mission with keys only and prints it. Run it after changing places, dialogue or the course; try several seeds.

## Defeat and saves
Recovered the mission autosave. Pip now drops and saves the last load at defeat, before the 1.4 s fall. A full-health catch uses the same path. Patrol dialogue waits until recovery so it cannot interrupt the return home. The remaining cargo, inventory and restocked pickup survive reloading. The save format is unchanged.

Godot 4.3 passed 177 checks, including seven defeat checks in `tests/suites/mission.gd` that use a temporary campaign file. No script errors during the suite. This branch still reports missing track pieces and dummy renderer mesh errors. The editor import also reported stale `Catalogue.PARTS` calls in `tests/dev/cart_lineup.gd`. Recheck after taking the vehicle changes. The branch scale check reports 25 problems outside mission code.

## Judge, interface round 1: FAIL
Scores: colour / craft / form / layout / clean / identity. Bar: 8 on each.

| Frame | Scores |
|---|---|
| explore | 8 6 7 7 7 8 |
| tow | 8 6 7 6 7 8 |
| dialogue | 8 6 8 9 8 8 |
| confront | 8 6 8 8 8 8 |
| choices | 8 5 7 8 8 7 |
| race | 8 6 7 6 7 8 |
| result | 8 7 8 8 8 8 |
| journal | 8 7 8 8 8 9 |
| pause | 8 7 8 8 7 8 |

Required: hide that reads as hide, not varnished wood; shadows that are not cut off; contents clear of the stitching; birch instead of planking; no smudge behind spoken asides; countdown above Pip; no repeated line on the result card. Keep the typefaces, the three panel sizes, the crests, the relation threads and the button sliders. All of these are reworked. Round 2 went to the judge with explore, tow, dialogue, choices, aside, confront, countdown, race, result, journal, pause, the three bench frames and two crops; verdict below.

## Judge, interface round 2: FAIL, close
Colour, craft, form, layout, clean, identity; 8 passes.

| Frame | Scores |
|---|---|
| explore | 8 7 8 8 8 8 |
| tow | 8 7 8 8 8 8 |
| dialogue | 8 7 8 8 8 9 |
| choices | 8 7 8 8 7 8 |
| confront | 8 7 8 8 8 9 |
| aside | 8 7 8 6 7 8 |
| race | 8 7 7 7 7 8 |
| countdown | 7 6 6 7 7 6 |
| result | 8 8 8 8 8 9 PASS |
| journal | 8 8 8 8 8 9 PASS |
| pause | 8 8 8 7 7 8 |
| bench | 7 8 8 8 6 9 |
| bench, part in hand | 7 7 7 7 6 8 |
| bench, push | 7 7 8 8 6 9 |

Required:
1. Hide grain (lifts seven frames): small rounded cells of uneven size, not a maze of ridges; finer, lower contrast, flatter behind text; rubbed lighter edges, dark pulled dents at stitch holes, a few long creases in all directions. Name and choice strips clearly felt.
2. Part in hand: the shelf shows the held part; rings of chalk or thread, the nearest brighter; a ring clear of the cart tied to it.
3. Shelf finds all visible, used ones too.
4. Race bar gets a symbol and is shown part filled. Countdown digit made of felt or painted on a button, over the cart or clear sky, not by the sail's sun.
5. Aside at least 16 px from the health bar.
6. Pause: text 12 px further in, more space under the title. Unselected choices stitched fully or not at all.

Polish: empty find slots hard to see on dark soil; the same corner knot on every small panel. Keep the birch paper with edge marks, rail and wire ties, crests, relation threads, clover plots, sliders, typefaces, leaf arrow and bench layout.

Round 3 needs: explore, dialogue, choices, aside, race with the bar part filled, countdown, pause, bench, bench with a part in hand, one 200% hide crop.

## Judge, main menu and Game Over, round 1: FAIL, close
Menu without saves 8 7 7 7 8 7; with saves 7 7 7 7 8 7; Start over? 7 7 7 7 8 7; save list 7 6 6 7 7 7; Game Over 7 7 8 8 8 7.

1. Chosen strip: a real gold-dyed strip with dark thread, not the brown one multiplied. Use the round 3 hide.
2. Game Over: Pip smiles under it. Grade him to a near silhouette with one low warm light on the cart. Do not edit the picture file.
3. Title: a made thing (bark, hide, twigs, thread) with the crest in it.
4. Save list: a proper low strip, name at left, plots as clovers at right, Back set apart.
5. Line up title, rule, strips and labels.
6. "Start over?" gets its own dye and a line saying what is lost.

Also asked by the lead: Settings on the main menu (same as pause), and a 21:9 window filled by cropping with everything on screen. Round 2 needs menu with saves, Start over, full save list, Game Over at 1920x1080 and a 200% crop of the gold strip. Keep the dark left side, faded Load Game, birch card, withered clovers, motes and wording.

## Interface round 3 and menu round 2 (2026-12-28/29): menu fixed to the list, NOT passed
All items listed in round 2 of the interface and round 1 of the menu were built. The strict blind judges still fail both sets. Judges saw no earlier scores; scores differ noticeably between judges on the same art.

Latest in-game judge (light, colour, materials, form, composition, clean, identity, craft):

| Frame | Scores | |
|---|---|---|
| explore | 8 8 7 8 7 8 8 7 | FAIL |
| dialogue | 8 8 8 8 8 8 8 8 | PASS |
| choices | 8 8 8 8 8 8 8 8 | PASS |
| aside | 8 8 7 8 8 8 8 7 | FAIL |
| pause | 8 8 7 7 8 7 8 7 | FAIL |
| race | 8 8 7 7 8 8 8 7 | FAIL |
| countdown | 8 8 7 7 8 8 8 7 | FAIL |
| bench | 8 8 7 8 8 8 8 7 | FAIL |
| bench_hold | 8 8 7 8 8 7 8 7 | FAIL |
| bench_push | 8 8 7 8 8 8 8 7 | FAIL |
| hide crop, 200% | 8 8 8 8 n/a 8 8 8 | PASS |

Latest menu judge (light, colour, materials, form, composition, clean, identity, craft, wow):

| Frame | Scores | |
|---|---|---|
| menu | 9 9 8 8 8 8 8 7 8 | FAIL |
| menu with saves open | 9 9 8 8 8 8 8 7 8 | FAIL |
| Start over? | 9 9 8 8 8 8 8 7 n/a | FAIL |
| save list | 9 8 8 8 8 8 8 7 n/a | FAIL |
| settings | 8 8 7 7 7 7 7 6 n/a | FAIL |
| 21:9 | 9 9 8 8 7 8 8 7 7 | FAIL |
| Game Over | 7 7 8 8 8 7 8 8 n/a | FAIL |
| gold strip crop, 200% | n/a 9 7 8 n/a 8 n/a 7 n/a | FAIL |

An earlier judge of the menu round, before the keys, panel lashings and slider changed, passed all seven screens at 8 or more (the 21:9 view re-judged alone after its crop was fixed). Do not count that as a pass for the current art.

## Next
1. Yarn, twig, slider cord, button knob, keys and arrows are drawn as SVG and have failed three rounds running as flat vector art beside the hide and paper. Render them from modelled pieces in Blender (bpy): two or three plied strands with fibre and contact shadow, bark with relief and a cut end, a wooden or bone button, carved twig-slice keys. A coarser yarn with half as many turns for the small bench stats.
2. Menu: three or four strip variants so none repeats beside itself; a thread divider with a knot; real grain and end grain on the title board; settings header clear of the rod, and less blur behind it; felt direction and volume in the gold strip and its stitches; foliage layers for the left of 21:9; Pip's eyes and a believable light source on Game Over.
3. Layout: centre or shrink the hint strip in explore; move "Paused" down clear of the lashing; make the race "You" tag stitched to the ribbon.
4. World faults the judges listed (flat house and fence, faceted bushes, grid paving, Pip filling the dialogue corner, flat sign lettering) belong to other areas.
5. True size (`docs/SCALE.md`): check pickups and cargo after each merge of `agent/vehicle-engineer`. `tests/dev/play_mission.gd` never takes the spoon.
6. `origin/autosave/mission-designer` holds an older unfinished menu attempt that was not merged; this work replaces it.

## Tools
- `tests/shots_ui.gd`: on software rendering each frame takes minutes and the workshop run about 25; run one Godot at a time (it reaches 4.6 GB). Run `workshop` in its own process.
- `src/ui/yarn.gd` lays yarn one turn at a time along the twigs.
- `tools/assets/ui/pip_mask.py` (needs opencv) refines Pip's Game Over mask; `build.mjs` runs it.
- `tests/shots_ui.gd` renders the interface into `build/ui/`. Name frames after `--ant-game-test` to render only those; add `hd` for 1920x1080 (needs an Xvfb screen of that size).
- `tools/assets/ui/build.mjs [piece ...]` draws the interface artwork from `art.html` with Chrome, then `to_webp.py` converts it. Needs `NODE_PATH=$(npm root -g)` with Playwright. Building everything takes several minutes; name the pieces.
- `tests/suites/mission.gd` checks every conversation label, plays 60 random missions and tests saves. `tests/suites/bench.gd` tests the bench.

## Watch out
- Dialogue may not assume facts the opening does not tell. `docs/LORE.md` lists them.
- The real fence and house are far away at true size. Conversations refer to the line, the big clover and the patio edge instead.
- One bottle cap is wider than Pip is tall. There is only one, and it is Rue's roof.
- A wrapped `Label` must get its width before its text, or it grows off the panel.
- `Skin` is a Godot class name; the style helper is `Look`.
- After an import with missing `.godot/`, wait until it ends: tests against a half-finished import report thousands of missing models.
- Being caught only sends Pip home while `Player` has full health; with the combat branch `defeated` does it.
