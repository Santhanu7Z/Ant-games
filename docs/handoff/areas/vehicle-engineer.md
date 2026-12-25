# vehicle-engineer

## State
All nine parts and their pickups are modelled; the twig cart is the most refined. New driving simulation, race course and rival drivers exist in `src/vehicles/`, unfinished. No judge verdict yet.

## Next
1. Finish and test the driving simulation and its link to `src/race.gd`; add `tests/suites/vehicles.gd`.
2. Bring every part to the quality of the twig cart corner.
3. Submit one cart corner, then the full cart, to the judge.

## Tools
`tools/assets/vehicles/build_parts.py` rebuilds; `tests/dev/cart_lineup.gd` shows every option.

## Watch out
Keep the `Cart`, `Build` and `Race` contracts.
