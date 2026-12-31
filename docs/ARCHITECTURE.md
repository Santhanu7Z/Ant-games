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
- **AntModel** (`Node3D`): set `role` before adding to the tree. `animate`, `set_locomotion(speed, grounded)`, `play_action(action)`, `set_expression(mood)`, `look_at_point(point_or_null)`. Unknown roles fall back to `worker_leafcutter`. Lists are in the script. Pip exposes `set_appearance(shell, crest, cape, show_crest, show_cape)` after readiness: defaults are the authored colours; tint and visibility are per-instance. Hair, Cape and Scarf are separately exported on the original skeleton; `appearance_socket(&"crest")` and `appearance_socket(&"cape")` provide stable head/chest bone-space mounts. A replacement flexible cape needs the original cape chain skin. This is an API hook only; save serialization and a customization menu are future work.
- **Player**: root is the foot position. `can_move`, `yaw`, `pitch`, `pivot`, `pitch_pivot`, `camera`, `visual`, `cart_attached`, `health`, `max_health`, `stamina`, `level`, `abilities`, `attack()`, `dodge()`, `take_damage(amount, from)`, `reset_vitals()`; signals `health_changed`, `stamina_changed`, `defeated`. The player reads its own attack and dodge keys (left mouse / F, Q).
- **Hazard**: `species` (`scorpion`, `spider`, `centipede`), `origin`, `target`, `strike() -> bool`; signals `caught`, `slain(species)`.
- **Cart**: `target`, `follow_enabled`, `racing`, `design`, `set_design()`, `add_cargo()`, `clear_cargo()`, static `create_pickup(kind)`.
- **Build** (`src/build_design.gd`): see `docs/VEHICLES.md`. Assembly from parts on mounts replaces the three slots. `SLOTS`, `STOCK`, `defaults()`, `options(slot)`, `count_part()`, `validate()` and `stats(design)` keep working for old designs until the mission has moved over; `stats` keys `speed`, `acceleration`, `handling`, `weight`, `durability`, `traction`, `stability` stay.
- **Race**: `start(design)`, `step(dt, steering, braking, throttle)`, `reset()`, `sabotage()`, `pigeon_due` (set before `start`, first race only), `status_text()`, `drivers`, `positions`, `lateral`, `active`; signal `finished(rank, seconds)`.
- **Yard**: owns ground, sky, lights, foliage and static collision. World coordinates used by gameplay do not move: supply-road arrival (0.85,7), Juniper (2,-5), Moss (-4,-10), workshop (8,-5), race grid (20,-9.5), old oval (20,-19.5) radii 12×10 (ground only), pond around (-25,-17), east trail to (42,-15), patio edge (-29,-99), garage step (31,-99). Values are (x,z).
- **Cinematic**: `begin()`, `skip()`, `elapsed`, `running`, signal `completed`. After `completed`, control returns to Pip at home with no cut.
- **Boot**: `menu.tscn` is the main scene. It sets `World.boot` to `new` (opening plays) or `load` (save restored, no opening). `--skip-intro` and test runs pass straight through; movie capture starts a new game.
- **Act I compatibility** — The current version 3 save in `src/progress.gd` still uses the legacy starting count of three and a load ceiling of nine. `src/rules.gd` leaves one plot after the scripted loss and caps cart rewards at three. Zero ends the run and does not overwrite a viable save. Preserve these code and test contracts in this documentation pass. The full campaign below requires a separate save migration before release.
- **Saves** (`src/saves.gd`): the running save plus one taken at the grid before each of the last five races. `World.load_path` is the one chosen.
- **Laps**: `Race.laps` is set before `start`; 1 for the first race, `Race.LAPS` (now also 1, until the owner decides) after.
- **Trolley**: `World.toggle_trolley()` (R, left shoulder). Saved as `mission.hitched` and `mission.parked`. Collecting and racing need the trolley hitched or in reach.
- **Sabotage**: one forage slot per racer, opening gum and six finds (see RACE_SABOTAGE_DESIGN.md) (`src/vehicles/race_traps.gd`); F or B button for Pip. **Pigeon**: `src/vehicles/race_ambush.gd` (rules; it always eats Onyx, who stays dead: flag `onyx_dead`, absent from the yard and `Race.absent`) and `race_pigeon.gd` (`assets/models/vehicles/pigeon.glb`, built by `tools/assets/vehicles/pigeon.py`; not judged).
- **Audio** (`src/audio/audio.gd`, static): `music`, `stop_music`, `current_music`, `ambience`, `sfx`, `loop_on(node, id)`, `voice(id)`, `stop_voice`, `set_bus_volume(bus, 0..1)`, `get_bus_volume(bus)`. Buses: Master, Music, Ambience, SFX, Voice; music ducks under Voice. Saving volumes is the caller's job. `explore` follows `victory` and `defeat` by itself.

## Full campaign contract · planned

[Story](STORY.md) sets the outcome. [Story plan](STORY_PLAN.md) sets the delivery order. Keep **current holdings**, **permanent activity unlocks** and **story milestones** distinct. The yard has 10 territories. Begin with 2, the Great Oak and the ground settlement. Race 1 always ends in the pigeon ambush and Ember’s win. Transfer the ground settlement once, leaving 1, the Great Oak. Losing the Oak at zero gives Game Over.

| Held now | Territory bout or transition |
|---|---|
| 1–2 | Act I · Land Cart Races on the 3,528 cm backyard course |
| 3–5 | Act II · Backyard Waterways Boat Races |
| 6–7 | Act III · Aerial Creature-Riding Races |
| 8–9 | Act IV · 3-Stage Backyard Triathlon |
| 10 | End territory competition and trigger the planned story resolution once, beginning with the celebration and ambush |

* **Waterways.** Launch from the Pond Landing dock onto a dedicated circuit of about 3,400 cm, targeting roughly two minutes. Run from the house downspout through the patio drainage channel and mossy runoff stream into the main pond basin. Lily-pad shortcuts and whirlpools shape the approach to the overflow sluice finish.
* **Aerial partners.** The Act II rescue establishes Pip’s partnership with Vesper, a Monarch butterfly. Ember rides a wasp. Rival colonies ride species such as dragonflies, bumblebees and moths. At Juniper’s bench, customize Vesper’s lightweight spider-silk harness and reins, bark chest and wing guards, leaf wind-visor and pollen pouches. Protect the animal without obstructing breathing or wing travel. Follow [SCALE.md](SCALE.md) throughout. One unit equals one centimetre. Measure each species and fit real-size gear without rescaling the rider or flyer.
* **Triathlon.** Land Cart → Waterways Boat → Aerial Creature Mount is a single continuous contest. Retain each entrant’s progress at both handoffs, use the corresponding build and upgrades, and settle territory only on the combined result.
* **Replay.** Preserve unlocked activities across losses and reloads. Friendly play never changes territory or advances the story result. Pip can invite friends such as Moss, Juniper, Mint, Vale and Vesper to any unlocked activity. Exclude Fire Ants, then use each invitee’s relationship points with Pip to determine acceptance. Tree Gliding from the Great Oak with custom leaf, feather, plastic-wrap or paper gliders is free-roam only. Moss remains Pip’s scout and yard combat mentor for staff deflects.
* **Difficulty.** Offer Easy, Normal and Hard at run start and in the pause menu. Apply the setting to rivals, creatures and patrols. A difficulty change leaves holdings, unlocks and scripted outcomes intact.

## Backyard and course coordinates (DIRECTION 17, 18, 25, 26)

The walls and yard floor extend to 380 and 390 cm respectively. `World._allowed` uses `Territory.walkable` for physical exploration. Ownership bounds do not fence Pip out of the outer meadow.

**Course** (`src/vehicles/race_course.gd`): a closed 3528 cm Catmull-Rom loop, the same points as `tools/track_plan.py`, road 18 cm wide, centre line 176 to 353 cm out. A place on it is (distance, lane), positive lanes the driver's right; `curvature` is signed, positive turning left. A clean lap takes 138 s at the quickest build found, about 180 s with the starter.

| From cm | Stretch | Surface | Build trait that matters |
|---|---|---|---|
| 3199 to 345 | main straight, start line | patio stone | smooth wheels, low drag |
| 345 | south-east sweeper | packed earth | drive |
| 492 | S-bends | roots | spring, stability |
| 800 | east hairpin | gravel, a climb | spring, stability |
| 1176 | north-east corner | clover | wide ribbed wheels |
| 1482 | chicane | mud, firmer line through it | wide ribbed wheels |
| 1900 | north hairpin | leaf litter; bark bridge 2180 to 2300 | spring; smooth on the bridge |
| 2500 | west chicane and hairpin | sand, a mound | bite, low sink |
| 2950 | return | packed earth | drive |

Speeds are `CartBody.PACE` times the figures in `Build.stats`; the workshop still shows the unscaled ones. `CartBody.cruise(surface)` gives the level-ground speed of a build. Brake while on the throttle and steering drifts; holding it 0.6 s gives a turbo.

The old yard's ground shader still paints the oval at (20, -19.5); the environment owner should remove or reuse it.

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

### Narration cues, script version 6
Recorded on `agent/audio-composer` (2b353f0). **Merge it together with the re-cut cinematic**; until then the old cues and pictures are in place. The beats above still describe the music. Pictures follow the words: line 6 ends on the climax, line 7 comes after the drop, and the rivals are named at 132-143 s, later than their motifs.

| Line | Start (s) | Length (s) |
|---|---|---|
| 1 | 6.0 | 8.12 |
| 2 | 30.4 | 7.56 |
| 3 | 42.6 | 6.31 |
| 4 | 58.4 | 6.86 |
| 5 | 68.4 | 6.31 |
| 6 | 77.2 | 6.68 |
| 7 | 89.6 | 4.45 |
| 8 | 95.3 | 11.52 |
| 9 | 107.9 | 7.43 |
| 10 | 116.4 | 7.34 |
| 11 | 124.8 | 6.71 |
| 12 | 132.4 | 6.31 |
| 13 | 139.6 | 3.25 |
| 14 | 143.9 | 3.55 |

## Assets
Models are built by Blender scripts in `tools/assets/` and the resulting `.glb` files are committed; regenerate rather than hand-edit. Audio comes from `tools/audio/`. Third-party material needs a licence that allows redistribution, recorded in `docs/CREDITS.md`. Keep the repository's added assets under about 150 MB in total.
