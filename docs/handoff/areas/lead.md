# Lead

## 1 January · Claude · Astra's outer gardens, save browser, sounds and pack racing merged; the pigeon scene made anew
**DONE**
- Merged `astra/race-pack-feel`, `astra/outer-gardens` (holds `astra/yard-missions`) and `astra/gta-cutscenes`. The sandy strips behind the edging follow the yard's new size; the pause menu has both the map and the saves. Two stale tests mended.
- **The pigeon**: was 3.7 seconds inside a running race. Now 23 shots, 47 seconds, the race standing still: the shadow, Pip looks up, the stoop out of the sun, the gust (slow), Pip in the air, the crash, the landing, Onyx, its eye, the strike, Pip sees, Ember decides, blitzes under the wing and wins, the empty cart. Then Pip drives the last half metre alone and comes second. All 25 suites and the scale check pass. New wing, claw, bill and cooing sounds (`tools/audio/pigeon.py`).
- To change it: time and place of everything in `pigeon_stage.gd`, cameras in `pigeon_scene.gd`; `tests/dev/pigeon_shots.gd` takes stills or a moving preview.

**NOT DONE** — No judge score. Not timed on the owner's laptop. No Windows build, by the owner's wish. The cost of the larger yard has not been measured.


## 31 December · Claude · Version 13: Astra's four branches merged
**DONE**
- Merged `astra/yard-lighting-review` (with it the four `agent/` branches), `astra/yard-finds-expansion`, `astra/yard-traversal-fun` and `astra/race-track-fun`. Only area notes clashed; both sides kept. `claude/items-17-21` stays out, as decided below.
- **Run and jump with the trolley on the rope.** Owner: "sprint and jump ain't working". Both were switched off while roped, which is most of the first mission, though the hint bar offered them. Now 82% of free speed and 85% of the jump; no skips or carving on the rope. Measured with real key events and a full load: walk 2.9, run 4.6 cm/s, jump 0.88 cm, trolley at most 6.6 cm behind.
- **Full screen**: in both settings lists, and F11 or Alt+Enter anywhere (`src/ui/window_key.gd`). Off at first, remembered.
- **The film no longer runs out of graphics memory pieces on small chips** through Vulkan (4096 allowed). New Game under Wine with the small-chip layer closed in the film. The pond's reflection held its plants for 300 pictures, wherever the film had gone; and at a cut old and new blocks were held together. `beds.gd` lets go of the first and reuses the memory of the second: highest 4059 before, 3595 after. The same plants stand in the same places (`tests/suites/beds.gd`).
- The new sky (`PROCESS_MODE_REALTIME`) costs about a quarter of the old one, which redrew its reflection every picture.
- A line being said no longer lies over the Games board.

**NOT DONE** — No judge scores for the merged lighting, race track or finds; looked at by Claude only. DirectX 12 still unseen here; the owner's report from version 12 has not come yet.

## 30 December · Claude · Version 12: the DirectX 12 crash is a fault in Godot 4.3
**CAUSE** — Version 11 closed on the owner's laptop with "illegal instruction" at 0x7FF71044FDED. Only one fatal stop in the exe has that offset: the driver's `_bind_vertex_buffers`, in draw indexed, reading a stride the pipeline in use does not have. Likely because the right pipeline could not be made, so the previous one is still in use; which one, and why, is not known yet. It depends on the order of drawing, which fits New Game working once and a save not. Version 11's protections for built-in graphics were also all off: through DirectX 12 the chip was not recognised as one (the report shows the full rehearsal).
**DONE**
- `tools/patch_windows.py`: **run it on the exe after every Windows export.** Leaves out only the draw in question. Checked by calling both patched functions with made-up states, and by playing the patched file under Wine through Vulkan. An object may be missing where the game used to close.
- `Settings.shared()` also goes by the chip's name.
- The report quotes new engine errors as they happen (lines with `!`), and names each look of the rehearsal.
- Wine 11.23 from the Nix cache starts Godot's DirectX 12, but cannot read its shaders: no use for testing the game.

**NEXT STEP** — The `!` lines of the owner's next report name the pipeline that fails. Mend that shader or material.

## 30 December · Claude · Version 11, second part: a saved game closed on DirectX 12
**KNOWN** — Version 10 through DirectX 12: New Game ran smoothly on the owner's laptop, then loading a save closed it between "first picture" and "playing" with 2,300 MB on the card; the owner says also on Medium. Version 10 on Vulkan had failed on buffers ("Buffer argument is not a valid buffer"). Direct3D 12 cannot be run here, so the cause is inferred: a save shows the whole garden at full size at once (a card busy too long is reset by Windows), High drew at four times the screen, and memory is tight (about 1 GB of buffers at Medium once each is rounded to 64 KB, plus 1.1 GB for the game itself).
**DONE** — On shared graphics only: High draws at the screen's own size with the Medium shadow map; every quality starts at 0.6 of the size after loading and rises (`steady.gd`); a start that failed on High goes back to Auto; High saved by older versions becomes Auto once. Loading a save also draws the view to three other sides beforehand. DirectX 12 descriptor room per frame raised in project.godot. The report names the first eight pictures and quotes each engine complaint once.
**CHECKED** — All suites; the Windows file under Wine with a layer posing as built-in graphics: New Game, and a mid-game save on Medium and High, all reach play. Separate cards are untouched. No judge.

**NEXT STEP** — The owner's report from version 11.

## 30 December · Claude · Version 11: DirectX 12 by itself where the Vulkan driver fails
**KNOWN** — Version 10 got past the point where 9 closed (the allocation limit), built everything, and its report ends at "first drawing" on Vulkan 1.3.217. Why is not known: no engine log yet. Suspects: the first picture (the card held 62 MB until then, so everything went to it at once; Windows resets a card busy for two seconds) or that old AMD driver itself.
**DONE**
- `src/driver.gd`: the title screen opens the game again with `--rendering-driver d3d12` on built-in AMD graphics with Vulkan before 1.3.250, or after a failed start; the choice is in `user://graphics.txt`, and once a driver has reached playing it stays. Needs `dxil.dll` beside the exe. Seen working under Wine up to the second copy opening; Wine's DirectX 12 cannot run the game.
- The loading screen is drawn while the garden is built, so it goes to the card bit by bit (377 MB by "colonies", 1,000 MB before the first view, here). The first view is drawn to 11 growing distances, each noted in the report.

**NEXT STEP** — The owner's report from version 11: which step, which driver (third line: 12_0 is DirectX), and the "playing" lines for speed.

## 30 December · Claude · Version 10: why it closed on the owner's laptop, and its speed
**CAUSE, reproduced** — The notes below on versions 7 to 9 guessed wrong. The garden's plants were some 14,000 to 18,000 MultiMeshes, each with its own graphics memory; the laptop's Vulkan driver allows 4096 allocations. Report: `vmaCreateImage failed with error -10` (too many objects). A Vulkan layer that enforces 4096 allocations and 512 MB made version 9 fail with that error at the same place, under Wine. Through DirectX 12 the game opened on the laptop, barely playable, with 1,955 MB on the card: a piece there takes at least 64 KB (an inference, not measured here).
**DONE**
- `src/environment/beds.gd`: plants with a visibility range are handed to the card only near the distance where they show, and distant stand-ins are joined in larger blocks. `Scatter.flush` uses it. Film openings go through `Beds.openings`, not the node list. In tests everything is made at once unless `--beds` is given; `tests/suites/beds.gd` checks it is the same garden (positions only when run with a screen).
- With the same layer: peak about 3,000 allocations, none refused, loading and film. At Medium, draws home 1417 to 1044, film 1211 to 864, race 1261 to 714. Nine film shots on High against the old way: identical but for a few pixels. By eye and by difference, not scored by the judge.
- `steady.gd`: judges by the time between pictures if the card gives no timing; shapes no finer than the pixels drawn; every 20 s a line in AntGames-report.txt with speed, card and processor time, draws and scale.
- Below High, moss mats and earth crumbs beside the trails reach their next detail level sooner (up to about 1.5 pixels off).

**NEXT STEP** — Frame rate on the laptop is not known: read the "playing" lines of its report. Card time high: pixels or triangles (about 12 M in view at home on Medium, a third of it `plates_a/b` and moss mats). Processor time high: draws. New things that repeat by the thousand must go through `Scatter` with a range, or share few MultiMeshes.

## 30 December · Astra · Dialogue, supply road, yard driving and eye glare

**DONE** — NPCs turn and settle during dialogue. Patrol and camera stop drifting. Colony updates go to the journal. The oak remains home and the workshop is a supply stop. The wider approach and side routes use the existing yard boundary. Pip receives the trolley from Juniper. Use E or Y near a finished cart to drive, then again to get out. R or LB still toggles the hitch. Drive with WASD, arrows or the left stick. Enter the grid on foot. Race gates now create honey and gum only for races, and reset removes them and forage.

**Verification** — Godot 4.3 at fixed 60 fps passed 955 checks, zero failures or script errors. Later edits were covered by the mission replay (60 checks), environment and character suites (159 checks) and a final character rerun (104 checks). Scale passed all 301 models. The headless log includes dummy renderer null mesh diagnostics and a get_global_transform outside-tree error at mission teardown. Investigate on a native build. An isolated 49-angle sun sweep over an eye sphere reduced peak frame-to-frame luminance change from 0.358 to 0.144 near and 0.165 to 0.138 far. Checked Pip, Juniper and Dock from the front.

**IN PROGRESS** — Owner approved the yard for this merge despite the independent review. Scores for the last layout captures, before the final eye lighting refinement, follow.

| View | Light | Colour | Materials | Form | Depth | Density | Clean | Appeal | Wow | Identity | Craft |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Spawn | 7 | 7 | 6 | 7 | 7 | 8 | 7 | 6 | 6 | 8 | 7 |
| Drive | 7 | 7 | 6 | 7 | 8 | 8 | 7 | 6 | — | 8 | 7 |

**NEXT STEP** — Keep the lane open. Separate Pip’s legs from the road and his head from the rail, reduce moss sparkle, frame the distant house and give the exit prompt more space below the wheel. Check eyes in motion on the laptop.

## 30 December · Claude · Version 8 still closed on the owner's laptop: the report, and version 9
**KNOWN** — Report: Ryzen 5 5625U, Radeon, 7.5 GB, Vulkan 1.3.217 (an old driver). It ended during "garden", before any rehearsal, with only the loading picture on screen and 316 MB on the card. So the memory explanation below was wrong. The Windows file runs through to the film under Wine and the Vulkan validation layer reports nothing: it is particular to that driver, and not reproduced.
**DONE** — On shared graphics, or after a failed start, `Loading.careful`: files read on the main thread, the garden built with the render loop off, only the first picture prepared. That is the order of the versions before 7. The report names each part of the garden and quotes the engine's log of the failed start.
- `2 - ONLY IF IT CLOSES.bat` starts with `--rendering-driver d3d12` and Microsoft's `dxil.dll` (from the NuGet package Microsoft.Direct3D.DXC): not testable here, Wine's Direct3D 12 crashes before the menu.
- To test the Windows file here: `apt-get install wine64`, run with `env -i HOME=… DISPLAY=… /usr/lib/wine/wine64 AntGames.exe` (it crashes with this shell's own environment).

**NEXT STEP** — Does version 9 open on the owner's laptop? If not: a newer AMD driver, the second .bat, and the new report.

## 30 December · Claude · Version 7 closed by itself while loading on the owner's laptop
**LIKELY CAUSE, not proven** — Ryzen 5 with 0.5 GB shared graphics. The rehearsal of the whole film and race at once took the game to 5.0 GB here, against 3.8 GB for version 6, which ran on that laptop. No log from the laptop yet.
**DONE** — Peak with Auto on built-in graphics now 3.2 GB (software renderer, so only the comparison counts).
- Built-in graphics rehearse only the first picture; cards with their own memory still rehearse everything (`--rehearse` forces it). The price on built-in graphics: short stops at some film cuts and at the first race start, as in version 6.
- If a start ends in the rehearsal, the next one leaves it out. `src/report.gd` writes `AntGames-report.txt` beside the game with every step and the memory: ask for that file first when a start fails.
- The oak's bark is solid only below 200 cm and the road's collision uses every second point: about 550 MB less, nothing visible.

**NEXT STEP** — Does version 8 open on the owner's laptop? If not, read the report file.

## 30 December · Claude · Freezes at New Game and at the race, and lag on a strong laptop
**CAUSE** — New Game built the garden in one block (14 to 25 s here, no pictures, so Windows said "Not Responding"), then the driver prepared every shader on the first drawn frame. The race has its own light and haze, and fading rivals are drawn another way: both were first prepared on the grid. Lag: many models had no useful detail levels (`tools/lods`), `lod_bias` overrides went up to 20, and Auto began High at four times the screen's pixels.
**DONE**
- `src/ui/loading.gd` loading screen; `src/breath.gd` lets building pause between steps (off in tests, where all is synchronous); `src/rehearsal.gd` draws home, course, rival carts and film shots once, unseen. A new building loop that takes long needs `if Breath.due(): await Breath.next(self)`. New effects or environments that first appear mid-game belong in the rehearsal.
- `tools/lods/make.sh` measures detail levels for every model; `tools/import/levels.gd` puts them on at import. **Run it after changing any .glb.** `Scatter.FINE` caps the overrides; signs keep 4.0, their rope ties thinned at 2.0.
- Auto on High starts at screen size and climbs if the card has room (`steady.gd`).
- True triangles on High, view + shadow, before and after: home 45.5+17.7 M / 19.9+4.6 M; race 20.4+12.2 / 11.4+4.4; film 44.8+15.1 / 19.9+4.0. Measured on a software renderer; frame rate on a real card is not measured. Stills of 4 garden views and 6 film shots compared by eye, not scored by the judge.
- Building the road on worker threads gave it random holes: do not.

**NEXT STEP** — The owner's and their friend's frame rate and loading time with laptop version 7.

## 30 December · Claude · Race sabotages and the finished nest view merged
**DONE** — `astra/race-sabotages` 4032c30 (six forage finds, `docs/RACE_SABOTAGE_DESIGN.md`) and `agent/environment-artist` c92966c (nest arch and wide oak view, both judge PASS). The menus list the race controls beside the new fighting moves. Film frame times stayed at their improved level.
- The sabotage models and effects were looked at on screen, not scored by the judge.

**NEXT STEP** — The owner's feel for the warning times and item balance; frame rate on the laptop.

## 29 December · Claude · Why the opening ran at 2 to 3 frames a second, even on Low
**CAUSE** — Godot counts a MultiMesh once whatever its number of copies, so every triangle count taken so far left out the plants. The oak drew up to 80 M leaf triangles (46,000 sprigs of 1,740, no detail levels); a hedge bush never fell below 165,000 or 376,000, because Godot's simplifier will not touch an open edge; the burrow shot drew the whole garden behind its walls.
**DONE** — `tools/import/grid_leaves.gd` makes levels from the leaves' own grids with a measured error in cm; crown, moss and hedges are cut into small blocks; `indoors` on a shot hides scenery behind a closed set; Low now adapts its resolution as Auto does (`src/steady.gd`). Close up the models are unchanged.
- Milliseconds a frame, Low, software renderer, before and after: oak shot 13,500 / 3,200; bough fight 13,300 / 4,200; cart race 11,900 / 4,800; first shot 5,000 / 1,800; burrow 8,900 / 300; play at home 6,000 / 3,300. Not measured on a real laptop. Before and after stills compared by eye, not scored by the judge.
- `tests/dev/profile_film.gd` lists each shot. To know what plants cost, hide them and time a frame; do not trust the counts.

**NEXT STEP** — The owner's frame rate on their laptop. Still heaviest: `oak_bough`, `cart_race`, `ant_games`.

## 29 December · Claude · Owner's evening commits merged
**DONE** — By the owner's word: `astra/combat-moveset` 1e0ba85 (forked staff: heavy, brace, plunge, sprint poke; `docs/COMBAT_DESIGN.md`), `agent/environment-artist` f985f97 (windmill, seed lanterns, open trail to the nest bridge; judge PASS for Home and Left), `agent/character-artist` 29f3b7b (Moss finished).
- Heavy (V, right click, RT) and block (X, LT) are now in the pause menu and settings. Exploration runs with L3 instead of RT.
- The Moss check in the character suite describes his new crest, now in the `Whiskers` mesh.

**NEXT STEP** — The owner's feel for the 130 ms catch and the delayed third strike.

## 29 December · Claude · The owner's playtest faults
**DONE**
- The owner's interface bundle (415d118) is merged. No judge PASS; merged because the owner asked.
- Driving: `cart_body.gd` no longer turns, centres or bounces the cart. Past `EDGE` it falls, rolls and is set back. Rivals and test drivers steer with `rival_driver.gd: hold()`. Compare skill levels with `tests/dev/race_drivers.gd`.
- Oak: the stair reaches the lawn, ends in a railed lookout and is solid (`great_tree.gd _solid`; treads are their own surface, `tread`, so only a smooth ramp carries Pip). Walk it with `tests/dev/climb_oak.gd from=150`.
- Lily pads are solid. Bricks now run along the house side, where the barrier could not be seen.
- Honeycomb: the pickup on the road is the bench's comb (`part_honey`), and the wheel coating is the same comb in rows (`comb.py coat`). `track_nectar` is unused now.
- Road (owner's screenshot): the bark bridge and the roots are no longer ruled stripes; both are redone in `track.gdshader`.
- Lag: `src/steady.gd` lowers and restores the render scale while the quality setting is Auto, by measured graphics time. Low, Medium and High are untouched. Never tried on a real graphics card.

**NEXT STEP** — The owner's frame rate with quality on Auto. If still low: the far lawn is about a third of all draw calls (`profile_view.gd draws=1`). Judge the interface, lookout and wheel comb.

## 29 December · Claude · Act I merge and Windows build
**DONE** — Everything below is in `claude/gifted-dirac-idorh5`, by the owner's instruction.

| Merged | Tip |
|---|---|
| vehicle-engineer (with mission-designer), environment-artist, character-artist | ba21fae, 58abf06, 8358e4b, 663cbd6 |
| audio-composer and cinematic-director: 14 Bella v6 lines with the 35-shot cut | 2b353f0, f2af799 |
| combat-designer with the owner's bundles: rolls (c274f90) and creature fight feel (df1380d) | df1380d |
| Astra: cart, yard towing, foliage, surface particles, safe saves | 243165c, 63be07b, 2c0be85, a8e0f05, 478df01 |
| From `claude/items-17-21` only: moss glare b8a82b2, Pip's cloth 4a142d6, dropped gum 3c0174a | the rest of that branch is superseded; do not merge it |
| `autosave/mission-designer`: patchwork menu buttons, title, save list, the way out from behind the bench | a3fc9a7 |

- Track centre (20, -19.5) and grid (20, -9.5) are unchanged. `cart_lineup.gd` and the CC0 entry for `White_Pigeon.glb` were already right.
- 4a142d6 also needs `ground_speed` and `tail` from 298ccd0; only those lines were taken. Pip has his own skin, `clay_knit`, so his matte wool and scarf motion do not reach the child and the commander, who share plain `clay`.
- The Moss failures came from checks written for the model before 759ee79. They now describe the rebuilt Moss: whiskers, 2.1 cm to the crown with the hood. The lead triangle check is 185,000 (Moss has 181,931; DIRECTION 15).
- Fixed: choosing "Not yet" at the first grid brought up the last race's speech. The opening check now holds the film while the camera settles. The pause menu lists the roll, heavy strike and facing an enemy.
- Added later the same day, once the owner approved it: environment-artist c9451d4 (nest sightline, bridge rails).

**IN PROGRESS** — Nothing half-edited here.

**Not passed by the judge, merged because the owner asked for a playtest:** main menu, Game Over and in-game interface; race view; spider death; centipede face, walk and death; Juniper. The rolls are posed by code because the clips are not baked into the models.

**ADDED** — Dark Commander (079fc86) merged. New crowd soldiers and Queens, and an opening recast to match the narration: see the cinematic-director note.

**NEXT STEP** — Judge the new soldiers, Queens and recast shots. The owner's playtest notes.  The ice cream scoop is out of the opening (owner, 29 December): the war shot at 62 s now shows the carpenter, weaver and trap-jaw standards driven into the ground, and a mossy knoll with toadstools stands behind the battle and the truce. Then the judge failures above, and the environment work in progress.

## 27 December · Claude · The owner's full story
- `docs/STORY.md` is the story and the authority. `docs/STORY_PLAN.md` has the order of work, conflicts, two open questions and draft script 5. Act I first; build nothing from later acts yet.
- The owner's bundle v4 (12a8665, on top of `claude/items-17-21` b18f162) goes into `agent/mission-designer`. It is not in integration: no judge PASS yet.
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

## 29 December · Claude · Laptop performance (`claude/laptop-perf-lods`, from 7a6b3ab)
Owner's order: make Act I run on integrated graphics, with nothing lost on High. Merged into integration on the owner's word; Medium, Low and the new rings have no judge PASS. The branch also holds `claude/traversal-camera-feel` (352b877) and `claude/feel-juice` (7ee4977).

Measured with `tests/dev/profile_view.gd` (same script on both builds; millions of triangles / draw calls, shadows included). Frame time is **software rendering in the cloud, not a laptop**: use it only to compare the two columns. Single runs vary by a tenth or more; Low wide oak was timed twice in turn.

| Quality | View | Triangles before | after | Draws before | after | Video memory before | after | Seconds a frame before | after |
|---|---|---|---|---|---|---|---|---|---|
| High | home | 30.43 | 15.56 | 2520 | 2550 | 843 MB | 753 MB | 23.7 | 22.0 |
| High | wide oak | 25.64 | 12.68 | 1919 | 2024 | 1080 MB | 990 MB | 34.7 | 34.5 |
| High | race | 33.95 | 17.99 | 2458 | 2478 | 1080 MB | 990 MB | 26.0 | 20.5 |
| Medium | home | 16.12 | 10.16 | 1999 | 1898 | 566 MB | 473 MB | 13.7 | 12.5 |
| Medium | wide oak | 14.58 | 9.06 | 1464 | 1491 | 625 MB | 525 MB | 30.7 | 37.4 (busy machine) |
| Medium | race | 19.98 | 12.83 | 1871 | 1844 | 625 MB | 525 MB | 18.0 | 17.3 |
| Low | home | 13.54 | 8.01 | 1663 | 1558 | 536 MB | 447 MB | 9.5 | 8.6 |
| Low | wide oak | 13.51 | 8.21 | 1330 | 1332 | 573 MB | 484 MB | 41.0, 36.8 | 35.3, 33.2 |
| Low | race | 17.27 | 10.17 | 1603 | 1441 | 573 MB | 484 MB | 14.8 | 15.1 |

- The table leaves out the pond's reflection probe. With it, High's video memory at start is 1109 MB before, 716 MB after (`mem=1`). Peak memory of the whole program, which here includes video memory: 2639 → 2531 MB on High, about 3000 → 2625 on Medium.
- **High's look:** home, oak, pond and nest compared with the old build in the same view order: under 0.1% of pixels differ by more than 8, about the same as the old build against itself (drifting spores). Compare in the same order: ranges fade by where the camera came from, and another order alone changes 2-4%.
- **What did it:** oak in 104 blocks (`tools/import/lean_mesh.gd`), far bushes simplified by half a pixel at most, plain shadow casters (`Kit.cast_simply`), pond mirror only when the pond is in frame, reflection atlas of 4 instead of 64, creature textures compressed with mipmaps.
- **Quality:** default is Auto (integrated: Medium, own card: High); Low or Medium saved by an older build is kept, but its High becomes Auto, because it was written without being chosen. A change takes effect when the garden next loads. Medium: no SSAO, half the far meadow, tiny plants cast no shadow, shadows to 45 cm. Low: also no glow, 40% planting, shadows to 24 cm. MSAA was already off at run time; now off in the project too.
- **Pigeon:** read in the background when Race 1 starts, freed after it. **Warm-up:** `src/warm_up.gd` draws fight and race effects once while loading; the first fight's stutter fell from 2.2 s to 0.8 s over a normal frame here. **Bystanders** off screen rest their face and cloth; about 0.05-0.1 ms each.
- **Tried and left out:** occlusion culling. Shapes that truly fit inside the nest, oak and pot saved nothing in home and race and 10% of draws in the wide oak view. Godot takes several frames to start culling, so test with 10 or more. Also left: four shadow splits on High (it uses two; four costs more), and thinning `part_coin` (its painted detail is in the vertices, and it already has LODs).
- **Checks:** 15 suites, 726 checks, 0 failures; `play_mission.gd seed=5` finished Act I before feel-juice was added; scale 0 problems, 0 unlisted.
- **Open:** real laptop frame rate, never measured. Draw calls barely moved, so they are the next thing if it is still slow. Medium and Low have not been judged. The new step-up has not been played by hand.

## Laptop version 14 (31 December)
- Patio wall: slabs are closed solids now, sandy joints behind them (`landmarks.py`, `boundary.gd`). They used to be open at the back, so one looked through them.
- Distance: no far blur in normal play or races (`atmosphere.gd`); near blur kept. Far fur and grass use fewer, wider blades (`tools/lods/strands.mjs`).
- Speed: about 35-40% fewer triangles in walking views (`scatter.gd` CASTER/FINE/most, `great_tree.gd`, `boundary.gd`). Bystander ants start asleep and stand still beyond 300 cm (`ant_model.gd` `_rest`): race work per picture about 18 ms to 10 ms in the cloud machine.
- `glide.gd` shows Pip, cart and cameras between the 60 steps. `steady.gd` learns when a smaller picture gains nothing and stays sharp.
- Race signs list only the racers; thread has a picture on the bench (`thread_hank.gd`).
- `Beds.film`: while the opening plays, plant blocks do not linger behind the camera and old ones are reused freely at cuts; the shipped build had reached 4096 pieces at the oak. Always run New Game under Wine with the small-chip layer before sending a build.
- Trap: `beds` suite limits blocks of graphics memory (chip cap 4096). Smaller Scatter chunks break it.
- Not done: judge pass on these looks; real frame rates from the owner's laptop.
- Merged from Astra: race-sabotages, yard-missions, gta-cutscenes, story-triathlon-update, github-readme. The two yard charts are stored compressed and loaded with the first map shown: uncompressed they took 43 MB and pushed the opening film past the 4096 pieces a small chip allows.
