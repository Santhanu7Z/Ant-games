# Visual calibration (visual-judge)
**Target, named by the owner: It Takes Two, at least as good.** Read `docs/STYLE_GUIDE.md` for how to build it. PASS = every applicable score at least 8, Pip's design 9.

**Yardsticks** (the owner's reference pictures; see docs/handoff/DIRECTION.md)
| I compare | With |
|---|---|
| Characters, costumes, carts | `itt_characters_closeup` |
| Creatures | the frogs in `itt_frog_taxi` |
| Gameplay-camera views, environment | `itt_garden_path` |
| Lighting | all five, including `itt_toy_castle` and `itt_spider_riders` |
| Secondary: backlit plants, sun spectacle | `ref_bugscale_daylight`, `ref_backyard_sunset` |

| Scores | Light | Colour | Material | Form | Depth | Density | Clean | Character | Wow | Craft |
|---|---|---|---|---|---|---|---|---|---|---|
| Characters close-up | 9 | 9 | 10 | 10 | 9 | 8 | 9 | 10 | 9 | 10 |
| Frog taxi | 9 | 9 | 9 | 9 | 9 | 8 | 8 | 9 | 9 | 9 |
| Garden path | 9 | 9 | 9 | 9 | 9 | 9 | 8 | 8 | 9 | 9 |
| Toy castle | 9 | 9 | 9 | 9 | 8 | 8 | 7 | 9 | 8 | 10 |
| Spider riders | 8 | 8 | 8 | 8 | 8 | 8 | 7 | 8 | 8 | 8 |
| *Daylight / sunset (secondary)* | 9 / 10 | 9 / 9 | 9 / 8 | 8 / 8 | 9 / 10 | 9 / 8 | 8 / 7 | 8 / - | 9 / 9 | 7 / 7 |
| **Our build: explore, scavenge** | 3 | 3 | 3 | 3 | 4 | 3 | 4 | 3 | 1 | 2 |
| **Our build: workshop** | 4 | 3 | 3 | 4 | 3 | 3 | 5 | - | 2 | 4 |
| **Our build: grid, race** | 3 | 3 | 2 | 3 | 4 | 3 | 4 | 2 | 1 | 2 |
| **Our build: cinematic frames** | 3 | 3 | 2 | 3 | 4 | 4 | 3 | 3 | 2 | 2 |

Ours also scores 3-4 on identity and 2 on character design. Every current frame FAILS. (Lower Clean marks on some references are capture softness and compression.)

## What the target does (measured, 0-255, at 1280 wide)
| | Luma 5 / 50 / 95 percentile | Saturation median / 90th |
|---|---|---|
| Five target frames | 3-42 / 34-114 / 133-251 | .48-.69 / .70-1.0 |
| Our ten frames (HUD included) | 41-91 / 111-150 / 169-214 | .29-.44 / .48-.55 |

- **The subject owns the light.** In the close-up, faces and knit average luma 75-95 against a wall at 13. In the frog frame, crisp, contrasty skin stands before haze with almost no contrast. Our characters are lit exactly like the dirt behind them.
- **Dark, broken ground.** The garden path averages luma 58 and ours 142. Charcoal Pip (about 60) would vanish on a correct path, so he needs rim light, satin highlights, sunlit patches and a bright scarf.
- **Shadows are drawn shapes.** Leaf patterns on walls, a hard diagonal across the frog ground, one huge curve across the castle. Ours is an even wash with the sun behind the camera at spawn.
- **Warm, not khaki.** Outdoor shade is brown to mauve, never grey-green. True cool blue is for interiors, night and magic.
- **Haze flattens the far layer** almost to silhouette, so the busy middle ground still reads.

`tools/measure.py` reports these figures. They diagnose; they never earn a PASS.

## The tests I run
- **Material:** crop any crafted object at 100%. I must name its material without being told. Smooth game plastic is a 4.
- **Fibre:** yarn, rope and thread show separate strands and a broken, fuzzy outline. A knit texture on a smooth tube fails.
- **Scale:** stitches, tool marks, chips and grain are large for the object, so it reads as hand-sized.
- **True size (owner's rule, automatic FAIL):** 1 unit = 1 cm. Every object must be believable beside a 1.5 cm ant and the same size in every place and shot. Ask for `tools/check_scale.py` output, and compare anything new with Pip in one frame. See `docs/SCALE.md`.
- **Reading:** shrunk to 320 px, I find Pip and his facing at once.
- **Shape:** blurred heavily, the frame still has a clear focus and three depths. An even carpet of anything fails.
- **Identity:** anything mistakable for Hazelight's cast, creatures or places fails: human dolls, blue yarn or red ribbon hair, the plush elephant, saddled frogs, a frog taxi stand, the thorned red root arch. *Watch Pip:* leaf, button and frayed knit together echo one of their leads' leaf-and-button brooch. Keep his button as cord hardware, away from the leaf, and let ant anatomy, clay, scarf tails and staff lead.

## Standard shots (1280x720; cam > look, fov)
I add two unannounced angles per area at player height. Send me coordinates when you move or build a landmark.

**Everyday gameplay (every environment submission):** the real follow camera behind Pip at spawn, on the workshop path and at one place I choose, unposed, against `itt_garden_path`.

**Signature views** (beat the references on at least two criteria)
- S1 First step: `0,1.9,6 > 0,1.6,-10` fov 68, plus the real game camera
- S2 Nest mouth: `-3.6,1.2,-2.6 > -11,1.6,-5` fov 60
- S4 Dandelion hill: `8.6,1.2,14.6 > 18,5.4,6.5` fov 60
- S3 Workshop: `11.5,1.7,-1.5 > 8,1.2,-5.5` fov 50, plus the build screen
- S5 Pond: `-19,1,-10.5 > -26,.6,-20` fov 55
- S6 Ice cream: `-17,1.2,-25 > -25,3.2,-34` fov 55
- S7 Race: race camera at the start and mid-lap, plus `25,1.1,-6.6 > 14,1.2,-9.5` fov 55 with carts on the grid

**Environment:** ground `3,.35,1 > .5,.4,-4` fov 45; looking back `0,1,-8 > -8,3,2` fov 60; four compass turns from home.
**Characters:** black line-up of the eight leads at 100 px; heads-only line-up; each lead from the gameplay camera behind, front three-quarter, face close-up and costume macro; idle, walk and attack; Pip in the world.
**Vehicles:** front and rear three-quarter; wheel and lashing macro; every part option; seated driver; one cart in the world.
**Creatures:** three-quarter; eye and skin macro; rear; beside Pip from his eye height; wind-up, strike, death.
**Cinematic:** first, middle and last frame of each beat, one frame inside each transition, and the handover.

## Do these first (Godot 4.3 Forward+)
**environment-artist** (light lands first; everyone depends on it)
1. Our own large forms, then sun at 15-25 degrees, ahead of spawn and to one side, with off-screen leaf casters throwing shaped shadows. Thin volumetric fog, SSAO, low warm-to-mauve ambient. AgX is not in 4.3: use Filmic or ACES plus a colour-correction LUT.
2. Height-blended dark earth, moss, crushed leaf and grit with mesh stones and plants set into it. This replaces the pale dirt and olive track.
3. Thick, curled leaves with `BACKLIGHT`, in clusters with rest between. Remove every grass spike.

**character-artist**
1. Eight separate sculpts that pass the black line-up before any detail.
2. One finished benchmark: Pip's bust with clay marks, wet deep eyes and a true stranded scarf. Get my PASS on it, then apply the method to the rest.
3. Baked AO and cavity, distinct roughness per material, pushed whole-body poses and brows.

**vehicle-engineer**
1. One macro-quality corner: twig, wheel, axle and lashing with plied thread, sunk knots, bark relief and chipped button edges. Then the whole cart.
2. Wonky, bevelled construction; each option changes the silhouette; dirt and contact at the wheels.

**combat-designer**
1. Richly real, not crafted: wrinkled joints, pits, hairs, wet layered eyes, mottled colour, roughness that varies across the shell.
2. Weight: feet pressing into ground, sagging mass, low lens, Pip beside it for scale.

**cinematic-director**
1. Stage each frame as a pool of light with one pushed pose, darker surroundings and shallow focus; one large prop for scale.
2. A distinct LUT and light shape per era. Small captions, no slab over the subject.

**Everyone:** no floating world labels, boxy signs or blank walls. Send unretouched engine frames, your commit and the exact shoot.sh arguments.
