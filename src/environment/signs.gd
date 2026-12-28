extends Node3D
## Carved wooden signs at the junctions, and pale stones along the neutral roads.
const Layout = preload("res://src/environment/layout.gd")
const Scatter = preload("res://src/environment/scatter.gd")
## model, x, z, yaw, text
const SIGNS = [
	["sign_a", 4.4, -10.0, -0.2, "CLOVER\nCOMMONS"],
	["sign_b", -17.2, -9.8, 0.12, "PICNIC\nTRAIL"],
	["sign_b", 13.6, -3.6, 0.25, "RACE\nGROUNDS"],
	["sign_a", 33.6, -11.4, -0.65, "EAST TRAIL\nTO GARAGE"],
	["sign_a", 3.6, -36.0, 0.08, "SHARED ROAD\nTO HOUSE"],
	["sign_a", 37.2, -51.0, 0.0, "SHARED ROAD\nTO GARAGE"],
]
var kit
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	name = "Signs"
	rng.seed = 8
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.spacing_glyph = 2
	var ink: ShaderMaterial = kit.shader("sign_paint", {"wood": kit.texture("wood"), "noise_tex": kit.texture("noise")})
	for s in SIGNS:
		var node: MeshInstance3D = kit.place(self, kit.mesh(&"colonies", s[0]), kit.at(s[1], s[2], s[3], 1.0, kit.height(s[1], s[2])), 90.0)
		# Keep the three strands of the board ties separate at trail distance.
		node.lod_bias = 4.0
		var wide: bool = s[0] == "sign_a"
		var lines: PackedStringArray = s[4].split("\n")
		for i in lines.size():
			var text := TextMesh.new()
			text.text = lines[i]
			text.font = font
			# At 40 px Godot 4.3 cannot triangulate both M glyphs in COMMONS.
			# Sample at twice the resolution with the same physical em and spacing.
			text.font_size = 80
			text.pixel_size = 0.0034
			text.depth = 0.03
			text.material = ink
			var label := MeshInstance3D.new()
			label.mesh = text
			label.visibility_range_end = 45.0
			var room := (2.5 if wide else 2.2) * 0.68
			var fit := minf(1.0, room / maxf(text.get_aabb().size.x, 0.1))
			label.scale = Vector3(fit, fit, 1.0)
			label.position = Vector3(0.0, (2.10 if wide else 2.137) - i * (0.5 if wide else 0.425), 0.092)
			label.rotation.z = rng.randf_range(-0.025, 0.025)
			label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(label)
	_road_stones()

func _road_stones() -> void:
	var stones := Scatter.new(40.0, 130.0, false)
	for j in range(Layout.NEUTRAL_FROM, Layout.TRAILS.size()):
		var a: Vector2 = Layout.TRAILS[j][0]
		var b: Vector2 = Layout.TRAILS[j][1]
		var side := (b - a).normalized().orthogonal()
		for i in range(1, 16):
			for k in [-1.0, 1.0]:
				var p: Vector2 = a.lerp(b, (i + rng.randf_range(-0.3, 0.3)) / 16.0) + side * k * rng.randf_range(1.9, 2.4)
				var s := rng.randf_range(0.3, 0.5)
				stones.add(kit.mesh(&"rocks", ["stone_a", "stone_c", "stone_d"][rng.randi() % 3]),
					Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, kit.height(p.x, p.y), p.y)), Color(1.35, 1.28, 1.15))  # scale-ok: stones vary
	stones.flush(self)
