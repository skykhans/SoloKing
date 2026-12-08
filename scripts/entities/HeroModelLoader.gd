extends RefCounted

const HeroMeshFactory := preload("res://scripts/entities/HeroMeshFactory.gd")

const HERO_TARGET_HEIGHTS := {
	"liubei": 2.04,
	"guanyu": 2.38,
	"machao": 2.08,
	"zhangfei": 2.18,
	"zhugeliang": 2.02,
	"huangzhong": 2.04,
	"daqiao": 1.96,
}

const MINION_TARGET_HEIGHTS := {
	"melee": 1.48,
	"ranged": 1.42,
	"siege": 1.75,
	"super": 1.88,
}

const MONSTER_TARGET_HEIGHTS := {
	"boss_storm": 3.15,
	"boss_overlord": 2.90,
	"boss_tyrant": 2.65,
	"blue_buff": 2.25,
	"red_buff": 2.25,
	"river_spirit": 1.35,
	"wolf": 1.15,
	"boar": 1.25,
}

static var _scene_cache: Dictionary = {}
static var _meta_cache: Dictionary = {}
static var _path_cache: Dictionary = {}


static func clear_cache() -> void:
	_scene_cache.clear()
	_meta_cache.clear()
	_path_cache.clear()


static func build_hero_visual(hero_id: String, team: int, is_player: bool = false, skin_id: String = "default") -> Node3D:
	var model_path := resolve_hero_model_path(hero_id, skin_id)
	if model_path != "":
		var loaded := _instantiate_from_file(model_path)
		if loaded != null:
			var meta := _load_sidecar_meta(model_path)
			var target_h := float(meta.get("height", HERO_TARGET_HEIGHTS.get(hero_id, 2.04)))
			var root := _wrap_aligned_unit(loaded, target_h, meta, 180.0)
			root.set_meta("model_path", model_path)
			_attach_unit_rings(root, team, is_player, 0.80, 0.92, -1.02)
			activate_idle_animation(loaded)
			return root
	return HeroMeshFactory.build_hero_visual(hero_id, team, is_player)


static func build_minion_visual(team: int, kind: String) -> Node3D:
	var model_path := resolve_minion_model_path(team, kind)
	if model_path != "":
		var loaded := _instantiate_from_file(model_path)
		if loaded != null:
			var meta := _load_sidecar_meta(model_path)
			var target_h := float(meta.get("height", MINION_TARGET_HEIGHTS.get(kind, 1.48)))
			var root := _wrap_aligned_unit(loaded, target_h, meta, 180.0)
			root.set_meta("model_path", model_path)
			var r_inner := 0.56 if (kind == "siege" or kind == "super") else 0.42
			var r_outer := r_inner + 0.08
			_attach_unit_rings(root, team, false, r_inner, r_outer, -r_outer - 0.12, false)
			activate_idle_animation(loaded)
			return root
	return HeroMeshFactory.build_minion_visual(team, kind)


static func build_jungle_visual(kind: String, boss_tier: int = 0) -> Node3D:
	var model_path := resolve_jungle_model_path(kind, boss_tier)
	if model_path != "":
		var loaded := _instantiate_from_file(model_path)
		if loaded != null:
			var meta := _load_sidecar_meta(model_path)
			var target_h := float(meta.get("height", MONSTER_TARGET_HEIGHTS.get(kind, 1.35)))
			var root := _wrap_aligned_unit(loaded, target_h, meta, 180.0)
			root.set_meta("model_path", model_path)
			activate_idle_animation(loaded)
			return root
	return HeroMeshFactory.build_jungle_visual(kind)


## 植物/环境小道具按名称查找外部模型；不存在时返回 null，交由 MapBuilder 使用原程序化生成
static func build_plant_visual(kind: String, target_height: float = 0.0, target_footprint_xz: Vector2 = Vector2.ZERO, default_yaw_deg: float = 0.0) -> Node3D:
	var model_path := resolve_plant_model_path(kind)
	if model_path == "":
		return null
	var loaded := _instantiate_from_file(model_path)
	if loaded == null:
		return null
	var meta := _load_sidecar_meta(model_path)
	var root := Node3D.new()
	root.name = "Plant_%s" % kind
	root.set_meta("is_external_glb", true)
	var yaw_pivot := Node3D.new()
	yaw_pivot.name = "YawPivot"
	yaw_pivot.rotation_degrees.y = float(meta.get("yaw_deg", default_yaw_deg))
	yaw_pivot.add_child(loaded)
	var offset := Node3D.new()
	offset.name = "ModelOffset"
	offset.add_child(yaw_pivot)
	root.add_child(offset)

	var bounds := _compute_bounds(offset)
	var cur_h := maxf(0.10, bounds.size.y)
	var eff_h := float(meta.get("height", target_height if target_height > 0.0 else cur_h))
	var sy := float(meta.get("scale", eff_h / cur_h))
	var sx := sy
	var sz := sy
	if target_footprint_xz.x > 0.0 and target_footprint_xz.y > 0.0 and not meta.has("scale"):
		sx = target_footprint_xz.x / maxf(0.10, bounds.size.x)
		sz = target_footprint_xz.y / maxf(0.10, bounds.size.z)
	offset.scale = Vector3(sx, sy, sz)
	offset.position = Vector3(
		-(bounds.position.x + bounds.size.x * 0.5) * sx,
		-bounds.position.y * sy + float(meta.get("y_offset", 0.0)),
		-(bounds.position.z + bounds.size.z * 0.5) * sz
	)
	return root


## 河道外部模型（map/river.glb），支持可选保留游戏流动水面着色器（river.json 中 keep_river_shader: true）
static func build_river_visual(size: Vector2, angle: float, shader_mat: Material = null) -> Node3D:
	var model_path := resolve_map_model_path("river")
	if model_path == "":
		return null
	var loaded := _instantiate_from_file(model_path)
	if loaded == null:
		return null
	var meta := _load_sidecar_meta(model_path)
	var river := Node3D.new()
	river.name = "River"
	river.set_meta("is_external_glb", true)
	river.position.y = 0.013 + float(meta.get("y_offset", 0.0))
	river.rotation_degrees.y = angle

	var yaw_pivot := Node3D.new()
	yaw_pivot.name = "YawPivot"
	yaw_pivot.rotation_degrees.y = float(meta.get("yaw_deg", 0.0))
	yaw_pivot.add_child(loaded)
	var offset := Node3D.new()
	offset.name = "ModelOffset"
	offset.add_child(yaw_pivot)
	river.add_child(offset)

	var bounds := _compute_bounds(offset)
	var sx := float(meta.get("scale", size.x / maxf(0.10, bounds.size.x)))
	var sz := float(meta.get("scale", size.y / maxf(0.10, bounds.size.z)))
	var sy := float(meta.get("y_scale", 1.0))
	offset.scale = Vector3(sx, sy, sz)
	offset.position = Vector3(
		-(bounds.position.x + bounds.size.x * 0.5) * sx,
		-bounds.position.y * sy,
		-(bounds.position.z + bounds.size.z * 0.5) * sz
	)

	var keep_shader := bool(meta.get("keep_river_shader", false)) and shader_mat != null
	_configure_river_meshes(loaded, shader_mat if keep_shader else null)
	return river


## 为外部草丛模型抽取或生成可调节透明度的材质（供进入草丛隐匿时半透明淡出）
static func prepare_bush_fade_material(root: Node3D) -> StandardMaterial3D:
	var base_mat: StandardMaterial3D = null
	var meshes: Array[MeshInstance3D] = []
	_collect_mesh_instances(root, meshes)
	for mi in meshes:
		if mi.material_override is StandardMaterial3D:
			base_mat = mi.material_override as StandardMaterial3D
			break
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var sm := mi.get_active_material(s)
				if sm is StandardMaterial3D:
					base_mat = sm as StandardMaterial3D
					break
		if base_mat != null:
			break
	var fade_mat := (base_mat.duplicate() as StandardMaterial3D) if base_mat != null else HeroMeshFactory.make_mat(Color("456c43"), 0.9, 0.0)
	fade_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fade_mat.albedo_color.a = 0.92
	fade_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for mi in meshes:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.material_override != null:
			mi.material_override = fade_mat
		elif mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var cur_mat := mi.get_active_material(s)
				if cur_mat == base_mat or cur_mat == null:
					mi.set_surface_override_material(s, fade_mat)
	return fade_mat


static func resolve_hero_model_path(hero_id: String, skin_id: String = "default") -> String:
	var names: Array[String] = []
	if skin_id != "" and skin_id != "default":
		names.append("%s_%s" % [hero_id, skin_id])
	names.append(hero_id)
	return _resolve_model_path("heroes", names)


static func resolve_minion_model_path(team: int, kind: String) -> String:
	var team_tag := "blue" if team == GameState.TEAM_BLUE else "red"
	return _resolve_model_path("minions", ["%s_%s" % [kind, team_tag], kind])


static func resolve_jungle_model_path(kind: String, boss_tier: int = 0) -> String:
	var names: Array[String] = []
	if boss_tier > 0:
		names.append("%s_t%d" % [kind, boss_tier])
	names.append(kind)
	if kind == "boss_storm":
		names.append("boss_overlord")
	return _resolve_model_path("monsters", names)


static func resolve_plant_model_path(kind: String) -> String:
	var names: Array[String] = [kind]
	if kind == "pine":
		names.append("tree")
	elif kind == "bush":
		names.append("grass")
	return _resolve_model_path("plants", names)


static func resolve_map_model_path(kind: String) -> String:
	return _resolve_model_path("map", [kind])


static func _resolve_model_path(category: String, names: Array[String]) -> String:
	var cache_key := "%s|%s" % [category, "|".join(names)]
	if _path_cache.has(cache_key):
		return _path_cache[cache_key]
	var dirs := ["user://models/%s" % category, "res://assets/models/%s" % category]
	var exts := [".glb", ".gltf", ".tscn", ".scn"]
	for d in dirs:
		for nm in names:
			for ext in exts:
				var p: String = "%s/%s%s" % [d, nm, ext]
				if p.begins_with("res://") and ResourceLoader.exists(p):
					_path_cache[cache_key] = p
					return p
				var abs_p := ProjectSettings.globalize_path(p)
				if FileAccess.file_exists(abs_p) or FileAccess.file_exists(p):
					_path_cache[cache_key] = p
					return p
	_path_cache[cache_key] = ""
	return ""


static func activate_idle_animation(node: Node) -> void:
	var aps := node.find_children("", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var ap := aps[0] as AnimationPlayer
		var clips := find_animation_clips(ap)
		if clips.has("idle"):
			ap.play(clips["idle"])


static func find_animation_clips(anim_player: AnimationPlayer) -> Dictionary:
	var clips: Dictionary = {}
	if anim_player == null:
		return clips
	var raw_list := anim_player.get_animation_list()
	for raw_name in raw_list:
		var anim_name := String(raw_name)
		var low := anim_name.to_lower()
		var anim := anim_player.get_animation(anim_name)
		if not clips.has("idle") and (low.contains("idle") or low.contains("stand") or low.contains("wait") or low.contains("breath")):
			clips["idle"] = anim_name
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
		elif not clips.has("run") and (low.contains("run") or low.contains("walk") or low.contains("move") or low.contains("sprint")):
			clips["run"] = anim_name
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
		elif not clips.has("attack") and (low.contains("attack") or low.contains("slash") or low.contains("hit") or low.contains("cast") or low.contains("fire") or low.contains("swing")):
			clips["attack"] = anim_name
			if anim != null:
				anim.loop_mode = Animation.LOOP_NONE
		elif not clips.has("death") and (low.contains("death") or low.contains("die")):
			clips["death"] = anim_name
			if anim != null:
				anim.loop_mode = Animation.LOOP_NONE
	if not clips.has("idle") and raw_list.size() > 0:
		clips["idle"] = String(raw_list[0])
	return clips


static func _instantiate_from_file(path: String) -> Node3D:
	if _scene_cache.has(path):
		var cached: Variant = _scene_cache[path]
		if cached is PackedScene:
			var inst := (cached as PackedScene).instantiate()
			if inst is Node3D:
				return inst as Node3D
			if inst != null:
				inst.queue_free()
			return null

	if path.begins_with("res://") and ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is PackedScene:
			_scene_cache[path] = res
			var inst2 := (res as PackedScene).instantiate()
			if inst2 is Node3D:
				return inst2 as Node3D
			if inst2 != null:
				inst2.queue_free()
			return null

	var ext := path.get_extension().to_lower()
	if ext == "glb" or ext == "gltf":
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var disk_path := ProjectSettings.globalize_path(path) if (path.begins_with("res://") or path.begins_with("user://")) else path
		var err := doc.append_from_file(disk_path, state)
		if err == OK:
			var scene_node := doc.generate_scene(state)
			if scene_node is Node3D:
				var packed := PackedScene.new()
				_set_owner_recursive(scene_node, scene_node)
				if packed.pack(scene_node) == OK:
					_scene_cache[path] = packed
					scene_node.free()
					return packed.instantiate() as Node3D
				return scene_node as Node3D
			elif scene_node != null:
				scene_node.free()
	return null


static func _set_owner_recursive(node: Node, owner_node: Node) -> void:
	for c in node.get_children():
		c.owner = owner_node
		_set_owner_recursive(c, owner_node)


static func _load_sidecar_meta(model_path: String) -> Dictionary:
	var meta_path := model_path.get_basename() + ".json"
	if _meta_cache.has(meta_path):
		return _meta_cache[meta_path]
	var out: Dictionary = {}
	var disk_meta := ProjectSettings.globalize_path(meta_path) if (meta_path.begins_with("res://") or meta_path.begins_with("user://")) else meta_path
	if FileAccess.file_exists(disk_meta):
		var f := FileAccess.open(disk_meta, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				out = parsed as Dictionary
	_meta_cache[meta_path] = out
	return out


static func _wrap_aligned_unit(loaded: Node3D, target_h: float, meta: Dictionary, default_yaw_deg: float) -> Node3D:
	var root := Node3D.new()
	root.name = "VisualRoot"
	root.set_meta("is_external_glb", true)

	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)

	var offset := Node3D.new()
	offset.name = "ModelOffset"
	body.add_child(offset)

	var yaw_pivot := Node3D.new()
	yaw_pivot.name = "YawPivot"
	yaw_pivot.rotation_degrees.y = float(meta.get("yaw_deg", default_yaw_deg))
	offset.add_child(yaw_pivot)
	yaw_pivot.add_child(loaded)

	var bounds := _compute_bounds(offset)
	var cur_h := maxf(0.10, bounds.size.y)
	var s := float(meta.get("scale", target_h / cur_h))
	offset.scale = Vector3.ONE * s
	offset.position = Vector3(
		-(bounds.position.x + bounds.size.x * 0.5) * s,
		-bounds.position.y * s + float(meta.get("y_offset", 0.0)),
		-(bounds.position.z + bounds.size.z * 0.5) * s
	)
	return root


static func _attach_unit_rings(root: Node3D, team: int, is_player: bool, r_inner: float, r_outer: float, arrow_z: float, with_facing: bool = true) -> void:
	var team_col := Color(0.22, 0.72, 1.0, 0.78) if team == GameState.TEAM_BLUE else Color(1.0, 0.25, 0.25, 0.78)
	var ring_mat := HeroMeshFactory.make_mat(team_col, 0.25, 0.0, 1.4, 0.78)
	var tr := HeroMeshFactory._add_torus(root, r_inner, r_outer, Vector3(0.0, 0.05, 0.0), ring_mat, Vector3.ZERO, "TeamRing")
	tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_player:
		var player_ring := HeroMeshFactory.make_mat(Color(1.0, 0.88, 0.35, 0.88), 0.2, 0.0, 1.9, 0.88)
		var pr := HeroMeshFactory._add_torus(root, r_outer + 0.06, r_outer + 0.16, Vector3(0.0, 0.06, 0.0), player_ring, Vector3.ZERO, "PlayerRing")
		pr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if with_facing:
		var arrow_mat := HeroMeshFactory.make_mat(Color(1.0, 0.92, 0.45, 0.88) if is_player else team_col, 0.25, 0.0, 1.3, 0.88)
		var fm := HeroMeshFactory._add_profile(root, "facing_mark", [Vector2(-0.10, 0), Vector2(0.0, 0.22), Vector2(0.10, 0)],
			0.028, Vector3(0.0, 0.05, arrow_z), arrow_mat, Vector3(-90, 0, 0))
		fm.name = "FacingMark"
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _configure_river_meshes(root: Node3D, shader_override: Material) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_mesh_instances(root, meshes)
	for mi in meshes:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if shader_override != null:
			mi.material_override = shader_override


static func _collect_mesh_instances(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for ch in node.get_children():
		_collect_mesh_instances(ch, out)


static func _compute_bounds(root: Node3D) -> AABB:
	var combined := AABB()
	var has_any := false
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var acc: Transform3D = item[1]
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				var a := acc * mi.mesh.get_aabb()
				if not has_any:
					combined = a
					has_any = true
				else:
					combined = combined.merge(a)
		for ch in n.get_children():
			if ch is Node3D:
				stack.append([ch, acc * (ch as Node3D).transform])
	if not has_any:
		return AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 2.0, 1.0))
	return combined
