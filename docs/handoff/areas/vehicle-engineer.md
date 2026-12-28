# vehicle-engineer

## 27 December · Claude · Owner's skinned pigeon (supersedes the entry below)
**No independent blind judge was run: this session cannot start another agent.** Scores are the author's own, so they are not a gate. By them all three views still FAIL (8 needed everywhere).

| View | light | colour | materials | form | comp. | density | clean | appeal | wow | identity | craft |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Mid-dive (0.9 s) | 7 | 8 | 7 | 8 | 8 | 7 | 7 | 7 | 8 | 8 | 7 |
| Peck (1.75 s) | 7 | 8 | 7 | 7 | 7 | 7 | 7 | 7 | 8 | 8 | 7 |
| Full wing (free camera) | 7 | 8 | 7 | 8 | 7 | 7 | 7 | 7 | 7 | 8 | 7 |

- DONE: model normalised (54 cm across, faces -z, 75 bones) and coloured by `tools/assets/vehicles/pigeon.py`; flight driven by seeking `metarigAction_004`, with bone offsets for sweep, talons, neck and bill; warm fill light on the bird only; camera fits bird and Pip during the stoop; LODs off.
- Source defects worked around: the clip's keys were offsets from the rest pose (played raw, the bird collapses to a point); no textures; no author or licence (see CREDITS.md).
- Godot drops unchanging tracks, so `reset_bone_poses()` must precede every seek or bone offsets accumulate.
- Weak: bird is cool and flat on its shaded side; thrust toes read as a red tangle; eye and bill small at race distance; head hangs low in the peck; at 0.75 s the bird is still small. Rest span is 54 cm but bill to tail is only about 20 cm (a real pigeon is about 33).
- NEXT STEP: independent judge on captures from `tools/race_shots.sh race=1 pigeon=1 at=0.9,1.25,1.75 --yard-quality=2`; then lighting and toes.
- Captured in software Vulkan with other textures at reduced compression locally (not committed).

## 27 December · Claude · Living pigeon (from 1042214)
Self-scored against `.claude/agents/visual-judge.md`. **Not an independent judge, and all three frames FAIL (every score must be 8).**

| Frame | light | colour | materials | form | comp. | density | clean | appeal | wow | identity | craft |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Mid-dive | 7 | 8 | 7 | 7 | 7 | 7 | 8 | 7 | 7 | 8 | 7 |
| Peck / take | 7 | 8 | 8 | 8 | 8 | 7 | 7 | 8 | 8 | 8 | 7 |
| Full wing (free camera) | 7 | 8 | 7 | 7 | 7 | 7 | 7 | 7 | 7 | 8 | 7 |

- DONE: `pigeon.py` rebuilt (smooth skin with baked feather maps, cambered wings, amber eye, cere, jointed coral feet; surfaces plumage/vane/bare/eye). Matte shader, soft neck iridescence. Banked stoop, faces its travel, lands three-quarters on. Camera stands back from the rearmost cart. No outside mesh used.
- Weak: wing edges read as ribbed bands and the wings as slabs edge-on; bird is backlit and dark from the game camera; its shadow reads as flat shade from that low; face is small mid-dive; Pip is small in the gust frame.
- NEXT STEP: volume and smoother leading edge on the arm; a bounce light for the ambush; a closer mid-dive beat; then an independent judge.
- Captures: `tools/race_shots.sh race=1 pigeon=1 at=0.82,1.25,1.75 --yard-quality=2` (default race=2 has no Onyx). Software Vulkan; other textures at reduced compression locally.

## State
- Astra, Dec 26: nectar goes to the first cart across the gate within each tick. Contact pushes now trigger gum and nectar too. Both regressions failed before the fix and pass now. Guided starter finishes first in 29.94 s, throttle alone fifth in 54.53 s at 60 Hz.
- Claude completed a second pass on the buttons, sail, lashings and cocktail stick through 1f7a31d. Keep the detailed mast. The next step is to render round 2 for the judge.
Vehicles are built from junk: catalogue, assembly rules, statistics, simulation, rival builds, wind, sail, damage and shedding all work, at true centimetre sizes. All tests pass.
- Astra: debris moved into RaceSim (`src/vehicles/debris.gd`), lapped traffic and finish contacts, steering damping, cap rolling resistance, `Assembly.random` respects owned lashings, `tests/suites/racing.gd`. Keep these.
- Claude since then: first-cart mast is now `cocktail_stick` (thin, tall); the pencil stands point up and is the heavy mast or the lance. `axle_tail` on every base but the spoon is a rear fork for one `bottle_cap`; the cap can also be a seat tub. `tube_cap` replaced the old "Cap". Pip starts from the middle row.
- Balance: Onyx blocks in spells, not for ever. Rivals lower the sail at their pace (before, Mint ignored it). First bumps off the line do no damage; wheels hold 2.2 times better than knotted parts. A careful driver wins by several seconds, a weaving one just wins, throttle alone comes last.
- The band drive now runs backwards from the stub, clear of the seated driver. `CartVisual.add_controls()` adds a tiller and footrest at character-artist's hand and foot points (tiller bar x +-0.15, y 0.28, z -0.33 from the seat; soles y 0.13, z -0.54).
- The matchstick base uses 4.5 cm matches.

## Merge together, not alone
The course centre moved from (18, -18) to (20, -19.5) so that the road clears the workshop. `race_course.gd` has it here; `layout.gd` (TRACK_CENTER, TRACK_HALF 4.6) is on `agent/environment-artist`, and GRID (20, 0, -9.5), in `src/mission/places.gd`, is on `agent/mission-designer`. The lead merges the three branches at once and updates ARCHITECTURE.md. Approved by the lead.

## Judge
**Spoon cart: PASS in round 2** (3966a5b; 8 or 9 on everything). It is the quality mark for every other part. Keep: button wheels with bored rope holes, handle repair, thread-reel motor, match, sail patch, rope, translucent spoon edge. Best angle: `cam=20.4,2.0,-14.4 look=16.4,2.4,-8.6 fov=56` with the cart at (16,0,-8.3), yaw -1.2.
**Round 3 (a031a10): PASS** seated Pip, start grid, Vale's build, Mint's build. **FAIL** race camera, Onyx's build, Ember's build. No size faults. Scores colour/materials/form/composition/clean/identity/craft: seated 8 8 8 8 8 9 9; grid 8 8 8 8 8 9 9; chase 8 8 8 4-6 5-7 9 8; Vale 8 8 8 - 8 9 8; Mint 8 9 8 - 8 9 9; Ember 8 7 7 - 8 9 7; Onyx 8 7 6 - 7 9 7.
Required, and what was done since:
1. Race camera: rivals out of the way, never inside a cart; Pip visible and about an eighth of frame height; his cart the clearest thing; next bend in view; wheels clear of the fence. Done: camera follows the road from above (`race_camera.gd`), `clear_view()` fades carts in front of him or at the lens, motor moved down and back (`deck_rear` of the spoon), kerb moved out to 4.6 and `Course.WALL` in to 3.2.
2. Bottle cap: 21 even flutes, rolled metal edge, crisp chips. Done (`cap_wheel`).
3. Pencil: scalloped paint edge, grain, flat sides, stamp, tooth marks. Done (`stub`).
4. Maple key: papery, veined, light through it (`samara`). Honey: sagging, glossy (`honey_dab`). Done.
Do not lose: arch and banner, button start line, stone-edged track, Vale's leaf hull and feather, Mint's lashed twigs and burr, wind-up key motor, tyres.
Rival paces 5.00, 5.05, 4.46, 4.20. The kerb must drag (0.013 in `cart_body.gd`) or a cart leaning on it all the way round wins.
Painted bands need separate skins or `generate_lods=false`, or the engine's distant versions smear them.

Parts now come loose from repeated hits only (`WORK` 0.8 in `cart_body.gd`). All vehicle and track meshes are in `docs/scale.json`.

## For character-artist
Nothing to change: the seated pose, fists and cape look right in the cart. The rivals' own models are still needed; Ember's stands in for all four.

## Next
1. Round 4 goes to the judge: chase camera at 9, 13, 17, 19 s, close-ups of the four parts, Onyx, Ember, the silhouette row (`cart_lineup.gd set=mode:outlines`).
2. For environment-artist: a moss cushion near (33.5, 0, -11) lies in the outer edge of the track; carts lean into it at 17 s.
3. Check that each rival's fists meet the bar and pegs once their own models exist (`seat_points()`).
4. Set 2 towards 40 finds. Tell mission-designer each new id.
`chassis_twig` is 92k triangles; the owner prefers quality over savings, so leave it.

## Traps
- A script error in a headless script leaves Godot running for ever: use `timeout`.
- Shapes are drawn at 1 unit = 1.5 cm (`kit.UNIT`), exported at true size.
- `tests/run_tests.gd` steers bang-bang to lane 0. One run is chaotic: when tuning, test several start positions, not one.
- Mission QA: dropped cargo can return on reload; mission-designer should save after `Mishaps._send_home`.

## Tools
`tools/assets/vehicles/build_junk.py`, `build_parts.py`, `build_track.py [id ...]`; `tests/dev/cart_lineup.gd` for looking at vehicles.
