class_name OathSeal
extends Node2D

## The Oath Seal: a gold seal with Gregorio's face, from his Bottomless Pocket
## (GregorioSummitFighter.stamp_oath_seal). Stamped into the ground at
## someone's feet, it makes a red and white Ground Trap round them that does not
## run out: for as long as the seal is there they cannot move or act, and they
## glitch faintly in red and white. On the volcano top it holds Olgra; it
## breaks when the MC beats Gregorio (the scene calls release).
##
## hold(body) stops the body's physics step, where every fighter moves and
## fights, and puts it back on the spot it was held at every frame, so a push
## or a tween does not carry it off. It can still be hit. release() plays the
## seal breaking: its two halves fly apart, the trap fades, the body's physics
## step is turned back on and `released` is emitted.
## OathSeal.holds(body) tells whether any seal holds `body`.

signal released(body: Node2D)

const ART := "res://assets/art/phoenix/oath_seal.png"
## The trap's radius round the held body's feet.
const RADIUS := 20.0
## The seal lies this far in front of the feet, so the body does not hide it.
const SEAL_OFFSET := Vector2(0, 7)
## The seal drops from this height and lands after STAMP_SECONDS.
const STAMP_HEIGHT := 22.0
const STAMP_SECONDS := 0.22
const BREAK_SECONDS := 0.5
## How see-through the red and white copies of the held body are: faint.
const GHOST_ALPHA := 0.32
const JITTER_SECONDS := 0.07

var body: Node2D
var _at := Vector2.ZERO
var _physics_was := true
var _seal: Sprite2D
var _ghosts: Array[Sprite2D] = []
var _body_sprite: Sprite2D
var _jitter := 0.0
var _flicker := 0.0
var _breaking := 0.0
var _landed := false

## A new seal under `parent` that holds `target` at once.
static func stamp(parent: Node, target: Node2D) -> OathSeal:
	var seal := OathSeal.new()
	seal.name = "OathSeal"
	parent.add_child(seal)
	seal.hold(target)
	return seal

## True while any Oath Seal holds `target`.
static func holds(target: Node) -> bool:
	if target == null or not target.is_inside_tree():
		return false
	for node in target.get_tree().get_nodes_in_group("oath_seal"):
		if (node as OathSeal).holding() and (node as OathSeal).body == target:
			return true
	return false

func _ready() -> void:
	add_to_group("oath_seal")
	# After every actor's own physics step, as GroundGlitch's trap does.
	process_physics_priority = 100

## True while the seal holds someone and is not breaking.
func holding() -> bool:
	return is_instance_valid(body) and _breaking <= 0.0

## Stamps the seal at `target`'s feet and holds it there until release().
func hold(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	if holding():
		_free_body()
	body = target
	_at = target.global_position
	global_position = _at
	z_index = 60
	_physics_was = target.is_physics_processing()
	target.set_physics_process(false)
	if target is CharacterBody2D:
		(target as CharacterBody2D).velocity = Vector2.ZERO
	_make_ghosts()
	if _seal == null:
		_seal = Sprite2D.new()
		_seal.name = "Seal"
		_seal.texture = load(ART) as Texture2D
		_seal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_seal)
	# The seal drops onto the ground and the trap springs where it lands.
	_landed = false
	_seal.position = SEAL_OFFSET + Vector2(0, -STAMP_HEIGHT)
	_seal.modulate.a = 1.0
	var tween := _seal.create_tween()
	tween.tween_property(_seal, "position", SEAL_OFFSET, STAMP_SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _landed = true)
	queue_redraw()

## Breaks the seal: the halves fly apart, the trap fades and the body is free.
func release() -> void:
	if _breaking > 0.0:
		return
	var freed := body
	_free_body()
	_breaking = BREAK_SECONDS
	if _seal != null:
		_split_seal()
	released.emit(freed)

func _free_body() -> void:
	for ghost in _ghosts:
		if is_instance_valid(ghost):
			ghost.queue_free()
	_ghosts.clear()
	if is_instance_valid(body):
		body.set_physics_process(_physics_was)
	body = null
	_body_sprite = null

## The two halves of the seal, each a half of its picture, fly apart and fade.
func _split_seal() -> void:
	var texture := _seal.texture
	var half := texture.get_width() / 2.0
	for side in [-1, 1]:
		var piece := Sprite2D.new()
		piece.texture = texture
		piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		piece.region_enabled = true
		piece.region_rect = Rect2(0 if side < 0 else half, 0, half, texture.get_height())
		piece.position = _seal.position + Vector2(side * half * 0.5, 0)
		add_child(piece)
		var tween := piece.create_tween()
		tween.set_parallel(true)
		tween.tween_property(piece, "position", piece.position + Vector2(side * 12.0, 4.0), BREAK_SECONDS).set_ease(Tween.EASE_OUT)
		tween.tween_property(piece, "rotation", side * 0.9, BREAK_SECONDS)
		tween.tween_property(piece, "modulate:a", 0.0, BREAK_SECONDS).set_delay(BREAK_SECONDS * 0.4)
	_seal.queue_free()
	_seal = null

## Two faint copies of the held body's sprite, one red and one white, that
## jitter a pixel or two to either side of it.
func _make_ghosts() -> void:
	_body_sprite = body.get("_sprite") as Sprite2D if body.get("_sprite") is Sprite2D else null
	if _body_sprite == null:
		for child in body.get_children():
			if child is Sprite2D:
				_body_sprite = child
				break
	if _body_sprite == null:
		return
	for i in GlitchFx.BREECIA.size():
		var color: Color = GlitchFx.BREECIA[i]
		var ghost := Sprite2D.new()
		ghost.name = "OathGhost%d" % i
		ghost.texture = _body_sprite.texture
		ghost.centered = _body_sprite.centered
		ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ghost.position = _body_sprite.position
		ghost.modulate = Color(color, GHOST_ALPHA)
		ghost.z_index = 1
		body.add_child(ghost)
		_ghosts.append(ghost)

func _physics_process(_delta: float) -> void:
	_keep_in_place()

func _process(delta: float) -> void:
	if _breaking > 0.0:
		_breaking -= delta
		modulate.a = clampf(_breaking / BREAK_SECONDS, 0.0, 1.0)
		if _breaking <= 0.0:
			queue_free()
		queue_redraw()
		return
	if body != null and not is_instance_valid(body):
		# The held body was freed: nothing left to hold.
		body = null
		_ghosts.clear()
		release()
		return
	_keep_in_place()
	_jitter -= delta
	if _jitter <= 0.0:
		_jitter = JITTER_SECONDS
		for i in _ghosts.size():
			var ghost := _ghosts[i]
			if not is_instance_valid(ghost) or _body_sprite == null:
				continue
			var side := -1.0 if i == 0 else 1.0
			ghost.texture = _body_sprite.texture
			ghost.flip_h = _body_sprite.flip_h
			ghost.position = _body_sprite.position + Vector2(side * randi_range(1, 2), randi_range(-1, 0))
			ghost.visible = randf() < 0.8
	_flicker -= delta
	if _flicker <= 0.0:
		_flicker = 0.08
		queue_redraw()

func _keep_in_place() -> void:
	if not holding():
		return
	body.global_position = _at
	if body is CharacterBody2D:
		(body as CharacterBody2D).velocity = Vector2.ZERO

func _exit_tree() -> void:
	if is_instance_valid(body):
		_free_body()

## The trap: a red patch with red and white bits, as GroundGlitch draws the
## MC's trap in blue and yellow.
func _draw() -> void:
	if not _landed and _breaking <= 0.0:
		return
	var fade := 1.0 if _breaking <= 0.0 else clampf(_breaking / BREAK_SECONDS, 0.0, 1.0)
	var red := GroundGlitch.RED
	var white := GroundGlitch.WHITE
	_ellipse(Vector2(RADIUS, RADIUS * 0.6), Color(red, 0.26 * fade))
	_ellipse(Vector2(RADIUS * 0.65, RADIUS * 0.4), Color(red, 0.2 * fade))
	for k in 22:
		var angle := randf() * TAU
		var spread := sqrt(randf())
		var at := Vector2(cos(angle) * RADIUS, sin(angle) * RADIUS * 0.6) * spread
		draw_rect(Rect2(at.round(), Vector2(randi_range(2, 4), 2)), Color(red if k % 3 else white, 0.85 * fade))
	for k in 16:
		if randf() < 0.25:
			continue
		var angle := TAU * k / 16.0
		var at := Vector2(cos(angle) * RADIUS, sin(angle) * RADIUS * 0.6)
		draw_rect(Rect2(at.round() - Vector2(1, 1), Vector2(3, 2)), Color(white if k % 2 else red, fade))

func _ellipse(half: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 20:
		var angle := TAU * k / 20.0
		points.append(Vector2(cos(angle) * half.x, sin(angle) * half.y))
	draw_colored_polygon(points, color)
