extends Node

const TEAM_BLUE := 0
const TEAM_RED := 1
const TEAM_NEUTRAL := 2

var selected_hero_id: String = "liubei"
var selected_summoner_id: String = "flash"
var selected_mode: String = "5v5" # "5v5" or "1v1"
var ai_difficulty: String = "normal" # "normal" or "hard"
var auto_level_skills: bool = true
var audio_enabled: bool = true

var last_match_result: Dictionary = {}

var _ui_font: Font = null
var _ui_theme: Theme = null


func _ready() -> void:
	_init_theme()


func _init_theme() -> void:
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray([
		"Microsoft YaHei UI",
		"Microsoft YaHei",
		"SimHei",
		"PingFang SC",
		"Noto Sans CJK SC",
		"Arial",
	])
	sys_font.antialiasing = TextServer.FONT_ANTIALIASING_LCD
	sys_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	_ui_font = sys_font

	var theme := Theme.new()
	theme.default_font = _ui_font
	theme.default_font_size = 15

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.09, 0.13, 0.21, 0.94)
	btn_normal.border_color = Color(0.72, 0.56, 0.24, 0.92)
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(8)
	btn_normal.shadow_size = 3
	btn_normal.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
	btn_normal.content_margin_left = 10
	btn_normal.content_margin_right = 10
	btn_normal.content_margin_top = 6
	btn_normal.content_margin_bottom = 6

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color(0.16, 0.23, 0.35, 0.98)
	btn_hover.border_color = Color(0.98, 0.80, 0.38, 1.0)

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color(0.06, 0.09, 0.15, 0.98)
	btn_pressed.border_color = Color(1.0, 0.88, 0.48, 1.0)

	var btn_disabled := btn_normal.duplicate()
	btn_disabled.bg_color = Color(0.07, 0.08, 0.11, 0.65)
	btn_disabled.border_color = Color(0.32, 0.32, 0.36, 0.5)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_color("font_color", "Button", Color(0.95, 0.93, 0.86, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.96, 0.78, 1.0))
	theme.set_color("font_disabled_color", "Button", Color(0.55, 0.55, 0.58, 0.8))

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.06, 0.09, 0.15, 0.92)
	panel_sb.border_color = Color(0.64, 0.50, 0.22, 0.90)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(10)
	panel_sb.shadow_size = 5
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox("panel", "Panel", panel_sb)

	_ui_theme = theme
	if get_tree() and get_tree().root:
		get_tree().root.theme = _ui_theme


func get_ui_font() -> Font:
	if _ui_font == null:
		_init_theme()
	return _ui_font


func get_ui_theme() -> Theme:
	if _ui_theme == null:
		_init_theme()
	return _ui_theme


func apply_theme(control: Control) -> void:
	if control:
		control.theme = get_ui_theme()
