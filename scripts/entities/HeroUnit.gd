class_name HeroUnit
extends UnitBase

const ArcanaData := preload("res://scripts/data/ArcanaData.gd")
const RECOVERY_DURATION := 30.0
const RECALL_DURATION := 4.0
const BUFF_AURA_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color;
uniform float marks = 3.0;

void fragment() {
	vec2 point = UV - vec2(0.5);
	float radius = length(point);
	float angle = atan(point.y, point.x);
	float ring = exp(-pow((radius - 0.365) / 0.034, 2.0));
	float edge = exp(-pow((radius - 0.365) / 0.007, 2.0));
	float pulse = 0.44 + 0.56 * pow(0.5 + 0.5 * cos(angle * marks), 6.0);
	float orbit = exp(-pow((radius - 0.41) / 0.012, 2.0));
	float sparks = pow(0.5 + 0.5 * cos(angle * marks + 0.7), 18.0);
	ALBEDO = tint.rgb;
	ALPHA = (ring * 0.24 + edge * 0.44 * pulse + orbit * 0.68 * sparks) * tint.a;
}
"""
static var _buff_aura_shader: Shader

signal stats_changed
signal skill_upgraded(slot: int)
signal item_purchased(item_id: String)

var hero_id: String = "liubei"
var hero_def: Dictionary = {}
var is_player: bool = false
var assigned_lane: String = "MID"
var ai_controller: Node = null

# 经济与等级
var gold: int = 350
var _gold_frac: float = 0.0
var total_gold_earned: int = 350
var exp: float = 0.0
var exp_to_next: float = 220.0
var skill_points: int = 1
var skill_levels: Array[int] = [0, 0, 0] # Q, E, R

# KDA 与连杀
var kills: int = 0
var deaths: int = 0
var assists: int = 0
var multi_kill_count: int = 0
var multi_kill_timer: float = 0.0
var kill_streak: int = 0
var last_shutdown_streak: int = 0
var hero_damage_dealt: float = 0.0
var towers_destroyed: int = 0
var respawn_timer: float = 0.0

# 装备与冷却
var equipment: Array[String] = []
var preordered_item_id: String = ""
var skill_cooldowns: Array[float] = [0.0, 0.0, 0.0]
var summoner_id: String = "flash"
var summoner_cd: float = 0.0
var recovery_cd: float = 0.0
var recall_timer: float = 0.0
var is_recalling: bool = false
var jungle_stacks: int = 0
var active_item_cd: float = 0.0
var support_aura_timer: float = 0.0
var portal_cd: float = 0.0
var portal_progress: float = 0.0
var storm_dragon_timer: float = 0.0
var _storm_shield_tick: float = 0.0
var _storm_bolt_tick: float = 0.0
var _tyrant_bolt_cd: float = 0.0
var _support_aura_tick: float = 0.0
var daqiao_gate_pos: Vector3 = Vector3.ZERO
var daqiao_gate_timer: float = 0.0

# 装备被动状态
var item_passives: Dictionary = {}
var spellblade_ready: bool = false
var spellblade_cd: float = 0.0
var spellblade_haste_timer: float = 0.0
var echo_cd: float = 0.0
var lifeline_cd: float = 0.0
var revive_cd: float = 0.0
var witch_shield_cd: float = 0.0
var frenzy_timer: float = 0.0
var _sunfire_tick_timer: float = 0.0
var _zhuge_beam_timer: float = 0.0

# 冲刺位移
var dash_active: bool = false
var dash_vel: Vector3 = Vector3.ZERO
var dash_timer: float = 0.0
var dash_hit_units: Dictionary = {}
var dash_damage: float = 0.0
var dash_dmg_type: String = "physical"
var dash_stun: float = 0.0
var dash_knockback: float = 0.0
var dash_radius: float = 1.6
var dash_reduce_cd_slot: int = -1

# === 5位三国英雄专属状态 ===
# 刘备
var liubei_passive_stacks: int = 0
var liubei_passive_timer: float = 0.0
var liubei_double_shot: bool = false
var liubei_double_shot_timer: float = 0.0
var liubei_speed_timer: float = 0.0
var liubei_ult_timer: float = 0.0

# 关羽
var guanyu_charge: float = 0.0
var guanyu_is_charged: bool = false
var guanyu_ult_timer: float = 0.0
var guanyu_speed_timer: float = 0.0

# 马超
var machao_lunge_ready: bool = false
var machao_lunge_timer: float = 0.0
var machao_speed_timer: float = 0.0
var machao_ult_timer: float = 0.0
var machao_recall_charges: int = 0
var machao_recall_lock: float = 0.0

# 张飞
var zhangfei_beast_timer: float = 0.0
var _zhangfei_horns: Node3D = null

# 诸葛亮
var zhuge_marks: int = 0
var zhuge_orbs: int = 0
var zhuge_orb_fire_timer: float = 0.0
var zhuge_e_charges: int = 3
var zhuge_e_recharge: float = 0.0
var zhuge_e_lock: float = 0.0
var zhuge_ult_channel: float = 0.0
var zhuge_ult_target: UnitBase = null
var zhuge_ult_rank: int = 1
var _zhuge_orb_meshes: Array[MeshInstance3D] = []
var _bagua_ring: Node3D = null
var _blue_aura: MeshInstance3D = null
var _red_aura: MeshInstance3D = null
var _epic_aura: MeshInstance3D = null
var _charge_aura: MeshInstance3D = null

# 黄忠 & 大乔专属状态
var huangzhong_passive_stacks: int = 0
var huangzhong_passive_timer: float = 0.0
var huangzhong_q_timer: float = 0.0
var huangzhong_ult_timer: float = 0.0
var _cannon_ring: Node3D = null

var daqiao_speed_timer: float = 0.0
var daqiao_aura_timer: float = 0.0
var ally_as_buff_timer: float = 0.0
var heal_speed_timer: float = 0.0
var fountain_speed_timer: float = 0.0
var _daqiao_aura_tick: float = 0.0


func setup(p_arena: Node3D, p_hero_id: String, p_team: int, p_player: bool, p_lane: String, p_summoner: String, start_pos: Vector3) -> void:
	arena = p_arena
	hero_id = p_hero_id
	hero_def = HeroData.get_hero(p_hero_id)
	team = p_team
	is_player = p_player
	assigned_lane = p_lane
	summoner_id = p_summoner
	unit_type = "hero"
	unit_name = hero_def["name"]
	unit_radius = 0.72
	resource_type = hero_def["resource_type"]
	global_position = Vector3(start_pos.x, 0.0, start_pos.z)

	var mode_1v1: bool = arena != null and arena.get("is_1v1") == true
	gold = 800 if mode_1v1 else 350
	total_gold_earned = gold

	var skin_id := GameState.get_hero_skin(hero_id) if is_player else ("epic" if (not is_player and float(GameState.get_ai_difficulty_config().get("think_interval", 0.22)) <= 0.15 and randf() < 0.35) else "default")
	visual_root = HeroModelLoader.build_hero_visual(hero_id, team, is_player, skin_id)
	ArcanaData.apply_skin_tint(visual_root, hero_id, skin_id)
	add_child(visual_root)
	bind_anim_nodes()
	_zhangfei_horns = visual_root.find_child("BeastHorns", true, false)
	_bagua_ring = visual_root.find_child("BaguaRing", true, false)
	_cannon_ring = visual_root.find_child("CannonRing", true, false)
	_build_buff_auras()

	if hero_id == "zhugeliang":
		_build_zhuge_orbs()

	recalc_stats()
	hp = max_hp
	if resource_type == "rage":
		mana = 50.0
	else:
		mana = max_mana


func _build_buff_auras() -> void:
	if visual_root == null:
		return
	_blue_aura = _add_buff_aura(2.59, 0.13, Color("5cd8ff"), 3)
	_red_aura = _add_buff_aura(2.92, 0.15, Color("ff8254"), 4)
	_epic_aura = _add_buff_aura(3.24, 0.17, Color("d490ff"), 6)
	if hero_id == "guanyu":
		_charge_aura = _add_buff_aura(2.95, 0.19, Color("60fbb0"), 2)


func _add_buff_aura(diameter: float, height: float, color: Color, marks: int) -> MeshInstance3D:
	if _buff_aura_shader == null:
		_buff_aura_shader = Shader.new()
		_buff_aura_shader.code = BUFF_AURA_SHADER
	var material := ShaderMaterial.new()
	material.shader = _buff_aura_shader
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("marks", float(marks))
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * diameter
	var aura := MeshInstance3D.new()
	aura.mesh = plane
	aura.material_override = material
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura.position.y = height
	aura.hide()
	visual_root.add_child(aura)
	return aura


func _build_zhuge_orbs() -> void:
	var mat := HeroMeshFactory.make_mat(Color(0.35, 0.88, 1.0), 0.1, 0.2, 2.2)
	for i in 5:
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.16
		sp.height = 0.32
		mi.mesh = sp
		mi.material_override = mat
		mi.visible = false
		visual_root.add_child(mi)
		_zhuge_orb_meshes.append(mi)


func _play_sfx(sfx_name: String, volume_db: float = -6.0, pitch_jitter: float = 0.06, min_interval: float = 0.05) -> void:
	if arena and arena.has_method("play_battle_sfx"):
		arena.call("play_battle_sfx", sfx_name, global_position, volume_db, pitch_jitter, min_interval)
	else:
		AudioSynth.play(sfx_name, volume_db, pitch_jitter, min_interval)


func has_jungle_item() -> bool:
	return item_passives.has("jungle_burn") or item_passives.has("jungle_atk") or item_passives.has("jungle_ap")


func has_support_item() -> bool:
	return item_passives.has("support_aura") or item_passives.has("support_roam")


func on_jungle_monster_killed(_monster: UnitBase) -> void:
	if not has_jungle_item():
		return
	if jungle_stacks < 15:
		jungle_stacks += 1
		recalc_stats()


func get_active_item_id() -> String:
	for priority_id in ["golden_orb", "sky_dome", "support_shield", "support_wolf"]:
		if equipment.has(priority_id):
			return priority_id
	for id in equipment:
		if ItemData.get_item(id).has("active"):
			return id
	return ""


func can_use_active_item() -> bool:
	if not alive or active_item_cd > 0.0:
		return false
	var id := get_active_item_id()
	if id == "":
		return false
	var act := String(ItemData.get_item(id).get("active", ""))
	if is_stunned() and act != "sky_shield":
		return false
	return true


func use_active_item() -> bool:
	if not can_use_active_item():
		return false
	var id := get_active_item_id()
	var item := ItemData.get_item(id)
	var act := String(item.get("active", ""))
	var cd := float(item.get("active_cd", 90.0))
	if arena and arena.get("training_no_cd") == true:
		cd = 0.0
	active_item_cd = cd
	match act:
		"stasis_gold":
			cleanse_cc()
			dash_active = false
			invulnerable_timer = maxf(invulnerable_timer, 1.5)
			SkillVFX.spawn_pillar(arena, global_position, 1.1, 4.5, Color(1.0, 0.90, 0.35), 1.4)
			SkillVFX.spawn_ring(arena, global_position, 2.2, Color(1.0, 0.90, 0.35), 1.4)
			if arena and arena.has_method("spawn_floating_text"):
				arena.spawn_floating_text(global_position + Vector3(0, 2.6, 0), "辉月无敌!", Color(1.0, 0.92, 0.42), 1.2)
			_play_sfx("shield", -4.0)
		"sky_shield":
			damage_reduction_pct = maxf(damage_reduction_pct, 0.35)
			damage_reduction_timer = maxf(damage_reduction_timer, 3.0)
			apply_shield(300.0 + ad * 0.50, 3.0)
			SkillVFX.spawn_ring(arena, global_position, 2.5, Color(0.45, 0.90, 1.0), 0.45)
			if arena and arena.has_method("spawn_floating_text"):
				arena.spawn_floating_text(global_position + Vector3(0, 2.6, 0), "纯净苍穹 -35%伤!", Color(0.45, 0.92, 1.0), 1.15)
			_play_sfx("shield", -5.0)
		"rescue_shield":
			var sh := 520.0 + float(level) * 75.0
			var allies: Array = arena.get_units_in_radius(global_position, 7.5, team, false, true) if arena else [self]
			for a in allies:
				if a is HeroUnit:
					var ah := a as HeroUnit
					ah.apply_shield(sh, 3.5)
					ah.heal_speed_timer = maxf(ah.heal_speed_timer, 2.0)
					ah.recalc_stats()
			SkillVFX.spawn_ring(arena, global_position, 6.5, Color(1.0, 0.86, 0.35), 0.45)
			if arena and arena.has_method("spawn_floating_text"):
				arena.spawn_floating_text(global_position + Vector3(0, 2.6, 0), "救赎护盾!", Color(1.0, 0.88, 0.38), 1.2)
			_play_sfx("shield", -5.0)
		"wolf_rush":
			var allies: Array = arena.get_units_in_radius(global_position, 10.5, team, false, true) if arena else [self]
			for a in allies:
				if a is HeroUnit:
					(a as HeroUnit).wolf_rush_timer = maxf((a as HeroUnit).wolf_rush_timer, 4.0)
			SkillVFX.spawn_ring(arena, global_position, 7.5, Color(0.75, 0.50, 1.0), 0.45)
			if arena and arena.has_method("spawn_floating_text"):
				arena.spawn_floating_text(global_position + Vector3(0, 2.6, 0), "奔狼狂飙!", Color(0.82, 0.62, 1.0), 1.2)
			_play_sfx("ult", -6.0)
	stats_changed.emit()
	return true


func use_daqiao_gate() -> bool:
	if not alive or daqiao_gate_timer <= 0.0 or is_stunned() or arena == null:
		return false
	daqiao_gate_timer = 0.0
	SkillVFX.spawn_pillar(arena, global_position, 1.0, 4.0, Color(0.30, 0.90, 0.98), 0.4)
	global_position = arena.resolve_unit_position(daqiao_gate_pos + Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5)), unit_radius, false)
	SkillVFX.spawn_pillar(arena, global_position, 1.2, 4.5, Color(0.35, 0.95, 1.0), 0.5)
	if arena.has_method("_update_bushes_and_visibility"):
		arena.call("_update_bushes_and_visibility")
	_play_sfx("water", -5.0)
	stats_changed.emit()
	return true


func has_item_passive(passive_id: String) -> bool:
	return item_passives.has(passive_id)


func is_frenzy_active() -> bool:
	return frenzy_timer > 0.0


func recalc_stats() -> void:
	var st: Dictionary = hero_def["stats"]
	var lv_off := float(level - 1)
	var old_max_hp := max_hp

	max_hp = float(st["max_hp"]) + float(st["hp_growth"]) * lv_off
	max_mana = float(st["max_mana"]) + float(st["mana_growth"]) * lv_off
	hp_regen = float(st["hp_regen"]) + 0.6 * lv_off
	mana_regen = float(st["mana_regen"]) + 0.3 * lv_off
	ad = float(st["ad"]) + float(st["ad_growth"]) * lv_off
	ap = float(st["ap"]) + float(st["ap_growth"]) * lv_off
	armor = float(st["armor"]) + float(st["armor_growth"]) * lv_off
	mr = float(st["mr"]) + float(st["mr_growth"]) * lv_off
	attack_speed = float(st["attack_speed"]) + float(st["as_growth"]) * lv_off
	attack_range = float(st["attack_range"])
	move_speed = float(st["move_speed"])
	crit_chance = 0.0
	crit_dmg = 1.75
	cdr = 0.0
	armor_pen = 0.0
	armor_pen_pct = 0.0
	magic_pen = 0.0
	magic_pen_pct = 0.0
	life_steal = 0.0
	spell_vamp = 0.0
	tenacity = 0.0

	var arcana_ms_pct := 0.0
	var apply_arcana := is_player or float(GameState.get_ai_difficulty_config().get("think_interval", 0.22)) <= 0.16
	if apply_arcana:
		var apage := GameState.get_hero_arcana(hero_id) if is_player else ArcanaData.get_preset(ArcanaData.default_preset_for_hero(hero_id))
		var atot := ArcanaData.get_arcana_totals(apage)
		ad += float(atot.get("ad", 0.0))
		ap += float(atot.get("ap", 0.0))
		max_hp += float(atot.get("max_hp", 0.0))
		armor += float(atot.get("armor", 0.0))
		hp_regen += float(atot.get("hp_regen", 0.0))
		armor_pen += float(atot.get("armor_pen", 0.0))
		magic_pen += float(atot.get("magic_pen", 0.0))
		attack_speed += float(atot.get("attack_speed", 0.0))
		crit_chance += float(atot.get("crit_chance", 0.0))
		cdr += float(atot.get("cdr", 0.0))
		life_steal += float(atot.get("life_steal", 0.0))
		spell_vamp += float(atot.get("spell_vamp", 0.0))
		arcana_ms_pct = float(atot.get("move_speed_pct", 0.0))

	item_passives.clear()
	for id in equipment:
		var item := ItemData.get_item(id)
		if item.is_empty():
			continue
		var istats: Dictionary = item.get("stats", {})
		max_hp += float(istats.get("max_hp", 0.0))
		max_mana += float(istats.get("max_mana", 0.0))
		mana_regen += float(istats.get("mana_regen", 0.0))
		ad += float(istats.get("ad", 0.0))
		ap += float(istats.get("ap", 0.0))
		armor += float(istats.get("armor", 0.0))
		mr += float(istats.get("mr", 0.0))
		attack_speed += float(istats.get("attack_speed", 0.0))
		move_speed += float(istats.get("move_speed", 0.0))
		crit_chance += float(istats.get("crit_chance", 0.0))
		crit_dmg += float(istats.get("crit_dmg", 0.0))
		cdr += float(istats.get("cdr", 0.0))
		armor_pen += float(istats.get("armor_pen", 0.0))
		armor_pen_pct = maxf(armor_pen_pct, float(istats.get("armor_pen_pct", 0.0)))
		magic_pen += float(istats.get("magic_pen", 0.0))
		magic_pen_pct = maxf(magic_pen_pct, float(istats.get("magic_pen_pct", 0.0)))
		life_steal += float(istats.get("life_steal", 0.0))
		spell_vamp += float(istats.get("spell_vamp", 0.0))
		tenacity = minf(0.60, tenacity + float(istats.get("tenacity", 0.0)))
		if item.has("passive"):
			item_passives[item["passive"]] = true

	if jungle_stacks > 0:
		if item_passives.has("jungle_burn"):
			max_hp += float(jungle_stacks) * 80.0
		if item_passives.has("jungle_atk"):
			ad += float(jungle_stacks) * 4.5
			attack_speed += float(jungle_stacks) * 0.015
		if item_passives.has("jungle_ap"):
			ap += float(jungle_stacks) * 9.0

	if item_passives.has("support_aura") or support_aura_timer > 0.0:
		attack_speed += 0.25
		cdr += 0.10

	if item_passives.has("scholar"):
		ap *= 1.30

	# 蓝红双Buff与史诗Buff
	if blue_buff_timer > 0.0:
		cdr += 0.20
	if tyrant_buff_timer > 0.0:
		ad += 45.0
		ap += 75.0
	if overlord_buff_timer > 0.0:
		max_hp += 400.0
		hp_regen += 16.0
	if storm_dragon_timer > 0.0:
		ad += 80.0
		ap += 120.0
		move_speed *= 1.10

	if arcana_ms_pct > 0.0:
		move_speed *= (1.0 + arcana_ms_pct)

	# 狂暴召唤师技能
	if frenzy_timer > 0.0:
		life_steal += 0.30
		spell_vamp += 0.30
		tenacity = minf(0.70, tenacity + 0.25)

	# 英雄专属加成
	if hero_id == "liubei":
		armor += float(liubei_passive_stacks) * 8.0
		armor_pen += float(liubei_passive_stacks) * 10.0
		if liubei_speed_timer > 0.0:
			move_speed *= 1.35
		if liubei_ult_timer > 0.0 and shield > 0.0:
			var r_rank := maxi(1, skill_levels[2])
			ad += 85.0 + 40.0 * float(r_rank - 1)
	elif hero_id == "guanyu":
		if guanyu_is_charged:
			move_speed *= 1.20
		if guanyu_speed_timer > 0.0:
			move_speed *= 1.25
	elif hero_id == "machao":
		if machao_lunge_ready:
			attack_range = 5.4
	elif hero_id == "zhangfei":
		if zhangfei_beast_timer > 0.0:
			ad += 120.0
			armor += 160.0
			mr += 110.0
			move_speed *= 1.18
			attack_range = 3.4
	elif hero_id == "huangzhong":
		ad += float(huangzhong_passive_stacks) * 12.0
		crit_chance += float(huangzhong_passive_stacks) * 0.06
		if huangzhong_q_timer > 0.0:
			ad += 60.0
			move_speed *= 1.40
		if huangzhong_ult_timer > 0.0:
			var r_rank := maxi(1, skill_levels[2])
			armor += 160.0 + 40.0 * float(r_rank - 1)
			mr += 160.0 + 40.0 * float(r_rank - 1)
			ad *= 1.12
			attack_range = 11.5
	elif hero_id == "daqiao":
		if daqiao_speed_timer > 0.0:
			move_speed *= 1.15

	if heal_speed_timer > 0.0:
		move_speed *= 1.30
	if ally_as_buff_timer > 0.0:
		attack_speed += 0.45
	if omen_debuff_timer > 0.0:
		attack_speed = maxf(0.4, attack_speed * 0.75)

	cdr = clampf(cdr, 0.0, 0.40)
	crit_chance = clampf(crit_chance, 0.0, 0.90)

	if old_max_hp > 0.0 and max_hp > old_max_hp:
		hp += (max_hp - old_max_hp)
	hp = minf(hp, max_hp)
	if resource_type == "mana":
		mana = minf(mana, max_mana)
	stats_changed.emit()


func gain_gold(amount: int, play_sfx: bool = true) -> void:
	if amount <= 0:
		return
	var actual := amount
	if not is_player and team != GameState.TEAM_BLUE:
		var mult := float(GameState.get_ai_difficulty_config().get("enemy_gold_mult", 1.0))
		if absf(mult - 1.0) > 0.001:
			var exact := float(amount) * mult + _gold_frac
			actual = int(floor(exact))
			_gold_frac = exact - float(actual)
			if actual <= 0:
				return
	gold += actual
	total_gold_earned += actual
	if is_player and play_sfx:
		AudioSynth.play("coin", -12.0, 0.04, 0.12)
	stats_changed.emit()


func gain_exp(amount: float) -> void:
	if not alive or level >= 15:
		return
	var actual := amount
	if not is_player and team != GameState.TEAM_BLUE:
		actual *= float(GameState.get_ai_difficulty_config().get("enemy_exp_mult", 1.0))
	exp += actual
	while exp >= exp_to_next and level < 15:
		exp -= exp_to_next
		level += 1
		exp_to_next = 220.0 + float(level - 1) * 95.0
		skill_points += 1
		recalc_stats()
		hp = minf(max_hp, hp + max_hp * 0.14)
		if resource_type == "mana":
			mana = minf(max_mana, mana + max_mana * 0.20)
		if is_player or ai_controller != null:
			if not is_player or GameState.auto_level_skills:
				auto_upgrade_skill()
		if is_player:
			AudioSynth.play("level_up", -7.0, 0.02, 0.2)
			SkillVFX.spawn_ring(arena, global_position, 3.2, Color(1.0, 0.88, 0.35), 0.45)
			if arena and arena.has_method("spawn_floating_text"):
				arena.spawn_floating_text(global_position + Vector3(0, 2.8, 0), "升级 Lv.%d!" % level, Color(1.0, 0.90, 0.30), 1.3)
	stats_changed.emit()


func can_upgrade_skill(slot: int) -> bool:
	if skill_points <= 0 or slot < 0 or slot > 2:
		return false
	if slot == 2:
		var max_r := 0
		if level >= 4:
			max_r = 1
		if level >= 8:
			max_r = 2
		if level >= 12:
			max_r = 3
		return skill_levels[2] < max_r
	return skill_levels[slot] < 6 and skill_levels[slot] < int(ceil(float(level) / 2.0)) + 1


func upgrade_skill(slot: int) -> bool:
	if not can_upgrade_skill(slot):
		return false
	skill_points -= 1
	skill_levels[slot] += 1
	skill_upgraded.emit(slot)
	stats_changed.emit()
	return true


func auto_upgrade_skill() -> void:
	if skill_points <= 0:
		return
	if can_upgrade_skill(2):
		upgrade_skill(2)
	elif skill_levels[0] <= skill_levels[1] and can_upgrade_skill(0):
		upgrade_skill(0)
	elif can_upgrade_skill(1):
		upgrade_skill(1)
	elif can_upgrade_skill(0):
		upgrade_skill(0)


func get_consumed_components(item_id: String) -> Array[String]:
	var avail: Array[String] = equipment.duplicate()
	var consumed: Array[String] = []
	_match_recipe_recursive(item_id, avail, consumed)
	return consumed


func _match_recipe_recursive(item_id: String, avail: Array[String], consumed: Array[String]) -> void:
	var item := ItemData.get_item(item_id)
	var reqs: Array = item.get("builds_from", [])
	for req_raw in reqs:
		var req_id: String = String(req_raw)
		var pos := avail.find(req_id)
		if pos >= 0:
			avail.remove_at(pos)
			consumed.append(req_id)
		else:
			_match_recipe_recursive(req_id, avail, consumed)


func get_item_effective_cost(item_id: String) -> int:
	var item := ItemData.get_item(item_id)
	if item.is_empty():
		return 0
	var base_cost: int = int(item["cost"])
	var discount: int = 0
	for comp_id in get_consumed_components(item_id):
		var cdef := ItemData.get_item(comp_id)
		discount += int(cdef.get("cost", 0))
	return maxi(0, base_cost - discount)


func can_buy_item(item_id: String) -> bool:
	var item := ItemData.get_item(item_id)
	if item.is_empty():
		return false
	if equipment.has(item_id):
		return false
	var consumed := get_consumed_components(item_id)
	if equipment.size() - consumed.size() + 1 > 6:
		return false
	return gold >= get_item_effective_cost(item_id)


func buy_item(item_id: String) -> bool:
	if not can_buy_item(item_id):
		return false
	var net_cost := get_item_effective_cost(item_id)
	var consumed := get_consumed_components(item_id)
	gold -= net_cost
	for comp_id in consumed:
		var pos := equipment.find(comp_id)
		if pos >= 0:
			equipment.remove_at(pos)
	equipment.append(item_id)
	if preordered_item_id == item_id:
		preordered_item_id = ""
	recalc_stats()
	item_purchased.emit(item_id)
	if is_player:
		AudioSynth.play("coin", -7.0, 0.02, 0.05)
	return true


func set_preorder_item(item_id: String) -> void:
	if item_id == "" or equipment.has(item_id) or preordered_item_id == item_id:
		preordered_item_id = ""
	elif not ItemData.get_item(item_id).is_empty():
		preordered_item_id = item_id
	if is_player:
		AudioSynth.play("ui_click", -8.0, 0.03, 0.04)
	stats_changed.emit()


func sell_item(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= equipment.size():
		return false
	var item := ItemData.get_item(equipment[slot_idx])
	equipment.remove_at(slot_idx)
	gold += int(round(float(item.get("cost", 500)) * 0.6))
	recalc_stats()
	stats_changed.emit()
	return true


func _push_preorder_components(item_id: String, out: Array[String], depth: int = 0) -> void:
	if out.size() >= 2 or depth > 3:
		return
	var reqs: Array = ItemData.get_item(item_id).get("builds_from", [])
	for req_raw in reqs:
		var req_id: String = String(req_raw)
		if equipment.has(req_id):
			continue
		if can_buy_item(req_id):
			if not out.has(req_id):
				out.append(req_id)
				return
		else:
			_push_preorder_components(req_id, out, depth + 1)
			var fits_or_combines := equipment.size() < 6 or not get_consumed_components(req_id).is_empty()
			if fits_or_combines and not out.has(req_id) and out.size() < 2:
				out.append(req_id)
				return


func _promote_or_swap(list: Array[String], item_id: String, target_idx: int) -> void:
	if equipment.has(item_id):
		return
	var cur := list.find(item_id)
	if cur >= 0:
		if cur > target_idx:
			list.remove_at(cur)
			list.insert(target_idx, item_id)
	elif target_idx < list.size() and not equipment.has(list[target_idx]) and list[target_idx] != "immortal_mail":
		list[target_idx] = item_id


func get_adaptive_build_order() -> Array[String]:
	if is_player:
		return GameState.get_hero_build(hero_id)
	var out: Array[String] = []
	for id_raw in hero_def.get("recommended_items", []):
		out.append(String(id_raw))
	if assigned_lane == "JUNGLE" and not is_player:
		var j_item := "jungle_staff" if hero_id == "zhugeliang" else ("jungle_axe" if hero_id == "zhangfei" else "jungle_blade")
		_promote_or_swap(out, j_item, 1)
	if (hero_id == "daqiao" or hero_id == "zhangfei") and out.size() >= 5 and assigned_lane == "BOT":
		_promote_or_swap(out, "support_shield", 1)
	if team == GameState.TEAM_BLUE or arena == null or out.size() < 5:
		return out
	if float(GameState.get_ai_difficulty_config().get("think_interval", 0.22)) > 0.16:
		return out
	var ap_threats := 0
	var max_ap := 0.0
	var armor_tanks := 0
	var mr_sum := 0.0
	var foe_cnt := 0
	for h in arena.get_all_heroes():
		if not is_instance_valid(h) or h.team == team:
			continue
		foe_cnt += 1
		mr_sum += h.mr
		if h.ap >= 220.0 or h.hero_id == "zhugeliang":
			ap_threats += 1
		max_ap = maxf(max_ap, h.ap)
		if h.armor >= 200.0:
			armor_tanks += 1
	if foe_cnt == 0:
		return out
	var avg_mr := mr_sum / float(foe_cnt)
	if (hero_id == "zhugeliang" or hero_id == "daqiao") and avg_mr >= 145.0:
		_promote_or_swap(out, "void_staff", 2)
	if (hero_id == "liubei" or hero_id == "machao" or hero_id == "huangzhong" or hero_id == "guanyu") and armor_tanks >= 2:
		_promote_or_swap(out, "breaker", 2)
	if (ap_threats >= 2 or max_ap >= 320.0) and not out.has("witch_cloak") and hero_id != "zhugeliang" and hero_id != "huangzhong":
		_promote_or_swap(out, "witch_cloak", 4)
	return out


func get_recommended_next_items() -> Array[String]:
	var rec: Array[String] = get_adaptive_build_order()
	var targets: Array[String] = []
	if preordered_item_id != "" and not equipment.has(preordered_item_id) and not ItemData.get_item(preordered_item_id).is_empty():
		targets.append(preordered_item_id)
	for id_raw in rec:
		var id: String = String(id_raw)
		if not equipment.has(id) and not targets.has(id):
			targets.append(id)
	if targets.is_empty():
		return targets
	var primary: String = targets[0]
	var out: Array[String] = []
	if can_buy_item(primary):
		out.append(primary)
	else:
		_push_preorder_components(primary, out)
		if not out.has(primary) and out.size() < 2:
			out.append(primary)
	for tid in targets:
		if not out.has(tid) and out.size() < 2:
			out.append(tid)
	return out


func ai_manage_late_items() -> void:
	if equipment.size() < 6 or gold < 1600:
		return
	var rec := get_recommended_next_items()
	for id in rec:
		if can_buy_item(id):
			buy_item(id)
			return
	# 若6格均被非成装散件卡住无法合成，卖掉最便宜的非成装散件以腾出升级空间
	var cheapest_idx := -1
	var cheapest_cost := 999999
	for i in equipment.size():
		var item := ItemData.get_item(equipment[i])
		if int(item.get("tier", 3)) < 3:
			var c := int(item.get("cost", 500))
			if c < cheapest_cost:
				cheapest_cost = c
				cheapest_idx = i
	if cheapest_idx >= 0:
		sell_item(cheapest_idx)


func get_skill_dynamic_summary(slot: int) -> String:
	if slot < 0 or slot > 2:
		return ""
	var r := float(maxi(1, skill_levels[slot]) - 1)
	var prefix := "Lv.1预期" if skill_levels[slot] == 0 else "当前数值"
	match hero_id:
		"liubei":
			match slot:
				0: return "%s：下2次射击各额外附带 %d 物理伤害并提速35%%" % [prefix, int(round(ad * 0.38))]
				1: return "%s：冲刺伤害 %d 物理（命中减少2秒冷却）" % [prefix, int(round(210.0 + 48.0 * r + ad * 0.90))]
				2: return "%s：初始护盾 %d | 期间攻击+%d" % [prefix, int(round(1100.0 + 400.0 * r + ad * 1.15)), int(round(85.0 + 40.0 * r))]
		"guanyu":
			match slot:
				0:
					if guanyu_is_charged:
						return "%s：冲锋劈斩 %d 物理伤害" % [prefix, int(round(340.0 + 75.0 * r + ad * 1.45))]
					return "%s：旋风伤害 %d 物理（冲锋姿态可提升至 %d）" % [prefix, int(round(240.0 + 55.0 * r + ad * 1.10)), int(round(340.0 + 75.0 * r + ad * 1.45))]
				1: return "%s：解控并加速（冲锋踩踏伤害 %d 物理）" % [prefix, int(round(270.0 + 60.0 * r + ad * 1.10))]
				2: return "%s：全军冲锋10秒（冲锋碰撞 %d 物理）" % [prefix, int(round(360.0 + 115.0 * r + ad * 1.35))]
		"machao":
			match slot:
				0: return "%s：投枪伤害 %d 物理并落枪触发强化突刺" % [prefix, int(round(250.0 + 55.0 * r + ad * 1.0))]
				1: return "%s：天降标枪 %d 物理并减速30%%" % [prefix, int(round(240.0 + 52.0 * r + ad * 0.95))]
				2: return "%s：每次收枪贯穿 %d 物理 + 强化突刺约 %d 物理" % [prefix, int(round(240.0 + 65.0 * r + ad * 0.85)), int(round(ad * 1.15 + get_effective_move_speed() * (22.0 + float(level) * 1.8)))]
		"zhangfei":
			var beast := zhangfei_beast_timer > 0.0
			match slot:
				0: return "%s：横扫/重砸 %d 物理" % [prefix, int(round((330.0 + 68.0 * r + ad * 1.25) if beast else (230.0 + 48.0 * r + ad * 0.95)))]
				1:
					if beast:
						return "%s：狂兽跃击 %d 物理" % [prefix, int(round(330.0 + 70.0 * r + ad * 1.15))]
					return "%s：自身护盾 %d | 友军护盾 %d" % [prefix, int(round(400.0 + 100.0 * r + max_hp * 0.08)), int(round((400.0 + 100.0 * r + max_hp * 0.08) * 0.85))]
				2: return "%s：怒吼伤害 %d 物理 | 护盾 %d" % [prefix, int(round(440.0 + 130.0 * r + ad * 1.2)), int(round(max_hp * 0.40))]
		"zhugeliang":
			match slot:
				0: return "%s：单波 %d 法术（多波命中后续40%%伤害）" % [prefix, int(round(240.0 + 48.0 * r + ap * 0.52))]
				1: return "%s：起落法阵 %d 法术（重叠次击50%%）" % [prefix, int(round(200.0 + 40.0 * r + ap * 0.50))]
				2: return "%s：元气弹 %d 法术 + 目标已损生命26%%" % [prefix, int(round(420.0 + 125.0 * r + ap * 0.72))]
		"huangzhong":
			match slot:
				0: return "%s：攻防提速，攻击+%d（收炮获 %d 护盾）" % [prefix, 60, int(round(320.0 + ad * 0.60))]
				1: return "%s：雷阵爆破 %d 物理 | 自身护盾 %d" % [prefix, int(round(230.0 + 50.0 * r + ad * 0.90)), int(round(340.0 + 60.0 * r + ad * 0.55))]
				2: return "%s：架炮双抗+%d | 炮击首目标 %d 物理 + 60%%溅射" % [prefix, int(round(160.0 + 40.0 * r)), int(round(ad * 1.18))]
		"daqiao":
			var heal_v := 100.0 + float(level) * 10.0 + 22.0 * r + ap * 0.25
			match slot:
				0: return "%s：海潮 %d 法术 | 被动回血 %d" % [prefix, int(round(240.0 + 50.0 * r + ap * 0.65)), int(round(heal_v))]
				1: return "%s：潮汐 %d 法术 | 群体护盾 %d" % [prefix, int(round(250.0 + 52.0 * r + ap * 0.70)), int(round(300.0 + 60.0 * r + ap * 0.55))]
				2: return "%s：漩涡 %d 法术 | 全队护盾 %d（攻速+45%%）" % [prefix, int(round(380.0 + 95.0 * r + ap * 0.90)), int(round(440.0 + 140.0 * r + ap * 0.75))]
	return ""


func get_skill_cd_max(slot: int) -> float:
	if arena and arena.get("training_no_cd") == true:
		return 0.0
	var sk: Dictionary = hero_def["skills"][slot]
	var cds: Array = sk["cd"]
	var rank := clampi(skill_levels[slot], 1, cds.size())
	return float(cds[rank - 1]) * (1.0 - cdr)


func get_skill_cost(slot: int) -> float:
	if arena and arena.get("training_no_cd") == true:
		return 0.0
	var sk: Dictionary = hero_def["skills"][slot]
	return float(sk["cost"])


func can_cast_skill(slot: int) -> bool:
	if not alive:
		return false
	if is_stunned() and not (hero_id == "guanyu" and slot == 1):
		return false
	if slot < 0 or slot > 2:
		return false
	# 1级自动学Q/E便利处理
	if skill_levels[slot] == 0:
		if not can_upgrade_skill(slot):
			return false
	# 诸葛亮E技能多段充能
	if hero_id == "zhugeliang" and slot == 1:
		return zhuge_e_charges > 0 and zhuge_e_lock <= 0.0 and mana >= get_skill_cost(slot)
	# 马超R收枪阶段
	if hero_id == "machao" and slot == 2 and machao_ult_timer > 0.0 and machao_recall_charges > 0:
		return machao_recall_lock <= 0.0 and arena != null and arena.find_nearest_machao_spear(self) != null
	if skill_cooldowns[slot] > 0.0:
		return false
	if hero_id == "zhangfei" and slot == 2:
		return mana >= 100.0
	if resource_type == "mana" and mana < get_skill_cost(slot):
		return false
	return true


func _process(dt: float) -> void:
	if arena != null and arena.get("match_ended") == true:
		return
	if not alive:
		respawn_timer -= dt
		if respawn_timer <= 0.0:
			respawn_at_fountain()
		return

	var prev_buff_mask := (1 if blue_buff_timer > 0.0 else 0) | (2 if tyrant_buff_timer > 0.0 else 0) | (4 if overlord_buff_timer > 0.0 else 0)
	_process_status(dt)
	var cur_buff_mask := (1 if blue_buff_timer > 0.0 else 0) | (2 if tyrant_buff_timer > 0.0 else 0) | (4 if overlord_buff_timer > 0.0 else 0)
	if prev_buff_mask != cur_buff_mask:
		recalc_stats()
	_process_hero_timers(dt)
	_process_dash(dt)
	if walk_speed_norm <= 0.01 and not dash_active:
		move_velocity = Vector3.ZERO
	update_visual_anim(dt)

	if _bagua_ring:
		_bagua_ring.rotation.y += dt * 1.4
	if _blue_aura:
		_blue_aura.visible = blue_buff_timer > 0.0
		if _blue_aura.visible:
			_blue_aura.rotation.y += dt * 2.0
	if _red_aura:
		_red_aura.visible = red_buff_timer > 0.0
		if _red_aura.visible:
			_red_aura.rotation.y -= dt * 2.2
	if _epic_aura:
		_epic_aura.visible = tyrant_buff_timer > 0.0 or overlord_buff_timer > 0.0
		if _epic_aura.visible:
			_epic_aura.rotation.y += dt * 2.6
	if _charge_aura:
		_charge_aura.visible = guanyu_is_charged
		if _charge_aura.visible:
			_charge_aura.rotation.y += dt * 3.2
	if _cannon_ring:
		_cannon_ring.visible = huangzhong_ult_timer > 0.0
		if _cannon_ring.visible:
			_cannon_ring.rotation.y += dt * 1.8


func get_effective_move_speed() -> float:
	var spd := super.get_effective_move_speed()
	if spd > 0.0:
		if spellblade_haste_timer > 0.0:
			spd *= 1.12
		if daqiao_aura_timer > 0.0:
			spd *= 1.12
		if fountain_speed_timer > 0.0:
			spd *= 1.40
		if hero_id == "machao" and machao_speed_timer > 0.0:
			spd *= (1.0 + 0.42 * (machao_speed_timer / 2.5))
		if hero_id == "huangzhong" and huangzhong_ult_timer > 0.0:
			spd *= 0.35
	return spd


func _process_hero_timers(dt: float) -> void:
	if daqiao_aura_timer > 0.0:
		daqiao_aura_timer = maxf(0.0, daqiao_aura_timer - dt)
	if ally_as_buff_timer > 0.0:
		ally_as_buff_timer -= dt
		if ally_as_buff_timer <= 0.0:
			recalc_stats()
	if multi_kill_timer > 0.0:
		multi_kill_timer -= dt
		if multi_kill_timer <= 0.0:
			multi_kill_count = 0

	for i in 3:
		if skill_cooldowns[i] > 0.0:
			skill_cooldowns[i] = maxf(0.0, skill_cooldowns[i] - dt)
	if summoner_cd > 0.0:
		summoner_cd = maxf(0.0, summoner_cd - dt)
	if recovery_cd > 0.0:
		recovery_cd = maxf(0.0, recovery_cd - dt)
	if active_item_cd > 0.0:
		active_item_cd = maxf(0.0, active_item_cd - dt)
	if portal_cd > 0.0:
		portal_cd = maxf(0.0, portal_cd - dt)
	if daqiao_gate_timer > 0.0:
		daqiao_gate_timer = maxf(0.0, daqiao_gate_timer - dt)
	if support_aura_timer > 0.0:
		support_aura_timer -= dt
		if support_aura_timer <= 0.0:
			recalc_stats()
	if _tyrant_bolt_cd > 0.0:
		_tyrant_bolt_cd = maxf(0.0, _tyrant_bolt_cd - dt)
	if storm_dragon_timer > 0.0:
		storm_dragon_timer -= dt
		_storm_shield_tick -= dt
		if _storm_shield_tick <= 0.0:
			_storm_shield_tick = 5.0
			apply_shield(max_hp * 0.20, 5.0)
		_storm_bolt_tick -= dt
		if _storm_bolt_tick <= 0.0 and arena != null:
			_storm_bolt_tick = 1.2
			var storm_foes: Array = arena.get_units_in_radius(global_position, 7.5, team, true, false)
			var best_storm: UnitBase = null
			var best_sd := 99999.0
			for u in storm_foes:
				if not is_instance_valid(u) or not u.alive or u.is_structure() or not u.is_visible_to(team):
					continue
				var d := Vector2(u.global_position.x - global_position.x, u.global_position.z - global_position.z).length()
				if u.is_hero():
					d -= 10.0
				if d < best_sd:
					best_sd = d
					best_storm = u
			if best_storm != null:
				var sdmg := maxf(120.0, best_storm.max_hp * 0.04)
				if best_storm.unit_type == "monster":
					sdmg = minf(sdmg, 480.0)
				SkillVFX.spawn_beam(arena, global_position + Vector3(0, 1.8, 0), best_storm.global_position + Vector3(0, 1.0, 0), 0.14, Color(0.45, 0.96, 1.0), 0.22)
				SkillVFX.spawn_impact(arena, best_storm.global_position + Vector3.UP * 1.1, Vector3.UP, 1.0, "true", false)
				best_storm.take_damage(self, sdmg, "true", false, "storm_lightning")
		if storm_dragon_timer <= 0.0:
			recalc_stats()
	if arena and arena.get("training_no_cd") == true:
		skill_cooldowns = [0.0, 0.0, 0.0]
		summoner_cd = 0.0
		active_item_cd = 0.0
		recovery_cd = 0.0
		zhuge_e_lock = 0.0
		zhuge_e_charges = 3
		machao_recall_lock = 0.0
		if resource_type == "mana":
			mana = max_mana
		elif resource_type == "rage":
			mana = 100.0
	if has_item_passive("support_aura") and arena:
		_support_aura_tick -= dt
		if _support_aura_tick <= 0.0:
			_support_aura_tick = 0.5
			var allies: Array = arena.get_units_in_radius(global_position, 8.5, team, false, true)
			for a in allies:
				if a != self and a is HeroUnit:
					var ah := a as HeroUnit
					var had := ah.support_aura_timer > 0.0
					ah.support_aura_timer = 1.0
					if not had:
						ah.recalc_stats()

	if spellblade_cd > 0.0:
		spellblade_cd = maxf(0.0, spellblade_cd - dt)
	if spellblade_haste_timer > 0.0:
		spellblade_haste_timer = maxf(0.0, spellblade_haste_timer - dt)
	if echo_cd > 0.0:
		echo_cd = maxf(0.0, echo_cd - dt)
	if lifeline_cd > 0.0:
		lifeline_cd = maxf(0.0, lifeline_cd - dt)
	if revive_cd > 0.0:
		revive_cd = maxf(0.0, revive_cd - dt)
	if witch_shield_cd > 0.0:
		witch_shield_cd = maxf(0.0, witch_shield_cd - dt)

	if heal_speed_timer > 0.0:
		heal_speed_timer -= dt
		if heal_speed_timer <= 0.0:
			recalc_stats()

	if fountain_speed_timer > 0.0:
		fountain_speed_timer = maxf(0.0, fountain_speed_timer - dt)

	if frenzy_timer > 0.0:
		frenzy_timer -= dt
		if frenzy_timer <= 0.0:
			recalc_stats()

	# 红莲斗篷范围灼烧
	if has_item_passive("burn"):
		_sunfire_tick_timer += dt
		if _sunfire_tick_timer >= 0.5:
			_sunfire_tick_timer = fmod(_sunfire_tick_timer, 0.5)
			var nearby: Array = arena.get_units_in_radius(global_position, 3.6, team, true, false)
			for u in nearby:
				u.take_damage(self, max_hp * 0.011, "magic", false, "burn")
	else:
		_sunfire_tick_timer = 0.0

	# 魔女斗篷脱战护盾
	var now := Time.get_ticks_msec() * 0.001
	if has_item_passive("magic_shield") and now - last_combat_time > 6.0 and witch_shield_cd <= 0.0:
		witch_shield_cd = 15.0
		apply_shield(400.0 + float(level) * 65.0, 12.0)

	# 泉水回血回蓝与回城读条
	if arena and arena.has_method("is_in_fountain") and arena.is_in_fountain(self):
		hp = minf(max_hp, hp + max_hp * 0.22 * dt)
		if resource_type == "mana":
			mana = minf(max_mana, mana + max_mana * 0.25 * dt)

	if is_recalling:
		recall_timer -= dt
		if recall_timer <= 0.0:
			is_recalling = false
			_complete_recall()

	# 英雄专属机制逐帧更新
	match hero_id:
		"liubei":
			if liubei_passive_timer > 0.0:
				liubei_passive_timer -= dt
				if liubei_passive_timer <= 0.0:
					liubei_passive_stacks = 0
					recalc_stats()
			if liubei_double_shot_timer > 0.0:
				liubei_double_shot_timer -= dt
				if liubei_double_shot_timer <= 0.0:
					liubei_double_shot = false
			if liubei_speed_timer > 0.0:
				liubei_speed_timer -= dt
				if liubei_speed_timer <= 0.0:
					recalc_stats()
			if liubei_ult_timer > 0.0:
				liubei_ult_timer -= dt
				if liubei_ult_timer <= 0.0 or shield <= 0.0:
					liubei_ult_timer = 0.0
					unstoppable_timer = 0.0
					recalc_stats()
		"guanyu":
			if guanyu_ult_timer > 0.0:
				guanyu_ult_timer -= dt
			if guanyu_speed_timer > 0.0:
				guanyu_speed_timer -= dt
				if guanyu_speed_timer <= 0.0:
					recalc_stats()
			if is_stunned() or (slow_timer > 0.0 and slow_pct >= 0.30):
				_reset_guanyu_charge()
			elif walk_speed_norm > 0.18:
				var rate := 88.0 if guanyu_ult_timer > 0.0 else 44.0
				guanyu_charge = minf(100.0, guanyu_charge + rate * dt)
				if guanyu_charge >= 100.0 and not guanyu_is_charged:
					guanyu_is_charged = true
					recalc_stats()
					SkillVFX.spawn_ring(arena, global_position, 2.2, Color(0.25, 0.95, 0.55), 0.3)
			else:
				if guanyu_charge > 0.0 and walk_speed_norm <= 0.05:
					guanyu_charge = maxf(0.0, guanyu_charge - 55.0 * dt)
					if guanyu_charge < 99.0 and guanyu_is_charged:
						guanyu_is_charged = false
						recalc_stats()
		"machao":
			if machao_speed_timer > 0.0:
				machao_speed_timer = maxf(0.0, machao_speed_timer - dt)
			if machao_lunge_timer > 0.0:
				machao_lunge_timer -= dt
				if machao_lunge_timer <= 0.0:
					machao_lunge_ready = false
					recalc_stats()
			if machao_recall_lock > 0.0:
				machao_recall_lock -= dt
			if machao_ult_timer > 0.0:
				machao_ult_timer -= dt
				if machao_ult_timer <= 0.0:
					machao_recall_charges = 0
					skill_cooldowns[2] = get_skill_cd_max(2)
		"zhangfei":
			if resource_type == "rage" and mana < 100.0 and zhangfei_beast_timer <= 0.0:
				mana = minf(100.0, mana + 2.5 * dt)
			if zhangfei_beast_timer > 0.0:
				zhangfei_beast_timer -= dt
				if zhangfei_beast_timer <= 0.0:
					_set_zhangfei_beast(false)
		"zhugeliang":
			if zhuge_e_lock > 0.0:
				zhuge_e_lock -= dt
			if zhuge_e_charges < 3:
				zhuge_e_recharge -= dt
				if zhuge_e_recharge <= 0.0:
					zhuge_e_charges += 1
					zhuge_e_recharge = get_skill_cd_max(1) if zhuge_e_charges < 3 else 0.0
			_update_zhuge_orbs(dt)
			if zhuge_ult_channel > 0.0:
				if zhuge_ult_target == null or not is_instance_valid(zhuge_ult_target) or not zhuge_ult_target.alive:
					zhuge_ult_channel = 0.0
					_zhuge_beam_timer = 0.0
					zhuge_ult_target = null
					skill_cooldowns[2] *= 0.20
					stats_changed.emit()
				else:
					zhuge_ult_channel -= dt
					_zhuge_beam_timer += dt
					if _zhuge_beam_timer >= 0.16:
						_zhuge_beam_timer = fmod(_zhuge_beam_timer, 0.16)
						SkillVFX.spawn_beam(arena, global_position + Vector3(0, 1.4, 0), zhuge_ult_target.global_position + Vector3(0, 1.2, 0), 0.14, Color(0.35, 0.85, 1.0), 0.16)
					if zhuge_ult_channel <= 0.0:
						_zhuge_beam_timer = 0.0
						_launch_zhuge_spirit_bomb()
		"huangzhong":
			if huangzhong_passive_timer > 0.0:
				huangzhong_passive_timer -= dt
				if huangzhong_passive_timer <= 0.0:
					huangzhong_passive_stacks = 0
					recalc_stats()
			if huangzhong_q_timer > 0.0:
				huangzhong_q_timer -= dt
				if huangzhong_q_timer <= 0.0:
					recalc_stats()
			if huangzhong_ult_timer > 0.0:
				huangzhong_ult_timer -= dt
				if huangzhong_ult_timer <= 0.0:
					recalc_stats()
		"daqiao":
			if daqiao_speed_timer > 0.0:
				daqiao_speed_timer -= dt
				if daqiao_speed_timer <= 0.0:
					recalc_stats()
			_daqiao_aura_tick += dt
			if _daqiao_aura_tick >= 0.30 and arena:
				_daqiao_aura_tick = 0.0
				var allies: Array = arena.get_units_in_radius(global_position, 6.8, team, false, true)
				for a in allies:
					if a is HeroUnit:
						(a as HeroUnit).daqiao_aura_timer = 0.45


func _process_dash(dt: float) -> void:
	if not dash_active:
		return
	dash_timer -= dt
	translate_planar(dash_vel * dt)

	if dash_damage > 0.0 and arena:
		var enemies: Array = arena.get_units_in_radius(global_position, dash_radius, team, true, false)
		for e in enemies:
			if dash_hit_units.has(e):
				continue
			dash_hit_units[e] = true
			e.take_damage(self, dash_damage, dash_dmg_type, false, "dash")
			if dash_stun > 0.0 and e.alive:
				e.apply_stun(dash_stun)
			if dash_knockback > 0.0 and e.alive:
				e.apply_knockback(dash_vel, dash_knockback, 0.25)
			if dash_reduce_cd_slot >= 0 and e.is_hero():
				skill_cooldowns[dash_reduce_cd_slot] = maxf(0.0, skill_cooldowns[dash_reduce_cd_slot] - 2.0)
				dash_reduce_cd_slot = -1

	if dash_timer <= 0.0:
		dash_active = false
		dash_vel = Vector3.ZERO


func _reset_guanyu_charge() -> void:
	if guanyu_charge > 0.0 or guanyu_is_charged:
		guanyu_charge = 0.0
		guanyu_is_charged = false
		recalc_stats()


func _set_zhangfei_beast(active: bool) -> void:
	if visual_root:
		var target_s := Vector3.ONE * (1.38 if active else 1.0)
		visual_root.scale = target_s
	if _zhangfei_horns:
		_zhangfei_horns.visible = active
	if not active:
		zhangfei_beast_timer = 0.0
	recalc_stats()


func _update_zhuge_orbs(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.004
	for i in _zhuge_orb_meshes.size():
		var m := _zhuge_orb_meshes[i]
		m.visible = i < zhuge_orbs
		if m.visible:
			var ang := t + (TAU * float(i) / maxf(1.0, float(zhuge_orbs)))
			m.position = Vector3(cos(ang) * 1.15, 1.55 + sin(t * 2.0 + float(i)) * 0.12, sin(ang) * 1.15)

	if zhuge_orbs <= 0:
		return
	zhuge_orb_fire_timer -= dt
	if zhuge_orb_fire_timer <= 0.0:
		var target := _find_zhuge_orb_target()
		if target != null:
			zhuge_orbs -= 1
			zhuge_orb_fire_timer = 0.36
			var dmg := 130.0 + float(level) * 14.0 + ap * 0.36
			var proj := Projectile.acquire(arena)
			proj.setup_targeted(arena, self, target, dmg, "magic", 18.5, Color(0.38, 0.88, 1.0), 0.24, false, "zhuge_orb")
			_play_sfx("magic", -12.0, 0.08, 0.1)


func _find_zhuge_orb_target() -> UnitBase:
	if arena == null:
		return null
	var candidates: Array = arena.get_units_in_radius(global_position, 8.2, team, true, false)
	var best_hero: UnitBase = null
	var best_hero_d := 99999.0
	var best_other: UnitBase = null
	var best_other_d := 99999.0
	for u in candidates:
		if u.is_structure() or not u.is_visible_to(team):
			continue
		var d := Vector2(u.global_position.x - global_position.x, u.global_position.z - global_position.z).length()
		if u.is_hero():
			if d < best_hero_d:
				best_hero_d = d
				best_hero = u
		else:
			if d < best_other_d:
				best_other_d = d
				best_other = u
	return best_hero if best_hero != null else best_other


func _add_zhuge_mark(amount: int = 1) -> void:
	zhuge_marks += amount
	if zhuge_marks >= 5:
		zhuge_marks -= 5
		zhuge_orbs = 5
		zhuge_orb_fire_timer = 0.08
		SkillVFX.spawn_ring(arena, global_position, 2.5, Color(0.40, 0.90, 1.0), 0.32)
		if arena and arena.has_method("spawn_floating_text"):
			arena.spawn_floating_text(global_position + Vector3(0, 2.5, 0), "策谋之印!", Color(0.45, 0.92, 1.0))


func on_machao_pickup_spear() -> void:
	machao_lunge_ready = true
	machao_lunge_timer = 5.0
	machao_speed_timer = 2.5
	attack_cooldown = 0.0
	recalc_stats()
	_play_sfx("spear", -9.0, 0.05, 0.06)


func on_projectile_landed(target: UnitBase, tag: String, killed_target: bool) -> void:
	if tag == "zhuge_q" and target != null:
		_add_zhuge_mark(1)
	elif tag == "zhuge_ult":
		if killed_target and target.is_hero():
			zhuge_marks = 0
			zhuge_orbs = 5
			zhuge_orb_fire_timer = 0.05
			skill_cooldowns[2] *= 0.20
			if arena and arena.has_method("spawn_floating_text"):
				arena.spawn_floating_text(global_position + Vector3(0, 2.8, 0), "元气斩杀 · 大招返还!", Color(0.42, 0.92, 1.0), 1.25)
	elif tag == "machao_q" and killed_target:
		# 击杀继续贯通
		pass


func trigger_echo_passive(impact_pos: Vector3) -> void:
	if not alive or echo_cd > 0.0 or not has_item_passive("echo") or arena == null:
		return
	echo_cd = 5.0
	var echo_dmg := 120.0 + ap * 0.40
	SkillVFX.spawn_burst_orb(arena, impact_pos, 2.2, Color(0.60, 0.48, 1.0), 0.30)
	var foes: Array = arena.get_units_in_radius(impact_pos, 2.8, team, true, false)
	for f in foes:
		f.take_damage(self, echo_dmg, "magic", false, "echo")


func on_hit_item_reactions(attacker: UnitBase, final_dmg: float, dmg_type: String, tag: String) -> void:
	if has_item_passive("omen") and attacker != self:
		attacker.apply_slow(0.30, 2.5)
		attacker.omen_debuff_timer = maxf(attacker.omen_debuff_timer, 2.5)
		attacker.recalc_stats()
	if has_item_passive("thorns") and dmg_type == "physical" and tag != "thorns" and not attacker.is_structure():
		attacker.take_damage(self, final_dmg * 0.25, "magic", false, "thorns")
	if has_item_passive("lifeline") and lifeline_cd <= 0.0 and alive and hp > 0.0 and hp < max_hp * 0.30:
		lifeline_cd = 90.0
		cleanse_cc()
		apply_shield(500.0 + ap * 0.75, 4.0)
		SkillVFX.spawn_ring(arena, global_position, 2.4, Color(1.0, 0.85, 0.35), 0.35)


func try_revive_passive() -> bool:
	if has_item_passive("revive") and revive_cd <= 0.0:
		revive_cd = 120.0
		hp = max_hp * 0.50
		cleanse_cc()
		invulnerable_timer = 2.0
		SkillVFX.spawn_pillar(arena, global_position, 1.4, 5.0, Color(1.0, 0.88, 0.38), 0.7)
		if arena and arena.has_method("spawn_floating_text"):
			arena.spawn_floating_text(global_position + Vector3(0, 2.8, 0), "贤者庇护复活!", Color(1.0, 0.90, 0.35), 1.3)
		return true
	return false


func take_damage(source: Node3D, raw_amount: float, dmg_type: String = "physical", is_crit: bool = false, tag: String = "") -> float:
	if is_player and arena and arena.get("training_god_mode") == true:
		return 0.0
	if is_recalling and source != null and is_instance_valid(source) and source is UnitBase:
		var su := source as UnitBase
		if su.is_hero() or su.is_structure():
			is_recalling = false
			recall_timer = 0.0
			if is_player and arena and arena.has_method("spawn_floating_text"):
				arena.spawn_floating_text(global_position + Vector3(0, 2.4, 0), "回城被打断!", Color(1.0, 0.45, 0.35), 1.15)
	if fountain_speed_timer > 0.0 and source != null and is_instance_valid(source) and source is HeroUnit and (source as HeroUnit).team != team:
		fountain_speed_timer = 0.0

	var dealt := super.take_damage(source, raw_amount, dmg_type, is_crit, tag)
	var eff_dmg := _last_effective_damage

	# 刘备大招伤害转化护盾（在原有护盾基础上叠加吸收量，上限为 150% 最大生命值）
	if source != null and is_instance_valid(source) and source is HeroUnit:
		var hu := source as HeroUnit
		if is_hero():
			hu.hero_damage_dealt += eff_dmg
		if hu.hero_id == "liubei" and hu.liubei_ult_timer > 0.0 and is_hero():
			var gain := eff_dmg * 0.50
			var cap := hu.max_hp * 1.5
			if hu.shield < cap:
				hu.add_shield(minf(gain, cap - hu.shield), 4.5)

	# 张飞受击攒狂意
	if hero_id == "zhangfei" and resource_type == "rage" and source != null and is_instance_valid(source) and source is UnitBase:
		if (source as UnitBase).is_hero():
			mana = minf(100.0, mana + 4.0)

	return dealt


# === 普攻执行 ===
func perform_basic_attack(target: UnitBase) -> bool:
	if not alive or is_stunned() or attack_cooldown > 0.0 or target == null or not target.alive:
		return false
	is_recalling = false
	if fountain_speed_timer > 0.0 and target.is_hero():
		fountain_speed_timer = 0.0
	face_dir(target.global_position - global_position)
	trigger_attack_anim()

	var base_cd := 1.0 / clampf(attack_speed, 0.4, 2.5)
	attack_cooldown = base_cd

	var is_crit := randf() < crit_chance
	var dmg_mult := crit_dmg if is_crit else 1.0
	if is_crit:
		_play_sfx("crit", -9.0, 0.05, 0.06)
	var bonus_phys := 0.0
	var used_spellblade := false
	if spellblade_ready:
		spellblade_ready = false
		used_spellblade = true
		spellblade_haste_timer = 2.0
		bonus_phys += ad * 0.80
		SkillVFX.spawn_ring(arena, global_position, 1.8, Color(1.0, 0.85, 0.35), 0.22)

	match hero_id:
		"liubei":
			_liubei_fire_pellets(target, is_crit, dmg_mult, bonus_phys)
			if liubei_double_shot:
				liubei_double_shot = false
				liubei_double_shot_timer = 0.0
				var t_ref := target
				get_tree().create_timer(0.14, false).timeout.connect(func():
					if is_instance_valid(self) and is_instance_valid(arena) and arena.get("match_ended") != true and alive and is_instance_valid(t_ref) and t_ref.alive:
						_liubei_fire_pellets(t_ref, false, 1.0, 0.0)
				)
		"guanyu":
			if guanyu_is_charged:
				guanyu_charge = 0.0
				guanyu_is_charged = false
				recalc_stats()
				var raw_d := Vector3(target.global_position.x - global_position.x, 0.0, target.global_position.z - global_position.z)
				var d := raw_d.normalized() if raw_d.length_squared() > 0.0004 else -transform.basis.z
				_start_dash(d, 18.0, 0.22, 0.0, 0.0, 0.0, 2.0)
				var pct_bonus := target.max_hp * 0.10
				if target.unit_type == "monster":
					pct_bonus = minf(pct_bonus, 420.0)
				var dmg := (ad * 1.15 * dmg_mult) + pct_bonus + bonus_phys
				if target.is_structure():
					dmg = ad * 1.1 * dmg_mult
				target.take_damage(self, dmg, "physical", is_crit, "guanyu_charge_aa")
				if target.alive and not target.is_structure():
					target.apply_knockback(d, 13.0, 0.32)
				SkillVFX.spawn_slash_arc(arena, global_position, d, 4.0, 2.4, Color(0.25, 0.95, 0.55), 0.24)
				_play_sfx("heavy_hit", -6.0)
			else:
				var dmg := ad * dmg_mult + bonus_phys
				_apply_aa_extras(target, dmg, is_crit)
				SkillVFX.spawn_slash_arc(arena, global_position, target.global_position - global_position, 2.8, 1.6, Color(0.25, 0.90, 0.50), 0.18)
				_play_sfx("slash", -8.0)
		"machao":
			if machao_lunge_ready:
				machao_lunge_ready = false
				machao_lunge_timer = 0.0
				recalc_stats()
				var raw_d := Vector3(target.global_position.x - global_position.x, 0.0, target.global_position.z - global_position.z)
				var dist := raw_d.length()
				var d := raw_d / dist if dist > 0.01 else -transform.basis.z
				translate_planar(d * minf(dist + 0.5, 4.4))
				var lunge_dmg := (ad * 1.15 + get_effective_move_speed() * (22.0 + float(level) * 1.8)) * dmg_mult + bonus_phys
				_apply_aa_extras(target, lunge_dmg, is_crit)
				heal(120.0 + ad * 0.35)
				SkillVFX.spawn_beam(arena, global_position - d * 3.5 + Vector3(0, 1.0, 0), global_position + Vector3(0, 1.0, 0), 0.28, Color(0.45, 0.95, 1.0), 0.25)
				_play_sfx("spear", -6.0)
			else:
				_apply_aa_extras(target, ad * dmg_mult + bonus_phys, is_crit)
				SkillVFX.spawn_slash_arc(arena, global_position, target.global_position - global_position, 2.8, 0.9, Color(0.65, 0.95, 1.0), 0.16)
				_play_sfx("spear", -9.0)
		"zhangfei":
			var dmg := (ad * (1.25 if zhangfei_beast_timer > 0.0 else 1.0)) * dmg_mult + bonus_phys
			_apply_aa_extras(target, dmg, is_crit)
			if zhangfei_beast_timer > 0.0:
				var nearby: Array = arena.get_units_in_radius(target.global_position, 2.6, team, true, false)
				for u in nearby:
					u.apply_slow(0.35, 1.2)
			if resource_type == "rage" and zhangfei_beast_timer <= 0.0:
				mana = minf(100.0, mana + 7.0)
			SkillVFX.spawn_slash_arc(arena, global_position, target.global_position - global_position, 2.8, 1.8, Color(0.95, 0.45, 0.20), 0.18)
			_play_sfx("heavy_hit" if zhangfei_beast_timer > 0.0 else "slash", -8.0)
		"zhugeliang":
			var zdmg := ad * dmg_mult + bonus_phys
			if has_item_passive("doomsday") and not target.is_structure():
				zdmg += minf(280.0, target.hp * 0.06)
			var proj := Projectile.acquire(arena)
			proj.setup_targeted(arena, self, target, zdmg, "magic" if used_spellblade else "physical", 20.0, Color(0.42, 0.84, 1.0), 0.22, is_crit, "aa")
			if red_buff_timer > 0.0 and not target.is_structure():
				proj.slow_pct = 0.20
				proj.slow_dur = 1.5
				proj.burn_dps = 45.0 + float(level) * 8.0
				proj.burn_dur = 2.0
			_play_sfx("magic", -12.0)
		"huangzhong":
			huangzhong_passive_stacks = mini(5, huangzhong_passive_stacks + 1)
			huangzhong_passive_timer = 4.0
			recalc_stats()
			var turret_on := huangzhong_ult_timer > 0.0
			var dmg := (ad * (1.18 if turret_on else 1.0) + (target.max_hp * 0.02 if turret_on and not target.is_structure() else 0.0)) * dmg_mult + bonus_phys
			if has_item_passive("doomsday") and not target.is_structure():
				dmg += minf(280.0, target.hp * 0.06)
			var proj := Projectile.acquire(arena)
			var col := Color(1.0, 0.48, 0.16) if turret_on else Color(1.0, 0.82, 0.28)
			proj.setup_targeted(arena, self, target, dmg, "physical", 24.0 if turret_on else 26.0, col, 0.40 if turret_on else 0.22, is_crit, "huangzhong_cannon" if turret_on else "aa")
			if turret_on:
				proj.splash_radius = 3.2
				proj.splash_ratio = 0.60
				proj.splash_color = Color(1.0, 0.50, 0.18)
				SkillVFX.spawn_ring(arena, global_position, 1.8, col, 0.20)
			if red_buff_timer > 0.0 and not target.is_structure():
				proj.slow_pct = 0.20
				proj.slow_dur = 1.5
				proj.burn_dps = 45.0 + float(level) * 8.0
				proj.burn_dur = 2.0
			_play_sfx("cannon" if turret_on else "spear", -8.0)
		"daqiao":
			var ddmg := ad * dmg_mult + bonus_phys
			if has_item_passive("doomsday") and not target.is_structure():
				ddmg += minf(280.0, target.hp * 0.06)
			var proj := Projectile.acquire(arena)
			proj.setup_targeted(arena, self, target, ddmg, "magic" if used_spellblade else "physical", 20.0, Color(0.28, 0.92, 0.90), 0.23, is_crit, "aa")
			if red_buff_timer > 0.0 and not target.is_structure():
				proj.slow_pct = 0.20
				proj.slow_dur = 1.5
				proj.burn_dps = 45.0 + float(level) * 8.0
				proj.burn_dur = 2.0
			_play_sfx("magic", -12.0)

	if tyrant_buff_timer > 0.0:
		try_trigger_tyrant_lightning(target)

	return true


func try_trigger_tyrant_lightning(primary_target: UnitBase) -> bool:
	if tyrant_buff_timer <= 0.0 or _tyrant_bolt_cd > 0.0 or primary_target == null or not is_instance_valid(primary_target) or primary_target.is_structure() or arena == null:
		return false
	_tyrant_bolt_cd = 2.5
	var bolt_dmg := 95.0 + float(level) * 14.0
	var origin_pt := primary_target.global_position
	if primary_target.alive:
		SkillVFX.spawn_beam(arena, global_position + Vector3(0, 1.3, 0), origin_pt + Vector3(0, 1.0, 0), 0.12, Color(1.0, 0.86, 0.30), 0.18)
		primary_target.take_damage(self, bolt_dmg, "magic", false, "tyrant_bolt")
	var chained := 0
	for u in arena.get_units_in_radius(origin_pt, 4.8, team, true, false):
		if not is_instance_valid(u) or u == primary_target or not u.alive or u.is_structure():
			continue
		SkillVFX.spawn_beam(arena, origin_pt + Vector3(0, 1.0, 0), u.global_position + Vector3(0, 1.0, 0), 0.10, Color(1.0, 0.86, 0.30), 0.18)
		u.take_damage(self, bolt_dmg * 0.70, "magic", false, "tyrant_bolt")
		chained += 1
		if chained >= 2:
			break
	return true


func _liubei_fire_pellets(target: UnitBase, is_crit: bool, dmg_mult: float, bonus_phys: float) -> void:
	var raw_d := Vector3(target.global_position.x - global_position.x, 0.0, target.global_position.z - global_position.z)
	var dir := raw_d.normalized() if raw_d.length_squared() > 0.0004 else -transform.basis.z
	var angles := [-0.26, -0.09, 0.09, 0.26]
	for idx in angles.size():
		var a: float = angles[idx]
		var pdir := dir.rotated(Vector3.UP, a)
		var pellet_dmg := (ad * 0.38 * dmg_mult) + (bonus_phys * 0.25)
		if idx == 1 and has_item_passive("doomsday") and not target.is_structure():
			pellet_dmg += minf(280.0, target.hp * 0.05)
		var proj := Projectile.acquire(arena)
		proj.setup_linear(arena, self, global_position, pdir, attack_range + 1.2, 26.0, 0.72, pellet_dmg, "physical", Color(1.0, 0.82, 0.30), false, "liubei_pellet")
		proj.is_crit = is_crit and idx == 1
		if red_buff_timer > 0.0 and idx == 1:
			proj.slow_pct = 0.20
			proj.slow_dur = 1.5
			proj.burn_dps = 45.0 + float(level) * 8.0
			proj.burn_dur = 2.0
	liubei_passive_stacks = mini(12, liubei_passive_stacks + 1)
	liubei_passive_timer = 5.0
	recalc_stats()
	SkillVFX.spawn_cast_flash(arena, global_position, dir, 0.90, Color(1.0, 0.85, 0.35))
	_play_sfx("slash", -8.0)


func _apply_aa_extras(target: UnitBase, dmg: float, is_crit: bool) -> void:
	var total := dmg
	if has_item_passive("doomsday") and not target.is_structure():
		total += minf(280.0, target.hp * 0.06)
	target.take_damage(self, total, "physical", is_crit, "aa")
	if red_buff_timer > 0.0 and target.alive and not target.is_structure():
		target.apply_slow(0.20, 1.5)
		target.burn_timer = 2.0
		target.burn_dps = 45.0 + float(level) * 8.0
		target.burn_source = self


# === 技能释放 ===
func cast_skill(slot: int, target_pos: Vector3) -> bool:
	if not can_cast_skill(slot):
		return false
	if skill_levels[slot] == 0:
		if not upgrade_skill(slot):
			return false

	is_recalling = false
	var dir := Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
	if dir.length_squared() < 0.01:
		dir = -transform.basis.z
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	face_dir(dir)

	var is_machao_recall := (hero_id == "machao" and slot == 2 and machao_ult_timer > 0.0 and machao_recall_charges > 0)
	if hero_id == "zhugeliang" and slot == 2 and _find_zhuge_ult_target(target_pos) == null:
		return false
	var rank := maxi(1, skill_levels[slot])
	var cost := 0.0 if is_machao_recall else get_skill_cost(slot)
	if resource_type == "mana":
		mana = maxf(0.0, mana - cost)

	if has_item_passive("spellblade") and spellblade_cd <= 0.0:
		spellblade_ready = true
		spellblade_cd = 2.0

	if is_player and slot == 2 and not is_machao_recall and arena and arena.has_method("add_camera_shake"):
		arena.call("add_camera_shake", 0.24, 0.22)
	trigger_attack_anim()

	match hero_id:
		"liubei":
			_cast_liubei(slot, rank, dir, target_pos)
		"guanyu":
			_cast_guanyu(slot, rank, dir, target_pos)
		"machao":
			_cast_machao(slot, rank, dir, target_pos)
		"zhangfei":
			_cast_zhangfei(slot, rank, dir, target_pos)
		"zhugeliang":
			_cast_zhugeliang(slot, rank, dir, target_pos)
		"huangzhong":
			_cast_huangzhong(slot, rank, dir, target_pos)
		"daqiao":
			_cast_daqiao(slot, rank, dir, target_pos)

	stats_changed.emit()
	return true


func _cast_liubei(slot: int, rank: int, dir: Vector3, _target_pos: Vector3) -> void:
	skill_cooldowns[slot] = get_skill_cd_max(slot)
	match slot:
		0:
			liubei_double_shot = true
			liubei_double_shot_timer = 3.5
			liubei_speed_timer = 1.6
			recalc_stats()
			SkillVFX.spawn_cast_flash(arena, global_position, dir, 1.35, Color(1.0, 0.84, 0.28))
			SkillVFX.spawn_ring(arena, global_position, 2.2, Color(1.0, 0.80, 0.25), 0.28)
			_play_sfx("slash", -6.0)
		1:
			var dmg := 210.0 + 48.0 * float(rank - 1) + ad * 0.90
			_start_dash(dir, 22.0, 0.28, dmg, 0.60, 12.0, 1.8, 1)
			SkillVFX.spawn_slash_arc(arena, global_position, dir, 5.5, 1.8, Color(1.0, 0.78, 0.22), 0.28)
			_play_sfx("heavy_hit", -6.0)
		2:
			cleanse_cc()
			liubei_ult_timer = 6.0
			unstoppable_timer = 6.0
			var sh := 1100.0 + 400.0 * float(rank - 1) + ad * 1.15
			apply_shield(sh, 6.0)
			recalc_stats()
			SkillVFX.spawn_pillar(arena, global_position, 1.4, 4.5, Color(1.0, 0.86, 0.30), 0.45)
			SkillVFX.spawn_ring(arena, global_position, 3.6, Color(1.0, 0.86, 0.30), 0.40)
			_play_sfx("ult", -5.0)


func _cast_guanyu(slot: int, rank: int, dir: Vector3, _target_pos: Vector3) -> void:
	skill_cooldowns[slot] = get_skill_cd_max(slot)
	match slot:
		0:
			if guanyu_is_charged:
				guanyu_charge = 0.0
				guanyu_is_charged = false
				recalc_stats()
				_start_dash(dir, 16.0, 0.22, 0.0, 0.0, 0.0, 2.0)
				var dmg := 340.0 + 75.0 * float(rank - 1) + ad * 1.45
				SkillVFX.spawn_cast_flash(arena, global_position, dir, 1.65, Color(0.28, 0.98, 0.58))
				var p := Projectile.acquire(arena)
				p.setup_linear(arena, self, global_position, dir, 8.2, 24.0, 2.2, dmg, "physical", Color(0.22, 0.95, 0.55), true, "guanyu_q")
				SkillVFX.spawn_slash_arc(arena, global_position, dir, 7.8, 2.8, Color(0.24, 0.96, 0.56), 0.30)
				_play_sfx("heavy_hit", -5.0)
			else:
				var dmg := 240.0 + 55.0 * float(rank - 1) + ad * 1.10
				SkillVFX.spawn_ring(arena, global_position, 4.2, Color(0.24, 0.94, 0.52), 0.30)
				var enemies: Array = arena.get_units_in_radius(global_position, 4.2, team, true, false)
				for e in enemies:
					e.take_damage(self, dmg, "physical", false, "guanyu_q")
				_play_sfx("slash", -6.0)
		1:
			cleanse_cc()
			guanyu_speed_timer = 2.0
			if guanyu_is_charged:
				guanyu_charge = 0.0
				guanyu_is_charged = false
				_start_dash(dir, 20.0, 0.26, 0.0, 0.0, 0.0, 2.0)
				var dmg := 270.0 + 60.0 * float(rank - 1) + ad * 1.10
				get_tree().create_timer(0.24, false).timeout.connect(func():
					if is_instance_valid(self) and is_instance_valid(arena) and arena.get("match_ended") != true and alive:
						SkillVFX.spawn_aoe_flash(arena, global_position, 3.2, Color(0.28, 0.96, 0.56), 0.35)
						SkillVFX.spawn_ring(arena, global_position, 3.4, Color(0.28, 0.96, 0.56), 0.32)
						var foes: Array = arena.get_units_in_radius(global_position, 3.2, team, true, false)
						for f in foes:
							f.take_damage(self, dmg, "physical", false, "guanyu_e")
							f.apply_stun(0.75)
							f.apply_knockback(f.global_position - global_position, 11.0, 0.24)
				)
				_play_sfx("heavy_hit", -6.0)
			else:
				SkillVFX.spawn_ring(arena, global_position, 2.4, Color(0.32, 0.95, 0.65), 0.3)
				_play_sfx("shield", -8.0)
			recalc_stats()
		2:
			guanyu_ult_timer = 10.0
			SkillVFX.spawn_pillar(arena, global_position, 1.5, 4.2, Color(0.28, 0.96, 0.52), 0.45)
			if guanyu_is_charged:
				guanyu_charge = 0.0
				guanyu_is_charged = false
				recalc_stats()
				var dmg := 360.0 + 115.0 * float(rank - 1) + ad * 1.35
				_start_dash(dir, 21.0, 0.42, dmg, 0.55, 16.0, 3.3)
				SkillVFX.spawn_slash_arc(arena, global_position, dir, 9.2, 4.4, Color(0.25, 0.98, 0.55), 0.45)
			else:
				guanyu_charge = minf(100.0, guanyu_charge + 50.0)
				if guanyu_charge >= 100.0 and not guanyu_is_charged:
					guanyu_is_charged = true
					recalc_stats()
					SkillVFX.spawn_ring(arena, global_position, 2.2, Color(0.25, 0.95, 0.55), 0.3)
			_play_sfx("ult", -4.0)


func _cast_machao(slot: int, rank: int, dir: Vector3, target_pos: Vector3) -> void:
	match slot:
		0:
			skill_cooldowns[0] = get_skill_cd_max(0)
			var dmg := 250.0 + 55.0 * float(rank - 1) + ad * 1.0
			SkillVFX.spawn_cast_flash(arena, global_position, dir, 1.35, Color(0.45, 0.96, 1.0))
			var p := Projectile.acquire(arena)
			p.setup_linear(arena, self, global_position, dir, 10.5, 25.0, 1.35, dmg, "physical", Color(0.45, 0.95, 1.0), false, "machao_q")
			p.plant_spear_on_end = true
			_play_sfx("spear", -6.0)
		1:
			skill_cooldowns[1] = get_skill_cd_max(1)
			var diff := Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
			var dist := minf(diff.length(), 9.5)
			var drop := global_position + dir * dist
			drop = arena.resolve_unit_position(drop, 0.8, false)
			var dmg := 240.0 + 52.0 * float(rank - 1) + ad * 0.95
			SkillVFX.spawn_cast_flash(arena, global_position, dir, 1.05, Color(0.45, 0.96, 1.0))
			var p := Projectile.new()
			arena.add_child(p)
			p.setup_delayed_aoe(arena, self, drop, 0.34, 2.5, dmg, "physical", Color(0.45, 0.95, 1.0), "machao_e")
			p.slow_pct = 0.30
			p.slow_dur = 1.5
			p.plant_spear_on_end = true
			_play_sfx("spear", -7.0)
		2:
			if machao_ult_timer > 0.0 and machao_recall_charges > 0:
				var spear: Projectile = arena.find_nearest_machao_spear(self)
				if spear != null:
					machao_recall_charges -= 1
					machao_recall_lock = 0.16
					spear.damage = 240.0 + 65.0 * float(rank - 1) + ad * 0.85
					spear.dmg_type = "physical"
					spear.trigger_recall()
					_play_sfx("spear", -5.0)
					if machao_recall_charges <= 0:
						machao_ult_timer = 0.0
						skill_cooldowns[2] = get_skill_cd_max(2)
			else:
				machao_ult_timer = 10.0
				machao_recall_charges = 4
				machao_recall_lock = 0.15
				SkillVFX.spawn_ring(arena, global_position, 2.8, Color(0.45, 0.95, 1.0), 0.35)
				_play_sfx("ult", -5.0)


func _cast_zhangfei(slot: int, rank: int, dir: Vector3, target_pos: Vector3) -> void:
	skill_cooldowns[slot] = get_skill_cd_max(slot)
	var beast := zhangfei_beast_timer > 0.0
	match slot:
		0:
			var rad := 4.8 if beast else 4.2
			var dmg := (330.0 + 68.0 * float(rank - 1) + ad * 1.25) if beast else (230.0 + 48.0 * float(rank - 1) + ad * 0.95)
			SkillVFX.spawn_ring(arena, global_position, rad, Color(0.98, 0.42, 0.18), 0.32)
			SkillVFX.spawn_aoe_flash(arena, global_position, rad, Color(0.98, 0.38, 0.15), 0.28)
			var foes: Array = arena.get_units_in_radius(global_position, rad, team, true, false)
			var hit_count := 0
			for f in foes:
				f.take_damage(self, dmg, "physical", false, "zhangfei_q")
				if beast:
					f.apply_slow(0.45, 2.0)
				else:
					f.apply_knockback(f.global_position - global_position, 10.5, 0.22)
				hit_count += 1
			if not beast and hit_count > 0:
				mana = minf(100.0, mana + 15.0)
			_play_sfx("heavy_hit", -5.0)
		1:
			var diff := Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
			var dist := minf(diff.length(), 7.2)
			var dest: Vector3 = arena.resolve_unit_position(global_position + dir * dist, unit_radius, false)
			global_position = dest
			if beast:
				var dmg := 330.0 + 70.0 * float(rank - 1) + ad * 1.15
				SkillVFX.spawn_aoe_flash(arena, global_position, 3.6, Color(0.98, 0.35, 0.16), 0.35)
				SkillVFX.spawn_ring(arena, global_position, 3.8, Color(0.98, 0.35, 0.16), 0.35)
				var foes: Array = arena.get_units_in_radius(global_position, 3.6, team, true, false)
				for f in foes:
					f.take_damage(self, dmg, "physical", false, "zhangfei_e")
					f.apply_slow(0.40, 1.5)
				_play_sfx("heavy_hit", -5.0)
			else:
				var sh := 400.0 + 100.0 * float(rank - 1) + max_hp * 0.08
				apply_shield(sh, 4.0)
				var allies: Array = arena.get_units_in_radius(global_position, 4.2, team, false, true)
				for a in allies:
					if a != self:
						a.apply_shield(sh * 0.85, 4.0)
				mana = minf(100.0, mana + 18.0)
				SkillVFX.spawn_ring(arena, global_position, 4.0, Color(1.0, 0.72, 0.25), 0.35)
				_play_sfx("shield", -6.0)
		2:
			mana = 0.0
			var sh := max_hp * 0.40
			apply_shield(sh, 8.0)
			unstoppable_timer = 1.5
			zhangfei_beast_timer = 15.0
			_set_zhangfei_beast(true)

			var dmg := 440.0 + 130.0 * float(rank - 1) + ad * 1.2
			SkillVFX.spawn_slash_arc(arena, global_position, dir, 10.5, 3.8, Color(1.0, 0.32, 0.14), 0.45)
			SkillVFX.spawn_pillar(arena, global_position, 1.8, 5.2, Color(1.0, 0.30, 0.12), 0.5)
			var right_dir := Vector3(-dir.z, 0.0, dir.x)
			var foes: Array = arena.get_units_in_radius(global_position + dir * 5.2, 5.8, team, true, false)
			for f in foes:
				var to_f := Vector3(f.global_position.x - global_position.x, 0.0, f.global_position.z - global_position.z)
				var fwd := to_f.dot(dir)
				var lat := absf(to_f.dot(right_dir))
				if (fwd >= -0.8 and fwd <= 10.8 and lat <= 2.9 + f.unit_radius) or to_f.length() <= 2.2:
					f.take_damage(self, dmg, "physical", false, "zhangfei_r")
					f.apply_stun(1.5)
					f.apply_knockback(dir, 14.0, 0.32)
			_play_sfx("ult", -3.0)


func _cast_zhugeliang(slot: int, rank: int, dir: Vector3, target_pos: Vector3) -> void:
	match slot:
		0:
			skill_cooldowns[0] = get_skill_cd_max(0)
			var dmg := 240.0 + 48.0 * float(rank - 1) + ap * 0.52
			SkillVFX.spawn_cast_flash(arena, global_position, dir, 1.50, Color(0.42, 0.90, 1.0))
			var q_hits: Dictionary = {}
			for ang in [-0.24, 0.0, 0.24]:
				var wdir := dir.rotated(Vector3.UP, ang)
				var p := Projectile.acquire(arena)
				p.setup_linear(arena, self, global_position, wdir, 9.5, 22.0, 1.25, dmg, "magic", Color(0.38, 0.88, 1.0), true, "zhuge_q")
				p.shared_hit_counts = q_hits
				p.multi_hit_falloff = 0.40
			AudioSynth.play("magic", -6.0) if is_player else _play_sfx("magic", -6.0)
		1:
			if zhuge_e_charges == 3:
				zhuge_e_recharge = get_skill_cd_max(1)
			zhuge_e_charges = maxi(0, zhuge_e_charges - 1)
			zhuge_e_lock = 1.2
			var dmg := 200.0 + 40.0 * float(rank - 1) + ap * 0.50
			var origin_pos := global_position
			var diff := Vector3(target_pos.x - origin_pos.x, 0.0, target_pos.z - origin_pos.z)
			var dist := minf(diff.length(), 6.8)
			var dest: Vector3 = arena.resolve_unit_position(origin_pos + dir * dist, unit_radius, false)
			global_position = dest
			SkillVFX.spawn_beam(arena, origin_pos + Vector3(0.0, 1.05, 0.0), dest + Vector3(0.0, 1.05, 0.0), 0.34, Color(0.42, 0.90, 1.0), 0.28)

			var e_hit_units: Dictionary = {}
			for center in [origin_pos, dest]:
				SkillVFX.spawn_aoe_flash(arena, center, 2.3, Color(0.40, 0.88, 1.0), 0.30)
				SkillVFX.spawn_ring(arena, center, 2.4, Color(0.40, 0.88, 1.0), 0.30)
				var foes: Array = arena.get_units_in_radius(center, 2.35, team, true, false)
				for f in foes:
					var hit_count: int = int(e_hit_units.get(f, 0))
					var actual_dmg := dmg if hit_count == 0 else dmg * 0.50
					e_hit_units[f] = hit_count + 1
					f.take_damage(self, actual_dmg, "magic", false, "zhuge_e")
					f.apply_slow(0.75, 1.2)
					if f.is_hero() and hit_count == 0:
						_add_zhuge_mark(1)
			_play_sfx("magic", -6.0)
		2:
			var lock_target := _find_zhuge_ult_target(target_pos)
			if lock_target == null:
				return
			skill_cooldowns[2] = get_skill_cd_max(2)
			zhuge_ult_target = lock_target
			zhuge_ult_rank = rank
			zhuge_ult_channel = 1.25
			SkillVFX.spawn_ring(arena, lock_target.global_position, 2.2, Color(0.40, 0.90, 1.0), 0.9)
			SkillVFX.spawn_beam(arena, global_position + Vector3(0.0, 1.35, 0.0), lock_target.global_position + Vector3(0.0, 1.25, 0.0), 0.14, Color(0.45, 0.92, 1.0), 0.70)
			_play_sfx("ult", -6.0)


func _find_zhuge_ult_target(target_pos: Vector3) -> UnitBase:
	if arena == null:
		return null
	var lock_target: UnitBase = null
	var best_d := 99999.0
	var foes: Array = arena.get_units_in_radius(global_position, 12.5, team, true, true)
	for f in foes:
		if not f.is_visible_to(team):
			continue
		var d := Vector2(f.global_position.x - target_pos.x, f.global_position.z - target_pos.z).length()
		if d < best_d:
			best_d = d
			lock_target = f
	return lock_target


func _launch_zhuge_spirit_bomb() -> void:
	if zhuge_ult_target == null or not is_instance_valid(zhuge_ult_target) or not zhuge_ult_target.alive:
		zhuge_ult_target = null
		return
	var dmg := 420.0 + 125.0 * float(zhuge_ult_rank - 1) + ap * 0.72
	var shot_dir := (zhuge_ult_target.global_position - global_position)
	SkillVFX.spawn_cast_flash(arena, global_position, shot_dir, 1.8, Color(0.42, 0.94, 1.0))
	var p := Projectile.acquire(arena)
	p.setup_targeted(arena, self, zhuge_ult_target, dmg, "magic", 21.0, Color(0.35, 0.92, 1.0), 0.88, false, "zhuge_ult")
	p.interceptable_hero = true
	zhuge_ult_target = null
	_play_sfx("magic", -4.0)


func _cast_huangzhong(slot: int, rank: int, dir: Vector3, target_pos: Vector3) -> void:
	skill_cooldowns[slot] = get_skill_cd_max(slot)
	match slot:
		0:
			cleanse_cc()
			huangzhong_q_timer = 3.0
			if huangzhong_ult_timer > 0.0:
				huangzhong_ult_timer = 0.0
				apply_shield(320.0 + ad * 0.60, 2.5)
			recalc_stats()
			SkillVFX.spawn_ring(arena, global_position, 2.4, Color(1.0, 0.72, 0.24), 0.28)
			_play_sfx("slash", -6.0)
		1:
			var diff := Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
			var dist := minf(diff.length(), 9.0)
			var drop: Vector3 = arena.resolve_unit_position(global_position + dir * dist, 0.6, false)
			var dmg := 230.0 + 50.0 * float(rank - 1) + ad * 0.90
			SkillVFX.spawn_cast_flash(arena, global_position, dir, 1.15, Color(1.0, 0.60, 0.22))
			var p := Projectile.new()
			arena.add_child(p)
			p.setup_delayed_aoe(arena, self, drop, 0.65, 2.4, dmg, "physical", Color(1.0, 0.52, 0.18), "huangzhong_e")
			p.slow_pct = 0.45
			p.slow_dur = 2.0
			apply_shield(340.0 + 60.0 * float(rank - 1) + ad * 0.55, 3.0)
			_play_sfx("spear", -7.0)
		2:
			huangzhong_ult_timer = 8.0
			recalc_stats()
			SkillVFX.spawn_pillar(arena, global_position, 1.4, 4.2, Color(1.0, 0.55, 0.18), 0.45)
			SkillVFX.spawn_ring(arena, global_position, 3.6, Color(1.0, 0.55, 0.18), 0.40)
			_play_sfx("ult", -4.0)


func _daqiao_heal_lowest_ally(rank: int) -> void:
	if arena == null:
		return
	var allies: Array = arena.get_units_in_radius(global_position, 7.8, team, false, true)
	var lowest: HeroUnit = self
	var min_pct := hp / maxf(1.0, max_hp)
	for a in allies:
		if a is HeroUnit:
			var hu := a as HeroUnit
			var pct := hu.hp / maxf(1.0, hu.max_hp)
			if pct < min_pct:
				min_pct = pct
				lowest = hu
	var heal_amt := 100.0 + float(level) * 10.0 + 22.0 * float(rank - 1) + ap * 0.25
	lowest.heal(heal_amt)


func _cast_daqiao(slot: int, rank: int, dir: Vector3, target_pos: Vector3) -> void:
	skill_cooldowns[slot] = get_skill_cd_max(slot)
	_daqiao_heal_lowest_ally(rank)
	match slot:
		0:
			daqiao_speed_timer = 2.2
			recalc_stats()
			var right_dir := Vector3(-dir.z, 0.0, dir.x)
			var wave_allies: Array = arena.get_units_in_radius(global_position + dir * 4.5, 5.5, team, false, true)
			for a in wave_allies:
				if a != self and a is HeroUnit:
					var ah := a as HeroUnit
					var to_a := Vector3(ah.global_position.x - global_position.x, 0.0, ah.global_position.z - global_position.z)
					if to_a.dot(dir) >= -1.0 and absf(to_a.dot(right_dir)) <= 2.4:
						ah.daqiao_aura_timer = maxf(ah.daqiao_aura_timer, 2.2)
						ah.recalc_stats()
			var dmg := 240.0 + 50.0 * float(rank - 1) + ap * 0.65
			SkillVFX.spawn_cast_flash(arena, global_position, dir, 1.50, Color(0.30, 0.94, 0.95))
			var p := Projectile.acquire(arena)
			p.setup_linear(arena, self, global_position, dir, 9.5, 22.0, 1.8, dmg, "magic", Color(0.28, 0.90, 0.92), true, "daqiao_q")
			p._callback_hit = func(hit_u: UnitBase):
				if hit_u and is_instance_valid(hit_u) and hit_u.alive:
					hit_u.apply_knockback(dir, 10.5, 0.26)
			SkillVFX.spawn_slash_arc(arena, global_position, dir, 5.2, 2.0, Color(0.32, 0.94, 0.92), 0.28)
			_play_sfx("water", -6.0)
		1:
			var diff := Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
			var dist := minf(diff.length(), 8.8)
			var center: Vector3 = arena.resolve_unit_position(global_position + dir * dist, 0.6, false)
			var dmg := 250.0 + 52.0 * float(rank - 1) + ap * 0.70
			SkillVFX.spawn_aoe_flash(arena, center, 2.8, Color(0.28, 0.88, 0.94), 0.42)
			SkillVFX.spawn_ring(arena, center, 2.9, Color(0.35, 0.96, 0.94), 0.38)
			var foes: Array = arena.get_units_in_radius(center, 2.8, team, true, false)
			for f in foes:
				f.take_damage(self, dmg, "magic", false, "daqiao_e")
				if f.alive:
					f.apply_stun(0.85)
					f.apply_slow(0.40, 1.5)
			var sh := 300.0 + 60.0 * float(rank - 1) + ap * 0.55
			var allies: Array = arena.get_units_in_radius(center, 3.2, team, false, true)
			for a in allies:
				a.apply_shield(sh, 4.0)
			_play_sfx("shield", -6.0)
		2:
			var diff := Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
			var dist := minf(diff.length(), 9.0)
			var center: Vector3 = arena.resolve_unit_position(global_position + dir * dist, 0.8, false)
			var dmg := 380.0 + 95.0 * float(rank - 1) + ap * 0.90
			SkillVFX.spawn_aoe_flash(arena, center, 4.6, Color(0.25, 0.86, 0.96), 0.55)
			SkillVFX.spawn_ring(arena, center, 4.8, Color(0.42, 0.96, 0.96), 0.50)
			SkillVFX.spawn_pillar(arena, center, 1.8, 5.0, Color(0.35, 0.95, 0.98), 0.55)
			var foes: Array = arena.get_units_in_radius(center, 4.6, team, true, false)
			for f in foes:
				f.take_damage(self, dmg, "magic", false, "daqiao_r")
				if f.alive:
					f.apply_slow(0.45, 2.2)
			var sh := 440.0 + 140.0 * float(rank - 1) + ap * 0.75
			var allies: Array = arena.get_units_in_radius(center, 11.0, team, false, true)
			for a in allies:
				if a is HeroUnit:
					var ah := a as HeroUnit
					ah.apply_shield(sh, 5.0)
					ah.ally_as_buff_timer = 6.0
					ah.recalc_stats()
					if ah.ai_controller != null and ah.hp > ah.max_hp * 0.40:
						ah.ai_controller.call("set_rally", center, 5.0)
			if arena:
				for h in arena.get_all_heroes():
					if h != self and h.alive and h.team == team:
						h.daqiao_gate_pos = center
						h.daqiao_gate_timer = 6.5
			_play_sfx("water", -4.0)


# === 召唤师技能、恢复与回城 ===
func cast_summoner_skill(target_pos: Vector3) -> bool:
	if not alive or summoner_cd > 0.0:
		return false
	if summoner_id != "purify" and is_stunned():
		return false
	cancel_recall()

	var sk := SummonerSkillData.get_skill(summoner_id)
	summoner_cd = 0.0 if (arena and arena.get("training_no_cd") == true) else float(sk["cd"])
	var dir := Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
	if dir.length_squared() < 0.01:
		dir = -transform.basis.z
	dir = dir.normalized()

	match summoner_id:
		"flash":
			var dest: Vector3 = arena.resolve_unit_position(global_position + dir * 7.0, unit_radius, false)
			SkillVFX.spawn_burst_orb(arena, global_position, 0.9, Color(1.0, 0.90, 0.35), 0.28)
			global_position = dest
			SkillVFX.spawn_burst_orb(arena, global_position, 1.1, Color(1.0, 0.90, 0.35), 0.32)
			if arena.has_method("_update_bushes_and_visibility"):
				arena.call("_update_bushes_and_visibility")
			_play_sfx("magic", -7.0)
		"execute":
			SkillVFX.spawn_ring(arena, global_position, 4.5, Color(0.95, 0.25, 0.20), 0.3)
			var foes: Array = arena.get_units_in_radius(global_position, 4.5, team, true, true)
			for f in foes:
				var miss := maxf(0.0, f.max_hp - f.hp)
				f.take_damage(self, 160.0 + miss * 0.16, "true", false, "execute")
			_play_sfx("heavy_hit", -5.0)
		"heal":
			var allies: Array = arena.get_units_in_radius(global_position, 6.0, team, false, true)
			for a in allies:
				a.heal(a.max_hp * 0.15)
				if a is HeroUnit:
					var ha := a as HeroUnit
					ha.heal_speed_timer = maxf(ha.heal_speed_timer, 2.0)
					ha.recalc_stats()
			SkillVFX.spawn_ring(arena, global_position, 5.5, Color(0.30, 0.95, 0.45), 0.4)
			_play_sfx("shield", -6.0)
		"smite":
			var targets: Array = arena.get_units_in_radius(global_position, 6.5, team, true, false)
			var best: UnitBase = null
			for t in targets:
				if t.unit_type == "monster" and t.is_visible_to(team):
					best = t
					break
			if best == null:
				for t in targets:
					if t.is_visible_to(team) and not t.is_structure():
						best = t
						break
			if best != null:
				var mult := 1.25 if has_jungle_item() else 1.0
				var dmg := ((950.0 + float(level) * 90.0) if not best.is_hero() else (180.0 + float(level) * 35.0)) * mult
				best.take_damage(self, dmg, "true", false, "smite")
				if not best.is_hero():
					best.apply_stun(1.0)
				else:
					best.apply_slow(0.50 if has_jungle_item() else 0.45, 2.0)
					if has_jungle_item():
						heal_speed_timer = maxf(heal_speed_timer, 2.0)
						recalc_stats()
				SkillVFX.spawn_pillar(arena, best.global_position, 0.8, 4.5, Color(0.45, 0.90, 1.0) if has_jungle_item() else Color(1.0, 0.72, 0.20), 0.35)
				_play_sfx("heavy_hit", -6.0)
		"purify":
			cleanse_cc()
			unstoppable_timer = 1.5
			SkillVFX.spawn_ring(arena, global_position, 2.8, Color(0.45, 0.95, 1.0), 0.35)
			_play_sfx("shield", -6.0)
		"frenzy":
			frenzy_timer = 7.0
			recalc_stats()
			SkillVFX.spawn_pillar(arena, global_position, 1.3, 4.0, Color(0.95, 0.22, 0.38), 0.45)
			_play_sfx("ult", -6.0)

	stats_changed.emit()
	return true


func cast_recovery() -> bool:
	if not alive or recovery_cd > 0.0:
		return false
	cancel_recall()
	recovery_cd = RECOVERY_DURATION
	heal(max_hp * 0.16)
	if resource_type == "mana":
		mana = minf(max_mana, mana + max_mana * 0.18)
	SkillVFX.spawn_ring(arena, global_position, 2.4, Color(0.35, 0.95, 0.48), 0.35)
	_play_sfx("shield", -9.0)
	stats_changed.emit()
	return true


func start_recall() -> bool:
	if not alive or is_recalling:
		return false
	if arena and arena.has_method("is_in_fountain") and arena.is_in_fountain(self):
		return false
	is_recalling = true
	recall_timer = RECALL_DURATION
	SkillVFX.spawn_ring(arena, global_position, 2.2, Color(0.35, 0.78, 1.0), 0.5)
	_play_sfx("recall", -9.0)
	return true


func cancel_recall() -> void:
	if is_recalling:
		is_recalling = false
		recall_timer = 0.0


func _complete_recall() -> void:
	if arena and arena.has_method("get_fountain_pos"):
		SkillVFX.spawn_pillar(arena, global_position, 1.1, 4.5, Color(0.35, 0.85, 1.0), 0.4)
		global_position = arena.get_fountain_pos(team)
		hp = max_hp
		if resource_type == "mana":
			mana = max_mana
		SkillVFX.spawn_ring(arena, global_position, 3.0, Color(0.35, 0.85, 1.0), 0.45)
		fountain_speed_timer = 4.0
		if ai_controller != null and ai_controller.has_method("on_recalled"):
			ai_controller.call("on_recalled")


func _start_dash(dir: Vector3, speed: float, duration: float, dmg: float, stun: float, kb: float, radius: float, cd_reduce_slot: int = -1) -> void:
	dash_active = true
	var raw_d := Vector3(dir.x, 0.0, dir.z)
	var d := raw_d.normalized() if raw_d.length_squared() > 0.0004 else -transform.basis.z
	dash_vel = d * speed
	dash_timer = duration
	dash_hit_units.clear()
	dash_damage = dmg
	dash_dmg_type = "physical"
	dash_stun = stun
	dash_knockback = kb
	dash_radius = radius
	dash_reduce_cd_slot = cd_reduce_slot


func get_recent_killer_hero(max_age: float = 10.0) -> HeroUnit:
	var now := Time.get_ticks_msec() * 0.001
	var best: HeroUnit = null
	var best_t: float = -1.0
	for h in recent_hero_hits.keys():
		if is_instance_valid(h) and h is HeroUnit and (h as HeroUnit).team != team:
			var ht: float = float(recent_hero_hits[h])
			if now - ht <= max_age and ht > best_t:
				best_t = ht
				best = h as HeroUnit
	return best


func on_hero_died(killer: Node3D) -> void:
	deaths += 1
	last_shutdown_streak = kill_streak
	kill_streak = 0
	is_recalling = false
	recall_timer = 0.0
	dash_active = false
	dash_vel = Vector3.ZERO
	dash_timer = 0.0
	zhuge_ult_channel = 0.0
	_zhuge_beam_timer = 0.0
	zhuge_ult_target = null
	zhuge_orbs = 0
	huangzhong_ult_timer = 0.0
	huangzhong_q_timer = 0.0
	huangzhong_passive_stacks = 0
	ally_as_buff_timer = 0.0
	heal_speed_timer = 0.0
	fountain_speed_timer = 0.0
	daqiao_speed_timer = 0.0
	daqiao_aura_timer = 0.0
	frenzy_timer = 0.0
	spellblade_ready = false
	spellblade_haste_timer = 0.0
	liubei_ult_timer = 0.0
	liubei_speed_timer = 0.0
	liubei_double_shot = false
	liubei_double_shot_timer = 0.0
	liubei_passive_stacks = 0
	guanyu_ult_timer = 0.0
	guanyu_speed_timer = 0.0
	guanyu_charge = 0.0
	guanyu_is_charged = false
	machao_ult_timer = 0.0
	machao_recall_charges = 0
	machao_recall_lock = 0.0
	machao_lunge_ready = false
	machao_lunge_timer = 0.0
	machao_speed_timer = 0.0
	unstoppable_timer = 0.0
	invulnerable_timer = 0.0
	burn_timer = 0.0
	_burn_tick_accum = 0.0
	omen_debuff_timer = 0.0
	blue_buff_timer = 0.0
	red_buff_timer = 0.0
	tyrant_buff_timer = 0.0
	overlord_buff_timer = 0.0
	storm_dragon_timer = 0.0
	_storm_bolt_tick = 0.0
	_tyrant_bolt_cd = 0.0
	support_aura_timer = 0.0
	daqiao_gate_timer = 0.0
	grievous_timer = 0.0
	damage_reduction_timer = 0.0
	damage_reduction_pct = 0.0
	wolf_rush_timer = 0.0
	shield = 0.0
	shield_timer = 0.0
	if _shield_bubble:
		_shield_bubble.visible = false
	if hero_id == "zhangfei":
		_set_zhangfei_beast(false)
	else:
		recalc_stats()
	visible = false
	var match_min: float = arena.match_time / 60.0 if arena else 0.0
	respawn_timer = clampf(6.0 + float(level) * 1.1 + match_min * 0.7, 6.0, 26.0)
	if arena and arena.get("is_1v1") == true:
		respawn_timer = clampf(5.0 + float(level) * 0.8, 5.0, 15.0)
	if arena and arena.get("is_training") == true:
		respawn_timer = 2.0

	# 奖励击杀者与助攻者
	var now := Time.get_ticks_msec() * 0.001
	if killer != null and is_instance_valid(killer) and killer is HeroUnit:
		var kh := killer as HeroUnit
		if kh.team != team:
			kh.kills += 1
			kh.kill_streak += 1
			kh.multi_kill_count += 1
			kh.multi_kill_timer = 10.0
			var bounty := 240 + mini(300, last_shutdown_streak * 50)
			kh.gain_gold(bounty)
			kh.gain_exp(220.0 + float(level) * 35.0)
			for h in recent_hero_hits.keys():
				if is_instance_valid(h) and h != kh and h is HeroUnit and (h as HeroUnit).team != team:
					if now - float(recent_hero_hits[h]) <= 10.0:
						var ah := h as HeroUnit
						ah.assists += 1
						ah.gain_gold(110)
						ah.gain_exp(100.0)
	recent_hero_hits.clear()


func respawn_at_fountain() -> void:
	alive = true
	visible = true
	recent_damage_log.clear()
	if arena and arena.get("is_training") == true and not is_player:
		global_position = Vector3(6.0, 0.0, -6.0)
	elif arena and arena.has_method("get_fountain_pos"):
		global_position = arena.get_fountain_pos(team) + Vector3(randf_range(-2.2, 2.2), 0.0, randf_range(-2.2, 2.2))
	if arena and arena.has_method("_update_bushes_and_visibility"):
		arena.call("_update_bushes_and_visibility")
	omen_debuff_timer = 0.0
	fountain_speed_timer = 4.0
	recalc_stats()
	hp = max_hp
	if resource_type == "mana":
		mana = max_mana
	else:
		mana = maxf(mana, 40.0)
	shield = 0.0
	cleanse_cc()
	if ai_controller != null and ai_controller.has_method("on_recalled"):
		ai_controller.call("on_recalled")
	SkillVFX.spawn_ring(arena, global_position, 2.8, Color(0.45, 0.90, 1.0), 0.45)
