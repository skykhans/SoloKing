extends Node3D

var is_1v1: bool = false
var map_config: Dictionary = {}
var match_time: float = 0.0
var match_ended: bool = false
var blue_kills: int = 0
var red_kills: int = 0
var first_blood_done: bool = false

var _heroes: Array[HeroUnit] = []
var _minions: Array[MinionUnit] = []
var _towers: Array[TowerUnit] = []
var _monsters: Array[JungleMonster] = []
var _spears: Array[Projectile] = []
var _heal_relics: Array[Dictionary] = []
var _bushes: Array[Dictionary] = []
var _obstacles: Array[Dictionary] = []

var _player: HeroUnit = null
var _hud: BattleHUD = null
var _camera: Camera3D = null
var _cam_focus: Vector3 = Vector3.ZERO
var _cam_locked: bool = true
var _cam_zoom: float = 1.0
var _mid_dragging: bool = false
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _tower_alert_cd: Dictionary = {}

var _move_target: Vector3 = Vector3.ZERO
var _move_path: Array[Vector3] = []
var _has_move_target: bool = false
var _nav_grid: NavGrid = null
var _attack_target: UnitBase = null
var _attack_nav_path: Array[Vector3] = []
var _attack_nav_timer: float = 0.0
var _aiming_slot: int = -1
var _aim_from_hud: bool = false
var _skill_indicator: SkillIndicator = null

var _wave_timer: float = 3.5
var _wave_count: int = 0
var _passive_gold_accum: float = 0.0
var _blue_overlord_waves: int = 0
var _red_overlord_waves: int = 0
var _blue_destroyed_tier2: Dictionary = {"TOP": false, "MID": false, "BOT": false}
var _red_destroyed_tier2: Dictionary = {"TOP": false, "MID": false, "BOT": false}
var _macro_timer: float = 12.0


func _ready() -> void:
	is_1v1 = GameState.selected_mode == "1v1"
	map_config = MapConfig.get_config(GameState.selected_mode)
	_obstacles = map_config["obstacles"]

	_setup_environment_and_camera()
	var built := MapBuilder.build_map(self, map_config)
	_bushes = built["bushes"]
	_nav_grid = NavGrid.new()
	_nav_grid.build(map_config["bounds"], _obstacles)

	_spawn_structures()
	_spawn_heal_relics()
	_spawn_jungle_camps()
	_spawn_heroes()
	_setup_hud()

	_skill_indicator = SkillIndicator.new()
	add_child(_skill_indicator)
	_cam_locked = GameState.camera_lock_default

	_hud.show_banner("敌军还有3秒到达战场 · 全军出击！", 3.2, Color(1.0, 0.88, 0.36))
	AudioSynth.play("gong", -8.0)
	AudioSynth.sync_bgm_state()


func _setup_environment_and_camera() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("3e575b")
	sky_mat.sky_horizon_color = Color("8f9680")
	sky_mat.ground_bottom_color = Color("192826")
	sky_mat.ground_horizon_color = Color("53665b")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a4b4a6")
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color("6b8276")
	env.fog_density = 0.006
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-47.0, 36.0, 0.0)
	sun.light_energy = 1.24
	sun.light_color = Color("ffe2b7")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 58.0
	add_child(sun)

	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-35.0, -140.0, 0.0)
	fill_light.light_energy = 0.26
	fill_light.light_color = Color("8bbdc3")
	add_child(fill_light)

	_camera = Camera3D.new()
	_camera.fov = 44.0
	_camera.near = 0.5
	_camera.far = 220.0
	add_child(_camera)
	_camera.make_current()


func _spawn_structures() -> void:
	for td in map_config["towers"]:
		var tw := TowerUnit.new()
		add_child(tw)
		tw.setup(self, td["team"], td["lane"], td["tier"], td["name"], td["pos"], is_1v1)
		_towers.append(tw)

	var bc := TowerUnit.new()
	add_child(bc)
	bc.setup(self, GameState.TEAM_BLUE, "MID", 3, "蜀汉基地水晶", map_config["blue_crystal"], is_1v1)
	_towers.append(bc)

	var rc := TowerUnit.new()
	add_child(rc)
	rc.setup(self, GameState.TEAM_RED, "MID", 3, "敌军基地水晶", map_config["red_crystal"], is_1v1)
	_towers.append(rc)


func _spawn_heal_relics() -> void:
	var mat := HeroMeshFactory.make_mat(Color(0.25, 0.95, 0.52, 0.88), 0.2, 0.1, 1.8, 0.88)
	for pos in map_config["heal_relics"]:
		var orb := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.45
		sp.height = 0.90
		orb.mesh = sp
		orb.material_override = mat
		orb.position = Vector3(pos.x, 0.75, pos.z)
		add_child(orb)
		_heal_relics.append({
			"pos": pos,
			"mesh": orb,
			"cooldown": 0.0,
		})


func _spawn_jungle_camps() -> void:
	for camp in map_config["jungle_camps"]:
		var jm := JungleMonster.new()
		add_child(jm)
		jm.setup(self, camp)
		_monsters.append(jm)


func _spawn_heroes() -> void:
	var player_id := GameState.selected_hero_id
	var blue_fountain: Vector3 = map_config["blue_fountain"]
	var red_fountain: Vector3 = map_config["red_fountain"]

	if is_1v1:
		var p := HeroUnit.new()
		add_child(p)
		p.setup(self, player_id, GameState.TEAM_BLUE, true, "MID", GameState.selected_summoner_id, blue_fountain)
		_heroes.append(p)
		_player = p

		var rivals: Array[String] = []
		for hid in HeroData.HERO_ORDER:
			if hid != player_id:
				rivals.append(hid)
		var enemy_id: String = rivals[randi() % rivals.size()]
		var enemy := HeroUnit.new()
		add_child(enemy)
		enemy.setup(self, enemy_id, GameState.TEAM_RED, false, "MID", "execute", red_fountain)
		var ai := HeroAI.new()
		enemy.add_child(ai)
		enemy.ai_controller = ai
		ai.setup(enemy, self)
		_heroes.append(enemy)
	else:
		# 5v5: 玩家选1位，其余4位分路按最佳阵容自动补齐（5蓝 vs 5红）
		var lane_pool: Array[String] = ["TOP", "JUNGLE", "MID", "BOT", "BOT"]
		var preferred_lanes := {
			"guanyu": "TOP",
			"liubei": "JUNGLE",
			"zhugeliang": "MID",
			"machao": "BOT",
			"zhangfei": "BOT",
			"huangzhong": "BOT",
			"daqiao": "BOT",
		}
		var player_lane: String = preferred_lanes.get(player_id, "MID")
		var player_offset := Vector3(1.5, 0.0, -1.5)
		var p := HeroUnit.new()
		add_child(p)
		p.setup(self, player_id, GameState.TEAM_BLUE, true, player_lane, GameState.selected_summoner_id, blue_fountain + player_offset)
		_heroes.append(p)
		_player = p

		var remaining_lanes: Array[String] = []
		for l in lane_pool:
			remaining_lanes.append(l)
		remaining_lanes.erase(player_lane)

		var other_ids: Array[String] = _pick_team_mates(player_id, remaining_lanes)

		for idx in remaining_lanes.size():
			var hid := other_ids[idx]
			var lane := remaining_lanes[idx]
			var off := Vector3(float(idx - 1) * 1.6, 0.0, -float(idx) * 1.1)
			var ally := HeroUnit.new()
			add_child(ally)
			var sum_id := "smite" if lane == "JUNGLE" else ("heal" if (hid == "zhangfei" or hid == "daqiao") else "flash")
			ally.setup(self, hid, GameState.TEAM_BLUE, false, lane, sum_id, blue_fountain + off)
			var ai := HeroAI.new()
			ally.add_child(ai)
			ally.ai_controller = ai
			ai.setup(ally, self)
			_heroes.append(ally)

		# 红方五虎均衡阵营
		var red_order: Array[String] = ["guanyu", "liubei", "zhugeliang", "huangzhong", "daqiao"]
		for idx in red_order.size():
			var hid := red_order[idx]
			var lane: String = lane_pool[idx]
			var off := Vector3(-float(idx - 2) * 1.5, 0.0, float(idx - 1) * 1.1)
			var foe := HeroUnit.new()
			add_child(foe)
			var sum_id := "smite" if lane == "JUNGLE" else ("purify" if hid == "guanyu" else ("heal" if hid == "daqiao" else "execute"))
			foe.setup(self, hid, GameState.TEAM_RED, false, lane, sum_id, red_fountain + off)
			var ai := HeroAI.new()
			foe.add_child(ai)
			foe.ai_controller = ai
			ai.setup(foe, self)
			_heroes.append(foe)

	_cam_focus = _player.global_position
	_update_camera(0.016)


func _pick_team_mates(player_id: String, lanes_needed: Array[String]) -> Array[String]:
	var lane_prefs: Dictionary = {
		"TOP": ["guanyu", "machao", "zhangfei"],
		"JUNGLE": ["liubei", "machao", "guanyu"],
		"MID": ["zhugeliang", "daqiao", "liubei"],
		"BOT": ["huangzhong", "daqiao", "zhangfei", "machao"],
	}
	var used: Array[String] = [player_id]
	var out: Array[String] = []
	for ln in lanes_needed:
		var chosen := ""
		var prefs: Array = lane_prefs.get(ln, HeroData.HERO_ORDER)
		for cand_raw in prefs:
			var cand: String = String(cand_raw)
			if not used.has(cand):
				chosen = cand
				break
		if chosen == "":
			for fb in HeroData.HERO_ORDER:
				if not used.has(fb):
					chosen = fb
					break
		used.append(chosen)
		out.append(chosen)
	return out


func _setup_hud() -> void:
	_hud = BattleHUD.new()
	add_child(_hud)
	_hud.bind_arena(self, _player)

	_hud.skill_pressed.connect(_on_hud_skill_pressed)
	_hud.skill_released.connect(_on_hud_skill_released)
	_hud.attack_pressed.connect(_player_smart_attack)
	_hud.summoner_pressed.connect(func():
		if _player:
			_player.cast_summoner_skill(_get_smart_aim_pos(7.0))
	)
	_hud.recall_pressed.connect(func():
		if _player:
			_player.start_recall()
	)
	_hud.recovery_pressed.connect(func():
		if _player:
			_player.cast_recovery()
	)
	_hud.camera_lock_toggled.connect(func():
		_cam_locked = not _cam_locked
	)
	_hud.minimap_pan.connect(func(wp: Vector3):
		_cam_locked = false
		_cam_focus = wp
	)
	_hud.quick_signal_pressed.connect(_on_quick_signal)
	_hud.return_to_menu_requested.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	_hud.play_again_requested.connect(func():
		get_tree().paused = false
		get_tree().reload_current_scene()
	)


func _process(dt: float) -> void:
	if match_ended:
		return
	match_time += dt

	# 自然跳钱（静默入账，不播金币音效）
	var gps: float = float(map_config["passive_gold_per_sec"])
	_passive_gold_accum += gps * dt
	if _passive_gold_accum >= 1.0:
		var g_add := int(_passive_gold_accum)
		_passive_gold_accum -= float(g_add)
		for h in _heroes:
			h.gain_gold(g_add, false)

	# 兵线定期刷新
	_wave_timer -= dt
	if _wave_timer <= 0.0:
		_wave_timer = float(map_config["wave_interval"])
		_spawn_minion_wave()

	_update_heal_relics(dt)
	_update_bushes_and_visibility()
	_process_player_input(dt)
	_update_ai_macro(dt)
	_apply_unit_separation(dt)
	_update_camera(dt)
	_cleanup_dead_minions()


func _update_ai_macro(dt: float) -> void:
	if is_1v1 or match_time < 75.0:
		return
	_macro_timer -= dt
	if _macro_timer > 0.0:
		return
	_macro_timer = 6.0
	var bosses: Array[JungleMonster] = []
	for jb in _monsters:
		if jb.alive and jb.is_boss():
			bosses.append(jb)
	if bosses.is_empty():
		return
	for t_id in [GameState.TEAM_BLUE, GameState.TEAM_RED]:
		var centroid := Vector3.ZERO
		var count := 0
		for h in _heroes:
			if h.alive and h.team == t_id and h.hp > h.max_hp * 0.55:
				centroid += h.global_position
				count += 1
		if count == 0:
			continue
		centroid /= float(count)
		var boss: JungleMonster = null
		var best_bd := 99999.0
		for b in bosses:
			var bd := Vector2(b.global_position.x - centroid.x, b.global_position.z - centroid.z).length()
			if bd < best_bd:
				best_bd = bd
				boss = b
		if boss == null:
			continue
		var rallied := 0
		for h in _heroes:
			if not h.alive or h.team != t_id or h.ai_controller == null:
				continue
			if h.hp < h.max_hp * 0.68:
				continue
			var d := Vector2(h.global_position.x - boss.global_position.x, h.global_position.z - boss.global_position.z).length()
			if (h.assigned_lane == "JUNGLE" and d < 46.0) or d < 28.0:
				h.ai_controller.call("set_rally", boss.global_position, 6.0)
				rallied += 1
				if rallied >= 2:
					break


func _unhandled_input(event: InputEvent) -> void:
	if match_ended:
		return

	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.echo:
			return
		if ke.pressed:
			match ke.keycode:
				KEY_ESCAPE:
					if _aiming_slot >= 0:
						_cancel_aim()
					elif _hud._shop_panel.visible:
						_hud.toggle_shop()
					elif _hud._scoreboard_panel.visible:
						_hud.toggle_scoreboard()
					else:
						_hud.toggle_pause()
				KEY_P:
					_cancel_aim()
					_hud.toggle_shop()
				KEY_TAB:
					_cancel_aim()
					_hud.toggle_scoreboard()
				KEY_Y:
					_cam_locked = not _cam_locked
					if _cam_locked and _player:
						_cam_focus = _player.global_position
				KEY_F1:
					if not _hud.is_modal_open():
						_on_quick_signal("attack")
				KEY_F2:
					if not _hud.is_modal_open():
						_on_quick_signal("retreat")
				KEY_F3:
					if not _hud.is_modal_open():
						_on_quick_signal("rally")
				KEY_B:
					if _player and not _hud.is_modal_open():
						_player.start_recall()
				KEY_H:
					if _player and not _hud.is_modal_open():
						_player.cast_recovery()
				KEY_F:
					if _player and not _hud.is_modal_open():
						_player.cast_summoner_skill(_get_smart_aim_pos(7.0))
				KEY_SPACE, KEY_J:
					if not _hud.is_modal_open():
						_player_smart_attack("smart")
				KEY_N:
					if not _hud.is_modal_open():
						_player_smart_attack("minion")
				KEY_M:
					if not _hud.is_modal_open():
						_player_smart_attack("tower")
				KEY_Q, KEY_1:
					if ke.ctrl_pressed and _player:
						_player.upgrade_skill(0)
					elif not _hud.is_modal_open():
						_begin_aim(0, false)
				KEY_E, KEY_2:
					if ke.ctrl_pressed and _player:
						_player.upgrade_skill(1)
					elif not _hud.is_modal_open():
						_begin_aim(1, false)
				KEY_R, KEY_3:
					if ke.ctrl_pressed and _player:
						_player.upgrade_skill(2)
					elif not _hud.is_modal_open():
						_begin_aim(2, false)
		else:
			match ke.keycode:
				KEY_Q, KEY_1:
					if _aiming_slot == 0:
						_release_aim(0)
				KEY_E, KEY_2:
					if _aiming_slot == 1:
						_release_aim(1)
				KEY_R, KEY_3:
					if _aiming_slot == 2:
						_release_aim(2)

	elif event is InputEventMouseButton and not _hud.is_modal_open():
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_cam_zoom = maxf(0.65, _cam_zoom - 0.08)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_cam_zoom = minf(1.45, _cam_zoom + 0.08)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mid_dragging = mb.pressed
			if _mid_dragging:
				_cam_locked = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if _aiming_slot >= 0:
				_cancel_aim()
			else:
				_handle_world_click(mb.position, true)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _aiming_slot >= 0:
				_release_aim(_aiming_slot)
			else:
				_handle_world_click(mb.position, false)

	elif event is InputEventMouseMotion and _mid_dragging:
		var mm := event as InputEventMouseMotion
		_cam_focus -= Vector3(mm.relative.x, 0.0, mm.relative.y) * 0.06 * _cam_zoom


func _handle_world_click(screen_pos: Vector2, is_right: bool) -> void:
	if _player == null or not _player.alive:
		return
	var wp := _screen_to_ground(screen_pos)
	if wp == Vector3.INF:
		return

	if is_right:
		var clicked_enemy := _find_enemy_under_cursor(screen_pos, wp)
		if clicked_enemy != null:
			_attack_target = clicked_enemy
			_attack_nav_path.clear()
			_attack_nav_timer = 0.0
			_has_move_target = false
			_player.cancel_recall()
			SkillVFX.spawn_ring(self, clicked_enemy.global_position, 1.4, Color(1.0, 0.35, 0.30), 0.25)
			return

	_attack_target = null
	_attack_nav_path.clear()
	_move_target = resolve_unit_position(wp, _player.unit_radius, false)
	_move_path = find_nav_path(_player.global_position, _move_target)
	_has_move_target = true
	_player.cancel_recall()
	SkillVFX.spawn_ring(self, _move_target, 0.9, Color(0.35, 0.92, 0.55), 0.24, 0.2)


func _process_player_input(dt: float) -> void:
	if _player == null or not _player.alive:
		if _aiming_slot >= 0:
			_cancel_aim()
		return
	if _player.is_stunned() or _player.dash_active:
		if _aiming_slot >= 0 and _player.can_cast_skill(_aiming_slot):
			_show_active_skill_indicator(_aiming_slot)
		elif _skill_indicator and _skill_indicator.visible:
			_skill_indicator.hide_indicator()
		return

	if _aiming_slot >= 0:
		_show_active_skill_indicator(_aiming_slot)

	if _hud.is_modal_open():
		return

	# WASD / 方向键直接控制移动
	var ix := Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	var iz := Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	if Input.is_key_pressed(KEY_D):
		ix += 1.0
	if Input.is_key_pressed(KEY_A):
		ix -= 1.0
	if Input.is_key_pressed(KEY_S):
		iz += 1.0
	if Input.is_key_pressed(KEY_W):
		iz -= 1.0

	var move_vec := Vector3(clampf(ix, -1.0, 1.0), 0.0, clampf(iz, -1.0, 1.0))
	if move_vec.length_squared() > 0.01:
		_has_move_target = false
		_attack_target = null
		_attack_nav_path.clear()
		_player.cancel_recall()
		_player.move_in_dir(move_vec, dt)
		return

	if _attack_target != null:
		if not is_instance_valid(_attack_target) or not _attack_target.alive or not _attack_target.is_visible_to(_player.team):
			_attack_target = null
			_attack_nav_path.clear()
			_player.walk_speed_norm = 0.0
		else:
			_player.cancel_recall()
			var d := Vector2(_attack_target.global_position.x - _player.global_position.x, _attack_target.global_position.z - _player.global_position.z).length()
			if d <= _player.attack_range + _attack_target.unit_radius * 0.5:
				_player.walk_speed_norm = 0.0
				_player.perform_basic_attack(_attack_target)
			else:
				if _nav_grid != null and not _nav_grid.has_clear_line(_player.global_position, _attack_target.global_position):
					_attack_nav_timer -= dt
					if _attack_nav_path.is_empty() or _attack_nav_timer <= 0.0:
						_attack_nav_timer = 0.25
						_attack_nav_path = find_nav_path(_player.global_position, _attack_target.global_position)
					while _attack_nav_path.size() > 1 and Vector2(_attack_nav_path[0].x - _player.global_position.x, _attack_nav_path[0].z - _player.global_position.z).length() <= 0.75:
						_attack_nav_path.remove_at(0)
					var next_pt: Vector3 = _attack_nav_path[0] if _attack_nav_path.size() > 0 else _attack_target.global_position
					_player.move_in_dir(next_pt - _player.global_position, dt)
				else:
					_attack_nav_path.clear()
					_player.move_in_dir(_attack_target.global_position - _player.global_position, dt)
		return

	if _has_move_target:
		while _move_path.size() > 1:
			var wp_now: Vector3 = _move_path[0]
			if Vector2(wp_now.x - _player.global_position.x, wp_now.z - _player.global_position.z).length() <= 0.65:
				_move_path.remove_at(0)
			else:
				break
		var cur_wp: Vector3 = _move_path[0] if _move_path.size() > 0 else _move_target
		var diff := Vector3(cur_wp.x - _player.global_position.x, 0.0, cur_wp.z - _player.global_position.z)
		if diff.length() <= 0.35 and _move_path.size() <= 1:
			_has_move_target = false
			_move_path.clear()
			_player.walk_speed_norm = 0.0
		else:
			_player.move_in_dir(diff, dt)
	else:
		_player.walk_speed_norm = 0.0


func _player_smart_attack(filter: String) -> void:
	if _player == null or not _player.alive:
		return
	var target := _find_best_player_aa_target(filter)
	if target != null:
		_player.cancel_recall()
		_attack_target = target
		_attack_nav_path.clear()
		_has_move_target = false
		var d := Vector2(target.global_position.x - _player.global_position.x, target.global_position.z - _player.global_position.z).length()
		if d <= _player.attack_range + target.unit_radius * 0.55:
			_player.perform_basic_attack(target)


func _find_best_player_aa_target(filter: String) -> UnitBase:
	var search_r := _player.attack_range + 5.0
	var candidates: Array = get_units_in_radius(_player.global_position, search_r, _player.team, true, false)
	var best: UnitBase = null
	var best_score := -99999.0

	for u in candidates:
		if not u.is_visible_to(_player.team):
			continue
		if filter == "minion" and (u.is_hero() or u.is_structure()):
			continue
		if filter == "tower" and not u.is_structure():
			continue

		var d := Vector2(u.global_position.x - _player.global_position.x, u.global_position.z - _player.global_position.z).length()
		var score := -d * 5.0
		if filter == "smart":
			if u.is_hero():
				score += 200.0 + (1.0 - u.hp / maxf(1.0, u.max_hp)) * 80.0
			elif u.unit_type == "minion" or u.unit_type == "monster":
				score += 80.0
			elif u.is_structure():
				score += 40.0
		if d <= _player.attack_range + u.unit_radius * 0.55:
			score += 120.0
		if score > best_score:
			best_score = score
			best = u
	return best


func _on_hud_skill_pressed(slot: int) -> void:
	_begin_aim(slot, true)


func _on_hud_skill_released(slot: int) -> void:
	_release_aim(slot)


func _begin_aim(slot: int, from_hud: bool = false) -> void:
	if _player == null or not _player.can_cast_skill(slot):
		return
	_aiming_slot = slot
	_aim_from_hud = from_hud
	if _hud:
		_hud.set_aim_hint(true)


func _release_aim(slot: int) -> void:
	if _aiming_slot != slot:
		return
	_aiming_slot = -1
	_aim_from_hud = false
	_skill_indicator.hide_indicator()
	if _hud:
		_hud.set_aim_hint(false)
	if _player == null or not _player.can_cast_skill(slot):
		return
	var sk: Dictionary = _player.hero_def["skills"][slot]
	var target_pos := _get_smart_aim_pos(float(sk["range"]))
	_player.cast_skill(slot, target_pos)


func _cancel_aim() -> void:
	_aiming_slot = -1
	_aim_from_hud = false
	_skill_indicator.hide_indicator()
	if _hud:
		_hud.set_aim_hint(false)


func _show_active_skill_indicator(slot: int) -> void:
	var sk: Dictionary = _player.hero_def["skills"][slot]
	var ind_type: String = String(sk["indicator"])
	var sk_range := float(sk["range"])
	var sk_rad := float(sk.get("radius", 2.0))
	if _player.hero_id == "guanyu" and not _player.guanyu_is_charged:
		if slot == 0:
			ind_type = "circle"
			sk_range = 0.0
			sk_rad = 4.2
		elif slot == 2:
			ind_type = "self"
			sk_range = 0.0
			sk_rad = 2.6
	var wp := _get_smart_aim_pos(sk_range)
	_skill_indicator.show_indicator(_player.global_position, wp, ind_type, sk_range, sk_rad, _player.hero_def["color"])


func _get_smart_aim_pos(max_range: float) -> Vector3:
	if _player == null:
		return Vector3.ZERO
	var mpos := get_viewport().get_mouse_position()
	var wp := _screen_to_ground(mpos)
	if wp != Vector3.INF:
		var flat := Vector3(wp.x - _player.global_position.x, 0.0, wp.z - _player.global_position.z)
		# 若从右下角技能盘点击未拖出技能盘区域，或光标离英雄过近，智能瞄准最近可见敌人
		var vp_sz := get_viewport().get_visible_rect().size
		var tapped_hud_wheel := _aim_from_hud and mpos.x > vp_sz.x - 360.0 and mpos.y > vp_sz.y - 280.0
		if not tapped_hud_wheel and flat.length() >= 0.8:
			return wp

	# 智能锁定范围内最近敌方单位（优先英雄，其次小兵/野怪，最后建筑）
	var foes: Array = get_units_in_radius(_player.global_position, maxf(6.0, max_range), _player.team, true, false)
	var best_u: UnitBase = null
	var best_score := -99999.0
	for f in foes:
		if not f.is_visible_to(_player.team):
			continue
		var d := Vector2(f.global_position.x - _player.global_position.x, f.global_position.z - _player.global_position.z).length()
		var score := -d
		if f.is_hero():
			score += 200.0
		elif not f.is_structure():
			score += 100.0
		if score > best_score:
			best_score = score
			best_u = f
	if best_u != null:
		return best_u.global_position
	var fwd := -_player.transform.basis.z
	return _player.global_position + fwd * minf(6.0, max_range)


func _screen_to_ground(screen_pos: Vector2) -> Vector3:
	if _camera == null:
		return Vector3.INF
	var origin := _camera.project_ray_origin(screen_pos)
	var dir := _camera.project_ray_normal(screen_pos)
	var plane := Plane(Vector3.UP, 0.0)
	var hit: Variant = plane.intersects_ray(origin, dir)
	if hit == null:
		return Vector3.INF
	return hit as Vector3


func add_camera_shake(intensity: float, duration: float) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_timer = maxf(_shake_timer, duration)


func _update_camera(dt: float) -> void:
	if _camera == null:
		return
	if _cam_locked and _player != null:
		_cam_focus = _cam_focus.lerp(_player.global_position, clampf(dt * 12.0, 0.0, 1.0))
	var hx: float = float(map_config["half_x"])
	var hz: float = float(map_config["half_z"])
	_cam_focus.x = clampf(_cam_focus.x, -hx, hx)
	_cam_focus.z = clampf(_cam_focus.z, -hz, hz)

	var shake_off := Vector3.ZERO
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - dt)
		var mag := _shake_intensity * clampf(_shake_timer / 0.25, 0.0, 1.0)
		shake_off = Vector3(randf_range(-mag, mag), randf_range(-mag * 0.5, mag * 0.5), randf_range(-mag, mag))
		if _shake_timer <= 0.0:
			_shake_intensity = 0.0

	var offset := Vector3(0.0, 18.5, 14.5) * _cam_zoom
	_camera.global_position = _cam_focus + offset + shake_off
	_camera.look_at(_cam_focus + shake_off * 0.35, Vector3.UP)


# === 兵线、血包、草丛、位置碰撞与单位查询 ===
func _spawn_minion_wave() -> void:
	_wave_count += 1
	var match_min := match_time / 60.0
	var lanes: Dictionary = map_config["lanes"]
	var blue_vanguard := _blue_overlord_waves > 0
	var red_vanguard := _red_overlord_waves > 0
	if blue_vanguard:
		_blue_overlord_waves -= 1
	if red_vanguard:
		_red_overlord_waves -= 1

	for lane_name in lanes.keys():
		var wps: Array[Vector3] = []
		for p in lanes[lane_name]:
			wps.append(p)
		var rev_wps: Array[Vector3] = []
		for i in range(wps.size() - 1, -1, -1):
			rev_wps.append(wps[i])

		var kinds: Array[String] = ["melee", "melee", "ranged"]
		if _wave_count % 3 == 0:
			kinds.append("siege")

		var blue_kinds: Array[String] = []
		for k in kinds:
			blue_kinds.append(k)
		if _red_destroyed_tier2.get(lane_name, false) or blue_vanguard:
			blue_kinds.append("super")
		var red_kinds: Array[String] = []
		for k in kinds:
			red_kinds.append(k)
		if _blue_destroyed_tier2.get(lane_name, false) or red_vanguard:
			red_kinds.append("super")

		var spacing := 1.1 if is_1v1 else 1.6
		for i in blue_kinds.size():
			var m := MinionUnit.new()
			add_child(m)
			m.setup(self, GameState.TEAM_BLUE, lane_name, blue_kinds[i], wps, match_min)
			var dir := (wps[1] - wps[0]).normalized()
			m.global_position -= dir * (float(i) * spacing)
			_minions.append(m)

		for i in red_kinds.size():
			var m := MinionUnit.new()
			add_child(m)
			m.setup(self, GameState.TEAM_RED, lane_name, red_kinds[i], rev_wps, match_min)
			var dir := (rev_wps[1] - rev_wps[0]).normalized()
			m.global_position -= dir * (float(i) * spacing)
			_minions.append(m)


func _update_heal_relics(dt: float) -> void:
	for r in _heal_relics:
		var mesh: MeshInstance3D = r["mesh"]
		if r["cooldown"] > 0.0:
			r["cooldown"] -= dt
			mesh.visible = r["cooldown"] <= 0.0
		else:
			mesh.rotation.y += dt * 2.0
			var pos: Vector3 = r["pos"]
			for h in _heroes:
				if not h.alive:
					continue
				if h.hp < h.max_hp * 0.96 or (h.resource_type == "mana" and h.mana < h.max_mana * 0.96):
					if Vector2(h.global_position.x - pos.x, h.global_position.z - pos.z).length() <= 2.1:
						h.heal(360.0)
						if h.resource_type == "mana":
							h.mana = minf(h.max_mana, h.mana + 160.0)
						r["cooldown"] = 45.0
						mesh.visible = false
						SkillVFX.spawn_ring(self, pos, 2.2, Color(0.30, 0.95, 0.45), 0.32)
						play_battle_sfx("shield", pos, -9.0)
						break


func _update_bushes_and_visibility() -> void:
	for b_idx in _bushes.size():
		var b: Dictionary = _bushes[b_idx]
		var bp: Vector3 = b["pos"]
		var bs: Vector2 = b["size"]
		var mat: StandardMaterial3D = b["mat"]
		var blue_inside := false
		for h in _heroes:
			if h.alive and h.team == GameState.TEAM_BLUE:
				if absf(h.global_position.x - bp.x) <= bs.x * 0.5 + 1.5 and absf(h.global_position.z - bp.z) <= bs.y * 0.5 + 1.5:
					blue_inside = true
					break
		mat.albedo_color.a = 0.36 if blue_inside else 0.92

	for h in _heroes:
		if not h.alive:
			continue
		h.is_in_bush = false
		h.current_bush_idx = -1
		for b_idx in _bushes.size():
			var b: Dictionary = _bushes[b_idx]
			var bp: Vector3 = b["pos"]
			var bs: Vector2 = b["size"]
			if absf(h.global_position.x - bp.x) <= bs.x * 0.5 and absf(h.global_position.z - bp.z) <= bs.y * 0.5:
				h.is_in_bush = true
				h.current_bush_idx = b_idx
				break
		h.visible = h.is_visible_to(GameState.TEAM_BLUE)


func _cleanup_dead_minions() -> void:
	var i := _minions.size() - 1
	while i >= 0:
		if not is_instance_valid(_minions[i]) or not _minions[i].alive:
			if is_instance_valid(_minions[i]):
				_minions[i].queue_free()
			_minions.remove_at(i)
		i -= 1


func resolve_unit_position(pos: Vector3, radius: float, ignore_obstacles: bool) -> Vector3:
	var hx: float = float(map_config["half_x"]) - radius - 0.3
	var hz: float = float(map_config["half_z"]) - radius - 0.3
	var x := clampf(pos.x, -hx, hx)
	var z := clampf(pos.z, -hz, hz)

	if not ignore_obstacles:
		for obs in _obstacles:
			var op: Vector3 = obs["pos"]
			var oh: Vector2 = obs["half"]
			var ex: float = oh.x + radius
			var ez: float = oh.y + radius
			var dx := x - op.x
			var dz := z - op.z
			if absf(dx) < ex and absf(dz) < ez:
				var px := ex - absf(dx)
				var pz := ez - absf(dz)
				if px < pz:
					x += px if dx >= 0.0 else -px
				else:
					z += pz if dz >= 0.0 else -pz
		for tw in _towers:
			if not is_instance_valid(tw) or not tw.alive:
				continue
			var ped_r := 2.20 if tw.tier == 3 else (1.30 if tw.tier == 2 else 1.15)
			var min_r := ped_r + radius
			var tdx := x - tw.global_position.x
			var tdz := z - tw.global_position.z
			var td2 := tdx * tdx + tdz * tdz
			if td2 < min_r * min_r:
				var td := sqrt(td2)
				var nx := tdx / td if td > 0.001 else 1.0
				var nz := tdz / td if td > 0.001 else 0.0
				x = tw.global_position.x + nx * min_r
				z = tw.global_position.z + nz * min_r

	return Vector3(x, 0.0, z)


func get_units_in_radius(center: Vector3, radius: float, viewer_team: int, enemies_only: bool, heroes_only: bool) -> Array:
	var res: Array = []

	for h in _heroes:
		if not is_instance_valid(h) or not h.alive:
			continue
		if enemies_only and h.team == viewer_team:
			continue
		if not enemies_only and h.team != viewer_team:
			continue
		var dx := h.global_position.x - center.x
		var dz := h.global_position.z - center.z
		var rr := radius + h.unit_radius
		if dx * dx + dz * dz <= rr * rr:
			res.append(h)

	if heroes_only:
		return res

	for m in _minions:
		if not is_instance_valid(m) or not m.alive:
			continue
		if enemies_only and m.team == viewer_team:
			continue
		if not enemies_only and m.team != viewer_team:
			continue
		var dx := m.global_position.x - center.x
		var dz := m.global_position.z - center.z
		var rr := radius + m.unit_radius
		if dx * dx + dz * dz <= rr * rr:
			res.append(m)

	if enemies_only:
		for jb in _monsters:
			if not is_instance_valid(jb) or not jb.alive:
				continue
			var dx := jb.global_position.x - center.x
			var dz := jb.global_position.z - center.z
			var rr := radius + jb.unit_radius
			if dx * dx + dz * dz <= rr * rr:
				res.append(jb)

		for tw in _towers:
			if not is_instance_valid(tw) or not tw.alive or tw.team == viewer_team:
				continue
			var dx := tw.global_position.x - center.x
			var dz := tw.global_position.z - center.z
			var rr := radius + tw.unit_radius
			if dx * dx + dz * dz <= rr * rr:
				res.append(tw)

	return res


func _find_enemy_under_cursor(screen_pos: Vector2, ground_wp: Vector3) -> UnitBase:
	if _player == null:
		return null
	if _camera == null:
		return _find_enemy_near_point(ground_wp, 1.9)
	var ray_o := _camera.project_ray_origin(screen_pos)
	var ray_d := _camera.project_ray_normal(screen_pos)
	var best: UnitBase = null
	var best_score := 99999.0
	var candidates: Array = []
	for h in _heroes:
		if is_instance_valid(h) and h.alive and h.team != _player.team and h.is_visible_to(_player.team):
			candidates.append(h)
	for tw in _towers:
		if is_instance_valid(tw) and tw.alive and tw.team != _player.team:
			candidates.append(tw)
	for jb in _monsters:
		if is_instance_valid(jb) and jb.alive:
			candidates.append(jb)
	for m in _minions:
		if is_instance_valid(m) and m.alive and m.team != _player.team and m.is_visible_to(_player.team):
			candidates.append(m)

	for u_raw in candidates:
		var u := u_raw as UnitBase
		var hit_h: float = 4.4 if u.is_structure() else (2.4 if u.is_hero() else 1.5)
		var hit_r: float = u.unit_radius + (0.85 if u.is_hero() else (0.75 if u.is_structure() else 0.55))
		var seg_d: float = _ray_to_vertical_segment_dist(ray_o, ray_d, u.global_position, hit_h)
		if seg_d <= hit_r:
			var sc: float = seg_d - (0.35 if u.is_hero() else 0.0)
			if sc < best_score:
				best_score = sc
				best = u
	if best != null:
		return best
	return _find_enemy_near_point(ground_wp, 1.65)


func _ray_to_vertical_segment_dist(ray_o: Vector3, ray_d: Vector3, base: Vector3, height: float) -> float:
	var min_d := 99999.0
	for i in 4:
		var p := base + Vector3(0.0, height * (float(i) / 3.0), 0.0)
		var to_p := p - ray_o
		var proj := maxf(0.0, to_p.dot(ray_d))
		var closest := ray_o + ray_d * proj
		var d := closest.distance_to(p)
		if d < min_d:
			min_d = d
	return min_d


func _find_enemy_near_point(point: Vector3, max_dist: float) -> UnitBase:
	var best: UnitBase = null
	var best_d := max_dist
	var list: Array = get_units_in_radius(point, max_dist, _player.team, true, false)
	for u in list:
		if not u.is_visible_to(_player.team):
			continue
		var d := Vector2(u.global_position.x - point.x, u.global_position.z - point.z).length()
		if d < best_d:
			best_d = d
			best = u
	return best


func has_ally_vision_in_bush(viewer_team: int, bush_idx: int, target_pos: Vector3) -> bool:
	for h in _heroes:
		if h.alive and h.team == viewer_team:
			if h.current_bush_idx == bush_idx and bush_idx >= 0:
				return true
			if Vector2(h.global_position.x - target_pos.x, h.global_position.z - target_pos.z).length() <= 3.5:
				return true
	for mn in _minions:
		if mn.alive and mn.team == viewer_team:
			if Vector2(mn.global_position.x - target_pos.x, mn.global_position.z - target_pos.z).length() <= 3.5:
				return true
	return false


func has_friendly_minions_in_radius(p_team: int, center: Vector3, radius: float) -> bool:
	for mn in _minions:
		if mn.alive and mn.team == p_team:
			if Vector2(mn.global_position.x - center.x, mn.global_position.z - center.z).length() <= radius:
				return true
	return false


func get_enemy_towers(p_team: int) -> Array:
	var out: Array = []
	for tw in _towers:
		if tw.alive and tw.team != p_team:
			out.append(tw)
	return out


func get_nearest_jungle_monster(pos: Vector3, _team: int) -> UnitBase:
	var best: UnitBase = null
	var best_d := 99999.0
	for jb in _monsters:
		if not jb.alive or jb.is_boss():
			continue
		var d := Vector2(jb.global_position.x - pos.x, jb.global_position.z - pos.z).length()
		if d < best_d:
			best_d = d
			best = jb
	return best


func get_jungle_camp_for_ai(hero: HeroUnit) -> JungleMonster:
	if hero == null:
		return null
	var best_own: JungleMonster = null
	var best_own_d := 99999.0
	var best_any: JungleMonster = null
	var best_any_d := 99999.0
	for jb in _monsters:
		if not jb.alive or jb.is_boss():
			continue
		var d := Vector2(jb.global_position.x - hero.global_position.x, jb.global_position.z - hero.global_position.z).length()
		var diag := jb.global_position.x + jb.global_position.z
		var is_own := (diag < 2.0) if hero.team == GameState.TEAM_BLUE else (diag > -2.0)
		if jb.kind == "river_spirit":
			is_own = d < 18.0
		if is_own and d < best_own_d:
			best_own_d = d
			best_own = jb
		if d < best_any_d and d < 62.0:
			best_any_d = d
			best_any = jb
	return best_own if best_own != null else best_any


func get_nearest_epic_boss(pos: Vector3) -> JungleMonster:
	var best: JungleMonster = null
	var best_d := 99999.0
	for jb in _monsters:
		if not jb.alive or not jb.is_boss():
			continue
		var d := Vector2(jb.global_position.x - pos.x, jb.global_position.z - pos.z).length()
		if d < best_d:
			best_d = d
			best = jb
	return best


func spawn_machao_spear(owner_hero: HeroUnit, pos: Vector3) -> void:
	if not is_instance_valid(owner_hero) or not owner_hero.alive:
		return
	var active_spears: Array[Projectile] = []
	for i in range(_spears.size() - 1, -1, -1):
		var s := _spears[i]
		if not is_instance_valid(s):
			_spears.remove_at(i)
		elif s.owner_unit == owner_hero and s.kind == "machao_spear":
			active_spears.append(s)
	if active_spears.size() >= 3:
		var oldest := active_spears[active_spears.size() - 1]
		_spears.erase(oldest)
		oldest.queue_free()
	var sp := Projectile.new()
	add_child(sp)
	sp.setup_spear_plant(self, owner_hero, resolve_unit_position(pos, 0.5, false))
	_spears.append(sp)


func count_machao_spears(owner_hero: HeroUnit) -> int:
	var c := 0
	for s in _spears:
		if is_instance_valid(s) and s.owner_unit == owner_hero and s.kind == "machao_spear":
			c += 1
	return c


func find_nearest_machao_spear(owner_hero: HeroUnit) -> Projectile:
	var best: Projectile = null
	var best_d := 99999.0
	var i := _spears.size() - 1
	while i >= 0:
		var s := _spears[i]
		if not is_instance_valid(s):
			_spears.remove_at(i)
		elif s.owner_unit == owner_hero and s.kind == "machao_spear":
			var d := Vector2(s.global_position.x - owner_hero.global_position.x, s.global_position.z - owner_hero.global_position.z).length()
			if d < best_d and d <= 18.0:
				best_d = d
				best = s
		i -= 1
	return best


func _apply_unit_separation(dt: float) -> void:
	var step := clampf(dt * 8.0, 0.05, 0.4)
	# 英雄间局部软排斥，避免近战重叠糊成一团
	var hc := _heroes.size()
	for i in hc:
		var a := _heroes[i]
		if not is_instance_valid(a) or not a.alive or a.dash_active:
			continue
		for j in range(i + 1, hc):
			var b := _heroes[j]
			if not is_instance_valid(b) or not b.alive or b.dash_active:
				continue
			var dx := b.global_position.x - a.global_position.x
			var dz := b.global_position.z - a.global_position.z
			var min_d := a.unit_radius + b.unit_radius
			var d2 := dx * dx + dz * dz
			if d2 < min_d * min_d:
				var d := sqrt(d2)
				var push := (min_d - d) * 0.5 * step
				var nx := dx / d if d > 0.001 else 1.0
				var nz := dz / d if d > 0.001 else 0.0
				a.translate_planar(Vector3(-nx * push, 0.0, -nz * push))
				b.translate_planar(Vector3(nx * push, 0.0, nz * push))

	# 小兵间局部软排斥（限制仅处理相邻近小兵）
	var mc := _minions.size()
	for i in mc:
		var a := _minions[i]
		if not is_instance_valid(a) or not a.alive:
			continue
		for j in range(i + 1, mc):
			var b := _minions[j]
			if not is_instance_valid(b) or not b.alive:
				continue
			var dx := b.global_position.x - a.global_position.x
			var dz := b.global_position.z - a.global_position.z
			if absf(dx) > 1.6 or absf(dz) > 1.6:
				continue
			var min_d := a.unit_radius + b.unit_radius
			var d2 := dx * dx + dz * dz
			if d2 < min_d * min_d:
				var d := sqrt(d2)
				var push := (min_d - d) * 0.45 * step
				var nx := dx / d if d > 0.001 else 0.707
				var nz := dz / d if d > 0.001 else 0.707
				a.translate_planar(Vector3(-nx * push, 0.0, -nz * push))
				b.translate_planar(Vector3(nx * push, 0.0, nz * push))


# === 战斗回调与播报 ===
func on_unit_damaged(victim: UnitBase, attacker: UnitBase, amount: float, dmg_type: String, is_crit: bool, tag: String) -> void:
	if tag == "burn" or tag == "thorns":
		return
	var show_impact := attacker == _player or (victim.is_hero() and attacker.is_hero()) or (victim == _player and attacker.is_structure())
	if show_impact and amount > 0.0 and victim.is_visible_in_tree() and victim.is_visible_to(GameState.TEAM_BLUE):
		var raw_dir := victim.global_position - attacker.global_position
		raw_dir.y = 0.0
		var direction := raw_dir.normalized() if raw_dir.length_squared() > 0.0004 else Vector3.FORWARD
		var height := clampf(victim.unit_radius * 1.65, 0.84, 2.1)
		var radius := clampf(victim.unit_radius * 1.65, 0.85, 1.45)
		var impact_pos := victim.global_position + Vector3.UP * height
		if victim.is_structure():
			impact_pos = victim.global_position + Vector3.UP * 3.25 - direction * victim.unit_radius * 0.52
		SkillVFX.spawn_impact(self, impact_pos, direction, radius, dmg_type, is_crit)
	if victim.is_structure() and attacker != null and attacker.is_hero():
		var tw_hit := victim as TowerUnit
		if tw_hit.team == GameState.TEAM_BLUE:
			var last_t: float = float(_tower_alert_cd.get(victim, -99.0))
			if match_time - last_t >= 12.0:
				_tower_alert_cd[victim] = match_time
				if _hud:
					_hud.add_minimap_ping(victim.global_position, Color(1.0, 0.28, 0.25))
					_hud.push_kill_feed("我方%s正在遭受攻击！" % victim.unit_name, Color(1.0, 0.45, 0.32))
				AudioSynth.play("ping", -11.0)
		if tw_hit.tier >= 2:
			var defenders := 0
			for h in _heroes:
				if h.alive and h.team == tw_hit.team and h.ai_controller != null and h.hp > h.max_hp * 0.40:
					if Vector2(h.global_position.x - tw_hit.global_position.x, h.global_position.z - tw_hit.global_position.z).length() <= 52.0:
						h.ai_controller.call("set_rally", tw_hit.global_position, 5.5)
						defenders += 1
						if defenders >= 2:
							break
	if victim.is_hero() and attacker.is_hero() and victim.team != attacker.team:
		for tw in _towers:
			if tw.alive and tw.team == victim.team:
				var dv := Vector2(victim.global_position.x - tw.global_position.x, victim.global_position.z - tw.global_position.z).length()
				if dv <= tw.attack_range + 2.0:
					tw.notify_hero_aggro(attacker)


func on_unit_killed(victim: UnitBase, killer: Node3D) -> void:
	var killer_hero: HeroUnit = killer as HeroUnit if killer is HeroUnit else null

	# 分配周边经验与补刀金币
	if victim.unit_type == "minion":
		var mn := victim as MinionUnit
		if killer_hero != null and killer_hero.team != mn.team:
			killer_hero.gain_gold(mn.gold_reward)
			killer_hero.gain_exp(mn.exp_reward)
			if killer_hero == _player:
				spawn_floating_text(mn.global_position + Vector3(0, 2.0, 0), "+%d金" % mn.gold_reward, Color(1.0, 0.88, 0.25), 1.1)
		for h in _heroes:
			if h.alive and h.team != mn.team:
				if Vector2(h.global_position.x - mn.global_position.x, h.global_position.z - mn.global_position.z).length() <= 12.5:
					if h != killer_hero:
						h.gain_exp(mn.exp_reward)
						h.gain_gold(int(mn.gold_reward * 0.45))
	elif victim.unit_type == "monster":
		var jb := victim as JungleMonster
		jb.visible = false
		jb.respawn_timer = jb.respawn_duration
		if killer_hero != null:
			killer_hero.gain_gold(jb.gold_reward)
			killer_hero.gain_exp(jb.exp_reward)
			if killer_hero == _player:
				spawn_floating_text(jb.global_position + Vector3(0, 2.5, 0), "+%d金" % jb.gold_reward, Color(1.0, 0.88, 0.25), 1.25)
			if jb.kind == "blue_buff":
				killer_hero.blue_buff_timer = 70.0
				killer_hero.recalc_stats()
				_hud.push_kill_feed("%s 获得了蔚蓝之力 (冷却/回蓝)" % killer_hero.unit_name, Color(0.45, 0.88, 1.0))
			elif jb.kind == "red_buff":
				killer_hero.red_buff_timer = 70.0
				_hud.push_kill_feed("%s 获得了腥红之力 (灼烧/减速)" % killer_hero.unit_name, Color(1.0, 0.48, 0.30))
			elif jb.kind == "boss_tyrant":
				for h in _heroes:
					if h.team == killer_hero.team:
						h.gain_gold(160)
						h.gain_exp(180.0)
						h.tyrant_buff_timer = 90.0
						h.recalc_stats()
				_hud.show_banner("【暴君】已被 %s 击败 · 全队获得狂怒加持！" % killer_hero.unit_name, 3.0, Color(1.0, 0.80, 0.25))
			elif jb.kind == "boss_overlord":
				if killer_hero.team == GameState.TEAM_BLUE:
					_blue_overlord_waves += 2
				else:
					_red_overlord_waves += 2
				for h in _heroes:
					if h.team == killer_hero.team:
						h.gain_gold(190)
						h.gain_exp(210.0)
						h.overlord_buff_timer = 90.0
						h.recalc_stats()
				_hud.show_banner("【暗影主宰】已被 %s 击败 · 主宰先锋出击！" % killer_hero.unit_name, 3.2, Color(0.82, 0.48, 1.0))
	elif victim.is_structure():
		var tw := victim as TowerUnit
		tw.play_collapse()
		SkillVFX.spawn_aoe_flash(self, tw.global_position, 4.0 if tw.tier == 3 else 2.9, Color("b49b75"), 0.72)
		add_camera_shake(0.32, 0.28)
		AudioSynth.play("gong", -5.0)
		if tw.tier == 3:
			var win_col := Color(1.0, 0.85, 0.30) if tw.team == GameState.TEAM_RED else Color(1.0, 0.28, 0.22)
			SkillVFX.spawn_pillar(self, tw.global_position, 2.2, 7.5, win_col, 0.75)
			SkillVFX.spawn_ring(self, tw.global_position, 4.8, win_col, 0.45)
			SkillVFX.spawn_ring(self, tw.global_position, 8.2, win_col, 0.65)
			SkillVFX.spawn_ring(self, tw.global_position, 11.5, win_col, 0.85)
			_end_match(tw.team == GameState.TEAM_RED)
			return
		if tw.tier == 2:
			if tw.team == GameState.TEAM_BLUE:
				_blue_destroyed_tier2[tw.lane] = true
			else:
				_red_destroyed_tier2[tw.lane] = true
		var reward_team := GameState.TEAM_RED if tw.team == GameState.TEAM_BLUE else GameState.TEAM_BLUE
		for h in _heroes:
			if h.team == reward_team:
				h.gain_gold(140)
		var tag_col := Color(0.38, 0.85, 1.0) if reward_team == GameState.TEAM_BLUE else Color(1.0, 0.42, 0.35)
		_hud.show_banner("%s 已被摧毁！" % tw.unit_name, 2.8, tag_col)
		_hud.push_kill_feed("%s 已被摧毁" % tw.unit_name, tag_col)
	elif victim.is_hero():
		var vh := victim as HeroUnit
		var credited_killer: Node3D = killer
		if killer_hero == null:
			var recent_h := vh.get_recent_killer_hero(10.0)
			if recent_h != null:
				killer_hero = recent_h
				credited_killer = recent_h
		vh.on_hero_died(credited_killer)
		if vh.team == GameState.TEAM_RED:
			blue_kills += 1
		else:
			red_kills += 1

		var k_team_tag := ""
		if credited_killer is UnitBase:
			k_team_tag = "[我方]" if (credited_killer as UnitBase).team == GameState.TEAM_BLUE else "[敌方]"
		var k_name: String = (k_team_tag + (credited_killer as UnitBase).unit_name) if credited_killer is UnitBase else "防御塔"
		if killer != null and not (killer is HeroUnit) and killer_hero != null and killer is UnitBase:
			k_name = "%s (协同%s)" % [k_name, (killer as UnitBase).unit_name]
		var v_team_tag := "[敌方]" if vh.team == GameState.TEAM_RED else "[我方]"
		var shutdown_tag: String = " [终结 %d 连杀]" % vh.last_shutdown_streak if vh.last_shutdown_streak >= 3 else ""
		var msg := "%s 击败了 %s%s%s" % [k_name, v_team_tag, vh.unit_name, shutdown_tag]
		_hud.push_kill_feed(msg, Color(0.42, 0.88, 1.0) if vh.team == GameState.TEAM_RED else Color(1.0, 0.42, 0.38))

		if not first_blood_done and killer_hero != null:
			first_blood_done = true
			_hud.show_banner("第一滴血！ %s 斩获首杀！" % killer_hero.unit_name, 3.0, Color(1.0, 0.85, 0.25))
			AudioSynth.play("kill", -5.0)
		elif killer_hero != null and killer_hero.multi_kill_count >= 2:
			var multi_names := {2: "二连击破！", 3: "三连决胜！", 4: "四连超凡！", 5: "五连绝世！"}
			var m_str: String = multi_names.get(mini(5, killer_hero.multi_kill_count), "五连绝世！")
			_hud.show_banner("%s · %s" % [killer_hero.unit_name, m_str], 3.0, Color(1.0, 0.82, 0.22))
			AudioSynth.play("kill", -4.0)
		elif killer_hero != null and vh.last_shutdown_streak >= 3:
			_hud.show_banner("终结！ %s 终结了 %s！" % [killer_hero.unit_name, vh.unit_name], 3.0, Color(1.0, 0.56, 0.22))
			AudioSynth.play("kill", -4.0)
		elif killer_hero != null and killer_hero.kill_streak >= 3:
			var streak_names: Dictionary = {3: "锋芒毕露！", 4: "无人能挡！", 5: "横扫千军！"}
			var s_str: String = streak_names.get(killer_hero.kill_streak, "天下无双！")
			_hud.show_banner("%s · %s" % [killer_hero.unit_name, s_str], 2.8, Color(0.98, 0.78, 0.28))
			AudioSynth.play("kill", -5.0)
		if killer_hero == _player:
			spawn_floating_text(vh.global_position + Vector3(0, 2.7, 0), "+击败赏金!", Color(1.0, 0.88, 0.25), 1.3)


func _end_match(blue_won: bool) -> void:
	if match_ended:
		return
	match_ended = true
	_cancel_aim()
	AudioSynth.play("gong" if blue_won else "ult", -4.0)
	var p := _player
	var mins := int(match_time) / 60
	var secs := int(match_time) % 60
	var mvp_hero: HeroUnit = p
	var mvp_score := -99999.0
	var win_team := GameState.TEAM_BLUE if blue_won else GameState.TEAM_RED
	for h in _heroes:
		if h.team != win_team:
			continue
		var sc: float = float(h.kills) * 3.0 + float(h.assists) * 1.5 - float(h.deaths) * 1.2 + h.hero_damage_dealt / 2500.0
		if sc > mvp_score:
			mvp_score = sc
			mvp_hero = h
	var result := {
		"mode": String(map_config["title"]),
		"hero_id": p.hero_id,
		"hero_name": p.unit_name,
		"won": blue_won,
		"kills": p.kills,
		"deaths": p.deaths,
		"assists": p.assists,
		"gold": p.total_gold_earned,
		"damage": int(p.hero_damage_dealt),
		"duration": "%02d:%02d" % [mins, secs],
		"mvp": mvp_hero.unit_name,
	}
	GameState.record_match(result)
	_hud.show_match_end(result, mvp_hero)


# === Getter 接口供 HUD / AI / 小地图调用 ===
func _on_quick_signal(sig_type: String) -> void:
	if _player == null:
		return
	var pos := _player.global_position
	var col := Color(0.38, 0.88, 1.0)
	var msg := "请求集合！"
	if sig_type == "attack":
		col = Color(1.0, 0.40, 0.32)
		msg = "发起进攻！"
	elif sig_type == "retreat":
		col = Color(1.0, 0.84, 0.28)
		msg = "注意撤退！"
	_hud.push_kill_feed("[信号] %s：%s" % [_player.unit_name, msg], col)
	_hud.add_minimap_ping(pos, col)
	SkillVFX.spawn_ring(self, pos, 2.8, col, 0.45)
	AudioSynth.play("ping", -6.0)
	if sig_type == "attack" or sig_type == "rally":
		for h in _heroes:
			if h != _player and h.team == _player.team and h.alive and h.ai_controller != null:
				if h.global_position.distance_to(pos) <= 28.0:
					h.ai_controller.call("set_rally", pos, 6.0)


func find_nav_path(from_pos: Vector3, to_pos: Vector3) -> Array[Vector3]:
	if _nav_grid == null:
		return [Vector3(to_pos.x, 0.0, to_pos.z)]
	return _nav_grid.find_path(from_pos, to_pos)


func get_map_bounds() -> Rect2:
	return map_config["bounds"]


func get_fountain_pos(p_team: int) -> Vector3:
	return map_config["blue_fountain"] if p_team == GameState.TEAM_BLUE else map_config["red_fountain"]


func is_in_fountain(u: UnitBase) -> bool:
	var fp := get_fountain_pos(u.team)
	return Vector2(u.global_position.x - fp.x, u.global_position.z - fp.z).length() <= 5.2


func get_lane_waypoints(p_team: int, lane: String) -> Array[Vector3]:
	var lanes: Dictionary = map_config["lanes"]
	var raw: Array = lanes.get(lane, lanes["MID"])
	var out: Array[Vector3] = []
	for p in raw:
		out.append(p)
	if p_team == GameState.TEAM_RED:
		out.reverse()
	return out


func get_player_hero() -> HeroUnit:
	return _player


func get_all_heroes() -> Array[HeroUnit]:
	return _heroes


func get_all_minions() -> Array[MinionUnit]:
	return _minions


func get_all_towers() -> Array[TowerUnit]:
	return _towers


func get_jungle_monsters() -> Array[JungleMonster]:
	return _monsters


func get_camera_focus_world() -> Vector3:
	return _cam_focus


func is_camera_locked() -> bool:
	return _cam_locked


func play_battle_sfx(sfx_name: String, world_pos: Vector3, volume_db: float = -6.0, pitch_jitter: float = 0.06, min_interval: float = 0.05) -> void:
	if match_ended:
		return
	var ref_pos := _cam_focus
	if _cam_locked and _player != null and is_instance_valid(_player) and _player.alive:
		ref_pos = _player.global_position
	var d := Vector2(world_pos.x - ref_pos.x, world_pos.z - ref_pos.z).length()
	if d > 28.0:
		return
	var atten := 0.0 if d <= 12.0 else -14.0 * ((d - 12.0) / 16.0)
	AudioSynth.play(sfx_name, volume_db + atten, pitch_jitter, min_interval)


func spawn_floating_text(world_pos: Vector3, text: String, col: Color, scale_mult: float = 1.0) -> void:
	if _hud:
		_hud.spawn_floating_text(world_pos, text, col, scale_mult)
