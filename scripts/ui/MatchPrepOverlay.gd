extends ColorRect

signal match_launch_requested

const BattleIcons := preload("res://scripts/ui/BattleIcons.gd")
const BattleRoster := preload("res://scripts/ui/BattleRoster.gd")
const ArcanaData := preload("res://scripts/data/ArcanaData.gd")

const GOLD := Color("d0ae75")
const IVORY := Color("f0e4cd")
const MUTED := Color("b1b9ac")
const BLUE := Color("8acbd7")
const RED := Color("ec9584")

var _frame: PanelContainer
var _root: VBoxContainer
var _blue_mates: Array[String] = []
var _red_team: Array[String] = []
var _banned_hero: String = ""
var _training_enemy: String = "guanyu"
var _loading_active: bool = false
var _loading_elapsed: float = 0.0
var _loading_bar: ProgressBar = null


func _init() -> void:
	visible = false
	color = Color(0.015, 0.028, 0.026, 0.88)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_frame = PanelContainer.new()
	_frame.custom_minimum_size = Vector2(980, 560)
	_frame.add_theme_stylebox_override("panel", _surface(Color("121e1b"), 22, 20, 16))
	center.add_child(_frame)

	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 10)
	_frame.add_child(_root)


func _clear() -> void:
	for c in _root.get_children():
		_root.remove_child(c)
		c.queue_free()


func _surface(fill: Color, r: int = 12, px: int = 10, py: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(r)
	s.content_margin_left = px
	s.content_margin_right = px
	s.content_margin_top = py
	s.content_margin_bottom = py
	return s


func _lbl(text: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


func open_prep() -> void:
	_loading_active = false
	_banned_hero = ""
	if _training_enemy == GameState.selected_hero_id:
		for hid in HeroData.HERO_ORDER:
			if hid != GameState.selected_hero_id:
				_training_enemy = hid
				break
	_roll_rosters()
	_render_prep_stage()
	visible = true


func _roll_rosters() -> void:
	var lane_pool: Array[String] = ["TOP", "JUNGLE", "MID", "BOT", "BOT"]
	var preferred := {"guanyu": "TOP", "liubei": "JUNGLE", "zhugeliang": "MID", "machao": "BOT", "zhangfei": "BOT", "huangzhong": "BOT", "daqiao": "BOT"}
	var p_lane: String = preferred.get(GameState.selected_hero_id, "MID")
	if GameState.selected_lane != "AUTO":
		p_lane = "BOT" if GameState.selected_lane == "SUP" else GameState.selected_lane
	var rem := lane_pool.duplicate()
	rem.erase(p_lane)
	_blue_mates = _pick_team(GameState.selected_hero_id, rem, true)
	_red_team = _pick_team("", lane_pool, true)


func _pick_team(exclude: String, lanes: Array[String], shuffle_pool: bool) -> Array[String]:
	var prefs_map := {
		"TOP": ["guanyu", "machao", "zhangfei"],
		"JUNGLE": ["liubei", "machao", "guanyu"],
		"MID": ["zhugeliang", "daqiao", "liubei"],
		"BOT": ["huangzhong", "daqiao", "zhangfei", "machao"],
	}
	var used: Array[String] = []
	if exclude != "":
		used.append(exclude)
	var out: Array[String] = []
	for ln in lanes:
		var chosen := ""
		var prefs: Array = prefs_map.get(ln, HeroData.HERO_ORDER).duplicate()
		if shuffle_pool:
			prefs.shuffle()
		for cid_raw in prefs:
			var cid := String(cid_raw)
			if cid != _banned_hero and not used.has(cid):
				chosen = cid
				break
		if chosen == "":
			var fb := HeroData.HERO_ORDER.duplicate()
			if shuffle_pool:
				fb.shuffle()
			for fid in fb:
				if fid != _banned_hero and not used.has(fid):
					chosen = fid
					break
		if chosen == "":
			for fid in HeroData.HERO_ORDER:
				if not used.has(fid):
					chosen = fid
					break
		used.append(chosen)
		out.append(chosen)
	return out


func _render_prep_stage() -> void:
	_clear()
	var mode_str := "5v5 王者峡谷" if GameState.selected_mode == "5v5" else ("1v1 墨家机关道" if GameState.selected_mode == "1v1" else "训练营演武")
	var diff_cfg := GameState.get_ai_difficulty_config()

	var hdr := HBoxContainer.new()
	_root.add_child(hdr)
	var ttl := _lbl("阵前点将与 BP 确认  ·  %s  ·  %s" % [mode_str, diff_cfg["name"]], 20, GOLD)
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(ttl)
	var cancel_b := Button.new()
	cancel_b.text = "返回修改"
	cancel_b.pressed.connect(func(): visible = false)
	hdr.add_child(cancel_b)

	# 禁用/对手指定行
	var bp_bar := PanelContainer.new()
	bp_bar.add_theme_stylebox_override("panel", _surface(Color("162420"), 12, 12, 8))
	_root.add_child(bp_bar)
	var bphb := HBoxContainer.new()
	bphb.add_theme_constant_override("separation", 6)
	bp_bar.add_child(bphb)
	bphb.add_child(_lbl("禁用敌方英雄(Ban)：" if GameState.selected_mode == "5v5" else "指定对线敌将：", 13, IVORY))
	for hid in HeroData.HERO_ORDER:
		var h := HeroData.get_hero(hid)
		var b := Button.new()
		b.text = String(h["name"])
		b.toggle_mode = true
		if GameState.selected_mode == "5v5":
			b.disabled = (hid == GameState.selected_hero_id)
			b.button_pressed = (_banned_hero == hid)
			b.pressed.connect(func():
				_banned_hero = "" if _banned_hero == hid else hid
				_roll_rosters()
				_render_prep_stage()
			)
		else:
			b.button_pressed = (_training_enemy == hid)
			b.pressed.connect(func():
				_training_enemy = hid
				_render_prep_stage()
			)
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_stylebox_override("pressed", _surface(Color("5d332c") if GameState.selected_mode == "5v5" else Color("4f422b"), 8, 8, 4))
		bphb.add_child(b)

	if GameState.selected_mode == "5v5":
		var reroll := Button.new()
		reroll.text = "重随阵容"
		reroll.pressed.connect(func():
			_roll_rosters()
			_render_prep_stage()
		)
		bphb.add_child(reroll)

	# 阵容预览
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	_root.add_child(body)

	var p_lane_map := {"AUTO": "默认分路", "TOP": "对抗路", "JUNGLE": "打野位", "MID": "中路", "BOT": "发育路", "SUP": "游走辅助"}
	var lane_names := {"TOP": "对抗路", "JUNGLE": "打野", "MID": "中路", "BOT": "下路"}
	var lane_pool: Array[String] = ["TOP", "JUNGLE", "MID", "BOT", "BOT"]

	if GameState.selected_mode == "5v5":
		var p_pref := {"guanyu": "TOP", "liubei": "JUNGLE", "zhugeliang": "MID", "machao": "BOT", "zhangfei": "BOT", "huangzhong": "BOT", "daqiao": "BOT"}
		var p_lane: String = p_pref.get(GameState.selected_hero_id, "MID")
		if GameState.selected_lane != "AUTO":
			p_lane = "BOT" if GameState.selected_lane == "SUP" else GameState.selected_lane
		var rem_lanes := lane_pool.duplicate()
		rem_lanes.erase(p_lane)

		var blue_list: Array = [{"hid": GameState.selected_hero_id, "lane": p_lane_map.get(GameState.selected_lane, lane_names.get(p_lane, "")), "sum": GameState.selected_summoner_id, "me": true}]
		for i in _blue_mates.size():
			var hid := _blue_mates[i]
			var ln := String(rem_lanes[i])
			var sum := "smite" if ln == "JUNGLE" else ("heal" if (hid == "zhangfei" or hid == "daqiao") else "flash")
			blue_list.append({"hid": hid, "lane": lane_names.get(ln, ln), "sum": sum, "me": false})

		var red_list: Array = []
		for i in _red_team.size():
			var hid := _red_team[i]
			var ln := String(lane_pool[i])
			var sum := "smite" if ln == "JUNGLE" else ("purify" if hid == "guanyu" else ("heal" if hid == "daqiao" else "execute"))
			red_list.append({"hid": hid, "lane": lane_names.get(ln, ln), "sum": sum, "me": false})

		body.add_child(_team_card("蜀汉我方 (5人)", BLUE, Color("182929"), blue_list))
		body.add_child(_team_card("敌军阵营 (5人)", RED, Color("29201e"), red_list))
	else:
		body.add_child(_team_card("我方出战", BLUE, Color("182929"), [{"hid": GameState.selected_hero_id, "lane": "中路单挑", "sum": GameState.selected_summoner_id, "me": true}]))
		body.add_child(_team_card("敌方对位", RED, Color("29201e"), [{"hid": _training_enemy, "lane": "中路", "sum": "execute", "me": false}]))

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	_root.add_child(foot)

	var lock_btn := Button.new()
	lock_btn.text = "锁定阵容 · 进入对阵载入"
	lock_btn.custom_minimum_size = Vector2(260, 46)
	lock_btn.add_theme_font_size_override("font_size", 16)
	lock_btn.add_theme_stylebox_override("normal", _surface(GOLD, 12, 16, 8))
	lock_btn.add_theme_color_override("font_color", Color("101a19"))
	lock_btn.pressed.connect(func():
		AudioSynth.play("gong", -5.0)
		_commit_pending_config()
		_render_loading_stage()
	)
	foot.add_child(lock_btn)


func _commit_pending_config() -> void:
	GameState.pending_match_config = {
		"blue_mates": _blue_mates.duplicate(),
		"red_team": _red_team.duplicate(),
		"banned_hero": _banned_hero,
		"training_enemy": _training_enemy,
	}


func _team_card(title: String, accent: Color, bg: Color, items: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _surface(bg, 14, 14, 12))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	vb.add_child(_lbl(title, 16, accent))
	for raw_it in items:
		var it: Dictionary = raw_it
		var h := HeroData.get_hero(it["hid"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
		var port := BattleRoster.portrait(42)
		(port.get_child(0) as HeroPortraitBadge).setup(it["hid"])
		row.add_child(port)
		var hs: Dictionary = GameState.hero_stats.get(it["hid"], {})
		var mi := ArcanaData.get_hero_mastery_info(int(hs.get("mastery", 0)))
		var n_vb := VBoxContainer.new()
		n_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n_vb.add_child(_lbl("%s%s  ·  %s" % [h["name"], "（你）" if bool(it["me"]) else "", it["lane"]], 14, GOLD if bool(it["me"]) else IVORY))
		n_vb.add_child(_lbl("%s  |  %s" % [h["role"], mi["title"] if bool(it["me"]) else "AI战将"], 11, mi["color"] if bool(it["me"]) else MUTED))
		row.add_child(n_vb)
		var s_icon := TextureRect.new()
		s_icon.texture = BattleIcons.icon(it["sum"])
		s_icon.custom_minimum_size = Vector2(30, 30)
		s_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(s_icon)
	return p


func _render_loading_stage() -> void:
	_clear()
	_loading_active = true
	_loading_elapsed = 0.0
	_root.add_child(_lbl("王者演武  ·  全军整装待发", 22, GOLD))

	var tips := [
		"小贴士：02:00 暴君主宰降临且原初法阵激活；04:00 防御塔前期保护解除。",
		"小贴士：携带打野刀可升级为【寒冰惩击】，对英雄附带强力减速并加速自己。",
		"小贴士：辉月主动 [Z] 可免疫伤害与控制 1.5 秒；纯净苍穹被控也能开启减伤 35%。",
		"小贴士：击败携带红蓝 Buff 的敌将可继承剩余 Buff 时间！",
		"小贴士：按 [T] 随时打开全景大地图精确发信号，点击敌方小头像精确锁敌。",
	]

	var grid := VBoxContainer.new()
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("separation", 10)
	_root.add_child(grid)

	if GameState.selected_mode == "5v5":
		var all_blue := [GameState.selected_hero_id]
		for m in _blue_mates:
			all_blue.append(m)
		grid.add_child(_loading_strip("蜀汉阵营", BLUE, all_blue, true))
		grid.add_child(_loading_strip("敌军阵营", RED, _red_team, false))
	else:
		grid.add_child(_loading_strip("蓝方出战", BLUE, [GameState.selected_hero_id], true))
		grid.add_child(_loading_strip("红方敌手", RED, [_training_enemy], false))

	_root.add_child(_lbl(tips[randi() % tips.size()], 13, MUTED))

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	_root.add_child(foot)
	_loading_bar = ProgressBar.new()
	_loading_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loading_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_loading_bar.custom_minimum_size.y = 14
	_loading_bar.max_value = 100.0
	_loading_bar.add_theme_stylebox_override("background", _surface(Color("1c2c26"), 6, 0, 0))
	_loading_bar.add_theme_stylebox_override("fill", _surface(GOLD, 6, 0, 0))
	foot.add_child(_loading_bar)

	var skip := Button.new()
	skip.text = "立即入场"
	skip.pressed.connect(func():
		_loading_active = false
		match_launch_requested.emit()
	)
	foot.add_child(skip)


func _loading_strip(title: String, col: Color, ids: Array, is_blue: bool) -> PanelContainer:
	var shell := PanelContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_theme_stylebox_override("panel", _surface(Color("172725") if is_blue else Color("271f1d"), 14, 12, 12))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	shell.add_child(vb)
	vb.add_child(_lbl(title, 15, col))
	var cards := HBoxContainer.new()
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 8)
	vb.add_child(cards)
	for raw_id in ids:
		var hid := String(raw_id)
		var h := HeroData.get_hero(hid)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _surface(Color("1d302a") if is_blue else Color("332624"), 10, 6, 6))
		cards.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)
		var art := TextureRect.new()
		art.texture = HeroPortraitBadge.artwork(hid)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvb.add_child(art)
		var nl := _lbl(String(h["name"]), 13, IVORY)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvb.add_child(nl)
		var rl := _lbl(String(h["role"]), 10, MUTED)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cvb.add_child(rl)
	return shell


func _process(dt: float) -> void:
	if not _loading_active:
		return
	_loading_elapsed += dt
	if _loading_bar:
		_loading_bar.value = clampf((_loading_elapsed / 1.1) * 100.0, 0.0, 100.0)
	if _loading_elapsed >= 1.1:
		_loading_active = false
		match_launch_requested.emit()
