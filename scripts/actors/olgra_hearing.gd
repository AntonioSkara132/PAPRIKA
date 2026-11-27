class_name OlgraHearing
extends RefCounted

## What Olgra hears: she listens through walls and she is good at it, so she
## knows a blow is being readied before it lands. Spoken words are what she
## hears best (OlgraFighter's old line), but a drawn bow, a scraped lance and
## the hum of a glitching hand are loud to her too. Two sides use this:
##
## - Against the MC (KudOlgra): she hears an aimed Ground Trap, a Ground Wall
##   being placed and a snake Ground Wave being steered, and steps off the
##   patch, wall or crack before it lands (step_off). A tap of any of them is
##   too quick to hear, so only quick taps catch her. She also hears an Evade
##   (the MC's glitch_move_used signal) and works out where they will be.
## - For the MC (OlgraFighter, her ally form): she hears an enemy's warned
##   blow (red arc, ring or line) and, if it will hit her, steps out of it
##   (areas_hitting). If it will hit the MC she calls out to warn them
##   (callout).

const TRAP_PAD := 6.0
const WALL_PAD := 4.0
const SNAKE_PAD := 8.0

## The way to step, as a vector long enough to leave it, for a listener at `from`
## standing in what the MC is lining up (a trap marker, a wall outline, a
## snake wave's trail); Vector2.ZERO when she is clear or hears nothing.
static func step_off(from: Vector2, mc: Player) -> Vector2:
	if mc == null or not is_instance_valid(mc):
		return Vector2.ZERO
	if mc.aiming_trap():
		var centre := mc._trap_aim.global_position
		var radius := float(GameData.GLITCH.trap_radius) + TRAP_PAD
		var offset := from - centre
		if Vector2(offset.x / radius, offset.y / (radius * 0.6)).length() <= 1.0:
			var away := offset.normalized() if offset.length() > 0.5 else Vector2.RIGHT
			return away * (radius + 8.0)
	if mc.placing_wall():
		var rect: Rect2 = mc._wall_aim.wall_rect().grow(WALL_PAD)
		if rect.has_point(from):
			# Out through the nearest side.
			var exits := {
				Vector2.LEFT: from.x - rect.position.x,
				Vector2.RIGHT: rect.end.x - from.x,
				Vector2.UP: from.y - rect.position.y,
				Vector2.DOWN: rect.end.y - from.y,
			}
			var best := Vector2.LEFT
			for direction: Vector2 in exits:
				if exits[direction] < exits[best]:
					best = direction
			return best * (float(exits[best]) + 8.0)
	if mc.steering_wave():
		var snake: GroundGlitch = mc._snake
		var half := float(GameData.GLITCH.wave_half_width) + SNAKE_PAD
		var head := snake.head_position()
		var closest := head
		var best_distance := from.distance_to(head)
		for point in snake._path:
			var spot: Vector2 = snake.global_position + point
			if from.distance_to(spot) < best_distance:
				best_distance = from.distance_to(spot)
				closest = spot
		if best_distance <= half:
			var away := (from - closest).normalized() if best_distance > 0.5 else Vector2.UP
			return away * (half - best_distance + 8.0)
	return Vector2.ZERO

## Where the MC will be a moment after an Evade: on along the way they move,
## or in front of them when they stand still.
static func predict(mc: Player) -> Vector2:
	var heading := mc.velocity.normalized() if mc.velocity.length() > 1.0 else mc.facing
	return mc.global_position + heading * 20.0

## The words for a call: which way, as seen on screen.
static func direction_word(from: Vector2, to: Vector2) -> String:
	var offset := to - from
	if absf(offset.x) >= absf(offset.y):
		return "Right" if offset.x > 0.0 else "Left"
	return "Down" if offset.y > 0.0 else "Up"

## The enemies readying a blow that covers `point`: any fighter that shows a
## red warning (it has `special` and `special_hits`, as KudFighter and
## MartinBoss do) and has it up now.
static func areas_hitting(tree: SceneTree, point: Vector2) -> Array:
	var found: Array = []
	for node in tree.get_nodes_in_group("damageable"):
		if not node is Enemy or not is_instance_valid(node) or not (node as Node2D).visible:
			continue
		var special = node.get("special")
		if special is String and special != "" and node.has_method("special_hits") and node.special_hits(point):
			found.append(node)
	return found

## Floats `text` above `body`, as a shout, for about a second and a half.
static func callout(body: Node2D, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.position = Vector2(-60, -52)
	label.size = Vector2(120, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color("ffe9a8"))
	label.add_theme_color_override("font_shadow_color", Color("1c1730"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.z_index = 960
	body.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", -64.0, 1.4)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.4).set_delay(0.6)
	tween.tween_callback(label.queue_free)
