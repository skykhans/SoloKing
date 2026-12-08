class_name HeroMeshFactory
extends RefCounted

const GuanyuVisual := preload("res://scripts/art/GuanyuVisual.gd")

static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _tower_cache: Dictionary = {}
static var _face_materials: Dictionary[int, ShaderMaterial] = {}
static var _face_shader: Shader

const FACE_ATLAS := preload("res://assets/art/hero-faces.res")
const FACE_SKIN := [
	Color("c98860"), Color("b56546"), Color("c6875e"), Color("a96746"),
	Color("c98964"), Color("b57651"), Color("d89b7d"),
]
const FACE_SHADER := """
shader_type spatial;
uniform sampler2D face_atlas : source_color, repeat_disable, filter_linear_mipmap;
uniform vec2 tile;
uniform vec4 skin : source_color;
varying vec3 head;
varying vec3 head_normal;

void vertex() {
	head = VERTEX;
	head_normal = NORMAL;
}

void fragment() {
	vec2 image_uv = vec2(0.5 - head.x / 0.333, (0.128 - head.y) / 0.316);
	vec2 uv = (tile + clamp(image_uv, vec2(0.015), vec2(0.985))) / vec2(4.0, 2.0);
	float front = smoothstep(0.06, 0.66, -normalize(head_normal).z);
	float vertical = 1.0 - smoothstep(0.45, 0.54, abs(image_uv.y - 0.5));
	ALBEDO = mix(skin.rgb, texture(face_atlas, uv).rgb, front * vertical);
	ROUGHNESS = 0.82;
	SPECULAR = 0.18;
}
"""
const CHEST_PLATE := [
	Vector2(-0.45, -0.22), Vector2(-0.24, -0.40), Vector2(0.24, -0.40),
	Vector2(0.45, -0.22), Vector2(0.51, 0.33), Vector2(0.26, 0.48),
	Vector2(0.0, 0.38), Vector2(-0.26, 0.48), Vector2(-0.51, 0.33),
]
const ROBE_COLLAR := [
	Vector2(-0.31, 0.10), Vector2(-0.24, 0.15), Vector2(-0.11, 0.05),
	Vector2(0, 0.015), Vector2(0.11, 0.05), Vector2(0.24, 0.15),
	Vector2(0.31, 0.10), Vector2(0.26, 0.025), Vector2(0.12, -0.045),
	Vector2(0, -0.15), Vector2(-0.12, -0.045), Vector2(-0.26, 0.025),
]
const FEATHER := [
	Vector2(-0.025, 0.0), Vector2(-0.10, 0.32), Vector2(-0.10, 0.54),
	Vector2(-0.05, 0.69), Vector2(0.03, 0.76), Vector2(0.09, 0.62),
	Vector2(0.10, 0.44), Vector2(0.06, 0.20), Vector2(0.023, 0.0),
]
const CROSSBOW_LIMBS := [
	Vector2(-0.72, 0.19), Vector2(-0.59, -0.02), Vector2(-0.32, -0.22),
	Vector2(0.0, -0.29), Vector2(0.32, -0.22), Vector2(0.59, -0.02), Vector2(0.72, 0.19),
	Vector2(0.55, 0.13), Vector2(0.30, -0.03), Vector2(0.0, -0.10),
	Vector2(-0.30, -0.03), Vector2(-0.55, 0.13),
]
const KITE_SHIELD := [
	Vector2(-0.29, 0.12), Vector2(-0.27, 0.22), Vector2(-0.11, 0.31),
	Vector2(0.0, 0.34), Vector2(0.11, 0.31), Vector2(0.27, 0.22),
	Vector2(0.29, 0.12), Vector2(0.24, -0.11), Vector2(0.16, -0.23),
	Vector2(0.045, -0.32), Vector2(0.0, -0.34), Vector2(-0.045, -0.32),
	Vector2(-0.16, -0.23), Vector2(-0.24, -0.11),
]
const LANCE_POINT := [
	Vector2(-0.051, 0), Vector2(-0.13, 0.17), Vector2(-0.08, 0.33),
	Vector2(0, 0.66), Vector2(0.08, 0.33), Vector2(0.13, 0.17), Vector2(0.051, 0),
]
const STONE_PLATE := [
	Vector2(-0.28, -0.34), Vector2(-0.40, -0.12), Vector2(-0.39, 0.16),
	Vector2(-0.24, 0.37), Vector2(0.09, 0.43), Vector2(0.32, 0.29),
	Vector2(0.43, 0.04), Vector2(0.33, -0.26), Vector2(0.11, -0.40),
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


static func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, name: String = "", rounded: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "box_%s_%s" % [size, rounded]
	var m: Mesh = _mesh_cache.get(key)
	if m == null:
		var box := BoxMesh.new()
		box.size = size
		m = _round_box_mesh(box) if rounded else box
		_mesh_cache[key] = m
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if name != "":
		mi.name = name
	parent.add_child(mi)
	return mi


static func _add_rounded_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _add_box(parent, size, pos, mat, rotation, "", true)


static func _round_box_mesh(box: BoxMesh) -> ArrayMesh:
	box.subdivide_width = 2
	box.subdivide_height = 2
	box.subdivide_depth = 2
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var half := box.size * 0.5
	var radius := minf(0.050, minf(half.x, minf(half.y, half.z)) * 0.64)
	var core := half - Vector3.ONE * radius
	var axes := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for axis in 3:
		axes[axis] = PackedFloat32Array([
			-half[axis], -core[axis], core[axis], half[axis],
		])
	for index in vertices.size():
		var point := vertices[index]
		for axis in 3:
			var idx_a := clampi(roundi((point[axis] / maxf(0.0001, box.size[axis]) + 0.5) * 3.0), 0, 3)
			point[axis] = axes[axis][idx_a]
		var center := point.clamp(-core, core)
		var normal := (point - center).normalized()
		vertices[index] = center + normal * radius
		normals[index] = normal
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 10, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var key := "cyl_%.2f_%.2f_%.2f_%d" % [r_top, r_bot, h, segs]
	var m: CylinderMesh = _mesh_cache.get(key)
	if m == null:
		m = CylinderMesh.new()
		m.top_radius = r_top
		m.bottom_radius = r_bot
		m.height = h
		m.radial_segments = segs
		m.rings = 0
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
	var key := "sph_%.3f" % radius
	var m: SphereMesh = _mesh_cache.get(key)
	if m == null:
		m = SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0
		m.radial_segments = 10 if radius < 0.22 else 14
		m.rings = 5 if radius < 0.22 else 7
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
		m.rings = 18
		m.ring_segments = 5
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
		var mid_front := PackedVector3Array()
		var mid_back := PackedVector3Array()
		var center := Vector2.ZERO
		for point in outline:
			center += point
		center /= outline.size()
		var edge_roundness := smoothstep(0.16, 0.40, depth)
		var bevel := lerpf(minf(depth * 0.33, 0.025), depth * 0.26, edge_roundness)
		var inset := lerpf(0.065, 0.17, edge_roundness)
		for point in outline:
			var inner := point.lerp(center, inset)
			front.append(Vector3(inner.x, inner.y, depth * 0.5))
			back.append(Vector3(inner.x, inner.y, -depth * 0.5))
			mid_front.append(Vector3(point.x, point.y, depth * 0.5 - bevel))
			mid_back.append(Vector3(point.x, point.y, bevel - depth * 0.5))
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
			for rings in [[front, mid_front], [mid_front, mid_back], [mid_back, back]]:
				surface.add_triangle_fan(
					PackedVector3Array([rings[0][i], rings[0][next], rings[1][next], rings[1][i]]),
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
	var liner := make_mat(Color("4c4539"), 0.74, 0.10)
	for side in [-1.0, 1.0]:
		var pos := Vector3(offset.x * side, offset.y, offset.z)
		var rotation := Vector3(-12, -16 * side, -18 * side)
		_add_sphere(body, 0.18, pos + Vector3(side * 0.016, -0.060, 0), liner,
			Vector3(1.04, 0.63, 1.02) * size).rotation_degrees = rotation
		_add_sphere(body, 0.18, pos + Vector3(side * 0.016, -0.022, -0.012), mat,
			Vector3(1.03, 0.63, 1.00) * size).rotation_degrees = rotation
		_add_sphere(body, 0.18, pos + Vector3(-side * 0.035, 0.036, -0.015), mat,
			Vector3(0.86, 0.55, 0.89) * size).rotation_degrees = rotation


static func _add_cape(parent: Node3D, size: Vector3, material: Material) -> void:
	const KEY := "folded_cape"
	const COLUMNS := 16
	const ROWS := 12
	var mesh: ArrayMesh = _mesh_cache.get(KEY)
	if mesh == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for face in [-1.0, 1.0]:
			var offset := 0 if face < 0.0 else (COLUMNS + 1) * (ROWS + 1)
			for row in ROWS + 1:
				var t := float(row) / ROWS
				for column in COLUMNS + 1:
					var across := 2.0 * float(column) / COLUMNS - 1.0
					var width := lerpf(0.29, 0.49, t)
					var split := 0.18 * exp(-18.0 * across * across)
					var hem := 0.99 - split - 0.12 * pow(absf(across), 3.0)
					var fold := cos(across * 10.0 + t * 1.2) * (0.014 + t * 0.042)
					var drape := 0.13 * (1.0 - across * across) + 0.31 * t + 0.09 * t * t
					surface.add_vertex(Vector3(across * width, -t * hem, drape + fold + 0.007 * face))
			for row in ROWS:
				for column in COLUMNS:
					var a := offset + row * (COLUMNS + 1) + column
					var b := a + COLUMNS + 1
					var triangles := [a, b, b + 1, a, b + 1, a + 1]
					if face > 0.0:
						triangles.reverse()
					for index in triangles:
						surface.add_index(index)
		surface.generate_normals()
		mesh = surface.commit()
		_mesh_cache[KEY] = mesh
	var cape := MeshInstance3D.new()
	cape.mesh = mesh
	cape.material_override = material
	cape.scale = size
	parent.add_child(cape)


static func _add_robe(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> void:
	const SIDES := 32
	const KEY := "folded_robe"
	var mesh: ArrayMesh = _mesh_cache.get(KEY)
	if mesh == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var radii := [0.03, 0.82, 0.97, 1.0, 0.84, 0.65, 0.48, 0.51, 0.66, 0.62, 0.34, 0.04]
		var levels := [0.003, 0.008, 0.040, 0.110, 0.280, 0.45, 0.61, 0.75, 0.87, 0.94, 0.98, 1.0]
		for ring in radii.size():
			var height: float = levels[ring]
			for side in SIDES + 1:
				var fraction := float(side) / SIDES
				var angle := TAU * fraction
				var folds := (0.73 * cos(angle * 6.0 + height * 2.2) + 0.27 * cos(angle * 10.0 - height * 4.0))
				var radius: float = radii[ring] * (1.0 + folds * 0.115 * (1.0 - height))
				surface.set_uv(Vector2(fraction, 1.0 - height))
				surface.add_vertex(Vector3(sin(angle) * radius, height, -cos(angle) * radius))
		for ring in radii.size() - 1:
			for side in SIDES:
				var a := ring * (SIDES + 1) + side
				var b := a + SIDES + 1
				for index in [a, a + 1, b + 1, a, b + 1, b]:
					surface.add_index(index)
		surface.generate_normals()
		mesh = surface.commit()
		_mesh_cache[KEY] = mesh
	var robe := MeshInstance3D.new()
	robe.mesh = mesh
	robe.material_override = material
	robe.position = pos
	robe.scale = size
	parent.add_child(robe)


static func _add_boot(leg: Node3D, width: float, length: float, material: Material) -> void:
	_add_sphere(leg, width, Vector3(0, -length + 0.105, -0.070), material,
		Vector3(0.99, 0.71, 1.51))


static func _add_arm(parent: Node3D, shoulder: Vector3, hand: Vector3, width: float, material: Material) -> void:
	var arm := _add_sphere(parent, width, (shoulder + hand) * 0.5, material,
		Vector3(1.0, (shoulder.distance_to(hand) * 0.5 + width * 0.68) / width, 1.0))
	arm.quaternion = Quaternion(Vector3.UP, (shoulder - hand).normalized())


static func _add_face(parent: Node3D, pos: Vector3, size: Vector3, index: int,
		hair: Material, beard: float = 0.0) -> void:
	var head := Node3D.new()
	head.position = pos
	head.scale = size
	parent.add_child(head)
	var skull := MeshInstance3D.new()
	skull.mesh = _face_mesh()
	skull.material_override = _face_material(index)
	head.add_child(skull)
	var neck := make_mat(FACE_SKIN[index], 0.84, 0.0)
	var inner_ear := make_mat(FACE_SKIN[index].darkened(0.12), 0.84, 0.0)
	_add_sphere(head, 0.080, Vector3(0, -0.195, 0.027), neck, Vector3(1.14, 1.13, 0.87))
	for side in [-1.0, 1.0]:
		_add_sphere(head, 0.039, Vector3(side * 0.164, -0.036, -0.014), neck, Vector3(0.69, 1.35, 0.74))
		_add_sphere(head, 0.022, Vector3(side * 0.175, -0.037, -0.034), inner_ear, Vector3(0.55, 1.12, 0.43))
	if beard > 0.0:
		var outline := [Vector2(-0.081, 0.01), Vector2(-0.109, -0.14), Vector2(-0.107, -0.31),
			Vector2(-0.089, -0.49), Vector2(-0.057, -0.66), Vector2(-0.010, -0.82),
			Vector2(0.051, -0.96), Vector2(0.089, -1.0), Vector2(0.076, -0.88),
			Vector2(0.085, -0.67), Vector2(0.110, -0.44), Vector2(0.116, -0.26),
			Vector2(0.100, -0.10), Vector2(0.077, 0.01), Vector2(0, -0.024)]
		_add_profile(head, "beard", outline, 0.092, Vector3(0, -0.136, -0.157), hair,
			Vector3(26, 0, 0)).scale.y = beard


static func _face_material(index: int) -> ShaderMaterial:
	if _face_materials.has(index):
		return _face_materials[index]
	if _face_shader == null:
		_face_shader = Shader.new()
		_face_shader.code = FACE_SHADER
	var material := ShaderMaterial.new()
	material.shader = _face_shader
	material.set_shader_parameter("face_atlas", FACE_ATLAS)
	material.set_shader_parameter("tile", Vector2(index % 4, index >> 2))
	material.set_shader_parameter("skin", FACE_SKIN[index])
	_face_materials[index] = material
	return material


static func _face_mesh() -> ArrayMesh:
	const KEY := "hero_face"
	if _mesh_cache.has(KEY):
		return _mesh_cache[KEY]
	# 从下颌到颅顶的截面。每个截面依次记录高度、半宽、前后半径和中心深度。
	var sections := [
		Vector4(-0.204, 0.040, 0.049, -0.012), Vector4(-0.173, 0.084, 0.107, -0.016),
		Vector4(-0.122, 0.123, 0.139, -0.017), Vector4(-0.056, 0.156, 0.159, -0.005),
		Vector4(0.009, 0.170, 0.162, 0.006), Vector4(0.060, 0.166, 0.171, 0.005),
		Vector4(0.131, 0.157, 0.167, 0.010), Vector4(0.198, 0.118, 0.126, 0.021),
		Vector4(0.227, 0.040, 0.053, 0.023),
	]
	const SIDES := 24
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for section: Vector4 in sections:
		for side in SIDES:
			var angle := TAU * float(side) / SIDES
			var x := sin(angle) * section.y
			var nose := 0.027 * exp(-(x * x / 0.0012 + pow((section.x + 0.044) / 0.048, 2.0)))
			var facing := maxf(cos(angle), 0.0)
			mesh.add_vertex(Vector3(x, section.x, section.w - cos(angle) * section.z - nose * facing))
	for row in sections.size() - 1:
		for side in SIDES:
			var a := row * SIDES + side
			var b := row * SIDES + (side + 1) % SIDES
			for index in [a, b, b + SIDES, a, b + SIDES, a + SIDES]:
				mesh.add_index(index)
	mesh.generate_normals()
	var result := mesh.commit()
	_mesh_cache[KEY] = result
	return result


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

	var dark_mat := make_mat(Color(0.14, 0.14, 0.18), 0.55, 0.25)
	var hair_mat := make_mat(Color("292224"), 0.87, 0.0)
	var gold_mat := make_mat(Color("b28c58"), 0.60, 0.34)
	var steel_mat := make_mat(Color("dbe2e1"), 0.38, 0.62, 0.12)
	var faction_trim := make_mat(Color("508fbc") if team == GameState.TEAM_BLUE else Color("c55042"), 0.46, 0.26, 0.23)

	var is_red := team == GameState.TEAM_RED
	match hero_id:
		"liubei":
			_build_liubei(body, hair_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)
		"guanyu":
			var mounted := GuanyuVisual.new()
			mounted.setup(is_red)
			body.add_child(mounted)
		"machao":
			_build_machao(body, hair_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)
		"zhangfei":
			_build_zhangfei(body, hair_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)
		"zhugeliang":
			_build_zhugeliang(body, hair_mat, gold_mat, dark_mat, faction_trim, is_red)
		"huangzhong":
			_build_huangzhong(body, gold_mat, steel_mat, dark_mat, faction_trim, is_red)
		"daqiao":
			_build_daqiao(body, hair_mat, gold_mat, dark_mat, faction_trim, is_red)
		_:
			_build_liubei(body, hair_mat, gold_mat, steel_mat, dark_mat, faction_trim, is_red)

	if hero_id != "guanyu":
		_optimize_procedural_hero(body, hero_id, is_red)
	return root


## 将程序化英雄各部位（躯干与各运动关节子节点）按材质合批，把 30~40 个分散 MeshInstance3D 降到 ~6 个，大幅减少 Draw Call
static func _optimize_procedural_hero(body: Node3D, hero_id: String, is_red: bool) -> void:
	const PIVOT_STOP: Array[String] = ["WeaponPivot", "OffhandPivot", "LeftLeg", "RightLeg", "CapePivot", "BeastHorns", "BaguaRing", "CannonRing"]
	const NO_SHADOW_PIVOTS: Array[String] = ["CapePivot", "BaguaRing", "CannonRing"]
	var team_tag := 1 if is_red else 0
	for pivot_name in PIVOT_STOP:
		var pivot := body.find_child(pivot_name, true, false) as Node3D
		if pivot != null:
			_bake_node_parts(pivot, "hbake_%s_%d_%s" % [hero_id, team_tag, pivot_name], [], not NO_SHADOW_PIVOTS.has(pivot_name))
	_bake_node_parts(body, "hbake_%s_%d_Body" % [hero_id, team_tag], PIVOT_STOP, true)


## 合并 node 下除 skip_names 子树和 ShaderMaterial（如依赖顶点坐标的脸部着色器）外的所有 MeshInstance3D，并缓存结果 Mesh
static func _bake_node_parts(node: Node3D, cache_key: String, skip_names: Array[String], cast_shadows: bool = true) -> void:
	var baked: ArrayMesh = _mesh_cache.get(cache_key)
	var stack: Array = [[node, Transform3D.IDENTITY, false]]
	var parts_to_bake: Array = []
	var empty_parents: Array[Node3D] = []
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var cur: Node = item[0]
		var acc_xf: Transform3D = item[1]
		var collect_self: bool = item[2]
		if cur is MeshInstance3D and collect_self:
			var mi := cur as MeshInstance3D
			var mat := mi.material_override
			if not (mat is ShaderMaterial) and mi.mesh != null:
				parts_to_bake.append([mi, acc_xf])
				continue
		for ch in cur.get_children():
			if ch is Node3D:
				var cn := ch as Node3D
				if cn != node and skip_names.has(cn.name):
					continue
				stack.append([cn, acc_xf * cn.transform, true])
				if not (cn is MeshInstance3D) and not skip_names.has(cn.name):
					empty_parents.append(cn)

	if parts_to_bake.is_empty():
		return

	if baked == null:
		var surfaces: Dictionary = {}
		var deindexed: Dictionary = {}
		for entry in parts_to_bake:
			var mi: MeshInstance3D = entry[0]
			var xf: Transform3D = entry[1]
			var src := mi.mesh
			var sid := src.get_instance_id()
			for surf_idx in src.get_surface_count():
				var mat := mi.get_active_material(surf_idx)
				if mat == null:
					continue
				if not surfaces.has(mat):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					st.set_material(mat)
					surfaces[mat] = st
				var dkey := "%d_%d" % [sid, surf_idx]
				if not deindexed.has(dkey):
					var arrays := src.surface_get_arrays(surf_idx)
					var indices: Variant = arrays[Mesh.ARRAY_INDEX]
					if indices != null and not indices.is_empty():
						var piece := SurfaceTool.new()
						piece.create_from(src, surf_idx)
						piece.deindex()
						deindexed[dkey] = piece.commit()
					else:
						var raw_m := ArrayMesh.new()
						raw_m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
						deindexed[dkey] = raw_m
				(surfaces[mat] as SurfaceTool).append_from(deindexed[dkey], 0, xf)
		baked = ArrayMesh.new()
		for st: SurfaceTool in surfaces.values():
			st.index()
			st.commit(baked)
		_mesh_cache[cache_key] = baked

	for entry in parts_to_bake:
		var mi: MeshInstance3D = entry[0]
		mi.get_parent().remove_child(mi)
		mi.free()
	for ei in range(empty_parents.size() - 1, -1, -1):
		var ep := empty_parents[ei]
		if is_instance_valid(ep) and ep.get_child_count() == 0 and ep.get_parent() != null:
			ep.get_parent().remove_child(ep)
			ep.free()

	var merged := MeshInstance3D.new()
	merged.name = "BakedMesh"
	merged.mesh = baked
	if baked.get_surface_count() == 1:
		merged.material_override = baked.surface_get_material(0)
	if not cast_shadows:
		merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(merged)


static func _build_liubei(body: Node3D, hair: Material, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var robe := ArtMaterials.get_armor_scale_mat(Color("652830") if is_red else Color("8f4139"), 0.35, 0.51)
	var cape := make_mat(Color("4d212c") if is_red else Color("692e2b"), 0.77, 0.05)

	# 关节双腿（围绕髋部枢轴摆动）
	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.18, 0.72, 0.0)
	body.add_child(l_leg)
	_add_cyl(l_leg, 0.13, 0.16, 0.72, Vector3(0.0, -0.36, 0.0), dark)
	_add_boot(l_leg, 0.146, 0.72, dark)
	_add_rounded_box(l_leg, Vector3(0.18, 0.22, 0.22), Vector3(0.0, -0.30, -0.02), gold)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.18, 0.72, 0.0)
	body.add_child(r_leg)
	_add_cyl(r_leg, 0.13, 0.16, 0.72, Vector3(0.0, -0.36, 0.0), dark)
	_add_boot(r_leg, 0.146, 0.72, dark)
	_add_rounded_box(r_leg, Vector3(0.18, 0.22, 0.22), Vector3(0.0, -0.30, -0.02), gold)

	# 帝王战甲与裙甲
	_add_cyl(body, 0.33, 0.48, 0.98, Vector3(0.0, 1.06, 0.0), robe).scale.z = 0.74
	_add_profile(body, "cuirass", CHEST_PLATE, 0.16, Vector3(0.0, 1.24, -0.24), gold).scale = Vector3(0.57, 0.54, 1.0)
	_add_rounded_box(body, Vector3(0.54, 0.16, 0.50), Vector3(0.0, 0.90, 0.0), trim)
	# 双肩龙翼肩甲
	_add_pauldrons(body, Vector3(0.40, 1.44, -0.03), 1.24, gold)
	# 分叉双尾帝王披风（绕肩枢轴飘扬）
	var cape_p := Node3D.new()
	cape_p.name = "CapePivot"
	cape_p.position = Vector3(0.0, 1.44, 0.22)
	body.add_child(cape_p)
	_add_cape(cape_p, Vector3(1.03, 1.04, 1.06), cape)
	# 头部、五官与双缨皇冠
	_add_face(body, Vector3(0, 1.76, 0), Vector3(1.13, 1.0, 1.13), 0, hair)
	_add_cyl(body, 0.15, 0.23, 0.15, Vector3(0.0, 1.95, 0.02), hair)
	_add_cyl(body, 0.10, 0.13, 0.18, Vector3(0.0, 2.06, 0.03), gold, Vector3(-12, 0, 0), 20)
	_add_profile(body, "imperial_crown", [Vector2(-0.30, 0), Vector2(-0.25, 0.035),
		Vector2(-0.14, 0.04), Vector2(-0.08, 0.125), Vector2(0, 0.16), Vector2(0.08, 0.125),
		Vector2(0.14, 0.04), Vector2(0.25, 0.035), Vector2(0.30, 0), Vector2(0, -0.035)],
		0.041, Vector3(0, 2.035, -0.115), gold)
	_add_sphere(body, 0.041, Vector3(0, 2.11, -0.143), make_mat(Color("a73531"), 0.32, 0.24)).scale.z = 0.48

	# 右手与左手：双股剑
	for side in [[1.0, "WeaponPivot"], [-1.0, "OffhandPivot"]]:
		var sx: float = side[0]
		var arm := Node3D.new()
		arm.name = side[1]
		arm.position = Vector3(0.48 * sx, 1.32, 0.0)
		body.add_child(arm)
		_add_arm(arm, Vector3(0, 0.015, 0.055), Vector3(-sx * 0.03, -0.21, -0.25), 0.105, robe)
		_add_sphere(arm, 0.079, Vector3(-sx * 0.03, -0.21, -0.25), dark)
		_add_profile(arm, "jian", [Vector2(-0.081, 0), Vector2(-0.075, 0.79), Vector2(-0.045, 1.03),
			Vector2(0, 1.26), Vector2(0.045, 1.03), Vector2(0.075, 0.79), Vector2(0.081, 0)],
			0.045, Vector3(0.0, -0.19, -0.26), steel, Vector3(-90, 0, 3.0 * sx))
		_add_rounded_box(arm, Vector3(0.28, 0.09, 0.12), Vector3(0.0, -0.22, -0.24), gold)


static func _build_machao(body: Node3D, hair: Material, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var silver_armor := ArtMaterials.get_armor_scale_mat(Color(0.36, 0.24, 0.28) if is_red else Color(0.86, 0.91, 0.98), 0.85, 0.24)
	var cape_mat := make_mat(Color("762b43") if is_red else Color("326baa"), 0.76, 0.05)
	var spear_glow := make_mat(Color("dd957c") if is_red else Color("a9d8de"), 0.31, 0.53, 0.35)
	var white_plume := make_mat(Color("dfd8c5"), 0.71, 0.06)

	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.17, 0.74, 0.0)
	body.add_child(l_leg)
	_add_cyl(l_leg, 0.12, 0.15, 0.74, Vector3(0.0, -0.37, 0.0), dark)
	_add_boot(l_leg, 0.137, 0.74, dark)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.17, 0.74, 0.0)
	body.add_child(r_leg)
	_add_cyl(r_leg, 0.12, 0.15, 0.74, Vector3(0.0, -0.37, 0.0), dark)
	_add_boot(r_leg, 0.137, 0.74, dark)

	_add_cyl(body, 0.30, 0.38, 0.94, Vector3(0.0, 1.08, 0.0), silver_armor)
	_add_profile(body, "cuirass", CHEST_PLATE, 0.16, Vector3(0.0, 1.30, -0.23), silver_armor).scale = Vector3(0.68, 0.53, 1.0)
	_add_rounded_box(body, Vector3(0.52, 0.15, 0.44), Vector3(0.0, 0.90, 0.0), trim)
	_add_pauldrons(body, Vector3(0.40, 1.44, 0.0), 1.12, spear_glow)
	# 双翼风行蓝披风
	var cape_p := Node3D.new()
	cape_p.name = "CapePivot"
	cape_p.position = Vector3(0.0, 1.44, 0.20)
	body.add_child(cape_p)
	_add_cape(cape_p, Vector3(1.14, 1.14, 1.26), cape_mat)
	# 狮盔白羽与刚毅面容
	_add_face(body, Vector3(0, 1.74, 0), Vector3(1.04, 1.04, 1.13), 2, hair)
	_add_sphere(body, 0.23, Vector3(0.0, 1.902, 0.022), silver_armor, Vector3(0.98, 0.79, 0.98))
	for side in [-1.0, 1.0]:
		_add_sphere(body, 0.099, Vector3(side * 0.173, 1.835, -0.033), silver_armor,
			Vector3(0.44, 1.10, 0.75)).rotation_degrees.z = side * 15
	_add_sphere(body, 0.076, Vector3(0, 1.920, -0.185), gold, Vector3(0.64, 1.04, 0.42))
	_add_profile(body, "feather", FEATHER, 0.035, Vector3(0.0, 2.02, 0.02), white_plume, Vector3(36, 0, -14)).scale = Vector3(1.2, 0.82, 1.0)

	# 冷晖银枪
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.44, 1.32, 0.0)
	body.add_child(weapon)
	_add_arm(weapon, Vector3(0.015, 0.06, 0.05), Vector3(0.025, -0.04, -0.21), 0.10, silver_armor)
	_add_sphere(weapon, 0.082, Vector3(0.025, -0.04, -0.21), dark)
	_add_arm(body, Vector3(-0.40, 1.36, 0), Vector3(-0.45, 1.08, -0.13), 0.105, silver_armor)
	var sp_mount := Node3D.new()
	sp_mount.rotation_degrees = Vector3(88, 0, 0)
	weapon.add_child(sp_mount)
	_add_cyl(sp_mount, 0.04, 0.04, 2.30, Vector3(0.0, 0.55, 0.0), silver_armor)
	_add_rounded_box(sp_mount, Vector3(0.24, 0.08, 0.12), Vector3(0.0, 1.66, 0.0), gold)
	_add_profile(sp_mount, "spearhead", LANCE_POINT, 0.06, Vector3(0.0, 1.69, 0.0), spear_glow)
	_add_cyl(sp_mount, 0.046, 0.108, 0.26, Vector3(0.0, 1.50, 0.0), white_plume, Vector3(12, 0, 0), 18)
	# 背负备枪
	for side in [-1.0, 1.0]:
		var spare := Node3D.new()
		spare.position = Vector3(side * 0.13, 1.32, 0.31)
		spare.rotation_degrees = Vector3(16, side * 18, -side * 27)
		body.add_child(spare)
		_add_cyl(spare, 0.037, 0.037, 1.62, Vector3.ZERO, steel, Vector3.ZERO, 16)
		_add_sphere(spare, 0.063, Vector3.UP * 0.76, gold, Vector3(0.85, 1.33, 0.85))
		_add_profile(spare, "spearhead", LANCE_POINT, 0.06, Vector3.UP * 0.80, spear_glow).scale = Vector3(0.81, 0.68, 0.92)


static func _build_zhangfei(body: Node3D, hair: Material, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var bronze := ArtMaterials.get_armor_scale_mat(Color(0.42, 0.14, 0.14) if is_red else Color(0.32, 0.22, 0.16), 0.75, 0.38)
	var tiger_fur := make_mat(Color("ac5344") if is_red else Color("bb7845"), 0.88, 0.04)
	var dark_skin := make_mat(Color(0.56, 0.36, 0.28), 0.62, 0.0)
	var tassel_mat := make_mat(Color(0.95, 0.24, 0.14), 0.5, 0.1, 0.3)

	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.24, 0.74, 0.0)
	body.add_child(l_leg)
	_add_cyl(l_leg, 0.18, 0.21, 0.74, Vector3(0.0, -0.37, 0.0), dark)
	_add_boot(l_leg, 0.184, 0.74, dark)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.24, 0.74, 0.0)
	body.add_child(r_leg)
	_add_cyl(r_leg, 0.18, 0.21, 0.74, Vector3(0.0, -0.37, 0.0), dark)
	_add_boot(r_leg, 0.184, 0.74, dark)
	_add_cyl(body, 0.46, 0.54, 1.06, Vector3(0.0, 1.12, 0.0), bronze)
	_add_profile(body, "cuirass", CHEST_PLATE, 0.16, Vector3(0.0, 1.38, -0.44), tiger_fur).scale = Vector3(0.94, 0.66, 1.0)
	for side in [-1.0, 1.0]:
		for stripe in 3:
			_add_profile(body, "tiger_stripe", [Vector2(-0.095, -0.018), Vector2(-0.06, 0.022),
				Vector2(0.017, 0.021), Vector2(0.116, -0.047), Vector2(0.025, -0.021)],
				0.012, Vector3(side * (0.27 + stripe * 0.025), 1.49 - stripe * 0.082, -0.522),
				hair, Vector3(0, 0, 180 if side < 0.0 else 0))
	_add_rounded_box(body, Vector3(0.72, 0.22, 0.56), Vector3(0.0, 0.92, 0.0), trim)
	_add_pauldrons(body, Vector3(0.54, 1.53, -0.03), 1.60, gold)
	_add_cyl(body, 0.18, 0.14, 0.40, Vector3(-0.57, 1.25, -0.03), dark_skin, Vector3(12, 0, 11), 18)
	# 豹头环眼燕颔虎须
	_add_face(body, Vector3(0, 1.88, 0), Vector3(1.46, 1.26, 1.46), 3, hair, 0.20)
	_add_sphere(body, 0.23, Vector3(0.0, 2.04, 0.062), hair, Vector3(1.16, 0.88, 0.98))
	_add_sphere(body, 0.095, Vector3(0.0, 2.215, 0.135), hair, Vector3(0.88, 0.96, 1.08))
	_add_profile(body, "tiger_headband", [Vector2(-0.226, -0.025), Vector2(0, 0.027),
		Vector2(0.226, -0.025), Vector2(0.20, 0.028), Vector2(0, 0.068), Vector2(-0.20, 0.028)],
		0.036, Vector3(0, 1.996, -0.173), tassel_mat)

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
	_add_cyl(weapon, 0.15, 0.13, 0.38, Vector3(0.0, -0.13, -0.09), dark_skin, Vector3(41, 0, -5), 18)
	var spear := Node3D.new()
	spear.rotation_degrees = Vector3(52, 24, -33)
	spear.position = Vector3(0.0, -0.16, -0.13)
	weapon.add_child(spear)
	_add_cyl(spear, 0.06, 0.06, 2.55, Vector3(0.0, 0.55, 0.0), bronze)
	_add_cyl(spear, 0.10, 0.14, 0.22, Vector3(0.0, 1.76, 0.0), tassel_mat)
	_add_profile(spear, "serpent_blade", [Vector2(-0.05, 0), Vector2(-0.10, 0.15),
		Vector2(-0.11, 0.29), Vector2(0.01, 0.48), Vector2(0.04, 0.63), Vector2(-0.03, 0.80),
		Vector2(0.13, 0.67), Vector2(0.15, 0.52), Vector2(0.02, 0.32), Vector2(0.04, 0.20), Vector2(0.06, 0)],
		0.064, Vector3(0.0, 1.82, 0.0), steel)


static func _build_zhugeliang(body: Node3D, hair: Material, gold: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var cyan_robe := make_mat(Color("73415e") if is_red else Color("355d8f"), 0.74, 0.06)
	var white_trim := make_mat(Color("e1cbd0") if is_red else Color("d4dedb"), 0.78, 0.04)
	var bagua_mat := make_mat(Color(1.0, 0.38, 0.42, 0.88) if is_red else Color(0.38, 0.86, 1.0, 0.88), 0.18, 0.35, 1.5, 0.88)

	_add_robe(body, Vector3(0, 0.07, 0.04), Vector3(0.48, 1.45, 0.39), cyan_robe)
	_add_profile(body, "robe_collar", ROBE_COLLAR, 0.054, Vector3(0.0, 1.36, -0.224), white_trim)
	_add_rounded_box(body, Vector3(0.48, 0.14, 0.40), Vector3(0.0, 0.95, 0.0), trim)
	# 宽袍大袖
	_add_arm(body, Vector3(-0.28, 1.37, 0.03), Vector3(-0.43, 0.99, -0.13), 0.153, cyan_robe)
	# 纶巾道冠与清雅面容
	_add_face(body, Vector3(0, 1.72, 0), Vector3(0.98, 1.09, 1.08), 4, hair, 0.13)
	_add_sphere(body, 0.205, Vector3(0.0, 1.92, 0.031), dark, Vector3(1.0, 0.84, 0.93))
	_add_profile(body, "strategist_cap", [Vector2(-0.275, 0.09), Vector2(-0.20, 0.14),
		Vector2(-0.095, 0.115), Vector2(0, 0.19), Vector2(0.095, 0.115), Vector2(0.20, 0.14),
		Vector2(0.275, 0.09), Vector2(0.15, 0.015), Vector2(0, -0.028), Vector2(-0.15, 0.015)],
		0.071, Vector3(0, 1.91, -0.14), dark)
	_add_sphere(body, 0.046, Vector3(0, 1.995, -0.183), gold, Vector3(0.74, 0.92, 0.36))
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
	_add_arm(weapon, Vector3(-0.06, 0.01, 0.07), Vector3(-0.015, -0.01, -0.18), 0.109, cyan_robe)
	_add_cyl(weapon, 0.045, 0.045, 0.38, Vector3(0.0, 0.0, -0.18), gold, Vector3(-90, 0, 0), 18)
	var fan := Node3D.new()
	fan.position.z = -0.32
	fan.rotation_degrees = Vector3(-27, -17, -26)
	weapon.add_child(fan)
	for angle in [-42.0, -28.0, -14.0, 0.0, 14.0, 28.0, 42.0]:
		var feather := _add_profile(fan, "feather", FEATHER, 0.035, Vector3(0.0, 0.0, -absf(angle) * 0.001), white_trim, Vector3(0, 0, angle))
		feather.scale.y = 1.1 - absf(angle) * 0.007


static func _build_huangzhong(body: Node3D, gold: Material, steel: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var armor_c := ArtMaterials.get_armor_scale_mat(Color(0.46, 0.14, 0.14) if is_red else Color(0.76, 0.38, 0.12), 0.38, 0.55)
	var cape_m := make_mat(Color(0.28, 0.08, 0.10) if is_red else Color(0.68, 0.16, 0.14), 0.65, 0.05)
	var white_hair := make_mat(Color(0.88, 0.90, 0.94), 0.72, 0.0)
	var cannon_glow := make_mat(Color(1.0, 0.36, 0.24) if is_red else Color(1.0, 0.68, 0.22), 0.20, 0.4, 1.5, 0.85)

	var l_leg := Node3D.new()
	l_leg.name = "LeftLeg"
	l_leg.position = Vector3(-0.20, 0.72, 0.0)
	body.add_child(l_leg)
	_add_cyl(l_leg, 0.14, 0.17, 0.72, Vector3(0.0, -0.36, 0.0), dark)
	_add_boot(l_leg, 0.151, 0.72, dark)
	_add_rounded_box(l_leg, Vector3(0.20, 0.24, 0.24), Vector3(0.0, -0.30, -0.02), gold)

	var r_leg := Node3D.new()
	r_leg.name = "RightLeg"
	r_leg.position = Vector3(0.20, 0.72, 0.0)
	body.add_child(r_leg)
	_add_cyl(r_leg, 0.14, 0.17, 0.72, Vector3(0.0, -0.36, 0.0), dark)
	_add_boot(r_leg, 0.151, 0.72, dark)
	_add_rounded_box(r_leg, Vector3(0.20, 0.24, 0.24), Vector3(0.0, -0.30, -0.02), gold)

	# 老将重铠与虎纹肩甲
	_add_cyl(body, 0.36, 0.48, 0.98, Vector3(0.0, 1.06, 0.0), armor_c)
	_add_profile(body, "cuirass", CHEST_PLATE, 0.16, Vector3(0.0, 1.24, -0.28), gold).scale = Vector3(0.68, 0.61, 1.0)
	_add_rounded_box(body, Vector3(0.56, 0.16, 0.52), Vector3(0.0, 0.90, 0.0), trim)
	_add_pauldrons(body, Vector3(0.43, 1.44, -0.03), 1.35, gold)

	var cape_p := Node3D.new()
	cape_p.name = "CapePivot"
	cape_p.position = Vector3(0.0, 1.44, 0.24)
	body.add_child(cape_p)
	_add_cape(cape_p, Vector3(0.86, 0.94, 1.02), cape_m)

	# 头部、白髯虎眉与金翎盔
	_add_face(body, Vector3(0, 1.76, 0), Vector3(1.09, 1.05, 1.14), 5, white_hair, 0.18)
	_add_sphere(body, 0.235, Vector3(0.0, 1.92, 0.034), gold, Vector3(1.04, 0.74, 0.98))
	_add_profile(body, "veteran_crest", FEATHER, 0.045, Vector3(0, 1.96, 0.016), cape_m,
		Vector3(31, 90, 0)).scale = Vector3(1.05, 0.62, 1.0)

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
	_add_arm(weapon, Vector3(-0.03, 0.12, 0.12), Vector3(0, -0.035, -0.20), 0.114, armor_c)
	_add_rounded_box(weapon, Vector3(0.22, 0.22, 1.12), Vector3(0.0, 0.0, -0.44), dark)
	_add_profile(weapon, "crossbow", CROSSBOW_LIMBS, 0.095, Vector3(0.0, 0.065, -0.87), gold, Vector3(-90, 0, 0))
	_add_rounded_box(weapon, Vector3(1.31, 0.025, 0.023), Vector3(0.0, 0.077, -1.02), steel)
	_add_cyl(weapon, 0.13, 0.15, 0.38, Vector3(0.0, 0.02, -0.96), dark, Vector3(90, 0, 0), 20)
	_add_torus(weapon, 0.087, 0.132, Vector3(0.0, 0.02, -1.14), gold, Vector3(90, 0, 0))
	_add_cyl(weapon, 0.074, 0.074, 0.023, Vector3(0.0, 0.02, -1.141), cannon_glow, Vector3(90, 0, 0), 20)
	_add_rounded_box(weapon, Vector3(0.14, 0.42, 0.38), Vector3(-0.92, 0.0, -0.10), steel)


static func _build_daqiao(body: Node3D, hair: Material, gold: Material, dark: Material, trim: Material, is_red: bool = false) -> void:
	var silk := make_mat(Color("a9526d") if is_red else Color("4ba9ac"), 0.58, 0.06)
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
	_add_robe(body, Vector3(0, 0.07, 0.035), Vector3(0.45, 1.43, 0.33), silk)
	_add_profile(body, "robe_collar", ROBE_COLLAR, 0.054, Vector3(0.0, 1.35, -0.185), gold).scale.x = 0.87
	_add_sphere(body, 0.057, Vector3(0, 1.29, -0.215), lantern_glow, Vector3(0.78, 1.0, 0.52))
	_add_rounded_box(body, Vector3(0.46, 0.12, 0.40), Vector3(0.0, 0.94, 0.0), trim)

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
	_add_face(body, Vector3(0, 1.72, 0), Vector3(0.94, 1.0, 1.03), 6, hair)
	_add_sphere(body, 0.215, Vector3(0, 1.79, 0.106), hair, Vector3(0.94, 0.98, 0.98))
	for side in [-1.0, 1.0]:
		_add_sphere(body, 0.102, Vector3(side * 0.123, 1.52, 0.122), hair,
			Vector3(0.72, 3.68, 0.78)).rotation_degrees.z = -side * 11
		_add_profile(body, "hairpin_petal", FEATHER, 0.030, Vector3(side * 0.129, 1.888, -0.075), gold,
			Vector3(0, -side * 20, -side * 42)).scale = Vector3(0.46, 0.30, 0.60)
		_add_sphere(body, 0.041, Vector3(side * 0.163, 1.936, -0.086), lantern_glow)
		_add_sphere(body, 0.023, Vector3(side * 0.189, 1.824, -0.026), gold)

	# 右手宿命青灯法杖
	var weapon := Node3D.new()
	weapon.name = "WeaponPivot"
	weapon.position = Vector3(0.46, 1.24, -0.10)
	body.add_child(weapon)
	_add_arm(weapon, Vector3(-0.18, 0.10, 0.06), Vector3(-0.01, 0.02, -0.275), 0.088, silk)
	_add_arm(body, Vector3(-0.23, 1.34, 0.01), Vector3(-0.36, 1.03, -0.11), 0.10, silk)
	_add_cyl(weapon, 0.04, 0.04, 2.25, Vector3(0.0, 0.42, -0.18), gold, Vector3(14, 0, 0))
	var lantern_pos := Vector3(0.0, 1.67, -0.52)
	_add_cyl(weapon, 0.20, 0.17, 0.30, lantern_pos, lantern_glow, Vector3.ZERO, 18)
	_add_cyl(weapon, 0.077, 0.25, 0.16, lantern_pos + Vector3.UP * 0.21, gold, Vector3.ZERO, 18)
	_add_cyl(weapon, 0.19, 0.095, 0.10, lantern_pos + Vector3.DOWN * 0.17, gold, Vector3.ZERO, 18)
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
	var enamel := make_mat(col.lightened(0.14), 0.61, 0.16)
	var lacquer := make_mat(Color("352f2c"), 0.84, 0.04)
	var bronze := make_mat(Color("c29a5d"), 0.64, 0.38)
	var steel := make_mat(Color("b3c4c0"), 0.49, 0.46)
	if kind == "melee" or kind == "ranged":
		for side in [-1.0, 1.0]:
			_add_cyl(body, 0.096, 0.11, 0.27, Vector3(side * 0.14, 0.138, -0.028), lacquer, Vector3(7, 0, 0), 10)

	match kind:
		"siege":
			_add_box(body, Vector3(0.91, 0.24, 1.45), Vector3(0.0, 0.43, 0.05), lacquer)
			_add_sphere(body, 0.57, Vector3(0.0, 0.62, 0.13), enamel, Vector3(1.0, 0.66, 1.29))
			_add_cyl(body, 0.19, 0.16, 1.10, Vector3(0.0, 0.89, -0.43), bronze, Vector3(-76, 0, 0), 10)
			_add_torus(body, 0.116, 0.203, Vector3(0.0, 1.032, -1.016), bronze, Vector3(-76, 0, 0))
			_add_cyl(body, 0.123, 0.123, 0.024, Vector3(0.0, 1.027, -0.988), lacquer, Vector3(-76, 0, 0), 10)
			for x in [-0.56, 0.56]:
				_add_box(body, Vector3(0.12, 0.15, 1.23), Vector3(x * 0.77, 0.49, 0.10), bronze)
				for z in [-0.47, 0.52]:
					_add_cyl(body, 0.30, 0.30, 0.15, Vector3(x, 0.31, z), lacquer, Vector3(0, 0, 90), 12)
					_add_torus(body, 0.19, 0.28, Vector3(x * 1.12, 0.31, z), bronze, Vector3(0, 0, 90))
					_add_cyl(body, 0.09, 0.09, 0.17, Vector3(x * 1.13, 0.31, z), lacquer, Vector3(0, 0, 90), 8)
		"super":
			for x in [-0.19, 0.19]:
				_add_cyl(body, 0.15, 0.16, 0.54, Vector3(x, 0.27, 0.0), lacquer, Vector3.ZERO, 10)
			_add_cyl(body, 0.39, 0.45, 0.89, Vector3(0.0, 0.92, 0.0), armor, Vector3.ZERO, 12)
			_add_pauldrons(body, Vector3(0.41, 1.29, -0.06), 1.40, bronze)
			_add_sphere(body, 0.242, Vector3(0.0, 1.52, 0.012), bronze, Vector3(0.93, 0.81, 0.94))
			_add_sphere(body, 0.139, Vector3(0.0, 1.47, -0.151), lacquer, Vector3(1.14, 0.27, 0.50))
			_add_profile(body, "feather", FEATHER, 0.035, Vector3(0.0, 1.64, 0.0), enamel, Vector3(45, 90, 0)).scale = Vector3(1.2, 0.62, 1.0)
			_add_profile(body, "kite_shield", KITE_SHIELD, 0.095, Vector3(-0.34, 0.84, -0.51), bronze, Vector3(34, 13, 0)).scale = Vector3(1.12, 1.38, 1.0)
			_add_profile(body, "kite_shield", KITE_SHIELD, 0.095, Vector3(-0.352, 0.875, -0.56), enamel, Vector3(34, 13, 0)).scale = Vector3(0.92, 1.12, 0.40)
			_add_arm(body, Vector3(0.42, 1.16, 0.01), Vector3(0.53, 0.83, -0.21), 0.13, armor)
			_add_cyl(body, 0.05, 0.05, 1.49, Vector3(0.52, 0.72, -0.11), lacquer, Vector3(-44, 0, 0), 8)
			_add_profile(body, "minion_halberd", [Vector2(-0.19, -0.08), Vector2(-0.17, 0.18), Vector2(-0.04, 0.35),
				Vector2(0.03, 0.46), Vector2(0.08, 0.22), Vector2(0.29, 0.12), Vector2(0.19, -0.10), Vector2(0.04, -0.02)],
				0.057, Vector3(0.52, 1.20, -0.59), steel, Vector3(-44, 0, 0))
		"ranged":
			_add_cyl(body, 0.19, 0.24, 0.66, Vector3(0.0, 0.56, 0.0), armor, Vector3.ZERO, 10)
			_add_sphere(body, 0.23, Vector3(0.0, 1.016, 0.012), enamel, Vector3(0.85, 0.80, 0.91))
			_add_sphere(body, 0.145, Vector3(0.0, 0.934, -0.127), lacquer, Vector3(1.0, 0.58, 0.53))
			for side in [-1.0, 1.0]:
				_add_arm(body, Vector3(side * 0.18, 0.80, 0.01), Vector3(side * 0.10, 0.68, -0.36), 0.085, armor)
			_add_box(body, Vector3(0.13, 0.11, 0.70), Vector3(0.0, 0.69, -0.29), lacquer)
			_add_profile(body, "crossbow", CROSSBOW_LIMBS, 0.095, Vector3(0.0, 0.73, -0.56), bronze, Vector3(-82, 0, 0)).scale = Vector3(0.76, 0.74, 0.69)
			_add_box(body, Vector3(0.99, 0.023, 0.026), Vector3(0.0, 0.75, -0.66), steel)
		_:
			_add_cyl(body, 0.26, 0.32, 0.69, Vector3(0.0, 0.55, 0.0), armor, Vector3.ZERO, 10)
			_add_sphere(body, 0.238, Vector3(0.0, 1.021, 0.012), bronze, Vector3(0.96, 0.83, 0.94))
			_add_sphere(body, 0.144, Vector3(0.0, 0.968, -0.151), lacquer, Vector3(1.04, 0.30, 0.46))
			_add_sphere(body, 0.091, Vector3(0.0, 1.21, 0.036), enamel, Vector3(0.67, 1.45, 0.89))
			_add_profile(body, "kite_shield", KITE_SHIELD, 0.095, Vector3(-0.32, 0.68, -0.39), bronze, Vector3(37, 16, 0))
			_add_profile(body, "kite_shield", KITE_SHIELD, 0.095, Vector3(-0.335, 0.717, -0.432), enamel, Vector3(37, 16, 0)).scale = Vector3(0.79, 0.78, 0.40)
			_add_sphere(body, 0.078, Vector3(-0.34, 0.73, -0.456), bronze, Vector3(1.0, 1.0, 0.60))
			_add_arm(body, Vector3(0.23, 0.79, 0.015), Vector3(0.29, 0.65, -0.26), 0.092, armor)
			_add_cyl(body, 0.05, 0.05, 0.21, Vector3(0.29, 0.64, -0.25), lacquer, Vector3(-70, 0, 0), 8)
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

	_bake_node_parts(body, "jbake_%s" % kind, [], true)
	return root


static func _add_gem(parent: Node3D, pos: Vector3, radius: float, height: float, mat: Material, rotation: Vector3) -> void:
	var gem := Node3D.new()
	gem.position = pos
	gem.rotation_degrees = rotation
	parent.add_child(gem)
	_add_cyl(gem, 0.0, radius, height * 0.63, Vector3.UP * height * 0.315, mat, Vector3.ZERO, 5)
	_add_cyl(gem, radius, 0.025, height * 0.37, Vector3.DOWN * height * 0.185, mat, Vector3.ZERO, 5)


static func _build_stone_guardian(body: Node3D) -> void:
	var slate := make_mat(Color("374c58"), 0.90, 0.06)
	var ridge := make_mat(Color("607987"), 0.76, 0.10)
	var quartz := make_mat(Color("4a95a7"), 0.45, 0.21, 0.16)
	var jade := make_mat(Color("77cade"), 0.33, 0.16, 0.41)
	_add_sphere(body, 0.61, Vector3(0.0, 1.03, 0.03), slate, Vector3(1.03, 0.94, 0.83))
	_add_profile(body, "stone_plate", STONE_PLATE, 0.40, Vector3(0.0, 1.08, -0.33),
		ridge, Vector3(13, 0, 12)).scale = Vector3(1.21, 1.05, 1.0)
	_add_profile(body, "stone_plate", STONE_PLATE, 0.40, Vector3(0.0, 1.60, -0.21),
		slate, Vector3(-15, 0, -9)).scale = Vector3(0.72, 0.61, 1.10)
	_add_gem(body, Vector3(0.0, 1.27, -0.57), 0.20, 0.52, jade, Vector3(26, 0, -9))
	_add_gem(body, Vector3(0.0, 1.64, 0.26), 0.18, 0.63, jade, Vector3(29, -15, -9))
	for side in [-1.0, 1.0]:
		_add_sphere(body, 0.046, Vector3(side * 0.112, 1.64, -0.434), jade, Vector3(1.34, 0.37, 0.50))
		_add_profile(body, "stone_plate", STONE_PLATE, 0.40, Vector3(side * 0.33, 0.34, -0.10),
			slate, Vector3(9, side * -15, side * -11)).scale = Vector3(0.70, 0.78, 1.33)
		_add_profile(body, "stone_plate", STONE_PLATE, 0.40, Vector3(side * 0.62, 1.33, -0.03),
			ridge, Vector3(62, side * 20, side * 29)).scale = Vector3(1.13, 1.0, 1.23)
		_add_profile(body, "stone_plate", STONE_PLATE, 0.40, Vector3(side * 0.84, 0.82, -0.37),
			slate, Vector3(31, side * 21, side * 15)).scale = Vector3(0.88, 1.06, 1.41)
		_add_profile(body, "stone_plate", STONE_PLATE, 0.40, Vector3(side * 0.89, 0.76, -0.58),
			ridge, Vector3(32, side * 21, side * 26)).scale = Vector3(0.74, 0.73, 0.52)
		_add_gem(body, Vector3(side * 0.70, 1.55, 0.07), 0.16, 0.67, jade, Vector3(5, 12, -side * 24))
		_add_gem(body, Vector3(side * 0.88, 1.42, 0.13), 0.11, 0.49, quartz, Vector3(26, 9, -side * 36))


static func _add_root_branch(parent: Node3D, key: String, sections: Array[Vector4],
		side: float, material: Material) -> void:
	const SIDES := 10
	var mesh: ArrayMesh = _mesh_cache.get(key)
	if mesh == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for row in sections.size():
			var section := sections[row]
			var before := sections[maxi(row - 1, 0)]
			var after := sections[mini(row + 1, sections.size() - 1)]
			var tangent := Vector3(after.x - before.x, after.y - before.y, after.z - before.z).normalized()
			var axis := Vector3.FORWARD.cross(tangent).normalized()
			var cross_axis := tangent.cross(axis)
			for index in SIDES:
				var angle := TAU * float(index) / SIDES
				var radius := section.w * (1.0 + cos(3.0 * angle + row * 0.21) * 0.12)
				var rim := axis * cos(angle) + cross_axis * sin(angle)
				surface.add_vertex(Vector3(section.x, section.y, section.z) + rim * radius)
		for row in sections.size() - 1:
			for index in SIDES:
				var a := row * SIDES + index
				var b := row * SIDES + (index + 1) % SIDES
				for vertex in [a, b + SIDES, b, a, a + SIDES, b + SIDES]:
					surface.add_index(vertex)
		surface.generate_normals()
		mesh = surface.commit()
		_mesh_cache[key] = mesh
	var branch := MeshInstance3D.new()
	branch.mesh = mesh
	branch.material_override = material
	branch.scale.x = side
	parent.add_child(branch)


static func _build_thorn_guardian(body: Node3D) -> void:
	var bark := make_mat(Color("583930"), 0.94, 0.0)
	var thorn := make_mat(Color("885141"), 0.87, 0.02)
	var ember := make_mat(Color("ea8a51"), 0.51, 0.08, 0.62)
	var shoulder: Array[Vector4] = [
		Vector4(0.18, 0.85, -0.03, 0.16), Vector4(0.49, 1.02, -0.06, 0.30),
		Vector4(0.69, 1.23, -0.01, 0.29), Vector4(0.82, 1.46, 0.08, 0.21),
		Vector4(0.92, 1.69, 0.18, 0.13), Vector4(0.95, 1.91, 0.25, 0.072),
		Vector4(0.91, 2.10, 0.34, 0.034), Vector4(0.82, 2.29, 0.42, 0.006),
	]
	var upper_fork: Array[Vector4] = [
		Vector4(0.61, 1.25, 0.07, 0.16), Vector4(0.76, 1.42, 0.20, 0.15),
		Vector4(1.00, 1.57, 0.31, 0.11), Vector4(1.18, 1.72, 0.35, 0.058),
		Vector4(1.25, 1.92, 0.33, 0.008),
	]
	var limb: Array[Vector4] = [
		Vector4(0.54, 1.13, -0.02, 0.19), Vector4(0.74, 1.00, -0.15, 0.24),
		Vector4(0.88, 0.80, -0.32, 0.23), Vector4(0.91, 0.58, -0.47, 0.21),
		Vector4(0.88, 0.45, -0.58, 0.149), Vector4(0.84, 0.40, -0.61, 0.041),
	]
	_add_sphere(body, 0.62, Vector3(0.0, 0.94, 0.07), bark, Vector3(0.96, 1.01, 0.86))
	_add_sphere(body, 0.35, Vector3(0.0, 1.54, -0.26), bark, Vector3(0.84, 0.72, 0.80))
	_add_sphere(body, 0.27, Vector3(0, 1.21, -0.41), thorn, Vector3(0.93, 1.05, 0.61))
	_add_gem(body, Vector3(0, 1.24, -0.56), 0.144, 0.46, ember, Vector3(32, 0, 0))
	for side in [-1.0, 1.0]:
		_add_sphere(body, 0.064, Vector3(side * 0.112, 1.59, -0.514), ember,
			Vector3(1.14, 0.38, 0.45)).rotation_degrees.z = side * 18
		_add_sphere(body, 0.31, Vector3(side * 0.35, 0.29, -0.12), bark, Vector3(0.87, 0.94, 1.28))
		_add_root_branch(body, "thorn_shoulder", shoulder, side, thorn)
		_add_root_branch(body, "thorn_fork", upper_fork, side, bark)
		_add_root_branch(body, "thorn_limb", limb, side, thorn)
		_add_gem(body, Vector3(side * 0.56, 1.44, 0.24), 0.118, 0.45, ember, Vector3(33, 0, -side * 33))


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
	var cache_key := "tower_%d_%d" % [team, tier]
	if _tower_cache.has(cache_key):
		return (_tower_cache[cache_key] as PackedScene).instantiate() as Node3D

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
		_bake_node_parts(ring, "tbake_ring_%d" % team, [], false)
		_bake_node_parts(root, "tbake_struct_%d_%d" % [team, tier], ["CrystalCore", "CrystalRing"], true)
		_set_tower_owner_rec(root, root)
		var packed_c := PackedScene.new()
		if packed_c.pack(root) == OK:
			_tower_cache[cache_key] = packed_c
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
	core.set_meta("no_shadow", true)
	for cm in core.get_children():
		if cm is MeshInstance3D:
			(cm as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bake_node_parts(root, "tbake_struct_%d_%d" % [team, tier], ["CrystalCore", "CrystalRing"], true)
	_set_tower_owner_rec(root, root)
	var packed_t := PackedScene.new()
	if packed_t.pack(root) == OK:
		_tower_cache[cache_key] = packed_t

	return root


static func _set_tower_owner_rec(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_set_tower_owner_rec(c, owner_node)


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
