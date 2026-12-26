# vehicle-engineer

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
Open: Pip's seated pose failed (forearm through the cape, one idle hand on the plastic). I supply the grips (`cart_visual.gd` `grips()`), character-artist the arms and cape. Then send the judge seated Pip and one frame from the real race camera while driving.
character-artist's pose is in (e2e2efc) and closes on the pegs.
Mint now drives a twig tricycle with a bottle cap behind and a maple-key propeller, so all four rivals differ in outline; paces are 5.00, 5.05, 4.50 and 4.20 (a careful driver always wins, a clumsy one nearly always).
Next submissions: the other parts as a line-up, then two or three builds, each recognisable in black at 100 px.
Pictures with the new yard and Pip: a throwaway merge of the three branches in `build/shots` (never commit or push it). Painted bands need separate skins or `generate_lods=false`, or the engine's distant versions smear them.

**With the judge now (a031a10):** seated Pip, race camera, start grid, four rival builds, the sheet of finds. No verdict yet.
Parts now come loose from repeated hits only (`WORK` 0.8 in `cart_body.gd`). All vehicle and track meshes are in `docs/scale.json`.

## For character-artist
Nothing to change: the seated pose, fists and cape look right in the cart. The rivals' own models are still needed; Ember's stands in for all four.

## Next
1. Spoon cart with the wrap sail was submitted to the visual judge at 4f45d2d (round 1): review the revised cart against that verdict. Then the rest of set 1.
2. Race course models are built (`track_*.glb`, build_track.py) and look good in `tests/dev/race_view.gd`; not judged yet. Signature view 7.
3. Tillers for the four rivals once character-artist gives grip points.
4. `chassis_twig` is 92k triangles, over budget; it is the oldest model.
5. Set 2 towards 40 finds. Tell mission-designer each new id.

## Traps
- A script error in a headless script leaves Godot running for ever: use `timeout`.
- Shapes are drawn at 1 unit = 1.5 cm (`kit.UNIT`), exported at true size.
- `tests/run_tests.gd` steers bang-bang to lane 0. One run is chaotic: when tuning, test several start positions, not one.
- Mission QA: dropped cargo can return on reload; mission-designer should save after `Mishaps._send_home`.

## Tools
`tools/assets/vehicles/build_junk.py`, `build_parts.py`, `build_track.py [id ...]`; `tests/dev/cart_lineup.gd` for looking at vehicles.
