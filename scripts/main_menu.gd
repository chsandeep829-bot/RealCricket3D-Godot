extends Control

@onready var status_label: Label = %StatusLabel

func _ready() -> void:
    get_viewport().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
    $Content/QuickMatch.pressed.connect(_on_quick_match_pressed)
    $Content/Practice.pressed.connect(_on_practice_pressed)
    $Content/Tournament.pressed.connect(_on_tournament_pressed)
    $Content/Career.pressed.connect(_on_career_pressed)
    $Content/Settings.pressed.connect(_on_settings_pressed)

func _on_quick_match_pressed() -> void:
    _open_match("quick")

func _on_practice_pressed() -> void:
    _open_match("practice")

func _on_career_pressed() -> void:
    status_label.text = "Career Mode is planned for a later development phase."

func _on_tournament_pressed() -> void:
    status_label.text = "Tournament Mode is planned for a later development phase."

func _on_settings_pressed() -> void:
    status_label.text = "Settings will be added in a later phase."

func _open_match(mode: String) -> void:
    var scene := load("res://scenes/practice_ground.tscn") as PackedScene
    if scene == null:
        status_label.text = "Unable to load the match scene."
        push_error("Missing scene: res://scenes/practice_ground.tscn")
        return
    MatchSession.mode = mode
    MatchSession.runs = 0
    MatchSession.wickets = 0
    MatchSession.balls = 0
    get_tree().change_scene_to_packed(scene)
