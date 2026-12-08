extends Node

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		call_deferred("_run")

func _run() -> void:
	GameState.audio_enabled = false
	GameState.bgm_enabled = false
	var prefix: String = OS.get_cmdline_user_args()[0]
	for mode in ["1v1", "5v5"]:
		GameState.selected_mode = mode
		get_tree().change_scene_to_file("res://scenes/BattleArena.tscn")
		await get_tree().scene_changed
		var arena = get_tree().current_scene
		arena.set_process(false)
		arena._cam_locked = false
		await _capture(arena, arena._player.position, prefix + "-" + mode + "-spawn")
		var focus := Vector3(-27.0, 0.0, -8.0) if mode == "5v5" else Vector3(-23.0, 0.0, 0.0)
		await _capture(arena, focus, prefix + "-" + mode + "-stone")
		print("TERRAIN ART OK: ", mode)
	get_tree().quit()

func _capture(arena, focus: Vector3, label: String) -> void:
	arena._cam_focus = focus
	arena._update_camera(0.0)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png("res://" + label + ".png")
	assert(error == OK)
