extends SceneTree

var failed := false

func _initialize() -> void:
	call_deferred("_run_tests")

func _expect(condition: bool, description: String) -> void:
	if not condition:
		failed = true
		push_error("FAILED: " + description)

func _run_tests() -> void:
	var session = load("res://scripts/match_session.gd").new()

	_expect(session.batter_names.size() == 11, "eleven-player roster")
	_expect(session.batter_for_slot(0) == 0, "opening striker slot")
	_expect(session.batter_for_slot(1) == 1, "opening non-striker slot")
	_expect(session.batter_slot_nearest_end(8.0, -8.0, 0, 8.6) == 0, "run-out selects striker at striker end")
	_expect(session.batter_slot_nearest_end(-8.0, 8.0, 0, 8.6) == 1, "run-out selects non-striker at striker end")
	_expect(session.batter_slot_nearest_end(-8.0, 8.0, 1, 8.6) == 0, "run-out end mapping follows strike rotation")
	_expect(session.replace_dismissed_batter(0) == 2, "first incoming batter")
	_expect(session.batter_for_slot(0) == 2, "incoming batter occupies dismissed slot")
	_expect(session.replace_dismissed_batter(1) == 3, "second incoming batter")
	_expect(session.batter_for_slot(1) == 3, "second incoming batter occupies slot")
	session.wickets = 10
	_expect(session.replace_dismissed_batter(0) == -1, "no incoming batter after tenth wicket")
	session.wickets = 0
	_expect(session.is_bowled_dismissal_allowed("none", false), "normal delivery allows bowled")
	_expect(not session.is_bowled_dismissal_allowed("no_ball", false), "no-ball prevents bowled")
	_expect(not session.is_bowled_dismissal_allowed("none", true), "free hit prevents bowled")
	_expect(not session.is_bowled_dismissal_allowed("no_ball", true), "no-ball free-hit combination")


	_expect(session.is_legal_bowling_delivery("none"), "normal delivery counts as legal")
	_expect(not session.is_legal_bowling_delivery("wide"), "wide does not count as legal")
	_expect(not session.is_legal_bowling_delivery("no_ball"), "no-ball does not count as legal")
	_expect(session.bowler_conceded_runs(5, 1, 0) == 4, "bye excluded from bowler conceded runs")
	_expect(session.bowler_conceded_runs(6, 0, 1) == 5, "leg-bye excluded from bowler conceded runs")
	_expect(session.bowler_conceded_runs(2, 4, 0) == 0, "bowler conceded runs never negative")
	_expect(session.is_bowler_wicket("Bowled"), "bowled credited to bowler")
	_expect(session.is_bowler_wicket("Caught"), "caught credited to bowler")
	_expect(not session.is_bowler_wicket("Run out"), "run out not credited to bowler")

	session.reset_match()
	_expect(session.bowler_names.size() == 11, "eleven-player bowling roster")
	session.record_bowling_delivery(2, true, false)
	session.record_bowling_delivery(1, false, false)
	_expect(session.bowler_balls[0] == 1 and session.bowler_runs[0] == 3, "active bowler receives legal ball and runs")
	_expect(session.select_next_bowler() == 1, "bowler rotates after over")
	_expect(session.select_next_bowler() == 2, "bowler selection skips previous over bowler")
	session.bowler_balls[3] = 24
	session.active_bowler_index = 2
	_expect(session.select_next_bowler() == 4, "bowler at quota is skipped")
	_expect(session.bowler_scorecard().contains("Bowler 01 0.1-3-0"), "individual bowling card notation")

	session.format = "T10"
	_expect(session.overs_limit() == 10, "T10 over limit")
	session.format = "T20"
	_expect(session.overs_limit() == 20, "T20 over limit")
	session.format = "ODI"
	_expect(session.overs_limit() == 50, "ODI over limit")
	session.format = "TEST"
	_expect(session.overs_limit() == 90, "prototype Test over limit")

	session.reset_match()
	session.record_bowling_delivery(1, true, false)
	session.record_bowling_delivery(4, true, true)
	session.record_bowling_delivery(1, false, false)
	_expect(session.bowler_legal_balls == 2, "bowler legal balls exclude wides/no-balls")
	_expect(session.bowler_runs_conceded == 6, "bowler conceded runs")
	_expect(session.bowler_wickets == 1, "bowler wicket count")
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
	session.wickets = 1
	session.runs = 20
	session.balls = 12
	session.record_fall_of_wicket("Batter 01", "Bowled")
	_expect(session.fall_of_wickets_text() == "1-20 (Batter 01, Bowled, 2.0)", "fall-of-wicket notation")
	session.wickets = 4
	session.runs = 126
	session.balls = 113
	session.begin_second_innings()

	_expect(session.first_innings_runs == 126, "first innings total preserved")
	_expect(session.first_innings_wickets == 4, "first innings wickets preserved")
	_expect(session.first_innings_balls == 113, "first innings balls preserved")
	_expect(session.first_innings_bowler_legal_balls == 2, "first innings bowler balls preserved")
	_expect(session.first_innings_bowler_runs_conceded == 6, "first innings bowler runs preserved")
	_expect(session.first_innings_bowler_wickets == 1, "first innings bowler wickets preserved")
	_expect(session.first_innings_bowler_balls[0] == 2, "first innings individual bowler balls preserved")
	_expect(session.first_innings_bowler_runs[0] == 5, "first innings individual bowler runs preserved")
	_expect(session.first_innings_bowler_wicket_figures[0] == 1, "first innings individual bowler wickets preserved")
	_expect(session.bowler_balls[0] == 0 and session.bowler_runs[0] == 0, "second innings individual bowling figures reset")
	_expect(session.first_innings_extras == 8, "first innings extras preserved")
	_expect(session.first_innings_batter_runs[0] == 72 and session.first_innings_batter_runs[1] == 41, "first innings batter runs preserved")
	_expect(session.first_innings_batter_balls[0] == 58 and session.first_innings_batter_balls[1] == 39, "first innings batter balls preserved")
	_expect(session.first_innings_batter_runs.size() == 11, "full first innings batting card preserved")
	_expect(session.first_innings_delivery_log == ["1", ".", "4", "W"], "first innings delivery log preserved")
	_expect(session.first_innings_fall_of_wickets == ["1-20 (Batter 01, Bowled, 2.0)"], "first innings fall of wickets preserved")
	_expect(session.fall_of_wickets.is_empty(), "second innings fall of wickets reset")
	_expect(session.target == 127, "chase target")
	_expect(session.innings == 2, "second innings state")
	_expect(session.runs == 0 and session.wickets == 0 and session.balls == 0, "second innings totals reset")
	_expect(session.wides == 0 and session.no_balls == 0 and session.byes == 0 and session.leg_byes == 0, "second innings extras reset")
	_expect(session.batter_runs.size() == 11 and session.batter_balls.size() == 11, "second innings full batting card")
	_expect(session.batter_slot_indices == [0, 1] and session.next_batter_index == 2, "second innings batting order reset")
	_expect(session.delivery_log.is_empty(), "second innings delivery log reset")
	_expect(session.bowler_legal_balls == 0 and session.bowler_runs_conceded == 0 and session.bowler_wickets == 0, "second innings bowling figures reset")

	session.reset_match()
	_expect(session.innings == 1 and session.target == 0, "new match reset")
	_expect(session.first_innings_batter_runs.size() == 11 and session.first_innings_batter_runs[0] == 0, "new match scorecard reset")
	_expect(session.first_innings_delivery_log.is_empty(), "new match delivery log reset")
	_expect(session.first_innings_fall_of_wickets.is_empty() and session.fall_of_wickets.is_empty(), "new match fall of wickets reset")
	_expect(session.first_innings_bowler_legal_balls == 0 and session.first_innings_bowler_runs_conceded == 0 and session.first_innings_bowler_wickets == 0, "new match bowling figures reset")

	if failed:
		push_error("MatchSession tests failed.")
		quit(1)
	else:
		print("MatchSession tests passed.")
		quit(0)
