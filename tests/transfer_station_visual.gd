extends "res://tests/transfer_station_play.gd"

## Offscreen visual checks; requires isolated XDG_DATA_HOME like the play entry.
func _run() -> void:
	await super._run()
	if game == null: return
	var world := game.world as TransferStationWorld
	await get_tree().process_frame
	game.game_ui.cancel_scene()
	await capture("entry")
	world.move_player(world.marker("listen"))
	world.discover_at(world.marker("listen"))
	await capture("loft")
	world.set_flag("escort")
	world.set_flag("group_saved")
	world.set_flag("betrayal")
	world.apply_loaded_state()
	await capture("opto")
	world.set_flag("opto_signal")
	world.apply_loaded_state()
	world.start_pursuit()
	await get_tree().process_frame
	var battle := world.ship_battle as SevinaPursuit
	battle.enemy.position = battle.player.position + Vector2(160,-30)
	battle._follow_camera()
	await capture("pursuit")
	get_tree().quit()

func capture(id: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var output := OS.get_environment("CLAUDE_JOB_DIR").path_join("tmp")
	if OS.get_environment("CLAUDE_JOB_DIR").is_empty(): output = OS.get_environment("XDG_DATA_HOME")
	get_viewport().get_texture().get_image().save_png(output.path_join("transfer_"+id+".png"))
