# environment-artist

## Light and soil
The atmosphere accepts set_hour(decimal_hours). A tilted solar arc drives the key, sky, fog and beams. One shadow map switches to moonlight at zero intensity. Reduced orange fill and red bias in soil while retaining ACES. Standalone yard opens at 08:00.
Night review caught separate daytime haze on the house. Kit now synchronizes backdrop, tree and shrub haze at creation and on clock changes. Keep firefly lanterns independent of solar bounce.
## Traversal follow-up · astra/yard-traversal-fun

Run through the supply-road puddle at (1.55, −1.1), reverse and press Jump within 170 ms. After landing, turn across the path at speed. See [the movement notes](../../TRAVERSAL_FUN.md) for carving, the early stamina refund, damp steps and moss pollen. Add `turns` after the user arguments in `tests/dev/traversal_shots.gd` to capture the skid, return jump and corner.

Godot 4.3 passed 1,028 checks across the opening mission and 20 suites, including 35 traversal checks. Zero failures or script errors. Headless still reports 4,277 dummy mesh diagnostics and one outside-tree transform diagnostic. Scale passed all 301 models with zero omissions. Q2 Forward+ at 1440 × 810 reported 898 visible draws, 1,279 total calls and 252,003,502 buffer bytes for both puddle shots. The new effects reuse the 96-mote pool. No new mesh, shader or render target. The sprint shares the existing hunter query. The puddle radius rejection agreed with the old outline on 80,000 positions at each of three margins. The paired GDScript microbenchmark took 0.29–0.49 seconds per grid versus 0.82–1.09 seconds previously, with other jobs running. This measures the query alone. Physical controller feel still needs a human playtest.

## Yard traversal · astra/yard-traversal-fun from c2773a6

**Done** — [Skipping trail design and controls](../../TRAVERSAL_FUN.md). Press Jump on successive sprint landings for three levels of carry. Run down a bank to build speed or jump from a solid lily for a higher arc. A planted foot is required for the lily bonus. Angled takeoff, cloth flutter, lens and bank, rising jump pitches, wider stem contacts and surface fans use existing assets. No changes to staff bindings, prop sizes, cart controls or film cameras.

**Verification** — Godot 4.3 passed 1,020 checks including the mission and 20 suites. Zero failures and zero script errors. Headless also printed 4,277 null mesh diagnostics from dummy rendering and one outside-tree transform diagnostic. All 301 models passed scale with zero omissions. Cloth probe run with airflow forced to maximum measured 0.00% penetration on idle, walk, run, stop and turn.

**Visuals and cost** — Run tests/dev/traversal_shots.gd with the flags in its header for 1440 × 810 Forward+ Q2 captures. Checked takeoff, third-beat follow and lily lift. Matched lily frames on software Vulkan with the surface batch hidden and visible both reported 750 visible draws, 2,417 total calls and 261,424,926 rendering buffer bytes. This is a paired frame sample, not an allocation trace or laptop benchmark. Each burst recycles five slots in the existing 24-slot MultiMesh, which can require a draw when previously idle. No additional GLBs, shaders or GPU pools. One motion state per Pip, a floor ray on eligible jumps and some hard landings.

**Next playtest** — Try the 180 ms touchdown window on a physical controller and check readability against bright dew in the afternoon sun.

## Surface particles

`yard.surface_fx.emit_step(pos, speed)`, `emit_land(pos, impact_speed)` and `emit_wheel(pos, velocity)` take world positions and cm/s. Steps accept an optional third argument of `&"dirt"`, `&"moss"` or `&"water"`. Visible player and creature groups and the world's towed trolley are sampled automatically. Avoid double-triggering tracked actors.

Ground.surface_at uses route and clearing boundaries, colony earth, pond and puddle outlines. Fine texture variation remains visual. A single shadowless MultiMesh on layer 18 recycles 24 four-grain contacts over 0.38 s. It hides when empty. Fast turns and hard landings disturb moss. Water spray starts at the film or bank.

Godot 4.3 environment, wake, pond_mirror, dandelion_hill and shared_materials passed headlessly (63) and on Forward+ llvmpipe (66). No script errors. The headless dummy renderer still logs null meshes. S1 home and S2 nest at 320×180 Q0 matched byte-for-byte with the FX layer excluded in simultaneous views. The landing control differed. The original outer-lawn ray hit a prop at (-50, -150) on 5f138b7. The test now probes just above the lawn and requires YardGround at every point.

## Owner approval

The owner approved all environment work through `0f3bd3d` on `agent/environment-artist`, including home, the revised nest, workshop, hill, low trail, meadow, oak village and wide view. This closes the owner review for this build. The independent visual scores below remain unchanged.

## State
- Astra, foliage-physics from 5f138b7. Planting feeds visible players, carts and nearby creatures to the existing foliage materials. Eight slots hold up to five live contacts plus trails that rebound and clear in 0.8 s. For another actor call `yard.kit.brush.update_actor(get_instance_id(), global_position, radius_cm, strength)` each physics tick. Stop submitting to release. Strength defaults to 1.
- Godot 4.3 environment, dandelion hill, shared materials and wake suites passed with no script errors. Forward+ llvmpipe 56 checks, headless 54 (dummy mesh diagnostics). Quality 0 idle S1 and S2 at 384×216 matched the base pixel-for-pixel and kept 1001 and 717 draw calls. Clover stayed at one draw call through contact. The outer lawn test now checks the raised patio at (-50, -150) and probes the lawn underneath separately.
- In and working: golden-hour light, painted sky, haze, textured terrain with relief, planting, leafcutter settlement, pond with real reflections, ice cream, soda can, flowerpot, house, fence, trees, rival colonies, carved signs. Every part is a file in `src/environment/`, loaded by `src/yard.gd` from its `PARTS` list.
- Tests pass, including `tests/suites/environment.gd` (load, solid floor, clear trails and mission spots).
- Judge round 1 at 6027551: FAIL (scores and fixes below). Rounds 2 and 3 are below. Lighting, S1 and S2 have PASSED at 78ad875.
- Everything follows docs/SCALE.md: 1 unit is 1 cm. The house, fence and trees stand 450 to 1500 units away with their own haze (`shaders/backdrop.gdshader`). Play ends at brick edging, the patio and the garage step 112 units out.
- Cost at quality 2, home view, shadow passes included: about 1250 draw calls and 3.6M triangles (1850 and 4.2M at round 1). Workshop 690 and 2.2M, hill 600 and 1.6M, wide 955 and 1.5M.

## 26 December · Astra · Pond collision
- Kept Claude’s new workshop trail and grid. The flat lawn used to cover the whole pond at y = 0. It now surrounds the heightfield. Ground queries interpolate the same two triangles per cell as the mesh and physics.
- Godot 4.3 passed all 84 area-branch checks. The new tests cover pond depth, both triangle slopes and all four lawn seams. A separate Pip-sized capsule reached y = −1.2497 cm and climbed the far bank. The water has no swimming mechanic. Check the follow camera at the waterline in S5.
- No new visual verdict. The COMMONS sign triggered two TextMesh decomposition errors per load. Sampling glyphs at 80 px with half the pixel size preserves the physical spacing and removes those errors. Check the sign close up in the next render. Headless dummy mesh errors remain. The area branch has 13 scale flags in scripts owned by other areas.

## 26 December · Astra · Moved loads and lily beds
- Checked all 22 loads against mission commit 249023c. Ten positions lacked the full 1.6 cm clearance. The earth, collision and shader now include those patches. The planting pass samples the original trail layout and masks out the new patches after drawing the random numbers, so a local change does not reroll the whole garden. Small dirt crumbs remain.
- Whole acorns stay off the trail and keep at least 90% of the 1.70 cm model. Seven pads have their own positions on open water, within the natural size range. Their full rippled rims clear one another and the sloping bank.
- All 87 standalone checks passed on Godot 4.3, no script errors. The headless dummy mesh messages persist. The scale checker reports 13 old findings outside the environment files. Visual sign-off is pending. Check S5 from the landing, the two adjusted clearings for pencil and honey, and the S1/S2 sightlines. The older load list below is superseded by mission/places.gd.

## Judge round 1 (lighting, S1), commit 6027551
Light / colour / materials / form / depth / density / clean / identity / craft: S1 8 7 6 7 8 8 7 8 6 (wow 7); follow camera 7 7 6 7 7 8 7 8 6; look-back 7 7 6 7 7 7 7 8 6. Every score must reach 8.
1. Surfaces up close: bark was stretched streaks, nest clay smooth, soil blurry. Fix: sculpted `bark` and `pellets` textures (height tone, cavity, worn edges), mapping that does not stretch along limbs, crumb-scale ground detail, mesh crumbs by the trails.
2. Intermittent white blooms when turning left at spawn. Fix, cause unproven: soft pollen that fades near the lens, a luminance cap on glow, a guard against broken normals in the shaders.
3. Pip sinks into the shaded path. Fix: sun turned so the shelter's shadow ends beside spawn.
4. Colour: bunting muted, flax instead of yellow thread, warmer haze and soil, less violet.
5. Form: faceted stub at the lower left of view `path`, angular far trees, lime shrubs, uniform clover, lashings crossing sign letters.
Keep: sun through the clover, the diagonal path shadow, the glowing canopy, lanterns, the framed path to the house, puddle reflections, thread reels.
Round 2 wants S1, the follow camera, look-back, the ground view, the left turn (`0,1.9,1.5 > -10,1.6,2` fov 68), 200% crops and the `tools/check_scale.py` output.

## Judge round 2 (26f13f7): FAIL, very close
Same score order. S1 8 8 7 7 8 8 7 8 7 (wow 7); follow 8 8 7 7 8 8 8 8 7; look-back 8 8 7 8 8 8 7 8 7; left turn 8 8 7 8 8 8 8 8 8; `path` PASS (all 8); ground 7 8 6 7 8 8 6 8 6; nest mouth 8 7 6 6 7 7 6 8 6; right turn 7 8 7 6 8 8 7 8 7; south 8 8 7 7 8 8 6 8 7.
Required, in order:
1. Ground seen low: raised crumbs, moss tufts at patch borders, detail that stays crisp at grazing angles.
2. Puddles: fewer, larger, smooth outline, dark wet rim 0.2 wide, then the reflection.
3. Nest interior: fungus garden as chewed-leaf crumb with holes and mycelium threads; caps with gills, speckle, rim wear; spores soft, uneven, a third of the number.
4. Acorn-cap roofs: overlapping scales, broken rim.
5. S1 foreground: smoother tapered clover stems with hairs; dead leaves with raised veins, torn curled edges, insect holes; red caps as in 3.
6. Shadow speckle on thin cloth and leaves. Cause was the sun's angular size and shadow bias; fixed after 26f13f7.
7. S1 focal point: light on the middle of the path near the sign; soft leaf shadow or more haze at the base of the house.
Round 3 wants S1, follow camera, look-back, ground, nest mouth, right turn (`0,1.9,1.5 > 10,1.4,1` fov 68), south (`0,1.9,-3 > 0,1.6,12` fov 68). Do not lose what passed: `path`, canopy, bark, pellet walls, lanterns.

## Judge round 3 (78ad875): lighting, S1 and S2 PASS
Same score order. S1 all 8 (wow 8), follow camera all 8, look-back 9 8 8 8 8 8 8 9 8, left 8 8 8 8 8 9 8 9 8, right 8 8 8 8 8 8 8 9 8, south all 8, S2 nest 8 8 9 8 8 8 8 9 9 (wow 8): PASS. S3 workshop 8 8 7 8 8 8 8 9 7, S4 hill 9 8 7 6 8 9 7 8 7, ground seen low 8 8 6 7 8 8 8 8 7, wide 6 6 5 6 6 7 6 8 5 (wow 5): FAIL.
Work order from the lead:
1. S3: thimble with rows of real dimples, rolled rim, scratches, clear metal reflection. Blue button with moulding ring, scratches, worn edge, to match the vehicle engineer's button wheels.
2. S4: clover with a smooth rim, slight notch and wavy edge, no straight edges against the sky. Daisies with a scaled green cup, curved overlapping petals and light through them. Violets with separate petals, tilted heads, varied height.
3. Ground seen low, third fail: stop tuning the texture. Within 3 units of the trails cover moss with mesh cushions over the whole patch and soil with overlapping crumb plates. Until it passes, no cinematic camera below about 1 unit.
4. Wide opening shot: a lower camera or other framing with a clear subject; leave its values here for cinematic-director. Slabs look like wood planks, the lawn past the edging and the flowerpot soil are flat green.
No cost limit: the owner decided performance is fine as it is and that visual quality comes before savings.
Polish: nearest dead leaf in S1 is soft; keep the house hazy; the puddle by the sign is pale from spawn.
Round 4 wants only ground, hill, workshop, wide, and passed views only where they change. Do not lose: S1, S2, the look-back sky, fungus comb, scaled roofs, sun behind the dandelions, long shadows.

## Next
1. Round 4: the work order above.
2. Then S5 pond, S6 ice cream, S7 race, and one unposed follow-camera frame per area.
3. Landmark places, positions agreed with mission-designer. True scale, no brands. Keep ground flat and clear for 1.6 around each load.
   - Picnic: centre (-22,-32.5), radius 6 to 7, clear patch (-15,-26). Keep (-14.2,-15.5) to (-14.2,-24.5) and (-9,-26.2) open.
   - Shed spill: garden trowel, moved off the wider road to centre (23,-36), clear patch (19.5,-36); a spider hunts around (22,-35.5), agree both with mission-designer.
   - Track moved to centre (20,-19.5), half width 4.6: merge this branch and `agent/vehicle-engineer` together. `world.gd` GRID and Mint (14,-17) are for the lead and mission-designer.
   - Lost toys: half-buried dumper, centre (34,11), clear patches (30,8) and (28.4,9.6); walkable from (25,-7.5) to (30,8).
   - Other loads that need 1.6 clear: tin lid (-20,6.6), pennies (-13.4,6.2), pencil (-6.4,2.6), rubber band (9.4,-10.2), band winder (3.6,-17.4), feather (-2.4,-20.5), paperclips (1.4,-29.6), burr (9.6,-29.8), honey (25.4,-6.2), toy motor (35.4,-15.4). List: `src/mission/places.gd`.

## Tools
- `tests/yard_views.gd` renders several cameras in one load: `xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --path . --script tests/yard_views.gd -- --ant-game-test views=home,nest size=1280x720` writes `build/v_<view>.png` and prints draw calls and triangles.
- Models: `/opt/anttools/venv/bin/python tools/assets/environment/<foliage|rocks|settlement|landmarks|colonies>.py`, then re-import. Textures: `textures.py` in the same folder.
- `--yard-quality=0|1|2` forces a quality level.
- All positions are in `src/environment/layout.gd`: trails, clearings, solids, hills, open views (`VISTAS`) and hand-placed plants.

## Watch out
- MSAA leaves an empty depth buffer in shaders on the software renderer. It broke pond reflections and made depth of field blur everything. `atmosphere.gd` turns MSAA off and uses supersampling with FXAA.
- AgX does not exist in 4.3. Nested ternaries in shaders fail to parse.
- Trails, clearings and the track must stay at height 0; the test checks this. World coordinates in `docs/ARCHITECTURE.md` must not move.
- Material names in the `.glb` files select shaders in `src/environment/kit.gd`.
- The test log repeats `Parameter "m" is null` from the headless renderer; it is harmless.

## 26 December · Astra · Water contact
- Pond entry and wading leave expanding rings. Trail puddles get a gentler wake. Four shared contact slots expire in 0.76 seconds, with no new meshes or render passes. The water shader and Wake.LIFE must stay in sync.
- Captured the pond and a simulated contact at 0.25 s in Forward+. All 388 combined checks passed including 9 wake checks. Next verify movement in the player camera and review the bank reflections with the visual judge.

## 26 December · Astra · Software preview
- Godot 4.3 Forward+ on Mesa llvmpipe 19.1.7 whites out the yard with glow. Skip that effect only for llvmpipe. Verified the Q2 close-up at 960×640, with 742 calls and 5.79M triangles including extra passes. This is a portrait, not the home performance benchmark. All 388 combined checks passed again.
- Review still blocked by black speckles in foliage and its reflection. Inspect the pond at (-19, 1, -10.5) towards (-26, 0.6, -20) with 55° FOV. Check on hardware before altering hardware settings.

## 26 December · Astra · Render diagnostics
- Run tests/yard_views.gd with world=1 views=pip,rear,pond to reproduce the close-up, reverse and pond angles. It reports the percentage of all-zero RGB pixels and of pixels at least 250/255 in every channel. These are diagnostics, not acceptance thresholds.
- Godot 4.3 checked the script and measured saved captures. Q2 portrait near white 57.040% before, 0.000% after the software workaround. Pure black 1.297% front, 2.013% rear, 1.776% Q1 pond. Clamping vertex colour and guarding the interpolated normal did not help (1.878% pond, discarded).
- Judge FAIL on foliage and reflected speckles. Cleanliness 4/10 in both views. Keep this branch out of integration pending another render review.

## Astra · Filter isolation and independent Q1 review
- On Godot 4.3 Forward+ llvmpipe, the original pond clipped 1.959% to pure black at 432×270. With only max roughness and zero specular it was 1.822%, no sun shadows 1.873%, SSAO off 2.304%, adjustment off 2.319%, fog off 3.511%, FXAA off 7.605%. Glow on the broken input propagated the problem across the whole frame.
- Stems and hairs sample one atlas point. Switching the foliage atlas from anisotropic to trilinear filtering cleared the artefact without altering S1/S2 lighting. At 576×360 Q1 the pond, pads, wake and waterline each measured 0.000% pure black and 0.000% near white. Home 0.000/0.002, nest 0.002/0.000, workshop 0.000/0.012, hill 0.000/0.256 (sun), sign 0.028/0.008. Different resolutions, no hardware GPU verification.
- Independent visual judge Q1 scores in order light, colour, material, form, depth, density, cleanliness, wow, identity, craft. S1 8 8 8 8 8 8 8 8 9 8 PASS. S2 9 8 8 8 9 8 8 8 9 8 PASS. S3 8 8 8 8 8 9 8 8 9 8 PASS. S4 8 8 7 7 8 9 6 7 8 7. S5 8 8 7 7 8 8 8 7 8 7. Secondary shots omit wow. Waterline 8 8 7 6 6 8 6 7 6. Pads 7 8 6 6 7 8 7 7 6. Wake 7 7 6 7 6 7 6 6 6. Commons 8 8 7 8 8 8 8 8 7, legible. Review preceded the second Blender pass.

## After first playable · Astra · Hill and waterline
- Recovered the two-sided moss normal correction from 44bcaa2. Six dandelion seed heads are now individually framed from the S4 calibration camera without rerolling the yard. The S3/S4 test cameras now match VISUAL_CALIBRATION.md. Directional grain and paint wear run across Commons lettering.
- The pads now touch the film and carry 19 refracting droplets on a single surface. Water transmission is attenuated once, with one shared reflection normal and a derivative-filtered wake. All 12 wake checks passed including placement, degeneracy and winding. S4 projection test passed, six disjoint heads in frame. Visual approval requires new Forward+ captures.

Astra expanded the perimeter from 112 to 380 cm on each side of the origin and moved the patio collision with its stone edge. The square footprint increases 11.51 times. Removed the picnic ice cream and both invisible collision shapes. Matchstick fences, lamp posts, racks and the hand-placed fallen leaves now derive collision from their rendered geometry. Garden reference: RHS Wisley garden highlights (rock garden, meadow, walled garden). Outer terrain dressing and traversal review are still open.
Extended chunked grass and clover planting into all four outer quadrants, leaving a winding mown walk through the outer meadow. The planting script passed the Godot 4.3 parser.

Astra verified the enlarged outer lawn with a 50 cm physics sampling grid and added two-sided collision for all nine tall clovers in the Commons, sharing shapes between repeated meshes. The Godot 4.3 low-quality environment suite reports 28 passing checks and zero failures. Pip-sized capsule sweeps hit every matchstick fence and lamp upright, rays hit the salvage rack and both sides of each hero leaf and clover, and the existing mission pickup and trail clearance checks still pass. This physics pass carries no visual score.

## Round 4 — oak and meadow rescue

Fast-forwarded from 5f138b7 through the four autosaves ending at b6111e2. The oak keeps its crown and hut layout. Its shelf fungi now vary in depth, count and colour. The near meadow uses sculpted clover. The patio has aggregate, the outer lawn has colour variation and the pot has raised soil clusters.

For cinematic-director, the candidate `wide` in `tests/yard_views.gd` uses eye `(4, 8.1, 16)`, look-at `(-203, 185, -265)`, vertical FOV `73°` at 16:9, far plane 600. It frames the oak from root to crown with the pot on the left. Keep the 1 cm cinematic camera minimum pending visual approval.

The 3 cm trail band uses overlapping earth plates and moss cushions. Planting excludes all 22 loads and the outer bend at (33.5, -11). Terrain accounts for interpolation across the clearing boundaries. Hill plants have curved blades, fluted petals and smoother clover. The bench now carries a half-bound axle under veined leaves. Moving the post exposes the chased thimble and worn button. Reversed bunting spans now hang vertically.

Godot 4.3 environment, wake, dandelion_hill, pond_mirror and shared_materials ran 54 checks with zero failures or script errors. Headless dummy mesh warnings persist, and the importer skipped a non-finite LOD face. Scale checked 205 models with zero problems. A separate height probe sampled 100 points per 1.6 cm load perimeter, the flagged edge and the course centreline at 1 cm intervals. All were flat within 0.001 cm.

### Escalation to lead after three failed blind reviews

**HOLD.** No approved wide camera yet. S1 and S2 did not clear re-review. Preserve the comb, roofs, lighting direction and six heads. The third review used 960×540 Forward+ quality 2 with 1.55× supersampling, the written targets and approved Pip. The external It Takes Two frames were unavailable. No character criteria applied. All rows failed the minimum of 8.

| View | Light | Colour | Material | Form | Depth | Density | Clean | Wow | Identity | Craft |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| wide | 6 | 7 | 7 | 7 | 8 | 8 | 7 | 6 | 7 | 6 |
| ground | 7 | 7 | 6 | 6 | 7 | 7 | 7 | — | 8 | 7 |
| hill | 8 | 8 | 6 | 6 | 7 | 8 | 6 | 7 | 6 | — |
| workshop | 7 | 8 | 7 | 7 | 8 | 8 | 7 | 7 | 9 | 7 |
| home | 7 | 7 | 6 | 7 | 8 | 8 | 7 | 7 | 8 | 7 |
| nest | 7 | 7 | 6 | 6 | 7 | 7 | 6 | 6 | 8 | 6 |
| right (judge) | 6 | 7 | 7 | 7 | 6 | 7 | 6 | — | 8 | 8 |

The oak's thicker ropes and bridge runners now resolve against sky, but at full-tree distance the village still reads too small. Next, stage a cluster of joined platforms in a gap between branches and shape a local shaft of warm light on the trunk. Ground and home need graded grit between cushions and plates, worn wheel tracks and sculpted mushroom lips. Hill needs thicker rolled leaf edges and less overlap with daisies. Workshop needs chipped bench ends and tapered shavings against a darker tool wall. The judge wants a passage through the rear fungus mass in S2. That conflicts with preserving the approved comb, so retain it pending direction and try lighting the recess around it. The independent right turn needs a clear sightline to the hut.

### Follow-up after db11fae — hold for art direction

Two further blind reviews, both below threshold. The latest used fresh 960×540 Godot 4.3 Forward+ quality 2 frames, approved Pip and the written guides. The five external reference stills were unavailable. No characters appeared.

| View | Light | Colour | Materials | Form | Composition | Density | Clean | Wow | Identity | Craft |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| ground | 8 | 7 | 7 | 7 | 8 | 8 | 7 | — | 8 | 8 |
| hill | 8 | 7 | 7 | 7 | 8 | 8 | 7 | 8 | 7 | 7 |
| home | 8 | 7 | 7 | 7 | 7 | 8 | 7 | 7 | 8 | 8 |
| workshop | 8 | 8 | 7 | 7 | 8 | 8 | 7 | 8 | 9 | 8 |
| nest | 8 | 8 | 7 | 7 | 7 | 8 | 7 | 7 | 8 | 7 |
| wide | 7 | 7 | 7 | 7 | 8 | 8 | 7 | 7 | 8 | 6 |
| south (judge) | 7 | 7 | 6 | 7 | 7 | 8 | 7 | — | 8 | 7 |

The oak now has two braced loading piers with leaf awnings and filtered sunlight. The wide camera above remains a candidate. Ground moves to (2.72, 0.35, -0.25) looking at (1.31, 0.67, -5.25) with 47° FOV. Quality 2 softens distant objects at low eye heights. The hill has a partly harvested head with a flax ladder. Other changes include compressed ruts, a grit fringe, new leaf ribs, curled glowcap rims, teal light on the bridge, chipped bench ends and a corrected workshop post collider. The nest comb is intact.

All 54 checks passed after import with zero script errors. Scale passed for 206 models. Forward+ rendered the six views without errors. The headless dummy renderer still logs null mesh errors and the importer reports a non-finite LOD face.

Before release, address the repeated material, silhouette and aliasing failures. Prioritise softer moss seams, less reflective sediment at puddle edges, contact shadows under the wood curls and better separation of the oak platforms from the trunk. Keep the cinematic camera minimum until approval. The proposed passage through the nest still conflicts with retaining the approved comb.

### Round 4 • oak and materials review

Seven new scaffold limbs preserve the surveyed huts and broad walk. Sprigs bend with the yard wind and flutter at the leaf tips. An isolated wind check showed motion with wind enabled and four identical frames with wind disabled. Quality 2 adds faint bloom and subsurface scattering on glowcaps. Keep the existing golden sun, ACES, fog, reflections and occlusion.

Blind review at 960×540, Godot 4.3 Forward+ quality 2, with approved Pip and the written guides. External studio stills were unavailable. Character criteria did not apply. Every row below failed.

| Frame | Light | Colour | Materials | Form | Composition | Density | Cleanliness | Wow | Identity | Craft |
|---|---|---|---|---|---|---|---|---|---|---|
| Wide | 7 | 7 | 7 | 7 | 7 | 8 | 7 | 6 | 7 | 7 |
| Tree foot | 7 | 7 | 8 | 7 | 7 | 7 | 7 | — | 8 | 7 |
| Ground | 8 | 8 | 7 | 7 | 8 | 8 | 7 | — | 8 | 8 |
| Hill | 7 | 8 | 7 | 6 | 7 | 8 | 7 | 7 | 7 | 6 |
| Workshop | 8 | 8 | 8 | 7 | 8 | 8 | 7 | 8 | 9 | 8 |
| Home | 8 | 8 | 7 | 7 | 8 | 8 | 7 | 7 | 8 | 8 |
| Nest | 8 | 8 | 7 | 7 | 7 | 8 | 7 | 7 | 8 | 7 |
| Path | 8 | 8 | 7 | 7 | 7 | 8 | 7 | — | 8 | 7 |

Lead review needed after repeated failures. Separate the canopy from the garage and distant tree silhouettes, show rigging against open sky, move the hill perch clear of the left seed head, refine mushroom lips and grass at ground level and close the home bunting gap. Keep the protected nest comb. The wide candidate remains (4, 8.1, 16) toward (-203, 185, -265), 73° vertical FOV.

After this review, 12,968 additional shoots fan out from wood above the walk. The crown now has 39,512 sprigs of 15 leaves each. The workshop has tapered bench ends, lighter curls and softer steel highlights.

Fresh blind recheck after the additional shoots and workshop changes. Same criteria and reference limits, with the independent path at 640×360. All four remain on hold.

| Frame | Light | Colour | Materials | Form | Composition | Density | Cleanliness | Wow | Identity | Craft |
|---|---|---|---|---|---|---|---|---|---|---|
| Wide | 7 | 8 | 7 | 7 | 8 | 8 | 6 | 7 | 7 | 7 |
| Tree foot | 7 | 8 | 7 | 7 | 8 | 8 | 6 | — | 8 | 7 |
| Workshop | 8 | 8 | 8 | 7 | 7 | 8 | 6 | 7 | 9 | 8 |
| Path | 8 | 8 | 7 | 6 | 7 | 8 | 7 | — | 8 | 7 |

The judge recommends filtered clusters at distance to reduce leaf stippling, curved leaves for the view underneath, clearer platform silhouettes, moving the cream button clear of the sign and rounding the shelter lashings. Wide stayed at 1,801 draw calls. Godot 4.3 passed 54 checks across environment, wake, dandelion hill, pond mirror and shared materials with zero failures or script errors. Scale passed all 206 models. The importer LOD warning and headless dummy renderer null mesh messages persist.

### Round 4 • second modelling pass

The first blind review of this iteration failed all six views and the independent path. The second build rounds the picking perch, braids its rails and smooths the dandelion stalks. Wider asymmetric oak sails and stronger lantern spill mark the loading piers. All 19,908 sprig anchors, 53 hut positions and 353 moss placements are unchanged. The workshop has closed lamp cages, a flat shelf button, varied curls and a hanging awl. The trail has additional grit, new grass shoots, wavy mushroom lips and a reflective puddle rim. The pennants lead to the nest above the intact comb.

Godot 4.3 passed 54 checks with zero failures and no script errors. All 206 models passed scale. Terrain was level around the 22 loads, on the course and at (33.5, -11). The importer still reports an ignored non-finite LOD normal. Awaiting independent review before release.

### Independent review of 055894a • HOLD for lead

Godot 4.3 Forward+ quality 2, 960×540 and independent path at 640×360. All frames failed the 8 minimum. The judge used approved Pip and written references. External stills were unavailable. No characters were visible. Dashes indicate unscored criteria.

|Frame|Light|Colour|Materials|Form|Composition|Density|Cleanliness|Wow|Identity|Craft|
|---|---|---|---|---|---|---|---|---|---|---|
|Workshop|8|8|8|7|7|8|6|7|9|8|
|Hill|8|8|6|6|7|7|7|7|6|—|
|Wide|7|7|7|7|7|7|7|—|7|7|
|Ground|8|8|7|7|8|8|7|—|8|7|
|Home|8|8|7|7|7|8|7|7|8|7|
|Nest|8|8|6|6|7|7|7|6|8|7|
|Path|8|8|7|7|6|8|7|—|8|7|

Escalating repeated failures per the judge rubric. The workshop rack still obscures the distant road sign. Recompose the view to separate their silhouettes and keep the button inside frame. The hill needs hand-shaped foreground leaves and a clear lane to the picking perch. The low trail needs worn transitions between puddle, grit and road. S1 needs irregular pennants and a stronger focal point beyond them. Preserve the S2 fungus comb despite the suggested central passage. Sculpt the foreground glowcaps and vary the root arch instead. The wide camera at (4, 8.1, 16) looking at (-203, 185, -265), vertical FOV 73°, remains unapproved. Test a side angle that projects the tree colony against the sky and moves the house away from the crown.

### WIP • visual gate open after workshop reframe

Remote checkpoint 8872587 includes 055894a. The new local S3 camera is (8.74, 2.36, -0.43) facing (8.22, 1.34, -5.45), 53° vertical FOV. A backed shelf clears the road lettering from the rack, the axle turns toward the player, the spool moves left and quality 2 adds floor contact shade. The sign itself stays put. A west-side wide trial from (-69, 9, 64) failed with overbright foreground seeds and small platforms. Retain the existing wide as a candidate only.

|Frame|Light|Colour|Materials|Form|Composition|Density|Cleanliness|Wow|Identity|Craft|
|---|---|---|---|---|---|---|---|---|---|---|
|Workshop|7|8|7|7|7|8|7|7|9|8|
|Independent path before contact shade|7|8|7|7|7|8|7|—|8|7|
|West wide trial|6|7|6|6|7|7|7|6|6|6|

All failed. The judge still found the thimble brighter than the axle, thin roof seams, square bench edges and overlapping approach posts. Next geometry pass should thicken roof edges and open the player sightline. Godot 4.3 passed 54 checks, zero script errors. Scale passed 206 models. Workshop rendered at 960×540 Forward+ quality 2 with 1,370 calls.

### Workshop binding insert • PASS, broader gate open

The independent visual judge passed the new **binding** insert at 1280×720 in Godot 4.3 Forward+ quality 2. Reproduce with tests/yard_views.gd and `-- --ant-game-test --yard-quality=2 views=binding,workshop size=1280x720 wait=0`. Camera eye (9.09, 2.03, -2.60), target (8.05, 0.98, -4.90), vertical FOV 35°. The insert is separate from S3. Characters were absent.

|Frame|Light|Colour|Materials|Form|Composition|Density|Cleanliness|Wow|Identity|Craft|Verdict|
|---|---|---|---|---|---|---|---|---|---|---|---|
|Binding|8|8|8|8|8|8|8|8|9|9|PASS|
|Workshop S3|8|8|8|7|7|8|8|7|9|8|FAIL|

Preserve the loop through the upper button eye, three twisted plies and frayed silhouette. The bench uses carved knots and aligned grain. The axle has peeled bark, a bevelled end and amber bounce. Sawdust catches a short beam over the hub. Focus follows the workpiece only when nearby and facing it. S3 still needs stronger separation from the shelf and thimble, leaf margins with irregular seams and a shaded left edge.

All 54 checks passed across environment, wake, dandelion hill, pond mirror and shared materials. No script errors. All 206 models passed scale. Both Forward+ captures completed without errors. The headless dummy renderer still reports null mesh parameters and the model importer skips a non-finite LOD normal. No captures or caches committed.

### Round 4 checkpoint 7df5a37 · open visual gate

Godot 4.3 Forward+ quality 2, 1280×720, wait=0. The workshop has a lowered foreground mound, layered leaf roof, wound spools and more tarnished steel. The hill has a woven picking basket clear of the sun and a worn approach. All 54 environment, wake, dandelion hill, pond mirror and shared material checks passed without script errors. Scale passed for 206 models. The headless dummy renderer still reports null meshes and the importer skipped a non-finite LOD normal.

|Frame|Light|Colour|Materials|Form|Composition|Density|Cleanliness|Wow|Identity|Craft|Verdict|
|---|---|---|---|---|---|---|---|---|---|---|---|
|Workshop|8|8|7|7|8|8|7|7|9|8|FAIL|
|Hill|8|8|6|6|8|7|7|7|8|7|FAIL|
|Ground|8|8|7|7|8|8|7|—|8|7|FAIL|
|Wide|7|7|6|6|7|7|7|—|7|7|FAIL|
|Home|7|8|7|6|7|8|7|6|8|7|FAIL|
|Nest|7|8|6|6|7|8|7|6|8|7|FAIL|
|Binding|8|8|7|7|8|8|7|—|9|8|FAIL|

The earlier binding approval applies only to fd8a8bf. The new review flagged the hanging cord loop and spool grain. Keep the six seed heads, fungus comb and S1 roofs intact. The judge flagged paired pennants at home and a silhouette crossing the cyan cap in the nest. Wide remains provisional at (4, 8.1, 16) toward (-203, 185, -265), 73°. The ascent needs to read against the oak and house before cinematic use.

### S3 workshop · independent PASS

Camera (9.31, 1.87, 0.64) toward (8.40, 1.57, -5.26), vertical FOV 39°. Godot 4.3 Forward+ quality 2, 1280×720, wait=0, views=workshop,ground. Keep the pressed steel crown, bowed rack with crossed hitches, luminous canopy, suspended sawdust and axle light together. The earlier lower angle missed Wow by one point. Three distant oak trials failed miniature scale and were discarded.

|Frame|Light|Colour|Materials|Form|Composition|Density|Cleanliness|Wow|Identity|Craft|Verdict|
|---|---|---|---|---|---|---|---|---|---|---|---|
|Workshop S3|8|8|8|8|8|9|8|8|9|9|PASS|
|Low ground|8|8|7|7|8|8|8|—|8|8|FAIL|

Seat fallen leaves on the blade rather than the projecting stem. Ground contact now clears cleanliness. Close moss, dirt and mushroom profiles still need work. All 54 checks passed, no script errors, 206 models clear on scale. Dummy renderer null-mesh messages persist.

### Ground · independent PASS

Godot 4.3 Forward+ quality 2 at 1280×720, wait=0. Use ground at (1.55, 0.29, -0.04) toward (0.60, 0.73, -6.4), 46° vertical FOV. This is the low trail inspection, below the cinematic camera floor. The puddle reflects the Commons sign. Keep the cupped moss fronds, seated leaf blade, tapered hairy stems and compacted ruts. Two other low views failed on lantern crops and angular clover. The previous angle at 1080p failed on materials, form and cleanliness. The workshop approach also scored 7 on composition, separate from S3.

|Frame|Light|Colour|Materials|Form|Composition|Density|Cleanliness|Wow|Identity|Craft|Verdict|
|---|---|---|---|---|---|---|---|---|---|---|---|
|Ground, puddle bank|8|8|8|8|8|8|8|—|8|8|PASS|
|Hill, finer filaments at 56479e8|8|8|7|7|8|8|7|7|8|8|FAIL|

After the clover rebuild, 54 checks passed without script errors and 206 models passed scale. The dummy renderer still logs null meshes.

### Hill and oak review · visual gate open

S4 keeps the fixed calibration camera and six separated heads. The lift has cut twig rungs, loose fibres, twisted rope, a bound rim and alternating over-under basket reeds. The rungs use the plant shader to follow the stalk in wind. Violets have sculpted anthers and raised nectar guides. The second bloom catches the sun. A closer oak study at (-164, 72, -181) toward (-218, 109, -261), 59°, failed and is unsuitable as the opening camera.

|Frame|Light|Colour|Materials|Form|Composition|Density|Cleanliness|Wow|Identity|Craft|Verdict|
|---|---|---|---|---|---|---|---|---|---|---|---|
|Hill S4, 1280×720|8|8|7|7|8|8|7|8|8|8|FAIL|
|Oak platform study|7|7|6|6|7|7|6|7|8|6|FAIL|
|Back, ground review at 640×360|8|8|8|8|8|8|8|—|9|8|PASS|

Escalation after repeated failures. S4 still shows pointed grass at bottom centre, hard clover margins on the right and stippled fine filaments. The oak needs less luminous awnings, sculpted fungus undersides and readable landings. Home and nest regression sign-off remains open. Preserve the approved workshop and ground cameras. Godot 4.3 Forward+ quality 2 hill capture logged no errors. Environment, wake, dandelion hill, pond mirror and shared materials passed 54/54 with no script errors. Headless dummy rendering logged 81 null mesh parameters. Scale passed 206/206.

### Review through 9989ae1 · open visual gate

The old oak hollow followed the rotating trunk ring frame while the houses faced the Commons. Samples at the 14 terrace house centres put the old bark 0.7–6.7 cm in front of them. The hollow now follows the actual trunk bearing. Verified from both sides, including (-174,118,-229) toward (-201,119,-240), 57°. All 19,908 canopy sprig records are unchanged. The closer lighting study exposed the roofs but overlit the bark. The full-tree study at (12.5,7.1,13.1) toward (-210,183,-265), 72°, kept the dandelion and yard scale but lost the architecture. Neither is approved for the cinematic.

Blind reviews with approved Pip alongside, 1280×720 Godot 4.3 Forward+ quality 2. First four rows from the six-view review at 6fea80e. Last three from the subsequent oak and settlement studies. No character criteria applied. The earlier workshop and ground passes remain specific to their archived frames. The new review did not reproduce those passes.

|Frame|Light|Colour|Materials|Form|Composition|Density|Cleanliness|Wow|Identity|Craft|Verdict|
|---|---|---|---|---|---|---|---|---|---|---|---|
|S4 hill|8|8|7|7|8|8|7|8|8|8|FAIL|
|Wide original|7|8|7|7|8|8|7|7|7|7|FAIL|
|Ground|8|8|7|7|8|7|7|—|8|8|FAIL|
|S3 workshop|8|8|7|7|8|8|7|8|9|8|FAIL|
|Wide dandelion study|7|8|7|7|8|8|7|7|7|6|FAIL|
|S1 home|8|8|8|7|7|8|7|7|8|8|FAIL|
|S2 nest|8|8|7|7|8|8|7|7|8|7|FAIL|

Escalated after repeated failures. Preserve the comb and the six framed seed heads. S2 needs a deeper cool recess behind the comb and less striped boards. S1 needs clearer stem silhouettes and a stronger focus down the path. S4 needs better stem contact, violet surfaces and seed coverage. At the bank, vary grit and soften the puddle edge. At S3, fix canopy seams and leg bindings. Prioritize one continuous camera move from the canopy to the lit town for director review before selecting an opening angle.

Latest settlement build passed 54/54 checks across environment, wake, dandelion hill, pond mirror and shared materials. No script errors. Scale passed 206/206. Headless dummy renderer still reports null mesh parameters. Oak import skipped a non-finite LOD normal. No captures committed.

### Owner approval · oak village and S4 hill

The owner approved the oak village (v_oak56.png, 50fcb84) and hill (v_hill.png, 6fea80e) shown at the 1ca23ee handoff. Preserve both compositions. Reproduce with tests/yard_views.gd using `-- --ant-game-test --yard-quality=2 views=oak_village,hill size=1280x720 wait=0`. The oak village camera is (-174,118,-229) toward (-201,119,-240), 57°. S4 stays at (8.6,1.2,14.6) toward (18,5.4,6.5), 60°. These owner decisions supersede further visual iteration on those shots. The independent scores above remain historical. The full-tree wide camera is a separate view.

### S2 nest · next checkpoint after owner approval

The fungus comb and its brackets follow the left wall, exposing a cooler bend at the back. The bridge uses contoured wood grain and twisted lashings. Moved stones clear of the arch and softened the light on the comb. No changes to the approved oak or hill assets or camera values.

Blind S2 review at 1280×720, Godot 4.3 Forward+ quality 2, remains open. Light 8, colour 8, materials 7, form 7, composition 8, density 8, cleanliness 7, wow 7, identity 8, craft 7. The next issues are clover overlapping the left binding, daylight under the root arch and the matching cyan caps. All 54 automated checks passed without script errors. Scale passed 206/206. The headless dummy renderer still logged 81 null mesh parameters.

### Commons sightlines and distant oak lighting — visual gate open
Moved the west lamp with its collision and light to clear the nest from both approaches.
Turned the foreground clover and kept one roof-to-roof garland. Oak terrace bounce
and lamp gain fade in from 120 to 280 cm to keep the approved close lighting.
Camera positions unchanged. Godot 4.3 Forward+ quality 2, 1280×720, independent review.
Wide was captured before the final near-lamp adjustment. The first lamp position
obstructed the nest close-up and was rejected.

|View|Light|Colour|Material|Form|Composition|Density|Clean|Wow|Identity|Craft|
|---|---|---|---|---|---|---|---|---|---|---|
|Home|8|8|8|8|8|8|8|7|9|8|
|Nest|8|8|7|8|8|8|8|8|9|8|
|Left|8|8|8|8|7|8|7|—|9|8|
|Wide|8|8|8|7|8|8|7|7|8|8|

Remaining issues are the empty road focal point, smooth teal caps, vertical stems
and fine canopy edges. Environment, wake, hill, pond mirror and shared materials
passed 54 checks with zero failures or script errors. Scale passed all 206 models.

### Wax and spore detail — gate open
Added mottling and roughness variation to glow caps and stronger teal spill onto the boards.
Discarded trial canopy, scatter and Commons lighting changes after two reviews.
Final independent review, Godot 4.3 Forward+ quality 2 at 1280×720. Different reviewer
from the previous checkpoint. All four views still fall short of 8 across the board.

|View|Light|Colour|Material|Form|Composition|Density|Clean|Wow|Identity|Craft|
|---|---|---|---|---|---|---|---|---|---|---|
|Nest|8|8|8|7|8|8|7|8|9|8|
|Home|8|8|7|7|7|8|7|7|8|8|
|Left|8|7|7|7|7|8|7|—|8|8|
|Wide|7|7|7|7|8|8|7|7|7|7|

Next address angular clover silhouettes and stippled edges, the empty road focal point,
and separation of the oak cranes from the canopy. 54 checks passed, no script errors,
206 models passed scale.

### Home — Commons lantern garland (visual review still open)
Nest checkpoint 2087e7f is on origin. Rebuilt the Commons span at roof width with
four caged seed pods and stitched flags. Added a rolled foreground clover rim.
Regenerate both meshes with Blender 4.3 via tools/assets/environment/commons.py.
Keep full geometry for this pair to preserve tips and avoid automatic LOD warnings.
No camera changes. Godot 4.3 Forward+ quality 2, 1280×720. 54 checks passed, no
script errors, 208 models passed scale. Independent review with Pip and style guide
(five external reference frames unavailable), both below threshold.

|View|Light|Colour|Material|Form|Composition|Density|Clean|Wow|Identity|Craft|
|---|---|---|---|---|---|---|---|---|---|---|
|Home|8|8|7|7|7|8|7|7|9|8|
|Nest|8|8|7|7|8|8|7|7|9|8|

Next move the centre pod off the road axis, establish a landmark beyond it,
soften grit and sculpt curled litter. Check the daylight gap under the nest arch.

### S1 Home — independent PASS, iteration 69
A thread spool supports the five-petal windmill at the crossing. The seed pods
leave a window over the road. Added rolled foreground clover, raised leaf ribs,
a break in the sunlight and a ground fade for light shafts. Same Home camera.
Godot 4.3 Forward+ quality 2 at 1280×720. Independent judge reviewed against
approved Pip and the written guides. Character criteria inapplicable.

|View|Light|Colour|Material|Form|Composition|Density|Clean|Wow|Identity|Craft|
|---|---|---|---|---|---|---|---|---|---|---|
|Home PASS|8|8|8|8|8|8|8|8|9|8|
|Left FAIL|8|8|8|8|7|8|8|7|9|8|

Home alone cleared. Left needs an open sightline past the stems and a stronger
lead to the bridge. 54 checks passed without script errors. Scale passed 212 models.

### Side approach and Home — independent PASS, iteration 71
Clustered the tall clover away from the bridge sightline, carried the teal light
onto the planks and opened a worn approach with crumb plates and smaller intact
moss cushions. Both cameras unchanged. Godot 4.3 Forward+ quality 2, 1280×720.
Independent review against the guides and approved Pip. Character criteria N/A.

|View|Light|Colour|Material|Form|Composition|Density|Clean|Wow|Identity|Craft|
|---|---|---|---|---|---|---|---|---|---|---|
|Left PASS|8|8|8|8|8|8|8|8|9|8|
|Home PASS|8|8|8|8|8|8|8|8|9|8|

54 checks passed without script errors. Scale passed 212 models.

### Wide opening — independent PASS, iteration 79
For cinematic-director use position (-3.75, 2.67, 1.98), look at (-167, 111, -265),
vertical FOV 94°, 16:9. This is the wide preset in tests/yard_views.gd. The camera
sees the entire crown above the nest entrance and pinwheel. Keep the shaft falloff,
distant canopy light and atmospheric separation. Authored camera attributes override
the yard focus, so compare film exposure and focus to this frame before cutting.

|View|Light|Colour|Material|Form|Composition|Density|Clean|Wow|Identity|Craft|
|---|---|---|---|---|---|---|---|---|---|---|
|Wide PASS|8|8|8|8|8|8|8|8|8|8|

Godot 4.3 Forward+ quality 2, 1280×720. Character criteria N/A. Judge suggested
less glare by the right lantern, more space around the sign and clearing a cropped
petal. Near-white fraction 1.146%. The earlier alternate tree angle failed and is
not approved. Home and nest rerendered for regression inspection, no new verdict.
54 checks passed without script errors. Scale passed 213 models. Additional rolled
clover and plied lashings increase commons.glb from 5.75 to 11.34 MB.

### S2 Nest — independent PASS, iteration 83
The inner root now closes the daylight gap behind the arch. Forks follow both
shoulders. Rolled clover replaces angular ground cover along the bridge and on
the bank behind it. A ray through the offending leaf traced it to a patch near
(-6.16, -7.00). The camera, bridge and fungus comb are unchanged.

|View|Light|Colour|Material|Form|Composition|Density|Clean|Wow|Identity|Craft|
|---|---|---|---|---|---|---|---|---|---|---|
|Nest PASS|8|8|8|8|8|8|8|8|9|8|

Independent review of the final Godot 4.3 Forward+ quality 2 frame at 1280×720.
Character criteria N/A. Home, Left and Wide rerendered for regression comparison.
The separate exploratory tree angle still failed on glare across the Commons sign.
54 checks passed, no script errors. Scale passed all 215 models. The detailed
clover and backing root add 1.46 MB to commons.glb.
