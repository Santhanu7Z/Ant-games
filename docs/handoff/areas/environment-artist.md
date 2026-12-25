# environment-artist

## State
New golden-hour light, sky, haze, terrain, planting, ant nest and the first settlements are in. No judge verdict yet.

## Next
1. Fix: path near spawn too dark, flat sky, weak haze layers, house and fence not reading, grainy clover, noisy grass.
2. Submit lighting and signature view S1.
3. Then views S2 to S4 in `docs/VISUAL_CALIBRATION.md`.

## Tools
`tests/yard_views.gd` renders several cameras in one run.

## Watch out
Depth of field with MSAA blurs everything in Godot 4.3. AgX does not exist in 4.3. World coordinates in `docs/ARCHITECTURE.md` must not move. Other areas merged an early version of this branch.
