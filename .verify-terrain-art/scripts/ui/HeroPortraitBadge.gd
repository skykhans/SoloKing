class_name HeroPortraitBadge
extends Control

const PORTRAITS := preload("res://assets/art/hero-portraits.res")
const REINFORCEMENTS := preload("res://assets/art/reinforcement-portraits.res")
const FRAMES := {
	"liubei": Rect2(2, 59, 303, 585),
	"guanyu": Rect2(309, 59, 303, 585),
	"machao": Rect2(616, 59, 303, 585),
	"zhangfei": Rect2(924, 59, 303, 585),
	"zhugeliang": Rect2(1231, 59, 303, 585),
	"huangzhong": Rect2(2, 31, 539, 1040),
	"daqiao": Rect2(545, 31, 539, 1040),
}

var hero_id: String = "liubei"
var team: int = GameState.TEAM_BLUE
var show_border: bool = true


static func artwork(id: String) -> AtlasTexture:
	var portrait := AtlasTexture.new()
	portrait.atlas = REINFORCEMENTS if id == "huangzhong" or id == "daqiao" else PORTRAITS
	portrait.region = FRAMES.get(id, FRAMES["liubei"])
	portrait.filter_clip = true
	return portrait


static func headshot_rect(portrait: AtlasTexture) -> Rect2:
	var crop := portrait.region
	crop.position.y = 121.0 if portrait.atlas == PORTRAITS else 89.0
	crop.size.y = crop.size.x
	return crop


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(p_hero_id: String, p_team: int = GameState.TEAM_BLUE) -> void:
	hero_id = p_hero_id
	team = p_team
	queue_redraw()


func _draw() -> void:
	var side := minf(size.x, size.y)
	var rect := Rect2((size - Vector2.ONE * side) * 0.5, Vector2.ONE * side).grow(-1.0)
	var portrait := artwork(hero_id)
	draw_texture_rect_region(portrait.atlas, rect, headshot_rect(portrait), Color.WHITE, false, true)
	if show_border:
		var rim := Color("bda373") if team == GameState.TEAM_BLUE else Color("d96b60")
		draw_rect(rect, rim, false, 1.0)
