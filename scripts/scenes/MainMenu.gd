extends Control

const LANDSCAPE := preload("res://assets/art/mountain-pass.res")
const BattleIcons := preload("res://scripts/ui/BattleIcons.gd")
const BattleRoster := preload("res://scripts/ui/BattleRoster.gd")
const LobbyModals := preload("res://scripts/ui/LobbyModals.gd")
const MatchPrepOverlay := preload("res://scripts/ui/MatchPrepOverlay.gd")
const ArcanaData := preload("res://scripts/data/ArcanaData.gd")
const HeroModelLoader := preload("res://scripts/entities/HeroModelLoader.gd")
const GuanyuVisual := preload("res://scripts/art/GuanyuVisual.gd")
const GOLD := Color("d0ae75")
const IVORY := Color("f0e4cd")
const MUTED := Color("b1b9ac")
const INK := Color("101a19")
const HISTORY_COLUMNS := [72, 108, 90, 78]
const HISTORY_ROW_INSET := 12
const HISTORY_SCROLL_WIDTH := 6

var _selected_hero: String
var _hero_btns: Dictionary = {}
var _summoner_btns: Dictionary = {}
var _mode_btns: Dictionary = {}
var _diff_btns: Dictionary = {}
var _lane_btns: Dictionary = {}
var _lane_section: Control
var _preview_pivot: Node3D
var _preview_camera: Camera3D
var _preview_sv: SubViewport = null
var _preview_warmup_rack: Node3D = null
var _preview_warmup_frames: int = 0
var _hero_art: TextureRect
var _preview_title: Label
var _preview_name: Label
var _preview_role: Label
var _stats_lbl: Label
var _mastery_lbl: Label
var _difficulty_lbl: Label
var _difficulty_bar: ProgressBar
var _skill_art: Array[TextureRect] = []
var _build_icons: Array[TextureRect] = []
var _arcana_lbl: Label
var _skin_btn: Button
var _passive_lbl: Label
var _history_panel: PanelContainer
var _history_content: VBoxContainer
var _history_rows: VBoxContainer
var _history_empty: VBoxContainer
var _history_clear: Button
var _history_stats_lbl: Label
var _history_rate_lbl: Label
var _history_rate_bar: ProgressBar
var _settings_panel: PanelContainer
var _lobby_modals: LobbyModals
var _match_prep: MatchPrepOverlay


func _ready() -> void:
	GameState.apply_theme(self)
	_build_layout()
	_build_modals()
	_select_hero(GameState.selected_hero_id)
	_select_option(_mode_btns, GameState.selected_mode)
	_select_option(_diff_btns, GameState.ai_difficulty)
	_select_option(_summoner_btns, GameState.selected_summoner_id)
	_select_option(_lane_btns, GameState.selected_lane)
	if _lane_section:
		_lane_section.visible = GameState.selected_mode == "5v5"
	_warmup_preview_shaders()
	AudioSynth.sync_bgm_state()


func _process(dt: float) -> void:
	if _preview_warmup_rack != null:
		_preview_warmup_frames -= 1
		if _preview_warmup_frames <= 0:
			_cleanup_preview_warmup()
	_preview_pivot.rotation.y += dt * 0.38


func _exit_tree() -> void:
	_cleanup_preview_warmup()


func _cleanup_preview_warmup() -> void:
	if _preview_warmup_rack != null and is_instance_valid(_preview_warmup_rack):
		if _preview_warmup_rack.get_parent() != null:
			_preview_warmup_rack.get_parent().remove_child(_preview_warmup_rack)
		_preview_warmup_rack.queue_free()
	_preview_warmup_rack = null


func _warmup_preview_shaders() -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless" or _preview_sv == null:
		return
	_cleanup_preview_warmup()
	var rack := Node3D.new()
	rack.position = Vector3(0.0, 0.25, 0.0)
	rack.scale = Vector3.ONE * 0.025
	var g := HeroMeshFactory.build_hero_visual("guanyu", GameState.TEAM_BLUE, false)
	ArcanaData.apply_skin_tint(g, "guanyu", "epic")
	rack.add_child(g)
	var z := HeroMeshFactory.build_hero_visual("zhugeliang", GameState.TEAM_BLUE, false)
	rack.add_child(z)
	_preview_sv.add_child(rack)
	_preview_warmup_rack = rack
	_preview_warmup_frames = 3


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			if _match_prep and _match_prep.visible and not bool(_match_prep.get("_loading_active")):
				_match_prep.visible = false
				get_viewport().set_input_as_handled()
			elif _lobby_modals and _lobby_modals.visible:
				_lobby_modals.visible = false
				get_viewport().set_input_as_handled()
			elif _history_panel and _history_panel.visible:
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
	_add_label(brand, "王者三国", 36, IVORY)
	_add_label(brand, "SoloKing", 12, GOLD)

	var modes := _add_toolbar(row, "对战模式")
	for mode in [["5v5", "5v5 峡谷"], ["1v1", "1v1 单挑"], ["training", "训练营"]]:
		var id: String = mode[0]
		var button := _add_choice(modes, mode[1])
		_mode_btns[id] = button
		button.pressed.connect(func():
			GameState.selected_mode = id
			_select_option(_mode_btns, id)
			if _lane_section:
				_lane_section.visible = (id == "5v5")
		)

	var difficulties := _add_toolbar(row, "电脑难度")
	for id in GameState.AI_DIFFICULTY_ORDER:
		var cfg := GameState.get_ai_difficulty_config(id)
		var button := _add_choice(difficulties, String(cfg["short"]))
		button.tooltip_text = "%s\n%s" % [cfg["name"], cfg["desc"]]
		_diff_btns[id] = button
		button.pressed.connect(func():
			GameState.ai_difficulty = id
			GameState.save_data()
			_select_option(_diff_btns, id)
		)

	var utils := HBoxContainer.new()
	utils.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	utils.add_theme_constant_override("separation", 6)
	row.add_child(utils)

	var prep_btn := Button.new()
	prep_btn.custom_minimum_size = Vector2(44, 39)
	prep_btn.tooltip_text = "备战方案（铭文搭配 / 自定义出装）"
	_paint_button_icon(prep_btn, "arcana", 26)
	prep_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		if _lobby_modals:
			_lobby_modals.open_prep(_selected_hero)
	)
	utils.add_child(prep_btn)

	var codex_btn := Button.new()
	codex_btn.custom_minimum_size = Vector2(44, 39)
	codex_btn.tooltip_text = "万象图鉴（英雄数值 / 装备图鉴 / 峡谷机制）"
	_paint_button_icon(codex_btn, "codex", 26)
	codex_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		if _lobby_modals:
			_lobby_modals.open_codex(_selected_hero)
	)
	utils.add_child(codex_btn)

	var career_btn := Button.new()
	career_btn.custom_minimum_size = Vector2(44, 39)
	career_btn.tooltip_text = "荣耀生涯（段位进度 / 英雄熟练度 / 成就）"
	_paint_button_icon(career_btn, "career", 26)
	career_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		if _lobby_modals:
			_lobby_modals.open_career()
	)
	utils.add_child(career_btn)

	var hist_btn := Button.new()
	hist_btn.custom_minimum_size = Vector2(44, 39)
	hist_btn.tooltip_text = "战绩档案（点击记录可查看10人详情）"
	_paint_button_icon(hist_btn, "scoreboard", 26)
	hist_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		_toggle_history()
	)
	utils.add_child(hist_btn)

	var set_btn := Button.new()
	set_btn.custom_minimum_size = Vector2(44, 39)
	set_btn.tooltip_text = "演武设置（锁敌 / 施法 / 迷雾 / 音效）"
	_paint_button_icon(set_btn, "menu", 26)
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
	var roster := VBoxContainer.new()
	roster.alignment = BoxContainer.ALIGNMENT_CENTER
	roster.add_theme_constant_override("separation", 8)
	parent.add_child(roster)
	for id in HeroData.HERO_ORDER:
		var hero := HeroData.get_hero(id)
		var button := _add_choice(roster, "")
		button.custom_minimum_size = Vector2(62, 62)
		button.tooltip_text = "%s · %s\n%s" % [hero["name"], hero["role"], hero["weapon"]]
		button.add_theme_stylebox_override("normal", _style(Color("18221f"), 15))
		button.add_theme_stylebox_override("hover", _style(Color("48594e"), 15))
		button.add_theme_stylebox_override("pressed", _style(GOLD, 15))
		_hero_btns[id] = button
		button.pressed.connect(_select_hero.bind(id))

		var portrait := BattleRoster.portrait(54)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var badge := portrait.get_child(0) as HeroPortraitBadge
		badge.setup(id)
		button.add_child(portrait)
		portrait.set_anchors_preset(Control.PRESET_CENTER)
		portrait.offset_left = -27
		portrait.offset_right = 27
		portrait.offset_top = -27
		portrait.offset_bottom = 27


func _build_stage(parent: Control) -> void:
	var stage := Panel.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.add_theme_stylebox_override("panel", _style(Color("17241f"), 23))
	stage.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	parent.add_child(stage)

	_hero_art = TextureRect.new()
	_hero_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_hero_art.mouse_filter = Control.MOUSE_FILTER_PASS
	stage.add_child(_hero_art)
	_hero_art.anchor_left = 0.40
	_hero_art.anchor_right = 1.0
	_hero_art.anchor_bottom = 1.0
	_hero_art.offset_bottom = 90

	var blend := GradientTexture2D.new()
	blend.gradient = Gradient.new()
	blend.gradient.set_color(0, Color("17241f"))
	blend.gradient.set_color(1, Color("17241f00"))
	var shade := TextureRect.new()
	shade.texture = blend
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(shade)
	shade.anchor_left = 0.40
	shade.anchor_right = 0.63
	shade.anchor_bottom = 1.0

	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 4)
	stage.add_child(details)
	details.anchor_right = 0.45
	details.anchor_bottom = 1.0
	details.offset_left = 28.0
	details.offset_top = 42.0
	details.offset_right = -32.0
	details.offset_bottom = -24.0
	_preview_title = _add_label(details, "", 15, GOLD)
	_preview_name = _add_label(details, "", 62, IVORY)
	_preview_role = _add_label(details, "", 14, MUTED)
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
	sv.msaa_3d = Viewport.MSAA_2X if (GameState.high_graphics and GameState.graphics_quality == "high") else Viewport.MSAA_DISABLED
	sv_wrap.add_child(sv)
	_preview_sv = sv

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

	_preview_camera = Camera3D.new()
	sv.add_child(_preview_camera)
	_preview_camera.look_at_from_position(Vector3(0.0, 2.65, 6.9), Vector3(0.0, 1.34, 0.0), Vector3.UP)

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
	var loadout := _add_panel(parent, 326, Color("121e1b"), 14)
	loadout.add_theme_constant_override("separation", 7)
	var cap_row := HBoxContainer.new()
	loadout.add_child(cap_row)
	var cap_ttl := _add_label(cap_row, "英雄能力", 18, IVORY)
	cap_ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skin_btn = Button.new()
	_skin_btn.custom_minimum_size = Vector2(118, 24)
	_skin_btn.add_theme_font_size_override("font_size", 11)
	_skin_btn.tooltip_text = "切换英雄皮肤外观与主题配色（同步应用于对局模型）"
	_skin_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		GameState.toggle_hero_skin(_selected_hero)
		_rebuild_preview_model()
		_refresh_prep_preview()
	)
	cap_row.add_child(_skin_btn)
	_mastery_lbl = _add_label(loadout, "", 11, GOLD)
	_stats_lbl = _add_label(loadout, "", 13, MUTED)
	var difficulty := VBoxContainer.new()
	difficulty.add_theme_constant_override("separation", 4)
	loadout.add_child(difficulty)
	_difficulty_lbl = _add_label(difficulty, "", 11, GOLD)
	_difficulty_bar = ProgressBar.new()
	_difficulty_bar.max_value = 10
	_difficulty_bar.show_percentage = false
	_difficulty_bar.custom_minimum_size.y = 5
	_difficulty_bar.add_theme_stylebox_override("background", _style(Color("26372f"), 3))
	_difficulty_bar.add_theme_stylebox_override("fill", _style(GOLD, 3))
	difficulty.add_child(_difficulty_bar)

	var skills := HBoxContainer.new()
	skills.add_theme_constant_override("separation", 8)
	loadout.add_child(skills)
	for key in ["Q", "E", "R"]:
		var slot := _add_panel(skills, 0, Color("1c2d25"), 5)
		var card := slot.get_parent() as PanelContainer
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.custom_minimum_size.y = 40
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		_skill_art.append(icon)
		_add_label(slot, key, 11, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_passive_lbl = _add_label(loadout, "", 12, MUTED)
	_passive_lbl.mouse_filter = Control.MOUSE_FILTER_PASS

	var gear_hdr := HBoxContainer.new()
	loadout.add_child(gear_hdr)
	var gear_ttl := _add_label(gear_hdr, "预设出装 & 铭文", 12, IVORY)
	gear_ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var edit_prep := Button.new()
	edit_prep.text = "调整"
	edit_prep.custom_minimum_size = Vector2(46, 22)
	edit_prep.add_theme_font_size_override("font_size", 11)
	edit_prep.pressed.connect(func():
		AudioSynth.play("ui_click")
		if _lobby_modals:
			_lobby_modals.open_prep(_selected_hero)
	)
	gear_hdr.add_child(edit_prep)

	var gear_strip := HBoxContainer.new()
	gear_strip.add_theme_constant_override("separation", 5)
	loadout.add_child(gear_strip)
	for i in 6:
		var gi := TextureRect.new()
		gi.custom_minimum_size = Vector2(36, 36)
		gi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gi.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gi.mouse_filter = Control.MOUSE_FILTER_PASS
		gear_strip.add_child(gi)
		_build_icons.append(gi)
	_arcana_lbl = _add_label(loadout, "", 11, Color("8ad6b4"))

	_lane_section = VBoxContainer.new()
	_lane_section.add_theme_constant_override("separation", 4)
	loadout.add_child(_lane_section)
	_add_label(_lane_section, "分路位置 (5v5)", 12, IVORY)
	var lane_grid := GridContainer.new()
	lane_grid.columns = 6
	lane_grid.add_theme_constant_override("h_separation", 4)
	_lane_section.add_child(lane_grid)
	for linfo in [["AUTO", "自动"], ["TOP", "对抗"], ["JUNGLE", "打野"], ["MID", "中路"], ["BOT", "发育"], ["SUP", "游走"]]:
		var lid: String = linfo[0]
		var lb := _add_choice(lane_grid, linfo[1])
		lb.custom_minimum_size.y = 26
		lb.add_theme_font_size_override("font_size", 11)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lane_btns[lid] = lb
		lb.pressed.connect(func():
			GameState.selected_lane = lid
			GameState.save_data()
			_select_option(_lane_btns, lid)
		)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	loadout.add_child(spacer)

	_add_label(loadout, "召唤师技能  F", 13, IVORY)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	loadout.add_child(grid)
	for id in SummonerSkillData.ORDER:
		var skill := SummonerSkillData.get_skill(id)
		var button := _add_choice(grid, "")
		button.custom_minimum_size.y = 38
		button.tooltip_text = "%s\n%s" % [skill["name"], skill["desc"]]
		_paint_button_icon(button, id, 30)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_summoner_btns[id] = button
		button.pressed.connect(func():
			GameState.selected_summoner_id = id
			_select_option(_summoner_btns, id)
		)

	var start := Button.new()
	start.text = "开始演武"
	start.tooltip_text = "WASD / 右键移动 · 空格普攻 · Q / E / R 技能 · T 战术地图"
	start.custom_minimum_size.y = 46
	start.add_theme_font_size_override("font_size", 18)
	start.add_theme_color_override("font_color", INK)
	start.add_theme_color_override("font_hover_color", INK)
	start.add_theme_color_override("font_pressed_color", INK)
	start.add_theme_stylebox_override("normal", _style(GOLD, 14))
	start.add_theme_stylebox_override("hover", _style(Color("e6c58d"), 14))
	start.add_theme_stylebox_override("pressed", _style(Color("b9945b"), 14))
	start.pressed.connect(_on_start_battle)
	loadout.add_child(start)


func _select_hero(id: String) -> void:
	_select_option(_hero_btns, id)
	if id == _selected_hero:
		_refresh_prep_preview()
		return
	_selected_hero = id
	GameState.selected_hero_id = id
	var hero := HeroData.get_hero(id)
	_hero_art.texture = HeroPortraitBadge.artwork(id)
	_hero_art.tooltip_text = "%s · %s\n「%s」" % [hero["name"], hero["weapon"], hero["quote"]]
	_preview_title.text = hero["title"]
	_preview_name.text = hero["name"]
	_preview_role.text = "%s   ·   %s" % [hero["role"], hero["lane_hint"]]
	_stats_lbl.text = "生命 %d    攻击 %d" % [hero["stats"]["max_hp"], hero["stats"]["ad"]]
	var difficulty: int = hero["ratings"]["difficulty"]
	_difficulty_lbl.text = "上手难度  %d / 10" % difficulty
	_difficulty_bar.value = difficulty

	_preview_pivot.rotation.y = PI - 0.35
	_rebuild_preview_model()

	var passive: Dictionary = hero["passive"]
	_passive_lbl.text = "被动  ·  %s" % passive["name"]
	_passive_lbl.tooltip_text = passive["desc"]
	for index in _skill_art.size():
		var skill: Dictionary = hero["skills"][index]
		var icon := _skill_art[index]
		icon.texture = BattleIcons.icon("%s_%s" % [id, String(skill["key"]).to_lower()])
		icon.get_parent().get_parent().tooltip_text = "%s [%s]  ·  %.0f 秒\n%s" % [
			skill["name"], skill["key"], skill["cd"][0], skill["desc"],
		]
	_refresh_prep_preview()


func _rebuild_preview_model() -> void:
	if _preview_pivot == null or _selected_hero == "":
		return
	for child in _preview_pivot.get_children():
		_preview_pivot.remove_child(child)
		child.queue_free()
	var skin_id := GameState.get_hero_skin(_selected_hero)
	var model := HeroModelLoader.build_hero_visual(_selected_hero, GameState.TEAM_BLUE, false, skin_id)
	model.get_node("TeamRing").hide()
	model.get_node("FacingMark").hide()
	ArcanaData.apply_skin_tint(model, _selected_hero, skin_id)
	var mounted := model.get_node_or_null("Body/GuanyuVisual") as GuanyuVisual
	_preview_camera.fov = 54.0 if mounted != null else 38.0
	if mounted != null:
		mounted.pose_for_preview()
	_preview_pivot.add_child(model)


func _refresh_prep_preview() -> void:
	if _skin_btn:
		var skin_id := GameState.get_hero_skin(_selected_hero)
		var s_name := ArcanaData.get_skin_name(_selected_hero, skin_id)
		_skin_btn.text = ("★ " if skin_id == "epic" else "") + s_name
		_skin_btn.add_theme_color_override("font_color", Color("ffd970") if skin_id == "epic" else IVORY)
		_preview_title.text = s_name
	var hs: Dictionary = GameState.hero_stats.get(_selected_hero, {})
	var mi := ArcanaData.get_hero_mastery_info(int(hs.get("mastery", 0)))
	var rank := ArcanaData.get_rank_info(GameState.rank_stars)
	if _mastery_lbl:
		_mastery_lbl.text = "%s  |  段位：%s" % [mi["title"], rank["label"]]
	var build := GameState.get_hero_build(_selected_hero)
	for i in _build_icons.size():
		if i < build.size():
			var item := ItemData.get_item(build[i])
			_build_icons[i].texture = BattleIcons.icon(build[i])
			_build_icons[i].tooltip_text = "%s (%d金)\n%s" % [item.get("name", ""), item.get("cost", 0), item.get("desc", "")]
			_build_icons[i].visible = true
		else:
			_build_icons[i].visible = false
	if _arcana_lbl:
		var apage := GameState.get_hero_arcana(_selected_hero)
		_arcana_lbl.text = "铭文：" + ArcanaData.format_arcana_summary(apage)


func _add_panel(parent: Control, width: int, fill: Color, padding: int = 14) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	var style := _style(fill, 21 if width > 0 else 13)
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
	button.add_theme_stylebox_override("pressed", _style(Color("59482e"), 10))
	button.pressed.connect(func(): AudioSynth.play("ui_click"))
	parent.add_child(button)
	return button


func _paint_button_icon(button: Button, id: String, width: int) -> void:
	button.icon = BattleIcons.icon(id)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", width)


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


func _style(fill: Color, corner_radius: int = 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(corner_radius)
	return style


func _on_start_battle() -> void:
	AudioSynth.play("ui_click", -6.0)
	if _match_prep:
		_match_prep.open_prep()
	else:
		AudioSynth.play("gong", -5.0)
		get_tree().change_scene_to_file("res://scenes/BattleArena.tscn")


func _build_modals() -> void:
	_history_panel = _create_modal(Vector2(700, 498))
	var history := VBoxContainer.new()
	history.add_theme_constant_override("separation", 14)
	_history_panel.add_child(history)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	history.add_child(header)
	_add_label(header, "战绩档案", 26, IVORY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_clear = Button.new()
	_history_clear.text = "清空"
	_history_clear.flat = true
	_history_clear.add_theme_color_override("font_color", MUTED)
	_history_clear.pressed.connect(func():
		GameState.clear_match_history()
		_refresh_history()
	)
	header.add_child(_history_clear)
	var history_close := Button.new()
	history_close.text = "关闭"
	history_close.pressed.connect(_history_panel.hide)
	header.add_child(history_close)

	_history_empty = VBoxContainer.new()
	_history_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history_empty.alignment = BoxContainer.ALIGNMENT_CENTER
	_history_empty.add_theme_constant_override("separation", 10)
	history.add_child(_history_empty)
	var empty_icon := TextureRect.new()
	empty_icon.texture = BattleIcons.icon("scoreboard")
	empty_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	empty_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	empty_icon.custom_minimum_size.y = 48
	empty_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_history_empty.add_child(empty_icon)
	var empty_hint := _add_label(_history_empty, "暂无战绩，完成一局对战后将在这里显示。", 15, MUTED)
	empty_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_history_content = VBoxContainer.new()
	_history_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history_content.add_theme_constant_override("separation", 5)
	history.add_child(_history_content)
	var summary := _add_panel(_history_content, 0, Color("24362e"), 14)
	var summary_line := HBoxContainer.new()
	summary.add_child(summary_line)
	_history_stats_lbl = _add_label(summary_line, "", 15, IVORY)
	_history_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_rate_lbl = _add_label(summary_line, "", 15, GOLD)
	_history_rate_bar = ProgressBar.new()
	_history_rate_bar.show_percentage = false
	_history_rate_bar.custom_minimum_size.y = 8
	_history_rate_bar.add_theme_stylebox_override("background", _style(Color("121e1a"), 4))
	_history_rate_bar.add_theme_stylebox_override("fill", _style(GOLD, 4))
	summary.add_child(_history_rate_bar)

	var captions_inset := MarginContainer.new()
	captions_inset.add_theme_constant_override("margin_left", HISTORY_ROW_INSET)
	captions_inset.add_theme_constant_override("margin_right", HISTORY_ROW_INSET + HISTORY_SCROLL_WIDTH)
	captions_inset.add_theme_constant_override("margin_top", 6)
	_history_content.add_child(captions_inset)
	var captions := HBoxContainer.new()
	captions_inset.add_child(captions)
	_add_label(captions, "英雄 / 模式", 12, MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_history_columns(captions, ["结果", "击杀/死/助", "经济", "用时"], 12,
		[MUTED, MUTED, MUTED, MUTED])

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_history_content.add_child(scroll)
	var scrollbar := scroll.get_v_scroll_bar()
	var track := _style(Color("17241f"), 3)
	track.set_content_margin_all(0)
	track.content_margin_left = HISTORY_SCROLL_WIDTH * 0.5
	track.content_margin_right = HISTORY_SCROLL_WIDTH * 0.5
	scrollbar.add_theme_stylebox_override("scroll", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var thumb := _style(Color("8b7551") if state == "grabber" else GOLD, 3)
		thumb.set_content_margin_all(0)
		scrollbar.add_theme_stylebox_override(state, thumb)
	_history_rows = VBoxContainer.new()
	_history_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_rows.add_theme_constant_override("separation", 4)
	scroll.add_child(_history_rows)

	_settings_panel = _create_modal(Vector2(560, 440))
	var settings := VBoxContainer.new()
	settings.add_theme_constant_override("separation", 12)
	_settings_panel.add_child(settings)
	var settings_header := HBoxContainer.new()
	settings.add_child(settings_header)
	_add_label(settings_header, "演武与战斗设置", 24, IVORY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var settings_close := Button.new()
	settings_close.text = "关闭"
	settings_close.pressed.connect(_settings_panel.hide)
	settings_header.add_child(settings_close)

	var scroll_set := ScrollContainer.new()
	scroll_set.size_flags_vertical = Control.SIZE_EXPAND_FILL
	settings.add_child(scroll_set)
	var options := _add_panel(scroll_set, 0, Color("202e28"), 14)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 10)
	_add_setting(options, "游戏声音", "audio_enabled", "关闭后静音，包括背景音乐。", true)
	_add_setting(options, "背景音乐", "bgm_enabled", "游戏声音开启时播放背景战歌。", true)
	_add_setting(options, "升级自动学技能", "auto_level_skills", "获得技能点时自动分配。")
	_add_setting(options, "开局锁定视角", "camera_lock_default", "关闭后以自由视角开局。")
	_add_setting(options, "连招自动接普攻", "auto_attack_enabled", "击杀当前目标后自动寻索附近可攻击目标。")
	_add_setting(options, "战争迷雾视野", "show_fog_of_war", "开启后隐藏视野外敌方单位并在小地图显示迷雾遮罩。")
	_add_setting(options, "敌方头像精确锁敌", "hero_portrait_lock_enabled", "靠近敌方英雄时右侧显示头像锁敌按钮。")
	_add_setting(options, "大招与破塔震屏", "camera_shake_enabled", "大招释放与防御塔倒塌时提供打击感震屏。")
	_add_setting(options, "垂直同步 (VSync)", "vsync_enabled", "关闭可突破60帧并避免半帧卡顿；有撕裂时可开启。", false, true)

	var gfx_row := HBoxContainer.new()
	options.add_child(gfx_row)
	_add_label(gfx_row, "画面品质档位", 15, IVORY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b_gfx := Button.new()
	b_gfx.text = GameState.get_graphics_quality_label()
	b_gfx.pressed.connect(func():
		GameState.cycle_graphics_quality()
		b_gfx.text = GameState.get_graphics_quality_label()
		if _preview_sv != null:
			_preview_sv.msaa_3d = Viewport.MSAA_2X if (GameState.high_graphics and GameState.graphics_quality == "high") else Viewport.MSAA_DISABLED
	)
	gfx_row.add_child(b_gfx)

	var fps_row := HBoxContainer.new()
	options.add_child(fps_row)
	_add_label(fps_row, "目标帧率上限", 15, IVORY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b_fps := Button.new()
	b_fps.text = GameState.get_target_fps_label()
	b_fps.pressed.connect(func():
		GameState.cycle_target_fps()
		b_fps.text = GameState.get_target_fps_label()
	)
	fps_row.add_child(b_fps)

	var prio_row := HBoxContainer.new()
	options.add_child(prio_row)
	_add_label(prio_row, "优先攻击目标", 15, IVORY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tp_names := {"lowest_pct": "百分比血量最少", "lowest_hp": "绝对血量最少", "nearest": "距离最近"}
	var b_prio := Button.new()
	b_prio.text = tp_names.get(GameState.target_priority, "百分比血量最少")
	b_prio.pressed.connect(func():
		var ord := ["lowest_pct", "lowest_hp", "nearest"]
		GameState.target_priority = ord[(ord.find(GameState.target_priority) + 1) % ord.size()]
		b_prio.text = tp_names[GameState.target_priority]
		GameState.save_data()
	)
	prio_row.add_child(b_prio)

	var cast_row := HBoxContainer.new()
	options.add_child(cast_row)
	_add_label(cast_row, "技能施法方式", 15, IVORY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b_cast := Button.new()
	b_cast.text = "指示器松手释放" if GameState.cast_mode == "release" else "一键智能秒放"
	b_cast.pressed.connect(func():
		GameState.cast_mode = "quick" if GameState.cast_mode == "release" else "release"
		b_cast.text = "指示器松手释放" if GameState.cast_mode == "release" else "一键智能秒放"
		GameState.save_data()
	)
	cast_row.add_child(b_cast)

	_lobby_modals = LobbyModals.new()
	_lobby_modals.prep_updated.connect(_refresh_prep_preview)
	add_child(_lobby_modals)

	_match_prep = MatchPrepOverlay.new()
	_match_prep.match_launch_requested.connect(func():
		get_tree().change_scene_to_file("res://scenes/BattleArena.tscn")
	)
	add_child(_match_prep)


func _create_modal(dimensions: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := BattleRoster.surface(Color("111e1b"), 24, 24, 20)
	style.shadow_color = Color(0.02, 0.04, 0.03, 0.72)
	style.shadow_size = 20
	style.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", style)
	panel.hide()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -dimensions.x * 0.5
	panel.offset_right = dimensions.x * 0.5
	panel.offset_top = -dimensions.y * 0.5
	panel.offset_bottom = dimensions.y * 0.5
	return panel


func _add_setting(parent: VBoxContainer, title: String, property: StringName, hint: String,
		sync_audio: bool = false, sync_perf: bool = false) -> void:
	var row := HBoxContainer.new()
	row.tooltip_text = hint
	parent.add_child(row)
	_add_label(row, title, 16, IVORY).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var switch := Button.new()
	switch.toggle_mode = true
	switch.tooltip_text = title + "\n" + hint
	switch.custom_minimum_size = Vector2(76, 32)
	switch.add_theme_font_size_override("font_size", 12)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var active: bool = state.contains("pressed")
		var fill := Color("ad8d58") if active else Color("35463e")
		if state.contains("hover"):
			fill = fill.lightened(0.10)
		switch.add_theme_stylebox_override(state, BattleRoster.surface(fill, 16, 12, 0))
	switch.add_theme_color_override("font_color", IVORY)
	switch.add_theme_color_override("font_hover_color", IVORY)
	switch.add_theme_color_override("font_pressed_color", INK)
	switch.add_theme_color_override("font_hover_pressed_color", INK)
	row.add_child(switch)
	var knob := Panel.new()
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.add_theme_stylebox_override("panel", _style(IVORY, 9))
	switch.add_child(knob)
	var paint_state := func(enabled: bool):
		switch.text = "开启" if enabled else "关闭"
		switch.alignment = HORIZONTAL_ALIGNMENT_LEFT if enabled else HORIZONTAL_ALIGNMENT_RIGHT
		knob.set_anchors_preset(Control.PRESET_CENTER_RIGHT if enabled else Control.PRESET_CENTER_LEFT)
		knob.offset_left = -25 if enabled else 7
		knob.offset_right = -7 if enabled else 25
		knob.offset_top = -9
		knob.offset_bottom = 9
	switch.set_pressed_no_signal(bool(GameState.get(property)))
	paint_state.call(switch.button_pressed)
	switch.toggled.connect(func(enabled: bool):
		GameState.set(property, enabled)
		paint_state.call(enabled)
		GameState.save_data()
		if sync_audio:
			AudioSynth.sync_bgm_state()
		if sync_perf:
			GameState.apply_performance_settings()
	)


func _toggle_history() -> void:
	_settings_panel.visible = false
	if _lobby_modals:
		_lobby_modals.visible = false
	_history_panel.visible = not _history_panel.visible
	if _history_panel.visible:
		_refresh_history()


func _toggle_settings() -> void:
	_history_panel.visible = false
	if _lobby_modals:
		_lobby_modals.visible = false
	_settings_panel.visible = not _settings_panel.visible


func _refresh_history() -> void:
	for c in _history_rows.get_children():
		_history_rows.remove_child(c)
		c.queue_free()
	var total := GameState.match_history.size()
	_history_empty.visible = total == 0
	_history_clear.visible = total > 0
	_history_content.visible = total > 0
	if total == 0:
		return
	var wins := 0
	for rec in GameState.match_history:
		var won := bool(rec.get("won", false))
		if won:
			wins += 1
		_add_history_row(rec, won)
	var rate := float(wins) * 100.0 / float(total)
	_history_stats_lbl.text = "最近 %d 场  ·  %d 胜" % [total, wins]
	_history_rate_lbl.text = "胜率  %.1f%%" % rate
	_history_rate_bar.value = rate


func _add_history_row(rec: Dictionary, won: bool) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", BattleRoster.surface(Color("1c2c26"), 11, HISTORY_ROW_INSET, 5))
	_history_rows.add_child(row)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)

	var hero := HBoxContainer.new()
	hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero.add_theme_constant_override("separation", 9)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(hero)
	var portrait := BattleRoster.portrait(36)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge := portrait.get_child(0) as HeroPortraitBadge
	badge.setup(String(rec.get("hero_id", "liubei")))
	hero.add_child(portrait)
	var identity := VBoxContainer.new()
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_theme_constant_override("separation", 0)
	identity.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(identity)
	_add_label(identity, String(rec.get("hero_name", "英雄")), 15, IVORY)
	_add_label(identity, String(rec.get("mode", "")), 12, MUTED)
	_add_history_columns(line, [
		"胜利" if won else "落败",
		"%d / %d / %d" % [int(rec.get("kills", 0)), int(rec.get("deaths", 0)), int(rec.get("assists", 0))],
		str(int(rec.get("gold", 0))),
		String(rec.get("duration", "00:00")),
	], 14, [Color("a7dabc") if won else Color("efab98"), IVORY, GOLD, MUTED])

	var details := PackedStringArray()
	var difficulty := String(rec.get("difficulty_name", ""))
	if not difficulty.is_empty():
		details.append("难度  " + difficulty)
	if rec.has("player_score"):
		details.append("评分  %.1f" % float(rec["player_score"]))
	if rec.has("towers"):
		details.append("推塔  %d" % int(rec["towers"]))
	if rec.has("participation"):
		details.append("参团  %d%%" % int(rec["participation"]))
	var mvp := String(rec.get("mvp", ""))
	if not mvp.is_empty():
		details.append("MVP  " + mvp)
	details.append("点击查看 10 人详细出装与战绩")
	row.tooltip_text = "\n".join(details)
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var rec_copy: Dictionary = rec
	row.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				AudioSynth.play("ui_click")
				if _lobby_modals:
					_lobby_modals.open_history_detail(rec_copy)
				row.accept_event()
	)


func _add_history_columns(parent: HBoxContainer, values: Array[String], font_size: int,
		colors: Array[Color]) -> void:
	for index in values.size():
		var label := BattleRoster.caption_label(values[index], font_size, colors[index])
		label.custom_minimum_size.x = HISTORY_COLUMNS[index]
		parent.add_child(label)
