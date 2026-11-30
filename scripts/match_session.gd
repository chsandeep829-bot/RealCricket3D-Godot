extends Node

# Match state shared by menu, innings and result scenes.
var mode: String = "practice"
var format: String = "T20"
var team_a: String = "INDIA"
var team_b: String = "AUSTRALIA"
var innings: int = 1
var runs: int = 0
var wickets: int = 0
var balls: int = 0
var first_innings_runs: int = 0
var target: int = 0
var wides: int = 0
var no_balls: int = 0
var byes: int = 0
var leg_byes: int = 0
var first_innings_wickets: int = 0
var first_innings_balls: int = 0
var bowler_legal_balls: int = 0
var bowler_runs_conceded: int = 0
var bowler_wickets: int = 0
var first_innings_bowler_legal_balls: int = 0
var first_innings_bowler_runs_conceded: int = 0
var first_innings_bowler_wickets: int = 0
var bowler_names := ["Bowler 01", "Bowler 02", "Bowler 03", "Bowler 04", "Bowler 05", "Bowler 06", "Bowler 07", "Bowler 08", "Bowler 09", "Bowler 10", "Bowler 11"]
var bowler_balls := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var bowler_runs := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var bowler_wicket_figures := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var first_innings_bowler_balls := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var first_innings_bowler_runs := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var first_innings_bowler_wicket_figures := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var active_bowler_index: int = 0
var previous_over_bowler_index: int = -1
var first_innings_extras: int = 0
var batter_names := ["Batter 01", "Batter 02", "Batter 03", "Batter 04", "Batter 05", "Batter 06", "Batter 07", "Batter 08", "Batter 09", "Batter 10", "Batter 11"]
var batter_runs := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var batter_balls := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var first_innings_batter_runs := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var first_innings_batter_balls := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
var batter_slot_indices := [0, 1]
var next_batter_index: int = 2
var striker_index: int = 0
var delivery_log: Array[String] = []
var first_innings_delivery_log: Array[String] = []
var fall_of_wickets: Array[String] = []
var first_innings_fall_of_wickets: Array[String] = []

func is_bowled_dismissal_allowed(extra_type: String, free_hit: bool) -> bool:
	return extra_type != "no_ball" and not free_hit

func batter_for_slot(slot: int) -> int:
	return batter_slot_indices[clampi(slot, 0, 1)]

func batter_slot_nearest_end(striker_z: float, non_striker_z: float, striker_slot: int, end_z: float) -> int:
	return clampi(striker_slot, 0, 1) if absf(striker_z - end_z) <= absf(non_striker_z - end_z) else 1 - clampi(striker_slot, 0, 1)

func replace_dismissed_batter(slot: int) -> int:
	if wickets >= 10 or next_batter_index >= batter_names.size():
		return -1
	var incoming_index := next_batter_index
	batter_slot_indices[clampi(slot, 0, 1)] = incoming_index
	next_batter_index += 1
	return incoming_index

func record_fall_of_wicket(batter_name: String, dismissal_type: String) -> void:
	var over_text := "%d.%d" % [int(balls / 6), balls % 6]
	fall_of_wickets.append("%d-%d (%s, %s, %s)" % [wickets, runs, batter_name, dismissal_type, over_text])

func fall_of_wickets_text(first_innings: bool = false) -> String:
	var entries := first_innings_fall_of_wickets if first_innings else fall_of_wickets
	return PackedStringArray(entries).join(", ") if not entries.is_empty() else "—"

func is_legal_bowling_delivery(extra_type: String) -> bool:
	return extra_type != "wide" and extra_type != "no_ball"

func bowler_conceded_runs(total_delivery_runs: int, bye_runs: int = 0, leg_bye_runs: int = 0) -> int:
	return maxi(0, total_delivery_runs - maxi(0, bye_runs) - maxi(0, leg_bye_runs))

func is_bowler_wicket(dismissal_type: String) -> bool:
	return dismissal_type != "Run out"

func record_bowling_delivery(runs_conceded: int, legal_delivery: bool, bowler_wicket: bool) -> void:
	var safe_runs := maxi(0, runs_conceded)
	bowler_runs_conceded += safe_runs
	if legal_delivery:
		bowler_legal_balls += 1
		bowler_balls[active_bowler_index] += 1
	bowler_runs[active_bowler_index] += safe_runs
	if bowler_wicket:
		bowler_wickets += 1
		bowler_wicket_figures[active_bowler_index] += 1

func bowling_quota() -> int:
	match format:
		"T10":
			return 2
		"T20":
			return 4
		"ODI":
			return 10
		_:
			return 18

func select_next_bowler() -> int:
	if bowler_names.is_empty():
		return -1
	previous_over_bowler_index = active_bowler_index
	var next_index := -1
	for offset in range(1, bowler_names.size() + 1):
		var candidate := (active_bowler_index + offset) % bowler_names.size()
		if candidate == previous_over_bowler_index:
			continue
		if int(bowler_balls[candidate] / 6) >= bowling_quota():
			continue
		next_index = candidate
		break
	if next_index >= 0:
		active_bowler_index = next_index
	return next_index

func bowler_scorecard(first_innings: bool = false) -> String:
	var balls_array := first_innings_bowler_balls if first_innings else bowler_balls
	var runs_array := first_innings_bowler_runs if first_innings else bowler_runs
	var wickets_array := first_innings_bowler_wicket_figures if first_innings else bowler_wicket_figures
	var entries: Array[String] = []
	for index in range(bowler_names.size()):
		if balls_array[index] > 0 or runs_array[index] > 0 or wickets_array[index] > 0:
			entries.append("%s %d.%d-%d-%d" % [bowler_names[index], int(balls_array[index] / 6), balls_array[index] % 6, runs_array[index], wickets_array[index]])
	return PackedStringArray(entries).join(" | ") if not entries.is_empty() else "No bowling figures"

func bowler_overs_text(first_innings: bool = false) -> String:
	var balls_bowled := first_innings_bowler_legal_balls if first_innings else bowler_legal_balls
	return "%d.%d" % [int(balls_bowled / 6), balls_bowled % 6]

func overs_limit() -> int:
	match format:
		"T10":
			return 10
		"ODI":
			return 50
		"TEST":
			return 90
		_:
			return 20

func reset_match() -> void:
	innings = 1
	runs = 0
	wickets = 0
	balls = 0
	first_innings_runs = 0
	target = 0
	wides = 0
	no_balls = 0
	byes = 0
	leg_byes = 0
	first_innings_wickets = 0
	first_innings_balls = 0
	first_innings_extras = 0
	bowler_legal_balls = 0
	bowler_runs_conceded = 0
	bowler_wickets = 0
	first_innings_bowler_legal_balls = 0
	first_innings_bowler_runs_conceded = 0
	first_innings_bowler_wickets = 0
	bowler_balls = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	bowler_runs = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	bowler_wicket_figures = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	first_innings_bowler_balls = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	first_innings_bowler_runs = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	first_innings_bowler_wicket_figures = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	active_bowler_index = 0
	previous_over_bowler_index = -1
	batter_runs = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	batter_balls = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	first_innings_batter_runs = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	first_innings_batter_balls = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	batter_slot_indices = [0, 1]
	next_batter_index = 2
	striker_index = 0
	delivery_log.clear()
	first_innings_delivery_log.clear()
	fall_of_wickets.clear()
	first_innings_fall_of_wickets.clear()

func begin_second_innings() -> void:
	first_innings_runs = runs
	first_innings_wickets = wickets
	first_innings_balls = balls
	first_innings_bowler_legal_balls = bowler_legal_balls
	first_innings_bowler_runs_conceded = bowler_runs_conceded
	first_innings_bowler_wickets = bowler_wickets
	first_innings_bowler_balls = bowler_balls.duplicate()
	first_innings_bowler_runs = bowler_runs.duplicate()
	first_innings_bowler_wicket_figures = bowler_wicket_figures.duplicate()
	first_innings_extras = wides + no_balls + byes + leg_byes
	first_innings_batter_runs = batter_runs.duplicate()
	first_innings_batter_balls = batter_balls.duplicate()
	first_innings_delivery_log = delivery_log.duplicate()
	first_innings_fall_of_wickets = fall_of_wickets.duplicate()
	fall_of_wickets.clear()
	delivery_log.clear()
	wides = 0
	no_balls = 0
	byes = 0
	leg_byes = 0
	target = first_innings_runs + 1
	innings = 2
	runs = 0
	wickets = 0
	balls = 0
	bowler_legal_balls = 0
	bowler_runs_conceded = 0
	bowler_wickets = 0
	bowler_balls = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	bowler_runs = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	bowler_wicket_figures = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	active_bowler_index = 0
	previous_over_bowler_index = -1
	batter_runs = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	batter_balls = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	batter_slot_indices = [0, 1]
	next_batter_index = 2
	striker_index = 0
