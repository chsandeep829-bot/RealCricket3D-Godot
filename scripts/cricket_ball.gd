extends RigidBody3D
class_name CricketBall

var delivery_active := true
var contact_min_z := 5.75
var contact_max_z := 7.55
var delivery_started_at := 0.0
var delivery_style := "pace"
var curve_direction := 1.0

func configure_delivery(start_position: Vector3, initial_velocity: Vector3, line_offset: float, style: String = "pace", curve_sign: float = 1.0) -> void:
	position = start_position
	linear_velocity = initial_velocity
	delivery_style = style
	curve_direction = signf(curve_sign)
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4
	mass = 0.156
	gravity_scale = 0.55
	can_sleep = false
	var physics_material := PhysicsMaterial.new()
	physics_material.bounce = 0.42
	physics_material.friction = 0.48
	physics_material_override = physics_material
	delivery_started_at = Time.get_ticks_msec() / 1000.0


func _physics_process(_delta: float) -> void:
	if not delivery_active or freeze:
		return
	if delivery_style == "swing" and global_position.z < 4.5:
		apply_central_force(Vector3(curve_direction * 2.4, 0.0, 0.0))
	elif delivery_style == "spin" and global_position.z >= 3.0:
		apply_central_force(Vector3(curve_direction * 3.8, 0.0, 0.0))
		apply_torque(Vector3(0.0, 0.0, curve_direction * 0.7))

func is_in_batting_zone() -> bool:
	if not delivery_active:
		return false
	var p := global_position
	return p.z >= contact_min_z and p.z <= contact_max_z and absf(p.x) <= 0.9 and p.y >= 0.28 and p.y <= 1.5

func timing_quality() -> float:
	if not is_in_batting_zone():
		return 0.25
	var center := (contact_min_z + contact_max_z) * 0.5
	var error := absf(global_position.z - center) / ((contact_max_z - contact_min_z) * 0.5)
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
