class_name GiftBox
extends Node2D

## One of Mašnica's presents on the floor (MasnicaGame): its feet are the node's position. It has
## no body, so nobody bumps into it. `mode` is what using it does: "game" in the rounds, "cut" in
## the last fight, "" nothing.

signal used(box: GiftBox)

const ART := "res://assets/art/dijkhaven/gifts/%s.png"

var index := 0
var paper := "red"
var ribbon := "red"
var mode := ""
var opened := false
## Its ribbon is cut and not tied again yet.
var snipped := false
var look: Node2D
var body: Sprite2D
var lid: Sprite2D
var holes: Sprite2D
var guest: Sprite2D
var bow: Sprite2D

static func create(number: int, paper_name: String, ribbon_name: String, at: Vector2) -> GiftBox:
	var box := GiftBox.new()
	box.name = "Gift_%d" % number
	box.index = number
	box.paper = paper_name
	box.ribbon = ribbon_name
	box.position = at
	box.look = Node2D.new()
	box.add_child(box.look)
	box.guest = _sprite(null, Vector2.ZERO)
	box.guest.visible = false
	box.body = _sprite(load(ART % ("body_%s_%s" % [paper_name, ribbon_name])), Vector2(-16, -33))
	box.lid = _sprite(load(ART % ("lid_%s_%s" % [paper_name, ribbon_name])), Vector2(-16, -33))
	box.holes = _sprite(load(ART % "holes"), Vector2(-14, -24))
	box.holes.visible = false
	for part in [box.guest, box.body, box.lid]:
		box.look.add_child(part)
	box.lid.add_child(box.holes)
	box.holes.position = Vector2(2, 9)
	return box

static func _sprite(texture: Texture2D, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = at
	return sprite

func _ready() -> void:
	add_to_group("interactable")
	sort()

func sort() -> void:
	z_index = 100 + int(global_position.y)

func get_interaction_text() -> String:
	if mode == "cut":
		return "Cut the ribbon"
	return "Look at the %s present" % paper

func interaction_priority() -> int:
	return 0

func interact(_actor: Node) -> void:
	used.emit(self)

## Whether the player can use it now: only then is it offered.
func offer(what: String) -> void:
	mode = what
	if what == "" and is_in_group("interactable"):
		remove_from_group("interactable")
	elif what != "" and not is_in_group("interactable"):
		add_to_group("interactable")

## The lid off, lying beside it; `who` looks out.
func open(who: Texture2D = null) -> void:
	GameAudio.play("paper")
	opened = true
	lid.position = Vector2(4, -20)
	lid.rotation = 0.5
	show_guest(who)

func close() -> void:
	opened = false
	lid.position = Vector2(-16, -33)
	lid.rotation = 0.0
	guest.visible = false

func show_guest(who: Texture2D) -> void:
	guest.visible = who != null
	if who != null:
		guest.texture = who
		guest.region_enabled = true
		guest.region_rect = Rect2(0, 0, who.get_width(), 27)
		guest.position = Vector2(-who.get_width() / 2.0, -42)

func lift(height: float) -> void:
	look.position.y = -height

func hop(height: float = 9.0, seconds: float = 0.36) -> void:
	var tween := create_tween()
	tween.tween_property(look, "position:y", -height, seconds / 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(look, "position:y", 0.0, seconds / 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func shudder() -> void:
	var tween := create_tween()
	for x in [2.0, -2.0, 1.0, 0.0]:
		tween.tween_property(look, "position:x", x, 0.05)

func snip(on: bool) -> void:
	snipped = on
	modulate = Color(0.62, 0.6, 0.7) if on else Color.WHITE
