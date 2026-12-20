class_name OlgraPowers
extends RefCounted

## What Olgra's playable body (OlgraFighter, with the player in it) can do
## beyond her sword. Paprika is a game, and its people have a chat; Olgra is
## good with sound, words and the walls they come through.
##
## - Counter (read_blows, counter_hit): the blows being readied that she can
##   step inside: a KudFighter's red warning that covers her (OlgraHearing.
##   areas_hitting), or a plain Enemy winding up a blow at her (TELEGRAPH),
##   with the attacker no further than COUNTER_REACH. Only those fighters are
##   hit; the game never chooses one for her.
## - Chat Overflow (break_blow, ChatBurst): she floods the chat of everyone
##   near her, and garbled chat lines pile up over each. Whoever was readying
##   a blow loses it and has to start it again (break_blow); whoever was not
##   goes on as before. Nobody is stunned.
## - Double Repeat (StrikeEcho): two see-through copies of her stay where she
##   struck and make the same strike again.
## - Ear to the wall (EarMarks): next to each door of her room, how many
##   fighters stand in the room behind it, and what they are.

const COUNTER_REACH := 60.0

## Garbled chat lines for Chat Overflow, picked at random.
const CHAT_LINES := ["@@@@@@@@", "lol lol lol lol", "ERR buffer full", "??????????", "aaaaaaaaaaa",
	"/w /w /w /w", "99+ new msgs", "spam spam spam", "#$%&!*#$%", "brb brb brb", "ping ping ping",
	"[link] [link]", "ok ok ok ok ok", ">>>>>>>>>>", "OLGRA: hiii", "msg failed x7"]
const CHAT_COLORS := [Color("ffe9a8"), Color("9ff0ff"), Color("ffb0e0"), Color("c8ffa8")]

## The fighters whose blow at `body` she can read and step inside now.
static func read_blows(body: Node2D) -> Array:
	var out: Array = []
	var tree := body.get_tree()
	for node in OlgraHearing.areas_hitting(tree, body.global_position):
		var fighter := node as KudFighter
		if fighter != null and fighter.can_be_hit() and not fighter.in_air() and fighter.global_position.distance_to(body.global_position) <= COUNTER_REACH:
			out.append(fighter)
	for node in tree.get_nodes_in_group("damageable"):
		if not node is Enemy or node is KudFighter or out.has(node) or not (node as Node2D).visible:
			continue
		var enemy := node as Enemy
		if enemy.health > 0 and enemy.state == Enemy.State.TELEGRAPH and enemy._attack_target == body \
				and enemy.global_position.distance_to(body.global_position) <= minf(COUNTER_REACH, enemy._attack_reach() + 5.0):
			out.append(enemy)
	return out

## The counter's blow on `foe`: his warning is dropped, he staggers for
## `stagger` seconds and takes `damage`.
static func counter_hit(foe: Enemy, from: Vector2, damage: int, stagger: float) -> void:
	if foe is KudFighter:
		var fighter := foe as KudFighter
		fighter.cancel_special()
		fighter._recover = stagger
	else:
		foe._attack_target = null
		foe.state = Enemy.State.RECOVER
		foe._state_time = stagger
		foe._attack_cooldown = maxf(foe._attack_cooldown, stagger)
		if foe._sprite != null:
			foe._sprite.modulate = foe._base_modulate()
	foe.velocity = Vector2.ZERO
	foe.take_damage(damage, from)
	_counter_flash(foe)

## A white cross over the countered fighter and the word COUNTER.
static func _counter_flash(foe: Node2D) -> void:
	var mark := Node2D.new()
	mark.z_index = 970
	foe.add_child(mark)
	mark.position = Vector2(0, -14)
	for points in [[Vector2(-10, -10), Vector2(10, 10)], [Vector2(10, -10), Vector2(-10, 10)]]:
		var line := Line2D.new()
		line.width = 3.0
		line.default_color = Color(1.0, 1.0, 0.92)
		line.points = PackedVector2Array(points)
		mark.add_child(line)
	var label := _label("COUNTER", Color("fff2b0"), 9)
	label.position = Vector2(-40, -34)
	mark.add_child(label)
	var tween := mark.create_tween()
	tween.tween_property(mark, "scale", Vector2(1.4, 1.4), 0.25)
	tween.parallel().tween_property(mark, "modulate:a", 0.0, 0.6).set_delay(0.3)
	tween.tween_callback(mark.queue_free)

static func _label(text: String, color: Color, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.size = Vector2(80, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color("1c1730"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label

## The fighters Chat Overflow reaches from `at`: standing, awake (a sleeping
## guard's process is off, and he stays asleep), on his feet and not
## glitched out of reach.
static func chat_targets(tree: SceneTree, at: Vector2, radius: float) -> Array:
	var out: Array = []
	for node in tree.get_nodes_in_group("damageable"):
		if not node is Enemy or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var enemy := node as Enemy
		if not enemy.visible or enemy.health <= 0 or enemy._defeated or enemy.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		if enemy.global_position.distance_to(at) > radius:
			continue
		if enemy.has_method("in_air") and enemy.call("in_air"):
			continue
		if enemy.has_method("escaping") and enemy.call("escaping"):
			continue
		if enemy is KudFighter and ((enemy as KudFighter).frozen or (enemy as KudFighter).untouchable):
			continue
		if enemy is SokolEnemy and (enemy as SokolEnemy).has_escaped:
			continue
		if float(enemy.get("fallen_left") if enemy.get("fallen_left") != null else 0.0) > 0.0:
			continue
		out.append(enemy)
	return out

## Hackers outclass normal people: a KUD fighter or a KinderYouth hacker shakes
## the flood off sooner.
static func is_hacker(enemy: Enemy) -> bool:
	return enemy is KudFighter or enemy.is_in_group(KyHackers.GROUP) or enemy.enemy_id.contains("hacker")

## The ring that goes out from Olgra when she floods the chat.
static func chat_ring(body: Node2D, radius: float) -> void:
	var ring := Line2D.new()
	ring.width = 2.0
	ring.closed = true
	ring.default_color = Color(0.62, 0.95, 1.0, 0.9)
	var points := PackedVector2Array()
	for i in 40:
		var angle := TAU * i / 40.0
		points.append(Vector2(cos(angle), sin(angle) * 0.6) * radius)
	ring.points = points
	ring.z_index = 40
	ring.scale = Vector2.ONE * 0.1
	body.add_child(ring)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector2.ONE, 0.3)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, 0.45).set_delay(0.15)
	tween.tween_callback(ring.queue_free)

## readying: `enemy` is readying a blow that break_blow would drop.
## break_blow: drops the blow `enemy` is readying, so it never lands and he has to start
## again: a KudFighter's special (not a jump already in the air), a KinderYouth
## hacker's wind-up (KyHacker.break_windup), a plain Enemy's wind-up
## (TELEGRAPH). True when there was one to drop.
static func readying(enemy: Enemy) -> bool:
	if enemy is KudFighter:
		var special := (enemy as KudFighter).special
		return special != "" and special != "air"
	if enemy is KyHackers.KyHacker:
		for field: String in ["_windup", "_warn_left"]:
			var left = enemy.get(field)
			if left != null and float(left) > 0.0:
				return true
	return enemy.state == Enemy.State.TELEGRAPH

static func break_blow(enemy: Enemy) -> bool:
	if enemy is KudFighter:
		var fighter := enemy as KudFighter
		if fighter.special == "" or fighter.special == "air":
			return false
		fighter.cancel_special()
		return true
	if enemy is KyHackers.KyHacker and (enemy as KyHackers.KyHacker).break_windup():
		return true
	if enemy.state != Enemy.State.TELEGRAPH:
		return false
	enemy._attack_target = null
	enemy.state = Enemy.State.RECOVER
	enemy._state_time = 0.42
	enemy._attack_cooldown = maxf(enemy._attack_cooldown, 0.5)
	if enemy._sprite != null:
		enemy._sprite.modulate = enemy._base_modulate()
	return true

## Garbled chat lines over an Enemy for BURST_SECONDS. Only a picture: the
## enemy goes on moving and fighting.
class ChatBurst extends Node2D:
	const BURST_SECONDS := 1.0
	var left := BURST_SECONDS
	var _next_line := 0.0
	var _rng := RandomNumberGenerator.new()

	static func show_on(enemy: Enemy) -> ChatBurst:
		for child in enemy.get_children():
			if child is ChatBurst and not child.is_queued_for_deletion():
				(child as ChatBurst).left = BURST_SECONDS
				return child
		var burst := ChatBurst.new()
		burst.name = "ChatBurst"
		burst.z_index = 980
		burst.position = Vector2(0, -40)
		burst._rng.randomize()
		enemy.add_child(burst)
		return burst

	func _ready() -> void:
		# The first burst: several lines at once.
		for i in 4:
			_add_line(i)
		_next_line = 0.18

	func _physics_process(delta: float) -> void:
		left -= delta
		var enemy := get_parent() as Enemy
		if left <= 0.0 or enemy == null or enemy.health <= 0:
			queue_free()
			return
		_next_line -= delta
		if _next_line <= 0.0:
			_next_line = 0.22
			_add_line(_rng.randi_range(0, 3))
		queue_redraw()

	## One chat bubble: a dark box with a garbled line, rising and fading.
	func _add_line(slot: int) -> void:
		var bubble := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.06, 0.16, 0.88)
		style.border_color = CHAT_COLORS[slot % CHAT_COLORS.size()]
		style.set_border_width_all(1)
		style.set_corner_radius_all(3)
		style.content_margin_left = 3
		style.content_margin_right = 3
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		bubble.add_theme_stylebox_override("panel", style)
		var label := Label.new()
		label.text = CHAT_LINES[_rng.randi_range(0, CHAT_LINES.size() - 1)]
		label.add_theme_font_size_override("font_size", 7)
		label.add_theme_color_override("font_color", CHAT_COLORS[slot % CHAT_COLORS.size()])
		bubble.add_child(label)
		add_child(bubble)
		bubble.position = Vector2(_rng.randf_range(-34.0, 6.0), _rng.randf_range(-6.0, 8.0) - slot * 9.0)
		var tween := bubble.create_tween()
		tween.tween_property(bubble, "position:y", bubble.position.y - 14.0, 0.9)
		tween.parallel().tween_property(bubble, "modulate:a", 0.0, 0.5).set_delay(0.4)
		tween.tween_callback(bubble.queue_free)

	## Three little "..." dots turning over his head, as a chat that is typing.
	func _draw() -> void:
		var t := Time.get_ticks_msec() / 160.0
		for k in 3:
			var lift := sin(t + k * 1.1) * 2.0
			draw_circle(Vector2(-6 + k * 6, 26 + lift), 1.6, Color("9ff0ff"))

## Ear to the wall: next to each door of the room Olgra stands in, a mark with
## the room behind it, how many stand there, and a dot for each (red a soldier,
## orange a hacker, grey one asleep). It reads the world's LINKS: each link's
## spot that lies in her room is a door, and the room behind it is where the
## link's far end ("<id>_at" marker) is.
class EarMarks extends Node2D:
	const REFRESH := 0.25
	var world: PhoenixWorld
	var listener: Node2D
	var _wait := 0.0
	## What she hears, for tests: door spot id -> {"room", "count", "hackers", "asleep"}.
	var heard := {}

	func _ready() -> void:
		z_index = 990
		_hear()

	func _physics_process(delta: float) -> void:
		_wait -= delta
		if _wait <= 0.0:
			_hear()
		queue_redraw()

	func _hear() -> void:
		_wait = REFRESH
		heard = {}
		if world == null or not is_instance_valid(listener):
			return
		var room := world.area(listener.global_position)
		if room == "" or room == "city" or room == "field":
			return
		var count_in := {}
		for node in get_tree().get_nodes_in_group("damageable"):
			if not node is Enemy or not is_instance_valid(node) or node.is_queued_for_deletion():
				continue
			var enemy := node as Enemy
			if not enemy.visible or enemy.health <= 0 or enemy._defeated:
				continue
			var there := world.area(enemy.global_position)
			if there == room or there == "":
				continue
			var entry: Dictionary = count_in.get(there, {"count": 0, "hackers": 0, "asleep": 0})
			entry["count"] = int(entry["count"]) + 1
			if OlgraPowers.is_hacker(enemy):
				entry["hackers"] = int(entry["hackers"]) + 1
			if enemy.process_mode == Node.PROCESS_MODE_DISABLED:
				entry["asleep"] = int(entry["asleep"]) + 1
			count_in[there] = entry
		for id: String in PhoenixWorld.LINKS:
			var door := world.marker(id)
			if world.area(door) != room:
				continue
			var behind := world.area(world.marker(String(PhoenixWorld.LINKS[id])))
			if behind == room or behind == "":
				continue
			var entry: Dictionary = count_in.get(behind, {"count": 0, "hackers": 0, "asleep": 0}).duplicate()
			entry["room"] = behind
			entry["at"] = door
			heard[id] = entry

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var t := Time.get_ticks_msec() / 1000.0
		# Rings going out from her ear while she listens.
		if is_instance_valid(listener):
			for k in 2:
				var grow := fmod(t * 0.8 + k * 0.5, 1.0)
				var c := Color(0.62, 0.95, 1.0, 0.5 * (1.0 - grow))
				draw_arc(listener.global_position + Vector2(0, -18), 6.0 + grow * 16.0, -PI * 0.4, PI * 0.4, 12, c, 1.0)
		# A door off the screen gets its mark at the screen's edge, with an
		# arrow pointing to it.
		var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
		var inside := view.grow_individual(-60.0, -40.0, -60.0, -48.0)
		var placed: Array[Rect2] = []
		for id: String in heard:
			var entry: Dictionary = heard[id]
			var door: Vector2 = entry["at"] + Vector2(0, -20)
			var at := Vector2(clampf(door.x, inside.position.x, inside.end.x), clampf(door.y, inside.position.y, inside.end.y))
			var count := int(entry["count"])
			var title := String(PhoenixWorld.AREAS.get(String(entry["room"]), String(entry["room"]))).trim_prefix("THE ")
			var text := "%s: %s" % [title, "nobody" if count == 0 else str(count)]
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
			var box_w := maxf(width + 8.0, count * 6.0 + 8.0)
			var box := Rect2(at - Vector2(box_w * 0.5, 9), Vector2(box_w, 17 if count > 0 else 11))
			# Marks pushed to the same edge would cover each other: move one
			# towards the middle of the screen until it is clear.
			var step := Vector2(0, -1 if at.y > view.get_center().y else 1) * 2.0
			var tries := 0
			while tries < 60 and placed.any(func(other: Rect2) -> bool: return other.grow(1.0).intersects(box)):
				box.position += step
				at += step
				tries += 1
			placed.append(box)
			var edge := Color(1.0, 0.45, 0.35) if count > 0 else Color(0.62, 0.95, 1.0, 0.7)
			draw_rect(box, Color(0.05, 0.04, 0.12, 0.85))
			draw_rect(box, edge, false, 1.0)
			draw_string(font, at + Vector2(-width * 0.5, -1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("ffe9a8") if count > 0 else Color(0.8, 0.85, 0.9))
			if at.distance_to(door) > 2.0:
				var way := (door - at).normalized()
				var tip := at + way * (box_w * 0.5 * absf(way.x) + 12.0 * absf(way.y) + 8.0)
				draw_colored_polygon(PackedVector2Array([tip, tip - way * 6.0 + way.orthogonal() * 4.0, tip - way * 6.0 - way.orthogonal() * 4.0]), edge)
			# A dot per fighter: hackers first, then the others; asleep ones grey.
			var asleep := int(entry["asleep"])
			var hackers := int(entry["hackers"])
			for k in count:
				var color := Color(1.0, 0.62, 0.2) if k < hackers else Color(1.0, 0.3, 0.25)
				if k >= count - asleep:
					color = Color(0.6, 0.6, 0.66)
				var pulse := 1.0 + 0.25 * sin(t * 6.0 + k)
				draw_circle(at + Vector2((k - (count - 1) * 0.5) * 6.0, 4), 2.0 * pulse, color)

## Double Repeat: a see-through copy of Olgra that stays where she struck and,
## `wait` seconds later, makes the same strike again from there: it hits the
## nearest fighter in front of it within her reach, for her strike damage.
## Then it flickers out. It does not move and cannot be hit.
class StrikeEcho extends Node2D:
	const JITTER_SECONDS := 0.05
	const FADE_SECONDS := 0.25
	var world: GameWorld
	var facing := Vector2.DOWN
	var reach := 24.0
	var damage := 0
	var wait := 0.5
	## What the strike hit, for tests ("" for nothing).
	var struck_id := ""
	var _struck := false
	var _sprite: Sprite2D
	var _jitter := 0.0
	var _rng := RandomNumberGenerator.new()

	static func leave(body: OlgraFighter, at: Vector2, toward: Vector2, delay: float) -> StrikeEcho:
		var echo := StrikeEcho.new()
		echo.name = "OlgraEcho"
		echo.world = body._world
		echo.facing = toward
		echo.reach = body._reach()
		echo.damage = body.strike_damage
		echo.wait = delay
		echo.global_position = at
		echo.z_index = 100 + int(at.y)
		body.get_parent().add_child(echo)
		var source := body._sprite
		for color: Color in [Color(GlitchFx.WHITE, 0.3), Color(GlitchFx.RED, 0.6)]:
			var copy := Sprite2D.new()
			if source != null:
				copy.texture = source.texture
				copy.position = source.position
				copy.flip_h = source.flip_h
			copy.centered = false
			copy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			copy.modulate = color
			echo.add_child(copy)
			if color.r < 0.5:
				echo._sprite = copy
		return echo

	func _physics_process(delta: float) -> void:
		_jitter -= delta
		if _jitter <= 0.0 and _sprite != null:
			_jitter = JITTER_SECONDS
			_sprite.offset = Vector2(_rng.randi_range(-1, 1), 0)
			_sprite.visible = _rng.randf() > 0.08
		if _struck:
			return
		wait -= delta
		if wait <= 0.0:
			strike()

	func strike() -> void:
		if _struck:
			return
		_struck = true
		var target: Enemy = world.nearest_hostile(global_position, reach) if world != null else null
		if target != null and facing.dot((target.global_position - global_position).normalized()) >= 0.15:
			target.take_damage(damage, global_position)
			struck_id = String(target.enemy_id)
		var line := Line2D.new()
		line.width = 2.0
		line.default_color = Color(GlitchFx.RED, 0.9)
		line.points = PackedVector2Array([facing * 7.0 + Vector2(0, -7), facing * reach + Vector2(0, -7)])
		line.z_index = 950
		add_child(line)
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS).set_delay(0.1)
		tween.tween_callback(queue_free)
