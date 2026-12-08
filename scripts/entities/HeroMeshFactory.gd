class_name HeroMeshFactory
extends RefCounted


static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}

const CHEST_PLATE := [
	Vector2(-0.45, -0.22), Vector2(-0.24, -0.40), Vector2(0.24, -0.40),
	Vector2(0.45, -0.22), Vector2(0.51, 0.33), Vector2(0.26, 0.48),
	Vector2(0.0, 0.38), Vector2(-0.26, 0.48), Vector2(-0.51, 0.33),
]
const CLOAK := [
	Vector2(-0.34, 0.0), Vector2(-0.25, -0.46), Vector2(-0.48, -0.94),
	Vector2(-0.14, -0.85), Vector2(0.0, -1.0), Vector2(0.32, -0.92),
	Vector2(0.47, -0.70), Vector2(0.29, -0.35), Vector2(0.34, 0.0),
]
const FEATHER := [
	Vector2(-0.025, 0.0), Vector2(-0.10, 0.32), Vector2(-0.10, 0.54),
	Vector2(-0.05, 0.69), Vector2(0.03, 0.76), Vector2(0.09, 0.62),
	Vector2(0.10, 0.44), Vector2(0.06, 0.20), Vector2(0.023, 0.0),
]
const PAULDRON := [
	Vector2(-0.15, -0.055), Vector2(-0.10, -0.12), Vector2(0.13, -0.07),
	Vector2(0.18, 0.015), Vector2(0.08, 0.13), Vector2(-0.13, 0.10),
]
const CROSSBOW_LIMBS := [
	Vector2(-0.72, 0.19), Vector2(-0.59, -0.02), Vector2(-0.32, -0.22),
	Vector2(0.0, -0.29), Vector2(0.32, -0.22), Vector2(0.59, -0.02), Vector2(0.72, 0.19),
	Vector2(0.55, 0.13), Vector2(0.30, -0.03), Vector2(0.0, -0.10),
	Vector2(-0.30, -0.03), Vector2(-0.55, 0.13),
]
const KITE_SHIELD := [
	Vector2(-0.29, 0.19), Vector2(0.0, 0.34), Vector2(0.29, 0.19),
	Vector2(0.24, -0.16), Vector2(0.0, -0.34), Vector2(-0.24, -0.16),
]
const DRAGON_WING := [
	Vector2(0.0, 0.0), Vector2(0.50, -0.19), Vector2(1.21, -0.12),
	Vector2(2.04, 0.35), Vector2(1.62, 0.46), Vector2(1.35, 0.88),
	Vector2(1.15, 0.59), Vector2(0.73, 1.11), Vector2(0.62, 0.68), Vector2(0.20, 0.56),
]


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


static func _add_profile(parent: Node3D, key: String, points: Array, depth: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh: ArrayMesh = _mesh_cache.get(key)
	if mesh == null:
		var outline := PackedVector2Array(points)
		if Geometry2D.is_polygon_clockwise(outline):
			outline.reverse()
		var indices := Geometry2D.triangulate_polygon(outline)
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		var front := PackedVector3Array()
		var back := PackedVector3Array()
		for point in outline:
			front.append(Vector3(point.x, point.y, depth * 0.5))
			back.append(Vector3(point.x, point.y, -depth * 0.5))
		for i in range(0, indices.size(), 3):
			var a := indices[i]
			var b := indices[i + 1]
			var c := indices[i + 2]
			surface.add_triangle_fan(PackedVector3Array([front[a], front[c], front[b]]),
				PackedVector2Array([outline[a], outline[c], outline[b]]))
			surface.add_triangle_fan(PackedVector3Array([back[a], back[b], back[c]]),
				PackedVector2Array([outline[a], outline[b], outline[c]]))
		for i in outline.size():
			var next := (i + 1) % outline.size()
			surface.add_triangle_fan(PackedVector3Array([front[i], front[next], back[next], back[i]]),
				PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]))
		surface.generate_normals()
		mesh = surface.commit()
		_mesh_cache[key] = mesh
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = pos
	instance.rotation_degrees = rot_deg
	parent.add_child(instance)
	return instance


static func _add_pauldrons(body: Node3D, offset: Vector3, size: float, mat: Material) -> void:
	for side in [-1.0, 1.0]:
		var pos := Vector3(offset.x * side, offset.y, offset.z)
		var plate := _add_profile(body, "pauldron", PAULDRON, 0.30, pos, mat, Vector3(-12, -16 * side, -18 * side))
		plate.scale = Vector3.ONE * size


static func _add_face_eyes(parent: Node3D, head_pos: Vector3, eye_col: Color, hair_mat: Material, beard_len: float = 0.0, face_depth: float = 0.21) -> void:
	var eye_mat := make_mat(eye_col.lerp(Color("211a19"), 0.75), 0.68, 0.0)
	for side in [-1.0, 1.0]:
		_add_box(parent, Vector3(0.06, 0.024, 0.03), head_pos + Vector3(side * 0.08, 0.02, -face_depth), eye_mat)
		_add_box(parent, Vector3(0.09, 0.025, 0.04), head_pos + Vector3(side * 0.09, 0.065, 0.01 - face_depth),
			hair_mat, Vector3(0, 0, 10 * side))
	if beard_len > 0.0:
		_add_profile(parent, "beard", [Vector2(-0.13, 0.0), Vector2(-0.12, -0.47),
			Vector2(-0.06, -0.82), Vector2(0.02, -1.0), Vector2(0.09, -0.79),
			Vector2(0.12, -0.32), Vector2(0.13, 0.0)], 0.07,
			head_pos + Vector3(0.0, -0.10, 0.02 - face_depth), hair_mat).scale.y = beard_len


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
	var fm := _add_profile(root, "facing_mark", [Vector2(-0.10, 0), Vector2(0.0, 0.22), Vector2(0.10, 0)],
		0.028, Vector3(0.0, 0.05, -1.02), arrow_mat, Vector3(-90, 0, 0))
	fm.name = "FacingMark"
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var skin_mat := make_mat(Color(0.95, 0.80, 0.68), 0.62, 0.0)
	var dark_mat := make_mat(Color(0.14, 0.14, 0.18), 0.55, 0.25)
	var hair_mat := make_mat(Color(0.07, 0.07, 0.09), 0.78, 0.0)
	var gold_mat := ArtMaterials.get_armor_scale_mat(Color("caa267"), 0.58, 0.42, 0.09)
	var steel_mat := make_mat(Color("dbe2e1"), 0.38, 0.62, 0.12)
	var faction_trim := make_mat(Color("508fbc") if team == GameState.TEAM_BLUE else Color("c55042"), 0.46, 0.26, 0.23)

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
		"huangzhong":
			_build_huangzhong(body, skin_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)
		"daqiao":
			_build_daqiao(body, skin_mat, hair_mat, gold_mat, dark_mat, faction_trim, is_red)
		_:
			_build_liubei(body, skin_mat, hair_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)

	return root


static func _build_liubei(body: Node3D, skin: Material, hair: Material, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var robe := ArtMaterials.get_armor_scale_mat(Color("652830") if is_red else Color("8f4139"), 0.35, 0.51)
	var cape := make_mat(Color("4d212c") if is_red else Color("692e2b"), 0.77, 0.05)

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
	_add_cyl(body, 0.33, 0.48, 0.98, Vector3(0.0, 1.06, 0.0), robe).scale.z = 0.74
	_add_profile(body, "cuirass", CHEST_PLATE, 0.16, Vector3(0.0, 1.24, -0.24), gold).scale = Vector3(0.57, 0.54, 1.0)
	_add_box(body, Vector3(0.54, 0.16, 0.50), Vector3(0.0, 0.90, 0.0), trim)
	# 双肩龙翼肩甲
	_add_pauldrons(body, Vector3(0.40, 1.44, -0.03), 1.24, gold)
	# 分叉双尾帝王披风（绕肩枢轴飘扬）
	var cape_p := Node3D.new()
	cape_p.name = "CapePivot"
	cape_p.position = Vector3(0.0, 1.44, 0.22)
	body.add_child(cape_p)
	_add_profile(cape_p, "cloak", CLOAK, 0.045, Vector3.ZERO, cape, Vector3(-14, 0, 0))
	# 头部、五官与双缨皇冠
	_add_sphere(body, 0.23, Vector3(0.0, 1.76, 0.0), skin)
	_add_face_eyes(body, Vector3(0.0, 1.76, 0.0), Color(0.25, 0.18, 0.12), hair, 0.16)
	_add_cyl(body, 0.15, 0.23, 0.15, Vector3(0.0, 1.95, 0.02), hair)
	_add_cyl(body, 0.11, 0.13, 0.23, Vector3(0.0, 2.06, 0.03), gold, Vector3(-12, 0, 0), 8)
	_add_box(body, Vector3(0.46, 0.032, 0.045), Vector3(0.0, 2.01, -0.04), gold)

	# 右手与左手：双股剑
	for side in [[1.0, "WeaponPivot"], [-1.0, "OffhandPivot"]]:
		var sx: float = side[0]
		var arm := Node3D.new()
		arm.name = side[1]
		arm.position = Vector3(0.48 * sx, 1.32, 0.0)
		body.add_child(arm)
		_add_box(arm, Vector3(0.16, 0.48, 0.16), Vector3(0.0, -0.18, -0.14), robe, Vector3(45, 0, 0))
		_add_profile(arm, "jian", [Vector2(-0.081, 0), Vector2(-0.075, 0.79), Vector2(-0.045, 1.03),
			Vector2(0, 1.26), Vector2(0.045, 1.03), Vector2(0.075, 0.79), Vector2(0.081, 0)],
			0.045, Vector3(0.0, -0.19, -0.26), steel, Vector3(-90, 0, 3.0 * sx))
		_add_box(arm, Vector3(0.28, 0.09, 0.12), Vector3(0.0, -0.22, -0.24), gold)


static func _build_guanyu(body: Node3D, hair: Material, gold: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var green_robe := ArtMaterials.get_armor_scale_mat(Color(0.54, 0.16, 0.16) if is_red else Color(0.12, 0.58, 0.30), 0.30, 0.45)
	var horse_mat := make_mat(Color("302632") if is_red else Color("813e2e"), 0.67, 0.04)
	var mane_mat := make_mat(Color("803f35") if is_red else Color("9a4b32"), 0.54, 0.07, 0.12)
	var jade_blade := make_mat(Color("eb9579") if is_red else Color("91d0a8"), 0.32, 0.48, 0.36)
	var red_face := make_mat(Color(0.86, 0.40, 0.32), 0.58, 0.0)
	var tassel_mat := make_mat(Color(0.92, 0.16, 0.16), 0.6, 0.0)

	# 赤兔神驹（含战马胸甲、鞍褥、马头耳鼻、关节蹄部与烈焰尾鬃）
	var horse := Node3D.new()
	horse.name = "Mount"
	body.add_child(horse)
	_add_sphere(horse, 0.50, Vector3(0.0, 0.86, 0.0), horse_mat, Vector3(0.73, 0.60, 1.62))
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
	_add_cyl(horse, 0.14, 0.23, 0.68, Vector3(0.0, 1.25, -0.67), horse_mat, Vector3(-28, 0, 0), 8)
	_add_sphere(horse, 0.21, Vector3(0.0, 1.48, -0.96), horse_mat, Vector3(0.74, 0.75, 1.40))
	_add_sphere(horse, 0.13, Vector3(0.0, 1.42, -1.16), dark, Vector3(0.87, 0.69, 1.05))
	for side in [-1.0, 1.0]:
		_add_cyl(horse, 0.012, 0.055, 0.19, Vector3(side * 0.09, 1.66, -0.84), horse_mat, Vector3(16, 0, side * -14), 6)
		_add_sphere(horse, 0.035, Vector3(side * 0.14, 1.53, -0.94), dark)
	_add_profile(horse, "mane", [Vector2(0.0, 0.0), Vector2(-0.18, -0.48), Vector2(-0.33, -0.55),
		Vector2(-0.24, -0.22), Vector2(-0.14, 0.05)], 0.13, Vector3(0.0, 1.64, -0.72), mane_mat, Vector3(0, 90, 0))
	_add_cyl(horse, 0.14, 0.026, 0.68, Vector3(0.0, 0.92, 0.96), mane_mat, Vector3(-55, 0, 0), 8, "TailFlame")

	# 关羽身躯与重甲肩护
	_add_cyl(body, 0.32, 0.42, 0.88, Vector3(0.0, 1.52, 0.05), green_robe)
	_add_profile(body, "cuirass", CHEST_PLATE, 0.16, Vector3(0.0, 1.68, -0.22), gold).scale = Vector3(0.62, 0.52, 1.0)
	_add_pauldrons(body, Vector3(0.39, 1.82, 0.02), 1.2, gold)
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
	_add_profile(blade_mount, "guandao", [Vector2(-0.08, 0), Vector2(0.09, 0.02),
		Vector2(0.29, 0.26), Vector2(0.36, 0.56), Vector2(0.34, 0.82), Vector2(0.20, 1.08),
		Vector2(0.10, 0.86), Vector2(-0.05, 0.75), Vector2(-0.14, 0.48), Vector2(-0.12, 0.21)],
		0.055, Vector3(0.0, 1.16, 0.0), jade_blade, Vector3(0, 90, 0))
	_add_cyl(blade_mount, 0.04, 0.10, 0.32, Vector3(0.0, 0.96, 0.10), tassel_mat, Vector3(15, 0, 0))


static func _build_machao(body: Node3D, skin: Material, hair: Material, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var silver_armor := ArtMaterials.get_armor_scale_mat(Color(0.36, 0.24, 0.28) if is_red else Color(0.86, 0.91, 0.98), 0.85, 0.24)
	var cape_mat := make_mat(Color(0.78, 0.16, 0.22) if is_red else Color(0.22, 0.58, 0.96), 0.48, 0.15, 0.22)
	var spear_glow := make_mat(Color("dd957c") if is_red else Color("a9d8de"), 0.31, 0.53, 0.35)
	var white_plume := make_mat(Color("dfd8c5"), 0.71, 0.06)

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
	_add_profile(body, "cuirass", CHEST_PLATE, 0.16, Vector3(0.0, 1.30, -0.23), silver_armor).scale = Vector3(0.68, 0.53, 1.0)
	_add_box(body, Vector3(0.52, 0.15, 0.44), Vector3(0.0, 0.90, 0.0), trim)
	_add_pauldrons(body, Vector3(0.40, 1.44, 0.0), 1.12, spear_glow)
	# 双翼风行蓝披风
	var cape_p := Node3D.new()
	cape_p.name = "CapePivot"
	cape_p.position = Vector3(0.0, 1.44, 0.20)
	body.add_child(cape_p)
	_add_profile(cape_p, "cloak", CLOAK, 0.045, Vector3.ZERO, cape_mat, Vector3(-19, 0, 0)).scale.y = 1.12
	# 狮盔白羽与刚毅面容
	_add_sphere(body, 0.22, Vector3(0.0, 1.74, 0.0), skin)
	_add_face_eyes(body, Vector3(0.0, 1.74, 0.0), Color(0.42, 0.92, 1.0), hair, 0.0)
	_add_cyl(body, 0.22, 0.24, 0.24, Vector3(0.0, 1.92, 0.0), silver_armor)
	_add_box(body, Vector3(0.16, 0.14, 0.14), Vector3(0.0, 1.94, -0.22), gold)
	_add_profile(body, "feather", FEATHER, 0.035, Vector3(0.0, 2.02, 0.02), white_plume, Vector3(36, 0, -14)).scale = Vector3(1.2, 0.82, 1.0)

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
	_add_profile(sp_mount, "spearhead", [Vector2(-0.051, 0), Vector2(-0.13, 0.17),
		Vector2(-0.08, 0.33), Vector2(0, 0.66), Vector2(0.08, 0.33), Vector2(0.13, 0.17), Vector2(0.051, 0)],
		0.06, Vector3(0.0, 1.69, 0.0), spear_glow)
	_add_cyl(sp_mount, 0.046, 0.108, 0.26, Vector3(0.0, 1.50, 0.0), white_plume, Vector3(12, 0, 0), 8)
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
	_add_profile(body, "cuirass", CHEST_PLATE, 0.16, Vector3(0.0, 1.38, -0.44), tiger_fur).scale = Vector3(0.94, 0.66, 1.0)
	_add_box(body, Vector3(0.72, 0.22, 0.56), Vector3(0.0, 0.92, 0.0), trim)
	_add_pauldrons(body, Vector3(0.54, 1.53, -0.03), 1.60, gold)
	_add_cyl(body, 0.18, 0.14, 0.40, Vector3(-0.57, 1.25, -0.03), dark_skin, Vector3(12, 0, 11), 8)
	# 豹头环眼燕颔虎须
	_add_sphere(body, 0.29, Vector3(0.0, 1.88, 0.0), dark_skin)
	_add_face_eyes(body, Vector3(0.0, 1.88, 0.0), Color(1.0, 0.65, 0.15), hair, 0.34, 0.28)
	_add_sphere(body, 0.23, Vector3(0.0, 2.04, 0.062), hair, Vector3(1.16, 0.88, 0.98))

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
	_add_cyl(weapon, 0.15, 0.13, 0.38, Vector3(0.0, -0.13, -0.09), dark_skin, Vector3(41, 0, -5), 8)
	var spear := Node3D.new()
	spear.rotation_degrees = Vector3(86, 0, 0)
	weapon.add_child(spear)
	_add_cyl(spear, 0.06, 0.06, 2.55, Vector3(0.0, 0.55, 0.0), bronze)
	_add_cyl(spear, 0.10, 0.14, 0.22, Vector3(0.0, 1.76, 0.0), tassel_mat)
	_add_profile(spear, "serpent_blade", [Vector2(-0.05, 0), Vector2(-0.10, 0.15),
		Vector2(-0.11, 0.29), Vector2(0.01, 0.48), Vector2(0.04, 0.63), Vector2(-0.03, 0.80),
		Vector2(0.13, 0.67), Vector2(0.15, 0.52), Vector2(0.02, 0.32), Vector2(0.04, 0.20), Vector2(0.06, 0)],
		0.064, Vector3(0.0, 1.82, 0.0), steel)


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
	_add_cyl(weapon, 0.045, 0.045, 0.38, Vector3(0.0, 0.0, -0.18), gold, Vector3(-90, 0, 0), 8)
	var fan := Node3D.new()
	fan.position.z = -0.32
	fan.rotation_degrees.x = -70.0
	weapon.add_child(fan)
	for angle in [-42.0, -28.0, -14.0, 0.0, 14.0, 28.0, 42.0]:
		var feather := _add_profile(fan, "feather", FEATHER, 0.035, Vector3(0.0, 0.0, -absf(angle) * 0.001), white_trim, Vector3(0, 0, angle))
		feather.scale.y = 1.1 - absf(angle) * 0.007


static func _build_huangzhong(body: Node3D, skin: Material, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var armor_c := ArtMaterials.get_armor_scale_mat(Color(0.46, 0.14, 0.14) if is_red else Color(0.76, 0.38, 0.12), 0.38, 0.55)
	var cape_m := make_mat(Color(0.28, 0.08, 0.10) if is_red else Color(0.68, 0.16, 0.14), 0.65, 0.05)
	var white_hair := make_mat(Color(0.88, 0.90, 0.94), 0.72, 0.0)
	var cannon_glow := make_mat(Color(1.0, 0.36, 0.24) if is_red else Color(1.0, 0.68, 0.22), 0.20, 0.4, 1.5, 0.85)

	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.20, 0.72, 0.0)
	body.add_child(l_leg)
	_add_cyl(l_leg, 0.14, 0.17, 0.72, Vector3(0.0, -0.36, 0.0), dark)
	_add_box(l_leg, Vector3(0.20, 0.24, 0.24), Vector3(0.0, -0.30, -0.02), gold)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.20, 0.72, 0.0)
	body.add_child(r_leg)
	_add_cyl(r_leg, 0.14, 0.17, 0.72, Vector3(0.0, -0.36, 0.0), dark)
	_add_box(r_leg, Vector3(0.20, 0.24, 0.24), Vector3(0.0, -0.30, -0.02), gold)

	# 老将重铠与虎纹肩甲
	_add_cyl(body, 0.36, 0.48, 0.98, Vector3(0.0, 1.06, 0.0), armor_c)
	_add_profile(body, "cuirass", CHEST_PLATE, 0.16, Vector3(0.0, 1.24, -0.28), gold).scale = Vector3(0.68, 0.61, 1.0)
	_add_box(body, Vector3(0.56, 0.16, 0.52), Vector3(0.0, 0.90, 0.0), trim)
	_add_pauldrons(body, Vector3(0.43, 1.44, -0.03), 1.35, gold)

	var cape_p := Node3D.new()
	cape_p.name = "CapePivot"
	cape_p.position = Vector3(0.0, 1.44, 0.24)
	body.add_child(cape_p)
	_add_profile(cape_p, "cloak", CLOAK, 0.045, Vector3.ZERO, cape_m, Vector3(-14, 0, 0)).scale.x = 0.81

	# 头部、白髯虎眉与金翎盔
	_add_sphere(body, 0.23, Vector3(0.0, 1.76, 0.0), skin)
	_add_face_eyes(body, Vector3(0.0, 1.76, 0.0), Color(1.0, 0.75, 0.28), white_hair, 0.34)
	_add_cyl(body, 0.24, 0.28, 0.22, Vector3(0.0, 1.94, 0.0), gold)
	_add_box(body, Vector3(0.08, 0.28, 0.24), Vector3(0.0, 2.12, 0.04), trim, Vector3(-18, 0, 0))

	# 重炮底座环（大招架炮时显示）
	var cannon_ring := Node3D.new()
	cannon_ring.name = "CannonRing"
	cannon_ring.visible = false
	body.add_child(cannon_ring)
	_add_torus(cannon_ring, 0.86, 1.02, Vector3(0.0, 0.14, 0.0), cannon_glow)
	_add_torus(cannon_ring, 0.56, 0.64, Vector3(0.0, 0.18, 0.0), gold)

	# 右手重型机械神臂炮弩
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.48, 1.24, -0.14)
	body.add_child(weapon)
	_add_box(weapon, Vector3(0.22, 0.22, 1.12), Vector3(0.0, 0.0, -0.44), dark)
	_add_profile(weapon, "crossbow", CROSSBOW_LIMBS, 0.095, Vector3(0.0, 0.065, -0.87), gold, Vector3(-90, 0, 0))
	_add_box(weapon, Vector3(1.31, 0.025, 0.023), Vector3(0.0, 0.077, -1.02), steel)
	_add_cyl(weapon, 0.10, 0.14, 0.36, Vector3(0.0, 0.02, -0.96), cannon_glow, Vector3(90, 0, 0))
	_add_box(weapon, Vector3(0.14, 0.42, 0.38), Vector3(-0.92, 0.0, -0.10), steel)


static func _build_daqiao(body: Node3D, skin: Material, hair: Material, gold: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var silk := ArtMaterials.get_armor_scale_mat(Color(0.72, 0.22, 0.36) if is_red else Color(0.20, 0.72, 0.78), 0.28, 0.35)
	var ribbon := make_mat(Color(0.95, 0.48, 0.52) if is_red else Color(0.42, 0.94, 0.92), 0.35, 0.15, 0.45)
	var lantern_glow := make_mat(Color("f3b08d") if is_red else Color("8bdad0"), 0.31, 0.1, 0.95)

	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.15, 0.68, 0.0)
	body.add_child(l_leg)
	_add_cyl(l_leg, 0.10, 0.13, 0.66, Vector3(0.0, -0.33, 0.0), dark)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.15, 0.68, 0.0)
	body.add_child(r_leg)
	_add_cyl(r_leg, 0.10, 0.13, 0.66, Vector3(0.0, -0.33, 0.0), dark)

	# 仙袂长裙与莲纹肩披
	_add_cyl(body, 0.20, 0.48, 1.32, Vector3(0.0, 0.82, 0.0), silk)
	_add_box(body, Vector3(0.56, 0.22, 0.38), Vector3(0.0, 1.36, 0.0), gold)
	_add_box(body, Vector3(0.46, 0.12, 0.40), Vector3(0.0, 0.94, 0.0), trim)

	# 沧海飘带水袖
	var cape_p := Node3D.new()
	cape_p.name = "CapePivot"
	cape_p.position = Vector3(0.0, 1.40, 0.18)
	body.add_child(cape_p)
	for side in [-1.0, 1.0]:
		var streamer := _add_profile(cape_p, "ribbon", [Vector2(-0.06, 0), Vector2(-0.12, -0.34),
			Vector2(-0.04, -0.66), Vector2(-0.15, -1.12), Vector2(0.05, -0.92), Vector2(0.10, -0.68),
			Vector2(0.02, -0.32), Vector2(0.08, 0)], 0.036, Vector3(side * 0.25, 0, 0),
			ribbon, Vector3(-23, 0, side * 16))
		streamer.scale.y = 1.0 if side > 0.0 else 0.86

	# 头部、清丽面容与步摇金簪
	_add_sphere(body, 0.21, Vector3(0.0, 1.72, 0.0), skin)
	_add_face_eyes(body, Vector3(0.0, 1.72, 0.0), Color(0.28, 0.90, 0.92), hair, 0.0)
	_add_sphere(body, 0.23, Vector3(0.0, 1.76, 0.06), hair, Vector3(1.0, 1.05, 1.0))
	_add_box(body, Vector3(0.34, 0.06, 0.06), Vector3(0.0, 1.98, 0.02), gold)
	_add_sphere(body, 0.07, Vector3(-0.20, 1.94, 0.0), lantern_glow)
	_add_sphere(body, 0.07, Vector3(0.20, 1.94, 0.0), lantern_glow)

	# 右手宿命青灯法杖
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.46, 1.24, -0.10)
	body.add_child(weapon)
	_add_cyl(weapon, 0.04, 0.04, 2.25, Vector3(0.0, 0.42, -0.18), gold, Vector3(14, 0, 0))
	var lantern_pos := Vector3(0.0, 1.67, -0.52)
	_add_cyl(weapon, 0.20, 0.17, 0.30, lantern_pos, lantern_glow, Vector3.ZERO, 6)
	_add_cyl(weapon, 0.077, 0.25, 0.16, lantern_pos + Vector3.UP * 0.21, gold, Vector3.ZERO, 6)
	_add_cyl(weapon, 0.19, 0.095, 0.10, lantern_pos + Vector3.DOWN * 0.17, gold, Vector3.ZERO, 6)
	for i in 6:
		var angle := TAU * float(i) / 6.0
		_add_cyl(weapon, 0.014, 0.014, 0.30, lantern_pos + Vector3(sin(angle), 0, cos(angle)) * 0.196,
			gold, Vector3(sin(angle), 0, -cos(angle)) * 5.7, 6)


static func build_minion_visual(team: int, kind: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	var key := "minion_%d_%s" % [team, kind]
	var mesh: ArrayMesh = _mesh_cache.get(key)
	if mesh == null:
		_build_minion_parts(body, team, kind)
		mesh = _bake_minion_parts(body)
		_mesh_cache[key] = mesh
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	return root


static func _build_minion_parts(body: Node3D, team: int, kind: String) -> void:
	var col := Color("477e99") if team == GameState.TEAM_BLUE else Color("af544b")
	var armor := ArtMaterials.get_armor_scale_mat(col, 0.28, 0.60)
	var lacquer := make_mat(Color("352f2c"), 0.84, 0.04)
	var bronze := make_mat(Color("c29a5d"), 0.64, 0.38)
	var steel := make_mat(Color("b3c4c0"), 0.49, 0.46)
	if kind == "melee" or kind == "ranged":
		for side in [-1.0, 1.0]:
			_add_cyl(body, 0.096, 0.11, 0.27, Vector3(side * 0.14, 0.138, -0.028), lacquer, Vector3(7, 0, 0), 6)

	match kind:
		"siege":
			_add_box(body, Vector3(0.91, 0.24, 1.45), Vector3(0.0, 0.43, 0.05), lacquer)
			_add_cyl(body, 0.32, 0.64, 0.43, Vector3(0.0, 0.71, 0.10), armor, Vector3(0, 45, 0), 4).scale.z = 1.60
			_add_cyl(body, 0.19, 0.16, 1.10, Vector3(0.0, 0.89, -0.43), bronze, Vector3(-76, 0, 0), 8)
			_add_cyl(body, 0.13, 0.13, 0.025, Vector3(0.0, 1.02, -0.97), lacquer, Vector3(-76, 0, 0), 8)
			for x in [-0.56, 0.56]:
				for z in [-0.47, 0.52]:
					_add_cyl(body, 0.31, 0.31, 0.14, Vector3(x, 0.31, z), lacquer, Vector3(0, 0, 90), 10)
					_add_cyl(body, 0.23, 0.23, 0.15, Vector3(x * 1.07, 0.31, z), bronze, Vector3(0, 0, 90), 10)
					_add_cyl(body, 0.09, 0.09, 0.17, Vector3(x * 1.13, 0.31, z), lacquer, Vector3(0, 0, 90), 6)
		"super":
			for x in [-0.19, 0.19]:
				_add_cyl(body, 0.15, 0.16, 0.54, Vector3(x, 0.27, 0.0), lacquer, Vector3.ZERO, 6)
			_add_cyl(body, 0.39, 0.45, 0.89, Vector3(0.0, 0.92, 0.0), armor, Vector3.ZERO, 8)
			_add_pauldrons(body, Vector3(0.41, 1.29, -0.06), 1.40, bronze)
			_add_cyl(body, 0.13, 0.25, 0.36, Vector3(0.0, 1.53, 0.0), bronze, Vector3(0, 30, 0), 6)
			_add_profile(body, "feather", FEATHER, 0.035, Vector3(0.0, 1.64, 0.0), armor, Vector3(45, 90, 0)).scale = Vector3(1.2, 0.62, 1.0)
			_add_profile(body, "kite_shield", KITE_SHIELD, 0.095, Vector3(-0.33, 0.81, -0.43), steel, Vector3(-22, 13, 0)).scale = Vector3(1.12, 1.38, 1.0)
			_add_cyl(body, 0.05, 0.05, 1.49, Vector3(0.52, 0.72, -0.11), lacquer, Vector3(-44, 0, 0), 6)
			_add_profile(body, "minion_halberd", [Vector2(-0.19, -0.08), Vector2(-0.17, 0.18), Vector2(-0.04, 0.35),
				Vector2(0.03, 0.46), Vector2(0.08, 0.22), Vector2(0.29, 0.12), Vector2(0.19, -0.10), Vector2(0.04, -0.02)],
				0.057, Vector3(0.52, 1.20, -0.59), steel, Vector3(-44, 0, 0))
		"ranged":
			_add_cyl(body, 0.19, 0.24, 0.66, Vector3(0.0, 0.56, 0.0), armor, Vector3.ZERO, 8)
			_add_cyl(body, 0.115, 0.23, 0.34, Vector3(0.0, 1.00, 0.0), armor, Vector3(0, 30, 0), 6)
			_add_sphere(body, 0.14, Vector3(0.0, 0.90, -0.13), lacquer, Vector3(1.0, 0.65, 0.55))
			_add_box(body, Vector3(0.12, 0.12, 0.65), Vector3(0.0, 0.69, -0.27), lacquer)
			_add_profile(body, "crossbow", CROSSBOW_LIMBS, 0.095, Vector3(0.0, 0.73, -0.53), bronze, Vector3(-90, 0, 0)).scale = Vector3(0.64, 0.67, 0.69)
			_add_box(body, Vector3(0.83, 0.023, 0.026), Vector3(0.0, 0.76, -0.62), steel)
		_:
			_add_cyl(body, 0.26, 0.32, 0.69, Vector3(0.0, 0.55, 0.0), armor, Vector3.ZERO, 8)
			_add_cyl(body, 0.12, 0.24, 0.29, Vector3(0.0, 1.03, 0.0), bronze, Vector3(0, 30, 0), 6)
			_add_cyl(body, 0.04, 0.08, 0.18, Vector3(0.0, 1.23, 0.03), armor, Vector3(-12, 0, 0), 6)
			_add_profile(body, "kite_shield", KITE_SHIELD, 0.095, Vector3(-0.29, 0.65, -0.31), bronze, Vector3(-20, 16, 0))
			_add_sphere(body, 0.12, Vector3(-0.29, 0.68, -0.36), armor, Vector3(1.0, 1.0, 0.44))
			_add_cyl(body, 0.05, 0.05, 0.21, Vector3(0.29, 0.64, -0.25), lacquer, Vector3(-70, 0, 0), 6)
			_add_profile(body, "minion_sabre", [Vector2(-0.060, 0), Vector2(-0.064, 0.33),
				Vector2(-0.006, 0.64), Vector2(0.094, 0.55), Vector2(0.065, 0.28), Vector2(0.037, 0)],
				0.037, Vector3(0.29, 0.68, -0.34), steel, Vector3(-71, 0, -15))


static func _bake_minion_parts(body: Node3D) -> ArrayMesh:
	# 同兵种共享网格，按材质合并兵线单位的部件。
	var surfaces: Dictionary = {}
	for part: MeshInstance3D in body.get_children():
		var material := part.material_override
		if not surfaces.has(material):
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			surface.set_material(material)
			surfaces[material] = surface
		var source := part.mesh
		var indices: Variant = source.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		if indices != null and not indices.is_empty():
			var piece := SurfaceTool.new()
			piece.create_from(source, 0)
			piece.deindex()
			source = piece.commit()
		surfaces[material].append_from(source, 0, part.transform)
		part.free()
	var mesh := ArrayMesh.new()
	for surface: SurfaceTool in surfaces.values():
		surface.index()
		surface.commit(mesh)
	return mesh


static func build_jungle_visual(kind: String) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	match kind:
		"blue_buff":
			_build_stone_guardian(body)
		"red_buff":
			_build_thorn_guardian(body)
		"boss_overlord":
			_build_overlord(body)
		"boss_tyrant":
			_build_tyrant(body)
		"river_spirit":
			_build_river_spirit(body)
		_:
			_build_wild_beast(body, kind == "boar")

	return root


static func _add_gem(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material, rotation: Vector3) -> void:
	var gem := Node3D.new()
	gem.position = pos
	gem.rotation_degrees = rotation
	parent.add_child(gem)
	_add_cyl(gem, 0.0, radius, height * 0.63, Vector3.UP * height * 0.315, mat, Vector3.ZERO, 5)
	_add_cyl(gem, radius, 0.025, height * 0.37, Vector3.DOWN * height * 0.185, mat, Vector3.ZERO, 5)


static func _build_stone_guardian(body: Node3D) -> void:
	var slate := make_mat(Color("46616a"), 0.87, 0.08)
	var ridge := make_mat(Color("66878a"), 0.70, 0.15)
	var jade := make_mat(Color("81d5dc"), 0.32, 0.28, 0.71)
	_add_cyl(body, 0.64, 0.47, 1.04, Vector3(0.0, 1.01, 0.01), slate, Vector3(-12, 30, 0), 6)
	_add_cyl(body, 0.29, 0.37, 0.48, Vector3(0.0, 1.66, -0.19), ridge, Vector3(0, 30, 0), 6)
	_add_gem(body, Vector3(0.0, 1.43, -0.45), 0.26, 0.70, jade, Vector3(-35, 0, 0))
	for side in [-1.0, 1.0]:
		_add_cyl(body, 0.23, 0.29, 0.67, Vector3(side * 0.32, 0.33, -0.07), slate, Vector3(8, 0, -side * 11), 5)
		_add_cyl(body, 0.31, 0.39, 0.83, Vector3(side * 0.74, 1.25, -0.14), ridge, Vector3(24, 30, side * 29), 5)
		_add_cyl(body, 0.35, 0.30, 0.49, Vector3(side * 0.83, 0.71, -0.42), slate, Vector3(20, 30, side * 9), 6)
		_add_gem(body, Vector3(side * 0.64, 1.70, 0.13), 0.22, 0.74, jade, Vector3(16, 12, side * -24))


static func _build_thorn_guardian(body: Node3D) -> void:
	var bark := ArtMaterials.get_armor_scale_mat(Color("57342d"), 0.04, 0.83)
	var thorn := make_mat(Color("9c5d45"), 0.74, 0.09)
	var ember := make_mat(Color("ed874b"), 0.40, 0.12, 0.84)
	_add_cyl(body, 0.47, 0.62, 1.16, Vector3(0.0, 0.89, 0.04), bark, Vector3(-11, 0, 0), 7)
	_add_cyl(body, 0.29, 0.34, 0.44, Vector3(0.0, 1.59, -0.28), bark, Vector3(-28, 28, 0), 6)
	_add_gem(body, Vector3(0.0, 1.40, -0.47), 0.28, 0.74, ember, Vector3(-31, 0, 0))
	for side in [-1.0, 1.0]:
		_add_cyl(body, 0.25, 0.32, 0.67, Vector3(side * 0.34, 0.33, -0.10), bark, Vector3(9, 21, side * 12), 6)
		_add_cyl(body, 0.25, 0.35, 0.80, Vector3(side * 0.67, 0.83, -0.32), bark, Vector3(37, 15, side * 21), 6)
		_add_cyl(body, 0.018, 0.25, 1.09, Vector3(side * 0.62, 1.68, 0.14), thorn, Vector3(23, 0, -side * 33), 5)
		_add_cyl(body, 0.012, 0.12, 0.62, Vector3(side * 0.83, 1.83, 0.29), thorn, Vector3(48, 0, -side * 54), 5)


static func _build_overlord(body: Node3D) -> void:
	var scales := ArtMaterials.get_armor_scale_mat(Color("514771"), 0.24, 0.59)
	var wings := make_mat(Color("705188"), 0.66, 0.18)
	var wing_ridges := make_mat(Color("4d3e69"), 0.71, 0.12)
	var amethyst := make_mat(Color("c296dd"), 0.36, 0.25, 0.57)
	_add_sphere(body, 0.82, Vector3(0.0, 1.14, 0.25), scales, Vector3(0.95, 1.17, 1.35))
	_add_cyl(body, 0.36, 0.57, 1.25, Vector3(0.0, 1.76, -0.45), scales, Vector3(-36, 21, 0), 7)
	_add_sphere(body, 0.41, Vector3(0.0, 2.20, -0.97), scales, Vector3(1.0, 0.85, 1.25))
	_add_cyl(body, 0.17, 0.29, 0.62, Vector3(0.0, 2.05, -1.31), scales, Vector3(-85, 0, 0), 5)
	_add_cyl(body, 0.032, 0.38, 1.48, Vector3(0.08, 0.85, 1.48), scales, Vector3(80, 0, 12), 6)
	for side in [-1.0, 1.0]:
		var yaw := 0.0 if side > 0.0 else 180.0
		var wing := _add_profile(body, "dragon_wing", DRAGON_WING, 0.085, Vector3(side * 0.41, 1.67, 0.20), wings, Vector3(side * 64, yaw, 0))
		_add_cyl(wing, 0.021, 0.096, 1.61, Vector3(0.84, 0.17, -side * 0.045), wing_ridges, Vector3(0, 0, -79), 5)
		_add_cyl(wing, 0.016, 0.052, 0.68, Vector3(0.72, 0.47, -side * 0.045), wing_ridges, Vector3(0, 0, -15), 5)
		_add_cyl(body, 0.35, 0.25, 0.92, Vector3(side * 0.67, 0.47, 0.38), scales, Vector3(-14, 0, -side * 18), 6)
		_add_cyl(body, 0.018, 0.16, 0.83, Vector3(side * 0.29, 2.52, -0.76), amethyst, Vector3(31, 0, -side * 24), 5)
		_add_sphere(body, 0.085, Vector3(side * 0.29, 2.22, -1.23), amethyst)
	_add_gem(body, Vector3(0.0, 2.07, 0.36), 0.21, 0.79, amethyst, Vector3(28, 0, 0))


static func _build_tyrant(body: Node3D) -> void:
	var scales := ArtMaterials.get_armor_scale_mat(Color("825534"), 0.32, 0.60)
	var horn := make_mat(Color("c9a66b"), 0.61, 0.16)
	var amber := make_mat(Color("f9b64f"), 0.39, 0.25, 0.72)
	_add_sphere(body, 0.91, Vector3(0.0, 1.17, 0.28), scales, Vector3(1.13, 0.96, 1.51))
	_add_cyl(body, 0.52, 0.71, 0.84, Vector3(0.0, 1.50, -0.62), scales, Vector3(-42, 20, 0), 7)
	_add_cyl(body, 0.36, 0.51, 0.78, Vector3(0.0, 1.45, -1.19), scales, Vector3(-80, 35, 0), 6)
	_add_cyl(body, 0.026, 0.34, 1.40, Vector3(0.09, 0.69, 1.61), scales, Vector3(82, 0, 14), 6)
	for side in [-1.0, 1.0]:
		for z in [-0.57, 0.90]:
			_add_cyl(body, 0.39, 0.27, 1.04, Vector3(side * 0.75, 0.52, z), scales, Vector3(14 * z, 30, -side * 13), 6)
		_add_cyl(body, 0.026, 0.23, 0.96, Vector3(side * 0.65, 1.82, -1.10), horn, Vector3(-44, 0, -side * 35), 6)
		_add_sphere(body, 0.11, Vector3(side * 0.39, 1.69, -1.35), amber)
	for i in 3:
		_add_gem(body, Vector3(0.0, 2.01 - i * 0.17, 0.14 + i * 0.49), 0.28 - i * 0.044, 0.83 - i * 0.16, amber, Vector3(31, 0, 0))


static func _build_river_spirit(body: Node3D) -> void:
	var jade := make_mat(Color("68b8a1"), 0.38, 0.11, 0.46)
	var ivory := make_mat(Color("d7dfbc"), 0.45, 0.08, 0.16)
	var ink := make_mat(Color("253b36"), 0.68, 0.0)
	_add_sphere(body, 0.41, Vector3(0.0, 0.91, -0.13), jade, Vector3(0.92, 0.78, 1.58))
	_add_sphere(body, 0.21, Vector3(0.0, 1.13, -0.38), ivory, Vector3(0.85, 0.46, 0.91))
	for side in [-1.0, 1.0]:
		_add_profile(body, "feather", FEATHER, 0.035, Vector3(side * 0.19, 0.84, -0.11), ivory, Vector3(73, side * 48, 0)).scale = Vector3(1.85, 0.67, 1.0)
		_add_profile(body, "feather", FEATHER, 0.035, Vector3(0, 0.91, 0.25), jade, Vector3(79, side * 23, 0)).scale = Vector3(1.98, 0.94, 1.0)
		_add_sphere(body, 0.055, Vector3(side * 0.22, 1.015, -0.51), ink)


static func _build_wild_beast(body: Node3D, boar: bool) -> void:
	var coat := make_mat(Color("624839") if boar else Color("505a61"), 0.89, 0.0)
	var face := make_mat(Color("463832") if boar else Color("78817d"), 0.88, 0.0)
	var bone := make_mat(Color("d0be97"), 0.68, 0.03)
	_add_sphere(body, 0.42, Vector3(0.0, 0.56, 0.12), coat,
		Vector3(1.0, 1.01, 1.42) if boar else Vector3(0.77, 0.87, 1.51))
	_add_sphere(body, 0.29, Vector3(0.0, 0.68, -0.43), face, Vector3(0.88, 0.87, 1.12))
	_add_sphere(body, 0.16, Vector3(0.0, 0.60, -0.70), face, Vector3(1.1, 0.75, 0.86 if boar else 1.38))
	_add_cyl(body, 0.017, 0.10, 0.33 if boar else 0.58, Vector3(0.0, 0.63, 0.79), coat, Vector3(69, 0, 0), 5)
	for side in [-1.0, 1.0]:
		for z in [-0.21, 0.48]:
			_add_cyl(body, 0.12, 0.075, 0.43, Vector3(side * 0.24, 0.22, z), coat, Vector3(-13 * z, 0, side * 7), 5)
		_add_cyl(body, 0.018, 0.10, 0.22 if boar else 0.29, Vector3(side * 0.16, 0.91, -0.35), coat, Vector3(15, 0, -side * 20), 5)
		if boar:
			_add_cyl(body, 0.009, 0.058, 0.28, Vector3(side * 0.15, 0.63, -0.72), bone, Vector3(-36, 0, -side * 34), 5)


static func build_tower_visual(team: int, tier: int) -> Node3D:
	var root := Node3D.new()
	var blue := team == GameState.TEAM_BLUE
	var col := Color("62d3f4") if blue else Color("fb6655")
	var slate := make_mat(Color("404e50"), 0.85, 0.06)
	var stone := make_mat(Color("788783"), 0.84, 0.07)
	var bronze := make_mat(Color("b99661"), 0.52, 0.46)
	var core_mat := make_mat(col, 0.27, 0.18, 0.95)
	var core := Node3D.new()
	core.name = "CrystalCore"
	root.add_child(core)

	if tier == 3:
		_add_cyl(root, 2.78, 3.18, 0.42, Vector3.UP * 0.21, slate, Vector3.ZERO, 8)
		_add_cyl(root, 2.56, 2.78, 0.26, Vector3.UP * 0.55, stone, Vector3.ZERO, 8)
		_add_cyl(root, 1.75, 2.20, 0.37, Vector3.UP * 0.85, slate, Vector3.ZERO, 8)
		_add_torus(root, 1.79, 1.88, Vector3.UP * 1.06, bronze)
		_add_cyl(root, 0.58, 1.39, 0.54, Vector3.UP * 1.04, stone, Vector3.ZERO, 8)
		for i in 4:
			var angle := (float(i) + 0.5) * TAU / 4.0
			var outward := Vector3(sin(angle), 0.0, cos(angle))
			var facing := Vector3(0, rad_to_deg(angle), 0)
			_add_box(root, Vector3(0.76, 0.24, 0.74), outward * 2.30 + Vector3.UP * 0.73, bronze, facing)
			_add_box(root, Vector3(0.54, 1.46, 0.54), outward * 2.28 + Vector3.UP * 1.40, slate, facing + Vector3(17, 0, 0))
			_add_box(root, Vector3(0.65, 0.18, 0.65), outward * 2.47 + Vector3.UP * 2.10, bronze, facing + Vector3(17, 0, 0))
			_add_gem(root, outward * 2.49 + Vector3.UP * 2.30, 0.25, 0.70, core_mat, facing + Vector3(17, 0, 0))
		core.position.y = 3.2
		_add_crystal_facets(core, col)
		var ring := _add_torus(root, 1.72, 1.80, Vector3.UP * 2.95, core_mat, Vector3(15, 0, 24), "CrystalRing")
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in 3:
			var angle := float(i) * TAU / 3.0
			_add_gem(ring, Vector3(cos(angle), 0.0, sin(angle)) * 1.76, 0.13, 0.50, core_mat, Vector3(0, -rad_to_deg(angle), 24))
		return root

	var high_ground := tier == 2
	var roof_tint := Color("284e61") if blue else Color("70342b")
	var tiles := ArtMaterials.get_armor_scale_mat(roof_tint, 0.16, 0.59).duplicate() as StandardMaterial3D
	tiles.vertex_color_use_as_albedo = true
	var lacquer := make_mat(roof_tint.darkened(0.34), 0.67, 0.10)
	var banner := make_mat(roof_tint.lightened(0.19), 0.86, 0.03)
	var base_radius := 1.80 if high_ground else 1.53
	_add_cyl(root, base_radius - 0.16, base_radius, 0.36, Vector3.UP * 0.18, slate, Vector3.ZERO, 8)
	_add_cyl(root, 1.15, base_radius - 0.16, 0.30, Vector3.UP * 0.51, stone, Vector3.ZERO, 8)
	_add_cyl(root, 0.99, 1.13, 2.37, Vector3.UP * 1.83, slate, Vector3.ZERO, 8)
	_add_cyl(root, 1.20, 1.02, 0.22, Vector3.UP * 2.94, stone, Vector3.ZERO, 8)
	_add_box(root, Vector3(2.23, 0.18, 2.23), Vector3.UP * 3.11, lacquer)
	for i in 4:
		var angle := float(i) * TAU / 4.0
		var outward := Vector3(sin(angle), 0.0, cos(angle))
		var facing := Vector3(0, rad_to_deg(angle), 0)
		_add_box(root, Vector3(0.63, 1.58, 0.12), outward * 1.02 + Vector3.UP * 1.86, banner, facing + Vector3(-3.5, 0, 0))
		_add_box(root, Vector3(0.68, 0.10, 0.19), outward * 1.09 + Vector3.UP * 1.11, bronze, facing)
		_add_box(root, Vector3(0.27, 0.27, 0.11), outward * 1.10 + Vector3.UP * 2.15, core_mat, facing + Vector3(0, 0, 45))
	_add_eaves(root, 3.15, 1.64 if high_ground else 1.44, 0.32, tiles, bronze)
	for sx in [-0.79, 0.79]:
		for sz in [-0.79, 0.79]:
			_add_box(root, Vector3(0.22, 0.99, 0.22), Vector3(sx, 3.94, sz), lacquer)
			_add_box(root, Vector3(0.29, 0.12, 0.29), Vector3(sx, 4.36, sz), bronze)
	_add_eaves(root, 4.40, 1.48 if high_ground else 1.30, 0.72, tiles, bronze)
	_add_cyl(root, 0.07, 0.18, 0.26, Vector3.UP * 5.10, bronze, Vector3.ZERO, 8)
	if high_ground:
		_add_torus(root, 0.24, 0.35, Vector3.UP * 5.27, bronze, Vector3(90, 0, 0))
	else:
		_add_gem(root, Vector3.UP * 5.28, 0.13, 0.36, core_mat, Vector3.ZERO)
	core.position.y = 4.1
	_add_gem(core, Vector3.ZERO, 0.48, 0.87, core_mat, Vector3(0, 18, 0))

	return root


static func _add_crystal_facets(parent: Node3D, color: Color) -> void:
	var mesh: ArrayMesh = _mesh_cache.get("base_crystal")
	if mesh == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		var waist := PackedVector3Array()
		var crown := PackedVector3Array()
		for i in 6:
			var angle := float(i) * TAU / 6.0
			var direction := Vector3(cos(angle), 0.0, sin(angle))
			waist.append(direction * 1.02 + Vector3.DOWN * 0.28)
			crown.append(direction.rotated(Vector3.UP, -0.18) * 0.57 + Vector3.UP * 0.84)
		for i in 6:
			var next := (i + 1) % 6
			surface.set_color(Color("899988"))
			surface.add_triangle_fan(PackedVector3Array([waist[i], waist[next], crown[next]]))
			surface.set_color(Color.WHITE)
			surface.add_triangle_fan(PackedVector3Array([waist[i], crown[next], crown[i]]))
			surface.add_triangle_fan(PackedVector3Array([crown[i], crown[next], Vector3(0.16, 1.53, -0.14)]))
			surface.set_color(Color("74847e"))
			surface.add_triangle_fan(PackedVector3Array([waist[i], Vector3(-0.08, -1.34, 0.14), waist[next]]))
		surface.generate_normals()
		mesh = surface.commit()
		_mesh_cache["base_crystal"] = mesh
	var crystal := MeshInstance3D.new()
	crystal.mesh = mesh
	var material := make_mat(color, 0.23, 0.27, 0.62).duplicate() as StandardMaterial3D
	material.vertex_color_use_as_albedo = true
	crystal.material_override = material
	parent.add_child(crystal)


static func _add_eaves(parent: Node3D, y: float, width: float, height: float, tiles: Material, trim: Material) -> void:
	const OUTLINE := [
		Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(1, 0),
		Vector2(1, 1), Vector2(0, 1), Vector2(-1, 1), Vector2(-1, 0),
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lip := PackedVector3Array()
	var shoulder := PackedVector3Array()
	for i in OUTLINE.size():
		var corner_lift := 0.23 if i % 2 == 0 else 0.0
		lip.append(Vector3(OUTLINE[i].x * width, y + corner_lift, OUTLINE[i].y * width))
		shoulder.append(Vector3(OUTLINE[i].x * width * 0.54, y + height * 0.61, OUTLINE[i].y * width * 0.54))
	var peak := Vector3(0.0, y + height, 0.0)
	for i in OUTLINE.size():
		var next := (i + 1) % OUTLINE.size()
		var start := 0.0
		for strip in 14:
			var seam := strip % 2 == 1
			var end := (floorf(strip * 0.5) + 1.0) / 7.0 - (0.0 if seam else 0.028)
			var foot := lip[i].lerp(lip[next], start)
			var foot_edge := lip[i].lerp(lip[next], end)
			var knee := shoulder[i].lerp(shoulder[next], start)
			var knee_edge := shoulder[i].lerp(shoulder[next], end)
			surface.set_color(Color(0.72, 0.76, 0.78) if seam else Color.WHITE)
			surface.add_triangle_fan(PackedVector3Array([foot, foot_edge, knee_edge, knee]),
				PackedVector2Array([Vector2(start, 0), Vector2(end, 0), Vector2(end, 0.5), Vector2(start, 0.5)]))
			surface.add_triangle_fan(PackedVector3Array([knee, knee_edge, peak]),
				PackedVector2Array([Vector2(start, 0.5), Vector2(end, 0.5), Vector2(0.5, 1.0)]))
			start = end
		var edge := lip[next] - lip[i]
		var fascia := _add_box(parent, Vector3(0.085, 0.085, edge.length()), lip[i].lerp(lip[next], 0.5), trim)
		fascia.basis = Basis.looking_at(edge)
		if i % 2 == 0:
			var ridge := shoulder[i] - lip[i]
			var ridge_cap := _add_box(parent, Vector3(0.10, 0.10, ridge.length()), lip[i].lerp(shoulder[i], 0.5), trim)
			ridge_cap.basis = Basis.looking_at(ridge)
	surface.generate_normals()
	var roof := MeshInstance3D.new()
	roof.mesh = surface.commit()
	roof.material_override = tiles
	parent.add_child(roof)
