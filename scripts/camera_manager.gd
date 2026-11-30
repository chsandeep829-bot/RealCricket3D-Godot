extends Node
class_name RC3DBroadcastCameraManager

## Add Camera3D nodes to the exported array in the desired shot order.

@export var cameras: Array[Camera3D] = []
@export var transition_duration := 0.65
@export var tracking_camera_index := 2
@export var tracking_target: Node3D
@export var tracking_offset := Vector3(0.0, 4.0, 7.0)
@export var tracking_smoothing := 5.0

var active_camera: Camera3D
var active_camera_index := -1
var _transition_tween: Tween


func _ready() -> void:
	if cameras.size() > 0:
		switch_to(0, true)


func switch_to(index: int, instant := false) -> void:
	if index < 0 or index >= cameras.size():
		push_warning("Broadcast camera index is out of range.")
		return
	var next_camera := cameras[index]
	if not is_instance_valid(next_camera):
		return

	if is_instance_valid(_transition_tween):
		_transition_tween.kill()

	if not is_instance_valid(active_camera) or instant:
		active_camera = next_camera
		active_camera_index = index
		active_camera.current = true
		return

	var previous := active_camera
	var destination_position := next_camera.global_position
	var destination_rotation := next_camera.global_rotation
	next_camera.global_transform = previous.global_transform
	active_camera = next_camera
	active_camera_index = index
	active_camera.current = true

	_transition_tween = create_tween()
	_transition_tween.set_trans(Tween.TRANS_SINE)
	_transition_tween.set_ease(Tween.EASE_IN_OUT)
	_transition_tween.tween_property(
		active_camera,
		"global_position",
		destination_position,
		transition_duration
	)
	_transition_tween.parallel().tween_property(
		active_camera,
		"global_rotation",
		destination_rotation,
		transition_duration
	)


func _process(delta: float) -> void:
	if not is_instance_valid(active_camera):
		return
	if (active_camera_index == tracking_camera_index or active_camera_index == 3) and is_instance_valid(tracking_target):
		var offset := tracking_offset if active_camera_index == tracking_camera_index else Vector3(7.0, 5.0, 4.0)
		var target_position := tracking_target.global_position + offset
		var weight := 1.0 - exp(-tracking_smoothing * delta)
		active_camera.global_position = active_camera.global_position.lerp(
			target_position,
			weight
		)
		active_camera.look_at(tracking_target.global_position, Vector3.UP)


func tracking_camera() -> Camera3D:
	if tracking_camera_index < 0 or tracking_camera_index >= cameras.size():
		return null
	return cameras[tracking_camera_index]


func show_bowler_run_up() -> void:
	switch_to(0)


func show_behind_stumps() -> void:
	switch_to(1)


func show_ball_tracking(target: Node3D) -> void:
	tracking_target = target
	switch_to(tracking_camera_index)


func show_boundary_chase(target: Node3D = null) -> void:
	if is_instance_valid(target):
		tracking_target = target
	switch_to(3)
