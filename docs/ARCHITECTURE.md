# Architecture and contracts

One Godot 4.3 project (Forward+, GDScript). Each area has one owner. Change another area's files only through its owner; the signatures below are what others rely on and must keep working.

| Area | Owner agent | Files |
|---|---|---|
| Characters | `character-artist` | `src/ant_model.gd`, `src/characters/`, `assets/models/characters/`, `tools/assets/characters/` |
| Environment | `environment-artist` | `src/yard.gd`, `src/environment/`, `shaders/`, `assets/models/environment/`, `assets/textures/`, `tools/assets/environment/`, rendering settings |
| Vehicles and racing | `vehicle-engineer` | `src/cart.gd`, `src/build_design.gd`, `src/race.gd`, `src/rules.gd`, `src/vehicles/`, `assets/models/vehicles/`, `tools/assets/vehicles/` |
| Creatures, combat, player | `combat-designer` | `src/player.gd`, `src/hazard.gd`, `src/combat/`, `assets/models/creatures/`, `tools/assets/creatures/` |
| Mission, story, HUD, saves | `mission-designer` | `src/world.gd`, `src/mission/`, `src/ui/`, `src/progress.gd`, `docs/LORE.md`, `tests/run_tests.gd` |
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
- **Race**: `start(design)`, `step(dt, steering, braking, throttle)`, `reset()`, `status_text()`, `drivers`, `positions`, `lateral`, `active`; signal `finished(rank, seconds)`.
- **Yard**: owns ground, sky, lights, foliage and static collision. World coordinates used by gameplay do not move: home (0,1.5), Juniper (2,-5), Moss (-4,-10), workshop (8,-5), race grid (20,-9.5), track ellipse centre (20,-19.5) radii 12×10, road kept clear 4.6 either side of the line, pond around (-25,-17), east trail to (42,-15), patio edge (-29,-99), garage step (31,-99), nest mouth (-8,-4) with the mound centred on (-11.6,-3.4), dandelion hill (18,7.5) about 4.5 high. Values are (x,z). Terrain rises off the trails; `ground_height(x,z)` gives it, and it is 0 on every trail, clearing and the track. `quality` is 0 low, 1 medium, 2 high; -1 chooses. `workshop` is true when the yard supplies the workbench.
- **Cinematic**: `begin()`, `skip()`, `elapsed`, `running`, signal `completed`. After `completed`, control returns to Pip at home with no cut.
- **Audio** (`src/audio/audio.gd`, static): `music`, `stop_music`, `current_music`, `ambience`, `sfx`, `loop_on(node, id)`, `voice(id)`, `stop_voice`, `set_bus_volume(bus, 0..1)`, `get_bus_volume(bus)`. Buses: Master, Music, Ambience, SFX, Voice; music ducks under Voice. Saving volumes is the caller's job. `explore` follows `victory` and `defeat` by itself.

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
