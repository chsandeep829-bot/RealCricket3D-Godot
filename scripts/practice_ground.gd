extends Node3D

@onready var score_label: Label = %ScoreLabel
@onready var message_label: Label = %MessageLabel

var ball: RigidBody3D
var delivery_count := 0

func _ready() -> void:
    _update_score()
    _spawn_ball()

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.pressed:
        _hit_ball(event.position)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        _hit_ball(event.position)

func _hit_ball(_screen_position: Vector2) -> void:
    if not is_instance_valid(ball):
        _spawn_ball()
        return
    var direction := Vector3(randf_range(-0.45, 0.45), randf_range(0.55, 0.9), -1.0).normalized()
    ball.apply_central_impulse(direction * 8.0)
    MatchSession.runs += 1
    MatchSession.balls += 1
    message_label.text = "Shot played! Prototype run recorded."
    _update_score()
    await get_tree().create_timer(2.0).timeout
    if is_instance_valid(ball):
        ball.queue_free()
    _spawn_ball()

func _spawn_ball() -> void:
    ball = RigidBody3D.new()
    ball.name = "CricketBall"
    ball.mass = 0.16
    ball.position = Vector3(0.0, 1.05, -2.8)
    var mesh := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.11
    sphere.height = 0.22
    mesh.mesh = sphere
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.72, 0.08, 0.06)
    mesh.material_override = material
    ball.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 0.11
    collision.shape = shape
    ball.add_child(collision)
    add_child(ball)

func _update_score() -> void:
    score_label.text = "SCORE  %d/%d     BALLS  %d" % [MatchSession.runs, MatchSession.wickets, MatchSession.balls]

func _on_back_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
