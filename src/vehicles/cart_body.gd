extends RefCounted
## One cart's physics, in course coordinates. Player and rivals use this same
## body, and nothing in it is random, so a race can be replayed exactly.
##
## Heading is measured from the course direction. The cart follows most of the
## bend by itself (the ants lean and the rut guides the wheels); the rest is
## the driver's. When a bend asks for more grip than the wheels have, the cart
## slides: outwards if the front gives up, tail-out if the brakes unload it.
const Course = preload("res://src/vehicles/race_course.gd")
const Build = preload("res://src/build_design.gd")
const GRAVITY := 9.8
const FOLLOW := 0.86         # share of the bend taken without steering
const BRAKE := 9.0
const BRAKED_PACE := 0.40    # brake and throttle together: a crawl

var top := 8.0
var push := 5.0              # acceleration from rest, m/s2
var handling := 2.5
var mass := 1.0
var toughness := 100.0
var traction := 1.0
var stability := 1.0

var distance := 0.0
var lane := 0.0
var heading := 0.0           # + towards the outside (driver's right)
var speed := 0.0
var slip := 0.0              # sideways speed, + outwards
var steer := 0.0
var height := 0.0
var rise := 0.0
var airborne := false
var load := 1.0              # wheel load, 1 = standing still
var roll := 0.0              # + leans to the outside
var pitch := 0.0             # + nose up
var dive := 0.0              # -1 braking .. +1 accelerating, smoothed
var damage := 0.0            # points taken off toughness
var boost := 0.0
var gum := 0.0
var spin_up := 0.0           # wheelspin 0..1
var surface := 0
var jolt := 0.0              # last impact strength, for camera, dust and sound
var finished_at := -1.0
var _loose := 0.0

func setup(stats: Dictionary) -> void:
	top = stats.speed
	push = stats.acceleration
	handling = stats.handling
	mass = stats.weight
	toughness = stats.durability
	traction = stats.traction
	stability = stats.stability
	height = Course.height(distance, lane)

func condition() -> float:
	return clampf(1.0 - damage / toughness, 0.0, 1.0)

## A battered cart loses pace: nothing until 30 points, then up to 15%.
func wear() -> float:
	return 0.15 * smoothstep(0.35, 1.0, damage / toughness)

func grip_limit() -> float:
	var g := GRAVITY * traction * Course.GRIP[surface] * pow(mass, -0.12) * load
	# Leaning lifts the inside wheels; a stable cart leans less.
	g *= 1.0 - 0.30 * smoothstep(0.35, 1.1, absf(roll) * 3.2)
	return maxf(0.4, g * (1.0 - 0.30 * _loose))

func sliding() -> bool:
	return absf(slip) > 1.15

func step(dt: float, steering: float, brake: float, throttle: float) -> void:
	jolt = 0.0
	surface = Course.surface(distance, lane)
	boost = maxf(0.0, boost - dt)
	gum = maxf(0.0, gum - dt)
	var grip := grip_limit()
	var curve := Course.curvature(distance) / (1.0 + Course.curvature(distance) * lane)

	# Along the cart: drive fades towards top speed, and spins loose wheels.
	var pace := top * (1.0 - wear()) * (1.20 if boost > 0.0 else 1.0) * (0.55 if gum > 0.0 else 1.0)
	var before := speed
	if brake > 0.0 and throttle > 0.0:
		pace = lerpf(pace, minf(pace, top * BRAKED_PACE), brake)
	var drive := throttle * (push + (6.5 / mass if boost > 0.0 else 0.0))
	var room := grip * 0.62
	spin_up = clampf((drive - room) / 4.0, 0.0, 1.0) if speed < top * 0.6 else 0.0
	drive = minf(drive, room)
	if speed <= pace:
		speed += drive * (1.0 - pow(speed / maxf(pace, 0.1), 3.0)) * dt
	else:
		speed = maxf(pace, speed - (2.6 + 0.28 * (speed - pace) * (speed - pace)) * dt) if throttle > 0.0 else speed
	if throttle <= 0.0:
		speed -= (0.8 + 0.10 * speed) * dt
	if brake > 0.0 and (throttle <= 0.0 or speed > pace):
		speed -= brake * minf(BRAKE, grip * 0.95) * dt
	# Rough going holds back a cart that skitters over it.
	speed -= (Course.DRAG[surface] * clampf(speed / 6.0, 0.0, 1.2) / clampf(traction, 0.8, 1.25)) * dt
	speed = maxf(0.0, speed)
	dive = lerpf(dive, clampf((speed - before) / dt / 8.0, -1.0, 1.0), minf(1.0, dt * 9.0))

	# Weight on the front wheels sharpens steering; weight off the back lets
	# the tail go, which is how a brake-tap starts a drift.
	steer = move_toward(steer, clampf(steering, -1.0, 1.0), dt * (3.5 + handling * 1.6))
	var front := clampf(1.0 - dive * 0.42 / stability, 0.72, 1.40)
	_loose = lerpf(_loose, clampf(-dive * absf(steer) * 1.5 + spin_up * absf(steer) * 0.7, 0.0, 1.0), minf(1.0, dt * 7.0))
	var bite := clampf(grip / 8.5, 0.25, 1.1)
	var turn := steer * (0.42 + 0.30 * handling) * front * bite * clampf(speed / 3.0, 0.0, 1.0)
	var settle := heading * (2.7 if absf(steer) < 0.05 else 1.5)
	var ground := speed * cos(heading) / (1.0 + Course.curvature(distance) * lane)
	heading += (turn * (1.0 + _loose * 0.7) - settle + Course.curvature(distance) * ground * (1.0 - FOLLOW)) * dt
	heading = clampf(heading, -0.85, 0.85)

	# Sideways: tyres resist slip up to the grip limit, the bank helps.
	var yaw := curve * speed * FOLLOW - turn
	var bank := GRAVITY * Course.bank_slope(distance) * smoothstep(-0.8, 0.6, lane)
	slip += (speed * yaw - bank) * dt
	var hold := minf(absf(slip) * (1.0 - exp(-24.0 * dt)), grip * dt)
	slip -= signf(slip) * hold
	slip = clampf(slip, -4.5, 4.5)
	if absf(slip) > 0.6:
		speed = maxf(0.0, speed - (absf(slip) - 0.6) * 1.5 * dt)

	distance += (speed * cos(heading) - slip * sin(heading)) / (1.0 + Course.curvature(distance) * lane) * dt
	lane += (speed * sin(heading) + slip * cos(heading)) * dt
	if absf(lane) > Course.WALL:
		var hit := absf(speed * sin(heading) + slip)
		lane = signf(lane) * Course.WALL
		heading *= -0.25
		slip *= -0.25
		speed *= 1.0 - minf(0.22, hit * 0.07)
		hurt(hit * 2.2)
	_suspend(dt, yaw)

func _suspend(dt: float, yaw: float) -> void:
	var floor_y := Course.height(distance, lane)
	rise -= GRAVITY * dt
	height += rise * dt
	airborne = height > floor_y + 0.02
	if height <= floor_y:
		var ahead := Course.height(distance + 0.2, lane)
		var climb := (ahead - floor_y) / 0.2 * speed
		var landing := climb - rise
		load = clampf(1.0 + (landing - GRAVITY * dt) * 0.22, 0.55, 1.5)
		if landing > 1.6:
			# Hard landing: an unsteady cart is thrown off line.
			hurt((landing - 1.6) * 5.0)
			var throw := (landing - 1.6) * maxf(0.0, 1.35 - stability)
			speed = maxf(0.0, speed - throw * 1.1)
			slip += throw * 0.9 * (1.0 if lane >= 0.0 else -1.0)
		height = floor_y
		rise = climb
	else:
		load = 0.42
	var slope := atan2(Course.height(distance + 0.55, lane) - Course.height(distance - 0.55, lane), 1.1)
	pitch = lerpf(pitch, slope + dive * 0.075 / stability, minf(1.0, dt * 13.0))
	roll = lerpf(roll, clampf(speed * yaw * 0.017 / stability, -0.32, 0.32), minf(1.0, dt * 8.0))

func hurt(points: float) -> void:
	damage = minf(toughness, damage + points)
	jolt = maxf(jolt, points)

## Compass yaw for the model, including the angle it slides at.
func yaw_offset() -> float:
	return -heading + clampf(slip * 0.13, -0.5, 0.5) * clampf(speed / 4.0, 0.0, 1.0)
