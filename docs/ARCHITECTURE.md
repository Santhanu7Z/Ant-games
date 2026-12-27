# Architecture and contracts

One Godot 4.3 project (Forward+, GDScript). Each area has one owner. Change another area's files only through its owner; the signatures below are what others rely on and must keep working.

| Area | Owner agent | Files |
|---|---|---|
| Characters | `character-artist` | `src/ant_model.gd`, `src/characters/`, `assets/models/characters/`, `tools/assets/characters/` |
| Environment | `environment-artist` | `src/yard.gd`, `src/environment/`, `shaders/`, `assets/models/environment/`, `assets/textures/`, `tools/assets/environment/`, rendering settings |
| Vehicles and racing | `vehicle-engineer` | `src/cart.gd`, `src/build_design.gd`, `src/race.gd`, `src/rules.gd`, `src/vehicles/`, `assets/models/vehicles/`, `tools/assets/vehicles/` |
| Creatures, combat, player | `combat-designer` | `src/player.gd`, `src/hazard.gd`, `src/combat/`, `assets/models/creatures/`, `tools/assets/creatures/` |
| Mission, story, HUD, saves | `mission-designer` | `menu.tscn`, `src/world.gd`, `src/mission/`, `src/ui/`, `src/progress.gd`, `docs/LORE.md`, `tests/run_tests.gd` |
| Cinematic | `cinematic-director` | `src/cinematic.gd`, `src/cinematic/`, `cinematic.yml` |
| Audio | `audio-composer` | `src/audio/`, `assets/audio/`, `tools/audio/` |
| Visual gate | `visual-judge` | reads and renders everything, edits nothing |
| Review and integration | `qa-reviewer` | reads everything |

Anyone may add a suite for their own area in `tests/suites/`.

## Contracts
- **Scale**: 1 unit = 1 cm for everything (`docs/SCALE.md`). `tools/check_scale.py` must report no problems before an area merges.
- **AntModel** (`Node3D`): set `role` before adding to the tree. `animate`, `set_locomotion(speed, grounded)`, `play_action(action)`, `set_expression(mood)`, `look_at_point(point_or_null)`. Unknown roles fall back to `worker_leafcutter`. Lists are in the script.
- **Player**: root is the foot position. `can_move`, `yaw`, `pitch`, `pivot`, `pitch_pivot`, `camera`, `visual`, `cart_attached`, `health`, `max_health`, `stamina`, `level`, `abilities`, `attack()`, `dodge()`, `take_damage(amount, from)`, `reset_vitals()`; signals `health_changed`, `stamina_changed`, `defeated`. The player reads its own attack and dodge keys (left mouse / F, Q).
- **Hazard**: `species` (`scorpion`, `spider`, `centipede`), `origin`, `target`, `strike() -> bool`; signals `caught`, `slain(species)`.
- **Cart**: `target`, `follow_enabled`, `racing`, `design`, `set_design()`, `add_cargo()`, `clear_cargo()`, static `create_pickup(kind)`.
- **Build** (`src/build_design.gd`): see `docs/VEHICLES.md`. Assembly from parts on mounts replaces the three slots. `SLOTS`, `STOCK`, `defaults()`, `options(slot)`, `count_part()`, `validate()` and `stats(design)` keep working for old designs until the mission has moved over; `stats` keys `speed`, `acceleration`, `handling`, `weight`, `durability`, `traction`, `stability` stay.
- **Race**: `start(design)`, `step(dt, steering, braking, throttle)`, `reset()`, `sabotage()`, `pigeon_due` (set before `start`, first race only), `status_text()`, `drivers`, `positions`, `lateral`, `active`; signal `finished(rank, seconds)`.
- **Yard**: owns ground, sky, lights, foliage and static collision. World coordinates used by gameplay do not move: home (0,1.5), Juniper (2,-5), Moss (-4,-10), workshop (8,-5), race grid (20,-9.5), track ellipse centre (20,-19.5) radii 12×10, pond around (-25,-17), east trail to (42,-15), patio edge (-29,-99), garage step (31,-99). Values are (x,z).
- **Cinematic**: `begin()`, `skip()`, `elapsed`, `running`, signal `completed`. After `completed`, control returns to Pip at home with no cut.
- **Boot**: `menu.tscn` is the main scene. It sets `World.boot` to `new` (opening plays) or `load` (save restored, no opening). `--skip-intro` and test runs pass straight through; movie capture starts a new game.
- **Territory**: 0..9 plots, starting at 3. At 0, closing the result card shows Game Over. A campaign with no land is never written, so Load Game offers only saves from before it.
- **Saves** (`src/saves.gd`): the running save plus one taken at the grid before each of the last five races. `World.load_path` is the one chosen.
- **Laps**: `Race.laps` is set before `start`; 1 for the first race, `Race.LAPS` (3) after.
- **Trolley**: `World.toggle_trolley()` (R, left shoulder). Saved as `mission.hitched` and `mission.parked`. Collecting and racing need the trolley hitched or in reach.
- **Sabotage**: two gum wads per racer (`src/vehicles/race_traps.gd`); F or B button for Pip. **Pigeon**: `src/vehicles/race_ambush.gd` (rules; it always eats Onyx, who stays dead: flag `onyx_dead`, absent from the yard and `Race.absent`) and `race_pigeon.gd` (stand-in model, not judged).
- **Audio** (`src/audio/audio.gd`, static): `music`, `stop_music`, `current_music`, `ambience`, `sfx`, `loop_on(node, id)`, `voice(id)`, `stop_voice`, `set_bus_volume(bus, 0..1)`, `get_bus_volume(bus)`. Buses: Master, Music, Ambience, SFX, Voice; music ducks under Voice. Saving volumes is the caller's job. `explore` follows `victory` and `defeat` by itself.

## Backyard and course coordinates (DIRECTION 17 and 18)
**In this branch**: play ends 112 cm from the origin; the race is the 69.25 cm oval above, one lap for the first race (about 15 s) and three after.

**On `agent/environment-artist` (e0e76da), not merged, no judge PASS**: edging moves to 380 cm on the west, south and east (`boundary.gd` `EDGE`), with `YARD_HALF` 390. That is 11.5 times the old square. Patio and garage step stay at their old coordinates. `Territory.bounds` still stops at 115, so the player cannot yet walk the outer meadow under campaign rules.

**Planned cross-country course, not built.** A closed Catmull-Rom loop through these (x, z) points, start/finish at the first:

| Sector | Points | Surface and ground | Build trait that should matter |
|---|---|---|---|
| Start meadow | (0,190) (110,215) (215,270) | packed earth, gentle rolls | top speed |
| East roots | (305,215) (275,120) (320,20) | root ridges | spring |
| Gravel run | (255,-75) (305,-190) (215,-285) | loose gravel | stability |
| North mire | (95,-235) (-15,-300) (-130,-250) | mud and puddles | low sink, bite |
| Leaf litter | (-240,-295) (-315,-200) (-250,-95) | uneven leaves, a bark bridge | durability |
| West sand | (-325,10) (-265,105) | dry sand, a mound | traction |
| Home straight | (-310,225) (-195,285) (-95,215) | moss and earth, open to wind | sail |

`python3 tools/track_plan.py` reports 2437 cm, tightest radius 24 cm, never within 190 cm of the origin. A lap takes about 174 s at an average 14 cm/s; carts now average 7.4 to 8.4 cm/s, so about 5 minutes. The first race is one lap (DIRECTION 24).

Building it needs, together: `race_course.gd` (spline, height, surface), `race_track.gd` and `track_decor.gd` (chunked meshes), the rival driver and camera, yard ground, collision and planting masks under the route, and `Territory`.

## Audio ids
Music: `opening`, `explore`, `workshop`, `race`, `danger`, `victory`, `defeat`. Ambience: `garden`, `pond`, `battle`.
Sfx: `footstep`, `jump`, `land`, `staff_swing`, `hit`, `hurt`, `pickup`, `craft`, `ui_move`, `ui_accept`, `ui_back`, `cart_roll`, `boost`, `sticky`, `countdown`, `go`, `horn`, `clash`, `rain`, `splash`, `crowd`, `chitter`, `creature_hiss`, `creature_hit`.

## Opening timeline (150 s, shared by cinematic and music)
| Time | Beat | Music |
|---|---|---|
| 0–16 | Establishing: whole backyard at human scale | Solo woodwind, strings, dawn |
| 16–30 | Descent to ant scale | Harp and rising strings |
| 30–58 | A century of history | Somber low strings |
| 58–90 | War | Percussion, brass; climax at 84, abrupt drop at 88 |
| 90–112 | The white petal and the truce | Fragile solo, then warmth |
| 112–134 | Pip, his friends, the rival leaders | Pip's theme, then a hint of each rival |
| 134–150 | Preparing for the race; hand over to the player | Theme swells, resolves into `explore` |

## Assets
Models are built by Blender scripts in `tools/assets/` and the resulting `.glb` files are committed; regenerate rather than hand-edit. Audio comes from `tools/audio/`. Third-party material needs a licence that allows redistribution, recorded in `docs/CREDITS.md`. Keep the repository's added assets under about 150 MB in total.
