extends Node3D

@onready var score_label: Label = %ScoreLabel
@onready var message_label: Label = %MessageLabel

var ball: RigidBody3D
var delivery_active := false
var swipe_start := Vector2.ZERO
var tracking_swipe := false
const BATTER_POSITION := Vector3(0.0, 0.0, 7.0)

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
            var swipe_delta := event.position - swipe_start
            tracking_swipe = false
            if swipe_delta.length() > 35.0:
                _play_shot("stroke", swipe_delta)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            swipe_start = event.position
            tracking_swipe = true
        elif tracking_swipe:
            var swipe_delta := event.position - swipe_start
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
    if not delivery_active:
        return
    delivery_active = false
    message_label.text = "Leave selected — no shot played."
    _resolve_delivery(false)

func _play_shot(shot_type: String, swipe_delta: Vector2) -> void:
    if not delivery_active or not is_instance_valid(ball):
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
    ball.linear_velocity = Vector3.ZERO
    ball.apply_central_impulse(direction * power)
    message_label.text = "%s shot played" % shot_type.capitalize()
    _resolve_delivery(true)

func _resolve_delivery(was_hit: bool) -> void:
    await get_tree().create_timer(2.0 if was_hit else 1.6).timeout
    if was_hit and is_instance_valid(ball):
        var travel := Vector2(
            ball.global_position.x - BATTER_POSITION.x,
            ball.global_position.z - BATTER_POSITION.z
        ).length()
        var runs := _runs_from_distance(travel)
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

func _runs_from_distance(distance: float) -> int:
    if distance >= 16.0:
        return 6
    if distance >= 12.0:
        return 4
    if distance >= 8.0:
        return 3
    if distance >= 5.0:
        return 2
    return 1

func _spawn_ball() -> void:
    ball = RigidBody3D.new()
    ball.name = "CricketBall"
    ball.mass = 0.16
    ball.position = Vector3(0.0, 0.78, 5.4)
    ball.linear_velocity = Vector3(0.0, 0.0, 5.0)
    ball.continuous_cd = true

    var physics_material := PhysicsMaterial.new()
    physics_material.bounce = 0.38
    physics_material.friction = 0.55
    ball.physics_material_override = physics_material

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
    message_label.text = "Swipe to hit, or choose Loft / Stroke / Push / Leave."

func _update_score() -> void:
    score_label.text = "SCORE  %d/%d     BALLS  %d" % [MatchSession.runs, MatchSession.wickets, MatchSession.balls]

func _on_back_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
