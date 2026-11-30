extends RigidBody3D
class_name CricketBall

## Physics-tuned prototype ball. Values are starting points and require device/gameplay calibration.

enum PitchType { FLAT, GREEN, DUSTY }

@export_group("Aerodynamics")
@export var air_density := 1.225
@export var drag_coefficient := 0.42
@export var reference_area := 0.0043
@export var swing_force_coefficient := 0.0018
@export var reverse_swing_force_coefficient := 0.0022
@export var reverse_swing_speed_threshold := 38.0
@export var magnus_force_coefficient := 0.00012

@export_group("Pitch")
@export var pitch_type: PitchType = PitchType.FLAT
@export var flat_bounce := 0.42
@export var green_bounce := 0.32
@export var dusty_bounce := 0.56
@export var pitch_friction := 0.48
@export var spin_deviation_coefficient := 0.035
@export var seam_deviation_impulse := 0.012

@export_group("Delivery")
@export var contact_min_z := 5.75
@export var contact_max_z := 7.55

var delivery_active := true
var delivery_started_at := 0.0
var delivery_style := "pace"
var curve_direction := 1.0

var _last_pitch_contact_ms := -1000


func _ready() -> void:
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	mass = 0.156
	gravity_scale = 0.55
	can_sleep = false
	linear_damp = 0.015
	angular_damp = 0.05
	body_entered.connect(_on_body_entered)
	add_to_group("cricket_ball")
	_apply_pitch_material()


func configure_delivery(
	start_position: Vector3,
	initial_velocity: Vector3,
	line_offset: float,
	style: String = "pace",
	curve_sign: float = 1.0
) -> void:
	global_position = start_position
	linear_velocity = initial_velocity
	delivery_style = style
	curve_direction = signf(curve_sign)
	delivery_active = true
	freeze = false
	sleeping = false
	delivery_started_at = Time.get_ticks_msec() / 1000.0
	# The existing delivery caller controls the line. Keep the argument
	# for API compatibility while avoiding a second position offset.
	_apply_pitch_material()


func _physics_process(_delta: float) -> void:
	if not delivery_active or freeze:
		return

	var velocity := linear_velocity
	var speed := velocity.length()
	if speed < 0.1:
		return

	# Quadratic aerodynamic drag: F = -1/2 rho Cd A |v| v.
	apply_central_force(
		-0.5 * air_density * drag_coefficient
		* reference_area * speed * velocity
	)

	var direction := velocity / speed
	var seam_axis := global_basis.x.normalized()
	var lateral_axis := direction.cross(seam_axis)
	if lateral_axis.length_squared() > 0.0001:
		lateral_axis = lateral_axis.normalized()
		if delivery_style == "swing":
			var coefficient := swing_force_coefficient
			if speed >= reverse_swing_speed_threshold:
				coefficient = reverse_swing_force_coefficient
			apply_central_force(
				lateral_axis * curve_direction * coefficient * speed * speed
			)

	# Magnus-style spin force. This is a controllable game approximation,
	# not a validated CFD model of a cricket ball.
	if delivery_style == "spin" and angular_velocity.length_squared() > 0.01:
		var magnus_axis := angular_velocity.cross(velocity)
		if magnus_axis.length_squared() > 0.0001:
			apply_central_force(
				magnus_axis.normalized()
				* magnus_force_coefficient
				* speed * speed
				* angular_velocity.length()
			)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("pitch"):
		return

	var now := Time.get_ticks_msec()
	if now - _last_pitch_contact_ms < 100:
		return
	_last_pitch_contact_ms = now

	var pitch_name := String(body.get_meta("pitch_type", "flat")).to_lower()
	match pitch_name:
		"green":
			pitch_type = PitchType.GREEN
		"dusty":
			pitch_type = PitchType.DUSTY
		_:
			pitch_type = PitchType.FLAT

	call_deferred("_apply_pitch_contact_response")


func _apply_pitch_contact_response() -> void:
	if not is_inside_tree():
		return
	_apply_pitch_material()

	# Add a small lateral response from spin/seam after the contact callback.
	# The physics solver handles the vertical bounce using material restitution.
	var horizontal_velocity := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	if horizontal_velocity.length_squared() > 0.01:
		var side_axis := Vector3.UP.cross(horizontal_velocity.normalized())
		var spin_amount := angular_velocity.dot(side_axis)
		if absf(spin_amount) > 0.01:
			apply_central_impulse(
				side_axis * spin_amount * spin_deviation_coefficient
			)

		var seam_side := global_basis.x.cross(Vector3.UP).normalized()
		if seam_side.length_squared() > 0.001:
			apply_central_impulse(seam_side * seam_deviation_impulse)


func _apply_pitch_material() -> void:
	var material := PhysicsMaterial.new()
	material.friction = pitch_friction
	match pitch_type:
		PitchType.GREEN:
			material.bounce = green_bounce
		PitchType.DUSTY:
			material.bounce = dusty_bounce
		_:
			material.bounce = flat_bounce
	physics_material_override = material


func is_in_batting_zone() -> bool:
	if not delivery_active:
		return false
	var p := global_position
	return (
		p.z >= contact_min_z
		and p.z <= contact_max_z
		and absf(p.x) <= 0.9
		and p.y >= 0.28
		and p.y <= 1.5
	)


func timing_quality() -> float:
	if not is_in_batting_zone():
		return 0.25
	var center := (contact_min_z + contact_max_z) * 0.5
	var error := absf(global_position.z - center) / (
		(contact_max_z - contact_min_z) * 0.5
	)
	var line_penalty := clampf(1.0 - absf(global_position.x) * 0.22, 0.72, 1.0)
	return clampf((1.0 - error * 0.65) * line_penalty, 0.35, 1.0)


func play_shot(direction: Vector3, power: float) -> float:
	var quality := timing_quality()
	delivery_active = false
	gravity_scale = 1.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	apply_central_impulse(direction.normalized() * power * quality)
	return quality


func mark_as_dead() -> void:
	delivery_active = false
	freeze = true
