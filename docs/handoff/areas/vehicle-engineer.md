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

## Judge, spoon cart round 1 (4f45d2d): FAIL, close
colour/materials/form/layout/clean/identity/craft. Front 8/7/8/6/7/9/8, rear 8/7/8/7/7/9/8, macro 8/7/8/8/7/9/8, bowl 8/7/8/7/7/9/8, on the track 8/7/8/9/7/9/8.
Required: (1) buttons: dirt only in holes, rim groove and tread, clean glossy faces, pale chipped edges; (2) woven speckle on buttons and bowl: test with the sun's shadow off, then tell environment-artist or fix our maps; (3) sail: more visible film, haze in folds, hem, belly; sun emblem brushed, uneven, see-through, cracked at creases; (4) the disc row on the bowl must be an obvious repair or go, rope through bored holes with lips, remove straight fibres on the underside, thicker flyaways; (5) mast plainly a turned cocktail stick with tapered point and painted band or frill; (6) shoot on the track or clear ground, no yard bunting across the cart.
Keep: rope (9, the standard for all lashings), pencil stub and band drive, snapped handle, chipped rims, cut wood ends, silhouette.
Round 2 frames: front and rear three-quarter, wheel macro, bowl, sail close-up against the sky, Pip seated with the tiller. Then the other parts as a line-up, then two or three builds.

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
