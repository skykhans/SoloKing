class_name SkillVFX
extends RefCounted


static var _torus_mesh: TorusMesh = null
static var _sphere_mesh: SphereMesh = null
static var _beam_mesh: CylinderMesh = null
static var _pillar_mesh: CylinderMesh = null
static var _slash_mesh: ArrayMesh
static var _impact_mesh: QuadMesh
static var _impact_shader: Shader
static var _aoe_mesh: PlaneMesh
static var _aoe_shader: Shader


static func _acquire_fx(arena: Node3D, kind: String, mesh: Mesh, make_shader: bool = false, shader: Shader = null) -> MeshInstance3D:
	var pools: Dictionary = arena.get_meta("_vfx_pools") if arena.has_meta("_vfx_pools") else {}
	var list: Array = pools.get(kind, [])
	while not list.is_empty():
		var cached: Variant = list.pop_back()
		if cached is MeshInstance3D and is_instance_valid(cached):
			var mi_c := cached as MeshInstance3D
			mi_c.visible = true
			mi_c.rotation = Vector3.ZERO
			mi_c.scale = Vector3.ONE
			return mi_c
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if make_shader and shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = shader
		mi.material_override = smat
	else:
		mi.material_override = StandardMaterial3D.new()
	arena.add_child(mi)
	return mi


static func _release_fx(arena: Node3D, kind: String, mi: MeshInstance3D) -> void:
	if not is_instance_valid(mi):
		return
	if not is_instance_valid(arena):
		mi.queue_free()
		return
	var pools: Dictionary = arena.get_meta("_vfx_pools") if arena.has_meta("_vfx_pools") else {}
	var list: Array = pools.get(kind, [])
	if list.size() >= 24:
		mi.queue_free()
		return
	mi.visible = false
	list.append(mi)
	pools[kind] = list
	arena.set_meta("_vfx_pools", pools)


static func _prep_fx_mat(mat: StandardMaterial3D, col: Color, alpha: float = 0.82, emission: float = 1.8, vertex_color: bool = false) -> StandardMaterial3D:
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = vertex_color
	mat.emission_enabled = emission > 0.0
	if emission > 0.0:
		mat.emission = col
		mat.emission_energy_multiplier = emission
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func _get_torus() -> TorusMesh:
	if _torus_mesh == null:
		_torus_mesh = TorusMesh.new()
		_torus_mesh.inner_radius = 0.82
		_torus_mesh.outer_radius = 1.0
		_torus_mesh.rings = 28
		_torus_mesh.ring_segments = 6
	return _torus_mesh


static func _get_sphere() -> SphereMesh:
	if _sphere_mesh == null:
		_sphere_mesh = SphereMesh.new()
		_sphere_mesh.radius = 1.0
		_sphere_mesh.height = 2.0
		_sphere_mesh.radial_segments = 14
		_sphere_mesh.rings = 8
	return _sphere_mesh


static func _get_beam_mesh() -> CylinderMesh:
	if _beam_mesh == null:
		_beam_mesh = CylinderMesh.new()
		_beam_mesh.top_radius = 1.0
		_beam_mesh.bottom_radius = 1.0
		_beam_mesh.height = 1.0
		_beam_mesh.radial_segments = 8
		_beam_mesh.rings = 0
	return _beam_mesh


static func _get_pillar_mesh() -> CylinderMesh:
	if _pillar_mesh == null:
		_pillar_mesh = CylinderMesh.new()
		_pillar_mesh.top_radius = 0.35
		_pillar_mesh.bottom_radius = 1.0
		_pillar_mesh.height = 1.0
		_pillar_mesh.radial_segments = 10
		_pillar_mesh.rings = 0
	return _pillar_mesh


static func _make_fx_mat(col: Color, alpha: float = 0.82, emission: float = 1.8, vertex_color: bool = false) -> StandardMaterial3D:
	return _prep_fx_mat(StandardMaterial3D.new(), col, alpha, emission, vertex_color)


static func spawn_ring(arena: Node3D, pos: Vector3, max_radius: float, col: Color, duration: float = 0.35, start_radius: float = 0.4) -> void:
	if arena == null:
		return
	var mi := _acquire_fx(arena, "ring", _get_torus())
	var mat := _prep_fx_mat(mi.material_override as StandardMaterial3D, col, 0.88, 2.0)
	mi.position = Vector3(pos.x, 0.16, pos.z)
	mi.scale = Vector3(start_radius, 1.0, start_radius)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(max_radius, 1.0, max_radius), duration).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(func(): _release_fx(arena, "ring", mi))


static func _get_aoe_shader() -> Shader:
	if _aoe_mesh == null:
		_aoe_mesh = PlaneMesh.new()
		_aoe_shader = Shader.new()
		_aoe_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color;
uniform float opacity = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float grain = 0.72 + 0.28 * sin(39.0 * r + 4.0 * sin(9.0 * angle));
	float rim = smoothstep(0.78, 0.91, r) * (1.0 - smoothstep(0.94, 1.0, r));
	float wake = smoothstep(0.40, 0.77, r) * (1.0 - smoothstep(0.78, 0.88, r));
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.94, 0.82), 0.43 * rim);
	ALPHA = opacity * (0.82 * rim + 0.34 * wake * grain + 0.08 * (1.0 - smoothstep(0.0, 0.85, r)));
}
"""
	return _aoe_shader


static func _get_slash_mesh() -> ArrayMesh:
	if _slash_mesh == null:
		const EDGE_LAYERS := [Vector3(0.0, 0.49, 0.0), Vector3(0.62, 0.76, 0.63),
			Vector3(0.87, 1.0, 1.0), Vector3(0.96, 1.0, 0.94), Vector3(1.0, 1.0, 0.0)]
		const SEGMENTS := 30
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(SEGMENTS + 1):
			var fraction := float(i) / SEGMENTS
			var angle := lerpf(-1.10, 1.10, fraction)
			var arc := Vector3(sin(angle), 0.0, -cos(angle))
			var taper := sin(PI * fraction)
			for layer in EDGE_LAYERS:
				var extent: float = 1.0 - 0.40 * taper * (1.0 - layer.x)
				surface.set_color(Color(layer.y, layer.y, layer.y, layer.z * taper))
				surface.add_vertex(arc * extent + Vector3.UP * (fraction - 0.5) * 0.64)
		for i in SEGMENTS:
			for layer in range(EDGE_LAYERS.size() - 1):
				var a := i * EDGE_LAYERS.size() + layer
				var b := a + EDGE_LAYERS.size()
				for index in [a, b, a + 1, a + 1, b, b + 1]:
					surface.add_index(index)
		_slash_mesh = surface.commit()
	return _slash_mesh


static func _get_impact_shader() -> Shader:
	if _impact_mesh == null:
		_impact_mesh = QuadMesh.new()
		_impact_mesh.size = Vector2(2.0, 2.0)
		_impact_shader = Shader.new()
		_impact_shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color;
uniform vec3 hit_direction;
uniform float progress = 0.0;
uniform bool magic;
uniform bool critical;
varying vec2 screen_direction;

void vertex() {
	vec3 projected = mat3(VIEW_MATRIX) * hit_direction;
	screen_direction = vec2(projected.x, -projected.y);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz),
		INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz),
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]);
	VERTEX.z += 0.55;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 axis = normalize(screen_direction + vec2(0.001, 0.0));
	vec2 slash = vec2(dot(p, axis), dot(p, vec2(-axis.y, axis.x)));
	float distance_to_center = length(p);
	float flare = 1.0 - smoothstep(0.06, 0.66, progress);
	float center = (1.0 - smoothstep(0.025, 0.17, distance_to_center)) * flare;
	float blade = 1.0 - smoothstep(0.04, 0.12, abs(slash.y) + 0.16 * abs(slash.x));
	blade *= (1.0 - smoothstep(0.48, 0.69, abs(slash.x))) * flare;
	float glow = (1.0 - smoothstep(0.04, 0.39, distance_to_center)) * flare;
	float edge = mix(0.25, 0.80, progress);
	float angle = atan(slash.y, slash.x);
	float segments = smoothstep(-0.42, 0.48, cos(3.0 * angle + progress * 2.3));
	float halo = (1.0 - smoothstep(0.015, 0.061, abs(distance_to_center - edge))) * segments;
	halo *= magic || critical ? 0.63 : 0.0;
	float rays = 0.0;
	for (int i = 0; i < 6; i++) {
		float heading = float(i) * 1.0472 + 0.21;
		vec2 spark_axis = vec2(cos(heading), sin(heading));
		vec2 position = slash - spark_axis * (edge * (0.87 + 0.13 * cos(float(i) * 2.4)));
		float lengthwise = dot(position, spark_axis);
		float crosswise = dot(position, vec2(-spark_axis.y, spark_axis.x));
		float shard = abs(lengthwise) * 5.0 + abs(crosswise) * 19.0;
		rays = max(rays, 1.0 - smoothstep(0.35, 0.90, shard));
	}
	float hot = max(center, max(blade * (magic ? 0.42 : 0.84), rays * 0.74));
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.94, 0.79), hot * 0.75);
	ALPHA = max(hot, max(halo, glow * 0.43)) * (1.0 - smoothstep(0.24, 1.0, progress));
}
"""
	return _impact_shader


static func warmup(arena: Node3D, focus_pos: Vector3 = Vector3.ZERO) -> void:
	if arena == null:
		return
	var sh_aoe := _get_aoe_shader()
	var sh_imp := _get_impact_shader()
	var specs := [
		["ring", _get_torus(), false, null],
		["orb", _get_sphere(), false, null],
		["beam", _get_beam_mesh(), false, null],
		["pillar", _get_pillar_mesh(), false, null],
		["slash", _get_slash_mesh(), false, null],
		["aoe", _aoe_mesh, true, sh_aoe],
		["impact", _impact_mesh, true, sh_imp],
	]
	var warm_nodes: Array[Dictionary] = []
	for sp in specs:
		var mi := _acquire_fx(arena, String(sp[0]), sp[1], bool(sp[2]), sp[3])
		mi.position = focus_pos + Vector3(0.0, 0.5, 0.0)
		mi.scale = Vector3.ONE * 0.001
		if mi.material_override is ShaderMaterial:
			var sm := mi.material_override as ShaderMaterial
			if String(sp[0]) == "aoe":
				sm.set_shader_parameter("opacity", 0.0)
			else:
				sm.set_shader_parameter("progress", 1.0)
		elif mi.material_override is StandardMaterial3D:
			var stm := mi.material_override as StandardMaterial3D
			_prep_fx_mat(stm, Color.WHITE, 0.005, 1.8, String(sp[0]) == "slash")
		warm_nodes.append({"kind": String(sp[0]), "mi": mi})
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		for w in warm_nodes:
			_release_fx(arena, w["kind"], w["mi"])
		return
	arena.get_tree().create_timer(0.05, false).timeout.connect(func():
		if is_instance_valid(arena):
			for w in warm_nodes:
				_release_fx(arena, w["kind"], w["mi"])
	)


static func spawn_aoe_flash(arena: Node3D, pos: Vector3, radius: float, col: Color, duration: float = 0.34) -> void:
	if arena == null:
		return
	var sh := _get_aoe_shader()
	var mi := _acquire_fx(arena, "aoe", _aoe_mesh, true, sh)
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter("tint", col)
	mat.set_shader_parameter("opacity", 1.0)
	mi.position = Vector3(pos.x, 0.14, pos.z)
	mi.scale = Vector3(radius * 0.35, 1.0, radius * 0.35)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius, 1.0, radius), duration * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(opacity: float) -> void: mat.set_shader_parameter("opacity", opacity), 1.0, 0.0, duration)
	tw.chain().tween_callback(func(): _release_fx(arena, "aoe", mi))


static func spawn_slash_arc(arena: Node3D, pos: Vector3, dir: Vector3, length: float, width: float, col: Color, duration: float = 0.24) -> void:
	if arena == null:
		return
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	if d.length_squared() < 0.01:
		d = Vector3(0.0, 0.0, -1.0)
	var blade := _acquire_fx(arena, "slash", _get_slash_mesh())
	var mat := _prep_fx_mat(blade.material_override as StandardMaterial3D, col.lerp(Color("fff1d6"), 0.43), 0.97, 1.7, true)
	blade.position = Vector3(pos.x, 1.05, pos.z) + d * (length * 0.23)
	blade.rotation.y = atan2(-d.x, -d.z)
	blade.scale = Vector3(width * 0.60, 1.0, length * 0.54)

	var tw := blade.create_tween()
	tw.set_parallel(true)
	tw.tween_property(blade, "scale", blade.scale * 1.24, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func(): _release_fx(arena, "slash", blade))


static func spawn_impact(arena: Node3D, pos: Vector3, direction: Vector3, radius: float, damage_type: String, critical: bool) -> void:
	if arena == null:
		return
	var sh := _get_impact_shader()
	var spark := _acquire_fx(arena, "impact", _impact_mesh, true, sh)
	spark.position = pos
	var tint := Color("ffb778")
	match damage_type:
		"magic":
			tint = Color("69c9f5")
		"true":
			tint = Color("fff2d2")
	var mat := spark.material_override as ShaderMaterial
	mat.set_shader_parameter("tint", Color("ffd36b") if critical else tint)
	mat.set_shader_parameter("hit_direction", direction)
	mat.set_shader_parameter("magic", damage_type == "magic")
	mat.set_shader_parameter("critical", critical)
	mat.set_shader_parameter("progress", 0.0)
	spark.scale = Vector3.ONE * radius * (1.45 if critical else 1.0)
	var tw := spark.create_tween()
	tw.tween_method(func(progress: float) -> void: mat.set_shader_parameter("progress", progress), 0.0, 1.0, 0.31 if critical else 0.23)
	tw.tween_callback(func(): _release_fx(arena, "impact", spark))


static func spawn_beam(arena: Node3D, from_pos: Vector3, to_pos: Vector3, width: float, col: Color, duration: float = 0.22) -> void:
	if arena == null:
		return
	var diff := to_pos - from_pos
	var dist := diff.length()
	if dist < 0.05:
		return
	var mi := _acquire_fx(arena, "beam", _get_beam_mesh())
	var mat := _prep_fx_mat(mi.material_override as StandardMaterial3D, col, 0.92, 2.4)
	mi.position = (from_pos + to_pos) * 0.5
	var up_vec := Vector3.UP if absf((diff / dist).dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
	mi.look_at(to_pos, up_vec)
	mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	mi.scale = Vector3(width, dist, width)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.tween_property(mi, "scale", Vector3(width * 0.2, dist, width * 0.2), duration)
	tw.chain().tween_callback(func(): _release_fx(arena, "beam", mi))


static func spawn_pillar(arena: Node3D, pos: Vector3, radius: float, height: float, col: Color, duration: float = 0.42) -> void:
	if arena == null:
		return
	var mi := _acquire_fx(arena, "pillar", _get_pillar_mesh())
	var mat := _prep_fx_mat(mi.material_override as StandardMaterial3D, col, 0.78, 2.2)
	mi.position = Vector3(pos.x, height * 0.5, pos.z)
	mi.scale = Vector3(radius, height, radius)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(radius * 1.35, height * 1.45, radius * 1.35), duration)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(func(): _release_fx(arena, "pillar", mi))


static func spawn_burst_orb(arena: Node3D, pos: Vector3, radius: float, col: Color, duration: float = 0.34) -> void:
	if arena == null:
		return
	var mi := _acquire_fx(arena, "orb", _get_sphere())
	var mat := _prep_fx_mat(mi.material_override as StandardMaterial3D, col, 0.82, 2.3)
	mi.position = Vector3(pos.x, 1.1, pos.z)
	mi.scale = Vector3.ONE * (radius * 0.3)

	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * (radius * 1.45), duration).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(func(): _release_fx(arena, "orb", mi))


static func spawn_cast_flash(arena: Node3D, pos: Vector3, dir: Vector3, radius: float, col: Color) -> void:
	if arena == null:
		return
	var d := Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
	var muzzle := Vector3(pos.x, 1.15, pos.z) + d * 0.55
	var orb := _acquire_fx(arena, "orb", _get_sphere())
	var omat := _prep_fx_mat(orb.material_override as StandardMaterial3D, col.lerp(Color.WHITE, 0.35), 0.92, 2.8)
	orb.position = muzzle
	orb.scale = Vector3.ONE * clampf(radius * 0.34, 0.25, 0.72)
	var tw := orb.create_tween()
	tw.set_parallel(true)
	tw.tween_property(orb, "scale", Vector3.ONE * clampf(radius * 0.92, 0.65, 1.65), 0.19).set_ease(Tween.EASE_OUT)
	tw.tween_property(omat, "albedo_color:a", 0.0, 0.19)
	tw.chain().tween_callback(func(): _release_fx(arena, "orb", orb))
	spawn_beam(arena, muzzle, muzzle + d * clampf(radius * 1.9, 1.8, 3.6), clampf(radius * 0.16, 0.14, 0.30), col.lerp(Color.WHITE, 0.45), 0.18)
