# audio-composer

## State
Score, effects, ambience, audio system and script version 4 narration are finished and merged. **The score is approved; do not change it.**
Three auditions are in `docs/handoff/auditions/`: heart, bella, sarah. The owner chose **bella "for now"** (26 December) and the game plays it. The script is not yet approved.

## Next
Nothing until the owner comments on the script or changes the voice. To change voice, set `FINAL` in `tools/audio/narration.py`, run `narration.py MODELS final`, update `docs/CREDITS.md`, import and run the tests. If the wording changes, update `docs/NARRATION.md` first and `LINE_WINDOWS` in `tests/suites/audio_api.gd` afterwards.

## Tools
`tools/audio/build.sh [MODELS]` rebuilds everything (needs `tools/setup_toolchain.sh`). Python packages: `tools/audio/requirements.txt`. Model links are at the top of `narration.py`.

## Watch out
- Ordinary conversational delivery, no trailer drama. Never speed a line up to fit; move the cue.
- Pocket TTS copies whatever voice it is prompted with. Only ever prompt it with a synthetic stock voice, never a real person.
- Hugging Face is not reachable from the Claude machine; both speech models come from GitHub releases.
- Nobody on the AI side can hear the result. Takes are checked by transcription, pitch and timing only.
