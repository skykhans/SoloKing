class_name HeroData
extends RefCounted

const HERO_ORDER: Array[String] = ["liubei", "guanyu", "machao", "zhangfei", "zhugeliang", "huangzhong", "daqiao"]

const HEROES: Dictionary = {
	"liubei": {
		"id": "liubei",
		"name": "刘备",
		"title": "仁德蜀主",
		"role": "战士 / 打野",
		"lane_hint": "打野 / 对抗路",
		"quote": "惟贤惟德，能服于人！",
		"weapon": "双股剑·仁王矢",
		"resource_type": "mana",
		"resource_name": "法力",
		"color": Color(0.92, 0.72, 0.22),
		"accent": Color(0.85, 0.22, 0.20),
		"stats": {
			"max_hp": 3320.0, "hp_growth": 270.0,
			"max_mana": 450.0, "mana_growth": 35.0,
			"hp_regen": 10.0, "mana_regen": 5.5,
			"ad": 172.0, "ad_growth": 14.0,
			"ap": 0.0, "ap_growth": 0.0,
			"armor": 108.0, "armor_growth": 18.0,
			"mr": 60.0, "mr_growth": 9.0,
			"attack_speed": 1.0, "as_growth": 0.03,
			"attack_range": 4.8,
			"move_speed": 6.4,
		},
		"ratings": {"attack": 8, "survival": 7, "skill": 6, "difficulty": 4},
		"recommended_items": ["boots_as", "shadow_axe", "blood_blade", "doomsday", "master_sword", "immortal_mail"],
		"default_lane": "JUNGLE",
		"passive": {
			"name": "强化霰弹",
			"desc": "双股剑普攻发射4道扇形剑气弹，贴脸可全额命中；每次命中敌方叠加物理穿透与护甲，最多12层。"
		},
		"skills": [
			{
				"key": "Q", "name": "双重射击", "short": "双射",
				"cd": [7.5, 7.0, 6.5, 6.0, 5.5, 5.0], "cost": 50.0, "range": 5.5,
				"indicator": "self",
				"desc": "提高35%移速持续1.5秒，并强化下一次普攻，瞬间连续射出两轮扇形剑气。"
			},
			{
				"key": "E", "name": "身先士卒", "short": "冲锋",
				"cd": [8.5, 8.0, 7.5, 7.0, 6.5, 6.0], "cost": 60.0, "range": 6.5,
				"indicator": "arrow", "radius": 1.6,
				"desc": "持双剑向前猛冲，对沿途敌人造成物理伤害并击退眩晕0.6秒；命中敌方英雄减少2秒冷却。"
			},
			{
				"key": "R", "name": "以德服人", "short": "护盾",
				"cd": [34.0, 30.0, 26.0], "cost": 100.0, "range": 5.0,
				"indicator": "self",
				"desc": "立即解除自身控制并获得高额护盾（持续6秒），护盾期间霸体免控且提升攻击力，对英雄造成伤害的50%转化为护盾。"
			},
		]
	},
	"guanyu": {
		"id": "guanyu",
		"name": "关羽",
		"title": "武圣忠义",
		"role": "战士 / 游走",
		"lane_hint": "对抗路",
		"quote": "青龙偃月，义薄云天！",
		"weapon": "青龙偃月刀·赤兔",
		"resource_type": "mana",
		"resource_name": "法力",
		"color": Color(0.18, 0.78, 0.42),
		"accent": Color(0.86, 0.24, 0.18),
		"stats": {
			"max_hp": 3480.0, "hp_growth": 310.0,
			"max_mana": 430.0, "mana_growth": 30.0,
			"hp_regen": 12.0, "mana_regen": 5.0,
			"ad": 178.0, "ad_growth": 15.0,
			"ap": 0.0, "ap_growth": 0.0,
			"armor": 118.0, "armor_growth": 20.0,
			"mr": 64.0, "mr_growth": 10.0,
			"attack_speed": 0.92, "as_growth": 0.025,
			"attack_range": 3.2,
			"move_speed": 6.7,
		},
		"ratings": {"attack": 8, "survival": 8, "skill": 7, "difficulty": 7},
		"recommended_items": ["boots_resist", "shadow_axe", "red_cape", "omen_armor", "breaker", "immortal_mail"],
		"default_lane": "TOP",
		"passive": {
			"name": "一骑当千",
			"desc": "持续移动积累冲锋能量，满100点进入【冲锋姿态】（移速+20%），普攻变为向前突劈并击退敌人，附带最大生命值百分比物理伤害。"
		},
		"skills": [
			{
				"key": "Q", "name": "单刀赴会", "short": "单刀",
				"cd": [7.5, 7.0, 6.5, 6.0, 5.5, 5.0], "cost": 55.0, "range": 7.5,
				"indicator": "arrow", "radius": 2.1,
				"desc": "普通：旋转青龙刀斩击周围敌人。冲锋姿态：策马前劈并斩出青龙刀气波，造成巨额伤害与击退。"
			},
			{
				"key": "E", "name": "青龙偃月", "short": "解控",
				"cd": [11.0, 10.4, 9.8, 9.2, 8.6, 8.0], "cost": 60.0, "range": 6.0,
				"indicator": "circle", "radius": 2.8,
				"desc": "立即解除自身控制与减速；冲锋姿态下向前跃起践踏落点，击退并眩晕范围内敌人。"
			},
			{
				"key": "R", "name": "刀锋铁骑", "short": "铁骑",
				"cd": [38.0, 34.0, 30.0], "cost": 100.0, "range": 9.5,
				"indicator": "arrow", "radius": 3.4,
				"desc": "激发武圣潜能10秒，冲锋蓄力速度翻倍；冲锋姿态施放会召唤赤兔幻影并驾齐驱，大范围撞飞前方所有敌人。"
			},
		]
	},
	"machao": {
		"id": "machao",
		"name": "马超",
		"title": "锦衣神威",
		"role": "刺客 / 战士",
		"lane_hint": "对抗路 / 打野",
		"quote": "银枪所指，所向披靡！",
		"weapon": "冷晖银枪",
		"resource_type": "mana",
		"resource_name": "法力",
		"color": Color(0.38, 0.85, 0.98),
		"accent": Color(0.92, 0.96, 1.0),
		"stats": {
			"max_hp": 3180.0, "hp_growth": 255.0,
			"max_mana": 440.0, "mana_growth": 32.0,
			"hp_regen": 10.0, "mana_regen": 6.0,
			"ad": 176.0, "ad_growth": 15.5,
			"ap": 0.0, "ap_growth": 0.0,
			"armor": 96.0, "armor_growth": 16.0,
			"mr": 58.0, "mr_growth": 9.0,
			"attack_speed": 1.05, "as_growth": 0.035,
			"attack_range": 3.0,
			"move_speed": 6.8,
		},
		"ratings": {"attack": 9, "survival": 5, "skill": 8, "difficulty": 8},
		"recommended_items": ["boots_cdr", "shadow_axe", "master_sword", "blood_blade", "breaker", "omen_armor"],
		"default_lane": "TOP",
		"passive": {
			"name": "魔影突袭",
			"desc": "施放技能会在战场插下冷晖枪；拾取银枪后获得高额移速爆发，且下次普攻化为超远距离【雷霆突刺】，伤害随当前移速大幅提升并回复生命！"
		},
		"skills": [
			{
				"key": "Q", "name": "萧索之刃", "short": "投枪",
				"cd": [6.5, 6.2, 5.9, 5.6, 5.3, 5.0], "cost": 45.0, "range": 10.5,
				"indicator": "arrow", "radius": 1.2,
				"desc": "向指定方向掷出一柄冷晖枪，刺伤路径首个敌人并在终点插枪（若击杀目标则会穿透飞行至最远端）。"
			},
			{
				"key": "E", "name": "日落孤枪", "short": "落枪",
				"cd": [7.0, 6.6, 6.2, 5.8, 5.4, 5.0], "cost": 45.0, "range": 9.5,
				"indicator": "circle", "radius": 2.4,
				"desc": "召唤冷晖枪从天而降轰击目标区域，短暂延迟后造成范围物理伤害与30%减速，并在中心留下一柄银枪。"
			},
			{
				"key": "R", "name": "万晖齐发", "short": "收枪",
				"cd": [30.0, 26.0, 22.0], "cost": 80.0, "range": 12.0,
				"indicator": "self",
				"desc": "开启神威状态10秒并获得4次收枪充能；期间每次按R会将最近一柄冷晖枪吸回手中，穿透沿途敌人并立即触发突刺。"
			},
		]
	},
	"zhangfei": {
		"id": "zhangfei",
		"name": "张飞",
		"title": "万夫莫敌",
		"role": "坦克 / 辅助",
		"lane_hint": "辅助 / 对抗路",
		"quote": "燕人张翼德在此，谁敢一战！",
		"weapon": "丈八蛇矛",
		"resource_type": "rage",
		"resource_name": "狂意",
		"color": Color(0.95, 0.42, 0.18),
		"accent": Color(0.45, 0.14, 0.12),
		"stats": {
			"max_hp": 3760.0, "hp_growth": 360.0,
			"max_mana": 100.0, "mana_growth": 0.0,
			"hp_regen": 14.0, "mana_regen": 0.0,
			"ad": 158.0, "ad_growth": 11.5,
			"ap": 0.0, "ap_growth": 0.0,
			"armor": 135.0, "armor_growth": 23.0,
			"mr": 72.0, "mr_growth": 12.0,
			"attack_speed": 0.90, "as_growth": 0.02,
			"attack_range": 2.9,
			"move_speed": 6.2,
		},
		"ratings": {"attack": 5, "survival": 10, "skill": 7, "difficulty": 4},
		"recommended_items": ["boots_resist", "red_cape", "omen_armor", "witch_cloak", "thorns_armor", "immortal_mail"],
		"default_lane": "BOT",
		"passive": {
			"name": "黑暗潜能",
			"desc": "使用【狂意】而非蓝量（普攻与技能命中积攒狂意）。化身狂兽期间技能全面强化，普攻附带范围减速与额外伤害。"
		},
		"skills": [
			{
				"key": "Q", "name": "画地为牢", "short": "横扫",
				"cd": [6.0, 5.7, 5.4, 5.1, 4.8, 4.5], "cost": 0.0, "range": 4.2,
				"indicator": "circle", "radius": 4.0,
				"desc": "人形态：挥动蛇矛横扫周围敌人并击退，命中积攒狂意。狂兽形态：重拳砸地引发震荡波造成高额伤害与减速。"
			},
			{
				"key": "E", "name": "守护机关", "short": "跳盾",
				"cd": [9.5, 9.0, 8.5, 8.0, 7.5, 7.0], "cost": 0.0, "range": 7.5,
				"indicator": "circle", "radius": 3.4,
				"desc": "人形态：跃向指定区域，为自己和附近友方英雄施加厚重护盾。狂兽形态：跃起猛砸落点造成范围爆发伤害与减速。"
			},
			{
				"key": "R", "name": "狂兽血性", "short": "变身",
				"cd": [28.0, 25.0, 22.0], "cost": 100.0, "range": 10.5,
				"indicator": "arrow", "radius": 3.2,
				"desc": "狂意达到100点可释放：向正前方发出怒吼，震退并眩晕路径敌人1.5秒，自身获得40%最大生命值护盾并变身狂兽15秒！"
			},
		]
	},
	"zhugeliang": {
		"id": "zhugeliang",
		"name": "诸葛亮",
		"title": "绝代智谋",
		"role": "法师 / 收割",
		"lane_hint": "中路",
		"quote": "运筹帷幄之中，决胜千里之外！",
		"weapon": "白羽扇·八卦印",
		"resource_type": "mana",
		"resource_name": "法力",
		"color": Color(0.32, 0.68, 1.0),
		"accent": Color(0.95, 0.85, 0.45),
		"stats": {
			"max_hp": 2980.0, "hp_growth": 225.0,
			"max_mana": 560.0, "mana_growth": 48.0,
			"hp_regen": 8.5, "mana_regen": 7.5,
			"ad": 146.0, "ad_growth": 9.5,
			"ap": 60.0, "ap_growth": 15.0,
			"armor": 84.0, "armor_growth": 14.0,
			"mr": 58.0, "mr_growth": 8.0,
			"attack_speed": 0.95, "as_growth": 0.02,
			"attack_range": 6.6,
			"move_speed": 6.3,
		},
		"ratings": {"attack": 9, "survival": 4, "skill": 9, "difficulty": 6},
		"recommended_items": ["boots_magic", "vamp_book", "echo_staff", "scholar_hat", "void_staff", "moon_orb"],
		"default_lane": "MID",
		"passive": {
			"name": "策谋之印",
			"desc": "技能命中敌人叠加1层谋略印记，叠满5层召唤5颗环绕法球，自动依次追踪攻击附近敌方（优先英雄），造成高额法术伤害。"
		},
		"skills": [
			{
				"key": "Q", "name": "东风破袭", "short": "东风",
				"cd": [5.5, 5.2, 4.9, 4.6, 4.3, 4.0], "cost": 55.0, "range": 9.5,
				"indicator": "cone", "radius": 3.0,
				"desc": "向指定方向扇形挥出3道灵力法波，每道波均可独立造成法术伤害并叠加1层谋略印记。"
			},
			{
				"key": "E", "name": "时空穿梭", "short": "闪烁",
				"cd": [8.5, 7.8, 7.1, 6.4, 5.7, 5.0], "cost": 50.0, "range": 6.8,
				"indicator": "circle", "radius": 2.2,
				"desc": "瞬移至目标位置（最多储存3次充能！），并在起点与终点留下法力力场，造成法术伤害与强力减速。"
			},
			{
				"key": "R", "name": "元气弹", "short": "元气弹",
				"cd": [32.0, 28.0, 24.0], "cost": 100.0, "range": 12.5,
				"indicator": "lock", "radius": 2.0,
				"desc": "锁定一名敌方英雄蓄力1.25秒后发射追踪元气弹，附带目标已损生命值26%的法术斩杀伤害！若成功击败目标，立即触发5颗法球并返还80%冷却！"
			},
		]
	},

	"huangzhong": {
		"id": "huangzhong",
		"name": "黄忠",
		"title": "老当益壮",
		"role": "射手 / 发育路",
		"lane_hint": "下路 (发育路)",
		"quote": "烈士暮年，壮心不已！看老夫重炮破城！",
		"weapon": "神臂连弩·裂空炮",
		"resource_type": "mana",
		"resource_name": "法力",
		"color": Color(0.96, 0.56, 0.20),
		"accent": Color(1.0, 0.85, 0.30),
		"stats": {
			"max_hp": 2920.0, "hp_growth": 215.0,
			"max_mana": 420.0, "mana_growth": 30.0,
			"hp_regen": 8.5, "mana_regen": 5.5,
			"ad": 168.0, "ad_growth": 15.0,
			"ap": 0.0, "ap_growth": 0.0,
			"armor": 80.0, "armor_growth": 14.0,
			"mr": 55.0, "mr_growth": 8.0,
			"attack_speed": 1.05, "as_growth": 0.04,
			"attack_range": 7.8,
			"move_speed": 6.2,
		},
		"ratings": {"attack": 10, "survival": 4, "skill": 7, "difficulty": 4},
		"recommended_items": ["boots_as", "endless_blade", "blood_blade", "doomsday", "breaker", "immortal_mail"],
		"default_lane": "BOT",
		"passive": {
			"name": "炮手本能",
			"desc": "普攻命中叠加暴击率(+6%/层)与攻击力(+12/层)，最多5层；架起炮台后普攻变为超远重炮造成范围爆炸伤害。"
		},
		"skills": [
			{
				"key": "Q", "name": "追击潜能", "short": "追击",
				"cd": [9.0, 8.4, 7.8, 7.2, 6.6, 6.0], "cost": 50.0, "range": 5.5,
				"indicator": "self",
				"desc": "清除减速并在3秒内提升40%移速与60点攻击；若正在架炮则立即收炮并获得护盾。"
			},
			{
				"key": "E", "name": "警戒地雷", "short": "地雷",
				"cd": [8.0, 7.5, 7.0, 6.5, 6.0, 5.5], "cost": 60.0, "range": 9.0,
				"indicator": "circle", "radius": 2.4,
				"desc": "向目标点布置机关雷阵，短暂延时后引爆造成范围物理伤害、减速45%，并为自身提供护盾。"
			},
			{
				"key": "R", "name": "重装炮台", "short": "炮台",
				"cd": [22.0, 19.0, 16.0], "cost": 100.0, "range": 11.5,
				"indicator": "self", "radius": 11.5,
				"desc": "架起重装攻城炮台持续8秒：大幅提高双抗与攻击，射程延伸至11.5且普攻附带3.2米群体轰炸！"
			},
		]
	},

	"daqiao": {
		"id": "daqiao",
		"name": "大乔",
		"title": "沧海之曜",
		"role": "辅助 / 游走",
		"lane_hint": "游走 / 辅助",
		"quote": "守望着天空、大海和你的归途。",
		"weapon": "宿命青灯杖",
		"resource_type": "mana",
		"resource_name": "法力",
		"color": Color(0.28, 0.84, 0.88),
		"accent": Color(0.95, 0.86, 0.50),
		"stats": {
			"max_hp": 3280.0, "hp_growth": 255.0,
			"max_mana": 540.0, "mana_growth": 45.0,
			"hp_regen": 10.5, "mana_regen": 7.5,
			"ad": 142.0, "ad_growth": 9.0,
			"ap": 45.0, "ap_growth": 14.0,
			"armor": 98.0, "armor_growth": 16.0,
			"mr": 68.0, "mr_growth": 11.0,
			"attack_speed": 0.95, "as_growth": 0.02,
			"attack_range": 6.4,
			"move_speed": 6.5,
		},
		"ratings": {"attack": 5, "survival": 7, "skill": 9, "difficulty": 5},
		"recommended_items": ["boots_resist", "vamp_book", "omen_armor", "witch_cloak", "echo_staff", "immortal_mail"],
		"default_lane": "BOT",
		"passive": {
			"name": "川流不息",
			"desc": "每次释放技能自动为附近生命最低的友方英雄恢复生命，并持续提升附近队友12%移动速度。"
		},
		"skills": [
			{
				"key": "Q", "name": "鲤跃之潮", "short": "海潮",
				"cd": [7.0, 6.5, 6.0, 5.5, 5.0, 4.5], "cost": 55.0, "range": 9.5,
				"indicator": "arrow", "radius": 1.8,
				"desc": "召唤海潮涌向前方击退敌人并造成法术伤害，同时赋予沿途友军短暂加速。"
			},
			{
				"key": "E", "name": "绝断潮汐", "short": "法阵",
				"cd": [9.0, 8.4, 7.8, 7.2, 6.6, 6.0], "cost": 65.0, "range": 8.8,
				"indicator": "circle", "radius": 2.8,
				"desc": "在指定地点召唤潮汐法阵，造成爆发法术伤害并眩晕敌人0.8秒，同时为圈内友军套盾。"
			},
			{
				"key": "R", "name": "沧海之门", "short": "漩涡",
				"cd": [28.0, 24.0, 20.0], "cost": 100.0, "range": 9.0,
				"indicator": "circle", "radius": 4.6,
				"desc": "开启大海漩涡震伤并减速敌人，同时为大阵周围友方英雄提供高额护盾与45%攻速加成，并号召附近友军齐聚！"
			},
		]
	}
}


static func get_hero(hero_id: String) -> Dictionary:
	return HEROES.get(hero_id, HEROES["liubei"])


static func get_all_ids() -> Array[String]:
	return HERO_ORDER.duplicate()
