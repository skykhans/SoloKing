extends ColorRect

signal play_again_requested
signal return_to_menu_requested

const LANDSCAPE := preload("res://assets/art/mountain-pass.res")
const BattleRoster := preload("res://scripts/ui/BattleRoster.gd")
const IVORY := Color("f5e9d2")
const MUTED := Color("b9bcae")
const GOLD := Color("e6c180")
const BLUE := Color("8acbd7")
const RED := Color("ec9584")


func present(result: Dictionary, player: HeroUnit, mvp: HeroUnit, blue_score: int, red_score: int) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	color = Color(0.022, 0.038, 0.034, 0.80)
	var won: bool = result["won"]
	var accent := GOLD if won else RED
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 1016
	var frame_style := BattleRoster.surface(Color("121d1a"), 22, 0, 0)
	frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	frame_style.shadow_size = 14
	frame.add_theme_stylebox_override("panel", frame_style)
	center.add_child(frame)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	frame.add_child(layout)
	var diff_tag := String(result.get("difficulty_name", ""))
	var mode_line := ("%s  ·  %s" % [diff_tag, result["mode"]]) if diff_tag != "" else String(result["mode"])
	_build_header(layout, won, accent, mode_line, result["duration"])

	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 24)
	inset.add_theme_constant_override("margin_right", 24)
	inset.add_theme_constant_override("margin_top", 10)
	inset.add_theme_constant_override("margin_bottom", 16)
	layout.add_child(inset)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	inset.add_child(body)

	var score := HBoxContainer.new()
	score.alignment = BoxContainer.ALIGNMENT_CENTER
	score.add_theme_constant_override("separation", 18)
	body.add_child(score)
	_label(score, "蜀汉", 16, BLUE)
	_label(score, str(blue_score), 26, BLUE)
	_label(score, "—", 16, MUTED)
	_label(score, str(red_score), 26, RED)
	_label(score, "敌军", 16, RED)
	var rank_lbl := String(result.get("rank_label", ""))
	if rank_lbl != "":
		var delta := int(result.get("star_delta", 0))
		var d_str := (" (+%d★)" % delta) if delta > 0 else ((" (%d★)" % delta) if delta < 0 else "")
		_label(score, "段位: %s%s" % [rank_lbl, d_str], 13, GOLD)

	var achs: Array = result.get("new_achievements", [])
	if not achs.is_empty():
		var ach_names: Array[String] = []
		for a in achs:
			ach_names.append(String(a))
		_label(body, "解锁成就：" + " · ".join(ach_names), 13, Color("ffe270"))

	var people := HBoxContainer.new()
	people.add_theme_constant_override("separation", 12)
	body.add_child(people)
	var p_score := float(result.get("player_score", 0.0))
	var p_extra := "Lv.%d  ·  评分 %.1f" % [player.level, p_score] if p_score > 0.0 else "Lv.%d" % player.level
	_add_portrait(people, player, "出战英雄", p_extra, BLUE)
	_add_portrait(people, mvp, "本场最佳 MVP", "%d / %d / %d" % [mvp.kills, mvp.deaths, mvp.assists], GOLD)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	body.add_child(stats)
	_add_stat(stats, "击杀 / 死亡 / 助攻", "%d / %d / %d" % [result["kills"], result["deaths"], result["assists"]], IVORY)
	_add_stat(stats, "总经济", str(result["gold"]), GOLD)
	_add_stat(stats, "对英雄伤害", str(result["damage"]), IVORY)
	_add_stat(stats, "推塔", str(result.get("towers", 0)), IVORY)
	var participation := int(result.get("participation", 0))
	var participation_stat := _add_stat(stats, "参团率", "%d%%" % participation, BLUE)
	var rate := ProgressBar.new()
	rate.custom_minimum_size.y = 4
	rate.show_percentage = false
	rate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rate.add_theme_stylebox_override("background", BattleRoster.surface(Color("263a36"), 2, 0, 0))
	rate.add_theme_stylebox_override("fill", BattleRoster.surface(Color("649fae"), 2, 0, 0))
	rate.value = participation
	participation_stat.add_child(rate)
	_add_stat(stats, "承伤", str(result.get("damage_taken", 0)), IVORY)

	var roster: Array = result.get("roster", [])
	if not roster.is_empty():
		var tabs_row := HBoxContainer.new()
		tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
		tabs_row.add_theme_constant_override("separation", 8)
		body.add_child(tabs_row)
		var b_roster := Button.new()
		b_roster.text = "战绩与出装总览"
		b_roster.toggle_mode = true
		b_roster.button_pressed = true
		b_roster.add_theme_font_size_override("font_size", 12)
		var b_charts := Button.new()
		b_charts.text = "伤害 / 承伤数据对比图"
		b_charts.toggle_mode = true
		b_charts.add_theme_font_size_override("font_size", 12)
		tabs_row.add_child(b_roster)
		tabs_row.add_child(b_charts)

		var lineup := BattleRoster.new()
		body.add_child(lineup)
		lineup.set_entries(roster)

		var charts := _build_comparison_charts(roster)
		charts.visible = false
		body.add_child(charts)

		b_roster.pressed.connect(func():
			b_roster.set_pressed_no_signal(true)
			b_charts.set_pressed_no_signal(false)
			lineup.visible = true
			charts.visible = false
		)
		b_charts.pressed.connect(func():
			b_charts.set_pressed_no_signal(true)
			b_roster.set_pressed_no_signal(false)
			lineup.visible = false
			charts.visible = true
		)

		# 战后点赞互动行
		var like_targets: Array[Dictionary] = []
		for raw_e in roster:
			var e: Dictionary = raw_e
			if not bool(e.get("is_player", false)) and int(e.get("team", 0)) == player.team:
				like_targets.append(e)
		if like_targets.is_empty():
			for raw_e in roster:
				var e: Dictionary = raw_e
				if not bool(e.get("is_player", false)):
					like_targets.append(e)
					break
		if not like_targets.is_empty():
			var like_row := HBoxContainer.new()
			like_row.alignment = BoxContainer.ALIGNMENT_CENTER
			like_row.add_theme_constant_override("separation", 8)
			body.add_child(like_row)
			_label(like_row, "点赞队友：" if like_targets[0]["team"] == player.team else "致敬对手：", 12, MUTED)
			var like_status := _label(like_row, "", 12, GOLD)
			like_status.visible = false
			for idx in mini(4, like_targets.size()):
				var entry: Dictionary = like_targets[idx]
				var tname: String = String(entry.get("name", "队友"))
				var is_mvp_t := String(entry.get("medal", "")) == "MVP"
				var lb := Button.new()
				lb.text = ("★ %s" % tname) if is_mvp_t else ("赞 %s" % tname)
				lb.custom_minimum_size = Vector2(96, 28)
				lb.add_theme_font_size_override("font_size", 11)
				lb.add_theme_stylebox_override("normal", BattleRoster.surface(Color("1c2d29"), 8, 8, 4))
				lb.add_theme_stylebox_override("hover", BattleRoster.surface(Color("2b423c"), 8, 8, 4))
				lb.pressed.connect(func():
					lb.disabled = true
					lb.text = "✓ 已赞 %s" % tname
					lb.add_theme_color_override("font_disabled_color", GOLD)
					GameState.record_like()
					AudioSynth.play("ui_click", -8.0)
					like_status.text = "已向 %s 送出点赞 (+1)" % tname
					like_status.visible = true
				)
				like_row.add_child(lb)
			like_status.get_parent().move_child(like_status, like_row.get_child_count() - 1)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	body.add_child(actions)

	var back := Button.new()
	back.text = "返回大厅"
	back.custom_minimum_size = Vector2(148, 44)
	back.pressed.connect(func(): return_to_menu_requested.emit())
	actions.add_child(back)

	var again := Button.new()
	again.text = "再战一局"
	again.custom_minimum_size = Vector2(168, 44)
	again.add_theme_stylebox_override("normal", BattleRoster.surface(Color("765a33"), 10, 12, 6))
	again.add_theme_stylebox_override("hover", BattleRoster.surface(Color("94703e"), 10, 12, 6))
	again.add_theme_stylebox_override("pressed", BattleRoster.surface(Color("604829"), 10, 12, 6))
	again.pressed.connect(func(): play_again_requested.emit())
	actions.add_child(again)

	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _build_header(parent: VBoxContainer, won: bool, accent: Color, mode: String, duration: String) -> void:
	var header := Panel.new()
	header.custom_minimum_size.y = 124
	header.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	var mask := BattleRoster.surface(Color.WHITE, 0, 0, 0)
	mask.corner_radius_top_left = 22
	mask.corner_radius_top_right = 22
	header.add_theme_stylebox_override("panel", mask)
	parent.add_child(header)

	var vista := TextureRect.new()
	vista.texture = LANDSCAPE
	vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vista.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vista.modulate = Color("d4c7a1") if won else Color("b88c7c")
	header.add_child(vista)
	vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.56, 1.0])
	gradient.colors = PackedColorArray([Color(0.055, 0.065, 0.055, 0.42), Color(0.055, 0.065, 0.055, 0.70), Color("121d1a")])
	var shading := GradientTexture2D.new()
	shading.gradient = gradient
	shading.fill_to = Vector2(0.0, 1.0)
	var shade := TextureRect.new()
	shade.texture = shading
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var headlines := VBoxContainer.new()
	headlines.alignment = BoxContainer.ALIGNMENT_CENTER
	headlines.add_theme_constant_override("separation", 1)
	header.add_child(headlines)
	headlines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := _label(headlines, "蜀汉凯旋" if won else "惜败沙场", 52, accent)
	title.add_theme_color_override("font_shadow_color", Color("181812"))
	title.add_theme_constant_override("shadow_offset_y", 3)
	_label(headlines, "%s  ·  %s" % [mode, duration], 16, IVORY)


func _add_portrait(parent: HBoxContainer, hero: HeroUnit, caption: String, details: String, color: Color) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", BattleRoster.surface(Color("1d2a24"), 14, 12, 7))
	parent.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var portrait := BattleRoster.portrait(48)
	var badge := portrait.get_child(0) as HeroPortraitBadge
	badge.setup(hero.hero_id, hero.team)
	row.add_child(portrait)
	portrait.tooltip_text = hero.unit_name
	var labels := VBoxContainer.new()
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.add_theme_constant_override("separation", 2)
	row.add_child(labels)
	_label(labels, caption, 13, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label(labels, details, 18, IVORY).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _add_stat(parent: HBoxContainer, caption: String, value: String, color: Color) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", BattleRoster.surface(Color("182621"), 12, 10, 6))
	parent.add_child(card)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 0)
	card.add_child(labels)
	_label(labels, value, 23, color)
	_label(labels, caption, 12, MUTED)
	return labels


func _label(parent: Control, text: String, font_size: int, tint: Color) -> Label:
	var label := BattleRoster.caption_label(text, font_size, tint)
	parent.add_child(label)
	return label


func _build_comparison_charts(roster: Array) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	var max_dmg := 1.0
	var max_tk := 1.0
	for raw_e in roster:
		var e: Dictionary = raw_e
		max_dmg = maxf(max_dmg, float(e.get("damage", 0)))
		max_tk = maxf(max_tk, float(e.get("damage_taken", 0)))
	for t_id in [GameState.TEAM_BLUE, GameState.TEAM_RED]:
		var shell := PanelContainer.new()
		shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg := Color("192b2b") if t_id == GameState.TEAM_BLUE else Color("2b2422")
		shell.add_theme_stylebox_override("panel", BattleRoster.surface(bg, 14, 10, 8))
		box.add_child(shell)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		shell.add_child(vb)
		_label(vb, "蜀汉 · 输出/承伤分布" if t_id == GameState.TEAM_BLUE else "敌军 · 输出/承伤分布", 13, BLUE if t_id == GameState.TEAM_BLUE else RED)
		for raw_e in roster:
			var e: Dictionary = raw_e
			if int(e.get("team", 0)) != t_id:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			vb.add_child(row)
			var n_lbl := BattleRoster.caption_label("%s (%.1f)" % [e["name"], float(e.get("score", 6.0))], 11, GOLD if bool(e.get("is_player", false)) else IVORY)
			n_lbl.custom_minimum_size.x = 92
			n_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			row.add_child(n_lbl)

			var bars := VBoxContainer.new()
			bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bars.add_theme_constant_override("separation", 2)
			row.add_child(bars)

			var dmg_bar := ProgressBar.new()
			dmg_bar.custom_minimum_size.y = 6
			dmg_bar.show_percentage = false
			dmg_bar.add_theme_stylebox_override("background", BattleRoster.surface(Color("15201e"), 2, 0, 0))
			dmg_bar.add_theme_stylebox_override("fill", BattleRoster.surface(Color("e6905c"), 2, 0, 0))
			dmg_bar.value = float(e.get("damage", 0)) * 100.0 / max_dmg
			bars.add_child(dmg_bar)

			var tk_bar := ProgressBar.new()
			tk_bar.custom_minimum_size.y = 5
			tk_bar.show_percentage = false
			tk_bar.add_theme_stylebox_override("background", BattleRoster.surface(Color("15201e"), 2, 0, 0))
			tk_bar.add_theme_stylebox_override("fill", BattleRoster.surface(Color("5ab8a8"), 2, 0, 0))
			tk_bar.value = float(e.get("damage_taken", 0)) * 100.0 / max_tk
			bars.add_child(tk_bar)

			var nums := BattleRoster.caption_label("%d / %d" % [int(e.get("damage", 0)), int(e.get("damage_taken", 0))], 10, MUTED)
			nums.custom_minimum_size.x = 84
			nums.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(nums)
	return box
