class_name SkillWheelButton
extends Button

const SkillGlyphs = preload("res://scripts/ui/SkillGlyphs.gd")

var glyph: String = "":
	set(value):
		glyph = value
		queue_redraw()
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

	draw_circle(center, r + 2.0, Color(0.02, 0.06, 0.05, 0.72), true, -1.0, true)
	draw_circle(center, r, base_col)
	var face_color := Color("182522").lerp(accent_color, 0.22) if not disabled else Color("252c2c")
	draw_circle(center, r * 0.86, face_color, true, -1.0, true)

	var glyph_light := Color("fff0c9").lerp(accent_color, 0.22) if not disabled else Color("87918d")
	var glyph_shade := accent_color.lerp(Color("fff0c9"), 0.26) if not disabled else Color("64716e")
	draw_set_transform(center + Vector2(0.0, -r * 0.36), 0.0, Vector2.ONE * (r / 42.0))
	SkillGlyphs.draw(self, glyph, glyph_light, glyph_shade)
	draw_set_transform(Vector2.ZERO)

	# 扇形冷却遮罩
	if cd_remaining > 0.05 and cd_total > 0.05:
		var ratio := clampf(cd_remaining / cd_total, 0.0, 1.0)
		var veil := Color(0.02, 0.06, 0.06, 0.70)
		if ratio == 1.0:
			draw_circle(center, r * 0.86, veil)
		else:
			var pts := PackedVector2Array([center])
			var steps := maxi(3, int(ceil(48.0 * ratio)))
			for i in steps + 1:
				var a := -PI * 0.5 + TAU * ratio * (float(i) / float(steps))
				pts.append(center + Vector2(cos(a), sin(a)) * (r * 0.86))
			draw_colored_polygon(pts, veil)

	var rim_col := Color("d0ae75") if not disabled else Color("727974")
	if hovered:
		rim_col = Color("fff0bc")
	draw_arc(center, r, 0.0, TAU, 56, rim_col, 1.6, true)
	draw_arc(center, r * 0.89, -PI * 0.82, -PI * 0.18, 24, glyph_shade, 1.5, true)

	var font := GameState.get_ui_font()
	if font == null:
		return

	if cd_remaining > 0.05:
		var cd_str := "%.1f" % cd_remaining
		var fsz := int(clampf(r * 0.58, 13.0, 22.0))
		var tsz := font.get_string_size(cd_str, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		var baseline := center + Vector2(-tsz.x * 0.5, tsz.y * 0.28)
		draw_string_outline(font, baseline, cd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 3, Color("131e1d"))
		draw_string(font, baseline, cd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("ffe4a0"))
	else:
		var fsz := int(clampf(r * 0.41, 11.0, 16.0))
		var tsz := font.get_string_size(title_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
		var col := Color("f5ecd8") if not disabled else Color("adb5ae")
		draw_string(font, center + Vector2(-tsz.x * 0.5, r * 0.39), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

	if key_text != "":
		var kfsz := 10
		var ksz := font.get_string_size(key_text, HORIZONTAL_ALIGNMENT_CENTER, -1, kfsz)
		draw_string(font, center + Vector2(-ksz.x * 0.5, r * 0.72), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, kfsz, Color("cfbf92"))

	if charge_text != "":
		var badge_pos := center + Vector2(r * 0.64, -r * 0.64)
		draw_circle(badge_pos, 10.0, Color("20362f"), true, -1.0, true)
		draw_arc(badge_pos, 10.0, 0.0, TAU, 24, rim_col, 1.2, true)
		var csz := font.get_string_size(charge_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
		draw_string(font, badge_pos + Vector2(-csz.x * 0.5, csz.y * 0.3), charge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("fff0c9"))
