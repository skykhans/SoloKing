class_name NavGrid
extends RefCounted

const CELL_SIZE := 1.5

var _astar: AStarGrid2D = AStarGrid2D.new()
var _origin_x: float = -62.0
var _origin_z: float = -62.0
var _cols: int = 84
var _rows: int = 84
var _obstacles: Array = []


func build(bounds: Rect2, obstacles: Array) -> void:
	_origin_x = bounds.position.x
	_origin_z = bounds.position.y
	_cols = maxi(4, int(ceil(bounds.size.x / CELL_SIZE)))
	_rows = maxi(4, int(ceil(bounds.size.y / CELL_SIZE)))
	_obstacles = obstacles

	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _cols, _rows)
	_astar.cell_size = Vector2(CELL_SIZE, CELL_SIZE)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()

	# 标记山石障碍（支持旋转矩形，外扩 0.85m 适配英雄半径）
	for obs in obstacles:
		var op: Vector3 = obs["pos"]
		var oh: Vector2 = obs["half"]
		var rot_deg: float = float(obs.get("rot", 0.0))
		var ex: float = oh.x + 0.85
		var ez: float = oh.y + 0.85
		var rad := deg_to_rad(rot_deg)
		var cos_t := cos(rad)
		var sin_t := sin(rad)
		var world_hx := absf(cos_t) * ex + absf(sin_t) * ez
		var world_hz := absf(sin_t) * ex + absf(cos_t) * ez
		var min_c := _world_to_cell(Vector3(op.x - world_hx, 0.0, op.z - world_hz))
		var max_c := _world_to_cell(Vector3(op.x + world_hx, 0.0, op.z + world_hz))
		for cx in range(min_c.x, max_c.x + 1):
			for cy in range(min_c.y, max_c.y + 1):
				if not _in_bounds(cx, cy):
					continue
				var wp := _cell_to_world(Vector2i(cx, cy))
				var dx := wp.x - op.x
				var dz := wp.z - op.z
				var lx := dx * cos_t - dz * sin_t
				var lz := dx * sin_t + dz * cos_t
				if absf(lx) <= ex and absf(lz) <= ez:
					_astar.set_point_solid(Vector2i(cx, cy), true)


func find_path(from_world: Vector3, to_world: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if has_clear_line(from_world, to_world):
		out.append(Vector3(to_world.x, 0.0, to_world.z))
		return out

	var s_cell := _nearest_walkable(_world_to_cell(from_world))
	var g_cell := _nearest_walkable(_world_to_cell(to_world))
	if s_cell == g_cell:
		out.append(Vector3(to_world.x, 0.0, to_world.z))
		return out

	var pts := _astar.get_id_path(s_cell, g_cell)
	if pts.is_empty():
		out.append(Vector3(to_world.x, 0.0, to_world.z))
		return out

	# 跳过起点格并做简单视线拉直，走位自然不锯齿
	var start_idx := 1 if pts.size() > 1 else 0
	var last_anchor := Vector3(from_world.x, 0.0, from_world.z)
	for i in range(start_idx, pts.size()):
		var wp := _cell_to_world(pts[i])
		if i + 1 < pts.size() and has_clear_line(last_anchor, _cell_to_world(pts[i + 1])):
			continue
		out.append(wp)
		last_anchor = wp

	if out.is_empty():
		out.append(Vector3(to_world.x, 0.0, to_world.z))
	else:
		out[out.size() - 1] = Vector3(to_world.x, 0.0, to_world.z)
	return out


func has_clear_line(a: Vector3, b: Vector3) -> bool:
	for obs in _obstacles:
		var op: Vector3 = obs["pos"]
		var oh: Vector2 = obs["half"]
		var rot_deg: float = float(obs.get("rot", 0.0))
		var pad := 0.68
		var dax := a.x - op.x
		var daz := a.z - op.z
		var dbx := b.x - op.x
		var dbz := b.z - op.z
		if absf(rot_deg) > 0.001:
			var rad := deg_to_rad(rot_deg)
			var cos_t := cos(rad)
			var sin_t := sin(rad)
			var lax := dax * cos_t - daz * sin_t
			var laz := dax * sin_t + daz * cos_t
			var lbx := dbx * cos_t - dbz * sin_t
			var lbz := dbx * sin_t + dbz * cos_t
			if _segment_intersects_rect(lax, laz, lbx, lbz, -oh.x - pad, oh.x + pad, -oh.y - pad, oh.y + pad):
				return false
		else:
			if _segment_intersects_rect(dax, daz, dbx, dbz, -oh.x - pad, oh.x + pad, -oh.y - pad, oh.y + pad):
				return false
	var diff := Vector2(b.x - a.x, b.z - a.z)
	var dist := diff.length()
	if dist < 0.5:
		return true
	var steps := maxi(2, int(ceil(dist / (CELL_SIZE * 0.6))))
	var inv_cell := 1.0 / CELL_SIZE
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var px := lerpf(a.x, b.x, t)
		var pz := lerpf(a.z, b.z, t)
		var cx := clampi(int(floor((px - _origin_x) * inv_cell)), 0, _cols - 1)
		var cy := clampi(int(floor((pz - _origin_z) * inv_cell)), 0, _rows - 1)
		if _astar.is_point_solid(Vector2i(cx, cy)):
			return false
	return true


func _segment_intersects_rect(ax: float, az: float, bx: float, bz: float, min_x: float, max_x: float, min_z: float, max_z: float) -> bool:
	var dx := bx - ax
	var dz := bz - az
	var tmin := 0.0
	var tmax := 1.0
	if absf(dx) < 0.0001:
		if ax < min_x or ax > max_x:
			return false
	else:
		var inv_x := 1.0 / dx
		var t1 := (min_x - ax) * inv_x
		var t2 := (max_x - ax) * inv_x
		if t1 > t2:
			var tmp := t1
			t1 = t2
			t2 = tmp
		tmin = maxf(tmin, t1)
		tmax = minf(tmax, t2)
		if tmin > tmax:
			return false
	if absf(dz) < 0.0001:
		if az < min_z or az > max_z:
			return false
	else:
		var inv_z := 1.0 / dz
		var tz1 := (min_z - az) * inv_z
		var tz2 := (max_z - az) * inv_z
		if tz1 > tz2:
			var tmp_z := tz1
			tz1 = tz2
			tz2 = tmp_z
		tmin = maxf(tmin, tz1)
		tmax = minf(tmax, tz2)
		if tmin > tmax:
			return false
	return true


func _world_to_cell(w: Vector3) -> Vector2i:
	var cx := clampi(int(floor((w.x - _origin_x) / CELL_SIZE)), 0, _cols - 1)
	var cy := clampi(int(floor((w.z - _origin_z) / CELL_SIZE)), 0, _rows - 1)
	return Vector2i(cx, cy)


func _cell_to_world(c: Vector2i) -> Vector3:
	return Vector3(_origin_x + (float(c.x) + 0.5) * CELL_SIZE, 0.0, _origin_z + (float(c.y) + 0.5) * CELL_SIZE)


func _in_bounds(cx: int, cy: int) -> bool:
	return cx >= 0 and cx < _cols and cy >= 0 and cy < _rows


func _nearest_walkable(c: Vector2i) -> Vector2i:
	if _in_bounds(c.x, c.y) and not _astar.is_point_solid(c):
		return c
	for rad in range(1, 5):
		for dx in range(-rad, rad + 1):
			for dy in range(-rad, rad + 1):
				var nx := c.x + dx
				var ny := c.y + dy
				if _in_bounds(nx, ny) and not _astar.is_point_solid(Vector2i(nx, ny)):
					return Vector2i(nx, ny)
	return c
