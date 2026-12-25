# character-artist

## State
- **Pip**: sculpted, rigged, animated, in the engine; being refined for his first judge submission (bust, then full body in the yard).
- **Toolkit**: skeleton, clip set, exporter and runtime are in place and shared by every lead. Not yet built: the other seven leads and the five rank-and-file roles. Until `worker_leafcutter` exists, missing roles fall back to the first built one.
- Judge verdicts: none yet.

## Next
1. Pip through the judge (needs 9 for design).
2. Juniper (narrator, on screen in the opening), then Ember, then Moss, Thistle, Onyx, Vale, Mint from `docs/CHARACTERS.md` and the materials table in `docs/STYLE_GUIDE.md`.
3. Rank and file (`Body` with `rank=True`, under about 5k triangles).

## How a character is made (`tools/assets/characters/`)
`/opt/anttools/venv/bin/python tools/assets/characters/build.py pip`, then the Godot import. It writes `<role>.glb` and `cast.json` (stride lengths, eyelid angles, cloth springs, carried light) which `AntModel` reads.
- `sculpt.py` distance-field modelling to smooth decimated meshes, plus sweeps, sheets, blobs. `craft.py` knitting, rope, wraps, leaf panels, husks, stitches, buttons. `textures.py` tileable detail maps (one "skin" per base material).
- `body.py` shared skeleton, face rig, hands and limbs. `leads/<role>.py` one class per lead: override `torso_sdf`, `head_sdf`, `paint`, then dress. Register it in `cast.py`; add its skin to `SKINS` in `src/characters/ant_library.gd`.
- `clips.py` all animation, coloured by the lead's `style` dict (stance overrides in `stand`). `pose.py` IK solver. `glb.py` exporter. Everything is authored in Godot space, facing -Z.
- Runtime: `ant_blender.gd` (AnimationTree), `ant_life.gd` (gaze, blink, expressions, cloth springs), `ant.gdshader` (all costume materials by kind), `ant_eye.gdshader`, `ant_mouth.gdshader`.

## Looking at the result
`xvfb-run -a godot --fixed-fps 30 --audio-driver Dummy --path . --script tests/character_sheet.gd -- --ant-game-test out=build/x.png size=700x800 cols=3 "view=q" "view=bq action=wave t=.8" "view=face mood=angry"`; add `yard=1 --yard-quality=0` for the real garden (slow in software rendering: allow several minutes).

## Watch out
- No button on Pip; it looked too close to an It Takes Two lead. Keep ornaments off the leaf cape.
- Cloth springs run after animation; a chain's `stiff` below 2 lets tails sag through the abdomen.
- Texture `.import` files need mipmaps on (`mipmaps/generate=true`, `compress/mode=2`) or the shell sparkles.
- An AnimationTree node can feed only one input, so the action list exists twice (arms, legs).
