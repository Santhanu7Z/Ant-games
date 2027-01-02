# vehicle-engineer

## Boat workshop · astra/boat-workshop · base bb16ef8

Win the third plot, follow the B marker to the bark, haul it to Juniper and press V or R3 at her bench. The page also accepts clicks. Arrows or D-pad select a part, Enter or A toggles it, B or Y finishes a seaworthy boat. A hull can launch alone. Bow, stern and drive fittings are optional. The assembly travels in the existing mission dictionary through autosaves, manual slots and checkpoints. Old saves start with empty sockets. A stale picker flag grants no salvage.

The cart bill has priority on recovery. The boat shelf says **On Cart** when no copy is free. The cart shelf says **On Boat** and all suggestions use remaining stock. A cork guard softens hits, a bristle brake tightens turns under braking and the ratchet adds power to a timed stroke. Returning either vehicle's part frees it. Spares and loss calculations protect both builds.

| Find | Yard x, z (cm) | Socket | Why take it |
|---|---:|---|---|
| Willow bark canoe | −20, −11 | Hull | Toughest recovery, deliberate turns |
| Folded iris blade | −47, −24 | Hull | Highest paddle speed, slides through tight lines, longest stun |
| Rush raft | −19, 22 | Hull | Steady under wake chop |
| Wing seed skeg | 40, 14 | Stern | Quicker turn response and less crossflow |
| Rush float | −68, −57 | Bow | Wider safe splashdown window in exchange for drag |
| Quill foil | 62, −32 | Stern | More surge speed and 12% more hang time |

Authoring uses centimetres and PartKit grain maps. The three hulls are 4.92–4.96 cm over their bindings. The [iris blade](https://en.wikipedia.org/wiki/Iris_pseudacorus) can reach 3 cm across, enough for the folded sides. The [reed bed](https://en.wikipedia.org/wiki/Phragmites_australis) supplies cut stem lengths for a bundle. Rebuild with `python3 tools/assets/vehicles/boats.py` and `bash tools/lods/make.sh part_{willow_shell,iris_fold,rush_mat,seed_skeg,rush_float,quill_foil}` under Godot 4.3.

### Reading water

[Wave Race 64](https://en.wikipedia.org/wiki/Wave_Race_64) rewards threading a line through markers. Here the fork cue, jet and rival foam show where to paddle. [Hydro Thunder](https://en.wikipedia.org/wiki/Hydro_Thunder) links speed to shortcuts and jumps. The wheel lift and stepped terraces turn that into a landing challenge. [Wind Waker](https://en.wikipedia.org/wiki/The_Legend_of_Zelda:_The_Wind_Waker) makes direction matter under sail. Here the stream keeps carrying a coasting hull and a dipped blade pivots the stern.

- Steer with A/D or the stick. Hold W or pad A, or release briefly and stroke as the gold meter wraps every 0.72 s. The window is ±0.105 s.
- At the slow edge beyond 7 cm, brake with S or pad B. Release into an inward powered carve for an eddy sling. Follow a wake 3–15 cm behind a rival for extra speed.
- Read the sluice before committing. A rival can cut the rope. Skirt a closed gate, or brake and wait for the surge. On the right, catch the rising paddle. Keep the hull straight and paddle on landing to chain three jumps.
- The first 1,120 cm carry both ants to Vesper. Confirm the rescue to return to the dock. Each competitive bank runs 6,480 cm. The rivals change assemblies and gain pace while animal strike rings widen.

### Verification

Boat occupies the eighth tab on the existing paper shelf. Both modes use the same photographed cards, notes, stat rules and key band. Forward+ software captures checked the shelf and all six finds on a neutral studio floor, plus the live dock, two seats at the web and a racing approach to the sluices. The river captures preceded final refinements to paddle timing, the rescue offset and the beat display. No hardware performance benchmark.

Godot 4.3 at 60 Hz, latest results per suite across runs after fixes, 544 checks passed with zero failures or script errors. Vehicles and campaign 116, bench 35, canals 62, games 39, beds and environment 161, mission 131. Headless logs include dummy mesh diagnostics and two out-of-tree transform diagnostics during campaign teardown. All six loads passed towing and ground checks. Vegetation prefetch reduced from 12 to 8 cm, with identical visible foliage in seven views and a peak of 3,572 blocks in the Beds test. Scale checked 313 models, zero violations and zero unlisted.

On the guided Hard route the bare willow, iris and rush hulls took 359.6, 329.3 and 344.0 seconds respectively. Across nine runs at least one rival stayed within 30 cm downstream for 99.4–100% of frames. These are simulation measurements. Further human playtesting should focus on stroke timing and bank passes.

## Race pack · astra/race-pack-feel · based on fe64a1f

Selected mechanics from d2eae29. The existing six tools, draft, wall banking, jump lift, barrel rolls, PACE 2.3 and CORNER 1.25 remain in place. The 14 cm chase push reaches full strength over another 22 cm. Easy rivals recover toward Medium pace and nerve when trailing and return to the chosen handicap alongside Pip. Bump damage coefficient is 0.5.

Press throttle in the final 0.9 s and hold through GO for a 1.3 s rocket start. Brake while steering on throttle, then release brake at blue (0.45 s) or orange (1.30 s) for 0.9 or 1.6 s of boost. Wheel sparks and the release share a threshold function. Speed lines use CanvasItem drawing. Lens response uses rates 9 and 3, with road vibration muted in flight.

Godot 4.3, 60 Hz, default build and steady driver, all four rivals, no ambush. Run `godot --headless --script tests/dev/race_feel.gd -- --ant-game-test level=1` with levels 0–2. Proximity counts time with at least one unfinished rival within 30 cm along the course. Lead changes count changes of the frontmost cart, excluding the initial grid.

| Difficulty | Proximity | Longest alone | Lead changes | Lap |
|---|---:|---:|---:|---:|
| Easy | 96.2% | 4.2 s | 1 | 171.0 s |
| Medium | 95.5% | 3.6 s | 5 | 172.0 s |
| Hard | 95.5% | 3.4 s | 11 | 175.3 s |

Godot 4.3 passed 203 racing, sabotage and campaign checks plus 71 course and Games checks with zero failures or script errors. Dummy rendering logged null mesh diagnostics. Scale passed for all 307 models.

Hard baseline measured 7.4% proximity and 170.8 s using the same probe. The two-minute target remains open. The five solo course builds take 157–173 s. Increasing global speed would require a separate jump and route calibration pass. Headless checks do not assess the visuals on a laptop.

## Yard finds · astra/yard-finds-expansion · based on b93b483

**Done** — 31 loads, one per catalogue item except Juniper's free thread. Five story exchanges stay with their speakers. The winged seed still requires four plots. The workbench reads Extras and Ties from the catalogue. No save format change.

| Fitting | Mount and effect | Pair |
| --- | --- | --- |
| Cork crumple bar, 1.91 cm | Nose. Reduces head-on damage by 35%, tapering to zero at the sides. Preserves speed in yard glances. | Spring back with a pen spring within 3 cm absorbs 55% head-on. |
| Bristle brake, 1.43 cm | Tail. Adds 38% braking force outside drifts. In the yard press reverse while moving forward. | Leaves the deck open for the ratchet. |
| Zip-tie ratchet, 0.79 cm | Deck. Offsets 45% of uphill grade loss at full throttle and improves uphill acceleration in the yard. | Click and climb with a band drive within 3 cm offsets 70%. A second pawl cannot stack. |

### Map

Coordinates are x, z in cm. The exact pickup list lives in `src/mission/places.gd`.

| Route | Finds |
| --- | --- |
| Starter paths | Twig frame, four buttons, band drive, wrap sail, match frame, bottle cap, spoon and rubber band |
| Pond, web and oak | Leaf hull, feather, spider silk, burr, honey and thread reel |
| East trail, Dandelion Hill and eastern meadow | Windup motor, winged seed, toy wheels, toy brick, bristle brake (279, 242), tube caps and twist tie |
| Picnic trail to southern bricks | Cocktail stick, gum, cork bar (−166, 211), tin lid and coins |
| Patio, garage and northern edging | Paperclips, washers, pencil, pen spring and ratchet (189, −274) |

**Assets** — Run `python3 tools/assets/vehicles/yard_finds.py` with NumPy, then `tools/lods/make.sh`. Six new models including the three loose ties. Only these six were staged for LOD generation. The fitted twig cart measures 4.44 × 2.95 cm. Forward+ Q2 at fixed 60 fps, 1440 × 810 via `tests/dev/yard_finds.gd` shows Pip beside the loose parts and two mounted angles. The ratchet sits above the raised twig crossbar. These views cover the default fitted build, not every manual turn and slide.

**Verification** — Godot 4.3 vehicle and environment suites passed 179 checks. Each site has a flat clearing and at least one 6 cm approach tested with a 2.8 cm wide sweep and ground rays. This checks local access, not automated driving all the way from the bench. Scale passed on 307 models with zero problems or omissions.

**Full run** — Godot 4.3 passed 1,092 checks across 19 suites and the opening mission with zero failures and zero script errors. The headless engine also logged 4,263 null mesh diagnostics from dummy rendering and one outside-tree transform diagnostic. Both messages appeared in the earlier run as well.
## Astra · wall rides and hairpin cuts · astra/race-track-fun

- [Driving guide and measured section times](../../RACE_TRACK_FUN.md). Four 60° curled walls, two raised inside routes and a rising brake-tap roll. Shared physics for rivals, player control remains manual. Rain pools use a lobed contact mask, level bed, wet edges and moving highlights. Same road mesh and material passes.
- Starter comparison with no traffic or pickups saved 3.20 s east and 2.93 s west. The bank collision probe caught a steep outer approach by the east cut. Tapered it to meet the existing walking limit. Maximum 48.11°, all 432 samples match. Scale clean on 301 models. Godot 4.3 passed 1,022 checks in 19 suites with zero failures or script errors. Guided starter won in 174.04 s, throttle-only came last, campaign pigeon checks passed. Headless logs retained the previous 4,263 dummy mesh errors and one off-tree transform diagnostic.
- Q2 Forward+ 768×432 staged race captures, before the final outer edge taper and trick addition. Water frames at 216 and 218 cm, right wall at 387 cm and inside route at 952 cm. 1,546 / 1,441 / 920 / 1,865 draws respectively, distinct cameras and no matched delta this revision. No new surfaces. Reduced quality silent side capture at 20 fps shows the roll and one landing award. Foreground flowers briefly obscure the approach. Hardware feel and clip comparison remain unverified because the reference host denied access.

## Astra · astra/race-track-fun · based on 05e0fd8

- [Spring bark grand prix](../../RACE_TRACK_FUN.md) adds four split-lane water and resin jumps, a narrow inside bark cut, draft passes, rival route choices, a moving chase lens and pooled landing feedback. All terrain uses the existing road chunks. No new assets or changes to ambush timing.
- Guided starter won in 178.01 s with four clean landings and no falls. Throttle alone placed fifth. Godot 4.3 racing passed 46 checks. Scale passed all 301 models with zero unlisted. Full Godot 4.3 suite passed 1,012 checks across 19 suites with zero failures and zero script errors. Headless output included 4,263 dummy null-mesh diagnostics and one previously observed off-tree transform error.
- Forward+ Q2 on llvmpipe at 960 × 540. Matched grid before and after 1,701 → 1,701 draws. Paused ramp at 205 cm with shared material vs striped material 1,442 → 1,442 (+0). Counts exclude any guarantee about transient particle bursts or GPU frame time.
- Staged approaches using race_shots and live simulation. At 218 and 1,085 cm Pip was airborne over water and resin. At 1,645 cm the bark line was visible beside two rivals. No obvious road clipping in the chosen frames. Water glare and a foreground sail in the resin angle limit visibility. The 50 cm side angle was obstructed by a bottle cap. No hardware motion review.
- The claim tool wrote c2773a6 on integration before its push target was discovered. Leave that claim to go stale under the no-push instruction. All game work is on the feature branch.

## Astra · race forage · astra/race-sabotages from 7b7afd5

- **Done** — [Six finds, draw bands and controls](../../RACE_SABOTAGE_DESIGN.md). One slot per racer, 19 parcels with independent four-second refills. F or B spends the find. Shift or LB drops a burr behind. The burr card repeats the rear modifier. Flint and hoverfly alerts take priority over road traps and appear together when both threaten the same lane. Both Pip and rivals receive this warning. Shared physics, rival tactics and pigeon lockout. The permanent gum gates still use the approved stretched wad.
- **Tests** — Godot 4.3 headless ran 888 checks across 17 suites, including 96 sabotage checks. Zero failures and zero script errors. Dummy renderer logged 3,791 null mesh diagnostics. After switching branches, refresh stale Godot model imports if a source checksum differs. The Moss test passed unchanged after reimport. Scale checked 292 models, zero problems and zero unlisted.
- **Visuals** — Forward+ quality 2 lineup, parcel and active pollen / hoverfly captures via `tests/dev/forage_shots.gd` with `--fixed-fps 60`. Corrected the staged comb height. No obvious clipping at these angles. Local PNGs stay in build/forage.
- **Cost and follow-up** — The matched yard parcel shot added 3 draw calls (1,741 to 1,744). The isolated 320 × 180 race profile with identical carts added 3 for visible effects (678 to 681). Repeated toggles held buffers at 177,627,766 bytes and textures at 76,596,032 bytes. All six new meshes together added 969,468 buffer bytes and no texture bytes in a separate load probe. These are software Vulkan measurements. Verify frame times on hardware and playtest the warning windows with a controller.


## 29 December · Claude · Pigeon and vehicles round 4
**Pigeon and Round 4 closed by the owner, 29 Dec 2026.** Not every item has a blind PASS: bottle cap and honeycomb passed in round 18; Onyx's cart, Ember's cart, the pigeon, the pencil and the maple key are approved by the owner; the race view is left as it is and has not passed. Every round below used a new `visual-judge` that saw no earlier scores. 8 on every criterion is a pass. "7/8" means as rendered / with the wider garden (hedges, fence, lawn, planters) set aside.

**Owner's exception:** an item whose only faults are in the garden team's scenery counts as a PASS. The real score is still shown.

**Second exception (owner, 29 Dec 2026):** the race view is left as it is for now. If the only fault left on the chase set is that it feels parked, or shows only one rival nearby, it counts as a PASS, with the real score still shown. Do not change rival pace or spacing for this.

**Approved by the owner (29 Dec 2026), at `4a58a28`:** Onyx's cart, Ember's cart and the pigeon. This is the owner's approval, not a judge PASS; the judges' scores stay in the tables. Do not rework them unless the owner asks. The pencil and maple key were approved the same way at `479d7eb`.

**Judges disagree with each other.** Unchanged work moved 1 or 2 points between rounds, and items that passed later failed almost untouched. Read the trend, not one round.

### Pigeon (mid-dive 0.9 s, peck 1.75 s, full wing from a free camera; three scores in that order)
| Round | light | colour | materials | form | comp. | density | clean | appeal | wow | identity | craft | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 `29ecc7f` | 6 6 6 | 6 6 5 | 6 6 5 | 6 6 5 | 7 7 6 | 5 5 5 | 5 5 5 | 6 6 4 | 7 7 6 | 7 7 7 | 6 6 5 | fail |
| 2 `b207f3c` | 7 7 7 | 7 7 7 | 6 6 6 | 7 6 7 | 8 8 8 | 7 8 7 | 6 5 6 | 7 7 7 | 8 8 7 | 8 8 8 | 7 6 6 | fail |
| 3 `5a951c9` | 7/8 7 7 | 7/8 7 7 | 6 6 6 | 6 6 6 | 8 7 8 | 7/8 7/8 6/7 | 6 6 6 | 7 6 7 | 7 7 7 | 8 8 8 | 6 6 6 | fail |
| 4 `829b0a1` | 8 8 8 | 8 8 8 | 7/8 all | 6/7 all | 8 8 7/8 | 7/8 7/8 6/8 | 8 7 7 | 8 8 7 | 8 8 7 | 8 8 8 | 7/8 all | fail |
| 5 `87a3b57` | 8 8 8 | 8 8 8 | 7/8 6/7 8 | 6/8 6/7 7/8 | 8 9 8 | 7/8 all | 8 7 8 | 8 8 8 | 8 9 8 | 8 8 8 | 8 8 8 | **mid-dive and full wing PASS (exception)**, peck fail |
| 6 `3c5ad99` | 7/8 7 8 | 7/8 7 7 | 6/7 6 6/7 | 6/7 5 6/7 | 8 7 8 | 6/8 all | 6 5 6 | 7 5 7 | 7 6 7 | 8 8 8 | 7 6 7 | fail |
| 7 `90ad51b` | 7/8 7 7/8 | 7 7 7 | 6/7 all | 6/7 6/7 7 | 8 8 8 | 7/8 all | 7 6 7 | 8 7 7 | 8 8 7 | 8 8 7/8 | 7 7 6/7 | fail |
| 8 `fa5b53b` | 8 8 8 | 8 8 8 | 7 7/8 7 | 7 7 7/8 | 8 8 8 | 7/8 all | 7 7 7 | 8 8 8 | 8 8 8 | 8 8 8 | 7 7 7 | fail, 7s only |
| 9 `e7a2034` | 8 8 8 | 8 8 8 | 7 6 7 | 7/8 6/7 8 | 8 8 8 | 7/8 all | 7 7 7 | 8 7 8 | 8 8 8 | 8 8 8 | 7 7 7 | fail |
| 10 `629b903` | 8 8 8 | 8 8 8 | 6/8 6/7 7/8 | 6/8 6/7 7/8 | 8 8 8 | 7/8 all | 8 7 7 | 8 7 7 | 8 8 8 | 8 8 8 | 7/8 6/7 7/8 | **mid-dive PASS (exception)**, others fail on the eyelid and wing-edge cards |
| 11 `c9201e8` | 8 8 8 | 8 8 8 | 7 7/8 7 | 6/7 6/8 7/8 | 8 8 7 | 7/8 8 7/8 | 7 7 7 | 7 7 8 | 8 8 7 | 8 8 8 | 8 8 8 | fail: chin, top of the shank, tail feathers, gap at the inner wing |
| 12 `aadf3de` | 8 8 7/8 | 8 8 8 | 7/8 7 7/8 | 7 6/7 7 | 8 8 8 | 7/8 8 7/8 | 8 7 7 | 8 8 8 | 8 8 7 | 8 8 8 | 7/8 7 7 | fail: tuft at the wrist, mouth corner, near leg |
| 13 `d2edb8f` | 7/8 7 8 | 7/8 7/8 8 | 7/8 all | 6/7 all | 8 8 8 | 7/8 7/8 6/8 | 6/7 7 7 | 7 7 7 | 8 8 7 | 8 8 8 | 7/8 all | fail: chin flap, short standing legs, ragged flank |
| 14 `a79e27d` | 8 8 7 | 8 8 8 | 7/8 6/8 8 | 6/7 6/7 7 | 8 7 8 | 7/8 all | 8 8 7 | 8 8 8 | 8 8 7 | 8 8 8 | 7/8 7/8 8 | fail: bill joins the face too squarely, arch behind the crown, thick toes |
| 15 `125cacb` | 8 8 7 | 8 8 8 | 7/8 7 8 | 7 6 7 | 8 8 7/8 | 7/8 all | 7 7 7 | 8 7 8 | 8 8 7 | 8 8 8 | 8 8 8 | fail: straight wing root, tan scrap at the armpit, narrow breast, far eye proud |
| 16 `d3237a6` | 8 8 7 | 8 8 8 | 6/8 6/8 7/8 | 6/7 6/7 7 | 8 8 7 | 7/8 all | 8 7 7 | 8 8 7 | 8 9 7 | 8 8 8 | 7/8 all | fail: wing root still squared, mouth corner, black bars read as holes, blunt brow |
| 17 `58ab993` | 8 8 7 | 8 8 7/8 | 7/8 all | 7 7/8 7 | 8 8 8 | 7/8 all | 7 7 7 | 7 7 7 | 8 8 7 | 8 8 8 | 8 8 8 | fail: bill base and gape, breast, bare strip at the wing; peck feet, grip on the ant, straight paving edge |
| 18 `b407a0a` | 7/8 8 7 | 7/8 all | 6/7 7/8 6/7 | 6/7 all | 8 9 7 | 7/8 7/8 6/8 | 7 7 7 | 7 8 7 | 7/8 8 7 | 8 8 8 | 8 8 7 | fail: breast too slim, bill cushions like pebbles, boxy brow, ruler-clean tail band, thighs |
| 19 `4a58a28` | 8 8 8 | 8 8 8 | 7/8 7/8 8 | 6/8 6/7 7/8 | 8 9 8 | 7/8 8 7/8 | 7/8 7 7 | 8 7 8 | 8 9 8 | 8 8 8 | 8 8 8 | mid-dive **PASS** by the garden exception; peck and full wing fail on the corner of the mouth, peck also on the feet. **Approved by the owner** |

### Vehicles (light, colour, materials, form, composition, density, clean, identity, craft)
| Round | Chase (+ wow) | Bottle cap | Pencil | Maple key | Honey | Onyx | Ember |
|---|---|---|---|---|---|---|---|
| 1 `b207f3c` | 8 7 7 6 7 7 6 8 7, 7 | 7 8 7 8 8 8 7 8 7 | 8 8 8 8 8 8 8 8 7 | 8 8 8 8 8 8 7 8 8 | 7 7 5 5 7 7 6 8 5 | 8 7 7 8 8 8 7 8 7 | 8 8 7 8 8 8 8 8 7 |
| 2 `5a951c9` | 8 7/8 7 6/8 7 7 7 8 8, 7 | 8 8 8 7 8 8 8 8 8 | 8 8 7 7 8 8 8 8 7 | 8 8 7 8 8 8 8 8 8 | 7 8 7 8 8 8 7 8 7 | 7 8 8 7/8 8 7/8 7 8 8 | 8 8 8 7/8 8 7/8 8 8 7 |
| 4 `829b0a1` | 8 8 7/8 6/8 6/8 8 5/7 8 8, 6/7 | **PASS** | 6 8 7 8 8 8 4 8 8 | 8 8 7 8 8 8 7 8 8 | 8 8 7 8 8 8 8 8 7 | 8 7 7 7/8 8 8 8 9 8 | **PASS (exception)** |
| 6 `3c5ad99` | 8 7/8 7 6/8 7 8 6/7 8 8, 7 | 7 8 7 8 8 8 7 8 8 | 7 8 7 7 8 8 6 8 7 | 8 8 8 7 8 8 7 8 8 | **PASS** | 7 7 7 7/8 8 8 7 9 8 | 7 8 8 7/8 8 8 8 9 8 |
| 7 `90ad51b` | 8 7/8 7/8 5/8 7 7/8 6/7 8 8, 6/7 | 8 8 7 8 8 8 7 8 7 | 8 8 7 8 8 8 7 8 8 | 8 8 7 8 7 8 8 8 8 | 8 7 7 7 8 8 8 8 7 | 7 7 7 7 7 8 7 8 8 | 8 8 7 8 7/8 8 7 8 8 |
| 8 `fa5b53b` | 8 7/8 7 6/8 7 8 7 8 8, 7 | 8 8 7 8 8 7/8 8 8 8 | 8 8 7 7 8 8 7 8 8 | 8 8 7 7 8 8 8 8 8 | 8 7 7 8 8 8 7 8 7 | **PASS (exception)** 8 8 8 7/8 8 8 8 9 9 | **PASS (exception)** 8 8 8 7/8 8 8 8 8 8 |
| 9 `e7a2034` | 7 7/8 6/8 5/8 8 7/8 6/7 9 8, 6/7 | 7 7 7 7 8 8 8 8 7 | 7 8 7 8 8 8 7 8 8 | 7 8 7 7 8 8 7 9 8 | **PASS** | 7 7 8 7/8 8 8 7 9 8 | 7 8 8 7/8 7 8 7 9 8 |
| 10 `629b903` | 8 7/8 6/8 6/8 7 8 7 8 8, 7 | 8 8 7 7 8 8 8 8 7 | **PASS** | 8 8 7 7 8 8 7 8 8 | 8 7 7 8 8 8 7 8 8 | 7 7 7 7 8 8 7 8 8 | 7 8 7 7 8 8 8 8 8 |
| 11 `c9201e8` | 8 8 7/8 6/8 8 8 7 9 8, 7 | 7 7 7 7 8 8 8 8 7 | 8 8 8 8 8 8 7 8 8 | 8 8 7 7 8 8 7 8 8 | 8 8 8 8 8 8 7 8 8 | 7 7 7 7/8 8 8 7 9 8 | 8 7 7/8 7/8 8 8 7 9 8 |
| 12 `aadf3de` | 8 8 7/8 6/7 8 8 7/8 9 8, 7 | 7 8 8 7 8 8 8 8 8 | **PASS** | 8 8 7 8 8 8 7 8 8 | 8 8 8 7 8 8 7 8 8 | 8 8 7/8 7 8 8 8 9 8 | 8 8 7 8 8 8 8 9 8 |
| 13 `d2edb8f` | 8 7/8 7/8 6/8 8 8 7 9 8, 7/8 | 7 8 7 8 8 8 8 8 8 | 8 8 8 8 8 8 7 8 8 | 8 8 7 8 8 8 7 8 8 | **PASS** | 7 8 7/8 7/8 8 8 8 9 8 | 8 8 7 7/8 8 8 8 8 7 |
| 14 `a79e27d` | 8 8 7/8 6/8 8 8 7 9 8, 7 | 7 7 7 8 8 8 8 8 7 | 8 8 7 8 8 8 8 8 7 | 8 7 8 7 8 8 8 9 8 | 8 8 8 7 8 8 7 8 8 | 8 8 7/8 7/8 8 8 8 9 8: **PASS** by the owner's exception | 8 7 7 7/8 8 8 8 9 8 |
| 15 `125cacb` | 8 7/8 6/8 6/8 8 8 7 9 8, 7 | 8 8 7 8 8 8 8 8 8 | 7 8 7 7 8 8 7 8 8 | 8 8 9 8 8 8 8 8 9: **PASS** | 8 8 7 7 8 8 8 8 7 | 8 8 7 7/8 8 8 7 9 8 | 8 8 7/8 7/8 8 8 8 9 9: **PASS** by the owner's exception |
| 16 `d3237a6` | 8 8 7/8 5/8 7 7/8 7 8 8, 6/7 | 8 8 7 7 8 8 7 8 7 | 7 8 7 7 8 8 8 8 7 | 8 8 9 8 8 8 8 8 8: **PASS** | 8 8 7 6 8 8 7 8 7 | 7 8 7/8 7/8 8 8 8 9 8 | 8 8 7/8 7/8 8 8 7 9 8 |
| 17 `58ab993` | 8 7/8 7/8 5/8 8 7/8 6/7 8 8, 6/7 | 8 8 7 8 8 8 7 8 8 | 7 8 7 8 8 8 6 8 7 | 8 8 9 8 8 8 8 8 9: **PASS** | 8 8 7 7 8 8 7 8 7 | 8 8 7 7/8 8 8 7 9 8 | 8 8 8 7/8 8 8 8 9 8: **PASS** by the owner's exception |
| 18 `b407a0a` | 8 7/8 6/8 5/8 7/8 8 7 9 7/8, 6/7 | 8 8 9 8 8 8 8 8 8: **PASS** | 7 8 7 8 8 8 7 8 8 | 8 8 8 8 8 8 7 9 9 | 8 9 9 8 8 8 8 8 8: **PASS** | 8 8 7/8 7/8 8 8 8 9 9: **PASS** by the owner's exception | 8 8 7/8 7/8 8 8 8 9 9: **PASS** by the owner's exception |
| 19 `4a58a28` | not judged | not judged | 7 8 8 8 8 7/8 7 8 8 | 7 8 8 7 6 7/8 7 8 8 | not judged | not judged. **Approved by the owner** | 8 8 8 8 8 7/8 7 8 8: fail, winding key off its hole. **Approved by the owner** |
| 20 `66f84ea` | not judged | not judged | 8 8 7 8 8 8 7 8 7 | 8 8 7 8 8 8 7 8 7 | not judged | not judged | not judged |
| 21 `479d7eb` | not judged | not judged | not judged | 7 7 7 7 6 6 7 8 8: mostly the bare path and the high camera; also seeds like wound cord, flat far wing | not judged | not judged | not judged |

Rounds 3 and 5 judged the pigeon only. **Silhouette row:** PASS in rounds 1, 2 and 4. Round 12 FAIL on Vale only (6: the feather was edge-on and looked like a pole); turned since, and the row **PASSED** in round 13. Render it with `tools/shoot.sh node=res://tests/dev/cart_lineup.gd set=mode:outlines cam=0,3,60 look=0,3,0 fov=24`.


### Done
- Bird at true size: 67 cm span, 33 cm bill to tail (it was 54 and 20). About 8300 modelled feathers, some 610k triangles; the owner allows it.
- Mouth corner: the owner spotted a gap. The jaw now hinges at the corner of the mouth, with a pocket of flesh (`gape()` in `pigeon.py`).
- Eyes seated in the skin with a fleshy rim (`eye_rings()`), neck of overlapping hackles, feet turned flat to the road with their own contact shadows (`_plant()`), far wing lowered toward the lens, warm bounce light on the shaded side.
- Race camera: cart in the left third, warm ambient, strong small contact shadows. This is set in `race_camera.gd`, not in the shared atmosphere.
- Parts: stamped brass keys, fine wear on the motor tins, steel cap rim, papery maple wing with a husk, darker honey, chipped pencil.

### Still open
1. Chase view: judges want a second rival close by (rival pace, a design choice), Pip more readable behind the motor, and better hedges and fence (environment-artist).
2. Maple husk and wing read as clay and thin wood; bottle cap flutes as thick plastic.
3. Bird: finer scales on the toes, softer join between bill and face.

### How to capture
- Bird: `tools/race_shots.sh race=1 pigeon=1 at=0.9,1.25,1.75 --yard-quality=2`; full wing adds a free camera, view `36,-5,22>0,4,0>68`.
- Chase: `tools/race_shots.sh race=1 driver=mint at=9,13,17,19 --yard-quality=2`. `driver=mint` holds Pip in mid-pack. The default driver leads alone, with no rivals in view, so these are staged to show traffic.
- Finds and rivals: `tools/course_stills.sh finds=bottle_cap,pencil yaw=-0.6 …` or `who=onyx driver=0 …`. At most two finds a run, or it times out.
- Import after every model or texture build, before rendering.

### Pigeon traps
- `reset_bone_poses()` must come before every `metarigAction_004` seek, or bone offsets add up. Godot drops tracks that do not change.
- The clip's keys are offsets from the rest pose; played raw, the bird collapses to a point.
- Licence is CC0 1.0, recorded in `docs/CREDITS.md`. Leave that entry as it is.

## State
- Astra, astra/cart-physics from 1042214. Axle span and mass distribution now affect weight transfer, steering and launch. Broken knots shudder for 0.20 s before the legality check. Lost supports leave directional sag, drag and pull. RaceSim still owns mass sharing and lance damage. CartBody uses that blow for lateral kick and spin. Low bouncing debris can hit trailing carts, with a 0.35 s cooldown.
- CartVisual reads the race driver index for extra spin, droop, compression and knot motion. Cart still supplies rolling distance and Race supplies slope, steering, dive and roll. Keep these paths separate to avoid doubling motion.
- Godot 4.3 headless, complete vehicles and racing suites at 60 Hz, zero failures or script errors. Guided starter first at 179.35 s, throttle alone fifth at 242.65 s. Repeated guided finish state matched exactly. Headless visual transform smoke check passed. In-game visual review remains open.
- Astra, Dec 26: nectar goes to the first cart across the gate within each tick. Contact pushes now trigger gum and nectar too. Both regressions failed before the fix and pass now. Guided starter finishes first in 29.94 s, throttle alone fifth in 54.53 s at 60 Hz.
- Claude completed a second pass on the buttons, sail, lashings and cocktail stick through 1f7a31d. Keep the detailed mast. The next step is to render round 2 for the judge.
Vehicles are built from junk: catalogue, assembly rules, statistics, simulation, rival builds, wind, sail, damage and shedding all work, at true centimetre sizes. All tests pass.
- Astra: debris moved into RaceSim (`src/vehicles/debris.gd`), lapped traffic and finish contacts, steering damping, cap rolling resistance, `Assembly.random` respects owned lashings, `tests/suites/racing.gd`. Keep these.
- Claude since then: first-cart mast is now `cocktail_stick` (thin, tall); the pencil stands point up and is the heavy mast or the lance. `axle_tail` on every base but the spoon is a rear fork for one `bottle_cap`; the cap can also be a seat tub. `tube_cap` replaced the old "Cap". Pip starts from the middle row.
- Balance: Onyx blocks in spells, not for ever. Rivals lower the sail at their pace (before, Mint ignored it). First bumps off the line do no damage; wheels hold 2.2 times better than knotted parts. A careful driver wins by several seconds, a weaving one just wins, throttle alone comes last.
- The band drive now runs backwards from the stub, clear of the seated driver. `CartVisual.add_controls()` adds a tiller and footrest at character-artist's hand and foot points (tiller bar x +-0.15, y 0.28, z -0.33 from the seat; soles y 0.13, z -0.54).
- The matchstick base uses 4.5 cm matches.

## Merge together, not alone
The course centre moved from (18, -18) to (20, -19.5) so that the road clears the workshop. `race_course.gd` has it here; `layout.gd` (TRACK_CENTER, TRACK_HALF 4.6) is on `agent/environment-artist`, and GRID (20, 0, -9.5), in `src/mission/places.gd`, is on `agent/mission-designer`. The lead merges the three branches at once and updates ARCHITECTURE.md. Approved by the lead.

## Judge
**Spoon cart: PASS in round 2** (3966a5b; 8 or 9 on everything). It is the quality mark for every other part. Keep: button wheels with bored rope holes, handle repair, thread-reel motor, match, sail patch, rope, translucent spoon edge. Best angle: `cam=20.4,2.0,-14.4 look=16.4,2.4,-8.6 fov=56` with the cart at (16,0,-8.3), yaw -1.2.
**Round 3 (a031a10): PASS** seated Pip, start grid, Vale's build, Mint's build. **FAIL** race camera, Onyx's build, Ember's build. No size faults. Scores colour/materials/form/composition/clean/identity/craft: seated 8 8 8 8 8 9 9; grid 8 8 8 8 8 9 9; chase 8 8 8 4-6 5-7 9 8; Vale 8 8 8 - 8 9 8; Mint 8 9 8 - 8 9 9; Ember 8 7 7 - 8 9 7; Onyx 8 7 6 - 7 9 7.
Required, and what was done since:
1. Race camera: rivals out of the way, never inside a cart; Pip visible and about an eighth of frame height; his cart the clearest thing; next bend in view; wheels clear of the fence. Done: camera follows the road from above (`race_camera.gd`), `clear_view()` fades carts in front of him or at the lens, motor moved down and back (`deck_rear` of the spoon), kerb moved out to 4.6 and `Course.WALL` in to 3.2.
2. Bottle cap: 21 even flutes, rolled metal edge, crisp chips. Done (`cap_wheel`).
3. Pencil: scalloped paint edge, grain, flat sides, stamp, tooth marks. Done (`stub`).
4. Maple key: papery, veined, light through it (`samara`). Honey: sagging, glossy (`honey_dab`). Done.
Do not lose: arch and banner, button start line, stone-edged track, Vale's leaf hull and feather, Mint's lashed twigs and burr, wind-up key motor, tyres.
Rival paces 5.00, 5.05, 4.46, 4.20. The kerb must drag (0.013 in `cart_body.gd`) or a cart leaning on it all the way round wins.
Painted bands need separate skins or `generate_lods=false`, or the engine's distant versions smear them.

Parts now come loose from repeated hits only (`WORK` 0.8 in `cart_body.gd`). All vehicle and track meshes are in `docs/scale.json`.

## For character-artist
Nothing to change: the seated pose, fists and cape look right in the cart. The rivals' own models are still needed; Ember's stands in for all four.

## Next
1. Finish round 4: see "Still open" at the top, then one more blind round.
2. For environment-artist: a moss cushion near (33.5, 0, -11) lies in the outer edge of the track; carts lean into it at 17 s.
3. Check that each rival's fists meet the bar and pegs once their own models exist (`seat_points()`).
4. Set 2 towards 40 finds. Tell mission-designer each new id.
`chassis_twig` is 92k triangles; the owner prefers quality over savings, so leave it.

## Traps
- A script error in a headless script leaves Godot running for ever: use `timeout`.
- Shapes are drawn at 1 unit = 1.5 cm (`kit.UNIT`), exported at true size.
- `tests/run_tests.gd` steers bang-bang to lane 0. One run is chaotic: when tuning, test several start positions, not one.
- Mission QA: dropped cargo can return on reload; mission-designer should save after `Mishaps._send_home`.

## Tools
`tools/assets/vehicles/build_junk.py`, `build_parts.py`, `build_track.py [id ...]`; `tests/dev/cart_lineup.gd` for looking at vehicles.

**Shadow gap, for the environment team:** `atmosphere.gd` sets the sun's `shadow_normal_bias` to 2.4, which draws every shadow a little away from its object. 0.7 with `shadow_bias` 0.03 closed it slightly in a trial on finds. Not changed here.

**The pencil and Ember's cart share one model** (`part_pencil.glb`). Ember's cart is approved, so ask the owner before changing the pencil. Round 20 asks for a metal ferrule, thicker paint edges, and fixed crumbs by the rubber.
