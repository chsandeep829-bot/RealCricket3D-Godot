extends SceneTree

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var session = load("res://scripts/match_session.gd").new()

	assert(session.batter_names.size() == 11)
	assert(session.batter_for_slot(0) == 0)
	assert(session.batter_for_slot(1) == 1)
	assert(session.replace_dismissed_batter(0) == 2)
	assert(session.batter_for_slot(0) == 2)
	assert(session.replace_dismissed_batter(1) == 3)
	assert(session.batter_for_slot(1) == 3)
	assert(session.is_bowled_dismissal_allowed("none", false))
	assert(not session.is_bowled_dismissal_allowed("no_ball", false))
	assert(not session.is_bowled_dismissal_allowed("none", true))
	assert(not session.is_bowled_dismissal_allowed("no_ball", true))

	session.format = "T10"
	assert(session.overs_limit() == 10)
	session.format = "T20"
	assert(session.overs_limit() == 20)
	session.format = "ODI"
	assert(session.overs_limit() == 50)
	session.format = "TEST"
	assert(session.overs_limit() == 90)

	session.reset_match()
	session.runs = 126
	session.wickets = 4
	session.balls = 113
	session.wides = 3
	session.no_balls = 2
	session.byes = 1
	session.leg_byes = 2
	session.batter_runs = [72, 41, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	session.batter_balls = [58, 39, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	session.delivery_log = ["1", ".", "4", "W"]
	session.begin_second_innings()

	assert(session.first_innings_runs == 126)
	assert(session.first_innings_wickets == 4)
	assert(session.first_innings_balls == 113)
	assert(session.first_innings_extras == 8)
	assert(session.first_innings_batter_runs[0] == 72 and session.first_innings_batter_runs[1] == 41)
	assert(session.first_innings_batter_balls[0] == 58 and session.first_innings_batter_balls[1] == 39)
	assert(session.first_innings_batter_runs.size() == 11)
	assert(session.first_innings_delivery_log == ["1", ".", "4", "W"])
	assert(session.target == 127)
	assert(session.innings == 2)
	assert(session.runs == 0 and session.wickets == 0 and session.balls == 0)
	assert(session.wides == 0 and session.no_balls == 0 and session.byes == 0 and session.leg_byes == 0)
	assert(session.batter_runs.size() == 11 and session.batter_balls.size() == 11)
	assert(session.batter_slot_indices == [0, 1] and session.next_batter_index == 2)
	assert(session.delivery_log.is_empty())

	session.reset_match()
	assert(session.innings == 1 and session.target == 0)
	assert(session.first_innings_batter_runs.size() == 11 and session.first_innings_batter_runs[0] == 0)
	assert(session.first_innings_delivery_log.is_empty())
	print("MatchSession tests passed.")
	quit()
