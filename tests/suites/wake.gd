extends RefCounted
const Wake = preload("res://src/environment/wake.gd")
const Layout = preload("res://src/environment/layout.gd")

func run(t, _tree) -> void:
	var w := Wake.new()
	var p := Vector3(-25, -1.2, -17)
	t.check(not w.update(0.02, Vector3.ZERO, true), "dry trails do not create water rings")
	t.check(not w.update(0.02, p + Vector3.UP * 2.0, true), "jumping above water makes no wake")
	t.check(w.update(0.02, p, true) and w.rings[0].w == 1.0, "pond entry creates a full ring")
	w.update(0.2, p + Vector3.RIGHT * 0.25, true)
	t.check(w.rings[1].w == 0, "small shifts while wading make no repeated rings")
	w.update(0.2, p + Vector3.RIGHT * 0.5, true)
	t.check(w.rings[1].w > 0 and w.rings[0].x == p.x, "wading leaves a second ring behind the player")
	w.update(1.0, p + Vector3.RIGHT * 0.5, true)
	t.check(not w.update(0.1, p + Vector3.RIGHT * 0.5, true), "still water stops sending shader updates")
	var q: Vector4 = Layout.PUDDLES[0]
	var shoe := Vector3(q.x, 0, q.y)
	t.check(not w.update(0.1, shoe, false), "a hidden player cannot disturb a puddle")
	t.check(w.update(0.1, shoe, true) and w.rings[2].w < 1 and w.rings[2].w > 0, "shallow puddle takes a gentler footprint")
	for i in 20:
		w.update(0.15, p + Vector3.RIGHT * (i % 2), true)
	t.check(w.rings.size() == 4 and w.rings[0].w > 0, "wake reuses four shader slots")
