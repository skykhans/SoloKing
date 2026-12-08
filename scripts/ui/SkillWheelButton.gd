class_name SkillWheelButton
extends Button

var illustration: AtlasTexture:
	set(value):
		illustration = value
		queue_redraw()
var charge_text: String = ""
var cd_remaining: float = 0.0
var cd_total: float = 1.0
var accent_color: Color = Color(0.32, 0.72, 1.0)
var is_primary: bool = false
var max_rank: int = 0
var rank: int = 0
var _last_sig: String = ""


func _ready() -> void:
	flat = true
	text = ""


func set_visual_state(p_cd_rem: float, p_cd_tot: float, p_charge: String, p_accent: Color, p_rank: int = 0) -> void:
	var cd_q := int(round(p_cd_rem * 10.0))
	var sig := "%d|%.2f|%s|%s|%d|%d" % [cd_q, p_cd_tot, p_charge, p_accent.to_html(false), p_rank, int(disabled)]
	if sig == _last_sig:
		return
	_last_sig = sig
	cd_remaining = p_cd_rem
	cd_total = maxf(0.1, p_cd_tot)
	charge_text = p_charge
	accent_color = p_accent
	rank = p_rank
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var r := minf(size.x, size.y) * 0.46
	var hovered := is_hovered() and not disabled
	var pressed_down := button_pressed and not disabled

	var base_col := Color("202b27") if not is_primary else Color("422924")
	var face_color := base_col.lerp(accent_color, 0.18)
	if pressed_down:
		face_color = face_color.lightened(0.20)
	elif hovered:
		face_color = face_color.lightened(0.12)
	elif disabled:
		face_color = Color("252c2c")

	draw_circle(center + Vector2(0, 2), r, Color(0.02, 0.06, 0.05, 0.38), true, -1.0, true)
	draw_circle(center, r, face_color, true, -1.0, true)

	var icon_size := Vector2.ONE * (r * 1.42)
	var icon_center := center - Vector2(0, r * 0.12) if max_rank > 0 else center
	var tint := Color(0.73, 0.78, 0.78, 0.56) if disabled else Color.WHITE
	draw_texture_rect(illustration, Rect2(icon_center - icon_size * 0.5, icon_size), false, tint)

	# 扇形冷却遮罩
	if cd_remaining > 0.05 and cd_total > 0.05:
		var ratio := clampf(cd_remaining / cd_total, 0.0, 1.0)
		var veil := Color(0.02, 0.06, 0.06, 0.70)
		var veil_radius := r - 1.0
		if ratio == 1.0:
			draw_circle(center, veil_radius, veil)
		else:
			var pts := PackedVector2Array([center])
			var steps := maxi(3, int(ceil(48.0 * ratio)))
			for i in steps + 1:
				var a := -PI * 0.5 + TAU * ratio * (float(i) / float(steps))
				pts.append(center + Vector2(cos(a), sin(a)) * veil_radius)
			draw_colored_polygon(pts, veil)

	if hovered:
		draw_arc(center, r, 0.0, TAU, 72, Color("d9bb7c"), 1.3, true)

	var dot_span := float(max_rank - 1) * 5.0
	for i in max_rank:
		var dot := center + Vector2(float(i) * 5.0 - dot_span * 0.5, r * 0.73)
		draw_circle(dot, 1.45, Color("efd397") if i < rank else Color("596761"), true, -1.0, true)

	var font := GameState.get_ui_font()
	if cd_remaining > 0.05:
		var cd_str := "%.1f" % cd_remaining
		var fsz := int(clampf(r * 0.58, 13.0, 22.0))
		var tsz := font.get_string_size(cd_str, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		var baseline := center + Vector2(-tsz.x * 0.5, tsz.y * 0.28)
		draw_string_outline(font, baseline, cd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 3, Color("131e1d"))
		draw_string(font, baseline, cd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("ffe4a0"))

	if charge_text != "":
		var badge_pos := center + Vector2(r * 0.64, -r * 0.64)
		draw_circle(badge_pos, 10.0, Color("14241f"), true, -1.0, true)
		var csz := font.get_string_size(charge_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
		draw_string(font, badge_pos + Vector2(-csz.x * 0.5, csz.y * 0.3), charge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("fff0c9"))
