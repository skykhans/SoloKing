class_name DeathRecapPanel
extends PanelContainer

const Art := preload("res://scripts/ui/BattleIcons.gd")
const Roster := preload("res://scripts/ui/BattleRoster.gd")
const IVORY := Color("f5e9d2")
const MUTED := Color("b1bfb4")
const GOLD := Color("e6c180")
const DAMAGE_TYPES := ["physical", "magic", "true"]
const DAMAGE_NAMES := ["物理", "法术", "真实"]
const DAMAGE_COLORS := [Color("e29a78"), Color("8bbff0"), Color("f5e5bd")]

var _total_label: Label
var _segments: Array[ColorRect] = []
var _damage_labels: Array[Label] = []
var _rows_box: VBoxContainer


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	add_theme_stylebox_override("panel", Roster.surface(Color("14211ef7"), 18, 14, 12))

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(header)
	var title := Roster.caption_label("阵亡回顾", 17, IVORY)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_total_label = Roster.caption_label("", 13, GOLD)
	header.add_child(_total_label)

	var breakdown_bar := PanelContainer.new()
	breakdown_bar.custom_minimum_size.y = 7
	breakdown_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	breakdown_bar.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	breakdown_bar.add_theme_stylebox_override("panel", Roster.surface(Color.WHITE, 4, 0, 0))
	body.add_child(breakdown_bar)
	var segments := HBoxContainer.new()
	segments.mouse_filter = Control.MOUSE_FILTER_IGNORE
	segments.add_theme_constant_override("separation", 0)
	breakdown_bar.add_child(segments)

	var legend := HBoxContainer.new()
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(legend)
	for index in DAMAGE_TYPES.size():
		var segment := ColorRect.new()
		segment.color = DAMAGE_COLORS[index]
		segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segments.add_child(segment)
		_segments.append(segment)

		var label := Roster.caption_label("", 12, DAMAGE_COLORS[index])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		legend.add_child(label)
		_damage_labels.append(label)

	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 5)
	_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_rows_box)


func present_log(damage_log: Array) -> void:
	for child in _rows_box.get_children():
		_rows_box.remove_child(child)
		child.queue_free()

	var sources: Dictionary = {}
	var breakdown := {"physical": 0.0, "magic": 0.0, "true": 0.0}
	var total := 0.0
	for hit: Dictionary in damage_log:
		var amount := float(hit.get("amount", 0.0))
		if amount <= 0.0:
			continue
		total += amount
		var kind := String(hit.get("dmg_type", "physical"))
		if not breakdown.has(kind):
			kind = "physical"
		breakdown[kind] += amount
		var source_name := String(hit.get("name", "未知来源"))
		var source: Dictionary = sources.get(source_name, {
			"name": source_name, "amount": 0.0, "hero_id": String(hit.get("hero_id", "")),
		})
		source["amount"] += amount
		sources[source_name] = source

	visible = total > 1.0
	if not visible:
		return

	_total_label.text = "最近承伤  %d" % roundi(total)
	for index in DAMAGE_TYPES.size():
		var share: float = breakdown[DAMAGE_TYPES[index]] / total
		_segments[index].visible = share > 0.0
		if share > 0.0:
			_segments[index].size_flags_stretch_ratio = share
		_damage_labels[index].text = "%s  %.0f%%" % [DAMAGE_NAMES[index], share * 100.0]

	var ranked := sources.values()
	ranked.sort_custom(func(a: Dictionary, b: Dictionary): return float(a["amount"]) > float(b["amount"]))
	for index in mini(4, ranked.size()):
		_add_source(ranked[index], total)
	reset_size()


func _add_source(source: Dictionary, total: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows_box.add_child(row)

	var hero_id: String = source["hero_id"]
	if hero_id.is_empty():
		var icon := TextureRect.new()
		icon.texture = Art.icon("attack")
		icon.custom_minimum_size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	else:
		var portrait := Roster.portrait(28)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var badge := portrait.get_child(0) as HeroPortraitBadge
		badge.setup(hero_id, GameState.TEAM_RED)
		row.add_child(portrait)
	var name_label := Roster.caption_label(source["name"], 13, IVORY)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.custom_minimum_size.x = 78
	row.add_child(name_label)

	var amount: float = source["amount"]
	var share := amount * 100.0 / total
	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 6
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", Roster.surface(Color("2a3934"), 3, 0, 0))
	bar.add_theme_stylebox_override("fill", Roster.surface(GOLD, 3, 0, 0))
	bar.value = share
	row.add_child(bar)

	var amount_label := Roster.caption_label("%d  ·  %.0f%%" % [roundi(amount), share], 12, MUTED)
	amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount_label.custom_minimum_size.x = 85
	row.add_child(amount_label)
