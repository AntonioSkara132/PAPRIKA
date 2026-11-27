extends "res://tests/ledomat_play.gd"

## Offscreen screenshots of Ledomat into $CLAUDE_JOB_DIR/tmp. Needs an isolated
## XDG_DATA_HOME like the play entry.
func _run() -> void:
	await super._run()
	if game == null: return
	for i in 4: await get_tree().physics_frame
	var world := game.world as LedomatWorld
	var ui: GameUI = game.game_ui
	await capture("arrival_scene")
	ui.cancel_scene()
	world.set_flag("arrived")
	await capture("street")
	world.donat.place(world.marker("captain_post") + Vector2(-20, 6))
	await capture("quay")
	world.set_flag("inn_asked")
	world.set_flag("deal")
	world._sync_story()
	world.donat.place(world.marker("ramp_foot"))
	await capture("night_ice")
	world.donat.place(world.marker("huts"))
	for i in 3: await get_tree().physics_frame
	await capture("ambush_scene")
	ui._scene_finished = Callable()
	ui.cancel_scene()
	world._start_fight()
	for i in 200: await get_tree().physics_frame
	await capture("fight")
	for i in 260: await get_tree().physics_frame
	await capture("fight_later")
	get_tree().quit()

func capture(id: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var output := OS.get_environment("CLAUDE_JOB_DIR").path_join("tmp")
	get_viewport().get_texture().get_image().save_png(output.path_join("ledomat_" + id + ".png"))
