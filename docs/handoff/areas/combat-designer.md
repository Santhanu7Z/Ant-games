# combat-designer

## Astra · forked staff (astra/combat-moveset from 7b7afd5)

- **Done** — See [the field card](../../COMBAT_DESIGN.md) for new links, sprint poke, plunge, brace and charge. Exploration sprints with L3. Its old RT-to-Shift translation conflicted with Heavy and was removed. Workshop and race triggers stay contextual.
- **Verification** — 262 focused combat checks passed, including the three live windups, a held-jump rebound, early guard stamina and the delay boundary. Scale passed for 286 models. Checked the fork poses in isolated Forward+ frames.
- **Next** — Playtest the 130 ms catch and 450 ms delayed third press in the yard with a controller. The ranked scavenging and cart ideas are proposals only.

## Claude · feel juice (`claude/feel-juice`, from 352b877)
- **Landing:** tap at 4.0 cm/s (`land`, -10 dB, pitch 1.12), thump at 7.5 (-1 dB, 0.72). Landings under 4.0 are now silent.
- **Out of stamina:** a refused swing or dodge gives a low `ui_back`, a small puff and a dull flash, at most every 0.45 s.
- **Perfect dodge:** opening ring and `pickup` at pitch 1.45. **Empowered window running out unused:** closing ring, quieter `pickup` at 1.15, `empower_expired` signal.
- **Creature flash:** no flash outlasts 0.25 s; `revive()` puts it out; `CreatureModel.flash()` writes the shader at once. They already faded normally; this covers a stalled fade and resets.
- **Tests:** full suite 558 checks, 0 failures; combat 222. Scale 0 problems. Sounds and rings have not been judged by ear or eye in play.

## Claude · traversal and camera feel (`claude/traversal-camera-feel`, from df1380d)
- **Step-up:** `Player.step_height` 0.22 cm. Needs headroom, walkable ground, a top within the limit; never onto a creature. The model glides up over about 0.12 s.
- **Jump:** while held, gravity eases to 55% when |vy| < 0.7. **Landing:** `landed(impact)` signal; dust above 4 cm/s, camera dip above 7.5 (more than a flat jump). No shake or hit-stop.
- **Lock-on:** with nothing in range, Tab / right-stick click swings the view behind Pip. While locked, `switch_lock(±1)` on a sideways right-stick flick, `[` `]` or the wheel. **Sideways stick no longer turns the view while locked**; mouse and vertical stick still do.
- **`can_move = false`** clears buffered jump, sprint, sneak, lock, recentring and a held charge.
- **Tests:** full suite 537 checks, 0 failures; combat 201. Scale 0 problems. Ledges tested against box blocks only, not on the real garden's pebbles and roots. Not played by hand.
- The pause menu's control list does not mention lock-on or switching (UI file, left alone).

## Claude · creature fight feel (`claude/creature-fight-feel`, from c274f90)
- **Stagger:** `Hazard.stagger(impulse, duration)` is public; a shorter call never cuts a longer one short. A charged hit gives 1.0 s; a poise break 1.4 s.
- **Openings:** a strike that does no harm (missed, or rolled through) adds 0.6 s to recovery.
- **Tell:** 0.42 s before impact for every species: a second, sharper hiss, a pale flash and a ground ring with dust (`telegraph` signal). Hiss pitch: spider 1.35, centipede 1.0, scorpion 0.72. Reacting about 0.24 s after it perfect-dodges, forward or back.
- **Aim:** eases off, then locks no later than the tell; turning eases back in for 0.45 s after a blow or stagger. (It already locked at 70% of the wind-up before this.)
- **Spacing:** living creatures push apart; a committed lunge keeps its line.
- **Safety and camera:** `clear()` and leaving the tree end slow motion at time scale 1.0; stale restore timers are ignored. Lock-on eases the view off the shoulder; the player's own look overrides it for 1 s.
- **Outside combat files:** `Audio.sfx` and `audio_director.gd` take an optional pitch.
- **Tests:** full suite 500 checks, 0 failures; combat 164. Scale 0 problems. The ring was rendered once. Not played by hand: hiss pitches, camera feel and difficulty (longer openings make fights easier).

## Claude · rolls and combat feel (`claude/combat-feel-rolls`, from 488bbb8)
- **Rolls** (`staff.gd` `ROLLS`): forward 0.50 s, safe 0.04-0.34; backward 0.46 s, safe 0.02-0.28. Holding away from the threat (or from Pip's facing) rolls back and keeps facing it; anything else, including no input, rolls forward. **A neutral dodge used to step back; it now rolls forward.**
- **Counter:** attack during a roll fires from 64% of it (cost 5, power 1.35, lunge).
- **Perfect dodge:** a strike landing inside the safe window on a creature that had Pip in reach refunds 16 stamina, gives 0.14 s of slow motion, a pale flash, and x1.6 on the next attack within 1.4 s.
- **Impact:** hit-stop 40 / 55 / 65 ms (light, finisher, heavy), clamped at 65; micro push-in; a charged blow shoves a living creature and breaks its wind-up.
- **Focus:** Tab or right-stick click locks on (9 cm). Unlocked, a hunter within 5 cm sets which way counts as "back".
- **Clips:** `roll_forward`, `roll_back` in `tools/assets/characters/clips.py`. **Not baked into the GLBs**; until then `ant_life.gd` `apply_tumble` poses the roll. Baked in a scratch copy of Pip: combat suite passes, joints within 6 mm of the floor. `ROLL_LIFT` was measured on Pip only.
- `_stagger` uses `hazard.gd`'s private `_push` and `_enter`; give it a public method when that file is next open.
- **Tests:** 460 checks, 0 failures; scale 180 models, 0 problems. Headless only: slow motion, shake, flash and lock-on have not been played by hand.

## State
- Astra, 26 December: a successful dodge now discards the previous swing's remaining forward impulse. Both light and heavy cancellations previously pulled Pip back into reach after the dodge. Seven regression checks cover movement, unlock level and rejected cancellation in `tests/suites/combat.gd`.
- Recovered Claude's round-two scorpion textures, shader changes and creature generator edits from autosave `05dbdb8`. Round two still needs visual review.
- Player, camera, staff combat, creature senses, AI and progression work; `tests/suites/combat.gd` covers them. Jump, staff reach and camera range follow `docs/SCALE.md`.
- Scorpion, wolf spider and centipede: sculpted, rigged, ten baked clips each, all with final 2048 maps.
- Checked only in a throwaway merge with `agent/character-artist`: a fight with the new Pip works from the follow camera. This branch still shows the old primitive Pip.
- Scorpion passed in round 3. Spider death and centipede still have failing frames; see the 28 December round.

## DONE
- Scorpion: unchanged (`scorpion.glb` md5 b913982c); death and face re-rendered, both passed.
- Spider death: legs solved against both side cameras so they show gaps; head propped, dark glossy dead eyes, wider contact shade.
- Centipede: antennae clear of the eyes, S-curve and leg wave, higher threat rear, parted forcipules, tapered cuffed legs with bristles, belly plates, pitted head, less gloss, belly-up death.
- Tests 0 failures, 0 script errors. Scale 0 problems, 0 unlisted (added Pip's `Hair`, unlisted before this work).

## IN PROGRESS
- Spider death: left and right views still fail.
- Centipede: face, walk and death still fail.
- Not merged: the judge rule needs every frame to pass.

## NEXT STEP
1. Spider death left and right: moving legs alone has not been enough from two opposite cameras. Change the body pose too: roll and prop the head toward a camera so both main eyes sit in one furred face, and give the near legs two or three separate arcs.
2. Centipede face: sink the small eye beads into sockets under a continuous brow ridge; break up the gloss on the forcipules. The right antenna has a dark cross-hatched patch, cause unknown (still there without feeler hairs).
3. Centipede walk: the near legs still read as identical smooth rods with bead joints at this distance; the taper, cuffs and bristles are too small to show. Exaggerate them.
4. Centipede death: spread the tail legs into a loose uneven curl and roll the head until a dull eye shows.

## Judge: 28 December, final (independent, stills only, no judge-chosen angles)
Order: colour / materials / form / depth / clean / character / identity / craft.

| Frame | Scores |
|---|---|
| spider death left | 8 8 7 8 7 7 8 8, fail |
| spider death right | 8 9 7 8 7 7 8 8, fail |
| spider death top front | 8 9 8 8 8 8 8 9, narrow |
| centipede threat | 8 8 8 8 8 8 8 8 |
| centipede face | 8 7 7 8 8 8 8 7, fail |
| centipede flank | 9 8 8 8 8 8 9 8 |
| centipede walk | 9 8 7 8 8 8 8 7, fail |
| centipede death | 8 7 7 8 7 7 8 7, fail |
| centipede with Pip | 8 8 8 8 8 8 9 8 |
| scorpion death | 8 8 8 8 8 8 8 8 |
| scorpion face | 8 9 8 8 8 9 8 9 |

Walk has swung between pass and fail across runs; expect one point of judge variance.
The spider rows are from the run before the last centipede edit; the spider did not change after it.
The centipede death is viewed from (5, 4, -3.5) looking at (0, 0.2, 1) at 1.55 s, the side that shows the belly.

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
