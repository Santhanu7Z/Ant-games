# The outer gardens

The playable enclosure grows from 760 × 760 cm to 1,240 × 1,000 cm, or 57.76 to 124 square metres before obstacles. The north edge stays at −380. East and west reach ±620 and the south reaches 620. The former boundaries on those three sides open onto the new land. The ten campaign holdings and the race spline stay separate from these addresses.

Open the map and press Space for the whole yard. A coloured dot marks each counter. Approach from the square and use the normal interaction key to ask about a local custom or the road onward. Counters offer no items or transactions yet.

| Home | Square (x, z) in cm | Shop | How the community uses the place |
|---|---|---|---|
| Leafcutters, Oak Commons | −210, −204 | The Cutting Table | Beneath the Great Oak, carriers share a circular worktop. Leaf offcuts go to fungus baskets outside the huts. |
| Weavers, High Hem | −500, −165 | The Selvedge | A grape trellis shelters the trade court. Hanging pods, spools and sagging cords put useful space overhead. |
| Carpenters, Deckworks | 500, −165 | The Dovetail | Human decking provides timber and shelter. Plank seams cross a shared measuring floor, with exposed joinery on the shop. |
| Fire ants, Highwater | −500, 205 | The Dry Store | Raised refuges beside the radish beds remember the flood. Old waterlines climb the posts. |
| Trap-jaws, Gravel Run | 500, 205 | The Second Bell | Stone seating faces an open duelling ring. Four memorial stones stand to one side for Mint’s sisters. |
| Bees, Suncomb | 0, 535 | The Wax Window | At the far turn, daisies lead into a hexagonal court. Bees fly above the walkers and directions are posted at the comb. |

## Design and verification

The historical details come from [the yard lore](LORE.md) and [story](STORY.md). The [art bible](ART_BIBLE.md) and [centimetre scale](SCALE.md) inform the contrast between human crop rows and insect construction. A grape is about as long as Pip. The vine supports rise 94 cm and each deck plank is 12 cm wide.

The outer roads share one shader function across the chart and lawn. DistrictPlan supplies locations to placement, map pins, prompts and residents. Residents load within 48 cm of a counter. Crop rows and squares use the existing spatial batches. No new imported models are required.

A source check sampled the 49 Catmull–Rom spans at 100 intervals each. Oak Commons is approximately 84.8 cm from the nearest centreline sample. The remaining squares are outside the former enclosure. This checks placement only. Run the yard map suite, then inspect the six approaches, shop cameras, crop collision, night visibility and frame cost in Godot 4.3 before merging.
