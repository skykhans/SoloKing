extends Control

const LANDSCAPE := preload("res://assets/art/mountain-pass.res")
const GOLD := Color("d0ae75")
const IVORY := Color("f0e4cd")
const MUTED := Color("b1b9ac")
const INK := Color("101a19")
const EDGE := Color("655843")

var _selected_hero: String
var _hero_btns: Dictionary = {}
var _summoner_btns: Dictionary = {}
var _mode_btns: Dictionary = {}
var _diff_btns: Dictionary = {}
var _preview_pivot: Node3D
var _hero_art: TextureRect
var _preview_title: Label
var _preview_name: Label
var _preview_weapon: Label
var _preview_quote: Label
var _stats_lbl: Label
var _skills_box: VBoxContainer
var _history_panel: PanelContainer
var _history_rows: VBoxContainer
var _history_stats_lbl: Label
var _settings_panel: PanelContainer


func _ready() -> void:
	GameState.apply_theme(self)
	_build_layout()
	_build_modals()
	_select_hero(GameState.selected_hero_id)
	_select_option(_mode_btns, GameState.selected_mode)
	_select_option(_diff_btns, GameState.ai_difficulty)
	_select_option(_summoner_btns, GameState.selected_summoner_id)
	AudioSynth.sync_bgm_state()


func _process(dt: float) -> void:
	_preview_pivot.rotation.y += dt * 0.38


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			if _history_panel and _history_panel.visible:
				_history_panel.visible = false
				get_viewport().set_input_as_handled()
			elif _settings_panel and _settings_panel.visible:
				_settings_panel.visible = false
				get_viewport().set_input_as_handled()


func _build_layout() -> void:
	var background := TextureRect.new()
	background.texture = LANDSCAPE
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.modulate = Color(0.67, 0.72, 0.67)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	margin.add_child(layout)
	_build_header(layout)
	_add_rule(layout)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	layout.add_child(body)
	_build_roster(body)
	_build_stage(body)
	_build_loadout(body)


func _build_header(parent: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	parent.add_child(row)

	var brand := VBoxContainer.new()
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_constant_override("separation", 1)
	row.add_child(brand)
	_add_label(brand, "王者三国", 38, IVORY)
	_add_label(brand, "S O L O K I N G", 12, GOLD)

	var modes := _add_toolbar(row, "对战模式")
	for mode in [["5v5", "5v5 王者峡谷"], ["1v1", "1v1 墨家机关道"]]:
		var id: String = mode[0]
		var button := _add_choice(modes, mode[1])
		_mode_btns[id] = button
		button.pressed.connect(func():
			GameState.selected_mode = id
			_select_option(_mode_btns, id)
		)

	var difficulties := _add_toolbar(row, "AI 难度")
	for difficulty in [["normal", "标准演武"], ["hard", "宗师挑战"]]:
		var id: String = difficulty[0]
		var button := _add_choice(difficulties, difficulty[1])
		_diff_btns[id] = button
		button.pressed.connect(func():
			GameState.ai_difficulty = id
			_select_option(_diff_btns, id)
		)

	var utils := _add_toolbar(row, "系统")
	var hist_btn := Button.new()
	hist_btn.text = "战绩档案"
	hist_btn.custom_minimum_size.y = 33
	hist_btn.add_theme_font_size_override("font_size", 13)
	hist_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		_toggle_history()
	)
	utils.add_child(hist_btn)

	var set_btn := Button.new()
	set_btn.text = "演武设置"
	set_btn.custom_minimum_size.y = 33
	set_btn.add_theme_font_size_override("font_size", 13)
	set_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		_toggle_settings()
	)
	utils.add_child(set_btn)


func _add_toolbar(parent: Control, title: String) -> HBoxContainer:
	var group := VBoxContainer.new()
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	group.add_theme_constant_override("separation", 5)
	parent.add_child(group)
	_add_label(group, title, 12, GOLD)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	group.add_child(buttons)
	return buttons


func _build_roster(parent: Control) -> void:
	var roster := _add_panel(parent, 224, Color(0.045, 0.079, 0.073, 0.94))
	_add_label(roster, "选择英雄", 17, IVORY)
	_add_rule(roster)
	for id in HeroData.HERO_ORDER:
		var hero := HeroData.get_hero(id)
		var button := _add_choice(roster, "")
		button.custom_minimum_size.y = 54
		button.tooltip_text = hero["weapon"]
		_hero_btns[id] = button
		button.pressed.connect(_select_hero.bind(id))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 7.0
		var portrait := HeroPortraitBadge.new()
		portrait.custom_minimum_size = Vector2(40, 40)
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		portrait.show_border = false
		portrait.setup(id)
		row.add_child(portrait)
		var names := VBoxContainer.new()
		names.mouse_filter = Control.MOUSE_FILTER_IGNORE
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		names.add_theme_constant_override("separation", 1)
		row.add_child(names)
		_add_label(names, hero["name"], 17, IVORY)
		_add_label(names, hero["role"], 11, MUTED)

	var controls := _add_label(roster, "WASD/右键移动 · 空格普攻 · Q/E/R 技能", 11, MUTED)
	controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	controls.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


func _build_stage(parent: Control) -> void:
	var stage := Panel.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", _style(Color(0.05, 0.085, 0.076, 0.92), EDGE))
	stage.clip_contents = true
	parent.add_child(stage)

	_hero_art = TextureRect.new()
	_hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_hero_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_hero_art)
	_hero_art.anchor_left = 0.48
	_hero_art.anchor_right = 1.0
	_hero_art.anchor_bottom = 1.0
	_hero_art.offset_right = -1.0
	_hero_art.offset_top = 1.0
	_hero_art.offset_bottom = -1.0

	var blend := GradientTexture2D.new()
	blend.gradient = Gradient.new()
	blend.gradient.set_color(0, Color("17211e"))
	blend.gradient.set_color(1, Color(0.09, 0.13, 0.12, 0.0))
	var shade := TextureRect.new()
	shade.texture = blend
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(shade)
	shade.anchor_left = 0.48
	shade.anchor_right = 0.62
	shade.anchor_bottom = 1.0

	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 4)
	stage.add_child(details)
	details.anchor_right = 0.50
	details.anchor_bottom = 1.0
	details.offset_left = 25.0
	details.offset_top = 34.0
	details.offset_right = -13.0
	details.offset_bottom = -20.0
	_preview_title = _add_label(details, "", 15, GOLD)
	_preview_name = _add_label(details, "", 58, IVORY)
	_preview_weapon = _add_label(details, "", 13, GOLD)
	_add_rule(details)
	_preview_quote = _add_label(details, "", 14, MUTED)
	_preview_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_preview(details)


func _build_preview(parent: Control) -> void:
	var sv_wrap := SubViewportContainer.new()
	sv_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv_wrap.stretch = true
	parent.add_child(sv_wrap)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_2X
	sv_wrap.add_child(sv)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.61, 0.57)
	e.ambient_light_energy = 1.15
	env.environment = e
	sv.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 32, 0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.86, 0.69)
	sv.add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-25, -145, 0)
	rim.light_energy = 0.44
	rim.light_color = Color(0.42, 0.79, 0.65)
	sv.add_child(rim)

	var cam := Camera3D.new()
	cam.fov = 38.0
	sv.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 2.65, 6.9), Vector3(0.0, 1.34, 0.0), Vector3.UP)

	# 汉白玉八卦石台底座
	var pedestal := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.38
	cyl.bottom_radius = 1.62
	cyl.height = 0.28
	cyl.radial_segments = 8
	pedestal.mesh = cyl
	pedestal.material_override = HeroMeshFactory.make_mat(Color("40514a"), 0.85, 0.12)
	pedestal.position = Vector3(0, -0.14, 0)
	sv.add_child(pedestal)

	var ped_ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.32
	tor.outer_radius = 1.37
	ped_ring.mesh = tor
	ped_ring.material_override = HeroMeshFactory.make_mat(GOLD, 0.47, 0.54, 0.14)
	ped_ring.position = Vector3(0, 0.01, 0)
	sv.add_child(ped_ring)

	_preview_pivot = Node3D.new()
	sv.add_child(_preview_pivot)


func _build_loadout(parent: Control) -> void:
	var loadout := _add_panel(parent, 356, Color(0.04, 0.072, 0.065, 0.96))
	_add_label(loadout, "英雄技能", 18, IVORY)
	_stats_lbl = _add_label(loadout, "", 12, MUTED)
	_add_rule(loadout)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	loadout.add_child(scroll)
	_skills_box = VBoxContainer.new()
	_skills_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills_box.add_theme_constant_override("separation", 5)
	scroll.add_child(_skills_box)

	_add_rule(loadout)
	_add_label(loadout, "召唤师技能  F", 14, GOLD)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	loadout.add_child(grid)
	for id in SummonerSkillData.ORDER:
		var skill := SummonerSkillData.get_skill(id)
		var button := _add_choice(grid, skill["name"])
		button.tooltip_text = skill["desc"]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_summoner_btns[id] = button
		button.pressed.connect(func():
			GameState.selected_summoner_id = id
			_select_option(_summoner_btns, id)
		)

	var start := Button.new()
	start.text = "开始演武   ›"
	start.custom_minimum_size.y = 48
	start.add_theme_font_size_override("font_size", 19)
	start.add_theme_color_override("font_color", INK)
	start.add_theme_color_override("font_hover_color", INK)
	start.add_theme_color_override("font_pressed_color", INK)
	start.add_theme_stylebox_override("normal", _style(GOLD, Color("e6ca8d")))
	start.add_theme_stylebox_override("hover", _style(Color("e6c58d"), Color("ffdfa1")))
	start.add_theme_stylebox_override("pressed", _style(Color("b9945b"), GOLD))
	start.pressed.connect(_on_start_battle)
	loadout.add_child(start)


func _select_hero(id: String) -> void:
	_select_option(_hero_btns, id)
	if id == _selected_hero:
		return
	_selected_hero = id
	GameState.selected_hero_id = id
	var hero := HeroData.get_hero(id)
	_hero_art.texture = HeroPortraitBadge.artwork(id)
	_preview_title.text = hero["title"]
	_preview_name.text = hero["name"]
	_preview_weapon.text = hero["weapon"]
	_preview_quote.text = "「%s」" % hero["quote"]
	_stats_lbl.text = "%s   ·   %s\n生命 %d    攻击 %d    难度 %d/10" % [hero["role"], hero["lane_hint"],
		int(hero["stats"]["max_hp"]), int(hero["stats"]["ad"]), int(hero["ratings"]["difficulty"])]

	for child in _preview_pivot.get_children():
		_preview_pivot.remove_child(child)
		child.queue_free()
	_preview_pivot.rotation.y = PI - 0.35
	var model := HeroMeshFactory.build_hero_visual(id, GameState.TEAM_BLUE, false)
	model.get_node("TeamRing").hide()
	model.get_node("FacingMark").hide()
	_preview_pivot.add_child(model)

	for child in _skills_box.get_children():
		_skills_box.remove_child(child)
		child.queue_free()
	_add_skill_card("被动  ·  %s" % hero["passive"]["name"], hero["passive"]["desc"], GOLD)
	for skill in hero["skills"]:
		_add_skill_card("%s  ·  %s    %.0f 秒" % [skill["key"], skill["name"], skill["cd"][0]], skill["desc"], Color("9fd0bc"))


func _add_skill_card(title: String, description: String, accent: Color) -> void:
	var card := _add_panel(_skills_box, 0, Color("182824"), 8)
	_add_label(card, title, 14, accent)
	var body := _add_label(card, description, 12, IVORY)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _add_panel(parent: Control, width: int, fill: Color, padding: int = 14) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	var style := _style(fill, EDGE)
	style.set_content_margin_all(padding)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	panel.add_child(content)
	return content


func _add_choice(parent: Control, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 33
	button.add_theme_font_size_override("font_size", 13)
	button.toggle_mode = true
	button.add_theme_stylebox_override("pressed", _style(Color("473a28"), GOLD))
	button.pressed.connect(func(): AudioSynth.play("ui_click"))
	parent.add_child(button)
	return button


func _select_option(buttons: Dictionary, selected: String) -> void:
	for id in buttons:
		buttons[id].set_pressed_no_signal(id == selected)


func _add_label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _add_rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = EDGE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)


func _style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	return style

func _on_start_battle() -> void:
	AudioSynth.play("gong", -5.0)
	get_tree().change_scene_to_file("res://scenes/BattleArena.tscn")


func _build_modals() -> void:
	_history_panel = PanelContainer.new()
	_history_panel.set_anchors_preset(Control.PRESET_CENTER)
	_history_panel.offset_left = -320
	_history_panel.offset_right = 320
	_history_panel.offset_top = -220
	_history_panel.offset_bottom = 220
	_history_panel.visible = false
	_history_panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0.08, 0.08, 0.97), GOLD))
	add_child(_history_panel)

	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 10)
	_history_panel.add_child(hvb)
	var htop := HBoxContainer.new()
	hvb.add_child(htop)
	var htitle := _add_label(htop, "历史战绩档案（最近20场）", 18, GOLD)
	htitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hclear := Button.new()
	hclear.text = "清空"
	hclear.pressed.connect(func():
		GameState.clear_match_history()
		_refresh_history()
	)
	htop.add_child(hclear)
	var hclose := Button.new()
	hclose.text = "关闭"
	hclose.pressed.connect(func(): _history_panel.visible = false)
	htop.add_child(hclose)

	_history_stats_lbl = _add_label(hvb, "", 13, MUTED)
	var hscroll := ScrollContainer.new()
	hscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hvb.add_child(hscroll)
	_history_rows = VBoxContainer.new()
	_history_rows.add_theme_constant_override("separation", 6)
	hscroll.add_child(_history_rows)

	_settings_panel = PanelContainer.new()
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.offset_left = -210
	_settings_panel.offset_right = 210
	_settings_panel.offset_top = -170
	_settings_panel.offset_bottom = 170
	_settings_panel.visible = false
	_settings_panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0.08, 0.08, 0.97), GOLD))
	add_child(_settings_panel)

	var svb := VBoxContainer.new()
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	svb.add_theme_constant_override("separation", 10)
	_settings_panel.add_child(svb)
	_add_label(svb, "演武偏好设置", 18, GOLD)
	_add_rule(svb)

	var b_audio := Button.new()
	b_audio.text = "战斗音效: %s" % ("开启" if GameState.audio_enabled else "静音")
	b_audio.pressed.connect(func():
		GameState.audio_enabled = not GameState.audio_enabled
		b_audio.text = "战斗音效: %s" % ("开启" if GameState.audio_enabled else "静音")
		GameState.save_data()
		AudioSynth.sync_bgm_state()
	)
	svb.add_child(b_audio)

	var b_bgm := Button.new()
	b_bgm.text = "背景战歌 (BGM): %s" % ("开启" if GameState.bgm_enabled else "关闭")
	b_bgm.pressed.connect(func():
		GameState.bgm_enabled = not GameState.bgm_enabled
		b_bgm.text = "背景战歌 (BGM): %s" % ("开启" if GameState.bgm_enabled else "关闭")
		GameState.save_data()
		AudioSynth.sync_bgm_state()
	)
	svb.add_child(b_bgm)

	var b_auto := Button.new()
	b_auto.text = "升级自动学技能: %s" % ("开启" if GameState.auto_level_skills else "关闭")
	b_auto.pressed.connect(func():
		GameState.auto_level_skills = not GameState.auto_level_skills
		b_auto.text = "升级自动学技能: %s" % ("开启" if GameState.auto_level_skills else "关闭")
		GameState.save_data()
	)
	svb.add_child(b_auto)

	var b_cam := Button.new()
	b_cam.text = "开局默认锁定视角: %s" % ("开启" if GameState.camera_lock_default else "自由")
	b_cam.pressed.connect(func():
		GameState.camera_lock_default = not GameState.camera_lock_default
		b_cam.text = "开局默认锁定视角: %s" % ("开启" if GameState.camera_lock_default else "自由")
		GameState.save_data()
	)
	svb.add_child(b_cam)

	var sclose := Button.new()
	sclose.text = "保存并关闭"
	sclose.pressed.connect(func(): _settings_panel.visible = false)
	svb.add_child(sclose)


func _toggle_history() -> void:
	_settings_panel.visible = false
	_history_panel.visible = not _history_panel.visible
	if _history_panel.visible:
		_refresh_history()


func _toggle_settings() -> void:
	_history_panel.visible = false
	_settings_panel.visible = not _settings_panel.visible


func _refresh_history() -> void:
	for c in _history_rows.get_children():
		_history_rows.remove_child(c)
		c.queue_free()
	var total := GameState.match_history.size()
	var wins := 0
	for rec in GameState.match_history:
		if bool(rec.get("won", false)):
			wins += 1
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		var hid: String = String(rec.get("hero_id", "liubei"))
		var badge := HeroPortraitBadge.new()
		badge.custom_minimum_size = Vector2(28, 28)
		badge.setup(hid, GameState.TEAM_BLUE)
		hb.add_child(badge)
		var res_str := "凯旋" if bool(rec.get("won", false)) else "惜败"
		var txt := "[%s] %s · %s  |  K/D/A: %d/%d/%d  |  %d金  |  %s  |  MVP:%s" % [
			res_str, String(rec.get("hero_name", "英雄")), String(rec.get("mode", "")),
			int(rec.get("kills", 0)), int(rec.get("deaths", 0)), int(rec.get("assists", 0)),
			int(rec.get("gold", 0)), String(rec.get("duration", "00:00")), String(rec.get("mvp", ""))
		]
		var col := Color(0.45, 0.95, 0.56) if bool(rec.get("won", false)) else Color(0.95, 0.48, 0.44)
		_add_label(hb, txt, 12, col)
		_history_rows.add_child(hb)
	if total == 0:
		_history_stats_lbl.text = "暂无本地对局记录，完成一局对战后将自动记录在此。"
	else:
		_history_stats_lbl.text = "总场次: %d 场  |  胜场: %d 场  |  胜率: %.1f%%" % [total, wins, float(wins) * 100.0 / float(total)]
