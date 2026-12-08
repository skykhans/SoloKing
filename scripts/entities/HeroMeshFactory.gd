class_name HeroMeshFactory
extends RefCounted


static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func make_mat(color: Color, roughness: float = 0.55, metallic: float = 0.15, emission_energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f|%.2f" % [color.to_html(true), roughness, metallic, emission_energy, alpha]
	if _mat_cache.has(key):
		return _mat_cache[key]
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
	_mat_cache[key] = mat
	return mat


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "box_%.2f_%.2f_%.2f" % [size.x, size.y, size.z]
	var m: BoxMesh = _mesh_cache.get(key)
	if m == null:
		m = BoxMesh.new()
		m.size = size
		_mesh_cache[key] = m
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "cyl_%.2f_%.2f_%.2f_%d" % [r_top, r_bot, h, segs]
	var m: CylinderMesh = _mesh_cache.get(key)
	if m == null:
		m = CylinderMesh.new()
		m.top_radius = r_top
		m.bottom_radius = r_bot
		m.height = h
		m.radial_segments = segs
		_mesh_cache[key] = m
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
	var key := "sph_%.2f" % radius
	var m: SphereMesh = _mesh_cache.get(key)
	if m == null:
		m = SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = 14
		m.rings = 8
		_mesh_cache[key] = m
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func _add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "tor_%.2f_%.2f" % [inner_r, outer_r]
	var m: TorusMesh = _mesh_cache.get(key)
	if m == null:
		m = TorusMesh.new()
		m.inner_radius = inner_r
		m.outer_radius = outer_r
		m.rings = 28
		m.ring_segments = 8
		_mesh_cache[key] = m
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func _add_face_eyes(parent: Node3D, head_pos: Vector3, eye_col: Color, hair_mat: Material, beard_len: float = 0.0) -> void:
	var eye_mat := make_mat(eye_col, 0.2, 0.0, 0.9)
	_add_box(parent, Vector3(0.06, 0.035, 0.04), head_pos + Vector3(-0.08, 0.02, -0.20), eye_mat)
	_add_box(parent, Vector3(0.06, 0.035, 0.04), head_pos + Vector3(0.08, 0.02, -0.20), eye_mat)
	# 剑眉
	_add_box(parent, Vector3(0.09, 0.025, 0.04), head_pos + Vector3(-0.09, 0.065, -0.20), hair_mat, Vector3(0, 0, -10))
	_add_box(parent, Vector3(0.09, 0.025, 0.04), head_pos + Vector3(0.09, 0.065, -0.20), hair_mat, Vector3(0, 0, 10))
	if beard_len > 0.0:
		_add_box(parent, Vector3(0.16, beard_len, 0.08), head_pos + Vector3(0.0, -0.16 - beard_len * 0.45, -0.19), hair_mat)
		_add_box(parent, Vector3(0.05, beard_len * 0.75, 0.06), head_pos + Vector3(-0.10, -0.14 - beard_len * 0.35, -0.16), hair_mat)
		_add_box(parent, Vector3(0.05, beard_len * 0.75, 0.06), head_pos + Vector3(0.10, -0.14 - beard_len * 0.35, -0.16), hair_mat)


static func build_hero_visual(hero_id: String, team: int, is_player: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "VisualRoot"

	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	# 阵营光环与地面指示箭头
	var team_col := Color(0.22, 0.72, 1.0, 0.78) if team == GameState.TEAM_BLUE else Color(1.0, 0.25, 0.25, 0.78)
	var ring_mat := make_mat(team_col, 0.25, 0.0, 1.4, 0.78)
	var tr := _add_torus(root, 0.80, 0.92, Vector3(0.0, 0.05, 0.0), ring_mat, Vector3.ZERO, "TeamRing")
	tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_player:
		var player_ring := make_mat(Color(1.0, 0.88, 0.35, 0.88), 0.2, 0.0, 1.9, 0.88)
		var pr := _add_torus(root, 0.98, 1.08, Vector3(0.0, 0.06, 0.0), player_ring, Vector3.ZERO, "PlayerRing")
		pr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var arrow_mat := make_mat(Color(1.0, 0.92, 0.45, 0.88) if is_player else team_col, 0.25, 0.0, 1.3, 0.88)
	var fm := _add_box(root, Vector3(0.14, 0.04, 0.30), Vector3(0.0, 0.05, -1.16), arrow_mat, Vector3.ZERO, "FacingMark")
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var skin_mat := make_mat(Color(0.95, 0.80, 0.68), 0.62, 0.0)
	var dark_mat := make_mat(Color(0.14, 0.14, 0.18), 0.55, 0.25)
	var hair_mat := make_mat(Color(0.07, 0.07, 0.09), 0.78, 0.0)
	var gold_mat := ArtMaterials.get_armor_scale_mat(Color(0.96, 0.78, 0.24), 0.82, 0.28, 0.18)
	var steel_mat := make_mat(Color(0.86, 0.92, 0.98), 0.22, 0.92, 0.18)
	var faction_trim := make_mat(Color(0.22, 0.58, 0.98) if team == GameState.TEAM_BLUE else Color(0.92, 0.24, 0.22), 0.35, 0.35, 0.40)

	var is_red := team == GameState.TEAM_RED
	match hero_id:
		"liubei":
			_build_liubei(body, skin_mat, hair_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)
		"guanyu":
			_build_guanyu(body, hair_mat, gold_mat, dark_mat, faction_trim, is_red)
		"machao":
			_build_machao(body, skin_mat, hair_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)
		"zhangfei":
			_build_zhangfei(body, hair_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)
		"zhugeliang":
			_build_zhugeliang(body, skin_mat, hair_mat, gold_mat, dark_mat, faction_trim, is_red)
		_:
			_build_liubei(body, skin_mat, hair_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)

	return root


static func _build_liubei(body: Node3D, skin: Material, hair: Material, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var robe := ArtMaterials.get_armor_scale_mat(Color(0.38, 0.10, 0.14) if is_red else Color(0.76, 0.16, 0.18), 0.35, 0.45)
	var cape := make_mat(Color(0.22, 0.06, 0.09) if is_red else Color(0.58, 0.08, 0.12), 0.65, 0.05)
	var sword_glow := make_mat(Color(1.0, 0.34, 0.28) if is_red else Color(1.0, 0.88, 0.32), 0.15, 0.7, 1.35)

	# 关节双腿（围绕髋部枢轴摆动）
	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.18, 0.72, 0.0)
	body.add_child(l_leg)
	_add_cyl(l_leg, 0.13, 0.16, 0.72, Vector3(0.0, -0.36, 0.0), dark)
	_add_box(l_leg, Vector3(0.18, 0.22, 0.22), Vector3(0.0, -0.30, -0.02), gold)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.18, 0.72, 0.0)
	body.add_child(r_leg)
	_add_cyl(r_leg, 0.13, 0.16, 0.72, Vector3(0.0, -0.36, 0.0), dark)
	_add_box(r_leg, Vector3(0.18, 0.22, 0.22), Vector3(0.0, -0.30, -0.02), gold)

	# 帝王战甲与裙甲
	_add_cyl(body, 0.33, 0.48, 0.98, Vector3(0.0, 1.06, 0.0), robe)
	_add_box(body, Vector3(0.56, 0.46, 0.48), Vector3(0.0, 1.24, 0.0), gold)
	_add_box(body, Vector3(0.54, 0.16, 0.50), Vector3(0.0, 0.90, 0.0), trim)
	# 双肩龙翼肩甲
	_add_box(body, Vector3(0.28, 0.22, 0.42), Vector3(-0.42, 1.44, 0.0), gold, Vector3(0, 0, 18))
	_add_box(body, Vector3(0.28, 0.22, 0.42), Vector3(0.42, 1.44, 0.0), gold, Vector3(0, 0, -18))
	# 分叉双尾帝王披风（绕肩枢轴飘扬）
	var cape_p := Node3D.new()
	cape_p.name = "CapePivot"
	cape_p.position = Vector3(0.0, 1.44, 0.22)
	body.add_child(cape_p)
	_add_box(cape_p, Vector3(0.32, 1.08, 0.07), Vector3(-0.18, -0.52, 0.10), cape, Vector3(12, 0, 6))
	_add_box(cape_p, Vector3(0.32, 1.08, 0.07), Vector3(0.18, -0.52, 0.10), cape, Vector3(12, 0, -6))
	# 头部、五官与双缨皇冠
	_add_sphere(body, 0.23, Vector3(0.0, 1.76, 0.0), skin)
	_add_face_eyes(body, Vector3(0.0, 1.76, 0.0), Color(0.25, 0.18, 0.12), hair, 0.16)
	_add_cyl(body, 0.21, 0.25, 0.24, Vector3(0.0, 1.98, 0.0), gold)
	_add_box(body, Vector3(0.36, 0.05, 0.34), Vector3(0.0, 2.10, 0.0), gold)
	_add_box(body, Vector3(0.06, 0.48, 0.06), Vector3(-0.16, 2.26, 0.06), sword_glow, Vector3(-12, 0, 20))
	_add_box(body, Vector3(0.06, 0.48, 0.06), Vector3(0.16, 2.26, 0.06), sword_glow, Vector3(-12, 0, -20))

	# 右手与左手：双股剑
	for side in [[1.0, "WeaponPivot"], [-1.0, "OffhandPivot"]]:
		var sx: float = side[0]
		var arm := Node3D.new()
		arm.name = side[1]
		arm.position = Vector3(0.48 * sx, 1.32, 0.0)
		body.add_child(arm)
		_add_box(arm, Vector3(0.16, 0.48, 0.16), Vector3(0.0, -0.18, -0.14), robe, Vector3(45, 0, 0))
		_add_box(arm, Vector3(0.06, 0.14, 1.18), Vector3(0.0, -0.22, -0.80), steel)
		_add_box(arm, Vector3(0.03, 0.06, 1.05), Vector3(0.0, -0.22, -0.80), sword_glow)
		_add_box(arm, Vector3(0.28, 0.09, 0.12), Vector3(0.0, -0.22, -0.24), gold)


static func _build_guanyu(body: Node3D, hair: Material, gold: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var green_robe := ArtMaterials.get_armor_scale_mat(Color(0.54, 0.16, 0.16) if is_red else Color(0.12, 0.58, 0.30), 0.30, 0.45)
	var horse_mat := make_mat(Color(0.18, 0.16, 0.20) if is_red else Color(0.74, 0.14, 0.11), 0.42, 0.20)
	var mane_mat := make_mat(Color(0.95, 0.24, 0.22) if is_red else Color(1.0, 0.45, 0.14), 0.30, 0.2, 0.65)
	var jade_blade := make_mat(Color(1.0, 0.32, 0.28) if is_red else Color(0.28, 0.96, 0.62), 0.18, 0.72, 0.85)
	var red_face := make_mat(Color(0.86, 0.40, 0.32), 0.58, 0.0)
	var tassel_mat := make_mat(Color(0.92, 0.16, 0.16), 0.6, 0.0)

	# 赤兔神驹（含战马胸甲、鞍褥、马头耳鼻、关节蹄部与烈焰尾鬃）
	var horse := Node3D.new()
	horse.name = "Mount"
	body.add_child(horse)
	_add_box(horse, Vector3(0.68, 0.56, 1.56), Vector3(0.0, 0.84, 0.0), horse_mat)
	_add_box(horse, Vector3(0.76, 0.22, 0.76), Vector3(0.0, 1.12, 0.06), gold) # 金鞍
	_add_box(horse, Vector3(0.72, 0.36, 0.30), Vector3(0.0, 0.92, -0.72), gold, Vector3(16, 0, 0)) # 马胸甲
	var leg_idx := 0
	for lx in [-0.25, 0.25]:
		for lz in [-0.52, 0.52]:
			var hleg := Node3D.new()
			hleg.name = "HorseLeg%d" % leg_idx
			hleg.position = Vector3(lx, 0.72, lz)
			horse.add_child(hleg)
			_add_cyl(hleg, 0.09, 0.075, 0.68, Vector3(0.0, -0.34, 0.0), horse_mat)
			_add_cyl(hleg, 0.08, 0.10, 0.12, Vector3(0.0, -0.66, 0.0), dark)
			leg_idx += 1
	# 昂扬马首
	_add_box(horse, Vector3(0.28, 0.58, 0.34), Vector3(0.0, 1.28, -0.74), horse_mat, Vector3(28, 0, 0))
	_add_box(horse, Vector3(0.22, 0.24, 0.50), Vector3(0.0, 1.48, -0.98), horse_mat, Vector3(-16, 0, 0))
	_add_box(horse, Vector3(0.06, 0.14, 0.08), Vector3(-0.08, 1.66, -0.80), horse_mat, Vector3(15, 0, 10))
	_add_box(horse, Vector3(0.06, 0.14, 0.08), Vector3(0.08, 1.66, -0.80), horse_mat, Vector3(15, 0, -10))
	_add_box(horse, Vector3(0.10, 0.44, 0.22), Vector3(0.0, 1.44, -0.60), mane_mat, Vector3(22, 0, 0))
	_add_box(horse, Vector3(0.16, 0.46, 0.64), Vector3(0.0, 1.20, 0.94), mane_mat, Vector3(-34, 0, 0), "TailFlame")

	# 关羽身躯与重甲肩护
	_add_cyl(body, 0.32, 0.42, 0.88, Vector3(0.0, 1.52, 0.05), green_robe)
	_add_box(body, Vector3(0.60, 0.38, 0.46), Vector3(0.0, 1.68, 0.05), gold)
	_add_box(body, Vector3(0.26, 0.20, 0.40), Vector3(-0.42, 1.82, 0.05), gold, Vector3(0, 0, 16))
	_add_box(body, Vector3(0.26, 0.20, 0.40), Vector3(0.42, 1.82, 0.05), gold, Vector3(0, 0, -16))
	_add_box(body, Vector3(0.56, 0.16, 0.44), Vector3(0.0, 1.34, 0.05), trim)
	# 红面长须绿巾
	_add_sphere(body, 0.23, Vector3(0.0, 2.12, 0.04), red_face)
	_add_face_eyes(body, Vector3(0.0, 2.12, 0.04), Color(1.0, 0.88, 0.38), hair, 0.48)
	_add_cyl(body, 0.24, 0.25, 0.22, Vector3(0.0, 2.28, 0.04), green_robe)
	_add_box(body, Vector3(0.12, 0.14, 0.06), Vector3(0.0, 2.30, -0.22), gold)

	# 青龙偃月刀（BladeMount 统一对齐长杆、龙头吞口金箍与弧月青龙刃）
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.52, 1.76, 0.0)
	weapon.rotation_degrees = Vector3(0, -10, -14)
	body.add_child(weapon)
	var blade_mount := Node3D.new()
	blade_mount.position = Vector3(0.0, 0.25, -0.35)
	blade_mount.rotation_degrees = Vector3(45, 0, 0)
	weapon.add_child(blade_mount)
	_add_cyl(blade_mount, 0.05, 0.05, 2.35, Vector3(0.0, 0.0, 0.0), dark)
	_add_box(blade_mount, Vector3(0.18, 0.18, 0.20), Vector3(0.0, 1.14, 0.0), gold)
	_add_box(blade_mount, Vector3(0.08, 0.88, 0.34), Vector3(0.0, 1.60, -0.06), jade_blade)
	_add_box(blade_mount, Vector3(0.06, 0.30, 0.22), Vector3(0.0, 2.02, -0.14), jade_blade, Vector3(-25, 0, 0))
	_add_cyl(blade_mount, 0.04, 0.10, 0.32, Vector3(0.0, 0.96, 0.10), tassel_mat, Vector3(15, 0, 0))


static func _build_machao(body: Node3D, skin: Material, hair: Material, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var silver_armor := ArtMaterials.get_armor_scale_mat(Color(0.36, 0.24, 0.28) if is_red else Color(0.86, 0.91, 0.98), 0.85, 0.24)
	var cape_mat := make_mat(Color(0.78, 0.16, 0.22) if is_red else Color(0.22, 0.58, 0.96), 0.48, 0.15, 0.22)
	var spear_glow := make_mat(Color(1.0, 0.38, 0.32) if is_red else Color(0.42, 0.95, 1.0), 0.12, 0.55, 1.45)

	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.17, 0.74, 0.0)
	body.add_child(l_leg)
	_add_cyl(l_leg, 0.12, 0.15, 0.74, Vector3(0.0, -0.37, 0.0), dark)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.17, 0.74, 0.0)
	body.add_child(r_leg)
	_add_cyl(r_leg, 0.12, 0.15, 0.74, Vector3(0.0, -0.37, 0.0), dark)

	_add_cyl(body, 0.30, 0.38, 0.94, Vector3(0.0, 1.08, 0.0), silver_armor)
	_add_box(body, Vector3(0.76, 0.26, 0.46), Vector3(0.0, 1.40, 0.0), silver_armor)
	_add_box(body, Vector3(0.52, 0.15, 0.44), Vector3(0.0, 0.90, 0.0), trim)
	_add_box(body, Vector3(0.26, 0.20, 0.38), Vector3(-0.42, 1.44, 0.0), spear_glow, Vector3(0, 0, 22))
	_add_box(body, Vector3(0.26, 0.20, 0.38), Vector3(0.42, 1.44, 0.0), spear_glow, Vector3(0, 0, -22))
	# 双翼风行蓝披风
	var cape_p := Node3D.new()
	cape_p.name = "CapePivot"
	cape_p.position = Vector3(0.0, 1.44, 0.20)
	body.add_child(cape_p)
	_add_box(cape_p, Vector3(0.30, 1.12, 0.06), Vector3(-0.18, -0.50, 0.12), cape_mat, Vector3(14, 0, 8))
	_add_box(cape_p, Vector3(0.30, 1.12, 0.06), Vector3(0.18, -0.50, 0.12), cape_mat, Vector3(14, 0, -8))
	# 狮盔白羽与刚毅面容
	_add_sphere(body, 0.22, Vector3(0.0, 1.74, 0.0), skin)
	_add_face_eyes(body, Vector3(0.0, 1.74, 0.0), Color(0.42, 0.92, 1.0), hair, 0.0)
	_add_cyl(body, 0.22, 0.24, 0.24, Vector3(0.0, 1.92, 0.0), silver_armor)
	_add_box(body, Vector3(0.16, 0.14, 0.14), Vector3(0.0, 1.94, -0.22), gold)
	_add_box(body, Vector3(0.07, 0.72, 0.07), Vector3(-0.18, 2.28, 0.16), spear_glow, Vector3(-28, 0, 22))
	_add_box(body, Vector3(0.07, 0.72, 0.07), Vector3(0.18, 2.28, 0.16), spear_glow, Vector3(-28, 0, -22))

	# 冷晖银枪
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.44, 1.32, 0.0)
	body.add_child(weapon)
	var sp_mount := Node3D.new()
	sp_mount.rotation_degrees = Vector3(88, 0, 0)
	weapon.add_child(sp_mount)
	_add_cyl(sp_mount, 0.04, 0.04, 2.30, Vector3(0.0, 0.55, 0.0), silver_armor)
	_add_box(sp_mount, Vector3(0.24, 0.08, 0.12), Vector3(0.0, 1.66, 0.0), gold)
	_add_cyl(sp_mount, 0.01, 0.11, 0.56, Vector3(0.0, 1.96, 0.0), spear_glow)
	# 背负备枪
	_add_cyl(body, 0.035, 0.035, 1.7, Vector3(-0.22, 1.40, 0.26), steel, Vector3(0, 0, 26))
	_add_cyl(body, 0.035, 0.035, 1.7, Vector3(0.22, 1.40, 0.26), steel, Vector3(0, 0, -26))


static func _build_zhangfei(body: Node3D, hair: Material, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var bronze := ArtMaterials.get_armor_scale_mat(Color(0.42, 0.14, 0.14) if is_red else Color(0.32, 0.22, 0.16), 0.75, 0.38)
	var tiger_fur := make_mat(Color(0.72, 0.18, 0.16) if is_red else Color(0.90, 0.45, 0.16), 0.72, 0.1)
	var dark_skin := make_mat(Color(0.56, 0.36, 0.28), 0.62, 0.0)
	var tassel_mat := make_mat(Color(0.95, 0.24, 0.14), 0.5, 0.1, 0.3)

	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.24, 0.74, 0.0)
	body.add_child(l_leg)
	_add_cyl(l_leg, 0.18, 0.21, 0.74, Vector3(0.0, -0.37, 0.0), dark)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.24, 0.74, 0.0)
	body.add_child(r_leg)
	_add_cyl(r_leg, 0.18, 0.21, 0.74, Vector3(0.0, -0.37, 0.0), dark)
	_add_cyl(body, 0.46, 0.54, 1.06, Vector3(0.0, 1.12, 0.0), bronze)
	_add_box(body, Vector3(1.12, 0.38, 0.62), Vector3(0.0, 1.50, 0.0), tiger_fur)
	_add_box(body, Vector3(0.72, 0.22, 0.56), Vector3(0.0, 0.92, 0.0), trim)
	_add_sphere(body, 0.24, Vector3(-0.56, 1.58, 0.0), gold)
	_add_sphere(body, 0.24, Vector3(0.56, 1.58, 0.0), gold)
	# 豹头环眼燕颔虎须
	_add_sphere(body, 0.29, Vector3(0.0, 1.88, 0.0), dark_skin)
	_add_face_eyes(body, Vector3(0.0, 1.88, 0.0), Color(1.0, 0.65, 0.15), hair, 0.34)
	_add_box(body, Vector3(0.48, 0.36, 0.38), Vector3(0.0, 2.02, 0.12), hair)

	# 狂兽变身角与烈焰护肩（平时隐藏）
	var beast_horns := Node3D.new()
	beast_horns.name = "BeastHorns"
	beast_horns.visible = false
	body.add_child(beast_horns)
	var horn_mat := make_mat(Color(1.0, 0.28, 0.12), 0.2, 0.3, 1.7)
	_add_cyl(beast_horns, 0.02, 0.13, 0.78, Vector3(-0.30, 2.30, -0.06), horn_mat, Vector3(20, 0, 28))
	_add_cyl(beast_horns, 0.02, 0.13, 0.78, Vector3(0.30, 2.30, -0.06), horn_mat, Vector3(20, 0, -28))
	_add_sphere(beast_horns, 0.35, Vector3(-0.60, 1.62, 0.0), horn_mat)
	_add_sphere(beast_horns, 0.35, Vector3(0.60, 1.62, 0.0), horn_mat)
	_add_torus(beast_horns, 1.05, 1.18, Vector3(0.0, 0.18, 0.0), horn_mat)

	# 丈八蛇矛（蜿蜒蛇刃）
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.60, 1.38, 0.0)
	body.add_child(weapon)
	var spear := Node3D.new()
	spear.rotation_degrees = Vector3(86, 0, 0)
	weapon.add_child(spear)
	_add_cyl(spear, 0.06, 0.06, 2.55, Vector3(0.0, 0.55, 0.0), bronze)
	_add_cyl(spear, 0.10, 0.14, 0.22, Vector3(0.0, 1.76, 0.0), tassel_mat)
	_add_box(spear, Vector3(0.09, 0.32, 0.16), Vector3(0.05, 1.98, 0.0), steel, Vector3(0, 0, -18))
	_add_box(spear, Vector3(0.09, 0.32, 0.16), Vector3(-0.05, 2.22, 0.0), steel, Vector3(0, 0, 18))
	_add_cyl(spear, 0.01, 0.08, 0.28, Vector3(0.0, 2.46, 0.0), gold)


static func _build_zhugeliang(body: Node3D, skin: Material, hair: Material, gold: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var cyan_robe := ArtMaterials.get_armor_scale_mat(Color(0.56, 0.18, 0.38) if is_red else Color(0.18, 0.44, 0.86), 0.25, 0.45)
	var white_trim := make_mat(Color(0.94, 0.86, 0.88) if is_red else Color(0.94, 0.97, 1.0), 0.35, 0.1, 0.28)
	var bagua_mat := make_mat(Color(1.0, 0.38, 0.42, 0.88) if is_red else Color(0.38, 0.86, 1.0, 0.88), 0.18, 0.35, 1.5, 0.88)

	_add_cyl(body, 0.24, 0.50, 1.34, Vector3(0.0, 0.84, 0.0), cyan_robe)
	_add_box(body, Vector3(0.66, 0.22, 0.42), Vector3(0.0, 1.40, 0.0), white_trim)
	_add_box(body, Vector3(0.48, 0.14, 0.40), Vector3(0.0, 0.95, 0.0), trim)
	# 宽袍大袖
	_add_box(body, Vector3(0.24, 0.56, 0.28), Vector3(-0.36, 1.18, -0.04), cyan_robe, Vector3(20, 0, 14))
	# 纶巾道冠与清雅面容
	_add_sphere(body, 0.22, Vector3(0.0, 1.72, 0.0), skin)
	_add_face_eyes(body, Vector3(0.0, 1.72, 0.0), Color(0.45, 0.88, 1.0), hair, 0.14)
	_add_cyl(body, 0.18, 0.22, 0.26, Vector3(0.0, 1.94, 0.0), dark)
	_add_box(body, Vector3(0.28, 0.04, 0.06), Vector3(0.0, 2.02, 0.0), gold)
	# 双重八卦阵盘
	var bagua := Node3D.new()
	bagua.name = "BaguaRing"
	body.add_child(bagua)
	_add_torus(bagua, 0.62, 0.72, Vector3(0.0, 0.14, 0.0), bagua_mat)
	_add_torus(bagua, 0.38, 0.44, Vector3(0.0, 0.18, 0.0), gold)

	# 扇形多片白羽扇
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.44, 1.32, -0.10)
	body.add_child(weapon)
	_add_box(weapon, Vector3(0.05, 0.08, 0.40), Vector3(0.0, 0.0, -0.20), gold)
	for ang in [-24.0, -12.0, 0.0, 12.0, 24.0]:
		_add_box(weapon, Vector3(0.14, 0.04, 0.52), Vector3(0.0, 0.04, -0.58), white_trim, Vector3(0, ang, 8))


static func build_minion_visual(team: int, kind: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	var col := Color(0.24, 0.60, 0.96) if team == GameState.TEAM_BLUE else Color(0.92, 0.28, 0.24)
	var armor_mat := ArtMaterials.get_armor_scale_mat(col, 0.45, 0.40)
	var dark_mat := make_mat(Color(0.20, 0.20, 0.24), 0.7, 0.1)
	var gold_mat := make_mat(Color(0.94, 0.76, 0.24), 0.3, 0.8)

	match kind:
		"siege":
			_add_box(body, Vector3(1.00, 0.54, 1.32), Vector3(0.0, 0.50, 0.0), armor_mat)
			_add_cyl(body, 0.28, 0.28, 1.22, Vector3(0.0, 0.28, -0.44), dark_mat, Vector3(0, 0, 90))
			_add_cyl(body, 0.28, 0.28, 1.22, Vector3(0.0, 0.28, 0.44), dark_mat, Vector3(0, 0, 90))
			_add_cyl(body, 0.14, 0.18, 1.05, Vector3(0.0, 0.86, -0.48), gold_mat, Vector3(70, 0, 0))
			_add_box(body, Vector3(0.88, 0.08, 0.16), Vector3(0.0, 0.84, -0.52), gold_mat)
		"super":
			_add_cyl(body, 0.36, 0.46, 1.18, Vector3(0.0, 0.74, 0.0), armor_mat)
			_add_box(body, Vector3(0.96, 0.34, 0.58), Vector3(0.0, 1.20, 0.0), gold_mat)
			_add_sphere(body, 0.25, Vector3(0.0, 1.50, 0.0), gold_mat)
			_add_box(body, Vector3(0.14, 0.56, 0.84), Vector3(0.50, 0.96, -0.36), gold_mat)
			_add_box(body, Vector3(0.46, 0.62, 0.14), Vector3(-0.48, 0.96, -0.22), gold_mat)
		"ranged":
			_add_cyl(body, 0.22, 0.29, 0.80, Vector3(0.0, 0.46, 0.0), armor_mat)
			_add_sphere(body, 0.19, Vector3(0.0, 0.98, 0.0), dark_mat)
			_add_box(body, Vector3(0.62, 0.08, 0.20), Vector3(0.0, 0.72, -0.40), gold_mat)
		_:
			_add_cyl(body, 0.24, 0.31, 0.84, Vector3(0.0, 0.48, 0.0), armor_mat)
			_add_sphere(body, 0.20, Vector3(0.0, 1.02, 0.0), dark_mat)
			_add_cyl(body, 0.26, 0.26, 0.08, Vector3(-0.34, 0.66, -0.15), gold_mat, Vector3(0, 0, 90))
			_add_box(body, Vector3(0.08, 0.12, 0.72), Vector3(0.32, 0.66, -0.38), gold_mat)

	return root


static func build_jungle_visual(kind: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	match kind:
		"blue_buff":
			var stone := ArtMaterials.get_armor_scale_mat(Color(0.24, 0.52, 0.86), 0.25, 0.55, 0.25)
			var core := make_mat(Color(0.35, 0.90, 1.0), 0.15, 0.4, 1.8)
			_add_box(body, Vector3(1.20, 1.48, 0.88), Vector3(0.0, 1.06, 0.0), stone)
			_add_box(body, Vector3(0.48, 0.94, 0.48), Vector3(-0.88, 0.96, 0.0), stone)
			_add_box(body, Vector3(0.48, 0.94, 0.48), Vector3(0.88, 0.96, 0.0), stone)
			_add_sphere(body, 0.38, Vector3(0.0, 1.22, -0.34), core)
			_add_sphere(body, 0.30, Vector3(0.0, 1.98, 0.0), stone)
			_add_torus(body, 0.95, 1.05, Vector3(0.0, 0.12, 0.0), core)
		"red_buff":
			var bark := ArtMaterials.get_armor_scale_mat(Color(0.68, 0.20, 0.16), 0.20, 0.60, 0.25)
			var ember := make_mat(Color(1.0, 0.45, 0.15), 0.15, 0.3, 1.8)
			_add_box(body, Vector3(1.22, 1.50, 0.90), Vector3(0.0, 1.06, 0.0), bark)
			_add_box(body, Vector3(0.50, 0.96, 0.50), Vector3(-0.90, 0.96, 0.0), bark)
			_add_box(body, Vector3(0.50, 0.96, 0.50), Vector3(0.90, 0.96, 0.0), bark)
			_add_sphere(body, 0.38, Vector3(0.0, 1.22, -0.34), ember)
			_add_sphere(body, 0.32, Vector3(0.0, 2.00, 0.0), bark)
			_add_torus(body, 0.95, 1.05, Vector3(0.0, 0.12, 0.0), ember)
		"boss_overlord":
			var purple := ArtMaterials.get_armor_scale_mat(Color(0.44, 0.22, 0.74), 0.45, 0.38, 0.35)
			var crystal := make_mat(Color(0.84, 0.45, 1.0), 0.15, 0.3, 1.9)
			_add_cyl(body, 0.96, 1.28, 1.95, Vector3(0.0, 1.12, 0.0), purple)
			_add_box(body, Vector3(3.1, 0.24, 0.95), Vector3(0.0, 1.72, 0.38), purple, Vector3(14, 0, 0))
			_add_sphere(body, 0.58, Vector3(0.0, 2.40, -0.42), crystal)
			_add_cyl(body, 0.04, 0.24, 1.2, Vector3(-0.58, 2.86, -0.32), crystal, Vector3(20, 0, 25))
			_add_cyl(body, 0.04, 0.24, 1.2, Vector3(0.58, 2.86, -0.32), crystal, Vector3(20, 0, -25))
		"boss_tyrant":
			var gold := ArtMaterials.get_armor_scale_mat(Color(0.88, 0.54, 0.14), 0.55, 0.32, 0.35)
			var flame := make_mat(Color(1.0, 0.80, 0.24), 0.15, 0.3, 1.9)
			_add_cyl(body, 0.92, 1.22, 1.90, Vector3(0.0, 1.08, 0.0), gold)
			_add_box(body, Vector3(2.9, 0.24, 0.90), Vector3(0.0, 1.66, 0.34), gold, Vector3(14, 0, 0))
			_add_sphere(body, 0.56, Vector3(0.0, 2.34, -0.40), flame)
			_add_cyl(body, 0.04, 0.22, 1.1, Vector3(-0.52, 2.80, -0.28), flame, Vector3(20, 0, 22))
			_add_cyl(body, 0.04, 0.22, 1.1, Vector3(0.52, 2.80, -0.28), flame, Vector3(20, 0, -22))
		"river_spirit":
			var jade := make_mat(Color(0.28, 0.94, 0.68), 0.2, 0.3, 1.4)
			var gold_s := make_mat(Color(1.0, 0.84, 0.28), 0.2, 0.8, 0.6)
			_add_sphere(body, 0.50, Vector3(0.0, 0.95, 0.0), jade)
			_add_torus(body, 0.62, 0.72, Vector3(0.0, 0.95, 0.0), gold_s, Vector3(25, 0, 0))
			_add_sphere(body, 0.22, Vector3(0.0, 1.55, 0.0), gold_s)
		_:
			var fur := make_mat(Color(0.48, 0.45, 0.42), 0.75, 0.0)
			_add_box(body, Vector3(0.76, 0.65, 1.12), Vector3(0.0, 0.55, 0.0), fur)
			_add_sphere(body, 0.30, Vector3(0.0, 0.78, -0.62), fur)

	return root


static func build_tower_visual(team: int, is_crystal: bool) -> Node3D:
	var root := Node3D.new()
	var col := Color(0.22, 0.70, 1.0) if team == GameState.TEAM_BLUE else Color(1.0, 0.26, 0.24)
	var stone_mat := ArtMaterials.get_road_square_mat()
	var roof_mat := ArtMaterials.get_armor_scale_mat(Color(0.16, 0.36, 0.64) if team == GameState.TEAM_BLUE else Color(0.62, 0.18, 0.18), 0.40, 0.38)
	var gold_mat := make_mat(Color(0.95, 0.78, 0.28), 0.3, 0.85, 0.25)
	var core_mat := make_mat(col, 0.12, 0.3, 2.0)

	if is_crystal:
		_add_cyl(root, 2.7, 3.2, 0.65, Vector3(0.0, 0.32, 0.0), stone_mat, Vector3.ZERO, 8)
		_add_cyl(root, 1.8, 2.3, 0.75, Vector3(0.0, 0.96, 0.0), roof_mat, Vector3.ZERO, 8)
		_add_torus(root, 2.4, 2.58, Vector3(0.0, 0.68, 0.0), gold_mat)
		for i in 4:
			var ang := float(i) * PI * 0.5 + PI * 0.25
			_add_cyl(root, 0.18, 0.24, 2.6, Vector3(cos(ang) * 2.1, 1.6, sin(ang) * 2.1), stone_mat, Vector3.ZERO, 6)
			_add_sphere(root, 0.24, Vector3(cos(ang) * 2.1, 3.0, sin(ang) * 2.1), core_mat)
		_add_box(root, Vector3(1.55, 2.6, 1.55), Vector3(0.0, 2.8, 0.0), core_mat, Vector3(18, 45, 18), "CrystalCore")
		_add_torus(root, 1.95, 2.18, Vector3(0.0, 2.7, 0.0), core_mat, Vector3(22, 0, 15), "CrystalRing")
	else:
		# 汉代飞檐箭楼防御塔
		_add_cyl(root, 1.55, 1.95, 0.60, Vector3(0.0, 0.30, 0.0), stone_mat, Vector3.ZERO, 8)
		_add_cyl(root, 0.95, 1.30, 2.45, Vector3(0.0, 1.80, 0.0), stone_mat, Vector3.ZERO, 8)
		_add_cyl(root, 1.75, 1.85, 0.30, Vector3(0.0, 3.12, 0.0), roof_mat, Vector3.ZERO, 8)
		_add_box(root, Vector3(2.8, 0.14, 0.28), Vector3(0.0, 3.24, 0.0), gold_mat)
		_add_box(root, Vector3(0.28, 0.14, 2.8), Vector3(0.0, 3.24, 0.0), gold_mat)
		# 四角楼柱与上层飞檐亭顶
		for sx in [-0.72, 0.72]:
			for sz in [-0.72, 0.72]:
				_add_cyl(root, 0.10, 0.10, 1.25, Vector3(sx, 3.85, sz), gold_mat, Vector3.ZERO, 6)
		_add_cyl(root, 0.45, 1.45, 0.55, Vector3(0.0, 4.72, 0.0), roof_mat, Vector3.ZERO, 8)
		_add_sphere(root, 0.56, Vector3(0.0, 3.92, 0.0), core_mat, Vector3.ONE, "CrystalCore")

	return root
