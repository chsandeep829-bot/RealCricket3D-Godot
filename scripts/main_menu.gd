extends Control

const NAVY := Color("#071326")
const PANEL := Color("#0b1b30")
const PANEL_ALT := Color("#132b43")
const ORANGE := Color("#ff7417")
const CYAN := Color("#16b8c8")
const WHITE := Color("#f4f7fb")
const MUTED := Color("#a9b9c9")

var screen_root: Control
var status_label: Label
var selected_format := "T20"
var selected_team_a := "INDIA"
var selected_team_b := "AUSTRALIA"

func _ready() -> void:
	_build_3d_backdrop()
	_build_shell()
	_show_home()

func _build_3d_backdrop() -> void:
	var viewport_container := SubViewportContainer.new()
	viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport_container.stretch = true
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viewport_container)

	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport_container.add_child(viewport)

	var world := Node3D.new()
	world.name = "MenuStadiumWorld"
	viewport.add_child(world)

	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("#06152a")
	sky_material.sky_horizon_color = Color("#1b4560")
	sky_material.ground_bottom_color = Color("#071426")
	sky_material.ground_horizon_color = Color("#17354b")
	environment_node.environment = environment
	environment.sky = sky
	sky.sky_material = sky_material
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#8daec8")
	environment.ambient_light_energy = 0.65
	world.add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -25.0, 0.0)
	sun.light_color = Color("#d6e8ff")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	world.add_child(sun)

	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(90.0, 90.0)
	ground.mesh = ground_mesh
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#0b382d")
	ground_material.roughness = 1.0
	ground.material_override = ground_material
	ground.position.y = -0.15
	world.add_child(ground)

	var stadium_script: Script = load("res://scripts/stadium_generator.gd")
	if stadium_script != null:
		var stadium := Node3D.new()
		stadium.name = "Stadium"
		stadium.set_script(stadium_script)
		world.add_child(stadium)

	var pitch := MeshInstance3D.new()
	var pitch_mesh := BoxMesh.new()
	pitch_mesh.size = Vector3(3.2, 0.12, 18.0)
	pitch.mesh = pitch_mesh
	pitch.position = Vector3(0.0, 0.03, 0.0)
	var pitch_material := StandardMaterial3D.new()
	pitch_material.albedo_color = Color("#8b7354")
	pitch_material.roughness = 0.95
	pitch.material_override = pitch_material
	world.add_child(pitch)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 19.0, 31.0)
	camera.fov = 48.0
	camera.look_at(Vector3(0.0, 1.0, -1.0), Vector3.UP)
	camera.current = true
	world.add_child(camera)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-28.0, 150.0, 0.0)
	fill.light_color = Color("#1c9eb5")
	fill.light_energy = 0.42
	world.add_child(fill)

func _build_shell() -> void:
	var tint := ColorRect.new()
	tint.color = Color(0.015, 0.045, 0.085, 0.68)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)

	var top := Panel.new()
	top.position = Vector2(22, 14)
	top.size = Vector2(1236, 58)
	_apply_panel_style(top, Color(0.025, 0.07, 0.12, 0.88), Color("#24516a"))
	add_child(top)
	_add_label(top, "RC3D", Rect2(18, 4, 100, 48), 34, ORANGE, true)
	_add_label(top, "REAL CRICKET 3D  /  THE NEXT INNINGS", Rect2(125, 12, 390, 32), 14, WHITE, true)
	_add_label(top, "CREDITS  0   +     COINS  12.6K   +     XP  140/310", Rect2(830, 12, 385, 32), 14, WHITE, true)

	var nav := Panel.new()
	nav.position = Vector2(22, 82)
	nav.size = Vector2(1236, 48)
	_apply_panel_style(nav, Color(0.025, 0.07, 0.12, 0.88), Color("#24516a"))
	add_child(nav)
	var nav_items: Array[String] = ["HOME", "QUICK MATCH", "PRACTICE", "TOURNAMENT", "CAREER", "PROFILE", "SETTINGS"]
	var nav_x: float = 10.0
	for item in nav_items:
		var nav_width: float = 164.0 if item == "QUICK MATCH" else 145.0
		var b := _make_button(item, Rect2(nav_x, 6, nav_width, 36), Callable(self, "_on_nav").bind(item), nav)
		_style_button(b, ORANGE if item == "HOME" else PANEL_ALT, Color("#ff984f") if item == "HOME" else Color("#1d405d"), NAVY if item == "HOME" else WHITE)
		nav_x += nav_width + 6.0

	screen_root = Control.new()
	screen_root.position = Vector2(22, 144)
	screen_root.size = Vector2(1236, 492)
	add_child(screen_root)

	var footer := Panel.new()
	footer.position = Vector2(22, 648)
	footer.size = Vector2(1236, 58)
	_apply_panel_style(footer, Color(0.025, 0.07, 0.12, 0.9), Color("#24516a"))
	add_child(footer)
	var footer_items: Array[String] = ["HOME", "MULTIPLAYER", "MATCH MODES", "STORE"]
	var fx: float = 16.0
	for item in footer_items:
		var fb := _make_button(item, Rect2(fx, 8, 292, 42), Callable(self, "_on_nav").bind(item), footer)
		_style_button(fb, PANEL_ALT, Color("#1d405d"), WHITE)
		fx += 302.0

func _clear_screen() -> void:
	for child in screen_root.get_children():
		child.queue_free()

func _show_home() -> void:
	_clear_screen()
	_add_label(screen_root, "WELCOME TO THE BIG STAGE", Rect2(12, 0, 600, 30), 17, CYAN, true)
	_add_label(screen_root, "PICK YOUR NEXT CHALLENGE", Rect2(12, 30, 600, 30), 25, WHITE, true)
	_add_photo_card(Rect2(12, 76, 360, 176), "QUICK MATCH", "T20 SHOWDOWN", "Choose teams, venue and match format.", ORANGE, "PLAY MATCH", Callable(self, "_show_match_setup"))
	_add_photo_card(Rect2(388, 76, 260, 176), "TRAINING ACADEMY", "NET SESSIONS", "Practice timing and shot selection.", CYAN, "ENTER NETS", Callable(self, "_start_practice"))
	_add_photo_card(Rect2(12, 268, 300, 176), "TOURNAMENT", "ROAD TO GLORY", "Build your route to the final.", Color("#a47cff"), "EXPLORE", Callable(self, "_show_tournament"))
	_add_photo_card(Rect2(328, 268, 320, 176), "CAREER MODE", "YOUR JOURNEY", "Create a player and rise through leagues.", Color("#e9bb55"), "EXPLORE", Callable(self, "_show_career"))

	var hero := _make_panel(Rect2(676, 0, 548, 444), Color(0.02, 0.10, 0.16, 0.92), Color("#23819a"))
	_add_label(hero, "SEASON 01  /  RISE OF A CHAMPION", Rect2(22, 18, 500, 26), 13, CYAN, true)
	_add_label(hero, "OWN THE", Rect2(22, 76, 340, 52), 42, WHITE, true)
	_add_label(hero, "CREASE.", Rect2(22, 122, 340, 62), 51, ORANGE, true)
	_add_label(hero, "A new stadium. A new challenge.\nYour story starts with the next ball.", Rect2(24, 202, 310, 62), 16, MUTED, false)
	var art := TextureRect.new()
	art.texture = load("res://assets/hero_cricketer.svg")
	art.position = Vector2(328, 66)
	art.size = Vector2(205, 270)
	art.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.add_child(art)
	var start := _make_button("START YOUR INNINGS  →", Rect2(22, 344, 270, 52), Callable(self, "_show_match_setup"), hero)
	_style_button(start, ORANGE, Color("#ff984f"), NAVY)
	status_label = _add_label(screen_root, "3D STADIUM VIEW  •  ORIGINAL RC3D BRANDING", Rect2(12, 452, 1210, 28), 13, WHITE, true)

func _show_match_setup() -> void:
	_clear_screen()
	_add_label(screen_root, "MATCH CENTRE", Rect2(12, 0, 600, 38), 28, WHITE, true)
	_add_label(screen_root, "Choose your format, teams and venue before the toss.", Rect2(12, 38, 900, 26), 14, MUTED, false)
	var setup := _make_panel(Rect2(12, 78, 760, 360), Color(0.025, 0.08, 0.13, 0.94), Color("#28647b"))
	_add_label(setup, "MATCH FORMAT", Rect2(22, 16, 300, 26), 15, CYAN, true)
	var formats: Array[String] = ["T10", "T20", "ODI", "TEST"]
	var x: float = 22.0
	for format in formats:
		var b := _make_button(format, Rect2(x, 54, 150, 42), Callable(self, "_choose_format").bind(format), setup)
		_style_button(b, ORANGE if selected_format == format else PANEL_ALT, Color("#ff984f"), NAVY if selected_format == format else WHITE)
		x += 170.0
	_add_label(setup, "YOUR TEAM", Rect2(22, 122, 300, 26), 15, CYAN, true)
	var team_a := _make_button(selected_team_a + "  ▾", Rect2(22, 158, 300, 48), Callable(self, "_cycle_team_a"), setup)
	_style_button(team_a, PANEL_ALT, Color("#1d405d"), WHITE)
	_add_label(setup, "OPPONENT", Rect2(390, 122, 300, 26), 15, CYAN, true)
	var team_b := _make_button(selected_team_b + "  ▾", Rect2(390, 158, 300, 48), Callable(self, "_cycle_team_b"), setup)
	_style_button(team_b, PANEL_ALT, Color("#1d405d"), WHITE)
	_add_label(setup, "VENUE  •  RC3D INTERNATIONAL STADIUM", Rect2(22, 232, 680, 28), 14, WHITE, true)
	_add_label(setup, "Toss, innings, overs and scorecard are part of the upcoming match-rules milestone.", Rect2(22, 270, 700, 42), 12, MUTED, false)
	var begin := _make_button("START MATCH  →", Rect2(22, 316, 250, 42), Callable(self, "_start_match"), setup)
	_style_button(begin, ORANGE, Color("#ff984f"), NAVY)
	_add_photo_card(Rect2(798, 78, 426, 360), "MATCH NIGHT", "UNDER THE LIGHTS", "A full 3D stadium backdrop is rendered behind the menu.", CYAN, "BACK TO HOME", Callable(self, "_show_home"))

func _show_practice() -> void:
	_clear_screen()
	_add_label(screen_root, "TRAINING ACADEMY", Rect2(12, 0, 600, 38), 28, WHITE, true)
	_add_photo_card(Rect2(12, 76, 370, 340), "BATTING NETS", "MASTER YOUR TIMING", "Work on Loft, Stroke, Push and Leave with swipe controls.", ORANGE, "START PRACTICE", Callable(self, "_start_practice"))
	_add_photo_card(Rect2(400, 76, 370, 340), "BOWLING LAB", "FIND YOUR LINE", "Bowling variations and target practice are planned.", CYAN, "COMING SOON", Callable(self, "_show_practice"))
	_add_photo_card(Rect2(788, 76, 436, 340), "FIELDING ZONE", "OWN THE OUTFIELD", "Catching, throwing and fielding drills are planned.", Color("#a47cff"), "COMING SOON", Callable(self, "_show_practice"))

func _show_tournament() -> void:
	_clear_screen()
	_add_label(screen_root, "TOURNAMENT HUB", Rect2(12, 0, 600, 38), 28, WHITE, true)
	_add_photo_card(Rect2(12, 76, 370, 340), "CHAMPIONS CUP", "KNOCKOUT SERIES", "Build a tournament bracket and compete for the title.", Color("#a47cff"), "BACK TO HOME", Callable(self, "_show_home"))
	_add_photo_card(Rect2(400, 76, 370, 340), "LEAGUE SEASON", "ROAD TO THE FINAL", "League tables, fixtures and qualification are planned.", CYAN, "BACK TO HOME", Callable(self, "_show_home"))
	_add_photo_card(Rect2(788, 76, 436, 340), "INTERNATIONAL", "WORLD STAGE", "International tournament progression is planned.", ORANGE, "BACK TO HOME", Callable(self, "_show_home"))

func _show_career() -> void:
	_clear_screen()
	_add_label(screen_root, "CAREER MODE", Rect2(12, 0, 600, 38), 28, WHITE, true)
	_add_photo_card(Rect2(12, 76, 370, 340), "PLAYER JOURNEY", "FROM CLUB TO COUNTRY", "Player creation, progression and selection are planned.", ORANGE, "BACK TO HOME", Callable(self, "_show_home"))
	_add_photo_card(Rect2(400, 76, 370, 340), "TRAINING", "BUILD YOUR SKILLS", "Batting, bowling and fitness progression are planned.", CYAN, "BACK TO HOME", Callable(self, "_show_home"))
	_add_photo_card(Rect2(788, 76, 436, 340), "CAREER RECORDS", "MAKE HISTORY", "Season stats, milestones and awards are planned.", Color("#e9bb55"), "BACK TO HOME", Callable(self, "_show_home"))

func _on_nav(item: String) -> void:
	match item:
		"HOME": _show_home()
		"QUICK MATCH", "MULTIPLAYER": _show_match_setup()
		"PRACTICE", "NETS": _show_practice()
		"TOURNAMENT", "TOURNAMENTS": _show_tournament()
		"CAREER": _show_career()
		"PROFILE": _show_career()
		"SETTINGS": _show_settings()
		"MATCH MODES": _show_match_setup()
		"STORE": _show_store()

func _show_settings() -> void:
	_clear_screen()
	_add_label(screen_root, "SETTINGS", Rect2(12, 0, 600, 38), 28, WHITE, true)
	_add_photo_card(Rect2(12, 76, 580, 330), "GAME OPTIONS", "YOUR EXPERIENCE", "Graphics quality, audio and control options will be configured here.", CYAN, "BACK TO HOME", Callable(self, "_show_home"))

func _show_store() -> void:
	_clear_screen()
	_add_label(screen_root, "RC3D STORE", Rect2(12, 0, 600, 38), 28, WHITE, true)
	_add_photo_card(Rect2(12, 76, 580, 330), "CUSTOMISATION", "MAKE IT YOURS", "Original kits, bats and player cosmetics are planned.", ORANGE, "BACK TO HOME", Callable(self, "_show_home"))

func _choose_format(value: String) -> void:
	selected_format = value
	_show_match_setup()

func _cycle_team_a() -> void:
	var teams: Array[String] = ["INDIA", "AUSTRALIA", "ENGLAND", "SOUTH AFRICA", "NEW ZEALAND"]
	selected_team_a = teams[(teams.find(selected_team_a) + 1) % teams.size()]
	_show_match_setup()

func _cycle_team_b() -> void:
	var teams: Array[String] = ["AUSTRALIA", "INDIA", "PAKISTAN", "SRI LANKA", "WEST INDIES"]
	selected_team_b = teams[(teams.find(selected_team_b) + 1) % teams.size()]
	_show_match_setup()

func _start_match() -> void:
	MatchSession.mode = "quick"
	MatchSession.format = selected_format
	MatchSession.team_a = selected_team_a
	MatchSession.team_b = selected_team_b
	MatchSession.reset_match()
	get_tree().change_scene_to_file("res://scenes/practice_ground.tscn")

func _start_practice() -> void:
	MatchSession.mode = "practice"
	MatchSession.format = "T20"
	MatchSession.reset_match()
	get_tree().change_scene_to_file("res://scenes/practice_ground.tscn")

func _add_photo_card(rect: Rect2, eyebrow: String, heading: String, description: String, accent: Color, action: String, callback: Callable) -> void:
	var card := _make_panel(rect, Color(0.025, 0.075, 0.12, 0.94), accent)
	var image := TextureRect.new()
	image.texture = load("res://assets/hero_cricketer.svg")
	image.position = Vector2(rect.size.x - minf(rect.size.x * 0.42, 160.0), 28)
	image.size = Vector2(minf(rect.size.x * 0.4, 150.0), minf(rect.size.y * 0.55, 190.0))
	image.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.modulate = Color(1, 1, 1, 0.88)
	card.add_child(image)
	_add_label(card, eyebrow, Rect2(18, 12, rect.size.x - 36, 24), 11, accent, true)
	_add_label(card, heading, Rect2(18, 48, rect.size.x - 36, 48), 22, WHITE, true)
	_add_label(card, description, Rect2(18, 108, rect.size.x - 36, 62), 13, MUTED, false)
	var button_width: float = minf(rect.size.x - 36, 190.0)
	var b := _make_button(action, Rect2(18, rect.size.y - 54, button_width, 38), callback, card)
	_style_button(b, accent, accent.lightened(0.14), NAVY)

func _make_panel(rect: Rect2, fill: Color, border: Color) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	_apply_panel_style(panel, fill, border)
	screen_root.add_child(panel)
	return panel

func _apply_panel_style(panel: Panel, fill: Color, border: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", style)

func _add_label(parent: Control, value: String, rect: Rect2, font_size: int, color: Color, bold: bool) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	parent.add_child(label)
	return label

func _make_button(value: String, rect: Rect2, callback: Callable, parent: Control) -> Button:
	var button := Button.new()
	button.text = value
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size", 13)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _style_button(button: Button, normal: Color, hover: Color, text_color: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = hover if state == "hover" else normal.darkened(0.12) if state == "pressed" else normal
		style.corner_radius_top_left = 5
		style.corner_radius_top_right = 5
		style.corner_radius_bottom_left = 5
		style.corner_radius_bottom_right = 5
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
