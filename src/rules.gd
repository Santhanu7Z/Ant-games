extends RefCounted
## Retained from the supplied mission patch; generalized for the campaign.
## Closed-form reference time for balancing acceleration and top speed.
static func finish_time(top: float, accel: float, length: float = 150.0) -> float:
	var ramp := top * top / (2.0 * accel)
	if ramp >= length:
		return sqrt(2.0 * length / accel)
	return top / accel + (length - ramp) / top

static func territory_after(current: int, won: bool) -> int:
	return clampi(current + (1 if won else -1), 1, 9)
