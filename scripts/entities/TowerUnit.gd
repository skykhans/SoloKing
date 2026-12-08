class_name TowerUnit
extends UnitBase

var lane: String = "MID"
var tier: int = 1 # 1=外塔, 2=高地塔, 3=水晶
var current_target: UnitBase = null
var hero_hit_streak: int = 0
var _range_ring: MeshInstance3D = null
var _range_mat: StandardMaterial3D = null
var _crystal_core: Node3D = null
var _crystal_ring: Node3D = null
var _aggro_offender: UnitBase = null
var _aggro_timer: float = 0.0
var has_minion_protection: bool = false
var _scan_timer: float = 0.0
var _lock_beam: MeshInstance3D = null
var _lock_mat: StandardMaterial3D = null
var _was_targeting_player: bool = false
var _last_range_col: Color = Color(-1.0, -1.0, -1.0, -1.0)
var _last_lock_kind: int = -1


func setup(p_arena: Node3D, p_team: int, p_lane: String, p_tier: int, p_name: String, pos: Vector3, is_1v1: bool = false) -> void:
	arena = p_arena
	team = p_team
	lane = p_lane
	tier = p_tier
	unit_name = p_name
	unit_type = "crystal" if p_tier == 3 else "tower"
	global_position = Vector3(pos.x, 0.0, pos.z)

	if p_tier == 3:
		max_hp = 5600.0 if is_1v1 else 8800.0
		ad = 400.0
		armor = 175.0
		mr = 175.0
		attack_range = 11.5
		attack_speed = 1.05
		unit_radius = 2.4
	elif p_tier == 2:
		max_hp = 6400.0
		ad = 350.0
		armor = 155.0
		mr = 155.0
		attack_range = 10.5
		attack_speed = 0.95
		unit_radius = 1.65
	else:
		max_hp = 4000.0 if is_1v1 else 4800.0
		ad = 300.0
		armor = 130.0
		mr = 130.0
		attack_range = 10.5
		attack_speed = 0.90
		unit_radius = 1.55

	hp = max_hp
	hp_regen = 45.0 if p_tier == 3 else 0.0

	visual_root = HeroMeshFactory.build_tower_visual(team, tier)
	add_child(visual_root)
	_crystal_core = visual_root.find_child("CrystalCore", true, false)
	_crystal_ring = visual_root.find_child("CrystalRing", true, false)

	_range_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.985
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 4
	_range_ring.mesh = t
	_range_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_range_mat = HeroMeshFactory.make_mat(Color(0.25, 0.65, 1.0, 0.28), 0.2, 0.0, 1.2, 0.28)
	_range_ring.material_override = _range_mat
	_range_ring.position.y = 0.06
	_range_ring.scale = Vector3(attack_range, 1.0, attack_range)
	add_child(_range_ring)

	# 塔锁定激光指示线（零帧分配复用）
	_lock_beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.045
	bm.bottom_radius = 0.045
	bm.height = 1.0
	bm.radial_segments = 6
	_lock_beam.mesh = bm
	_lock_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lock_mat = HeroMeshFactory.make_mat(Color(1.0, 0.25, 0.22, 0.72), 0.2, 0.0, 2.0, 0.72)
	_lock_beam.material_override = _lock_mat
	_lock_beam.visible = false
	add_child(_lock_beam)


func play_collapse() -> void:
	hide()
	var wreck := visual_root
	visual_root = null
	wreck.reparent(arena)
	var tween := wreck.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(wreck, "position:y", wreck.position.y - 5.6, 0.72)
	tween.tween_property(wreck, "rotation_degrees", Vector3(22, 0, -16), 0.72).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(wreck.queue_free)


func notify_hero_aggro(offender: UnitBase) -> void:
	if not alive or offender == null or not offender.alive or offender.team == team:
		return
	var d := _flat_dist(offender.global_position)
	if d <= attack_range + offender.unit_radius * 0.5:
		_aggro_offender = offender
		_aggro_timer = 2.0
		if current_target != offender:
			current_target = offender
			hero_hit_streak = 0


func has_early_protection() -> bool:
	return tier == 1 and arena != null and not bool(arena.get("is_1v1")) and not bool(arena.get("is_training")) and float(arena.get("match_time")) < 240.0


func take_damage(source: Node3D, raw_amount: float, dmg_type: String = "physical", is_crit: bool = false, tag: String = "") -> float:
	if has_minion_protection:
		raw_amount *= 0.30
	if has_early_protection() and source != null and source is HeroUnit:
		raw_amount *= 0.65
	return super.take_damage(source, raw_amount, dmg_type, is_crit, tag)


func _process(dt: float) -> void:
	if not alive or (arena != null and arena.get("match_ended") == true):
		return
	_process_status(dt)

	if _crystal_core:
		_crystal_core.rotation.y += dt * 1.1
	if _crystal_ring:
		_crystal_ring.rotation.y -= dt * 1.6
		_crystal_ring.rotation.x = sin(Time.get_ticks_msec() * 0.002) * 0.25

	if _aggro_timer > 0.0:
		_aggro_timer -= dt
		if _aggro_timer <= 0.0:
			_aggro_offender = null

	_scan_timer -= dt
	if _scan_timer <= 0.0:
		_scan_timer = 0.14
		_update_protection_and_target()
		_update_range_ring_color()

	if current_target != null and is_instance_valid(current_target) and current_target.alive:
		_update_lock_beam()
		if attack_cooldown <= 0.0:
			_fire_tower_shot(current_target)
			attack_cooldown = 1.0 / maxf(0.4, attack_speed)
	elif _lock_beam:
		_lock_beam.visible = false


func _update_lock_beam() -> void:
	if _lock_beam == null or current_target == null:
		return
	var start_p := global_position + Vector3(0.0, 4.1 if tier < 3 else 3.2, 0.0)
	var end_p := current_target.global_position + Vector3(0.0, 1.1, 0.0)
	var diff := end_p - start_p
	var dist := diff.length()
	if dist < 0.1:
		_lock_beam.visible = false
		return
	_lock_beam.visible = true
	_lock_beam.global_position = (start_p + end_p) * 0.5
	var dir := diff / dist
	var up_v := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
	_lock_beam.look_at(end_p, up_v)
	_lock_beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	_lock_beam.scale = Vector3(1.0, dist, 1.0)
	if _lock_mat:
		var lock_kind := 2 if current_target.is_hero() else (0 if team == GameState.TEAM_BLUE else 1)
		if lock_kind != _last_lock_kind:
			_last_lock_kind = lock_kind
			if lock_kind == 2:
				_lock_mat.albedo_color = Color(1.0, 0.20, 0.18, 0.78)
				_lock_mat.emission = Color(1.0, 0.20, 0.18)
			else:
				_lock_mat.albedo_color = Color(0.28, 0.72, 1.0, 0.45) if team == GameState.TEAM_BLUE else Color(1.0, 0.65, 0.22, 0.48)
				_lock_mat.emission = _lock_mat.albedo_color


func _update_protection_and_target() -> void:
	if arena == null:
		return
	var enemies: Array = arena.get_units_in_radius(global_position, attack_range, team, true, false)
	var has_minion := false
	for e in enemies:
		if e.unit_type == "minion":
			has_minion = true
			break
	has_minion_protection = not has_minion

	if _aggro_offender != null and is_instance_valid(_aggro_offender) and _aggro_offender.alive and _flat_dist(_aggro_offender.global_position) <= attack_range + _aggro_offender.unit_radius * 0.5:
		current_target = _aggro_offender
		return

	if current_target != null and is_instance_valid(current_target) and current_target.alive and _flat_dist(current_target.global_position) <= attack_range + current_target.unit_radius * 0.5:
		return

	current_target = null
	hero_hit_streak = 0
	var best_minion: UnitBase = null
	var best_minion_dist := 99999.0
	var best_hero: UnitBase = null
	var best_hero_dist := 99999.0

	for e in enemies:
		var d := _flat_dist(e.global_position)
		if e.unit_type == "minion":
			if d < best_minion_dist:
				best_minion_dist = d
				best_minion = e
		elif e.is_hero():
			if d < best_hero_dist:
				best_hero_dist = d
				best_hero = e

	current_target = best_minion if best_minion != null else best_hero


func _update_range_ring_color() -> void:
	if _range_mat == null or arena == null:
		return
	var player: UnitBase = arena.get_player_hero() if arena.has_method("get_player_hero") else null
	if team == GameState.TEAM_BLUE:
		var blue_c := Color(0.22, 0.65, 1.0, 0.22)
		if not _last_range_col.is_equal_approx(blue_c):
			_last_range_col = blue_c
			_range_mat.albedo_color = blue_c
			_range_mat.emission = Color(0.22, 0.65, 1.0)
		return

	var col := Color(0.75, 0.55, 0.25, 0.25)
	var targeting_player := false
	if player != null and is_instance_valid(player) and player.alive:
		var d := _flat_dist(player.global_position)
		if current_target == player:
			col = Color(1.0, 0.16, 0.16, 0.68)
			targeting_player = true
		elif d <= attack_range + 2.5:
			col = Color(1.0, 0.72, 0.18, 0.45) if not has_minion_protection else Color(1.0, 0.30, 0.20, 0.52)
	if targeting_player and not _was_targeting_player:
		if arena and arena.has_method("play_battle_sfx"):
			arena.call("play_battle_sfx", "ping", global_position, -9.0, 0.02, 0.8)
	_was_targeting_player = targeting_player
	if not _last_range_col.is_equal_approx(col):
		_last_range_col = col
		_range_mat.albedo_color = col
		_range_mat.emission = Color(col.r, col.g, col.b)


func _fire_tower_shot(target: UnitBase) -> void:
	var dmg := ad
	if target.is_hero():
		hero_hit_streak = mini(4, hero_hit_streak + 1)
		dmg *= (1.0 + 0.35 * float(hero_hit_streak - 1))
	else:
		hero_hit_streak = 0
		if target.unit_type == "minion":
			var kind_val := str(target.get("kind"))
			dmg *= 1.20 if (kind_val == "siege" or kind_val == "super") else 1.45

	var col := Color(0.30, 0.78, 1.0) if team == GameState.TEAM_BLUE else Color(1.0, 0.30, 0.24)
	var muzzle_pos := global_position + Vector3(0.0, 4.1 if tier < 3 else 3.2, 0.0)
	SkillVFX.spawn_burst_orb(arena, muzzle_pos, 0.55, col, 0.18)
	var proj := Projectile.acquire(arena)
	proj.setup_targeted(arena, self, target, dmg, "physical", 22.0, col, 0.38, false, "tower")
	proj.global_position = muzzle_pos
	if arena and arena.has_method("play_battle_sfx"):
		arena.call("play_battle_sfx", "tower_shot", global_position, -11.0, 0.05, 0.25)
	else:
		AudioSynth.play("tower_shot", -11.0, 0.05, 0.25)


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()
