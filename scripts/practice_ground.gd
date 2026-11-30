extends Node3D

@onready var score_label: Label = %ScoreLabel
@onready var message_label: Label = %MessageLabel

const BALL_SCRIPT = preload("res://scripts/cricket_ball.gd")
const BATTER_POSITION := Vector3(0.0, 0.0, 7.0)
const MAX_INNINGS_BALLS := 120
const WICKET_LINE_Z := 8.35

var ball: CricketBall
var delivery_active := false
var swipe_start := Vector2.ZERO
var tracking_swipe := false
var delivery_number := 0
var last_shot_quality := 0.0
var innings_finished := false
var delivery_resolving := false
var swing_pending := false
var swing_used := false
var pending_shot_direction := Vector3.ZERO
var pending_shot_power := 0.0

func _ready() -> void:
	$HUD/ShotControls/Loft.pressed.connect(_on_loft_pressed)
	$HUD/ShotControls/Stroke.pressed.connect(_on_stroke_pressed)
	$HUD/ShotControls/Push.pressed.connect(_on_push_pressed)
	$HUD/ShotControls/Leave.pressed.connect(_on_leave_pressed)
	var batter := get_node_or_null("StadiumGenerator/Batter")
	if batter != null and batter.has_signal("bat_contact"):
		batter.connect("bat_contact", Callable(self, "_on_bat_contact"))
	_update_score()
	_spawn_ball()

func _physics_process(_delta: float) -> void:
	if innings_finished or delivery_resolving or not delivery_active or not is_instance_valid(ball):
		return
	var p: Vector3 = ball.global_position
	if p.z >= WICKET_LINE_Z and absf(p.x) <= 0.42 and p.y <= 1.12:
		delivery_active = false
		ball.mark_as_dead()
		message_label.text = "BOWLED! The ball hits the stumps."
		_resolve_delivery(false, 0.0, true)
	elif p.z > 9.2 or absf(p.x) > 18.0 or p.y < -1.0:
		delivery_active = false
		ball.mark_as_dead()
		message_label.text = "Dot ball — beaten by the delivery."
		_resolve_delivery(false, 0.0, false)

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
	_resolve_delivery(false, 0.0, false)

func _play_shot(shot_type: String, swipe_delta: Vector2) -> void:
	if not delivery_active or not is_instance_valid(ball):
		return
	if not ball.is_in_batting_zone():
		message_label.text = "Wait for the ball — mistimed attempt!"
		return

	if swing_used:
		return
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

	pending_shot_direction = Vector3(horizontal, lift, -1.0).normalized()
	pending_shot_power = power
	swing_pending = true
	swing_used = true
	var batter := get_node_or_null("StadiumGenerator/Batter")
	if batter != null and batter.has_method("play_batting_swing"):
		batter.call("play_batting_swing")
	else:
		swing_pending = false
		message_label.text = "Bat animation unavailable — delivery continues."
		return
	message_label.text = "Swing! Contact depends on the bat reaching the ball."
	await get_tree().create_timer(0.48).timeout
	if swing_pending and delivery_active:
		swing_pending = false
		message_label.text = "Missed! The ball passed the bat."

func _on_bat_contact(body: Node3D) -> void:
	if not swing_pending or not delivery_active or not is_instance_valid(ball):
		return
	if body != ball or not ball.is_in_batting_zone():
		return
	swing_pending = false
	delivery_active = false
	last_shot_quality = ball.timing_quality()
	ball.play_shot(pending_shot_direction, pending_shot_power)
	AudioManager.play_effect("bat")
	if last_shot_quality >= 0.82:
		message_label.text = "Perfect timing — clean bat contact!"
	elif last_shot_quality >= 0.58:
		message_label.text = "Good timing — solid contact."
	else:
		message_label.text = "Poor timing — an edged contact."
	_resolve_delivery(true, last_shot_quality, false)

func _resolve_delivery(was_hit: bool, quality: float, was_wicket: bool = false) -> void:
	if delivery_resolving:
		return
	delivery_resolving = true
	await get_tree().create_timer(1.8 if was_hit else 1.0).timeout
	if was_wicket:
		MatchSession.wickets += 1
		AudioManager.play_effect("wicket")
		message_label.text = "WICKET! %d down." % MatchSession.wickets
	elif was_hit and is_instance_valid(ball):
		var travel := Vector2(
			ball.global_position.x - BATTER_POSITION.x,
			ball.global_position.z - BATTER_POSITION.z
		).length()
		var at_boundary: bool = absf(ball.global_position.x) >= 15.0 or absf(ball.global_position.z) >= 15.0
		var runs := 6 if at_boundary and ball.global_position.y > 0.55 else 4 if at_boundary else _runs_from_distance(travel, quality)
		MatchSession.runs += runs
		if runs == 6:
			AudioManager.play_effect("boundary")
			message_label.text = "SIX! The ball clears the boundary."
		elif runs == 4:
			AudioManager.play_effect("boundary")
			message_label.text = "FOUR! The ball reaches the boundary."
		elif runs == 0:
			message_label.text = "Dot ball — the shot did not travel far enough."
		else:
			message_label.text = "%d run(s) recorded." % runs
	else:
		message_label.text = "Dot ball — no runs."
	MatchSession.balls += 1
	_update_score()
	if is_instance_valid(ball):
		ball.queue_free()
	if MatchSession.wickets >= 10 or MatchSession.balls >= MAX_INNINGS_BALLS:
		innings_finished = true
		message_label.text = "INNINGS COMPLETE  •  FINAL SCORE: %d/%d" % [MatchSession.runs, MatchSession.wickets]
		delivery_resolving = false
		return
	await get_tree().create_timer(0.45).timeout
	delivery_resolving = false
	_spawn_ball()

func _runs_from_distance(distance: float, quality: float) -> int:
	# Early prototype run estimate: a short defensive contact can correctly score zero.
	# Boundary runs are resolved separately from the ball's actual boundary position.
	var effective_distance := distance * lerpf(0.55, 1.0, quality)
	if effective_distance >= 10.0:
		return 3
	if effective_distance >= 7.0:
		return 2
	if effective_distance >= 3.5:
		return 1
	return 0

func _spawn_ball() -> void:
	if innings_finished:
		return
	delivery_number += 1
	swing_pending = false
	swing_used = false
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
	AudioManager.play_effect("delivery")
	message_label.text = "Delivery %d — time your shot in the batting zone." % delivery_number

func _update_score() -> void:
	var completed_overs: int = int(MatchSession.balls / 6)
	var balls_in_over: int = MatchSession.balls % 6
	score_label.text = "RC3D  %d/%d     OVERS  %d.%d / 20" % [MatchSession.runs, MatchSession.wickets, completed_overs, balls_in_over]

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
