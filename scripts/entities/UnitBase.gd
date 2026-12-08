class_name UnitBase
extends Node3D

const GuanyuVisual := preload("res://scripts/art/GuanyuVisual.gd")

signal damaged(source: Node3D, amount: float, dmg_type: String, is_crit: bool)
signal killed(killer: Node3D)

static var _shield_mesh: SphereMesh = null
static var _shield_mat: StandardMaterial3D = null

var unit_type: String = "unit" # "hero", "minion", "monster", "tower", "crystal"
var unit_name: String = "单位"
var team: int = GameState.TEAM_BLUE
var unit_radius: float = 0.65
var alive: bool = true
var arena: Node3D = null

# 基础属性
var level: int = 1
var max_hp: float = 1000.0
var hp: float = 1000.0
var max_mana: float = 400.0
var mana: float = 400.0
var resource_type: String = "mana" # "mana" or "rage"
var hp_regen: float = 6.0
var mana_regen: float = 4.0

var ad: float = 100.0
var ap: float = 0.0
var armor: float = 60.0
var mr: float = 40.0
var attack_speed: float = 1.0
var attack_range: float = 3.0
var move_speed: float = 5.5
var crit_chance: float = 0.0
var crit_dmg: float = 1.75
var cdr: float = 0.0
var armor_pen: float = 0.0
var armor_pen_pct: float = 0.0
var magic_pen: float = 0.0
var magic_pen_pct: float = 0.0
var life_steal: float = 0.0
var spell_vamp: float = 0.0
var tenacity: float = 0.0

# 护盾与控制状态
var shield: float = 0.0
var shield_timer: float = 0.0
var stun_timer: float = 0.0
var slow_timer: float = 0.0
var slow_pct: float = 0.0
var unstoppable_timer: float = 0.0
var invulnerable_timer: float = 0.0
var grievous_timer: float = 0.0
var damage_reduction_timer: float = 0.0
var damage_reduction_pct: float = 0.0
var wolf_rush_timer: float = 0.0
var attack_cooldown: float = 0.0
var omen_debuff_timer: float = 0.0
var move_velocity: Vector3 = Vector3.ZERO
var damage_taken: float = 0.0
var recent_damage_log: Array[Dictionary] = []

# 位移/击退
var knockback_vel: Vector3 = Vector3.ZERO
var knockback_timer: float = 0.0

# 持续灼烧 & Buff
var burn_timer: float = 0.0
var burn_dps: float = 0.0
var burn_source: Node3D = null
var _burn_tick_accum: float = 0.0
var _last_effective_damage: float = 0.0

var blue_buff_timer: float = 0.0
var red_buff_timer: float = 0.0
var tyrant_buff_timer: float = 0.0
var overlord_buff_timer: float = 0.0

# 草丛视野
var is_in_bush: bool = false
var current_bush_idx: int = -1
var revealed_timer: float = 0.0

# 最近伤害来源（用于助攻与防塔仇恨）
var recent_hero_hits: Dictionary = {}
var last_combat_time: float = -99.0

# 3D表现引用
var visual_root: Node3D = null
var body_node: Node3D = null
var weapon_pivot: Node3D = null
var offhand_pivot: Node3D = null
var left_leg_pivot: Node3D = null
var right_leg_pivot: Node3D = null
var cape_pivot: Node3D = null
var _mounted_visual: GuanyuVisual
var anim_time: float = 0.0
var attack_anim_timer: float = 0.0
var attack_swing_alt: bool = false
var walk_speed_norm: float = 0.0
const HeroModelLoader := preload("res://scripts/entities/HeroModelLoader.gd")

var _shield_bubble: MeshInstance3D = null
var _anim_player: AnimationPlayer = null
var _anim_clips: Dictionary = {}
var _current_anim: String = ""
var _attack_anim_lock: float = 0.0


func bind_anim_nodes() -> void:
	if visual_root == null:
		return
	body_node = visual_root.find_child("Body", true, false)
	weapon_pivot = visual_root.find_child("WeaponPivot", true, false)
	offhand_pivot = visual_root.find_child("OffhandPivot", true, false)
	left_leg_pivot = visual_root.find_child("LeftLeg", true, false)
	right_leg_pivot = visual_root.find_child("RightLeg", true, false)
	cape_pivot = visual_root.find_child("CapePivot", true, false)
	_mounted_visual = visual_root.get_node_or_null("Body/GuanyuVisual") as GuanyuVisual
	_anim_player = null
	_anim_clips.clear()
	_current_anim = ""
	_attack_anim_lock = 0.0
	var aps := visual_root.find_children("", "AnimationPlayer", true, false)
	if not aps.is_empty():
		_anim_player = aps[0] as AnimationPlayer
		_anim_clips = HeroModelLoader.find_animation_clips(_anim_player)
		if _anim_player.is_playing():
			_current_anim = String(_anim_player.current_animation)


func is_hero() -> bool:
	return unit_type == "hero"


func is_structure() -> bool:
	return unit_type == "tower" or unit_type == "crystal"


func is_cc_immune() -> bool:
	return unstoppable_timer > 0.0 or invulnerable_timer > 0.0


func is_stunned() -> bool:
	return stun_timer > 0.0 and not is_cc_immune()


func get_effective_move_speed() -> float:
	if is_stunned():
		return 0.0
	var mult := 1.0
	if slow_timer > 0.0:
		mult *= maxf(0.2, 1.0 - slow_pct)
	if wolf_rush_timer > 0.0:
		mult *= 1.45
	return move_speed * mult


func _process_status(dt: float) -> void:
	if not alive:
		return

	if attack_cooldown > 0.0:
		attack_cooldown = maxf(0.0, attack_cooldown - dt)
	if attack_anim_timer > 0.0:
		attack_anim_timer = maxf(0.0, attack_anim_timer - dt)

	if shield_timer > 0.0:
		shield_timer -= dt
		if shield_timer <= 0.0:
			shield = 0.0
	if _shield_bubble:
		_shield_bubble.visible = shield > 1.0

	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - dt)
		if is_stunned():
			move_velocity = Vector3.ZERO
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - dt)
		if slow_timer <= 0.0:
			slow_pct = 0.0
	if unstoppable_timer > 0.0:
		unstoppable_timer = maxf(0.0, unstoppable_timer - dt)
	if invulnerable_timer > 0.0:
		invulnerable_timer = maxf(0.0, invulnerable_timer - dt)
	if grievous_timer > 0.0:
		grievous_timer = maxf(0.0, grievous_timer - dt)
	if damage_reduction_timer > 0.0:
		damage_reduction_timer = maxf(0.0, damage_reduction_timer - dt)
		if damage_reduction_timer <= 0.0:
			damage_reduction_pct = 0.0
	if wolf_rush_timer > 0.0:
		wolf_rush_timer = maxf(0.0, wolf_rush_timer - dt)
	if omen_debuff_timer > 0.0:
		omen_debuff_timer = maxf(0.0, omen_debuff_timer - dt)
		if omen_debuff_timer <= 0.0 and has_method("recalc_stats"):
			call("recalc_stats")
	if revealed_timer > 0.0:
		revealed_timer = maxf(0.0, revealed_timer - dt)

	if blue_buff_timer > 0.0:
		blue_buff_timer = maxf(0.0, blue_buff_timer - dt)
	if red_buff_timer > 0.0:
		red_buff_timer = maxf(0.0, red_buff_timer - dt)
	if tyrant_buff_timer > 0.0:
		tyrant_buff_timer = maxf(0.0, tyrant_buff_timer - dt)
	if overlord_buff_timer > 0.0:
		overlord_buff_timer = maxf(0.0, overlord_buff_timer - dt)

	if burn_timer > 0.0:
		burn_timer -= dt
		_burn_tick_accum += dt
		if _burn_tick_accum >= 0.5:
			_burn_tick_accum -= 0.5
			var src: Node3D = burn_source if is_instance_valid(burn_source) else null
			take_damage(src, burn_dps * 0.5, "magic", false, "burn")
		if burn_timer <= 0.0:
			burn_timer = 0.0
			_burn_tick_accum = 0.0
	else:
		_burn_tick_accum = 0.0

	if knockback_timer > 0.0:
		knockback_timer -= dt
		translate_planar(knockback_vel * dt)

	# 生命与法力自然恢复
	if not is_structure():
		var hp_r := hp_regen
		if hp < max_hp:
			hp = minf(max_hp, hp + hp_r * dt)
		if resource_type == "mana" and mana < max_mana:
			var m_r := mana_regen + (12.0 if blue_buff_timer > 0.0 else 0.0)
			mana = minf(max_mana, mana + m_r * dt)


func update_visual_anim(dt: float) -> void:
	if _attack_anim_lock > 0.0:
		_attack_anim_lock = maxf(0.0, _attack_anim_lock - dt)
	if body_node == null:
		return
	anim_time += dt
	var culled := not visible
	if not culled and arena != null and arena.has_method("get_camera_focus_world"):
		var cf: Vector3 = arena.get_camera_focus_world()
		if absf(global_position.x - cf.x) > 30.0 or absf(global_position.z - cf.z) > 24.0:
			culled = true
	if _anim_player != null:
		if _anim_player.active == culled:
			_anim_player.active = not culled
		if culled:
			return
		var target_clip := ""
		if not alive and _anim_clips.has("death"):
			target_clip = _anim_clips["death"]
		elif _attack_anim_lock > 0.0 and _anim_clips.has("attack"):
			target_clip = _anim_clips["attack"]
		elif walk_speed_norm > 0.05 and alive and _anim_clips.has("run"):
			target_clip = _anim_clips["run"]
		elif _anim_clips.has("idle"):
			target_clip = _anim_clips["idle"]
		if target_clip != "" and target_clip != _current_anim:
			_current_anim = target_clip
			_anim_player.play(target_clip, 0.14)
		if target_clip != "" and target_clip == _anim_clips.get("run", ""):
			_anim_player.speed_scale = clampf(0.8 + walk_speed_norm * 0.45, 0.75, 1.45)
		else:
			_anim_player.speed_scale = 1.0
		if not _anim_clips.is_empty() and visual_root != null and visual_root.has_meta("is_external_glb"):
			return
	elif culled:
		return
	if _mounted_visual:
		_mounted_visual.pose(dt, walk_speed_norm if alive else 0.0, attack_anim_timer, anim_time)
		return
	var stride := sin(anim_time * 12.0)
	var is_moving := walk_speed_norm > 0.05 and alive
	if is_moving:
		body_node.position.y = absf(stride) * 0.11
		body_node.rotation.z = stride * 0.035
		body_node.rotation.x = lerpf(body_node.rotation.x, -0.14 * walk_speed_norm, clampf(dt * 10.0, 0.0, 1.0))
	else:
		body_node.position.y = lerpf(body_node.position.y, 0.0, clampf(dt * 10.0, 0.0, 1.0))
		body_node.rotation.z = lerpf(body_node.rotation.z, 0.0, clampf(dt * 10.0, 0.0, 1.0))
		body_node.rotation.x = lerpf(body_node.rotation.x, 0.0, clampf(dt * 10.0, 0.0, 1.0))

	if left_leg_pivot and right_leg_pivot:
		var leg_ang := stride * 0.55 * walk_speed_norm if is_moving else 0.0
		left_leg_pivot.rotation.x = lerpf(left_leg_pivot.rotation.x, leg_ang, clampf(dt * 14.0, 0.0, 1.0))
		right_leg_pivot.rotation.x = lerpf(right_leg_pivot.rotation.x, -leg_ang, clampf(dt * 14.0, 0.0, 1.0))

	if cape_pivot:
		var cape_ang := (0.25 + 0.42 * walk_speed_norm + sin(anim_time * 7.5) * 0.08) if is_moving else (0.08 + sin(anim_time * 2.5) * 0.04)
		cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, cape_ang, clampf(dt * 10.0, 0.0, 1.0))

	if weapon_pivot != null:
		if attack_anim_timer > 0.0:
			var t := 1.0 - (attack_anim_timer / 0.24)
			var swing := sin(t * PI)
			if offhand_pivot != null and attack_swing_alt:
				offhand_pivot.rotation.x = swing * -1.2
				weapon_pivot.rotation.x = lerpf(weapon_pivot.rotation.x, 0.0, clampf(dt * 12.0, 0.0, 1.0))
			else:
				weapon_pivot.rotation.x = swing * -1.2
				weapon_pivot.rotation.y = swing * 0.45
		else:
			weapon_pivot.rotation.x = lerpf(weapon_pivot.rotation.x, 0.0, clampf(dt * 12.0, 0.0, 1.0))
			weapon_pivot.rotation.y = lerpf(weapon_pivot.rotation.y, 0.0, clampf(dt * 12.0, 0.0, 1.0))
			if offhand_pivot:
				offhand_pivot.rotation.x = lerpf(offhand_pivot.rotation.x, 0.0, clampf(dt * 12.0, 0.0, 1.0))


func trigger_attack_anim() -> void:
	attack_anim_timer = 0.24
	attack_swing_alt = not attack_swing_alt
	if _anim_player != null and _anim_clips.has("attack"):
		var atk_name: String = _anim_clips["attack"]
		var atk_anim := _anim_player.get_animation(atk_name)
		_attack_anim_lock = clampf(atk_anim.length if atk_anim != null else 0.35, 0.22, 0.55)
		_current_anim = atk_name
		if _anim_player.active:
			_anim_player.play(atk_name, 0.08)
			_anim_player.seek(0.0, true)


func face_dir(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0004:
		return
	var target_yaw := atan2(-flat.x, -flat.z)
	rotation.y = target_yaw


func translate_planar(delta: Vector3, ignore_obstacles: bool = false) -> void:
	var next := global_position + Vector3(delta.x, 0.0, delta.z)
	if arena and arena.has_method("resolve_unit_position"):
		next = arena.resolve_unit_position(next, unit_radius, ignore_obstacles)
	global_position = Vector3(next.x, 0.0, next.z)


func move_in_dir(dir: Vector3, dt: float, speed_override: float = -1.0) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0001:
		walk_speed_norm = 0.0
		move_velocity = Vector3.ZERO
		return
	var n := flat.normalized()
	var spd := speed_override if speed_override >= 0.0 else get_effective_move_speed()
	walk_speed_norm = clampf(spd / maxf(1.0, move_speed), 0.0, 1.5)
	move_velocity = n * spd
	face_dir(n)
	translate_planar(n * spd * dt)


func apply_shield(amount: float, duration: float) -> void:
	if not alive or amount <= 0.0:
		return
	shield = maxf(shield, amount) if duration > 0.5 else shield + amount
	shield_timer = maxf(shield_timer, duration)
	_ensure_shield_bubble()


func add_shield(amount: float, duration: float) -> void:
	if not alive or amount <= 0.0:
		return
	shield += amount
	shield_timer = maxf(shield_timer, duration)
	_ensure_shield_bubble()


func _ensure_shield_bubble() -> void:
	if _shield_bubble == null and visual_root != null:
		if _shield_mesh == null:
			_shield_mesh = SphereMesh.new()
			_shield_mesh.radius = 1.0
			_shield_mesh.height = 2.0
			_shield_mesh.radial_segments = 14
			_shield_mesh.rings = 8
		if _shield_mat == null:
			_shield_mat = HeroMeshFactory.make_mat(Color(0.98, 0.85, 0.35, 0.24), 0.2, 0.1, 0.9, 0.24)
		_shield_bubble = MeshInstance3D.new()
		_shield_bubble.mesh = _shield_mesh
		_shield_bubble.scale = Vector3.ONE * (unit_radius * 1.45)
		_shield_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shield_bubble.material_override = _shield_mat
		_shield_bubble.position = Vector3(0.0, 1.1, 0.0)
		visual_root.add_child(_shield_bubble)
	if _shield_bubble:
		_shield_bubble.visible = true


func apply_stun(duration: float) -> void:
	if not alive or is_cc_immune():
		return
	var eff := duration * maxf(0.35, 1.0 - tenacity)
	stun_timer = maxf(stun_timer, eff)
	if arena and arena.has_method("spawn_floating_text"):
		arena.spawn_floating_text(global_position + Vector3(0, 2.6, 0), "眩晕!", Color(1.0, 0.88, 0.25))


func apply_slow(pct: float, duration: float) -> void:
	if not alive or is_cc_immune():
		return
	var eff := duration * maxf(0.4, 1.0 - tenacity)
	if pct >= slow_pct or slow_timer <= 0.0:
		slow_pct = clampf(pct, 0.0, 0.85)
	slow_timer = maxf(slow_timer, eff)


func apply_knockback(dir: Vector3, speed: float, duration: float) -> void:
	if not alive or is_structure() or is_cc_immune():
		return
	var raw_flat := Vector3(dir.x, 0.0, dir.z)
	if raw_flat.length_squared() < 0.0001:
		raw_flat = Vector3(0.0, 0.0, -1.0)
	var flat := raw_flat.normalized()
	knockback_vel = flat * speed
	knockback_timer = duration


func cleanse_cc() -> void:
	stun_timer = 0.0
	slow_timer = 0.0
	slow_pct = 0.0
	knockback_timer = 0.0
	knockback_vel = Vector3.ZERO


func heal(amount: float, show_text: bool = true) -> float:
	if not alive or amount <= 0.0:
		return 0.0
	var eff := amount * (0.55 if grievous_timer > 0.0 else 1.0)
	var old := hp
	hp = minf(max_hp, hp + eff)
	var healed := hp - old
	if show_text and healed >= 15.0 and arena and arena.has_method("spawn_floating_text"):
		arena.spawn_floating_text(global_position + Vector3(0, 2.2, 0), "+%d" % int(round(healed)), Color(0.35, 0.95, 0.45))
	return healed


func take_damage(source: Node3D, raw_amount: float, dmg_type: String = "physical", is_crit: bool = false, tag: String = "") -> float:
	if not alive or invulnerable_timer > 0.0 or raw_amount <= 0.0:
		return 0.0

	var now := Time.get_ticks_msec() * 0.001
	last_combat_time = now
	if source != null and is_instance_valid(source) and source is UnitBase:
		var src_unit := source as UnitBase
		src_unit.last_combat_time = now
		if src_unit.is_hero():
			recent_hero_hits[src_unit] = now
		# 破军被动：对生命低于50%的目标伤害+30%
		if src_unit.has_method("has_item_passive") and src_unit.has_item_passive("breaker"):
			if hp < max_hp * 0.5:
				raw_amount *= 1.30
		# 打野刀对野怪额外+40%伤害
		if unit_type == "monster" and src_unit.has_method("has_jungle_item") and src_unit.call("has_jungle_item"):
			raw_amount *= 1.40
		# 重伤装备：降低目标45%生命回复3秒
		if not is_structure() and src_unit.has_method("has_item_passive") and src_unit.has_item_passive("grievous"):
			grievous_timer = maxf(grievous_timer, 3.0)
		# 狂暴召唤师技能+10%伤害
		if src_unit.has_method("is_frenzy_active") and src_unit.is_frenzy_active():
			raw_amount *= 1.10
		# 电脑难度敌方伤害系数
		if src_unit.is_hero() and src_unit.get("is_player") == false and src_unit.team != GameState.TEAM_BLUE:
			raw_amount *= float(GameState.get_ai_difficulty_config()["enemy_dmg_mult"])

	var final_dmg := raw_amount
	if dmg_type == "physical":
		var pen := 0.0
		var pen_pct := 0.0
		if source != null and is_instance_valid(source) and source is UnitBase:
			pen = (source as UnitBase).armor_pen
			pen_pct = (source as UnitBase).armor_pen_pct
		var eff_armor := maxf(0.0, armor * (1.0 - pen_pct) - pen)
		final_dmg = raw_amount * (600.0 / (600.0 + eff_armor))
	elif dmg_type == "magic":
		var pen := 0.0
		var pen_pct := 0.0
		if source != null and is_instance_valid(source) and source is UnitBase:
			pen = (source as UnitBase).magic_pen
			pen_pct = (source as UnitBase).magic_pen_pct
		var eff_mr := maxf(0.0, mr * (1.0 - pen_pct) - pen)
		final_dmg = raw_amount * (600.0 / (600.0 + eff_mr))

	if damage_reduction_timer > 0.0 and damage_reduction_pct > 0.0:
		final_dmg *= maxf(0.15, 1.0 - damage_reduction_pct)

	# 暴露草丛攻击者视野
	if source != null and is_instance_valid(source) and source is UnitBase:
		(source as UnitBase).revealed_timer = maxf((source as UnitBase).revealed_timer, 2.2)

	# 护盾先吸收
	var hp_before := hp
	var absorbed := 0.0
	if shield > 0.0:
		absorbed = minf(shield, final_dmg)
		shield -= absorbed
		final_dmg -= absorbed
		if shield <= 0.01:
			shield = 0.0
			shield_timer = 0.0

	var effective_hp_dmg := clampf(final_dmg, 0.0, maxf(0.0, hp_before))
	_last_effective_damage = effective_hp_dmg + absorbed
	damage_taken += _last_effective_damage
	if is_hero():
		var src_name := "高地泉水" if tag == "fountain" else "未知伤害"
		var src_hid := ""
		if source != null and is_instance_valid(source) and source is UnitBase:
			var su := source as UnitBase
			src_name = su.unit_name
			if su.is_hero():
				src_hid = String(su.get("hero_id"))
		recent_damage_log.append({
			"time": now,
			"name": src_name,
			"hero_id": src_hid,
			"dmg_type": dmg_type,
			"tag": tag,
			"amount": _last_effective_damage,
		})
		while recent_damage_log.size() > 36 or (not recent_damage_log.is_empty() and now - float(recent_damage_log[0]["time"]) > 12.0):
			recent_damage_log.pop_front()
	hp -= final_dmg
	damaged.emit(source, final_dmg + absorbed, dmg_type, is_crit)

	# 吸血与防具被动反制
	if source != null and is_instance_valid(source) and source is UnitBase:
		var src_u := source as UnitBase
		var vamp_base := effective_hp_dmg + absorbed
		if dmg_type == "physical" and src_u.life_steal > 0.0 and tag != "thorns":
			src_u.heal(vamp_base * src_u.life_steal, false)
		elif dmg_type == "magic" and src_u.spell_vamp > 0.0 and tag != "burn":
			src_u.heal(vamp_base * src_u.spell_vamp, false)

		if has_method("on_hit_item_reactions"):
			call("on_hit_item_reactions", src_u, final_dmg + absorbed, dmg_type, tag)

		if src_u.has_method("trigger_echo_passive") and tag != "aa" and tag != "burn" and tag != "thorns" and tag != "echo" and tag != "tower" and tag != "":
			src_u.call("trigger_echo_passive", global_position)

		if arena and arena.has_method("on_unit_damaged"):
			arena.on_unit_damaged(self, src_u, final_dmg + absorbed, dmg_type, is_crit, tag)

	if arena and arena.has_method("spawn_floating_text") and (final_dmg >= 12.0 or absorbed >= 20.0) and is_visible_to(GameState.TEAM_BLUE):
		var col := Color("ffc09c")
		if dmg_type == "magic":
			col = Color("a8e7ff")
		elif dmg_type == "true":
			col = Color("fff4de")
		if is_crit:
			col = Color("ffdf80")
		var label_str := ("暴击 " if is_crit else "") + "-%d" % int(round(final_dmg + absorbed))
		arena.spawn_floating_text(global_position + Vector3(randf_range(-0.4, 0.4), 1.72, 0), label_str, col, 1.42 if is_crit else 1.0)

	if hp <= 0.0:
		hp = 0.0
		_handle_death(source)

	return final_dmg


func _handle_death(killer: Node3D) -> void:
	if has_method("try_revive_passive") and call("try_revive_passive"):
		return
	alive = false
	killed.emit(killer)
	if arena and arena.has_method("on_unit_killed"):
		arena.on_unit_killed(self, killer)


func is_visible_to(viewer_team: int) -> bool:
	if not alive:
		return false
	if team == viewer_team or is_structure():
		return true
	if is_in_bush and revealed_timer <= 0.0:
		if arena and arena.has_method("has_ally_vision_in_bush"):
			return arena.has_ally_vision_in_bush(viewer_team, current_bush_idx, global_position)
		return false
	if GameState.show_fog_of_war and revealed_timer <= 0.0 and unit_type != "monster" and arena and arena.has_method("has_team_vision"):
		return arena.has_team_vision(viewer_team, global_position)
	return true
