extends Control
## The picture behind the menu and Game Over (supplied by the owner), with a few
## drifting motes. Its dark left side holds the type. `dusk` 1 is the lost colony.
const Look = preload("res://src/ui/look.gd")
const GRADE := """
shader_type canvas_item;
uniform float dusk = 0.0;
uniform sampler2D pip_mask : filter_linear;
// Where the window is wider than the picture, its dark edge runs on into the fill.
uniform float feather = 0.0;
float pool(vec2 uv, vec2 at, vec2 r) {
	return 1.0 - smoothstep(0.35, 1.0, length((uv - at) / r));
}
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	// Lost ground: colour drains into a cold evening, lamps keep a little warmth.
	// The midtones are pressed down, so that the shade stays deep and blue.
	vec3 cold = mix(vec3(grey), c, 0.25) * mix(0.55, 1.0, smoothstep(0.1, 0.8, grey)) * vec3(0.40, 0.45, 0.82);
	c = mix(c, cold, dusk);
	if (dusk > 0.0) {
		vec3 lit = texture(TEXTURE, UV).rgb;
		// A faint cold haze behind Pip, so that his outline reads.
		c += vec3(0.04, 0.055, 0.12) * pool(UV, vec2(0.645, 0.45), vec2(0.17, 0.55)) * dusk;
		// One low warm lamp under the cart bed: it lights the ground, the posts
		// and the wheels, and falls off all round.
		float lamp = pool(UV, vec2(0.833, 0.765), vec2(0.19, 0.27));
		c = mix(c, lit * vec3(1.05, 0.62, 0.30), lamp * dusk * 0.85);
		float ember = pool(UV, vec2(0.828, 0.775), vec2(0.055, 0.055));
		c += vec3(0.34, 0.16, 0.035) * ember * dusk;
		// Pip stands in shadow: clay, scarf and staff hand still there, but dim.
		float body = smoothstep(0.35, 0.9, texture(pip_mask, UV).r);
		float grey_lit = dot(lit, vec3(0.299, 0.587, 0.114));
		vec3 shade = mix(vec3(grey_lit), lit, 0.45) * vec3(0.50, 0.53, 0.76);
		// His face is turned from the light and out of focus: the head keeps its
		// round form and a catchlight, and the smile is lost.
		float face = pool(UV, vec2(0.657, 0.315), vec2(0.085, 0.13));
		vec3 soft = vec3(0.0);
		for (int i = 0; i < 12; i++) {
			float a = float(i) * 0.5236;
			soft += texture(TEXTURE, UV + vec2(cos(a), sin(a) * 1.78) * (i % 2 == 0 ? 0.014 : 0.007)).rgb;
		}
		vec3 blurred = vec3(dot(soft / 12.0, vec3(0.3, 0.6, 0.1))) * vec3(0.36, 0.40, 0.62);
		float crown = pool(UV, vec2(0.668, 0.265), vec2(0.05, 0.085));
		shade = mix(shade, blurred + vec3(0.035, 0.045, 0.09) * crown, face * 0.85);
		float glint = max(pool(UV, vec2(0.647, 0.284), vec2(0.0045, 0.008)), pool(UV, vec2(0.695, 0.277), vec2(0.0035, 0.007)));
		shade += vec3(0.30, 0.34, 0.45) * glint;
		c = mix(c, shade, body * dusk);
		// The lamp puts a warm edge on the side of him that faces the cart.
		float rim = max(0.0, body - texture(pip_mask, UV + vec2(0.0022, -0.001)).r);
		c += vec3(0.42, 0.20, 0.05) * rim * dusk * pool(UV, vec2(0.74, 0.66), vec2(0.14, 0.42));
	}
	vec2 d = (UV - 0.5) * vec2(1.0, 1.15);
	c *= 1.0 - smoothstep(0.42, 0.85, length(d)) * (0.18 + 0.4 * dusk);
	COLOR = vec4(c, feather > 0.0 ? smoothstep(0.0, feather, UV.x) : 1.0);
}
"""

var dusk: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	# The dark of the picture's left side, for a window wider than it can cover.
	var fill := ColorRect.new()
	fill.color = Color("#0a1005") if dusk < 0.5 else Color("#090a0d")
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	fill.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.texture = Look.art("menu_backdrop")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = GRADE
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("dusk", dusk)
	material.set_shader_parameter("pip_mask", Look.art("menu_pip_mask"))
	picture.material = material
	add_child(picture)
	var frame := func():
		_frame(picture, material)
	resized.connect(frame)
	frame.call()
	_motes()

## Fill the window by cropping, but never so far that the staff or the feet are
## lost: past that point the picture stays at the right and the dark runs left.
func _frame(picture: TextureRect, material: ShaderMaterial) -> void:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0:
		view = get_viewport_rect().size
	var natural := picture.texture.get_size()
	var cover := maxf(view.x / natural.x, view.y / natural.y)
	var most := view.y / natural.y * 1.17
	var by := minf(cover, maxf(most, view.y / natural.y))
	picture.size = natural * by
	picture.position = Vector2(view.x - picture.size.x, -(picture.size.y - view.y) * 0.3)
	if picture.size.x < view.x * 0.999:
		material.set_shader_parameter("feather", 0.12)
	else:
		picture.position.x = (view.x - picture.size.x) * 0.5
		material.set_shader_parameter("feather", 0.0)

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
