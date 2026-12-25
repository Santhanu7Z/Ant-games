# mission-designer

## State
The first mission plays start to finish: ten conversations with lasting choices, journal, workshop, race screen and hand-made interface. All tests pass. Dialogue follows the version 4 voices and writing rules, which are also in `docs/LORE.md`. `src/world.gd` is split into scripts in `src/mission/` and `src/ui/`.

The old three-slot workshop screen (`src/ui/workshop_panel.gd`) still works but is about to be replaced: vehicles are now assembled freely from finds (`docs/VEHICLES.md`). Do not polish it.

## Next
1. Interface verdict from the judge: exploration HUD, dialogue, choices, race readout, result, journal, pause. Sent once, no answer yet.
2. Merge the assembly API from `agent/vehicle-engineer` (`src/vehicles/assembly.gd`, `src/vehicles/catalogue/`).
3. New bench: drag finds onto mounts on the 3D cart, slide, turn, read problems in plain words, test push. Keyboard and mouse now, controller later. Must stay clear with 40 or more finds, grouped by what they can do.
4. Inventory per find instead of per slot; old saves must still load (`Quest`, `Campaign.migrate`).
5. About 15 set 1 finds placed around the yard, several optional, each place with its own.
6. Dialogue, notes and guide text about parts; Juniper comments on odd builds; the journal records discovered combinations (`Assembly.reactions`).

## Tools
- `tests/shots_ui.gd` renders the interface into `build/ui/`. Name frames after `--ant-game-test` to render only those; add `hd` for 1920x1080 (needs an Xvfb screen of that size).
- `tools/assets/ui/build.mjs [piece ...]` draws the interface artwork from `art.html` with Chrome, then `to_webp.py` converts it. Needs `NODE_PATH=$(npm root -g)` with Playwright. Building everything takes over two minutes; name the pieces.
- `tests/suites/mission.gd` checks every conversation label, plays 60 random missions and tests saves.

## Watch out
- Dialogue may not assume facts the opening does not tell. `docs/LORE.md` lists them.
- A wrapped `Label` must get its width before its text, or it grows off the panel.
- `Skin` is a Godot class name; the style helper is `Look`.
- The judge should score the interface, not the placeholder scenery behind it.
- Being caught only sends Pip home while `Player` has full health; with the combat branch `defeated` does it.
