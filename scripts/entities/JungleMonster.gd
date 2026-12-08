class_name JungleMonster
extends UnitBase

var camp_id: String = ""
var kind: String = "wolf" # "blue_buff", "red_buff", "wolf", "boar", "boss_overlord", "boss_tyrant", "boss_storm"
var home_pos: Vector3 = Vector3.ZERO
var leash_radius: float = 9.0
var respawn_duration: float = 45.0
var respawn_timer: float = 0.0
var gold_reward: int = 65
var exp_reward: float = 95.0
var current_target: UnitBase = null
var resetting: bool = false
var initial_sealed: bool = false
var boss_tier: int = 0 # 0=普通首领, 1=10分钟暗影进化, 2=20分钟风暴龙王


func setup(p_arena: Node3D, data: Dictionary) -> void:
	arena = p_arena
	camp_id = data["id"]
	kind = data["type"]
	unit_name = data["name"]
	team = GameState.TEAM_NEUTRAL
	unit_type = "monster"
	home_pos = Vector3(data["pos"].x, 0.0, data["pos"].z)
	global_position = home_pos

	_apply_monster_stats()
	hp = max_hp
	hp_regen = 0.0
	visual_root = HeroModelLoader.build_jungle_visual(kind, boss_tier)
	add_child(visual_root)
	bind_anim_nodes()

	# 5v5 峡谷暴君/主宰开局封印至 2:00 首刷，河道之灵 1:00 刷新（训练营除外）
	if is_boss() and arena != null and not bool(arena.get("is_1v1")) and not bool(arena.get("is_training")):
		initial_sealed = true
		alive = false
		visible = false
		respawn_timer = 120.0
	elif kind == "river_spirit" and arena != null and not bool(arena.get("is_1v1")) and not bool(arena.get("is_training")):
		initial_sealed = true
		alive = false
		visible = false
		respawn_timer = 60.0


func _apply_monster_stats() -> void:
	var m_time := float(arena.get("match_time")) if arena and arena.get("match_time") != null else 0.0
	match kind:
		"boss_overlord":
			if m_time >= 1200.0:
				boss_tier = 2
				kind = "boss_storm"
				unit_name = "风暴龙王"
				max_hp = 13800.0
				ad = 320.0
				armor = 165.0
				mr = 150.0
				gold_reward = 320
				exp_reward = 360.0
			elif m_time >= 600.0:
				boss_tier = 1
				unit_name = "暗影主宰"
				max_hp = 10400.0
				ad = 260.0
				armor = 148.0
				mr = 125.0
				gold_reward = 260
				exp_reward = 300.0
			else:
				boss_tier = 0
				unit_name = "主宰"
				max_hp = 7800.0
				ad = 215.0
				armor = 130.0
				mr = 110.0
				gold_reward = 220
				exp_reward = 260.0
			attack_range = 3.8
			attack_speed = 0.85
			move_speed = 4.6
			unit_radius = 1.45
			leash_radius = 9.5
			respawn_duration = 120.0 if boss_tier == 2 else 95.0
		"boss_storm":
			boss_tier = 2
			unit_name = "风暴龙王"
			max_hp = 13800.0
			ad = 320.0
			armor = 165.0
			mr = 150.0
			attack_range = 4.0
			attack_speed = 0.92
			move_speed = 4.7
			unit_radius = 1.55
			leash_radius = 9.5
			respawn_duration = 120.0
			gold_reward = 320
			exp_reward = 360.0
		"boss_tyrant":
			if m_time >= 600.0:
				boss_tier = 1
				unit_name = "暗影暴君"
				max_hp = 9600.0
				ad = 245.0
				armor = 138.0
				mr = 120.0
				gold_reward = 240
				exp_reward = 280.0
			else:
				boss_tier = 0
				unit_name = "暴君"
				max_hp = 7200.0
				ad = 200.0
				armor = 120.0
				mr = 105.0
				gold_reward = 200
				exp_reward = 240.0
			attack_range = 3.6
			attack_speed = 0.90
			move_speed = 4.6
			unit_radius = 1.40
			leash_radius = 9.5
			respawn_duration = 90.0
		"blue_buff", "red_buff":
			max_hp = 2900.0
			ad = 112.0
			armor = 75.0
			mr = 60.0
			attack_range = 2.8
			attack_speed = 0.85
			move_speed = 4.5
			unit_radius = 1.0
			leash_radius = 8.5
			respawn_duration = 55.0
			gold_reward = 105
			exp_reward = 140.0
		"river_spirit":
			max_hp = 1450.0
			ad = 25.0
			armor = 30.0
			mr = 30.0
			attack_range = 2.2
			attack_speed = 0.80
			move_speed = 5.0
			unit_radius = 0.72
			leash_radius = 7.5
			respawn_duration = 60.0
			gold_reward = 130
			exp_reward = 150.0
		_:
			max_hp = 1650.0
			ad = 78.0
			armor = 45.0
			mr = 35.0
			attack_range = 2.4
			attack_speed = 0.95
			move_speed = 4.8
			unit_radius = 0.78
			leash_radius = 8.0
			respawn_duration = 40.0
			gold_reward = 68
			exp_reward = 95.0


func is_boss() -> bool:
	return kind == "boss_overlord" or kind == "boss_tyrant" or kind == "boss_storm"


func take_damage(source: Node3D, raw_amount: float, dmg_type: String = "physical", is_crit: bool = false, tag: String = "") -> float:
	if resetting:
		return 0.0
	var dmg := super.take_damage(source, raw_amount, dmg_type, is_crit, tag)
	if alive and source != null and is_instance_valid(source) and source is UnitBase and source.team != GameState.TEAM_NEUTRAL:
		if current_target == null or not is_instance_valid(current_target) or not current_target.alive:
			current_target = source as UnitBase
	return dmg


func respawn_now() -> void:
	if is_boss():
		_apply_monster_stats()
		if visual_root and boss_tier > 0:
			var ext_tier_path := HeroModelLoader.resolve_jungle_model_path(kind, boss_tier)
			if ext_tier_path != "" and ext_tier_path != String(visual_root.get_meta("model_path", "")):
				visual_root.queue_free()
				visual_root = HeroModelLoader.build_jungle_visual(kind, boss_tier)
				add_child(visual_root)
				bind_anim_nodes()
			else:
				var s := 1.24 if boss_tier == 2 else 1.12
				visual_root.scale = Vector3.ONE * s
	alive = true
	initial_sealed = false
	hp = max_hp
	shield = 0.0
	shield_timer = 0.0
	if _shield_bubble:
		_shield_bubble.visible = false
	stun_timer = 0.0
	slow_timer = 0.0
	slow_pct = 0.0
	knockback_timer = 0.0
	knockback_vel = Vector3.ZERO
	burn_timer = 0.0
	_burn_tick_accum = 0.0
	revealed_timer = 0.0
	attack_cooldown = 0.0
	recent_hero_hits.clear()
	current_target = null
	resetting = false
	global_position = home_pos
	visible = true
	if is_boss() and arena and arena.has_method("on_boss_respawned"):
		arena.call("on_boss_respawned", self)


func _process(dt: float) -> void:
	if arena != null and arena.get("match_ended") == true:
		return
	if not alive:
		respawn_timer -= dt
		if respawn_timer <= 0.0:
			respawn_now()
		return

	_process_status(dt)
	update_visual_anim(dt)

	var dist_home := Vector2(global_position.x - home_pos.x, global_position.z - home_pos.z).length()
	if dist_home > leash_radius:
		resetting = true
		current_target = null

	if resetting:
		hp = minf(max_hp, hp + max_hp * 0.25 * dt)
		if dist_home <= 0.8:
			global_position = home_pos
			resetting = false
			hp = max_hp
			walk_speed_norm = 0.0
		else:
			move_in_dir(home_pos - global_position, dt, move_speed * 1.45)
		return

	if is_stunned():
		return

	if current_target != null and (not is_instance_valid(current_target) or not current_target.alive or Vector2(current_target.global_position.x - home_pos.x, current_target.global_position.z - home_pos.z).length() > leash_radius + 2.5):
		current_target = null

	if current_target != null:
		var d := Vector2(current_target.global_position.x - global_position.x, current_target.global_position.z - global_position.z).length()
		if d <= attack_range + current_target.unit_radius * 0.45:
			walk_speed_norm = 0.0
			face_dir(current_target.global_position - global_position)
			if attack_cooldown <= 0.0:
				trigger_attack_anim()
				current_target.take_damage(self, ad, "physical", false, "monster")
				if is_boss() and arena:
					var ring_col := Color(0.82, 0.45, 1.0) if kind == "boss_overlord" else Color(1.0, 0.72, 0.25)
					SkillVFX.spawn_ring(arena, global_position, 3.2, ring_col, 0.28)
					var near_foes: Array = arena.get_units_in_radius(global_position, 3.4, GameState.TEAM_NEUTRAL, true, true)
					for foe in near_foes:
						if foe != current_target and is_instance_valid(foe) and foe.alive:
							foe.take_damage(self, ad * 0.55, "physical", false, "boss_cleave")
				attack_cooldown = 1.0 / maxf(0.4, attack_speed)
		else:
			move_in_dir(current_target.global_position - global_position, dt)
	else:
		if dist_home > 0.6:
			move_in_dir(home_pos - global_position, dt)
		else:
			walk_speed_norm = 0.0
			hp = minf(max_hp, hp + max_hp * 0.08 * dt)
