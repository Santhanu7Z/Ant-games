# vehicle-engineer

## State
All nine parts and their pickups are modelled; the twig cart is the most refined. New driving simulation, race course and rival drivers exist in `src/vehicles/`, unfinished. No judge verdict yet.

## Next
1. Build `docs/VEHICLES.md`: catalogue and assembly rules first, with tests, and converted old designs.
2. Finish the driving simulation on the computed statistics, including wind and sail.
3. Model set 1. Submit the plastic spoon cart with a wrap sail to the judge before the rest.
4. Parts falling off, rival builds, race balance, then set 2.

## Tools
`tools/assets/vehicles/build_parts.py` rebuilds; `tests/dev/cart_lineup.gd` shows every option.

## Watch out
Keep the `Cart`, `Build` and `Race` contracts.
