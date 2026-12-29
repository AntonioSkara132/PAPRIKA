extends SceneTree
## Captures one 640x360 view of each world for the start screen background.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --fixed-fps 60 -s tools/title/capture_title_scenes.gd

const WORLDS := ["paprika", "brudet", "artichoke", "iskra", "smokva", "bavarin", "skamp", "ambar", "dijkhaven", "touch"]
const OUT := "res://assets/art/title/"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var main_script = load("res://scripts/main.gd")
	var gs = root.get_node("GameState")
	gs.start_new_game()
	for id: String in WORLDS:
		var w: Node = load(String(main_script.WORLD_SCRIPTS[id])).new()
		root.add_child(w)
		for i in 40:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		img.save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
		print("captured ", id)
		root.remove_child(w)
		w.queue_free()
		await process_frame
	quit()
