class_name MasnicaBoss
extends SokolEnemy

## Mašnica, the headhunter, when the presents are done (MasnicaGame, "The last round"). She goes
## about in hops, and fights wrapped in her own paper:
##
## - `mode` "wrapped": nothing gets through the paper (`stopped` is emitted for every hit). Her
##   paper is tied to one of the presents; MasnicaGame unwraps her (open_up) when its ribbon is cut.
## - "open": for OPEN_SECONDS she can be hurt, the first DIZZY_SECONDS of it she can't do anything.
##   Then she wraps herself up again (`wrapped_up`).
## - "boxed": inside one of the presents, out of sight and out of reach.
## Her health comes in LAYERS equal parts. A hit never takes more than the part she is in: at its
## end she is wrapped again and `peeled` is emitted, and at the last one `beaten`; she never dies.
##
## Every attack shows where it will land first (stepping out of it dodges it):
## - lash: her ribbon along a red line, LASH_LENGTH far, after LASH_WARN: "lash_damage";
## - sheet: a sheet of paper on a ring, after SHEET_WARN: "sheet_damage", and whoever is under it
##   is wrapped (MasnicaGame.wrap_up);
## - parcels: PARCELS rings one after another round her target, "parcel_damage" each;
## - scissors: a ring round herself, SCISSORS_WARN: "damage".

signal hopped
signal stopped
signal wrapped_up
signal peeled(layer: int)
signal beaten

const LAYERS := 3
const OPEN_SECONDS := 6.0
const DIZZY_SECONDS := 1.3
const HOP_SECONDS := 0.36
const HOP_HEIGHT := 13.0
const HOP_LENGTH := 46.0
const HOP_WAIT := Vector2(0.9, 1.9)
const FIGHT_DISTANCE := 74.0
const LASH_WARN := 0.6
const LASH_LENGTH := 128.0
const LASH_WIDTH := 9.0
const SHEET_WARN := 0.85
const SHEET_RADIUS := 27.0
const PARCELS := 3
const PARCEL_WARN := 0.75
const PARCEL_GAP := 0.28
const PARCEL_RADIUS := 17.0
const SCISSORS_WARN := 0.4
const SCISSORS_RADIUS := 34.0
const ATTACK_WAIT := {"wrapped": 2.3, "open": 1.5}
const RED := Color(1.0, 0.25, 0.3, 0.6)
const PAPER := Color(0.78, 0.55, 1.0, 0.65)
## The parcel round her, below her face.
const WRAP_TOP := -17.0
const WRAP_ART := "res://assets/art/dijkhaven/gifts/wrap_big.png"

var game: Node                     # MasnicaGame
var mode := "wrapped"
var layer := 1                     # the part of her health she is in, 1 to LAYERS
var attack := ""
var done := false
var _wrap: Sprite2D
var _aim := Vector2.ZERO
var _warn_left := 0.0
var _warn_nodes: Array[Node2D] = []
var _rest := 1.0
var _attack_in := 1.6
var _hop_left := 0.0
var _hop_way := Vector2.ZERO
var _open_left := 0.0
var _word_wait := 0.0
var _stand := Vector2.ZERO         # the sprite's place when she stands

func configure(kind: String, texture_path: String, position_in_world: Vector2, stable_id: String) -> void:
	super.configure(kind, texture_path, position_in_world, stable_id)
	relentless = true
	escape_share = 0.0
	_stand = _sprite.position
	_wrap = Sprite2D.new()
	_wrap.texture = load(WRAP_ART)
	_wrap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wrap.centered = false
	_wrap.position = Vector2(-11, WRAP_TOP)
	add_child(_wrap)

## The health a part ends at: she stops there.
func floor_health() -> int:
	return ceili(max_health * float(LAYERS - layer) / LAYERS)

## The start of part `number`, as after a knockout: the paper on and that part whole.
func restore_layer(number: int) -> void:
	layer = number
	health = ceili(max_health * float(LAYERS - layer + 1) / LAYERS)
	_label.visible = true
	_label.text = "%s  Lv.%d  %d/%d" % [_display_name(), int(definition.get("level", 1)), health, max_health]
	wrap_again(false)

func open_up(seconds: float = OPEN_SECONDS) -> void:
	_cancel_attack()
	mode = "open"
	_open_left = seconds
	_rest = DIZZY_SECONDS
	_attack_in = DIZZY_SECONDS + 0.3
	_wrap.visible = false
	come_out()

func wrap_again(tell: bool = true) -> void:
	_cancel_attack()
	mode = "wrapped"
	_wrap.visible = true
	_rest = 0.8
	_attack_in = 1.4
	come_out()
	if tell:
		wrapped_up.emit()

## Into a present: out of sight, nobody's target.
func climb_in() -> void:
	_cancel_attack()
	mode = "boxed"
	visible = false
	collision_layer = 0
	velocity = Vector2.ZERO

func come_out() -> void:
	visible = true
	if collision_layer == 0:
		collision_layer = 8

func take_damage(amount: int, source_position: Vector2 = Vector2.ZERO) -> void:
	if done or mode == "boxed" or amount <= 0:
		return
	if mode == "wrapped":
		stopped.emit()
		if _word_wait <= 0.0:
			_word_wait = 1.1
			shout("Paper!")
		_wrap.modulate = Color(1.6, 1.6, 1.6)
		create_tween().tween_property(_wrap, "modulate", Color.WHITE, 0.2)
		return
	var end := floor_health()
	if health - GameData.armored_damage(amount, int(definition.get("armor", 0))) > end:
		super.take_damage(amount, source_position)
		return
	health = maxi(1, end)
	_label.text = "%s  Lv.%d  %d/%d" % [_display_name(), int(definition.get("level", 1)), health, max_health]
	_cancel_attack()
	if layer >= LAYERS:
		done = true
		velocity = Vector2.ZERO
		beaten.emit()
		return
	layer += 1
	wrap_again(false)
	peeled.emit(layer)

func _physics_process(delta: float) -> void:
	_word_wait = maxf(0.0, _word_wait - delta)
	z_index = 100 + int(global_position.y)
	if done or mode == "boxed":
		velocity = Vector2.ZERO
		return
	if mode == "open":
		_open_left -= delta
		if _open_left <= 0.0:
			wrap_again()
			return
	if _hop_left > 0.0:
		_step_hop(delta)
		return
	if _warn_left > 0.0:
		_warn_left -= delta
		velocity = Vector2.ZERO
		if _warn_left <= 0.0:
			_release()
		return
	_rest -= delta
	_attack_in -= delta
	var target := _target()
	if target == null:
		return
	if _attack_in <= 0.0:
		_begin(_choose_attack(target), target)
	elif _rest <= 0.0:
		_start_hop(target)

func _target() -> Node2D:
	var best: Node2D
	for node in _hostiles():
		if best == null or global_position.distance_to(node.global_position) < global_position.distance_to(best.global_position):
			best = node
	return best

# ---------- hops ----------

func _start_hop(target: Node2D) -> void:
	_rest = _rng.randf_range(HOP_WAIT.x, HOP_WAIT.y)
	_hop_left = HOP_SECONDS
	var away := global_position - target.global_position
	var world := get_tree().get_first_node_in_group("game_world") as GameWorld
	_hop_way = Vector2.ZERO
	# The hop that leaves her nearest to FIGHT_DISTANCE, a little at random; on the spot if none fits.
	var best := INF
	for k in 10:
		var way := Vector2.from_angle(_rng.randf_range(-PI, PI)) * HOP_LENGTH
		var there := global_position + way
		var off := absf(there.distance_to(target.global_position) - FIGHT_DISTANCE) + _rng.randf_range(0.0, 24.0)
		if off < best and world != null and world.tiled_loader.is_walkable_position(there) and world.tiled_loader.is_walkable_position(global_position + way * 0.5):
			best = off
			_hop_way = way
	if away.length() < 1.0 and _hop_way == Vector2.ZERO:
		_hop_way = Vector2(0, -HOP_LENGTH)
	hopped.emit()

func _step_hop(delta: float) -> void:
	_hop_left -= delta
	velocity = _hop_way / HOP_SECONDS
	move_and_slide()
	var lift := sin(clampf(1.0 - _hop_left / HOP_SECONDS, 0.0, 1.0) * PI) * HOP_HEIGHT
	_sprite.position = _stand + Vector2(0, -lift)
	_wrap.position.y = WRAP_TOP - lift
	if _hop_left <= 0.0:
		velocity = Vector2.ZERO
		_sprite.position = _stand
		_wrap.position.y = WRAP_TOP

# ---------- attacks ----------

func _choose_attack(target: Node2D) -> String:
	var distance := global_position.distance_to(target.global_position)
	if distance < SCISSORS_RADIUS and _rng.randf() < 0.75:
		return "scissors"
	var roll := _rng.randf()
	if distance < LASH_LENGTH and roll < 0.42:
		return "lash"
	return "sheet" if roll < 0.7 else "parcels"

func _begin(which: String, target: Node2D) -> void:
	attack = which
	_aim = target.global_position
	velocity = Vector2.ZERO
	_attack_in = float(ATTACK_WAIT.get(mode, 2.3)) * _rng.randf_range(0.85, 1.2)
	match which:
		"lash":
			_warn_left = LASH_WARN
			var way := Line2D.new()
			way.width = LASH_WIDTH * 2.0
			way.default_color = Color(RED, 0.3)
			way.points = PackedVector2Array([global_position, lash_end()])
			way.z_index = 60
			_warn_nodes.append(_fx(way))
		"sheet":
			_warn_left = SHEET_WARN
			_warn_nodes.append(_fx(FlagshipAdmin.Ring.new(_aim, SHEET_RADIUS, PAPER, self)))
		"scissors":
			_warn_left = SCISSORS_WARN
			_warn_nodes.append(_fx(FlagshipAdmin.Ring.new(global_position, SCISSORS_RADIUS, RED, self)))
		"parcels":
			_warn_left = 0.3
			var first := _rng.randf_range(-PI, PI)
			for i in PARCELS:
				var at := _aim if i == 0 else _aim + Vector2.from_angle(first + i * 2.4) * Vector2(34, 22)
				_fx(Parcel.new(self, at, PARCEL_WARN + PARCEL_GAP * i))

func lash_end() -> Vector2:
	return global_position + (_aim - global_position).normalized() * LASH_LENGTH

func _release() -> void:
	_clear_warning()
	var which := attack
	attack = ""
	match which:
		"lash":
			for node in _hostiles():
				if _on_lash(node):
					node.take_damage(int(definition.get("lash_damage", 28)), global_position)
			var ribbon := Line2D.new()
			ribbon.width = 3.0
			ribbon.default_color = Color("de343c")
			var points := PackedVector2Array()
			for k in 13:
				points.append((global_position + Vector2(0, -10)).lerp(lash_end() + Vector2(0, -4), k / 12.0) + Vector2(0, sin(k * 1.4) * 3.0))
			ribbon.points = points
			ribbon.z_index = 900
			_fx(ribbon)
			ribbon.create_tween().tween_property(ribbon, "modulate:a", 0.0, 0.3).finished.connect(ribbon.queue_free)
		"sheet":
			for node in _hostiles():
				if node.global_position.distance_to(_aim) <= SHEET_RADIUS + 2.0:
					node.take_damage(int(definition.get("sheet_damage", 22)), _aim)
					if game != null:
						game.wrap_up(node)
		"scissors":
			hit_around(global_position, SCISSORS_RADIUS, int(definition.get("damage", 30)))
			SlashArc.swing(get_parent(), global_position, (_aim - global_position).normalized(), SCISSORS_RADIUS, _rng.randf() < 0.5)

func _on_lash(node: Node2D) -> bool:
	return Geometry2D.get_closest_point_to_segment(node.global_position, global_position, lash_end()).distance_to(node.global_position) <= LASH_WIDTH

func hit_around(at: Vector2, radius: float, amount: int) -> void:
	for node in _hostiles():
		if node.global_position.distance_to(at) <= radius:
			node.take_damage(amount, at)

func seconds_until_hit(target: Node2D) -> float:
	if _warn_left <= 0.0:
		return INF
	match attack:
		"lash": return _warn_left if _on_lash(target) else INF
		"sheet": return _warn_left if target.global_position.distance_to(_aim) <= SHEET_RADIUS + 2.0 else INF
		"scissors": return _warn_left if target.global_position.distance_to(global_position) <= SCISSORS_RADIUS else INF
	return INF

func _cancel_attack() -> void:
	attack = ""
	_warn_left = 0.0
	_hop_left = 0.0
	velocity = Vector2.ZERO
	_sprite.position = _stand
	_wrap.position.y = WRAP_TOP
	_clear_warning()

func _clear_warning() -> void:
	for node in _warn_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_warn_nodes.clear()

func _fx(node: Node2D) -> Node2D:
	node.add_to_group(FlagshipAdmin.FX_GROUP)
	get_parent().add_child(node)
	return node

## A parcel on its way down: its ring shows where. It waits while the fight is held.
class Parcel extends Node2D:
	var boss: MasnicaBoss
	var left := 0.0
	var whole := 0.0
	var box: Sprite2D

	func _init(by: MasnicaBoss, at: Vector2, seconds: float) -> void:
		boss = by
		position = at
		left = seconds
		whole = seconds
		z_index = 60
		box = Sprite2D.new()
		box.texture = load("res://assets/art/dijkhaven/gifts/wrap_small.png")
		box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box.z_index = 840
		add_child(box)

	func _physics_process(delta: float) -> void:
		if not is_instance_valid(boss):
			queue_free()
			return
		if not boss.is_physics_processing():
			return
		left -= delta
		box.position.y = -maxf(0.0, left / whole) * 150.0 - 6.0
		queue_redraw()
		if left <= 0.0:
			boss.hit_around(position, MasnicaBoss.PARCEL_RADIUS, int(boss.definition.get("parcel_damage", 24)))
			queue_free()

	func _draw() -> void:
		var points := PackedVector2Array()
		for i in 28:
			points.append(Vector2.from_angle(TAU * i / 28.0) * MasnicaBoss.PARCEL_RADIUS * Vector2(1.0, 0.62))
		draw_colored_polygon(points, Color(MasnicaBoss.RED, 0.15 + 0.3 * (1.0 - left / whole)))
		points.append(points[0])
		draw_polyline(points, MasnicaBoss.RED, 1.0)
