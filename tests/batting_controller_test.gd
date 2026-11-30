extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_run_tests")


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failed = true
		push_error("FAILED: " + description)


func _run_tests() -> void:
	var batter := Node3D.new()
	batter.rotation.y = PI
	root.add_child(batter)

	var sweet_spot := Marker3D.new()
	sweet_spot.position = Vector3(0.0, 1.0, 0.0)
	batter.add_child(sweet_spot)

	var controller := RC3DBattingController.new()
	controller.batter = batter
	controller.sweet_spot = sweet_spot
	batter.add_child(controller)

	var ball := CricketBall.new()
	root.add_child(ball)
	await process_frame
	ball.global_position = sweet_spot.global_position
	controller.set_shot_style("loft")
	controller.set_timing(RC3DBattingController.Timing.PERFECT)
	controller.begin_swing()
	var perfect_result: Dictionary = controller.strike(ball)

	_expect(perfect_result.get("hit", false), "sweet-spot contact is accepted")
	_expect(is_equal_approx(float(perfect_result.get("quality", 0.0)), 1.0), "sweet-spot contact has maximum quality")
	_expect(float(perfect_result.get("launch_angle", 0.0)) > 50.0, "loft shot produces a high launch angle")
	var perfect_direction: Vector3 = perfect_result.get("direction", Vector3.ZERO)
	_expect(perfect_direction.z < 0.0, "shot direction points toward the bowler end")
	_expect(not ball.delivery_active, "successful shot ends the delivery")

	ball.delivery_active = true
	ball.global_position = sweet_spot.global_position + Vector3(0.1, 0.0, 0.0)
	controller.set_shot_style("push")
	controller.set_timing(RC3DBattingController.Timing.EARLY)
	controller.begin_swing()
	var early_result: Dictionary = controller.strike(ball)
	_expect(early_result.get("hit", false), "nearby edge contact is accepted")
	_expect(float(early_result.get("quality", 1.0)) < 1.0, "off-centre contact reduces quality")
	_expect(float(early_result.get("launch_angle", 90.0)) < 15.0, "push shot stays low")

	ball.delivery_active = true
	ball.global_position = sweet_spot.global_position + Vector3(2.0, 0.0, 0.0)
	controller.begin_swing()
	var miss_result: Dictionary = controller.strike(ball)
	_expect(not miss_result.get("hit", true), "contact outside sweet-spot radius is rejected")

	ball.queue_free()
	batter.queue_free()
	await process_frame

	if failed:
		push_error("Batting controller tests failed.")
		quit(1)
	else:
		print("Batting controller tests passed.")
		quit(0)
