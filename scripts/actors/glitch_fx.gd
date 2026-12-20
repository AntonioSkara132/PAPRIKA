class_name GlitchFx
extends Node2D

## What glitching looks like. While a body phases (GlitchFx.phase) its sprite
## turns see-through and two copies, one cyan and one magenta, jitter a pixel
## or two to either side of it, as on a broken screen; now and then the sprite
## skips sideways. A dash leaves fading cyan copies behind (GlitchFx.afterimage).
## Used by the player (Evade, Combo), Donat (Dash, Evade, Combo) and anyone
## else who glitches later.
## Breecians glitch in Breecia's red and white instead (BREECIA, BREECIA_DASH;
## user, 2026-11-29: the cyan and magenta are the MC's): Gregorio, Bojko,
## KudOlgra and Olgra.

const CYAN := Color(0.35, 1.0, 1.0, 0.7)
const MAGENTA := Color(1.0, 0.3, 0.9, 0.7)
const RED := Color(1.0, 0.22, 0.18, 0.7)
const WHITE := Color(1.0, 0.96, 0.9, 0.7)
## The two jittering copies: the MC's (and Donat's), and the Breecians'.
const USUAL := [CYAN, MAGENTA]
const BREECIA := [RED, WHITE]
## The colour of a Breecian dash's afterimage.
const BREECIA_DASH := RED
const JITTER_SECONDS := 0.05

var _target: Sprite2D
var _ghosts: Array[Sprite2D] = []
var _left := 0.0
var _jitter := 0.0
var _rest := Vector2.ZERO
var _base_alpha := 1.0

## Makes `sprite` (a child of `body`) glitch for `seconds`. A new call on the
## same body restarts the effect instead of stacking a second one. `colors`
## are the two copies' colours (USUAL or BREECIA).
static func phase(body: Node2D, sprite: Sprite2D, seconds: float, colors: Array = USUAL) -> GlitchFx:
	if body == null or sprite == null:
		return null
	for child in body.get_children():
		# One that is already finishing is skipped: a new one starts beside it.
		if child is GlitchFx and not child.is_queued_for_deletion():
			(child as GlitchFx)._left = maxf((child as GlitchFx)._left, seconds)
			return child
	var fx := GlitchFx.new()
	fx.name = "GlitchFx"
	fx._target = sprite
	fx._left = seconds
	fx._rest = sprite.position
	fx._base_alpha = sprite.modulate.a
	body.add_child(fx)
	for color in colors:
		var ghost := Sprite2D.new()
		ghost.texture = sprite.texture
		ghost.centered = sprite.centered
		ghost.flip_h = sprite.flip_h
		ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ghost.position = sprite.position
		ghost.modulate = color
		ghost.z_index = 1
		body.add_child(ghost)
		fx._ghosts.append(ghost)
	sprite.modulate.a = 0.45
	return fx

## True while `body` is glitching.
static func active(body: Node2D) -> bool:
	if body == null:
		return false
	for child in body.get_children():
		if child is GlitchFx and not child.is_queued_for_deletion():
			return true
	return false

## A fading copy of `sprite` left where it is now, for a dash: cyan, or
## `color` (BREECIA_DASH for a Breecian).
static func afterimage(sprite: Sprite2D, color: Color = CYAN) -> void:
	if sprite == null or sprite.texture == null:
		return
	var holder := sprite.get_parent()
	var world := holder.get_parent() if holder != null else null
	if world == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.centered = sprite.centered
	ghost.flip_h = sprite.flip_h
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.global_position = sprite.global_position
	ghost.modulate = color
	ghost.z_index = (holder as CanvasItem).z_index - 1 if holder is CanvasItem else 0
	world.add_child(ghost)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.25)
	tween.tween_callback(ghost.queue_free)

func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_target):
		_finish()
		return
	_jitter -= delta
	if _jitter > 0.0:
		return
	_jitter = JITTER_SECONDS
	var skip := Vector2(randi_range(-1, 1) * 2, 0) if randf() < 0.25 else Vector2.ZERO
	_target.position = _rest + skip
	_target.modulate.a = 0.25 if randf() < 0.3 else 0.5
	for i in _ghosts.size():
		var side := -1.0 if i == 0 else 1.0
		_ghosts[i].texture = _target.texture
		_ghosts[i].position = _rest + Vector2(side * randi_range(1, 3), randi_range(-1, 1))
		_ghosts[i].visible = randf() < 0.85

func _finish() -> void:
	if is_instance_valid(_target):
		_target.position = _rest
		_target.modulate.a = _base_alpha
	for ghost in _ghosts:
		if is_instance_valid(ghost):
			ghost.queue_free()
	_ghosts.clear()
	queue_free()
