# combat-designer

## State
- Astra, 26 December: a successful dodge now discards the previous swing's remaining forward impulse. Both light and heavy cancellations previously pulled Pip back into reach after the dodge. Seven regression checks cover movement, unlock level and rejected cancellation in `tests/suites/combat.gd`.
- Recovered Claude's round-two scorpion textures, shader changes and creature generator edits from autosave `05dbdb8`. Round two still needs visual review.
- Player, camera, staff combat, creature senses, AI and progression work; `tests/suites/combat.gd` covers them. Jump, staff reach and camera range follow `docs/SCALE.md`.
- Scorpion, wolf spider and centipede: sculpted, rigged, ten baked clips each, all with final 2048 maps.
- Checked only in a throwaway merge with `agent/character-artist`: a fight with the new Pip works from the follow camera. This branch still shows the old primitive Pip.
- Judge round 2: five of eight frames pass; see below. Spider and centipede not submitted yet.

## Next
1. Scorpion round 3 was submitted to the judge (all four round 2 items answered). Act on the verdict.
2. Submit the spider, then the centipede; neither has been judged. Shots: threat with Pip, quarter, face, rear, wind-up, strike, death.

## Judge: scorpion round 2 (2026-12-26): FAIL, one step short
Order: colour / materials / form / depth / clean / character / identity / craft; 8 is needed everywhere.

| Frame | Scores | |
|---|---|---|
| with Pip | 8 8 8 8 8 8 8 8 | pass |
| quarter | 8 9 8 8 8 9 8 9 | pass |
| face | 8 8 8 8 8 8 8 8 | pass, just |
| rear | 8 9 9 8 8 8 8 9 | pass |
| wind-up | 8 8 7 7 6 7 8 8 | fail |
| strike | 8 8 8 8 6 9 8 8 | fail |
| death | 7 8 5 7 5 5 8 7 | fail |
| front threat | 8 8 8 8 8 9 8 8 | pass |

Required, in order:
1. No black patches baked where parts touch at rest. Check spider and centipede for it too.
2. Death: legs curl under with every joint connected, eyes seated and dull, one side lower.
3. Wind-up: clear ground between the near claw and the face, tail coil visible above the back.
4. Belly membrane without zebra stripes; rear edge of the brow sunk into the shield.

Keep: tail armour, red claw palms with raised domes, pleated membranes, black sting curve, wet highlights, strike direction, raised-claw threat.
Round 3 frames: strike and death from both sides, wind-up, flank close-up. Resend others only if they change.
Round 1 (all fixed except as above): brow and eyes, leg joints, strike reach, texture folds, sting bulb, poses.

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
