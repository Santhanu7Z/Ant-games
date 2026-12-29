# Cinematic director · Bella v6

35 shots, 150.0 seconds. The 14 caption strings and cue windows in `src/cinematic/opening.gd` follow `docs/NARRATION.md` on audio-composer at `2b353f0`. The local narration document on this branch still describes v4.

**Integration dependency** — Bring in the complete set of 14 opening recordings from that audio revision together. This source-only cut leaves the old 13 assets in place and suppresses their playback until opening_14 exists. The score is unchanged.

## 29 December · crowds and matching the narration
- `crowd.gd` draws the real soldier models: clips are baked into a texture and posed in the shader. Every instance uniform gets a fixed slot there, because one node draws several shaders; without that the values clash and the ants blow out to white. Stored mesh detail levels cannot be read back in Godot 4.3, so they are generated again.
- Recast to fit the lines: Pip's father is `commander`; young Pip is `child`; Juniper's father (`carver`) takes him in; the Queen in `trust` is `queen`; five Queens sign in `signing`; the first raids are fire ants against leafcutters only.
- The child wears the scarf only after his father falls (`actor.wear`). Actors holding something put their spear away (`actor.unarm`).
- The Commander's own fill light is turned down in film (`actor.FILM_FILL`), or he looks pale grey. His approved material is unchanged elsewhere.
- Not judged yet.

## Shot table

| Seconds | Shot | Stage |
|---|---|---|
| 0.0–9.0 | yard | Yard.Morning |
| 9.0–16.0 | over_the_grass | Yard.Quiet |
| 16.0–30.0 | descent | Yard.Descent |
| 30.0–35.6 | drowned | Flood.Drowned |
| 35.6–41.0 | rescue | Flood.Rescue |
| 41.0–45.6 | higher_ground | Flood.HigherGround |
| 45.6–49.2 | settled | Flood.Settled |
| 49.2–52.6 | take | Flood.Take |
| 52.6–56.6 | raid_crossroads | Raids.Crossroads |
| 56.6–62.0 | armies | War.Armies |
| 62.0–67.4 | joined | War.Joined |
| 67.4–70.0 | everyone | War.Everyone |
| 70.0–75.8 | commander | War.Commander |
| 75.8–79.0 | charge | War.Charge |
| 79.0–81.6 | clash | War.Clash |
| 81.6–84.0 | father_and_ember | War.Duel |
| 84.0–88.0 | above_it_all | War.Above |
| 88.0–92.0 | aftermath | War.Aftermath |
| 92.0–95.2 | hands | Truce.Hands |
| 95.2–100.2 | refusal | Truce.Refusal |
| 100.2–104.4 | carrying | Truce.Carrying |
| 104.4–107.8 | trust | Truce.Trust |
| 107.8–112.0 | white_petal | Truce.WhitePetal |
| 112.0–116.8 | signing | Truce.Signing |
| 116.8–121.4 | truce | Truce.Law |
| 121.4–125.0 | stakes | Heroes.Stakes |
| 125.0–126.8 | wheel | Heroes.Wheel |
| 126.8–131.2 | pip_hero | Heroes.PipHero |
| 131.2–132.4 | home | Yard.Quiet |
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
