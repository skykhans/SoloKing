class_name TrainingOverlay
extends PanelContainer

const Art := preload("res://scripts/ui/BattleIcons.gd")
const Roster := preload("res://scripts/ui/BattleRoster.gd")
const GOLD := Color("e6c180")
const IVORY := Color("f5e9d2")
const MUTED := Color("a9bbb0")
const MODES := [
	["零冷却", &"training_no_cd", &"training_toggle_no_cd", "关闭", "开启"],
	["无敌", &"training_god_mode", &"training_toggle_god_mode", "关闭", "开启"],
	["敌将", &"training_dummy_active", &"training_toggle_dummy_ai", "木桩", "实战"],
	["兵线", &"training_waves_paused", &"training_toggle_waves", "运行", "暂停"],
]

var _arena: Node3D
var _body: VBoxContainer
var _total_label: Label
var _dps_label: Label
var _mode_buttons: Array[Button] = []


func _init() -> void:
	hide()
	custom_minimum_size.x = 226
	add_theme_stylebox_override("panel", Roster.surface(Color("14211ef7"), 17, 11, 9))

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 9)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Roster.caption_label("训练营", 16, IVORY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var collapse := _add_button(header, "收起")
	collapse.flat = true
	collapse.pressed.connect(func():
		_body.visible = not _body.visible
		collapse.text = "收起" if _body.visible else "展开"
		reset_size()
	)

	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	root.add_child(_body)

	var readout := PanelContainer.new()
	readout.add_theme_stylebox_override("panel", Roster.surface(Color("253730"), 11, 7, 5))
	_body.add_child(readout)
	var metrics := HBoxContainer.new()
	readout.add_child(metrics)
	_total_label = _add_metric(metrics, "总伤害")
	_dps_label = _add_metric(metrics, "每秒伤害")

	var modes := VBoxContainer.new()
	modes.add_theme_constant_override("separation", 5)
	_body.add_child(modes)
	for index in MODES.size():
		var row := HBoxContainer.new()
		modes.add_child(row)
		var label := Roster.caption_label(MODES[index][0], 13, IVORY)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button := _add_button(row, "")
		button.custom_minimum_size.x = 62
		button.toggle_mode = true
		button.pressed.connect(func(): _paint_mode(index, bool(_arena.call(MODES[index][2]))))
		_mode_buttons.append(button)
		_paint_mode(index, false)

	var actions := GridContainer.new()
	actions.columns = 2
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 5)
	_body.add_child(actions)
	_add_action(actions, "+1000 金", "pouch", "为当前英雄增加 1000 金币", func(): _arena.call("training_add_gold", 1000))
	_add_action(actions, "升到满级", "tome", "将当前英雄提升至 15 级", func(): _arena.call("training_max_level"))
	_add_action(actions, "立即发兵", "minion", "立即生成一波兵线", func(): _arena.call("training_spawn_wave_now"))
	_add_action(actions, "刷新野怪", "smite", "刷新野怪与野区首领", func(): _arena.call("training_reset_jungle"))
	_add_action(actions, "回满敌将", "heal", "回满敌将生命和法力，并清除技能冷却", func(): _arena.call("training_clear_enemy_cd"))
	_add_action(actions, "清零伤害", "scoreboard", "清零总伤害与每秒伤害", func():
		_arena.call("training_reset_dps")
		refresh_stats()
	)


func bind_arena(arena: Node3D) -> void:
	_arena = arena
	visible = arena != null and bool(arena.get("is_training"))
	if visible:
		for index in MODES.size():
			_paint_mode(index, bool(_arena.get(MODES[index][1])))
		refresh_stats()


func refresh_stats() -> void:
	if not visible or _arena == null:
		return
	_total_label.text = str(roundi(float(_arena.get("training_dps_damage"))))
	_dps_label.text = str(roundi(float(_arena.call("get_training_dps"))))


func _paint_mode(index: int, enabled: bool) -> void:
	var button := _mode_buttons[index]
	button.set_pressed_no_signal(enabled)
	button.text = MODES[index][4] if enabled else MODES[index][3]


func _add_metric(parent: HBoxContainer, title: String) -> Label:
	var metric := VBoxContainer.new()
	metric.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	metric.add_theme_constant_override("separation", 0)
	parent.add_child(metric)
	var value := Roster.caption_label("0", 19, GOLD)
	metric.add_child(value)
	metric.add_child(Roster.caption_label(title, 11, MUTED))
	return value


func _add_button(parent: Control, text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 25
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", IVORY)
	button.add_theme_color_override("font_pressed_color", Color("211b11"))
	button.add_theme_color_override("font_hover_pressed_color", Color("211b11"))
	button.add_theme_stylebox_override("normal", Roster.surface(Color("25342f"), 10, 6, 2))
	button.add_theme_stylebox_override("hover", Roster.surface(Color("394c43"), 10, 6, 2))
	button.add_theme_stylebox_override("pressed", Roster.surface(Color("c1a26c"), 10, 6, 2))
	button.add_theme_stylebox_override("hover_pressed", Roster.surface(GOLD, 10, 6, 2))
	parent.add_child(button)
	return button


func _add_action(parent: GridContainer, text: String, icon_id: String, hint: String, action: Callable) -> void:
	var button := _add_button(parent, text)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 30
	button.icon = Art.icon(icon_id)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 16)
	button.tooltip_text = hint
	button.pressed.connect(action)
