class_name BattleHUD
extends CanvasLayer

const MatchResultPanel := preload("res://scripts/ui/MatchResultPanel.gd")
const BattleIcons := preload("res://scripts/ui/BattleIcons.gd")
const BattleRoster := preload("res://scripts/ui/BattleRoster.gd")
const DeathRecapPanel := preload("res://scripts/ui/DeathRecapPanel.gd")
const TrainingOverlay := preload("res://scripts/ui/TrainingOverlay.gd")

signal skill_pressed(slot: int)
signal skill_released(slot: int)
signal attack_pressed(target_filter: String)
signal summoner_pressed
signal recall_pressed
signal recovery_pressed
signal shop_toggled
signal camera_lock_toggled
signal minimap_pan(world_pos: Vector3)
signal minimap_move(world_pos: Vector3)
signal quick_signal_pressed(sig_type: String)
signal quick_chat_selected(msg: String, tag: String)
signal surrender_requested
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
var _bottom_status_panel: PanelContainer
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
var _active_item_btn: Button
var _gate_btn: Button
var _recovery_bar: ProgressBar
var _summoner_bar: ProgressBar
var _active_item_bar: ProgressBar
var _last_active_item_id: String = ""

# 战术大地图、敌方头像锁敌、死亡复盘、训练营
var _big_map_panel: PanelContainer
var _big_map_widget: MinimapWidget
var _big_map_sig_type: String = "rally"
var _enemy_lock_box: VBoxContainer
var _enemy_lock_slots: Array[Dictionary] = []
var _death_recap: DeathRecapPanel
var _training_overlay: TrainingOverlay
var _recap_shown: bool = false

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
var _shop_scroll: ScrollContainer
var _shop_gold_lbl: Label
var _shop_cards: Dictionary[String, Button] = {}
var _shop_owned_btns: Array[Button] = []

var _scoreboard_panel: PanelContainer
var _scoreboard_roster: BattleRoster
var _scoreboard_difficulty: Label
var _scoreboard_blue_gold: Label
var _scoreboard_red_gold: Label
var _scoreboard_econ_diff: Label
var _scoreboard_boss_lbl: Label
var _scoreboard_economy: ProgressBar
var _recap_toggle_btn: Button

var _pause_panel: PanelContainer
var _respawn_panel: PanelContainer
var _respawn_lbl: Label
var _respawn_bar: ProgressBar
var _end_panel: MatchResultPanel

var _floating_texts: Array[Dictionary] = []
var _recall_bar: ProgressBar
var _recall_lbl: Label
var _last_recall_mode: int = -1
var _aim_hint_lbl: Label
var _buff_lbl: Label
var _bush_lbl: Label
var _last_bush_state: int = -1
var _cancel_zone: PanelContainer
var _cancel_zone_style: StyleBoxFlat
var _cancel_zone_lbl: Label
var _cancel_zone_hovered: bool = false
var _shop_category: String = "推荐"
var _quick_chat_btn: Button
var _quick_chat_panel: PanelContainer
var _surrender_btn: Button
var _audio_btn: Button
var _diff_btn: Button
var _diff_desc_lbl: Label
var _last_gold: int = -1
var _last_gold_lbl_val: int = -1
var _last_lv_val: int = -1
var _last_kda_sig: String = ""
var _last_respawn_tenths: int = -1
var _last_equip_sig: String = ""
var _last_sec_tick: int = -1
var _oh_redraw_accum: float = 0.0
var _last_preorder_id: String = ""
var _last_blue_kills: int = -1
var _last_red_kills: int = -1
var _last_cam_locked: int = -1
var _last_hp_txt: String = ""
var _last_mp_txt: String = ""
var _last_passive_txt: String = ""
var _last_buff_txt: String = ""
var _stats_panel: PanelContainer
var _stats_grid: GridContainer
var _stats_btn: Button
var _target_panel: PanelContainer
var _target_name_lbl: Label
var _target_hp_lbl: Label
var _target_stats_lbl: Label
var _target_items_box: HBoxContainer
var _last_target_sig: String = ""
var _empty_sb: StyleBoxEmpty = null
var _hover_sb: StyleBoxFlat = null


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
	if _big_map_widget:
		_big_map_widget.arena = arena
	if _training_overlay:
		_training_overlay.bind_arena(arena)
	if _player and not _player.stats_changed.is_connected(_on_player_stats_changed):
		_player.stats_changed.connect(_on_player_stats_changed)
	_refresh_hero_static()
	if _shop_grid:
		_populate_shop_items(_shop_category)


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
	_build_stats_panel()
	_build_target_panel()
	_build_big_map_panel()
	_build_enemy_lock_bar()
	_build_overlays()
	_training_overlay = TrainingOverlay.new()
	_training_overlay.position = Vector2(12, 310)
	_root.add_child(_training_overlay)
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
	_strip_panel_chrome(map_clip)
	tl.add_child(map_clip)
	_minimap = MinimapWidget.new()
	_minimap.tooltip_text = "左键拖动切换视角 | 右键点击快速赶路"
	_minimap.minimap_pan.connect(func(wp: Vector3): minimap_pan.emit(wp))
	_minimap.minimap_move.connect(func(wp: Vector3): minimap_move.emit(wp))
	map_clip.add_child(_minimap)
	_minimap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var map_expand_btn := Button.new()
	_set_button_icon(map_expand_btn, "bigmap", "展开全屏战术地图 [T]")
	_strip_btn_chrome(map_expand_btn)
	map_expand_btn.custom_minimum_size = Vector2(28, 28)
	map_expand_btn.add_theme_constant_override("icon_max_width", 20)
	map_expand_btn.pressed.connect(toggle_big_map)
	map_clip.add_child(map_expand_btn)
	map_expand_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	map_expand_btn.offset_left = -30
	map_expand_btn.offset_top = -30
	map_expand_btn.offset_right = -2
	map_expand_btn.offset_bottom = -2

	var gold_row := HBoxContainer.new()
	gold_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	gold_row.add_theme_constant_override("separation", 6)
	tl.add_child(gold_row)

	var shop_btn := Button.new()
	_set_button_icon(shop_btn, "shop", "装备商店 [P]")
	_strip_btn_chrome(shop_btn)
	shop_btn.custom_minimum_size = Vector2(30, 28)
	shop_btn.add_theme_constant_override("icon_max_width", 22)
	shop_btn.pressed.connect(toggle_shop)
	gold_row.add_child(shop_btn)

	var gold_panel := PanelContainer.new()
	gold_panel.custom_minimum_size = Vector2(0, 28)
	_strip_panel_chrome(gold_panel)
	gold_row.add_child(gold_panel)
	var gold_hb := HBoxContainer.new()
	gold_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	gold_hb.add_theme_constant_override("separation", 4)
	gold_panel.add_child(gold_hb)
	var gold_ico := TextureRect.new()
	gold_ico.texture = BattleIcons.icon("gold")
	gold_ico.custom_minimum_size = Vector2(18, 18)
	gold_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gold_hb.add_child(gold_ico)
	_gold_lbl = Label.new()
	_gold_lbl.text = "350"
	_gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gold_lbl.add_theme_font_size_override("font_size", 14)
	_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
	_style_floating_label(_gold_lbl, 3)
	gold_hb.add_child(_gold_lbl)

	# 快捷买装两栏（无宽背景，紧凑图标+价格）
	_quick_buy_box = VBoxContainer.new()
	_quick_buy_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_quick_buy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quick_buy_box.add_theme_constant_override("separation", 2)
	tl.add_child(_quick_buy_box)
	var qb_empty := StyleBoxEmpty.new()
	qb_empty.set_content_margin_all(2)
	var qb_hover := StyleBoxFlat.new()
	qb_hover.bg_color = Color(0.14, 0.22, 0.20, 0.52)
	qb_hover.set_corner_radius_all(6)
	qb_hover.set_content_margin_all(2)
	for i in 2:
		var qb := Button.new()
		qb.flat = true
		qb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		qb.custom_minimum_size = Vector2(0, 28)
		qb.visible = false
		qb.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		qb.expand_icon = false
		qb.add_theme_constant_override("icon_max_width", 26)
		qb.add_theme_constant_override("h_separation", 4)
		qb.add_theme_constant_override("outline_size", 3)
		qb.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.06, 0.94))
		qb.add_theme_font_size_override("font_size", 13)
		qb.add_theme_color_override("font_color", Color("ffd970"))
		qb.add_theme_color_override("font_hover_color", Color("fff0ad"))
		qb.add_theme_color_override("font_disabled_color", Color("d2dad6"))
		qb.add_theme_color_override("icon_disabled_color", Color(0.86, 0.86, 0.88))
		qb.add_theme_stylebox_override("normal", qb_empty)
		qb.add_theme_stylebox_override("disabled", qb_empty)
		qb.add_theme_stylebox_override("focus", qb_empty)
		qb.add_theme_stylebox_override("hover", qb_hover)
		qb.add_theme_stylebox_override("pressed", qb_hover)
		var idx := i
		qb.pressed.connect(func(): _on_quick_buy(idx))
		_quick_buy_box.add_child(qb)
		_quick_buy_btns.append(qb)


func _build_top_center() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -120
	panel.offset_right = 120
	panel.offset_top = 6
	panel.offset_bottom = 32
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip_panel_chrome(panel)
	_root.add_child(panel)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 9)
	panel.add_child(hb)

	_blue_score_lbl = Label.new()
	_blue_score_lbl.text = "0"
	_blue_score_lbl.add_theme_font_size_override("font_size", 16)
	_blue_score_lbl.add_theme_color_override("font_color", Color(0.35, 0.80, 1.0))
	_style_floating_label(_blue_score_lbl, 3)
	hb.add_child(_blue_score_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.text = "00:00"
	_timer_lbl.add_theme_font_size_override("font_size", 14)
	_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
	_style_floating_label(_timer_lbl, 3)
	hb.add_child(_timer_lbl)

	_red_score_lbl = Label.new()
	_red_score_lbl.text = "0"
	_red_score_lbl.add_theme_font_size_override("font_size", 16)
	_red_score_lbl.add_theme_color_override("font_color", Color(1.0, 0.36, 0.34))
	_style_floating_label(_red_score_lbl, 3)
	hb.add_child(_red_score_lbl)

	var score_sep := Label.new()
	score_sep.text = "|"
	score_sep.add_theme_font_size_override("font_size", 12)
	score_sep.add_theme_color_override("font_color", Color(0.75, 0.82, 0.80))
	_style_floating_label(score_sep, 2)
	hb.add_child(score_sep)

	_kda_lbl = Label.new()
	_kda_lbl.text = "0/0/0"
	_kda_lbl.add_theme_font_size_override("font_size", 13)
	_style_floating_label(_kda_lbl, 3)
	hb.add_child(_kda_lbl)

	# 顶部双阵营英雄存活/复活状态栏（紧凑无边框）
	_team_strip_box = HBoxContainer.new()
	_team_strip_box.anchor_left = 0.5
	_team_strip_box.anchor_right = 0.5
	_team_strip_box.offset_left = -150
	_team_strip_box.offset_right = 150
	_team_strip_box.offset_top = 34
	_team_strip_box.offset_bottom = 56
	_team_strip_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_team_strip_box.add_theme_constant_override("separation", 3)
	_team_strip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_team_strip_box)


func _build_top_right() -> void:
	var tr := VBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -380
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
	_fps_lbl.add_theme_font_size_override("font_size", 11)
	_fps_lbl.add_theme_color_override("font_color", Color(0.72, 0.88, 0.72))
	_style_floating_label(_fps_lbl, 2)
	row.add_child(_fps_lbl)

	_cam_lock_btn = Button.new()
	_set_button_icon(_cam_lock_btn, "cam_lock", "视角跟随中 [Y] · 按 [V] 立即回中")
	_strip_btn_chrome(_cam_lock_btn)
	_cam_lock_btn.custom_minimum_size = Vector2(28, 28)
	_cam_lock_btn.add_theme_constant_override("icon_max_width", 22)
	_cam_lock_btn.pressed.connect(func(): camera_lock_toggled.emit())
	row.add_child(_cam_lock_btn)

	var tab_btn := Button.new()
	_set_button_icon(tab_btn, "scoreboard", "战绩 [Tab]")
	_strip_btn_chrome(tab_btn)
	tab_btn.custom_minimum_size = Vector2(28, 28)
	tab_btn.add_theme_constant_override("icon_max_width", 22)
	tab_btn.pressed.connect(toggle_scoreboard)
	row.add_child(tab_btn)

	_audio_btn = Button.new()
	_set_button_icon(_audio_btn, "audio", "")
	_strip_btn_chrome(_audio_btn)
	_audio_btn.custom_minimum_size = Vector2(28, 28)
	_audio_btn.add_theme_constant_override("icon_max_width", 22)
	_refresh_audio_button()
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
	_strip_btn_chrome(pause_btn)
	pause_btn.custom_minimum_size = Vector2(28, 28)
	pause_btn.add_theme_constant_override("icon_max_width", 22)
	pause_btn.pressed.connect(toggle_pause)
	row.add_child(pause_btn)

	# 战术快捷信号（无边框无背景纯图标）
	var sig_row := HBoxContainer.new()
	sig_row.alignment = BoxContainer.ALIGNMENT_END
	sig_row.add_theme_constant_override("separation", 4)
	tr.add_child(sig_row)
	for s_info in [
		["attack", "sig_attack", "请求进攻 [F1]"],
		["retreat", "sig_retreat", "注意撤退 [F2]"],
		["rally", "sig_rally", "请求集合 [F3]"],
		["dragon", "sig_dragon", "集火龙坑"],
		["danger", "sig_danger", "敌人消失"],
	]:
		var sb := Button.new()
		_set_button_icon(sb, s_info[1], s_info[2])
		_strip_btn_chrome(sb)
		sb.custom_minimum_size = Vector2(26, 26)
		sb.add_theme_constant_override("icon_max_width", 20)
		var st: String = s_info[0]
		sb.pressed.connect(func(): quick_signal_pressed.emit(st))
		sig_row.add_child(sb)

	_quick_chat_btn = Button.new()
	_set_button_icon(_quick_chat_btn, "chat", "局内快捷语音短语")
	_strip_btn_chrome(_quick_chat_btn)
	_quick_chat_btn.custom_minimum_size = Vector2(26, 26)
	_quick_chat_btn.add_theme_constant_override("icon_max_width", 20)
	_quick_chat_btn.pressed.connect(func():
		if _quick_chat_panel:
			_quick_chat_panel.visible = not _quick_chat_panel.visible
	)
	sig_row.add_child(_quick_chat_btn)

	_quick_chat_panel = PanelContainer.new()
	_quick_chat_panel.visible = false
	_quick_chat_panel.add_theme_stylebox_override("panel", BattleRoster.surface(Color(0.08, 0.13, 0.12, 0.94), 10, 8, 6))
	tr.add_child(_quick_chat_panel)
	var qc_grid := GridContainer.new()
	qc_grid.columns = 2
	qc_grid.add_theme_constant_override("h_separation", 6)
	qc_grid.add_theme_constant_override("v_separation", 4)
	_quick_chat_panel.add_child(qc_grid)
	for qc_pair in [
		["干得漂亮！", "praise"],
		["等我集合！", "gather"],
		["优先推塔！", "push"],
		["小心草丛！", "bush"],
		["稳住，能赢！", "calm"],
		["请求支援！", "assist"],
	]:
		var qb := Button.new()
		qb.text = String(qc_pair[0])
		qb.custom_minimum_size = Vector2(118, 26)
		qb.add_theme_font_size_override("font_size", 11)
		qb.add_theme_color_override("font_color", Color("e4f4ec"))
		var qmsg: String = qc_pair[0]
		var qtag: String = qc_pair[1]
		qb.pressed.connect(func():
			_quick_chat_panel.visible = false
			quick_chat_selected.emit(qmsg, qtag)
		)
		qc_grid.add_child(qb)

	_kill_feed_box = VBoxContainer.new()
	_kill_feed_box.alignment = BoxContainer.ALIGNMENT_END
	_kill_feed_box.add_theme_constant_override("separation", 3)
	_kill_feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.add_child(_kill_feed_box)


func _get_empty_sb() -> StyleBoxEmpty:
	if _empty_sb == null:
		_empty_sb = StyleBoxEmpty.new()
		_empty_sb.set_content_margin_all(2)
	return _empty_sb


func _get_hover_sb() -> StyleBoxFlat:
	if _hover_sb == null:
		_hover_sb = StyleBoxFlat.new()
		_hover_sb.bg_color = Color(0.16, 0.24, 0.22, 0.36)
		_hover_sb.set_border_width_all(0)
		_hover_sb.set_corner_radius_all(6)
		_hover_sb.set_content_margin_all(2)
	return _hover_sb


func _strip_btn_chrome(btn: Button) -> void:
	if btn == null:
		return
	btn.flat = true
	var esb := _get_empty_sb()
	var hsb := _get_hover_sb()
	btn.add_theme_stylebox_override("normal", esb)
	btn.add_theme_stylebox_override("disabled", esb)
	btn.add_theme_stylebox_override("focus", esb)
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", hsb)
	btn.add_theme_constant_override("outline_size", 3)
	btn.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.06, 0.94))


func _strip_panel_chrome(panel: Control) -> void:
	if panel == null:
		return
	panel.add_theme_stylebox_override("panel", _get_empty_sb())


func _style_floating_label(lbl: Label, out_sz: int = 3) -> void:
	if lbl == null:
		return
	lbl.add_theme_constant_override("outline_size", out_sz)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.06, 0.94))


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


func _add_cooldown_bar(button: Button) -> ProgressBar:
	button.add_theme_color_override("font_disabled_color", Color("d8c9a9"))
	var bar := ProgressBar.new()
	_style_progress(bar, 3, Color("c6a364"))
	bar.visible = false
	button.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 7
	bar.offset_right = -7
	bar.offset_top = -6
	bar.offset_bottom = -3
	return bar


func _update_cooldown(button: Button, bar: ProgressBar, remaining: float) -> void:
	var cooling_down := remaining > 0.1
	if button.disabled != cooling_down:
		button.disabled = cooling_down
		button.alignment = HORIZONTAL_ALIGNMENT_RIGHT if cooling_down else HORIZONTAL_ALIGNMENT_CENTER
		button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT if cooling_down else HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width", 16 if cooling_down else 24)
		bar.visible = cooling_down
	button.text = str(ceili(remaining)) if cooling_down else ""
	if cooling_down:
		bar.value = bar.max_value - remaining


func _build_banners() -> void:
	_aim_hint_lbl = Label.new()
	_aim_hint_lbl.text = "松开释放技能 | 右键或 Esc 取消"
	_aim_hint_lbl.anchor_left = 0.5
	_aim_hint_lbl.anchor_right = 0.5
	_aim_hint_lbl.anchor_top = 1.0
	_aim_hint_lbl.anchor_bottom = 1.0
	_aim_hint_lbl.offset_left = -180
	_aim_hint_lbl.offset_right = 180
	_aim_hint_lbl.offset_top = -64
	_aim_hint_lbl.offset_bottom = -40
	_aim_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aim_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aim_hint_lbl.add_theme_font_size_override("font_size", 14)
	_aim_hint_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.62))
	_style_floating_label(_aim_hint_lbl, 3)
	_aim_hint_lbl.visible = false
	_aim_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_aim_hint_lbl)

	_buff_lbl = Label.new()
	_buff_lbl.anchor_left = 0.5
	_buff_lbl.anchor_right = 0.5
	_buff_lbl.anchor_top = 1.0
	_buff_lbl.anchor_bottom = 1.0
	_buff_lbl.offset_left = -185
	_buff_lbl.offset_right = 175
	_buff_lbl.offset_top = -34
	_buff_lbl.offset_bottom = -14
	_buff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buff_lbl.add_theme_font_size_override("font_size", 12)
	_buff_lbl.add_theme_color_override("font_color", Color(0.72, 0.92, 1.0))
	_style_floating_label(_buff_lbl, 2)
	_buff_lbl.visible = false
	_buff_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_buff_lbl)

	_bush_lbl = Label.new()
	_bush_lbl.anchor_left = 0.5
	_bush_lbl.anchor_right = 0.5
	_bush_lbl.anchor_top = 1.0
	_bush_lbl.anchor_bottom = 1.0
	_bush_lbl.offset_left = -310
	_bush_lbl.offset_right = -190
	_bush_lbl.offset_top = -34
	_bush_lbl.offset_bottom = -14
	_bush_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_bush_lbl.add_theme_font_size_override("font_size", 12)
	_style_floating_label(_bush_lbl, 2)
	_bush_lbl.visible = false
	_bush_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bush_lbl)

	_banner_panel = PanelContainer.new()
	_banner_panel.anchor_left = 0.5
	_banner_panel.anchor_right = 0.5
	_banner_panel.offset_left = -200
	_banner_panel.offset_right = 200
	_banner_panel.offset_top = 58
	_banner_panel.offset_bottom = 84
	_strip_panel_chrome(_banner_panel)
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_banner_panel)

	_banner_lbl = Label.new()
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 14)
	_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	_style_floating_label(_banner_lbl, 4)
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
	_recall_bar.max_value = HeroUnit.RECALL_DURATION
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
	_recall_lbl = rlbl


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
	panel.visible = false
	_bottom_status_panel = panel
	_root.add_child(panel)

	var outer_hb := HBoxContainer.new()
	outer_hb.add_theme_constant_override("separation", 10)
	panel.add_child(outer_hb)

	_hero_badge = HeroPortraitBadge.new()
	_hero_badge.show_border = false
	_hero_badge.custom_minimum_size = Vector2(76, 76)
	_hero_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hero_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	_hero_badge.tooltip_text = "点击回中锁定视角 [Y]"
	_hero_badge.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and arena:
				arena.set("_cam_locked", true)
	)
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

	_stats_btn = Button.new()
	_set_button_icon(_stats_btn, "stats", "查看实时英雄属性 [C]")
	_stats_btn.custom_minimum_size = Vector2(26, 22)
	_stats_btn.add_theme_constant_override("icon_max_width", 16)
	_stats_btn.pressed.connect(toggle_stats_panel)
	top_row.add_child(_stats_btn)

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
	_recovery_bar = _add_cooldown_bar(_recovery_btn)
	_recovery_bar.max_value = HeroUnit.RECOVERY_DURATION

	_summoner_btn = Button.new()
	_summoner_btn.custom_minimum_size = Vector2(62, 34)
	_set_button_icon(_summoner_btn, "flash", "闪现 [F]")
	_summoner_btn.add_theme_font_size_override("font_size", 12)
	_summoner_btn.pressed.connect(func(): summoner_pressed.emit())
	util_row.add_child(_summoner_btn)
	_summoner_bar = _add_cooldown_bar(_summoner_btn)

	_active_item_btn = Button.new()
	_active_item_btn.custom_minimum_size = Vector2(46, 34)
	_active_item_btn.visible = false
	_active_item_btn.expand_icon = true
	_active_item_btn.add_theme_constant_override("icon_max_width", 22)
	_active_item_btn.add_theme_font_size_override("font_size", 11)
	_active_item_btn.pressed.connect(func():
		if _player:
			_player.use_active_item()
	)
	util_row.add_child(_active_item_btn)
	_active_item_bar = _add_cooldown_bar(_active_item_btn)

	_gate_btn = Button.new()
	_gate_btn.custom_minimum_size = Vector2(36, 34)
	_gate_btn.visible = false
	_set_button_icon(_gate_btn, "portal", "沧海传送 [G] · 点击或按G前往大乔法阵")
	_gate_btn.pressed.connect(func():
		if _player:
			_player.use_daqiao_gate()
	)
	util_row.add_child(_gate_btn)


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
	_atk_btn.button_down.connect(func(): attack_pressed.emit("smart"))
	br.add_child(_atk_btn)

	_minion_btn = SkillWheelButton.new()
	_minion_btn.illustration = BattleIcons.icon("minion")
	_minion_btn.tooltip_text = "补刀 [N]"
	_minion_btn.position = Vector2(162, 196)
	_minion_btn.size = Vector2(60, 60)
	_minion_btn.set_visual_state(0.0, 1.0, "", Color(0.32, 0.80, 0.48))
	_minion_btn.button_down.connect(func(): attack_pressed.emit("minion"))
	br.add_child(_minion_btn)

	_tower_btn = SkillWheelButton.new()
	_tower_btn.illustration = BattleIcons.icon("tower")
	_tower_btn.tooltip_text = "推塔 [M]"
	_tower_btn.position = Vector2(268, 82)
	_tower_btn.size = Vector2(60, 60)
	_tower_btn.set_visual_state(0.0, 1.0, "", Color(0.96, 0.72, 0.24))
	_tower_btn.button_down.connect(func(): attack_pressed.emit("tower"))
	br.add_child(_tower_btn)

	var wheel_center := _atk_btn.position + _atk_btn.size * 0.5
	var arc_radius := 166.0
	var skill_size := Vector2(76, 76)
	var arc_angles_deg: Array[float] = [0.0, 39.0, 78.0] # Q / E / R 围绕普攻轮盘等间距圆弧分布
	var keys := ["Q", "E", "R"]
	for i in 3:
		var rad := deg_to_rad(arc_angles_deg[i])
		var center := wheel_center - Vector2(cos(rad), sin(rad)) * arc_radius
		var pos := center - skill_size * 0.5
		var sbtn := SkillWheelButton.new()
		sbtn.position = pos
		sbtn.size = skill_size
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
		up_btn.position = pos + Vector2(-18, -10)
		up_btn.size = Vector2(26, 22)
		up_btn.add_theme_font_size_override("font_size", 14)
		up_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.30))
		_strip_btn_chrome(up_btn)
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

	# 拖动取消施法热区
	_cancel_zone = PanelContainer.new()
	_cancel_zone.position = Vector2(204, -52)
	_cancel_zone.size = Vector2(142, 36)
	_cancel_zone.visible = false
	_cancel_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cancel_zone_style = StyleBoxFlat.new()
	_cancel_zone_style.bg_color = Color(0.45, 0.14, 0.14, 0.88)
	_cancel_zone_style.set_border_width_all(1)
	_cancel_zone_style.border_color = Color(0.95, 0.40, 0.36)
	_cancel_zone_style.set_corner_radius_all(16)
	_cancel_zone.add_theme_stylebox_override("panel", _cancel_zone_style)
	br.add_child(_cancel_zone)

	_cancel_zone_lbl = Label.new()
	_cancel_zone_lbl.text = "拖至此取消施法"
	_cancel_zone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cancel_zone_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cancel_zone_lbl.add_theme_font_size_override("font_size", 13)
	_cancel_zone_lbl.add_theme_color_override("font_color", Color("ffdcd8"))
	_cancel_zone_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cancel_zone.add_child(_cancel_zone_lbl)


func _build_shop_panel() -> void:
	_shop_panel = PanelContainer.new()
	_shop_panel.anchor_left = 0.5
	_shop_panel.anchor_right = 0.5
	_shop_panel.anchor_top = 0.5
	_shop_panel.anchor_bottom = 0.5
	_shop_panel.offset_left = -356
	_shop_panel.offset_right = 356
	_shop_panel.offset_top = -295
	_shop_panel.offset_bottom = 295
	_shop_panel.visible = false
	var surface := GameState.get_ui_theme().get_stylebox("panel", "PanelContainer").duplicate() as StyleBoxFlat
	surface.bg_color = Color("121e1b")
	surface.set_corner_radius_all(22)
	surface.set_content_margin_all(14)
	surface.content_margin_left = 18
	surface.content_margin_right = 18
	surface.shadow_size = 8
	_shop_panel.add_theme_stylebox_override("panel", surface)
	_root.add_child(_shop_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_shop_panel.add_child(vb)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	vb.add_child(header)
	var title := Label.new()
	title.text = "装备商店"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("f5ecd8"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_shop_gold_lbl = Label.new()
	_shop_gold_lbl.add_theme_font_size_override("font_size", 16)
	_shop_gold_lbl.add_theme_color_override("font_color", Color("f3d58f"))
	header.add_child(_shop_gold_lbl)

	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.tooltip_text = "关闭商店 [P]"
	close_btn.custom_minimum_size = Vector2(36, 36)
	close_btn.add_theme_font_size_override("font_size", 20)
	close_btn.pressed.connect(toggle_shop)
	header.add_child(close_btn)

	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 5)
	vb.add_child(cat_row)
	var tabs := ButtonGroup.new()
	for cat in ["推荐", "全部", "散件", "打野", "游走", "移动", "攻击", "法术", "防御"]:
		var cb := Button.new()
		cb.text = "成装" if cat == "全部" else cat
		cb.icon = BattleIcons.icon("golden_orb" if cat == "推荐" else ("shop" if cat == "全部" else BattleIcons.EQUIPMENT_ICONS[cat]))
		cb.expand_icon = true
		cb.add_theme_constant_override("icon_max_width", 16)
		cb.add_theme_font_size_override("font_size", 12)
		cb.custom_minimum_size.y = 32
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.toggle_mode = true
		cb.button_group = tabs
		cb.button_pressed = cat == _shop_category
		cb.toggled.connect(func(active: bool):
			if active:
				_populate_shop_items(cat)
		)
		cat_row.add_child(cb)

	_shop_scroll = ScrollContainer.new()
	_shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_shop_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_shop_scroll)

	_shop_grid = GridContainer.new()
	_shop_grid.columns = 5
	_shop_grid.add_theme_constant_override("h_separation", 8)
	_shop_grid.add_theme_constant_override("v_separation", 8)
	_shop_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_scroll.add_child(_shop_grid)

	var owned_lbl := Label.new()
	owned_lbl.text = "装备栏 · 点击出售"
	owned_lbl.add_theme_font_size_override("font_size", 13)
	owned_lbl.add_theme_color_override("font_color", Color("b2beb3"))
	vb.add_child(owned_lbl)

	var owned_row := HBoxContainer.new()
	owned_row.add_theme_constant_override("separation", 8)
	vb.add_child(owned_row)
	for slot in 6:
		var sb := Button.new()
		sb.custom_minimum_size = Vector2(0, 38)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.expand_icon = true
		sb.add_theme_constant_override("icon_max_width", 25)
		sb.add_theme_font_size_override("font_size", 13)
		sb.pressed.connect(func():
			if _player.sell_item(slot):
				_update_player_hud()
		)
		owned_row.add_child(sb)
		_shop_owned_btns.append(sb)

	_populate_shop_items(_shop_category)


func _build_scoreboard_panel() -> void:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_scoreboard_panel = PanelContainer.new()
	_scoreboard_panel.visible = false
	var surface := BattleRoster.surface(Color("121e1b"), 22, 20, 16)
	surface.shadow_size = 8
	surface.shadow_color = Color(0, 0, 0, 0.55)
	_scoreboard_panel.add_theme_stylebox_override("panel", surface)
	center.add_child(_scoreboard_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_scoreboard_panel.add_child(vb)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	vb.add_child(header)
	var title := BattleRoster.caption_label("实时战绩", 22, BattleRoster.IVORY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_scoreboard_difficulty = BattleRoster.caption_label("", 13, BattleRoster.MUTED)
	header.add_child(_scoreboard_difficulty)
	var close_b := Button.new()
	close_b.text = "×"
	close_b.tooltip_text = "关闭战绩 [Tab]"
	close_b.custom_minimum_size = Vector2(36, 36)
	close_b.add_theme_font_size_override("font_size", 20)
	close_b.pressed.connect(toggle_scoreboard)
	header.add_child(close_b)

	var economy := VBoxContainer.new()
	economy.add_theme_constant_override("separation", 4)
	vb.add_child(economy)
	var gold := HBoxContainer.new()
	economy.add_child(gold)
	_scoreboard_blue_gold = BattleRoster.caption_label("", 15, BattleRoster.BLUE)
	_scoreboard_blue_gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_scoreboard_blue_gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold.add_child(_scoreboard_blue_gold)
	_scoreboard_econ_diff = BattleRoster.caption_label("总经济", 12, BattleRoster.MUTED)
	gold.add_child(_scoreboard_econ_diff)
	_scoreboard_red_gold = BattleRoster.caption_label("", 15, BattleRoster.RED)
	_scoreboard_red_gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_scoreboard_red_gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold.add_child(_scoreboard_red_gold)
	_scoreboard_economy = ProgressBar.new()
	_style_progress(_scoreboard_economy, 6, Color("649fae"))
	_scoreboard_economy.get_theme_stylebox("background").bg_color = Color("af6d60")
	_scoreboard_economy.mouse_filter = Control.MOUSE_FILTER_PASS
	economy.add_child(_scoreboard_economy)

	_scoreboard_boss_lbl = BattleRoster.caption_label("", 12, BattleRoster.GOLD)
	_scoreboard_boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	economy.add_child(_scoreboard_boss_lbl)

	_scoreboard_roster = BattleRoster.new()
	vb.add_child(_scoreboard_roster)


func _build_big_map_panel() -> void:
	_big_map_panel = PanelContainer.new()
	_big_map_panel.anchor_left = 0.5
	_big_map_panel.anchor_right = 0.5
	_big_map_panel.anchor_top = 0.5
	_big_map_panel.anchor_bottom = 0.5
	_big_map_panel.offset_left = -240
	_big_map_panel.offset_right = 240
	_big_map_panel.offset_top = -270
	_big_map_panel.offset_bottom = 270
	_big_map_panel.visible = false
	_root.add_child(_big_map_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_big_map_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var ttl := Label.new()
	ttl.text = "战术全景地图（左键发信号 · 右键寻路）"
	ttl.add_theme_font_size_override("font_size", 15)
	ttl.add_theme_color_override("font_color", Color("e6c180"))
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(ttl)
	var cb := Button.new()
	cb.text = "×"
	cb.custom_minimum_size = Vector2(30, 28)
	cb.pressed.connect(toggle_big_map)
	hdr.add_child(cb)

	var sig_bar := HBoxContainer.new()
	sig_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	sig_bar.add_theme_constant_override("separation", 6)
	vb.add_child(sig_bar)
	var sig_grp := ButtonGroup.new()
	for sinfo in [["rally", "集合"], ["attack", "进攻"], ["retreat", "撤退"], ["dragon", "打龙"], ["danger", "敌人消失"]]:
		var b := Button.new()
		b.text = sinfo[1]
		b.toggle_mode = true
		b.button_group = sig_grp
		b.button_pressed = sinfo[0] == _big_map_sig_type
		b.add_theme_font_size_override("font_size", 12)
		var st: String = sinfo[0]
		b.pressed.connect(func(): _big_map_sig_type = st)
		sig_bar.add_child(b)

	var clip := Panel.new()
	clip.custom_minimum_size = Vector2(440, 420)
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(clip)
	_big_map_widget = MinimapWidget.new()
	_big_map_widget.ping_on_left_click = true
	_big_map_widget.minimap_signal.connect(func(wp: Vector3):
		if arena and arena.has_method("send_signal_at_pos"):
			arena.call("send_signal_at_pos", _big_map_sig_type, wp)
		_big_map_widget.add_ping(wp, Color(0.42, 0.90, 1.0))
	)
	_big_map_widget.minimap_move.connect(func(wp: Vector3): minimap_move.emit(wp))
	clip.add_child(_big_map_widget)
	_big_map_widget.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_enemy_lock_bar() -> void:
	_enemy_lock_box = VBoxContainer.new()
	_enemy_lock_box.anchor_left = 1.0
	_enemy_lock_box.anchor_right = 1.0
	_enemy_lock_box.anchor_top = 0.5
	_enemy_lock_box.anchor_bottom = 0.5
	_enemy_lock_box.offset_left = -74
	_enemy_lock_box.offset_right = -12
	_enemy_lock_box.offset_top = -140
	_enemy_lock_box.offset_bottom = 60
	_enemy_lock_box.add_theme_constant_override("separation", 6)
	_enemy_lock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_enemy_lock_box)


func toggle_big_map() -> void:
	if _big_map_panel:
		_big_map_panel.visible = not _big_map_panel.visible


func close_big_map() -> bool:
	if _big_map_panel and _big_map_panel.visible:
		_big_map_panel.visible = false
		return true
	return false


func _build_overlays() -> void:
	# 复活提示
	var death_overlay := VBoxContainer.new()
	death_overlay.anchor_left = 0.5
	death_overlay.anchor_right = 0.5
	death_overlay.offset_left = -198
	death_overlay.offset_right = 198
	death_overlay.offset_top = 148
	death_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_overlay.add_theme_constant_override("separation", 10)
	_root.add_child(death_overlay)

	_respawn_panel = PanelContainer.new()
	_respawn_panel.custom_minimum_size = Vector2(280, 56)
	_respawn_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_respawn_panel.visible = false
	_respawn_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_respawn_panel.add_theme_stylebox_override("panel", BattleRoster.surface(Color("14211ef7"), 15, 14, 7))
	death_overlay.add_child(_respawn_panel)
	var respawn_content := VBoxContainer.new()
	respawn_content.add_theme_constant_override("separation", 4)
	respawn_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_respawn_panel.add_child(respawn_content)
	_respawn_lbl = Label.new()
	_respawn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_respawn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_respawn_lbl.add_theme_font_size_override("font_size", 18)
	_respawn_lbl.add_theme_color_override("font_color", Color("f2c1a4"))
	respawn_content.add_child(_respawn_lbl)
	_respawn_bar = ProgressBar.new()
	_style_progress(_respawn_bar, 5, Color("d89b78"))
	respawn_content.add_child(_respawn_bar)
	var spectate_lbl := Label.new()
	spectate_lbl.text = "可点击上方队友头像或 [T] 大地图观战"
	spectate_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spectate_lbl.add_theme_font_size_override("font_size", 11)
	spectate_lbl.add_theme_color_override("font_color", Color("a6bcb3"))
	respawn_content.add_child(spectate_lbl)

	_recap_toggle_btn = Button.new()
	_recap_toggle_btn.text = "阵亡回顾 开关"
	_recap_toggle_btn.custom_minimum_size = Vector2(120, 22)
	_recap_toggle_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_recap_toggle_btn.add_theme_font_size_override("font_size", 11)
	_recap_toggle_btn.pressed.connect(func():
		if _death_recap:
			_death_recap.visible = not _death_recap.visible
	)
	respawn_content.add_child(_recap_toggle_btn)

	_death_recap = DeathRecapPanel.new()
	death_overlay.add_child(_death_recap)

	# 暂停与进阶操作设置菜单
	_pause_panel = PanelContainer.new()
	_pause_panel.anchor_left = 0.5
	_pause_panel.anchor_right = 0.5
	_pause_panel.anchor_top = 0.5
	_pause_panel.anchor_bottom = 0.5
	_pause_panel.offset_left = -265
	_pause_panel.offset_right = 265
	_pause_panel.offset_top = -318
	_pause_panel.offset_bottom = 318
	_pause_panel.visible = false
	_root.add_child(_pause_panel)

	var pvb := VBoxContainer.new()
	pvb.alignment = BoxContainer.ALIGNMENT_CENTER
	pvb.add_theme_constant_override("separation", 6)
	_pause_panel.add_child(pvb)

	var ptitle := Label.new()
	ptitle.text = "演武暂停与战斗设置"
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.add_theme_font_size_override("font_size", 21)
	ptitle.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	pvb.add_child(ptitle)

	var help_lbl := Label.new()
	help_lbl.text = "WASD/右键移动 | 空格/J 普攻 | N补刀 M推塔 | Z主动装 G传送\nQ/E/R 技能 | F召唤 | B回城 H恢复 | P商店 C属性 T大地图 Y锁视角"
	help_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_lbl.add_theme_font_size_override("font_size", 12)
	pvb.add_child(help_lbl)

	_diff_btn = Button.new()
	_diff_btn.pressed.connect(func():
		GameState.cycle_ai_difficulty()
		GameState.save_data()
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

	var set_grid := GridContainer.new()
	set_grid.columns = 2
	set_grid.add_theme_constant_override("h_separation", 8)
	set_grid.add_theme_constant_override("v_separation", 6)
	pvb.add_child(set_grid)

	var tp_names := {"lowest_pct": "百分比最低", "lowest_hp": "绝对血量少", "nearest": "最近单位"}
	var s_prio := Button.new()
	s_prio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_prio.text = "锁敌: %s" % tp_names.get(GameState.target_priority, "百分比最低")
	s_prio.pressed.connect(func():
		var order := ["lowest_pct", "lowest_hp", "nearest"]
		GameState.target_priority = order[(order.find(GameState.target_priority) + 1) % order.size()]
		s_prio.text = "锁敌: %s" % tp_names[GameState.target_priority]
		GameState.save_data()
	)
	set_grid.add_child(s_prio)

	var s_cast := Button.new()
	s_cast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_cast.text = "施法: %s" % ("指示器松手" if GameState.cast_mode == "release" else "智能秒放")
	s_cast.pressed.connect(func():
		GameState.cast_mode = "quick" if GameState.cast_mode == "release" else "release"
		s_cast.text = "施法: %s" % ("指示器松手" if GameState.cast_mode == "release" else "智能秒放")
		GameState.save_data()
	)
	set_grid.add_child(s_cast)

	var s_aa := Button.new()
	s_aa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_aa.text = "自动连招普攻: %s" % ("开" if GameState.auto_attack_enabled else "关")
	s_aa.pressed.connect(func():
		GameState.auto_attack_enabled = not GameState.auto_attack_enabled
		s_aa.text = "自动连招普攻: %s" % ("开" if GameState.auto_attack_enabled else "关")
		GameState.save_data()
	)
	set_grid.add_child(s_aa)

	var s_fog := Button.new()
	s_fog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_fog.text = "战争迷雾: %s" % ("开启" if GameState.show_fog_of_war else "关闭")
	s_fog.pressed.connect(func():
		GameState.show_fog_of_war = not GameState.show_fog_of_war
		s_fog.text = "战争迷雾: %s" % ("开启" if GameState.show_fog_of_war else "关闭")
		GameState.save_data()
	)
	set_grid.add_child(s_fog)

	var s_port := Button.new()
	s_port.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_port.text = "头像锁敌: %s" % ("开启" if GameState.hero_portrait_lock_enabled else "关闭")
	s_port.pressed.connect(func():
		GameState.hero_portrait_lock_enabled = not GameState.hero_portrait_lock_enabled
		s_port.text = "头像锁敌: %s" % ("开启" if GameState.hero_portrait_lock_enabled else "关闭")
		GameState.save_data()
	)
	set_grid.add_child(s_port)

	var s_auto_btn := Button.new()
	s_auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_auto_btn.text = "自动加点: %s" % ("开" if GameState.auto_level_skills else "关")
	s_auto_btn.pressed.connect(func():
		GameState.auto_level_skills = not GameState.auto_level_skills
		s_auto_btn.text = "自动加点: %s" % ("开" if GameState.auto_level_skills else "关")
		GameState.save_data()
	)
	set_grid.add_child(s_auto_btn)

	var s_bgm_btn := Button.new()
	s_bgm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_bgm_btn.text = "背景战歌: %s" % ("开" if GameState.bgm_enabled else "关")
	s_bgm_btn.pressed.connect(func():
		GameState.bgm_enabled = not GameState.bgm_enabled
		s_bgm_btn.text = "背景战歌: %s" % ("开" if GameState.bgm_enabled else "关")
		GameState.save_data()
		AudioSynth.sync_bgm_state()
	)
	set_grid.add_child(s_bgm_btn)

	var s_sfx_btn := Button.new()
	s_sfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_sfx_btn.text = "全局音效: %s" % ("开" if GameState.audio_enabled else "关")
	s_sfx_btn.pressed.connect(func():
		GameState.audio_enabled = not GameState.audio_enabled
		s_sfx_btn.text = "全局音效: %s" % ("开" if GameState.audio_enabled else "关")
		if _audio_btn:
			_refresh_audio_button()
		GameState.save_data()
		AudioSynth.sync_bgm_state()
	)
	set_grid.add_child(s_sfx_btn)

	var s_fps_btn := Button.new()
	s_fps_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_fps_btn.text = "帧率: %s" % GameState.get_target_fps_label()
	s_fps_btn.pressed.connect(func():
		GameState.cycle_target_fps()
		s_fps_btn.text = "帧率: %s" % GameState.get_target_fps_label()
	)
	set_grid.add_child(s_fps_btn)

	var s_vsync_btn := Button.new()
	s_vsync_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_vsync_btn.text = "垂直同步: %s" % ("开" if GameState.vsync_enabled else "关")
	s_vsync_btn.pressed.connect(func():
		GameState.vsync_enabled = not GameState.vsync_enabled
		GameState.apply_performance_settings()
		s_vsync_btn.text = "垂直同步: %s" % ("开" if GameState.vsync_enabled else "关")
		GameState.save_data()
	)
	set_grid.add_child(s_vsync_btn)

	var s_gfx_btn := Button.new()
	s_gfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_gfx_btn.text = "画质: %s" % GameState.get_graphics_quality_label()
	s_gfx_btn.pressed.connect(func():
		GameState.cycle_graphics_quality()
		s_gfx_btn.text = "画质: %s" % GameState.get_graphics_quality_label()
		if arena and arena.has_method("apply_graphics_settings"):
			arena.call("apply_graphics_settings")
	)
	set_grid.add_child(s_gfx_btn)

	var s_shake_btn := Button.new()
	s_shake_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_shake_btn.text = "震屏特效: %s" % ("开" if GameState.camera_shake_enabled else "关")
	s_shake_btn.pressed.connect(func():
		GameState.camera_shake_enabled = not GameState.camera_shake_enabled
		s_shake_btn.text = "震屏特效: %s" % ("开" if GameState.camera_shake_enabled else "关")
		GameState.save_data()
	)
	set_grid.add_child(s_shake_btn)

	var resume_btn := Button.new()
	resume_btn.text = "继续对战"
	resume_btn.pressed.connect(toggle_pause)
	pvb.add_child(resume_btn)

	_surrender_btn = Button.new()
	_surrender_btn.text = "发起投降"
	_surrender_btn.add_theme_color_override("font_color", Color("f4a698"))
	_surrender_btn.pressed.connect(func():
		_pause_panel.visible = false
		get_tree().paused = false
		surrender_requested.emit()
	)
	pvb.add_child(_surrender_btn)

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
	_summoner_btn.icon = BattleIcons.icon(sk["id"])
	_summoner_btn.tooltip_text = "%s [F]\n%s" % [sk["name"], sk["desc"]]
	_summoner_bar.max_value = float(sk["cd"])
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
				pip.custom_minimum_size = Vector2(24, 22)
				pip.mouse_filter = Control.MOUSE_FILTER_STOP if h.team == GameState.TEAM_BLUE else Control.MOUSE_FILTER_IGNORE
				if h.team == GameState.TEAM_BLUE:
					pip.tooltip_text = "点击切换视角至 %s" % h.unit_name
					var target_h: HeroUnit = h
					pip.gui_input.connect(func(ev: InputEvent):
						if ev is InputEventMouseButton:
							var mb := ev as InputEventMouseButton
							if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and is_instance_valid(target_h):
								minimap_pan.emit(target_h.global_position)
								pip.accept_event()
					)
				var box := Control.new()
				box.custom_minimum_size = Vector2(20, 20)
				box.mouse_filter = Control.MOUSE_FILTER_IGNORE
				pip.add_child(box)
				var badge := HeroPortraitBadge.new()
				badge.show_border = false
				badge.custom_minimum_size = Vector2(18, 18)
				badge.position = Vector2(1, 1)
				badge.setup(h.hero_id, h.team)
				box.add_child(badge)
				var lbl := Label.new()
				lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
				lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				lbl.add_theme_font_size_override("font_size", 10)
				lbl.text = ""
				lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				box.add_child(lbl)
				_team_strip_box.add_child(pip)
				_team_pips.append({"hero": h, "panel": pip, "badge": badge, "label": lbl, "sig": ""})
			if t_id == GameState.TEAM_BLUE:
				var sp := Control.new()
				sp.custom_minimum_size = Vector2(10, 1)
				sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_team_strip_box.add_child(sp)

	_clear_children(_enemy_lock_box)
	_enemy_lock_slots.clear()
	if arena and arena.has_method("get_all_heroes"):
		for h in arena.get_all_heroes():
			if h.team != GameState.TEAM_RED:
				continue
			var lbtn := Button.new()
			_strip_btn_chrome(lbtn)
			lbtn.custom_minimum_size = Vector2(42, 42)
			lbtn.tooltip_text = "点击锁定敌将：%s" % h.unit_name
			lbtn.visible = false
			var target_enemy: HeroUnit = h
			lbtn.pressed.connect(func():
				if arena and arena.has_method("set_locked_target"):
					arena.call("set_locked_target", target_enemy)
			)
			var bdg := HeroPortraitBadge.new()
			bdg.show_border = false
			bdg.custom_minimum_size = Vector2(38, 38)
			bdg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bdg.setup(h.hero_id, h.team)
			lbtn.add_child(bdg)
			bdg.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			bdg.offset_left = -19
			bdg.offset_top = -19
			bdg.offset_right = 19
			bdg.offset_bottom = 19
			_enemy_lock_box.add_child(lbtn)
			_enemy_lock_slots.append({"hero": h, "btn": lbtn, "badge": bdg})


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
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", col)
	_style_floating_label(lbl, 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kill_feed_box.add_child(lbl)
	if _kill_feed_box.get_child_count() > 3:
		_kill_feed_box.get_child(0).queue_free()
	get_tree().create_timer(4.2, false).timeout.connect(func():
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
	var font := GameState.get_ui_font()
	var base_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x if font else float(text.length()) * 9.0
	_floating_texts.append({
		"pos": pos,
		"text": text,
		"base_w": base_w,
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
	if _cancel_zone:
		_cancel_zone.visible = show_hint
		if not show_hint and _cancel_zone_hovered:
			_cancel_zone_hovered = false
			_cancel_zone_style.bg_color = Color(0.45, 0.14, 0.14, 0.88)
			_cancel_zone_lbl.text = "拖至此取消施法"


func is_cursor_in_cancel_zone() -> bool:
	if _cancel_zone == null or not _cancel_zone.visible:
		return false
	var vp := _cancel_zone.get_viewport()
	if vp == null:
		return false
	return _cancel_zone.get_global_rect().grow(10.0).has_point(vp.get_mouse_position())


func _refresh_pause_diff_ui() -> void:
	var cfg := GameState.get_ai_difficulty_config()
	if _diff_btn:
		_diff_btn.text = "电脑难度: %s (点击切换)" % cfg["name"]
	if _diff_desc_lbl:
		_diff_desc_lbl.text = String(cfg["desc"])
	if _surrender_btn:
		if arena != null and bool(arena.get("is_training")):
			_surrender_btn.visible = false
		else:
			_surrender_btn.visible = true
			var threshold: float = 180.0 if (arena != null and bool(arena.get("is_1v1"))) else 360.0
			var mt: float = float(arena.get("match_time")) if arena != null else 0.0
			if mt >= threshold:
				_surrender_btn.disabled = false
				_surrender_btn.text = "发起投降 (认输结算)"
			else:
				var rem := ceili(threshold - mt)
				_surrender_btn.disabled = true
				_surrender_btn.text = "发起投降 (%d:%02d 后解锁)" % [rem / 60, rem % 60]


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


func _build_stats_panel() -> void:
	_stats_panel = PanelContainer.new()
	_stats_panel.anchor_left = 0.5
	_stats_panel.anchor_right = 0.5
	_stats_panel.anchor_top = 1.0
	_stats_panel.anchor_bottom = 1.0
	_stats_panel.offset_left = -310
	_stats_panel.offset_right = 20
	_stats_panel.offset_top = -202
	_stats_panel.offset_bottom = -24
	_stats_panel.visible = false
	_root.add_child(_stats_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_stats_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "英雄实时属性 [C]"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var close_b := Button.new()
	close_b.text = "×"
	close_b.custom_minimum_size = Vector2(24, 22)
	close_b.pressed.connect(toggle_stats_panel)
	hdr.add_child(close_b)

	_stats_grid = GridContainer.new()
	_stats_grid.columns = 2
	_stats_grid.add_theme_constant_override("h_separation", 18)
	_stats_grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(_stats_grid)


func toggle_stats_panel() -> void:
	_stats_panel.visible = not _stats_panel.visible
	if _stats_panel.visible:
		_refresh_stats_panel()


func _on_player_stats_changed() -> void:
	if _stats_panel and _stats_panel.visible:
		_refresh_stats_panel()


func _refresh_stats_panel() -> void:
	if _player == null or _stats_grid == null:
		return
	_clear_children(_stats_grid)
	var entries := [
		["物理攻击", "%d" % int(round(_player.ad)), Color("f4c48a")],
		["法术强度", "%d" % int(round(_player.ap)), Color("7ed6ff")],
		["物理防御", "%d" % int(round(_player.armor)), Color("c5d4c2")],
		["法术防御", "%d" % int(round(_player.mr)), Color("b6c4e8")],
		["攻击速度", "%.2f /s" % _player.attack_speed, Color("f4df9a")],
		["暴击/暴伤", "%d%% / %d%%" % [int(round(_player.crit_chance * 100.0)), int(round(_player.crit_dmg * 100.0))], Color("ffba70")],
		["冷却缩减", "%d%%" % int(round(_player.cdr * 100.0)), Color("87e5da")],
		["移动速度", "%.2f" % _player.get_effective_move_speed(), Color("9be59f")],
		["物理穿透", "%d + %d%%" % [int(round(_player.armor_pen)), int(round(_player.armor_pen_pct * 100.0))], Color("f0a080")],
		["法术穿透", "%d + %d%%" % [int(round(_player.magic_pen)), int(round(_player.magic_pen_pct * 100.0))], Color("c0a4ff")],
		["双吸血", "%d%% / %d%%" % [int(round(_player.life_steal * 100.0)), int(round(_player.spell_vamp * 100.0))], Color("ff92a8")],
		["控制韧性", "%d%%" % int(round(_player.tenacity * 100.0)), Color("d8cfb8")],
	]
	for e in entries:
		var lbl := Label.new()
		lbl.text = "%s: %s" % [e[0], e[1]]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", e[2])
		_stats_grid.add_child(lbl)


func _build_target_panel() -> void:
	_target_panel = PanelContainer.new()
	_target_panel.position = Vector2(202, 12)
	_target_panel.custom_minimum_size = Vector2(220, 0)
	_strip_panel_chrome(_target_panel)
	_target_panel.visible = false
	_target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_target_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_panel.add_child(vb)

	_target_name_lbl = Label.new()
	_target_name_lbl.add_theme_font_size_override("font_size", 13)
	_target_name_lbl.add_theme_color_override("font_color", Color("ff9e8a"))
	_style_floating_label(_target_name_lbl, 2)
	_target_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_target_name_lbl)

	_target_hp_lbl = Label.new()
	_target_hp_lbl.add_theme_font_size_override("font_size", 11)
	_target_hp_lbl.add_theme_color_override("font_color", Color("f2ebd9"))
	_style_floating_label(_target_hp_lbl, 2)
	_target_hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_target_hp_lbl)

	_target_stats_lbl = Label.new()
	_target_stats_lbl.add_theme_font_size_override("font_size", 11)
	_target_stats_lbl.add_theme_color_override("font_color", Color("b8cbc4"))
	_style_floating_label(_target_stats_lbl, 2)
	_target_stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_target_stats_lbl)

	_target_items_box = HBoxContainer.new()
	_target_items_box.add_theme_constant_override("separation", 3)
	_target_items_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_target_items_box)


func _update_target_panel() -> void:
	if _target_panel == null or arena == null or not arena.has_method("get_inspected_target"):
		return
	var tgt: UnitBase = arena.call("get_inspected_target")
	if tgt == null or not is_instance_valid(tgt) or not tgt.alive:
		if _target_panel.visible:
			_target_panel.visible = false
			_last_target_sig = ""
		return
	_target_panel.visible = true
	var eq_txt := ""
	if tgt is HeroUnit:
		eq_txt = ",".join((tgt as HeroUnit).equipment)
	var sig := "%d|%d|%d|%d|%d|%s" % [tgt.get_instance_id(), int(tgt.hp), int(tgt.shield), int(tgt.armor), int(tgt.mr), eq_txt]
	if sig == _last_target_sig:
		return
	_last_target_sig = sig
	var lv_txt := " Lv.%d" % tgt.level if tgt.is_hero() else ""
	_target_name_lbl.text = "%s%s" % [tgt.unit_name, lv_txt]
	var sh_s := " (+%d盾)" % int(tgt.shield) if tgt.shield > 1.0 else ""
	_target_hp_lbl.text = "生命: %d / %d%s" % [int(tgt.hp), int(tgt.max_hp), sh_s]
	_target_stats_lbl.text = "攻%d 法%d | 护甲%d 抗%d" % [int(round(tgt.ad)), int(round(tgt.ap)), int(round(tgt.armor)), int(round(tgt.mr))]
	_clear_children(_target_items_box)
	if tgt is HeroUnit:
		var hu := tgt as HeroUnit
		_target_items_box.visible = hu.equipment.size() > 0
		for eq in hu.equipment:
			var tex := TextureRect.new()
			tex.texture = BattleIcons.icon(eq)
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.custom_minimum_size = Vector2(18, 18)
			_target_items_box.add_child(tex)
	else:
		_target_items_box.visible = false


func toggle_pause() -> void:
	if _end_panel.visible:
		return
	_pause_panel.visible = not _pause_panel.visible
	if _pause_panel.visible:
		_shop_panel.visible = false
		_scoreboard_panel.visible = false
		if _quick_chat_panel:
			_quick_chat_panel.visible = false
		_refresh_pause_diff_ui()
		if arena and arena.has_method("_cancel_aim"):
			arena.call("_cancel_aim")
	get_tree().paused = _pause_panel.visible
	_pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS


func is_modal_open() -> bool:
	return _shop_panel.visible or _pause_panel.visible or _end_panel.visible or (_big_map_panel != null and _big_map_panel.visible)


func show_match_end(result: Dictionary, mvp: HeroUnit) -> void:
	_shop_panel.hide()
	_scoreboard_panel.hide()
	_pause_panel.hide()
	if _big_map_panel:
		_big_map_panel.hide()
	if _death_recap:
		_death_recap.hide()
	if _quick_chat_panel:
		_quick_chat_panel.hide()
	get_viewport().gui_release_focus()
	_end_panel.present(result, _player, mvp, arena.blue_kills, arena.red_kills)


func _on_quick_buy(idx: int) -> void:
	if _player == null or idx < 0 or idx >= _quick_buy_ids.size():
		return
	var id := _quick_buy_ids[idx]
	if id != "" and _player.buy_item(id):
		_update_player_hud()


func _populate_shop_items(category: String) -> void:
	_shop_category = category
	_clear_children(_shop_grid)
	_shop_cards.clear()
	_shop_scroll.scroll_vertical = 0
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("1f302a")
	normal.set_corner_radius_all(14)
	normal.set_content_margin_all(5)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("30453a")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("483e2c")
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("192622")

	var item_list: Array = []
	if category == "推荐":
		var hid: String = _player.hero_id if _player != null else GameState.selected_hero_id
		var seen: Dictionary = {}
		for rid in GameState.get_hero_build(hid):
			if not seen.has(rid):
				var ritem := ItemData.get_item(rid)
				if not ritem.is_empty():
					seen[rid] = true
					item_list.append(ritem)
		for rid in GameState.get_hero_build(hid):
			var ritem := ItemData.get_item(rid)
			for cid in ritem.get("builds_from", []):
				if not seen.has(cid):
					var citem := ItemData.get_item(cid)
					if not citem.is_empty():
						seen[cid] = true
						item_list.append(citem)
	else:
		item_list = ItemData.get_items_by_category(category)

	for item in item_list:
		var id: String = item["id"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(112, 88)
		btn.focus_mode = Control.FOCUS_NONE
		btn.icon = BattleIcons.icon(id)
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 61)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_color_override("font_color", Color("f3d58f"))
		btn.add_theme_color_override("font_disabled_color", Color("a5b4aa"))
		btn.add_theme_color_override("icon_disabled_color", Color(0.83, 0.83, 0.83))
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("disabled", disabled)
		btn.pressed.connect(func():
			if _player.buy_item(id):
				_update_player_hud()
		)
		btn.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and _player and not _player.equipment.has(id):
					_player.set_preorder_item(id)
					_refresh_shop_items()
					_update_player_hud()
					btn.accept_event()
		)
		var pre_btn := Button.new()
		pre_btn.name = "PreBtn"
		pre_btn.text = "预"
		pre_btn.tooltip_text = "设为预购目标（自动同步快捷买装栏）"
		pre_btn.flat = true
		pre_btn.focus_mode = Control.FOCUS_NONE
		pre_btn.add_theme_font_size_override("font_size", 10)
		pre_btn.add_theme_stylebox_override("normal", normal)
		pre_btn.add_theme_stylebox_override("hover", hover)
		pre_btn.add_theme_stylebox_override("pressed", pressed)
		pre_btn.pressed.connect(func():
			if _player and not _player.equipment.has(id):
				_player.set_preorder_item(id)
				_refresh_shop_items()
				_update_player_hud()
		)
		btn.add_child(pre_btn)
		pre_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		pre_btn.offset_left = -30
		pre_btn.offset_right = -6
		pre_btn.offset_top = 4
		pre_btn.offset_bottom = 28
		_shop_grid.add_child(btn)
		_shop_cards[id] = btn
	_refresh_shop_items()


func _item_hint(item: Dictionary) -> String:
	var hint := "%s  ·  %d 金\n%s" % [item["name"], item["cost"], String(item["desc"]).replace("；", "\n")]
	var components: Array[String] = []
	for id in item.get("builds_from", []):
		components.append(ItemData.get_item(id)["name"])
	if not components.is_empty():
		hint += "\n合成  %s" % " + ".join(components)
	return hint


func _refresh_shop_items() -> void:
	if _player == null:
		return
	_shop_gold_lbl.text = "%d 金" % _player.gold
	var recommended: Array = GameState.get_hero_build(_player.hero_id)
	for id in _shop_cards:
		var item := ItemData.get_item(id)
		var btn := _shop_cards[id]
		var owned := _player.equipment.has(id)
		var is_pre := not owned and _player.preordered_item_id == id
		var cost := _player.get_item_effective_cost(id)
		var discount := int(item["cost"]) - cost
		btn.disabled = not _player.can_buy_item(id)
		btn.text = "已拥有" if owned else ("★%d金" % cost if is_pre else "%d 金" % cost)
		var pre_btn := btn.get_node_or_null("PreBtn") as Button
		if pre_btn:
			pre_btn.visible = not owned
			pre_btn.text = "★" if is_pre else "预"
			pre_btn.add_theme_color_override("font_color", Color("ffd45e") if is_pre else Color("a8b6af"))
		var hint := _item_hint(item)
		if not owned and discount > 0:
			hint += "\n折抵 %d 金 · 实付 %d 金" % [discount, cost]
		if recommended.has(id):
			if not owned and not is_pre:
				btn.text += "  ·  荐"
			hint += "\n英雄推荐"
		if is_pre:
			hint += "\n★ 已设为预购目标（点击★取消）"
		elif not owned:
			hint += "\n提示：右键或点右上角[预]可设为快捷预购"
		btn.tooltip_text = hint

	for slot in _shop_owned_btns.size():
		var btn := _shop_owned_btns[slot]
		btn.disabled = slot >= _player.equipment.size()
		if btn.disabled:
			btn.icon = null
			btn.text = ""
			btn.tooltip_text = ""
		else:
			var id := _player.equipment[slot]
			var item := ItemData.get_item(id)
			var proceeds := roundi(float(item["cost"]) * 0.6)
			btn.icon = BattleIcons.icon(id)
			btn.text = "+%d" % proceeds
			btn.tooltip_text = "%s\n出售获得 %d 金" % [_item_hint(item), proceeds]


func _refresh_scoreboard() -> void:
	if arena == null or not arena.has_method("get_all_heroes"):
		return
	var blue_tw := 0
	var red_tw := 0
	if arena.has_method("get_all_towers"):
		for tw in arena.get_all_towers():
			if tw.alive and tw.tier < 3:
				if tw.team == GameState.TEAM_BLUE:
					blue_tw += 1
				else:
					red_tw += 1
	var blue_gold := 0
	var red_gold := 0
	var entries: Array[Dictionary] = []
	for h in arena.get_all_heroes():
		if h.team == GameState.TEAM_BLUE:
			blue_gold += h.total_gold_earned
		else:
			red_gold += h.total_gold_earned
		entries.append({
			"team": h.team, "hero_id": h.hero_id, "name": h.unit_name,
			"is_player": h.is_player, "level": h.level, "kills": h.kills,
			"deaths": h.deaths, "assists": h.assists, "gold": h.total_gold_earned,
			"damage": int(h.hero_damage_dealt), "damage_taken": int(h.damage_taken),
			"equipment": h.equipment,
		})
	var diff_cfg := GameState.get_ai_difficulty_config()
	var gold_diff := blue_gold - red_gold
	_scoreboard_difficulty.text = "电脑难度 · %s" % diff_cfg["name"]
	_scoreboard_blue_gold.text = "蜀汉  %d" % blue_gold
	_scoreboard_red_gold.text = "%d  敌军" % red_gold
	if _scoreboard_econ_diff:
		_scoreboard_econ_diff.text = "经济持平" if gold_diff == 0 else ("蜀汉领先 +%d" % gold_diff if gold_diff > 0 else "敌军领先 +%d" % absi(gold_diff))
		_scoreboard_econ_diff.add_theme_color_override("font_color", BattleRoster.MUTED if gold_diff == 0 else (BattleRoster.BLUE if gold_diff > 0 else BattleRoster.RED))
	if _scoreboard_boss_lbl and arena.has_method("get_jungle_monsters"):
		var boss_parts: Array[String] = []
		var river_cnt := 0
		var river_min_cd := 999
		for jm: JungleMonster in arena.get_jungle_monsters():
			if jm.is_boss():
				var st_txt := "存活" if jm.alive else "%ds后刷新" % ceili(maxf(1.0, jm.respawn_timer))
				boss_parts.append("%s：%s" % [jm.unit_name, st_txt])
			elif jm.kind == "river_spirit":
				if jm.alive:
					river_cnt += 1
				elif jm.respawn_timer > 0.0:
					river_min_cd = mini(river_min_cd, ceili(jm.respawn_timer))
		if river_cnt > 0:
			boss_parts.append("河道之灵：存活x%d" % river_cnt)
		elif river_min_cd < 999:
			boss_parts.append("河道之灵：%ds" % river_min_cd)
		_scoreboard_boss_lbl.text = "  |  ".join(boss_parts) if not boss_parts.is_empty() else ""
	_scoreboard_economy.ratio = float(blue_gold) / (blue_gold + red_gold) if blue_gold + red_gold > 0 else 0.5
	_scoreboard_economy.tooltip_text = "双方经济持平" if gold_diff == 0 else "%s领先 %d 金" % [
		"蜀汉" if gold_diff > 0 else "敌军", absi(gold_diff),
	]
	var max_tw := 1 if arena.get("is_1v1") == true else 6
	_scoreboard_roster.set_tower_counts(blue_tw, red_tw, max_tw)
	_scoreboard_roster.set_entries(entries)


func _show_skill_tooltip(slot: int) -> void:
	if _player == null:
		return
	var sk: Dictionary = _player.hero_def["skills"][slot]
	var lv: int = _player.skill_levels[slot]
	var cd_val: float = _player.get_skill_cd_max(slot)
	var cost_val: float = _player.get_skill_cost(slot)
	var cost_str: String = " · 耗蓝 %d" % int(cost_val) if cost_val > 0.5 else ""
	var lv_str: String = "Lv.%d" % lv if lv > 0 else "未学习"
	var dyn: String = _player.get_skill_dynamic_summary(slot)
	var body: String = String(sk["desc"]) + ("\n" + dyn if dyn != "" else "")
	_tooltip_lbl.text = "%s [%s] (%s · CD %.1fs%s)\n%s" % [sk["name"], sk["key"], lv_str, cd_val, cost_str, body]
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
			var cur_fps := int(Engine.get_frames_per_second())
			_fps_lbl.text = "%d FPS" % cur_fps
			_fps_lbl.add_theme_color_override("font_color", Color(0.45, 0.96, 0.56) if cur_fps >= 55 else (Color(1.0, 0.85, 0.36) if cur_fps >= 35 else Color(1.0, 0.42, 0.36)))
			var mins := sec_tick / 60
			var secs := sec_tick % 60
			_timer_lbl.text = "%02d:%02d" % [mins, secs]
			if _scoreboard_panel.visible:
				_refresh_scoreboard()
			if _training_overlay:
				_training_overlay.refresh_stats()
		var locked_u: UnitBase = arena.call("get_locked_target") if arena.has_method("get_locked_target") else null
		for slot_d in _enemy_lock_slots:
			var eh: HeroUnit = slot_d["hero"]
			var btn: Button = slot_d["btn"]
			var show_lock := GameState.hero_portrait_lock_enabled and is_instance_valid(eh) and eh.alive and eh.is_visible_to(GameState.TEAM_BLUE)
			if show_lock and _player and _player.global_position.distance_to(eh.global_position) > 26.0:
				show_lock = false
			if btn.visible != show_lock:
				btn.visible = show_lock
			if show_lock:
				var is_l := 1 if eh == locked_u else 0
				if int(slot_d.get("locked", -1)) != is_l:
					slot_d["locked"] = is_l
					btn.modulate = Color(1.0, 0.88, 0.35) if is_l == 1 else Color(0.90, 0.92, 0.94, 0.86)
		var bk := int(arena.get("blue_kills"))
		if bk != _last_blue_kills:
			_last_blue_kills = bk
			_blue_score_lbl.text = "%d" % bk
		var rk := int(arena.get("red_kills"))
		if rk != _last_red_kills:
			_last_red_kills = rk
			_red_score_lbl.text = "%d" % rk
		if _cam_lock_btn and arena.has_method("is_camera_locked"):
			var lk := 1 if arena.is_camera_locked() else 0
			if lk != _last_cam_locked:
				_last_cam_locked = lk
				_cam_lock_btn.icon = BattleIcons.icon("cam_lock" if lk == 1 else "cam_free")
				_cam_lock_btn.tooltip_text = "视角跟随中 [Y] · 按 [V] 回中" if lk == 1 else "自由视角 [Y] · 按 [V] 回中"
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
				var ult_ready := h.team == GameState.TEAM_BLUE and h.skill_levels[2] > 0 and h.skill_cooldowns[2] <= 0.1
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

	if _cancel_zone and _cancel_zone.visible:
		var hov := is_cursor_in_cancel_zone()
		if hov != _cancel_zone_hovered:
			_cancel_zone_hovered = hov
			_cancel_zone_style.bg_color = Color(0.84, 0.20, 0.18, 0.96) if hov else Color(0.45, 0.14, 0.14, 0.88)
			_cancel_zone_lbl.text = "松手取消施法" if hov else "拖至此取消施法"

	if _player != null and is_instance_valid(_player):
		_update_player_hud()
	_update_target_panel()

	_oh_redraw_accum += dt
	if _oh_redraw_accum >= 0.0155:
		_oh_redraw_accum = 0.0
		_overhead_layer.queue_redraw()


func _update_player_hud() -> void:
	if _player.gold != _last_gold_lbl_val:
		_last_gold_lbl_val = _player.gold
		_gold_lbl.text = "%d" % _player.gold
	var kda_sig := "%d/%d/%d" % [_player.kills, _player.deaths, _player.assists]
	if kda_sig != _last_kda_sig:
		_last_kda_sig = kda_sig
		_kda_lbl.text = kda_sig
	if _player.level != _last_lv_val:
		_last_lv_val = _player.level
		_hero_lv_lbl.text = "Lv.15 满级" if _player.level >= 15 else ("Lv.%d" % _player.level)
	if _player.level >= 15:
		_exp_bar.value = _exp_bar.max_value
	else:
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
		if _player.storm_dragon_timer > 0.0:
			buffs.append("风暴觉醒 %ds" % ceili(_player.storm_dragon_timer))
		if _player.has_jungle_item():
			buffs.append("打野层数 %d/15" % _player.jungle_stacks)
		var buff_txt := " | ".join(buffs)
		if buff_txt != _last_buff_txt:
			_last_buff_txt = buff_txt
			_buff_lbl.visible = buff_txt != ""
			_buff_lbl.text = buff_txt

	if _bush_lbl:
		var bush_state := 0
		if _player.alive and _player.is_in_bush:
			bush_state = 2 if _player.is_visible_to(GameState.TEAM_RED) else 1
		if bush_state != _last_bush_state:
			_last_bush_state = bush_state
			_bush_lbl.visible = bush_state > 0
			if bush_state == 1:
				_bush_lbl.text = "草丛隐匿"
				_bush_lbl.add_theme_color_override("font_color", Color(0.45, 0.94, 0.62))
			elif bush_state == 2:
				_bush_lbl.text = "草丛已暴露!"
				_bush_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))

	_hp_bar.max_value = maxf(1.0, _player.max_hp)
	_hp_bar.value = _player.hp
	var sh_txt := " (+%d盾)" % int(_player.shield) if _player.shield > 1.0 else ""
	var hp_txt := "%d / %d%s" % [int(_player.hp), int(_player.max_hp), sh_txt]
	if hp_txt != _last_hp_txt:
		_last_hp_txt = hp_txt
		_hp_lbl.text = hp_txt

	_mp_bar.max_value = maxf(1.0, _player.max_mana)
	_mp_bar.value = _player.mana
	var mp_txt := "%s: %d / %d" % [_player.hero_def["resource_name"], int(_player.mana), int(_player.max_mana)]
	if mp_txt != _last_mp_txt:
		_last_mp_txt = mp_txt
		_mp_lbl.text = mp_txt

	# 被动指示文本
	var p_txt := ""
	match _player.hero_id:
		"liubei":
			p_txt = "仁德穿甲: %d层" % _player.liubei_passive_stacks
		"guanyu":
			p_txt = "【冲锋姿态!】" if _player.guanyu_is_charged else ("冲锋蓄力: %d%%" % int(_player.guanyu_charge))
		"machao":
			var sp_cnt := int(arena.call("count_machao_spears", _player)) if (arena and arena.has_method("count_machao_spears")) else 0
			p_txt = "【雷霆突刺就绪】枪:%d/3" % sp_cnt if _player.machao_lunge_ready else ("银枪:%d/3 | 移速:%.1f" % [sp_cnt, _player.get_effective_move_speed()])
		"zhangfei":
			p_txt = "【狂兽降临 %.1fs】" % _player.zhangfei_beast_timer if _player.zhangfei_beast_timer > 0.0 else ("狂意: %d/100" % int(_player.mana))
		"zhugeliang":
			p_txt = "法球:%d | 印记:%d/5" % [_player.zhuge_orbs, _player.zhuge_marks]
		"huangzhong":
			p_txt = "【重装炮台 %.1fs】" % _player.huangzhong_ult_timer if _player.huangzhong_ult_timer > 0.0 else ("炮手专注: %d/5层" % _player.huangzhong_passive_stacks)
		"daqiao":
			p_txt = "川流护佑" + (" · 加速中" if _player.daqiao_speed_timer > 0.0 or _player.daqiao_aura_timer > 0.0 else "")
	if p_txt != _last_passive_txt:
		_last_passive_txt = p_txt
		_passive_lbl.text = p_txt

	# 装备槽与快捷买装（仅在金币、装备或预购变化时刷新，避免每帧分配）
	var eq_sig := ",".join(_player.equipment)
	if eq_sig != _last_equip_sig or _player.gold != _last_gold or _player.preordered_item_id != _last_preorder_id:
		_last_equip_sig = eq_sig
		_last_gold = _player.gold
		_last_preorder_id = _player.preordered_item_id
		for idx in 6:
			if idx < _player.equipment.size():
				var item := ItemData.get_item(_player.equipment[idx])
				_set_button_icon(_item_slot_btns[idx], item["id"], _item_hint(item))
			else:
				_item_slot_btns[idx].icon = null
				_item_slot_btns[idx].tooltip_text = "空装备栏 · 打开商店 [P]"

		var rec := _player.get_recommended_next_items()
		var pre_reqs: Array = ItemData.get_item(_player.preordered_item_id).get("builds_from", []) if _player.preordered_item_id != "" else []
		for qi in 2:
			if qi < rec.size() and (_player.equipment.size() < 6 or _player.get_consumed_components(rec[qi]).size() > 0):
				var item := ItemData.get_item(rec[qi])
				_quick_buy_ids[qi] = rec[qi]
				var can := _player.can_buy_item(rec[qi])
				var eff_cost := _player.get_item_effective_cost(rec[qi])
				var is_pre_q := _player.preordered_item_id != "" and (rec[qi] == _player.preordered_item_id or pre_reqs.has(rec[qi]))
				_quick_buy_btns[qi].visible = true
				_quick_buy_btns[qi].icon = BattleIcons.icon(item["id"])
				_quick_buy_btns[qi].text = ("★%d" % eff_cost) if is_pre_q else ("%d" % eff_cost)
				_quick_buy_btns[qi].tooltip_text = ("★ 预购序列\n" if is_pre_q else "") + _item_hint(item)
				_quick_buy_btns[qi].disabled = not can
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

	_update_cooldown(_summoner_btn, _summoner_bar, _player.summoner_cd)
	_update_cooldown(_recovery_btn, _recovery_bar, _player.recovery_cd)

	var act_id := _player.get_active_item_id()
	if act_id != "":
		if act_id != _last_active_item_id:
			_last_active_item_id = act_id
			var act_item := ItemData.get_item(act_id)
			_active_item_btn.icon = BattleIcons.icon(act_id)
			_active_item_btn.tooltip_text = "%s [Z]\n%s" % [act_item["name"], act_item["desc"]]
			_active_item_bar.max_value = float(act_item.get("active_cd", 90.0))
		_active_item_btn.visible = true
		_update_cooldown(_active_item_btn, _active_item_bar, _player.active_item_cd)
	else:
		_last_active_item_id = ""
		_active_item_btn.visible = false

	if _gate_btn:
		_gate_btn.visible = _player.daqiao_gate_timer > 0.0 and _player.alive

	if _player.portal_progress > 0.0 and _player.alive:
		if _last_recall_mode != 2:
			_last_recall_mode = 2
			_recall_bar.max_value = 1.5
			_recall_bar.visible = true
		_recall_bar.value = minf(1.5, _player.portal_progress)
		if _recall_lbl:
			_recall_lbl.text = "原初法阵传送中... %.1fs" % maxf(0.0, 1.5 - _player.portal_progress)
	elif _player.is_recalling:
		if _last_recall_mode != 1:
			_last_recall_mode = 1
			_recall_bar.max_value = HeroUnit.RECALL_DURATION
			_recall_bar.visible = true
			if _recall_lbl:
				_recall_lbl.text = "正在回城..."
		_recall_bar.value = _recall_bar.max_value - _player.recall_timer
	elif _last_recall_mode != 0:
		_last_recall_mode = 0
		_recall_bar.visible = false

	var show_respawn := not _player.alive and not _end_panel.visible
	if show_respawn:
		if not _respawn_panel.visible:
			_respawn_bar.max_value = _player.respawn_timer
			_last_respawn_tenths = -1
		_respawn_bar.value = _respawn_bar.max_value - _player.respawn_timer
		var cur_tenths := roundi(maxf(0.0, _player.respawn_timer) * 10.0)
		if cur_tenths != _last_respawn_tenths:
			_last_respawn_tenths = cur_tenths
			_respawn_lbl.text = "英雄阵亡 · 复活倒计时 %.1f 秒" % (float(cur_tenths) * 0.1)
		if not _recap_shown and _death_recap:
			_recap_shown = true
			_death_recap.present_log(_player.recent_damage_log)
		if _recap_toggle_btn:
			_recap_toggle_btn.visible = not _player.recent_damage_log.is_empty()
	else:
		_recap_shown = false
		if _death_recap:
			_death_recap.visible = false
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
			if font and t.team != GameState.TEAM_BLUE:
				var early_p: bool = t.has_early_protection()
				if t.has_minion_protection and early_p:
					_overhead_layer.draw_string(font, sp + Vector2(-34, -10), "前期护盾+无兵保护", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.55, 0.92, 1.0))
				elif t.has_minion_protection:
					_overhead_layer.draw_string(font, sp + Vector2(-24, -10), "护盾减伤", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.85, 0.4))
				elif early_p:
					_overhead_layer.draw_string(font, sp + Vector2(-26, -10), "前期减伤盾", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.55, 0.92, 1.0))

	# 小兵血条
	if arena.has_method("get_all_minions"):
		for mn in arena.get_all_minions():
			if not is_instance_valid(mn) or not mn.alive or not mn.visible or not mn.is_visible_to(GameState.TEAM_BLUE):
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
			if not is_instance_valid(h) or not h.alive or not h.visible or not h.is_visible_to(GameState.TEAM_BLUE):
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
				if h.invulnerable_timer > 0.0:
					status_tag = " [无敌]"
				elif h.is_stunned():
					status_tag = " [眩晕]"
				elif h.is_cc_immune():
					status_tag = " [霸体]"
				elif h.grievous_timer > 0.0:
					status_tag = " [重伤]"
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
			var pop := 1.0 + 0.16 * (1.0 - smoothstep(0.0, 0.27, progress))
			var fsz := 20 if float(ft["scale"]) >= 1.15 else 15
			var text: String = ft["text"]
			var width := float(ft["base_w"]) * (float(fsz) / 16.0)
			var origin := sp - Vector2(width * 0.5, 14.0 * (pop - 1.0))
			_overhead_layer.draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 3, Color(0.08, 0.055, 0.035, alpha))
			_overhead_layer.draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, c)


func _draw_bar(pos: Vector2, sz: Vector2, pct: float, col: Color) -> void:
	_overhead_layer.draw_rect(Rect2(pos - Vector2(1, 1), sz + Vector2(2, 2)), Color(0.05, 0.07, 0.10, 0.88), true)
	_overhead_layer.draw_rect(Rect2(pos, Vector2(sz.x * pct, sz.y)), col, true)
