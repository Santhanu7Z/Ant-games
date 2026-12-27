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
