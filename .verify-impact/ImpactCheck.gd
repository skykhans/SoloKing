extends Node

var passed := true

func _ready() -> void:
	call_deferred("run")

func verify(condition: bool, description: String) -> void:
	if not condition:
		passed = false
		push_error(description)

func impacts(arena: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for node in arena.get_children():
		if node is MeshInstance3D and node.material_override is ShaderMaterial and node.material_override.shader == SkillVFX._impact_shader:
			result.append(node)
	return result

func capture(name: String) -> void:
	await get_tree().create_timer(0.067).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	verify(image.save_png(ProjectSettings.globalize_path("res://%s.png" % name)) == OK, "Screenshot " + name)

func run() -> void:
	GameState.audio_enabled = false
	GameState.bgm_enabled = false
	GameState.selected_mode = "1v1"
	GameState.selected_hero_id = "zhangfei"
	get_tree().current_scene._on_start_battle()
	await get_tree().scene_changed
	var arena := get_tree().current_scene
	var player: HeroUnit = arena.get_player_hero()
	var enemy: HeroUnit = arena.get_all_heroes()[1]
	arena.set_process(false)
	player.set_process(false)
	enemy.set_process(false)
	player.global_position = Vector3(-2.5, 0.0, 0.0)
	enemy.global_position = Vector3(0.25, 0.0, 0.0)
	arena._cam_locked = false
	arena._cam_focus = Vector3.ZERO
	arena._update_camera(0.0)
	arena._hud._banner_panel.hide()
	player.crit_chance = 0.0
	var hp := enemy.hp
	verify(player.perform_basic_attack(enemy) and enemy.hp < hp, "Basic attack did not land")
	verify(impacts(arena).size() == 1, "Basic attack did not spawn an impact")
	await capture("basic")
	await get_tree().create_timer(0.25).timeout
	verify(impacts(arena).is_empty(), "Basic impact leaked")
	player.attack_cooldown = 0.0
	player.crit_chance = 1.0
	arena._hud._floating_texts.clear()
	verify(player.perform_basic_attack(enemy), "Critical attack failed")
	var active := impacts(arena)
	verify(active.size() == 1 and active[0].material_override.get_shader_parameter("critical"), "Critical shader flag missing")
	verify(arena._hud._floating_texts[-1]["text"].begins_with("暴击"), "Critical number missing")
	await capture("critical")
	await get_tree().create_timer(0.3).timeout
	verify(impacts(arena).is_empty(), "Critical impact leaked")
	enemy.global_position = Vector3(9.5, 0.0, 0.0)
	enemy.is_in_bush = true
	enemy.current_bush_idx = 999
	enemy.revealed_timer = 0.0
	arena._hud._floating_texts.clear()
	enemy.take_damage(player, 50.0, "physical")
	verify(impacts(arena).is_empty() and arena._hud._floating_texts.is_empty(), "Hidden enemy feedback leaked vision")
	print("CHECKED duel hit, crit and hidden enemy")

	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	await get_tree().scene_changed
	GameState.selected_mode = "5v5"
	GameState.selected_hero_id = "daqiao"
	get_tree().current_scene._on_start_battle()
	await get_tree().scene_changed
	arena = get_tree().current_scene
	player = arena.get_player_hero()
	arena.set_process(false)
	for hero: HeroUnit in arena.get_all_heroes():
		hero.set_process(false)
		if hero.team == GameState.TEAM_RED:
			enemy = hero
	player.global_position = Vector3(-4.0, 0.0, 0.0)
	enemy.global_position = Vector3(0.0, 0.0, 0.0)
	arena._cam_locked = false
	arena._cam_focus = Vector3.ZERO
	arena._update_camera(0.0)
	arena._hud._banner_panel.hide()
	player.skill_levels[1] = 1
	hp = enemy.hp
	verify(player.cast_skill(1, enemy.global_position) and enemy.hp < hp, "Magic skill did not land")
	active = impacts(arena)
	verify(active.size() == 1 and active[0].material_override.get_shader_parameter("magic"), "Magic shader flag missing")
	await capture("magic")
	await get_tree().create_timer(0.4).timeout
	arena._spawn_minion_wave()
	for minion: MinionUnit in arena.get_all_minions():
		minion.set_process(false)
		if minion.team == GameState.TEAM_RED:
			minion.global_position = Vector3(0.0, 0.0, -2.5)
			minion.take_damage(player, 40.0, "physical")
			break
	verify(impacts(arena).size() == 1, "Player hit on minion missing")
	await get_tree().create_timer(0.3).timeout
	for tower: TowerUnit in arena.get_all_towers():
		if tower.team == GameState.TEAM_RED and tower.tier == 1:
			tower.take_damage(player, 70.0, "true")
			break
	active = impacts(arena)
	verify(active.size() == 1 and is_equal_approx(active[0].position.y, 3.25), "Structure impact anchor wrong")
	await get_tree().create_timer(0.3).timeout
	verify(impacts(arena).is_empty(), "Final impact leaked")
	print("CHECKED 5v5 skill, minion and tower hits")
	print("IMPACT VERIFICATION ", "PASSED" if passed else "FAILED")
	get_tree().quit(0 if passed else 1)
