extends RefCounted

const ATLAS := preload("res://assets/art/battle-icons.res")
const EQUIPMENT_ATLAS := preload("res://assets/art/equipment-icons.res")
const CELL := 96
const ICON_IDS := [
	"attack", "minion", "tower", "liubei_q", "liubei_e",
	"liubei_r", "guanyu_q", "guanyu_e", "guanyu_r", "machao_q",
	"machao_e", "machao_r", "zhangfei_q", "zhangfei_e", "zhangfei_r",
	"zhugeliang_q", "zhugeliang_e", "zhugeliang_r", "huangzhong_q", "huangzhong_e",
	"huangzhong_r", "daqiao_q", "daqiao_e", "daqiao_r", "pouch",
	"shop", "scoreboard", "audio", "menu", "recall", "recovery", "flash",
	"execute", "heal", "smite", "purify", "frenzy", "boots", "blade", "tome", "shield",
]
const ITEM_IDS := [
	"boots_basic", "iron_sword", "dagger", "vamp_scythe", "storm_blade", "spell_tome",
	"mana_gem", "magic_wand", "ruby_crystal", "cloth_armor", "magic_cloak", "boots_as",
	"boots_resist", "boots_magic", "boots_cdr", "shadow_axe", "blood_blade", "doomsday",
	"master_sword", "endless_blade", "breaker", "vamp_book", "echo_staff", "scholar_hat",
	"void_staff", "moon_orb", "red_cape", "omen_armor", "witch_cloak", "thorns_armor",
	"immortal_mail",
]
const EQUIPMENT_ICONS := {
	"散件": "pouch", "移动": "boots", "打野": "jungle_blade", "游走": "support_gem",
	"攻击": "blade", "法术": "tome", "防御": "shield",
}

const CUSTOM_SPECS := {
	"jungle_axe": {"bg": Color("2a3a26"), "fg": Color("ff7a38"), "shape": "axe"},
	"jungle_blade": {"bg": Color("3b2421"), "fg": Color("ff583a"), "shape": "blade"},
	"jungle_staff": {"bg": Color("222d46"), "fg": Color("55b8ff"), "shape": "staff"},
	"support_gem": {"bg": Color("1f3b39"), "fg": Color("46e6b8"), "shape": "gem"},
	"support_shield": {"bg": Color("21353a"), "fg": Color("ffe168"), "shape": "shield"},
	"support_wolf": {"bg": Color("322a40"), "fg": Color("c78bff"), "shape": "wing"},
	"anti_heal_blade": {"bg": Color("3c1d24"), "fg": Color("ff4757"), "shape": "blade"},
	"anti_heal_book": {"bg": Color("361d3e"), "fg": Color("d55cff"), "shape": "book"},
	"dawn_bow": {"bg": Color("3b2f1c"), "fg": Color("ffd452"), "shape": "bow"},
	"golden_orb": {"bg": Color("443819"), "fg": Color("ffe978"), "shape": "orb"},
	"sky_dome": {"bg": Color("1c3547"), "fg": Color("72e8ff"), "shape": "dome"},
	"arcana": {"bg": Color("2b233b"), "fg": Color("b88cff"), "shape": "gem"},
	"career": {"bg": Color("2e2a1d"), "fg": Color("e6c180"), "shape": "crown"},
	"training": {"bg": Color("1b332c"), "fg": Color("72e6b0"), "shape": "target"},
	"codex": {"bg": Color("1e2d34"), "fg": Color("82d4e8"), "shape": "book"},
	"bigmap": {"bg": Color("1b2b28"), "fg": Color("f0dfad"), "shape": "map", "nobg": true},
	"portal": {"bg": Color("1c2e42"), "fg": Color("65d6ff"), "shape": "orb", "nobg": true},
	"cam_lock": {"bg": Color("1a3330"), "fg": Color("7ce8bd"), "shape": "cam_lock", "nobg": true},
	"cam_free": {"bg": Color("332b1a"), "fg": Color("ffd466"), "shape": "cam_free", "nobg": true},
	"gold": {"bg": Color("3a2f15"), "fg": Color("ffda4c"), "shape": "coin", "nobg": true},
	"stats": {"bg": Color("1f2c36"), "fg": Color("8cd8ff"), "shape": "bars", "nobg": true},
	"sig_attack": {"bg": Color("3d1f1d"), "fg": Color("ff6b57"), "shape": "blade", "nobg": true},
	"sig_retreat": {"bg": Color("3a3019"), "fg": Color("ffd84d"), "shape": "shield", "nobg": true},
	"sig_rally": {"bg": Color("19323f"), "fg": Color("61e0ff"), "shape": "flag", "nobg": true},
	"sig_dragon": {"bg": Color("2e1d3d"), "fg": Color("db8fff"), "shape": "crown", "nobg": true},
	"sig_danger": {"bg": Color("3d2919"), "fg": Color("ffa652"), "shape": "alert", "nobg": true},
	"chat": {"bg": Color("1a3330"), "fg": Color("80f0d8"), "shape": "chat", "nobg": true},
}

static var _textures: Dictionary[String, AtlasTexture] = {}


static func icon(id: String) -> AtlasTexture:
	if _textures.is_empty():
		_load_icons(ATLAS, ICON_IDS, 8)
		_load_icons(EQUIPMENT_ATLAS, ITEM_IDS, 6)
	if not _textures.has(id):
		_textures[id] = _build_custom_atlas(id)
	return _textures[id]


static func _build_custom_atlas(id: String) -> AtlasTexture:
	var spec: Dictionary = CUSTOM_SPECS.get(id, {"bg": Color("24322d"), "fg": Color("e6c180"), "shape": "orb"})
	var bg: Color = spec["bg"]
	var fg: Color = spec["fg"]
	var shape: String = spec["shape"]
	var nobg: bool = bool(spec.get("nobg", false))
	var img := Image.create(CELL, CELL, false, Image.FORMAT_RGBA8)
	var half := float(CELL) * 0.5
	for y in CELL:
		for x in CELL:
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r_box := maxf(absf(dx), absf(dy))
			var d := sqrt(dx * dx + dy * dy)
			if nobg:
				if _shape_hit(shape, dx, dy, d):
					img.set_pixel(x, y, fg.lightened(clampf(0.28 - d * 0.25, 0.0, 0.35)))
				else:
					var edge_hit := _shape_hit(shape, dx - 0.06, dy - 0.06, Vector2(dx - 0.06, dy - 0.06).length()) \
						or _shape_hit(shape, dx + 0.06, dy, Vector2(dx + 0.06, dy).length()) \
						or _shape_hit(shape, dx - 0.06, dy, Vector2(dx - 0.06, dy).length()) \
						or _shape_hit(shape, dx, dy + 0.06, Vector2(dx, dy + 0.06).length()) \
						or _shape_hit(shape, dx, dy - 0.06, Vector2(dx, dy - 0.06).length())
					img.set_pixel(x, y, Color(0.04, 0.06, 0.06, 0.92) if edge_hit else Color(0, 0, 0, 0))
				continue
			if r_box > 0.96:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			if r_box > 0.87:
				img.set_pixel(x, y, Color("d0ae75"))
				continue
			var glow := clampf(1.0 - d * 0.72, 0.0, 1.0)
			var px := bg.lerp(fg * 0.42, glow * 0.75)
			px.a = 1.0
			if _shape_hit(shape, dx, dy, d):
				px = fg.lightened(clampf(0.28 - d * 0.25, 0.0, 0.35))
			elif _shape_hit(shape, dx - 0.05, dy - 0.05, Vector2(dx - 0.05, dy - 0.05).length()):
				px = Color(0.06, 0.08, 0.08, 1.0)
			img.set_pixel(x, y, px)
	var tex := ImageTexture.create_from_image(img)
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(0, 0, CELL, CELL)
	at.filter_clip = true
	return at


static func _shape_hit(shape: String, dx: float, dy: float, d: float) -> bool:
	match shape:
		"orb":
			return d < 0.46 and (d > 0.31 or d < 0.22)
		"gem":
			return absf(dx) * 1.15 + absf(dy) * 0.85 < 0.56 and (absf(dx) > 0.14 or absf(dy) > 0.14)
		"shield", "dome":
			var in_s := absf(dx) < 0.48 and dy > -0.45 and dy < (0.55 - absf(dx) * 0.75)
			return in_s and (absf(dx) > 0.36 or dy < -0.30 or (absf(dx) < 0.10 and dy < 0.28))
		"blade", "axe":
			var diag := absf(dx + dy) < 0.16 and d < 0.58
			var hilt := absf(dx - dy) < 0.12 and absf(dx + dy - 0.35) < 0.22
			var edge := (shape == "axe" and dx < 0.08 and dy < 0.08 and d > 0.16 and d < 0.52)
			return diag or hilt or edge
		"staff":
			return (absf(dx) < 0.09 and dy > -0.25 and dy < 0.62) or Vector2(dx, dy + 0.30).length() < 0.24
		"bow":
			var arc := absf(Vector2(dx + 0.15, dy).length() - 0.46) < 0.09 and dx > -0.18
			var arr := absf(dy) < 0.07 and dx > -0.40 and dx < 0.54
			return arc or arr
		"book":
			return absf(dx) < 0.46 and absf(dy) < 0.42 and (absf(dx) > 0.06 or absf(dy) > 0.26)
		"wing":
			return absf(dx) + absf(dy * 0.7 + 0.1) < 0.58 and (dy < 0.12 or absf(dx) > 0.18)
		"crown":
			return dy > -0.35 and dy < 0.38 and (dy > 0.15 or absf(dx) > 0.30 or absf(dx) < 0.10)
		"target":
			return (d > 0.36 and d < 0.48) or (d > 0.16 and d < 0.26) or d < 0.09
		"map":
			return absf(dx) < 0.52 and absf(dy) < 0.44 and (absf(dx - dy) < 0.10 or absf(dx) > 0.40 or absf(dy) > 0.34)
		"cam_lock":
			var ring_l := d > 0.34 and d < 0.48 and (absf(dx) > 0.12 or absf(dy) > 0.12)
			return ring_l or d < 0.17
		"cam_free":
			var ring_f := d > 0.36 and d < 0.50 and absf(dx) > 0.14 and absf(dy) > 0.14
			var cross_f := (absf(dx) < 0.08 and absf(dy) > 0.18 and absf(dy) < 0.56) or (absf(dy) < 0.08 and absf(dx) > 0.18 and absf(dx) < 0.56)
			return ring_f or cross_f
		"coin":
			return d < 0.48 and (d > 0.34 or absf(dx) > 0.16 or absf(dy) > 0.16)
		"bars":
			var b1 := absf(dx + 0.30) < 0.10 and dy > 0.0 and dy < 0.45
			var b2 := absf(dx) < 0.10 and dy > -0.35 and dy < 0.45
			var b3 := absf(dx - 0.30) < 0.10 and dy > -0.15 and dy < 0.45
			return b1 or b2 or b3
		"flag":
			var pole := absf(dx + 0.24) < 0.08 and dy > -0.46 and dy < 0.52
			var pennant := dx > -0.20 and dy > -0.44 and dy < 0.10 and (dx + absf(dy + 0.17) * 1.4 < 0.56)
			return pole or pennant
		"alert":
			var ex := absf(dx) < 0.11 and dy > -0.46 and dy < 0.14
			var dot := absf(dx) < 0.12 and dy > 0.28 and dy < 0.48
			return ex or dot
		"chat":
			var bubble := absf(dx) < 0.46 and dy > -0.38 and dy < 0.24
			var tail := dx > -0.30 and dx < 0.02 and dy >= 0.22 and dy < (0.48 - (dx + 0.30))
			return bubble or tail
	return d < 0.38


static func _load_icons(atlas: Texture2D, ids: Array, columns: int) -> void:
	for index in ids.size():
		var texture := AtlasTexture.new()
		texture.atlas = atlas
		@warning_ignore("integer_division")
		texture.region = Rect2((index % columns) * CELL, (index / columns) * CELL, CELL, CELL)
		texture.filter_clip = true
		_textures[ids[index]] = texture
