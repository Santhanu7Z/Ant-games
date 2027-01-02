# The outer gardens

The playable enclosure grows from 760 × 760 cm to 1,240 × 1,000 cm, or 57.76 to 124 square metres before obstacles. The north edge stays at −380. East and west reach ±620 and the south reaches 620. The former boundaries on those three sides open onto the new land. The ten campaign holdings and the race spline stay separate from these addresses.

Open the map and press Space for the whole yard. A coloured dot marks each counter. Approach from the square and use the normal interaction key to ask about a local custom or the road onward. Counters offer no items or transactions yet.

| Home | Square (x, z) in cm | Shop | How the community uses the place |
|---|---|---|---|
| Leafcutters, Oak Commons | −210, −204 | The Cutting Table | Beneath the Great Oak, carriers bring bound leaves to Sorrel’s cutting bench. |
| Weavers, High Hem | −500, −165 | The Selvedge | A grape trellis shelters the trade court. Hanging pods, spools and sagging cords put useful space overhead. |
| Carpenters, Deckworks | 500, −165 | The Dovetail | Human decking provides timber and shelter. Plank seams cross a shared measuring floor, with exposed joinery on the shop. |
| Fire ants, Highwater | −500, 205 | The Dry Store | Raised refuges beside the radish beds remember the flood. Old waterlines climb the posts. |
| Trap-jaws, Gravel Run | 500, 205 | The Second Bell | Stone seating faces an open duelling ring. Four memorial stones stand to one side for Mint’s sisters. |
| Bees, Suncomb | 0, 535 | The Wax Window | At the far turn, daisies lead into a hexagonal court. Bees fly above the walkers and directions are posted at the comb. |

## Design and verification

The historical details come from [the yard lore](LORE.md) and [story](STORY.md). The [art bible](ART_BIBLE.md) and [centimetre scale](SCALE.md) inform the contrast between human crop rows and insect construction. A grape is about as long as Pip. The vine supports rise 94 cm and each deck plank is 12 cm wide.

The outer roads share one shader function across the chart and lawn. DistrictPlan supplies locations to placement, map pins, prompts and residents. Residents load within 48 cm of a counter. Crop rows and squares use the existing spatial batches. No new imported models are required.

A source check sampled the 49 Catmull–Rom spans at 100 intervals each. Oak Commons is approximately 84.8 cm from the nearest centreline sample. The remaining squares are outside the former enclosure.

## Integration audit

The three incoming tips were ba1f28b, a7bb33b and 9fdfa7a, all present on the updated integration tip c970b08 above fe64a1f. The film reuse logic and chart compression and deferred loading remain intact. The driving line still measures 3,528.0 cm. The course test keeps its original 380 cm footprint check and tests the three expanded boundaries separately from the patio. The chart test projects all six counters back to world coordinates through the shader uniforms. In the rendered overview the markers line up, but the outer fields still have a conspicuous rectangular join with the original painting.

### Streaming

High attempts 28,000 placements. Road, field and square exclusions leave 11,385 actual plants in 799 streamable blocks plus 3,489 construction pieces in 98 blocks. These are CPU-side totals. The GPU holds a changing subset. Each radish row shares the same ridge, shoulder and pair of convex shapes. GardenCraft already shares primitive meshes across the districts. Coalescing the oak's non-shadowing forks and sprigs keeps the same transforms, tints and 60 cm LOD cells. Wider batches for tiny moss and soil retain their minimum viewing distances. High batches the near and far meadow on the same 52 cm grid, with separate 40 cm detail and 64 cm bloom cells. Oak moss uses 32 cm cells. No plant placements were removed.

Unique MultiMesh resources held, excluding queued deletions and counting shadows once. Medium uses the two-frame beds suite. High uses a six-frame camera sweep with the pond's secondary eye cleared. These are snapshots, not Vulkan allocation counts.

| Camera | Medium | High | Districts within High |
|---|---:|---:|---:|
| Home | 2732 | 2996 | 0 |
| Oak Commons | 2344 | 2241 | 5 |
| High Hem | 1592 | 1595 | 72 |
| Deckworks | 1559 | 1533 | 66 |
| Highwater | 1591 | 1552 | 77 |
| Gravel Run | 1564 | 1532 | 65 |
| Suncomb | 1524 | 1535 | 88 |
| Grapes | — | 1524 | 67 |
| Radishes | — | 1507 | 70 |
| Home on return | — | 3025 | 0 |

Medium also held 2,393 at the oak approach, 2,126 above the yard and 2,154 / 2,435 / 2,128 / 2,145 around the four quarter-lap samples. High home started at 4,253 before tuning and held 4,282 on return.

### Blind art review — open

All 21 frames failed the minimum of 8 in every applicable column. The square captures are from the merged yard before the last batching changes. Godot 4.3 Forward+, High, software Vulkan, 768 × 432. A separate judge compared these against approved Pip and the art and style guides. Each row scores lighting, colour, materials, form, composition, density, cleanliness, appeal, wow, identity and craft. Named-character design did not apply. A dash means appeal was inapplicable.

| View | Light | Colour | Mat. | Form | Comp. | Density | Clean | Appeal | Wow | ID | Craft |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Oak Commons approach | 5 | 5 | 5 | 4 | 5 | 5 | 6 | 5 | 4 | 6 | 5 |
| Oak Commons counter | 4 | 5 | 3 | 3 | 4 | 3 | 6 | 5 | 3 | 5 | 3 |
| Oak Commons night | 3 | 4 | 4 | 4 | 5 | 4 | 5 | 4 | 3 | 5 | 4 |
| High Hem approach | 4 | 4 | 4 | 4 | 4 | 4 | 5 | 4 | 4 | 6 | 4 |
| High Hem counter | 4 | 5 | 3 | 3 | 4 | 3 | 5 | 5 | 3 | 5 | 3 |
| High Hem night | 4 | 5 | 4 | 4 | 5 | 4 | 6 | 5 | 4 | 6 | 4 |
| Deckworks approach | 4 | 4 | 3 | 3 | 5 | 3 | 5 | 5 | 3 | 4 | 3 |
| Deckworks counter | 4 | 4 | 3 | 3 | 4 | 3 | 6 | 6 | 3 | 4 | 3 |
| Deckworks night | 3 | 4 | 3 | 3 | 5 | 3 | 5 | 4 | 3 | 4 | 3 |
| Highwater approach | 4 | 5 | 4 | 5 | 6 | 4 | 3 | 4 | 4 | 6 | 4 |
| Highwater counter | 4 | 5 | 3 | 3 | 4 | 3 | 2 | 5 | 3 | 5 | 3 |
| Highwater night | 3 | 5 | 4 | 5 | 5 | 4 | 3 | 4 | 4 | 6 | 4 |
| Gravel Run approach | 4 | 4 | 4 | 4 | 3 | 4 | 4 | 4 | 3 | 5 | 4 |
| Gravel Run counter | 4 | 5 | 3 | 3 | 4 | 3 | 5 | 5 | 3 | 5 | 3 |
| Gravel Run night | 3 | 4 | 3 | 4 | 5 | 4 | 4 | 4 | 3 | 5 | 3 |
| Suncomb approach | 5 | 5 | 3 | 3 | 5 | 4 | 5 | 2 | 3 | 5 | 3 |
| Suncomb counter | 4 | 5 | 3 | 3 | 4 | 3 | 6 | — | 3 | 5 | 3 |
| Suncomb night | 3 | 4 | 3 | 3 | 4 | 3 | 5 | 2 | 3 | 5 | 3 |
| Radishes | 4 | 4 | 3 | 3 | 4 | 3 | 4 | — | 3 | 3 | 3 |
| Grapes | 4 | 5 | 3 | 3 | 5 | 4 | 5 | — | 4 | 4 | 3 |
| Deck | 3 | 3 | 2 | 2 | 3 | 2 | 5 | — | 2 | 2 | 2 |

Keep the existing layered hut roofs, lanterns, post silhouettes, distant fruit masses and broad paths as layout guides. The four towns at x = ±500 read as a grid on the chart. At eye level the stronger giveaway is the same central counter, paired guards and symmetrical plaza. Change the approach axes and working spaces before moving distant markers.

1. Rebuild the stalls as local workplaces. Model actual cuts, joints, lashings and tools. Give Oak Commons a worn cutting surface, High Hem twisted silk and a weave frame, Deckworks dovetailed benches, Highwater fitted roof trim and a visible sign, and Gravel Run a suspended bell. Ground the floating rubble at Highwater. Light the keeper and the route at night.
2. Replace the deck slab and posts with weathered planks, joists, nails and light through gaps. Give Suncomb connected wax walls, honey depth, a staffed window and recognisable bees with legs, faces and veined wings.
3. Sculpt lobed radish leaves with rootlets and pale shoulders in crumbly mounds. Give the grapevine serrated leaves, curling stems and less regular bunches. Reuse small modules across rows and generate the project's .glb and .bin LODs for new hero models.

### Godot 4.3 verification

The full integration run at c970b08 plus the changes above passed 1,385 checks in 25 suites with zero failures and zero script errors. These include 31 beds, 132 environment, 69 yard map, 33 director, 125 mission, 65 racing, 43 course, 49 campaign and 32 cinematic checks. The longest measured loading step was 1,344 ms against the unchanged 2,500 ms limit. The headless log still has engine diagnostics during teardown, including 4,829 dummy mesh null messages and three out-of-tree transform messages. The scale check reports 307 models, zero problems and zero unlisted. The subsequent 9aa9363 update changes handoff notes and a pigeon feather colour. The affected script parsed and the campaign rerun passed all 49 checks.

The keyboard driver on Normal reached game over after finishing second in the rematch at 546 simulated seconds. The driver treats either ending as success. On Easy the same route lost the scripted first race, won the next two and reached the end of Act I with three plots at 804 seconds. This verifies both branches of the flow without changing rival tuning.

The unstreamed baselines were 13,993 blocks at Medium and 9,866 at High. High now batches more densely. Its test checks for over two full allocation budgets in the unstreamed yard and over 90,000 visible instances at home. Medium retains the original 12,000-block minimum. Both retain the 3,600 held-block limit and compare visible plant counts at all 13 checkpoints. The two-frame High series was 2,869 / 2,430 / 2,191, then 2,150 / 2,234 / 2,067 / 2,123 on the circuit and 2,241 / 1,595 / 1,522 / 1,546 / 1,523 / 1,535 at the six squares in table order. The six-frame figures above include more prefetch. The final sparse-cell origin adjustment changed local offsets while preserving world transforms. The High suite passed 31 checks including the hidden burrow and rescue.

### Vulkan stress test

During rapid camera seeks the hidden burrow camera used to evict the exterior. Restoring it at the rescue exhausted 4,096 allocations. Beds now keeps hidden exterior blocks during indoor shots and checks the film camera after 1 cm of travel. The original film reuse policy and the staggered racing camera policy remain in place.

The Windows Godot 4.3 executable under Wine used Forward+ on llvmpipe at 160 × 90 with a local Vulkan layer advertising a 512 MiB heap and enforcing 4,096 simultaneous device-memory allocations. New Game loaded with yard quality 2. The harness sought to the midpoint of each of 41 shots, drew each, returned to exploration and moved Pip through the six squares. Peak 3,872 allocations, 224 spare. Peak requested bytes 1,250,514,814, using shared system memory. This run preceded the sparse-cell origin correction and the feather colour change.

Treat the 5.5% allocation margin as narrow. This measures allocation pressure only. A separate run imposing a hard 512 MiB limit on all memory including shared memory failed during loading. This test cannot certify a physical AMD laptop, full-resolution frame rate or continuous playback.

### Oak Commons · independent gameplay review, revision 26

Supersedes the original Oak blockout scores above. The Cutting Table now sits on a winding lane beneath a raised oak root. Sorrel winds thread as a porter brings bound leaves past the lanterns. Godot 4.3 Forward+ High, 1280 × 720. The blind reviewer rechecked all five stills against approved Pip and the written style guide after revisions. External reference stills were unavailable. Cinematic impact and named-lead design were outside this gameplay review.

| View | Light | Colour | Material | Form | Composition | Density | Clean | Appeal | Identity | Craft | Result |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|
| Approach | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | PASS |
| Counter | 8 | 8 | 8 | 8 | 9 | 8 | 8 | 8 | 9 | 9 | PASS |
| Night | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 9 | 8 | PASS |
| Left | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 9 | 8 | PASS |
| Independent side | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 9 | 8 | PASS |

Measured 1,423 draws on approach, 946 at the counter, 1,224 at night, 1,261 from the left. These counts do not update the earlier Vulkan allocation audit. Scale audit covers 310 entries with zero problems or omissions.
