class_name HeroPortraitBadge
extends Control

var hero_id: String = "liubei"
var team: int = GameState.TEAM_BLUE
var show_border: bool = true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_hero_id: String, p_team: int = GameState.TEAM_BLUE) -> void:
	hero_id = p_hero_id
	team = p_team
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.46
	var hdef := HeroData.get_hero(hero_id)
	var col: Color = hdef.get("color", Color(0.92, 0.72, 0.22))
	var acc: Color = hdef.get("accent", Color(0.85, 0.22, 0.20))

	# 背景徽章圆盘
	draw_circle(center, r, Color(0.08, 0.11, 0.18, 0.96))
	draw_circle(center, r * 0.84, col.darkened(0.62))

	# 兵器几何剪影纹章
	match hero_id:
		"liubei":
			draw_line(center + Vector2(-r * 0.42, r * 0.42), center + Vector2(r * 0.42, -r * 0.42), Color(1.0, 0.88, 0.35, 0.55), 3.0)
			draw_line(center + Vector2(r * 0.42, r * 0.42), center + Vector2(-r * 0.42, -r * 0.42), Color(1.0, 0.88, 0.35, 0.55), 3.0)
		"guanyu":
			draw_arc(center + Vector2(r * 0.12, 0.0), r * 0.52, -PI * 0.65, PI * 0.45, 16, Color(0.30, 0.95, 0.58, 0.62), 4.0)
		"machao":
			draw_line(center + Vector2(0, r * 0.55), center + Vector2(0, -r * 0.60), Color(0.45, 0.95, 1.0, 0.65), 3.2)
		"zhangfei":
			draw_circle(center, r * 0.56, Color(0.95, 0.38, 0.16, 0.22))
		"zhugeliang":
			draw_arc(center, r * 0.55, 0.0, TAU, 8, Color(0.42, 0.88, 1.0, 0.55), 2.2)

	if show_border:
		var rim := Color(0.95, 0.78, 0.30) if team == GameState.TEAM_BLUE else Color(0.95, 0.32, 0.28)
		draw_arc(center, r, 0.0, TAU, 32, rim, 2.5)
		draw_arc(center, r * 0.86, 0.0, TAU, 32, acc.lightened(0.2), 1.4)

	var font := GameState.get_ui_font()
	if font:
		var ch := String(hdef["name"]).substr(0, 1)
		var fsz := int(clampf(r * 0.95, 14.0, 32.0))
		var tsz := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		var text_pos := center - Vector2(tsz.x * 0.5, -tsz.y * 0.28)
		draw_string(font, text_pos + Vector2(1, 1), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0, 0, 0, 0.8))
		draw_string(font, text_pos, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(1.0, 0.95, 0.82))
