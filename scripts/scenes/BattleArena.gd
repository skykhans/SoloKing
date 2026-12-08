extends Node3D

var is_1v1: bool = false
var is_training: bool = false
var training_no_cd: bool = false
var training_god_mode: bool = false
var training_waves_paused: bool = false
var training_dummy_active: bool = true
var training_dps_damage: float = 0.0
var training_dps_window_start: float = -1.0
var training_last_hit_time: float = -1.0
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
var _portals: Array[Dictionary] = []
var _vision_spirits: Array[Dictionary] = []
var _bushes: Array[Dictionary] = []
var _obstacles: Array[Dictionary] = []
var _blue_vision_buf: Array[Vector3] = []
var _red_vision_buf: Array[Vector3] = []
var _alive_minion_buf: Array[MinionUnit] = []

var _player: HeroUnit = null
var _hud: BattleHUD = null
var _camera: Camera3D = null
var _world_env: WorldEnvironment = null
var _sun_light: DirectionalLight3D = null
var _cam_focus: Vector3 = Vector3.ZERO
var _cam_locked: bool = true
var _cam_manual_free: bool = false
var _cam_zoom: float = 1.0
var _mid_dragging: bool = false
var _has_mouse_moved: bool = false
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _tower_alert_cd: Dictionary = {}

var _move_target: Vector3 = Vector3.ZERO
var _move_path: Array[Vector3] = []
var _has_move_target: bool = false
var _nav_grid: NavGrid = null
var _warmup_rack: Node3D = null
var _warmup_frames: int = 0
var _vis_timer: float = 0.0
var _sep_minion_frame: int = 0
var _obs_cache: Array[Dictionary] = []
var _attack_target: UnitBase = null
var _inspect_target: UnitBase = null
var _locked_target: UnitBase = null
var _lock_ring_mesh: MeshInstance3D = null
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
var _fountain_tick: float = 0.0
var _announced_1m: bool = false
var _announced_2m: bool = false
var _announced_4m: bool = false
var _announced_10m: bool = false
var _announced_20m: bool = false
var _player_best_multi: int = 0


func _ready() -> void:
	is_1v1 = GameState.selected_mode == "1v1"
	is_training = GameState.selected_mode == "training"
	map_config = MapConfig.get_config(GameState.selected_mode)
	_obstacles = map_config["obstacles"]
	_build_obstacle_cache()

	_setup_environment_and_camera()
	var built := MapBuilder.build_map(self, map_config)
	_bushes = built["bushes"]
	_precompute_bush_cache()
	_nav_grid = NavGrid.new()
	_nav_grid.build(map_config["bounds"], _obstacles)

	_spawn_structures()
	_spawn_heal_relics()
	_spawn_portals()
	_spawn_jungle_camps()
	_spawn_heroes()
	_update_bushes_and_visibility()
	_setup_hud()

	_lock_ring_mesh = MeshInstance3D.new()
	var lt := TorusMesh.new()
	lt.inner_radius = 1.05
	lt.outer_radius = 1.24
	lt.rings = 32
	lt.ring_segments = 4
	_lock_ring_mesh.mesh = lt
	_lock_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lock_ring_mesh.material_override = HeroMeshFactory.make_mat(Color(1.0, 0.85, 0.28, 0.90), 0.15, 0.2, 2.2, 0.90)
	_lock_ring_mesh.visible = false
	add_child(_lock_ring_mesh)

	_skill_indicator = SkillIndicator.new()
	add_child(_skill_indicator)
	_cam_locked = GameState.camera_lock_default
	_cam_manual_free = not _cam_locked
	if _player != null:
		_cam_focus = _player.global_position
	_warmup_minion_assets()
	SkillVFX.warmup(self, _cam_focus)
	Projectile.warmup(self, 10)
	_warmup_scene_shaders()

	if is_training:
		_hud.show_banner("训练营已就绪 · 左侧可随时调节金币/等级/冷却", 3.2, Color(0.45, 0.95, 0.72))
	else:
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
	_world_env = we

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-47.0, 36.0, 0.0)
	sun.light_energy = 1.24
	sun.light_color = Color("ffe2b7")
	sun.shadow_enabled = GameState.high_graphics
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 52.0
	add_child(sun)
	_sun_light = sun
	apply_graphics_settings()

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


func apply_graphics_settings() -> void:
	var enable_gfx := GameState.high_graphics and GameState.graphics_quality != "low"
	var enable_shadows := enable_gfx and GameState.graphics_quality == "high"
	if _sun_light != null:
		_sun_light.shadow_enabled = enable_shadows
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.fog_enabled = enable_gfx
	var vp := get_viewport()
	if vp != null:
		vp.msaa_3d = Viewport.MSAA_2X if (enable_gfx and GameState.graphics_quality == "high") else Viewport.MSAA_DISABLED
	GameState.apply_performance_settings()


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


func _spawn_portals() -> void:
	var portal_list: Array = map_config.get("portals", [])
	if portal_list.size() < 2 or is_1v1:
		return
	var mat := HeroMeshFactory.make_mat(Color(0.32, 0.88, 1.0, 0.75), 0.15, 0.2, 2.0, 0.75)
	for pos_raw in portal_list:
		var pos: Vector3 = pos_raw
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 1.65
		t.outer_radius = 2.05
		t.rings = 32
		t.ring_segments = 4
		ring.mesh = t
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.material_override = mat
		ring.position = Vector3(pos.x, 0.10, pos.z)
		add_child(ring)
		_portals.append({
			"pos": pos,
			"mesh": ring,
			"stand": {},
		})


func _spawn_heroes() -> void:
	var player_id := GameState.selected_hero_id
	var blue_fountain: Vector3 = map_config["blue_fountain"]
	var red_fountain: Vector3 = map_config["red_fountain"]
	var prep: Dictionary = GameState.pending_match_config
	var banned_id: String = String(prep.get("banned_hero", ""))

	if is_training:
		training_dummy_active = false
		var p := HeroUnit.new()
		add_child(p)
		p.setup(self, player_id, GameState.TEAM_BLUE, true, "MID", GameState.selected_summoner_id, Vector3(-6.0, 0.0, 6.0))
		_heroes.append(p)
		_player = p

		var enemy_id: String = String(prep.get("training_enemy", ""))
		if enemy_id == "" or enemy_id == player_id:
			for hid in HeroData.HERO_ORDER:
				if hid != player_id:
					enemy_id = hid
					break
		var foe := HeroUnit.new()
		add_child(foe)
		foe.setup(self, enemy_id, GameState.TEAM_RED, false, "MID", "execute", Vector3(5.0, 0.0, -5.0))
		var ai := HeroAI.new()
		foe.add_child(ai)
		foe.ai_controller = ai
		ai.setup(foe, self)
		_heroes.append(foe)
	elif is_1v1:
		var p := HeroUnit.new()
		add_child(p)
		p.setup(self, player_id, GameState.TEAM_BLUE, true, "MID", GameState.selected_summoner_id, blue_fountain)
		_heroes.append(p)
		_player = p

		var rivals: Array[String] = []
		for hid in HeroData.HERO_ORDER:
			if hid != player_id and hid != banned_id:
				rivals.append(hid)
		if rivals.is_empty():
			rivals.append("guanyu")
		var enemy_id: String = String(prep.get("training_enemy", ""))
		if enemy_id == "" or not HeroData.HEROES.has(enemy_id):
			enemy_id = rivals[randi() % rivals.size()]
		var enemy := HeroUnit.new()
		add_child(enemy)
		enemy.setup(self, enemy_id, GameState.TEAM_RED, false, "MID", "execute", red_fountain)
		var ai := HeroAI.new()
		enemy.add_child(ai)
		enemy.ai_controller = ai
		ai.setup(enemy, self)
		_heroes.append(enemy)
	else:
		# 5v5: 支持分路自选与BP阵列覆盖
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
		if GameState.selected_lane != "AUTO":
			player_lane = "BOT" if GameState.selected_lane == "SUP" else GameState.selected_lane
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

		var other_ids: Array[String] = []
		var prep_blue: Variant = prep.get("blue_mates", null)
		if prep_blue is Array and (prep_blue as Array).size() == remaining_lanes.size():
			for rhid in (prep_blue as Array):
				other_ids.append(String(rhid))
		else:
			other_ids = _pick_team_mates(player_id, remaining_lanes, false, banned_id)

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

		var red_order: Array[String] = []
		var prep_red: Variant = prep.get("red_team", null)
		if prep_red is Array and (prep_red as Array).size() == lane_pool.size():
			for rhid in (prep_red as Array):
				red_order.append(String(rhid))
		else:
			red_order = _pick_team_mates("", lane_pool, true, banned_id)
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


func _pick_team_mates(player_id: String, lanes_needed: Array[String], randomize_order: bool = false, banned_id: String = "") -> Array[String]:
	var lane_prefs: Dictionary = {
		"TOP": ["guanyu", "machao", "zhangfei"],
		"JUNGLE": ["liubei", "machao", "guanyu"],
		"MID": ["zhugeliang", "daqiao", "liubei"],
		"BOT": ["huangzhong", "daqiao", "zhangfei", "machao"],
	}
	var used: Array[String] = []
	if player_id != "":
		used.append(player_id)
	var out: Array[String] = []
	for ln in lanes_needed:
		var chosen := ""
		var prefs: Array = lane_prefs.get(ln, HeroData.HERO_ORDER).duplicate()
		if randomize_order:
			prefs.shuffle()
		for cand_raw in prefs:
			var cand: String = String(cand_raw)
			if cand != banned_id and not used.has(cand):
				chosen = cand
				break
		if chosen == "":
			var fb_pool: Array = HeroData.HERO_ORDER.duplicate()
			if randomize_order:
				fb_pool.shuffle()
			for fb in fb_pool:
				if fb != banned_id and not used.has(fb):
					chosen = fb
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
		_cam_manual_free = not _cam_locked
		if _cam_locked and _player:
			_cam_focus = _player.global_position
	)
	_hud.minimap_pan.connect(func(wp: Vector3):
		_cam_locked = false
		_cam_focus = wp
	)
	_hud.minimap_move.connect(_on_minimap_move)
	_hud.quick_signal_pressed.connect(_on_quick_signal)
	_hud.quick_chat_selected.connect(_on_quick_chat)
	_hud.surrender_requested.connect(surrender_match)
	_hud.return_to_menu_requested.connect(func():
		GameState.pending_match_config = {}
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	_hud.play_again_requested.connect(func():
		get_tree().paused = false
		get_tree().reload_current_scene()
	)


func _process(dt: float) -> void:
	if _warmup_rack != null:
		_warmup_frames -= 1
		if _warmup_frames <= 0:
			_cleanup_warmup_rack()
	if match_ended:
		return
	match_time += dt

	# 峡谷 1 / 2 / 4 / 10 / 20 分钟节奏节点
	if not is_1v1 and not is_training:
		if not _announced_1m and match_time >= 60.0:
			_announced_1m = true
			if _hud:
				_hud.push_kill_feed("1分钟节点 · 河道之灵已于河道刷新！", Color(0.45, 0.90, 0.92))
		if not _announced_2m and match_time >= 120.0:
			_announced_2m = true
			if _hud:
				_hud.show_banner("2分钟节点 · 暴君与主宰降临峡谷！", 3.2, Color(0.45, 0.90, 1.0))
			AudioSynth.play("gong", -9.0)
		elif not _announced_4m and match_time >= 240.0:
			_announced_4m = true
			if _hud:
				_hud.show_banner("4分钟节点 · 外塔前期保护解除，攻城车加入战局！", 3.2, Color(1.0, 0.80, 0.35))
		elif not _announced_10m and match_time >= 600.0:
			_announced_10m = true
			if _hud:
				_hud.show_banner("10分钟暗影进化 · 暗影暴君与暗影主宰降临！", 3.4, Color(0.82, 0.52, 1.0))
			for jb in _monsters:
				if jb.is_boss() and jb.alive and jb.current_target == null:
					jb.respawn_now()
		elif not _announced_20m and match_time >= 1200.0:
			_announced_20m = true
			if _hud:
				_hud.show_banner("20分钟决战 · 风暴龙王觉醒！", 3.6, Color(0.42, 0.96, 1.0))
			for jb in _monsters:
				if jb.kind == "boss_overlord" and jb.alive and jb.current_target == null:
					jb.respawn_now()

	# 自然跳钱（静默入账，不播金币音效）
	var gps: float = float(map_config["passive_gold_per_sec"])
	_passive_gold_accum += gps * dt
	if _passive_gold_accum >= 1.0:
		var g_add := int(_passive_gold_accum)
		_passive_gold_accum -= float(g_add)
		for h in _heroes:
			h.gain_gold(g_add, false)

	# 兵线定期刷新
	if not training_waves_paused:
		_wave_timer -= dt
		if _wave_timer <= 0.0:
			_wave_timer = float(map_config["wave_interval"])
			_spawn_minion_wave()

	_update_heal_relics(dt)
	_update_fountain_defense(dt)
	_update_portals(dt)
	_update_vision_spirits(dt)
	_vis_timer -= dt
	if _vis_timer <= 0.0:
		_vis_timer = 0.08
		_update_bushes_and_visibility()
	_update_lock_indicator()
	_process_player_input(dt)
	_update_ai_macro(dt)
	_apply_unit_separation(dt)
	_update_camera(dt)
	_cleanup_dead_minions()


func _exit_tree() -> void:
	_cleanup_warmup_rack()


func _cleanup_warmup_rack() -> void:
	if _warmup_rack != null and is_instance_valid(_warmup_rack):
		if _warmup_rack.get_parent() != null:
			_warmup_rack.get_parent().remove_child(_warmup_rack)
		_warmup_rack.queue_free()
	_warmup_rack = null


func _warmup_minion_assets() -> void:
	for t_id in [GameState.TEAM_BLUE, GameState.TEAM_RED]:
		for mk in ["melee", "ranged", "siege", "super"]:
			var vis := HeroMeshFactory.build_minion_visual(t_id, mk)
			vis.free()


func _build_obstacle_cache() -> void:
	_obs_cache.clear()
	for obs in _obstacles:
		var oh: Vector2 = obs["half"]
		var rot_deg: float = float(obs.get("rot", 0.0))
		var is_rot := absf(rot_deg) > 0.001
		var rad := deg_to_rad(rot_deg) if is_rot else 0.0
		var bound_r := sqrt(oh.x * oh.x + oh.y * oh.y) if is_rot else maxf(oh.x, oh.y)
		_obs_cache.append({
			"pos": obs["pos"],
			"half": oh,
			"rot": is_rot,
			"cos_t": cos(rad) if is_rot else 1.0,
			"sin_t": sin(rad) if is_rot else 0.0,
			"bound_r": bound_r,
		})


func _precompute_bush_cache() -> void:
	for b in _bushes:
		var rot_deg: float = float(b.get("rot", 0.0))
		var is_rot := absf(rot_deg) > 0.001
		var rad := deg_to_rad(rot_deg) if is_rot else 0.0
		var bs: Vector2 = b["size"]
		b["is_rot"] = is_rot
		b["cos_t"] = cos(rad) if is_rot else 1.0
		b["sin_t"] = sin(rad) if is_rot else 0.0
		b["bound_r"] = sqrt((bs.x * 0.5) * (bs.x * 0.5) + (bs.y * 0.5) * (bs.y * 0.5)) if is_rot else maxf(bs.x, bs.y) * 0.5


## 在开局前2帧内用微缩可见图元预编译着色器，消除首战及第一波小兵入镜卡顿
func _warmup_scene_shaders() -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	_cleanup_warmup_rack()
	var rack := Node3D.new()
	rack.name = "_ShaderWarmup"
	rack.position = _cam_focus + Vector3(0.0, 0.25, 0.0)
	rack.scale = Vector3.ONE * 0.025
	add_child(rack)

	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var seen_mats := {}
	var add_mat_sample := func(mat: Material) -> void:
		if mat == null:
			return
		var mid := mat.get_instance_id()
		if seen_mats.has(mid):
			return
		seen_mats[mid] = true
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rack.add_child(mi)

	for m in ArtMaterials._cache.values():
		if m is Material:
			add_mat_sample.call(m as Material)
	for m in HeroMeshFactory._mat_cache.values():
		if m is Material:
			add_mat_sample.call(m as Material)
	for m in HeroMeshFactory._face_materials.values():
		if m is Material:
			add_mat_sample.call(m as Material)
	add_mat_sample.call(Projectile._get_proj_mat(Color(0.38, 0.85, 1.0), 0.15, 0.3, 1.9, 1.0))
	add_mat_sample.call(Projectile._get_proj_mat(Color(0.38, 0.85, 1.0), 0.20, 0.0, 1.4, 0.42))
	add_mat_sample.call(HeroMeshFactory.make_mat(Color(0.98, 0.85, 0.35, 0.24), 0.2, 0.1, 0.9, 0.24))
	if _player != null and _player.get("_blue_aura") is MeshInstance3D:
		var aura_mi: MeshInstance3D = _player.get("_blue_aura")
		add_mat_sample.call(aura_mi.material_override)
	if _skill_indicator != null:
		add_mat_sample.call(_skill_indicator.get("_range_mat") as Material)
		add_mat_sample.call(_skill_indicator.get("_fill_mat") as Material)
	_warmup_rack = rack
	_warmup_frames = 3


func _on_minimap_move(wp: Vector3) -> void:
	if _player == null or not _player.alive or match_ended:
		return
	_player.cancel_recall()
	_attack_target = null
	_attack_nav_path.clear()
	var resolved := resolve_unit_position(wp, _player.unit_radius, false)
	_move_target = resolved
	_move_path = find_nav_path(_player.global_position, resolved)
	_has_move_target = true
	if not _cam_manual_free:
		_cam_locked = true
	SkillVFX.spawn_ring(self, resolved, 0.95, Color(0.35, 0.92, 0.55), 0.25, 0.2)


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

	for t_id in [GameState.TEAM_BLUE, GameState.TEAM_RED]:
		# 1. 优先回防受到威胁的水晶或高地二塔区域
		var threatened_pos := Vector3.INF
		var enemy_team := GameState.TEAM_RED if t_id == GameState.TEAM_BLUE else GameState.TEAM_BLUE
		for tw in _towers:
			if not tw.alive or tw.team != t_id or tw.tier < 2:
				continue
			var foes_near := 0
			for h in _heroes:
				if h.alive and h.team == enemy_team and Vector2(h.global_position.x - tw.global_position.x, h.global_position.z - tw.global_position.z).length() <= 19.0:
					foes_near += 1
			for m in _minions:
				if m.alive and m.team == enemy_team and m.kind == "super" and Vector2(m.global_position.x - tw.global_position.x, m.global_position.z - tw.global_position.z).length() <= 17.0:
					foes_near += 1
			if foes_near > 0:
				threatened_pos = tw.global_position
				break
		if threatened_pos != Vector3.INF:
			var defenders := 0
			for h in _heroes:
				if h.alive and h.team == t_id and h.ai_controller != null and h.hp > h.max_hp * 0.45:
					if Vector2(h.global_position.x - threatened_pos.x, h.global_position.z - threatened_pos.z).length() <= 60.0:
						h.ai_controller.call("set_rally", threatened_pos, 6.0)
						defenders += 1
						if defenders >= 2:
							break
			continue

		# 2. 拥有主宰先锋时，组织附近健康友军随主宰兵推进
		var has_overlord_push := (_blue_overlord_waves > 0) if t_id == GameState.TEAM_BLUE else (_red_overlord_waves > 0)
		if has_overlord_push:
			var lead_minion: MinionUnit = null
			var best_prog := -1.0
			var enemy_crystal: Vector3 = map_config["red_crystal"] if t_id == GameState.TEAM_BLUE else map_config["blue_crystal"]
			for m in _minions:
				if m.alive and m.team == t_id and (m.kind == "super" or m.kind == "siege"):
					var dist_ec := Vector2(m.global_position.x - enemy_crystal.x, m.global_position.z - enemy_crystal.z).length()
					var prog := 200.0 - dist_ec
					if prog > best_prog:
						best_prog = prog
						lead_minion = m
			if lead_minion != null:
				var pushers := 0
				for h in _heroes:
					if h.alive and h.team == t_id and h.ai_controller != null and h.hp > h.max_hp * 0.55:
						if Vector2(h.global_position.x - lead_minion.global_position.x, h.global_position.z - lead_minion.global_position.z).length() <= 34.0:
							h.ai_controller.call("set_rally", lead_minion.global_position, 5.5)
							pushers += 1
							if pushers >= 2:
								break

		# 3. 集结控暴君/暗影主宰（敌方减员>=2时积极集结最多3人）
		if bosses.is_empty():
			continue
		var centroid := Vector3.ZERO
		var count := 0
		var dead_foes := 0
		for h in _heroes:
			if h.team == t_id and h.alive and h.hp > h.max_hp * 0.55:
				centroid += h.global_position
				count += 1
			elif h.team == enemy_team and not h.alive:
				dead_foes += 1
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
		var max_rallied := 3 if dead_foes >= 2 else 2
		var rallied := 0
		for h in _heroes:
			if not h.alive or h.team != t_id or h.ai_controller == null:
				continue
			if h.hp < h.max_hp * 0.65:
				continue
			var d := Vector2(h.global_position.x - boss.global_position.x, h.global_position.z - boss.global_position.z).length()
			if (h.assigned_lane == "JUNGLE" and d < 46.0) or d < 28.0:
				h.ai_controller.call("set_rally", boss.global_position, 6.0)
				rallied += 1
				if rallied >= max_rallied:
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
					elif _hud.has_method("close_big_map") and _hud.call("close_big_map"):
						pass
					elif _hud._shop_panel.visible:
						_hud.toggle_shop()
					elif _hud._scoreboard_panel.visible:
						_hud.toggle_scoreboard()
					else:
						_hud.toggle_pause()
				KEY_P:
					_cancel_aim()
					_hud.toggle_shop()
				KEY_C:
					if not _hud._pause_panel.visible:
						_hud.toggle_stats_panel()
				KEY_TAB:
					_cancel_aim()
					_hud.toggle_scoreboard()
				KEY_T:
					_cancel_aim()
					if _hud and _hud.has_method("toggle_big_map"):
						_hud.call("toggle_big_map")
				KEY_Z:
					if _player and not _hud.is_modal_open():
						_player.use_active_item()
				KEY_G:
					if _player and not _hud.is_modal_open():
						_player.use_daqiao_gate()
				KEY_Y:
					_cam_locked = not _cam_locked
					_cam_manual_free = not _cam_locked
					if _cam_locked and _player:
						_cam_focus = _player.global_position
				KEY_V:
					if _player and not _hud.is_modal_open():
						_cam_manual_free = false
						_cam_locked = true
						_cam_focus = _player.global_position
				KEY_F1:
					if not _hud.is_modal_open():
						_on_quick_signal("attack", true)
				KEY_F2:
					if not _hud.is_modal_open():
						_on_quick_signal("retreat", true)
				KEY_F3:
					if not _hud.is_modal_open():
						_on_quick_signal("rally", true)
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
				_cam_manual_free = true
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

	elif event is InputEventMouseMotion:
		_has_mouse_moved = true
		if _mid_dragging:
			var mm := event as InputEventMouseMotion
			_cam_focus -= Vector3(mm.relative.x, 0.0, mm.relative.y) * 0.06 * _cam_zoom


func _handle_world_click(screen_pos: Vector2, is_right: bool) -> void:
	if _player == null or not _player.alive:
		return
	var wp := _screen_to_ground(screen_pos)
	if wp == Vector3.INF:
		return

	var clicked_enemy := _find_enemy_under_cursor(screen_pos, wp)
	if clicked_enemy != null:
		_inspect_target = clicked_enemy
		_locked_target = clicked_enemy
		_attack_target = clicked_enemy
		_attack_nav_path.clear()
		_attack_nav_timer = 0.0
		_has_move_target = false
		if not _cam_manual_free:
			_cam_locked = true
		_player.cancel_recall()
		SkillVFX.spawn_ring(self, clicked_enemy.global_position, 1.4, Color(1.0, 0.35, 0.30), 0.25)
		var click_d := Vector2(clicked_enemy.global_position.x - _player.global_position.x, clicked_enemy.global_position.z - _player.global_position.z).length()
		if click_d <= _player.attack_range + clicked_enemy.unit_radius * 0.55:
			_player.perform_basic_attack(clicked_enemy)
		return

	_attack_target = null
	_attack_nav_path.clear()
	_move_target = resolve_unit_position(wp, _player.unit_radius, false)
	_move_path = find_nav_path(_player.global_position, _move_target)
	_has_move_target = true
	if not _cam_manual_free:
		_cam_locked = true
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
		if not _cam_manual_free:
			_cam_locked = true
		_player.cancel_recall()
		_player.move_in_dir(move_vec, dt)
		return

	if _attack_target != null:
		if not is_instance_valid(_attack_target) or not _attack_target.alive or not _attack_target.is_visible_to(_player.team):
			_attack_target = null
			_attack_nav_path.clear()
			if GameState.auto_attack_enabled:
				var next_auto := _find_best_player_aa_target("smart")
				if next_auto != null:
					var nd := Vector2(next_auto.global_position.x - _player.global_position.x, next_auto.global_position.z - _player.global_position.z).length()
					if nd <= _player.attack_range + next_auto.unit_radius * 0.8:
						_attack_target = next_auto
						return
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
		_inspect_target = target
		_attack_nav_path.clear()
		_has_move_target = false
		var d := Vector2(target.global_position.x - _player.global_position.x, target.global_position.z - _player.global_position.z).length()
		if d <= _player.attack_range + target.unit_radius * 0.55:
			_player.perform_basic_attack(target)


func _find_best_player_aa_target(filter: String) -> UnitBase:
	if filter == "smart" and _locked_target != null and is_instance_valid(_locked_target) and _locked_target.alive and _locked_target.is_visible_to(_player.team):
		var ld := Vector2(_locked_target.global_position.x - _player.global_position.x, _locked_target.global_position.z - _player.global_position.z).length()
		if ld <= _player.attack_range + _locked_target.unit_radius * 0.55:
			return _locked_target

	var search_r := _player.attack_range + 5.0
	var candidates: Array = get_units_in_radius(_player.global_position, search_r, _player.team, true, false)
	var best: UnitBase = null
	var best_score := -99999.0
	var prio := GameState.target_priority

	for u in candidates:
		if not u.is_visible_to(_player.team):
			continue
		if filter == "minion" and (u.is_hero() or u.is_structure()):
			continue
		if filter == "tower" and not u.is_structure():
			continue

		var d := Vector2(u.global_position.x - _player.global_position.x, u.global_position.z - _player.global_position.z).length()
		var score := -d * (9.0 if prio == "nearest" else 4.5)
		if filter == "smart":
			if u.is_hero():
				var hp_bonus := 0.0
				if prio == "lowest_hp":
					hp_bonus = clampf(4000.0 - u.hp, 0.0, 4000.0) * 0.045
				elif prio == "lowest_pct":
					hp_bonus = (1.0 - u.hp / maxf(1.0, u.max_hp)) * 150.0
				score += 200.0 + hp_bonus
			elif u.unit_type == "minion" or u.unit_type == "monster":
				score += 80.0
			elif u.is_structure():
				score += 40.0
		else:
			if prio == "lowest_pct":
				score += (1.0 - u.hp / maxf(1.0, u.max_hp)) * 50.0
			elif prio == "lowest_hp":
				score += clampf(3000.0 - u.hp, 0.0, 3000.0) * 0.02
		if d <= _player.attack_range + u.unit_radius * 0.55:
			score += 120.0
		if score > best_score:
			best_score = score
			best = u
	return best


func _begin_aim(slot: int, from_hud: bool = false) -> void:
	if _player == null or not _player.can_cast_skill(slot):
		return
	_aiming_slot = slot
	_aim_from_hud = from_hud
	if not from_hud and GameState.cast_mode == "quick":
		_release_aim(slot)
		return
	if _hud:
		_hud.set_aim_hint(true)


func _release_aim(slot: int) -> void:
	if _aiming_slot != slot:
		return
	var cancelled_by_zone := _hud != null and _hud.is_cursor_in_cancel_zone()
	_aiming_slot = -1
	_aim_from_hud = false
	_skill_indicator.hide_indicator()
	if _hud:
		_hud.set_aim_hint(false)
	if cancelled_by_zone:
		if _player != null and _hud != null:
			_hud.show_floating_text(_player.global_position + Vector3(0, 2.2, 0), "已取消施法", Color(0.85, 0.88, 0.92), 1.0)
		return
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
	var col: Color = _player.hero_def["color"]
	if _player.hero_id == "zhugeliang" and slot == 2:
		var lock_t: UnitBase = _player._find_zhuge_ult_target(wp)
		if lock_t != null:
			wp = lock_t.global_position
			col = Color(0.35, 0.98, 1.0)
		else:
			col = Color(0.95, 0.35, 0.30)
	_skill_indicator.show_indicator(_player.global_position, wp, ind_type, sk_range, sk_rad, col)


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


func _on_hud_skill_pressed(slot: int) -> void:
	_begin_aim(slot, true)


func _on_hud_skill_released(slot: int) -> void:
	_release_aim(slot)


func add_camera_shake(intensity: float, duration: float) -> void:
	if not GameState.camera_shake_enabled:
		return
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_timer = maxf(_shake_timer, duration)


func _update_camera(dt: float) -> void:
	if _camera == null:
		return
	if _cam_locked and _player != null:
		var smooth := 1.0 - exp(-18.0 * minf(dt, 0.1))
		_cam_focus = _cam_focus.lerp(_player.global_position, smooth)
	elif _has_mouse_moved and not _mid_dragging and _hud and not _hud.is_modal_open():
		var vp := get_viewport()
		var vp_rect := vp.get_visible_rect()
		var mpos := vp.get_mouse_position()
		if vp_rect.has_point(mpos):
			var edge_dir := Vector3.ZERO
			if mpos.x < 14.0:
				edge_dir.x -= 1.0
			elif mpos.x > vp_rect.size.x - 14.0:
				edge_dir.x += 1.0
			if mpos.y < 14.0:
				edge_dir.z -= 1.0
			elif mpos.y > vp_rect.size.y - 14.0:
				edge_dir.z += 1.0
			if edge_dir.length_squared() > 0.0:
				_cam_focus += edge_dir.normalized() * (26.0 * _cam_zoom * dt)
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
		if _wave_count % 3 == 0 and (match_time >= 240.0 or is_1v1 or is_training):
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
	var blue_buf: Array[Vector3] = _blue_vision_buf
	var red_buf: Array[Vector3] = _red_vision_buf
	blue_buf.clear()
	red_buf.clear()
	for h in _heroes:
		if h.alive:
			var r2 := 210.25 # 14.5^2
			if h.team == GameState.TEAM_BLUE:
				blue_buf.append(Vector3(h.global_position.x, h.global_position.z, r2))
			else:
				red_buf.append(Vector3(h.global_position.x, h.global_position.z, r2))
	for tw in _towers:
		if tw.alive:
			var r2 := 182.25 # 13.5^2
			if tw.team == GameState.TEAM_BLUE:
				blue_buf.append(Vector3(tw.global_position.x, tw.global_position.z, r2))
			else:
				red_buf.append(Vector3(tw.global_position.x, tw.global_position.z, r2))
	for mn in _minions:
		if mn.alive:
			var r2 := 110.25 # 10.5^2
			if mn.team == GameState.TEAM_BLUE:
				blue_buf.append(Vector3(mn.global_position.x, mn.global_position.z, r2))
			else:
				red_buf.append(Vector3(mn.global_position.x, mn.global_position.z, r2))
	for sp in _vision_spirits:
		var spos: Vector3 = sp["pos"]
		var r2 := 169.0 # 13.0^2
		if int(sp["team"]) == GameState.TEAM_BLUE:
			blue_buf.append(Vector3(spos.x, spos.z, r2))
		else:
			red_buf.append(Vector3(spos.x, spos.z, r2))

	for b_idx in _bushes.size():
		var b: Dictionary = _bushes[b_idx]
		var bp: Vector3 = b["pos"]
		var bs: Vector2 = b["size"]
		var is_rot: bool = bool(b.get("is_rot", false))
		var cos_t: float = float(b.get("cos_t", 1.0))
		var sin_t: float = float(b.get("sin_t", 0.0))
		var b_lim: float = float(b.get("bound_r", maxf(bs.x, bs.y) * 0.5)) + 1.5
		var mat: StandardMaterial3D = b["mat"]
		var blue_inside := false
		for h in _heroes:
			if h.alive and h.team == GameState.TEAM_BLUE:
				var hdx := h.global_position.x - bp.x
				var hdz := h.global_position.z - bp.z
				if absf(hdx) > b_lim or absf(hdz) > b_lim:
					continue
				if _in_cached_rect(hdx, hdz, bs.x * 0.5 + 1.5, bs.y * 0.5 + 1.5, is_rot, cos_t, sin_t):
					blue_inside = true
					break
		var target_a := 0.36 if blue_inside else 0.92
		if absf(mat.albedo_color.a - target_a) > 0.01:
			mat.albedo_color.a = target_a

	for h in _heroes:
		if not h.alive:
			continue
		h.is_in_bush = false
		h.current_bush_idx = -1
		for b_idx in _bushes.size():
			var b: Dictionary = _bushes[b_idx]
			var bp: Vector3 = b["pos"]
			var bs: Vector2 = b["size"]
			var hdx := h.global_position.x - bp.x
			var hdz := h.global_position.z - bp.z
			var b_lim: float = float(b.get("bound_r", maxf(bs.x, bs.y) * 0.5))
			if absf(hdx) > b_lim or absf(hdz) > b_lim:
				continue
			if _in_cached_rect(hdx, hdz, bs.x * 0.5, bs.y * 0.5, bool(b.get("is_rot", false)), float(b.get("cos_t", 1.0)), float(b.get("sin_t", 0.0))):
				h.is_in_bush = true
				h.current_bush_idx = b_idx
				break
		var hv := h.is_visible_to(GameState.TEAM_BLUE)
		if h.visible != hv:
			h.visible = hv
	for mn in _minions:
		if mn.alive:
			var mv := mn.is_visible_to(GameState.TEAM_BLUE)
			if mn.visible != mv:
				mn.visible = mv


func has_team_vision(viewer_team: int, world_pos: Vector3) -> bool:
	if viewer_team == GameState.TEAM_NEUTRAL:
		return true
	var sources: Array[Vector3] = _blue_vision_buf if viewer_team == GameState.TEAM_BLUE else _red_vision_buf
	for s in sources:
		var dx := world_pos.x - s.x
		var dz := world_pos.z - s.y
		if dx * dx + dz * dz <= s.z:
			return true
	return false


func _update_portals(dt: float) -> void:
	for h in _heroes:
		h.portal_progress = 0.0
	if _portals.size() < 2:
		return
	var active := match_time >= 120.0 or is_training
	for p_idx in _portals.size():
		var pt: Dictionary = _portals[p_idx]
		var mesh: MeshInstance3D = pt["mesh"]
		if mesh:
			mesh.rotation.y += dt * (1.8 if active else 0.3)
		if not active:
			continue
		var pos: Vector3 = pt["pos"]
		var other_pos: Vector3 = _portals[1 - p_idx]["pos"]
		var stand_map: Dictionary = pt["stand"]
		for h in _heroes:
			if not h.alive or h.portal_cd > 0.0:
				stand_map.erase(h)
				continue
			var d2 := Vector2(h.global_position.x - pos.x, h.global_position.z - pos.z).length_squared()
			if d2 <= 4.4:
				var acc := float(stand_map.get(h, 0.0)) + dt
				stand_map[h] = acc
				h.portal_progress = acc
				if acc >= 1.5:
					stand_map.erase(h)
					h.portal_progress = 0.0
					h.portal_cd = 45.0
					SkillVFX.spawn_pillar(self, h.global_position, 1.2, 4.2, Color(0.35, 0.92, 1.0), 0.45)
					h.global_position = resolve_unit_position(other_pos + Vector3(1.5, 0.0, 1.5), h.unit_radius, false)
					SkillVFX.spawn_pillar(self, h.global_position, 1.2, 4.5, Color(0.35, 0.92, 1.0), 0.50)
					if h == _player:
						_has_move_target = false
						_attack_target = null
						_cam_focus = h.global_position
						_hud.push_kill_feed("原初法阵传送成功（冷却45秒）", Color(0.45, 0.92, 1.0))
					_update_bushes_and_visibility()
					AudioSynth.play("water", -6.0)
			else:
				stand_map.erase(h)


func _spawn_vision_spirit(p_team: int, center: Vector3) -> void:
	if is_1v1 or _vision_spirits.size() >= 6:
		return
	var col := Color(0.35, 0.85, 1.0) if p_team == GameState.TEAM_BLUE else Color(1.0, 0.42, 0.35)
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.42
	sp.height = 0.84
	mi.mesh = sp
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = HeroMeshFactory.make_mat(col, 0.15, 0.2, 2.2, 0.90)
	var orbit_c := center.lerp(get_fountain_pos(p_team), 0.35)
	mi.position = Vector3(orbit_c.x, 1.2, orbit_c.z)
	add_child(mi)
	_vision_spirits.append({
		"team": p_team,
		"center": orbit_c,
		"pos": orbit_c,
		"angle": 0.0,
		"mesh": mi,
	})


func _update_vision_spirits(dt: float) -> void:
	for sp in _vision_spirits:
		var ang := float(sp["angle"]) + dt * 0.75
		sp["angle"] = ang
		var c: Vector3 = sp["center"]
		var np := c + Vector3(cos(ang) * 7.5, 0.0, sin(ang) * 7.5)
		sp["pos"] = np
		var mesh: MeshInstance3D = sp["mesh"]
		if mesh:
			mesh.position = Vector3(np.x, 1.2 + sin(ang * 2.0) * 0.2, np.z)


func _update_lock_indicator() -> void:
	if _locked_target != null:
		if not is_instance_valid(_locked_target) or not _locked_target.alive or not _locked_target.is_visible_to(GameState.TEAM_BLUE):
			_locked_target = null
		elif _player != null and _player.global_position.distance_to(_locked_target.global_position) > 26.0:
			_locked_target = null
	if _lock_ring_mesh:
		if _locked_target != null:
			_lock_ring_mesh.visible = true
			_lock_ring_mesh.global_position = Vector3(_locked_target.global_position.x, 0.08, _locked_target.global_position.z)
			_lock_ring_mesh.rotation.y += 0.06
		else:
			_lock_ring_mesh.visible = false


func set_locked_target(u: UnitBase) -> void:
	if _locked_target == u:
		_locked_target = null
	elif u != null and is_instance_valid(u) and u.alive:
		_locked_target = u
		_inspect_target = u


func get_locked_target() -> UnitBase:
	return _locked_target


func get_portals() -> Array:
	return _portals


func get_vision_spirits() -> Array:
	return _vision_spirits


func _cleanup_dead_minions() -> void:
	var i := _minions.size() - 1
	while i >= 0:
		if not is_instance_valid(_minions[i]) or not _minions[i].alive:
			if is_instance_valid(_minions[i]):
				_minions[i].queue_free()
			_minions.remove_at(i)
		i -= 1


func _in_cached_rect(dx: float, dz: float, hx: float, hz: float, is_rot: bool, cos_t: float, sin_t: float) -> bool:
	if not is_rot:
		return absf(dx) <= hx and absf(dz) <= hz
	var lx := dx * cos_t - dz * sin_t
	var lz := dx * sin_t + dz * cos_t
	return absf(lx) <= hx and absf(lz) <= hz


func _in_oriented_rect(px: float, pz: float, center: Vector3, hx: float, hz: float, rot_deg: float) -> bool:
	var dx := px - center.x
	var dz := pz - center.z
	if absf(rot_deg) <= 0.001:
		return absf(dx) <= hx and absf(dz) <= hz
	var rad := deg_to_rad(rot_deg)
	var cos_t := cos(rad)
	var sin_t := sin(rad)
	var lx := dx * cos_t - dz * sin_t
	var lz := dx * sin_t + dz * cos_t
	return absf(lx) <= hx and absf(lz) <= hz


func resolve_unit_position(pos: Vector3, radius: float, ignore_obstacles: bool) -> Vector3:
	var hx: float = float(map_config["half_x"]) - radius - 0.3
	var hz: float = float(map_config["half_z"]) - radius - 0.3
	var x := clampf(pos.x, -hx, hx)
	var z := clampf(pos.z, -hz, hz)

	if not ignore_obstacles:
		for _pass in 2:
			for obs in _obs_cache:
				var op: Vector3 = obs["pos"]
				var br: float = float(obs["bound_r"]) + radius
				var dx := x - op.x
				if absf(dx) >= br:
					continue
				var dz := z - op.z
				if absf(dz) >= br:
					continue
				var oh: Vector2 = obs["half"]
				var ex: float = oh.x + radius
				var ez: float = oh.y + radius
				if not bool(obs["rot"]):
					if absf(dx) < ex and absf(dz) < ez:
						var px := ex - absf(dx)
						var pz := ez - absf(dz)
						if px < pz:
							x += px if dx >= 0.0 else -px
						else:
							z += pz if dz >= 0.0 else -pz
				else:
					var cos_t: float = float(obs["cos_t"])
					var sin_t: float = float(obs["sin_t"])
					var lx := dx * cos_t - dz * sin_t
					var lz := dx * sin_t + dz * cos_t
					if absf(lx) < ex and absf(lz) < ez:
						var px := ex - absf(lx)
						var pz := ez - absf(lz)
						if px < pz:
							lx += px if lx >= 0.0 else -px
						else:
							lz += pz if lz >= 0.0 else -pz
						x = op.x + lx * cos_t + lz * sin_t
						z = op.z - lx * sin_t + lz * cos_t
		for tw in _towers:
			if not is_instance_valid(tw) or not tw.alive:
				continue
			var ped_r := 2.20 if tw.tier == 3 else (1.30 if tw.tier == 2 else 1.15)
			var min_r := ped_r + radius
			var tdx := x - tw.global_position.x
			var tdz := z - tw.global_position.z
			if absf(tdx) < min_r and absf(tdz) < min_r:
				var td2 := tdx * tdx + tdz * tdz
				if td2 < min_r * min_r:
					var td := sqrt(td2)
					var nx := tdx / td if td > 0.001 else 1.0
					var nz := tdz / td if td > 0.001 else 0.0
					x = tw.global_position.x + nx * min_r
					z = tw.global_position.z + nz * min_r

	x = clampf(x, -hx, hx)
	z = clampf(z, -hz, hz)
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
		if absf(dx) <= rr and absf(dz) <= rr and dx * dx + dz * dz <= rr * rr:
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
		if absf(dx) <= rr and absf(dz) <= rr and dx * dx + dz * dz <= rr * rr:
			res.append(m)

	if enemies_only:
		for jb in _monsters:
			if not is_instance_valid(jb) or not jb.alive:
				continue
			var dx := jb.global_position.x - center.x
			var dz := jb.global_position.z - center.z
			var rr := radius + jb.unit_radius
			if absf(dx) <= rr and absf(dz) <= rr and dx * dx + dz * dz <= rr * rr:
				res.append(jb)

		for tw in _towers:
			if not is_instance_valid(tw) or not tw.alive or tw.team == viewer_team:
				continue
			var dx := tw.global_position.x - center.x
			var dz := tw.global_position.z - center.z
			var rr := radius + tw.unit_radius
			if absf(dx) <= rr and absf(dz) <= rr and dx * dx + dz * dz <= rr * rr:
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
	return _find_enemy_near_point(ground_wp, 1.05)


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
	for sp in _vision_spirits:
		if int(sp["team"]) == viewer_team:
			var spos: Vector3 = sp["pos"]
			if Vector2(spos.x - target_pos.x, spos.z - target_pos.z).length() <= 8.0:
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
		var diag := jb.global_position.x - jb.global_position.z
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


func get_nearest_heal_relic(pos: Vector3, p_team: int, max_dist: float = 14.0) -> Vector3:
	var best_pos := Vector3.INF
	var best_d := max_dist
	for r in _heal_relics:
		if float(r.get("cooldown", 0.0)) > 0.0:
			continue
		var rp: Vector3 = r["pos"]
		var on_safe_side := (rp.x < 1.0 if p_team == GameState.TEAM_BLUE else rp.x > -1.0) if is_1v1 else ((rp.x - rp.z < 2.0) if p_team == GameState.TEAM_BLUE else (rp.x - rp.z > -2.0))
		if not on_safe_side:
			continue
		var d := Vector2(rp.x - pos.x, rp.z - pos.z).length()
		if d < best_d:
			best_d = d
			best_pos = rp
	return best_pos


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

	# 小兵间局部软排斥（每2帧运行一次 + 复用缓冲，降低CPU占用）
	_sep_minion_frame = (_sep_minion_frame + 1) & 1
	if _sep_minion_frame != 0:
		return
	var m_step := clampf(dt * 16.0, 0.08, 0.65)
	var alive_minions := _alive_minion_buf
	alive_minions.clear()
	for m in _minions:
		if is_instance_valid(m) and m.alive:
			alive_minions.append(m)
	var mc := alive_minions.size()
	for k in range(1, mc):
		var key_m := alive_minions[k]
		var kx := key_m.global_position.x
		var p := k - 1
		while p >= 0 and alive_minions[p].global_position.x > kx:
			alive_minions[p + 1] = alive_minions[p]
			p -= 1
		alive_minions[p + 1] = key_m
	for i in mc:
		var a := alive_minions[i]
		for j in range(i + 1, mc):
			var b := alive_minions[j]
			var dx := b.global_position.x - a.global_position.x
			if dx > 1.6:
				break
			var dz := b.global_position.z - a.global_position.z
			if absf(dz) > 1.6:
				continue
			var min_d := a.unit_radius + b.unit_radius
			var d2 := dx * dx + dz * dz
			if d2 < min_d * min_d:
				var d := sqrt(d2)
				var push := (min_d - d) * 0.45 * m_step
				var nx := dx / d if d > 0.001 else 0.707
				var nz := dz / d if d > 0.001 else 0.707
				a.translate_planar(Vector3(-nx * push, 0.0, -nz * push))
				b.translate_planar(Vector3(nx * push, 0.0, nz * push))


# === 战斗回调与播报 ===
func on_boss_respawned(boss: JungleMonster) -> void:
	if boss == null or not is_instance_valid(boss) or _hud == null or match_ended:
		return
	var is_ov := boss.kind == "boss_overlord"
	var is_storm := boss.kind == "boss_storm"
	var col := Color(0.42, 0.94, 1.0) if is_storm else (Color(0.82, 0.48, 1.0) if is_ov else Color(1.0, 0.78, 0.25))
	var msg := "【%s】已重新降临峡谷！" % boss.unit_name
	_hud.push_kill_feed(msg, col)
	_hud.add_minimap_ping(boss.global_position, col)
	AudioSynth.play("ping", -9.0)


func on_unit_damaged(victim: UnitBase, attacker: UnitBase, amount: float, dmg_type: String, is_crit: bool, tag: String) -> void:
	if is_training and attacker == _player and victim != null and victim.team != _player.team and amount > 0.0:
		var now_t := Time.get_ticks_msec() * 0.001
		if training_last_hit_time < 0.0 or now_t - training_last_hit_time > 4.0:
			training_dps_damage = 0.0
			training_dps_window_start = now_t
		training_last_hit_time = now_t
		training_dps_damage += amount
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
			var alert_cd := 6.0 if tw_hit.tier == 3 else 12.0
			if match_time - last_t >= alert_cd:
				_tower_alert_cd[victim] = match_time
				var is_crystal := tw_hit.tier == 3
				var msg := "警告！我方水晶正在遭受攻击！" if is_crystal else ("我方%s正在遭受攻击！" % victim.unit_name)
				var alert_col := Color(1.0, 0.22, 0.20) if is_crystal else Color(1.0, 0.45, 0.32)
				if _hud:
					_hud.add_minimap_ping(victim.global_position, Color(1.0, 0.22, 0.20) if is_crystal else Color(1.0, 0.28, 0.25))
					_hud.push_kill_feed(msg, alert_col)
					if is_crystal:
						_hud.show_banner("我方水晶正在遭受攻击！", 2.2, Color(1.0, 0.30, 0.26))
				AudioSynth.play("ping", -7.0 if is_crystal else -11.0)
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

	# 分配周边经验与补刀金币（游走装触发游击：不抢线且额外获游走分红）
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
						var share_pct := 0.65 if h.has_support_item() else 0.45
						h.gain_gold(int(mn.gold_reward * share_pct))
	elif victim.unit_type == "monster":
		var jb := victim as JungleMonster
		jb.visible = false
		jb.respawn_timer = jb.respawn_duration
		if killer_hero != null:
			killer_hero.gain_gold(jb.gold_reward)
			var exp_gain := jb.exp_reward * (1.30 if killer_hero.has_jungle_item() else 1.0)
			killer_hero.gain_exp(exp_gain)
			killer_hero.on_jungle_monster_killed(jb)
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
				_hud.show_banner("【%s】已被 %s 击败 · 全队获得狂怒加持！" % [jb.unit_name, killer_hero.unit_name], 3.0, Color(1.0, 0.80, 0.25))
			elif jb.kind == "boss_overlord":
				var wave_add := 3 if jb.boss_tier >= 1 else 2
				if killer_hero.team == GameState.TEAM_BLUE:
					_blue_overlord_waves += wave_add
				else:
					_red_overlord_waves += wave_add
				for h in _heroes:
					if h.team == killer_hero.team:
						h.gain_gold(190)
						h.gain_exp(210.0)
						h.overlord_buff_timer = 90.0
						h.recalc_stats()
				_hud.show_banner("【%s】已被 %s 击败 · %d波主宰先锋出击！" % [jb.unit_name, killer_hero.unit_name, wave_add], 3.2, Color(0.82, 0.48, 1.0))
			elif jb.kind == "boss_storm":
				for h in _heroes:
					if h.team == killer_hero.team:
						h.gain_gold(260)
						h.gain_exp(320.0)
						h.storm_dragon_timer = 120.0
						h._storm_shield_tick = 0.0
						h.apply_shield(h.max_hp * 0.20, 5.0)
						h.recalc_stats()
				_hud.show_banner("【风暴龙王】已被 %s 击败 · 全队获得风暴护盾觉醒！" % killer_hero.unit_name, 3.6, Color(0.42, 0.94, 1.0))
	elif victim.is_structure():
		var tw := victim as TowerUnit
		if killer_hero != null and killer_hero.team != tw.team:
			killer_hero.towers_destroyed += 1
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
			_spawn_vision_spirit(tw.team, tw.global_position)
		var reward_team := GameState.TEAM_RED if tw.team == GameState.TEAM_BLUE else GameState.TEAM_BLUE
		var tower_gold := 180 if tw.tier == 2 else 120
		for h in _heroes:
			if h.team == reward_team:
				h.gain_gold(tower_gold)
		var tag_col := Color(0.38, 0.85, 1.0) if reward_team == GameState.TEAM_BLUE else Color(1.0, 0.42, 0.35)
		var extra_msg := "（高地破防 · 超级兵出击 · 全队+%d金）" % tower_gold if tw.tier == 2 else "（全队+%d金）" % tower_gold
		_hud.show_banner("%s 已被摧毁%s！" % [tw.unit_name, extra_msg], 2.9, tag_col)
		_hud.push_kill_feed("%s 已被摧毁%s" % [tw.unit_name, extra_msg], tag_col)
	elif victim.is_hero():
		var vh := victim as HeroUnit
		var credited_killer: Node3D = killer
		if killer_hero == null:
			var recent_h := vh.get_recent_killer_hero(10.0)
			if recent_h != null:
				killer_hero = recent_h
				credited_killer = recent_h
		var stolen_blue := vh.blue_buff_timer
		var stolen_red := vh.red_buff_timer
		vh.on_hero_died(credited_killer)
		if killer_hero != null and killer_hero.team != vh.team and killer_hero.alive:
			var buff_changed := false
			if stolen_blue > 0.0:
				killer_hero.blue_buff_timer = maxf(killer_hero.blue_buff_timer, maxf(35.0, stolen_blue))
				buff_changed = true
				_hud.push_kill_feed("%s 缴获了 %s 的蔚蓝之力！" % [killer_hero.unit_name, vh.unit_name], Color(0.45, 0.88, 1.0))
			if stolen_red > 0.0:
				killer_hero.red_buff_timer = maxf(killer_hero.red_buff_timer, maxf(35.0, stolen_red))
				buff_changed = true
				_hud.push_kill_feed("%s 缴获了 %s 的腥红之力！" % [killer_hero.unit_name, vh.unit_name], Color(1.0, 0.52, 0.30))
			if buff_changed:
				killer_hero.recalc_stats()
		if vh.team == GameState.TEAM_RED:
			blue_kills += 1
		else:
			red_kills += 1

		var k_team_tag := ""
		if credited_killer is UnitBase:
			k_team_tag = "[我方]" if (credited_killer as UnitBase).team == GameState.TEAM_BLUE else "[敌方]"
		var enemy_fp_v: Vector3 = map_config["red_fountain"] if vh.team == GameState.TEAM_BLUE else map_config["blue_fountain"]
		var in_enemy_fp := Vector2(vh.global_position.x - enemy_fp_v.x, vh.global_position.z - enemy_fp_v.z).length_squared() <= 45.0
		var k_name: String = (k_team_tag + (credited_killer as UnitBase).unit_name) if credited_killer is UnitBase else ("高地泉水" if in_enemy_fp else "防御塔")
		if killer != null and not (killer is HeroUnit) and killer_hero != null and killer is UnitBase:
			k_name = "%s (协同%s)" % [k_name, (killer as UnitBase).unit_name]
		var v_team_tag := "[敌方]" if vh.team == GameState.TEAM_RED else "[我方]"
		var shutdown_tag: String = " [终结 %d 连杀]" % vh.last_shutdown_streak if vh.last_shutdown_streak >= 3 else ""
		var msg := "%s 击败了 %s%s%s" % [k_name, v_team_tag, vh.unit_name, shutdown_tag]
		_hud.push_kill_feed(msg, Color(0.42, 0.88, 1.0) if vh.team == GameState.TEAM_RED else Color(1.0, 0.42, 0.38))

		if not first_blood_done and killer_hero != null:
			first_blood_done = true
			killer_hero.gain_gold(100)
			_hud.show_banner("第一滴血！ %s 斩获首杀 (+100金)！" % killer_hero.unit_name, 3.0, Color(1.0, 0.85, 0.25))
			if killer_hero == _player:
				spawn_floating_text(vh.global_position + Vector3(0, 3.1, 0), "+100 一血赏金!", Color(1.0, 0.92, 0.30), 1.35)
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
			_player_best_multi = maxi(_player_best_multi, killer_hero.multi_kill_count)
			spawn_floating_text(vh.global_position + Vector3(0, 2.7, 0), "+击败赏金!", Color(1.0, 0.88, 0.25), 1.3)
		if not is_training:
			var team_total := 0
			var team_alive := 0
			for h in _heroes:
				if h.team == vh.team:
					team_total += 1
					if h.alive:
						team_alive += 1
			if team_total >= 2 and team_alive == 0:
				var ace_col := Color(0.45, 0.96, 0.65) if vh.team == GameState.TEAM_RED else Color(1.0, 0.35, 0.32)
				var ace_msg := "★ 团灭 (ACE)！敌军全军覆没，把握推进时机！" if vh.team == GameState.TEAM_RED else "★ 团灭 (ACE)！我方全军覆没！"
				_hud.push_kill_feed(ace_msg, ace_col)
				if killer_hero == null or killer_hero.multi_kill_count < 3:
					_hud.show_banner("团灭！敌军全军覆没！" if vh.team == GameState.TEAM_RED else "团灭！我方全军覆没！", 3.2, ace_col)
				AudioSynth.play("gong", -6.0)


func _end_match(blue_won: bool) -> void:
	if match_ended:
		return
	match_ended = true
	_cancel_aim()
	AudioSynth.play("gong" if blue_won else "ult", -4.0)
	var p := _player
	var mins := int(match_time) / 60
	var secs := int(match_time) % 60
	var win_team := GameState.TEAM_BLUE if blue_won else GameState.TEAM_RED
	var max_dmg := 1.0
	var max_tk := 1.0
	var max_gold := 1.0
	var max_ast := 1
	var max_tw := 1
	for h in _heroes:
		max_dmg = maxf(max_dmg, h.hero_damage_dealt)
		max_tk = maxf(max_tk, h.damage_taken)
		max_gold = maxf(max_gold, float(h.total_gold_earned))
		max_ast = maxi(max_ast, h.assists)
		max_tw = maxi(max_tw, h.towers_destroyed)

	var scores: Dictionary = {}
	var mvp_hero: HeroUnit = p
	var mvp_score := -99999.0
	for h in _heroes:
		var t_kills := blue_kills if h.team == GameState.TEAM_BLUE else red_kills
		var part := float(h.kills + h.assists) / maxf(1.0, float(t_kills)) if t_kills > 0 else 0.0
		var raw_s := 5.8 + float(h.kills) * 0.95 + float(h.assists) * 0.55 - float(h.deaths) * 0.85 \
			+ (h.hero_damage_dealt / max_dmg) * 2.2 + (h.damage_taken / max_tk) * 1.1 + float(h.towers_destroyed) * 0.9 + part * 1.6
		var s16 := clampf(raw_s, 3.0, 16.0)
		scores[h] = s16
		if h.team == win_team and s16 > mvp_score:
			mvp_score = s16
			mvp_hero = h

	var diff_cfg := GameState.get_ai_difficulty_config()
	var p_team_kills := blue_kills if p.team == GameState.TEAM_BLUE else red_kills
	var participation := int(round(100.0 * float(p.kills + p.assists) / maxf(1.0, float(p_team_kills)))) if p_team_kills > 0 else 0
	var roster: Array[Dictionary] = []
	for h in _heroes:
		var s_val: float = float(scores.get(h, 6.0))
		var medal := ""
		if h == mvp_hero:
			medal = "MVP"
		elif h.hero_damage_dealt >= max_dmg * 0.99 and h.hero_damage_dealt > 500.0:
			medal = "金牌输出" if h.team == win_team else "银牌输出"
		elif h.damage_taken >= max_tk * 0.99 and h.damage_taken > 500.0:
			medal = "金牌承伤" if h.team == win_team else "银牌承伤"
		elif h.towers_destroyed >= max_tw and h.towers_destroyed >= 2:
			medal = "金牌拆塔"
		elif h.assists >= max_ast and h.assists >= 4:
			medal = "金牌辅助"
		elif float(h.total_gold_earned) >= max_gold * 0.99 and h.total_gold_earned > 1200:
			medal = "金牌发育"
		roster.append({
			"hero_id": h.hero_id,
			"name": h.unit_name,
			"team": h.team,
			"level": h.level,
			"kills": h.kills,
			"deaths": h.deaths,
			"assists": h.assists,
			"gold": h.total_gold_earned,
			"damage": int(h.hero_damage_dealt),
			"damage_taken": int(h.damage_taken),
			"towers": h.towers_destroyed,
			"score": snappedf(s_val, 0.1),
			"medal": medal,
			"is_player": h.is_player,
			"equipment": h.equipment.duplicate(),
		})
	var result := {
		"mode": String(map_config["title"]),
		"mode_id": String(map_config["mode"]),
		"difficulty": String(diff_cfg["id"]),
		"difficulty_name": String(diff_cfg["name"]),
		"hero_id": p.hero_id,
		"hero_name": p.unit_name,
		"won": blue_won,
		"kills": p.kills,
		"deaths": p.deaths,
		"assists": p.assists,
		"gold": p.total_gold_earned,
		"damage": int(p.hero_damage_dealt),
		"damage_taken": int(p.damage_taken),
		"towers": p.towers_destroyed,
		"participation": participation,
		"player_score": snappedf(float(scores.get(p, 6.0)), 0.1),
		"player_is_mvp": p == mvp_hero,
		"max_multi_kill": _player_best_multi,
		"duration": "%02d:%02d" % [mins, secs],
		"mvp": mvp_hero.unit_name,
		"roster": roster,
	}
	GameState.record_match(result)
	_hud.show_match_end(result, mvp_hero)


# === Getter 接口供 HUD / AI / 小地图调用 ===
func get_inspected_target() -> UnitBase:
	if _attack_target != null and is_instance_valid(_attack_target) and _attack_target.alive and _attack_target.is_visible_to(GameState.TEAM_BLUE):
		return _attack_target
	if _inspect_target != null:
		if is_instance_valid(_inspect_target) and _inspect_target.alive and _inspect_target.is_visible_to(GameState.TEAM_BLUE):
			return _inspect_target
		_inspect_target = null
	return null


func _on_quick_signal(sig_type: String, use_cursor: bool = false) -> void:
	if _player == null:
		return
	var pos := _player.global_position
	if sig_type == "dragon":
		var boss := get_nearest_epic_boss(_player.global_position)
		if boss != null:
			pos = boss.global_position
	if use_cursor and _has_mouse_moved:
		var wp := _screen_to_ground(get_viewport().get_mouse_position())
		if wp != Vector3.INF:
			var hx := float(map_config["half_x"])
			var hz := float(map_config["half_z"])
			if absf(wp.x) <= hx and absf(wp.z) <= hz:
				pos = wp
	send_signal_at_pos(sig_type, pos)


func send_signal_at_pos(sig_type: String, pos: Vector3) -> void:
	if _player == null:
		return
	var col := Color(0.38, 0.88, 1.0)
	var msg := "请求集合！"
	if sig_type == "attack":
		col = Color(1.0, 0.40, 0.32)
		msg = "发起进攻！"
	elif sig_type == "retreat":
		col = Color(1.0, 0.84, 0.28)
		msg = "注意撤退！"
	elif sig_type == "dragon":
		col = Color(0.86, 0.56, 1.0)
		msg = "集合争夺暴君/主宰！"
	elif sig_type == "danger":
		col = Color(1.0, 0.65, 0.30)
		msg = "敌人消失，注意草丛与视野！"
	_hud.push_kill_feed("[信号] %s：%s" % [_player.unit_name, msg], col)
	_hud.add_minimap_ping(pos, col)
	SkillVFX.spawn_ring(self, pos, 2.8, col, 0.45)
	AudioSynth.play("ping", -6.0)
	if sig_type == "attack" or sig_type == "rally" or sig_type == "dragon":
		var candidates: Array[Dictionary] = []
		for h in _heroes:
			if h != _player and h.team == _player.team and h.alive and h.ai_controller != null and h.hp > h.max_hp * 0.30:
				var dist := h.global_position.distance_to(pos)
				if dist <= 62.0:
					var prio := dist - (40.0 if (sig_type == "dragon" and h.assigned_lane == "JUNGLE") else 0.0)
					candidates.append({"hero": h, "score": prio})
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) < float(b["score"]))
		var dur := 7.5 if sig_type == "dragon" else 6.0
		for i in mini(2, candidates.size()):
			var ally: HeroUnit = candidates[i]["hero"]
			ally.ai_controller.call("set_rally", pos, dur)


func _on_quick_chat(msg: String, tag: String) -> void:
	if _player == null or match_ended:
		return
	if _hud:
		_hud.push_kill_feed("[队伍] %s：%s" % [_player.unit_name, msg], Color(0.55, 0.96, 0.84))
	AudioSynth.play("ui_click", -7.0)
	spawn_floating_text(_player.global_position + Vector3(0, 2.7, 0), msg, Color(0.55, 0.96, 0.84), 1.35)
	if tag == "gather" or tag == "assist":
		for h in _heroes:
			if h != _player and h.team == _player.team and h.alive and h.ai_controller != null and h.hp > h.max_hp * 0.35:
				if h.global_position.distance_to(_player.global_position) <= 62.0:
					h.ai_controller.call("set_rally", _player.global_position, 5.5)
	elif tag == "push":
		var best_tw: TowerUnit = null
		var best_d := 99999.0
		for tw in _towers:
			if tw.alive and tw.team != _player.team:
				var d := tw.global_position.distance_to(_player.global_position)
				if d < best_d:
					best_d = d
					best_tw = tw
		if best_tw != null:
			var count := 0
			for h in _heroes:
				if h != _player and h.team == _player.team and h.alive and h.ai_controller != null and h.hp > h.max_hp * 0.45:
					if h.global_position.distance_to(best_tw.global_position) <= 64.0:
						h.ai_controller.call("set_rally", best_tw.global_position, 6.0)
						count += 1
						if count >= 2:
							break


func surrender_match() -> void:
	if match_ended or is_training:
		return
	if _hud:
		_hud.show_banner("我方发起投降 · 本局对战结束", 2.4, Color(1.0, 0.45, 0.38))
		_hud.push_kill_feed("我方发起投降，水晶认输结算。", Color(1.0, 0.45, 0.38))
	_end_match(false)


func find_nav_path(from_pos: Vector3, to_pos: Vector3) -> Array[Vector3]:
	if _nav_grid == null:
		return [Vector3(to_pos.x, 0.0, to_pos.z)]
	return _nav_grid.find_path(from_pos, to_pos)


func get_map_bounds() -> Rect2:
	return map_config["bounds"]


func get_fountain_pos(p_team: int) -> Vector3:
	return map_config["blue_fountain"] if p_team == GameState.TEAM_BLUE else map_config["red_fountain"]


func _update_fountain_defense(dt: float) -> void:
	if is_training:
		return
	_fountain_tick -= dt
	if _fountain_tick > 0.0:
		return
	_fountain_tick = 0.4
	var blue_fp: Vector3 = map_config["blue_fountain"]
	var red_fp: Vector3 = map_config["red_fountain"]
	for h in _heroes:
		if not h.alive:
			continue
		var enemy_fp: Vector3 = red_fp if h.team == GameState.TEAM_BLUE else blue_fp
		var d2 := Vector2(h.global_position.x - enemy_fp.x, h.global_position.z - enemy_fp.z).length_squared()
		if d2 <= 38.44:
			SkillVFX.spawn_impact(self, h.global_position + Vector3.UP * 1.4, Vector3.UP, 1.3, "true", true)
			h.take_damage(null, 1200.0, "true", false, "fountain")
			if h == _player:
				spawn_floating_text(h.global_position + Vector3(0, 2.4, 0), "敌方泉水激光制裁!", Color(1.0, 0.35, 0.32), 1.2)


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


# === 训练营控制接口 ===
func training_add_gold(amount: int) -> void:
	if _player:
		_player.gain_gold(amount)


func training_max_level() -> void:
	if _player == null:
		return
	while _player.level < 15:
		_player.gain_exp(_player.exp_to_next + 10.0)


func training_toggle_no_cd() -> bool:
	training_no_cd = not training_no_cd
	return training_no_cd


func training_toggle_god_mode() -> bool:
	training_god_mode = not training_god_mode
	return training_god_mode


func training_toggle_dummy_ai() -> bool:
	training_dummy_active = not training_dummy_active
	return training_dummy_active


func training_toggle_waves() -> bool:
	training_waves_paused = not training_waves_paused
	return training_waves_paused


func training_spawn_wave_now() -> void:
	_spawn_minion_wave()


func training_reset_jungle() -> void:
	for jb in _monsters:
		jb.respawn_now()


func training_clear_enemy_cd() -> void:
	for h in _heroes:
		if h != _player:
			h.skill_cooldowns = [0.0, 0.0, 0.0]
			h.hp = h.max_hp
			if h.resource_type == "mana":
				h.mana = h.max_mana


func training_reset_dps() -> void:
	training_dps_damage = 0.0
	training_dps_window_start = -1.0
	training_last_hit_time = -1.0


func get_training_dps() -> float:
	if training_dps_damage <= 0.0 or training_dps_window_start < 0.0:
		return 0.0
	var elapsed := maxf(1.0, maxf(training_last_hit_time, Time.get_ticks_msec() * 0.001) - training_dps_window_start)
	return training_dps_damage / elapsed
