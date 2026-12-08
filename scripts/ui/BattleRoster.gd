extends HBoxContainer

const Icons := preload("res://scripts/ui/BattleIcons.gd")
const BLUE := Color("8acbd7")
const RED := Color("ec9584")
const GOLD := Color("e6c180")
const IVORY := Color("f5e9d2")
const MUTED := Color("a7b9af")
const COLUMN_WIDTHS := [64, 62, 54, 56, 56, 142]

var _lists: Dictionary[int, VBoxContainer] = {}
var _headings: Dictionary[int, Label] = {}
var _rows: Dictionary[int, Array] = {}


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_add_team(GameState.TEAM_BLUE, "蜀汉", BLUE, Color("192b2b"))
	_add_team(GameState.TEAM_RED, "敌军", RED, Color("2b2422"))


func set_entries(entries: Array) -> void:
	var count := {GameState.TEAM_BLUE: 0, GameState.TEAM_RED: 0}
	for entry in entries:
		var team: int = entry["team"]
		var rows := _rows[team]
		var index: int = count[team]
		if index == rows.size():
			var row := _create_hero_row()
			_lists[team].add_child(row)
			rows.append(row)
		rows[index].show()
		rows[index].update_entry(entry)
		count[team] += 1
	for team in _rows:
		for index in range(count[team], _rows[team].size()):
			_rows[team][index].hide()


func set_tower_counts(blue: int, red: int, total: int) -> void:
	_headings[GameState.TEAM_BLUE].text = "蜀汉   ·   外塔 %d/%d" % [blue, total]
	_headings[GameState.TEAM_RED].text = "敌军   ·   外塔 %d/%d" % [red, total]


func _add_team(team: int, caption: String, accent: Color, background: Color) -> void:
	var shell := PanelContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_theme_stylebox_override("panel", surface(background, 15, 8, 5))
	add_child(shell)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	shell.add_child(list)
	var heading := caption_label(caption, 15, accent)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	list.add_child(heading)
	_headings[team] = heading
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 4)
	list.add_child(columns)
	var titles := ["英雄", "击杀/死/助", "经济", "输出", "承伤", "装备"]
	for index in titles.size():
		var column := caption_label(titles[index], 11, MUTED)
		column.custom_minimum_size.x = COLUMN_WIDTHS[index]
		columns.add_child(column)
	_lists[team] = list
	_rows[team] = []


static func surface(fill: Color, radius: int, horizontal: int, vertical: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style


static func caption_label(text: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	return label


static func portrait(side: float) -> Panel:
	var mask := Panel.new()
	mask.custom_minimum_size = Vector2.ONE * side
	mask.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.add_theme_stylebox_override("panel", surface(Color.WHITE, roundi(side * 0.22), 0, 0))
	var badge := HeroPortraitBadge.new()
	badge.show_border = false
	mask.add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -1)
	return mask


func _create_hero_row() -> HeroRow:
	var row := HeroRow.new()
	row._me = surface(Color("384237"), 9, 0, 0)
	row.custom_minimum_size.y = 35
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	row.add_child(line)
	var identity := HBoxContainer.new()
	identity.custom_minimum_size.x = COLUMN_WIDTHS[0]
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	identity.add_theme_constant_override("separation", 3)
	line.add_child(identity)
	row._portrait = portrait(30)
	identity.add_child(row._portrait)
	row._level = caption_label("", 10, MUTED)
	identity.add_child(row._level)
	for column in range(1, 5):
		var value := caption_label("", 13, GOLD if column == 2 else IVORY)
		value.custom_minimum_size.x = COLUMN_WIDTHS[column]
		line.add_child(value)
		row._values.append(value)
	var gear := HBoxContainer.new()
	gear.custom_minimum_size.x = COLUMN_WIDTHS[5]
	gear.add_theme_constant_override("separation", 2)
	line.add_child(gear)
	for slot in 6:
		var item := TextureRect.new()
		item.custom_minimum_size = Vector2(22, 22)
		item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item.mouse_filter = Control.MOUSE_FILTER_PASS
		gear.add_child(item)
		row._items.append(item)
	return row


class HeroRow extends PanelContainer:
	var _me: StyleBoxFlat = null
	var _plain := StyleBoxEmpty.new()
	var _portrait: Panel
	var _level: Label
	var _values: Array[Label] = []
	var _items: Array[TextureRect] = []

	func update_entry(entry: Dictionary) -> void:
		var side: int = entry["team"]
		var hero_id: String = entry["hero_id"]
		var badge := _portrait.get_child(0) as HeroPortraitBadge
		if badge.hero_id != hero_id or badge.team != side:
			badge.setup(hero_id, side)
		var is_player: bool = entry.get("is_player", false)
		add_theme_stylebox_override("panel", _me if is_player else _plain)
		var medal := String(entry.get("medal", ""))
		var medal_tag := (" · " + medal) if medal != "" else ""
		_portrait.tooltip_text = "%s%s · %d 级%s" % [
			entry["name"], "（你）" if is_player else "", entry["level"], medal_tag,
		]
		var score_val: Variant = entry.get("score", null)
		if score_val != null:
			_level.text = ("%.1f★" % float(score_val)) if medal == "MVP" else "%.1f" % float(score_val)
			_level.add_theme_color_override("font_color", GOLD if medal != "" else MUTED)
		else:
			_level.text = "Lv.%d" % entry["level"]
			_level.add_theme_color_override("font_color", MUTED)
		_values[0].text = "%d/%d/%d" % [entry["kills"], entry["deaths"], entry["assists"]]
		_values[1].text = str(entry["gold"])
		_values[2].text = str(entry["damage"])
		_values[3].text = str(entry["damage_taken"])
		var equipped: Array = entry["equipment"]
		for slot in _items.size():
			var item := _items[slot]
			item.visible = slot < equipped.size()
			if item.visible:
				var texture := Icons.icon(equipped[slot])
				if item.texture != texture:
					var data := ItemData.get_item(equipped[slot])
					item.texture = texture
					item.tooltip_text = "%s\n%s" % [data["name"], data["desc"]]
