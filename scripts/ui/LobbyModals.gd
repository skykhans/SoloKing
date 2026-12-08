extends ColorRect

signal prep_updated

const BattleIcons := preload("res://scripts/ui/BattleIcons.gd")
const BattleRoster := preload("res://scripts/ui/BattleRoster.gd")
const ArcanaData := preload("res://scripts/data/ArcanaData.gd")

const GOLD := Color("d0ae75")
const IVORY := Color("f0e4cd")
const MUTED := Color("b1b9ac")
const INK := Color("101a19")
const BG := Color(0.055, 0.088, 0.082, 0.98)

var _frame: PanelContainer
var _title_lbl: Label
var _content: VBoxContainer

var _editing_hero: String = "liubei"
var _editing_slot: int = 0
var _build_slot_btns: Array[Button] = []
var _arcana_summary_lbl: Label = null


func _init() -> void:
	visible = false
	color = Color(0.015, 0.025, 0.024, 0.78)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_frame = PanelContainer.new()
	_frame.custom_minimum_size = Vector2(920, 560)
	_frame.add_theme_stylebox_override("panel", _surface(BG, 20, 18, 16))
	center.add_child(_frame)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_frame.add_child(root)

	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	_title_lbl = _lbl("", 22, GOLD)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "关闭 [Esc]"
	close_btn.custom_minimum_size = Vector2(88, 34)
	close_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		visible = false
	)
	hdr.add_child(close_btn)

	_content = VBoxContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	root.add_child(_content)


func _clear() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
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


# === 1. 备战系统：铭文页 + 自定义6神装预设 ===
func open_prep(hero_id: String) -> void:
	_editing_hero = hero_id
	_editing_slot = 0
	var hero := HeroData.get_hero(hero_id)
	_title_lbl.text = "战前备战  ·  %s（铭文搭配 & 自定义出装）" % hero["name"]
	_clear()

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 16)
	_content.add_child(split)

	# 左侧：铭文配置
	var left_shell := PanelContainer.new()
	left_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_shell.add_theme_stylebox_override("panel", _surface(Color("162420"), 14, 14, 12))
	split.add_child(left_shell)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 8)
	left_shell.add_child(lvb)
	lvb.add_child(_lbl("专属铭文方案（局内即时生效）", 16, GOLD))

	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 6)
	lvb.add_child(preset_row)
	for pid in ArcanaData.PRESET_ORDER:
		var p: Dictionary = ArcanaData.get_preset(pid)
		var b := Button.new()
		b.text = String(p["name"])
		b.tooltip_text = String(p["desc"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func():
			AudioSynth.play("ui_click")
			GameState.apply_arcana_preset(_editing_hero, pid)
			open_prep(_editing_hero)
			prep_updated.emit()
		)
		preset_row.add_child(b)

	var page := GameState.get_hero_arcana(_editing_hero)
	var slot_titles := {"red": "红色印记 (10枚)", "blue": "蓝色轮回 (10枚)", "green": "绿色鹰眼 (10枚)"}
	for slot_key in ArcanaData.SLOTS:
		lvb.add_child(_lbl(slot_titles[slot_key], 13, IVORY))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		lvb.add_child(row)
		var cur_id := String(page.get(slot_key, ""))
		for aid in ArcanaData.SLOT_ORDER[slot_key]:
			var a: Dictionary = ArcanaData.ARCANAS[aid]
			var ab := Button.new()
			ab.text = String(a["name"]).replace(" x10", "")
			ab.tooltip_text = "%s\n%s" % [a["name"], a["desc"]]
			ab.toggle_mode = true
			ab.button_pressed = (aid == cur_id)
			ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ab.add_theme_font_size_override("font_size", 12)
			ab.add_theme_stylebox_override("pressed", _surface(Color("4f422b"), 8, 6, 4))
			ab.pressed.connect(func():
				AudioSynth.play("ui_click")
				var cur := GameState.get_hero_arcana(_editing_hero)
				cur[slot_key] = aid
				GameState.set_hero_arcana(_editing_hero, cur["red"], cur["blue"], cur["green"])
				open_prep(_editing_hero)
				prep_updated.emit()
			)
			row.add_child(ab)

	_arcana_summary_lbl = _lbl("当前总加成：" + ArcanaData.format_arcana_summary(page), 13, Color("86dcb8"))
	_arcana_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lvb.add_child(_arcana_summary_lbl)

	# 右侧：6神装顺序预设
	var right_shell := PanelContainer.new()
	right_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_shell.add_theme_stylebox_override("panel", _surface(Color("162420"), 14, 14, 12))
	split.add_child(right_shell)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 8)
	right_shell.add_child(rvb)

	var gear_hdr := HBoxContainer.new()
	rvb.add_child(gear_hdr)
	var gttl := _lbl("出装方案预设（先点槽位再选下方装备）", 15, GOLD)
	gttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gear_hdr.add_child(gttl)
	var reset_btn := Button.new()
	reset_btn.text = "恢复默认"
	reset_btn.add_theme_font_size_override("font_size", 12)
	reset_btn.pressed.connect(func():
		AudioSynth.play("ui_click")
		GameState.reset_hero_build(_editing_hero)
		open_prep(_editing_hero)
		prep_updated.emit()
	)
	gear_hdr.add_child(reset_btn)

	var slots_row := HBoxContainer.new()
	slots_row.add_theme_constant_override("separation", 6)
	rvb.add_child(slots_row)
	_build_slot_btns.clear()
	var build := GameState.get_hero_build(_editing_hero)
	for i in 6:
		var item_id := build[i] if i < build.size() else "boots_basic"
		var item := ItemData.get_item(item_id)
		var sb := Button.new()
		sb.custom_minimum_size = Vector2(58, 64)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.icon = BattleIcons.icon(item_id)
		sb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sb.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		sb.expand_icon = true
		sb.add_theme_constant_override("icon_max_width", 36)
		sb.text = String(item.get("name", "")).substr(0, 4)
		sb.add_theme_font_size_override("font_size", 10)
		sb.tooltip_text = "%s\n%s" % [item.get("name", ""), item.get("desc", "")]
		sb.toggle_mode = true
		sb.button_pressed = (i == _editing_slot)
		sb.add_theme_stylebox_override("pressed", _surface(Color("664f2c"), 10, 4, 4))
		var idx := i
		sb.pressed.connect(func():
			_editing_slot = idx
			for k in _build_slot_btns.size():
				_build_slot_btns[k].set_pressed_no_signal(k == idx)
		)
		slots_row.add_child(sb)
		_build_slot_btns.append(sb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	for item_id in ItemData.ITEM_ORDER:
		var item := ItemData.get_item(item_id)
		var ib := Button.new()
		ib.custom_minimum_size = Vector2(76, 60)
		ib.icon = BattleIcons.icon(item_id)
		ib.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ib.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		ib.expand_icon = true
		ib.add_theme_constant_override("icon_max_width", 32)
		ib.text = String(item["name"]).substr(0, 4)
		ib.add_theme_font_size_override("font_size", 10)
		ib.tooltip_text = "%s · %d金\n%s" % [item["name"], item["cost"], item["desc"]]
		ib.pressed.connect(func():
			AudioSynth.play("ui_click")
			var cur_build := GameState.get_hero_build(_editing_hero)
			while cur_build.size() < 6:
				cur_build.append("immortal_mail")
			cur_build[_editing_slot] = item_id
			GameState.set_hero_build(_editing_hero, cur_build)
			var next_slot := (_editing_slot + 1) % 6
			open_prep(_editing_hero)
			_editing_slot = next_slot
			for k in _build_slot_btns.size():
				_build_slot_btns[k].set_pressed_no_signal(k == _editing_slot)
			prep_updated.emit()
		)
		grid.add_child(ib)

	visible = true


# === 2. 万象图鉴（英雄数值 / 装备大全 / 峡谷规则） ===
func open_codex(focus_hero: String = "liubei") -> void:
	_title_lbl.text = "万象图鉴  ·  英雄 · 神装 · 峡谷法则"
	_clear()

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_content.add_child(tabs)
	var holder := ScrollContainer.new()
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(holder)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	holder.add_child(list)

	var render_heroes := func():
		for c in list.get_children():
			list.remove_child(c)
			c.queue_free()
		for hid in HeroData.HERO_ORDER:
			var h := HeroData.get_hero(hid)
			var st: Dictionary = h["stats"]
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _surface(Color("1c2c26") if hid == focus_hero else Color("15221e"), 12, 12, 10))
			list.add_child(card)
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 12)
			card.add_child(hb)
			var badge := BattleRoster.portrait(52)
			(badge.get_child(0) as HeroPortraitBadge).setup(hid)
			hb.add_child(badge)
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_theme_constant_override("separation", 3)
			hb.add_child(vb)
			vb.add_child(_lbl("%s · %s  [%s | %s | 难度 %d/10]" % [h["name"], h["title"], h["role"], h["lane_hint"], h["ratings"]["difficulty"]], 14, GOLD))
			vb.add_child(_lbl("初始: 生命%.0f(+%.0f/级) | 攻%.0f(+%.1f) | 护甲%.0f | 移速%.1f | 射程%.1f" % [st["max_hp"], st["hp_growth"], st["ad"], st["ad_growth"], st["armor"], st["move_speed"], st["attack_range"]], 12, IVORY))
			vb.add_child(_lbl("被动[%s]：%s" % [h["passive"]["name"], h["passive"]["desc"]], 11, MUTED))

	var render_items := func():
		for c in list.get_children():
			list.remove_child(c)
			c.queue_free()
		for cat in ["打野", "游走", "移动", "攻击", "法术", "防御", "散件"]:
			list.add_child(_lbl("【%s】" % cat, 15, GOLD))
			for item in ItemData.get_items_by_category(cat):
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				list.add_child(row)
				var tr := TextureRect.new()
				tr.texture = BattleIcons.icon(item["id"])
				tr.custom_minimum_size = Vector2(30, 30)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				row.add_child(tr)
				var info := _lbl("%s (%d金)：%s" % [item["name"], item["cost"], item["desc"]], 12, IVORY)
				info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(info)

	var render_rules := func():
		for c in list.get_children():
			list.remove_child(c)
			c.queue_free()
		var rules := [
			["时间轴机制", "02:00 暴君与主宰降临；04:00 外塔前期保护解除；10:00 暗影进化；20:00 风暴龙王降临！"],
			["野区与Buff转移", "击杀持红/蓝Buff敌方英雄可直接缴获继承剩余时长；打野刀额外对野伤+40%、经验+30%且击杀野怪可叠层，并将惩击升级为寒冰惩击。"],
			["战争迷雾与视野", "非草丛敌人超出己方英雄/防御塔/兵线/视野之灵照亮半径会进入迷雾隐藏；破二塔后会于野区巡逻视野之灵。"],
			["大乔大招与主动装", "购买辉月/纯净苍穹/救赎之翼/奔狼纹章后可按 [Z] 主动释放；友方大乔开启沧海之门时按 [G] 可一键参团。"],
			["操作与快捷键", "WASD/右键移动，Q/E/R 技能，F 召唤师，Space 普攻，N 补刀，M 推塔，T 全景大地图，Tab 战绩板，C 详细属性。"],
		]
		for r in rules:
			var p := PanelContainer.new()
			p.add_theme_stylebox_override("panel", _surface(Color("162420"), 12, 12, 10))
			list.add_child(p)
			var vb := VBoxContainer.new()
			p.add_child(vb)
			vb.add_child(_lbl(r[0], 14, GOLD))
			var body := _lbl(r[1], 12, IVORY)
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(body)

	var grp := ButtonGroup.new()
	for spec in [["英雄大全", render_heroes], ["神装图鉴", render_items], ["峡谷机制", render_rules]]:
		var b := Button.new()
		b.text = spec[0]
		b.toggle_mode = true
		b.button_group = grp
		b.button_pressed = spec[0] == "英雄大全"
		b.pressed.connect(spec[1])
		tabs.add_child(b)
	render_heroes.call()
	visible = true


# === 3. 荣耀生涯：段位 / 英雄熟练度 / 成就墙 ===
func open_career() -> void:
	_title_lbl.text = "荣耀生涯  ·  段位 · 熟练度 · 成就"
	_clear()

	var rank := ArcanaData.get_rank_info(GameState.rank_stars)
	var total_games := GameState.match_history.size()
	var wins := 0
	for r in GameState.match_history:
		if bool(r.get("won", false)):
			wins += 1
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", _surface(Color("172824"), 14, 16, 12))
	_content.add_child(banner)
	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 24)
	banner.add_child(bhb)
	bhb.add_child(_lbl("当前段位：%s" % rank["label"], 22, rank["color"]))
	bhb.add_child(_lbl("历史MVP：%d 次  |  累计推塔：%d  |  点赞：%d  |  最近战绩：%d/%d 胜" % [GameState.lifetime_mvps, GameState.lifetime_towers, GameState.lifetime_likes, wins, total_games], 14, IVORY))

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	_content.add_child(split)

	var left := PanelContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_stylebox_override("panel", _surface(Color("14211e"), 14, 12, 10))
	split.add_child(left)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 6)
	left.add_child(lvb)
	lvb.add_child(_lbl("三国英雄熟练度", 15, GOLD))
	for hid in HeroData.HERO_ORDER:
		var h := HeroData.get_hero(hid)
		var hs: Dictionary = GameState.hero_stats.get(hid, {})
		var pts := int(hs.get("mastery", 0))
		var mi := ArcanaData.get_hero_mastery_info(pts)
		var g := int(hs.get("games", 0))
		var w := int(hs.get("wins", 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		lvb.add_child(row)
		var port := BattleRoster.portrait(34)
		(port.get_child(0) as HeroPortraitBadge).setup(hid)
		row.add_child(port)
		row.add_child(_lbl("%s" % h["name"], 13, IVORY))
		row.add_child(_lbl("[%s %d点]" % [mi["title"], pts], 12, mi["color"]))
		var rec_lbl := _lbl("%d胜/%d场 | 最高%.1f分" % [w, g, float(hs.get("best_score", 0.0))], 11, MUTED)
		rec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(rec_lbl)

	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", _surface(Color("14211e"), 14, 12, 10))
	split.add_child(right)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 6)
	right.add_child(rvb)
	rvb.add_child(_lbl("沙场成就徽章 (%d/%d)" % [GameState.achievements.size(), ArcanaData.ACHIEVEMENTS.size()], 15, GOLD))
	for ach in ArcanaData.ACHIEVEMENTS:
		var aid: String = ach["id"]
		var unlocked := GameState.achievements.has(aid)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _surface(Color("223226") if unlocked else Color("18201e"), 8, 10, 6))
		rvb.add_child(card)
		var hb := HBoxContainer.new()
		card.add_child(hb)
		var nl := _lbl(("★ " if unlocked else "○ ") + String(ach["name"]), 13, GOLD if unlocked else MUTED)
		nl.custom_minimum_size.x = 120
		hb.add_child(nl)
		var dl := _lbl(String(ach["desc"]) + (" · " + String(GameState.achievements[aid]) if unlocked else ""), 12, IVORY if unlocked else Color("6a7870"))
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(dl)

	visible = true


# === 4. 单局历史战绩10人详情回看 ===
func open_history_detail(rec: Dictionary) -> void:
	var res_txt := "蜀汉凯旋" if bool(rec.get("won", false)) else "惜败沙场"
	_title_lbl.text = "%s · %s (%s | %s)" % [res_txt, String(rec.get("hero_name", "")), String(rec.get("mode", "")), String(rec.get("duration", ""))]
	_clear()

	_content.add_child(_lbl(
		"K/D/A: %d/%d/%d  |  经济: %d  |  评分: %.1f  |  推塔: %d  |  参团: %d%%  |  MVP: %s" % [
			int(rec.get("kills", 0)), int(rec.get("deaths", 0)), int(rec.get("assists", 0)),
			int(rec.get("gold", 0)), float(rec.get("player_score", 0.0)),
			int(rec.get("towers", 0)), int(rec.get("participation", 0)), String(rec.get("mvp", ""))
		],
		14, GOLD
	))

	var roster: Variant = rec.get("roster", null)
	if roster is Array and not (roster as Array).is_empty():
		var br := BattleRoster.new()
		_content.add_child(br)
		br.set_entries(roster as Array)
	else:
		_content.add_child(_lbl("该早期对局未保存 10 人出装快照（新完成对局将完整记录全部 10 人数据）。", 14, MUTED))

	visible = true
