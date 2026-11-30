extends Node3D

@onready var score_label: Label = %ScoreLabel
@onready var message_label: Label = %MessageLabel

const BALL_SCRIPT = preload("res://scripts/cricket_ball.gd")
const BATTER_POSITION := Vector3(0.0, 0.0, 7.0)
const WICKET_LINE_Z := 8.35

@export_enum("flat", "green", "dusty") var pitch_surface_type := "flat"

var ball: CricketBall
var striker: Node3D
var non_striker: Node3D
var live_ball := false
var running_between_wickets := false
var completed_runs := 0
var fielders: Array[Node3D] = []
var fielder_home_positions: Array[Vector3] = []
var fielding_started := false
var fielding_ball_collected := false
var fielding_caught := false
var run_out_on_delivery := false
var run_tween: Tween
var delivery_active := false
var swipe_start := Vector2.ZERO
var tracking_swipe := false
var delivery_number := 0
var last_shot_quality := 0.0
var innings_finished := false
var match_finished := false
var delivery_resolving := false
var swing_pending := false
var swing_used := false
var pending_shot_direction := Vector3.ZERO
var pending_shot_power := 0.0
var bowling_style := "pace"
var bowler: Node3D
var wicketkeeper: Node3D
var keeper_collected := false
var bowling_sequence_active := false
var delivery_extra_type := "none"
var delivery_striker_index := 0
var delivery_striker_slot := 0
var run_out_batter_slot := -1
var free_hit_active := false

func _ready() -> void:
	var pitch_body := get_node_or_null("GroundBody")
	var camera_manager := get_node_or_null("CameraManager") as RC3DBroadcastCameraManager
	if is_instance_valid(camera_manager):
		camera_manager.cameras.clear()
		camera_manager.cameras.append(get_node("CameraRig/BowlerRunUpCamera") as Camera3D)
		camera_manager.cameras.append(get_node("CameraRig/BehindStumpsCamera") as Camera3D)
		camera_manager.cameras.append(get_node("CameraRig/BallTrackingCamera") as Camera3D)
		camera_manager.cameras.append(get_node("CameraRig/BoundaryChaseCamera") as Camera3D)
		camera_manager.switch_to(1, true)
	if pitch_body is StaticBody3D:
		pitch_body.add_to_group("pitch")
		pitch_body.set_meta("pitch_type", pitch_surface_type)
	$HUD/ShotControls/Loft.pressed.connect(_on_loft_pressed)
	$HUD/ShotControls/Stroke.pressed.connect(_on_stroke_pressed)
	$HUD/ShotControls/Push.pressed.connect(_on_push_pressed)
	$HUD/ShotControls/Leave.pressed.connect(_on_leave_pressed)
	striker = get_node_or_null("StadiumGenerator/Batter")
	if striker != null and striker.has_signal("bat_contact"):
		striker.connect("bat_contact", Callable(self, "_on_bat_contact"))
	non_striker = Node3D.new()
	non_striker.name = "NonStriker"
	non_striker.set_script(load("res://scripts/cricketer_model.gd"))
	non_striker.set("role", "Batter")
	non_striker.set("kit_color", Color("#16a6c2"))
	non_striker.position = Vector3(0.0, 0.0, -7.0)
	non_striker.rotation_degrees.y = 0.0
	$StadiumGenerator.add_child(non_striker)
	non_striker.connect("bat_contact", Callable(self, "_on_bat_contact"))
	for child in $StadiumGenerator.get_children():
		if child is Node3D and String(child.name).begins_with("Fielder"):
			fielders.append(child)
			fielder_home_positions.append(child.position)
	$HUD/RunButton.pressed.connect(_on_run_pressed)
	$HUD/PaceButton.pressed.connect(_on_pace_pressed)
	$HUD/SwingButton.pressed.connect(_on_swing_pressed)
	$HUD/SpinButton.pressed.connect(_on_spin_pressed)
	bowler = get_node_or_null("StadiumGenerator/Bowler")
	wicketkeeper = get_node_or_null("StadiumGenerator/Wicketkeeper")
	_update_score()
	_start_bowling_sequence()

func _physics_process(_delta: float) -> void:
	if innings_finished or match_finished or delivery_resolving or not delivery_active or not is_instance_valid(ball):
		return
	var p: Vector3 = ball.global_position
	if MatchSession.is_bowled_dismissal_allowed(delivery_extra_type, free_hit_active) and p.z >= WICKET_LINE_Z and absf(p.x) <= 0.42 and p.y <= 1.12:
		delivery_active = false
		ball.mark_as_dead()
		message_label.text = "BOWLED! The ball hits the stumps."
		_resolve_delivery(false, 0.0, true)
	elif p.z >= 9.15 and p.z <= 10.9 and absf(p.x) <= 1.35 and p.y >= 0.25 and p.y <= 2.8 and is_instance_valid(wicketkeeper):
		delivery_active = false
		keeper_collected = true
		ball.mark_as_dead()
		if wicketkeeper.has_method("play_keeper_take"):
			wicketkeeper.call("play_keeper_take", p.x)
		elif wicketkeeper.has_method("play_catch_action"):
			wicketkeeper.call("play_catch_action")
		message_label.text = "WICKETKEEPER! Clean take behind the stumps."
		_resolve_delivery(false, 0.0, false)
	elif p.z > 11.0 or absf(p.x) > 18.0 or p.y < -1.0:
		delivery_active = false
		ball.mark_as_dead()
		message_label.text = "Ball past the keeper — dead ball."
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
	var batting_controller := striker.get_node_or_null("BattingController") as RC3DBattingController if is_instance_valid(striker) else null
	if is_instance_valid(batting_controller):
		var center_z := (ball.contact_min_z + ball.contact_max_z) * 0.5
		if ball.global_position.z < center_z - 0.25:
			batting_controller.set_timing(RC3DBattingController.Timing.EARLY)
		elif ball.global_position.z > center_z + 0.25:
			batting_controller.set_timing(RC3DBattingController.Timing.LATE)
		else:
			batting_controller.set_timing(RC3DBattingController.Timing.PERFECT)
		batting_controller.set_joystick_input(Vector2(horizontal, swipe_delta.y / 420.0))
		batting_controller.set_shot_style(shot_type)
		batting_controller.begin_swing()
	swing_pending = true
	swing_used = true
	if is_instance_valid(striker) and striker.has_method("play_batting_swing"):
		striker.call("play_batting_swing")
	else:
		swing_pending = false
		message_label.text = "Bat animation unavailable — delivery continues."
		return
	message_label.text = "Swing! Contact depends on the bat reaching the ball."
	await get_tree().create_timer(0.48).timeout
	if swing_pending and delivery_active:
		var batting_controller := striker.get_node_or_null("BattingController") as RC3DBattingController if is_instance_valid(striker) else null
		if is_instance_valid(batting_controller):
			batting_controller.end_swing()
		swing_pending = false
		message_label.text = "Missed! The ball passed the bat."

func _on_bat_contact(body: Node3D) -> void:
	if not swing_pending or not delivery_active or not is_instance_valid(ball):
		return
	if body != ball or not ball.is_in_batting_zone():
		return
	swing_pending = false
	delivery_active = false
	live_ball = true
	completed_runs = 0
	last_shot_quality = ball.timing_quality()
	var batting_controller := striker.get_node_or_null("BattingController") as RC3DBattingController if is_instance_valid(striker) else null
	var shot_result: Dictionary = {}
	if is_instance_valid(batting_controller):
		shot_result = batting_controller.strike(ball)
	if shot_result.get("hit", false):
		last_shot_quality = float(shot_result.get("quality", last_shot_quality))
	else:
		ball.play_shot(pending_shot_direction, pending_shot_power)
	AudioManager.play_effect("bat")
	var camera_manager := get_node_or_null("CameraManager") as RC3DBroadcastCameraManager
	if is_instance_valid(camera_manager):
		camera_manager.show_ball_tracking(ball)
	_start_fielding_chase()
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
	await get_tree().create_timer(3.0 if was_hit else 1.0).timeout
	while running_between_wickets:
		await get_tree().process_frame
	var runs_before_delivery: int = MatchSession.runs
	var wickets_before_delivery: int = MatchSession.wickets
	var dismissed_batter_name := ""
	var dismissal_type := ""
	live_ball = false
	if delivery_extra_type != "wide":
		MatchSession.batter_balls[delivery_striker_index] += 1
	if was_wicket or run_out_on_delivery or fielding_caught:
		if run_out_on_delivery:
			MatchSession.runs += completed_runs
			MatchSession.batter_runs[delivery_striker_index] += completed_runs
			message_label.text = "RUN OUT! Fielder collects during the run — %d down." % (MatchSession.wickets + 1)
		elif fielding_caught:
			message_label.text = "CAUGHT! Fielder takes the catch — %d down." % (MatchSession.wickets + 1)
		else:
			message_label.text = "BOWLED! The delivery hits the stumps — %d down." % (MatchSession.wickets + 1)
		var dismissed_slot := run_out_batter_slot if run_out_on_delivery and run_out_batter_slot >= 0 else delivery_striker_slot
		var dismissed_index := MatchSession.batter_for_slot(dismissed_slot)
		dismissed_batter_name = MatchSession.batter_names[dismissed_index]
		dismissal_type = "Run out" if run_out_on_delivery else "Caught" if fielding_caught else "Bowled"
		MatchSession.wickets += 1
		var incoming_batter := MatchSession.replace_dismissed_batter(dismissed_slot)
		if incoming_batter >= 0:
			message_label.text += " %s comes in." % MatchSession.batter_names[incoming_batter]
		AudioManager.play_effect("wicket")
		if delivery_extra_type == "no_ball":
			MatchSession.runs += 1
			MatchSession.no_balls += 1
	elif delivery_extra_type == "wide":
		MatchSession.runs += 1
		MatchSession.wides += 1
		message_label.text = "WIDE! One extra run — this delivery does not count."
	elif delivery_extra_type == "no_ball":
		MatchSession.runs += 1
		MatchSession.no_balls += 1
		if was_hit and is_instance_valid(ball):
			var no_ball_boundary: bool = absf(ball.global_position.x) >= 15.0 or absf(ball.global_position.z) >= 15.0
			var no_ball_bat_runs := 6 if no_ball_boundary and ball.global_position.y > 0.55 else 4 if no_ball_boundary else completed_runs
			MatchSession.runs += no_ball_bat_runs
			MatchSession.batter_runs[delivery_striker_index] += no_ball_bat_runs
			if no_ball_bat_runs == 6 or no_ball_bat_runs == 4:
				AudioManager.play_effect("boundary")
			message_label.text = "NO-BALL + %d bat run(s)! Free hit next legal ball." % no_ball_bat_runs
		else:
			message_label.text = "NO-BALL! One extra run — free hit next legal ball."
	elif keeper_collected and delivery_extra_type == "bye":
		MatchSession.runs += 1
		MatchSession.byes += 1
		message_label.text = "BYE! The ball passes the bat and one bye is awarded."
	elif keeper_collected and delivery_extra_type == "leg_bye":
		MatchSession.runs += 1
		MatchSession.leg_byes += 1
		message_label.text = "LEG-BYE! One run is awarded after the ball passes the batter."
	elif keeper_collected:
		message_label.text = "KEEPER COLLECTS — no run completed."
	elif was_hit and is_instance_valid(ball):
		var at_boundary: bool = absf(ball.global_position.x) >= 15.0 or absf(ball.global_position.z) >= 15.0
		var runs := 6 if at_boundary and ball.global_position.y > 0.55 else 4 if at_boundary else completed_runs
		MatchSession.runs += runs
		MatchSession.batter_runs[delivery_striker_index] += runs
		if runs == 6:
			AudioManager.play_effect("boundary")
			message_label.text = "SIX! The ball clears the boundary."
		elif runs == 4:
			AudioManager.play_effect("boundary")
			message_label.text = "FOUR! The ball reaches the boundary."
		elif fielding_ball_collected:
			message_label.text = "FIELDed! %d run(s) completed before the pickup." % runs
		elif runs == 0:
			message_label.text = "Dot ball — no completed run."
		else:
			message_label.text = "%d run(s) recorded." % runs
	else:
		message_label.text = "Dot ball — no runs."
	var delivery_runs: int = MatchSession.runs - runs_before_delivery
	var delivery_wicket: bool = MatchSession.wickets > wickets_before_delivery
	var bye_runs := 1 if keeper_collected and delivery_extra_type == "bye" else 0
	var leg_bye_runs := 1 if keeper_collected and delivery_extra_type == "leg_bye" else 0
	var conceded_runs: int = MatchSession.bowler_conceded_runs(delivery_runs, bye_runs, leg_bye_runs)
	var legal_delivery: bool = MatchSession.is_legal_bowling_delivery(delivery_extra_type)
	var bowler_wicket: bool = delivery_wicket and MatchSession.is_bowler_wicket(dismissal_type)
	MatchSession.record_bowling_delivery(conceded_runs, legal_delivery, bowler_wicket)
	var notation := _delivery_notation(delivery_runs, delivery_wicket)
	MatchSession.delivery_log.append(notation)
	if delivery_extra_type != "wide" and delivery_extra_type != "no_ball":
		MatchSession.balls += 1
	if MatchSession.balls > 0 and MatchSession.balls % 6 == 0:
		MatchSession.select_next_bowler()
	if delivery_wicket:
		MatchSession.record_fall_of_wicket(dismissed_batter_name, dismissal_type)
	if delivery_extra_type == "no_ball":
		free_hit_active = true
	elif delivery_extra_type != "wide":
		free_hit_active = false
	_update_score()
	message_label.text += "\nLAST BALLS: " + _recent_ball_log(MatchSession.delivery_log)
	if is_instance_valid(ball):
		ball.queue_free()
	if MatchSession.mode == "quick" and MatchSession.innings == 2 and MatchSession.runs >= MatchSession.target:
		_finish_match(true)
		return
	if MatchSession.wickets >= 10 or MatchSession.balls >= MatchSession.overs_limit() * 6:
		_finish_innings()
		return
	await get_tree().create_timer(0.45).timeout
	delivery_resolving = false
	_start_bowling_sequence()

	# Non-boundary runs now count only after both batters complete a crease-to-crease run.

func _spawn_ball() -> void:
	if innings_finished or match_finished:
		return
	delivery_number += 1
	for index in range(fielders.size()):
		if is_instance_valid(fielders[index]) and index < fielder_home_positions.size():
			fielders[index].position = fielder_home_positions[index]
	delivery_striker_slot = MatchSession.striker_index
	delivery_striker_index = MatchSession.batter_for_slot(delivery_striker_slot)
	swing_pending = false
	swing_used = false
	live_ball = false
	running_between_wickets = false
	completed_runs = 0
	fielding_started = false
	fielding_ball_collected = false
	fielding_caught = false
	keeper_collected = false
	run_out_on_delivery = false
	run_out_batter_slot = -1
	var new_ball := RigidBody3D.new()
	new_ball.set_script(BALL_SCRIPT)
	ball = new_ball as CricketBall
	ball.name = "CricketBall"
	var line_offset: float = [0.0, -0.28, 0.28, 0.12, -0.12][(delivery_number - 1) % 5]
	delivery_extra_type = "none"
	if delivery_number % 11 == 0:
		delivery_extra_type = "wide"
		line_offset = 1.2
	elif delivery_number % 17 == 0:
		delivery_extra_type = "no_ball"
	elif delivery_number % 23 == 0:
		delivery_extra_type = "bye"
		line_offset = 0.48
	elif delivery_number % 29 == 0:
		delivery_extra_type = "leg_bye"
		line_offset = -0.48
	var variation: float = [0.0, 0.7, -0.35, 0.4][(delivery_number - 1) % 4]
	var pace: float = 11.0 + variation
	if bowling_style == "swing":
		pace = 9.8 + variation
	elif bowling_style == "spin":
		pace = 7.6 + variation * 0.5
	var curve_direction := -1.0 if delivery_number % 2 == 0 else 1.0
	ball.configure_delivery(Vector3(line_offset, 2.1, -1.5), Vector3(0.0, 0.0, pace), line_offset, bowling_style, curve_direction)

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
	var camera_manager := get_node_or_null("CameraManager") as RC3DBroadcastCameraManager
	if is_instance_valid(camera_manager):
		camera_manager.show_behind_stumps()
	delivery_active = true
	AudioManager.play_effect("delivery")
	if delivery_extra_type == "wide":
		message_label.text = "WIDE delivery — outside the batter's reach."
	elif delivery_extra_type == "no_ball":
		message_label.text = "NO-BALL delivery — extra run and free hit next ball."
	elif delivery_extra_type == "bye":
		message_label.text = "BYE opportunity — let the ball pass through to the keeper."
	elif delivery_extra_type == "leg_bye":
		message_label.text = "LEG-BYE opportunity — let the delivery pass the batter."
	elif free_hit_active:
		message_label.text = "FREE HIT — catches and bowled dismissals are disabled."
	else:
		message_label.text = "Delivery %d — time your shot in the batting zone." % delivery_number

func _start_bowling_sequence() -> void:
	if bowling_sequence_active or innings_finished:
		return
	var camera_manager := get_node_or_null("CameraManager") as RC3DBroadcastCameraManager
	if is_instance_valid(camera_manager):
		camera_manager.show_bowler_run_up()
	bowling_sequence_active = true
	delivery_active = false
	if is_instance_valid(bowler):
		bowler.position = Vector3(-1.4, 0.0, -11.0)
		await get_tree().create_timer(0.18).timeout
		var run_up := create_tween()
		run_up.set_trans(Tween.TRANS_SINE)
		run_up.set_ease(Tween.EASE_IN_OUT)
		run_up.tween_property(bowler, "position", Vector3(-0.45, 0.0, -1.9), 0.82)
		await run_up.finished
		if bowler.has_method("play_bowling_delivery"):
			bowler.call("play_bowling_delivery")
		await get_tree().create_timer(0.18).timeout
	bowling_sequence_active = false
	_spawn_ball()

func _on_pace_pressed() -> void:
	bowling_style = "pace"
	message_label.text = "Bowling style set to PACE."

func _on_swing_pressed() -> void:
	bowling_style = "swing"
	message_label.text = "Bowling style set to SWING."

func _on_spin_pressed() -> void:
	bowling_style = "spin"
	message_label.text = "Bowling style set to SPIN."

func _delivery_notation(runs_scored: int, wicket: bool) -> String:
	if wicket:
		return "W"
	match delivery_extra_type:
		"wide":
			return "WD"
		"no_ball":
			return "NB" if runs_scored <= 1 else "NB+%d" % (runs_scored - 1)
		"bye":
			return "B%d" % runs_scored
		"leg_bye":
			return "LB%d" % runs_scored
	if runs_scored == 0:
		return "."
	return str(runs_scored)

func _format_batter_scorecard(runs: Array, balls_faced: Array) -> String:
	var entries: Array[String] = []
	for index in range(MatchSession.batter_names.size()):
		if balls_faced[index] > 0 or runs[index] > 0:
			entries.append("%s %d (%d)" % [MatchSession.batter_names[index], runs[index], balls_faced[index]])
	if entries.is_empty():
		return "No batting figures"
	return ", ".join(entries)

func _recent_ball_log(entries: Array[String]) -> String:
	var recent: Array[String] = []
	var start_index: int = maxi(0, entries.size() - 6)
	for index in range(start_index, entries.size()):
		recent.append(entries[index])
	return "  ".join(recent)

func _update_score() -> void:
	var completed_overs: int = int(MatchSession.balls / 6)
	var balls_in_over: int = MatchSession.balls % 6
	var innings_text := "INN %d" % MatchSession.innings if MatchSession.mode == "quick" else "PRACTICE"
	score_label.text = "RC3D  %s  %d/%d     OVERS  %d.%d / %d" % [innings_text, MatchSession.runs, MatchSession.wickets, completed_overs, balls_in_over, MatchSession.overs_limit()]

func _on_run_pressed() -> void:
	if not live_ball or running_between_wickets or completed_runs >= 2 or fielding_ball_collected:
		return
	if not is_instance_valid(striker) or not is_instance_valid(non_striker):
		return
	running_between_wickets = true
	message_label.text = "RUN! Both batters are sprinting for the opposite crease."
	run_tween = create_tween()
	run_tween.set_parallel(true)
	run_tween.tween_property(striker, "position", Vector3(0.0, 0.0, -7.0), 0.95)
	run_tween.tween_property(non_striker, "position", Vector3(0.0, 0.0, 7.0), 0.95)
	run_tween.tween_property(striker, "rotation_degrees:y", 0.0, 0.95)
	run_tween.tween_property(non_striker, "rotation_degrees:y", 180.0, 0.95)
	await run_tween.finished
	if run_out_on_delivery:
		running_between_wickets = false
		return
	var previous_striker := striker
	striker = non_striker
	non_striker = previous_striker
	completed_runs += 1
	MatchSession.striker_index = 1 - MatchSession.striker_index
	running_between_wickets = false
	message_label.text = "%d run(s) completed. Tap RUN again to attempt another." % completed_runs

func _start_fielding_chase() -> void:
	if fielding_started or fielders.is_empty() or not is_instance_valid(ball):
		return
	fielding_started = true
	await get_tree().create_timer(0.2).timeout
	if not live_ball or not is_instance_valid(ball):
		return
	var predicted_landing := ball.global_position + ball.linear_velocity * 0.42
	predicted_landing.x = clampf(predicted_landing.x, -14.0, 14.0)
	predicted_landing.z = clampf(predicted_landing.z, -14.0, 14.0)
	predicted_landing.y = 0.0
	var closest_fielder: Node3D
	var closest_distance := INF
	for fielder in fielders:
		if not is_instance_valid(fielder):
			continue
		var distance := Vector2(fielder.global_position.x - predicted_landing.x, fielder.global_position.z - predicted_landing.z).length()
		if distance < closest_distance:
			closest_distance = distance
			closest_fielder = fielder
	if closest_fielder == null:
		return
	var chase_elapsed := 0.0
	while chase_elapsed < 2.55 and live_ball and is_instance_valid(ball):
		if absf(ball.global_position.x) >= 13.0 or absf(ball.global_position.z) >= 13.0:
			var camera_manager := get_node_or_null("CameraManager") as RC3DBroadcastCameraManager
			if is_instance_valid(camera_manager):
				camera_manager.show_boundary_chase(ball)
		if absf(ball.global_position.x) >= 15.0 or absf(ball.global_position.z) >= 15.0:
			return
		var target := ball.global_position + ball.linear_velocity * 0.16
		target.x = clampf(target.x, -14.0, 14.0)
		target.z = clampf(target.z, -14.0, 14.0)
		target.y = 0.0
		var distance_to_target := closest_fielder.global_position.distance_to(target)
		var step_time := clampf(distance_to_target / 8.0, 0.12, 0.28)
		if distance_to_target > 0.2:
			closest_fielder.look_at(Vector3(target.x, closest_fielder.global_position.y + 1.0, target.z), Vector3.UP)
		var chase := create_tween()
		chase.tween_property(closest_fielder, "global_position", target, step_time)
		await chase.finished
		chase_elapsed += step_time
		if not live_ball or not is_instance_valid(ball):
			return
		var horizontal_distance := Vector2(closest_fielder.global_position.x - ball.global_position.x, closest_fielder.global_position.z - ball.global_position.z).length()
		var ball_height := ball.global_position.y
		var ball_speed := ball.linear_velocity.length()
		if not free_hit_active and delivery_extra_type != "no_ball" and horizontal_distance <= 1.35 and ball_height >= 1.15 and ball_height <= 3.4 and ball_speed <= 13.5:
			fielding_caught = true
			fielding_ball_collected = true
			ball.linear_velocity = Vector3.ZERO
			ball.angular_velocity = Vector3.ZERO
			ball.freeze = true
			if closest_fielder.has_method("play_catch_action"):
				closest_fielder.call("play_catch_action")
			live_ball = false
			running_between_wickets = false
			message_label.text = "TAKEN! The fielder holds the catch."
			return
		if horizontal_distance <= 1.65 and ball_height <= 1.8:
			fielding_ball_collected = true
			ball.linear_velocity = Vector3.ZERO
			ball.angular_velocity = Vector3.ZERO
			ball.freeze = true
			if running_between_wickets:
				message_label.text = "QUICK THROW! Fielder targets the nearest stumps."
				_attempt_run_out_throw(closest_fielder)
			else:
				live_ball = false
				message_label.text = "FIELDER COLLECTS! Ball returned to the wicket."
			return

func _attempt_run_out_throw(fielder: Node3D) -> void:
	if not is_instance_valid(ball) or not is_instance_valid(fielder):
		return
	if fielder.has_method("play_throw_action"):
		fielder.call("play_throw_action")
	var near_end_z := 8.6 if absf(fielder.global_position.z - 8.6) < absf(fielder.global_position.z + 8.6) else -8.6
	var stump_target := Vector3(0.0, 0.55, near_end_z)
	var throw_aim := Vector3(clampf(fielder.global_position.x * 0.10, -0.48, 0.48), stump_target.y, near_end_z)
	var throw_distance := fielder.global_position.distance_to(throw_aim)
	var flight_time := clampf(throw_distance / 20.0, 0.22, 0.62)
	var start_position := ball.global_position
	var arc_position := start_position.lerp(throw_aim, 0.5)
	arc_position.y = maxf(start_position.y, throw_aim.y) + 1.0
	var throw_tween := create_tween()
	throw_tween.tween_property(ball, "global_position", arc_position, flight_time * 0.5)
	throw_tween.tween_property(ball, "global_position", throw_aim, flight_time * 0.5)
	await throw_tween.finished
	if not is_instance_valid(ball):
		return
	var stump_accuracy := Vector2(ball.global_position.x - stump_target.x, ball.global_position.z - stump_target.z).length()
	if running_between_wickets and stump_accuracy <= 0.65:
		run_out_on_delivery = true
		run_out_batter_slot = MatchSession.batter_slot_nearest_end(striker.position.z, non_striker.position.z, MatchSession.striker_index, near_end_z)
		message_label.text = "RUN OUT! Direct hit at the stumps."
	else:
		live_ball = false
		message_label.text = "SAFE! The throw arrives after the crease run."


func _finish_innings() -> void:
	innings_finished = true
	delivery_active = false
	live_ball = false
	if is_instance_valid(ball):
		ball.queue_free()
	if MatchSession.mode == "quick" and MatchSession.innings == 1:
		delivery_resolving = false
		MatchSession.begin_second_innings()
		innings_finished = false
		delivery_number = 0
		free_hit_active = false
		if is_instance_valid(striker):
			striker.position = Vector3(0.0, 0.0, 7.0)
		if is_instance_valid(non_striker):
			non_striker.position = Vector3(0.0, 0.0, -7.0)
		message_label.text = "INNINGS BREAK — %s need %d to win." % [MatchSession.team_b, MatchSession.target]
		_update_score()
		await get_tree().create_timer(2.0).timeout
		_start_bowling_sequence()
	else:
		if MatchSession.mode == "practice":
			match_finished = true
			message_label.text = "PRACTICE SESSION COMPLETE — %d/%d" % [MatchSession.runs, MatchSession.wickets]
			score_label.text = "PRACTICE COMPLETE  •  %d RUNS" % MatchSession.runs
			delivery_resolving = false
		else:
			_finish_match(false)

func _finish_match(chased_successfully: bool) -> void:
	match_finished = true
	delivery_resolving = false
	innings_finished = true
	delivery_active = false
	live_ball = false
	if is_instance_valid(ball):
		ball.queue_free()
	var result := "%s win by %d wicket(s)!" % [MatchSession.team_b, 10 - MatchSession.wickets] if chased_successfully else "%s win by %d run(s)!" % [MatchSession.team_a, MatchSession.first_innings_runs - MatchSession.runs]
	if MatchSession.runs == MatchSession.first_innings_runs and not chased_successfully:
		result = "Match tied!"
	message_label.text = "MATCH COMPLETE — %s" % result
	var first_overs := "%d.%d" % [int(MatchSession.first_innings_balls / 6), MatchSession.first_innings_balls % 6]
	var second_overs := "%d.%d" % [int(MatchSession.balls / 6), MatchSession.balls % 6]
	var extras := MatchSession.wides + MatchSession.no_balls + MatchSession.byes + MatchSession.leg_byes
	score_label.text = "FINAL  %s %d/%d (%s)  |  %s %d/%d (%s)" % [MatchSession.team_a, MatchSession.first_innings_runs, MatchSession.first_innings_wickets, first_overs, MatchSession.team_b, MatchSession.runs, MatchSession.wickets, second_overs]
	message_label.text += "\n%s extras: %d  |  %s extras: %d (WD %d, NB %d, B %d, LB %d)" % [MatchSession.team_a, MatchSession.first_innings_extras, MatchSession.team_b, extras, MatchSession.wides, MatchSession.no_balls, MatchSession.byes, MatchSession.leg_byes]
	message_label.text += "\n%s bowling: O %s, R %d, W %d  |  %s bowling: O %s, R %d, W %d" % [MatchSession.team_b, MatchSession.bowler_overs_text(true), MatchSession.first_innings_bowler_runs_conceded, MatchSession.first_innings_bowler_wickets, MatchSession.team_a, MatchSession.bowler_overs_text(), MatchSession.bowler_runs_conceded, MatchSession.bowler_wickets]
	message_label.text += "\n%s bowling card: %s  |  %s bowling card: %s" % [MatchSession.team_b, MatchSession.bowler_scorecard(true), MatchSession.team_a, MatchSession.bowler_scorecard()]
	message_label.text += "\n%s batting: %s  |  %s batting: %s" % [MatchSession.team_a, _format_batter_scorecard(MatchSession.first_innings_batter_runs, MatchSession.first_innings_batter_balls), MatchSession.team_b, _format_batter_scorecard(MatchSession.batter_runs, MatchSession.batter_balls)]
	message_label.text += "\nFall of wickets — %s: %s  |  %s: %s" % [MatchSession.team_a, MatchSession.fall_of_wickets_text(true), MatchSession.team_b, MatchSession.fall_of_wickets_text()]
	message_label.text += "\n%s last balls: %s  |  %s last balls: %s" % [MatchSession.team_a, _recent_ball_log(MatchSession.first_innings_delivery_log), MatchSession.team_b, _recent_ball_log(MatchSession.delivery_log)]


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
