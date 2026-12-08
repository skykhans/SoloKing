class_name MapConfig
extends RefCounted

# 地图模式定义：5v5 王者峡谷 & 1v1 墨家机关道

static func mirror_xz(v: Vector3) -> Vector3:
	return Vector3(v.z, v.y, v.x)


static func rotate_180(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, -v.z)


static func _obs(x: float, z: float, hx: float, hz: float, rot: float = 0.0) -> Dictionary:
	return {"pos": Vector3(x, 0.0, z), "half": Vector2(hx, hz), "rot": rot}


static func _bush(x: float, z: float, sx: float, sz: float, rot: float = 0.0) -> Dictionary:
	return {"pos": Vector3(x, 0.0, z), "size": Vector2(sx, sz), "rot": rot}


static func get_config(mode: String) -> Dictionary:
	if mode == "1v1":
		return _build_1v1()
	if mode == "training":
		var cfg := _build_5v5()
		cfg["mode"] = "training"
		cfg["title"] = "训练营 · 墨家演武场"
		cfg["passive_gold_per_sec"] = 6.0
		return cfg
	return _build_5v5()


static func _build_5v5() -> Dictionary:
	var half := 62.0
	var blue_fountain := Vector3(-54.0, 0.0, 54.0)
	var red_fountain := rotate_180(blue_fountain)
	var blue_crystal := Vector3(-46.5, 0.0, 46.5)
	var red_crystal := rotate_180(blue_crystal)

	# 兵线路径（蓝方左下起点到红方右上水晶，红方直接 reverse；参考王者荣耀三路弧角走向）
	var top_waypoints: Array[Vector3] = [
		Vector3(-48.0, 0.0, 42.0),
		Vector3(-51.0, 0.0, 15.0),
		Vector3(-51.0, 0.0, -18.0),
		Vector3(-50.5, 0.0, -39.0),
		Vector3(-45.5, 0.0, -45.5),
		Vector3(-39.0, 0.0, -50.5),
		Vector3(-18.0, 0.0, -51.0),
		Vector3(15.0, 0.0, -51.0),
		Vector3(42.0, 0.0, -48.0),
	]
	var mid_waypoints: Array[Vector3] = [
		Vector3(-43.0, 0.0, 43.0),
		Vector3(-30.0, 0.0, 30.0),
		Vector3(-13.5, 0.0, 13.5),
		Vector3(0.0, 0.0, 0.0),
		Vector3(13.5, 0.0, -13.5),
		Vector3(30.0, 0.0, -30.0),
		Vector3(43.0, 0.0, -43.0),
	]
	var bot_waypoints: Array[Vector3] = [
		Vector3(-42.0, 0.0, 48.0),
		Vector3(-15.0, 0.0, 51.0),
		Vector3(18.0, 0.0, 51.0),
		Vector3(39.0, 0.0, 50.5),
		Vector3(45.5, 0.0, 45.5),
		Vector3(50.5, 0.0, 39.0),
		Vector3(51.0, 0.0, 18.0),
		Vector3(51.0, 0.0, -15.0),
		Vector3(48.0, 0.0, -42.0),
	]

	# 防御塔定义（每队 6 座防御塔 + 1 水晶）
	var blue_towers: Array[Dictionary] = [
		{"lane": "TOP", "tier": 1, "pos": Vector3(-51.0, 0.0, -18.0), "name": "蓝方上路一塔"},
		{"lane": "TOP", "tier": 2, "pos": Vector3(-51.0, 0.0, 15.0), "name": "蓝方上路高地塔"},
		{"lane": "MID", "tier": 1, "pos": Vector3(-13.5, 0.0, 13.5), "name": "蓝方中路一塔"},
		{"lane": "MID", "tier": 2, "pos": Vector3(-30.0, 0.0, 30.0), "name": "蓝方中路高地塔"},
		{"lane": "BOT", "tier": 1, "pos": Vector3(18.0, 0.0, 51.0), "name": "蓝方下路一塔"},
		{"lane": "BOT", "tier": 2, "pos": Vector3(-15.0, 0.0, 51.0), "name": "蓝方下路高地塔"},
	]
	var towers: Array[Dictionary] = []
	for t in blue_towers:
		var bt := t.duplicate()
		bt["team"] = GameState.TEAM_BLUE
		towers.append(bt)
		var rt := t.duplicate()
		rt["team"] = GameState.TEAM_RED
		rt["pos"] = mirror_xz(t["pos"])
		rt["name"] = String(t["name"]).replace("蓝方", "红方")
		towers.append(rt)

	# 塔后血包位置（一塔后方）
	var heal_relics: Array[Vector3] = [
		Vector3(-51.0, 0.0, -12.0),
		Vector3(-18.0, 0.0, 18.0),
		Vector3(12.0, 0.0, 51.0),
		mirror_xz(Vector3(-51.0, 0.0, -12.0)),
		mirror_xz(Vector3(-18.0, 0.0, 18.0)),
		mirror_xz(Vector3(12.0, 0.0, 51.0)),
	]

	# 草丛（隐匿视野：边路双草、河道草、中路斜向两侧草丛、红蓝野区伏击草）
	var bushes: Array[Dictionary] = [
		_bush(-56.0, -28.0, 3.4, 7.6, 0.0),
		_bush(-28.0, -56.0, 7.6, 3.4, 0.0),
		_bush(-46.5, -26.0, 3.0, 5.2, 0.0),
		_bush(-26.0, -46.5, 5.2, 3.0, 0.0),

		_bush(28.0, 56.0, 7.6, 3.4, 0.0),
		_bush(56.0, 28.0, 3.4, 7.6, 0.0),
		_bush(26.0, 46.5, 5.2, 3.0, 0.0),
		_bush(46.5, 26.0, 3.0, 5.2, 0.0),

		_bush(-11.0, -1.5, 2.8, 5.8, -45.0),
		_bush(11.0, 1.5, 2.8, 5.8, -45.0),
		_bush(-1.5, -11.0, 2.8, 5.8, -45.0),
		_bush(1.5, 11.0, 2.8, 5.8, -45.0),

		_bush(-36.5, 10.5, 4.6, 3.0, -25.0),
		_bush(-10.5, 36.5, 3.0, 4.6, 25.0),
		_bush(36.5, -10.5, 4.6, 3.0, -25.0),
		_bush(10.5, -36.5, 3.0, 4.6, 25.0),
	]

	# 野区地形障碍（参考王者荣耀峡谷：中路两侧斜墙让开主道、蓝红Buff坑呈弧形开口向基地、主宰/暴君龙坑开口向河道）
	var blue_obstacles: Array[Dictionary] = [
		# 蓝方上半蓝区（对抗路侧）
		_obs(-43.5, -5.0, 1.5, 10.5, 0.0),
		_obs(-31.5, -3.5, 4.6, 1.4, -12.0),
		_obs(-27.2, 3.0, 1.4, 5.0, 24.0),
		_obs(-18.5, 7.5, 1.35, 5.2, -45.0),
		# 蓝方下半红区（发育路侧）
		_obs(5.0, 43.5, 10.5, 1.5, 0.0),
		_obs(3.5, 31.5, 1.4, 4.6, 12.0),
		_obs(-3.0, 27.2, 5.0, 1.4, -24.0),
		_obs(-7.5, 18.5, 1.35, 5.2, -45.0),
	]
	var obstacles: Array[Dictionary] = []
	for bo in blue_obstacles:
		obstacles.append(bo)
		obstacles.append({
			"pos": rotate_180(bo["pos"]),
			"half": bo["half"],
			"rot": bo["rot"],
		})
	# 主宰坑（左上河道北岸凹坑，开口朝向河道）
	obstacles.append(_obs(-15.5, -32.5, 1.4, 4.6, 45.0))
	obstacles.append(_obs(-22.0, -34.5, 3.4, 1.35, -20.0))
	obstacles.append(_obs(-13.5, -26.0, 1.35, 3.4, 20.0))
	# 暴君坑（右下河道南岸凹坑，180°对称，开口朝向河道）
	obstacles.append(_obs(15.5, 32.5, 1.4, 4.6, 45.0))
	obstacles.append(_obs(22.0, 34.5, 3.4, 1.35, -20.0))
	obstacles.append(_obs(13.5, 26.0, 1.35, 3.4, 20.0))

	# 野怪营地（180° 中心对称：蓝方上蓝下红，红方上红下蓝）
	var jungle_camps: Array[Dictionary] = [
		{"id": "blue_sentinel_b", "type": "blue_buff", "name": "蔚蓝石像", "pos": Vector3(-33.5, 0.0, 4.5)},
		{"id": "blue_wolf_b", "type": "wolf", "name": "野狼头领", "pos": Vector3(-35.0, 0.0, -14.0)},
		{"id": "red_bramble_b", "type": "red_buff", "name": "腥红石像", "pos": Vector3(-4.5, 0.0, 33.5)},
		{"id": "blue_boar_b", "type": "boar", "name": "山猪精", "pos": Vector3(12.5, 0.0, 37.5)},

		{"id": "blue_sentinel_r", "type": "blue_buff", "name": "蔚蓝石像", "pos": rotate_180(Vector3(-33.5, 0.0, 4.5))},
		{"id": "blue_wolf_r", "type": "wolf", "name": "野狼头领", "pos": rotate_180(Vector3(-35.0, 0.0, -14.0))},
		{"id": "red_bramble_r", "type": "red_buff", "name": "腥红石像", "pos": rotate_180(Vector3(-4.5, 0.0, 33.5))},
		{"id": "blue_boar_r", "type": "boar", "name": "山猪精", "pos": rotate_180(Vector3(12.5, 0.0, 37.5))},

		# 河道大型史诗野怪：暗影主宰（左上龙坑） & 暴君（右下龙坑） + 河道之灵
		{"id": "overlord", "type": "boss_overlord", "name": "暗影主宰", "pos": Vector3(-20.5, 0.0, -27.5)},
		{"id": "tyrant", "type": "boss_tyrant", "name": "暴君", "pos": Vector3(20.5, 0.0, 27.5)},
		{"id": "river_top", "type": "river_spirit", "name": "河道之灵", "pos": Vector3(-10.5, 0.0, -10.5)},
		{"id": "river_bot", "type": "river_spirit", "name": "河道之灵", "pos": Vector3(10.5, 0.0, 10.5)},
	]

	return {
		"mode": "5v5",
		"title": "王者峡谷 · 三国演武 (5v5)",
		"bounds": Rect2(-half, -half, half * 2.0, half * 2.0),
		"half_x": half,
		"half_z": half,
		"blue_fountain": blue_fountain,
		"red_fountain": red_fountain,
		"blue_crystal": blue_crystal,
		"red_crystal": red_crystal,
		"lanes": {
			"TOP": top_waypoints,
			"MID": mid_waypoints,
			"BOT": bot_waypoints,
		},
		"towers": towers,
		"heal_relics": heal_relics,
		"portals": [],
		"bushes": bushes,
		"obstacles": obstacles,
		"jungle_camps": jungle_camps,
		"team_size": 5,
		"wave_interval": 24.0,
		"passive_gold_per_sec": 4.5,
	}


static func _build_1v1() -> Dictionary:
	var half_x := 52.0
	var half_z := 16.0
	var blue_fountain := Vector3(-46.0, 0.0, 0.0)
	var red_fountain := Vector3(46.0, 0.0, 0.0)
	var blue_crystal := Vector3(-38.0, 0.0, 0.0)
	var red_crystal := Vector3(38.0, 0.0, 0.0)

	var mid_waypoints: Array[Vector3] = [
		Vector3(-34.0, 0.0, 0.0),
		Vector3(-19.0, 0.0, 0.0),
		Vector3(0.0, 0.0, 0.0),
		Vector3(19.0, 0.0, 0.0),
		Vector3(34.0, 0.0, 0.0),
	]

	var towers: Array[Dictionary] = [
		{"team": GameState.TEAM_BLUE, "lane": "MID", "tier": 1, "pos": Vector3(-19.0, 0.0, 0.0), "name": "蓝方机关塔"},
		{"team": GameState.TEAM_RED, "lane": "MID", "tier": 1, "pos": Vector3(19.0, 0.0, 0.0), "name": "红方机关塔"},
	]

	var heal_relics: Array[Vector3] = [
		Vector3(-24.0, 0.0, 0.0),
		Vector3(24.0, 0.0, 0.0),
	]

	var bushes: Array[Dictionary] = [
		{"pos": Vector3(0.0, 0.0, -9.5), "size": Vector2(10.0, 3.8)},
		{"pos": Vector3(0.0, 0.0, 9.5), "size": Vector2(10.0, 3.8)},
	]

	var obstacles: Array[Dictionary] = [
		{"pos": Vector3(-28.0, 0.0, -11.5), "half": Vector2(7.0, 2.2)},
		{"pos": Vector3(-28.0, 0.0, 11.5), "half": Vector2(7.0, 2.2)},
		{"pos": Vector3(28.0, 0.0, -11.5), "half": Vector2(7.0, 2.2)},
		{"pos": Vector3(28.0, 0.0, 11.5), "half": Vector2(7.0, 2.2)},
	]

	return {
		"mode": "1v1",
		"title": "墨家机关道 · 巅峰单挑 (1v1)",
		"bounds": Rect2(-half_x, -half_z, half_x * 2.0, half_z * 2.0),
		"half_x": half_x,
		"half_z": half_z,
		"blue_fountain": blue_fountain,
		"red_fountain": red_fountain,
		"blue_crystal": blue_crystal,
		"red_crystal": red_crystal,
		"lanes": {
			"MID": mid_waypoints,
		},
		"towers": towers,
		"heal_relics": heal_relics,
		"portals": [],
		"bushes": bushes,
		"obstacles": obstacles,
		"jungle_camps": [
			{"id": "river_1v1", "type": "river_spirit", "name": "河道之灵", "pos": Vector3(0.0, 0.0, -6.5)},
		],
		"team_size": 1,
		"wave_interval": 19.0,
		"passive_gold_per_sec": 7.5,
	}
