class_name MinionUnit
extends UnitBase

var kind: String = "melee" # "melee", "ranged", "siege", "super"
var lane: String = "MID"
var waypoints: Array[Vector3] = []
var wp_index: int = 0
var gold_reward: int = 38
var exp_reward: float = 55.0
var _aggro_target: UnitBase = null
var _scan_timer: float = 0.0


func setup(p_arena: Node3D, p_team: int, p_lane: String, p_kind: String, p_wps: Array[Vector3], match_minutes: float) -> void:
	arena = p_arena
	team = p_team
	lane = p_lane
	kind = p_kind
	waypoints = p_wps.duplicate()
	unit_type = "minion"
	unit_radius = 0.55 if p_kind != "siege" else 0.78

	var scale_mult := 1.0 + match_minutes * 0.10
	match kind:
		"siege":
			unit_name = "攻城车"
			max_hp = 1480.0 * scale_mult
			ad = 78.0 * scale_mult
			armor = 55.0
			mr = 35.0
			attack_range = 6.2
			attack_speed = 0.78
			move_speed = 4.2
			gold_reward = 72
			exp_reward = 95.0
		"super":
			unit_name = "超级兵"
			max_hp = 2350.0 * scale_mult
			ad = 115.0 * scale_mult
			armor = 85.0
			mr = 60.0
			attack_range = 2.6
			attack_speed = 0.95
			move_speed = 4.5
			gold_reward = 85
			exp_reward = 110.0
		"ranged":
			unit_name = "弩兵"
			max_hp = 680.0 * scale_mult
			ad = 54.0 * scale_mult
			armor = 22.0
			mr = 18.0
			attack_range = 5.8
			attack_speed = 0.90
			move_speed = 4.2
			gold_reward = 32
			exp_reward = 45.0
		_:
			unit_name = "近战兵"
			max_hp = 1020.0 * scale_mult
			ad = 46.0 * scale_mult
			armor = 38.0
			mr = 22.0
			attack_range = 2.3
			attack_speed = 0.92
			move_speed = 4.2
			gold_reward = 38
			exp_reward = 55.0

	hp = max_hp
	hp_regen = 0.0
	if waypoints.size() > 0:
		global_position = Vector3(waypoints[0].x, 0.0, waypoints[0].z)
		wp_index = 1 if waypoints.size() > 1 else 0

	visual_root = HeroMeshFactory.build_minion_visual(team, kind)
	add_child(visual_root)
	body_node = visual_root.find_child("Body", true, false)


func _process(dt: float) -> void:
	if not alive or arena == null or arena.get("match_ended") == true:
		return
	_process_status(dt)
	update_visual_anim(dt)
	if is_stunned():
		return

	_scan_timer -= dt
	if _aggro_target != null and (not is_instance_valid(_aggro_target) or not _aggro_target.alive or not _aggro_target.is_visible_to(team) or _flat_dist(_aggro_target.global_position) > 9.5):
		_aggro_target = null
	if _scan_timer <= 0.0:
		_scan_timer = randf_range(0.14, 0.22)
		_aggro_target = _pick_target()
	if _aggro_target != null:
		var d := _flat_dist(_aggro_target.global_position)
		var eff_range := attack_range + _aggro_target.unit_radius * 0.5
		if d <= eff_range:
			walk_speed_norm = 0.0
			face_dir(_aggro_target.global_position - global_position)
			if attack_cooldown <= 0.0:
				_attack(_aggro_target)
				attack_cooldown = 1.0 / maxf(0.3, attack_speed)
		else:
			move_in_dir(_aggro_target.global_position - global_position, dt)
	else:
		_march_lane(dt)


func _march_lane(dt: float) -> void:
	if wp_index >= waypoints.size():
		walk_speed_norm = 0.0
		return
	var wp := waypoints[wp_index]
	var diff := Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
	if diff.length() <= 2.8 and wp_index < waypoints.size() - 1:
		wp_index += 1
		wp = waypoints[wp_index]
		diff = Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
	move_in_dir(diff, dt)


func _pick_target() -> UnitBase:
	var candidates: Array = arena.get_units_in_radius(global_position, 8.8, team, true, false)
	var best_minion: UnitBase = null
	var best_minion_d := 99999.0
	var best_struct: UnitBase = null
	var best_struct_d := 99999.0
	var best_hero: UnitBase = null
	var best_hero_d := 99999.0

	for u in candidates:
		if not u.is_visible_to(team):
			continue
		var d := _flat_dist(u.global_position)
		if u.unit_type == "minion":
			if d < best_minion_d:
				best_minion_d = d
				best_minion = u
		elif u.is_structure():
			if d < best_struct_d:
				best_struct_d = d
				best_struct = u
		elif u.is_hero():
			if d < best_hero_d:
				best_hero_d = d
				best_hero = u

	if best_minion != null:
		return best_minion
	if best_struct != null:
		return best_struct
	return best_hero


func _attack(target: UnitBase) -> void:
	trigger_attack_anim()
	if kind == "ranged" or kind == "siege":
		var col := Color(0.45, 0.80, 1.0) if team == GameState.TEAM_BLUE else Color(1.0, 0.45, 0.35)
		var proj := Projectile.new()
		arena.add_child(proj)
		proj.setup_targeted(arena, self, target, ad, "physical", 16.0, col, 0.20)
	else:
		target.take_damage(self, ad, "physical", false, "minion")


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()
