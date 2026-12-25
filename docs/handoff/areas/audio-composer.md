# audio-composer

## State
Score, effects, ambience and the audio system are finished and merged. **The score is approved; do not change it.**
The files in `assets/audio/voice/` are still the rejected first script in the wrong voice. `tools/audio/narration.py` has been rewritten for script version 4 (docs/NARRATION.md) and four candidate voices. Auditions are being recorded.

## Next
1. Set the pace or seed per line in `VOICES`, then `narration.py MODELS audition` writes `docs/handoff/auditions/audition_<voice>.ogg`. The owner chooses.
2. Set `FINAL`, run `narration.py MODELS final`, delete `opening_14` to `opening_21` with their `.import` files.
3. Update `LINE_WINDOWS` in `tests/suites/audio_api.gd` and the voice row in `docs/CREDITS.md`; import; run the tests.

## Tools
`tools/audio/build.sh [MODELS]` rebuilds everything (needs `tools/setup_toolchain.sh`). Python packages: `tools/audio/requirements.txt`. Model links are at the top of `narration.py`.

## Watch out
- Ordinary conversational delivery, no trailer drama. Never speed a line up to fit; move the cue.
- Pocket TTS copies whatever voice it is prompted with. Only ever prompt it with a synthetic stock voice, never a real person.
- Hugging Face is not reachable from the Claude machine; both speech models come from GitHub releases.
- Nobody on the AI side can hear the result. Takes are checked by transcription, pitch and timing only.
