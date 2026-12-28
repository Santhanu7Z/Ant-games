# character-artist

## Juniper · yard review

**DONE** — The owner chose a full medium bob for Juniper, overriding the older hairless direction. A continuous curved surface now carries the rear locks, with separate tapered tips and combed side strands. Transparent resin domes sit inside the goggle rims. The free hand has a wider finger spread. Captured the five requested views and an extra rear close-up in the Godot 4.3 Forward+ yard at 1440×810, quality 2. The follow capture uses a closer 52° camera to clear the bunting. Gameplay cameras are unchanged.

| View | Light | Colour | Materials | Form | Depth | Density | Cleanliness | Appeal | Wow | Identity | Visible design | Craft |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Neutral | 7 | 7 | 7 | 6 | 8 | 8 | 7 | 7 | 6 | 8 | 8 | 7 |
| Happy | 7 | 7 | 7 | 6 | 8 | 8 | 7 | 8 | 7 | 8 | 8 | 7 |
| Sun | 7 | 7 | 7 | 7 | 7 | 8 | 7 | 7 | 6 | 8 | 8 | 7 |
| Walk | 7 | 7 | 7 | 7 | 7 | 8 | 7 | 7 | — | 8 | 8 | 7 |
| Follow | 7 | 7 | 7 | 7 | 7 | 8 | 7 | 7 | — | 8 | 8 | 7 |

**IN PROGRESS** — Blind review FAIL on all five stills. The reviewer confirmed length and full rear coverage. Lineup and motion recognition remain unverified. Juniper sash probe 0.00% for idle, walk, run, stop and turn. Scale passed 228 entries including the paired lenses. Character checks had 89 passes and the same seven Moss/Elder failures as 9e6d968.

**NEXT STEP** — Repeated issues for the lead after several rounds. Rebuild the free hand around a purposeful tool grip, fit the lower eyelids to the eye surface and give the mouth a recessed interior. Vary the width and overlap of rear locks. Review hard yard shadows, saturated backgrounds and the trail edge with the environment owner. Onyx remains pending Juniper approval.

## State
- **Crown tuft, 26 December (Astra)**. Pip alone has 50 swept, tapered setae with amber ends. One cached, single-surface mesh follows the head bone. The body, staff, bristle brows and animations stay unchanged. The additional geometry is 6,000 triangles per Pip. The runtime mesh is separate from the GLB, so inspect in Godot. All 66 character checks passed including the stem clearance check (0.0253 cm in bind pose). Forward+ studio render inspected. Judge to check motion and the 100 px silhouette before approval.
- **Pip**: sculpted, rigged, animated, in the engine; the lead's six notes are done. Failed round 1 narrowly; round 2 also failed, more narrowly. Round 3 is built (all seven points below) and is with the judge (e2e2efc), no verdict yet. 82,791 triangles with the staff: budgets (70,000 Pip, 60,000 others) are guides since 26 December, because the owner prefers visual quality over simple savings; spend only where it shows.
- **Drive entry, 26 December (Astra)**. The animation tree now samples the authored drive pose immediately when `play_action(&"drive")` is called. No clip edits or API changes. Vehicle seating still owns prop visibility, positioning and steering. Preserved the Ember and Juniper autosave.
- In Godot 4.3 all 58 character checks pass. Six new checks failed before the fix and now pass for Pip, Juniper and Ember at spawn and when interrupting a wave. The standalone branch still fails its inherited trail check and reports six scale issues outside character code. A Blender inspection of Pip's sampled first frame confirms seated hips and raised feet. Check the tiller and footrest in the merged Godot scene before visual approval.
- **Juniper** — Yard review in progress. See the latest blind scores above.
- **Ember**: first sculpt written (`leads/ember.py`, skin `copper`, coal glow through gaps between plates); reads well in the studio after two passes. Next: yard light, hands, mandibles.
- **Toolkit**: skeleton, clip set, exporter and runtime are in place and shared by every lead. Not yet built: Moss, Thistle, Onyx, Vale, Mint and the five rank-and-file roles. Until `worker_leafcutter` exists, missing roles fall back to the first built one.
- Judge verdicts: Pip rounds 1 (a68032b) and 2 (fb640c4) FAIL. **Round 3 (e2e2efc): FAIL on the jaws only.** Body, strike, limbs, gear, eyes and brows pass.

| Round 3 frame | colour | materials | form | clean | character | identity | craft | design |
|---|---|---|---|---|---|---|---|---|
| Neutral bust | 8 | 8 | 8 | 8 | 9 | 9 | 8 | 8 |
| Happy bust | 8 | 8 | 7 | 8 | 8 | 8 | 8 | 8 |
| Back three-quarter | 9 | 8 | 9 | 8 | 8 | 9 | 9 | 9 |
| Three-quarter in sun | 8 | 8 | 8 | 8 | 9 | 9 | 8 | 8 |
| Walk, front right | 8 | 8 | 7 | 8 | 8 | 8 | 8 | 8 |
| Follow camera | 9 | 8 | 8 | 8 | 8 | 9 | 8 | 9 |
| Strike, all six | 8 | 8 | 9 | 8 | 9 | 9 | 8 | 9 |
| Amber | 8 | 8 | 8 | 7 | - | 8 | 8 | 8 |

Required for round 4: short stout pincers low at the front corners of the mouth, thick at the base, forward and down, amber tips to the viewer, clear of the smile; two small tusks if they still compete. A clean face matters more than anatomy. Polish: shade the amber's bubble; rest one middle hand on the satchel. The hair tuft is new to the judge and is judged with round 4.
Round 4 frames, quality 2: neutral and happy busts, head-on, walk front right, follow camera.
**Approved for other leads**: shell, feet, plates, scarf, limbs, strike. Jaws wait for Pip.

## Next
1. State of each model (27 December). "Seen" means looked at in the studio; nothing below has a judge PASS until it says so.

   | Role id | Who | State |
   |---|---|---|
   | `pip` | Pip | Round 4: jaws, crest, cloth fixed; yard frames being rendered for the judge |
   | `juniper` | Juniper | Yard set reviewed. Below gate, see Juniper above. |
   | `ember` | Ember | Plated limbs, finer match head: seen. Mandibles still curl like a moustache; redo by Pip's jaw method |
   | `onyx` | Onyx | Mask, collar, bark, jaws fixed: seen, good. Needs yard frames, then judge |
   | `commander` | Pip's father (opening) | Seen, good |
   | `queen` | Leafcutter Queen (opening) | Seen; leaves and lace then toned down, look again |
   | `child` | Pip as a child (opening) | Seen, good |
   | `carver` | Juniper's father (opening) | Seen; apron then widened, look again |
   | `moss` | Moss | Astra's version; whiskers, slab moss and limbs still to rework |
   | `vale`, `mint`, `elder`, Burl, ranks | | Not built; Vale and Mint show a stand-in |

   He also needs a lighter version for distance and crowded race shots.
   Cloth: links are kept outside the *sculpted* shape (`calm` in `ant_life.gd`). Measuring from the swung parent makes scarves flare like wings. Check with `tests/dev/cloth_probe.gd` (now 0.01%).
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

## After first playable · Astra · Crest and scout
- Supersedes the old runtime tuft and missing Moss entries. Pip uses c657a9b’s GLB Hair on head. Moss has his own 2.1 cm sculpt, not a fallback. Recovered 993ffed before editing. The new material routes only the crest through amber transmission. Yarn uses crossed felt fibres and grazing pile light.
- 86 character checks passed under 4.3. Minimum hair vertex distance to each first antenna segment sampled at 16 times per clip was 0.0268 cm idle, 0.0255 walking, 0.0209 running, 0.0290 attacking and 0.0256 driving. Staff vertices stayed outside the expanded hair box in all four visible clips. The scout tests measure the loaded rig, head aspect, wool hood, cloak, shell and raised pack cap.
- Check 100 px silhouettes and the actual Forward+ yard before approval. All 184 meshes including Onyx have valid scale entries.
