# vehicle-engineer

## State
Vehicles are built from junk: catalogue, assembly rules, statistics, simulation, rival builds, wind, sail, damage and shedding all work, at true centimetre sizes. All tests pass.
- Astra: debris moved into RaceSim (`src/vehicles/debris.gd`), lapped traffic and finish contacts, steering damping, cap rolling resistance, `Assembly.random` respects owned lashings, `tests/suites/racing.gd`. Keep these.
- Claude since then: first-cart mast is now `cocktail_stick` (thin, tall); the pencil stands point up and is the heavy mast or the lance. `axle_tail` on every base but the spoon is a rear fork for one `bottle_cap`; the cap can also be a seat tub. `tube_cap` replaced the old "Cap". Pip starts from the middle row.
- Balance: Onyx blocks in spells, not for ever. Rivals lower the sail at their pace (before, Mint ignored it). First bumps off the line do no damage; wheels hold 2.2 times better than knotted parts. A careful driver wins by several seconds, a weaving one just wins, throttle alone comes last.
- The band drive now runs backwards from the stub, clear of the seated driver. `CartVisual.add_controls()` adds a tiller and footrest at character-artist's hand and foot points (tiller bar x +-0.15, y 0.28, z -0.33 from the seat; soles y 0.13, z -0.54).
- The matchstick base uses 4.5 cm matches.

## Next
1. Judge (visual-judge) for the spoon cart with the wrap sail. Then the rest of set 1.
2. Race course models are built (`track_*.glb`, build_track.py) but not yet looked at or judged. Signature view 7.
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
