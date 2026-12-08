extends RefCounted

const ATLAS := preload("res://assets/art/battle-icons.res")
const CELL := 96
const COLUMNS := 8
const ICON_IDS := [
	"attack", "minion", "tower", "liubei_q", "liubei_e",
	"liubei_r", "guanyu_q", "guanyu_e", "guanyu_r", "machao_q",
	"machao_e", "machao_r", "zhangfei_q", "zhangfei_e", "zhangfei_r",
	"zhugeliang_q", "zhugeliang_e", "zhugeliang_r", "huangzhong_q", "huangzhong_e",
	"huangzhong_r", "daqiao_q", "daqiao_e", "daqiao_r", "pouch",
	"shop", "scoreboard", "audio", "menu", "recall", "recovery", "flash",
	"execute", "heal", "smite", "purify", "frenzy", "boots", "blade", "tome", "shield",
]
const EQUIPMENT_ICONS := {
	"散件": "pouch", "移动": "boots", "攻击": "blade", "法术": "tome", "防御": "shield",
}

static var _textures: Dictionary[String, AtlasTexture] = {}


static func icon(id: String) -> AtlasTexture:
	if _textures.is_empty():
		for index in ICON_IDS.size():
			var texture := AtlasTexture.new()
			texture.atlas = ATLAS
			@warning_ignore("integer_division")
			texture.region = Rect2((index % COLUMNS) * CELL, (index / COLUMNS) * CELL, CELL, CELL)
			texture.filter_clip = true
			_textures[ICON_IDS[index]] = texture
	return _textures[id]
