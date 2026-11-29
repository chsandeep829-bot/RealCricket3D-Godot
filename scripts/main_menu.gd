extends Control

const NAVY := Color("#071326")
const PANEL := Color("#101f35")
const PANEL_LIGHT := Color("#172b45")
const ORANGE := Color("#ff7417")
const CYAN := Color("#16b8c8")
const WHITE := Color("#f4f7fb")
const MUTED := Color("#9aadc2")

var status_label: Label

func _ready() -> void:
	get_viewport().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	_build_dashboard()

func _build_dashboard() -> void:
	var background := ColorRect.new()
	background.color = NAVY
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var glow := ColorRect.new()
	glow.color = Color("#0b2940")
	glow.position = Vector2(760, 0)
	glow.size = Vector2(520, 650)
	glow.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	glow.anchor_left = 0.58
	glow.anchor_right = 1.0
	glow.offset_left = 0
	glow.offset_right = 0
	glow.offset_top = 0
	glow.offset_bottom = -70
	background.add_child(glow)

	_add_label(self, "RC3D", Rect2(34, 14, 120, 48), 34, ORANGE, true)
	_add_label(self, "REAL CRICKET 3D  /  THE NEXT INNINGS", Rect2(150, 23, 430, 30), 15, WHITE, true)
	_add_panel(self, Rect2(820, 12, 420, 48), PANEL_LIGHT, Color("#29425c"))
	_add_label(self, "CREDITS   0     +       COINS   12.6K     +       XP   140/310", Rect2(836, 21, 390, 28), 14, WHITE, true)

	var nav := _add_panel(self, Rect2(34, 78, 1210, 48), PANEL, Color("#29425c"))
	var nav_items := ["HOME", "QUESTS", "MISSIONS", "SHOT BOOK", "PROFILE", "NETS", "TIPS", "SETTINGS"]
	var x := 18.0
	for item in nav_items:
		var width := 128.0 if item != "SHOT BOOK" else 145.0
		var button := _make_button(item, Rect2(x, 5, width, 38), Callable(self, "_on_nav_pressed").bind(item), nav)
		if item == "HOME":
			_style_button(button, ORANGE, Color("#ff8d32"), NAVY)
		else:
			_style_button(button, PANEL, PANEL_LIGHT, WHITE)
		x += width + 5.0

	_add_label(self, "FEATURED MATCHES", Rect2(38, 143, 380, 30), 18, CYAN, true)
	_add_feature_card(Rect2(34, 180, 360, 190), "01  /  QUICK MATCH", "T20 SHOWDOWN", "Jump straight into a fast match.", "PLAY NOW", ORANGE, Callable(self, "_on_quick_match_pressed"))
	_add_feature_card(Rect2(410, 180, 250, 190), "02  /  PRACTICE", "NET SESSIONS", "Master timing and shot selection.", "ENTER NETS", CYAN, Callable(self, "_on_practice_pressed"))
	_add_feature_card(Rect2(34, 384, 300, 150), "03  /  TOURNAMENT", "ROAD TO GLORY", "Compete for the championship.", "COMING SOON", Color("#9b75ff"), Callable(self, "_on_tournament_pressed"))
	_add_feature_card(Rect2(350, 384, 310, 150), "04  /  CAREER", "YOUR JOURNEY", "Build your cricket legacy.", "COMING SOON", Color("#e4b84e"), Callable(self, "_on_career_pressed"))

	var hero := _add_panel(self, Rect2(684, 143, 560, 391), Color("#0d2940"), Color("#1e5870"))
	hero.clip_contents = true
	_add_label(hero, "SEASON 01  •  RISE OF A CHAMPION", Rect2(26, 22, 500, 28), 14, CYAN, true)
	_add_label(hero, "OWN THE", Rect2(28, 82, 480, 62), 43, WHITE, true)
	_add_label(hero, "CREASE.", Rect2(28, 132, 480, 70), 54, ORANGE, true)
	_add_label(hero, "Every ball is a new chance.\nMake your moment count.", Rect2(32, 218, 330, 54), 18, MUTED, false)
	var hero_art := TextureRect.new()
	hero_art.texture = load("res://assets/hero_cricketer.svg")
	hero_art.position = Vector2(365, 78)
	hero_art.size = Vector2(170, 205)
	hero_art.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.add_child(hero_art)
	var hero_button := _make_button("START YOUR INNINGS  →", Rect2(30, 306, 290, 52), Callable(self, "_on_quick_match_pressed"), hero)
	_style_button(hero_button, ORANGE, Color("#ff984f"), NAVY)
	_add_label(hero, "ORIGINAL GAME • ORIGINAL IDENTITY", Rect2(335, 326, 205, 24), 11, MUTED, true)

	status_label = _add_label(self, "WELCOME TO REAL CRICKET 3D  •  SELECT YOUR NEXT CHALLENGE", Rect2(38, 548, 1200, 28), 14, WHITE, true)

	var footer := _add_panel(self, Rect2(34, 588, 1210, 92), Color("#0c192b"), Color("#263c54"))
	var footer_items := ["⌂  HOME", "♟  MULTIPLAYER", "🏆  TOURNAMENTS", "◉  MODES", "▣  STORE"]
	var fx := 12.0
	for i in range(footer_items.size()):
		var w := 225.0
		var b := _make_button(footer_items[i], Rect2(fx, 14, w, 62), Callable(self, "_on_footer_pressed").bind(footer_items[i]), footer)
		if i == 0:
			_style_button(b, ORANGE, Color("#ff984f"), NAVY)
		else:
			_style_button(b, PANEL_LIGHT, Color("#24415f"), WHITE)
		fx += 237.0

func _add_feature_card(rect: Rect2, eyebrow: String, heading: String, description: String, action: String, accent: Color, callback: Callable) -> void:
	var card := _add_panel(self, rect, PANEL, accent)
	card.clip_contents = true
	var stripe := ColorRect.new()
	stripe.color = accent
	stripe.position = Vector2(0, 0)
	stripe.size = Vector2(6, rect.size.y)
	card.add_child(stripe)
	_add_label(card, eyebrow, Rect2(18, 10, rect.size.x - 32, 20), 10, accent, true)
	var compact := rect.size.y < 170.0
	_add_label(card, heading, Rect2(18, 34, rect.size.x - 32, 36), 21 if compact else 23, WHITE, true)
	_add_label(card, description, Rect2(18, 72 if compact else 82, rect.size.x - 32, 24 if compact else 34), 12 if compact else 13, MUTED, false)
	var action_button := _make_button(action, Rect2(18, rect.size.y - (39 if compact else 48), minf(rect.size.x - 36, 180), 30 if compact else 36), callback, card)
	_style_button(action_button, accent, accent.lightened(0.15), NAVY)

func _add_panel(parent: Control, rect: Rect2, fill: Color, border_color: Color) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border_color
	style.set_border_width_all(1)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func _add_label(parent: Control, value: String, rect: Rect2, font_size: int, color: Color, bold: bool) -> Label:
	var label := Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.4))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	for pair in [["normal", normal], ["hover", hover], ["pressed", normal.darkened(0.15)], ["focus", normal]]:
		var style := StyleBoxFlat.new()
		style.bg_color = pair[1]
		style.corner_radius_top_left = 5
		style.corner_radius_top_right = 5
		style.corner_radius_bottom_left = 5
		style.corner_radius_bottom_right = 5
		button.add_theme_stylebox_override(pair[0], style)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)

func _on_nav_pressed(item: String) -> void:
	if item == "HOME":
		status_label.text = "HOME  •  YOUR CRICKET JOURNEY STARTS HERE"
	else:
		status_label.text = "%s  •  THIS FEATURE WILL BE BUILT IN A FUTURE PHASE." % item

func _on_footer_pressed(item: String) -> void:
	if item.contains("HOME"):
		status_label.text = "HOME  •  SELECT A MATCH OR TRAINING SESSION."
	elif item.contains("MODES"):
		status_label.text = "MODES  •  QUICK MATCH AND PRACTICE ARE AVAILABLE."
	else:
		status_label.text = "%s  •  THIS MODE IS PLANNED FOR A FUTURE PHASE." % item

func _on_quick_match_pressed() -> void:
	_open_match("quick")

func _on_practice_pressed() -> void:
	_open_match("practice")

func _on_career_pressed() -> void:
	status_label.text = "CAREER MODE  •  PLAYER PROGRESSION IS UNDER DEVELOPMENT."

func _on_tournament_pressed() -> void:
	status_label.text = "TOURNAMENTS  •  COMPETITION MODE IS UNDER DEVELOPMENT."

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
