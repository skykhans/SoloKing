class_name MinimapWidget
extends Control

signal minimap_pan(world_pos: Vector3)
signal minimap_move(world_pos: Vector3)
signal minimap_signal(world_pos: Vector3)

const INK := Color("14231f")
const BLUE := Color("87d5e9")
const RED := Color("f08f80")
const IVORY := Color("f1e4c4")

var arena: Node3D = null
var ping_on_left_click: bool = false
var _dragging: bool = false
var _redraw_timer: float = 0.0
var _pings: Array[Dictionary] = []
var _portraits: Dictionary = {}
var _terrain_layer: Control = null
var _cached_arena_id: int = -1
var _cached_size: Vector2 = Vector2.ZERO
var _fog_img: Image = null
var _fog_tex: ImageTexture = null
var _fog_timer: float = 0.0
var _fog_probe: Vector3 = Vector3.ZERO


func add_ping(world_pos: Vector3, col: Color) -> void:
	_pings.append({"pos": world_pos, "color": col, "age": 0.0, "dur": 2.4})


func _ready() -> void:
	custom_minimum_size = Vector2(180, 180)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_terrain_layer = Control.new()
	_terrain_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_terrain_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_terrain_layer.show_behind_parent = true
	_terrain_layer.draw.connect(_draw_cached_terrain)
	add_child(_terrain_layer)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if ping_on_left_click:
				if mb.pressed:
					_emit_pos(mb.position, false)
			else:
				_dragging = mb.pressed
				if _dragging:
					_emit_pos(mb.position, false)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_emit_pos(mb.position, true)
			accept_event()
	elif event is InputEventMouseMotion and _dragging and not ping_on_left_click:
		_emit_pos((event as InputEventMouseMotion).position, false)
		accept_event()


func _emit_pos(local_pos: Vector2, is_move: bool) -> void:
	if arena == null or not arena.has_method("get_map_bounds"):
		return
	var bounds: Rect2 = arena.get_map_bounds()
	var u := clampf(local_pos.x / maxf(1.0, size.x), 0.0, 1.0)
	var v := clampf(local_pos.y / maxf(1.0, size.y), 0.0, 1.0)
	var wx := bounds.position.x + u * bounds.size.x
	var wz := bounds.position.y + v * bounds.size.y
	if is_move:
		minimap_move.emit(Vector3(wx, 0.0, wz))
	elif ping_on_left_click:
		minimap_signal.emit(Vector3(wx, 0.0, wz))
	else:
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
	_fog_timer -= dt
	if _fog_timer <= 0.0:
		_fog_timer = 0.33
		_update_fog_texture()
	if _redraw_timer <= 0.0:
		_redraw_timer = 0.08
		var aid: int = arena.get_instance_id() if arena != null else -1
		if _terrain_layer and (aid != _cached_arena_id or not size.is_equal_approx(_cached_size)):
			_cached_arena_id = aid
			_cached_size = size
			_terrain_layer.queue_redraw()
		queue_redraw()


func _update_fog_texture() -> void:
	if not GameState.show_fog_of_war or arena == null or not arena.has_method("get_map_bounds") or not arena.has_method("has_team_vision"):
		return
	const GRID := 20
	if _fog_img == null:
		_fog_img = Image.create(GRID, GRID, false, Image.FORMAT_RGBA8)
	var bounds: Rect2 = arena.get_map_bounds()
	var fog_col := Color(0.02, 0.04, 0.045, 0.44)
	var clear_col := Color(0.0, 0.0, 0.0, 0.0)
	for py in GRID:
		_fog_probe.z = bounds.position.y + ((float(py) + 0.5) / float(GRID)) * bounds.size.y
		for px in GRID:
			_fog_probe.x = bounds.position.x + ((float(px) + 0.5) / float(GRID)) * bounds.size.x
			var lit: bool = arena.has_team_vision(GameState.TEAM_BLUE, _fog_probe)
			_fog_img.set_pixel(px, py, clear_col if lit else fog_col)
	if _fog_tex == null:
		_fog_tex = ImageTexture.create_from_image(_fog_img)
	else:
		_fog_tex.update(_fog_img)


func _draw_cached_terrain() -> void:
	if _terrain_layer == null:
		return
	_terrain_layer.draw_rect(Rect2(Vector2.ZERO, size), INK)
	if arena == null or not arena.has_method("get_map_bounds"):
		return
	var bounds: Rect2 = arena.get_map_bounds()
	_draw_terrain(_terrain_layer, bounds, arena.map_config)


func _draw() -> void:
	if arena == null or not arena.has_method("get_map_bounds"):
		draw_rect(Rect2(Vector2.ZERO, size), INK)
		return
	if GameState.show_fog_of_war and _fog_tex != null:
		draw_texture_rect(_fog_tex, Rect2(Vector2.ZERO, size), false)
	var bounds: Rect2 = arena.get_map_bounds()

	if arena.has_method("get_portals"):
		var portals: Array = arena.get_portals()
		var active := float(arena.get("match_time")) >= 120.0 or bool(arena.get("is_training"))
		var p_col := Color(0.35, 0.92, 1.0, 0.90 if active else 0.35)
		for pt_raw in portals:
			var pt: Dictionary = pt_raw
			var mp := _world_to_map(pt["pos"], bounds)
			draw_arc(mp, 4.2, 0.0, TAU, 16, p_col, 1.3, true)
			draw_circle(mp, 1.8, p_col, true, -1.0, true)

	if arena.has_method("get_vision_spirits"):
		var spirits: Array = arena.get_vision_spirits()
		for sp_raw in spirits:
			var sp: Dictionary = sp_raw
			var sp_col := BLUE if int(sp["team"]) == GameState.TEAM_BLUE else RED
			draw_circle(_world_to_map(sp["pos"], bounds), 2.8, sp_col, true, -1.0, true)

	var font := GameState.get_ui_font()
	for monster: JungleMonster in arena.get_jungle_monsters():
		_draw_camp(monster, _world_to_map(monster.global_position, bounds), font)

	for tower: TowerUnit in arena.get_all_towers():
		var tpt := _world_to_map(tower.global_position, bounds)
		if tower.alive:
			_draw_structure(tpt, tower)
		elif tower.tier < 3:
			draw_rect(Rect2(tpt - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.28, 0.31, 0.30, 0.72))
			draw_rect(Rect2(tpt - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.45, 0.48, 0.46, 0.55), false, 0.8)

	for minion: MinionUnit in arena.get_all_minions():
		if minion.alive and minion.is_visible_to(GameState.TEAM_BLUE):
			var color := BLUE if minion.team == GameState.TEAM_BLUE else RED
			draw_circle(_world_to_map(minion.global_position, bounds), 1.6, Color(color, 0.86), true, -1.0, true)

	var camera_point := _world_to_map(arena.get_camera_focus_world(), bounds)
	draw_rect(Rect2(camera_point - Vector2(14, 10), Vector2(28, 20)), Color(IVORY, 0.45), false, 1.0)

	var player: HeroUnit = arena.get_player_hero()
	for hero: HeroUnit in arena.get_all_heroes():
		if hero != player and hero.alive and hero.is_visible_to(GameState.TEAM_BLUE):
			_draw_hero(_world_to_map(hero.global_position, bounds), hero)
	if player != null and player.alive:
		_draw_hero(_world_to_map(player.global_position, bounds), player)

	for pg in _pings:
		var pp := _world_to_map(pg["pos"], bounds)
		var progress: float = float(pg["age"]) / float(pg["dur"])
		var radius: float = 5.0 + fmod(progress * 2.5, 1.0) * 16.0
		var color: Color = pg["color"]
		color.a = 1.0 - progress
		draw_arc(pp, radius, 0.0, TAU, 28, color, 1.6, true)
		draw_circle(pp, 2.0, color, true, -1.0, true)


func _draw_terrain(canvas: CanvasItem, bounds: Rect2, config: Dictionary) -> void:
	var scale_axes := size / bounds.size
	var duel: bool = config["mode"] == "1v1"
	var river_width := (8.0 if duel else 9.6) * scale_axes.x
	_draw_river_band(canvas, bounds, duel, river_width, Color("385852"))
	_draw_river_band(canvas, bounds, duel, maxf(1.5, river_width - 3.0), Color("2b4947"))
	_draw_river_band(canvas, bounds, duel, 1.0, Color("426762"))

	for obstacle: Dictionary in config["obstacles"]:
		var center := _world_to_map(obstacle["pos"], bounds)
		var half_size: Vector2 = obstacle["half"] * scale_axes
		var rot_deg: float = float(obstacle.get("rot", 0.0))
		_draw_landform(canvas, center, half_size, rot_deg, Color("283831"), Color("374c41"))
	for bush: Dictionary in config["bushes"]:
		var center := _world_to_map(bush["pos"], bounds)
		var bush_size: Vector2 = bush["size"] * scale_axes
		var rot_deg: float = float(bush.get("rot", 0.0))
		_draw_landform(canvas, center, bush_size * 0.5, rot_deg, Color("3a5445"), Color("56725d"))

	var blue_base := _world_to_map(config["blue_crystal"], bounds)
	var red_base := _world_to_map(config["red_crystal"], bounds)
	for lane in config["lanes"].values():
		var points := PackedVector2Array([blue_base])
		for point: Vector3 in lane:
			points.append(_world_to_map(point, bounds))
		points.append(red_base)
		canvas.draw_polyline(points, Color("3e3f33"), 10.0 if duel else 6.0, true)
		canvas.draw_polyline(points, Color("77705a"), 6.0 if duel else 3.0, true)


func _draw_river_band(canvas: CanvasItem, bounds: Rect2, duel: bool, width: float, color: Color) -> void:
	if duel:
		canvas.draw_rect(Rect2((size.x - width) * 0.5, 0.0, width, size.y), color)
		return
	var p0 := _world_to_map(Vector3(-41.0, 0.0, -41.0), bounds)
	var p1 := _world_to_map(Vector3(41.0, 0.0, 41.0), bounds)
	canvas.draw_line(p0, p1, color, width, true)
	canvas.draw_circle(p0, width * 0.5, color, true, -1.0, true)
	canvas.draw_circle(p1, width * 0.5, color, true, -1.0, true)


func _draw_landform(canvas: CanvasItem, center: Vector2, half_size: Vector2, rot_deg: float, fill: Color, edge: Color) -> void:
	var corner := minf(2.5, minf(half_size.x, half_size.y) * 0.64)
	var hx := half_size.x
	var hz := half_size.y
	var local_pts: Array[Vector2] = [
		Vector2(-hx + corner, -hz), Vector2(hx - corner, -hz),
		Vector2(hx, -hz + corner), Vector2(hx, hz - corner),
		Vector2(hx - corner, hz), Vector2(-hx + corner, hz),
		Vector2(-hx, hz - corner), Vector2(-hx, -hz + corner),
	]
	var rad := deg_to_rad(rot_deg)
	var cos_t := cos(rad)
	var sin_t := sin(rad)
	var outline := PackedVector2Array()
	for lp in local_pts:
		outline.append(center + Vector2(lp.x * cos_t + lp.y * sin_t, -lp.x * sin_t + lp.y * cos_t))
	canvas.draw_colored_polygon(outline, fill)
	canvas.draw_polyline(PackedVector2Array([outline[7], outline[0], outline[1], outline[2]]), edge, 1.0, true)


func _draw_camp(monster: JungleMonster, point: Vector2, font: Font) -> void:
	if not monster.is_boss():
		if monster.alive:
			var color := Color("bbc098")
			match monster.kind:
				"blue_buff":
					color = BLUE
				"red_buff":
					color = RED
				"river_spirit":
					color = Color("83cfaf")
			draw_circle(point, 3.0, INK, true, -1.0, true)
			draw_circle(point, 1.9, color, true, -1.0, true)
		elif monster.respawn_timer > 0.0 and monster.respawn_timer <= 25.0 and font and (monster.kind == "blue_buff" or monster.kind == "red_buff" or monster.kind == "river_spirit"):
			var txt := str(ceili(monster.respawn_timer))
			var off := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x * 0.5
			draw_circle(point, 4.5, Color(INK, 0.75), true, -1.0, true)
			draw_string(font, point + Vector2(-off, 3.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.75, 0.80, 0.76))
		return

	if not monster.alive and monster.respawn_timer <= 0.0:
		return
	var overlord := monster.kind == "boss_overlord"
	var storm := monster.kind == "boss_storm"
	var rim := Color("55e6ff") if storm else (Color("c0a2d4") if overlord else Color("d8b36f"))
	var label := ("风" if storm else ("主" if overlord else "暴")) if monster.alive else str(ceili(monster.respawn_timer))
	var radius := 7.2 if monster.alive else 8.0
	draw_circle(point, radius, INK, true, -1.0, true)
	draw_arc(point, radius, 0.0, TAU, 20, rim, 1.0, true)
	if font:
		var offset := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x * 0.5
		draw_string(font, point + Vector2(-offset, 3.5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, IVORY)


func _draw_structure(point: Vector2, tower: TowerUnit) -> void:
	var color := BLUE if tower.team == GameState.TEAM_BLUE else RED
	var radius := 6.5 if tower.tier == 3 else (4.6 if tower.tier == 2 else 3.7)
	var points := PackedVector2Array()
	if tower.tier == 3:
		points = PackedVector2Array([point + Vector2.UP * radius, point + Vector2.RIGHT * radius,
			point + Vector2.DOWN * radius, point + Vector2.LEFT * radius])
	else:
		points = PackedVector2Array([point + Vector2(0, -radius), point + Vector2(radius, -1),
			point + Vector2(radius * 0.70, radius * 0.80), point + Vector2(-radius * 0.70, radius * 0.80),
			point + Vector2(-radius, -1)])
	draw_colored_polygon(points, color.darkened(0.52))
	points.append(points[0])
	draw_polyline(points, color, 1.35, true)
	draw_circle(point, 1.5 if tower.tier == 3 else 0.9, color, true, -1.0, true)


func _draw_hero(point: Vector2, hero: HeroUnit) -> void:
	if not _portraits.has(hero.hero_id):
		_portraits[hero.hero_id] = HeroPortraitBadge.artwork(hero.hero_id)
	var portrait: AtlasTexture = _portraits[hero.hero_id]
	var side := 14.0 if hero.is_player else 11.0
	var rect := Rect2(point - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	var rim := IVORY if hero.is_player else (BLUE if hero.team == GameState.TEAM_BLUE else RED)
	draw_rect(rect.grow(2.0), INK)
	draw_texture_rect_region(portrait.atlas, rect, HeroPortraitBadge.headshot_rect(portrait), Color.WHITE, false, true)
	draw_rect(rect.grow(0.5), rim, false, 1.3)
	if hero.is_player:
		draw_colored_polygon(PackedVector2Array([point + Vector2(-4, -11), point + Vector2(4, -11), point + Vector2(0, -7)]), rim)
