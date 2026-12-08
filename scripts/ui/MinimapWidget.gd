class_name MinimapWidget
extends Control

signal minimap_pan(world_pos: Vector3)

var arena: Node3D = null
var _dragging: bool = false
var _redraw_timer: float = 0.0
var _pings: Array[Dictionary] = []


func add_ping(world_pos: Vector3, col: Color) -> void:
	_pings.append({"pos": world_pos, "color": col, "age": 0.0, "dur": 2.4})


func _ready() -> void:
	custom_minimum_size = Vector2(180, 180)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if _dragging:
				_emit_pan(mb.position)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_emit_pan((event as InputEventMouseMotion).position)
		accept_event()


func _emit_pan(local_pos: Vector2) -> void:
	if arena == null or not arena.has_method("get_map_bounds"):
		return
	var bounds: Rect2 = arena.get_map_bounds()
	var u := clampf(local_pos.x / maxf(1.0, size.x), 0.0, 1.0)
	var v := clampf(local_pos.y / maxf(1.0, size.y), 0.0, 1.0)
	var wx := bounds.position.x + u * bounds.size.x
	var wz := bounds.position.y + v * bounds.size.y
	minimap_pan.emit(Vector3(wx, 0.0, wz))


func _world_to_map(pos: Vector3, bounds: Rect2) -> Vector2:
	var u := (pos.x - bounds.position.x) / maxf(1.0, bounds.size.x)
	var v := (pos.z - bounds.position.y) / maxf(1.0, bounds.size.y)
	return Vector2(clampf(u, 0.0, 1.0) * size.x, clampf(v, 0.0, 1.0) * size.y)


func _process(dt: float) -> void:
	for i in range(_pings.size() - 1, -1, -1):
		_pings[i]["age"] += dt
		if _pings[i]["age"] >= _pings[i]["dur"]:
			_pings.remove_at(i)
	_redraw_timer -= dt
	if _redraw_timer <= 0.0:
		_redraw_timer = 0.05
		queue_redraw()


func _draw() -> void:
	# 背景框
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.09, 0.13, 0.92), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.68, 0.54, 0.24, 0.95), false, 2.0)

	if arena == null or not arena.has_method("get_map_bounds"):
		return
	var bounds: Rect2 = arena.get_map_bounds()
	var is_1v1: bool = arena.get("is_1v1") == true

	# 河道与兵线底图
	if is_1v1:
		draw_line(Vector2(0, size.y * 0.5), Vector2(size.x, size.y * 0.5), Color(0.32, 0.30, 0.25, 0.8), 14.0)
		draw_line(Vector2(size.x * 0.5, 0), Vector2(size.x * 0.5, size.y), Color(0.14, 0.45, 0.68, 0.65), 8.0)
	else:
		# 对角河道
		draw_line(Vector2(0, 0), Vector2(size.x, size.y), Color(0.14, 0.45, 0.68, 0.55), 11.0)
		# 三条兵线
		var bl := _world_to_map(Vector3(-48, 0, 48), bounds)
		var tl := _world_to_map(Vector3(-50, 0, -50), bounds)
		var tr := _world_to_map(Vector3(48, 0, -48), bounds)
		var br := _world_to_map(Vector3(50, 0, 50), bounds)
		draw_line(bl, tl, Color(0.34, 0.31, 0.26, 0.85), 5.0)
		draw_line(tl, tr, Color(0.34, 0.31, 0.26, 0.85), 5.0)
		draw_line(bl, br, Color(0.34, 0.31, 0.26, 0.85), 5.0)
		draw_line(br, tr, Color(0.34, 0.31, 0.26, 0.85), 5.0)
		draw_line(bl, tr, Color(0.34, 0.31, 0.26, 0.85), 5.0)

	# 野怪营地与史诗龙坑倒计时
	var font := GameState.get_ui_font()
	if arena.has_method("get_jungle_monsters"):
		for m in arena.get_jungle_monsters():
			var p := _world_to_map(m.global_position, bounds)
			if m.alive:
				var col := Color(0.75, 0.40, 1.0) if m.kind == "boss_overlord" else (Color(1.0, 0.78, 0.25) if m.kind == "boss_tyrant" else (Color(0.28, 0.94, 0.68) if m.kind == "river_spirit" else Color(0.65, 0.72, 0.42)))
				draw_circle(p, 5.0 if m.is_boss() else 2.6, col)
				if font and m.is_boss():
					var tag := "主" if m.kind == "boss_overlord" else "暴"
					draw_string(font, p + Vector2(-4.5, 3.5), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
			elif m.is_boss() and m.respawn_timer > 0.0 and font:
				draw_circle(p, 6.0, Color(0.10, 0.12, 0.18, 0.85))
				draw_string(font, p + Vector2(-6.0, 3.5), "%d" % ceili(m.respawn_timer), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.85, 0.85, 0.90))

	# 防御塔与水晶
	if arena.has_method("get_all_towers"):
		for t in arena.get_all_towers():
			if t.alive:
				var p := _world_to_map(t.global_position, bounds)
				var col := Color(0.25, 0.70, 1.0) if t.team == GameState.TEAM_BLUE else Color(0.98, 0.28, 0.26)
				var r_sz := 6.0 if t.tier == 3 else 4.0
				draw_rect(Rect2(p - Vector2(r_sz, r_sz) * 0.5, Vector2(r_sz, r_sz)), col, true)

	# 小兵
	if arena.has_method("get_all_minions"):
		for mn in arena.get_all_minions():
			if mn.alive and mn.is_visible_to(GameState.TEAM_BLUE):
				var p := _world_to_map(mn.global_position, bounds)
				var col := Color(0.35, 0.78, 1.0, 0.75) if mn.team == GameState.TEAM_BLUE else Color(1.0, 0.38, 0.35, 0.75)
				draw_circle(p, 1.7, col)

	# 英雄
	if arena.has_method("get_all_heroes"):
		for h in arena.get_all_heroes():
			if not h.alive or not h.is_visible_to(GameState.TEAM_BLUE):
				continue
			var p := _world_to_map(h.global_position, bounds)
			var col := Color(0.20, 0.65, 1.0) if h.team == GameState.TEAM_BLUE else Color(0.95, 0.24, 0.22)
			draw_circle(p, 7.5 if h.is_player else 6.0, col)
			draw_arc(p, 7.5 if h.is_player else 6.0, 0.0, TAU, 16, Color(1.0, 0.90, 0.35) if h.is_player else Color.WHITE, 1.6)
			if font:
				var ch := String(h.unit_name).substr(0, 1)
				draw_string(font, p + Vector2(-5.0, 4.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

	# 信号光波
	for pg in _pings:
		var pp := _world_to_map(pg["pos"], bounds)
		var t: float = float(pg["age"]) / float(pg["dur"])
		var r: float = 5.0 + fmod(t * 2.5, 1.0) * 16.0
		var c: Color = pg["color"]
		c.a = clampf(1.0 - t, 0.0, 1.0)
		draw_arc(pp, r, 0.0, TAU, 20, c, 2.0)

	# 相机视野框
	if arena.has_method("get_camera_focus_world"):
		var cam_p := _world_to_map(arena.get_camera_focus_world(), bounds)
		draw_rect(Rect2(cam_p - Vector2(14, 10), Vector2(28, 20)), Color(1.0, 1.0, 1.0, 0.65), false, 1.2)
