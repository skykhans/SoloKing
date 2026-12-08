class_name BattleHUD
extends CanvasLayer

const MatchResultPanel := preload("res://scripts/ui/MatchResultPanel.gd")
const BattleIcons := preload("res://scripts/ui/BattleIcons.gd")

signal skill_pressed(slot: int)
signal skill_released(slot: int)
signal attack_pressed(target_filter: String)
signal summoner_pressed
signal recall_pressed
signal recovery_pressed
signal shop_toggled
signal camera_lock_toggled
signal minimap_pan(world_pos: Vector3)
signal quick_signal_pressed(sig_type: String)
signal return_to_menu_requested
signal play_again_requested

var arena: Node3D = null
var _player: HeroUnit = null

var _root: Control
var _overhead_layer: Control
var _minimap: MinimapWidget

# 顶部信息
var _blue_score_lbl: Label
var _red_score_lbl: Label
var _timer_lbl: Label
var _kda_lbl: Label
var _gold_lbl: Label
var _fps_lbl: Label
var _cam_lock_btn: Button
var _team_strip_box: HBoxContainer
var _team_pips: Array[Dictionary] = []

# 快捷买装
var _quick_buy_box: VBoxContainer
var _quick_buy_btns: Array[Button] = []
var _quick_buy_ids: Array[String] = ["", ""]

# 公告与击杀播报
var _banner_panel: PanelContainer
var _banner_lbl: Label
var _banner_timer: float = 0.0
var _kill_feed_box: VBoxContainer

# 底部英雄面板
var _hero_badge: HeroPortraitBadge
var _hero_name_lbl: Label
var _hero_lv_lbl: Label
var _exp_bar: ProgressBar
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _mp_bar: ProgressBar
var _mp_lbl: Label
var _passive_lbl: Label
var _item_slot_btns: Array[Button] = []
var _recall_btn: Button
var _recovery_btn: Button
var _summoner_btn: Button
var _summoner_icon: AtlasTexture

# 右下角技能盘
var _skill_btns: Array[SkillWheelButton] = []
var _skill_up_btns: Array[Button] = []
var _atk_btn: SkillWheelButton
var _minion_btn: SkillWheelButton
var _tower_btn: SkillWheelButton
var _tooltip_panel: PanelContainer
var _tooltip_lbl: Label

# 商店、战绩板、复活、结算面板
var _shop_panel: PanelContainer
var _shop_grid: GridContainer
var _shop_gold_lbl: Label
var _shop_owned_box: HBoxContainer
var _shop_category: String = "全部"

var _scoreboard_panel: PanelContainer
var _scoreboard_rows: VBoxContainer

var _pause_panel: PanelContainer
var _respawn_panel: PanelContainer
var _respawn_lbl: Label
var _respawn_bar: ProgressBar
var _end_panel: MatchResultPanel

var _floating_texts: Array[Dictionary] = []
var _recall_bar: ProgressBar
var _aim_hint_lbl: Label
var _buff_lbl: Label
var _audio_btn: Button
var _diff_btn: Button
var _diff_desc_lbl: Label
var _last_gold: int = -1
var _last_equip_sig: String = ""
var _last_sec_tick: int = -1


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _input(event: InputEvent) -> void:
	if get_tree().paused and _pause_panel and _pause_panel.visible:
		if event is InputEventKey:
			var ke := event as InputEventKey
			if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
				toggle_pause()
				get_viewport().set_input_as_handled()


func _clear_children(container: Node) -> void:
	if container == null:
		return
	for c in container.get_children():
		container.remove_child(c)
		c.queue_free()


func bind_arena(p_arena: Node3D, p_player: HeroUnit) -> void:
	arena = p_arena
	_player = p_player
	if _minimap:
		_minimap.arena = arena
	_refresh_hero_static()


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.apply_theme(_root)
	add_child(_root)

	# 3D投影血条与飘字层（自绘）
	_overhead_layer = Control.new()
	_overhead_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overhead_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overhead_layer.draw.connect(_draw_overhead_layer)
	_root.add_child(_overhead_layer)

	_build_top_left()
	_build_top_center()
	_build_top_right()
	_build_banners()
	_build_bottom_center()
	_build_bottom_right()
	_build_shop_panel()
	_build_scoreboard_panel()
	_build_overlays()
	_disable_focus_recursive(_root)


func _disable_focus_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).focus_mode = Control.FOCUS_NONE
	for c in node.get_children():
		_disable_focus_recursive(c)


func _build_top_left() -> void:
	var tl := VBoxContainer.new()
	tl.position = Vector2(12, 12)
	tl.add_theme_constant_override("separation", 6)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tl)

	var map_clip := Panel.new()
	map_clip.custom_minimum_size = Vector2(180, 180)
	map_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	map_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.add_child(map_clip)
	_minimap = MinimapWidget.new()
	_minimap.minimap_pan.connect(func(wp: Vector3): minimap_pan.emit(wp))
	map_clip.add_child(_minimap)
	_minimap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var gold_row := HBoxContainer.new()
	gold_row.add_theme_constant_override("separation", 6)
	tl.add_child(gold_row)

	var shop_btn := Button.new()
	_set_button_icon(shop_btn, "shop", "装备商店 [P]")
	shop_btn.custom_minimum_size = Vector2(88, 32)
	shop_btn.pressed.connect(toggle_shop)
	gold_row.add_child(shop_btn)

	var gold_panel := PanelContainer.new()
	gold_panel.custom_minimum_size = Vector2(86, 32)
	gold_row.add_child(gold_panel)
	_gold_lbl = Label.new()
	_gold_lbl.text = "350 金"
	_gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
	gold_panel.add_child(_gold_lbl)

	# 快捷买装两栏
	_quick_buy_box = VBoxContainer.new()
	_quick_buy_box.add_theme_constant_override("separation", 4)
	tl.add_child(_quick_buy_box)
	for i in 2:
		var qb := Button.new()
		qb.custom_minimum_size = Vector2(180, 32)
		qb.visible = false
		qb.add_theme_font_size_override("font_size", 13)
		var idx := i
		qb.pressed.connect(func(): _on_quick_buy(idx))
		_quick_buy_box.add_child(qb)
		_quick_buy_btns.append(qb)


func _build_top_center() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -210
	panel.offset_right = 210
	panel.offset_top = 10
	panel.offset_bottom = 62
	_root.add_child(panel)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	panel.add_child(hb)

	_blue_score_lbl = Label.new()
	_blue_score_lbl.text = "蜀汉 0"
	_blue_score_lbl.add_theme_font_size_override("font_size", 18)
	_blue_score_lbl.add_theme_color_override("font_color", Color(0.35, 0.78, 1.0))
	hb.add_child(_blue_score_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.text = "00:00"
	_timer_lbl.add_theme_font_size_override("font_size", 18)
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	hb.add_child(_timer_lbl)

	_red_score_lbl = Label.new()
	_red_score_lbl.text = "0 敌军"
	_red_score_lbl.add_theme_font_size_override("font_size", 18)
	_red_score_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.34))
	hb.add_child(_red_score_lbl)

	var score_gap := Control.new()
	score_gap.custom_minimum_size.x = 6
	hb.add_child(score_gap)

	_kda_lbl = Label.new()
	_kda_lbl.text = "0 / 0 / 0"
	_kda_lbl.add_theme_font_size_override("font_size", 15)
	hb.add_child(_kda_lbl)

	# 顶部双阵营英雄存活/复活状态栏
	_team_strip_box = HBoxContainer.new()
	_team_strip_box.anchor_left = 0.5
	_team_strip_box.anchor_right = 0.5
	_team_strip_box.offset_left = -220
	_team_strip_box.offset_right = 220
	_team_strip_box.offset_top = 66
	_team_strip_box.offset_bottom = 98
	_team_strip_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_team_strip_box.add_theme_constant_override("separation", 4)
	_team_strip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_team_strip_box)


func _build_top_right() -> void:
	var tr := VBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -330
	tr.offset_right = -12
	tr.offset_top = 12
	tr.add_theme_constant_override("separation", 6)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(tr)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	tr.add_child(row)

	_fps_lbl = Label.new()
	_fps_lbl.text = "60 FPS"
	_fps_lbl.add_theme_font_size_override("font_size", 12)
	_fps_lbl.add_theme_color_override("font_color", Color(0.72, 0.88, 0.72))
	row.add_child(_fps_lbl)

	_cam_lock_btn = Button.new()
	_cam_lock_btn.text = "锁视角[Y]"
	_cam_lock_btn.add_theme_font_size_override("font_size", 12)
	_cam_lock_btn.pressed.connect(func(): camera_lock_toggled.emit())
	row.add_child(_cam_lock_btn)

	var tab_btn := Button.new()
	_set_button_icon(tab_btn, "scoreboard", "战绩 [Tab]")
	tab_btn.add_theme_font_size_override("font_size", 12)
	tab_btn.pressed.connect(toggle_scoreboard)
	row.add_child(tab_btn)

	_audio_btn = Button.new()
	_set_button_icon(_audio_btn, "audio", "")
	_refresh_audio_button()
	_audio_btn.add_theme_font_size_override("font_size", 12)
	_audio_btn.pressed.connect(func():
		GameState.audio_enabled = not GameState.audio_enabled
		_refresh_audio_button()
		GameState.save_data()
		AudioSynth.sync_bgm_state()
		if GameState.audio_enabled:
			AudioSynth.play("ui_click")
	)
	row.add_child(_audio_btn)

	var pause_btn := Button.new()
	_set_button_icon(pause_btn, "menu", "对局菜单 [Esc]")
	pause_btn.add_theme_font_size_override("font_size", 12)
	pause_btn.pressed.connect(toggle_pause)
	row.add_child(pause_btn)

	# 战术快捷信号（进攻 / 撤退 / 集合）
	var sig_row := HBoxContainer.new()
	sig_row.alignment = BoxContainer.ALIGNMENT_END
	sig_row.add_theme_constant_override("separation", 6)
	tr.add_child(sig_row)
	for s_info in [["attack", "进攻", Color(1.0, 0.42, 0.34)], ["retreat", "撤退", Color(1.0, 0.84, 0.28)], ["rally", "集合", Color(0.38, 0.88, 1.0)]]:
		var sb := Button.new()
		sb.text = s_info[1]
		sb.custom_minimum_size = Vector2(54, 26)
		sb.add_theme_font_size_override("font_size", 12)
		sb.add_theme_color_override("font_color", s_info[2])
		var st: String = s_info[0]
		sb.pressed.connect(func(): quick_signal_pressed.emit(st))
		sig_row.add_child(sb)

	_kill_feed_box = VBoxContainer.new()
	_kill_feed_box.alignment = BoxContainer.ALIGNMENT_END
	_kill_feed_box.add_theme_constant_override("separation", 3)
	_kill_feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.add_child(_kill_feed_box)


func _set_button_icon(button: Button, icon_id: String, hint: String) -> void:
	button.custom_minimum_size.x = maxf(button.custom_minimum_size.x, 44)
	button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, 36)
	button.icon = BattleIcons.icon(icon_id)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 24)
	button.tooltip_text = hint


func _refresh_audio_button() -> void:
	_audio_btn.tooltip_text = "音效开启" if GameState.audio_enabled else "音效静音"
	_audio_btn.modulate = Color.WHITE if GameState.audio_enabled else Color(0.65, 0.70, 0.69)


func _style_progress(bar: ProgressBar, height: float, color: Color) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("20332e")
	track.set_corner_radius_all(ceili(height * 0.5))
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = color
	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
	bar.custom_minimum_size.y = height
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_banners() -> void:
	_aim_hint_lbl = Label.new()
	_aim_hint_lbl.text = "松开释放技能 | 右键或 Esc 取消"
	_aim_hint_lbl.anchor_left = 0.5
	_aim_hint_lbl.anchor_right = 0.5
	_aim_hint_lbl.anchor_top = 1.0
	_aim_hint_lbl.anchor_bottom = 1.0
	_aim_hint_lbl.offset_left = -180
	_aim_hint_lbl.offset_right = 180
	_aim_hint_lbl.offset_top = -186
	_aim_hint_lbl.offset_bottom = -162
	_aim_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aim_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aim_hint_lbl.add_theme_font_size_override("font_size", 14)
	_aim_hint_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.62))
	_aim_hint_lbl.visible = false
	_aim_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_aim_hint_lbl)

	_buff_lbl = Label.new()
	_buff_lbl.anchor_left = 0.5
	_buff_lbl.anchor_right = 0.5
	_buff_lbl.anchor_top = 1.0
	_buff_lbl.anchor_bottom = 1.0
	_buff_lbl.offset_left = -310
	_buff_lbl.offset_right = 175
	_buff_lbl.offset_top = -156
	_buff_lbl.offset_bottom = -136
	_buff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buff_lbl.add_theme_font_size_override("font_size", 12)
	_buff_lbl.add_theme_color_override("font_color", Color(0.72, 0.92, 1.0))
	_buff_lbl.visible = false
	_buff_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_buff_lbl)

	_banner_panel = PanelContainer.new()
	_banner_panel.anchor_left = 0.5
	_banner_panel.anchor_right = 0.5
	_banner_panel.offset_left = -310
	_banner_panel.offset_right = 310
	_banner_panel.offset_top = 100
	_banner_panel.offset_bottom = 152
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_banner_panel)

	_banner_lbl = Label.new()
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 22)
	_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	_banner_panel.add_child(_banner_lbl)

	# 回城进度条
	_recall_bar = ProgressBar.new()
	_recall_bar.anchor_left = 0.5
	_recall_bar.anchor_right = 0.5
	_recall_bar.anchor_top = 0.72
	_recall_bar.anchor_bottom = 0.72
	_recall_bar.offset_left = -110
	_recall_bar.offset_right = 110
	_recall_bar.offset_top = -14
	_recall_bar.offset_bottom = 12
	_recall_bar.max_value = 4.0
	_recall_bar.visible = false
	_style_progress(_recall_bar, 26, Color("407a79"))
	_root.add_child(_recall_bar)
	var rlbl := Label.new()
	rlbl.text = "正在回城..."
	rlbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rlbl.add_theme_font_size_override("font_size", 13)
	rlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recall_bar.add_child(rlbl)


func _build_bottom_center() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -310
	panel.offset_right = 175
	panel.offset_top = -132
	panel.offset_bottom = -10
	_root.add_child(panel)

	var outer_hb := HBoxContainer.new()
	outer_hb.add_theme_constant_override("separation", 10)
	panel.add_child(outer_hb)

	_hero_badge = HeroPortraitBadge.new()
	_hero_badge.show_border = false
	_hero_badge.custom_minimum_size = Vector2(76, 76)
	_hero_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	outer_hb.add_child(_hero_badge)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 5)
	outer_hb.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vb.add_child(top_row)

	_hero_name_lbl = Label.new()
	_hero_name_lbl.text = "刘备"
	_hero_name_lbl.add_theme_font_size_override("font_size", 16)
	_hero_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	top_row.add_child(_hero_name_lbl)

	_hero_lv_lbl = Label.new()
	_hero_lv_lbl.text = "Lv.1"
	_hero_lv_lbl.add_theme_font_size_override("font_size", 14)
	top_row.add_child(_hero_lv_lbl)

	_passive_lbl = Label.new()
	_passive_lbl.text = ""
	_passive_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_passive_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_passive_lbl.add_theme_font_size_override("font_size", 13)
	_passive_lbl.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	top_row.add_child(_passive_lbl)

	# HP Bar
	_hp_bar = ProgressBar.new()
	_style_progress(_hp_bar, 18, Color("367a51"))
	vb.add_child(_hp_bar)

	_hp_lbl = Label.new()
	_hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_lbl.add_theme_font_size_override("font_size", 12)
	_hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bar.add_child(_hp_lbl)

	# MP/Rage Bar
	_mp_bar = ProgressBar.new()
	_style_progress(_mp_bar, 14, Color("38638b"))
	vb.add_child(_mp_bar)

	_mp_lbl = Label.new()
	_mp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mp_lbl.add_theme_font_size_override("font_size", 11)
	_mp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mp_bar.add_child(_mp_lbl)

	_exp_bar = ProgressBar.new()
	_style_progress(_exp_bar, 4, Color("c6a364"))
	vb.add_child(_exp_bar)

	# 装备槽 + 回城/恢复/召唤师技能
	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 5)
	vb.add_child(util_row)

	for i in 6:
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(44, 36)
		slot_btn.tooltip_text = "空装备栏 · 打开商店 [P]"
		slot_btn.pressed.connect(toggle_shop)
		util_row.add_child(slot_btn)
		_item_slot_btns.append(slot_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	util_row.add_child(spacer)

	_recall_btn = Button.new()
	_recall_btn.custom_minimum_size = Vector2(54, 34)
	_set_button_icon(_recall_btn, "recall", "回城 [B]")
	_recall_btn.add_theme_font_size_override("font_size", 12)
	_recall_btn.pressed.connect(func(): recall_pressed.emit())
	util_row.add_child(_recall_btn)

	_recovery_btn = Button.new()
	_recovery_btn.custom_minimum_size = Vector2(54, 34)
	_set_button_icon(_recovery_btn, "recovery", "恢复 [H]")
	_recovery_btn.add_theme_font_size_override("font_size", 12)
	_recovery_btn.pressed.connect(func(): recovery_pressed.emit())
	util_row.add_child(_recovery_btn)

	_summoner_btn = Button.new()
	_summoner_btn.custom_minimum_size = Vector2(62, 34)
	_set_button_icon(_summoner_btn, "flash", "闪现 [F]")
	_summoner_btn.add_theme_font_size_override("font_size", 12)
	_summoner_btn.pressed.connect(func(): summoner_pressed.emit())
	util_row.add_child(_summoner_btn)


func _build_bottom_right() -> void:
	var br := Control.new()
	br.anchor_left = 1.0
	br.anchor_right = 1.0
	br.anchor_top = 1.0
	br.anchor_bottom = 1.0
	br.offset_left = -360
	br.offset_right = -10
	br.offset_top = -270
	br.offset_bottom = -10
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(br)

	# 右下角扇形技能盘
	_atk_btn = SkillWheelButton.new()
	_atk_btn.is_primary = true
	_atk_btn.illustration = BattleIcons.icon("attack")
	_atk_btn.tooltip_text = "普攻 [Space]"
	_atk_btn.position = Vector2(236, 152)
	_atk_btn.size = Vector2(98, 98)
	_atk_btn.set_visual_state(0.0, 1.0, "", Color(0.95, 0.36, 0.24))
	_atk_btn.pressed.connect(func(): attack_pressed.emit("smart"))
	br.add_child(_atk_btn)

	_minion_btn = SkillWheelButton.new()
	_minion_btn.illustration = BattleIcons.icon("minion")
	_minion_btn.tooltip_text = "补刀 [N]"
	_minion_btn.position = Vector2(162, 196)
	_minion_btn.size = Vector2(60, 60)
	_minion_btn.set_visual_state(0.0, 1.0, "", Color(0.32, 0.80, 0.48))
	_minion_btn.pressed.connect(func(): attack_pressed.emit("minion"))
	br.add_child(_minion_btn)

	_tower_btn = SkillWheelButton.new()
	_tower_btn.illustration = BattleIcons.icon("tower")
	_tower_btn.tooltip_text = "推塔 [M]"
	_tower_btn.position = Vector2(268, 82)
	_tower_btn.size = Vector2(60, 60)
	_tower_btn.set_visual_state(0.0, 1.0, "", Color(0.96, 0.72, 0.24))
	_tower_btn.pressed.connect(func(): attack_pressed.emit("tower"))
	br.add_child(_tower_btn)

	var skill_positions: Array[Vector2] = [
		Vector2(66, 166),  # Q 一技能
		Vector2(126, 94),  # E 二技能
		Vector2(216, 20),  # R 大招
	]
	var upgrade_offsets: Array[Vector2] = [
		Vector2(-24, -12),
		Vector2(-24, -12),
		Vector2(-24, -12),
	]
	var keys := ["Q", "E", "R"]
	for i in 3:
		var pos := skill_positions[i]
		var sbtn := SkillWheelButton.new()
		sbtn.position = pos
		sbtn.size = Vector2(76, 76)
		var slot := i
		sbtn.button_down.connect(func(): skill_pressed.emit(slot))
		sbtn.button_up.connect(func(): skill_released.emit(slot))
		sbtn.mouse_entered.connect(func(): _show_skill_tooltip(slot))
		sbtn.mouse_exited.connect(_hide_tooltip)
		br.add_child(sbtn)
		_skill_btns.append(sbtn)

		var up_btn := Button.new()
		up_btn.text = "+"
		up_btn.tooltip_text = "升级技能 [Ctrl+%s]" % keys[i]
		up_btn.position = pos + upgrade_offsets[i]
		up_btn.size = Vector2(36, 22)
		up_btn.add_theme_font_size_override("font_size", 11)
		up_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.30))
		up_btn.visible = false
		up_btn.pressed.connect(func():
			if _player:
				_player.upgrade_skill(slot)
		)
		br.add_child(up_btn)
		_skill_up_btns.append(up_btn)

	# 技能悬停说明
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.position = Vector2(-240, -47)
	_tooltip_panel.custom_minimum_size = Vector2(290, 90)
	_tooltip_panel.visible = false
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	br.add_child(_tooltip_panel)

	_tooltip_lbl = Label.new()
	_tooltip_lbl.custom_minimum_size = Vector2(272, 0)
	_tooltip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_lbl.add_theme_font_size_override("font_size", 13)
	_tooltip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.add_child(_tooltip_lbl)


func _build_shop_panel() -> void:
	_shop_panel = PanelContainer.new()
	_shop_panel.anchor_left = 0.5
	_shop_panel.anchor_right = 0.5
	_shop_panel.anchor_top = 0.5
	_shop_panel.anchor_bottom = 0.5
	_shop_panel.offset_left = -380
	_shop_panel.offset_right = 380
	_shop_panel.offset_top = -250
	_shop_panel.offset_bottom = 250
	_shop_panel.visible = false
	_root.add_child(_shop_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_shop_panel.add_child(vb)

	var header := HBoxContainer.new()
	vb.add_child(header)
	var title := Label.new()
	title.text = "三国兵器库 · 装备商店"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_shop_gold_lbl = Label.new()
	_shop_gold_lbl.text = "金币: 0"
	_shop_gold_lbl.add_theme_font_size_override("font_size", 16)
	_shop_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	header.add_child(_shop_gold_lbl)

	var close_btn := Button.new()
	close_btn.text = "关闭 [P]"
	close_btn.pressed.connect(toggle_shop)
	header.add_child(close_btn)

	# 分类标签
	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 8)
	vb.add_child(cat_row)
	for cat in ["全部", "散件", "移动", "攻击", "法术", "防御"]:
		var cb := Button.new()
		cb.text = cat
		cb.pressed.connect(func():
			_shop_category = cat
			_refresh_shop_items()
		)
		cat_row.add_child(cb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_shop_grid = GridContainer.new()
	_shop_grid.columns = 3
	_shop_grid.add_theme_constant_override("h_separation", 8)
	_shop_grid.add_theme_constant_override("v_separation", 8)
	_shop_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_shop_grid)

	var owned_lbl := Label.new()
	owned_lbl.text = "已购装备（点击可6折出售）："
	owned_lbl.add_theme_font_size_override("font_size", 13)
	vb.add_child(owned_lbl)

	_shop_owned_box = HBoxContainer.new()
	_shop_owned_box.add_theme_constant_override("separation", 8)
	vb.add_child(_shop_owned_box)


func _build_scoreboard_panel() -> void:
	_scoreboard_panel = PanelContainer.new()
	_scoreboard_panel.anchor_left = 0.5
	_scoreboard_panel.anchor_right = 0.5
	_scoreboard_panel.anchor_top = 0.5
	_scoreboard_panel.anchor_bottom = 0.5
	_scoreboard_panel.offset_left = -430
	_scoreboard_panel.offset_right = 430
	_scoreboard_panel.offset_top = -245
	_scoreboard_panel.offset_bottom = 245
	_scoreboard_panel.visible = false
	_root.add_child(_scoreboard_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_scoreboard_panel.add_child(vb)

	var h := HBoxContainer.new()
	vb.add_child(h)
	var title := Label.new()
	title.text = "战场实时战绩 [Tab]"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(title)
	var close_b := Button.new()
	close_b.text = "关闭"
	close_b.pressed.connect(toggle_scoreboard)
	h.add_child(close_b)

	_scoreboard_rows = VBoxContainer.new()
	_scoreboard_rows.add_theme_constant_override("separation", 4)
	vb.add_child(_scoreboard_rows)


func _build_overlays() -> void:
	# 复活提示
	_respawn_panel = PanelContainer.new()
	_respawn_panel.anchor_left = 0.5
	_respawn_panel.anchor_right = 0.5
	_respawn_panel.offset_left = -140
	_respawn_panel.offset_right = 140
	_respawn_panel.offset_top = 150
	_respawn_panel.offset_bottom = 198
	_respawn_panel.visible = false
	_respawn_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_respawn_panel)
	var respawn_content := VBoxContainer.new()
	respawn_content.add_theme_constant_override("separation", 6)
	respawn_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_respawn_panel.add_child(respawn_content)
	_respawn_lbl = Label.new()
	_respawn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_respawn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_respawn_lbl.add_theme_font_size_override("font_size", 18)
	_respawn_lbl.add_theme_color_override("font_color", Color(1.0, 0.40, 0.35))
	respawn_content.add_child(_respawn_lbl)
	_respawn_bar = ProgressBar.new()
	_style_progress(_respawn_bar, 5, Color("d89b78"))
	respawn_content.add_child(_respawn_bar)

	# 暂停菜单
	_pause_panel = PanelContainer.new()
	_pause_panel.anchor_left = 0.5
	_pause_panel.anchor_right = 0.5
	_pause_panel.anchor_top = 0.5
	_pause_panel.anchor_bottom = 0.5
	_pause_panel.offset_left = -205
	_pause_panel.offset_right = 205
	_pause_panel.offset_top = -238
	_pause_panel.offset_bottom = 238
	_pause_panel.visible = false
	_root.add_child(_pause_panel)

	var pvb := VBoxContainer.new()
	pvb.alignment = BoxContainer.ALIGNMENT_CENTER
	pvb.add_theme_constant_override("separation", 9)
	_pause_panel.add_child(pvb)

	var ptitle := Label.new()
	ptitle.text = "演武暂停"
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.add_theme_font_size_override("font_size", 22)
	ptitle.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	pvb.add_child(ptitle)

	var help_lbl := Label.new()
	help_lbl.text = "WASD/右键移动 | 空格/J 普攻\nQ/E/R 技能 | F 召唤师技能\nB 回城 | H 恢复 | P 商店 | Y 锁视角"
	help_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_lbl.add_theme_font_size_override("font_size", 13)
	pvb.add_child(help_lbl)

	_diff_btn = Button.new()
	_diff_btn.pressed.connect(func():
		GameState.cycle_ai_difficulty()
		_refresh_pause_diff_ui()
		var cfg := GameState.get_ai_difficulty_config()
		push_kill_feed("电脑难度已调整为：%s" % cfg["name"], Color(1.0, 0.88, 0.42))
	)
	pvb.add_child(_diff_btn)

	_diff_desc_lbl = Label.new()
	_diff_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_desc_lbl.add_theme_font_size_override("font_size", 11)
	_diff_desc_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.80))
	pvb.add_child(_diff_desc_lbl)
	_refresh_pause_diff_ui()

	var s_auto_btn := Button.new()
	s_auto_btn.text = "自动加点: %s" % ("开" if GameState.auto_level_skills else "关")
	s_auto_btn.pressed.connect(func():
		GameState.auto_level_skills = not GameState.auto_level_skills
		s_auto_btn.text = "自动加点: %s" % ("开" if GameState.auto_level_skills else "关")
		GameState.save_data()
	)
	pvb.add_child(s_auto_btn)

	var s_bgm_btn := Button.new()
	s_bgm_btn.text = "背景战歌: %s" % ("开" if GameState.bgm_enabled else "关")
	s_bgm_btn.pressed.connect(func():
		GameState.bgm_enabled = not GameState.bgm_enabled
		s_bgm_btn.text = "背景战歌: %s" % ("开" if GameState.bgm_enabled else "关")
		GameState.save_data()
		AudioSynth.sync_bgm_state()
	)
	pvb.add_child(s_bgm_btn)

	var s_sfx_btn := Button.new()
	s_sfx_btn.text = "全局音效: %s" % ("开" if GameState.audio_enabled else "关")
	s_sfx_btn.pressed.connect(func():
		GameState.audio_enabled = not GameState.audio_enabled
		s_sfx_btn.text = "全局音效: %s" % ("开" if GameState.audio_enabled else "关")
		if _audio_btn:
			_refresh_audio_button()
		GameState.save_data()
		AudioSynth.sync_bgm_state()
	)
	pvb.add_child(s_sfx_btn)

	var resume_btn := Button.new()
	resume_btn.text = "继续对战"
	resume_btn.pressed.connect(toggle_pause)
	pvb.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "重新开局"
	restart_btn.pressed.connect(func():
		get_tree().paused = false
		play_again_requested.emit()
	)
	pvb.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.text = "返回主菜单"
	menu_btn.pressed.connect(func():
		get_tree().paused = false
		return_to_menu_requested.emit()
	)
	pvb.add_child(menu_btn)

	_end_panel = MatchResultPanel.new()
	_end_panel.hide()
	_end_panel.play_again_requested.connect(func(): play_again_requested.emit())
	_end_panel.return_to_menu_requested.connect(func(): return_to_menu_requested.emit())
	_root.add_child(_end_panel)
	_end_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _refresh_hero_static() -> void:
	if _player == null:
		return
	_hero_name_lbl.text = _player.unit_name
	if _hero_badge:
		_hero_badge.setup(_player.hero_id, _player.team)
	var sk := SummonerSkillData.get_skill(_player.summoner_id)
	_summoner_icon = BattleIcons.icon(sk["id"])
	_summoner_btn.icon = _summoner_icon
	_summoner_btn.tooltip_text = "%s [F]\n%s" % [sk["name"], sk["desc"]]
	var accent: Color = _player.hero_def.get("color", Color(0.32, 0.72, 1.0))
	for i in 3:
		var sdef: Dictionary = _player.hero_def["skills"][i]
		var icon_id := "%s_%s" % [_player.hero_id, String(sdef["key"]).to_lower()]
		_skill_btns[i].illustration = BattleIcons.icon(icon_id)
		_skill_btns[i].max_rank = sdef["cd"].size()
		_skill_btns[i].set_visual_state(0.0, 1.0, "", accent, _player.skill_levels[i])

	# 初始化顶部双阵营状态条（含头像徽章与阵亡倒计时）
	_clear_children(_team_strip_box)
	_team_pips.clear()
	if arena and arena.has_method("get_all_heroes"):
		var all_h: Array = arena.get_all_heroes()
		var pip_style := StyleBoxEmpty.new()
		for t_id in [GameState.TEAM_BLUE, GameState.TEAM_RED]:
			for h in all_h:
				if h.team != t_id:
					continue
				var pip := PanelContainer.new()
				pip.add_theme_stylebox_override("panel", pip_style)
				pip.custom_minimum_size = Vector2(34, 30)
				pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var box := Control.new()
				box.custom_minimum_size = Vector2(28, 26)
				box.mouse_filter = Control.MOUSE_FILTER_IGNORE
				pip.add_child(box)
				var badge := HeroPortraitBadge.new()
				badge.custom_minimum_size = Vector2(24, 24)
				badge.position = Vector2(2, 1)
				badge.setup(h.hero_id, h.team)
				box.add_child(badge)
				var lbl := Label.new()
				lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
				lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				lbl.add_theme_font_size_override("font_size", 12)
				lbl.text = ""
				lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				box.add_child(lbl)
				_team_strip_box.add_child(pip)
				_team_pips.append({"hero": h, "panel": pip, "badge": badge, "label": lbl, "sig": ""})
			if t_id == GameState.TEAM_BLUE:
				var sp := Control.new()
				sp.custom_minimum_size = Vector2(16, 1)
				sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_team_strip_box.add_child(sp)


func show_banner(text: String, duration: float = 2.6, col: Color = Color(1.0, 0.88, 0.35)) -> void:
	_banner_lbl.text = text
	_banner_lbl.add_theme_color_override("font_color", col)
	_banner_panel.visible = true
	_banner_timer = duration


func add_minimap_ping(world_pos: Vector3, col: Color) -> void:
	if _minimap:
		_minimap.add_ping(world_pos, col)


func push_kill_feed(text: String, col: Color = Color.WHITE) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kill_feed_box.add_child(lbl)
	if _kill_feed_box.get_child_count() > 5:
		_kill_feed_box.get_child(0).queue_free()
	get_tree().create_timer(6.0, false).timeout.connect(func():
		if is_instance_valid(lbl):
			lbl.queue_free()
	)


func spawn_floating_text(world_pos: Vector3, text: String, col: Color, scale_mult: float = 1.0) -> void:
	var pos := world_pos
	var bump := 0
	for ft in _floating_texts:
		if float(ft["age"]) < 0.22:
			var fp: Vector3 = ft["pos"]
			if Vector2(fp.x - pos.x, fp.z - pos.z).length() < 1.2 and absf(fp.y - pos.y) < 0.42:
				pos.y += 0.42
				bump += 1
				if bump >= 3:
					break
	_floating_texts.append({
		"pos": pos,
		"text": text,
		"color": col,
		"scale": scale_mult,
		"age": 0.0,
		"dur": 0.90,
	})
	while _floating_texts.size() > 28:
		_floating_texts.remove_at(0)


func set_aim_hint(show_hint: bool) -> void:
	if _aim_hint_lbl:
		_aim_hint_lbl.visible = show_hint


func _refresh_pause_diff_ui() -> void:
	var cfg := GameState.get_ai_difficulty_config()
	if _diff_btn:
		_diff_btn.text = "电脑难度: %s (点击切换)" % cfg["name"]
	if _diff_desc_lbl:
		_diff_desc_lbl.text = String(cfg["desc"])


func toggle_shop() -> void:
	_shop_panel.visible = not _shop_panel.visible
	if _shop_panel.visible:
		if arena and arena.has_method("_cancel_aim"):
			arena.call("_cancel_aim")
		_refresh_shop_items()


func toggle_scoreboard() -> void:
	_scoreboard_panel.visible = not _scoreboard_panel.visible
	if _scoreboard_panel.visible:
		_refresh_scoreboard()


func toggle_pause() -> void:
	if _end_panel.visible:
		return
	_pause_panel.visible = not _pause_panel.visible
	if _pause_panel.visible:
		_shop_panel.visible = false
		_scoreboard_panel.visible = false
		_refresh_pause_diff_ui()
		if arena and arena.has_method("_cancel_aim"):
			arena.call("_cancel_aim")
	get_tree().paused = _pause_panel.visible
	_pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS


func is_modal_open() -> bool:
	return _shop_panel.visible or _pause_panel.visible or _end_panel.visible


func show_match_end(result: Dictionary, mvp: HeroUnit) -> void:
	_shop_panel.hide()
	_scoreboard_panel.hide()
	_pause_panel.hide()
	get_viewport().gui_release_focus()
	_end_panel.present(result, _player, mvp, arena.blue_kills, arena.red_kills)


func _on_quick_buy(idx: int) -> void:
	if _player == null or idx < 0 or idx >= _quick_buy_ids.size():
		return
	var id := _quick_buy_ids[idx]
	if id != "" and _player.buy_item(id):
		if _shop_panel.visible:
			_refresh_shop_items()


func _refresh_shop_items() -> void:
	if _player == null:
		return
	_shop_gold_lbl.text = "当前金币: %d" % _player.gold
	_clear_children(_shop_grid)
	_clear_children(_shop_owned_box)

	var rec_list: Array = _player.hero_def.get("recommended_items", [])
	var items := ItemData.get_items_by_category(_shop_category)
	for item in items:
		var id: String = item["id"]
		var is_rec := rec_list.has(id)
		var owned := _player.equipment.has(id)
		var affordable := _player.can_buy_item(id)
		var raw_cost: int = int(item["cost"])
		var eff_cost: int = _player.get_item_effective_cost(id)
		var tag := "【推荐】" if is_rec else ""
		var status := " (已拥有)" if owned else (" · %d金(折抵-%d)" % [eff_cost, raw_cost - eff_cost] if eff_cost < raw_cost else (" · %d金" % raw_cost))

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(226, 92)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.disabled = owned or not affordable
		btn.pressed.connect(func():
			if _player.buy_item(id):
				_refresh_shop_items()
		)
		_shop_grid.add_child(btn)

		var card_vb := VBoxContainer.new()
		card_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		card_vb.offset_left = 8
		card_vb.offset_right = -8
		card_vb.offset_top = 6
		card_vb.offset_bottom = -6
		card_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vb.add_theme_constant_override("separation", 2)
		btn.add_child(card_vb)

		var title_lbl := Label.new()
		title_lbl.text = "%s%s%s" % [tag, item["name"], status]
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36) if is_rec and not owned else Color(0.95, 0.94, 0.88))
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vb.add_child(title_lbl)

		var reqs: Array = item.get("builds_from", [])
		var recipe_txt := ""
		if reqs.size() > 0:
			var r_names: Array[String] = []
			for rr in reqs:
				var r_id: String = String(rr)
				var r_item := ItemData.get_item(r_id)
				if not r_item.is_empty():
					r_names.append(String(r_item["name"]))
			if r_names.size() > 0:
				recipe_txt = "合成: %s\n" % " + ".join(r_names)

		var desc_lbl := Label.new()
		desc_lbl.text = "%s%s" % [recipe_txt, item["desc"]]
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", Color(0.76, 0.82, 0.90))
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vb.add_child(desc_lbl)

	for i in _player.equipment.size():
		var eq_id := _player.equipment[i]
		var eq := ItemData.get_item(eq_id)
		var sell_val := int(round(float(eq.get("cost", 500)) * 0.6))
		var sb := Button.new()
		sb.text = "%s\n(+%d金 出售)" % [eq["name"], sell_val]
		sb.tooltip_text = "%s\n%s" % [eq["name"], eq["desc"]]
		sb.focus_mode = Control.FOCUS_NONE
		sb.add_theme_font_size_override("font_size", 11)
		var slot := i
		sb.pressed.connect(func():
			_player.sell_item(slot)
			_refresh_shop_items()
		)
		_shop_owned_box.add_child(sb)


func _refresh_scoreboard() -> void:
	if arena == null or not arena.has_method("get_all_heroes"):
		return
	_clear_children(_scoreboard_rows)

	var heroes: Array = arena.get_all_heroes()
	var blue_tw := 0
	var red_tw := 0
	if arena.has_method("get_all_towers"):
		for tw in arena.get_all_towers():
			if tw.alive and tw.tier < 3:
				if tw.team == GameState.TEAM_BLUE:
					blue_tw += 1
				else:
					red_tw += 1
	var max_tw := 1 if arena.get("is_1v1") == true else 6
	for team_id in [GameState.TEAM_BLUE, GameState.TEAM_RED]:
		var hdr := Label.new()
		hdr.text = ("=== 蜀汉阵营 (外塔 %d/%d) ===" % [blue_tw, max_tw]) if team_id == GameState.TEAM_BLUE else ("=== 敌军阵营 (外塔 %d/%d) ===" % [red_tw, max_tw])
		hdr.add_theme_font_size_override("font_size", 14)
		hdr.add_theme_color_override("font_color", Color(0.38, 0.78, 1.0) if team_id == GameState.TEAM_BLUE else Color(1.0, 0.40, 0.36))
		_scoreboard_rows.add_child(hdr)
		for h in heroes:
			if h.team != team_id:
				continue
			var items_str := ""
			for eq in h.equipment:
				items_str += "[%s] " % String(ItemData.get_item(eq).get("name", "")).substr(0, 2)
			var me_tag := " (我)" if h.is_player else ""
			var row_hb := HBoxContainer.new()
			row_hb.add_theme_constant_override("separation", 8)
			var sb_badge := HeroPortraitBadge.new()
			sb_badge.custom_minimum_size = Vector2(26, 26)
			sb_badge.setup(h.hero_id, h.team)
			row_hb.add_child(sb_badge)
			var row := Label.new()
			row.text = "%s%s  Lv.%d  |  K/D/A: %d/%d/%d  |  经济: %d  |  伤害: %d  |  %s" % [
				h.unit_name, me_tag, h.level, h.kills, h.deaths, h.assists, h.total_gold_earned, int(h.hero_damage_dealt), items_str
			]
			row.add_theme_font_size_override("font_size", 13)
			row_hb.add_child(row)
			_scoreboard_rows.add_child(row_hb)


func _show_skill_tooltip(slot: int) -> void:
	if _player == null:
		return
	var sk: Dictionary = _player.hero_def["skills"][slot]
	var lv: int = _player.skill_levels[slot]
	var cd_val: float = _player.get_skill_cd_max(slot)
	var cost_val: float = _player.get_skill_cost(slot)
	var cost_str: String = " · 耗蓝 %d" % int(cost_val) if cost_val > 0.5 else ""
	var lv_str: String = "Lv.%d" % lv if lv > 0 else "未学习"
	_tooltip_lbl.text = "%s [%s] (%s · CD %.1fs%s)\n%s" % [sk["name"], sk["key"], lv_str, cd_val, cost_str, sk["desc"]]
	_tooltip_panel.visible = true


func _hide_tooltip() -> void:
	_tooltip_panel.visible = false


func _process(dt: float) -> void:
	if get_tree().paused:
		return
	if _banner_timer > 0.0:
		_banner_timer -= dt
		if _banner_timer <= 0.0:
			_banner_panel.visible = false

	var i := _floating_texts.size() - 1
	while i >= 0:
		_floating_texts[i]["age"] += dt
		_floating_texts[i]["pos"] += Vector3(0.0, 1.3 * dt, 0.0)
		if _floating_texts[i]["age"] >= _floating_texts[i]["dur"]:
			_floating_texts.remove_at(i)
		i -= 1

	if arena:
		var t: float = arena.get("match_time") if arena.get("match_time") != null else 0.0
		var sec_tick := int(t)
		if sec_tick != _last_sec_tick:
			_last_sec_tick = sec_tick
			_fps_lbl.text = "%d FPS" % Engine.get_frames_per_second()
			var mins := sec_tick / 60
			var secs := sec_tick % 60
			_timer_lbl.text = "%02d:%02d" % [mins, secs]
			if _scoreboard_panel.visible:
				_refresh_scoreboard()
		_blue_score_lbl.text = "蜀汉 %d" % int(arena.get("blue_kills"))
		_red_score_lbl.text = "%d 敌军" % int(arena.get("red_kills"))
		if _cam_lock_btn and arena.has_method("is_camera_locked"):
			_cam_lock_btn.text = "锁视角[Y]" if arena.is_camera_locked() else "自由视角[Y]"
		for pip_d in _team_pips:
			var h: HeroUnit = pip_d["hero"]
			var pnl: PanelContainer = pip_d["panel"]
			var badge: HeroPortraitBadge = pip_d["badge"]
			var lbl: Label = pip_d["label"]
			if not is_instance_valid(h):
				continue
			if not h.alive:
				var dead_sec := ceili(maxf(1.0, h.respawn_timer))
				var sig := "D:%d" % dead_sec
				if pip_d["sig"] != sig:
					pip_d["sig"] = sig
					lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
					lbl.add_theme_font_size_override("font_size", 12)
					lbl.text = "%d" % dead_sec
					badge.modulate = Color(0.35, 0.35, 0.40, 0.72)
					pnl.modulate = Color(0.65, 0.55, 0.55, 0.85)
					lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.38))
			else:
				var ult_ready := h.skill_levels[2] > 0 and h.skill_cooldowns[2] <= 0.1
				var sig := "A:%d" % int(ult_ready)
				if pip_d["sig"] != sig:
					pip_d["sig"] = sig
					lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
					lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
					lbl.add_theme_font_size_override("font_size", 9)
					lbl.text = "●" if ult_ready else ""
					badge.modulate = Color.WHITE
					pnl.modulate = Color(1.0, 0.94, 0.65) if ult_ready else Color(0.95, 0.95, 0.98)
					lbl.add_theme_color_override("font_color", Color(0.35, 0.96, 0.48))

	if _player != null and is_instance_valid(_player):
		_update_player_hud()

	_overhead_layer.queue_redraw()


func _update_player_hud() -> void:
	_gold_lbl.text = "%d 金" % _player.gold
	_kda_lbl.text = "%d / %d / %d" % [_player.kills, _player.deaths, _player.assists]
	if _player.level >= 15:
		_hero_lv_lbl.text = "Lv.15 满级"
		_exp_bar.value = _exp_bar.max_value
	else:
		_hero_lv_lbl.text = "Lv.%d" % _player.level
		_exp_bar.max_value = _player.exp_to_next
		_exp_bar.value = _player.exp

	if _buff_lbl:
		var buffs: Array[String] = []
		if _player.blue_buff_timer > 0.0:
			buffs.append("蔚蓝 %ds" % ceili(_player.blue_buff_timer))
		if _player.red_buff_timer > 0.0:
			buffs.append("腥红 %ds" % ceili(_player.red_buff_timer))
		if _player.tyrant_buff_timer > 0.0:
			buffs.append("暴君 %ds" % ceili(_player.tyrant_buff_timer))
		if _player.overlord_buff_timer > 0.0:
			buffs.append("主宰 %ds" % ceili(_player.overlord_buff_timer))
		_buff_lbl.visible = buffs.size() > 0
		if _buff_lbl.visible:
			_buff_lbl.text = " | ".join(buffs)

	_hp_bar.max_value = maxf(1.0, _player.max_hp)
	_hp_bar.value = _player.hp
	var sh_txt := " (+%d盾)" % int(_player.shield) if _player.shield > 1.0 else ""
	_hp_lbl.text = "%d / %d%s" % [int(_player.hp), int(_player.max_hp), sh_txt]

	_mp_bar.max_value = maxf(1.0, _player.max_mana)
	_mp_bar.value = _player.mana
	_mp_lbl.text = "%s: %d / %d" % [_player.hero_def["resource_name"], int(_player.mana), int(_player.max_mana)]

	# 被动指示文本
	match _player.hero_id:
		"liubei":
			_passive_lbl.text = "仁德穿甲: %d层" % _player.liubei_passive_stacks
		"guanyu":
			_passive_lbl.text = "【冲锋姿态!】" if _player.guanyu_is_charged else ("冲锋蓄力: %d%%" % int(_player.guanyu_charge))
		"machao":
			var sp_cnt := int(arena.call("count_machao_spears", _player)) if (arena and arena.has_method("count_machao_spears")) else 0
			_passive_lbl.text = "【雷霆突刺就绪】枪:%d/3" % sp_cnt if _player.machao_lunge_ready else ("银枪:%d/3 | 移速:%.1f" % [sp_cnt, _player.get_effective_move_speed()])
		"zhangfei":
			_passive_lbl.text = "【狂兽降临 %.1fs】" % _player.zhangfei_beast_timer if _player.zhangfei_beast_timer > 0.0 else ("狂意: %d/100" % int(_player.mana))
		"zhugeliang":
			_passive_lbl.text = "法球:%d | 印记:%d/5" % [_player.zhuge_orbs, _player.zhuge_marks]
		"huangzhong":
			_passive_lbl.text = "【重装炮台 %.1fs】" % _player.huangzhong_ult_timer if _player.huangzhong_ult_timer > 0.0 else ("炮手专注: %d/5层" % _player.huangzhong_passive_stacks)
		"daqiao":
			_passive_lbl.text = "川流护佑" + (" · 加速中" if _player.daqiao_speed_timer > 0.0 or _player.daqiao_aura_timer > 0.0 else "")

	# 装备槽与快捷买装（仅在金币或装备变化时刷新，避免每帧分配）
	var eq_sig := ",".join(_player.equipment)
	if eq_sig != _last_equip_sig or _player.gold != _last_gold:
		_last_equip_sig = eq_sig
		_last_gold = _player.gold
		for idx in 6:
			if idx < _player.equipment.size():
				var item := ItemData.get_item(_player.equipment[idx])
				var hint := "%s (%d金)\n%s" % [item["name"], int(item["cost"]), item["desc"]]
				_set_button_icon(_item_slot_btns[idx], BattleIcons.EQUIPMENT_ICONS[item["category"]], hint)
			else:
				_item_slot_btns[idx].icon = null
				_item_slot_btns[idx].tooltip_text = "空装备栏 · 打开商店 [P]"

		var rec := _player.get_recommended_next_items()
		for qi in 2:
			if qi < rec.size() and (_player.equipment.size() < 6 or _player.get_consumed_components(rec[qi]).size() > 0):
				var item := ItemData.get_item(rec[qi])
				_quick_buy_ids[qi] = rec[qi]
				var can := _player.can_buy_item(rec[qi])
				var eff_cost := _player.get_item_effective_cost(rec[qi])
				_quick_buy_btns[qi].visible = true
				_quick_buy_btns[qi].text = "%s (%d)" % [item["name"], eff_cost]
				_quick_buy_btns[qi].disabled = not can
				_quick_buy_btns[qi].modulate = Color(1.0, 0.94, 0.65) if can else Color(0.75, 0.78, 0.85, 0.72)
			else:
				_quick_buy_ids[qi] = ""
				_quick_buy_btns[qi].visible = false
		if _shop_panel.visible:
			_refresh_shop_items()

	# 技能按钮与CD
	var accent: Color = _player.hero_def.get("color", Color(0.32, 0.72, 1.0))
	for i in 3:
		var cd := _player.skill_cooldowns[i]
		var cd_max := _player.get_skill_cd_max(i)
		var rank := _player.skill_levels[i]
		_skill_up_btns[i].visible = _player.can_upgrade_skill(i)
		var charge_str := ""
		var cd_rem := cd
		if _player.hero_id == "zhugeliang" and i == 1:
			charge_str = "x%d" % _player.zhuge_e_charges
			if _player.zhuge_e_charges == 0:
				cd_rem = _player.zhuge_e_recharge
			elif _player.zhuge_e_lock > 0.05:
				cd_rem = _player.zhuge_e_lock
				cd_max = 1.2
			else:
				cd_rem = 0.0
			_skill_btns[i].disabled = not _player.can_cast_skill(i)
		elif _player.hero_id == "machao" and i == 2 and _player.machao_ult_timer > 0.0:
			charge_str = "收%d" % _player.machao_recall_charges
			cd_rem = _player.machao_recall_lock if _player.machao_recall_lock > 0.05 else 0.0
			if cd_rem > 0.0:
				cd_max = 0.16
			_skill_btns[i].disabled = not _player.can_cast_skill(i)
		elif cd > 0.05:
			_skill_btns[i].disabled = true
		else:
			cd_rem = 0.0
			_skill_btns[i].disabled = not _player.can_cast_skill(i)
		_skill_btns[i].set_visual_state(cd_rem, cd_max, charge_str, accent, rank)

	_summoner_btn.disabled = _player.summoner_cd > 0.1
	_summoner_btn.text = "%ds" % ceili(_player.summoner_cd) if _summoner_btn.disabled else ""
	_summoner_btn.icon = null if _summoner_btn.disabled else _summoner_icon
	_recovery_btn.disabled = _player.recovery_cd > 0.1
	_recovery_btn.text = "%ds" % ceili(_player.recovery_cd) if _recovery_btn.disabled else ""
	_recovery_btn.icon = null if _recovery_btn.disabled else BattleIcons.icon("recovery")

	_recall_bar.visible = _player.is_recalling
	if _player.is_recalling:
		_recall_bar.value = 4.0 - _player.recall_timer

	var show_respawn := not _player.alive and not _end_panel.visible
	if show_respawn:
		if not _respawn_panel.visible:
			_respawn_bar.max_value = _player.respawn_timer
		_respawn_bar.value = _respawn_bar.max_value - _player.respawn_timer
		_respawn_lbl.text = "英雄阵亡 · 复活倒计时 %.1f 秒" % maxf(0.0, _player.respawn_timer)
	_respawn_panel.visible = show_respawn


func _draw_overhead_layer() -> void:
	if arena == null:
		return
	var cam := arena.get_viewport().get_camera_3d()
	if cam == null:
		return
	var font := GameState.get_ui_font()
	var vp_rect := _overhead_layer.get_viewport_rect().grow(120.0)

	# 防御塔与水晶血条
	if arena.has_method("get_all_towers"):
		for t in arena.get_all_towers():
			if not is_instance_valid(t) or not t.alive:
				continue
			var wp: Vector3 = t.global_position + Vector3(0.0, 6.9 if t.tier < 3 else 6.0, 0.0)
			if cam.is_position_behind(wp):
				continue
			var sp := cam.unproject_position(wp)
			if not vp_rect.has_point(sp):
				continue
			var w := 88.0 if t.tier == 3 else 68.0
			var pct: float = clampf(t.hp / maxf(1.0, t.max_hp), 0.0, 1.0)
			var col := Color(0.25, 0.72, 1.0) if t.team == GameState.TEAM_BLUE else Color(0.95, 0.28, 0.25)
			_draw_bar(sp - Vector2(w * 0.5, 6), Vector2(w, 8), pct, col)
			if font and t.has_minion_protection and t.team != GameState.TEAM_BLUE:
				_overhead_layer.draw_string(font, sp + Vector2(-24, -10), "护盾减伤", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.85, 0.4))

	# 小兵血条
	if arena.has_method("get_all_minions"):
		for mn in arena.get_all_minions():
			if not is_instance_valid(mn) or not mn.alive or not mn.is_visible_to(GameState.TEAM_BLUE):
				continue
			var wp: Vector3 = mn.global_position + Vector3(0.0, 1.8, 0.0)
			if cam.is_position_behind(wp):
				continue
			var sp := cam.unproject_position(wp)
			if not vp_rect.has_point(sp):
				continue
			var pct: float = clampf(mn.hp / maxf(1.0, mn.max_hp), 0.0, 1.0)
			var col := Color(0.25, 0.72, 1.0) if mn.team == GameState.TEAM_BLUE else Color(0.95, 0.28, 0.25)
			_draw_bar(sp - Vector2(20, 3), Vector2(40, 5), pct, col)

	# 野怪血条
	if arena.has_method("get_jungle_monsters"):
		for jb in arena.get_jungle_monsters():
			if not is_instance_valid(jb) or not jb.alive:
				continue
			var wp: Vector3 = jb.global_position + Vector3(0.0, 2.8 if jb.is_boss() else 2.2, 0.0)
			if cam.is_position_behind(wp):
				continue
			var sp := cam.unproject_position(wp)
			if not vp_rect.has_point(sp):
				continue
			var w := 96.0 if jb.is_boss() else 56.0
			var pct: float = clampf(jb.hp / maxf(1.0, jb.max_hp), 0.0, 1.0)
			_draw_bar(sp - Vector2(w * 0.5, 4), Vector2(w, 7), pct, Color(0.95, 0.68, 0.22))
			if font and (jb.is_boss() or jb.hp < jb.max_hp):
				_overhead_layer.draw_string(font, sp + Vector2(-28, -9), "%s %d" % [jb.unit_name, int(jb.hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.90, 0.55))

	# 英雄王牌血条（等级+姓名+HP+护盾+蓝/怒+状态标签）
	if arena.has_method("get_all_heroes"):
		for h in arena.get_all_heroes():
			if not is_instance_valid(h) or not h.alive or not h.is_visible_to(GameState.TEAM_BLUE):
				continue
			var bar_h := 3.75 if (h.hero_id == "zhangfei" and h.zhangfei_beast_timer > 0.0) else (3.25 if h.hero_id == "guanyu" else 2.95)
			var wp: Vector3 = h.global_position + Vector3(0.0, bar_h, 0.0)
			if cam.is_position_behind(wp):
				continue
			var sp := cam.unproject_position(wp)
			if not vp_rect.has_point(sp):
				continue
			var bw := 84.0
			var top_left := sp - Vector2(bw * 0.5, 10)
			var hp_col := Color(0.20, 0.85, 0.36) if h.is_player else (Color(0.24, 0.68, 1.0) if h.team == GameState.TEAM_BLUE else Color(0.95, 0.24, 0.22))
			var hp_pct: float = clampf(h.hp / maxf(1.0, h.max_hp), 0.0, 1.0)
			_draw_bar(top_left, Vector2(bw, 9), hp_pct, hp_col)
			# 王者荣耀每1000生命值刻度分隔线
			var segs := int(float(h.max_hp) / 1000.0)
			if segs >= 2 and segs <= 16:
				for s in range(1, segs + 1):
					var x_off: float = bw * (float(s) * 1000.0 / float(h.max_hp))
					if x_off < bw * hp_pct:
						_overhead_layer.draw_line(top_left + Vector2(x_off, 0), top_left + Vector2(x_off, 9), Color(0.05, 0.07, 0.10, 0.72), 1.0)

			# 护盾叠层（紧接血量右端延伸，溢出血条则从右端向左覆盖）
			if h.shield > 1.0:
				var sh_w: float = clampf(h.shield / maxf(1.0, h.max_hp), 0.0, 1.0) * bw
				var hp_w: float = bw * hp_pct
				var sh_x: float = minf(hp_w, bw - sh_w)
				_overhead_layer.draw_rect(Rect2(top_left + Vector2(sh_x, 0), Vector2(sh_w, 9)), Color(0.96, 0.94, 0.80, 0.92), true)

			# 蓝条/怒气条
			var mp_pct: float = clampf(h.mana / maxf(1.0, h.max_mana), 0.0, 1.0)
			var mp_col := Color(0.98, 0.55, 0.16) if h.resource_type == "rage" else Color(0.26, 0.62, 1.0)
			_draw_bar(top_left + Vector2(0, 10), Vector2(bw, 4), mp_pct, mp_col)

			# 等级圈与名字
			_overhead_layer.draw_circle(top_left + Vector2(-10, 6), 9.0, Color(0.10, 0.14, 0.22, 0.95))
			_overhead_layer.draw_arc(top_left + Vector2(-10, 6), 9.0, 0.0, TAU, 14, Color(0.92, 0.76, 0.32), 1.4)
			if font:
				_overhead_layer.draw_string(font, top_left + Vector2(-14, 10), "%d" % h.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
				var status_tag := ""
				if h.is_stunned():
					status_tag = " [眩晕]"
				elif h.is_cc_immune():
					status_tag = " [霸体]"
				elif h.is_in_bush and h.team == GameState.TEAM_BLUE:
					var exposed: bool = h.revealed_timer > 0.0 or (arena.has_method("has_ally_vision_in_bush") and arena.has_ally_vision_in_bush(GameState.TEAM_RED, h.current_bush_idx, h.global_position))
					status_tag = " [暴露]" if exposed else " [隐匿]"
				_overhead_layer.draw_string(font, top_left + Vector2(0, -4), "%s%s" % [h.unit_name, status_tag], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.96, 0.78) if h.is_player else Color.WHITE)

	# 伤害飘字
	if font:
		for ft in _floating_texts:
			var wp: Vector3 = ft["pos"]
			if cam.is_position_behind(wp):
				continue
			var sp := cam.unproject_position(wp)
			var progress := float(ft["age"]) / float(ft["dur"])
			var alpha := 1.0 - smoothstep(0.30, 1.0, progress)
			var c: Color = ft["color"]
			c.a = alpha
			var pop := 1.0 + 0.24 * (1.0 - smoothstep(0.0, 0.27, progress))
			var fsz := roundi(16.0 * float(ft["scale"]) * pop)
			var text: String = ft["text"]
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var origin := sp - Vector2(width * 0.5, 0.0)
			_overhead_layer.draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 5, Color(0.08, 0.055, 0.035, alpha))
			_overhead_layer.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, c)


func _draw_bar(pos: Vector2, sz: Vector2, pct: float, col: Color) -> void:
	_overhead_layer.draw_rect(Rect2(pos - Vector2(1, 1), sz + Vector2(2, 2)), Color(0.05, 0.07, 0.10, 0.88), true)
	_overhead_layer.draw_rect(Rect2(pos, Vector2(sz.x * pct, sz.y)), col, true)
