class_name MapBuilder
extends RefCounted

const HeroModelLoader := preload("res://scripts/entities/HeroModelLoader.gd")


static func build_map(parent: Node3D, config: Dictionary) -> Dictionary:
	var mode: String = config["mode"]
	var half_x: float = config["half_x"]
	var half_z: float = config["half_z"]

	var env_node := Node3D.new()
	env_node.name = "MapGeometry"
	parent.add_child(env_node)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6241

	# 质感山林地面
	var grass_mat := ArtMaterials.get_grass_mat()
	_add_plane_box(env_node, Vector3(half_x * 2.0 + 24.0, 0.4, half_z * 2.0 + 24.0), Vector3(0.0, -0.2, 0.0), grass_mat, Vector3.ZERO)

	var road_mat := ArtMaterials.get_road_mat()
	var road_sq_mat := ArtMaterials.get_road_square_mat()
	var curb_mat := HeroMeshFactory.make_mat(Color("434c46"), 0.9, 0.03)
	var river_mat := ArtMaterials.get_river_shader_mat()

	var props_staging := Node3D.new()
	if mode == "5v5" or mode == "training":
		# 流动河道（沿 x = z，两端收束入对抗路/发育路弯道内侧）
		_add_river(env_node, Vector2(9.6, 114.0), 45.0, river_mat, true)

		# 上/下路铺石与对抗路/发育路弧角连接（参考王者荣耀峡谷外圈弯道）
		_add_road(env_node, Vector3(-51.0, 0.060, 2.5), 8.6, 93.0, 0.0, road_mat)
		_add_road(env_node, Vector3(2.5, 0.062, -51.0), 8.6, 93.0, 90.0, road_mat)
		_add_road(env_node, Vector3(-46.2, 0.064, -46.2), 8.6, 23.0, -45.0, road_mat)
		_add_road(env_node, Vector3(51.0, 0.060, -2.5), 8.6, 93.0, 0.0, road_mat)
		_add_road(env_node, Vector3(-2.5, 0.062, 51.0), 8.6, 93.0, 90.0, road_mat)
		_add_road(env_node, Vector3(46.2, 0.064, 46.2), 8.6, 23.0, -45.0, road_mat)
		# 中路对角石道（沿 x = -z，全程直通无阻挡）
		_add_road(env_node, Vector3(0.0, 0.070, 0.0), 9.0, 138.0, -45.0, road_mat)

		# 中路石桥 + 汉代宫灯石柱（统一放入静态道具批处理）
		_add_bridge_with_lanterns(props_staging, Vector3(0.0, 0.04, 0.0), -45.0, 10.0, road_sq_mat, curb_mat)
		for corner in [Vector3(-49.0, 0.12, 49.0), Vector3(49.0, 0.12, -49.0)]:
			HeroMeshFactory._add_cyl(props_staging, 8.3, 8.5, 0.09, corner, road_sq_mat, Vector3(0.0, 22.5, 0.0), 8)

		# 龙坑石环：暗影主宰（紫晶环） & 暴君（金焰环）
		for camp in config["jungle_camps"]:
			var ctype: String = String(camp.get("type", ""))
			if ctype == "boss_overlord":
				_add_boss_pit_ring(props_staging, camp["pos"], Color(0.68, 0.35, 1.0))
			elif ctype == "boss_tyrant":
				_add_boss_pit_ring(props_staging, camp["pos"], Color(1.0, 0.72, 0.22))
	else:
		# 1v1 墨家机关道宽阔石桥
		_add_road(env_node, Vector3(0.0, 0.060, 0.0), 14.0, half_x * 2.0, 90.0, road_mat)
		_add_river(env_node, Vector2(8.0, half_z * 2.0), 0.0, river_mat)
		_add_bridge_with_lanterns(props_staging, Vector3(0.0, 0.04, 0.0), 90.0, 14.4, road_sq_mat, curb_mat)

	# 蓝红高地泉水圣坛 + 阵营旌旗
	_add_fountain_altar(props_staging, config["blue_fountain"], GameState.TEAM_BLUE, road_sq_mat)
	_add_fountain_altar(props_staging, config["red_fountain"], GameState.TEAM_RED, road_sq_mat)
	env_node.add_child(_bake_static_hierarchy(props_staging, "MapProps", false))
	props_staging.free()

	# 野区山石崖壁 + 松柏古树（全部松柏合批为单个 ArrayMesh，大幅减少场景节点与绘制批次）
	var pine_trunk := HeroMeshFactory.make_mat(Color("584637"), 0.94, 0.0)
	var pine_leaf := HeroMeshFactory.make_mat(Color("344f3c"), 0.94, 0.0)
	var pine_tip := HeroMeshFactory.make_mat(Color("5b6e46"), 0.90, 0.0)
	var pine_staging := Node3D.new()
	var cliffs := SurfaceTool.new()
	cliffs.begin(Mesh.PRIMITIVE_TRIANGLES)
	cliffs.set_smooth_group(-1)
	_add_boundary_rocks(cliffs, half_x, half_z, rng)
	for obs in config["obstacles"]:
		var pos: Vector3 = obs["pos"]
		var half: Vector2 = obs["half"]
		var rot_deg: float = float(obs.get("rot", 0.0))
		var rad := deg_to_rad(rot_deg)
		var cos_t := cos(rad)
		var sin_t := sin(rad)
		_add_cliff(cliffs, pos, half, rng, rot_deg)
		_add_pine_tree(pine_staging, pos + _rotate_xz(Vector3(-half.x * 0.24, 1.45, -half.y * 0.24), cos_t, sin_t), pine_trunk, pine_leaf, pine_tip, 0.95)
		if half.x > 4.0 or half.y > 4.0:
			_add_pine_tree(pine_staging, pos + _rotate_xz(Vector3(half.x * 0.30, 1.45, half.y * 0.30), cos_t, sin_t), pine_trunk, pine_leaf, pine_tip, 1.1)
	cliffs.generate_normals()
	var rock_faces := MeshInstance3D.new()
	rock_faces.name = "Cliffs"
	rock_faces.mesh = cliffs.commit()
	rock_faces.material_override = ArtMaterials.get_rock_mat()
	rock_faces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	env_node.add_child(rock_faces)

	# 场边远景松林点缀
	var corners := [
		Vector3(-half_x + 4.0, 0.0, -half_z + 4.0),
		Vector3(half_x - 4.0, 0.0, half_z - 4.0),
	]
	if mode == "5v5" or mode == "training":
		corners.append(Vector3(-42.0, 0.0, -58.0))
		corners.append(Vector3(42.0, 0.0, 58.0))
		corners.append(Vector3(-58.0, 0.0, -42.0))
		corners.append(Vector3(58.0, 0.0, 42.0))
	for cp in corners:
		_add_pine_tree(pine_staging, cp, pine_trunk, pine_leaf, pine_tip, 1.25)
	env_node.add_child(_bake_static_hierarchy(pine_staging, "PineForest", false))
	pine_staging.free()

	# 草丛生成（多层翠竹/茂草丛）
	var bush_nodes: Array[Dictionary] = []
	for b in config["bushes"]:
		var b_rot: float = float(b.get("rot", 0.0))
		var b_node := _build_bush_cluster(env_node, b["pos"], b["size"], rng, b_rot)
		bush_nodes.append({
			"node": b_node,
			"pos": b["pos"],
			"size": b["size"],
			"rot": b_rot,
			"mat": b_node.get_meta("bush_mat"),
		})

	return {
		"env_node": env_node,
		"bushes": bush_nodes,
	}


static func _add_river(parent: Node3D, size: Vector2, angle: float, material: ShaderMaterial, taper_ends: bool = false) -> void:
	var ext_river := HeroModelLoader.build_river_visual(size, angle, material)
	if ext_river != null:
		parent.add_child(ext_river)
	else:
		var bed := SurfaceTool.new()
		bed.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var segments := ceili(size.y / 0.75)
		for i in range(segments + 1):
			var t := float(i) / segments
			var z := (t - 0.5) * size.y
			var center := sin(z * 0.19) * 0.70 + sin(z * 0.43) * 0.25
			var end_taper := 1.0
			if taper_ends:
				var end_dist := minf(t, 1.0 - t) * size.y
				end_taper = clampf(end_dist / 5.5, 0.22, 1.0)
			var width := size.x * (0.5 + 0.055 * sin(z * 0.31 + 0.85)) * end_taper
			for side in [-1.0, 1.0]:
				var bank := width + sin(z * 1.1 + side * 1.75) * 0.18 * end_taper
				bed.set_uv(Vector2(side * 0.5 + 0.5, t))
				bed.set_normal(Vector3.UP)
				bed.add_vertex(Vector3(center + side * bank, 0.0, z))
		var river := MeshInstance3D.new()
		river.name = "River"
		river.mesh = bed.commit()
		river.material_override = material
		river.position.y = 0.013
		river.rotation_degrees.y = angle
		river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(river)
	_add_optional_river_flora(parent, size, angle)


static func _add_optional_river_flora(parent: Node3D, size: Vector2, angle: float) -> void:
	var kinds: Array[String] = []
	for k: String in ["lotus", "reed", "river_rock"]:
		if HeroModelLoader.resolve_plant_model_path(k) != "":
			kinds.append(k)
	if kinds.is_empty():
		return
	var staging := Node3D.new()
	var flora_rng := RandomNumberGenerator.new()
	flora_rng.seed = 4189
	var count := clampi(int(size.y / 8.5), 4, 18)
	for i in count:
		var t := (float(i) + 0.5) / float(count)
		var z := (t - 0.5) * (size.y * 0.86)
		var center := sin(z * 0.19) * 0.70 + sin(z * 0.43) * 0.25
		var width := size.x * (0.5 + 0.055 * sin(z * 0.31 + 0.85))
		var side := -1.0 if i % 2 == 0 else 1.0
		var kind: String = kinds[i % kinds.size()]
		var prop_h := flora_rng.randf_range(0.55, 0.80) if kind == "lotus" else (flora_rng.randf_range(1.05, 1.55) if kind == "reed" else flora_rng.randf_range(0.65, 1.15))
		var prop := HeroModelLoader.build_plant_visual(kind, prop_h)
		if prop == null:
			continue
		var bank_offset := (-width * 0.55 if kind == "lotus" else (width + 0.35 + flora_rng.randf_range(0.0, 0.45)))
		prop.position = Vector3(center + side * bank_offset, 0.015, z)
		prop.rotation.y = flora_rng.randf() * TAU
		staging.add_child(prop)
	if staging.get_child_count() > 0:
		var baked := _bake_static_hierarchy(staging, "RiverFlora", false)
		baked.rotation_degrees.y = angle
		parent.add_child(baked)
	staging.free()


static func _add_boundary_rocks(surface: SurfaceTool, half_x: float, half_z: float, rng: RandomNumberGenerator) -> void:
	for side: float in [-1.0, 1.0]:
		for x in range(ceili(-half_x), ceili(half_x) + 1, 6):
			var z := side * (half_z + rng.randf_range(1.8, 3.1))
			_add_crag(surface, Vector3(x, -0.2, z), Vector3(4.6, rng.randf_range(3.6, 6.2), 3.3), rng)
		for z in range(ceili(-half_z), ceili(half_z) + 1, 6):
			var x := side * (half_x + rng.randf_range(1.8, 3.1))
			_add_crag(surface, Vector3(x, -0.2, z), Vector3(3.3, rng.randf_range(3.6, 6.2), 4.6), rng)


static func _rotate_xz(v: Vector3, cos_t: float, sin_t: float) -> Vector3:
	return Vector3(v.x * cos_t + v.z * sin_t, v.y, -v.x * sin_t + v.z * cos_t)


static func _add_cliff(surface: SurfaceTool, pos: Vector3, half: Vector2, rng: RandomNumberGenerator, rot_deg: float = 0.0) -> void:
	var long_x := half.x > half.y
	var extent := maxf(half.x, half.y)
	var count := ceili(extent * 0.62)
	var step := extent * 2.0 / count
	var rad := deg_to_rad(rot_deg)
	var cos_t := cos(rad)
	var sin_t := sin(rad)
	for i in count:
		var offset := (i + 0.5) * step - extent
		var local_c := Vector3(offset, -0.15, 0.0) if long_x else Vector3(0.0, -0.15, offset)
		var center := pos + _rotate_xz(local_c, cos_t, sin_t)
		var width := (step * 0.66) if long_x else half.x * 0.96
		var depth := half.y * 0.96 if long_x else (step * 0.66)
		_add_crag(surface, center, Vector3(width, rng.randf_range(2.35, 3.45), depth), rng, rot_deg)


static func _add_crag(surface: SurfaceTool, base: Vector3, size: Vector3, rng: RandomNumberGenerator, rot_deg: float = 0.0) -> void:
	const SIDES := 8
	const LEVELS := [Vector2(0.0, 1.0), Vector2(0.27, 0.95), Vector2(0.68, 0.87), Vector2(1.0, 0.57)]
	var rad := deg_to_rad(rot_deg)
	var cos_t := cos(rad)
	var sin_t := sin(rad)
	var stone := Color("52676a").lerp(Color("626e65"), rng.randf())
	var colors := [stone.darkened(0.28), stone, stone.lightened(0.10), stone.lerp(Color("687454"), 0.55)]
	var lean := _rotate_xz(Vector3(rng.randf_range(-0.43, 0.43), 0.0, rng.randf_range(-0.43, 0.43)), cos_t, sin_t)
	var outline := PackedVector3Array()
	var points := PackedVector3Array()
	for side in SIDES:
		var angle := (side + 0.5) * TAU / SIDES + rng.randf_range(-0.18, 0.18)
		var height := rng.randf_range(-0.14, 0.14)
		var bulge := rng.randf_range(0.88, 1.10)
		outline.append(Vector3(cos(angle) * size.x * bulge, height, sin(angle) * size.z * bulge))
	for level in LEVELS:
		for point in outline:
			var height: float = level.x + point.y * level.x
			var offset := _rotate_xz(Vector3(point.x * level.y, size.y * height, point.z * level.y), cos_t, sin_t)
			points.append(base + offset + lean * height)

	var repeat := (size.x + size.z) * 0.20
	var texture_offset := rng.randf()
	for tier in range(LEVELS.size() - 1):
		for side in SIDES:
			var next := (side + 1) % SIDES
			var lower := tier * SIDES
			var upper := lower + SIDES
			var u := texture_offset + repeat * side / SIDES
			var u_next := texture_offset + repeat * (side + 1) / SIDES
			var tint: Color = colors[tier]
			var upper_tint: Color = colors[tier + 1]
			var shade := rng.randf_range(-0.08, 0.08)
			surface.add_triangle_fan(PackedVector3Array([points[lower + side], points[lower + next], points[upper + next], points[upper + side]]),
				PackedVector2Array([Vector2(u, points[lower + side].y), Vector2(u_next, points[lower + next].y),
					Vector2(u_next, points[upper + next].y), Vector2(u, points[upper + side].y)]),
				PackedColorArray([tint.lightened(shade), tint, upper_tint, upper_tint.lightened(shade)]))

	var peak := base + lean + Vector3.UP * size.y * 1.02
	var top := (LEVELS.size() - 1) * SIDES
	for side in SIDES:
		var a := points[top + side]
		var b := points[top + (side + 1) % SIDES]
		surface.add_triangle_fan(PackedVector3Array([peak, a, b]),
			PackedVector2Array([Vector2(peak.x, peak.z) * 0.29, Vector2(a.x, a.z) * 0.29, Vector2(b.x, b.z) * 0.29]),
			PackedColorArray([colors[-1], colors[-1], colors[-1]]))


static func _add_plane_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3, cast_shadows: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not cast_shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_road(parent: Node3D, pos: Vector3, width: float, length: float, rot_y: float, material: Material) -> void:
	var road := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, length)
	road.mesh = plane
	road.material_override = material
	road.position = pos
	road.rotation_degrees.y = rot_y
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(road)


static func _add_bridge_with_lanterns(parent: Node3D, pos: Vector3, rot_y: float, width: float, deck_mat: Material, curb_mat: Material) -> void:
	var bridge := Node3D.new()
	bridge.position = pos
	bridge.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	parent.add_child(bridge)
	_add_plane_box(bridge, Vector3(width, 0.12, 13.0), Vector3.ZERO, deck_mat, Vector3.ZERO)
	for end in [-6.34, 6.34]:
		_add_plane_box(bridge, Vector3(width, 0.035, 0.25), Vector3(0.0, 0.074, end), curb_mat, Vector3.ZERO)

	var bronze_mat := HeroMeshFactory.make_mat(Color("a78656"), 0.47, 0.48)
	var lantern_mat := HeroMeshFactory.make_mat(Color("e9b878"), 0.56, 0.05, 0.6)
	for sx in [-width * 0.5, width * 0.5]:
		_add_plane_box(bridge, Vector3(0.55, 0.62, 13.0), Vector3(sx, 0.30, 0.0), curb_mat, Vector3.ZERO)
		_add_plane_box(bridge, Vector3(0.69, 0.18, 13.3), Vector3(sx, 0.65, 0.0), deck_mat, Vector3.ZERO)
		for sz in [-5.8, 5.8]:
			HeroMeshFactory._add_cyl(bridge, 0.30, 0.36, 1.4, Vector3(sx, 0.72, sz), curb_mat, Vector3.ZERO, 8)
			HeroMeshFactory._add_box(bridge, Vector3(0.55, 0.12, 0.55), Vector3(sx, 1.46, sz), bronze_mat)
			HeroMeshFactory._add_cyl(bridge, 0.25, 0.19, 0.40, Vector3(sx, 1.72, sz), lantern_mat, Vector3.ZERO, 6)
			HeroMeshFactory._add_cyl(bridge, 0.08, 0.36, 0.22, Vector3(sx, 2.02, sz), bronze_mat, Vector3.ZERO, 6)


static func _add_boss_pit_ring(parent: Node3D, pos: Vector3, col: Color) -> void:
	var stone := ArtMaterials.get_road_square_mat()
	var glow := HeroMeshFactory.make_mat(col, 0.2, 0.1, 1.6, 0.75)
	HeroMeshFactory._add_cyl(parent, 5.2, 5.5, 0.08, Vector3(pos.x, 0.02, pos.z), stone, Vector3.ZERO, 24)
	HeroMeshFactory._add_torus(parent, 4.9, 5.15, Vector3(pos.x, 0.08, pos.z), glow)


static func _add_fountain_altar(parent: Node3D, pos: Vector3, team: int, stone_mat: Material) -> void:
	var col := Color(0.20, 0.62, 1.0) if team == GameState.TEAM_BLUE else Color(0.96, 0.24, 0.22)
	var rune_mat := HeroMeshFactory.make_mat(col, 0.2, 0.2, 1.4, 0.85)
	var gold_mat := HeroMeshFactory.make_mat(Color("b9955e"), 0.45, 0.54, 0.13)
	var banner_mat := HeroMeshFactory.make_mat(col.darkened(0.17), 0.86, 0.0, 0.22)
	var foundation := HeroMeshFactory.make_mat(Color("514e40"), 0.9, 0.08)

	HeroMeshFactory._add_cyl(parent, 6.4, 7.2, 0.12, pos + Vector3(0.0, 0.04, 0.0), foundation, Vector3.ZERO, 8)
	HeroMeshFactory._add_cyl(parent, 4.9, 5.4, 0.22, Vector3(pos.x, 0.11, pos.z), stone_mat, Vector3.ZERO, 8)
	HeroMeshFactory._add_torus(parent, 4.30, 4.46, Vector3(pos.x, 0.24, pos.z), rune_mat)
	HeroMeshFactory._add_torus(parent, 3.24, 3.33, Vector3(pos.x, 0.24, pos.z), gold_mat)
	for i in 8:
		var angle := float(i) * TAU / 8.0
		var outward := Vector3(sin(angle), 0.0, cos(angle))
		_add_plane_box(parent, Vector3(0.12, 0.02, 0.60), pos + outward * 3.84 + Vector3.UP * 0.23, gold_mat, Vector3(0.0, rad_to_deg(angle), 0.0))

	# 泉水四周 4 杆蜀汉/敌军战旗
	for i in 4:
		var ang := float(i) * PI * 0.5 + PI * 0.25
		var bx := pos.x + cos(ang) * 4.7
		var bz := pos.z + sin(ang) * 4.7
		HeroMeshFactory._add_cyl(parent, 0.07, 0.09, 3.6, Vector3(bx, 1.8, bz), gold_mat, Vector3.ZERO, 6)
		var banner := Node3D.new()
		banner.position = Vector3(bx, 2.72, bz)
		banner.rotation.y = -ang
		parent.add_child(banner)
		_add_plane_box(banner, Vector3(1.20, 0.08, 0.08), Vector3(0.0, 0.70, 0.0), gold_mat, Vector3.ZERO)
		_add_plane_box(banner, Vector3(0.92, 1.25, 0.06), Vector3.ZERO, banner_mat, Vector3.ZERO)
		_add_plane_box(banner, Vector3(0.63, 0.04, 0.08), Vector3(0.0, -0.48, 0.0), gold_mat, Vector3.ZERO)


static func _add_pine_tree(parent: Node3D, pos: Vector3, trunk_mat: Material, leaf_mat: Material, tips: Material, scale_val: float) -> void:
	var ext_pine := HeroModelLoader.build_plant_visual("pine", 4.6 * scale_val)
	if ext_pine != null:
		ext_pine.position = pos
		ext_pine.rotation.y = pos.x * 0.41 + pos.z * 0.16
		parent.add_child(ext_pine)
		return
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * scale_val
	tree.rotation.y = pos.x * 0.41 + pos.z * 0.16
	parent.add_child(tree)
	HeroMeshFactory._add_cyl(tree, 0.15, 0.31, 2.35, Vector3(0.0, 0.98, 0.0), trunk_mat, Vector3(9, 0, 0), 5)
	HeroMeshFactory._add_cyl(tree, 0.06, 0.16, 1.9, Vector3(0.16, 2.83, 0.18), trunk_mat, Vector3(-8, 0, -13), 5)
	for tier in 4:
		var sign_x := -1.0 if tier % 2 == 0 else 1.0
		var offset := Vector3(sign_x * (0.85 - tier * 0.14), 2.18 + tier * 0.58, sin(tier * 2.8) * 0.62)
		var radius := 1.24 - tier * 0.18
		HeroMeshFactory._add_cyl(tree, radius * 0.75, radius, 0.42, offset, leaf_mat, Vector3(4, tier * 25.0, sign_x * 11.0), 5)
		HeroMeshFactory._add_cyl(tree, radius * 0.24, radius * 0.72, 0.37, offset + Vector3.UP * 0.26, tips, Vector3(4, tier * 25.0, sign_x * 11.0), 5)


static func _bake_static_hierarchy(root: Node3D, out_name: String, cast_shadows: bool = true) -> MeshInstance3D:
	var surfaces: Dictionary = {}
	var deindexed: Dictionary = {}
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var acc_xf: Transform3D = item[1]
		for ch in n.get_children():
			if ch is MeshInstance3D:
				var mi := ch as MeshInstance3D
				var ch_xf := acc_xf * mi.transform
				var src := mi.mesh
				if src != null:
					var sid := src.get_instance_id()
					for surf_idx in src.get_surface_count():
						if src is ArrayMesh and (src as ArrayMesh).surface_get_primitive_type(surf_idx) != Mesh.PRIMITIVE_TRIANGLES:
							continue
						var mat: Material = mi.get_active_material(surf_idx)
						if not surfaces.has(mat):
							var st := SurfaceTool.new()
							st.begin(Mesh.PRIMITIVE_TRIANGLES)
							st.set_material(mat)
							surfaces[mat] = st
						var dkey := "%d_%d" % [sid, surf_idx]
						if not deindexed.has(dkey):
							var arrays: Array = src.surface_get_arrays(surf_idx)
							var indices: Variant = arrays[Mesh.ARRAY_INDEX]
							if indices != null and not indices.is_empty():
								var piece := SurfaceTool.new()
								piece.create_from(src, surf_idx)
								piece.deindex()
								deindexed[dkey] = piece.commit()
							else:
								var piece_raw := ArrayMesh.new()
								piece_raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
								deindexed[dkey] = piece_raw
						(surfaces[mat] as SurfaceTool).append_from(deindexed[dkey], 0, ch_xf)
				if mi.get_child_count() > 0:
					stack.append([mi, ch_xf])
			elif ch is Node3D:
				stack.append([ch, acc_xf * (ch as Node3D).transform])
	var baked := ArrayMesh.new()
	for st: SurfaceTool in surfaces.values():
		st.index()
		st.commit(baked)
	var out := MeshInstance3D.new()
	out.name = out_name
	out.mesh = baked
	if not cast_shadows:
		out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _build_bush_cluster(parent: Node3D, pos: Vector3, size: Vector2, rng: RandomNumberGenerator, rot_deg: float = 0.0) -> Node3D:
	var cluster := Node3D.new()
	cluster.position = pos
	cluster.rotation_degrees.y = rot_deg
	parent.add_child(cluster)

	var ext_bush := HeroModelLoader.build_plant_visual("bush", clampf(minf(size.x, size.y) * 0.40, 1.15, 1.85), size)
	if ext_bush != null:
		cluster.add_child(ext_bush)
		cluster.set_meta("bush_mat", HeroModelLoader.prepare_bush_fade_material(ext_bush))
		return cluster

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cluster.set_meta("bush_mat", mat)

	var blades := SurfaceTool.new()
	blades.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count_x := maxi(2, ceili(size.x / 0.58))
	var count_z := maxi(2, ceili(size.y / 0.58))
	for ix in count_x:
		for iz in count_z:
			var x := ((ix + 0.5) / count_x - 0.5) * size.x + rng.randf_range(-0.23, 0.23)
			var z := ((iz + 0.5) / count_z - 0.5) * size.y + rng.randf_range(-0.23, 0.23)
			for blade in 4:
				var angle := blade * TAU / 4.0 + rng.randf_range(-0.6, 0.6)
				var bend := Vector3(cos(angle), 0.0, sin(angle))
				var base := Vector3(x, 0.02, z) + bend * 0.11
				var span := bend.cross(Vector3.UP) * rng.randf_range(0.10, 0.19)
				var tip := base + bend * rng.randf_range(0.27, 0.58) + Vector3.UP * rng.randf_range(0.95, 1.74)
				var center := base.lerp(tip, 0.49) - bend * 0.09
				var low := Color("263f30")
				var middle := Color("537b48")
				var high := Color("9ea761").lerp(Color("c0bc7a"), rng.randf())
				blades.add_triangle_fan(PackedVector3Array([base - span, base + span, center + span * 0.73, tip, center - span * 0.73]),
					PackedVector2Array(), PackedColorArray([low, low, middle, high, middle]))
	blades.generate_normals()
	var foliage := MeshInstance3D.new()
	foliage.mesh = blades.commit()
	foliage.material_override = mat
	foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cluster.add_child(foliage)
	return cluster
