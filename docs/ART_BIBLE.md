# Art bible

**Read `docs/STYLE_GUIDE.md` first. The target is the handcrafted look of It Takes Two, in our own world; where documents disagree on style, that guide wins.**

Target: the approved concept, `docs/approved-pip.webp`. Stylised, hand-crafted, early-2010s Nintendo quality. Stylised shapes, but with rich, physically convincing materials and light. Every asset is judged against that image.

## The visual bar
The world must stand beside current bug-scale games, not beside hobby projects. Three references were chosen by the project owner (kept out of the repository because they are other studios' work); this is what they establish:

- **Bug's-eye daylight.** Sun in frame, blooming through a gap. Dandelions and leaves lit from behind and glowing. Knotted roots and bark with deep sculpted relief. Weathered stone underfoot with loose chips and dappled shade. Layered armour and cloth with stitching, wear and sheen. Dense dark foliage behind a bright subject.
- **Backyard sunset.** Huge low sun behind a tiny silhouette. Gold light against violet and blue sky. Thick, glossy, curved grass with highlights and translucent edges. Human objects looming, out of focus, with real scale. A sculpted foreground surface with fine wear.
- **Stylised garden path.** The closest to our target style, and seen from a real gameplay camera, so this is the everyday standard and not just a showpiece. A huge sculpted root arches over the view and frames it. Big, simple, exaggerated shapes carry rich painted surface detail. Sunlit yellow-green moss on one side plays against mauve and blue shade on the other. Three clear layers of haze separate near, middle and far. The path is dark, damp, uneven earth with litter and wheel-soft edges, and it leads the eye. Ferns, fungi, shells and human objects sit in deliberate clusters with open space between. Leaf shadows dapple every sunlit wall. Small characters in saturated colour read instantly against quieter ground.

In practice:
- Shape first, detail second: large bold forms, then medium, then fine. Not uniform noise.
- Split the palette by light: warm yellow-green sun against mauve-blue shade, in every view.
- Keep the ground and foliage calmer in colour than the characters, so Pip's yellow scarf is always the brightest, clearest accent.
- One dominant warm key and cool fill, with a wide range from bright rims to deep, still-readable shade. Contact shadows under everything.
- Leaves and petals transmit light, have veins, thickness, curl and gloss. No flat triangular blades.
- Albedo, normal and roughness detail on every surface seen near the camera, at a texture density that survives close-up. Baked or procedural maps are both fine.
- Sculpted, irregular silhouettes with smooth shading. Nothing visible may read as a primitive.
- Near foliage framing the view, a clear middle ground, and hazy distance. No bare, evenly lit ground.
- Volumetric light, glow, subtle depth of field and drifting motes, used with restraint.
- Saturated, clean colour. No overall olive or beige cast.

### Beyond the references
The references are a floor for quality, not a design to reproduce. Do not recreate their scenes, plants, layouts or characters. Ant Games needs its own identity, recognisable from one frame: **a miniature civilisation built from a garden and from what people drop in it, lit like a fairytale at the end of the day.** What makes it ours: lashed twig architecture, thread and button craftsmanship, leaf-panel canopies glowing like stained glass, fungus gardens lighting the nest from within, ant roads worn into moss, and the vast soft shapes of the human world behind.

Signature views. Each must make a first-time viewer stop and say wow:
1. **First step.** Control passes to Pip under a clover canopy; the sun breaks through and the settlement opens out below, with the house towering in gold haze.
2. **The nest mouth.** Warm amber and soft teal fungus light spills from a carved root arch into blue shade, spores drifting.
3. **The workshop.** A crafted shelter of twigs, thread and leaf panes, light shafts through sawdust, tools and scraps everywhere.
4. **Dandelion hill.** Giant seed heads burning white-gold against the sun, seeds loosening in the wind.
5. **The pond.** Still water with sky and reeds reflected, sun glitter, droplets like glass lenses on the leaves.
6. Removed: the fallen ice cream (DIRECTION 35). A mossy knoll with toadstools stands behind the battle and the truce.
7. **The race.** Bunting and banners against the low sun, dust burning gold behind the carts.

Between these, no view may be dull: any direction the player turns has a focal point, layered depth and something alive (wind, motes, drifting seeds, small insects, light moving over the ground).

**Gate:** every visual change needs a PASS from the `visual-judge` agent (at least 8 of 10 on every criterion) before it merges.

## Look
- Late golden-hour sun, low and warm, against cool green-blue shade. Rim light on characters. Deep, readable shadows; never flat grey ambient.
- Rounded, sculpted forms with bevels and slight irregularity. Matte painted materials with subtle texture. No hard-edged boxes or raw spheres on screen.
- Clover, moss, pebbles and worn dirt surround the play space. Foreground foliage frames shots; the fence and house sit in haze.
- Palette: moss `#6f8f35`, clover light `#b5cf5a`, dirt `#a3794c`, bark `#7a5236`, Pip charcoal `#2c2522`, scarf yellow `#e8ae2c`, ice-cream pink `#ec9db3`, sky haze `#f3dfb4`.

## Scale
**1 unit = 1 real centimetre, everywhere.** Pip is 1.5 tall without antennae. Everything is modelled at its true size and never rescaled to fit: `docs/SCALE.md`, checked by `tools/check_scale.py`. Models face -Z, origin at the feet, y up.

## Cast
Told apart by anatomy, silhouette, costume, movement and voice, never by name tags. **Full design sheets, which take precedence over this table: `docs/CHARACTERS.md`.**

| Role id | Colony | Design |
|---|---|---|
| pip | Leafcutter | Small, charcoal, big amber eyes, yellow neckerchief, forked twig staff in the right hand |
| juniper | Leafcutter | Engineer. Slim, chestnut, teal wrap, tool belt, brisk |
| moss | Leafcutter | Scout. Stocky, russet, olive hood/cape, relaxed |
| elder | Leafcutter | Elder Thistle, mediator. Stooped, pale brown, acorn cap, white petal staff, slow |
| ember | Fire | Central enemy, warlord. Rust red, gleaming, spiked shoulder plates, scar, stinger |
| onyx | Carpenter | Huge, broad, black, bone-coloured collar, heavy tread. Proud; keeps the bridge |
| vale | Weaver | Tall, thin, amber-gold, silk sash, long legs, still and watchful. Strategist |
| mint | Trap-jaw | Lean, dark with mint-green markings, very long open mandibles, twitchy, fast |
| worker_leafcutter, soldier_fire, soldier_carpenter, soldier_weaver, soldier_trapjaw | | Rank and file: the colony's anatomy, plainer kit |

Leads walk upright on two legs with four arms, as in the concept.

## Tone
Semi-serious. War, raids, captivity and death are acknowledged plainly and without gore. Humour comes from character.
