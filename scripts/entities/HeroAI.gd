class_name HeroAI
extends Node

var hero: HeroUnit = null
var arena: Node3D = null
var _think_timer: float = 0.0
var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0
var _waypoints: Array[Vector3] = []
var _retreating: bool = false
var _tower_retreat_timer: float = 0.0
var _aggro_target: UnitBase = null
var _avoid_sign: float = 1.0
var _avoid_timer: float = 0.0
var _nav_path: Array[Vector3] = []
var _nav_goal: Vector3 = Vector3.INF
var _nav_timer: float = 0.0
var _rally_pos: Vector3 = Vector3.ZERO
var _rally_timer: float = 0.0
var _skill_react_timer: float = 0.0
var _cached_diff_id: String = ""
var _cached_team: int = -99
var _cached_profile: Dictionary = {}


func _get_ai_profile() -> Dictionary:
	var t_id := hero.team if hero != null else -99
	var diff_cur := GameState.ai_difficulty
	if diff_cur == _cached_diff_id and t_id == _cached_team and not _cached_profile.is_empty():
		return _cached_profile
	var cfg := GameState.get_ai_difficulty_config(diff_cur)
	_cached_diff_id = diff_cur
	_cached_team = t_id
	if t_id == GameState.TEAM_BLUE:
		_cached_profile = {
			"think_interval": minf(0.18, float(cfg["think_interval"])),
			"skill_react": 0.14,
			"skill_rate": 0.94,
			"retreat_hp": 0.26,
			"allow_tower_dive": bool(cfg["allow_tower_dive"]),
			"allow_flash_escape": true,
			"lead_factor": 0.55,
		}
	else:
		var diff_id: String = String(cfg["id"])
		var react := 0.55 if diff_id == "easy" else (0.22 if diff_id == "normal" else (0.08 if diff_id == "hard" else 0.0))
		var lead := 0.0 if diff_id == "easy" else (0.25 if diff_id == "normal" else (0.65 if diff_id == "hard" else 0.90))
		_cached_profile = {
			"think_interval": float(cfg["think_interval"]),
			"skill_react": react,
			"skill_rate": float(cfg["enemy_skill_rate"]),
			"retreat_hp": float(cfg["retreat_hp"]),
			"allow_tower_dive": bool(cfg["allow_tower_dive"]),
			"allow_flash_escape": bool(cfg["allow_flash_escape"]),
			"lead_factor": lead,
		}
	return _cached_profile


func on_recalled() -> void:
	_nav_path.clear()
	_nav_goal = Vector3.INF
	_nav_timer = 0.0
	_retreating = false
	_tower_retreat_timer = 0.0
	_aggro_target = null


func set_rally(pos: Vector3, dur: float = 6.0) -> void:
	_rally_pos = pos
	_rally_timer = dur


func setup(p_hero: HeroUnit, p_arena: Node3D) -> void:
	hero = p_hero
	arena = p_arena
	_think_timer = randf_range(0.05, 0.25)
	_strafe_sign = 1.0 if randf() > 0.5 else -1.0
	if arena and arena.has_method("get_lane_waypoints"):
		var lane := hero.assigned_lane
		if lane == "JUNGLE":
			lane = "MID"
		_waypoints = arena.get_lane_waypoints(hero.team, lane)


func _process(dt: float) -> void:
	if hero == null or not is_instance_valid(hero) or not hero.alive or arena == null or arena.get("match_ended") == true:
		return

	if hero.is_stunned():
		if hero.can_use_active_item() and hero.get_active_item_id() == "sky_dome" and hero.hp < hero.max_hp * 0.65:
			hero.use_active_item()
		if hero.summoner_id == "purify" and hero.summoner_cd <= 0.0:
			hero.cast_summoner_skill(hero.global_position)
		elif hero.hero_id == "guanyu" and hero.can_cast_skill(1):
			hero.cast_skill(1, hero.global_position)
	if hero.is_stunned() or hero.dash_active:
		return

	if bool(arena.get("is_training")) and not bool(arena.get("training_dummy_active")):
		hero.walk_speed_norm = 0.0
		hero.move_velocity = Vector3.ZERO
		var now_t := Time.get_ticks_msec() * 0.001
		if now_t - hero.last_combat_time > 3.0 and hero.hp < hero.max_hp:
			hero.hp = minf(hero.max_hp, hero.hp + hero.max_hp * 0.35 * dt)
		return

	_strafe_timer -= dt
	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(1.2, 2.5)
		_strafe_sign *= -1.0

	_think_timer -= dt
	if _tower_retreat_timer > 0.0:
		_tower_retreat_timer = maxf(0.0, _tower_retreat_timer - dt)
	if _rally_timer > 0.0:
		_rally_timer = maxf(0.0, _rally_timer - dt)
	if _skill_react_timer > 0.0:
		_skill_react_timer = maxf(0.0, _skill_react_timer - dt)
	if _think_timer <= 0.0:
		var prof := _get_ai_profile()
		_think_timer = float(prof["think_interval"])
		_periodic_decisions(prof)

	_execute_movement_and_combat(dt)


func _periodic_decisions(prof: Dictionary) -> void:
	# 自动加点与买装
	if hero.skill_points > 0:
		hero.auto_upgrade_skill()
	var rec := hero.get_recommended_next_items()
	if rec.size() > 0:
		if hero.can_buy_item(rec[0]):
			hero.buy_item(rec[0])
		elif rec.size() > 1 and hero.can_buy_item(rec[1]):
			hero.buy_item(rec[1])
		elif hero.equipment.size() >= 6 and hero.gold >= 1600:
			hero.ai_manage_late_items()

	# 回血、主动装备与召唤师技能判断
	if hero.hp < hero.max_hp * 0.55 and hero.recovery_cd <= 0.0:
		hero.cast_recovery()

	if hero.can_use_active_item():
		var act_id := hero.get_active_item_id()
		if (act_id == "golden_orb" and hero.hp < hero.max_hp * 0.30) \
			or (act_id == "sky_dome" and hero.hp < hero.max_hp * 0.48 and _aggro_target != null) \
			or (act_id == "support_shield" and hero.hp < hero.max_hp * 0.45) \
			or (act_id == "support_wolf" and _rally_timer > 0.0 and hero.hp > hero.max_hp * 0.60):
			hero.use_active_item()

	if hero.summoner_cd <= 0.0:
		match hero.summoner_id:
			"purify":
				if hero.is_stunned() or hero.slow_timer > 0.4:
					hero.cast_summoner_skill(hero.global_position)
			"heal":
				if hero.hp < hero.max_hp * 0.35:
					hero.cast_summoner_skill(hero.global_position)
			"frenzy":
				if _aggro_target != null and is_instance_valid(_aggro_target) and _aggro_target.is_hero() and hero.hp < hero.max_hp * 0.80:
					hero.cast_summoner_skill(hero.global_position)
			"execute":
				var near_heroes: Array = arena.get_units_in_radius(hero.global_position, 4.3, hero.team, true, true)
				for h in near_heroes:
					if h.is_visible_to(hero.team) and h.hp < h.max_hp * 0.32:
						hero.cast_summoner_skill(h.global_position)
						break
			"smite":
				var near_mobs: Array = arena.get_units_in_radius(hero.global_position, 6.0, hero.team, true, false)
				for m in near_mobs:
					if m.unit_type == "monster" and m.hp < 1200.0:
						hero.cast_summoner_skill(m.global_position)
						break

	# 撤退判定（区分塔仇恨短暂后撤与残血回城）
	var danger_tower := _is_under_enemy_tower_aggro()
	if danger_tower:
		_tower_retreat_timer = 1.6
	elif _tower_retreat_timer > 0.0 and _get_unsafe_tower_at(hero.global_position) == null:
		_tower_retreat_timer = 0.0
	var retreat_hp: float = float(prof["retreat_hp"])
	if hero.hp < hero.max_hp * retreat_hp or (danger_tower and hero.hp < hero.max_hp * (retreat_hp + 0.16)):
		_retreating = true
	elif _retreating and _tower_retreat_timer <= 0.0 and hero.hp > hero.max_hp * 0.72:
		_retreating = false

	# 回城判定
	if _retreating and hero.hp < hero.max_hp * (retreat_hp + 0.03) and not hero.is_recalling:
		var near_foes: Array = arena.get_units_in_radius(hero.global_position, 11.0, hero.team, true, false)
		if near_foes.is_empty() and not arena.is_in_fountain(hero):
			hero.start_recall()

	# 周期性刷新目标，避免每帧全量扫表
	if not _retreating and _tower_retreat_timer <= 0.0:
		_aggro_target = _compute_best_target()
	else:
		_aggro_target = null


func _compute_best_target() -> UnitBase:
	var target := _select_best_target()

	# 集结信号优先（非近身英雄交战时响应集合或打龙）
	if _rally_timer > 0.0:
		var in_hero_fight := target != null and target.is_hero() and _flat_dist(hero.global_position, target.global_position) <= 9.0
		if not in_hero_fight:
			if arena.has_method("get_nearest_epic_boss"):
				var boss: JungleMonster = arena.get_nearest_epic_boss(_rally_pos)
				if boss != null and _flat_dist(_rally_pos, boss.global_position) <= 12.0 and hero.hp > hero.max_hp * 0.48:
					return boss
			if _flat_dist(hero.global_position, _rally_pos) > 5.0:
				return null

	# 打野位优先清己方野区与中立野怪（若无近距离敌方英雄交战）
	if hero.assigned_lane == "JUNGLE":
		var fighting_hero := target != null and target.is_hero() and _flat_dist(hero.global_position, target.global_position) <= 10.5
		if not fighting_hero and hero.hp > hero.max_hp * 0.35:
			var camp: UnitBase = arena.call("get_jungle_camp_for_ai", hero) if arena.has_method("get_jungle_camp_for_ai") else arena.get_nearest_jungle_monster(hero.global_position, hero.team)
			if camp != null:
				return camp

	# 线上空窗期顺路争夺河道之灵
	if target == null and arena.has_method("get_nearest_jungle_monster"):
		var mob: UnitBase = arena.get_nearest_jungle_monster(hero.global_position, hero.team)
		if mob != null:
			var md := _flat_dist(hero.global_position, mob.global_position)
			if hero.hp > hero.max_hp * 0.72 and mob.get("kind") == "river_spirit" and md < 15.0:
				return mob

	return target


func _execute_movement_and_combat(dt: float) -> void:
	if hero.is_recalling:
		hero.walk_speed_norm = 0.0
		return

	if _retreating:
		if hero.hero_id == "huangzhong" and hero.huangzhong_ult_timer > 0.0 and hero.can_cast_skill(0):
			hero.cast_skill(0, hero.global_position)
		var prof := _get_ai_profile()
		var fountain: Vector3 = arena.get_fountain_pos(hero.team)
		var d := _flat_dist(hero.global_position, fountain)
		if d > 3.5:
			_move_along_nav(fountain, dt)
			if bool(prof["allow_flash_escape"]) and hero.summoner_id == "flash" and hero.summoner_cd <= 0.0 and hero.hp < hero.max_hp * 0.18:
				hero.cast_summoner_skill(fountain)
		else:
			hero.walk_speed_norm = 0.0
		return

	if _tower_retreat_timer > 0.0:
		if hero.hero_id == "huangzhong" and hero.huangzhong_ult_timer > 0.0 and hero.can_cast_skill(0):
			hero.cast_skill(0, hero.global_position)
		var safe_step := _get_safe_standoff_point()
		_move_along_nav(safe_step, dt)
		return

	if _aggro_target != null:
		if not is_instance_valid(_aggro_target) or not _aggro_target.alive or not _aggro_target.is_visible_to(hero.team):
			_aggro_target = null
		elif _aggro_target.unit_type != "monster" and _flat_dist(hero.global_position, _aggro_target.global_position) > 17.5:
			_aggro_target = null

	var target := _aggro_target

	# 若血量或法力偏低且不在近身英雄交火中，顺路拾取附近安全的塔下血包
	var need_sustain := hero.hp < hero.max_hp * 0.68 or (hero.resource_type == "mana" and hero.mana < hero.max_mana * 0.35)
	if need_sustain and (target == null or not target.is_hero() or _flat_dist(hero.global_position, target.global_position) > 8.5):
		if arena.has_method("get_nearest_heal_relic"):
			var relic_pos: Vector3 = arena.call("get_nearest_heal_relic", hero.global_position, hero.team, 14.0)
			if relic_pos != Vector3.INF and _get_unsafe_tower_at(relic_pos) == null:
				_move_along_nav(relic_pos, dt)
				return

	# 若收到集合信号且当前未进入近战交火
	if _rally_timer > 0.0 and target == null:
		if _flat_dist(hero.global_position, _rally_pos) > 4.0:
			_move_along_nav(_rally_pos, dt)
			return

	if target != null:
		var dist := _flat_dist(hero.global_position, target.global_position)
		var desired_range := hero.attack_range + target.unit_radius * 0.45
		if hero.hero_id == "zhugeliang":
			desired_range = maxf(4.8, desired_range - 0.6)
		elif hero.hero_id == "huangzhong":
			desired_range = maxf(6.2, desired_range - 0.5)
		elif hero.hero_id == "daqiao":
			desired_range = maxf(5.0, desired_range - 0.5)

		if hero.hero_id == "huangzhong" and hero.huangzhong_ult_timer > 0.0 and dist > 12.2 and hero.can_cast_skill(0):
			hero.cast_skill(0, hero.global_position)

		# 仅当自身需要踏入无兵线保护的敌方防御塔射程内时才在塔外等候
		var stand_pos := hero.global_position
		if dist > desired_range:
			var diff_t := target.global_position - hero.global_position
			var flat_t := Vector3(diff_t.x, 0.0, diff_t.z)
			if flat_t.length_squared() > 0.001:
				stand_pos = target.global_position - flat_t.normalized() * (desired_range * 0.85)
		var prof := _get_ai_profile()
		var unsafe_tw := _get_unsafe_tower_at(stand_pos)
		var allow_finish := bool(prof["allow_tower_dive"]) and target.is_hero() and target.hp < target.max_hp * 0.18 and hero.hp > hero.max_hp * 0.55 and dist <= desired_range + 2.2
		if unsafe_tw != null and not allow_finish:
			var safe_pos := _get_safe_outside_tower_pos(unsafe_tw)
			if _flat_dist(hero.global_position, safe_pos) > 1.2:
				_move_along_nav(safe_pos, dt)
			else:
				hero.walk_speed_norm = 0.0
			return

		# 英雄技能连招（受难度反应间隔调控）
		if _skill_react_timer <= 0.0:
			var react_gap: float = float(prof["skill_react"])
			if react_gap > 0.0:
				_skill_react_timer = react_gap
			if randf() <= float(prof["skill_rate"]):
				_try_hero_skills(target, dist, prof)

		# 马超优先拾取附近安全的冷晖枪
		if hero.hero_id == "machao" and not hero.machao_lunge_ready:
			var spear: Projectile = arena.find_nearest_machao_spear(hero)
			if spear != null and _flat_dist(hero.global_position, spear.global_position) < 7.5 and _get_unsafe_tower_at(spear.global_position) == null:
				_move_with_avoidance(spear.global_position - hero.global_position, dt)
				if dist <= hero.attack_range + 0.5:
					hero.perform_basic_attack(target)
				return

		if dist > desired_range:
			_move_along_nav(target.global_position, dt)
		else:
			# 普攻与走A微操
			hero.perform_basic_attack(target)
			if hero.hero_id == "guanyu":
				var raw_tan := Vector3(-(target.global_position.z - hero.global_position.z), 0.0, target.global_position.x - hero.global_position.x)
				var tangent := (raw_tan.normalized() if raw_tan.length_squared() > 0.001 else Vector3.RIGHT) * _strafe_sign
				_move_with_avoidance(tangent, dt)
			elif hero.hero_id == "zhugeliang" and dist < 3.6 and dist > 0.05:
				_move_with_avoidance(hero.global_position - target.global_position, dt)
			elif ((hero.hero_id == "huangzhong" and hero.huangzhong_ult_timer <= 0.0 and dist < 4.5) or (hero.hero_id == "daqiao" and dist < 3.5)) and dist > 0.05:
				_move_with_avoidance(hero.global_position - target.global_position, dt)
			else:
				hero.walk_speed_norm = 0.0
	else:
		# 沿兵线推进
		var advance_pos := _get_lane_advance_point()
		var unsafe_tw := _get_unsafe_tower_at(advance_pos)
		if unsafe_tw != null:
			advance_pos = _get_safe_outside_tower_pos(unsafe_tw)
		var d := _flat_dist(hero.global_position, advance_pos)
		if d > 1.8:
			_move_along_nav(advance_pos, dt)
		else:
			hero.walk_speed_norm = 0.0


func _move_along_nav(dest: Vector3, dt: float) -> void:
	_nav_timer -= dt
	if _nav_path.is_empty() or _nav_timer <= 0.0 or _nav_goal == Vector3.INF or _flat_dist(_nav_goal, dest) > 2.2:
		_nav_timer = 0.40
		_nav_goal = dest
		if arena and arena.has_method("find_nav_path"):
			_nav_path = arena.find_nav_path(hero.global_position, dest)
		else:
			_nav_path = [dest]
	while _nav_path.size() > 1 and _flat_dist(hero.global_position, _nav_path[0]) <= 0.9:
		_nav_path.remove_at(0)
	var next_wp: Vector3 = _nav_path[0] if _nav_path.size() > 0 else dest
	_move_with_avoidance(next_wp - hero.global_position, dt)


func _move_with_avoidance(raw_dir: Vector3, dt: float) -> void:
	var flat := Vector3(raw_dir.x, 0.0, raw_dir.z)
	if flat.length_squared() < 0.001:
		hero.walk_speed_norm = 0.0
		return
	var dir := flat.normalized()
	if _avoid_timer > 0.0:
		_avoid_timer -= dt
		dir = (dir + Vector3(-dir.z, 0.0, dir.x) * (_avoid_sign * 1.15)).normalized()
	var prev_pos := hero.global_position
	hero.move_in_dir(dir, dt)
	var moved := Vector2(hero.global_position.x - prev_pos.x, hero.global_position.z - prev_pos.z).length()
	var expected := hero.get_effective_move_speed() * dt
	if expected > 0.02 and moved < expected * 0.25:
		if _avoid_timer <= 0.0:
			_avoid_sign *= -1.0
		_avoid_timer = 0.55


func _predict_skillshot_pos(target: UnitBase, proj_speed: float, delay: float, max_range: float, prof: Dictionary) -> Vector3:
	var lead_factor: float = float(prof.get("lead_factor", 0.0))
	if lead_factor <= 0.01 or target.move_velocity.length_squared() < 0.04:
		return target.global_position
	var dist := _flat_dist(hero.global_position, target.global_position)
	var travel_t := clampf(delay + (dist / maxf(1.0, proj_speed)) * lead_factor, 0.0, 0.85)
	var pred := target.global_position + Vector3(target.move_velocity.x, 0.0, target.move_velocity.z) * travel_t
	var offset := Vector3(pred.x - hero.global_position.x, 0.0, pred.z - hero.global_position.z)
	if offset.length() > max_range:
		pred = hero.global_position + offset.normalized() * max_range
	if arena and arena.has_method("resolve_unit_position"):
		return arena.resolve_unit_position(pred, 0.4, false)
	return pred


func _has_zhuge_ult_blocker(target: UnitBase) -> bool:
	if arena == null:
		return false
	var a := Vector2(hero.global_position.x, hero.global_position.z)
	var b := Vector2(target.global_position.x, target.global_position.z)
	var ab := b - a
	var ab_len2 := ab.length_squared()
	if ab_len2 < 0.25:
		return false
	for h in arena.get_all_heroes():
		if not is_instance_valid(h) or not h.alive or h == target or h.team == hero.team or not h.is_visible_to(hero.team):
			continue
		var p := Vector2(h.global_position.x, h.global_position.z)
		var t := clampf((p - a).dot(ab) / ab_len2, 0.0, 1.0)
		if t > 0.05 and t < 0.96:
			var closest := a + ab * t
			if p.distance_to(closest) <= 1.25:
				return true
	return false


func _should_cast_teamfight_ult(target: UnitBase, radius: float, prof: Dictionary) -> bool:
	if float(prof.get("lead_factor", 0.0)) < 0.50:
		return true
	if arena != null and arena.get("is_1v1") == true:
		return true
	if target.hp < target.max_hp * 0.72 or hero.hp < hero.max_hp * 0.48:
		return true
	if arena != null:
		var near_heroes: Array = arena.get_units_in_radius(target.global_position, radius, hero.team, true, true)
		if near_heroes.size() >= 2:
			return true
	return false


func _try_hero_skills(target: UnitBase, dist: float, prof: Dictionary) -> void:
	if target.is_structure():
		if hero.hero_id == "liubei" and dist <= 6.0 and hero.can_cast_skill(0):
			hero.cast_skill(0, target.global_position)
		return

	match hero.hero_id:
		"liubei":
			if target.is_hero() and hero.hp < hero.max_hp * 0.72 and hero.can_cast_skill(2):
				hero.cast_skill(2, target.global_position)
			if dist <= 6.2 and hero.can_cast_skill(0):
				hero.cast_skill(0, target.global_position)
			if target.is_hero() and dist <= 6.4 and hero.can_cast_skill(1):
				hero.cast_skill(1, _predict_skillshot_pos(target, 22.0, 0.0, 6.4, prof))
		"guanyu":
			if target.is_hero() and hero.guanyu_is_charged and dist <= 8.5 and hero.can_cast_skill(2):
				hero.cast_skill(2, _predict_skillshot_pos(target, 21.0, 0.0, 8.5, prof))
			elif hero.guanyu_is_charged and dist <= 7.2 and hero.can_cast_skill(0):
				hero.cast_skill(0, _predict_skillshot_pos(target, 24.0, 0.0, 8.2, prof))
			elif not hero.guanyu_is_charged and dist <= 4.0 and hero.can_cast_skill(0):
				hero.cast_skill(0, target.global_position)
			if target.is_hero() and (hero.is_stunned() or (hero.guanyu_is_charged and dist <= 5.8)) and hero.can_cast_skill(1):
				hero.cast_skill(1, target.global_position)
		"machao":
			if dist <= 10.0 and hero.can_cast_skill(0):
				hero.cast_skill(0, _predict_skillshot_pos(target, 25.0, 0.0, 10.5, prof))
			if (target.is_hero() or target.unit_type == "monster") and dist <= 9.2 and hero.can_cast_skill(1):
				hero.cast_skill(1, _predict_skillshot_pos(target, 999.0, 0.34, 9.5, prof))
			if target.is_hero() and dist <= 11.0 and hero.can_cast_skill(2):
				if hero.machao_ult_timer > 0.0 or arena.find_nearest_machao_spear(hero) != null:
					hero.cast_skill(2, target.global_position)
		"zhangfei":
			if target.is_hero() and dist <= 9.0 and hero.can_cast_skill(2) and _should_cast_teamfight_ult(target, 4.5, prof):
				hero.cast_skill(2, _predict_skillshot_pos(target, 30.0, 0.0, 10.0, prof))
			if dist <= 4.1 and hero.can_cast_skill(0):
				hero.cast_skill(0, target.global_position)
			if target.is_hero() and dist <= 7.0 and hero.can_cast_skill(1):
				hero.cast_skill(1, target.global_position)
		"zhugeliang":
			if target.is_hero() and target.hp < target.max_hp * 0.48 and dist <= 12.0 and hero.can_cast_skill(2):
				if float(prof.get("lead_factor", 0.0)) < 0.60 or not _has_zhuge_ult_blocker(target):
					hero.cast_skill(2, target.global_position)
			if dist <= 9.0 and hero.can_cast_skill(0):
				hero.cast_skill(0, _predict_skillshot_pos(target, 22.0, 0.0, 9.5, prof))
			if target.is_hero() and dist <= 6.2 and hero.zhuge_e_charges >= 2 and hero.can_cast_skill(1):
				var away := hero.global_position - target.global_position
				var flat_away := Vector3(away.x, 0.0, away.z)
				var kite := hero.global_position + (flat_away.normalized() if flat_away.length_squared() > 0.001 else -hero.transform.basis.z) * 4.5 if dist < 4.0 else target.global_position
				hero.cast_skill(1, kite)
		"huangzhong":
			if target.is_hero() and hero.huangzhong_ult_timer <= 0.0 and hero.hp >= hero.max_hp * 0.38 and dist <= 10.5 and dist >= 4.2 and hero.can_cast_skill(2):
				hero.cast_skill(2, target.global_position)
			elif target.is_hero() and hero.huangzhong_ult_timer > 0.0 and (dist < 3.2 or hero.hp < hero.max_hp * 0.35) and hero.can_cast_skill(0):
				hero.cast_skill(0, target.global_position)
			elif dist <= 8.5 and hero.can_cast_skill(1):
				hero.cast_skill(1, _predict_skillshot_pos(target, 999.0, 0.65, 9.0, prof))
			if dist <= 7.0 and hero.huangzhong_ult_timer <= 0.0 and hero.can_cast_skill(0):
				hero.cast_skill(0, target.global_position)
		"daqiao":
			if target.is_hero() and dist <= 8.8 and hero.can_cast_skill(2) and _should_cast_teamfight_ult(target, 4.6, prof):
				hero.cast_skill(2, _predict_skillshot_pos(target, 999.0, 0.15, 9.0, prof))
			if dist <= 8.5 and hero.can_cast_skill(1):
				hero.cast_skill(1, _predict_skillshot_pos(target, 999.0, 0.10, 8.8, prof))
			if dist <= 9.0 and hero.can_cast_skill(0):
				hero.cast_skill(0, _predict_skillshot_pos(target, 22.0, 0.0, 9.5, prof))


func _select_best_target() -> UnitBase:
	var candidates: Array = arena.get_units_in_radius(hero.global_position, 13.5, hero.team, true, false)
	var prof := _get_ai_profile()
	var prefer_lasthit: bool = float(prof.get("lead_factor", 0.0)) >= 0.25
	var lasthit_thresh := maxf(80.0, hero.ad * 1.15)
	var best_hero: UnitBase = null
	var best_hero_score := -9999.0
	var best_other: UnitBase = null
	var best_other_d := 99999.0

	for u_raw in candidates:
		var u := u_raw as UnitBase
		if u == null or not u.is_visible_to(hero.team):
			continue
		var d: float = _flat_dist(hero.global_position, u.global_position)
		if u.is_hero():
			var hp_pct: float = u.hp / maxf(1.0, u.max_hp)
			var score: float = (1.0 - hp_pct) * 100.0 + (14.0 - d) * 4.0
			if score > best_hero_score:
				best_hero_score = score
				best_hero = u
		else:
			var weight: float = d
			if prefer_lasthit and u.unit_type == "minion" and u.hp <= lasthit_thresh:
				weight -= 6.5
			if u.is_structure():
				weight += 2.5
			if weight < best_other_d:
				best_other_d = weight
				best_other = u

	if best_hero != null:
		return best_hero
	return best_other


func _is_under_enemy_tower_aggro() -> bool:
	var towers: Array = arena.get_enemy_towers(hero.team)
	for t in towers:
		if t.alive and t.current_target == hero:
			return true
	return false


func _get_unsafe_tower_at(pos: Vector3) -> TowerUnit:
	var towers: Array = arena.get_enemy_towers(hero.team)
	for t in towers:
		if not t.alive:
			continue
		var d := _flat_dist(pos, t.global_position)
		if d <= t.attack_range + 1.0:
			if not arena.has_friendly_minions_in_radius(hero.team, t.global_position, t.attack_range):
				return t
	return null


func _get_safe_outside_tower_pos(tw: TowerUnit) -> Vector3:
	var fountain: Vector3 = arena.get_fountain_pos(hero.team)
	var raw := Vector3(fountain.x - tw.global_position.x, 0.0, fountain.z - tw.global_position.z)
	var dir := raw.normalized() if raw.length_squared() > 0.001 else Vector3(-1.0, 0.0, 0.0)
	var desired := tw.global_position + dir * (tw.attack_range + 2.4)
	if arena.has_method("resolve_unit_position"):
		return arena.resolve_unit_position(desired, hero.unit_radius, false)
	return desired


func _get_safe_standoff_point() -> Vector3:
	var towers: Array = arena.get_enemy_towers(hero.team)
	for t in towers:
		if t.alive and (t.current_target == hero or _flat_dist(hero.global_position, t.global_position) <= t.attack_range + 1.2):
			return _get_safe_outside_tower_pos(t)
	return _get_lane_anchor_behind_wave()


func _get_lane_advance_point() -> Vector3:
	if _waypoints.is_empty():
		return Vector3.ZERO
	# 找到沿路最靠前的安全点（不超过最前小兵或己方安全线）
	var best_idx := 0
	var best_d := 99999.0
	for i in _waypoints.size():
		var d := _flat_dist(hero.global_position, _waypoints[i])
		if d < best_d:
			best_d = d
			best_idx = i
	var next_idx := mini(_waypoints.size() - 1, best_idx + 1)
	return _waypoints[next_idx]


func _get_lane_anchor_behind_wave() -> Vector3:
	if _waypoints.is_empty():
		return arena.get_fountain_pos(hero.team)
	var best_idx := 0
	var best_d := 99999.0
	for i in _waypoints.size():
		var d := _flat_dist(hero.global_position, _waypoints[i])
		if d < best_d:
			best_d = d
			best_idx = i
	var prev_idx := maxi(0, best_idx - 1)
	return _waypoints[prev_idx]


func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
