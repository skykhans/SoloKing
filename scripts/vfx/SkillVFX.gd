class_name SkillVFX
extends RefCounted


static func _make_fx_mat(col: Color, alpha: float = 0.78, emission: float = 1.6) -> StandardMaterial3D:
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
	var torus := TorusMesh.new()
	torus.inner_radius = 0.80
	torus.outer_radius = 1.0
	torus.rings = 28
	torus.ring_segments = 6
	mi.mesh = torus
	var mat := _make_fx_mat(col, 0.85, 1.8)
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.14, pos.z)
	mi.scale = Vector3(start_radius, 1.0, start_radius)
	arena.add_child(mi)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(max_radius, 1.0, max_radius), duration).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


static func spawn_aoe_flash(arena: Node3D, pos: Vector3, radius: float, col: Color, duration: float = 0.32) -> void:
	if arena == null:
		return
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.12
	cyl.radial_segments = 24
	mi.mesh = cyl
	var mat := _make_fx_mat(col, 0.45, 1.4)
	mi.material_override = mat
	mi.position = Vector3(pos.x, 0.12, pos.z)
	mi.scale = Vector3(0.4, 1.0, 0.4)
	arena.add_child(mi)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.0, 1.0, 1.0), duration * 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


static func spawn_slash_arc(arena: Node3D, pos: Vector3, dir: Vector3, length: float, width: float, col: Color, duration: float = 0.22) -> void:
	if arena == null:
		return
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, 0.22, length)
	mi.mesh = box
	var mat := _make_fx_mat(col, 0.85, 2.0)
	mi.material_override = mat
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	if d.length_squared() < 0.01:
		d = Vector3(0.0, 0.0, -1.0)
	mi.position = Vector3(pos.x, 1.0, pos.z) + d * (length * 0.5)
	mi.rotation.y = atan2(-d.x, -d.z)
	arena.add_child(mi)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.25, 0.4, 1.15), duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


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
	var mat := _make_fx_mat(col, 0.90, 2.2)
	mi.material_override = mat
	mi.position = (from_pos + to_pos) * 0.5
	arena.add_child(mi)
	mi.look_at(to_pos, Vector3.UP)
	mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(mi, "scale", Vector3(0.2, 1.0, 0.2), duration)
	tw.chain().tween_callback(mi.queue_free)


static func spawn_pillar(arena: Node3D, pos: Vector3, radius: float, height: float, col: Color, duration: float = 0.40) -> void:
	if arena == null:
		return
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.5
	cyl.bottom_radius = radius
	cyl.height = height
	mi.mesh = cyl
	var mat := _make_fx_mat(col, 0.75, 2.0)
	mi.material_override = mat
	mi.position = Vector3(pos.x, height * 0.5, pos.z)
	arena.add_child(mi)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.3, 1.4, 1.3), duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)


static func spawn_burst_orb(arena: Node3D, pos: Vector3, radius: float, col: Color, duration: float = 0.30) -> void:
	if arena == null:
		return
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	mi.mesh = s
	var mat := _make_fx_mat(col, 0.78, 2.2)
	mi.material_override = mat
	mi.position = Vector3(pos.x, 1.1, pos.z)
	mi.scale = Vector3.ONE * 0.3
	arena.add_child(mi)

	var tw := arena.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * 1.4, duration).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(mi.queue_free)
