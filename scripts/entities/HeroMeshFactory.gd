class_name HeroMeshFactory
extends RefCounted


static func make_mat(color: Color, roughness: float = 0.55, metallic: float = 0.15, emission_energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_energy
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = alpha
	return mat


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = 12
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func _add_sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material, scale: Vector3 = Vector3.ONE, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 14
	m.rings = 8
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func _add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = inner_r
	m.outer_radius = outer_r
	m.rings = 24
	m.ring_segments = 8
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func build_hero_visual(hero_id: String, team: int, is_player: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "VisualRoot"

	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	# 阵营脚底光环
	var team_col := Color(0.22, 0.70, 1.0, 0.72) if team == GameState.TEAM_BLUE else Color(1.0, 0.25, 0.25, 0.72)
	var ring_mat := make_mat(team_col, 0.3, 0.0, 1.4, 0.75)
	_add_torus(root, 0.78, 0.92, Vector3(0.0, 0.05, 0.0), ring_mat, "TeamRing")
	if is_player:
		var player_ring := make_mat(Color(1.0, 0.88, 0.35, 0.85), 0.2, 0.0, 1.8, 0.85)
		_add_torus(root, 0.96, 1.06, Vector3(0.0, 0.06, 0.0), player_ring, "PlayerRing")

	# 面向指示前箭头
	var arrow_mat := make_mat(Color(1.0, 0.92, 0.45, 0.85) if is_player else team_col, 0.3, 0.0, 1.2, 0.85)
	_add_box(root, Vector3(0.18, 0.04, 0.32), Vector3(0.0, 0.05, -1.1), arrow_mat, Vector3.ZERO, "FacingMark")

	var skin_mat := make_mat(Color(0.95, 0.80, 0.68), 0.65, 0.0)
	var dark_mat := make_mat(Color(0.16, 0.16, 0.20), 0.6, 0.2)
	var gold_mat := make_mat(Color(0.96, 0.78, 0.24), 0.3, 0.85, 0.2)
	var steel_mat := make_mat(Color(0.84, 0.90, 0.96), 0.25, 0.9, 0.15)
	var faction_trim := make_mat(Color(0.22, 0.56, 0.96) if team == GameState.TEAM_BLUE else Color(0.90, 0.24, 0.22), 0.4, 0.3, 0.3)

	match hero_id:
		"liubei":
			_build_liubei(body, skin_mat, gold_mat, steel_mat, dark_mat, faction_trim)
		"guanyu":
			_build_guanyu(body, skin_mat, gold_mat, steel_mat, dark_mat, faction_trim)
		"machao":
			_build_machao(body, skin_mat, gold_mat, steel_mat, dark_mat, faction_trim)
		"zhangfei":
			_build_zhangfei(body, skin_mat, gold_mat, steel_mat, dark_mat, faction_trim)
		"zhugeliang":
			_build_zhugeliang(body, skin_mat, gold_mat, steel_mat, dark_mat, faction_trim)
		_:
			_build_liubei(body, skin_mat, gold_mat, steel_mat, dark_mat, faction_trim)

	return root


static func _build_liubei(body: Node3D, skin: Material, gold: Material, steel: Material, dark: Material, trim: Material) -> void:
	var robe := make_mat(Color(0.74, 0.16, 0.18), 0.5, 0.15)
	var cape := make_mat(Color(0.58, 0.10, 0.12), 0.7, 0.0)
	# 双腿
	_add_cyl(body, 0.13, 0.15, 0.72, Vector3(-0.18, 0.36, 0.0), dark)
	_add_cyl(body, 0.13, 0.15, 0.72, Vector3(0.18, 0.36, 0.0), dark)
	# 帝王战袍躯干
	_add_cyl(body, 0.34, 0.44, 0.95, Vector3(0.0, 1.08, 0.0), robe)
	_add_box(body, Vector3(0.76, 0.26, 0.48), Vector3(0.0, 1.38, 0.0), gold)
	_add_box(body, Vector3(0.52, 0.16, 0.46), Vector3(0.0, 0.90, 0.0), trim)
	# 披风
	_add_box(body, Vector3(0.68, 1.05, 0.08), Vector3(0.0, 0.95, 0.32), cape, Vector3(12, 0, 0))
	# 头部与双缨皇冠
	_add_sphere(body, 0.24, Vector3(0.0, 1.76, 0.0), skin)
	_add_cyl(body, 0.20, 0.25, 0.22, Vector3(0.0, 1.98, 0.0), gold)
	_add_box(body, Vector3(0.06, 0.42, 0.06), Vector3(-0.14, 2.22, 0.04), gold, Vector3(0, 0, 18))
	_add_box(body, Vector3(0.06, 0.42, 0.06), Vector3(0.14, 2.22, 0.04), gold, Vector3(0, 0, -18))
	# 双手臂与双股剑
	var right_arm := Node3D.new()
	right_arm.name = "WeaponPivot"
	right_arm.position = Vector3(0.46, 1.32, 0.0)
	body.add_child(right_arm)
	_add_box(right_arm, Vector3(0.16, 0.48, 0.16), Vector3(0.0, -0.18, -0.14), robe, Vector3(45, 0, 0))
	_add_box(right_arm, Vector3(0.07, 0.12, 1.15), Vector3(0.0, -0.22, -0.78), steel, Vector3(0, 0, 0))
	_add_box(right_arm, Vector3(0.24, 0.08, 0.10), Vector3(0.0, -0.22, -0.24), gold)

	var left_arm := Node3D.new()
	left_arm.name = "OffhandPivot"
	left_arm.position = Vector3(-0.46, 1.32, 0.0)
	body.add_child(left_arm)
	_add_box(left_arm, Vector3(0.16, 0.48, 0.16), Vector3(0.0, -0.18, -0.14), robe, Vector3(45, 0, 0))
	_add_box(left_arm, Vector3(0.07, 0.12, 1.08), Vector3(0.0, -0.22, -0.74), steel)
	_add_box(left_arm, Vector3(0.24, 0.08, 0.10), Vector3(0.0, -0.22, -0.22), gold)


static func _build_guanyu(body: Node3D, skin: Material, gold: Material, steel: Material, dark: Material, trim: Material) -> void:
	var green_robe := make_mat(Color(0.12, 0.56, 0.28), 0.45, 0.2)
	var horse_mat := make_mat(Color(0.72, 0.14, 0.12), 0.45, 0.15)
	var mane_mat := make_mat(Color(0.95, 0.42, 0.16), 0.35, 0.2, 0.45)
	var jade_blade := make_mat(Color(0.28, 0.92, 0.58), 0.2, 0.7, 0.65)
	var beard_mat := make_mat(Color(0.08, 0.08, 0.10), 0.8, 0.0)

	# 赤兔宝马
	var horse := Node3D.new()
	horse.name = "Mount"
	body.add_child(horse)
	_add_box(horse, Vector3(0.68, 0.54, 1.52), Vector3(0.0, 0.80, 0.0), horse_mat)
	_add_box(horse, Vector3(0.74, 0.14, 0.68), Vector3(0.0, 1.10, 0.04), gold)
	# 四腿
	_add_cyl(horse, 0.09, 0.07, 0.70, Vector3(-0.24, 0.35, -0.52), horse_mat)
	_add_cyl(horse, 0.09, 0.07, 0.70, Vector3(0.24, 0.35, -0.52), horse_mat)
	_add_cyl(horse, 0.09, 0.07, 0.70, Vector3(-0.24, 0.35, 0.52), horse_mat)
	_add_cyl(horse, 0.09, 0.07, 0.70, Vector3(0.24, 0.35, 0.52), horse_mat)
	# 马首与烈焰鬃毛
	_add_box(horse, Vector3(0.26, 0.54, 0.32), Vector3(0.0, 1.24, -0.72), horse_mat, Vector3(26, 0, 0))
	_add_box(horse, Vector3(0.22, 0.24, 0.48), Vector3(0.0, 1.44, -0.96), horse_mat, Vector3(-16, 0, 0))
	_add_box(horse, Vector3(0.10, 0.42, 0.20), Vector3(0.0, 1.42, -0.60), mane_mat, Vector3(20, 0, 0))
	_add_box(horse, Vector3(0.14, 0.42, 0.60), Vector3(0.0, 1.18, 0.92), mane_mat, Vector3(-35, 0, 0), "TailFlame")

	# 关羽骑姿躯干
	_add_cyl(body, 0.32, 0.40, 0.86, Vector3(0.0, 1.50, 0.05), green_robe)
	_add_box(body, Vector3(0.76, 0.24, 0.44), Vector3(0.0, 1.78, 0.05), gold)
	_add_box(body, Vector3(0.56, 0.16, 0.42), Vector3(0.0, 1.34, 0.05), trim)
	# 红脸、绿巾、长须
	var red_face := make_mat(Color(0.86, 0.42, 0.34), 0.6, 0.0)
	_add_sphere(body, 0.23, Vector3(0.0, 2.10, 0.04), red_face)
	_add_cyl(body, 0.24, 0.25, 0.20, Vector3(0.0, 2.26, 0.04), green_robe)
	_add_box(body, Vector3(0.18, 0.48, 0.10), Vector3(0.0, 1.80, -0.18), beard_mat)

	# 青龙偃月刀（整刀沿BladeMount局部Y轴对齐，确保刀杆、金箍与偃月刀刃严丝合缝）
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.52, 1.72, 0.0)
	weapon.rotation_degrees = Vector3(0, -10, -12)
	body.add_child(weapon)
	var blade_mount := Node3D.new()
	blade_mount.position = Vector3(0.0, 0.25, -0.35)
	blade_mount.rotation_degrees = Vector3(45, 0, 0)
	weapon.add_child(blade_mount)
	_add_cyl(blade_mount, 0.05, 0.05, 2.30, Vector3(0.0, 0.0, 0.0), dark)
	_add_box(blade_mount, Vector3(0.16, 0.16, 0.18), Vector3(0.0, 1.12, 0.0), gold)
	_add_box(blade_mount, Vector3(0.09, 0.86, 0.34), Vector3(0.0, 1.56, -0.06), jade_blade)


static func _build_machao(body: Node3D, skin: Material, gold: Material, steel: Material, dark: Material, trim: Material) -> void:
	var silver_armor := make_mat(Color(0.86, 0.90, 0.96), 0.25, 0.85)
	var cape_mat := make_mat(Color(0.24, 0.56, 0.92), 0.55, 0.1, 0.15)
	var spear_glow := make_mat(Color(0.45, 0.92, 1.0), 0.15, 0.6, 1.1)

	_add_cyl(body, 0.12, 0.14, 0.74, Vector3(-0.17, 0.37, 0.0), dark)
	_add_cyl(body, 0.12, 0.14, 0.74, Vector3(0.17, 0.37, 0.0), dark)
	_add_cyl(body, 0.30, 0.36, 0.92, Vector3(0.0, 1.08, 0.0), silver_armor)
	_add_box(body, Vector3(0.74, 0.24, 0.44), Vector3(0.0, 1.38, 0.0), silver_armor)
	_add_box(body, Vector3(0.50, 0.14, 0.42), Vector3(0.0, 0.90, 0.0), trim)
	# 飞扬蓝白披风
	_add_box(body, Vector3(0.64, 1.08, 0.07), Vector3(0.0, 0.98, 0.32), cape_mat, Vector3(16, 0, 0))
	# 狮盔白羽
	_add_sphere(body, 0.22, Vector3(0.0, 1.74, 0.0), skin)
	_add_cyl(body, 0.22, 0.24, 0.22, Vector3(0.0, 1.90, 0.0), silver_armor)
	_add_box(body, Vector3(0.08, 0.55, 0.08), Vector3(-0.16, 2.22, 0.10), spear_glow, Vector3(-20, 0, 22))
	_add_box(body, Vector3(0.08, 0.55, 0.08), Vector3(0.16, 2.22, 0.10), spear_glow, Vector3(-20, 0, -22))

	# 冷晖银枪
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.42, 1.32, 0.0)
	body.add_child(weapon)
	_add_cyl(weapon, 0.04, 0.04, 2.25, Vector3(0.0, 0.0, -0.55), silver_armor, Vector3(88, 0, 0))
	_add_cyl(weapon, 0.01, 0.11, 0.52, Vector3(0.0, 0.02, -1.78), spear_glow, Vector3(90, 0, 0))
	# 背枪装饰
	_add_cyl(body, 0.035, 0.035, 1.6, Vector3(-0.22, 1.38, 0.26), silver_armor, Vector3(0, 0, 26))


static func _build_zhangfei(body: Node3D, _skin: Material, gold: Material, steel: Material, dark: Material, trim: Material) -> void:
	var bronze := make_mat(Color(0.32, 0.22, 0.16), 0.45, 0.7)
	var tiger_fur := make_mat(Color(0.88, 0.44, 0.16), 0.7, 0.1)
	var dark_skin := make_mat(Color(0.56, 0.36, 0.28), 0.65, 0.0)
	var mane := make_mat(Color(0.10, 0.08, 0.08), 0.85, 0.0)

	# 魁梧身躯
	_add_cyl(body, 0.18, 0.20, 0.72, Vector3(-0.24, 0.36, 0.0), dark)
	_add_cyl(body, 0.18, 0.20, 0.72, Vector3(0.24, 0.36, 0.0), dark)
	_add_cyl(body, 0.46, 0.52, 1.05, Vector3(0.0, 1.12, 0.0), bronze)
	_add_box(body, Vector3(1.06, 0.36, 0.60), Vector3(0.0, 1.50, 0.0), tiger_fur)
	_add_box(body, Vector3(0.68, 0.20, 0.54), Vector3(0.0, 0.92, 0.0), trim)
	# 狂狮怒首与鬃须
	_add_sphere(body, 0.29, Vector3(0.0, 1.88, 0.0), dark_skin)
	_add_box(body, Vector3(0.46, 0.38, 0.36), Vector3(0.0, 1.98, 0.12), mane)
	_add_box(body, Vector3(0.34, 0.32, 0.16), Vector3(0.0, 1.66, -0.22), mane)

	# 狂兽角（平时隐藏，开大变身显现）
	var beast_horns := Node3D.new()
	beast_horns.name = "BeastHorns"
	beast_horns.visible = false
	body.add_child(beast_horns)
	var horn_mat := make_mat(Color(1.0, 0.28, 0.14), 0.25, 0.3, 1.4)
	_add_cyl(beast_horns, 0.02, 0.12, 0.68, Vector3(-0.28, 2.25, -0.05), horn_mat, Vector3(18, 0, 28))
	_add_cyl(beast_horns, 0.02, 0.12, 0.68, Vector3(0.28, 2.25, -0.05), horn_mat, Vector3(18, 0, -28))
	_add_sphere(beast_horns, 0.32, Vector3(-0.56, 1.62, 0.0), horn_mat)
	_add_sphere(beast_horns, 0.32, Vector3(0.56, 1.62, 0.0), horn_mat)

	# 丈八蛇矛
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.58, 1.38, 0.0)
	body.add_child(weapon)
	_add_cyl(weapon, 0.06, 0.06, 2.5, Vector3(0.0, 0.0, -0.55), bronze, Vector3(86, 0, 0))
	_add_box(weapon, Vector3(0.10, 0.18, 0.36), Vector3(0.05, 0.0, -1.85), steel, Vector3(0, 18, 0))
	_add_box(weapon, Vector3(0.10, 0.18, 0.36), Vector3(-0.05, 0.0, -2.08), steel, Vector3(0, -18, 0))
	_add_cyl(weapon, 0.01, 0.09, 0.28, Vector3(0.0, 0.0, -2.30), gold, Vector3(90, 0, 0))


static func _build_zhugeliang(body: Node3D, skin: Material, gold: Material, _steel: Material, dark: Material, trim: Material) -> void:
	var cyan_robe := make_mat(Color(0.20, 0.46, 0.86), 0.5, 0.1)
	var white_trim := make_mat(Color(0.92, 0.96, 1.0), 0.4, 0.1, 0.2)
	var bagua_mat := make_mat(Color(0.38, 0.82, 1.0, 0.85), 0.2, 0.4, 1.3, 0.85)

	# 漂浮长袍身姿
	_add_cyl(body, 0.24, 0.48, 1.32, Vector3(0.0, 0.84, 0.0), cyan_robe)
	_add_box(body, Vector3(0.62, 0.20, 0.40), Vector3(0.0, 1.40, 0.0), white_trim)
	_add_box(body, Vector3(0.46, 0.14, 0.38), Vector3(0.0, 0.95, 0.0), trim)
	# 纶巾道冠
	_add_sphere(body, 0.22, Vector3(0.0, 1.72, 0.0), skin)
	_add_cyl(body, 0.18, 0.22, 0.24, Vector3(0.0, 1.94, 0.0), dark)
	_add_box(body, Vector3(0.10, 0.22, 0.10), Vector3(0.0, 2.10, 0.0), gold)
	# 脚底悬浮八卦阵环
	_add_torus(body, 0.62, 0.72, Vector3(0.0, 0.14, 0.0), bagua_mat, "BaguaRing")

	# 白羽扇
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.42, 1.32, -0.1)
	body.add_child(weapon)
	_add_box(weapon, Vector3(0.06, 0.10, 0.40), Vector3(0.0, 0.0, -0.22), gold)
	_add_box(weapon, Vector3(0.46, 0.05, 0.48), Vector3(0.0, 0.04, -0.58), white_trim, Vector3(0, 0, 12))


static func build_minion_visual(team: int, kind: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	var col := Color(0.24, 0.60, 0.96) if team == GameState.TEAM_BLUE else Color(0.92, 0.28, 0.24)
	var armor_mat := make_mat(col, 0.5, 0.35)
	var dark_mat := make_mat(Color(0.20, 0.20, 0.24), 0.7, 0.1)
	var gold_mat := make_mat(Color(0.94, 0.76, 0.24), 0.3, 0.8)

	match kind:
		"siege":
			# 墨家攻城车
			_add_box(body, Vector3(0.95, 0.52, 1.25), Vector3(0.0, 0.48, 0.0), armor_mat)
			_add_cyl(body, 0.26, 0.26, 1.15, Vector3(0.0, 0.26, -0.40), dark_mat, Vector3(0, 0, 90))
			_add_cyl(body, 0.26, 0.26, 1.15, Vector3(0.0, 0.26, 0.40), dark_mat, Vector3(0, 0, 90))
			_add_cyl(body, 0.14, 0.18, 0.95, Vector3(0.0, 0.82, -0.45), gold_mat, Vector3(72, 0, 0))
		"super":
			# 超级重甲兵
			_add_cyl(body, 0.36, 0.44, 1.15, Vector3(0.0, 0.72, 0.0), armor_mat)
			_add_box(body, Vector3(0.92, 0.32, 0.56), Vector3(0.0, 1.18, 0.0), gold_mat)
			_add_sphere(body, 0.24, Vector3(0.0, 1.48, 0.0), gold_mat)
			_add_box(body, Vector3(0.14, 0.55, 0.80), Vector3(0.48, 0.95, -0.35), gold_mat)
		"ranged":
			# 弩兵
			_add_cyl(body, 0.22, 0.28, 0.78, Vector3(0.0, 0.46, 0.0), armor_mat)
			_add_sphere(body, 0.18, Vector3(0.0, 0.98, 0.0), dark_mat)
			_add_box(body, Vector3(0.55, 0.08, 0.18), Vector3(0.0, 0.72, -0.38), gold_mat)
		_:
			# 近战步兵
			_add_cyl(body, 0.24, 0.30, 0.82, Vector3(0.0, 0.48, 0.0), armor_mat)
			_add_sphere(body, 0.19, Vector3(0.0, 1.02, 0.0), dark_mat)
			_add_box(body, Vector3(0.10, 0.48, 0.42), Vector3(-0.34, 0.62, -0.15), gold_mat)
			_add_box(body, Vector3(0.08, 0.12, 0.65), Vector3(0.32, 0.66, -0.35), gold_mat)

	return root


static func build_jungle_visual(kind: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	match kind:
		"blue_buff":
			var stone := make_mat(Color(0.24, 0.52, 0.85), 0.5, 0.2, 0.35)
			var core := make_mat(Color(0.35, 0.88, 1.0), 0.2, 0.4, 1.4)
			_add_box(body, Vector3(1.15, 1.45, 0.85), Vector3(0.0, 1.05, 0.0), stone)
			_add_box(body, Vector3(0.45, 0.90, 0.45), Vector3(-0.85, 0.95, 0.0), stone)
			_add_box(body, Vector3(0.45, 0.90, 0.45), Vector3(0.85, 0.95, 0.0), stone)
			_add_sphere(body, 0.36, Vector3(0.0, 1.20, -0.32), core)
			_add_sphere(body, 0.28, Vector3(0.0, 1.95, 0.0), stone)
		"red_buff":
			var bark := make_mat(Color(0.68, 0.20, 0.16), 0.6, 0.15, 0.35)
			var ember := make_mat(Color(1.0, 0.45, 0.15), 0.2, 0.3, 1.4)
			_add_box(body, Vector3(1.18, 1.48, 0.88), Vector3(0.0, 1.05, 0.0), bark)
			_add_box(body, Vector3(0.48, 0.92, 0.48), Vector3(-0.88, 0.95, 0.0), bark)
			_add_box(body, Vector3(0.48, 0.92, 0.48), Vector3(0.88, 0.95, 0.0), bark)
			_add_sphere(body, 0.36, Vector3(0.0, 1.20, -0.32), ember)
			_add_sphere(body, 0.30, Vector3(0.0, 1.98, 0.0), bark)
		"boss_overlord":
			var purple := make_mat(Color(0.44, 0.22, 0.72), 0.4, 0.4, 0.4)
			var crystal := make_mat(Color(0.82, 0.45, 1.0), 0.15, 0.3, 1.6)
			_add_cyl(body, 0.95, 1.25, 1.9, Vector3(0.0, 1.1, 0.0), purple)
			_add_box(body, Vector3(2.8, 0.25, 0.9), Vector3(0.0, 1.65, 0.35), purple)
			_add_sphere(body, 0.56, Vector3(0.0, 2.35, -0.4), crystal)
			_add_cyl(body, 0.04, 0.22, 1.1, Vector3(-0.55, 2.8, -0.3), crystal, Vector3(20, 0, 25))
			_add_cyl(body, 0.04, 0.22, 1.1, Vector3(0.55, 2.8, -0.3), crystal, Vector3(20, 0, -25))
		"boss_tyrant":
			var gold := make_mat(Color(0.88, 0.54, 0.14), 0.35, 0.5, 0.4)
			var flame := make_mat(Color(1.0, 0.78, 0.22), 0.2, 0.3, 1.5)
			_add_cyl(body, 0.90, 1.18, 1.85, Vector3(0.0, 1.05, 0.0), gold)
			_add_box(body, Vector3(2.6, 0.24, 0.85), Vector3(0.0, 1.6, 0.3), gold)
			_add_sphere(body, 0.54, Vector3(0.0, 2.3, -0.4), flame)
			_add_cyl(body, 0.04, 0.20, 1.0, Vector3(-0.50, 2.75, -0.25), flame, Vector3(20, 0, 22))
			_add_cyl(body, 0.04, 0.20, 1.0, Vector3(0.50, 2.75, -0.25), flame, Vector3(20, 0, -22))
		_:
			var fur := make_mat(Color(0.48, 0.45, 0.42), 0.75, 0.0)
			_add_box(body, Vector3(0.76, 0.65, 1.12), Vector3(0.0, 0.55, 0.0), fur)
			_add_sphere(body, 0.30, Vector3(0.0, 0.78, -0.62), fur)

	return root


static func build_tower_visual(team: int, is_crystal: bool) -> Node3D:
	var root := Node3D.new()
	var col := Color(0.22, 0.68, 1.0) if team == GameState.TEAM_BLUE else Color(1.0, 0.26, 0.24)
	var stone_mat := make_mat(Color(0.32, 0.34, 0.38), 0.7, 0.15)
	var roof_mat := make_mat(Color(0.18, 0.34, 0.58) if team == GameState.TEAM_BLUE else Color(0.56, 0.18, 0.18), 0.45, 0.35)
	var core_mat := make_mat(col, 0.15, 0.3, 1.8)

	if is_crystal:
		_add_cyl(root, 2.4, 2.9, 0.65, Vector3(0.0, 0.32, 0.0), stone_mat)
		_add_cyl(root, 1.5, 2.0, 0.80, Vector3(0.0, 0.95, 0.0), roof_mat)
		var core := _add_box(root, Vector3(1.5, 2.4, 1.5), Vector3(0.0, 2.7, 0.0), core_mat, Vector3(18, 45, 18), "CrystalCore")
		core.name = "CrystalCore"
		_add_torus(root, 1.85, 2.05, Vector3(0.0, 2.6, 0.0), core_mat, "CrystalRing")
	else:
		_add_cyl(root, 1.45, 1.85, 0.55, Vector3(0.0, 0.27, 0.0), stone_mat)
		_add_cyl(root, 0.92, 1.25, 2.6, Vector3(0.0, 1.85, 0.0), stone_mat)
		_add_cyl(root, 1.45, 1.55, 0.42, Vector3(0.0, 3.25, 0.0), roof_mat)
		_add_sphere(root, 0.62, Vector3(0.0, 4.15, 0.0), core_mat, Vector3.ONE, "CrystalCore")

	return root
