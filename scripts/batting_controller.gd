extends Node
class_name RC3DBattingController

## Reusable sweet-spot shot controller. Assign the batter, bat sweet-spot
## Marker3D and optional AnimationTree in the Inspector.

enum Timing { EARLY, PERFECT, LATE }

@export var batter: Node3D
@export var sweet_spot: Marker3D
@export var animation_tree: AnimationTree
@export var sweet_spot_radius := 0.48
@export var base_power := 8.0
@export var maximum_power := 23.0
@export var edge_power_multiplier := 0.48
@export var minimum_launch_angle := 3.0
@export var maximum_launch_angle := 65.0

var joystick_input := Vector2.ZERO
var timing := Timing.PERFECT
var swing_active := false
var shot_launch_bias := 0.35


func set_joystick_input(value: Vector2) -> void:
	joystick_input = value.limit_length(1.0)
	if animation_tree:
		animation_tree.set(
			"parameters/ShotBlend/blend_position",
			joystick_input
		)


func set_timing(value: Timing) -> void:
	timing = value


func set_shot_style(style: String) -> void:
	match style:
		"loft":
			shot_launch_bias = 0.92
		"push":
			shot_launch_bias = 0.05
		_:
			shot_launch_bias = 0.35


func begin_swing() -> void:
	swing_active = true


func end_swing() -> void:
	swing_active = false


## Returns contact quality and shot data. Applies an impulse only when
## called with a valid CricketBall during an active swing.
func strike(ball: CricketBall) -> Dictionary:
	if not swing_active or not is_instance_valid(ball):
		return {"hit": false, "reason": "inactive_or_invalid"}

	if not is_instance_valid(batter) or not is_instance_valid(sweet_spot):
		return {"hit": false, "reason": "missing_batter_or_sweet_spot"}

	var offset := ball.global_position - sweet_spot.global_position
	var distance := offset.length()
	if distance > sweet_spot_radius:
		return {"hit": false, "reason": "outside_sweet_spot"}
	var quality := clampf(1.0 - distance / maxf(sweet_spot_radius, 0.001), 0.0, 1.0)
	var edge_factor := 1.0 - quality

	var timing_power := 1.0
	var timing_lateral := 0.0
	match timing:
		Timing.EARLY:
			timing_power = 0.78
			timing_lateral = -0.20
		Timing.LATE:
			timing_power = 0.82
			timing_lateral = 0.20
		_:
			timing_power = 1.0

	var power := lerpf(
		base_power * edge_power_multiplier,
		maximum_power,
		quality
	) * timing_power

	var forward := Vector3(0.0, 0.0, -1.0)
	var right := batter.global_basis.x
	var horizontal := (
		forward + right * (joystick_input.x + timing_lateral)
	).normalized()

	var launch_fraction := clampf(maxf(shot_launch_bias, -joystick_input.y), 0.0, 1.0)
	var launch_angle := lerpf(
		minimum_launch_angle,
		maximum_launch_angle,
		launch_fraction
	)
	var radians := deg_to_rad(launch_angle)
	var direction := (
		horizontal * cos(radians) + Vector3.UP * sin(radians)
	).normalized()

	# Off-centre contact biases the ball away from the centerline.
	direction = (
		direction + right * offset.dot(right) * edge_factor * 0.20
	).normalized()

	ball.delivery_active = false
	ball.gravity_scale = 1.0
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	ball.sleeping = false
	ball.apply_impulse(direction * power, -offset)

	swing_active = false
	return {
		"hit": true,
		"quality": quality,
		"power": power,
		"launch_angle": launch_angle,
		"direction": direction
	}


func reset() -> void:
	swing_active = false
	joystick_input = Vector2.ZERO
	timing = Timing.PERFECT
	shot_launch_bias = 0.35
