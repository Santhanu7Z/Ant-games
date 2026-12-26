# character-artist

## State
- **Drive entry, 26 December (Astra)**. The animation tree now samples the authored drive pose immediately when `play_action(&"drive")` is called. No clip edits or API changes. Vehicle seating still owns prop visibility, positioning and steering. Preserved the Ember and Juniper autosave.
- In Godot 4.3 all 58 character checks pass. Six new checks failed before the fix and now pass for Pip, Juniper and Ember at spawn and when interrupting a wave. The standalone branch still fails its inherited trail check and reports six scale issues outside character code. A Blender inspection of Pip's sampled first frame confirms seated hips and raised feet. Check the tiller and footrest in the merged Godot scene before visual approval.
- **Pip**: sculpted, rigged, animated, in the engine; the lead's six notes are done. Failed round 1 narrowly; all six fixes below are built and round 2 is with the judge (no verdict yet). 69,334 triangles: 61,194 on him, 8,140 in the staff, so the pair is still over the 60,000 budget.
- **Juniper**: sculpted, dressed and in the engine (`leads/juniper.py`, skin `chestnut`); looks good in the studio; next is the yard light, then the judge.
- **Ember**: first sculpt written (`leads/ember.py`, skin `copper`, coal glow through gaps between plates); reads well in the studio after two passes. Next: yard light, hands, mandibles.
- **Toolkit**: skeleton, clip set, exporter and runtime are in place and shared by every lead. Not yet built: Moss, Thistle, Onyx, Vale, Mint and the five rank-and-file roles. Until `worker_leafcutter` exists, missing roles fall back to the first built one.
- Judge verdicts: **Pip round 1, commit a68032b: FAIL, but close** (needs 8 everywhere, 9 for design).

| Frame | colour | materials | form | clean | character | identity | craft | design |
|---|---|---|---|---|---|---|---|---|
| Bust, determined | 8 | 7 | 7 | 7 | 8 | 8 | 7 | 7 |
| Bust, happy | 8 | 7 | 7 | 6 | 7 | 8 | 7 | 7 |
| Idle, follow camera | 8 | 7 | 7 | 8 | 8 | 8 | 7 | 7 |
| Idle, three-quarter | 8 | 7 | 7 | 7 | 8 | 8 | 7 | 7 |
| Run, behind | 8 | 7 | 7 | 7 | 7 | 8 | 7 | 7 |
| Attack t=.27 | 8 | 7 | 7 | 7 | 6 | 8 | 7 | 7 |
| Judge's sunlit shot | 6 | 6 | 7 | 7 | 8 | 8 | 6 | 7 |

Required, in order: (1) shell reads as vinyl and turns tan in low sun: darker neutral albedo, tight satin highlight, visible thumb facets, scrapes, plate seams, scratches, dust in creases; (2) head is a plain ball from behind: tapered back, occipital ridge or plate, cheek plates, small mandibles, tapered thorax, pauldron and needle that read; (3) sculpted clawed feet that press into the ground, check foot height; (4) face: jagged inner eye corner, pale dashed seams at brow and mouth, flat eye whites; (5) quicker, clearer strike with wind-up, and staff never across his face; (6) amber deep honey with a dark core, an inclusion and a sharp highlight; also 60,000 triangles.
Keep: brow and half-smile, low stance, scarf tails, bindings, backlit cape veins, silhouette from behind.
Round 2 frames: the same six with the new strike, plus back of head, low sun from the front, foot close-up, 100 px black silhouette; yard quality 2 for at least the bust. Other leads wait for the shell and head method, except their black silhouettes.

## Next
1. Pip round 2: record the judge's verdict here, then fix what it names. The strike is posed at t=.10 and reads best from his right (`cam=2.5,.85,-1.7`); from his left the staff head covers his face.
2. Driving pose is agreed with the vehicle engineer: do not change the `drive` clip. `AntModel.seat_points()` gives grip, sole and abdomen reach per character (from `cast.json`), `set_steer(-1..1)` leans.
3. Finish Juniper (narrator, on screen in the opening), then Ember, then Moss, Thistle, Onyx, Vale, Mint from `docs/CHARACTERS.md` and the materials table in `docs/STYLE_GUIDE.md`.
4. Rank and file (`Body` with `rank=True`, under about 5k triangles).

## How a character is made (`tools/assets/characters/`)
`/opt/anttools/venv/bin/python tools/assets/characters/build.py pip`, then the Godot import. It writes `<role>.glb` and `cast.json` (stride lengths, eyelid angles, cloth springs, carried light) which `AntModel` reads.
- `sculpt.py` distance-field modelling to smooth decimated meshes, plus sweeps, sheets, blobs. `craft.py` knitting, rope, wraps, leaf panels, husks, stitches, buttons. `textures.py` tileable detail maps (one "skin" per base material).
- `body.py` shared skeleton, face rig, hands and limbs. `leads/<role>.py` one class per lead: override `torso_sdf`, `head_sdf`, `paint`, then dress. Register it in `cast.py`; add its skin to `SKINS` in `src/characters/ant_library.gd`.
- `clips.py` all animation, coloured by the lead's `style` dict (stance overrides in `stand`). `pose.py` IK solver. `glb.py` exporter. Everything is authored in Godot space, facing -Z.
- Runtime: `ant_blender.gd` (AnimationTree), `ant_life.gd` (gaze, blink, expressions, cloth springs), `ant.gdshader` (all costume materials by kind), `ant_eye.gdshader`, `ant_mouth.gdshader`.

## Looking at the result
`xvfb-run -a godot --fixed-fps 30 --audio-driver Dummy --path . --script tests/character_sheet.gd -- --ant-game-test out=build/x.png size=700x800 cols=3 "view=q" "view=bq action=wave t=.8" "view=face mood=angry"`; add `yard=1 --yard-quality=0` for the real garden (slow in software rendering: allow several minutes).

## Watch out
- Amber (`RESIN`) turns pink if it mirrors the blue sky: keep its specular low and let the emission carry the gold.
- Any geometry on a head that reaches past the sculpt bounds is cut open: raise `head_pad`.
- `src/race.gd` line 115 still scales its ant models; the race owner must drop that, heights are already true.
- The one failing test, "trails and race track are flat and clear", comes with the environment branch files, not from characters.
- Heights are built in through `scale` in each lead's spec (table in `docs/SCALE.md`); never scale an AntModel node. Add each new model to `docs/scale.json`.
- No button on Pip; it looked too close to an It Takes Two lead. Keep ornaments off the leaf cape.
- Cloth springs run after animation; a chain's `stiff` below 2 lets tails sag through the abdomen.
- Texture `.import` files need mipmaps on (`mipmaps/generate=true`, `compress/mode=2`) or the shell sparkles.
- An AnimationTree node can feed only one input, so the action list exists twice (arms, legs).
