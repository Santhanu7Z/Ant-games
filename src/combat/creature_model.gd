extends Node3D
## Visual half of a creature: loads its Blender model and plays its clips.
## Knows nothing about behaviour. Set species before adding it to the tree.
const Species = preload("res://src/combat/species.gd")
const FUR_LAYERS := 14
const FUR_RANGE := 13.0  ## beyond this the painted skin alone is enough
const ASLEEP := 260.0  ## cm from the camera
const LOOPS := [&"idle", &"walk", &"run", &"threat"]

@export var species: StringName = &"scorpion"
var player: AnimationPlayer
var skeleton: Skeleton3D
var current: StringName = &""
var _mats: Array[ShaderMaterial] = []
var _flash := 0.0
var _dull := 0.0
var _hold := 0.0
var _speed := 1.0
var _skin: ShaderMaterial
var _eye: ShaderMaterial
var _fur: ShaderMaterial
var _contact

func _ready() -> void:
	var data: Dictionary = Species.of(species)
	var body: Node3D = load(data.model).instantiate()
	add_child(body)
	player = body.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	for clip in LOOPS:
		if player.has_animation(clip):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	var stem := str(data.model).get_basename()
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.extra_cull_margin = 2.0  # limbs swing well beyond the rest bounds
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i)
			mesh.set_surface_override_material(i, _material(source.resource_name if source else "shell", stem, data))
	if data.has("chain"):
		var bend = preload("res://src/combat/trail_body.gd").new()
		bend.chain = data.chain
		bend.subject = self
		skeleton.add_child(bend)
	if data.has("rests"):
		_contact = preload("res://src/combat/contact_shade.gd").new()
		_contact.skeleton = skeleton
		_contact.points = data.rests
		add_child(_contact)
	play(&"idle")

func _material(label: String, stem: String, data: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	if label == "shell":
		mat.shader = preload("res://src/combat/creature.gdshader")
		for map in ["albedo", "normal", "orm"]:
			mat.set_shader_parameter(map + "_map", load("%s_%s.webp" % [stem, map]))
		mat.set_shader_parameter("gloss", data.get("gloss", 0.35))
		if data.has("fur"):
			_skin = mat
			_grow_fur(stem, data)
	else:
		mat.shader = preload("res://src/combat/creature_part.gdshader")
		mat.set_shader_parameter("hair", label == "hair")
		if label == "eye":
			_eye = mat
			mat.set_shader_parameter("dead_dark", data.get("dead_eye", 0.0))
	_mats.append(mat)
	return mat

## Stacked shells, thickest at the skin, chained as extra passes.
func _grow_fur(stem: String, data: Dictionary) -> void:
	var last: ShaderMaterial = null
	for i in range(FUR_LAYERS, 0, -1):
		var coat := ShaderMaterial.new()
		coat.shader = preload("res://src/combat/creature_fur.gdshader")
		coat.set_shader_parameter("albedo_map", load(stem + "_albedo.webp"))
		coat.set_shader_parameter("layer", float(i) / FUR_LAYERS)
		coat.set_shader_parameter("fur_length", data.fur)
		coat.set_shader_parameter("density", data.fur_density)
		coat.next_pass = last
		_mats.append(coat)
		last = coat
	_fur = last
	_skin.next_pass = _fur

## Play a clip. fit > 0 stretches it to that many seconds; otherwise rate scales it.
func play(clip: StringName, fit: float = 0.0, rate: float = 1.0, blend: float = 0.14) -> void:
	if player == null or not player.has_animation(clip):
		return
	_speed = player.get_animation(clip).length / fit if fit > 0.0 else rate
	if clip in LOOPS and clip == current:
		player.speed_scale = _speed if _hold <= 0.0 else 0.0
		return
	current = clip
	player.stop(true)
	player.play(clip, blend)
	player.speed_scale = _speed

## Pick a gait and its rate so that planted feet do not slide.
func locomote(speed: float) -> void:
	var data: Dictionary = Species.of(species)
	if speed < 0.12:
		play(&"idle", 0.0, 1.0, 0.25)
	elif speed < lerpf(data.walk_ref, data.run_ref, 0.5):
		play(&"walk", 0.0, speed / data.walk_ref, 0.2)
	else:
		play(&"run", 0.0, speed / data.run_ref, 0.2)

func flash(amount: float = 1.0) -> void:
	_flash = amount
	for mat in _mats:  # written now, so that flash(0) really puts it out
		mat.set_shader_parameter("flash", _flash)

## Freeze for hit-stop without touching the global time scale.
func hold(seconds: float) -> void:
	_hold = maxf(_hold, seconds)
	if player:
		player.speed_scale = 0.0

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var away := camera.global_position.distance_to(global_position) if camera else 0.0
	if _fur:
		var near := camera != null and away < FUR_RANGE
		if near != (_skin.next_pass != null):
			_skin.next_pass = _fur if near else null
	# Nobody sees a leg move from across the lawn.
	player.active = away < ASLEEP or current not in LOOPS
	if _hold > 0.0:
		_hold -= delta
		if _hold <= 0.0:
			player.speed_scale = _speed
	var want := 1.0 if current == &"death" else 0.0
	if _dull != want and _eye:
		_dull = move_toward(_dull, want, delta * (0.8 if want > 0.0 else 9.0))
		_eye.set_shader_parameter("dull", _dull)
		if _contact:
			_contact.amount = _dull
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 6.0)
		for mat in _mats:
			mat.set_shader_parameter("flash", _flash)

## For stills and tests: freeze a clip at a time, "clip,seconds".
func pose(spec: String) -> void:
	var parts := spec.split(",")
	current = StringName(parts[0])
	player.play(parts[0])
	_dull = 1.0 if parts[0] == "death" else 0.0
	if _eye:
		_eye.set_shader_parameter("dull", _dull)
		if _contact:
			_contact.amount = _dull
	player.seek(float(parts[1]), true)
	player.speed_scale = 0.0
	_speed = 0.0
