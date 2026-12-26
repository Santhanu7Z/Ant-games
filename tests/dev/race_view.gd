extends Node3D
## The race as it looks after some seconds. set=after:12.0 (0 is the grid),
## set=yard:false for the course alone. Without cam= the chase camera is used.
const Build = preload("res://src/build_design.gd")
const Driver = preload("res://src/vehicles/rival_driver.gd")
var after := 0.0
var yard := true

func _ready() -> void:
	if yard:
		add_child(preload("res://src/yard.gd").new())
	var race = preload("res://src/race.gd").new()
	add_child(race)
	race.start(Build.starter())
	race.set_physics_process(false)
	var pip := Driver.new("steady")
	var clock := -4.0
	while clock < after and after > 0.0:
		pip.think(race.sim.bodies, 0, maxf(0.0, clock), 3, race.sim.open_gates(), 1.0)
		race.step(1.0 / 60.0, pip.steering, pip.brake > 0.5, pip.throttle > 0.3)
		clock += 1.0 / 60.0
