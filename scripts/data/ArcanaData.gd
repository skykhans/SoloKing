class_name ArcanaData
extends RefCounted

const GuanyuVisual := preload("res://scripts/art/GuanyuVisual.gd")

# 铭文系统（红 / 蓝 / 绿各提供10枚整套加成）、单机排位段位、英雄熟练度与成就字典

const SLOTS := ["red", "blue", "green"]

const ARCANAS: Dictionary = {
	# === 红色铭文 (x10 总加成) ===
	"yibian": {
		"id": "yibian", "slot": "red", "name": "异变 x10", "color": Color("f06858"),
		"stats": {"ad": 20.0, "armor_pen": 36.0},
		"desc": "+20 物理攻击, +36 物理穿透"
	},
	"hongyue": {
		"id": "hongyue", "slot": "red", "name": "红月 x10", "color": Color("ff7847"),
		"stats": {"attack_speed": 0.16, "crit_chance": 0.05},
		"desc": "+16% 攻击速度, +5% 暴击率"
	},
	"huoyuan": {
		"id": "huoyuan", "slot": "red", "name": "祸源 x10", "color": Color("e8453c"),
		"stats": {"crit_chance": 0.16},
		"desc": "+16% 暴击率"
	},
	"suming": {
		"id": "suming", "slot": "red", "name": "宿命 x10", "color": Color("d99b43"),
		"stats": {"attack_speed": 0.10, "max_hp": 337.0, "armor": 23.0},
		"desc": "+337 最大生命, +23 护甲, +10% 攻速"
	},
	"mengyan": {
		"id": "mengyan", "slot": "red", "name": "梦魇 x10", "color": Color("7d98ff"),
		"stats": {"ap": 42.0, "magic_pen": 24.0},
		"desc": "+42 法术攻击, +24 法术穿透"
	},

	# === 蓝色铭文 (x10 总加成) ===
	"yinni": {
		"id": "yinni", "slot": "blue", "name": "隐匿 x10", "color": Color("58b4e8"),
		"stats": {"ad": 16.0, "move_speed_pct": 0.10},
		"desc": "+16 物理攻击, +10% 移速"
	},
	"shoulie": {
		"id": "shoulie", "slot": "blue", "name": "狩猎 x10", "color": Color("47d1e8"),
		"stats": {"attack_speed": 0.10, "move_speed_pct": 0.10},
		"desc": "+10% 攻速, +10% 移速"
	},
	"duocui": {
		"id": "duocui", "slot": "blue", "name": "夺萃 x10", "color": Color("d94865"),
		"stats": {"life_steal": 0.16},
		"desc": "+16% 物理吸血"
	},
	"tiaohe": {
		"id": "tiaohe", "slot": "blue", "name": "调和 x10", "color": Color("4fd99e"),
		"stats": {"max_hp": 450.0, "hp_regen": 5.5, "move_speed_pct": 0.04},
		"desc": "+450 最大生命, +5.5 回血/秒, +4% 移速"
	},
	"lunhui": {
		"id": "lunhui", "slot": "blue", "name": "轮回 x10", "color": Color("697dff"),
		"stats": {"ap": 24.0, "spell_vamp": 0.10},
		"desc": "+24 法术攻击, +10% 法术吸血"
	},

	# === 绿色铭文 (x10 总加成) ===
	"yingyan": {
		"id": "yingyan", "slot": "green", "name": "鹰眼 x10", "color": Color("5bd97c"),
		"stats": {"ad": 9.0, "armor_pen": 64.0},
		"desc": "+9 物理攻击, +64 物理穿透"
	},
	"xukong": {
		"id": "xukong", "slot": "green", "name": "虚空 x10", "color": Color("4bc28c"),
		"stats": {"max_hp": 375.0, "cdr": 0.06},
		"desc": "+375 最大生命, +6% 冷却缩减"
	},
	"xinyan": {
		"id": "xinyan", "slot": "green", "name": "心眼 x10", "color": Color("3ec4b6"),
		"stats": {"attack_speed": 0.06, "magic_pen": 64.0},
		"desc": "+64 法术穿透, +6% 攻速"
	},
	"lianmin": {
		"id": "lianmin", "slot": "green", "name": "怜悯 x10", "color": Color("6be6c1"),
		"stats": {"cdr": 0.10},
		"desc": "+10% 冷却缩减"
	},
}

const SLOT_ORDER: Dictionary = {
	"red": ["yibian", "hongyue", "huoyuan", "suming", "mengyan"],
	"blue": ["yinni", "shoulie", "duocui", "tiaohe", "lunhui"],
	"green": ["yingyan", "xukong", "xinyan", "lianmin"],
}

const PRESET_ORDER: Array[String] = ["baichuan", "crit_hunt", "mage_pen", "tank_harmony"]
const PRESETS: Dictionary = {
	"baichuan": {
		"id": "baichuan", "name": "隐匿百穿", "desc": "适合刺客与战士：高物穿与爆发移速",
		"red": "yibian", "blue": "yinni", "green": "yingyan",
	},
	"crit_hunt": {
		"id": "crit_hunt", "name": "狩猎暴击", "desc": "适合射手普攻体系：高攻速暴击手感",
		"red": "huoyuan", "blue": "shoulie", "green": "yingyan",
	},
	"mage_pen": {
		"id": "mage_pen", "name": "圣人法穿", "desc": "适合中路法师：88法穿配法术吸血",
		"red": "mengyan", "blue": "lunhui", "green": "xinyan",
	},
	"tank_harmony": {
		"id": "tank_harmony", "name": "宿命调和", "desc": "适合坦克与辅助：高额血量与减冷却",
		"red": "suming", "blue": "tiaohe", "green": "xukong",
	},
}

# === 段位体系 ===
const RANK_TIERS: Array[Dictionary] = [
	{"name": "倔强青铜", "stars": 0, "max_stars": 3, "color": Color("a67b5b")},
	{"name": "秩序白银", "stars": 3, "max_stars": 6, "color": Color("b8c4c9")},
	{"name": "荣耀黄金", "stars": 6, "max_stars": 10, "color": Color("e6c166")},
	{"name": "尊贵铂金", "stars": 10, "max_stars": 15, "color": Color("6ce0d0")},
	{"name": "永恒钻石", "stars": 15, "max_stars": 21, "color": Color("6da8ff")},
	{"name": "至尊星耀", "stars": 21, "max_stars": 28, "color": Color("b87bff")},
	{"name": "最强王者", "stars": 28, "max_stars": 999, "color": Color("ffbe45")},
]

# === 成就体系 ===
const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_win", "name": "初露锋芒", "desc": "赢得1场演武胜利"},
	{"id": "mvp_3", "name": "中流砥柱", "desc": "累计获得3次全场MVP"},
	{"id": "triple_kill", "name": "三连决胜", "desc": "单局达成三连决胜及以上"},
	{"id": "penta_kill", "name": "五连绝世", "desc": "单局达成五连绝世壮举"},
	{"id": "zero_death", "name": "片叶不沾", "desc": "零阵亡赢得一场5v5胜利"},
	{"id": "tower_20", "name": "拆迁宗师", "desc": "累计摧毁20座敌方防御塔/水晶"},
	{"id": "master_win", "name": "宗师认证", "desc": "在【宗师挑战】难度赢下一场5v5"},
	{"id": "all_hero_win", "name": "蜀汉全才", "desc": "使用至少4位不同英雄取得胜利"},
]

const SKINS: Dictionary = {
	"liubei": {"default": "仁德蜀主", "epic": "汉昭烈帝", "primary": Color("7d242c"), "accent": Color("f0bd4d")},
	"guanyu": {"default": "武圣忠义", "epic": "冰锋战神", "primary": Color("4292c6"), "accent": Color("c2f2ff")},
	"machao": {"default": "锦衣神威", "epic": "神威雷枪", "primary": Color("e5b342"), "accent": Color("6ef0ff")},
	"zhangfei": {"default": "万夫莫敌", "epic": "乱世虎臣", "primary": Color("5f2b78"), "accent": Color("ff923b")},
	"zhugeliang": {"default": "绝代智谋", "epic": "武陵仙君", "primary": Color("d96894"), "accent": Color("ffe3f0")},
	"huangzhong": {"default": "老当益壮", "epic": "烈魂重炮", "primary": Color("2d616b"), "accent": Color("ff7f36")},
	"daqiao": {"default": "沧海之曜", "epic": "白鹤梁神女", "primary": Color("3ea896"), "accent": Color("f5ecd0")},
}

static var _skin_mat_cache: Dictionary = {}


static func get_skin_name(hero_id: String, skin_id: String) -> String:
	var rec: Dictionary = SKINS.get(hero_id, {})
	return String(rec.get(skin_id, rec.get("default", "经典")))


static func apply_skin_tint(root: Node3D, hero_id: String, skin_id: String) -> void:
	if root == null or root.has_meta("is_external_glb") or skin_id != "epic" or not SKINS.has(hero_id):
		return
	var spec: Dictionary = SKINS[hero_id]
	var pri: Color = spec["primary"]
	var acc: Color = spec["accent"]
	if hero_id == "guanyu":
		var mounted := root.get_node("Body/GuanyuVisual") as GuanyuVisual
		mounted.apply_epic_palette(pri, acc)
		return
	_tint_node_recursive(root, hero_id, pri, acc)


static func _tint_node_recursive(node: Node, hero_id: String, pri: Color, acc: Color) -> void:
	if node.name == "TeamRing" or node.name == "FacingMark":
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var om := mi.material_override
		if om is StandardMaterial3D:
			var sm := om as StandardMaterial3D
			if sm.albedo_color.s >= 0.14 or sm.metallic >= 0.35:
				mi.material_override = _get_tinted_skin_mat(hero_id, sm, pri, acc)
		elif mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var sm := mi.mesh.surface_get_material(s) as StandardMaterial3D
				if sm != null and (sm.albedo_color.s >= 0.14 or sm.metallic >= 0.35):
					mi.set_surface_override_material(s, _get_tinted_skin_mat(hero_id, sm, pri, acc))
	for c in node.get_children():
		_tint_node_recursive(c, hero_id, pri, acc)


static func _get_tinted_skin_mat(hero_id: String, sm: StandardMaterial3D, pri: Color, acc: Color) -> StandardMaterial3D:
	var key := "%s|%d" % [hero_id, sm.get_instance_id()]
	var cached: Variant = _skin_mat_cache.get(key)
	if cached is StandardMaterial3D:
		return cached as StandardMaterial3D
	var lum := sm.albedo_color.get_luminance()
	var dup := sm.duplicate() as StandardMaterial3D
	var target := acc if (sm.metallic >= 0.40 or lum > 0.65) else pri
	dup.albedo_color = sm.albedo_color.lerp(target, 0.72)
	if dup.emission_enabled:
		dup.emission = dup.emission.lerp(acc, 0.75)
	_skin_mat_cache[key] = dup
	return dup


static func get_preset(preset_id: String) -> Dictionary:
	return PRESETS.get(preset_id, PRESETS["baichuan"])


static func default_preset_for_hero(hero_id: String) -> String:
	match hero_id:
		"zhugeliang":
			return "mage_pen"
		"huangzhong":
			return "crit_hunt"
		"zhangfei", "daqiao":
			return "tank_harmony"
		_:
			return "baichuan"


static func get_arcana_totals(page: Dictionary) -> Dictionary:
	var totals := {
		"ad": 0.0, "ap": 0.0, "max_hp": 0.0, "armor": 0.0, "mr": 0.0,
		"hp_regen": 0.0, "armor_pen": 0.0, "magic_pen": 0.0,
		"attack_speed": 0.0, "crit_chance": 0.0, "cdr": 0.0,
		"life_steal": 0.0, "spell_vamp": 0.0, "move_speed_pct": 0.0,
	}
	for slot in SLOTS:
		var aid: String = String(page.get(slot, ""))
		var a: Dictionary = ARCANAS.get(aid, {})
		var st: Dictionary = a.get("stats", {})
		for k in st:
			totals[k] = float(totals.get(k, 0.0)) + float(st[k])
	return totals


static func format_arcana_summary(page: Dictionary) -> String:
	var t := get_arcana_totals(page)
	var parts: Array[String] = []
	if t["ad"] > 0.0:
		parts.append("+%d 攻击" % int(round(t["ad"])))
	if t["armor_pen"] > 0.0:
		parts.append("+%d 物穿" % int(round(t["armor_pen"])))
	if t["ap"] > 0.0:
		parts.append("+%d 法强" % int(round(t["ap"])))
	if t["magic_pen"] > 0.0:
		parts.append("+%d 法穿" % int(round(t["magic_pen"])))
	if t["max_hp"] > 0.0:
		parts.append("+%d 生命" % int(round(t["max_hp"])))
	if t["attack_speed"] > 0.0:
		parts.append("+%d%% 攻速" % int(round(t["attack_speed"] * 100.0)))
	if t["crit_chance"] > 0.0:
		parts.append("+%d%% 暴击" % int(round(t["crit_chance"] * 100.0)))
	if t["life_steal"] > 0.0:
		parts.append("+%d%% 物吸" % int(round(t["life_steal"] * 100.0)))
	if t["spell_vamp"] > 0.0:
		parts.append("+%d%% 法吸" % int(round(t["spell_vamp"] * 100.0)))
	if t["cdr"] > 0.0:
		parts.append("+%d%% 冷却" % int(round(t["cdr"] * 100.0)))
	if t["armor"] > 0.0:
		parts.append("+%d 护甲" % int(round(t["armor"])))
	if t["move_speed_pct"] > 0.0:
		parts.append("+%d%% 移速" % int(round(t["move_speed_pct"] * 100.0)))
	return " · ".join(parts)


static func get_rank_info(total_stars: int) -> Dictionary:
	var clamped := maxi(0, total_stars)
	for i in range(RANK_TIERS.size() - 1, -1, -1):
		var tier: Dictionary = RANK_TIERS[i]
		if clamped >= int(tier["stars"]):
			var sub_stars := clamped - int(tier["stars"])
			var label := ("%s · %d★" % [tier["name"], sub_stars]) if i == RANK_TIERS.size() - 1 else ("%s · %d星" % [tier["name"], sub_stars])
			return {
				"tier_idx": i,
				"name": String(tier["name"]),
				"label": label,
				"stars_in_tier": sub_stars,
				"color": tier["color"],
			}
	return {"tier_idx": 0, "name": "倔强青铜", "label": "倔强青铜 · 0星", "stars_in_tier": 0, "color": Color("a67b5b")}


static func get_hero_mastery_info(points: int) -> Dictionary:
	if points >= 2000:
		return {"level": 5, "title": "红色宗师", "color": Color("ff5c52"), "next": 2000}
	elif points >= 1000:
		return {"level": 4, "title": "橙色绝活", "color": Color("ffa938"), "next": 2000}
	elif points >= 500:
		return {"level": 3, "title": "紫色精英", "color": Color("be7cff"), "next": 1000}
	elif points >= 200:
		return {"level": 2, "title": "蓝色资深", "color": Color("58b4ff"), "next": 500}
	return {"level": 1, "title": "绿色见习", "color": Color("59d48b"), "next": 200}
