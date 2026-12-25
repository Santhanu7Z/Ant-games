# vehicle-engineer

## State
All nine parts and their pickups are modelled; the twig cart is the most refined. New driving simulation, race course and rival drivers exist in `src/vehicles/`, unfinished. No judge verdict yet.

Building from finds works as data: `src/vehicles/catalogue/`, `assembly.gd`, `assembly_stats.gd`, with `tests/suites/vehicles.gd`. `Build` converts old three-slot designs. The models for the new finds do not exist yet and `cart_visual.gd` still draws only the old slots.

## Next
1. `cart_visual.gd` from `Assembly.layout()`.
2. Finish the driving simulation on the computed statistics, including wind and sail.
3. Model set 1. Submit the plastic spoon cart with a wrap sail to the judge before the rest.
4. Parts falling off, rival builds, race balance, then set 2.

## Tools
`tools/assets/vehicles/build_parts.py` rebuilds; `tests/dev/cart_lineup.gd` shows every option.

## Watch out
Keep the `Cart`, `Build` and `Race` contracts.
