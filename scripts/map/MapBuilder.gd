class_name MapBuilder
extends RefCounted


static func build_map(parent: Node3D, config: Dictionary) -> Dictionary:
	var mode: String = config["mode"]
	var half_x: float = config["half_x"]
	var half_z: float = config["half_z"]

	var env_node := Node3D.new()
	env_node.name = "MapGeometry"
	parent.add_child(env_node)

	# 主地面（三国山林绿地）
	var grass_mat := HeroMeshFactory.make_mat(Color(0.14, 0.25, 0.16), 0.92, 0.0)
	_add_plane_box(env_node, Vector3(half_x * 2.0 + 16.0, 0.4, half_z * 2.0 + 16.0), Vector3(0.0, -0.2, 0.0), grass_mat, Vector3.ZERO)

	# 边界围墙装饰
	var border_mat := HeroMeshFactory.make_mat(Color(0.16, 0.14, 0.13), 0.85, 0.1)
	_add_plane_box(env_node, Vector3(half_x * 2.0 + 8.0, 2.5, 3.0), Vector3(0.0, 1.1, -half_z - 2.0), border_mat, Vector3.ZERO)
	_add_plane_box(env_node, Vector3(half_x * 2.0 + 8.0, 2.5, 3.0), Vector3(0.0, 1.1, half_z + 2.0), border_mat, Vector3.ZERO)
	_add_plane_box(env_node, Vector3(3.0, 2.5, half_z * 2.0 + 8.0), Vector3(-half_x - 2.0, 1.1, 0.0), border_mat, Vector3.ZERO)
	_add_plane_box(env_node, Vector3(3.0, 2.5, half_z * 2.0 + 8.0), Vector3(half_x + 2.0, 1.1, 0.0), border_mat, Vector3.ZERO)

	var road_mat := HeroMeshFactory.make_mat(Color(0.32, 0.29, 0.25), 0.86, 0.05)
	var trim_mat := HeroMeshFactory.make_mat(Color(0.45, 0.40, 0.32), 0.78, 0.1)
	var river_mat := HeroMeshFactory.make_mat(Color(0.12, 0.42, 0.62, 0.88), 0.18, 0.2, 0.25, 0.88)

	if mode == "5v5":
		# 河道（沿 x = z 从左上 -62,-62 到右下 +62,+62）
		var river_len := sqrt(pow(half_x * 2.0, 2.0) + pow(half_z * 2.0, 2.0))
		_add_plane_box(env_node, Vector3(9.5, 0.08, river_len), Vector3(0.0, 0.015, 0.0), river_mat, Vector3(0.0, 45.0, 0.0))

		# 上路、下路石板大道
		_add_plane_box(env_node, Vector3(8.5, 0.07, 108.0), Vector3(-50.0, 0.02, 0.0), road_mat, Vector3.ZERO)
		_add_plane_box(env_node, Vector3(108.0, 0.07, 8.5), Vector3(0.0, 0.02, -50.0), road_mat, Vector3.ZERO)
		_add_plane_box(env_node, Vector3(8.5, 0.07, 108.0), Vector3(50.0, 0.02, 0.0), road_mat, Vector3.ZERO)
		_add_plane_box(env_node, Vector3(108.0, 0.07, 8.5), Vector3(0.0, 0.02, 50.0), road_mat, Vector3.ZERO)
		# 中路对角石道（沿 x = -z 从蓝方左下 -50,+50 到红方右上 +50,-50）
		_add_plane_box(env_node, Vector3(8.5, 0.08, 138.0), Vector3(0.0, 0.03, 0.0), road_mat, Vector3(0.0, -45.0, 0.0))
		# 河道三处石桥面与低矮雕石栏杆（中路、上路拐角、下路拐角）
		_add_plane_box(env_node, Vector3(9.6, 0.10, 12.5), Vector3(0.0, 0.04, 0.0), trim_mat, Vector3(0.0, -45.0, 0.0))
		var rail_off := Vector3(4.6, 0.0, 0.0).rotated(Vector3.UP, deg_to_rad(-45.0))
		_add_plane_box(env_node, Vector3(0.5, 0.55, 12.5), Vector3(rail_off.x, 0.28, rail_off.z), trim_mat, Vector3(0.0, -45.0, 0.0))
		_add_plane_box(env_node, Vector3(0.5, 0.55, 12.5), Vector3(-rail_off.x, 0.28, -rail_off.z), trim_mat, Vector3(0.0, -45.0, 0.0))
		_add_plane_box(env_node, Vector3(11.0, 0.10, 11.0), Vector3(-50.0, 0.04, -50.0), trim_mat, Vector3.ZERO)
		_add_plane_box(env_node, Vector3(11.0, 0.10, 11.0), Vector3(50.0, 0.04, 50.0), trim_mat, Vector3.ZERO)
	else:
		# 1v1 墨家机关道宽阔石桥
		_add_plane_box(env_node, Vector3(half_x * 2.0, 0.08, 14.0), Vector3(0.0, 0.02, 0.0), road_mat, Vector3.ZERO)
		_add_plane_box(env_node, Vector3(7.0, 0.07, half_z * 2.0), Vector3(0.0, 0.01, 0.0), river_mat, Vector3.ZERO)
		_add_plane_box(env_node, Vector3(10.0, 0.12, 13.0), Vector3(0.0, 0.04, 0.0), trim_mat, Vector3.ZERO)

	# 蓝红高地泉水平台
	var blue_pad := HeroMeshFactory.make_mat(Color(0.16, 0.45, 0.85, 0.90), 0.3, 0.2, 0.55, 0.90)
	var red_pad := HeroMeshFactory.make_mat(Color(0.85, 0.20, 0.20, 0.90), 0.3, 0.2, 0.55, 0.90)
	_add_fountain_pad(env_node, config["blue_fountain"], blue_pad)
	_add_fountain_pad(env_node, config["red_fountain"], red_pad)

	# 野区地形山石墙体
	var rock_mat := HeroMeshFactory.make_mat(Color(0.24, 0.23, 0.22), 0.88, 0.05)
	var moss_mat := HeroMeshFactory.make_mat(Color(0.18, 0.34, 0.19), 0.85, 0.0)
	for obs in config["obstacles"]:
		var pos: Vector3 = obs["pos"]
		var half: Vector2 = obs["half"]
		_add_plane_box(env_node, Vector3(half.x * 2.0, 2.3, half.y * 2.0), Vector3(pos.x, 1.15, pos.z), rock_mat, Vector3.ZERO)
		_add_plane_box(env_node, Vector3(half.x * 1.85, 0.35, half.y * 1.85), Vector3(pos.x, 2.35, pos.z), moss_mat, Vector3.ZERO)

	# 草丛生成（保留节点引用以便进入时淡出半透明）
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


static func _add_plane_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_fountain_pad(parent: Node3D, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 4.6
	cyl.bottom_radius = 5.0
	cyl.height = 0.18
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.09, pos.z)
	parent.add_child(mi)


static func _build_bush_cluster(parent: Node3D, pos: Vector3, size: Vector2) -> Node3D:
	var cluster := Node3D.new()
	cluster.position = pos
	parent.add_child(cluster)

	var mat := HeroMeshFactory.make_mat(Color(0.18, 0.56, 0.24, 0.92), 0.75, 0.0, 0.08, 0.92)
	cluster.set_meta("bush_mat", mat)

	var count_x := maxi(2, int(round(size.x / 1.4)))
	var count_z := maxi(2, int(round(size.y / 1.4)))
	for ix in count_x:
		for iz in count_z:
			var fx: float = ((float(ix) + 0.5) / float(count_x) - 0.5) * size.x
			var fz: float = ((float(iz) + 0.5) / float(count_z) - 0.5) * size.y
			var tuft := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.25
			cyl.bottom_radius = 0.72
			cyl.height = 1.45 + randf() * 0.45
			cyl.radial_segments = 7
			tuft.mesh = cyl
			tuft.material_override = mat
			tuft.position = Vector3(fx + randf_range(-0.2, 0.2), cyl.height * 0.45, fz + randf_range(-0.2, 0.2))
			cluster.add_child(tuft)
	return cluster
