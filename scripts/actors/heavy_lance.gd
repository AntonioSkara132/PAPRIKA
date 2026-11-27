class_name HeavyLance
extends Node2D

## Bojko's Heavy Lance, planted in the floor (KudBojko.start_plant). For
## HEAVY_SECONDS it holds a ring round it: whoever of the party stands in the
## ring moves at half speed (HeavyLance.factor, asked by PhoenixWorld's
## movement_factor) and cannot use Evade (HeavyLance.holds, asked by
## Player.glitch_evade). The ring is the gold ellipse of heavy_ring.png.

const ART := "res://assets/art/phoenix/"
const HEAVY_SECONDS := 5.0
const RING_X := 48.0
const RING_Y := 24.0
const SLOW := 0.5

var _left := HEAVY_SECONDS
var by: Node2D

static func place(parent: Node, at: Vector2, from: Node2D) -> HeavyLance:
	var lance := HeavyLance.new()
	lance.name = "HeavyLance"
	lance.by = from
	parent.add_child(lance)
	lance.global_position = at
	lance.z_index = 100 + int(at.y)
	lance.add_to_group("heavy_lance")
	var ring := Sprite2D.new()
	ring.texture = load(ART + "heavy_ring.png") as Texture2D
	ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ring.position = Vector2.ZERO
	# Over the floor, under the people standing in it.
	ring.z_as_relative = false
	ring.z_index = 20
	lance.add_child(ring)
	var shaft := Sprite2D.new()
	shaft.texture = load(ART + "heavy_lance.png") as Texture2D
	shaft.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shaft.centered = false
	shaft.position = Vector2(-4, -32)
	lance.add_child(shaft)
	return lance

func _physics_process(delta: float) -> void:
	_left -= delta
	modulate.a = 1.0 if _left > 0.6 else maxf(0.0, _left / 0.6)
	if _left <= 0.0:
		remove_from_group("heavy_lance")
		queue_free()

func covers(point: Vector2) -> bool:
	if _left <= 0.0:
		return false
	var offset := point - global_position
	return Vector2(offset.x / RING_X, offset.y / RING_Y).length() <= 1.0

## True while `body` stands in the ring of a planted lance.
static func holds(body: Node) -> bool:
	if body == null or not body is Node2D or not body.is_inside_tree() or not body.is_in_group("party_target"):
		return false
	for node in body.get_tree().get_nodes_in_group("heavy_lance"):
		if (node as HeavyLance).covers((body as Node2D).global_position):
			return true
	return false

## The share of its speed `mover` keeps at `at`: SLOW inside a ring, else 1.
static func factor(tree: SceneTree, at: Vector2, mover: Node) -> float:
	if mover == null or not mover.is_in_group("party_target"):
		return 1.0
	for node in tree.get_nodes_in_group("heavy_lance"):
		if (node as HeavyLance).covers(at):
			return SLOW
	return 1.0
