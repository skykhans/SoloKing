extends ColorRect

signal play_again_requested
signal return_to_menu_requested

const LANDSCAPE := preload("res://assets/art/mountain-pass.res")
const IVORY := Color("f5e9d2")
const MUTED := Color("b9bcae")
const GOLD := Color("e6c180")
const BLUE := Color("8acbd7")
const RED := Color("ec9584")


func present(result: Dictionary, player: HeroUnit, mvp: HeroUnit, blue_score: int, red_score: int) -> void:
	color = Color(0.022, 0.038, 0.034, 0.80)
	var won: bool = result["won"]
	var accent := GOLD if won else RED
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 752
	var frame_style := _style(Color("121d1a"), accent.darkened(0.52), 1, 1)
	frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	frame_style.shadow_size = 14
	frame.add_theme_stylebox_override("panel", frame_style)
	center.add_child(frame)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 0)
	frame.add_child(layout)
	_build_header(layout, won, accent, result["mode"], result["duration"])

	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 28)
	inset.add_theme_constant_override("margin_right", 28)
	inset.add_theme_constant_override("margin_top", 18)
	inset.add_theme_constant_override("margin_bottom", 24)
	layout.add_child(inset)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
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

	var people := HBoxContainer.new()
	people.add_theme_constant_override("separation", 12)
	body.add_child(people)
	_add_portrait(people, player, "出战英雄", "%s · %d 级" % [player.unit_name, player.level], BLUE)
	_add_portrait(people, mvp, "本场最佳", "%s  ·  %d / %d / %d" % [mvp.unit_name, mvp.kills, mvp.deaths, mvp.assists], GOLD)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	body.add_child(stats)
	_add_stat(stats, "击杀 / 死亡 / 助攻", "%d / %d / %d" % [result["kills"], result["deaths"], result["assists"]], IVORY)
	_add_stat(stats, "总经济", str(result["gold"]), GOLD)
	_add_stat(stats, "对英雄伤害", str(result["damage"]), IVORY)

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
	again.add_theme_stylebox_override("normal", _style(Color("765a33"), GOLD, 12, 6))
	again.add_theme_stylebox_override("hover", _style(Color("94703e"), Color("ffe1a2"), 12, 6))
	again.add_theme_stylebox_override("pressed", _style(Color("604829"), GOLD, 12, 6))
	again.pressed.connect(func(): play_again_requested.emit())
	actions.add_child(again)

	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _build_header(parent: VBoxContainer, won: bool, accent: Color, mode: String, duration: String) -> void:
	var header := Control.new()
	header.custom_minimum_size.y = 166
	header.clip_contents = true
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
	card.add_theme_stylebox_override("panel", _style(Color("1d2a24"), Color("394539"), 12, 9))
	parent.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var badge := HeroPortraitBadge.new()
	badge.custom_minimum_size = Vector2(52, 52)
	badge.setup(hero.hero_id, hero.team)
	row.add_child(badge)
	var labels := VBoxContainer.new()
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.add_theme_constant_override("separation", 2)
	row.add_child(labels)
	_label(labels, caption, 13, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_label(labels, details, 18, IVORY).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func _add_stat(parent: HBoxContainer, caption: String, value: String, color: Color) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style(Color("101916"), Color("354137"), 8, 7))
	parent.add_child(card)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 0)
	card.add_child(labels)
	_label(labels, value, 27, color)
	_label(labels, caption, 14, MUTED)


func _label(parent: Control, text: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


func _style(fill: Color, border: Color, horizontal_margin: int, vertical_margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.content_margin_left = horizontal_margin
	style.content_margin_right = horizontal_margin
	style.content_margin_top = vertical_margin
	style.content_margin_bottom = vertical_margin
	return style
