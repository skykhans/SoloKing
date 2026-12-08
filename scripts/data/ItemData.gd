class_name ItemData
extends RefCounted

const ITEMS: Dictionary = {
	# 基础/中阶散件 Components
	"boots_basic": {
		"id": "boots_basic", "name": "神速之靴", "category": "散件", "tier": 1, "cost": 250,
		"color": Color(0.65, 0.78, 0.92),
		"stats": {"move_speed": 0.45},
		"desc": "+0.45 移速；可折价合成高阶战靴"
	},
	"iron_sword": {
		"id": "iron_sword", "name": "铁剑", "category": "散件", "tier": 1, "cost": 250,
		"color": Color(0.75, 0.78, 0.84),
		"stats": {"ad": 20.0},
		"desc": "+20 物理攻击；多件攻击装备前置散件"
	},
	"dagger": {
		"id": "dagger", "name": "匕首", "category": "散件", "tier": 1, "cost": 290,
		"color": Color(0.92, 0.78, 0.35),
		"stats": {"attack_speed": 0.10},
		"desc": "+10% 攻击速度；急速战靴/末世/无尽前置散件"
	},
	"vamp_scythe": {
		"id": "vamp_scythe", "name": "吸血之镰", "category": "散件", "tier": 1, "cost": 410,
		"color": Color(0.86, 0.25, 0.30),
		"stats": {"ad": 10.0, "life_steal": 0.08},
		"desc": "+10 攻击, +8% 物理吸血"
	},
	"storm_blade": {
		"id": "storm_blade", "name": "风暴巨剑", "category": "散件", "tier": 2, "cost": 910,
		"color": Color(0.95, 0.52, 0.22),
		"builds_from": ["iron_sword"],
		"stats": {"ad": 80.0},
		"desc": "+80 物理攻击；破军/无尽/泣血核心散件"
	},
	"spell_tome": {
		"id": "spell_tome", "name": "咒术典籍", "category": "散件", "tier": 1, "cost": 300,
		"color": Color(0.45, 0.78, 1.0),
		"stats": {"ap": 40.0},
		"desc": "+40 法术攻击；多件法术装备前置散件"
	},
	"mana_gem": {
		"id": "mana_gem", "name": "蓝宝石", "category": "散件", "tier": 1, "cost": 220,
		"color": Color(0.28, 0.62, 0.98),
		"stats": {"max_mana": 300.0},
		"desc": "+300 最大法力；宗师/炽热支配者前置散件"
	},
	"magic_wand": {
		"id": "magic_wand", "name": "大棒", "category": "散件", "tier": 2, "cost": 820,
		"color": Color(0.58, 0.48, 1.0),
		"builds_from": ["spell_tome"],
		"stats": {"ap": 120.0},
		"desc": "+120 法术攻击；博学者/回响/虚无核心散件"
	},
	"ruby_crystal": {
		"id": "ruby_crystal", "name": "红玛瑙", "category": "散件", "tier": 1, "cost": 300,
		"color": Color(0.92, 0.32, 0.28),
		"stats": {"max_hp": 300.0},
		"desc": "+300 最大生命；战斧/防装前置散件"
	},
	"cloth_armor": {
		"id": "cloth_armor", "name": "布甲", "category": "散件", "tier": 1, "cost": 220,
		"color": Color(0.62, 0.56, 0.48),
		"stats": {"armor": 90.0},
		"desc": "+90 物理防御；红莲/不祥/反甲/复活甲前置"
	},
	"magic_cloak": {
		"id": "magic_cloak", "name": "抗魔披风", "category": "散件", "tier": 1, "cost": 220,
		"color": Color(0.58, 0.42, 0.85),
		"stats": {"mr": 90.0},
		"desc": "+90 法术防御；抵抗鞋/魔女/复活甲前置"
	},

	# 移动 Shoes
	"boots_as": {
		"id": "boots_as", "name": "急速战靴", "category": "移动", "cost": 710,
		"color": Color(0.95, 0.72, 0.25),
		"builds_from": ["boots_basic", "dagger"],
		"stats": {"move_speed": 0.9, "attack_speed": 0.25},
		"desc": "+0.9 移速, +25% 攻速"
	},
	"boots_resist": {
		"id": "boots_resist", "name": "抵抗之靴", "category": "移动", "cost": 710,
		"color": Color(0.45, 0.85, 0.65),
		"builds_from": ["boots_basic", "magic_cloak"],
		"stats": {"move_speed": 0.9, "mr": 90.0, "tenacity": 0.35},
		"desc": "+0.9 移速, +90 法抗, +35% 韧性(减控)"
	},
	"boots_magic": {
		"id": "boots_magic", "name": "秘法之靴", "category": "移动", "cost": 710,
		"color": Color(0.35, 0.70, 1.0),
		"builds_from": ["boots_basic", "spell_tome"],
		"stats": {"move_speed": 0.9, "magic_pen": 75.0, "mana_regen": 5.0},
		"desc": "+0.9 移速, +75 法穿, +5 回蓝"
	},
	"boots_cdr": {
		"id": "boots_cdr", "name": "冷静之靴", "category": "移动", "cost": 710,
		"color": Color(0.55, 0.92, 0.98),
		"builds_from": ["boots_basic"],
		"stats": {"move_speed": 0.9, "cdr": 0.15},
		"desc": "+0.9 移速, +15% 冷却缩减"
	},

	# 攻击 Physical
	"shadow_axe": {
		"id": "shadow_axe", "name": "暗影战斧", "category": "攻击", "cost": 2090,
		"color": Color(0.75, 0.25, 0.85),
		"builds_from": ["iron_sword", "ruby_crystal"],
		"stats": {"ad": 85.0, "max_hp": 500.0, "cdr": 0.15, "armor_pen": 120.0},
		"desc": "+85 攻击, +500 生命, +15% 冷却, +120 物穿"
	},
	"blood_blade": {
		"id": "blood_blade", "name": "泣血之刃", "category": "攻击", "cost": 1740,
		"color": Color(0.90, 0.18, 0.24),
		"builds_from": ["vamp_scythe", "storm_blade"],
		"stats": {"ad": 100.0, "life_steal": 0.25},
		"desc": "+100 攻击, +25% 物理吸血"
	},
	"doomsday": {
		"id": "doomsday", "name": "末世", "category": "攻击", "cost": 2160,
		"color": Color(0.95, 0.55, 0.20),
		"builds_from": ["vamp_scythe", "dagger"],
		"stats": {"ad": 60.0, "attack_speed": 0.30, "life_steal": 0.10},
		"passive": "doomsday",
		"desc": "+60 攻击, +30% 攻速, +10% 吸血；普攻附带目标当前生命6%额外伤害"
	},
	"master_sword": {
		"id": "master_sword", "name": "宗师之力", "category": "攻击", "cost": 2100,
		"color": Color(1.0, 0.82, 0.25),
		"builds_from": ["iron_sword", "mana_gem", "ruby_crystal"],
		"stats": {"ad": 80.0, "crit_chance": 0.20, "max_hp": 400.0, "max_mana": 300.0},
		"passive": "spellblade",
		"desc": "+80 攻击, +20% 暴击, +400 生命；施法后下一次普攻额外造成0.8*AD强击并加速"
	},
	"endless_blade": {
		"id": "endless_blade", "name": "无尽战刃", "category": "攻击", "cost": 2140,
		"color": Color(0.98, 0.42, 0.18),
		"builds_from": ["storm_blade", "dagger"],
		"stats": {"ad": 110.0, "crit_chance": 0.25, "crit_dmg": 0.40},
		"desc": "+110 攻击, +25% 暴击, +40% 暴击效果"
	},
	"breaker": {
		"id": "breaker", "name": "破军", "category": "攻击", "cost": 2680,
		"color": Color(0.95, 0.22, 0.15),
		"builds_from": ["storm_blade"],
		"stats": {"ad": 180.0},
		"passive": "breaker",
		"desc": "+180 物理攻击；对生命低于50%的敌人伤害额外提升30%"
	},

	# 法术 Magic
	"vamp_book": {
		"id": "vamp_book", "name": "噬神之书", "category": "法术", "cost": 2090,
		"color": Color(0.82, 0.22, 0.55),
		"builds_from": ["spell_tome", "ruby_crystal"],
		"stats": {"ap": 180.0, "max_hp": 800.0, "cdr": 0.10, "spell_vamp": 0.25},
		"desc": "+180 法强, +800 生命, +10% 冷却, +25% 法术吸血"
	},
	"echo_staff": {
		"id": "echo_staff", "name": "回响之杖", "category": "法术", "cost": 2100,
		"color": Color(0.55, 0.45, 1.0),
		"builds_from": ["magic_wand", "spell_tome"],
		"stats": {"ap": 240.0, "move_speed": 0.45},
		"passive": "echo",
		"desc": "+240 法强, +0.45 移速；技能命中触发法术爆炸(冷却5秒)"
	},
	"scholar_hat": {
		"id": "scholar_hat", "name": "博学者之怒", "category": "法术", "cost": 2300,
		"color": Color(0.32, 0.72, 1.0),
		"builds_from": ["magic_wand"],
		"stats": {"ap": 240.0},
		"passive": "scholar",
		"desc": "+240 法强；法术攻击总值额外提升30%"
	},
	"void_staff": {
		"id": "void_staff", "name": "虚无法杖", "category": "法术", "cost": 2110,
		"color": Color(0.68, 0.35, 0.95),
		"builds_from": ["magic_wand", "ruby_crystal"],
		"stats": {"ap": 240.0, "max_hp": 500.0, "magic_pen_pct": 0.45},
		"desc": "+240 法强, +500 生命, +45% 法术穿透"
	},
	"moon_orb": {
		"id": "moon_orb", "name": "炽热支配者", "category": "法术", "cost": 1950,
		"color": Color(1.0, 0.85, 0.40),
		"builds_from": ["magic_wand", "mana_gem"],
		"stats": {"ap": 180.0, "max_mana": 400.0, "mana_regen": 8.0},
		"passive": "lifeline",
		"desc": "+180 法强, +400 法力；生命低于30%时自动解控并获得高额护盾(冷却90秒)"
	},

	# 防御 Defense
	"red_cape": {
		"id": "red_cape", "name": "红莲斗篷", "category": "防御", "cost": 1830,
		"color": Color(0.95, 0.38, 0.16),
		"builds_from": ["cloth_armor", "ruby_crystal"],
		"stats": {"armor": 220.0, "max_hp": 1000.0},
		"passive": "burn",
		"desc": "+220 护甲, +1000 生命；每秒灼烧周围敌人造成2%最大生命法伤"
	},
	"omen_armor": {
		"id": "omen_armor", "name": "不祥征兆", "category": "防御", "cost": 2180,
		"color": Color(0.32, 0.56, 0.82),
		"builds_from": ["cloth_armor", "ruby_crystal"],
		"stats": {"armor": 270.0, "max_hp": 1200.0},
		"passive": "omen",
		"desc": "+270 护甲, +1200 生命；受攻击时使攻击者减速30%并降低其攻速"
	},
	"witch_cloak": {
		"id": "witch_cloak", "name": "魔女斗篷", "category": "防御", "cost": 2080,
		"color": Color(0.55, 0.35, 0.88),
		"builds_from": ["magic_cloak", "ruby_crystal"],
		"stats": {"mr": 320.0, "max_hp": 1000.0},
		"passive": "magic_shield",
		"desc": "+320 法抗, +1000 生命；脱战后获得吸收法术伤害的护盾"
	},
	"thorns_armor": {
		"id": "thorns_armor", "name": "反伤刺甲", "category": "防御", "cost": 1910,
		"color": Color(0.75, 0.45, 0.25),
		"builds_from": ["cloth_armor", "iron_sword"],
		"stats": {"armor": 360.0, "ad": 40.0},
		"passive": "thorns",
		"desc": "+360 护甲, +40 攻击；受物理伤害时将25%反震给攻击者"
	},
	"immortal_mail": {
		"id": "immortal_mail", "name": "贤者的庇护", "category": "防御", "cost": 2100,
		"color": Color(0.98, 0.86, 0.38),
		"builds_from": ["cloth_armor", "magic_cloak"],
		"stats": {"armor": 140.0, "mr": 140.0},
		"passive": "revive",
		"desc": "+140 护甲, +140 法抗；阵亡2秒后原地复活并恢复50%生命（冷却120秒）"
	},
}

const COMPONENT_ORDER: Array[String] = [
	"boots_basic", "iron_sword", "dagger", "vamp_scythe", "storm_blade",
	"spell_tome", "mana_gem", "magic_wand", "ruby_crystal", "cloth_armor", "magic_cloak",
]

const ITEM_ORDER: Array[String] = [
	"boots_as", "boots_resist", "boots_magic", "boots_cdr",
	"shadow_axe", "blood_blade", "doomsday", "master_sword", "endless_blade", "breaker",
	"vamp_book", "echo_staff", "scholar_hat", "void_staff", "moon_orb",
	"red_cape", "omen_armor", "witch_cloak", "thorns_armor", "immortal_mail",
]


static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {})


static func is_component(item_id: String) -> bool:
	var item: Dictionary = ITEMS.get(item_id, {})
	return int(item.get("tier", 3)) < 3


static func get_items_by_category(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if category == "散件":
		for id in COMPONENT_ORDER:
			result.append(ITEMS[id])
		return result
	for id in ITEM_ORDER:
		var item: Dictionary = ITEMS[id]
		if category == "全部" or item["category"] == category:
			result.append(item)
	return result
