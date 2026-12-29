# audio-composer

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
