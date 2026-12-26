# combat-designer

## State
- Astra, 26 December: a successful dodge now discards the previous swing's remaining forward impulse. Both light and heavy cancellations previously pulled Pip back into reach after the dodge. Seven regression checks cover movement, unlock level and rejected cancellation in `tests/suites/combat.gd`.
- Recovered Claude's round-two scorpion textures, shader changes and creature generator edits from autosave `05dbdb8`. Round two still needs visual review.
- Player, camera, staff combat, creature senses, AI and progression work; `tests/suites/combat.gd` covers them. Jump, staff reach and camera range follow `docs/SCALE.md`.
- Scorpion, wolf spider and centipede: sculpted, rigged, ten baked clips each, all with final 2048 maps.
- Checked only in a throwaway merge with `agent/character-artist`: a fight with the new Pip works from the follow camera. This branch still shows the old primitive Pip.
- Judge round 2: five of eight frames pass; see below. Spider and centipede not submitted yet.

## Next
1. Not rendered yet: the reworked death poses of spider and centipede, and the clouded eye in `creature_part.gdshader` (shared, so the scorpion's death changes too: show that frame again).
2. Then send the judge the spider's death from both sides (round 3), the full centipede set (round 1) and the scorpion's death.

## Judge: scorpion PASS (round 3, b3653ea, scorpion.glb md5 b913982c)
Order: colour / materials / form / depth / clean / character / identity / craft.

| Frame | Scores |
|---|---|
| strike left | 8 9 8 8 8 9 8 9 |
| strike right | 8 9 9 8 8 9 8 9 |
| wind-up, death, flank | 8 throughout |
| front threat | 9 9 9 8 8 9 9 9 |
| face | 8 9 8 8 8 9 8 9 |
| walk from behind | 9 9 9 8 8 8 8 9 |

Keep the front threat view as it is. Optional polish: sting falls point down in death, a foot or two showing, a faint wet edge on dead eyes; a few deep folds in the flank membrane; face visible between the claws in the wind-up.
Lessons for every creature: bake rigid parts apart (done in `creature_lib.build`), grow brows out of the head, close joints, check poses for loose limbs.
Standard views: with Pip, quarter, face, rear, wind-up, strike from both sides, death, front threat.

## Judge: wolf spider round 1 (md5 fde2578e): FAIL, six of nine frames pass
| Frame | Scores |
|---|---|
| with Pip | 8 9 8 8 8 7 8 9, fail |
| quarter | 8 9 8 8 8 8 8 9 |
| face | 9 8 9 8 8 9 9 8, "the best creature face so far" |
| rear | 9 9 8 8 8 8 8 9 |
| wind-up | 8 9 8 8 8 8 8 9 |
| strike left, right | 8 throughout |
| death | 8 9 7 8 7 7 8 8, fail; other side 8 9 7 8 7 7 8 9 |
| front threat | 8 8 7 8 8 5 7 8, fail; from further back the same |

Required: in the threat, jaws apart and down with fangs in profile, eyes and brows clear, bare jaw dark; in death, legs in an uneven curl crossing over a visible belly, one fallen open, a dulled eye showing. Polish: finer tufted fur with worn patches; a broken red to pale border on the abdomen. All done for round 2.
Keep: the face, green eyes, banded legs, rim light on the fur, feet, the airborne pounce.

## Judge: wolf spider round 2 (93bd4fb, md5 c0000d13): FAIL on the death pose only
| Frame | Scores |
|---|---|
| with Pip | 8 9 8 8 8 9 8 9 |
| quarter | 8 9 8 8 8 8 8 9 |
| face | 9 9 9 8 8 9 9 9 |
| rear | 9 9 8 8 8 8 8 9 |
| wind-up | 8 9 8 8 8 9 8 9 |
| strike, both sides | 8 throughout |
| front threat | 9 9 8 8 8 9 9 9 |
| threat, further back | 9 9 8 8 8 8 9 9 |
| death left | 8 7 7 8 6 7 8 7, fail |
| death right | 7 7 6 7 6 6 8 7, fail |

Required: dead eyes stay dark and wet under a thin film, small eyes black; the body and two knees press into the soil. Polish: front legs aside so face and belly show; fang tips inward or the belly edge darker, so the far threat does not grin.
Measured cause: the pose was tilted, abdomen 0.46 under the ground and the front legs 0.5 above it. Corrected.
Keep: the threat, the fur, the deep red jaws, the open rear leg.

## How it fits together
- `src/player.gd` moves Pip; `src/combat/staff.gd` decides swings, dodge, flinch; `follow_camera.gd` is the camera rig. `player.apply_xp(total)` sets level from `progression.gd`.
- `src/hazard.gd` is the AI; every number per creature is in `src/combat/species.gd`, including the home circle no creature may enter.
- `creature_model.gd` plays clips and applies shaders. `effects.gd`: swing ribbon, shell chips, dust.
- Models: `creature_lib.py` (sculpt, rig, clip baking), `chitin.py` (Cycles bake to albedo, normal, ORM), one script per creature. `BAKE=768` in the environment gives a quick bake; leave it out for the final 2048 maps (about 8 minutes on a busy machine).

## Tools
- A creature script with `--nobake` rewrites only the `.glb`: use it when just the clips change. If any shape changes, bake again or the textures no longer fit.
- `tests/stages/creature_stage.gd` stages one creature; with `set=place:Vector3(46,0,-18)` it stands in the real yard (then use `set=eye:`, `set=aim:`, `set=turn:`, `set=lens:`). Add `--yard-quality=1` for speed.
- `tests/stages/duel.gd` plays a scripted fight and saves frames from Pip's camera; its header has the command.
- `tests/run_one.gd -- --ant-game-test suite=combat` runs one suite.

## Watch out
- `Hazard.strike()` is the old contract; `src/world.gd` still calls it on F, and Pip's own F swing also lands. The hazard ignores the second within 0.25 s, but the updated mission branch already drops that call. Keep the old contract until the branches are integrated.
- Both `caught` (that creature felled Pip) and the player's `defeated` (any cause) fire on a defeat. Handle one of them, and call `reset_vitals()`; if nobody does within 2.5 s Pip resets himself.
- `land` in `staff.gd` matches the `attack` and `attack2` clips on `agent/character-artist`; change them together.
- Grass cover comes from `Layout.clearance()` in the yard, or from nodes in group `cover`.
