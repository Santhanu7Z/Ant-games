# audio-composer

## Gameplay Foley on astra/gta-cutscenes

Rebuild the 55 new effects (164 mono Vorbis files, 1.14 MB) with
`python3 tools/audio/effects.py --foley` in the normal audio build environment.
The existing full audio build includes them. The score and narration are unchanged.

- Pip's cadence follows distance. Sneaking, sprinting and tow resistance change gain or pitch. Existing floor contacts override the ground map on oak stairs, decks and lily pads. Puddles, colony soils and neutral gravel change the contact layer on steps, jumps, rolls and landings.
- The existing cart loop follows speed and mass and mutes in flight or when hidden. Rope strain needs slack to rearm. Loose cargo rattles by wheel travel. Acceleration and braking sound on input transitions.
- Race contact follows all ten course surfaces. The six parcel sounds recur with different pitch and layers for discovery, deployment and impact. Honey, gum, sail, drift, wall, ramp, roll, landing, spill, debris and pigeon beats use simulation events.
- Eleven staff swings have separate sounds. Guard, deflect, perfect dodge, charge, stagger and each species' warning and strike use the existing combat clock. Warnings have fixed pitch and 9 cm reach at reference level.
- Godot 4.3 passed 656 checks across audio, combat, traversal, vehicles, racing, sabotage and mission, including 60 randomized playthroughs. Focused reruns passed all 35 final audio checks. No script errors. Scale passed for all 307 models.
- Audition on laptop speakers for final balance against dialogue and dense race traffic. The automated playback checks run on Godot's dummy audio driver.

## State
Score, effects, ambience and the audio system are finished and merged. **The score is approved; do not change it.**
Script version 6 (owner-approved, `docs/NARRATION.md`) is recorded with **Bella**, unrushed. Preview over the score: `docs/handoff/auditions/opening_v6_bella.ogg`.

| Line | Start (s) | Length (s) | End (s) |
|---|---|---|---|
| 1 | 6.0 | 8.12 | 14.12 |
| 2 | 30.4 | 7.56 | 37.96 |
| 3 | 42.6 | 6.31 | 48.91 |
| 4 | 58.4 | 6.86 | 65.26 |
| 5 | 68.4 | 6.31 | 74.71 |
| 6 | 77.2 | 6.68 | 83.88 |
| 7 | 89.6 | 4.45 | 94.05 |
| 8 | 95.3 | 11.52 | 106.82 |
| 9 | 107.9 | 7.43 | 115.33 |
| 10 | 116.4 | 7.34 | 123.74 |
| 11 | 124.8 | 6.71 | 131.51 |
| 12 | 132.4 | 6.31 | 138.71 |
| 13 | 139.6 | 3.25 | 142.85 |
| 14 | 143.9 | 3.55 | 147.45 |

Line 6 ends on the climax at 84 s; line 7 comes in the quiet after the drop. Known mismatch: Onyx, Vale, Mint and Ember are named from 132 s, but their musical motifs play at 125 to 134 s, under line 11.

## Next
1. The cinematic owner moves the cues and pictures to this table (`src/cinematic/`), and the lead copies it to `docs/ARCHITECTURE.md`. Until then the new recordings play at the old times.
2. The owner listens to the preview.

If wording changes: edit `docs/NARRATION.md` (owner only), run `narration.py MODELS final`, reset `CUES`, then `LINE_WINDOWS` in `tests/suites/audio_api.gd`.

## Tools
`tools/audio/build.sh [MODELS]` rebuilds everything (needs `tools/setup_toolchain.sh`). Python packages: `tools/audio/requirements.txt`. Model links are at the top of `narration.py`.

## Watch out
- Ordinary conversational delivery, no trailer drama. Never speed a line up to fit; move the cue.
- Pocket TTS copies whatever voice it is prompted with. Only ever prompt it with a synthetic stock voice, never a real person.
- Hugging Face is not reachable from the Claude machine; the speech model comes from GitHub releases.
- Nobody on the AI side can hear the result. Takes are checked by transcription, pitch and timing only.
