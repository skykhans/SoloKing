extends Node

const TEAM_BLUE := 0
const TEAM_RED := 1
const TEAM_NEUTRAL := 2

const SAVE_PATH := "user://save_data.json"

var selected_hero_id: String = "liubei"
var selected_summoner_id: String = "flash"
var selected_mode: String = "5v5" # "5v5" or "1v1"
var ai_difficulty: String = "normal" # "normal" or "hard"
var auto_level_skills: bool = true
var audio_enabled: bool = true
var bgm_enabled: bool = true
var camera_lock_default: bool = true

var last_match_result: Dictionary = {}
var match_history: Array[Dictionary] = []

var _ui_font: Font = null
var _ui_theme: Theme = null


func _ready() -> void:
	load_data()
	_init_theme()


func save_data() -> void:
	var payload: Dictionary = {
		"auto_level_skills": auto_level_skills,
		"audio_enabled": audio_enabled,
		"bgm_enabled": bgm_enabled,
		"camera_lock_default": camera_lock_default,
		"match_history": match_history,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	auto_level_skills = bool(d.get("auto_level_skills", true))
	audio_enabled = bool(d.get("audio_enabled", true))
	bgm_enabled = bool(d.get("bgm_enabled", true))
	camera_lock_default = bool(d.get("camera_lock_default", true))
	var raw_hist: Variant = d.get("match_history", [])
	if raw_hist is Array:
		match_history.clear()
		for item in (raw_hist as Array):
			if item is Dictionary:
				match_history.append(item as Dictionary)


func record_match(entry: Dictionary) -> void:
	last_match_result = entry
	match_history.push_front(entry)
	while match_history.size() > 20:
		match_history.pop_back()
	save_data()


func clear_match_history() -> void:
	match_history.clear()
	save_data()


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
	sys_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	sys_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	_ui_font = sys_font

	var theme := Theme.new()
	theme.default_font = _ui_font
	theme.default_font_size = 15

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.09, 0.15, 0.14, 0.96)
	btn_normal.border_color = Color("665943")
	btn_normal.set_border_width_all(1)
	btn_normal.set_corner_radius_all(3)
	btn_normal.content_margin_left = 10
	btn_normal.content_margin_right = 10
	btn_normal.content_margin_top = 6
	btn_normal.content_margin_bottom = 6

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color("293c35")
	btn_hover.border_color = Color("c8a570")

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color("423728")
	btn_pressed.border_color = Color("d0ae75")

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
	panel_sb.bg_color = Color(0.055, 0.094, 0.083, 0.94)
	panel_sb.border_color = Color("736448")
	panel_sb.set_border_width_all(1)
	panel_sb.set_corner_radius_all(3)
	panel_sb.shadow_size = 3
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox("panel", "Panel", panel_sb)

	var scroll_track := StyleBoxFlat.new()
	scroll_track.bg_color = Color("14201c")
	scroll_track.content_margin_left = 4
	scroll_track.content_margin_right = 4
	var scroll_grab := StyleBoxFlat.new()
	scroll_grab.bg_color = Color("77654a")
	theme.set_stylebox("scroll", "VScrollBar", scroll_track)
	theme.set_stylebox("grabber", "VScrollBar", scroll_grab)
	theme.set_stylebox("grabber_highlight", "VScrollBar", btn_hover)
	theme.set_stylebox("grabber_pressed", "VScrollBar", btn_pressed)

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
