# Live mission direction · astra/gta-cutscenes

**Occlusion follow-up** — The seven-workers appeal now turns Pip to Ember and uses his free-hand pose. Result conversations keep the trolley offstage until close. Elsewhere the director tests visible trolley mesh bounds in local space and the moving grip-to-amber shaft against the face sightlines. Held dialogue checks every 0.15 seconds and eases to a clear angle with a cooldown. A crowded group can use the free-hand pose until teardown. No new lights or models.

For the two victory frames add `victory` after the capture command's argument separator. Forward+ Q2 at 1440×810 showed both speakers clear of the cart and Pip's staff. Background rivals still overlap at the edge of the group. Godot 4.3 director and mission suites passed 158 checks, including 60 random playthroughs, with no script errors. Headless dummy-renderer null mesh diagnostics remain. Scale passed 307 models, zero unlisted. Full-suite numbers below predate this follow-up.

**DONE** — Live yard conversations and the four Act I sequences below. The opening film, dialogue effects, cart layouts, saved campaign and asset catalogue are unchanged.

**IN PROGRESS** — Physical laptop profiling remains unverified. Cloud captures use software Vulkan. No new meshes, lights, viewports or post-processing passes on Low. The camera sleeps outside transitions and dialogue. It scouts sightlines on cuts, reuses the yard's Beds openings for vegetation and enables far blur only at Q2. The existing pond reflection can still run on High.

**NEXT STEP** — Play the first race on a laptop at Low and High, watching frame time at the oak and pond cuts. Check the opposite approach to Juniper and a custom high-mast cart. A few sampled frames cannot guarantee clearance for every approach or assembly.

## Calling shots

Story captures the current lens before moving actors. Dialogue step metadata selects a preset without relying on line numbers. Ordinary exchanges open on a two-shot and cut between shoulder and reverse, with tighter framing for emotional lines. Ember, Onyx and Commander get a lower lens. The camera checks terrain and props with a fan of rays, tests the sightline against nearby ants, and cuts on one side of the line. A small push settles on a held line. The listener dips their gaze while the speaker's existing action plays. Temporary marks, gaze and foliage are released at close. The return samples the moving follow or chase camera.

- **Workshop** — `juniper_meet` uses `apron`, `bench`, Pip reverse, Moss reaction and a close handover. The trolley preview never starts the quest.
- **First grid** — After accepting the start, hold the actual five carts (Pip and four rivals) before countdown. Restore opaque riders, track across the grid, pick out Ember, Onyx and Mint by role, then look down the straight and return to chase. Missing riders are skipped.
- **Fall** — `result` uses a low aftermath with Mint, an upward oak reveal on the settlement loss, then Juniper, Pip and Moss reactions. The returned cart is out of sight while Moss occupies its mark.
- **Victory** — `act_one` opens on the friends by lantern light. Moss's boat announcement sweeps across the lily pads. Local lens exposure preserves the evening clock.

E, Enter, Space or controller A complete text then advance. Backspace or controller B runs effects up to the next unanswered choice or scene end. Either advance or skip dismisses the grid. Escape or Start pauses. Dialogue choices keep their existing keyboard, mouse and pad handling.

## Verification

Godot 4.3 stable, headless, fixed 60 fps, `tests/run_tests.gd -- --ant-game-test` ran 22 suites and passed 1,220 checks with zero failures and zero script errors. After the final framing and opacity adjustments, the focused director rerun passed 24/24 including the new opacity assertion. The headless engine still reports dummy-renderer null mesh messages and a transform diagnostic during teardown, also present in older yard logs. Scale checked 307 models with zero problems and zero unlisted.

For captures use `godot --fixed-fps 60 --resolution 1440x810 --script tests/dev/mission_shots.gd -- --ant-game-test --beds --yard-quality=2`. Optional `only=grid,ember` after the separator. Files go to `user://cut-*.png`. Forward+ Q2 review covered the workshop trio, bench and trolley, Pip reverse, Moss side chat, live grid, three riders and straight, low aftermath, oak, celebration and pond. The workshop mark now separates Moss from Juniper. The grid clears the chase lens's initial rider fade. The revised low angle clears Mint, and the pond sweep reads lily pads instead of reflected glare. Pip is in shadow at the lantern and his staff crosses his profile in the aftermath wide. These are sampled stills, not an exhaustive clipping or frame-time test.

---

# Cinematic director · Bella v6

Softer light and camera pass. Dawn tracks absolute shot time for reproducible seeks. Reframed Juniper, the oak and the duel. Lifted shadow detail and neutralized scene-wide amber in favor of local fire and rim lights. Reduced sway, horizon roll and flash peaks. Score and timing unchanged.
Replays borrow the same morning exposure even from a night save and restore the saved hour on exit.
41 shots, 150.0 seconds. The 14 caption strings and cue windows in `src/cinematic/opening.gd` follow `docs/NARRATION.md` on audio-composer at `2b353f0`. The local narration document on this branch still describes v4.

**Integration dependency** — Bring in the complete set of 14 opening recordings from that audio revision together. This source-only cut leaves the old 13 assets in place and suppresses their playback until opening_14 exists. The score is unchanged.

## 29 December · crowds and matching the narration
- `crowd.gd` draws the real soldier models: clips are baked into a texture and posed in the shader. Every instance uniform gets a fixed slot there, because one node draws several shaders; without that the values clash and the ants blow out to white. Stored mesh detail levels cannot be read back in Godot 4.3, so they are generated again.
- Recast to fit the lines: Pip's father is `commander`; young Pip is `child`; Juniper's father (`carver`) takes him in; the Queen in `trust` is `queen`; five Queens sign in `signing`; the first raids are fire ants against leafcutters only.
- The child wears the scarf only after his father falls (`actor.wear`). Actors holding something put their spear away (`actor.unarm`).
- The Commander's own fill light is turned down in film (`actor.FILM_FILL`), or he looks pale grey. His approved material is unchanged elsewhere.
- Not judged yet.

## 29 December · every shot says what she says, and they really fight
Owner's order (DIRECTION 41). The film was restaged from 9 s on; `raid_shots.gd` is gone.
- **Places** (`places.gd`, `ground.gd`): shots are played on the real oak, its bough, its stair and the race road. `stage.footing()` is the ground a cast stands on; the bough is measured by ray.
- **Fights** (`fight.gd`): strikes have a time, a giver and a taker (block, dodge, hit, kill). Between blows a fighter holds a levelled guard; before this he fell back into the relaxed idle, spear upright, and seemed to stand about. Reach is per role, to the point of the weapon. Actors in a fight are played straight from the clips (`actor.fight`), and any `act()` ends that.
- **Crowds**: Godot 4.3 never refreshes global bone poses outside the tree, so every clip had baked to one standing pose. `kit()` now multiplies the poses itself. `melee()` makes pairs that trade blows and fall.
- **Fallen**: `actor.lie()` needs a tiny first `advance`, or the clip rewinds and he stands.
- **Water**: `Fx.wade()` breaks the surface round whoever is in it. Keep it above the knee, or they look as if they stood on it.
- **Tests**: the cinematic suite now fails when anybody floats, sinks or stands inside somebody, or when crowd clips are all alike. Exceptions are listed in `HELD`.
- **Judge**: PASS on the three complaints from stills (staging only, not the 12-point score). Minor left: the stair fighters are small; a spear crosses the centre ant at 60.5; the feet of the ant on the stretcher hover a little.
- **Look at it moving**: `tests/reel.gd` takes `times=` with `run=1` for strips at the moment of a blow.

## Shot table

| Seconds | Shot | Stage |
|---|---|---|
| 0.0–9.0 | yard | Yard.Morning |
| 9.0–11.4 | five_colonies | Oak.Five |
| 11.4–16.0 | the_oak | Oak.Oak |
| 16.0–23.0 | oak_stair | Oak.Stair |
| 23.0–30.0 | oak_bough | Oak.Bough |
| 30.0–33.2 | storm | Flood.Storm |
| 33.2–37.4 | burrow | Flood.Under |
| 37.4–42.0 | rescue | Flood.Rescue |
| 42.0–45.6 | higher_ground | Flood.HigherGround |
| 45.6–47.4 | they_chose | Siege.Choose |
| 47.4–50.0 | storming | Siege.Storming |
| 50.0–52.6 | bottom_step | Siege.Bottom |
| 52.6–56.6 | on_the_stair | Siege.Steps |
| 56.6–62.0 | pulled_in | War.PulledIn |
| 62.0–67.4 | the_fallen | War.Fallen |
| 67.4–70.0 | everyone | War.Everyone |
| 70.0–75.8 | commander | Siege.Commander |
| 75.8–80.0 | ember_leads | Bough.Leads |
| 80.0–82.0 | father_and_ember | Bough.Duel |
| 82.0–84.0 | the_blow | Bough.Blow |
| 84.0–88.0 | above_it_all | Bough.Above |
| 88.0–92.0 | aftermath | Bough.Aftermath |
| 92.0–95.2 | hands | Truce.Hands |
| 95.2–100.2 | refusal | Truce.Refusal |
| 100.2–102.6 | carrying | Truce.Carrying |
| 102.6–104.4 | coward | Truce.Coward |
| 104.4–107.8 | trust | Truce.Trust |
| 107.8–112.0 | white_petal | Truce.WhitePetal |
| 112.0–116.8 | signing | Truce.Signing |
| 116.8–120.2 | truce | Truce.Law |
| 120.2–125.0 | ant_games | Race.Games |
| 125.0–126.8 | cart_race | Race.Off |
| 126.8–129.0 | pip_hero | Heroes.PipHero |
| 129.0–131.2 | stakes | Heroes.Stakes |
| 131.2–132.4 | home | Oak.Home |
| 132.4–134.0 | rival_onyx | Heroes.Onyx |
| 134.0–136.6 | rival_vale | Heroes.Vale |
| 136.6–139.6 | rival_mint | Heroes.Mint |
| 139.6–143.9 | rival_ember | Heroes.Ember |
| 143.9–147.5 | workshop | Heroes.Workshop |
| 147.5–150.0 | handover | Heroes.Handover |

## Music and framing

The first standard (carpenters) lands at 64.75, then the weavers and trap-jaws. The duel cuts overhead at the 84 climax, then to the aftermath at 88 for silence. The motifs at 125, 126.8, 129 and 131.2 precede the names. Line 11 stays with the wheel, Pip and the home he could lose. Line 12 opens on Onyx, cuts to Vale on the 134 theme and holds Mint through the end of the line. Ember gets line 13 alone. The workshop answers line 14 before the gameplay handover.

The 26 December camera rules apply through shake and handover. Juniper and the nest establish the yard without the failed flat garden panorama. The rig allows 1.05 units before shake and enforces a final floor above 1.0.

## Verification

Godot 4.3 — `godot --headless --path . --script tests/run_tests.gd -- --ant-game-test` on this branch and with the audio revision's voice assets and audio API suite locally. Each run passed 142 checks with zero failures or script errors. Headless logs still contain dummy-renderer null mesh and TextMesh convex decomposition diagnostics. Tests cover text, the cue edges and midpoints, clip lengths with v6 present, silent seeks, subtitle toggles, skips, replay and return to Pip. Minimum clearance sampled at 60 Hz was 1.035 units.

Rendered with `tools/reel.sh out=build/recut size=448x252 settle=0 at=0.58 cols=5 --yard-quality=0` on llvmpipe. The first pass washed out under bloom. Guarding foliage normals and using ordinary mip filtering restored the warm morning and cool flood lighting. The long eighth caption fits in two lines in the lower bar. Rechecked the marching pair, Pip and the rival portraits after clearing foreground obstructions, reframing Vale and extending Mint's pause. Captures stay local.

This is a still-frame review. Check motion and final character framing in the combined build before judge review. The commander and Queen use stand-ins. Preserve the sequencer's MSAA restore on skip and completion for Godot 4.3 depth of field.
