class_name MapConfig
extends RefCounted

# 地图模式定义：5v5 王者峡谷 & 1v1 墨家机关道

static func mirror_xz(v: Vector3) -> Vector3:
	return Vector3(v.z, v.y, v.x)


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
	var red_fountain := mirror_xz(blue_fountain)
	var blue_crystal := Vector3(-47.0, 0.0, 47.0)
	var red_crystal := mirror_xz(blue_crystal)

	# 兵线路径（蓝方视角起点到红方水晶，红方直接 reverse）
	var top_waypoints: Array[Vector3] = [
		Vector3(-47.0, 0.0, 44.0),
		Vector3(-50.0, 0.0, 14.0),
		Vector3(-50.0, 0.0, -18.0),
		Vector3(-50.0, 0.0, -48.0),
		Vector3(-48.0, 0.0, -50.0),
		Vector3(-18.0, 0.0, -50.0),
		Vector3(14.0, 0.0, -50.0),
		Vector3(44.0, 0.0, -47.0),
	]
	var mid_waypoints: Array[Vector3] = [
		Vector3(-43.0, 0.0, 43.0),
		Vector3(-26.0, 0.0, 26.0),
		Vector3(-11.0, 0.0, 11.0),
		Vector3(0.0, 0.0, 0.0),
		Vector3(11.0, 0.0, -11.0),
		Vector3(26.0, 0.0, -26.0),
		Vector3(43.0, 0.0, -43.0),
	]
	var bot_waypoints: Array[Vector3] = [
		Vector3(-44.0, 0.0, 47.0),
		Vector3(-14.0, 0.0, 50.0),
		Vector3(18.0, 0.0, 50.0),
		Vector3(48.0, 0.0, 50.0),
		Vector3(50.0, 0.0, 48.0),
		Vector3(50.0, 0.0, 18.0),
		Vector3(50.0, 0.0, -14.0),
		Vector3(47.0, 0.0, -44.0),
	]

	# 防御塔定义（每队 6 座防御塔 + 1 水晶）
	var blue_towers: Array[Dictionary] = [
		{"lane": "TOP", "tier": 1, "pos": Vector3(-50.0, 0.0, -18.0), "name": "蓝方上路一塔"},
		{"lane": "TOP", "tier": 2, "pos": Vector3(-50.0, 0.0, 14.0), "name": "蓝方上路高地塔"},
		{"lane": "MID", "tier": 1, "pos": Vector3(-12.0, 0.0, 12.0), "name": "蓝方中路一塔"},
		{"lane": "MID", "tier": 2, "pos": Vector3(-27.0, 0.0, 27.0), "name": "蓝方中路高地塔"},
		{"lane": "BOT", "tier": 1, "pos": Vector3(18.0, 0.0, 50.0), "name": "蓝方下路一塔"},
		{"lane": "BOT", "tier": 2, "pos": Vector3(-14.0, 0.0, 50.0), "name": "蓝方下路高地塔"},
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
		Vector3(-50.0, 0.0, -12.0),
		Vector3(-17.0, 0.0, 17.0),
		Vector3(12.0, 0.0, 50.0),
		mirror_xz(Vector3(-50.0, 0.0, -12.0)),
		mirror_xz(Vector3(-17.0, 0.0, 17.0)),
		mirror_xz(Vector3(12.0, 0.0, 50.0)),
	]

	# 草丛（隐匿视野）
	var bushes: Array[Dictionary] = [
		{"pos": Vector3(-54.5, 0.0, -34.0), "size": Vector2(3.6, 8.5)},
		{"pos": Vector3(-34.0, 0.0, -54.5), "size": Vector2(8.5, 3.6)},
		{"pos": Vector3(-44.0, 0.0, -30.0), "size": Vector2(3.4, 5.5)},
		{"pos": Vector3(-30.0, 0.0, -44.0), "size": Vector2(5.5, 3.4)},
		{"pos": Vector3(-9.5, 0.0, -3.5), "size": Vector2(3.6, 6.2)},
		{"pos": Vector3(9.5, 0.0, 3.5), "size": Vector2(3.6, 6.2)},
		{"pos": Vector3(-16.0, 0.0, -13.0), "size": Vector2(4.2, 4.2)},
		{"pos": Vector3(16.0, 0.0, 13.0), "size": Vector2(4.2, 4.2)},
		{"pos": Vector3(34.0, 0.0, 54.5), "size": Vector2(8.5, 3.6)},
		{"pos": Vector3(54.5, 0.0, 34.0), "size": Vector2(3.6, 8.5)},
		{"pos": Vector3(44.0, 0.0, 30.0), "size": Vector2(3.4, 5.5)},
		{"pos": Vector3(30.0, 0.0, 44.0), "size": Vector2(5.5, 3.4)},
	]

	# 野区地形障碍（圆角矩形柱体，中心 + 半宽高）
	var obstacles: Array[Dictionary] = [
		# 蓝方上半野区隔墙
		{"pos": Vector3(-37.0, 0.0, -6.0), "half": Vector2(2.6, 12.0)},
		{"pos": Vector3(-23.0, 0.0, -14.0), "half": Vector2(7.0, 2.4)},
		{"pos": Vector3(-20.0, 0.0, 12.0), "half": Vector2(6.5, 2.6)},
		# 蓝方下半野区隔墙
		{"pos": Vector3(6.0, 0.0, 37.0), "half": Vector2(12.0, 2.6)},
		{"pos": Vector3(14.0, 0.0, 23.0), "half": Vector2(2.4, 7.0)},
		{"pos": Vector3(-12.0, 0.0, 20.0), "half": Vector2(2.6, 6.5)},
		# 红方镜像野区隔墙
		{"pos": mirror_xz(Vector3(-37.0, 0.0, -6.0)), "half": Vector2(12.0, 2.6)},
		{"pos": mirror_xz(Vector3(-23.0, 0.0, -14.0)), "half": Vector2(2.4, 7.0)},
		{"pos": mirror_xz(Vector3(-20.0, 0.0, 12.0)), "half": Vector2(2.6, 6.5)},
		{"pos": mirror_xz(Vector3(6.0, 0.0, 37.0)), "half": Vector2(2.6, 12.0)},
		{"pos": mirror_xz(Vector3(14.0, 0.0, 23.0)), "half": Vector2(7.0, 2.4)},
		{"pos": mirror_xz(Vector3(-12.0, 0.0, 20.0)), "half": Vector2(6.5, 2.6)},
	]

	# 野怪营地
	var jungle_camps: Array[Dictionary] = [
		{"id": "blue_sentinel_b", "type": "blue_buff", "name": "蔚蓝石像", "pos": Vector3(-29.0, 0.0, 4.0)},
		{"id": "blue_wolf_b", "type": "wolf", "name": "野狼头领", "pos": Vector3(-30.0, 0.0, -24.0)},
		{"id": "red_bramble_b", "type": "red_buff", "name": "腥红石像", "pos": Vector3(-4.0, 0.0, 29.0)},
		{"id": "blue_boar_b", "type": "boar", "name": "山猪精", "pos": Vector3(24.0, 0.0, 30.0)},

		{"id": "blue_sentinel_r", "type": "blue_buff", "name": "蔚蓝石像", "pos": mirror_xz(Vector3(-29.0, 0.0, 4.0))},
		{"id": "blue_wolf_r", "type": "wolf", "name": "野狼头领", "pos": mirror_xz(Vector3(-30.0, 0.0, -24.0))},
		{"id": "red_bramble_r", "type": "red_buff", "name": "腥红石像", "pos": mirror_xz(Vector3(-4.0, 0.0, 29.0))},
		{"id": "blue_boar_r", "type": "boar", "name": "山猪精", "pos": mirror_xz(Vector3(24.0, 0.0, 30.0))},

		# 河道大型史诗野怪：暗影主宰 & 暴君 + 河道之灵
		{"id": "overlord", "type": "boss_overlord", "name": "暗影主宰", "pos": Vector3(-26.0, 0.0, -26.0)},
		{"id": "tyrant", "type": "boss_tyrant", "name": "暴君", "pos": Vector3(26.0, 0.0, 26.0)},
		{"id": "river_top", "type": "river_spirit", "name": "河道之灵", "pos": Vector3(-8.5, 0.0, -8.5)},
		{"id": "river_bot", "type": "river_spirit", "name": "河道之灵", "pos": Vector3(8.5, 0.0, 8.5)},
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
		"portals": [Vector3(-44.0, 0.0, -44.0), Vector3(44.0, 0.0, 44.0)],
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
		"portals": [Vector3(-44.0, 0.0, -44.0), Vector3(44.0, 0.0, 44.0)],
		"bushes": bushes,
		"obstacles": obstacles,
		"jungle_camps": [
			{"id": "river_1v1", "type": "river_spirit", "name": "河道之灵", "pos": Vector3(0.0, 0.0, -6.5)},
		],
		"team_size": 1,
		"wave_interval": 19.0,
		"passive_gold_per_sec": 7.5,
	}
