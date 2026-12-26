extends RefCounted
## Report pixel extremes alongside render cost. Pure black can indicate broken
## shading, but can also be intentional. These metrics never replace review.
static func measure(frame: Image) -> Dictionary:
	var black := 0
	var white := 0
	var pixels := frame.get_width() * frame.get_height()
	if pixels == 0:
		return {}
	for y in frame.get_height():
		for x in frame.get_width():
			var c := frame.get_pixel(x, y)
			if maxf(maxf(c.r, c.g), c.b) <= 0.0:
				black += 1
			if minf(minf(c.r, c.g), c.b) >= 250.0 / 255.0:
				white += 1
	return {"black": 100.0 * black / pixels, "white": 100.0 * white / pixels}
