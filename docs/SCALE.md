# Scale

Owner's rule: the size of everything must make sense and stay consistent.

**1 game unit = 1 centimetre of the real world.** Pip is 1.5 cm tall, so he is 1.5 units. A 12 cm drinks can is 12 units. If you know an object's real size, you know its size in the game. There is no second scale for vehicles, races, cutscenes, menus or distant scenery.

## Rules
1. **Model at true size and place at scale 1.** Look up the real measurement first and put it in `docs/scale.json`.
2. **Never shrink or enlarge an object to make it fit.** Choose a thing that really is that size, or snap, tear or cut a piece off a bigger one. A whole dessert spoon (16 units) is too big for a cart; an ice cream taster spoon with its handle snapped off (about 4.5 x 2) is right.
3. **The same object is the same size everywhere:** on the ground, on the trolley, on the bench, in the race and in the film.
4. **A character has one height**, set in its model. No shot, race or menu rescales anyone.
5. **Natural things vary** by 0.75 to 1.3 around their size. Manufactured things don't vary.
6. **Detail follows size.** Wood grain, plastic seams, soil grains, water drops (0.2 to 0.5 across) and dust must be right for a centimetre world. A twig that is 0.4 thick has a few ridges, not plank grain.
7. **Distance stays honest.** A person is about 170 units, a fence picket 90, a house 600. Put them far away and let haze soften them. Do not build a small copy nearby.
8. For anything new, stand it beside Pip in a render before finishing it.

## Characters (height without antennae or headgear)
| Who | Units | Beside Pip |
|---|---|---|
| Pip | 1.5 | |
| Mint | 1.8 | wiry |
| Elder Thistle | 1.9 | stooped; about 2.2 if he stood straight |
| Juniper | 2.0 | slim |
| Moss | 2.1 | broad |
| Ordinary workers | 1.9 to 2.3 | |
| Vale | 2.6 | very thin |
| Ember | 2.7 | tallest of the fire ants |
| Onyx | 3.0 | twice Pip's height, about four times his bulk |

## Common finds
| Thing | Real size in cm | Use beside a 1.5 ant |
|---|---|---|
| Shirt button | 0.9 to 1.1 | Wheel |
| Toy car wheel | 0.8 to 1.2 | Wheel |
| Toothpaste tube cap | 1.2 to 1.5 | Wheel or seat |
| M5 to M10 washer | 1.0 to 2.0 | Wheel |
| Crown bottle cap | 2.9 to 3.2 | One huge rear wheel, a hull, a shield; not four small wheels |
| Coin | 1.8 to 2.5 | Big wheel, shield, ballast |
| Marble | 1.6 | Ball wheel |
| Match | 4.3 to 4.8 long, 0.2 thick | Beam, axle, mast |
| Paperclip | 3.0 | Bent into runners |
| Button battery | 1.0 to 2.0 | Heavy drive |
| AA battery | 5.0 x 1.4 | A landmark or very heavy base |
| Taster spoon, snapped | 4 to 5 x 2 | Base |
| Lolly stick, snapped | 1 wide, 3 to 6 long | Deck |
| Acorn cap | 1.3 to 1.8 | Wheel, hat, seat |
| Half walnut shell | 3.0 x 2.5 | Base |
| Clothes peg | 7.0 | Snap into halves, or a landmark |
| Pencil stub | 0.7 thick, 2 to 5 long | Mast, drive drum |
| Sewing bobbin | 2.0 | Big wheel, winch |
| Maple seed | 3 to 4 | Propeller |
| Winged beetle case | 0.8 to 1.5 | Fairing |

A finished cart is about 3 to 6 long and 2 to 3 wide.

## What was wrong when this was written
Implied scale ranged from about 0.5 cm to 10 cm per unit:
- **Backdrop:** pickets 21 (should be about 90), house 57 (about 600), trees 47 to 57 (400 or more), too close to the play area.
- **Bottle cap wheels** 0.76 (about 3). **Matchsticks** 2.5 and 1.2 (about 4.5).
- **Carts** shrink to 80% in the race, with separately scaled riders. **Cargo** shrinks to 56% on the trolley.
- **Drinks can** is enlarged by 1.27 when placed. The water the ants call the Pond is really a puddle; its lily pads are the tiny floating kind.
- **Ember** is 1.10, 1.12 or 1.15 depending on the shot.

## Fixing the backdrop without moving the game
Gameplay coordinates stay where they are; the 76 by 74 play area really is about three quarters of a metre of lawn. What sits at the "house" and "garage" coordinates becomes what an ant would find there: the edge of the patio and the garage step, slabs 4 to 15 high. The real house, fence and trees stand far beyond them at true size, simple, few and hazy. The camera's far limit and fog must be set for this.

## Check it
```bash
python3 tools/check_scale.py            # models against docs/scale.json, and rescaling in code
```
It must report no problems before an area merges. When rescaling is a real effect (squash and stretch, a wave growing, scattered plants), end that line with `# scale-ok: reason`.
