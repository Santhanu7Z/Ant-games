extends Control
## The picture behind the menu and Game Over (supplied by the owner), with a few
## drifting motes. Its dark left side holds the type. `dusk` 1 is the lost colony.
const Look = preload("res://src/ui/look.gd")
const GRADE := """
shader_type canvas_item;
uniform float dusk = 0.0;
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	// Lost ground: colour drains into a cold evening, lamps keep a little warmth.
	vec3 cold = mix(vec3(grey), c, 0.22) * vec3(0.50, 0.55, 0.82);
	c = mix(c, cold, dusk);
	// Night closes in from the edges, and the last of a red sunset dies on the fence.
	float last = smoothstep(0.55, 0.05, distance(UV * vec2(1.0, 0.62), vec2(0.93, 0.04)));
	c += vec3(0.42, 0.09, 0.02) * last * dusk * (0.35 + grey);
	c *= 1.0 - dusk * smoothstep(0.35, 1.0, UV.y) * 0.42;
	vec2 d = (UV - 0.5) * vec2(1.0, 1.15);
	c *= 1.0 - smoothstep(0.42, 0.85, length(d)) * (0.18 + 0.4 * dusk);
	COLOR = vec4(c, 1.0);
}
"""

var dusk: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.texture = Look.art("menu_backdrop")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = GRADE
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("dusk", dusk)
	picture.material = material
	add_child(picture)
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_motes()
	if dusk > 0.5:
		_dead_leaves()

func _motes() -> void:
	var dot := GradientTexture2D.new()
	dot.width = 16
	dot.height = 16
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.86, 0.52, 0.85))
	fade.set_color(1, Color(1.0, 0.75, 0.35, 0.0))
	dot.gradient = fade
	var motes := CPUParticles2D.new()
	motes.texture = dot
	motes.amount = 40
	motes.lifetime = 14.0
	motes.preprocess = 14.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	var view := get_viewport_rect().size
	motes.position = view * 0.5
	motes.emission_rect_extents = view * 0.5
	motes.gravity = Vector2(2, 3 if dusk > 0.5 else -4)
	motes.initial_velocity_min = 2.0
	motes.initial_velocity_max = 9.0
	motes.spread = 180.0
	motes.scale_amount_min = 0.25
	motes.scale_amount_max = 0.9
	motes.modulate.a = 0.7 - 0.4 * dusk
	add_child(motes)

## Withered clover leaves coming down over the lost ground.
func _dead_leaves() -> void:
	var leaves := CPUParticles2D.new()
	leaves.texture = Look.art("plot")
	leaves.amount = 26
	leaves.lifetime = 12.0
	leaves.preprocess = 12.0
	leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	var view := get_viewport_rect().size
	leaves.position = Vector2(view.x * 0.5, -40.0)
	leaves.emission_rect_extents = Vector2(view.x * 0.55, 20.0)
	leaves.direction = Vector2(0.25, 1.0)
	leaves.spread = 25.0
	leaves.gravity = Vector2(4, 6)
	leaves.initial_velocity_min = 25.0
	leaves.initial_velocity_max = 60.0
	leaves.angle_min = -180.0
	leaves.angle_max = 180.0
	leaves.angular_velocity_min = -50.0
	leaves.angular_velocity_max = 50.0
	var width := float(leaves.texture.get_width())
	leaves.scale_amount_min = 16.0 / width
	leaves.scale_amount_max = 52.0 / width
	leaves.color = Color(0.56, 0.27, 0.12, 0.92)
	add_child(leaves)
