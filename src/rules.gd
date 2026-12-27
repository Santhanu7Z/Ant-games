extends RefCounted
## Retained from the supplied mission patch; generalized for the campaign.
## Closed-form reference time for balancing acceleration and top speed.
static func finish_time(top: float, accel: float, length: float = 150.0) -> float:
	var ramp := top * top / (2.0 * accel)
	if ramp >= length:
		return sqrt(2.0 * length / accel)
	return top / accel + (length - ramp) / top

## Act I (docs/STORY.md). The first race is lost and leaves one plot, the tree.
## Winning after that brings the leafcutters back to three, and then the cart
## races are over: later ones move no ground. Losing the last plot ends the game.
const CARTS_WIN := 3
const LAST_PLOT := 1

static func territory_after(current: int, won: bool, races_before: int = 1, settled: bool = false) -> int:
	if settled:
		return current
	if won:
		return maxi(current, CARTS_WIN)
	return mini(current, LAST_PLOT) if races_before == 0 else maxi(0, current - 1)
