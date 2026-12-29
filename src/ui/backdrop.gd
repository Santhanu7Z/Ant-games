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
	// Lost ground: a cold evening. Pip falls into shadow and the last low light
	// lies on the empty cart. Places are measured on the picture itself.
	vec3 cold = mix(vec3(grey), c, 0.30) * vec3(0.30, 0.33, 0.52);
	vec2 at = UV * vec2(1.777, 1.0);
	float cart = 1.0 - smoothstep(0.05, 0.42, length((at - vec2(1.49, 0.66)) * vec2(0.80, 1.35)));
	float sky = smoothstep(0.62, 0.0, UV.y) * smoothstep(0.62, 1.0, UV.x);
	vec3 warm = c * vec3(1.02, 0.66, 0.36);
	cold = mix(cold, warm, cart * 0.80);
	cold += grey * grey * sky * vec3(0.34, 0.12, 0.05);
	// Bright eyes and smile sink into the dark of his face; only light pixels change.
	float head = 1.0 - smoothstep(0.93, 1.0, length((at - vec2(1.169, 0.308)) / vec2(0.099, 0.080)));
	cold = mix(cold, min(cold, vec3(0.030, 0.028, 0.045)), head);
	float chest = 1.0 - smoothstep(0.72, 1.10, length((at - vec2(1.158, 0.435)) / vec2(0.080, 0.068)));
	cold *= 1.0 - chest * 0.5;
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
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = GRADE
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("dusk", dusk)
	picture.material = material
	add_child(picture)
	var fit := func():
		# Always fills the window; on a wide one more is cut from the ground than the top.
		var full := picture.texture.get_size() * maxf(size.x / picture.texture.get_width(), size.y / picture.texture.get_height())
		picture.size = full
		picture.position = (size - full) * Vector2(0.5, 0.3)
	resized.connect(fit)
	fit.call()
	_motes()

## Wide windows show more picture here, not black bars.
func _enter_tree() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

func _exit_tree() -> void:
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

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
