extends Node3D

@onready var score_label: Label = %ScoreLabel
@onready var message_label: Label = %MessageLabel

const BALL_SCRIPT = preload("res://scripts/cricket_ball.gd")
const BATTER_POSITION := Vector3(0.0, 0.0, 7.0)

var ball: CricketBall
var delivery_active := false
var swipe_start := Vector2.ZERO
var tracking_swipe := false
var delivery_number := 0
var last_shot_quality := 0.0

func _ready() -> void:
	$HUD/ShotControls/Loft.pressed.connect(_on_loft_pressed)
	$HUD/ShotControls/Stroke.pressed.connect(_on_stroke_pressed)
	$HUD/ShotControls/Push.pressed.connect(_on_push_pressed)
	$HUD/ShotControls/Leave.pressed.connect(_on_leave_pressed)
	_update_score()
	_spawn_ball()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			swipe_start = event.position
			tracking_swipe = true
		elif tracking_swipe:
			var swipe_delta: Vector2 = event.position - swipe_start
			tracking_swipe = false
			if swipe_delta.length() > 35.0:
				_play_shot("stroke", swipe_delta)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			swipe_start = event.position
			tracking_swipe = true
		elif tracking_swipe:
			var swipe_delta: Vector2 = event.position - swipe_start
			tracking_swipe = false
			if swipe_delta.length() > 35.0:
				_play_shot("stroke", swipe_delta)

func _on_loft_pressed() -> void:
	_play_shot("loft", Vector2.ZERO)

func _on_stroke_pressed() -> void:
	_play_shot("stroke", Vector2.ZERO)

func _on_push_pressed() -> void:
	_play_shot("push", Vector2.ZERO)

func _on_leave_pressed() -> void:
	if not delivery_active or not is_instance_valid(ball):
		return
	delivery_active = false
	ball.mark_as_dead()
	message_label.text = "Leave selected — no shot played."
	_resolve_delivery(false, 0.0)

func _play_shot(shot_type: String, swipe_delta: Vector2) -> void:
	if not delivery_active or not is_instance_valid(ball):
		return
	if not ball.is_in_batting_zone():
		message_label.text = "Wait for the ball — mistimed attempt!"
		return

	delivery_active = false
	var horizontal := clampf(swipe_delta.x / 420.0, -0.65, 0.65)
	var lift := 0.28
	var power := 8.0
	match shot_type:
		"loft":
			lift = 0.95
			power = 12.0
		"push":
			lift = 0.12
			power = 6.0
		_:
			lift = 0.38
			power = 9.0

	if swipe_delta != Vector2.ZERO:
		lift = clampf(lift + (-swipe_delta.y / 700.0), 0.12, 1.0)

	var direction := Vector3(horizontal, lift, -1.0).normalized()
	last_shot_quality = ball.play_shot(direction, power)
	if last_shot_quality >= 0.82:
		message_label.text = "Perfect timing — %s!" % shot_type.capitalize()
	elif last_shot_quality >= 0.58:
		message_label.text = "Good timing — %s." % shot_type.capitalize()
	else:
		message_label.text = "Poor timing — weak %s." % shot_type
	_resolve_delivery(true, last_shot_quality)

func _resolve_delivery(was_hit: bool, quality: float) -> void:
	await get_tree().create_timer(2.0 if was_hit else 1.6).timeout
	if was_hit and is_instance_valid(ball):
		var travel := Vector2(
			ball.global_position.x - BATTER_POSITION.x,
			ball.global_position.z - BATTER_POSITION.z
		).length()
		var runs := _runs_from_distance(travel, quality)
		MatchSession.runs += runs
		if runs == 6:
			message_label.text = "SIX! Excellent lofted shot."
		elif runs == 4:
			message_label.text = "FOUR! Boundary."
		else:
			message_label.text = "%d run(s) recorded." % runs
	else:
		message_label.text = "Dot ball — no runs."
	MatchSession.balls += 1
	_update_score()
	if is_instance_valid(ball):
		ball.queue_free()
	await get_tree().create_timer(0.45).timeout
	_spawn_ball()

func _runs_from_distance(distance: float, quality: float) -> int:
	var effective_distance := distance * lerpf(0.55, 1.0, quality)
	if effective_distance >= 16.0:
		return 6
	if effective_distance >= 12.0:
		return 4
	if effective_distance >= 8.0:
		return 3
	if effective_distance >= 5.0:
		return 2
	return 1

func _spawn_ball() -> void:
	delivery_number += 1
	var new_ball := RigidBody3D.new()
	new_ball.set_script(BALL_SCRIPT)
	ball = new_ball as CricketBall
	ball.name = "CricketBall"
	var line_offset: float = [0.0, -0.28, 0.28, 0.12, -0.12][(delivery_number - 1) % 5]
	var pace: float = [5.8, 6.5, 5.4, 6.1][(delivery_number - 1) % 4]
	ball.configure_delivery(Vector3(line_offset, 0.78, 4.7), Vector3(0.0, 0.0, pace), line_offset)

	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.11
	sphere.height = 0.22
	mesh.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.08, 0.06)
	material.roughness = 0.45
	mesh.material_override = material
	ball.add_child(mesh)

	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.11
	collision.shape = shape
	ball.add_child(collision)
	add_child(ball)
	delivery_active = true
	message_label.text = "Delivery %d — time your shot in the batting zone." % delivery_number

func _update_score() -> void:
	score_label.text = "SCORE  %d/%d     BALLS  %d" % [MatchSession.runs, MatchSession.wickets, MatchSession.balls]

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
