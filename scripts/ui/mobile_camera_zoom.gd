extends Node
## Phones only: the world is shown a little closer, since a phone screen is
## small. Every frame the current Camera2D, if its zoom is the game's normal
## 1.0 (or the zoom this node last gave it), gets `zoom` instead. Cameras the
## story zooms on purpose, such as the Iskra board meeting, keep their own
## zoom. Each world's Camera2D clamps to its limits with the new zoom, so the
## view does not go past the map's edges. The HUD, dialogue and touch
## controls are CanvasLayers and are not zoomed. Ship battles draw their own
## view without a Camera2D and are not zoomed either.
##
## A two-finger pinch, while no touch button is held, changes the zoom
## between MIN_ZOOM and MAX_ZOOM for the rest of the session.
##
## Main adds it on the mobile feature tag, or with `-- --mobile-zoom`.
## The touch button size is TouchControls.SCALE.

## The phone zoom. Change it here.
const ZOOM := 1.25
const MIN_ZOOM := 1.0
const MAX_ZOOM := 1.6

## The world zoom in use: 1.0 on a desktop, `zoom` while this node runs.
## Story camera moves that return to the normal view tween to this, so the
## view does not jump at the end.
static var normal := 1.0

var zoom := ZOOM:
	set(value):
		zoom = value
		if is_inside_tree():
			normal = value
var _applied := Vector2.ZERO

static func wanted() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--mobile-zoom")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	normal = zoom

func _exit_tree() -> void:
	normal = 1.0

func _process(_delta: float) -> void:
	apply()

## Gives the current camera the phone zoom; true when it changed it.
func apply() -> bool:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return false
	var target := Vector2.ONE * zoom
	if camera.zoom == target:
		return false
	if camera.zoom != Vector2.ONE and camera.zoom != _applied:
		return false
	camera.zoom = target
	_applied = target
	return true

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMagnifyGesture:
		return
	var touch := get_tree().get_first_node_in_group("touch_controls")
	if touch != null and touch.has_method("fingers_busy") and touch.fingers_busy():
		return
	zoom = clampf(zoom * (event as InputEventMagnifyGesture).factor, MIN_ZOOM, MAX_ZOOM)
	apply()
	get_viewport().set_input_as_handled()
