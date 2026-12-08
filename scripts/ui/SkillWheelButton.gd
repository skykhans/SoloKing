class_name SkillWheelButton
extends Button

var title_text: String = ""
var key_text: String = ""
var charge_text: String = ""
var cd_remaining: float = 0.0
var cd_total: float = 1.0
var accent_color: Color = Color(0.32, 0.72, 1.0)
var is_primary: bool = false


func _ready() -> void:
	flat = true
	text = ""


var _last_sig: String = ""


func set_visual_state(p_title: String, p_key: String, p_cd_rem: float, p_cd_tot: float, p_charge: String, p_accent: Color) -> void:
	var cd_q := int(round(p_cd_rem * 10.0))
	var sig := "%s|%s|%d|%s|%s|%d" % [p_title, p_key, cd_q, p_charge, p_accent.to_html(false), int(disabled)]
	if sig == _last_sig:
		return
	_last_sig = sig
	title_text = p_title
	key_text = p_key
	cd_remaining = p_cd_rem
	cd_total = maxf(0.1, p_cd_tot)
	charge_text = p_charge
	accent_color = p_accent
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.46
	var hovered := is_hovered() and not disabled
	var pressed_down := button_pressed and not disabled

	# 外金环与底座
	var base_col := Color(0.07, 0.13, 0.12, 0.96)
	if is_primary:
		base_col = Color(0.22, 0.12, 0.10, 0.95)
	if pressed_down:
		base_col = base_col.lightened(0.20)
	elif hovered:
		base_col = base_col.lightened(0.12)
	elif disabled:
		base_col = Color(0.08, 0.09, 0.12, 0.86)

	draw_circle(center, r, base_col)
	draw_circle(center, r * 0.84, accent_color.darkened(0.68) if not disabled else Color(0.10, 0.10, 0.12, 0.8))

	# 扇形冷却遮罩
	if cd_remaining > 0.05 and cd_total > 0.05:
		var ratio := clampf(cd_remaining / cd_total, 0.0, 1.0)
		var pts := PackedVector2Array()
		pts.append(center)
		var steps := maxi(3, int(round(28.0 * ratio)))
		for i in steps + 1:
			var a := -PI * 0.5 + TAU * ratio * (float(i) / float(steps))
			pts.append(center + Vector2(cos(a), sin(a)) * (r * 0.92))
		draw_colored_polygon(pts, Color(0.02, 0.03, 0.06, 0.72))

	var rim_col := Color("d0ae75") if not disabled else Color(0.40, 0.38, 0.35, 0.6)
	if hovered:
		rim_col = Color(1.0, 0.94, 0.55)
	draw_arc(center, r, 0.0, TAU, 56, rim_col, 1.6, true)
	draw_arc(center, r * 0.85, -PI * 0.82, -PI * 0.18, 24, accent_color if not disabled else Color(0.3, 0.3, 0.3, 0.4), 2.2, true)

	var font := GameState.get_ui_font()
	if font == null:
		return

	if cd_remaining > 0.05:
		var cd_str := "%.1f" % cd_remaining
		var fsz := int(clampf(r * 0.58, 13.0, 22.0))
		var tsz := font.get_string_size(cd_str, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		draw_string(font, center - Vector2(tsz.x * 0.5, -tsz.y * 0.28), cd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(1.0, 0.90, 0.36))
	else:
		var fsz := int(clampf(r * 0.42, 11.0, 16.0))
		var tsz := font.get_string_size(title_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		var col := Color(0.96, 0.94, 0.88) if not disabled else Color(0.55, 0.56, 0.60)
		draw_string(font, center - Vector2(tsz.x * 0.5, -tsz.y * 0.15), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

	if key_text != "":
		var kfsz := 10
		var ksz := font.get_string_size(key_text, HORIZONTAL_ALIGNMENT_CENTER, -1, kfsz)
		draw_string(font, center + Vector2(-ksz.x * 0.5, r * 0.66), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, kfsz, Color(0.85, 0.78, 0.55))

	if charge_text != "":
		var badge_pos := center + Vector2(r * 0.58, -r * 0.58)
		draw_circle(badge_pos, 10.0, Color(0.10, 0.16, 0.28, 0.95))
		draw_arc(badge_pos, 10.0, 0.0, TAU, 16, Color(0.45, 0.94, 1.0), 1.4)
		var csz := font.get_string_size(charge_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
		draw_string(font, badge_pos - Vector2(csz.x * 0.5, -csz.y * 0.3), charge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.50, 0.96, 1.0))
