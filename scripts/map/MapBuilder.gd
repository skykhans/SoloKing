class_name MapBuilder
extends RefCounted


static func build_map(parent: Node3D, config: Dictionary) -> Dictionary:
	var mode: String = config["mode"]
	var half_x: float = config["half_x"]
	var half_z: float = config["half_z"]

	var env_node := Node3D.new()
	env_node.name = "MapGeometry"
	parent.add_child(env_node)

	# 质感山林地面
	var grass_mat := ArtMaterials.get_grass_mat()
	_add_plane_box(env_node, Vector3(half_x * 2.0 + 24.0, 0.4, half_z * 2.0 + 24.0), Vector3(0.0, -0.2, 0.0), grass_mat, Vector3.ZERO)

	# 边界石崖围城
	var rock_mat := ArtMaterials.get_rock_mat()
	_add_plane_box(env_node, Vector3(half_x * 2.0 + 10.0, 3.2, 3.6), Vector3(0.0, 1.4, -half_z - 2.2), rock_mat, Vector3.ZERO)
	_add_plane_box(env_node, Vector3(half_x * 2.0 + 10.0, 3.2, 3.6), Vector3(0.0, 1.4, half_z + 2.2), rock_mat, Vector3.ZERO)
	_add_plane_box(env_node, Vector3(3.6, 3.2, half_z * 2.0 + 10.0), Vector3(-half_x - 2.2, 1.4, 0.0), rock_mat, Vector3.ZERO)
	_add_plane_box(env_node, Vector3(3.6, 3.2, half_z * 2.0 + 10.0), Vector3(half_x + 2.2, 1.4, 0.0), rock_mat, Vector3.ZERO)

	var road_mat := ArtMaterials.get_road_mat()
	var road_sq_mat := ArtMaterials.get_road_square_mat()
	var curb_mat := HeroMeshFactory.make_mat(Color(0.46, 0.41, 0.34), 0.75, 0.1)
	var river_mat := ArtMaterials.get_river_shader_mat()

	if mode == "5v5":
		# 流动河道（沿 x = z）
		var river_len := sqrt(pow(half_x * 2.0, 2.0) + pow(half_z * 2.0, 2.0))
		_add_plane_box(env_node, Vector3(9.6, 0.08, river_len), Vector3(0.0, 0.015, 0.0), river_mat, Vector3(0.0, 45.0, 0.0))

		# 上路、下路石板大道与路边石缘
		_add_road_with_curb(env_node, Vector3(-50.0, 0.02, 0.0), 8.6, 108.0, 0.0, road_mat, curb_mat)
		_add_road_with_curb(env_node, Vector3(0.0, 0.02, -50.0), 8.6, 108.0, 90.0, road_mat, curb_mat)
		_add_road_with_curb(env_node, Vector3(50.0, 0.02, 0.0), 8.6, 108.0, 0.0, road_mat, curb_mat)
		_add_road_with_curb(env_node, Vector3(0.0, 0.02, 50.0), 8.6, 108.0, 90.0, road_mat, curb_mat)
		# 中路对角石道（沿 x = -z）
		_add_road_with_curb(env_node, Vector3(0.0, 0.03, 0.0), 8.6, 138.0, -45.0, road_mat, curb_mat)

		# 中路石桥 + 汉代宫灯石柱
		_add_bridge_with_lanterns(env_node, Vector3(0.0, 0.04, 0.0), -45.0, road_sq_mat, curb_mat)
		_add_plane_box(env_node, Vector3(11.4, 0.10, 11.4), Vector3(-50.0, 0.04, -50.0), road_sq_mat, Vector3.ZERO)
		_add_plane_box(env_node, Vector3(11.4, 0.10, 11.4), Vector3(50.0, 0.04, 50.0), road_sq_mat, Vector3.ZERO)

		# 龙坑石环：暗影主宰（紫晶环） & 暴君（金焰环）
		_add_boss_pit_ring(env_node, Vector3(-26.0, 0.05, -26.0), Color(0.68, 0.35, 1.0))
		_add_boss_pit_ring(env_node, Vector3(26.0, 0.05, 26.0), Color(1.0, 0.72, 0.22))
	else:
		# 1v1 墨家机关道宽阔石桥
		_add_road_with_curb(env_node, Vector3(0.0, 0.02, 0.0), 14.0, half_x * 2.0, 90.0, road_mat, curb_mat)
		_add_plane_box(env_node, Vector3(8.0, 0.01, half_z * 2.0), Vector3(0.0, 0.01, 0.0), river_mat, Vector3.ZERO)
		_add_bridge_with_lanterns(env_node, Vector3(0.0, 0.04, 0.0), 90.0, road_sq_mat, curb_mat)

	# 蓝红高地泉水圣坛 + 阵营旌旗
	_add_fountain_altar(env_node, config["blue_fountain"], GameState.TEAM_BLUE, road_sq_mat)
	_add_fountain_altar(env_node, config["red_fountain"], GameState.TEAM_RED, road_sq_mat)

	# 野区山石崖壁 + 松柏古树
	var moss_mat := HeroMeshFactory.make_mat(Color(0.16, 0.34, 0.18), 0.85, 0.0)
	var pine_trunk := HeroMeshFactory.make_mat(Color(0.28, 0.18, 0.12), 0.85, 0.0)
	var pine_leaf := HeroMeshFactory.make_mat(Color(0.11, 0.36, 0.18), 0.78, 0.0)
	for idx in config["obstacles"].size():
		var obs: Dictionary = config["obstacles"][idx]
		var pos: Vector3 = obs["pos"]
		var half: Vector2 = obs["half"]
		_add_plane_box(env_node, Vector3(half.x * 2.0, 2.3, half.y * 2.0), Vector3(pos.x, 1.15, pos.z), rock_mat, Vector3.ZERO, true)
		_add_plane_box(env_node, Vector3(half.x * 1.88, 0.35, half.y * 1.88), Vector3(pos.x, 2.38, pos.z), moss_mat, Vector3.ZERO, false)
		# 在高地山崖上错落点缀松树
		_add_pine_tree(env_node, Vector3(pos.x - half.x * 0.35, 2.5, pos.z - half.y * 0.25), pine_trunk, pine_leaf, 0.95)
		if half.x > 4.0 or half.y > 4.0:
			_add_pine_tree(env_node, Vector3(pos.x + half.x * 0.35, 2.5, pos.z + half.y * 0.25), pine_trunk, pine_leaf, 1.15)

	# 场边远景松林点缀
	var corners := [
		Vector3(-half_x + 4.0, 0.0, -half_z + 4.0),
		Vector3(half_x - 4.0, 0.0, half_z - 4.0),
	]
	if mode == "5v5":
		corners.append(Vector3(-42.0, 0.0, -58.0))
		corners.append(Vector3(42.0, 0.0, 58.0))
		corners.append(Vector3(-58.0, 0.0, -42.0))
		corners.append(Vector3(58.0, 0.0, 42.0))
	for cp in corners:
		_add_pine_tree(env_node, cp, pine_trunk, pine_leaf, 1.25)

	# 草丛生成（多层翠竹/茂草丛）
	var bush_nodes: Array[Dictionary] = []
	for b in config["bushes"]:
		var b_node := _build_bush_cluster(env_node, b["pos"], b["size"])
		bush_nodes.append({
			"node": b_node,
			"pos": b["pos"],
			"size": b["size"],
			"mat": b_node.get_meta("bush_mat"),
		})

	return {
		"env_node": env_node,
		"bushes": bush_nodes,
	}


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


static func _add_road_with_curb(parent: Node3D, pos: Vector3, width: float, length: float, rot_y: float, road_mat: Material, curb_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	parent.add_child(holder)
	_add_plane_box(holder, Vector3(width, 0.08, length), Vector3.ZERO, road_mat, Vector3.ZERO)
	_add_plane_box(holder, Vector3(0.32, 0.14, length), Vector3(-width * 0.5 - 0.12, 0.04, 0.0), curb_mat, Vector3.ZERO)
	_add_plane_box(holder, Vector3(0.32, 0.14, length), Vector3(width * 0.5 + 0.12, 0.04, 0.0), curb_mat, Vector3.ZERO)


static func _add_bridge_with_lanterns(parent: Node3D, pos: Vector3, rot_y: float, deck_mat: Material, curb_mat: Material) -> void:
	var bridge := Node3D.new()
	bridge.position = pos
	bridge.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	parent.add_child(bridge)
	_add_plane_box(bridge, Vector3(9.8, 0.12, 13.0), Vector3.ZERO, deck_mat, Vector3.ZERO)
	_add_plane_box(bridge, Vector3(0.55, 0.62, 13.0), Vector3(-4.9, 0.30, 0.0), curb_mat, Vector3.ZERO)
	_add_plane_box(bridge, Vector3(0.55, 0.62, 13.0), Vector3(4.9, 0.30, 0.0), curb_mat, Vector3.ZERO)

	var gold_mat := HeroMeshFactory.make_mat(Color(0.95, 0.78, 0.25), 0.3, 0.85, 0.2)
	var lantern_mat := HeroMeshFactory.make_mat(Color(1.0, 0.76, 0.26), 0.2, 0.1, 2.1)
	for sx in [-4.9, 4.9]:
		for sz in [-5.8, 5.8]:
			HeroMeshFactory._add_cyl(bridge, 0.30, 0.36, 1.4, Vector3(sx, 0.72, sz), curb_mat, Vector3.ZERO, 8)
			HeroMeshFactory._add_box(bridge, Vector3(0.55, 0.12, 0.55), Vector3(sx, 1.46, sz), gold_mat)
			HeroMeshFactory._add_sphere(bridge, 0.28, Vector3(sx, 1.76, sz), lantern_mat)
			HeroMeshFactory._add_cyl(bridge, 0.05, 0.42, 0.24, Vector3(sx, 2.06, sz), gold_mat, Vector3.ZERO, 6)


static func _add_boss_pit_ring(parent: Node3D, pos: Vector3, col: Color) -> void:
	var stone := ArtMaterials.get_road_square_mat()
	var glow := HeroMeshFactory.make_mat(col, 0.2, 0.1, 1.6, 0.75)
	HeroMeshFactory._add_cyl(parent, 5.2, 5.5, 0.08, Vector3(pos.x, 0.02, pos.z), stone, Vector3.ZERO, 24)
	HeroMeshFactory._add_torus(parent, 4.9, 5.15, Vector3(pos.x, 0.08, pos.z), glow)


static func _add_fountain_altar(parent: Node3D, pos: Vector3, team: int, stone_mat: Material) -> void:
	var col := Color(0.20, 0.62, 1.0) if team == GameState.TEAM_BLUE else Color(0.96, 0.24, 0.22)
	var rune_mat := HeroMeshFactory.make_mat(col, 0.2, 0.2, 1.4, 0.85)
	var gold_mat := HeroMeshFactory.make_mat(Color(0.95, 0.78, 0.26), 0.3, 0.85, 0.2)
	var banner_mat := HeroMeshFactory.make_mat(col, 0.55, 0.1, 0.35)

	HeroMeshFactory._add_cyl(parent, 4.9, 5.4, 0.22, Vector3(pos.x, 0.11, pos.z), stone_mat, Vector3.ZERO, 8)
	HeroMeshFactory._add_torus(parent, 4.3, 4.55, Vector3(pos.x, 0.24, pos.z), rune_mat)
	HeroMeshFactory._add_torus(parent, 2.5, 2.68, Vector3(pos.x, 0.24, pos.z), gold_mat)

	# 泉水四周 4 杆蜀汉/敌军战旗
	for i in 4:
		var ang := float(i) * PI * 0.5 + PI * 0.25
		var bx := pos.x + cos(ang) * 4.7
		var bz := pos.z + sin(ang) * 4.7
		HeroMeshFactory._add_cyl(parent, 0.07, 0.09, 3.6, Vector3(bx, 1.8, bz), gold_mat, Vector3.ZERO, 6)
		_add_plane_box(parent, Vector3(0.08, 1.35, 0.95), Vector3(bx, 2.85, bz), banner_mat, Vector3(0.0, rad_to_deg(-ang), 0.0))


static func _add_pine_tree(parent: Node3D, pos: Vector3, trunk_mat: Material, leaf_mat: Material, scale_val: float) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * scale_val
	parent.add_child(tree)
	HeroMeshFactory._add_cyl(tree, 0.20, 0.32, 2.2, Vector3(0.0, 1.1, 0.0), trunk_mat, Vector3.ZERO, 7)
	HeroMeshFactory._add_cyl(tree, 0.10, 1.45, 1.45, Vector3(0.0, 2.45, 0.0), leaf_mat, Vector3.ZERO, 8)
	HeroMeshFactory._add_cyl(tree, 0.08, 1.15, 1.25, Vector3(0.0, 3.35, 0.0), leaf_mat, Vector3.ZERO, 8)
	HeroMeshFactory._add_cyl(tree, 0.04, 0.80, 1.00, Vector3(0.0, 4.10, 0.0), leaf_mat, Vector3.ZERO, 8)


static func _build_bush_cluster(parent: Node3D, pos: Vector3, size: Vector2) -> Node3D:
	var cluster := Node3D.new()
	cluster.position = pos
	parent.add_child(cluster)

	var mat := HeroMeshFactory.make_mat(Color(0.16, 0.58, 0.25, 0.94), 0.72, 0.0, 0.12, 0.94)
	cluster.set_meta("bush_mat", mat)

	var count_x := maxi(2, int(round(size.x / 1.15)))
	var count_z := maxi(2, int(round(size.y / 1.15)))
	for ix in count_x:
		for iz in count_z:
			var fx: float = ((float(ix) + 0.5) / float(count_x) - 0.5) * size.x
			var fz: float = ((float(iz) + 0.5) / float(count_z) - 0.5) * size.y
			var h := 1.15 + randf() * 0.65
			var tuft := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.08
			cyl.bottom_radius = 0.52
			cyl.height = h
			cyl.radial_segments = 6
			tuft.mesh = cyl
			tuft.material_override = mat
			tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tuft.position = Vector3(fx + randf_range(-0.22, 0.22), h * 0.42, fz + randf_range(-0.22, 0.22))
			tuft.rotation_degrees = Vector3(randf_range(-10.0, 10.0), randf_range(0.0, 360.0), randf_range(-10.0, 10.0))
			cluster.add_child(tuft)
	return cluster
