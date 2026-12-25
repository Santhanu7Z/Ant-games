# environment-artist

## State
- In and working: golden-hour light, painted sky, haze, textured terrain with relief, planting, leafcutter settlement, pond with real reflections, ice cream, soda can, flowerpot, house, fence, trees, rival colonies, carved signs. Every part is a file in `src/environment/`, loaded by `src/yard.gd` from its `PARTS` list.
- Tests pass, including `tests/suites/environment.gd` (load, solid floor, clear trails and mission spots).
- Judge verdicts: none back yet. Lighting and S1 were submitted at 6027551, before the true-size backdrop.
- Everything follows docs/SCALE.md: 1 unit is 1 cm. The house, fence and trees stand 450 to 1500 units away with their own haze (`shaders/backdrop.gdshader`). Play ends at brick edging, the patio and the garage step 112 units out.
- Cost at quality 2, home view, shadow passes included: about 1850 draw calls and 4.2M triangles. Too heavy; reduce it.

## Next
1. Lighting and S1 "First step": submit, fix what the judge names.
2. S2 nest mouth, S3 workshop, S4 dandelion hill. Then S5 pond, S6 ice cream, S7 race, and one unposed follow-camera frame per area.
3. Landmark places from `docs/VEHICLES.md`, three nearest the first mission first. Agree positions with mission-designer (who places collectables); vehicle-engineer models the parts themselves. True human scale, no brands.
4. Cut draw calls and triangles: moss tufts, small stones, shadow casters.

## Tools
- `tests/yard_views.gd` renders several cameras in one load: `xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --path . --script tests/yard_views.gd -- --ant-game-test views=home,nest size=1280x720` writes `build/v_<view>.png` and prints draw calls and triangles.
- Models: `/opt/anttools/venv/bin/python tools/assets/environment/<foliage|rocks|settlement|landmarks|colonies>.py`, then re-import. Textures: `textures.py` in the same folder.
- `--yard-quality=0|1|2` forces a quality level.
- All positions are in `src/environment/layout.gd`: trails, clearings, solids, hills, open views (`VISTAS`) and hand-placed plants.

## Watch out
- MSAA leaves an empty depth buffer in shaders on the software renderer. It broke pond reflections and made depth of field blur everything. `atmosphere.gd` turns MSAA off and uses supersampling with FXAA.
- AgX does not exist in 4.3. Nested ternaries in shaders fail to parse.
- Trails, clearings and the track must stay at height 0; the test checks this. World coordinates in `docs/ARCHITECTURE.md` must not move.
- Material names in the `.glb` files select shaders in `src/environment/kit.gd`.
- The test log repeats `Parameter "m" is null` from the headless renderer; it is harmless.
