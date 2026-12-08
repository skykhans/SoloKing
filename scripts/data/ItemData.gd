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

	# 打野 Jungle
	"jungle_axe": {
		"id": "jungle_axe", "name": "巨人之握", "category": "打野", "cost": 2080,
		"color": Color(0.86, 0.36, 0.18),
		"builds_from": ["ruby_crystal", "cloth_armor"],
		"stats": {"max_hp": 1100.0, "cdr": 0.10, "move_speed": 0.45},
		"passive": "jungle_burn",
		"desc": "+1100 生命, +10% 冷却, +0.45 移速；对野怪伤害+40%且打野经验+30%；击杀野怪可叠加生命(最高15层)"
	},
	"jungle_blade": {
		"id": "jungle_blade", "name": "追击刀锋", "category": "打野", "cost": 2120,
		"color": Color(0.96, 0.28, 0.24),
		"builds_from": ["iron_sword", "dagger"],
		"stats": {"ad": 75.0, "attack_speed": 0.30, "cdr": 0.10, "move_speed": 0.45},
		"passive": "jungle_atk",
		"desc": "+75 攻击, +30% 攻速, +10% 冷却, +0.45 移速；对野怪伤害+40%、打野经验+30%并击杀叠攻"
	},
	"jungle_staff": {
		"id": "jungle_staff", "name": "符文大剑", "category": "打野", "cost": 2120,
		"color": Color(0.32, 0.68, 1.0),
		"builds_from": ["spell_tome", "mana_gem"],
		"stats": {"ap": 140.0, "max_mana": 400.0, "cdr": 0.10, "move_speed": 0.45},
		"passive": "jungle_ap",
		"desc": "+140 法强, +400 法力, +10% 冷却；对野怪伤害+40%、打野经验+30%且施法强化普攻附魔伤"
	},

	# 游走 Support
	"support_gem": {
		"id": "support_gem", "name": "极影", "category": "游走", "cost": 1820,
		"color": Color(0.28, 0.90, 0.72),
		"builds_from": ["ruby_crystal", "dagger"],
		"stats": {"max_hp": 900.0, "move_speed": 0.55, "cdr": 0.10},
		"passive": "support_aura",
		"desc": "游击：周围有友军不抢兵线经济并额外获金币；光环：自身与周围友军+25%攻速与+10%冷却"
	},
	"support_shield": {
		"id": "support_shield", "name": "救赎之翼", "category": "游走", "cost": 1880,
		"color": Color(1.0, 0.85, 0.38),
		"builds_from": ["ruby_crystal", "cloth_armor"],
		"stats": {"max_hp": 1100.0, "armor": 120.0, "move_speed": 0.55},
		"passive": "support_roam",
		"active": "rescue_shield", "active_cd": 60.0,
		"desc": "游击不抢线；【主动·救援(Z)】：立即为自身及附近友方英雄提供高额护盾与30%加速(冷却60秒)"
	},
	"support_wolf": {
		"id": "support_wolf", "name": "奔狼纹章", "category": "游走", "cost": 1880,
		"color": Color(0.75, 0.52, 1.0),
		"builds_from": ["ruby_crystal"],
		"stats": {"max_hp": 950.0, "move_speed": 0.65, "cdr": 0.10},
		"passive": "support_roam",
		"active": "wolf_rush", "active_cd": 60.0,
		"desc": "游击不抢线；【主动·奔腾(Z)】：全队附近友军3秒内逐渐提升最高55%移速强开团(冷却60秒)"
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
	"anti_heal_blade": {
		"id": "anti_heal_blade", "name": "制裁之刃", "category": "攻击", "cost": 1860,
		"color": Color(0.95, 0.24, 0.38),
		"builds_from": ["vamp_scythe", "iron_sword"],
		"stats": {"ad": 100.0, "attack_speed": 0.15, "life_steal": 0.15},
		"passive": "grievous",
		"desc": "+100 攻击, +15% 攻速, +15% 吸血；【重伤】：命中目标使其生命回复效果降低45%，持续3秒"
	},
	"dawn_bow": {
		"id": "dawn_bow", "name": "破晓", "category": "攻击", "cost": 3250,
		"color": Color(1.0, 0.84, 0.30),
		"builds_from": ["dagger", "storm_blade"],
		"stats": {"ad": 50.0, "attack_speed": 0.35, "crit_chance": 0.15, "armor_pen_pct": 0.40},
		"desc": "+50 攻击, +35% 攻速, +15% 暴击；【破甲】：获得40%物理护甲穿透（克制高护甲前排）"
	},

	# 法术 Magic
	"vamp_book": {
		"id": "vamp_book", "name": "噬神之书", "category": "法术", "cost": 2090,
		"color": Color(0.82, 0.22, 0.55),
		"builds_from": ["spell_tome", "ruby_crystal"],
		"stats": {"ap": 150.0, "max_hp": 800.0, "cdr": 0.10, "spell_vamp": 0.25},
		"desc": "+150 法强, +800 生命, +10% 冷却, +25% 法术吸血"
	},
	"echo_staff": {
		"id": "echo_staff", "name": "回响之杖", "category": "法术", "cost": 2100,
		"color": Color(0.55, 0.45, 1.0),
		"builds_from": ["magic_wand", "spell_tome"],
		"stats": {"ap": 200.0, "move_speed": 0.45},
		"passive": "echo",
		"desc": "+200 法强, +0.45 移速；技能命中触发法术爆炸(冷却5秒)"
	},
	"scholar_hat": {
		"id": "scholar_hat", "name": "博学者之怒", "category": "法术", "cost": 2300,
		"color": Color(0.32, 0.72, 1.0),
		"builds_from": ["magic_wand"],
		"stats": {"ap": 210.0},
		"passive": "scholar",
		"desc": "+210 法强；法术攻击总值额外提升30%"
	},
	"void_staff": {
		"id": "void_staff", "name": "虚无法杖", "category": "法术", "cost": 2110,
		"color": Color(0.68, 0.35, 0.95),
		"builds_from": ["magic_wand", "ruby_crystal"],
		"stats": {"ap": 200.0, "max_hp": 500.0, "magic_pen_pct": 0.45},
		"desc": "+200 法强, +500 生命, +45% 法术穿透"
	},
	"moon_orb": {
		"id": "moon_orb", "name": "炽热支配者", "category": "法术", "cost": 1950,
		"color": Color(1.0, 0.85, 0.40),
		"builds_from": ["magic_wand", "mana_gem"],
		"stats": {"ap": 150.0, "max_mana": 400.0, "mana_regen": 8.0},
		"passive": "lifeline",
		"desc": "+150 法强, +400 法力；生命低于30%时自动解控并获得护盾(冷却90秒)"
	},
	"anti_heal_book": {
		"id": "anti_heal_book", "name": "梦魇之牙", "category": "法术", "cost": 2050,
		"color": Color(0.84, 0.32, 0.96),
		"builds_from": ["magic_wand", "spell_tome"],
		"stats": {"ap": 210.0, "cdr": 0.08, "move_speed": 0.35},
		"passive": "grievous",
		"desc": "+210 法强, +8% 冷却, +0.35 移速；【重伤】：技能命中降低目标45%生命回复，持续3秒"
	},
	"golden_orb": {
		"id": "golden_orb", "name": "辉月", "category": "法术", "cost": 1990,
		"color": Color(1.0, 0.90, 0.45),
		"builds_from": ["magic_wand"],
		"stats": {"ap": 160.0, "cdr": 0.10},
		"active": "stasis_gold", "active_cd": 90.0,
		"desc": "+160 法强, +10% 冷却；【主动·月之守护(Z)】：免疫一切伤害与控制1.5秒（冷却90秒）"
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
	"sky_dome": {
		"id": "sky_dome", "name": "纯净苍穹", "category": "防御", "cost": 2120,
		"color": Color(0.42, 0.88, 1.0),
		"builds_from": ["iron_sword", "ruby_crystal"],
		"stats": {"ad": 90.0, "max_hp": 500.0, "cdr": 0.10},
		"active": "sky_shield", "active_cd": 90.0,
		"desc": "+90 攻击, +500 生命, +10% 冷却；【主动·驱散(Z)】：可在被控时开启，3秒内减伤35%"
	},
}

const COMPONENT_ORDER: Array[String] = [
	"boots_basic", "iron_sword", "dagger", "vamp_scythe", "storm_blade",
	"spell_tome", "mana_gem", "magic_wand", "ruby_crystal", "cloth_armor", "magic_cloak",
]

const ITEM_ORDER: Array[String] = [
	"boots_as", "boots_resist", "boots_magic", "boots_cdr",
	"jungle_axe", "jungle_blade", "jungle_staff",
	"support_gem", "support_shield", "support_wolf",
	"shadow_axe", "blood_blade", "doomsday", "master_sword", "endless_blade", "breaker", "anti_heal_blade", "dawn_bow",
	"vamp_book", "echo_staff", "scholar_hat", "void_staff", "moon_orb", "anti_heal_book", "golden_orb",
	"red_cape", "omen_armor", "witch_cloak", "thorns_armor", "immortal_mail", "sky_dome",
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
