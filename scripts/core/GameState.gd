extends Node

const ArcanaData := preload("res://scripts/data/ArcanaData.gd")

const TEAM_BLUE := 0
const TEAM_RED := 1
const TEAM_NEUTRAL := 2

const SAVE_PATH := "user://save_data.json"
const FPS_OPTIONS := [60, 90, 120, 0, 30]
const GFX_ORDER := ["high", "medium", "low"]

const AI_DIFFICULTY_ORDER: Array[String] = ["easy", "normal", "hard", "master"]
const AI_DIFFICULTIES: Dictionary = {
	"easy": {
		"id": "easy",
		"name": "轻松演武",
		"short": "轻松",
		"desc": "电脑思考 0.34s · 发育 85% · 伤害 86%",
		"think_interval": 0.34,
		"enemy_gold_mult": 0.85,
		"enemy_exp_mult": 0.85,
		"enemy_dmg_mult": 0.86,
		"enemy_skill_rate": 0.65,
		"retreat_hp": 0.22,
		"allow_tower_dive": false,
		"allow_flash_escape": false,
	},
	"normal": {
		"id": "normal",
		"name": "标准演武",
		"short": "标准",
		"desc": "电脑思考 0.22s · 发育 100% · 公平对抗",
		"think_interval": 0.22,
		"enemy_gold_mult": 1.00,
		"enemy_exp_mult": 1.00,
		"enemy_dmg_mult": 1.00,
		"enemy_skill_rate": 0.88,
		"retreat_hp": 0.26,
		"allow_tower_dive": false,
		"allow_flash_escape": true,
	},
	"hard": {
		"id": "hard",
		"name": "困难对决",
		"short": "困难",
		"desc": "电脑思考 0.14s · 发育 112% · 伤害 108%",
		"think_interval": 0.14,
		"enemy_gold_mult": 1.12,
		"enemy_exp_mult": 1.10,
		"enemy_dmg_mult": 1.08,
		"enemy_skill_rate": 1.00,
		"retreat_hp": 0.30,
		"allow_tower_dive": true,
		"allow_flash_escape": true,
	},
	"master": {
		"id": "master",
		"name": "宗师挑战",
		"short": "宗师",
		"desc": "电脑思考 0.09s · 发育 125% · 伤害 115%",
		"think_interval": 0.09,
		"enemy_gold_mult": 1.25,
		"enemy_exp_mult": 1.20,
		"enemy_dmg_mult": 1.15,
		"enemy_skill_rate": 1.00,
		"retreat_hp": 0.34,
		"allow_tower_dive": true,
		"allow_flash_escape": true,
	},
}

var selected_hero_id: String = "liubei"
var selected_summoner_id: String = "flash"
var selected_mode: String = "5v5" # "5v5", "1v1", "training"
var selected_lane: String = "AUTO" # "AUTO", "TOP", "JUNGLE", "MID", "BOT", "SUP"
var ai_difficulty: String = "normal" # "easy", "normal", "hard", "master"
var auto_level_skills: bool = true
var audio_enabled: bool = true
var bgm_enabled: bool = true
var camera_lock_default: bool = true
var target_priority: String = "lowest_pct" # "nearest", "lowest_hp", "lowest_pct"
var cast_mode: String = "release" # "release", "quick"
var auto_attack_enabled: bool = true
var show_fog_of_war: bool = true
var camera_shake_enabled: bool = true
var hero_portrait_lock_enabled: bool = true
var target_fps: int = 120
var vsync_enabled: bool = false
var graphics_quality: String = "medium" # "high", "medium", "low"
var high_graphics: bool = true

var custom_builds: Dictionary = {}
var arcana_pages: Dictionary = {}
var selected_skins: Dictionary = {}
var rank_stars: int = 0
var hero_stats: Dictionary = {}
var achievements: Dictionary = {}
var lifetime_towers: int = 0
var lifetime_mvps: int = 0
var lifetime_likes: int = 0
var won_heroes: Array[String] = []
var pending_match_config: Dictionary = {}

var last_match_result: Dictionary = {}
var match_history: Array[Dictionary] = []

var _ui_font: Font = null
var _ui_theme: Theme = null


func _ready() -> void:
	load_data()
	apply_performance_settings()
	_init_theme()


func apply_performance_settings() -> void:
	Engine.max_fps = target_fps
	var atlas_sz := 2048 if graphics_quality == "high" else (1024 if graphics_quality == "medium" else 512)
	if not high_graphics:
		atlas_sz = 512
	RenderingServer.directional_shadow_atlas_set_size(atlas_sz, false)
	if DisplayServer.get_name() != "headless" and not OS.has_feature("headless"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)


func cycle_graphics_quality() -> String:
	var idx := GFX_ORDER.find(graphics_quality)
	graphics_quality = GFX_ORDER[(idx + 1) % GFX_ORDER.size()]
	high_graphics = graphics_quality != "low"
	apply_performance_settings()
	save_data()
	return graphics_quality


func get_graphics_quality_label(q: String = "") -> String:
	var val := graphics_quality if q == "" else q
	match val:
		"high":
			return "高清 (2K影+抗锯齿)"
		"medium":
			return "均衡 (1K影+高帧)"
		_:
			return "极速 (关光影满帧)"


func cycle_target_fps() -> int:
	var idx := FPS_OPTIONS.find(target_fps)
	target_fps = FPS_OPTIONS[(idx + 1) % FPS_OPTIONS.size()]
	apply_performance_settings()
	save_data()
	return target_fps


func get_target_fps_label(fps_val: int = -1) -> String:
	var v := target_fps if fps_val < 0 else fps_val
	match v:
		30:
			return "30 FPS (省电)"
		60:
			return "60 FPS (标准)"
		90:
			return "90 FPS (高帧)"
		120:
			return "120 FPS (极高)"
		_:
			return "无上限 (全力)"


func is_training_mode() -> bool:
	return selected_mode == "training"


func get_hero_build(hero_id: String) -> Array[String]:
	var custom: Variant = custom_builds.get(hero_id, null)
	if custom is Array and (custom as Array).size() > 0:
		var out: Array[String] = []
		for raw_id in (custom as Array):
			var sid := String(raw_id)
			if not ItemData.get_item(sid).is_empty():
				out.append(sid)
		if out.size() > 0:
			return out
	var out_def: Array[String] = []
	for raw_id in HeroData.get_hero(hero_id).get("recommended_items", []):
		out_def.append(String(raw_id))
	return out_def


func set_hero_build(hero_id: String, items: Array[String]) -> void:
	custom_builds[hero_id] = items.duplicate()
	save_data()


func reset_hero_build(hero_id: String) -> void:
	custom_builds.erase(hero_id)
	save_data()


func get_hero_arcana(hero_id: String) -> Dictionary:
	var saved: Variant = arcana_pages.get(hero_id, null)
	if saved is Dictionary:
		var sd := saved as Dictionary
		if sd.has("red") and sd.has("blue") and sd.has("green"):
			return sd.duplicate()
	var preset_id := ArcanaData.default_preset_for_hero(hero_id)
	var preset := ArcanaData.get_preset(preset_id)
	return {"red": preset["red"], "blue": preset["blue"], "green": preset["green"]}


func set_hero_arcana(hero_id: String, red_id: String, blue_id: String, green_id: String) -> void:
	arcana_pages[hero_id] = {"red": red_id, "blue": blue_id, "green": green_id}
	save_data()


func get_hero_skin(hero_id: String) -> String:
	return String(selected_skins.get(hero_id, "default"))


func toggle_hero_skin(hero_id: String) -> String:
	var nxt := "epic" if get_hero_skin(hero_id) == "default" else "default"
	selected_skins[hero_id] = nxt
	save_data()
	return nxt


func apply_arcana_preset(hero_id: String, preset_id: String) -> Dictionary:
	var preset := ArcanaData.get_preset(preset_id)
	var page := {"red": preset["red"], "blue": preset["blue"], "green": preset["green"]}
	arcana_pages[hero_id] = page
	save_data()
	return page


func save_data() -> void:
	var payload: Dictionary = {
		"ai_difficulty": ai_difficulty,
		"selected_lane": selected_lane,
		"auto_level_skills": auto_level_skills,
		"audio_enabled": audio_enabled,
		"bgm_enabled": bgm_enabled,
		"camera_lock_default": camera_lock_default,
		"target_priority": target_priority,
		"cast_mode": cast_mode,
		"auto_attack_enabled": auto_attack_enabled,
		"show_fog_of_war": show_fog_of_war,
		"camera_shake_enabled": camera_shake_enabled,
		"hero_portrait_lock_enabled": hero_portrait_lock_enabled,
		"target_fps": target_fps,
		"vsync_enabled": vsync_enabled,
		"graphics_quality": graphics_quality,
		"high_graphics": high_graphics,
		"gfx_auto_v2": true,
		"custom_builds": custom_builds,
		"arcana_pages": arcana_pages,
		"selected_skins": selected_skins,
		"rank_stars": rank_stars,
		"hero_stats": hero_stats,
		"achievements": achievements,
		"lifetime_towers": lifetime_towers,
		"lifetime_mvps": lifetime_mvps,
		"lifetime_likes": lifetime_likes,
		"won_heroes": won_heroes,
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
	var saved_diff: String = String(d.get("ai_difficulty", "normal"))
	ai_difficulty = saved_diff if AI_DIFFICULTIES.has(saved_diff) else "normal"
	var saved_lane := String(d.get("selected_lane", "AUTO"))
	selected_lane = saved_lane if ["AUTO", "TOP", "JUNGLE", "MID", "BOT", "SUP"].has(saved_lane) else "AUTO"
	auto_level_skills = bool(d.get("auto_level_skills", true))
	audio_enabled = bool(d.get("audio_enabled", true))
	bgm_enabled = bool(d.get("bgm_enabled", true))
	camera_lock_default = bool(d.get("camera_lock_default", true))
	var tp := String(d.get("target_priority", "lowest_pct"))
	target_priority = tp if ["nearest", "lowest_hp", "lowest_pct"].has(tp) else "lowest_pct"
	var cm := String(d.get("cast_mode", "release"))
	cast_mode = cm if ["release", "quick"].has(cm) else "release"
	auto_attack_enabled = bool(d.get("auto_attack_enabled", true))
	show_fog_of_war = bool(d.get("show_fog_of_war", true))
	camera_shake_enabled = bool(d.get("camera_shake_enabled", true))
	hero_portrait_lock_enabled = bool(d.get("hero_portrait_lock_enabled", true))
	var saved_fps := int(d.get("target_fps", 120))
	target_fps = saved_fps if FPS_OPTIONS.has(saved_fps) else 120
	vsync_enabled = bool(d.get("vsync_enabled", false))
	high_graphics = bool(d.get("high_graphics", true))
	var saved_gfx := String(d.get("graphics_quality", "medium" if high_graphics else "low"))
	graphics_quality = saved_gfx if GFX_ORDER.has(saved_gfx) else ("medium" if high_graphics else "low")
	# 集显（Intel UHD/Iris、核显）上 OpenGL MSAA_2X 极易拉低帧率，从旧版默认 high 一次性迁移到均衡档 medium
	if not bool(d.get("gfx_auto_v2", false)) and graphics_quality == "high":
		var gpu := RenderingServer.get_video_adapter_name().to_lower()
		if gpu.contains("intel") or gpu.contains("uhd") or gpu.contains("iris") or gpu.contains("vega") or gpu.contains("radeon graphics"):
			graphics_quality = "medium"
	high_graphics = graphics_quality != "low"
	if d.get("custom_builds") is Dictionary:
		custom_builds = (d["custom_builds"] as Dictionary).duplicate(true)
	if d.get("arcana_pages") is Dictionary:
		arcana_pages = (d["arcana_pages"] as Dictionary).duplicate(true)
	if d.get("selected_skins") is Dictionary:
		selected_skins = (d["selected_skins"] as Dictionary).duplicate(true)
	rank_stars = maxi(0, int(d.get("rank_stars", 0)))
	if d.get("hero_stats") is Dictionary:
		hero_stats = (d["hero_stats"] as Dictionary).duplicate(true)
	if d.get("achievements") is Dictionary:
		achievements = (d["achievements"] as Dictionary).duplicate(true)
	lifetime_towers = maxi(0, int(d.get("lifetime_towers", 0)))
	lifetime_mvps = maxi(0, int(d.get("lifetime_mvps", 0)))
	lifetime_likes = maxi(0, int(d.get("lifetime_likes", 0)))
	won_heroes.clear()
	if d.get("won_heroes") is Array:
		for wh in (d["won_heroes"] as Array):
			won_heroes.append(String(wh))
	var raw_hist: Variant = d.get("match_history", [])
	if raw_hist is Array:
		match_history.clear()
		for item in (raw_hist as Array):
			if item is Dictionary:
				match_history.append(item as Dictionary)


func record_like() -> void:
	lifetime_likes += 1
	save_data()


func record_match(entry: Dictionary) -> void:
	var mode_id := String(entry.get("mode_id", ""))
	var is_train := mode_id == "training" or String(entry.get("mode", "")).begins_with("训练营")
	var is_5v5 := mode_id == "5v5" or String(entry.get("mode", "")).contains("5v5")
	if not is_train:
		var won := bool(entry.get("won", false))
		var hid := String(entry.get("hero_id", "liubei"))
		var is_player_mvp := bool(entry.get("player_is_mvp", false))
		var diff_id := String(entry.get("difficulty", ai_difficulty))
		var prev_rank := ArcanaData.get_rank_info(rank_stars)
		var star_delta := 0
		if won:
			star_delta = 1
			if is_player_mvp or diff_id == "hard" or diff_id == "master":
				star_delta += 1
		elif rank_stars >= 6 and not is_player_mvp:
			star_delta = -1
		rank_stars = maxi(0, rank_stars + star_delta)
		var new_rank := ArcanaData.get_rank_info(rank_stars)
		entry["star_delta"] = star_delta
		entry["rank_label"] = new_rank["label"]
		if new_rank["tier_idx"] > prev_rank["tier_idx"]:
			entry["rank_up"] = new_rank["name"]

		var hs: Dictionary = hero_stats.get(hid, {"games": 0, "wins": 0, "kills": 0, "deaths": 0, "assists": 0, "mvps": 0, "mastery": 0, "best_score": 0.0})
		hs["games"] = int(hs.get("games", 0)) + 1
		if won:
			hs["wins"] = int(hs.get("wins", 0)) + 1
			if not won_heroes.has(hid):
				won_heroes.append(hid)
		hs["kills"] = int(hs.get("kills", 0)) + int(entry.get("kills", 0))
		hs["deaths"] = int(hs.get("deaths", 0)) + int(entry.get("deaths", 0))
		hs["assists"] = int(hs.get("assists", 0)) + int(entry.get("assists", 0))
		if is_player_mvp:
			hs["mvps"] = int(hs.get("mvps", 0)) + 1
			lifetime_mvps += 1
		var p_score := float(entry.get("player_score", 0.0))
		hs["best_score"] = maxf(float(hs.get("best_score", 0.0)), p_score)
		var mastery_gain := (65 if won else 28) + (25 if is_player_mvp else 0) + int(entry.get("kills", 0)) * 3
		hs["mastery"] = int(hs.get("mastery", 0)) + mastery_gain
		hero_stats[hid] = hs
		lifetime_towers += int(entry.get("towers", 0))

		var unlocked: Array[String] = []
		var checks := {
			"first_win": won,
			"mvp_3": lifetime_mvps >= 3,
			"triple_kill": int(entry.get("max_multi_kill", 0)) >= 3,
			"penta_kill": int(entry.get("max_multi_kill", 0)) >= 5,
			"zero_death": won and is_5v5 and int(entry.get("deaths", 1)) == 0,
			"tower_20": lifetime_towers >= 20,
			"master_win": won and is_5v5 and diff_id == "master",
			"all_hero_win": won_heroes.size() >= 4,
		}
		for ach in ArcanaData.ACHIEVEMENTS:
			var aid: String = ach["id"]
			if not achievements.has(aid) and bool(checks.get(aid, false)):
				achievements[aid] = Time.get_date_string_from_system()
				unlocked.append(String(ach["name"]))
		entry["new_achievements"] = unlocked

		match_history.push_front(entry)
		while match_history.size() > 20:
			match_history.pop_back()
		save_data()
	last_match_result = entry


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
	btn_normal.set_corner_radius_all(8)
	btn_normal.content_margin_left = 10
	btn_normal.content_margin_right = 10
	btn_normal.content_margin_top = 6
	btn_normal.content_margin_bottom = 6

	var btn_hover := btn_normal.duplicate()
	btn_hover.bg_color = Color("293c35")

	var btn_pressed := btn_normal.duplicate()
	btn_pressed.bg_color = Color("423728")

	var btn_disabled := btn_normal.duplicate()
	btn_disabled.bg_color = Color(0.07, 0.08, 0.11, 0.65)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_color("font_color", "Button", Color(0.95, 0.93, 0.86, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 0.96, 0.78, 1.0))
	theme.set_color("font_disabled_color", "Button", Color(0.55, 0.55, 0.58, 0.8))

	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.055, 0.094, 0.083, 0.94)
	panel_sb.set_corner_radius_all(14)
	panel_sb.content_margin_left = 9
	panel_sb.content_margin_right = 9
	panel_sb.content_margin_top = 4
	panel_sb.content_margin_bottom = 4
	panel_sb.shadow_size = 3
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox("panel", "Panel", panel_sb)
	theme.set_stylebox("panel", "TooltipPanel", panel_sb)
	theme.set_color("font_color", "TooltipLabel", Color("f5ecd8"))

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


func get_ai_difficulty_config(diff_id: String = "") -> Dictionary:
	var id := diff_id if diff_id != "" else ai_difficulty
	return AI_DIFFICULTIES.get(id, AI_DIFFICULTIES["normal"])


func cycle_ai_difficulty() -> String:
	var idx := AI_DIFFICULTY_ORDER.find(ai_difficulty)
	var next_idx := (idx + 1) % AI_DIFFICULTY_ORDER.size()
	ai_difficulty = AI_DIFFICULTY_ORDER[next_idx]
	save_data()
	return ai_difficulty


func apply_theme(control: Control) -> void:
	if control:
		control.theme = get_ui_theme()
