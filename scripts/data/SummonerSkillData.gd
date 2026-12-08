class_name SummonerSkillData
extends RefCounted

const ORDER: Array[String] = ["flash", "execute", "heal", "smite", "purify", "frenzy"]

const SKILLS: Dictionary = {
	"flash": {
		"id": "flash", "name": "闪现", "cd": 60.0,
		"color": Color(1.0, 0.86, 0.30),
		"desc": "向指定方向瞬间移动一段距离，可穿越墙体与地形。"
	},
	"execute": {
		"id": "execute", "name": "终结", "cd": 45.0,
		"color": Color(0.95, 0.28, 0.22),
		"desc": "立即对身边敌方英雄造成其已损生命值16%的真实伤害。"
	},
	"heal": {
		"id": "heal", "name": "治疗术", "cd": 60.0,
		"color": Color(0.28, 0.92, 0.48),
		"desc": "回复自身与附近友方英雄15%生命值，并提升30%移速持续2秒。"
	},
	"smite": {
		"id": "smite", "name": "惩击", "cd": 25.0,
		"color": Color(0.95, 0.62, 0.20),
		"desc": "对附近野怪或小兵造成高额真实伤害并眩晕；也可对敌方英雄造成真实伤害与减速。"
	},
	"purify": {
		"id": "purify", "name": "净化", "cd": 60.0,
		"color": Color(0.45, 0.92, 0.98),
		"desc": "立即解除自身所有负面与控制效果，并获得1.5秒免控。"
	},
	"frenzy": {
		"id": "frenzy", "name": "狂暴", "cd": 45.0,
		"color": Color(0.88, 0.18, 0.35),
		"desc": "7秒内增加10%伤害、25%韧性与30%物理/法术吸血。"
	},
}


static func get_skill(skill_id: String) -> Dictionary:
	return SKILLS.get(skill_id, SKILLS["flash"])
