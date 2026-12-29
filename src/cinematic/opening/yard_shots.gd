extends RefCounted
## 0-30 s: the back garden, and the dive into it.
const Stage = preload("res://src/cinematic/stage.gd")

class Quiet extends Stage:
	func build() -> void:
		var motes := Fx.motes(Vector3(16, 6, 16), Color(1, 0.93, 0.72, 0.5), 80, 0.16, 0.05)
		put(motes, Vector3(-14, 8, 4))

class Morning extends Stage:
	func staging() -> void:
		cue(0.0, func(): seq.ambience(&"garden", 3.0))
		var juniper = cast("juniper")
		juniper.walk([[0, 2.4, -6.5], [5.5, 1.6, -5]]).turn(5.5, Vector3(0, 1.6, 3))
		gaze(5.5, juniper, Vector3(0, 1.6, 3))
		act(6.0, juniper, &"talk")
		focus(0.0, juniper)

class Descent extends Stage:
	var column: Node3D
	var lines: Array = []
	var burden: Node3D

	func build() -> void:
		put(Fx.motes(Vector3(5, 2, 8), Color(1, 0.93, 0.72, 0.6), 60, 0.05, 0.04), Vector3(0, 2, -3))
		column = Node3D.new()
		add_child(column)
		# The working column behind the leads: two files, each with a cut leaf.
		for file in range(2):
			var line := Crowd.new().form("leafcutter", 1, 13, 1.7, 0.18, 0.08, 40 + file)
			line.position = Vector3(-1.9 + file * 3.6, 0, 0)
			line.rotation.y = PI
			column.add_child(line)
			lines.append(line)
			for i in range(13):
				if (i + file) % 3 == 2:
					continue
				var leaf := Props.leaf_load(0.9 + 0.25 * sin(i * 3.1 + file), [Color("#7fa83a"), Color("#9bbb4e"), Color("#6b9335")][i % 3])
				line.add_child(leaf)
				leaf.position = line.multimesh.get_instance_transform(i).origin + Vector3(0.05, 1.55, 0.05)
				leaf.rotation = Vector3(-0.5, 0.4 * sin(i * 2.0), 0.35)

	func staging() -> void:
		for i in range(3):
			var worker = cast("worker_leafcutter")
			var x: float = [-1.15, 0.9, -2.3][i]
			var z: float = [-10.8, -13.5, -13.9][i]
			worker.walk([[5.0, x, z], [14.5, x + 0.1, z + 12.2]])
			worker.hold(Props.leaf_load([1.05, 0.9, 1.2][i], [Color("#8fb544"), Color("#74a03a"), Color("#a0bd55")][i]), Vector3(0.05, 1.62, 0.05), Vector3(-0.45, 0.3 - i * 0.3, 0.3))
			act(4.0, worker, &"carry")
		# Pip carries a leaf far too large for him, and stops to look up at us.
		var pip = cast("pip")
		pip.walk([[4.0, -0.35, -11.5], [11.4, -0.55, -2.3]]).turn(11.4, Vector3(1.2, 0, 2.2))
		burden = pip.hold(Props.leaf_load(1.35, Color("#9cc24b")), Vector3(-0.05, 1.68, 0.12), Vector3(-0.55, 0.1, -0.2))
		act(4.0, pip, &"carry")
		mood(4.0, pip, &"determined")
		gaze(11.3, pip, Vector3(1.35, 1.3, 1.9))
		# The leaf flops over his face. He shoves it back up and carries on.
		sound(12.15, &"land", null, -10.0)
		mood(12.2, pip, &"surprised")
		mood(12.95, pip, &"determined")
		act(12.8, pip, &"cheer")
		focus(9.0, pip)
		sound(9.0, &"footstep", Vector3(0, 0, -2), -8.0)

	func update(t: float, _dt: float) -> void:
		if burden != null:
			var flop := ramp(t, 12.0, 12.2) * (1.0 - ramp(t, 12.8, 13.0))
			var spring := exp(-maxf(0.0, t - 13.0) * 4.0) * sin(maxf(0.0, t - 13.0) * 18.0) * 0.25
			burden.rotation = Vector3(lerpf(-0.55, -1.95, flop) + spring + 0.05 * sin(t * 7.0), 0.1, -0.2)
		column.position = Vector3(0, 0, -26.0 + t * 1.25)
		for line in lines:
			line.drive(t, 0.62)
