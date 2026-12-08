class_name SkillVFX
extends RefCounted


static var _torus_mesh: TorusMesh = null
static var _cyl_mesh: CylinderMesh = null
static var _sphere_mesh: SphereMesh = null


static func _get_torus() -> TorusMesh:
	if _torus_mesh == null:
		_torus_mesh = TorusMesh.new()
		_torus_mesh.inner_radius = 0.82
		_torus_mesh.outer_radius = 1.0
		_torus_mesh.rings = 28
		_torus_mesh.ring_segments = 6
	return _torus_mesh


static func _get_cyl() -> CylinderMesh:
	if _cyl_mesh == null:
		_cyl_mesh = CylinderMesh.new()
		_cyl_mesh.top_radius = 1.0
		_cyl_mesh.bottom_radius = 1.0
		_cyl_mesh.height = 1.0
		_cyl_mesh.radial_segments = 24
	return _cyl_mesh


static func _get_sphere() -> SphereMesh:
	if _sphere_mesh == null:
		_sphere_mesh = SphereMesh.new()
		_sphere_mesh.radius = 1.0
		_sphere_mesh.height = 2.0
		_sphere_mesh.radial_segments = 14
		_sphere_mesh.rings = 8
	return _sphere_mesh


static func _make_fx_mat(col: Color, alpha: float = 0.82, emission: float = 1.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = emission
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func spawn_ring(arena: Node3D, pos: Vector3, max_radius: float, col: Color, duration: float = 0.35, start_radius: float = 0.4) -> void:
	if arena == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _get_torus()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _make_fx_mat(col, 0.88, 2.0)
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.16, pos.z)
	mi.scale = Vector3(start_radius, 1.0, start_radius)
	arena.add_child(mi)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(max_radius, 1.0, max_radius), duration).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


static func spawn_aoe_flash(arena: Node3D, pos: Vector3, radius: float, col: Color, duration: float = 0.34) -> void:
	if arena == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _get_cyl()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _make_fx_mat(col, 0.48, 1.6)
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.14, pos.z)
	mi.scale = Vector3(radius * 0.35, 0.12, radius * 0.35)
	arena.add_child(mi)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 0.12, radius), duration * 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


static func spawn_slash_arc(arena: Node3D, pos: Vector3, dir: Vector3, length: float, width: float, col: Color, duration: float = 0.24) -> void:
	if arena == null:
		return
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	if d.length_squared() < 0.01:
		d = Vector3(0.0, 0.0, -1.0)
	var holder := Node3D.new()
	holder.position = Vector3(pos.x, 1.05, pos.z) + d * (length * 0.25)
	holder.rotation.y = atan2(-d.x, -d.z)
	arena.add_child(holder)

	var mat := _make_fx_mat(col, 0.90, 2.2)
	var segs := 7
	for i in segs:
		var t := (float(i) / float(segs - 1) - 0.5) * 1.4
		var blade := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(width * 0.34, 0.16, length * 0.42)
		blade.mesh = box
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blade.material_override = mat
		var ang := t * 0.85
		blade.position = Vector3(sin(ang) * length * 0.45, 0.0, -cos(ang) * length * 0.45)
		blade.rotation.y = -ang
		holder.add_child(blade)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "scale", Vector3(1.25, 0.5, 1.25), duration).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(holder.queue_free)


static func spawn_beam(arena: Node3D, from_pos: Vector3, to_pos: Vector3, width: float, col: Color, duration: float = 0.22) -> void:
	if arena == null:
		return
	var diff := to_pos - from_pos
	var dist := diff.length()
	if dist < 0.05:
		return
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = width
	cyl.bottom_radius = width
	cyl.height = dist
	mi.mesh = cyl
	var mat := _make_fx_mat(col, 0.92, 2.4)
	mi.material_override = mat
	mi.position = (from_pos + to_pos) * 0.5
	arena.add_child(mi)
	var up_vec := Vector3.UP if absf((diff / dist).dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
	mi.look_at(to_pos, up_vec)
	mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(mi, "scale", Vector3(0.2, 1.0, 0.2), duration)
	tw.chain().tween_callback(mi.queue_free)


static func spawn_pillar(arena: Node3D, pos: Vector3, radius: float, height: float, col: Color, duration: float = 0.42) -> void:
	if arena == null:
		return
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.35
	cyl.bottom_radius = radius
	cyl.height = height
	mi.mesh = cyl
	var mat := _make_fx_mat(col, 0.78, 2.2)
	mi.material_override = mat
	mi.position = Vector3(pos.x, height * 0.5, pos.z)
	arena.add_child(mi)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.35, 1.45, 1.35), duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


static func spawn_burst_orb(arena: Node3D, pos: Vector3, radius: float, col: Color, duration: float = 0.34) -> void:
	if arena == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _get_sphere()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _make_fx_mat(col, 0.82, 2.3)
	mi.material_override = mat
	mi.position = Vector3(pos.x, 1.1, pos.z)
	mi.scale = Vector3.ONE * (radius * 0.3)
	arena.add_child(mi)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * (radius * 1.45), duration).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)
