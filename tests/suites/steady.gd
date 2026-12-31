extends RefCounted
## The Auto setting's render scale settles, on fast and slow cards alike.
const Steady = preload("res://src/steady.gd")

func run(t, _tree: SceneTree) -> void:
	# A card whose frame costs `fixed` ms plus `pixels` ms at full size.
	for card in [["slow laptop", 5.0, 30.0, 1.0], ["small card on High", 4.0, 14.0, 2.0], ["strong card", 1.0, 1.5, 2.0], ["hopeless", 30.0, 60.0, 1.0]]:
		var scale: float = card[3]
		var room := 0.0
		var changes := 0
		var low := scale
		for i in 200:
			var took: float = card[1] + card[2] * scale * scale
			room = room + 0.75 if took < Steady.WANTED * 0.8 else 0.0
			var next := Steady.choose(scale, took, card[3], room)
			if not is_equal_approx(next, scale):
				room = 0.0
				if i > 100:
					changes += 1
			scale = next
			low = minf(low, scale)
		var took: float = card[1] + card[2] * scale * scale
		t.check(changes == 0 and low >= Steady.LEAST - 0.001 and (took < Steady.WANTED * 1.1 or scale <= Steady.LEAST + 0.001), "%s settles at %.2f, %.1f ms" % [card[0], scale, took])
		if card[0] == "strong card":
			t.check(low == card[3], "a strong card never gives up a pixel")
	t.check(Steady.choose(1.0, 0.0, 2.0, 99.0) == 1.0, "no timing, no change")
	t.check(Steady.choose(1.0, Steady.guess(16.7), 1.0, 0.0) == 1.0 and Steady.choose(1.0, Steady.guess(60.0), 1.0, 0.0) == Steady.LEAST, "a card that does not say is judged by the time between pictures")
	t.check(Steady.watches(-1) and Steady.watches(0) and not Steady.watches(1) and not Steady.watches(2), "Auto and Low adapt, Medium and High are left alone")
	# 30 ms of shapes and 6 of pixels: a smaller picture would only be a worse one. The other way round it helps.
	var shapes := func(scale: float) -> Vector2: return Vector2(scale, 30.0 + 6.0 * scale * scale)
	var pixels := func(scale: float) -> Vector2: return Vector2(scale, 2.0 + 34.0 * scale * scale)
	t.check(Steady.useful(shapes.call(0.6), shapes.call(0.75)) >= 0.85, "where shapes cost the time, the picture stays sharp")
	t.check(is_equal_approx(Steady.useful(pixels.call(0.9), pixels.call(0.7)), Steady.LEAST), "where pixels do, it may shrink")
	t.check(Steady.choose(0.6, 34.0, 1.0, 0.0, 0.85) > 0.6, "and it climbs back out of a size that gained nothing")
