# cinematic-director

## State
The opening is cut to narration version 4: 33 shots, exactly 150 s, tests pass. The first low-quality contact sheet of this cut is being checked; framing and light of the new shots are first drafts. Not submitted to the judge.

Astra, 26 December. Captions now follow the cue clock during playback and seeks. Changing the subtitle setting updates the current line without triggering another voice. Seeking leaves the previous stage, cancels any held dissolve frame and stops the old recording. Replays clear captions. All 136 branch checks passed in Godot 4.3. No in-engine visual PASS yet.

The separate character branch has Pip, Juniper and Ember. Check framing with those rigs in the combined build. Other leads still use fallbacks.

## The cut
| Time | Shots | File in `src/cinematic/opening/` |
|---|---|---|
| 0-30 | yard, over the grass, descent (comic leaf) | `yard_shots.gd` |
| 30-41 | sleeping guard, freeze behind the carpenter, crossroads (ends badly) | `raid_shots.gd` |
| 41-62 | nest drowned, Ember's rescue, higher ground, settled, flag taken | `flood_shots.gd` |
| 62-92 | scoop, everyone, armies, charge, clash, duel, above, aftermath | `war_shots.gd` |
| 92-112 | carrying, hands, white petal, sit down, law | `truce_shots.gd` |
| 112-150 | stakes, Pip hero, Pip and the acorn, Onyx, Vale, Mint, Ember, workshop, handover | `hero_shots.gd` |

## Fixed points in the music (do not move)
Scoop lands 64.75, climax 84, silence at 88, Onyx 125.0, Vale 126.8, Mint 129.0, Ember 131.2, theme 134.

## Next
1. Fix what the contact sheet shows; then motion checks with `times=... run=1`.
2. Final framing and light for shots without unfinished characters.
3. Swap in characters as they pass, retune close-ups, then submit to the judge.

## Changing the cut
Everything is data in `src/cinematic/opening.gd`: `len`, camera keys, light, grade. Lengths must still add up to 150 and the cuts above must hold (`tests/suites/cinematic.gd` checks both). Lines mirror `docs/NARRATION.md`.

## Tools
`tools/reel.sh out=build/x size=640x360 settle=3 at=0.25,0.8 cols=4 --yard-quality=0` renders the whole opening and `build/x/sheet.png`. Add `shots=a,b` or `times=84.0,84.1 run=1` for motion.

## From the judge, 26 December
- Keep the camera about 1 unit or more above the ground until the low ground passes; it has failed three times when seen from lower.
- Do not use the wide garden view in the opening yet: it failed (flat, grey, no subject). environment-artist will leave better camera values in its area note.

## Watch out
- Integration now includes Bella reading version 4. Leave the script and music unchanged pending the owner’s build review.
- Godot 4.3 blurs the whole frame when MSAA and depth of field are both on; the sequencer turns MSAA off during the film and restores it at the end and on skip.
- `seek(t)` shows any moment; cues are silent while seeking.
