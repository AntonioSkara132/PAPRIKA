extends Node
## The phone zoom: the world camera gets MobileCameraZoom.ZOOM, still clamps to
## the map's edges, leaves deliberate story zooms alone, and pinch stays in range.
## It also walks the zoom, and the pinch maximum, through every planet the game can switch to.

const MobileCameraZoomScript := preload("res://scripts/ui/mobile_camera_zoom.gd")
const PLANETS := ["paprika", "brudet", "station", "artichoke", "pomidor", "chvarak", "engineeria", "skoljka", "iskra", "otpornik", "rock", "smokva", "bavarin", "skamp", "ambar", "phoenix", "rock77", "transfer_station", "ledomat", "skrapa", "kalafat"]

var game: Node
var zoom: Node
var checks := 0
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var data_home := OS.get_environment("XDG_DATA_HOME")
	if data_home.is_empty() or not ProjectSettings.globalize_path(GameState.SAVE_PATH).begins_with(data_home + "/"):
		_check(false, "zoom tests require an isolated save directory")
		_finish()
		return
	_check(bool(ProjectSettings.get_setting("rendering/rendering_device/fallback_to_opengl3", false)), "phones without Vulkan fall back to OpenGL")
	_check(String(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile")) == "mobile", "phones use the Vulkan Mobile renderer")
	_check(String(ProjectSettings.get_setting("rendering/renderer/rendering_method")) == "gl_compatibility", "desktop keeps GL Compatibility")
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	zoom = game.get_node_or_null("MobileCameraZoom")
	if zoom == null:
		zoom = MobileCameraZoomScript.new()
		game.add_child(zoom)
	for frame in 3:
		await get_tree().process_frame
	var camera := get_viewport().get_camera_2d()
	_check(camera != null and camera.zoom == Vector2.ONE * MobileCameraZoomScript.ZOOM, "the Paprika camera is zoomed in")
	await _check_corners("paprika")
	camera.zoom = Vector2.ONE * 0.56
	for frame in 3:
		await get_tree().process_frame
	_check(camera.zoom == Vector2.ONE * 0.56, "a story zoom is left alone")
	camera.zoom = Vector2.ONE
	await get_tree().process_frame
	_check(camera.zoom == Vector2.ONE * MobileCameraZoomScript.ZOOM, "a camera set back to 1.0 is zoomed again")
	var pinch := InputEventMagnifyGesture.new()
	pinch.factor = 3.0
	zoom._unhandled_input(pinch)
	_check(is_equal_approx(get_viewport().get_camera_2d().zoom.x, MobileCameraZoomScript.MAX_ZOOM), "pinching out stops at MAX_ZOOM")
	pinch.factor = 0.1
	zoom._unhandled_input(pinch)
	_check(is_equal_approx(get_viewport().get_camera_2d().zoom.x, MobileCameraZoomScript.MIN_ZOOM), "pinching in stops at MIN_ZOOM")
	zoom.zoom = MobileCameraZoomScript.ZOOM
	for planet: String in PLANETS:
		if not game._switch_world(planet):
			_check(false, "%s loads" % planet)
			continue
		for frame in 4:
			await get_tree().process_frame
		var current := get_viewport().get_camera_2d()
		_check(current != null and current.zoom == Vector2.ONE * MobileCameraZoomScript.ZOOM, "%s: the world camera is zoomed in (%s)" % [planet, str(current.zoom) if current != null else "no camera"])
		await _check_corners(planet)
		zoom.zoom = MobileCameraZoomScript.MAX_ZOOM
		zoom.apply()
		await get_tree().process_frame
		_check(get_viewport().get_camera_2d().zoom == Vector2.ONE * MobileCameraZoomScript.MAX_ZOOM, "%s: pinching to MAX_ZOOM zooms the world camera" % planet)
		await _check_corners(planet + " at MAX_ZOOM")
		zoom.zoom = MobileCameraZoomScript.ZOOM
		zoom.apply()
	_finish()

## Puts the player in each corner of the camera's limits and checks the view
## stays inside them, so no space past the map edge shows.
func _check_corners(planet: String) -> void:
	var camera := get_viewport().get_camera_2d()
	var player: Node2D = game.world.player if game.world != null and "player" in game.world else null
	if camera == null or player == null:
		return
	var limits := Rect2(camera.limit_left, camera.limit_top, camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
	var view := get_viewport().get_visible_rect().size / camera.zoom
	if limits.size.x < view.x or limits.size.y < view.y:
		return
	var start := player.global_position
	for corner: Vector2 in [limits.position, limits.end, Vector2(limits.position.x, limits.end.y), Vector2(limits.end.x, limits.position.y)]:
		player.global_position = corner
		camera.force_update_scroll()
		var shown := Rect2(camera.get_screen_center_position() - view * 0.5, view)
		_check(limits.grow(1.0).encloses(shown), "%s: the zoomed view stays inside the camera limits at %s" % [planet, str(corner)])
	player.global_position = start
	await get_tree().process_frame

func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL " + description)

func _finish() -> void:
	print("Mobile zoom smoke: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
