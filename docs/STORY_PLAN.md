# Story plan

[STORY.md](STORY.md) sets the story. This plan defines the territory transitions and the work each act needs. Act I remains the playable release focus. Finish and visually approve each act before starting production on the next. Later entries describe the production target, even where a prototype already exists.

## Territory progression

There are **10 territories**. Start with **2** (Great Oak and ground settlement). The scripted first race ends in Ember's victory. In the canonical pigeon sequence the gust costs Pip the lead and Onyx dies. Losing the ground settlement leaves **1**, the Great Oak. Losing the Oak means Game Over. Each subsequent territory win gains one, so the comeback passes through 2 before reaching 3.

| Act | Held before the bout | Official competition | Next milestone |
|---|---|---|---|
| I | 1–2 | Land Cart Races, 3,528 cm | 3 opens boats |
| II | 3–5 | Paddy Canal Boat Races | 6 opens creature riding |
| III | 6–7 | Aerial Creature-Riding Races | 8 opens the triathlon |
| IV | 8–9 | Three-stage Backyard Triathlon | 10 triggers the endgame |

Use current holdings for the next bout and the highest count reached for permanent activity unlocks. For example, dropping from 8 to 7 puts the next territory contest back in the air. The triathlon remains available with friends. Free play never awards or costs land.

Choose **Easy**, **Normal** or **Hard** at run start or in the pause menu. Scale rival driving, creature behaviour and patrols. Keep the milestones fixed.

## Competition and mission design

- **Land.** Preserve the one-lap debut, the rebuild with Juniper and the fight to regain the ground settlement. Moss remains Pip's loyal scout friend and teaches yard combat and deflection.
- **Water.** Paddy Canal Boat Races use a separate map through the Great Oak root tunnel under the rear fence. The stream flows through terraced rice paddies in all weather. Build at Lotus Landing and rescue Vesper with Juniper in the Reed Maze before racing. Three one-way runs finish at the reeds, beyond the sluices and wheel, then below the Long Drop at the river (2,120 / 4,440 / 6,480 cm, about six minutes for the full run). Plots 4–6 are settlement rights on the far bank. The canals remain neutral.
- **Air.** Pip rides Vesper, the rescued Monarch butterfly. Ember rides a wasp. Rival colonies may partner with a dragonfly, bumblebee or moth. At Juniper's bench, customize a spider-silk harness and reins, lightweight bark chest and wing guards, a leaf wind visor and pollen pouches. Fit the gear to the harness without loading the wing membranes or obstructing the wing stroke.
- **Finale.** Carry the player's cart, boat and mount gear into a single continuous Land Cart → Waterways Boat → Aerial Creature Mount race. Preserve elapsed time and gaps across both transitions. Settle territory once at the final finish. Going from 8 to 10 takes two wins if uninterrupted.

Apply [SCALE.md](SCALE.md) throughout. **1 unit = 1 cm**. Pip stays 1.5 cm tall. Measure each real species and each gear component before modelling, register dimensions in `scale.json` and place at scale 1. Choose a suitable species and fit the gear to it. Never enlarge a flyer to fit a rider.

## Free roam and invitations

Tree Gliding launches from the Great Oak. Players build gliders from leaves, feathers, plastic wrap, paper and rubber bands for exploration and play. Gliding never advances territory.

Every unlocked activity can be replayed with friends between bouts and after the story. Pip can invite any available non-Fire Ant friend, including Moss, Juniper, Mint, Vale and Vesper after her rescue. Check each invitee's relationship points with Pip separately. Respect story availability, including Onyx's permanent death.

## Story after the Games

1. **Act IV at 10.** The celebration leads to Ember's attack, the Queen's death, Vesper's rescue and exile inside the house.
2. **Act V.** Return to the yard, earn the three neutral Queens' support and confront Ember. Preserve the choice to spare or execute her.
3. **Epilogue.** Coronation, marriage, rebuilding and post-game exploration follow either choice.

## Story continuity checks

| Earlier material | Canon | Follow-up |
|---|---|---|
| War is a century old, nobody knows who began it | The flood began it | Rewrite `LORE.md`, opening, dialogue |
| Leaders are Thistle, Ember, Onyx, Vale, Mint | Five Queens rule. Thistle mediates the truce and the colonies send their own champions | Add Queens to text now, models when a scene needs one |
| Leafcutters live on the ground in the Clover Commons | High in a tree at the edge of the yard | The Great Oak is home. The Commons is the ground settlement at its foot. Keep workshop and track access available during the last stand |
| Carpenters live in the Black Stump | In the rotting wooden deck | Move their settlement and every mention |
| Thistle is a one-armed leafcutter commander and leads the colony | An ancient outsider to the feuds | Rewrite his history. His model can stay |
| Pip carried water in the last battle | Orphan of the frontline commander, open pacifist, scorned for it | Rewrite Pip's lines and how colony ants greet him |
| Juniper and Pip are friends | Raised together by her father; Pip loves her and cannot say so | New scenes in the workshop at night |
| Moss rescued Ember from the flood | Not in the story | Keep Moss as Pip's scout friend and yard deflection mentor |
| Ember hates Moss over a debt | Ember killed Pip's father | Changes every Ember and Pip scene |
| Last summer's ice cream battle | Not in the story, and the ice cream prop was already removed | Replace with the defence of the canopy |
| Mint's murdered sisters, Vale's sold warning, the bridge, nineteen captives | Not mentioned, not contradicted | Keep only what the first mission needs and what still makes sense |
| After Onyx, nobody leads the carpenters | Sergeant Burl | Burl takes the seat and speaks for the colony. Whether he also drives is open |

## Owner's answers, 27 December
- Fighting stays as it is for now: Pip can still kill creatures. It may change later.
- Script version 5 was rejected as "too rhyming poetic; people should clearly get the picture of what happens".

## Opening script
Version 6, approved by the owner on 27 December. It is in `docs/NARRATION.md`.
