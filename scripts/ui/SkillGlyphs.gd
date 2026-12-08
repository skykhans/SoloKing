extends RefCounted


static func draw(canvas: CanvasItem, glyph: String, light: Color, shade: Color) -> void:
	match glyph:
		"attack":
			_blade(canvas, Vector2(-10, 11), Vector2(11, -11), light, shade)
			_arc(canvas, Vector2(-3, -3), 11, 2.5, 4.55, shade)
		"minion":
			_stroke(canvas, [Vector2(-12, 8), Vector2(-10, -5), Vector2(-6, -11),
				Vector2(6, -11), Vector2(10, -5), Vector2(12, 8)], light)
			_stroke(canvas, [Vector2(-9, -2), Vector2(9, -2), Vector2(6, 3), Vector2(-5, 3)], shade)
			_stroke(canvas, [Vector2(-5, 8), Vector2(5, 8)], light)
		"tower":
			_stroke(canvas, [Vector2(-13, -4), Vector2(-8, -5), Vector2(0, -13), Vector2(8, -5), Vector2(13, -4)], light)
			_stroke(canvas, [Vector2(-11, 4), Vector2(0, 0), Vector2(11, 4)], shade)
			_stroke(canvas, [Vector2(-5, 4), Vector2(-6, 11), Vector2(6, 11), Vector2(5, 4)], light)
		"liubei_q":
			_blade(canvas, Vector2(-12, 7), Vector2(6, -12), light, shade)
			_blade(canvas, Vector2(-4, 12), Vector2(14, -7), light, shade)
		"liubei_e":
			_blade(canvas, Vector2(-7, 10), Vector2(12, -9), light, shade)
			_stroke(canvas, [Vector2(-14, 3), Vector2(-4, -7), Vector2(-8, -7)], shade)
			_stroke(canvas, [Vector2(5, 11), Vector2(13, 3), Vector2(9, 3)], shade)
		"liubei_r":
			_shield(canvas, Vector2.ZERO, light)
			_shape(canvas, [Vector2(0, -8), Vector2(4, -2), Vector2(0, 5), Vector2(-4, -2)], shade)
		"guanyu_q":
			_stroke(canvas, [Vector2(-11, 12), Vector2(4, -5)], shade, 3.0)
			_shape(canvas, [Vector2(-2, -2), Vector2(0, -9), Vector2(5, -12),
				Vector2(13, -13), Vector2(9, -9), Vector2(8, -2), Vector2(4, 0)], light)
			_arc(canvas, Vector2(0, -1), 12, -0.55, 1.0, shade)
		"guanyu_e":
			_arc(canvas, Vector2(-3, 2), 9, 1.1, 4.7, light)
			_arc(canvas, Vector2(4, -3), 8, -2.0, 1.25, light)
			_shape(canvas, [Vector2(1, -4), Vector2(5, -4), Vector2(0, 8),
				Vector2(0, 1), Vector2(-4, 2), Vector2(0, -9)], shade)
		"guanyu_r":
			_shape(canvas, [Vector2(-12, 11), Vector2(-9, 1), Vector2(-5, -5),
				Vector2(-5, -12), Vector2(0, -8), Vector2(5, -11), Vector2(6, -5),
				Vector2(13, 2), Vector2(10, 7), Vector2(4, 5), Vector2(1, 11)], light)
			_stroke(canvas, [Vector2(-13, 14), Vector2(-8, 7), Vector2(-6, 0)], shade)
			canvas.draw_circle(Vector2(4, -3), 1.3, shade, true, -1.0, true)
		"machao_q":
			_lance(canvas, Vector2(-13, 12), Vector2(13, -12), light, shade)
			_stroke(canvas, [Vector2(-12, 3), Vector2(-6, -3)], shade)
			_stroke(canvas, [Vector2(-3, 12), Vector2(2, 7)], shade)
		"machao_e":
			_lance(canvas, Vector2(0, -14), Vector2(0, 9), light, shade)
			_arc(canvas, Vector2(0, 3), 10, 0.26, 2.88, shade)
			_stroke(canvas, [Vector2(-11, -3), Vector2(-8, 2)], light)
			_stroke(canvas, [Vector2(11, -3), Vector2(8, 2)], light)
		"machao_r":
			_lance(canvas, Vector2(-12, -4), Vector2(0, 10), shade, shade)
			_lance(canvas, Vector2(12, -4), Vector2(0, 10), shade, shade)
			_lance(canvas, Vector2(0, -13), Vector2(0, 8), light, light)
		"zhangfei_q":
			_stroke(canvas, [Vector2(-12, 10), Vector2(2, -4)], shade, 3.0)
			_stroke(canvas, [Vector2(2, -4), Vector2(4, -10), Vector2(9, -10),
				Vector2(12, -13)], light, 3.6)
			_arc(canvas, Vector2(-1, -2), 13, 0.2, 1.7, light)
		"zhangfei_e":
			_shield(canvas, Vector2(0, -3), light)
			_stroke(canvas, [Vector2(-12, 9), Vector2(-9, 5), Vector2(-6, 9)], shade)
			_stroke(canvas, [Vector2(6, 9), Vector2(9, 5), Vector2(12, 9)], shade)
		"zhangfei_r":
			_shape(canvas, [Vector2(-13, -11), Vector2(-7, -8), Vector2(0, -11),
				Vector2(7, -8), Vector2(13, -11), Vector2(11, -1), Vector2(8, 6),
				Vector2(4, 11), Vector2(-4, 11), Vector2(-8, 6), Vector2(-11, -1)], light)
			_stroke(canvas, [Vector2(-8, -3), Vector2(-4, 0), Vector2(-2, -1)], shade, 2.7)
			_stroke(canvas, [Vector2(8, -3), Vector2(4, 0), Vector2(2, -1)], shade, 2.7)
			_stroke(canvas, [Vector2(-4, 7), Vector2(-2, 4), Vector2(2, 4), Vector2(4, 7)], shade)
		"zhugeliang_q":
			_lance(canvas, Vector2(-10, 9), Vector2(-6, -9), shade, shade)
			_lance(canvas, Vector2(-4, 11), Vector2(4, -12), light, light)
			_lance(canvas, Vector2(2, 11), Vector2(13, -7), shade, shade)
		"zhugeliang_e":
			_arc(canvas, Vector2.ZERO, 11, 0.2, 2.8, shade)
			_arc(canvas, Vector2.ZERO, 11, 3.4, 6.0, shade)
			_shape(canvas, [Vector2(-2, -11), Vector2(8, -11), Vector2(3, -3),
				Vector2(10, -3), Vector2(-3, 12), Vector2(-1, 2), Vector2(-8, 2)], light)
		"zhugeliang_r":
			_arc(canvas, Vector2(3, -4), 8, 0.0, TAU, shade)
			canvas.draw_circle(Vector2(3, -4), 5.4, light, true, -1.0, true)
			_stroke(canvas, [Vector2(-2, 1), Vector2(-11, 10)], light, 3.0)
			_stroke(canvas, [Vector2(4, 6), Vector2(-2, 12)], shade)
		"huangzhong_q":
			_stroke(canvas, [Vector2(-14, -5), Vector2(-3, -5), Vector2(-1, -9),
				Vector2(7, -9), Vector2(4, -4), Vector2(13, -4), Vector2(7, 1),
				Vector2(0, 1), Vector2(4, 9), Vector2(-4, 9), Vector2(-8, 4)], light)
			_stroke(canvas, [Vector2(-14, 2), Vector2(-8, 2)], shade)
		"huangzhong_e":
			_shape(canvas, [Vector2(-12, 6), Vector2(-8, -3), Vector2(8, -3),
				Vector2(12, 6), Vector2(8, 10), Vector2(-8, 10)], light)
			_stroke(canvas, [Vector2(-8, 5), Vector2(8, 5)], shade)
			_stroke(canvas, [Vector2(-3, -4), Vector2(-3, -9), Vector2(3, -9), Vector2(3, -4)], light)
		"huangzhong_r":
			_shape(canvas, [Vector2(-9, 2), Vector2(-7, -3), Vector2(9, -11),
				Vector2(13, -5), Vector2(0, 4)], light)
			_stroke(canvas, [Vector2(-4, 5), Vector2(-8, 12), Vector2(9, 12), Vector2(2, 5)], shade, 2.8)
			_stroke(canvas, [Vector2(8, -9), Vector2(11, -5)], shade)
		"daqiao_q":
			_shape(canvas, [Vector2(-13, 7), Vector2(-8, 2), Vector2(-2, -7), Vector2(3, -11),
				Vector2(9, -11), Vector2(13, -7), Vector2(6, -7), Vector2(3, -3),
				Vector2(5, 0), Vector2(13, 1), Vector2(8, 5), Vector2(-2, 5), Vector2(-7, 8)], light)
			_stroke(canvas, [Vector2(-11, 12), Vector2(-4, 10), Vector2(3, 10), Vector2(10, 7)], shade)
		"daqiao_e":
			_arc(canvas, Vector2.ZERO, 11, 0.0, TAU, light)
			_stroke(canvas, [Vector2(0, -8), Vector2(8, 0), Vector2(0, 8), Vector2(-8, 0), Vector2(0, -8)], shade)
			canvas.draw_circle(Vector2.ZERO, 2.3, light, true, -1.0, true)
		"daqiao_r":
			_arc(canvas, Vector2.ZERO, 12, -2.65, 2.2, light, 2.9)
			_arc(canvas, Vector2(1, -1), 7.8, 0.04, 4.9, shade, 2.5)
			_arc(canvas, Vector2(0, 1), 3.7, -1.65, 2.7, light)


static func _blade(canvas: CanvasItem, heel: Vector2, point: Vector2, light: Color, shade: Color) -> void:
	var direction := (point - heel).normalized()
	var side := direction.orthogonal()
	var guard := heel + direction * 6.0
	_shape(canvas, [guard - side * 2.4, point - direction * 5.0 - side * 2.4, point,
		point - direction * 5.0 + side * 2.4, guard + side * 2.4], light)
	_stroke(canvas, [heel, guard], shade, 2.6)
	_stroke(canvas, [guard - side * 4.2, guard + side * 4.2], light)


static func _lance(canvas: CanvasItem, heel: Vector2, point: Vector2, light: Color, shade: Color) -> void:
	var direction := (point - heel).normalized()
	var side := direction.orthogonal()
	var head := point - direction * 7.0
	_stroke(canvas, [heel, head], shade)
	_shape(canvas, [point, head + side * 3.4, head - direction * 2.0, head - side * 3.4], light)


static func _shield(canvas: CanvasItem, center: Vector2, tint: Color) -> void:
	_stroke(canvas, [center + Vector2(0, -11), center + Vector2(10, -7),
		center + Vector2(8, 4), center + Vector2(0, 11), center + Vector2(-8, 4),
		center + Vector2(-10, -7), center + Vector2(0, -11)], tint, 2.7)


static func _stroke(canvas: CanvasItem, points: Array, tint: Color, width: float = 2.1) -> void:
	canvas.draw_polyline(PackedVector2Array(points), tint, width, true)


static func _shape(canvas: CanvasItem, points: Array, tint: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array(points), tint)


static func _arc(canvas: CanvasItem, center: Vector2, radius: float, start: float, end: float, tint: Color, width: float = 2.1) -> void:
	canvas.draw_arc(center, radius, start, end, 24, tint, width, true)
