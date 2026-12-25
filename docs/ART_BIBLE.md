# Art bible

Target: the approved concept, `docs/approved-pip.webp`. Stylised, hand-crafted, early-2010s Nintendo quality. Stylised shapes, but with rich, physically convincing materials and light. Every asset is judged against that image.

## The visual bar
The world must stand beside current bug-scale games, not beside hobby projects. Two references were chosen by the project owner (kept out of the repository because they are other studios' work); this is what they establish:

- **Bug's-eye daylight.** Sun in frame, blooming through a gap. Dandelions and leaves lit from behind and glowing. Knotted roots and bark with deep sculpted relief. Weathered stone underfoot with loose chips and dappled shade. Layered armour and cloth with stitching, wear and sheen. Dense dark foliage behind a bright subject.
- **Backyard sunset.** Huge low sun behind a tiny silhouette. Gold light against violet and blue sky. Thick, glossy, curved grass with highlights and translucent edges. Human objects looming, out of focus, with real scale. A sculpted foreground surface with fine wear.

In practice:
- One dominant warm key and cool fill, with a wide range from bright rims to deep, still-readable shade. Contact shadows under everything.
- Leaves and petals transmit light, have veins, thickness, curl and gloss. No flat triangular blades.
- Albedo, normal and roughness detail on every surface seen near the camera, at a texture density that survives close-up. Baked or procedural maps are both fine.
- Sculpted, irregular silhouettes with smooth shading. Nothing visible may read as a primitive.
- Near foliage framing the view, a clear middle ground, and hazy distance. No bare, evenly lit ground.
- Volumetric light, glow, subtle depth of field and drifting motes, used with restraint.
- Saturated, clean colour. No overall olive or beige cast.

**Gate:** every visual change needs a PASS from the `visual-judge` agent (at least 8 of 10 on every criterion) before it merges.

## Look
- Late golden-hour sun, low and warm, against cool green-blue shade. Rim light on characters. Deep, readable shadows; never flat grey ambient.
- Rounded, sculpted forms with bevels and slight irregularity. Matte painted materials with subtle texture. No hard-edged boxes or raw spheres on screen.
- Clover, moss, pebbles and worn dirt surround the play space. Foreground foliage frames shots; the fence and house sit in haze.
- Palette: moss `#6f8f35`, clover light `#b5cf5a`, dirt `#a3794c`, bark `#7a5236`, Pip charcoal `#2c2522`, scarf yellow `#e8ae2c`, ice-cream pink `#ec9db3`, sky haze `#f3dfb4`.

## Scale
1 unit is roughly Pip's height ÷ 1.5. Pip is 1.5 tall including the head, antennae extra. Clover 1.5–5, grass 4–14, a button wheel is 0.68 across. Models face -Z, origin at the feet, y up.

## Cast
Told apart by anatomy, silhouette, costume, movement and voice, never by name tags.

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
