# character-artist

## State
- **Crown tuft, 26 December (Astra)**. Pip alone has 50 swept, tapered setae with amber ends. One cached, single-surface mesh follows the head bone. The body, staff, bristle brows and animations stay unchanged. The additional geometry is 6,000 triangles per Pip. The runtime mesh is separate from the GLB, so inspect in Godot. All 66 character checks passed including the stem clearance check (0.0253 cm in bind pose). Forward+ studio render inspected. Judge to check motion and the 100 px silhouette before approval.
- **Pip**: sculpted, rigged, animated, in the engine; the lead's six notes are done. Failed round 1 narrowly; round 2 also failed, more narrowly. Round 3 is built (all seven points below) and is with the judge (e2e2efc), no verdict yet. 82,791 triangles with the staff: budgets (70,000 Pip, 60,000 others) are guides since 26 December, because the owner prefers visual quality over simple savings; spend only where it shows.
- **Drive entry, 26 December (Astra)**. The animation tree now samples the authored drive pose immediately when `play_action(&"drive")` is called. No clip edits or API changes. Vehicle seating still owns prop visibility, positioning and steering. Preserved the Ember and Juniper autosave.
- In Godot 4.3 all 58 character checks pass. Six new checks failed before the fix and now pass for Pip, Juniper and Ember at spawn and when interrupting a wave. The standalone branch still fails its inherited trail check and reports six scale issues outside character code. A Blender inspection of Pip's sampled first frame confirms seated hips and raised feet. Check the tiller and footrest in the merged Godot scene before visual approval.
- **Juniper**: sculpted, dressed and in the engine (`leads/juniper.py`, skin `chestnut`); looks good in the studio; next is the yard light, then the judge.
- **Ember**: first sculpt written (`leads/ember.py`, skin `copper`, coal glow through gaps between plates); reads well in the studio after two passes. Next: yard light, hands, mandibles.
- **Toolkit**: skeleton, clip set, exporter and runtime are in place and shared by every lead. Not yet built: Moss, Thistle, Onyx, Vale, Mint and the five rank-and-file roles. Until `worker_leafcutter` exists, missing roles fall back to the first built one.
- Judge verdicts: Pip round 1 (a68032b) FAIL, mostly 7s. **Pip round 2 (fb640c4): FAIL, one clear step short** (needs 8 everywhere, 9 for design).

| Round 2 frame | colour | materials | form | clean | character | identity | craft | design |
|---|---|---|---|---|---|---|---|---|
| Bust, determined | 8 | 8 | 8 | 8 | 9 | 8 | 8 | 8 |
| Bust, happy | 8 | 7 | 7 | 7 | 8 | 8 | 8 | 8 |
| Follow camera, idle | 9 | 8 | 8 | 8 | 8 | 9 | 8 | 8 |
| Three-quarter | 8 | 7 | 7 | 8 | 8 | 9 | 8 | 8 |
| Run, behind | 8 | 8 | 8 | 8 | 8 | 9 | 8 | 8 |
| Strike t=.10 | 8 | 8 | 7 | 7 | 6 | 8 | 8 | 7 |
| Back of head | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |
| Feet | 8 | 9 | 9 | 8 | 8 | 8 | 9 | 8 |
| Amber | 8 | 7 | 8 | 7 | - | 8 | 7 | 7 |
| Judge: neutral bust | 7 | 8 | 7 | 7 | 7 | 8 | 8 | 7 |
| Judge: walk, front right | 8 | 7 | 7 | 7 | 7 | 8 | 8 | 7 |
| Judge: strike from left | 8 | 8 | 6 | 6 | 5 | 8 | 8 | 6 |
| Judge: strike from right | 8 | 8 | 7 | 7 | 6 | 8 | 8 | 7 |

Required for round 3, in order: (1) mandibles read as a second pair of lips: dark horn near shell value, amber tips only, hinged at the cheek, off the chin, pointing forward and in; (2) strike: wind up with the staff back over the right shoulder, hit with the amber end low and forward at arm's length, both hands on the shaft, staff clear of the face and a line pointing at the target in silhouette; (3) limbs are plain tubes: swollen femur, narrow joints with collars, tapering shin, a few spines, and belly parted from thighs by plate edges and lighter wear; (4) front of the head still a ball: crest down to the brow, flat temples, cheek plates that break the outline; (5) stair-step edge of white against lower lid, brows are glossy slugs: bristles or a raised plate edge; (6) pauldron a third larger with a lighter worn rim, needle breaking the outline; (7) amber: dark core, one clear inclusion, one sharp highlight, lighter thin edges. Also carry the staff outside the face line when walking. Do not darken the sunlit side further.
Keep: scarf, brow and half-smile, clawed feet, occipital plates, leaf cape, bindings, follow-camera silhouette, shell surface.
Round 3 frames: neutral and happy busts at quality 2, three-quarter in sun, walk (`cam=1.6,1.1,-1.9 look=0,.85,0 speed=1`), strike wind-up, hit and recovery from both sides, amber close-up, silhouettes including the hit.
**Approved for other leads now**: shell, feet, plates and scarf methods. **On hold until Pip passes**: mandibles, limbs, strike.

## Next
1. Pip round 3, following the list above. He also needs a lighter version for distance and crowded race shots.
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
- `t` in `tests/character_sheet.gd` now means seconds from the start of the action to the saved frame. Before round 3 it was about 0.1 s (studio) or 0.3 s (yard) too early, so older notes name wrong strike times. Wind-up .14, overhead .20, hit .27.
- Two-handed poses: `Clips.shaft()` plus the solver keys `both`, `both_at`, `both_f` keep the left hand on the staff.
- In `drive` the upper fists hold the bar (`seat_points().grip`) and the middle fists an upright peg (`rest`). Carts read both; do not move them without telling the vehicle engineer.
- Eyes get lid and gaze positions each frame (`lids`, `socket` in `ant_eye.gdshader`) for the soft shadow at the lid edge.
- Hair: who gets it and why is in `docs/CHARACTERS.md`; it must look like insect setae. Pip's bristle brows are built, the others not yet.
- Amber (`RESIN`) turns pink if it mirrors the blue sky: keep its specular low and let the emission carry the gold.
- Any geometry on a head that reaches past the sculpt bounds is cut open: raise `head_pad`.
- `src/race.gd` line 115 still scales its ant models; the race owner must drop that, heights are already true.
- The one failing test, "trails and race track are flat and clear", comes with the environment branch files, not from characters.
- Heights are built in through `scale` in each lead's spec (table in `docs/SCALE.md`); never scale an AntModel node. Add each new model to `docs/scale.json`.
- No button on Pip; it looked too close to an It Takes Two lead. Keep ornaments off the leaf cape.
- Cloth springs run after animation; a chain's `stiff` below 2 lets tails sag through the abdomen.
- Texture `.import` files need mipmaps on (`mipmaps/generate=true`, `compress/mode=2`) or the shell sparkles.
- An AnimationTree node can feed only one input, so the action list exists twice (arms, legs).

## 26 December · Astra · Yard review
- Reviewed Q2 Forward+ front and rear. The amber tips are clear in front, but the dark side of the tuft overlaps the Commons sign from behind. In the portrait the lantern sits on the tuft and an antenna crosses the staff. Try a cleaner angle before altering the rig.
- Judge FAIL for the yard frame, including foliage speckles. Character appeal 8/10, composition 6/10, cleanliness 4/10. Character design still needs the 100 px lineup and movement check. Reproduce with the environment branch tests/yard_views.gd world=1 views=pip,rear.
