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
var first_innings_extras: int = 0
var batter_runs := [0, 0]
var batter_balls := [0, 0]
var first_innings_batter_runs := [0, 0]
var first_innings_batter_balls := [0, 0]
var striker_index: int = 0
var delivery_log: Array[String] = []
var first_innings_delivery_log: Array[String] = []

func is_bowled_dismissal_allowed(extra_type: String, free_hit: bool) -> bool:
	return extra_type != "no_ball" and not free_hit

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
	batter_runs = [0, 0]
	batter_balls = [0, 0]
	first_innings_batter_runs = [0, 0]
	first_innings_batter_balls = [0, 0]
	striker_index = 0
	delivery_log.clear()
	first_innings_delivery_log.clear()

func begin_second_innings() -> void:
	first_innings_runs = runs
	first_innings_wickets = wickets
	first_innings_balls = balls
	first_innings_extras = wides + no_balls + byes + leg_byes
	first_innings_batter_runs = batter_runs.duplicate()
	first_innings_batter_balls = batter_balls.duplicate()
	first_innings_delivery_log = delivery_log.duplicate()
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
	batter_runs = [0, 0]
	batter_balls = [0, 0]
	striker_index = 0
