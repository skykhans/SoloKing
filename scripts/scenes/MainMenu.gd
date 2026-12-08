extends Control

var _selected_hero: String = "liubei"
var _selected_summoner: String = "flash"
var _selected_mode: String = "5v5"
var _selected_diff: String = "normal"

var _hero_btns: Dictionary = {}
var _summoner_btns: Dictionary = {}
var _mode_btns: Dictionary = {}
var _diff_btns: Dictionary = {}

var _preview_pivot: Node3D
var _preview_title: Label
var _preview_quote: Label
var _stats_lbl: Label
var _skills_box: VBoxContainer


func _ready() -> void:
	GameState.apply_theme(self)
	_selected_hero = GameState.selected_hero_id
	_selected_summoner = GameState.selected_summoner_id
	_selected_mode = GameState.selected_mode
	_selected_diff = GameState.ai_difficulty

	_build_layout()
	_select_hero(_selected_hero)
	_select_mode(_selected_mode)
	_select_diff(_selected_diff)
	_select_summoner(_selected_summoner)


func _process(dt: float) -> void:
	if _preview_pivot:
		_preview_pivot.rotation.y += dt * 0.65


func _build_layout() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.08, 0.13, 1.0)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 14)
	margin.add_child(root_vb)

	# 顶部标题栏
	var header := HBoxContainer.new()
	root_vb.add_child(header)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_vb)

	var title := Label.new()
	title.text = "王者三国 · SoloKing"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.32))
	title_vb.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Godot 4.7.2 三国 MOBA 演武场 | 五虎蜀汉群雄首发"
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.68, 0.78, 0.90))
	title_vb.add_child(subtitle)

	# 模式与难度切换
	var mode_hb := HBoxContainer.new()
	mode_hb.add_theme_constant_override("separation", 8)
	header.add_child(mode_hb)

	for m_pair in [["5v5", "5v5 王者峡谷"], ["1v1", "1v1 机关单挑"]]:
		var mb := Button.new()
		mb.text = m_pair[1]
		mb.custom_minimum_size = Vector2(140, 42)
		var m_id: String = m_pair[0]
		mb.pressed.connect(func():
			AudioSynth.play("ui_click")
			_select_mode(m_id)
		)
		mode_hb.add_child(mb)
		_mode_btns[m_id] = mb

	for d_pair in [["normal", "标准演武"], ["hard", "宗师挑战"]]:
		var db := Button.new()
		db.text = d_pair[1]
		db.custom_minimum_size = Vector2(105, 42)
		var d_id: String = d_pair[0]
		db.pressed.connect(func():
			AudioSynth.play("ui_click")
			_select_diff(d_id)
		)
		mode_hb.add_child(db)
		_diff_btns[d_id] = db

	# 中部三栏主体
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root_vb.add_child(body)

	# 左栏：5位英雄列表
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(265, 0)
	body.add_child(left_panel)

	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 10)
	left_panel.add_child(left_vb)

	var roster_lbl := Label.new()
	roster_lbl.text = "选择三国英雄 (5位)"
	roster_lbl.add_theme_font_size_override("font_size", 18)
	roster_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	left_vb.add_child(roster_lbl)

	for hid in HeroData.HERO_ORDER:
		var hdef := HeroData.get_hero(hid)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 70)
		var id_copy := hid
		btn.pressed.connect(func():
			AudioSynth.play("ui_click")
			_select_hero(id_copy)
		)
		left_vb.add_child(btn)
		_hero_btns[hid] = btn

		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -8
		row.offset_top = 6
		row.offset_bottom = -6
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)

		var badge := HeroPortraitBadge.new()
		badge.custom_minimum_size = Vector2(52, 52)
		badge.setup(hid, GameState.TEAM_BLUE)
		row.add_child(badge)

		var txt_vb := VBoxContainer.new()
		txt_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(txt_vb)

		var l1 := Label.new()
		l1.text = "%s · %s" % [hdef["name"], hdef["title"]]
		l1.add_theme_font_size_override("font_size", 15)
		l1.add_theme_color_override("font_color", Color(1.0, 0.92, 0.65))
		l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_vb.add_child(l1)

		var l2 := Label.new()
		l2.text = "[%s] %s" % [hdef["role"], hdef["weapon"]]
		l2.add_theme_font_size_override("font_size", 12)
		l2.add_theme_color_override("font_color", Color(0.75, 0.84, 0.94))
		l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_vb.add_child(l2)

	var ctrl_hint := Label.new()
	ctrl_hint.text = "操作：WASD/右键移动 | 空格普攻\nQ/E/R 技能 | F 召唤师技能\nB 回城 | H 恢复 | P 商店"
	ctrl_hint.add_theme_font_size_override("font_size", 12)
	ctrl_hint.add_theme_color_override("font_color", Color(0.65, 0.75, 0.85))
	ctrl_hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ctrl_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	left_vb.add_child(ctrl_hint)

	# 中栏：3D实时英雄展示台
	var center_panel := PanelContainer.new()
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(center_panel)

	var center_vb := VBoxContainer.new()
	center_vb.add_theme_constant_override("separation", 6)
	center_panel.add_child(center_vb)

	_preview_title = Label.new()
	_preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_title.add_theme_font_size_override("font_size", 24)
	_preview_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	center_vb.add_child(_preview_title)

	_preview_quote = Label.new()
	_preview_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_quote.add_theme_font_size_override("font_size", 14)
	_preview_quote.add_theme_color_override("font_color", Color(0.75, 0.86, 0.96))
	center_vb.add_child(_preview_quote)

	var sv_wrap := SubViewportContainer.new()
	sv_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv_wrap.stretch = true
	center_vb.add_child(sv_wrap)

	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_2X
	sv_wrap.add_child(sv)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.07, 0.10, 0.17)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.42, 0.48, 0.62)
	e.ambient_light_energy = 1.15
	env.environment = e
	sv.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 32, 0)
	sun.light_energy = 1.65
	sun.light_color = Color(1.0, 0.95, 0.84)
	sv.add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-25, -145, 0)
	rim.light_energy = 0.65
	rim.light_color = Color(0.42, 0.72, 1.0)
	sv.add_child(rim)

	var cam := Camera3D.new()
	cam.fov = 38.0
	sv.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 2.35, 4.65), Vector3(0.0, 1.15, 0.0), Vector3.UP)

	# 汉白玉八卦石台底座
	var pedestal := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.38
	cyl.bottom_radius = 1.62
	cyl.height = 0.28
	cyl.radial_segments = 8
	pedestal.mesh = cyl
	pedestal.material_override = ArtMaterials.get_road_square_mat()
	pedestal.position = Vector3(0, -0.14, 0)
	sv.add_child(pedestal)

	var ped_ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.36
	tor.outer_radius = 1.46
	ped_ring.mesh = tor
	ped_ring.material_override = HeroMeshFactory.make_mat(Color(0.95, 0.78, 0.26), 0.25, 0.85, 0.6)
	ped_ring.position = Vector3(0, 0.01, 0)
	sv.add_child(ped_ring)

	_preview_pivot = Node3D.new()
	_preview_pivot.rotation.y = -0.55
	sv.add_child(_preview_pivot)

	# 右栏：技能详情 + 召唤师技能 + 开始战斗
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(430, 0)
	body.add_child(right_panel)

	var right_vb := VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vb)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	right_vb.add_child(_stats_lbl)

	var sk_scroll := ScrollContainer.new()
	sk_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(sk_scroll)

	_skills_box = VBoxContainer.new()
	_skills_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills_box.add_theme_constant_override("separation", 8)
	sk_scroll.add_child(_skills_box)

	var sum_hdr := Label.new()
	sum_hdr.text = "召唤师技能 [F]"
	sum_hdr.add_theme_font_size_override("font_size", 15)
	sum_hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	right_vb.add_child(sum_hdr)

	var sum_grid := GridContainer.new()
	sum_grid.columns = 3
	sum_grid.add_theme_constant_override("h_separation", 6)
	sum_grid.add_theme_constant_override("v_separation", 6)
	right_vb.add_child(sum_grid)

	for sid in SummonerSkillData.ORDER:
		var sk := SummonerSkillData.get_skill(sid)
		var sb := Button.new()
		sb.text = sk["name"]
		sb.tooltip_text = sk["desc"]
		sb.custom_minimum_size = Vector2(0, 36)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var s_copy := sid
		sb.pressed.connect(func():
			AudioSynth.play("ui_click")
			_select_summoner(s_copy)
		)
		sum_grid.add_child(sb)
		_summoner_btns[sid] = sb

	var start_btn := Button.new()
	start_btn.text = "踏入战场 · 开始演武"
	start_btn.custom_minimum_size = Vector2(0, 52)
	start_btn.add_theme_font_size_override("font_size", 20)
	start_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	start_btn.pressed.connect(_on_start_battle)
	right_vb.add_child(start_btn)


func _select_hero(hid: String) -> void:
	_selected_hero = hid
	GameState.selected_hero_id = hid
	var hdef := HeroData.get_hero(hid)

	for k in _hero_btns.keys():
		var b: Button = _hero_btns[k]
		b.modulate = Color(1.0, 0.92, 0.55) if k == hid else Color(0.82, 0.85, 0.92)

	_preview_title.text = "%s · %s" % [hdef["name"], hdef["title"]]
	_preview_quote.text = "“%s”" % hdef["quote"]
	var st: Dictionary = hdef["stats"]
	var rt: Dictionary = hdef["ratings"]
	_stats_lbl.text = "定位: %s | 推荐: %s | 生命: %d | 攻击: %d | 难度: %d/10" % [
		hdef["role"], hdef["lane_hint"], int(st["max_hp"]), int(st["ad"]), int(rt["difficulty"])
	]

	for c in _preview_pivot.get_children():
		_preview_pivot.remove_child(c)
		c.queue_free()
	var model := HeroMeshFactory.build_hero_visual(hid, GameState.TEAM_BLUE, true)
	_preview_pivot.add_child(model)

	for c in _skills_box.get_children():
		_skills_box.remove_child(c)
		c.queue_free()

	var pas: Dictionary = hdef["passive"]
	_add_skill_card("被动 · %s" % pas["name"], pas["desc"], Color(0.95, 0.84, 0.42))
	for i in 3:
		var sk: Dictionary = hdef["skills"][i]
		_add_skill_card("%s [%s] · CD %.0fs" % [sk["name"], sk["key"], float(sk["cd"][0])], sk["desc"], Color(0.48, 0.84, 1.0))


func _add_skill_card(title_txt: String, body_txt: String, col: Color) -> void:
	var p := PanelContainer.new()
	_skills_box.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	p.add_child(vb)

	var t := Label.new()
	t.text = title_txt
	t.add_theme_font_size_override("font_size", 14)
	t.add_theme_color_override("font_color", col)
	vb.add_child(t)

	var d := Label.new()
	d.text = body_txt
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 12)
	vb.add_child(d)


func _select_mode(m: String) -> void:
	_selected_mode = m
	GameState.selected_mode = m
	for k in _mode_btns.keys():
		_mode_btns[k].modulate = Color(1.0, 0.90, 0.45) if k == m else Color(0.75, 0.80, 0.88)


func _select_diff(d: String) -> void:
	_selected_diff = d
	GameState.ai_difficulty = d
	for k in _diff_btns.keys():
		_diff_btns[k].modulate = Color(1.0, 0.90, 0.45) if k == d else Color(0.75, 0.80, 0.88)


func _select_summoner(sid: String) -> void:
	_selected_summoner = sid
	GameState.selected_summoner_id = sid
	for k in _summoner_btns.keys():
		_summoner_btns[k].modulate = Color(1.0, 0.90, 0.45) if k == sid else Color(0.78, 0.82, 0.88)


func _on_start_battle() -> void:
	AudioSynth.play("gong", -5.0)
	get_tree().change_scene_to_file("res://scenes/BattleArena.tscn")
