# combat-designer

## State
- Player, camera, staff combat, creature senses, AI and progression are written; `tests/suites/combat.gd` covers them.
- Scorpion and wolf spider: sculpted, rigged, ten baked clips each. The spider's coat is shell fur drawn by a shader.
- Centipede: not sculpted yet. Until then its model is missing and tests print script errors for it.
- No judge verdict yet.

## Next
1. Sculpt `tools/assets/creatures/centipede.py` (segments `seg0..`; `src/combat/trail_body.gd` bends them along the path walked).
2. Judge: scorpion and spider in the yard, then the centipede.

## How it fits together
- `src/player.gd` moves Pip; `src/combat/staff.gd` decides swings, dodge, flinch; `follow_camera.gd` is the camera rig. `player.apply_xp(total)` sets level from `progression.gd`.
- `src/hazard.gd` is the AI; every number per creature is in `src/combat/species.gd`, including the home circle no creature may enter.
- `creature_model.gd` plays clips and applies shaders. `effects.gd`: swing ribbon, shell chips, dust.
- Models: `creature_lib.py` (sculpt, rig, clip baking), `chitin.py` (Cycles bake to albedo, normal, ORM), one script per creature. `BAKE=768` in the environment gives a quick bake; leave it out for the final 2048 maps (about 8 minutes on a busy machine).

## Tools
- `tests/stages/creature_stage.gd` stages one creature; with `set=place:Vector3(46,0,-18)` it stands in the real yard (then use `set=eye:`, `set=aim:`, `set=turn:`, `set=lens:`). Add `--yard-quality=1` for speed.
- `tests/run_one.gd -- --ant-game-test suite=combat` runs one suite.

## Watch out
- `Hazard.strike()` is the old contract; `src/world.gd` still calls it on F, and Pip's own F swing also lands. The hazard ignores the second within 0.25 s, but the mission script should drop its call.
- Both `caught` (that creature felled Pip) and the player's `defeated` (any cause) fire on a defeat. Handle one of them, and call `reset_vitals()`; if nobody does within 2.5 s Pip resets himself.
- Contact timing in `staff.gd` (`land`) must match Pip's attack animation once the character artist's model is merged.
