# Vehicles: build it out of what you find

Owner's brief: creative vehicles made from things lying about in a backyard, such as a plastic spoon as the base, pieces of thrown-away toys, and plastic wrap that catches the wind like a boat's sail. What you collect **and how you put it together** decides the vehicle, with a lot of variation.

This replaces the three fixed slots (27 possible carts).

## How building works
1. Pick a **base**. It has mounts: axle, deck, mast, nose, tail and side.
2. Put any part you own on any mount that accepts it. Each mount can slide a few steps and turn in 45-degree steps, so the same parts make different vehicles.
3. Some parts add mounts of their own: a pencil makes a mast, a toy brick makes a second deck, a paperclip makes an outrigger.
4. The **lashing** you use (thread, rubber band, chewing gum, twist tie) decides how firm and how springy the joints are.
5. A build is legal with a base, at least three points touching the ground (wheels or skids), a seat for Pip and one source of drive. Three wheels, six wheels, odd sizes and lopsided carts are all allowed. The bench shows what is wrong in plain words but never tidies a strange idea away.
6. A test push at the bench lets the cart roll and settle, so a bad balance is visible before the race.

## Placement matters
Statistics are computed from the assembly, never looked up per part:

| You do | It changes |
|---|---|
| Heavy parts high up | Tips over in corners |
| Weight to one side | Pulls to that side |
| Wheels far apart | Stable, slower to turn |
| Big wheels at the back, small in front | Nose down: fast, digs into soft ground |
| Fewer wheels | Less drag, less grip |
| Large sail | Strong in a tailwind, a brake in a headwind; higher up is stronger and tippier |
| Drive behind or ahead of the middle | Pushes (loose tail) or pulls (steady) |
| Parts on the nose | Armour or a ram, and less air |
| Springy lashings | Smooth over roots, vague steering |

**Wind** runs across the race track and changes by section, shown by drifting seeds, bending grass and pennants. The driver can drop and raise the sail with one button, so a sail is a skill and not a flat bonus.

Parts loosen and fall off when hit hard. A lost part really changes the balance, can be run over by others, and can be collected again after the race.

## Catalogue
**Set 1** is needed for the first mission. Finish it to judge-PASS quality before starting set 2.

| Kind | Set 1 | Set 2 |
|---|---|---|
| Base | Plastic spoon (bowl is the seat), twig frame, sardine tin lid | Toy car shell, ice lolly sticks, half walnut shell, old toothbrush, matchbox |
| Wheels | Buttons, bottle caps, toy car wheels | Metal washers, thread spools, acorn caps, marbles in wire cages, pen cap rollers |
| Skids | Paperclip runners | Split pea pod, broken comb |
| Drive | Rubber band on a pencil stub, plastic wrap sail, wind-up toy motor | Winged-seed propeller, spring launcher, balloon scrap jet, toy windmill |
| Structure | Pencil mast, toy brick | Drinking straw, hair grip, clothes-peg clamp |
| Lashing | Thread, rubber band | Chewing gum, twist tie |
| Extras | Bottle cap shield, feather fin | Birthday candle headlamp, bell, bent fork ram, leaf canopy, sticker and paint finishes |

The existing leaf, matchstick, spring and seed models become set 2 parts. Nothing already sculpted is thrown away.

- Everything is something a person lost or threw away, at its true size beside an ant, worn by weather: sun-faded plastic, scratches, tooth marks, a faint moulded pattern. Never a real brand, logo or recognisable commercial toy.
- Plastic must look like plastic: light passes through the spoon's edge and the wrap, with creases and sharp highlights.
- Joints must look tied, wedged or stuck by an ant.

## Rivals
Each builds in character: Onyx a slow walnut and matchstick fortress; Ember a stripped toy car shell with a wind-up motor; Mint a tiny three-wheeler nearly all sail; Vale an elegant spool cart with something hidden under a wrapper.

## Data
A design is plain data that saves to JSON:
```
{"base": "spoon", "lashing": "thread", "parts": [
  {"id": "button", "mount": "axle_fl", "slide": 0, "turn": 0},
  {"id": "pencil", "mount": "mast", "slide": 1, "turn": 0},
  {"id": "wrap_sail", "mount": "pencil/top", "slide": 0, "turn": 2}]}
```
- `src/vehicles/catalogue/` holds one entry per part: name, kind, mass, size, the mounts it fits, the mounts it adds, drag, grip, strength, drive curve. Adding a part means one entry and one model, no other code.
- `src/vehicles/assembly.gd`: `mounts(design)`, `can_attach(design, id, mount)`, `attach`, `detach`, `problems(design) -> Array[String]`, `stats(design)`. No scene or interface code.
- `Build` in `src/build_design.gd` stays as the public face. `stats()` keeps its current keys and adds `drag`, `sail_area`, `balance` (x, y, z), `ground_points` and `pull`. It accepts old three-slot designs and converts them, so the mission keeps working and old saves still load.

## Who does what
| Owner | Work |
|---|---|
| `vehicle-engineer` | Catalogue, assembly rules, statistics, models, wind and sail driving, parts falling off, rival builds, tests |
| `mission-designer` | Bench interface (drag parts onto mounts, turn, slide, test push), inventory, finding parts in the world, dialogue and journal text |
| `environment-artist` | Believable litter spots where parts are found, for example a forgotten picnic, a toy half buried in the flower bed, the recycling bin's corner |

Tests: every single part can be used in a legal build; a few hundred random legal builds all drive, none reach nonsense speeds, and no single build wins every race.
