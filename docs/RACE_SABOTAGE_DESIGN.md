# Forage on the racing line

A racer can hold one find. Start with gum. Spend it to protect the lead or clear the slot before a cache. A small lead should feel precarious, while a clever line through a bend should still beat a lucky draw.

## What carries across

* [Mario Kart 8 Deluxe](https://www.mariowiki.com/Mario_Kart_8_Deluxe) and the [documented MK8 distance tables](https://www.mariowiki.com/Mario_Kart_8_item_probability_distributions) suggest measuring the gap when a box opens. Two adjacent carts should not get wildly different rewards because one crossed a timing line first. Borrow the choice between protection and a throw. Replace passive rear dragging with a timed gum drop. Skip double storage, automatic pursuit and forced leader hits.
* [Crash Team Racing Nitro-Fueled](https://www.playstation.com/en-us/games/crash-team-racing-nitro-fueled/) makes corner exits valuable through chained slide boosts. Leave our existing drift rhythm alone. Spend a burr on the apex to make a follower choose between keeping charge and taking the wide line. Skip an extra boost button and permanent reserve stacking.
* [Sonic & All-Stars Racing Transformed](https://en.wikipedia.org/wiki/Sonic_%26_All-Stars_Racing_Transformed) sends a wasp swarm into the front of the pack. Take the visible lane choice and leave gaps. Here one hoverfly dives at a fixed patch. No camera takeover, tracking after launch or unavoidable swarm wall.
* [Blur](https://en.wikipedia.org/wiki/Blur_(video_game)) pairs offensive shunts with timed shields and visible road pickups. Give the pebble a readable approach and gum a defensive interception. Keep armor brief and require steering to land a ram. Skip multi-slot volleys and lock-on.

These are design comparisons. The following numbers belong to Ant Games.

## Draw at pickup

| Gap to leading active cart in cm | Gum | Burr | Pebble | Pollen | Nectar | Sap |
|---|---:|---:|---:|---:|---:|---:|
| Leading or tied | 55 | 25 | 0 | 20 | 0 | 0 |
| Over 0 to under 60 | 15 | 25 | 30 | 20 | 10 | 0 |
| 60 or more | 0 | 10 | 15 | 10 | 45 | 20 |

Percentages use unwrapped race progress. A seeded sequence per racer makes a replay reproducible. Sap checks the gap again on use and converts to nectar if the pack has closed. One sap warning at a time. Leaf bundles sit halfway between selected gate pairs on the patio straight, crest approaches, S-bends, bridge approach and return. There is no branching road on this course. Each bundle has one portion per racer, refreshed after the gate refill time of four seconds. A full slot leaves the bundle alone. Allow 0.45 s to react after pickup and 4 s between uses. No rival fires in the first six seconds. Clear hazards and suspend use when the pigeon strikes.

## Field card

Use **F / B**. Hold **Shift / LB** with Use to drop a burr behind. Space / X still toggles the sail. Brake and steer under throttle for the existing drift boost. A blue-grey stone, rose wad, hooked seed, pale seed silk, amber comb and red berry distinguish the finds. The burr card repeats the rear modifier while held. Incoming flint and hoverfly warnings take priority over ordinary road traps. If both arrive together, the HUD names both and calls for a lane change. Otherwise the nearest visible road hazard wins. Rivals use the same warnings so they can still answer a flint with gum.

| Find and authored envelope (cm) | Tell, outcome and escape |
|---|---|
| Fresh gum, 1.40 across | Pink drop 2.5 behind. Blocks one pebble immediately. After 0.50 s a wheel crossing retains 55% speed and drags for 0.9 s. Change lane. Expires at 12 s. |
| Burr, 1.16 × 1.16 × 1.14 | A half-second arc lands 13 ahead or drop behind. Steer clear of the landing point. Arm at 0.50 s, expire at 12 s. Spin and wobble, with hard impacts testing the existing part joints. |
| Flint, 0.70 across | Launch along the heading at 36 cm/s with one bank reflection. A 0.45 s safe flight prevents point-blank hits. Drop gum or cut across the line. Expires after 2.4 s. Lighter carts move farther sideways. |
| Pollen, 2.50 spread | Seed silk behind, 0.50 s to arm, then four seconds of wind drift. Each cart gets one slowdown and a soft edge haze. Cross under boost or move upwind. |
| Nectar, 1.73 × 0.66 × 2.12 comb | Boost sound and amber wake. Surge for 1.6 s, protected for the first 1.1 s. Sidestep the ram. No immunity to a cliff. |
| Sweet sap, 0.80 across | A striped hoverfly and ring mark the leader’s projected position for 1.20 s. Brake short, drift more than 2 cm sideways or boost through. Gust once at that point even if the lead changes. |

Pip stands 1.5 cm. Small cut pieces, seeds and scattered plumes are authored in centimetres. No runtime object scaling. A leaf parcel spans 2.4 cm and the hovering insect spans 1.8 cm including wings. Test a stock cart against a light sail build on grit and mud. Watch for unavoidable hits at low speed and verify that the unassisted straight driver still falls behind.

### Model ledger

Measured local bounding boxes in cm, X × Y × Z. All six new meshes use baked vertex pigments. The old stretched 2.57 cm wad remains on the permanent course gates.

| Model | Envelope |
|---|---|
| Leaf parcel | 2.40 × 1.20 × 1.29 |
| Fresh gum | 1.40 × 0.42 × 0.97 |
| Burr | 1.16 × 1.16 × 1.14 |
| Flint | 0.70 × 0.50 × 0.60 |
| Seed silk | 2.37 × 2.20 × 2.50 |
| Honeycomb | 1.73 × 0.66 × 2.12 |
| Crushed berry | 0.80 × 0.14 × 0.65 |
| Hoverfly | 1.80 × 0.47 × 1.20 |

The amber crown on the green bundle is the pickup cue. A horn and text warn of incoming hazards. The warning ring covers 4 × 7 cm. Ember takes longer shots, Vale drops burrs, and Mint casts pollen across a wider gap. Rivals reassess spending every 0.30 s, using the same slot checks as Pip. Jumping the road edge still costs time even under nectar.
