# Style guide: a handcrafted miniature world

The project owner has named the target: the look of **It Takes Two** (Hazelight, 2021), at least as good. This guide says what produces that look, from close study of five frames the owner supplied, plus published coverage where noted. We match its quality and craft in our own world; we do not reuse its characters, creatures, props or locations.

## The one idea
**Every object looks made by hand from a real material, photographed at miniature scale.** The eye believes the size because it recognises the material: how thick yarn is, how clay takes a thumbprint, how burlap frays. Reviewers single this out too, contrasting one lead's carved wood and yarn with the other's clay and leaves.

For us: the cast and their goods look like the finest stop-motion puppets ever made, living in a real garden. The garden is stylised nature; everything the ants own or wear is crafted.

## Characters
What the frames show:
- **Faces are simple, clothes are rich.** Smooth matte skin, few features, large clear eyes, strong brows and mouth. The detail is in the costume.
- **Fibre is geometry.** Knitwear is thick braided strands with real depth, broken silhouettes and stray flyaway threads. Never a flat cloth with a knit texture.
- **Oversized making marks.** Stitches, buttons, frayed hems and knots are large for the body. These carry the scale.
- **Five or more materials on one figure**, each distinct in roughness and thickness: skin, knit, burlap, rope, wood, leaf.
- **One saturated colour identity each**, readable at any distance.
- **Broad, pushed acting.** Whole-body poses, wide mouths, clear line of action.

Each of our leads therefore has a **base material** of their own, under the costume in `docs/CHARACTERS.md`. They remain ants in anatomy:

| Lead | Made of |
|---|---|
| Pip | Charcoal stop-motion clay, satin, with faint thumb marks and healed tool scratches; knitted yellow yarn scarf with real strands and flyaways |
| Juniper | Carved, oiled chestnut wood with visible grain and pegged joints |
| Moss | Needle-felted wool and living moss |
| Thistle | Old papier-mâché and paper pulp, cracks mended in gold |
| Ember | Beaten copper and scorched iron over glowing coal |
| Onyx | Black-lacquered hardwood, chipped at the edges to pale wood |
| Vale | Cast amber resin with threads and a tiny seed suspended inside; raw silk |
| Mint | Enamelled tin toy, dark, chipped, with a wind-up tension in every joint |

Creatures are the exception: like the frogs in the reference, they are richly real, wet and wrinkled and weighty, which makes them imposing beside the puppets.

## Environment
- **Big shape, then medium, then fine.** A few huge simple forms with chunky bevels, chips and cracks. Edges are never sharp or perfect.
- **Ground is never one texture.** Packed earth, crushed leaf, moss, grit and chips, with humps and small stones breaking the surface and mesh plants set into it.
- **Moss and dirt collect where they would**: in cracks, on tops, at the foot of walls.
- **Leaves are thick**, cut-paper clear in outline, light on the sunny side, dark and cool in shade. Clusters, with rest between them.
- **Human things are treasure**: a tin, a shuttlecock, a crayon mark, set as architecture.
- **Built things are wonky.** Bent planks, uneven posts, painted signs, rope and pegs.

## Light
- **Cast shadows are composition.** Large shaped shadows cross walls and ground: a leaf pattern, a tower edge. Use off-screen casters (gobos) on purpose.
- **Light the subject, let the rest fall away.** Characters stand in a pool of warm light before a darker or hazier ground.
- **Warm throughout.** Even shade leans warm outdoors, tinted mauve by haze; true cool blue-violet is saved for interiors, night and magic.
- **Haze separates planes**; the far layer is nearly a silhouette.
- **Soft but definite shadows**, strong contact darkening, gentle rim, subtle bloom, shallow focus in close shots.

Measured on the five frames (0-255): median luminance 34 to 114, darkest 5% at 3 to 42, brightest 5% at 133 to 251, median saturation 0.48 to 0.69, highlights warmer than blue by 55 to 84. Our old build had grey blacks and a khaki cast. The judge's `measure.py` reports the same figures. They are a check, not a goal.

## How to build it here (Blender and Godot 4.3)
- **Yarn and rope:** curves along a braid pattern, 2-3 twisted plies, plus loose hair-thin curves at the silhouette; bake a high-density version to normal, AO and height for lighter LODs.
- **Clay, wood, paper, metal:** sculpt or displace a high-poly, then bake normal, AO, curvature and cavity in Cycles. Build albedo and roughness from curvature and cavity: worn edges, dirty creases.
- **Fuzz:** short alpha-carded shells or fins, and a rim or sheen term in the shader.
- **Leaves and resin:** thickness, vein normals, `backlight` or subsurface scattering with a transmittance map.
- **Ground:** height-blended layers in a shader, macro colour variation, parallax or displaced mesh close to paths, scattered mesh litter.
- **Lighting:** one shadowed sun with tuned penumbra, sky fill, SSAO plus baked AO, volumetric fog with shadowed shafts, Filmic or ACES tone mapping with a colour-correction LUT (AgX is not in Godot 4.3), glow with a high threshold. Hand-placed fill, bounce and rim lights for signature views.
