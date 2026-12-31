# Story plan

[The story bible](STORY.md) defines the campaign. This plan maps its milestones to playable features.

## Order of work
Finish one act before starting the next. Quality comes before features, so **Act I is the playable slice** and nothing from Act II onward is built until Act I passes the judge. Later acts are listed so that Act I leaves room for them.

## Campaign progression

There are **10 territories**. Begin with **2**, the Great Oak and the ground settlement at Clover Commons. The arrows show progression toward each switch. At a shared boundary the next competition immediately takes over territory bouts. Every activity already unlocked remains available for friendly replay.

| Held | Territory competition | Story and design requirements |
|---|---|---|
| 1 → 3 (start at 2) | Act I · Land Cart Races | The opening film establishes the flood and truce. On the 3,528 cm course the pigeon takes Onyx and Ember wins Race 1. Lose the ground settlement. The Great Oak alone remains. Rebuild with Juniper and reach three in the comeback. |
| 3 → 6 | Act II · Backyard Waterways Boat Races | Launch at the Pond Landing dock. Rescue Vesper, the Monarch, with Juniper before Act III. |
| 6 → 8 | Act III · Aerial Creature-Riding Races | Pip rides Vesper. Ember rides a wasp. Other colonies ride true-size local flyers such as a dragonfly, bumblebee or moth. |
| 8 → 10 | Act IV · 3-Stage Backyard Triathlon | Land Cart → Waterways Boat → Aerial Creature Mount. Carry the race through both transitions with one finish and one result. Use all three builds and their upgrades. |
| 10 | End of the Games | Trigger the celebration, Ember’s attack, the Queen’s death and Vesper’s rescue into the house. Act V follows the return, three alliances, final war and choice over Ember’s fate. Preserve the crown, wedding, rebuilding and post-game free play. |

### Routes, equipment and friends

* Give boats their own full circuit, about 3,400 cm and roughly two minutes. From the dock launch, follow the house downspout → patio drainage channel → mossy runoff stream → main pond basin with lily-pad shortcuts and whirlpools → overflow sluice finish.
* Juniper’s bench fits Vesper with customizable spider-silk harness and reins, bark chest and wing guards, a leaf wind-visor and pollen pouches. Use lightweight pieces that protect without binding wings, breathing or joints. Follow [SCALE.md](SCALE.md) for creatures, gear and routes. One unit is one centimetre. Fit the gear to the animal at its real size.
* Tree Gliding from the Great Oak is free-roam exploration only. Build gliders from leaves, feathers, plastic wrap or paper. Moss stays Pip’s scout friend and yard combat mentor, teaching staff defence and deflection throughout the adventure.
* Allow invitations to any unlocked activity outside territory bouts, including earlier events after a loss. Check each friend’s relationship points with Pip for acceptance. Moss, Juniper, Mint, Vale and Vesper are examples. Fire Ants are never eligible. Friendly results leave territory unchanged.
* Offer Easy, Normal and Hard at run start and in the pause menu. Scale rivals, creatures and patrols while keeping the scripted first loss and thresholds fixed.

## Conflicts with the game as it stands

| Now | Story | Do |
|---|---|---|
| War is a century old, nobody knows who began it | The flood began it | Rewrite `LORE.md`, opening, dialogue |
| Leaders are Thistle, Ember, Onyx, Vale, Mint | Five Queens rule; those five are their champions and representatives | Add Queens to text now, models when a scene needs one |
| Leafcutters live on the ground in the Clover Commons | High in a tree at the edge of the yard | The Great Oak is home. The Commons is a separate ground settlement with workshop and track access |
| Carpenters live in the Black Stump | In the rotting wooden deck | Move their settlement and every mention |
| Thistle is a one-armed leafcutter commander and leads the colony | An ancient outsider to the feuds | Rewrite his history. His model can stay |
| Pip carried water in the last battle | Orphan of the frontline commander, open pacifist, scorned for it | Rewrite Pip's lines and how colony ants greet him |
| Juniper and Pip are friends | Raised together by her father; Pip loves her and cannot say so | New scenes in the workshop at night |
| Moss rescued Ember from the flood | Not in the story | Remove. Moss is Pip’s scout friend and deflect mentor |
| Ember hates Moss over a debt | Ember killed Pip's father | Changes every Ember and Pip scene |
| Last summer's ice cream battle | Not in the story, and the ice cream prop was already removed | Remove; replaced by the defence of the canopy |
| Mint's murdered sisters, Vale's sold warning, the bridge, nineteen captives | Not mentioned, not contradicted | Keep only what the first mission needs and what still makes sense |
| Current Act I uses an older opening count | Race 1 takes the Commons, leaving the Great Oak (2 → 1) | Preserve the shipped slice here. Change initialization and save handling together in a later implementation. |
| Cart rewards stop at three in the playable slice | At 3, 6 and 8 switch the territory event. At 10 start the resolution. | Keep the slice playable at its cap until the next activity exists. Never revoke prior free-play unlocks. |
| Losing the last plot ends the game | The Great Oak is the last stand | Keep zero as Game Over. |
| After Onyx, nobody leads the carpenters | Sergeant Burl | Burl takes the seat and the talk; whether he also drives is open |

## Owner's answers, 27 December
- Fighting stays as it is for now: Pip can still kill creatures. It may change later.
- Script version 5 was rejected as "too rhyming poetic; people should clearly get the picture of what happens".

## Opening script
Version 6, approved by the owner on 27 December. It is in `docs/NARRATION.md`.
