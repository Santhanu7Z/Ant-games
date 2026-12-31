extends Node
## Evening light for the quiet scenes at Juniper's bench. It borrows the yard's
## own sun and sky settings and puts every one of them back afterwards.

var world: Node3D
var on := false
var _kept: Array = []
var _lamp: OmniLight3D

func setup(new_world: Node3D) -> void:
	world = new_world
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("#ffb45e")
	_lamp.light_energy = 5.0
	_lamp.omni_range = 9.0
	_lamp.omni_attenuation = 1.3
	_lamp.shadow_enabled = true
	_lamp.hide()
	add_child(_lamp)

## at: where the lantern hangs.
func fall(at: Vector3) -> void:
	_lamp.position = at
	_lamp.show()
	if on:
		return
	on = true
	var air: Node = world.yard.parts.get("atmosphere")
	if air == null:
		return
	var sun: DirectionalLight3D = air.sun
	var env: Environment = air.environment
	if air.has_method("set_hour"):
		air.set_hour(19.0)
	_lend(sun, "light_energy", 0.55)
	_lend(sun, "light_color", Color("#8fa2e6"))
	_lend(sun, "light_volumetric_fog_energy", 0.25)
	_lend(env, "ambient_light_energy", 0.42)
	_lend(env, "ambient_light_color", Color("#5a62a8"))
	_lend(env, "ambient_light_sky_contribution", 0.1)
	_lend(env, "background_energy_multiplier", 0.16)
	_lend(env, "fog_light_color", Color("#39406e"))
	_lend(env, "fog_light_energy", 0.3)

func lift() -> void:
	_lamp.hide()
	on = false
	for entry in _kept:
		if is_instance_valid(entry[0]):
			entry[0].set(entry[1], entry[2])
	_kept.clear()
	if world.has_method("_set_hour"):
		world._set_hour()

func _lend(what: Object, property: String, value: Variant) -> void:
	_kept.append([what, property, what.get(property)])
	what.set(property, value)
