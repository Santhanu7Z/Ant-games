# combat-designer

## State
- Astra, 26 December: a successful dodge now discards the previous swing's remaining forward impulse. Both light and heavy cancellations previously pulled Pip back into reach after the dodge. Seven regression checks cover movement, unlock level and rejected cancellation in `tests/suites/combat.gd`.
- Recovered Claude's round-two scorpion textures, shader changes and creature generator edits from autosave `05dbdb8`. Round two still needs visual review.
- Player, camera, staff combat, creature senses, AI and progression work; `tests/suites/combat.gd` covers them. Jump, staff reach and camera range follow `docs/SCALE.md`.
- Scorpion, wolf spider and centipede: sculpted, rigged, ten baked clips each. Spider and scorpion have final maps; the centipede has quick `BAKE=768` maps and still needs a final bake.
- Checked only in a throwaway merge with `agent/character-artist`: a fight with the new Pip works from the follow camera. This branch still shows the old primitive Pip.
- Judge round 1 (2026-12-26): FAIL, but close; see below. Spider and centipede not submitted yet.

## Next
1. Judge: scorpion, spider, then centipede, beside the new Pip.
2. Final bake of the centipede (`tools/assets/creatures/centipede.py` without `BAKE`), import, commit.

## Judge: scorpion round 1
Scores are colour / materials / form / clean / character / identity / craft; 8 is needed everywhere.

| Frame | Scores | |
|---|---|---|
| threat with Pip | 8 8 7 7 8 8 7 | fail |
| three-quarter | 8 8 7 8 8 8 7 | fail |
| face | 7 7 6 6 7 7 6 | fail |
| rear walk | 8 8 8 8 8 8 8 | pass |
| wind-up | 8 8 7 8 7 8 7 | fail |
| strike | 8 8 7 7 7 8 7 | fail |
| death | 8 8 7 7 7 8 7 | fail |

Required, in order:
1. Brow grown out of the head shield as a worn, pitted plate that casts a shadow; dark, wet, deep eyes with a small sharp reflection and moist rim; small side eyes.
2. Leg joints closed by collars and folded membrane, tapered ends, leg roots spread along the body.
3. The sting lands past the claws where Pip stands, body lunging, front legs bracing.
4. No smeared texture on the near arm, no pinched folds at the mouth or claw palm, claw chips in real relief.
5. Sting bulb a pitted, hairy teardrop with a seam and thin amber walls that glow in backlight.
6. Wind-up coils back, drops and opens the claws; threat shows the face; in death legs curl unevenly and eyes dull. Thin hairs must not break into dots at a distance.

Keep: tail plates and worn edges, wet dark claws, red to black colour, claw size, planted feet, threat silhouette.
Apply 1, 2 and 4 to the spider and centipede before submitting them.
Round 2: the same seven frames, threat from the front (turn 0, eye .3,.5,-5, aim 0,.9,0, lens 44) and `tools/check_scale.py` output.

## How it fits together
- `src/player.gd` moves Pip; `src/combat/staff.gd` decides swings, dodge, flinch; `follow_camera.gd` is the camera rig. `player.apply_xp(total)` sets level from `progression.gd`.
- `src/hazard.gd` is the AI; every number per creature is in `src/combat/species.gd`, including the home circle no creature may enter.
- `creature_model.gd` plays clips and applies shaders. `effects.gd`: swing ribbon, shell chips, dust.
- Models: `creature_lib.py` (sculpt, rig, clip baking), `chitin.py` (Cycles bake to albedo, normal, ORM), one script per creature. `BAKE=768` in the environment gives a quick bake; leave it out for the final 2048 maps (about 8 minutes on a busy machine).

## Tools
- `tests/stages/creature_stage.gd` stages one creature; with `set=place:Vector3(46,0,-18)` it stands in the real yard (then use `set=eye:`, `set=aim:`, `set=turn:`, `set=lens:`). Add `--yard-quality=1` for speed.
- `tests/stages/duel.gd` plays a scripted fight and saves frames from Pip's camera; its header has the command.
- `tests/run_one.gd -- --ant-game-test suite=combat` runs one suite.

## Watch out
- `Hazard.strike()` is the old contract; `src/world.gd` still calls it on F, and Pip's own F swing also lands. The hazard ignores the second within 0.25 s, but the updated mission branch already drops that call. Keep the old contract until the branches are integrated.
- Both `caught` (that creature felled Pip) and the player's `defeated` (any cause) fire on a defeat. Handle one of them, and call `reset_vitals()`; if nobody does within 2.5 s Pip resets himself.
- `land` in `staff.gd` matches the `attack` and `attack2` clips on `agent/character-artist`; change them together.
- Grass cover comes from `Layout.clearance()` in the yard, or from nodes in group `cover`.
